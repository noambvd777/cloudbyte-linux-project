#!/usr/bin/env bash
set -eo pipefail
# Author: Noam Batat Van Dien
# Created: 2026-12-04
# Purpose: Remove old backup archives from /shared/backups.
# Usage: sudo bash scripts/cleanup-backups.sh
#        sudo bash scripts/cleanup-backups.sh --preview

if [ "$EUID" -ne 0 ]; then
    echo "Error: cleanup-backups.sh must run as root." >&2
    echo "Hint: sudo bash scripts/cleanup-backups.sh" >&2
    exit 1
fi

BACKUP_DIR=/shared/backups
RETENTION_DAYS=7
PREVIEW=false

while [ "$#" -gt 0 ]; do
    case "$1" in
        --preview)
            PREVIEW=true
            shift
            ;;
        -h|--help)
            echo "Usage: sudo /host/scripts/cleanup-backups.sh [--preview]"
            exit 0
            ;;
        *)
            echo "Error: unknown argument '$1'" >&2
            echo "Hint: sudo /host/scripts/cleanup-backups.sh --help" >&2
            exit 2
            ;;
    esac
done

if [ "$PREVIEW" = true ]; then
    echo "Preview: archives that would be removed:"
    find "$BACKUP_DIR" -type f -name '*.tar.gz' -mtime +"$RETENTION_DAYS" -print
    count=$(find "$BACKUP_DIR" -type f -name '*.tar.gz' -mtime +"$RETENTION_DAYS" -printf '.' | wc -c)
    echo "Preview: would remove $count archive(s)."
else
    count=$(find "$BACKUP_DIR" -type f -name '*.tar.gz' -mtime +"$RETENTION_DAYS" -delete -printf '.' | wc -c)
    echo "Cleanup: removed $count archive(s)."
fi
