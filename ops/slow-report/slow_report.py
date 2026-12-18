"""Tell a Discord channel about MariaDB slow queries, but only about the ones somebody can act on.

Follows /var/log/mysql/scavengesurvive-slow.log (see docs/runbooks/database-slow-queries.md). The log keeps every
statement over long_query_time; what reaches Discord is far less, because on this machine most entries are not a
query's fault: the disk takes over 50 ms for about one small write in a hundred, so any statement lands in the log
now and then. Whether a statement's time is its own doing is read from what it touched, never from the clock:

    work = rows examined + rows sent + 10 x rows written + bytes sent / 200,
           or the InnoDB pages it accessed when that is more (rows that are few but fat)

A run with HEAVY_WORK or more is "heavy" (a scan of items is 190,000), anything below was held up ("a stall").
A stored routine's statements and its CALL are one run. A message is posted in three cases only:

  1. A heavy statement that keeps running: HEAVY_TOTAL_S seconds in all within a day, over HEAVY_MIN_RUNS runs or
     more. That is a query to fix. Each one is reported once, then left alone for HEAVY_REPEAT_S (a week).
  2. The database being held up: cheap statements were waiting for STORM_STALLED_S seconds or more of the last
     STORM_WINDOW_S (overlapping waits counted once). That is the disk, the machine or a lock, not the queries.
     Once per STORM_REPEAT_S (a day) at most.
  3. One heavy statement that ran LONG_S seconds or more. Once per LONG_REPEAT_S (a day) at most.

Never reported: a heavy statement that runs now and then (a start-up read, a staff command), a stall here and there,
a session on the server's own socket as root (somebody's shell), the ops PC, other databases, mariadb-dump, and any
statement whose text holds a `/* slow-ok ... */` comment: that is how code marks a read that is slow on purpose
(`SELECT /* slow-ok: staff item statistics */ ...`; no question mark inside, MTA takes it for a placeholder).

Statements are shown normalised (literals and numbers become "?") and cut short, so no argument of a query, which
can hold player data, ever reaches Discord.

Follows the log by name: it starts at the end of the file the first time, keeps its offset in a state file, notices
a new inode (logrotate, FLUSH SLOW LOGS) after reading the rest of the old file, and starts over when the file
shrinks (copytruncate, a fresh log). What it has counted, and messages waiting for Discord, are in the state file
too, so a restart of this service neither replays nor loses them.

The bot token is read from the discord-relay config at every post and is never logged.

Env (all optional, SSMTA_SLOW_ + name):
  LOG            slow log path (/var/log/mysql/scavengesurvive-slow.log)
  STATE          state file (/var/lib/ssmta-slow-report/state.json)
  RELAY_CONFIG   discord-relay config.json, token at bots[0].token
  CHANNEL        Discord channel id (#tmp)
  SCHEMA         the database whose statements count (scavengesurvive)
  HEAVY_WORK (20000)  HEAVY_TOTAL_S (5)  HEAVY_REPEAT_S (604800)
  STORM_STALLED_S (15)  STORM_WINDOW_S (600)  STORM_REPEAT_S (86400)
  LONG_S (10)  LONG_REPEAT_S (86400)
  MIN_INTERVAL_S (60)  POLL_S (1)

Without the service:
  python3 slow_report.py --summary [--days N] [--top N] [FILE ...]
      what the log holds, per statement: runs, time, work and how the reporter classes it. FILE defaults to the
      log and its rotated copies (.1, .2.gz, ...). Statements are normalised here too.
  python3 slow_report.py --dry-run FILE
      replays FILE on its own clock and prints each message the service would have posted, with its time.
"""

import gzip
import json
import os
import re
import signal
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


def _env(name, default, cast=float):
    return cast(os.environ.get("SSMTA_SLOW_" + name, default))


