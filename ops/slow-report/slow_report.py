"""Report MariaDB slow queries to a Discord channel as short digests.

Follows /var/log/mysql/scavengesurvive-slow.log (see docs/runbooks/database-slow-queries.md), groups what it reads
by query shape and posts one message per window (60 s after the first unreported entry, never more than one message
a minute). The statements are normalised (literals and numbers become "?") and cut short, so no argument of a
query, which can hold player data, ever reaches Discord.

Follows the log by name: it starts at the end of the file the first time, keeps its offset in a state file, notices
a new inode (logrotate, FLUSH SLOW LOGS) after reading the rest of the old file, and starts over when the file
shrinks (copytruncate, a fresh log). Entries read but not yet posted, and digests waiting for Discord, are kept in
the state file too, so a restart of this service neither replays nor loses them.

The bot token is read from the discord-relay config at every post and is never logged.

Env (all optional):
  SSMTA_SLOW_LOG            slow log path (/var/log/mysql/scavengesurvive-slow.log)
  SSMTA_SLOW_STATE          state file (/var/lib/ssmta-slow-report/state.json)
  SSMTA_SLOW_RELAY_CONFIG   discord-relay config.json, token at bots[0].token
  SSMTA_SLOW_CHANNEL        Discord channel id (#tmp)
  SSMTA_SLOW_WINDOW_S (60)  SSMTA_SLOW_MIN_INTERVAL_S (60)  SSMTA_SLOW_POLL_S (1)

Dry run: `python3 slow_report.py --dry-run FILE` parses FILE from its start and prints the digests it would post.
"""

import json
import os
import re
import socket
import sys
import time
import urllib.error
import urllib.request

# nasa resolves discord.com to IPv6 first but has no IPv6 route; try the IPv4 addresses first (as ops/cf-purge does).
_getaddrinfo = socket.getaddrinfo


def _ipv4_first(*args, **kwargs):
    return sorted(_getaddrinfo(*args, **kwargs), key=lambda info: info[0] != socket.AF_INET)


socket.getaddrinfo = _ipv4_first

LOG_PATH = os.environ.get("SSMTA_SLOW_LOG", "/var/log/mysql/scavengesurvive-slow.log")
STATE_PATH = os.environ.get("SSMTA_SLOW_STATE", "/var/lib/ssmta-slow-report/state.json")
RELAY_CONFIG = os.environ.get(
    "SSMTA_SLOW_RELAY_CONFIG", "/gta/sa/mta/servers/scavengesurvive/discord-relay/config.json"
)
CHANNEL = os.environ.get("SSMTA_SLOW_CHANNEL", "1566505956404367480")
WINDOW_S = float(os.environ.get("SSMTA_SLOW_WINDOW_S", "60"))
MIN_INTERVAL_S = float(os.environ.get("SSMTA_SLOW_MIN_INTERVAL_S", "60"))
POLL_S = float(os.environ.get("SSMTA_SLOW_POLL_S", "1"))

MAX_LINE = 1 << 20  # longer lines (JSON arguments) are read in pieces and their tail is dropped
STMT_KEEP = 2000  # characters of statement kept per entry; the rest is never needed
MAX_GROUPS_SHOWN = 8
MESSAGE_BUDGET = 1850  # Discord allows 2000 characters
STMT_SHOWN = 100
MAX_BACKLOG = 5  # digests waiting for Discord; the oldest is dropped (and counted) beyond this
USER_AGENT = "DiscordBot (https://scavengesurvive-reborn.com, 1.0) ssmta-slow-report"


def log(msg):
    print(msg, flush=True)


# ---------------------------------------------------------------- parsing

TIMES_RE = re.compile(
    r"# Query_time: ([\d.]+)\s+Lock_time: ([\d.]+)\s+Rows_sent: (\d+)\s+Rows_examined: (\d+)"
)
TIMESTAMP_RE = re.compile(r"SET timestamp=(\d+);")
SKIP_RE = re.compile(r"(use `[^`]*`;|SET (?:timestamp|insert_id|last_insert_id)=\d+;)\s*$")
CALL_RE = re.compile(r"CALL\s+`?(?:\w+`?\.`?)?(\w+)", re.IGNORECASE)
SERVER_BANNER_RE = re.compile(r"(/\S+mariadbd?, Version: |Tcp port: |Time\s+Id\s+Command)")
USER_RE = re.compile(r"# User@Host: (\w+)\[")
SCHEMA_RE = re.compile(r"# Thread_id: \d+\s+Schema: (\S*)\s+QC_hit")

