# MariaDB replica on juniper

**When:** checking that the offsite copy of `scavengesurvive` is current, reseeding it after it broke or fell behind
the binlog, or recovering the game database after production (nasa) is lost. Since 2026-12-13 juniper keeps a live
replica of `scavengesurvive`, history rows of `items`, `accounts` and `bans` included. It is a disaster-recovery copy,
not a server to run the game against, and not a backup against mistakes: a bad `DELETE` on nasa reaches juniper within
a second (use the system-versioned history or a dump for that, `backup-restore.md`).

## What runs where

| Host | Piece | Name |
| --- | --- | --- |
| nasa | binlog, only `scavengesurvive`, ROW format | `/etc/mysql/mariadb.conf.d/92-scavengesurvive-binlog.cnf`, files `/var/lib/mysql/mariadb-bin.*` |
| nasa | replication account, `REPLICATION SLAVE` only | `ssmta_repl@127.0.0.1` |
| nasa | reverse SSH tunnel, juniper `127.0.0.1:3316` to nasa `127.0.0.1:3306` | `ssmta-replica-tunnel.service`, key `/root/.ssh/ssmta_replica_ed25519` |
| juniper | tunnel login, `nologin` shell, key limited to `permitlisten="127.0.0.1:3316"` | user `ssmta-replica`, `/var/lib/ssmta-replica/.ssh/authorized_keys` |
| juniper | the replica: a named connection in juniper's own MariaDB 13.2.0 (shared with its other sites) | connection `ssmta`, `/etc/mysql/mariadb.conf.d/70-ssmta-replica.cnf` (`server_id = 2`, `ssmta.replicate_do_db = scavengesurvive`) |
| both | the replication password, root only (0600) | `/root/.ssmta-replica-password` |

nasa sits behind NAT, so nasa dials out to juniper. MariaDB on nasa stays bound to 127.0.0.1. Binlog retention: 10
days or 4 GB in all, whichever comes first (`max_binlog_total_size`); purging does not wait for the replica
(`slave_connections_needed_for_purge = 0`). 128 MB files. About 18 MB/h with 3 players (2026-12-13).

On juniper the `scavengesurvive` events are `SLAVESIDE_DISABLED`, so its event scheduler (on for its other
databases) never runs them; events created later on nasa arrive disabled the same way. Triggers do not fire on the
replica (`slave_run_triggers_for_rbr = NO`): their row changes come from nasa's binlog.

## Check status

- nasa: `systemctl status ssmta-replica-tunnel`; `mariadb -u root -e "SHOW MASTER STATUS; SHOW BINARY LOGS"`.
- juniper: `ssh juniper 'mariadb -u root -e "SHOW SLAVE \"ssmta\" STATUS\G"'`: `Slave_IO_Running` and
  `Slave_SQL_Running` both `Yes`, `Seconds_Behind_Master` near 0, `Last_IO_Error` and `Last_SQL_Error` empty.
- Position: `SELECT @@gtid_binlog_pos` on nasa against `SELECT @@gtid_slave_pos` on juniper (domain 0, server 1).
- No enabled events on the replica: `SELECT event_name, status FROM information_schema.events WHERE
  event_schema = 'scavengesurvive'` on juniper shows only `SLAVESIDE_DISABLED`.

A network drop leaves a stale session holding `127.0.0.1:3316` on juniper (its sshd has no `ClientAliveInterval`).
The tunnel then fails with `remote port forwarding failed` and retries every 10 s until TCP keepalive drops the old
session. Replication retries every 10 s (100000 times, ~11 days) and catches up by itself. To hurry it:
`ssh juniper 'pkill -u ssmta-replica'`.

## Rules for work on nasa

- DDL, and `CREATE`/`ALTER`/`DROP` of procedures, functions, triggers and events, run with `scavengesurvive` as the
  default database (`mariadb -u root scavengesurvive …`, the `tools.sqltool --db scavengesurvive` commands). The
  binlog filters statements by the default database (`binlog_do_db`), so `ALTER TABLE scavengesurvive.items …` run
  from no database is not logged. The replica keeps the old table and stops with an SQL error at the next row
  event. Fix: run the same DDL on juniper, then `START SLAVE 'ssmta'`.
- Users and grants live in `mysql` and do not replicate.
- `log_bin_trust_function_creators = 1` lets `ssmta` create functions and triggers with the binlog on.

## Reseed