LOG_PATH = _env("LOG", "/var/log/mysql/scavengesurvive-slow.log", str)
STATE_PATH = _env("STATE", "/var/lib/ssmta-slow-report/state.json", str)
RELAY_CONFIG = _env("RELAY_CONFIG", "/gta/sa/mta/servers/scavengesurvive/discord-relay/config.json", str)
CHANNEL = _env("CHANNEL", "1566505956404367480", str)
SCHEMA = _env("SCHEMA", "scavengesurvive", str)  # other databases on the server are not ours
MIN_INTERVAL_S = _env("MIN_INTERVAL_S", "60")
POLL_S = _env("POLL_S", "1")

# Measured on nasa, warm: 20,000 rows read take about 15 ms, 20,000 page accesses about 30 ms and a scan of items
# (190,000 row versions) 110 ms, so a run under HEAVY_WORK that passed the 50 ms threshold spent its time waiting.
HEAVY_WORK = _env("HEAVY_WORK", "20000", int)
HEAVY_TOTAL_S = _env("HEAVY_TOTAL_S", "5")  # a heavy statement's time within HEAVY_WINDOW_H that makes it a finding
HEAVY_MIN_RUNS = 3
HEAVY_WINDOW_H = 24
HEAVY_REPEAT_S = _env("HEAVY_REPEAT_S", "604800")
STORM_STALLED_S = _env("STORM_STALLED_S", "15")
STORM_WINDOW_S = _env("STORM_WINDOW_S", "600")
STORM_REPEAT_S = _env("STORM_REPEAT_S", "86400")
LONG_S = _env("LONG_S", "10")
LONG_REPEAT_S = _env("LONG_REPEAT_S", "86400")
FRESH_S = 3600.0  # only what happened this recently is worth a message (catching up on an old log posts nothing)
EVAL_S = 600.0  # heavy statements are looked at this often, so one message carries all that came due together
MAX_SHAPES = 300  # heavy statements remembered
MAX_STALLS = 500  # stalls remembered within the storm window

ROUTINE_IDLE_S = 15.0  # a routine's run is over when nothing more of it was logged for this long
START_SLACK_S = 2.5  # two entries of a routine belong to one run when their start times agree this well
SAVE_EVERY_S = 30.0  # the state file is not rewritten more often than this (unless a message is waiting)

MAX_LINE = 1 << 20  # longer lines (JSON arguments) are read in pieces and their tail is dropped
STMT_KEEP = 2000  # characters of statement kept per entry; the rest is never needed
MAX_SHAPES_SHOWN = 5
MESSAGE_BUDGET = 1850  # Discord allows 2000 characters
STMT_SHOWN = 160
MAX_BACKLOG = 5  # messages waiting for Discord; the oldest is dropped beyond this
USER_AGENT = "DiscordBot (https://scavengesurvive-reborn.com, 1.0) ssmta-slow-report"


def log(msg):
    print(msg, flush=True)


# ---------------------------------------------------------------- parsing

TIMES_RE = re.compile(r"# Query_time: ([\d.]+)\s+Lock_time: ([\d.]+)\s+Rows_sent: (\d+)\s+Rows_examined: (\d+)")
AFFECTED_RE = re.compile(r"# Rows_affected: (\d+)\s+Bytes_sent: (\d+)")
PAGES_RE = re.compile(r"# Pages_accessed: (\d+)")  # log_slow_verbosity=engine
THREAD_RE = re.compile(r"# Thread_id: (\d+)\s+Schema: (\S*)\s+QC_hit")
USER_RE = re.compile(r"# User@Host: (\w+)\[[^\]]*\] @ (\S*) \[([^\]]*)\]")
TIMESTAMP_RE = re.compile(r"SET timestamp=(\d+);")
SKIP_RE = re.compile(r"(use `[^`]*`;|SET (?:timestamp|insert_id|last_insert_id)=\d+;)\s*$")
CALL_RE = re.compile(r"CALL\s+`?(?:\w+`?\.`?)?(\w+)", re.IGNORECASE)
SERVER_BANNER_RE = re.compile(r"(/\S+mariadbd?, Version: |Tcp port: |Time\s+Id\s+Command)")

