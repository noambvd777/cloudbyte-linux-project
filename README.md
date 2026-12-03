# CloudByte Solutions: Linux SysAdmin Project

A Linux system administration project, built first on a local VM
and later deployed to AWS EC2. The scenario is CloudByte Solutions, a
fictional 12-person startup that needs a properly configured multi-user
Linux server: user accounts, group-based file access, automated backups,
log analysis, and system health reporting.

## Section 1: Server Foundations

Built the core of the server: four groups (`engineering`, `marketing`,
`operations`, `admins`), twelve user accounts, and a directory tree under
`/shared` with group-based access control.

### Groups and users

| Group | Members |
|---|---|
| `engineering` | alice, bob, carol, dave |
| `marketing` | emma, frank, grace |
| `operations` | henry, iris, jack, kate, leo |
| `admins` | kate, leo |

### Directory structure

| Path | Group | Mode |
|---|---|---|
| `/shared/engineering` | engineering | `770` |
| `/shared/marketing` | marketing | `770` |
| `/shared/operations` | operations | `770` |
| `/shared/company-docs` | admins | `775` |
| `/logs/reports` | admins | `775` |

### Verification

`verify-foundations.sh` checks the groups, users, directories and setup
log in one go. Run it on the VM with:

    # Track 1 (Vagrant): repo is mounted at /vagrant
    bash /vagrant/verify-foundations.sh

    # Track 2 (Lima): repo is mounted at /host inside the VM
    bash /host/verify-foundations.sh


## Section 2: File Management and Permissions

Configured setgid on the team folders so new files inherit the team's group.
Added a shared dropbox with a sticky bit to protect submissions from deletion
by other contributors. See the [permissions test report](docs/permissions-test-report.md)
for the expected and observed results.

| Path | Owner:Group | Mode | Behavior |
|---|---|---|---|
| `/shared/engineering` | `root:engineering` | `2770` | New files inherit group `engineering`. |
| `/shared/marketing` | `root:marketing` | `2770` | New files inherit group `marketing`. |
| `/shared/operations` | `root:operations` | `2770` | New files inherit group `operations`. |
| `/shared/dropbox` | `root:admins` | `1773` | Contributors can submit files but cannot list the directory. The sticky bit prevents cross-user deletion. |

### Verification

Run inside the Lima VM:

```bash
bash /host/verify-permissions.sh
```

Verified on the CloudByte VM: **18 passed, 0 failed**.

## Section 3: User Onboarding Automation

`scripts/onboard-user.sh` creates a user from interactive prompts or
processes a batch of users from a CSV file. It skips accounts that already
exist and can preview the actions it would take.

| Flag | Purpose |
| --- | --- |
| `--csv PATH` | Read users from a CSV with `username,group,fullname` columns |
| `--dry-run` | Print intended actions without creating accounts |
| `-h`, `--help` | Show usage instructions |

A sample CSV is available at `data/new-hires.csv`.

### Verification

Run `verify-onboarding.sh` inside the VM to check the script, CSV,
team memberships, and repeat-run behavior.

```bash
# Lima
bash /host/verify-onboarding.sh

# Vagrant
bash /vagrant/verify-onboarding.sh
```
## Section 4: Backup Automation

`scripts/backup-shared.sh` archives `/shared` into a date-stamped `.tar.gz`
in `/shared/backups`. It excludes the backup directory itself and uses a
cleanup trap to remove a partial archive if the script is interrupted.

`scripts/cleanup-backups.sh` removes old archives using `find -mtime +7`,
which matches files last modified at least eight full days ago. Its
`--preview` flag lists what would be removed without deleting anything.

### Schedule

Both jobs run from root's crontab using the VM's local time.

| Script | Cron schedule | Runs at | Log file |
| --- | --- | --- | --- |
| `scripts/backup-shared.sh` | `0 2 * * *` | 02:00 daily | `/var/log/cloudbyte-backup.log` |
| `scripts/cleanup-backups.sh` | `0 3 * * 0` | 03:00 on Sundays | `/var/log/cloudbyte-cleanup.log` |

### Verification

Run `verify-backup.sh` inside the VM to check the backup directory, archive
contents, scripts, and cron configuration.

```bash
# Lima
bash /host/verify-backup.sh

# Vagrant
bash /vagrant/verify-backup.sh
```
## Section 6: EC2 Deployment

Deployed CloudByte to Amazon Linux 2023 on EC2. Rebuilt the shared
directories and four groups, created 12 users, and added kate and leo
to both operations and admins. Copied the project files with SCP and
configured backup and cleanup cron jobs using absolute EC2 paths.

Files added:
- `verify-ec2.sh` — verifies the deployment on EC2.
- `data/cloudbyte-users.csv` — the 12-user onboarding roster.
- `docs/differences-log.txt` — differences between the local VM and EC2.
## Section 7: Log Analysis Tools

Built `log-generator.sh` to generate a synthetic application log at
`/logs/cloudbyte-app.log`. Built `analyse-logs.sh` to count entries by
severity, identify the busiest hour, and list all CRITICAL entries.
The analyser saves timestamped reports under `/logs/reports/` and runs
hourly via cron. Added `verify-logs.sh` to check the deployment on EC2.

## Section 8: System Health Dashboard

Built `system-health.sh` on the EC2 server. It captures uptime and load, memory,
disk usage, the top processes by CPU, the status of `crond` and `sshd`, and
logged-in users. It displays the report and saves a timestamped copy under
`/logs/health-reports/`.

The script flags root disk usage above 80%, zombie processes, and inactive
monitored services. It archives old reports and runs every two hours from
root's crontab. The `verify-health.sh` checklist passed all 14 checks on EC2.
