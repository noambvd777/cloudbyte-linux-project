#!/bin/bash
# admin-menu.sh: CloudByte administration menu.
# Author: Noam Batat Van Dien
# Created: 2026-12-04
# Purpose: Run the six CloudByte administration tools from one menu.
# Usage: sudo bash scripts/admin-menu.sh

set -eo pipefail

case "${1:-}" in
    -h|--help)
        printf '%s\n' 'Usage: sudo bash scripts/admin-menu.sh'
        exit 0
        ;;
esac

if [ "$EUID" -ne 0 ]; then
    printf '%s\n' 'Error: admin-menu.sh must run as root. Re-run it with sudo.' >&2
    exit 1
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [ ! -d "$script_dir" ]; then
    printf 'Error: tools directory is missing: %s\n' "$script_dir" >&2
    exit 1
fi

run_tool() {
    local tool=$1
    shift

    if [ -f "$script_dir/$tool" ]; then
        bash "$script_dir/$tool" "$@" ||
            printf 'Error: %s failed (exit %d).\n' "$tool" "$?"
    else
        printf "%s isn't installed.\n" "$tool"
    fi
}

while true; do
    printf '\n%s\n' '=== CloudByte Admin Menu ===' \
        '1) Onboard a user' \
        '2) Back up /shared' \
        '3) Preview backup cleanup' \
        '4) Generate a test log' \
        '5) Analyse the application log' \
        '6) Run the system health report' \
        '0) Quit'

    read -rp 'Choose: ' choice || break
    case "$choice" in
        1)
            read -rp 'Create a new user? [y/N] ' answer || break
            case "$answer" in
                [yY]|[yY][eE][sS]) run_tool onboard-user.sh ;;
                *) printf '%s\n' 'Onboarding cancelled.' ;;
            esac
            ;;
        2) run_tool backup-shared.sh ;;
        3) run_tool cleanup-backups.sh --preview ;;
        4) run_tool log-generator.sh ;;
        5) run_tool analyse-logs.sh ;;
        6) run_tool system-health.sh ;;
        0) printf '%s\n' 'Bye.'; break ;;
        *) printf 'Invalid choice: %s\n' "$choice" ;;
    esac
done