When the replica stopped on an error that cannot be fixed by hand, or nasa purged binlogs it still needed (IO error
1236). The scheduler pause below must not cover the next run of juniper's own events (`SELECT event_schema,
event_name, last_executed, interval_value, interval_field FROM information_schema.events WHERE status = 'ENABLED'`;
`oportobus_portal.purge_expired_cache` runs at :05 every hour).

1. juniper: `STOP SLAVE 'ssmta'; RESET SLAVE 'ssmta' ALL; SET GLOBAL event_scheduler = OFF; DROP DATABASE
   scavengesurvive;`. Its disk is near full: dropping first frees the space the import needs (~420 MB).
2. nasa, as root:
   `/opt/mariadb/bin/mariadb-dump -u root --single-transaction --gtid --master-data=2 --dump-history --routines
   --triggers --events --hex-blob --databases scavengesurvive | tee >(tail -c 3000 > /root/seed-tail.sql) | zstd -3 -q
   -c | ssh juniper 'zstd -d -q -c | /opt/mariadb-13.2/bin/mariadb -u root'` (45 s on 2026-12-13). The dump takes no
   global lock: it reads the GTID from the consistent snapshot. History goes in through
   `system_versioning_insert_history`. The GTID to start from is the `-- SET GLOBAL gtid_slave_pos='0-1-N'` line in
   `/root/seed-tail.sql`.
3. juniper, at once: `ALTER EVENT scavengesurvive.<name> DISABLE ON SLAVE` for every event in
   `information_schema.events` of `scavengesurvive`.
4. juniper, with the password from `/root/.ssmta-replica-password` (keep it out of shell history and output):
   `SET GLOBAL gtid_slave_pos = '0-1-N'; CHANGE MASTER 'ssmta' TO MASTER_HOST = '127.0.0.1', MASTER_PORT = 3316,
   MASTER_USER = 'ssmta_repl', MASTER_PASSWORD = '…', MASTER_USE_GTID = slave_pos, MASTER_CONNECT_RETRY = 10;
   SET GLOBAL ssmta.replicate_do_db = 'scavengesurvive'; START SLAVE 'ssmta';` (the filter needs the connection to
   exist first).
5. Check no `scavengesurvive` event is `ENABLED`, then `SET GLOBAL event_scheduler = ON`. Check status as above.

## Recover from the replica

1. juniper: `STOP SLAVE 'ssmta'`, so nothing changes while you copy.
2. Dump it straight to the new primary (juniper has no room for a file):
   `ssh juniper '/opt/mariadb-13.2/bin/mariadb-dump -u root --single-transaction --dump-history --routines --triggers
   --events --hex-blob --databases scavengesurvive' | mariadb -u root` on the new host.
3. On the new primary: `python -m tools.sqltool --db scavengesurvive apply` puts back every procedure, trigger and
   event from `sql/schema.sql` with its proper definer and turns the events back on (`SHOW EVENTS` lists them
   `ENABLED`). Create the `ssmta`, `ssmta_mailer` and `ssmta_ro` users and their grants again (passwords from
   `server-config/local.settings.xml` and the ops services' config). `SELECT @@event_scheduler` must be `ON`.
4. What is missing: whatever nasa committed after the last GTID juniper received. With `sync_binlog = 0` and
   `innodb_flush_log_at_trx_commit = 0`, a power loss on nasa can also lose up to about a second that juniper
   already has.

## Known risks

- The replica's history timestamps can differ in one case. A delete on nasa that cascades through a foreign key
  (deleting a container deletes its `items`) is logged as the parent row only. juniper runs the cascade itself and
  stamps those `items` history rows with the event's whole second plus a counter (`23:17:12.000003` where nasa has
  `23:17:12.778293`). The row contents match; every other history row carries nasa's exact `row_start`/`row_end`.
- nasa runs 13.2.1 and juniper 13.2.0. Newer primary to older replica is not officially supported, though it works
  within one series. Upgrade juniper before nasa moves to a new series.
- juniper's disk is 97% full (2.6 GB free after the seed). If it fills, the replica stalls along with juniper's
  other sites. Relay logs (`mysqld-relay-bin-ssmta.*`) stay small and are purged once applied.
- The replica is writable (juniper's other apps need `read_only` off). Nothing may write to `scavengesurvive` there.
- MariaDB keeps the replication password in plain text in juniper's `/var/lib/mysql/master-ssmta.info` (mysql-owned).
  To change it: `ALTER USER` on nasa, the two password files, then `STOP SLAVE 'ssmta'; CHANGE MASTER 'ssmta' TO
  MASTER_PASSWORD = '…'; START SLAVE 'ssmta'` on juniper.
- A replica offline longer than the binlog retention (10 days or 4 GB, sooner with more players) cannot catch up:
  reseed.

## Rollback (remove the replica)

juniper: `STOP SLAVE 'ssmta'; RESET SLAVE 'ssmta' ALL; DROP DATABASE scavengesurvive;`, delete
`70-ssmta-replica.cnf`, `userdel -r ssmta-replica`. nasa: `systemctl disable --now ssmta-replica-tunnel`, delete the
unit and key, `DROP USER 'ssmta_repl'@'127.0.0.1'`. Turning the binlog off needs a MariaDB restart: delete
`92-scavengesurvive-binlog.cnf`, warn players, `systemctl restart mariadb` (`upgrade-mariadb.md` step 5).

## Escalation

Repository owner: the database servers, juniper's other services and the replication account.