# What is never reported: the log is the whole server's, and some slow statements are expected.
SCHEMA = os.environ.get("SSMTA_SLOW_SCHEMA", "scavengesurvive")  # other databases on the server are not ours
IGNORED_USERS = {"ops_pc"}  # a person's own queries from the ops PC
IGNORED_STMT_RE = re.compile(
    r"SELECT /\*!\d+ SQL_NO_CACHE \*/"  # mariadb-dump reading a whole table for a backup
    r"|SELECT spawn_id, model, flip, x, y, z, rx, ry, rz FROM vehicle_spawn_poses\s*;?\s*$"  # vehicles' start: 280k rows
)


def ignored(entry):
    if entry["schema"] and entry["schema"] != SCHEMA:
        return True
    if entry["user"] in IGNORED_USERS:
        return True
    return IGNORED_STMT_RE.match(entry["stmt"].lstrip()) is not None


class Parser:
    """Turns log lines into entries: dicts with ts, query_time, lock_time, rows, routine, user, schema, stmt."""

    def __init__(self):
        self.entry = None
        self.in_body = False
        self.midline = False  # the previous chunk was a piece of a longer line

    def feed(self, offset, raw):
        """Feed one chunk read from the log (bytes). Returns the entries it finished."""
        done = []
        was_mid = self.midline
        self.midline = not raw.endswith(b"\n")
        if was_mid:
            return done  # tail of a long line: nothing in it is needed
        line = raw.decode("utf-8", "replace").rstrip("\r\n")
        if SERVER_BANNER_RE.match(line):
            done += self.finish()
            return done
        if line.startswith("# Time: ") or line.startswith("# User@Host: "):
            if self.entry is None or self.in_body:
                done += self.finish()
                self.entry = {
                    "start": offset,
                    "ts": 0,
                    "query_time": 0.0,
                    "lock_time": 0.0,
                    "rows": 0,
                    "routine": "",
                    "user": "",
                    "schema": "",
                    "stmt": "",
                }
                self.in_body = False
            m = USER_RE.match(line)
            if m:
                self.entry["user"] = m.group(1)
            return done
        if self.entry is None:
            return done  # the cut start of a file, or text between entries
        if not self.in_body:
            if line.startswith("#"):
                m = TIMES_RE.match(line)
                if m:
                    self.entry["query_time"] = float(m.group(1))
                    self.entry["lock_time"] = float(m.group(2))
                    self.entry["rows"] = int(m.group(4))
                elif line.startswith("# Stored_routine: "):
                    self.entry["routine"] = line[len("# Stored_routine: ") :].split(".")[-1].strip()
                else:
                    m = SCHEMA_RE.match(line)
                    if m:
                        self.entry["schema"] = m.group(1)
                return done
            self.in_body = True
        m = TIMESTAMP_RE.match(line)
        if m:
            self.entry["ts"] = int(m.group(1))
        elif not SKIP_RE.match(line) and len(self.entry["stmt"]) < STMT_KEEP:
            self.entry["stmt"] += line[:STMT_KEEP] + "\n"
        return done

    def idle(self):
        """Nothing new in the log: an entry whose statement has been read is complete."""
        if self.entry is not None and self.in_body and self.entry["stmt"]:
            return self.finish()
        return []

    def finish(self):
        entry, self.entry, self.in_body = self.entry, None, False
        if entry is None or not entry["query_time"] or ignored(entry):
            return []
        entry["stmt"] = entry["stmt"][:STMT_KEEP]
        return [entry]

    def pending_start(self):
        return self.entry["start"] if self.entry is not None else None


def shape(stmt):
    """The statement with literals and numbers replaced by "?" and whitespace collapsed."""
    s = re.sub(r"\s+", " ", stmt).strip()
    s = re.sub(r"'(?:[^'\\]|\\.|'')*'", "?", s)
    s = re.sub(r'"(?:[^"\\]|\\.)*"', "?", s)
    s = re.sub(r"['\"][^'\"]*$", "?", s)  # a literal cut off by the length limit
    s = re.sub(r"\b0x[0-9a-fA-F]+\b|\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b", "?", s)
    s = re.sub(r"\?(?:\s*,\s*\?)+", "?+", s)
    return s[:200]


def group_key(entry):
    """(kind, name): every statement of a stored routine, and its CALL, share the routine's key."""
    if entry["routine"]:
        return ("routine", entry["routine"])
    m = CALL_RE.match(entry["stmt"].lstrip())
    if m:
        return ("routine", m.group(1))
    return ("stmt", shape(entry["stmt"]) or "(unknown statement)")


def is_call(entry):
    return not entry["routine"] and CALL_RE.match(entry["stmt"].lstrip()) is not None


# ---------------------------------------------------------------- digest

def new_digest():
    return {"groups": {}, "entries": 0, "first": 0, "last": 0}


