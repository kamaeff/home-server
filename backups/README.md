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


Better backup scripts are needed. 
Something that either:
- stops database containers before backing up their data (e.g. through docker-socket-proxy if I still want to keep everything dockerized)
- runs pg_dumpall or analogous command to dump databases

It's also worth looking at [immich's](https://docs.immich.app/administration/backup-and-restore) and other services documentation on backups.

Oh and also. Busybox crond sucks, it can't gracefully stop its jobs.
Some kind of init or another crond is needed.


## files and dirs

- `build/entrypoint` – docker entrypoint script
- `build/run-job` – runner for jobs; runs jobs with exclusive locks and can ping https://healthchecks.io
- `crontab`, `scripts/` – mounted instead of being included into image so updating scripts doesn't require rebuilding an entire image
- `scripts/commands` – commands available for one-shot runs; e.g. `docker compose run --rm backups borg-pin` runs `sh commands/borg-pin`
- `scripts/on-start.sh` – runs on container start

## `run-job` usage
`run-job [--ping=HEALTHCHECKS_IO_UUID] [--lock=LOCK_NAME] [--nostartping] [--nofailping] [--args=CMD_ARGS] CMD`

All the options starting with `--` should come before `CMD`, otherwise they won't take effect.

- `CMD` – command to run. Can be:
  - arbitrary shell commands (runs with `sh -c CMD`)
  - path to an executable file (runs `CMD` directly)
  - path to a shell script file (runs with `sh CMD`)
- `CMDARGS` – a string containing command line arguments to the CMD; it's split into separate arguments by xargs, please don't screw up whitespaces and quotes; example: `--args='-o1 -o2 -o3 arg1 "argument number two"'`, `--args='"a single argument with spaces"'`
- `HEALTHCHECKS_IO_UUID` – UUID of https://healchecks.io healthcheck to ping on start, success and failure of a job; no pings happen if unspecified
- `LOCK_NAME` – custom name for the exclusive lock for this run; sha-256 hash of `CMD` is used if `--lock=LOCK_NAME` isn't provided
- `--nostartping` – don't send `/start` ping to https://healchecks.io, only send status code pings
- `--nofailping` – don't send explicit `fail` pings for failed tasks (exit code != 0)
