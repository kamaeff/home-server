#!/bin/sh

set -e

archive_prefix="$1"
run-job --ping="$HC_BORG_BACKUP_LOCAL" --args="'$archive_prefix'" /scripts/borg/backup.sh
run-job --ping="$HC_RCLONE_UPLOAD_BORG" /scripts/borg/upload.sh