IGNORED_USERS = {"ops_pc"}  # a person's own queries from the ops PC
DUMP_RE = re.compile(r"SELECT /\*!\d+ SQL_NO_CACHE \*/")  # mariadb-dump reading a whole table for a backup
SLOW_OK_RE = re.compile(r"/\*\s*slow-ok\b")  # the code says this statement is slow on purpose


def skip_reason(entry):
    """Why an entry never counts ("" when it does): other database, admin (a person's session), expected."""
    if entry["schema"] and entry["schema"] != SCHEMA:
        return "other database"
    if entry["user"] in IGNORED_USERS:
        return "admin"
    # root on the server's own socket is somebody's shell. A routine's statements run as its definer instead
    # (root@localhost [localhost]), so those still count.
    if entry["user"] == "root" and entry["ip"] == "":
        return "admin"
    if DUMP_RE.match(entry["stmt"].lstrip()) or SLOW_OK_RE.search(entry["stmt"]):
        return "expected"
    return ""


class Parser:
    """Turns log lines into entries: dicts with ts (when it ended), query_time, lock_time, rows (examined), sent,
    affected, bytes, pages, thread, routine, user, ip, schema, stmt and skip (see skip_reason)."""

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
                    "sent": 0,
                    "affected": 0,
                    "bytes": 0,
                    "pages": 0,
                    "thread": 0,
                    "routine": "",
                    "user": "",
                    "ip": "",
                    "schema": "",
                    "stmt": "",
                }
                self.in_body = False
            m = USER_RE.match(line)
            if m:
                self.entry["user"] = m.group(1)
                self.entry["ip"] = m.group(3)
            return done
        if self.entry is None:
            return done  # the cut start of a file, or text between entries
        if not self.in_body:
            if line.startswith("#"):
                self.header(line)
                return done
            self.in_body = True
        m = TIMESTAMP_RE.match(line)
        if m:
            self.entry["ts"] = int(m.group(1))
        elif not SKIP_RE.match(line) and len(self.entry["stmt"]) < STMT_KEEP:
            self.entry["stmt"] += line[:STMT_KEEP] + "\n"
        return done

    def header(self, line):
        entry = self.entry
        m = TIMES_RE.match(line)
        if m:
            entry["query_time"] = float(m.group(1))
            entry["lock_time"] = float(m.group(2))
            entry["sent"] = int(m.group(3))
            entry["rows"] = int(m.group(4))
            return
        m = AFFECTED_RE.match(line)
        if m:
            entry["affected"] = int(m.group(1))
            entry["bytes"] = int(m.group(2))
            return
        m = THREAD_RE.match(line)
        if m:
            entry["thread"] = int(m.group(1))
            entry["schema"] = m.group(2)
            return
        m = PAGES_RE.match(line)
        if m:
            entry["pages"] = int(m.group(1))
            return
        if line.startswith("# Stored_routine: "):
            entry["routine"] = line[len("# Stored_routine: ") :].split(".")[-1].strip()

    def idle(self):
        """Nothing new in the log: an entry whose statement has been read is complete."""
        if self.entry is not None and self.in_body and self.entry["stmt"]:
            return self.finish()
        return []

    def finish(self):
        entry, self.entry, self.in_body = self.entry, None, False
        if entry is None or not entry["query_time"]:
            return []
        entry["stmt"] = entry["stmt"][:STMT_KEEP]
        entry["skip"] = skip_reason(entry)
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


def work(entry):
    """What a statement touched: the measure of its own cost, whatever the clock said. A written row costs about
    ten read ones (its indexes, the history row, the binlog), 200 bytes of result about one. Rows that are few but
    fat (loot_spawns and its ground JSON) show in the pages accessed instead: 27,000 for a read of 10,000 of them
    that takes 60 ms."""
    by_rows = entry["rows"] + entry["sent"] + 10 * entry["affected"] + entry["bytes"] // 200
    return max(by_rows, entry["pages"])


