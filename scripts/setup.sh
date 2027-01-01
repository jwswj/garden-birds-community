#!/bin/sh
set -eu
umask 077
directory="$HOME/.config/garden-birds"
mkdir -p "$directory"
file="$directory/viewer.env"
if [ -e "$file" ] || [ -L "$file" ]; then
    echo 'Existing viewer settings left unchanged.'
    exit 0
fi
key=$(openssl rand -hex 32)
set -C
{
    printf 'GARDEN_VIEWER_KEY=%s\n' "$key"
    printf 'GARDEN_TZ=UTC\n'
    printf '# BIRDNET_ORIGIN=https://detector.example.org\n'
} > "$file"
echo 'Created ~/.config/garden-birds/viewer.env. Set the garden time zone before starting Compose.'