def add_entry(digest, entry):
    """Fold an entry into the digest. A routine's timings come from its CALL (the inner statements log
    cumulative times, so adding them up would count the same time again); the inner ones only feed the maxima."""
    kind, name = group_key(entry)
    g = digest["groups"].setdefault(
        kind + "\0" + name,
        {"kind": kind, "name": name, "n": 0, "total": 0.0, "max": 0.0, "lock": 0.0, "rows": 0, "inner": 0, "inner_max": 0.0},
    )
    digest["entries"] += 1
    ts = entry["ts"]
    if ts:
        digest["first"] = min(digest["first"] or ts, ts)
        digest["last"] = max(digest["last"], ts)
    g["lock"] = max(g["lock"], entry["lock_time"])
    g["rows"] = max(g["rows"], entry["rows"])
    if kind == "routine" and not is_call(entry):
        g["inner"] += 1
        g["inner_max"] = max(g["inner_max"], entry["query_time"])
        return
    g["n"] += 1
    g["total"] += entry["query_time"]
    g["max"] = max(g["max"], entry["query_time"])


def score(group):
    return group["total"] if group["n"] else group["inner_max"]


def fmt_ts(ts, with_date):
    return time.strftime("%Y-%m-%d %H:%M:%S" if with_date else "%H:%M:%S", time.gmtime(ts))


def render(digest):
    """The message text for a digest, always under MESSAGE_BUDGET characters."""
    groups = sorted(digest["groups"].values(), key=score, reverse=True)
    first, last = digest["first"], digest["last"]
    if first:
        same_day = fmt_ts(first, True)[:10] == fmt_ts(last, True)[:10]
        span = fmt_ts(first, True) + " to " + fmt_ts(last, not same_day) + " UTC"
    else:
        span = "time unknown"
    head = "Slow queries, %s: %d %s in %d %s" % (
        span,
        digest["entries"],
        "entry" if digest["entries"] == 1 else "entries",
        len(groups),
        "group" if len(groups) == 1 else "groups",
    )
    lines = [head]
    shown = 0
    for i, g in enumerate(groups[:MAX_GROUPS_SHOWN], 1):
        if g["kind"] == "routine":
            title = "`%s` (stored routine)" % g["name"].replace("`", "'")
        else:
            stmt = g["name"].replace("`", "'")
            title = "`%s`" % (stmt[: STMT_SHOWN - 3] + "..." if len(stmt) > STMT_SHOWN else stmt)
        if g["n"]:
            noun = "call" if g["kind"] == "routine" else "run"
            what = "%d %s%s, total %.2f s, max %.2f s" % (g["n"], noun, "" if g["n"] == 1 else "s", g["total"], g["max"])
        else:
            what = "%d statements, slowest %.2f s (no CALL logged, an event or a call cut off)" % (g["inner"], g["inner_max"])
        block = "%d. %s\n   %s, max lock %.3f s, max rows examined %d" % (i, title, what, g["lock"], g["rows"])
        if len("\n".join(lines + [block])) > MESSAGE_BUDGET - 80:
            break
        lines.append(block)
        shown += 1
    if len(groups) > shown:
        lines.append("...and %d more groups omitted" % (len(groups) - shown))
    return "\n".join(lines)[:MESSAGE_BUDGET]


# ---------------------------------------------------------------- following the log

class Follower:
    """Reads complete lines from the log by name, surviving rotation and truncation."""

    def __init__(self, path, saved):
        self.path = path
        self.f = None
        self.ino = None
        self.saved = saved  # {"ino", "offset"} from the state file, or None on the very first start

    def _open(self, offset):
        self.f = open(self.path, "rb")
        self.ino = os.fstat(self.f.fileno()).st_ino
        self.f.seek(offset)

    def _lines(self):
        out = []
        f = self.f
        if f is None:
            return out
        while True:
            start = f.tell()
            raw = f.readline(MAX_LINE)
            if not raw:
                break
            if raw.endswith(b"\n") or len(raw) >= MAX_LINE:
                out.append((start, raw))
            else:  # the writer is in the middle of a line: wait for the rest
                f.seek(start)
                break
        return out

    def poll(self):
        """Returns (chunks, rotated): new (offset, bytes) chunks; rotated says the old file was left behind."""
        try:
            st = os.stat(self.path)
        except FileNotFoundError:
            st = None
        chunks, rotated = [], False
        if self.f is None:
            if st is None:
                return chunks, rotated
            if self.saved is None:
                self._open(st.st_size)  # first start ever: only what is logged from now on
            elif self.saved["ino"] == st.st_ino and self.saved["offset"] <= st.st_size:
                self._open(self.saved["offset"])
            else:
                self._open(0)  # rotated or truncated while this service was down
            self.saved = None
        else:
            chunks += self._lines()
            if st is not None and st.st_ino != self.ino:
                self.f.close()
                self._open(0)
                rotated = True
            elif st is not None and st.st_size < self.f.tell():
                self.f.seek(0)
                rotated = True
        chunks += self._lines()
        return chunks, rotated

    def position(self):
        return {"ino": self.ino, "offset": self.f.tell()} if self.f is not None else None


