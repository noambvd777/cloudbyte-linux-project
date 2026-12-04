#!/bin/bash
# Author: Noam Batat Van Dien
# Created: 2026-12-04
# Purpose: Back up /shared to a dated archive under /shared/backups.
# Usage: sudo bash backup-shared.sh

set -eo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Error: backup-shared.sh must be run as root."
    echo "Hint: sudo bash $0"
    exit 1
fi

SOURCE=/shared
BACKUP_DIR=/shared/backups
ARCHIVE="$BACKUP_DIR/cloudbyte-shared-$(date +%F).tar.gz"

cleanup() {
    if [ -f "$ARCHIVE" ]; then
        rm -f -- "$ARCHIVE" || return 1
        echo "Cleanup: removed partial archive $ARCHIVE" >&2
    fi
}

trap cleanup EXIT ERR INT

echo "Backup: archiving $SOURCE to $ARCHIVE ..."

tar -czf "$ARCHIVE" \
    --exclude="$BACKUP_DIR" \
    "$SOURCE"
trap - EXIT ERR INT
echo "Backup: complete. $(du -h "$ARCHIVE" | cut -f1) written to $ARCHIVE"
