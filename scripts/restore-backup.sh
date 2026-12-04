#!/bin/bash
# CloudByte interactive backup restore.
# Author: Noam Batat Van Dien
# Created: 2026-12-04
# Purpose: Restore a selected archive from /shared/backups.
# Usage: sudo bash /host/scripts/restore-backup.sh

set -eo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Run with sudo to access /shared/backups." >&2
    exit 1
fi

BACKUP_DIR=/shared/backups

shopt -s nullglob
archives=("$BACKUP_DIR"/cloudbyte-shared-*.tar.gz)

if [ "${#archives[@]}" -eq 0 ]; then
    echo "No backup archives found in $BACKUP_DIR." >&2
    exit 1
fi

echo "Available backups:"
PS3="Pick a number (or Ctrl-D to cancel): "
ARCHIVE=""

select ARCHIVE in "${archives[@]}"; do
    if [ -n "$ARCHIVE" ]; then
        break
    fi
    echo "Not a valid choice. Try again."
done

if [ -z "$ARCHIVE" ]; then
    echo "Cancelled."
    exit 0
fi

DEFAULT_PATH="/tmp/restore-$(date +%F-%H%M%S)"

if ! read -rp "Extract path [default: $DEFAULT_PATH]: " EXTRACT_DIR; then
    echo "Cancelled."
    exit 0
fi

EXTRACT_DIR=$(realpath -m -- "${EXTRACT_DIR:-$DEFAULT_PATH}")

case "$EXTRACT_DIR" in
    /shared|/shared/*)
        echo "Refusing to extract into /shared. That's the live data." >&2
        exit 1
        ;;
esac

if [ -e "$EXTRACT_DIR" ]; then
    echo "Choose a new directory. This path already exists: $EXTRACT_DIR" >&2
    exit 1
fi

confirm() {
    local reply
    read -rp "$1 [y/N] " reply || return 1
    case "$reply" in
        y|Y|yes|Yes) return 0 ;;
        *) return 1 ;;
    esac
}

if ! confirm "Extract $ARCHIVE to $EXTRACT_DIR?"; then
    echo "Cancelled."
    exit 0
fi

mkdir -m 700 -- "$EXTRACT_DIR"

cleanup() {
    if rm -rf -- "$EXTRACT_DIR"; then
        echo "Cleanup: removed partial extract $EXTRACT_DIR" >&2
    fi
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

tar -xzf "$ARCHIVE" -C "$EXTRACT_DIR"

trap - EXIT INT TERM
echo "Restored to $EXTRACT_DIR"
