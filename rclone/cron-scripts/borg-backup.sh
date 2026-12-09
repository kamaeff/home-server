#!/bin/sh

echo 'Running borg backup upload'
if [ "$CRON_SCRIPT_RUN_AT_STARTUP" = "1" ]; then
    echo 'borg-backup upload runs only by cron schedule'
    echo 'skipping since CRON_SCRIPT_RUN_AT_STARTUP=1'
    exit 0
fi

echo 'Encrypting borg config'
mkdir -p /tmp/borg || exit 1
if ! gpg --batch --no-options --no-tty --yes --symmetric --passphrase "$BORG_ENCRYPTION_PASSPHRASE" -o /tmp/borg/config.gpg /borg/config; then
    echo 'Failed to ecnrypt borg config. Aborting' >&2
    exit 1
fi
gpgconf --kill gpg-agent
echo 'Syncing encrypted borg config'
if ! rclone copyto -v /tmp/borg/config.gpg yandex:/rclone/borg/config.gpg; then
    echo 'Failed to sync borg encrypted config to the cloud. Aborting' >&2
    exit 1
fi

rm /tmp/borg/config.gpg || exit 1


echo 'Syncing the rest of borg repo'
if ! rclone sync --exclude /config --exclude /config.gpg -v /borg yandex:/rclone/borg; then
    echo 'Failed to sync borg backups to the cloud. Aborting' >&2
    exit 1
fi


echo 'Pinging healthchecks.io'
curl -m 10 --retry 5 "${HEALTHCHECKS_URL_RCLONE_BORG_BACKUP}"