# ---------------------------------------------------------------- Discord

def read_token():
    with open(RELAY_CONFIG, encoding="utf-8") as fh:
        return json.load(fh)["bots"][0]["token"]


def post(content):
    """Post one message. Returns (ok, wait_s): wait_s is how long Discord asked us to hold off, or 0."""
    body = json.dumps({"content": content[:1990], "allowed_mentions": {"parse": []}}).encode()
    req = urllib.request.Request(
        "https://discord.com/api/v10/channels/%s/messages" % CHANNEL,
        data=body,
        headers={"Authorization": "Bot " + read_token(), "Content-Type": "application/json", "User-Agent": USER_AGENT},
    )
    try:
        urllib.request.urlopen(req, timeout=20).close()
        return True, 0.0
    except urllib.error.HTTPError as e:
        text = e.read().decode("utf-8", "replace")[:300]
        wait = 0.0
        if e.code == 429:
            try:
                wait = float(json.loads(text).get("retry_after", 0))
            except ValueError:
                wait = float(e.headers.get("Retry-After") or 5)
        log("discord answered %d: %s" % (e.code, text))
        return False, wait
    except (urllib.error.URLError, OSError) as e:
        log("discord unreachable: %s" % e)
        return False, 0.0


# ---------------------------------------------------------------- state and main loop

def load_state():
    try:
        with open(STATE_PATH, encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return None


def save_state(state, follower, parser):
    pos = follower.position()
    if pos is not None:
        start = parser.pending_start()
        state["file"] = {"ino": pos["ino"], "offset": pos["offset"] if start is None else start}
    tmp = STATE_PATH + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(state, fh)
    os.replace(tmp, STATE_PATH)


def queue_message(state, text, entries):
    state["outbox"].append({"text": text, "entries": entries})
    while len(state["outbox"]) > MAX_BACKLOG:
        old = state["outbox"].pop(0)
        state["dropped"] += old["entries"]


def run():
    state = load_state() or {}
    state.setdefault("digest", new_digest())
    state.setdefault("window_start", 0.0)
    state.setdefault("outbox", [])
    state.setdefault("dropped", 0)
    state.setdefault("next_send", 0.0)
    state.setdefault("failures", 0)
    follower = Follower(LOG_PATH, state.get("file"))
    parser = Parser()
    log("watching %s, window %.0f s, at most one message per %.0f s" % (LOG_PATH, WINDOW_S, MIN_INTERVAL_S))
    while True:
        now = time.time()
        dirty = False
        chunks, rotated = follower.poll()
        finished = []
        if rotated:
            finished += parser.finish()
        for offset, raw in chunks:
            finished += parser.feed(offset, raw)
        if not chunks:
            finished += parser.idle()
        for entry in finished:
            if not state["window_start"]:
                state["window_start"] = now
            add_entry(state["digest"], entry)
        dirty = bool(chunks or finished or rotated)
        if state["window_start"] and now >= state["window_start"] + WINDOW_S:
            queue_message(state, render(state["digest"]), state["digest"]["entries"])
            state["digest"], state["window_start"] = new_digest(), 0.0
            dirty = True
        if state["outbox"] and now >= state["next_send"]:
            item = state["outbox"][0]
            text = item["text"]
            if state["dropped"]:
                text = "(%d earlier entries were dropped, Discord was unreachable)\n%s" % (state["dropped"], text)
            ok, wait = post(text)
            if ok:
                state["outbox"].pop(0)
                state["dropped"] = 0
                state["failures"] = 0
                state["next_send"] = now + MIN_INTERVAL_S
                log("posted a digest of %d entries" % item["entries"])
            elif wait:
                state["next_send"] = now + wait + 1
            else:
                state["failures"] += 1
                state["next_send"] = now + min(900, 30 * 2 ** min(state["failures"], 5))
            dirty = True
        if dirty:
            save_state(state, follower, parser)
        time.sleep(POLL_S)


def dry_run(path):
    """Parse a whole file and print the digests it would produce, one per window."""
    parser, digest, start = Parser(), new_digest(), 0
    entries = []
    with open(path, "rb") as fh:
        while True:
            offset = fh.tell()
            raw = fh.readline(MAX_LINE)
            if not raw:
                break
            entries += parser.feed(offset, raw)
    entries += parser.finish()
    for entry in entries:
        if start and entry["ts"] >= start + WINDOW_S:
            print(render(digest) + "\n[%d characters]\n" % len(render(digest)))
            digest, start = new_digest(), 0
        start = start or entry["ts"]
        add_entry(digest, entry)
    if digest["entries"]:
        print(render(digest) + "\n[%d characters]\n" % len(render(digest)))
    print("%d entries" % len(entries))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--dry-run":
        dry_run(sys.argv[2])
    else:
        run()