# ---------------------------------------------------------------- entries to runs

class Runs:
    """Groups entries into runs: {kind, name, ts, took, work, lock, rows, affected, skip}.

    A plain statement is a run. A stored routine (procedure, function, event) is one run however many of its
    statements were logged: each of those carries the time since the routine began, the CALL (when the server logs
    it: it does only when a plan flag of log_slow_filter was set inside) carries the whole. An event has no CALL.
    A routine's run ends with its CALL, with the next statement its connection sends, or after ROUTINE_IDLE_S.
    """

    def __init__(self):
        self.open = {}  # (thread, routine) -> run still collecting entries
        self.clock = 0  # newest log time seen

    def feed(self, entry, wall):
        out = []
        ts = entry["ts"]
        self.clock = max(self.clock, ts)
        m = None if entry["routine"] else CALL_RE.match(entry["stmt"].lstrip())
        name = entry["routine"] or (m.group(1) if m else "")
        if not name:
            out += self.close_thread(entry["thread"])  # whatever this connection ran before is over
            out.append(
                {
                    "kind": "stmt",
                    "name": shape(entry["stmt"]) or "(unknown statement)",
                    "ts": ts,
                    "took": entry["query_time"],
                    "work": work(entry),
                    "lock": entry["lock_time"],
                    "rows": entry["rows"],
                    "affected": entry["affected"],
                    "skip": entry["skip"],
                }
            )
            return out + self.expire(wall)
        key = (entry["thread"], name)
        began = ts - entry["query_time"]
        run = self.open.get(key)
        if run is not None and (abs(began - run["began"]) > START_SLACK_S or entry["query_time"] < run["took"] - 0.001):
            out.append(self.close(key))  # the same routine called again on that connection
            run = None
        if run is None:
            run = self.open[key] = {
                "kind": "routine",
                "name": name,
                "began": began,
                "ts": ts,
                "took": 0.0,
                "work": 0,
                "lock": 0.0,
                "rows": 0,
                "affected": 0,
                "skip": "",
                "inner": [0, 0, 0],  # work, rows, affected summed over its statements
            }
        run["ts"] = ts
        run["wall"] = wall
        run["took"] = max(run["took"], entry["query_time"])
        run["lock"] = max(run["lock"], entry["lock_time"])
        run["skip"] = run["skip"] or entry["skip"]
        if m:  # the CALL: its counts are the routine's, and nothing of this run (or of one it called) follows
            run["work"], run["rows"], run["affected"] = work(entry), entry["rows"], entry["affected"]
            out += self.close_thread(entry["thread"])
        else:
            inner = run["inner"]
            inner[0] += work(entry)
            inner[1] += entry["rows"]
            inner[2] += entry["affected"]
        return out + self.expire(wall)

    def close(self, key):
        run = self.open.pop(key)
        inner = run.pop("inner")
        run["work"] = max(run["work"], inner[0])
        run["rows"] = max(run["rows"], inner[1])
        run["affected"] = max(run["affected"], inner[2])
        run.pop("wall", None)
        run.pop("began", None)
        return run

    def close_thread(self, thread):
        return [self.close(key) for key in [k for k in self.open if k[0] == thread]]

    def expire(self, wall, everything=False):
        """Runs nothing more was logged of: by the log's own clock, or by ours when the log has gone quiet."""
        done = [
            key
            for key, run in self.open.items()
            if everything or self.clock - run["ts"] >= ROUTINE_IDLE_S or wall - run["wall"] >= ROUTINE_IDLE_S
        ]
        return [self.close(key) for key in done]


# ---------------------------------------------------------------- what is worth a message

