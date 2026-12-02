#!/bin/bash
# analyse-logs.sh
# Author: noam van dien
# Created: 2026-12-02
# Purpose: Summarise the CloudByte application log and save a report.
# Usage: sudo bash analyse-logs.sh

set -eo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "Error: run this script with sudo."
    exit 1
fi

LOG=/logs/cloudbyte-app.log
REPORT="/logs/reports/log-analysis-$(date '+%F_%H-%M-%S-%N').txt"

{
    echo "Source log: $LOG"
    echo "Total entries: $(wc -l < "$LOG")"
    echo
    echo "Counts by severity"
    awk '{ print $3 }' "$LOG" | sort | uniq -c | sort -rn
    echo
    echo "Busiest hour"
    awk '{ print $2 }' "$LOG" | cut -c1-2 | sort | uniq -c | sort -rn | head -1
    echo
    echo "CRITICAL entries"
    grep '\[CRITICAL\]' "$LOG" || echo "(none)"
} | tee "$REPORT"
