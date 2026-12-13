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
slow log and posts a digest to Discord #tmp: entries are collected for 60 s after the first unreported one, grouped by
stored routine or by statement shape (literals replaced, cut short, no arguments), and sent as one message with count,
total and max time, max lock time and max rows examined per group, top 8 groups by total time. At most one message a
minute; Discord rate limits are honoured and a backlog of more than 5 digests drops the oldest (the next message
reports the count). It survives log rotation and truncation and keeps its offset in
`/var/lib/ssmta-slow-report/state.json`. `journalctl -u ssmta-slow-report` shows what it posted;
`python3 ops/slow-report/slow_report.py --dry-run FILE` prints the digests for a copied slice of the log. Lowering
`long_query_time` or a busy disk raises the volume of entries, not of messages. Details: `ops/slow-report/README.md`.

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