def new_tracker():
    return {"shapes": {}, "stalls": [], "storm_at": 0.0, "long_at": 0.0, "eval_at": 0.0}


def title(kind, name):
    if kind == "routine":
        return "`%s` (stored routine)" % name.replace("`", "'")
    stmt = name.replace("`", "'")
    return "`%s`" % (stmt[: STMT_SHOWN - 3] + "..." if len(stmt) > STMT_SHOWN else stmt)


def fmt_s(seconds):
    return "%.2f s" % seconds if seconds < 10 else "%.0f s" % seconds


def stalled_seconds(stalls, since):
    """For how long something was waiting: the stalls' time spans from `since` on, overlaps counted once."""
    total, a, b = 0.0, None, None
    for start, end in sorted((max(s[0] - s[1], since), s[0]) for s in stalls if s[0] > since):
        if b is None or start > b:
            if b is not None:
                total += b - a
            a, b = start, end
        elif end > b:
            b = end
    return total + (b - a if b is not None else 0.0)


def count(tracker, run, now):
    """Count one run. Returns the messages it calls for right away."""
    if run["skip"] or not run["ts"]:
        return []
    ts, took = run["ts"], run["took"]
    fresh = now - ts <= FRESH_S
    if run["work"] >= HEAVY_WORK:
        g = tracker["shapes"].setdefault(
            run["kind"] + "\0" + run["name"],
            {"kind": run["kind"], "name": run["name"], "hours": {}, "reported": 0.0, "seen": 0},
        )
        g["seen"] = max(g["seen"], ts)
        hour = g["hours"].setdefault(str(ts // 3600), [0, 0.0, 0.0, 0])  # runs, seconds, worst, work
        hour[0] += 1
        hour[1] = round(hour[1] + took, 3)
        hour[2] = max(hour[2], took)
        hour[3] += run["work"]
        if took >= LONG_S and fresh and now - tracker["long_at"] >= LONG_REPEAT_S:
            tracker["long_at"] = now
            return [
                "One statement ran %s. Whatever shares its connection or needs its rows waited that long:\n%s\n"
                "   %d rows examined, %d written, %s of it waiting for a lock\n"
                "A statement that has to be slow says so in a `/* slow-ok: why */` comment."
                % (fmt_s(took), title(run["kind"], run["name"]), run["rows"], run["affected"], fmt_s(run["lock"]))
            ]
        return []
    stalls = tracker["stalls"]
    stalls.append([ts, round(took, 3), round(min(run["lock"], took), 3), run["kind"], run["name"]])
    since = ts - STORM_WINDOW_S
    while stalls and (stalls[0][0] <= since or len(stalls) > MAX_STALLS):
        stalls.pop(0)
    if fresh and now - tracker["storm_at"] >= STORM_REPEAT_S:
        stalled = stalled_seconds(stalls, since)
        if stalled >= STORM_STALLED_S:
            tracker["storm_at"] = now
            return [render_storm(stalls, stalled)]
    return []


def render_storm(stalls, stalled):
    waited = sum(s[1] for s in stalls)
    locked = sum(s[2] for s in stalls)
    names = {}
    for s in stalls:
        names[(s[3], s[4])] = names.get((s[3], s[4]), 0) + 1
    lines = [
        "The database was held up for %s of the last %d minutes: %d cheap statements (a few rows each) took "
        "over the slow threshold, the worst %s."
        % (fmt_s(stalled), round(STORM_WINDOW_S / 60), len(stalls), fmt_s(max(s[1] for s in stalls)))
    ]
    if locked >= waited / 2:
        lines.append(
            "Most of that was waiting for a lock: some other statement or session held the rows they needed "
            "(`SHOW FULL PROCESSLIST` while it lasts)."
        )
    else:
        lines.append(
            "That is the disk or the machine, not the queries: `cat /proc/pressure/io` on nasa, and look for what "
            "else is writing or short of memory."
        )
    for (kind, name), n in sorted(names.items(), key=lambda kv: -kv[1])[:3]:
        lines.append("   %dx %s" % (n, title(kind, name)))
    lines.append("Nothing more of this kind for %d h." % round(STORM_REPEAT_S / 3600))
    return "\n".join(lines)[:MESSAGE_BUDGET]


def last_day(g, now):
    """A heavy statement's (runs, seconds, worst, work) over the last HEAVY_WINDOW_H hours."""
    first = int(now // 3600) - HEAVY_WINDOW_H
    runs = seconds = worst = touched = 0
    for hour, b in g["hours"].items():
        if int(hour) > first:
            runs += b[0]
            seconds += b[1]
            worst = max(worst, b[2])
            touched += b[3]
    return runs, seconds, worst, touched


def evaluate(tracker, now):
    """Every EVAL_S: one message for the heavy statements that came due, and what is old forgotten."""
    if now - tracker["eval_at"] < EVAL_S:
        return []
    tracker["eval_at"] = now
    tracker["stalls"] = [s for s in tracker["stalls"] if s[0] > now - STORM_WINDOW_S]
    shapes = tracker["shapes"]
    first = int(now // 3600) - HEAVY_WINDOW_H
    for key in list(shapes):
        g = shapes[key]
        for hour in [h for h in g["hours"] if int(h) <= first]:
            del g["hours"][hour]
        if not g["hours"] and now - g["reported"] >= HEAVY_REPEAT_S:
            del shapes[key]
    for key in sorted(shapes, key=lambda k: shapes[k]["seen"])[: max(0, len(shapes) - MAX_SHAPES)]:
        del shapes[key]
    due = []
    for key, g in shapes.items():
        if now - g["reported"] < HEAVY_REPEAT_S or g["seen"] < now - FRESH_S:
            continue
        runs, seconds, worst, touched = last_day(g, now)
        if runs >= HEAVY_MIN_RUNS and seconds >= HEAVY_TOTAL_S:
            due.append((seconds, key, runs, worst, touched))
    if not due:
        return []
    due.sort(reverse=True)
    lines = ["Slow statements that keep running. They are expensive by what they read, so the disk is not the cause:"]
    shown = 0
    for seconds, key, runs, worst, touched in due[:MAX_SHAPES_SHOWN]:
        g = shapes[key]
        block = "%d. %s\n   %d runs in the last %d h, %s in all, %s each, %s the worst; about %d rows a run" % (
            shown + 1,
            title(g["kind"], g["name"]),
            runs,
            HEAVY_WINDOW_H,
            fmt_s(seconds),
            fmt_s(seconds / runs),
            fmt_s(worst),
            touched // runs,
        )
        if len("\n".join(lines + [block])) > MESSAGE_BUDGET - 260:
            break
        lines.append(block)
        g["reported"] = now
        shown += 1
    if not shown:
        return []
    if len(due) > shown:
        lines.append("...and %d more, in the next message." % (len(due) - shown))
    lines.append(
        "Each is reported once, then left alone for %d days. The whole picture: "
        "`python3 ops/slow-report/slow_report.py --summary` on nasa. A statement that has to be slow says so in a "
        "`/* slow-ok: why */` comment." % round(HEAVY_REPEAT_S / 86400)
    )
    return ["\n".join(lines)[:MESSAGE_BUDGET]]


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
    try:
        token = read_token()
    except (OSError, ValueError, LookupError, TypeError) as e:
        log("cannot read the bot token from %s: %s" % (RELAY_CONFIG, type(e).__name__))
        return False, 0.0
    req = urllib.request.Request(
        "https://discord.com/api/v10/channels/%s/messages" % CHANNEL,
        data=body,
        headers={"Authorization": "Bot " + token, "Content-Type": "application/json", "User-Agent": USER_AGENT},
    )
    try:
        urllib.request.urlopen(req, timeout=20).close()
        return True, 0.0
    except urllib.error.HTTPError as e:
        text = e.read().decode("utf-8", "replace")[:300]
        wait = 0.0
        if e.code == 429:
            try:
                wait = float(json.loads(text)["retry_after"])
            except (ValueError, LookupError, TypeError):
                wait = 5.0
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


def queue_message(state, text):
    state["outbox"].append({"text": text})
    while len(state["outbox"]) > MAX_BACKLOG:
        state["outbox"].pop(0)
        state["dropped"] += 1


def stop(_signum, _frame):
    raise SystemExit(0)


def run():
    state = load_state() or {}
    for old in ("digest", "window_start"):  # the per-minute digests this service posted until 2026-12-18
        state.pop(old, None)
    state["outbox"] = [m for m in state.get("outbox", []) if "entries" not in m]  # an unsent digest stays unsent
    state.setdefault("dropped", 0)
    state.setdefault("next_send", 0.0)
    state.setdefault("failures", 0)
    tracker = state.setdefault("tracker", new_tracker())
    for field, value in new_tracker().items():
        tracker.setdefault(field, value)
    follower = Follower(LOG_PATH, state.get("file"))
    parser, runs = Parser(), Runs()
    signal.signal(signal.SIGTERM, stop)
    log(
        "watching %s: a statement touching %d+ rows that costs %.0f s a day, cheap statements held up for %.0f s "
        "in %.0f s, or one statement of %.0f s"
        % (LOG_PATH, HEAVY_WORK, HEAVY_TOTAL_S, STORM_STALLED_S, STORM_WINDOW_S, LONG_S)
    )
    counted, saved_at, unsaved = 0, 0.0, False
    try:
        while True:
            now = time.time()
            chunks, rotated = follower.poll()
            entries = parser.finish() if rotated else []
            for offset, raw in chunks:
                entries += parser.feed(offset, raw)
            if not chunks:
                entries += parser.idle()
            finished = []
            for entry in entries:
                finished += runs.feed(entry, now)
            finished += runs.expire(now)
            messages = []
            for one in finished:
                counted += not one["skip"]
                messages += count(tracker, one, now)
            looked_at = tracker["eval_at"]
            messages += evaluate(tracker, now)
            if tracker["eval_at"] != looked_at and counted:
                log(
                    "%d slow runs counted since the last look, %d heavy statements known"
                    % (counted, len(tracker["shapes"]))
                )
                counted = 0
            for text in messages:
                queue_message(state, text)
            unsaved = unsaved or bool(chunks or rotated or finished)
            urgent = bool(messages)
            if state["outbox"] and now >= state["next_send"]:
                text = state["outbox"][0]["text"]
                if state["dropped"]:
                    text = "(%d earlier messages were dropped, Discord was unreachable)\n%s" % (state["dropped"], text)
                ok, wait = post(text)
                if ok:
                    state["outbox"].pop(0)
                    state["dropped"] = 0
                    state["failures"] = 0
                    state["next_send"] = now + MIN_INTERVAL_S
                    log("posted: %s" % text.split("\n", 1)[0][:120])
                elif wait:
                    state["next_send"] = now + wait + 1
                else:
                    state["failures"] += 1
                    state["next_send"] = now + min(900, 30 * 2 ** min(state["failures"], 5))
                urgent = True
            if urgent or (unsaved and now - saved_at >= SAVE_EVERY_S):
                save_state(state, follower, parser)
                saved_at, unsaved = now, False
            time.sleep(POLL_S)
    finally:
        # count what was still collecting, so the saved offset and the saved counts agree
        now = time.time()
        for one in runs.expire(now, everything=True):
            for text in count(tracker, one, now):
                queue_message(state, text)
        save_state(state, follower, parser)


# ---------------------------------------------------------------- without the service

def read_runs(path):
    """Every run in a log file, in the order they ended."""
    parser, runs, out = Parser(), Runs(), []
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rb") as fh:
        offset = 0
        while True:
            raw = fh.readline(MAX_LINE)
            if not raw:
                break
            for entry in parser.feed(offset, raw):
                out += runs.feed(entry, 0.0)
            offset += len(raw)
    for entry in parser.finish():
        out += runs.feed(entry, 0.0)
    out += runs.expire(0.0, everything=True)
    return sorted((r for r in out if r["ts"]), key=lambda r: r["ts"])


def dry_run(path):
    """Replay a file on its own clock and print each message the service would have posted."""
    tracker, posted, runs = new_tracker(), 0, read_runs(path)
    for one in runs:
        now = float(one["ts"])
        for text in count(tracker, one, now) + evaluate(tracker, now):
            posted += 1
            print("--- %s UTC\n%s\n" % (time.strftime("%Y-%m-%d %H:%M:%S", time.gmtime(now)), text))
    print("%d runs (%d never count), %d messages" % (len(runs), sum(1 for r in runs if r["skip"]), posted))


def default_files():
    folder, base = os.path.split(LOG_PATH)
    try:
        names = [n for n in os.listdir(folder) if n == base or n.startswith(base + ".")]
    except OSError:
        names = []
    return [os.path.join(folder, n) for n in sorted(names)] or [LOG_PATH]


def summary(files, days, top):
    """Per statement: what the log holds and how the reporter classes it."""
    since = time.time() - days * 86400
    groups, total = {}, 0
    for path in files:
        try:
            runs = read_runs(path)
        except OSError as e:
            print("cannot read %s: %s" % (path, e))
            continue
        for one in runs:
            if one["ts"] < since:
                continue
            total += 1
            g = groups.setdefault((one["kind"], one["name"]), {"took": [], "work": [], "last": 0, "skip": one["skip"]})
            g["took"].append(one["took"])
            g["work"].append(one["work"])
            g["last"] = max(g["last"], one["ts"])
            g["skip"] = g["skip"] and one["skip"]
    rows = []
    for (kind, name), g in groups.items():
        typical = sorted(g["work"])[len(g["work"]) // 2]
        cls = g["skip"] or ("HEAVY" if typical >= HEAVY_WORK else "stall")
        rows.append((sum(g["took"]), len(g["took"]), max(g["took"]), typical, cls, g["last"], kind, name))
    rows.sort(reverse=True)
    print(
        "%d slow runs in the last %g days, %d statements. HEAVY = expensive by what it touches: a query to fix when "
        "it also runs often. stall = cheap, it was held up (disk, memory, a lock). The other classes never count."
        % (total, days, len(rows))
    )
    print(
        "%5s %8s %7s %7s %9s  %-14s %-11s %s"
        % ("runs", "total s", "each s", "max s", "work", "class", "last seen", "statement")
    )
    for seconds, n, worst, typical, cls, last, kind, name in rows[:top]:
        print(
            "%5d %8.2f %7.3f %7.2f %9d  %-14s %-11s %s"
            % (
                n,
                seconds,
                seconds / n,
                worst,
                typical,
                cls,
                time.strftime("%m-%d %H:%M", time.gmtime(last)),
                (name if kind == "stmt" else name + " (routine)")[:120],
            )
        )
    if len(rows) > top:
        print("...%d more (--top N)" % (len(rows) - top))


def main(argv):
    if len(argv) == 2 and argv[0] == "--dry-run":
        return dry_run(argv[1])
    if argv and argv[0] == "--summary":
        days, top, files = 7.0, 40, []
        rest = argv[1:]
        while rest:
            arg = rest.pop(0)
            if arg == "--days" and rest:
                days = float(rest.pop(0))
            elif arg == "--top" and rest:
                top = int(rest.pop(0))
            else:
                files.append(arg)
        return summary(files or default_files(), days, top)
    if argv:
        print(__doc__)
        return 2
    return run()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
