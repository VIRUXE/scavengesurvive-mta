# Slow query reporter

Reads MariaDB's slow log (`/var/log/mysql/scavengesurvive-slow.log`, `docs/runbooks/database-slow-queries.md`) and
posts a digest of what it finds to Discord #tmp with the discord-relay bot. Python 3 standard library only.

- Collects entries for 60 s after the first unreported one, then posts one message; never more than one message a
  minute, 429 `retry_after` honoured, failures retried with a growing pause. At most 5 digests wait for Discord; older
  ones are dropped and the next message says how many entries that was.
- Groups by shape: a stored routine and the statements it runs (and its `CALL`) are one group, the routine's own name;
  anything else is the statement with strings and numbers replaced by `?`, cut to 100 characters. Per group: count,
  total and max `Query_time`, max `Lock_time`, max `Rows_examined`. A routine's timings come from its `CALL` (the inner
  statements log cumulative times). Top 8 groups by total time, the rest counted as omitted. Arguments are never
  shown, they hold player data.
- Leaves out entries of another database than `scavengesurvive` (`SSMTA_SLOW_SCHEMA`), of the user `ops_pc`,
  `mariadb-dump`'s table reads and the vehicles resource's load of `vehicle_spawn_poses` (`ignored()` in the script).
- Follows the log by name: starts at the end of the file on its very first start, keeps its offset (and unposted
  entries) in `/var/lib/ssmta-slow-report/state.json`, reads the rest of the old file when the inode changes
  (logrotate, `FLUSH SLOW LOGS`), starts over when the file shrinks.
- The bot token is read from `/gta/sa/mta/servers/scavengesurvive/discord-relay/config.json` (`bots[0].token`) at each
  post and never logged, so the service runs as `mta` with `SupplementaryGroups=mysql` for the log.

## Install (nasa)
1. Copy `slow_report.py` and `ssmta-slow-report.service` to `ops/slow-report/` in the live clone (cf-purge and the
   translator run from there too), `cp ssmta-slow-report.service /etc/systemd/system/`.
2. `systemctl daemon-reload && systemctl enable --now ssmta-slow-report`. Logs: `journalctl -u ssmta-slow-report`.
3. Env overrides (optional, `Environment=` in a drop-in): `SSMTA_SLOW_CHANNEL`, `SSMTA_SLOW_WINDOW_S`,
   `SSMTA_SLOW_MIN_INTERVAL_S`, `SSMTA_SLOW_LOG`, `SSMTA_SLOW_STATE`, `SSMTA_SLOW_RELAY_CONFIG`.

## Check a log without posting
`python3 slow_report.py --dry-run FILE` parses FILE from its start and prints the digests it would post, one per 60 s
window. Copy a slice of the log to a scratch directory for it and delete it afterwards (it holds player data).
