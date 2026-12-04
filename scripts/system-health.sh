#!/bin/bash
# system-health.sh: snapshot CloudByte server health into a timestamped report.
# Author:  Noam van dien
# Created: 2026-12-03
# Purpose: Report server health, flag alerts, and archive older reports.
# Usage:   sudo bash system-health.sh

set -eo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Error: system-health.sh must be run as root (it writes to /logs)."
    echo "Hint: sudo bash $0"
    exit 1
fi

REPORT_DIR=/logs/health-reports
ARCHIVE_DIR="$REPORT_DIR/archive"
mkdir -p "$ARCHIVE_DIR"
REPORT="$REPORT_DIR/health-$(date +%F-%H%M%S).txt"
SERVICES="crond sshd"
DISK_THRESHOLD=80

{
    printf '=== CloudByte system health: %s ===\n' "$(date)"
    printf 'Host: %s\n\n' "$(hostname)"

    printf '%s\n' "--- Uptime and load ---"
    uptime
    printf '\n'

    printf '%s\n' "--- Memory ---"
    free -h
    printf '\n'

    printf '%s\n' "--- Disk ---"
    df -h
    printf '\n'

    printf '%s\n' "--- Top processes by CPU ---"
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | sed -n '1,6p'
    printf '\n'

    printf '%s\n' "--- Services ---"
    for svc in $SERVICES; do
        printf '%-12s %s\n' "$svc" "$(systemctl is-active "$svc")"
    done
    printf '\n'

    printf '%s\n' "--- Logged-in users ---"
    who
    printf '\n'

    printf '%s\n' "--- Alerts ---"
    alert_count=0
    disk_use=$(df --output=pcent / | tail -n 1 | tr -d ' %')
    zombies=$(ps -eo stat= | grep -c '^Z' || true)

    if [ "$disk_use" -gt "$DISK_THRESHOLD" ]; then
        printf 'ALERT: root disk usage is %d%% (threshold: %d%%)\n' \
            "$disk_use" "$DISK_THRESHOLD"
        alert_count=$((alert_count + 1))
    fi

    if [ "$zombies" -gt 0 ]; then
        printf 'ALERT: %d zombie process(es) detected\n' "$zombies"
        alert_count=$((alert_count + 1))
    fi

    for svc in $SERVICES; do
        if ! systemctl is-active --quiet "$svc"; then
            printf 'ALERT: service %s is not active\n' "$svc"
            alert_count=$((alert_count + 1))
        fi
    done

    if [ "$alert_count" -eq 0 ]; then
        printf '%s\n' "No alerts. All checks within thresholds."
    fi
} | tee "$REPORT"

# --- Archive reports older than a week ------------------------------------
find "$REPORT_DIR" -maxdepth 1 -name 'health-*.txt' -mtime +7 -exec mv {} "$ARCHIVE_DIR"/ \;
