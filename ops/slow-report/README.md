# Slow query reporter

Reads MariaDB's slow log (`/var/log/mysql/scavengesurvive-slow.log`, `docs/runbooks/database-slow-queries.md`) and
tells Discord #tmp, with the discord-relay bot, about the slow queries somebody can act on. Python 3 standard library
only.

The log keeps everything over 50 ms. Most of that is not a query's fault: on nasa's disk (a QLC SATA SSD) about one
small synced write in a hundred takes 30 ms or more and one in a thousand over 100 ms, so any statement that writes
lands in the log now and then. Until 2026-12-18 every entry went to Discord in a digest per minute (about 150 messages
on a bad day); now a message means there is something to do.

## What it posts

Whether a statement's time is its own doing is read from what it touched, never from the clock:
`work = rows examined + rows sent + 10 x rows written + bytes sent / 200`, or the InnoDB pages it accessed when that
is more (few rows, but fat ones). 20,000 or more is **heavy** (a scan of `items` is 190,000); anything below was held
up, a **stall**. A stored routine's statements and its `CALL` are one run.

1. **A heavy statement that keeps running**: 5 s in all within 24 h, over 3 runs or more. A query to fix. Reported
   once, then left alone for 7 days (if it is still there then, it is reported again).
2. **The database being held up**: cheap statements were waiting for 15 s or more of the last 10 minutes (overlapping
   waits count once, so this does not grow with the number of players). The disk, the machine or a lock; the message
   says which it looks like and names the statements hit most. Once a day at most.
3. **One heavy statement of 10 s or more.** Once a day at most.

On the log of 2026-12-12 to 12-18 that is 4 messages where the digests were about 360: one for 2026-12-12, when
other programs were writing heavily to the same disk, and three statements (two were then rewritten, the third is a
start-up read that now carries the comment below).

Never posted: a heavy statement that runs now and then (a start-up read, a staff command), a stall here and there,
other databases, the ops PC (`ops_pc`), `mariadb-dump`, a session on the server's own socket as root (somebody's shell;
a routine's statements run as its definer, `root@localhost [localhost]`, and do count), and any statement carrying a
**`/* slow-ok: why */`** comment.

## Marking a statement that is slow on purpose

Put the comment right after the first keyword, with the reason:

```lua
db.query("SELECT /* slow-ok: every spawn pose, once per start */ spawn_id, model FROM vehicle_spawn_poses", ...)
```

No question mark inside the comment (MTA's `dbQuery` takes every `?` for a placeholder). Inside a stored routine the
comment marks the whole routine's run; apply the routine with `mariadb --comments` or the comment is stripped. Marked
so far: the two start-up reads of `vehicles` (spawn poses, removed pairs), staff `/itemstats` (both statements), the
staff map's loot timeline.

## Looking at the log yourself

```sh
python3 ops/slow-report/slow_report.py --summary              # last 7 days, per statement, as root on nasa
python3 ops/slow-report/slow_report.py --summary --days 1 --top 80
python3 ops/slow-report/slow_report.py --dry-run FILE          # the messages the service would have posted
```

`--summary` prints runs, total and average time, the work measure and the class (`HEAVY`, `stall`, or why it never
counts) for each statement, most expensive first; statements are normalised (literals become `?`), so its output can
be pasted. `--dry-run` replays a file on its own clock. The raw log holds query arguments (player data): copy slices
of it only to a scratch directory and delete them afterwards.

A session of your own that should stay out of the log altogether: `SET SESSION long_query_time = 600;` first.

## How it works

- Follows the log by name: starts at the end of the file on its very first start, keeps its offset, what it has
  counted and any unsent message in `/var/lib/ssmta-slow-report/state.json` (rewritten at most every 30 s), reads the
  rest of the old file when the inode changes (logrotate, `FLUSH SLOW LOGS`), starts over when the file shrinks.
- Statements are shown normalised and cut to 160 characters; arguments never leave the machine.
- Never more than one message a minute, 429 `retry_after` honoured, failures retried with a growing pause; at most 5
  messages wait for Discord.
- The server logs a routine's `CALL` only when a plan flag of `log_slow_filter` was set inside it, so a routine's run
  is rebuilt from its statements (each carries the time since the routine began) and closed by the `CALL`, by the
  connection's next statement, or after 15 s.
- The bot token is read from `/gta/sa/mta/servers/scavengesurvive/discord-relay/config.json` (`bots[0].token`) at each
  post and never logged, so the service runs as `mta` with `SupplementaryGroups=mysql` for the log.

## Install (nasa)

1. `slow_report.py` runs from `ops/slow-report/` in the live clone (cf-purge and the translator run from there too);
   `cp ssmta-slow-report.service /etc/systemd/system/`.
2. `systemctl daemon-reload && systemctl enable --now ssmta-slow-report`. Logs: `journalctl -u ssmta-slow-report`
   (every message posted, and every 10 minutes with activity how many slow runs were counted).
3. After editing `slow_report.py`: `systemctl restart ssmta-slow-report` (it saves its state on the way out).

## Tuning

`Environment=` lines in a drop-in (`systemctl edit ssmta-slow-report`), all prefixed `SSMTA_SLOW_`:

| Variable | Default | Meaning |
| --- | --- | --- |
| `HEAVY_WORK` | 20000 | work from which a run is heavy |
| `HEAVY_TOTAL_S` | 5 | seconds within 24 h that make a heavy statement a finding |
| `HEAVY_REPEAT_S` | 604800 | quiet time after a statement was reported |
| `STORM_STALLED_S` | 15 | seconds of waiting within the window that make a hold-up (a huge value turns case 2 off) |
| `STORM_WINDOW_S` | 600 | that window |
| `STORM_REPEAT_S` | 86400 | quiet time after a hold-up was reported |
| `LONG_S` | 10 | a single heavy statement this long is reported |
| `LONG_REPEAT_S` | 86400 | quiet time after one was |
| `CHANNEL`, `LOG`, `STATE`, `RELAY_CONFIG`, `SCHEMA`, `MIN_INTERVAL_S`, `POLL_S` | | where to read and post |

The normal days of 2026-12-14 to 12-18 had at most 2.4 s of waiting in any 10 minutes; the two bad days 35 s and 17 s.
