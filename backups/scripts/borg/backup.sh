#!/bin/sh

archive_prefix=
if [ "$1" = 'pin' ]; then
    archive_prefix='pin'
fi
if [ -n "$archive_prefix" ]; then
    archive_prefix="${archive_prefix}-"
    echo "Running $0 with archive_prefix=$archive_prefix"
fi

set -e
repo='/borg/home-server'
# list files to be able to redownload easily obtainable stuff without backing up the stuff itself
tree /fileshare > /fileshare/.borg/.fileshare-tree || echo 'Failed to save fileshare tree; continuing anyway' >&2

borg create -v --stats "$repo::${archive_prefix}app-data-{utcnow}" \
    --exclude='/app-data/vw' \
    --exclude='/app-data/borg/cache' \
    --exclude='/app-data/transmission' \
    --exclude='/app-data/flood' \
    --exclude='/app-data/picard' \
    --exclude='/app-data/slskd' \
    --exclude='/app-data/caddy' \
    --exclude='/app-data/copyparty' \
    --exclude='/app-data/navidrome-octo-fiesta' \
    --exclude='/app-data/immich/model-cache' \
    --exclude='/app-data/immich/postgres' \
    --exclude='/app-data/immich/library/encoded-video' \
    --exclude='/app-data/immich/library/thumbs' \
    --exclude='/app-data/navidrome/cache' \
    --exclude='/app-data/explo' \
    --exclude='/app-data/photon' \
    --exclude='/app-data/arpeggi-tmp-navidrome' \
    -- /app-data

[ -n "${FILESHARE_SUBPATH_1}" ]
[ -n "${FILESHARE_SUBPATH_2}" ]

borg create -v --stats "$repo::${archive_prefix}fileshare-{utcnow}" \
    --exclude="/fileshare/${FILESHARE_SUBPATH_1}/downloads" \
    --exclude="/fileshare/${FILESHARE_SUBPATH_1}/games" \
    --exclude="/fileshare/${FILESHARE_SUBPATH_1}/music/staging" \
    --exclude="/fileshare/${FILESHARE_SUBPATH_1}/music/explore" \
    --exclude="/fileshare/${FILESHARE_SUBPATH_2}/ФИЛЬМЫ И СЕРИАЛЫ/" \
    --exclude="/fileshare/public/ps4/linux/distro" \
    --exclude="/fileshare/share/android-rom" \
    -- /fileshare

borg create -v --stats "$repo::${archive_prefix}git-repo-with-envs-{utcnow}" \
    -- /git-repo-with-envs

borg prune -v --stats --list --keep-daily=7 --keep-weekly=4 --keep-monthly=3 --glob-archives="$archive_prefix"'app-data-*' "$repo"
borg prune -v --stats --list --keep-daily=7 --keep-weekly=4 --keep-monthly=3 --glob-archives="$archive_prefix"'fileshare-*' "$repo"
borg prune -v --stats --list --keep-daily=7 --keep-weekly=4 --keep-monthly=3 --glob-archives="$archive_prefix"'git-repo-with-envs-*' "$repo"
