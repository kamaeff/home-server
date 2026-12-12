# rclone with borg and cron

This service does these things:
- runs `crond` in foreground
- sends healthchecks.io pings with `curl`
- backs up `$APP_DATA` and `$FILESHARE_PATH` to the external SSD using `borg`
- uploads vaultwarden backups and borg backups to the cloud using `rclone`

Scripts for cron should be stored in `scripts/` which is mounted as read-only `/scripts`.
`crontab` is mounted as read only `/etc/crontabs/root`.


To configure rclone run from the root directory of the repo:
```bash
docker compose run --rm backups rclone-config
```

Directories containg files to be copied to the cloud are mounted as read only.


Better backup scripts are needed. 
Something that either:
- stops database containers before backing up their data (e.g. through docker-socket-proxy if I still want to keep everything dockerized)
- runs pg_dumpall or analogous command to dump databases

It's also worth looking at [immich's](https://docs.immich.app/administration/backup-and-restore) and other services documentation on backups.

Oh and also. Busybox crond sucks, it can't gracefully stop its jobs.
Some kind of init or another crond is needed.
