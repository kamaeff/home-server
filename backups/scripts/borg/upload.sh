#!/bin/sh

borg_repo='/borg/home-server'
remote_dir='yandex:/rclone/borg'

die() {
    echo "$*"
    exit 1
}

echo 'Running borg backup upload'


echo 'Encrypting borg config'
tmp_dir="$(mktemp -d)" ||
    die "Failed to create temporary directory"

gpg --batch --no-options --no-tty --yes \
    --symmetric --passphrase "$BORG_CONFIG_ENCRYPTION_PASSPHRASE" \
    -o "$tmp_dir/config.gpg" "$borg_repo/config" ||
        die 'Failed to ecnrypt borg config. Aborting'

gpgconf --kill gpg-agent

echo 'Uploading encrypted borg config'
rclone copyto -v "$tmp_dir/config.gpg" "$remote_dir/config.gpg" ||
    die 'Failed to sync borg encrypted config to the cloud. Aborting'

rm -r "$tmp_dir"


echo 'Syncing the rest of borg repo'
rclone sync --exclude /config --exclude /config.gpg -v "$borg_repo" "$remote_dir" ||
    die 'Failed to sync borg backups to the cloud. Aborting'
