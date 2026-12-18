# Capture slow database queries

On nasa, enabled 2026-11-04 in `/etc/mysql/mariadb.conf.d/99-scavengesurvive-slow.cnf`:

```ini
[mariadb]
slow_query_log = ON
slow_query_log_file = /var/log/mysql/scavengesurvive-slow.log
long_query_time = 0.05
log_output = FILE
log_slow_verbosity = query_plan,explain,engine
log_slow_max_query_length = 4096
log_slow_disabled_statements =
log_slow_rate_limit = 1
min_examined_row_limit = 0
```

The same settings were applied globally without restarting MariaDB. A fresh connection's 75 ms
`SELECT SLEEP` was recorded with execution time, lock time, rows examined and EXPLAIN output.
MariaDB's configuration parser accepted the file. Existing `/etc/logrotate.d/mariadb` covers this
path (verified with logrotate's debug mode).

Session settings are inherited on connection creation. Game connections already open at activation
retain their previous settings until they reconnect. No connections were killed and no game resources
were restarted. Allow the next scheduled server restart to establish full gameplay capture; enabling
the global flag alone does not prove existing sessions are recording at 50 ms.

After representative gameplay with new connections:

```sh
sudo mariadb-dumpslow -s t -t 20 /var/log/mysql/scavengesurvive-slow.log
sudo mariadb-dumpslow -s c -t 20 /var/log/mysql/scavengesurvive-slow.log
```

Inspect frequent expensive statements, rows examined and query plans before proposing indexes. Calls
and their inner statements can both appear: do not add their timings together. Game `db.callFinished`
timings include the shared MTA queue wait; SQL log timings help distinguish database work from that wait.
The log may include query arguments, so keep its mysql-only permissions and avoid publishing raw records.

To disable capture immediately, run `SET GLOBAL slow_query_log=OFF;` and remove the config file to keep
it disabled on the next restart. Existing sessions with their own enabled setting may also require
reconnection. Performance Schema remains disabled; this capture uses the file log.

## Slow query reporter

`ssmta-slow-report` (source in `ops/slow-report/`, runs on nasa as `mta` with `SupplementaryGroups=mysql`) follows the
slow log and posts to Discord #tmp only what somebody can act on. Since 2026-12-18 it no longer sends a digest of
everything in the log: on this disk about one small synced write in a hundred takes 30 ms or more, so most entries
are stalls, not slow queries. It tells the two apart by what a statement touched (rows examined, sent and written,
pages accessed), never by how long it took, and posts in three cases:

1. a statement that is expensive in itself and keeps running (5 s in all within a day, over 3 runs or more): once,
   then nothing about that statement for a week;
2. the database being held up: cheap statements were waiting for 15 s or more of the last 10 minutes (see the next
   section for what to check): once a day at most;
3. one expensive statement that ran 10 s or more: once a day at most.

A statement that is slow on purpose says so in a `/* slow-ok: why */` comment right after its first keyword and is
never reported; neither are other databases, the ops PC, `mariadb-dump`, or a root session on the server's socket.

`journalctl -u ssmta-slow-report` shows what it posted. The whole picture, per statement and with its class, is
`python3 ops/slow-report/slow_report.py --summary [--days N]` as root on nasa (statements are normalised, so the
output can be shared); `--dry-run FILE` prints the messages the service would have posted for a copy of the log.
Thresholds are environment variables. Details: `ops/slow-report/README.md`.

The server logs a routine's `CALL` only when one of the plan flags in `log_slow_filter` (its default list) was set
inside the routine, so a slow `vehicle_flush` often shows as its `COMMIT` and final `SELECT` alone. The reporter
rebuilds the run from those.

It leaves out what is not the game's or is expected to be slow: statements of other databases on the server, the
ops PC's own queries (user `ops_pc`), `mariadb-dump` reading a table for a backup, and the vehicles resource loading
all of `vehicle_spawn_poses` at its start. The slow log itself still holds them.

## When many unrelated statements are slow at once

Single-row writes and commits that take hundreds of milliseconds, in bursts, are the disk and not the queries: on
2026-12-12 a torrent client and a service logging at debug level were writing to the same SSD, and every commit's log
flush queued behind them. Check `cat /proc/pressure/io` on nasa (`full avg10` should stay in single digits) and what is
writing before touching a query. The InnoDB buffer pool is 512 MB since that day
(`/etc/mysql/mariadb.conf.d/91-scavengesurvive-innodb.cnf`; the default 128 MB was smaller than the data).

Since 2026-12-13 a commit does no disk work at all: `innodb_flush_log_at_trx_commit = 0` in the same file, so the redo
log is written and flushed once a second in the background. The disk is a nearly full QLC SSD (Samsung 870 QVO, 96 %
used, 30 to 50 MB/s under sustained writes) shared with every other service on nasa; with the default (1) every commit
waited about 250 ms for its flush, and seconds while a backup or an unpacking archive was writing. Measured with 250
single-row commits during a 1.2 GB write to the same disk: 36 over 50 ms with `2` (write at commit, flush each second:
the write itself queues behind ext4's journal), 3 with `0`. The price: a crash of mariadbd or of the machine can lose
the last second of commits, on every database of the server. `SET GLOBAL innodb_flush_log_at_trx_commit = 1` and the
config line put the old behaviour back.

MariaDB never swaps since the same day (`systemctl set-property mariadb.service MemorySwapMax=0 MemoryLow=1G`, kept in
`/etc/systemd/system.control/mariadb.service.d/`): the swap is on that disk too, and part of mariadbd had been swapped
out while other services filled the memory. `grep VmSwap /proc/$(pidof mariadbd)/status` should say 0 kB.

What still gets through under heavy disk load is a statement that has to read or extend a data file (a page not in the
buffer pool, a table growing): rare, and no setting removes it. Free space on the disk and fewer writers do.

Measured 2026-12-18 on a quiet server: a 4 KiB write plus `fdatasync` on that disk (Samsung 870 QVO, QLC, 98% full)
takes 2 to 4 ms typically, 30 ms or more one time in a hundred and over 100 ms about one time in a thousand (measured
twice); the slow log has single statements held for over a second twice in a week. MariaDB waits on nothing of its own
(`Innodb_log_waits`, `Innodb_buffer_pool_wait_free` and the row lock waits were all 0 after 15 hours, 61% of the
buffer pool free, 3 s of CPU pressure against 79 s of IO pressure in
`/sys/fs/cgroup/system.slice/mariadb.service/*.pressure`), so there is no setting left to turn: the cure is on the
disk's side (free space on it, no bulk writers beside the database, a better drive).
