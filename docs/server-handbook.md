# CloudByte Server Handbook

## Server overview

CloudByte runs a local Linux server in a Lima VM for Engineering,
Marketing, and Operations. The server provides shared team storage,
a company notice board, and a dropbox for staff submissions.

The project began with user accounts and shared directories. It now
includes scripted onboarding, nightly backups, weekly backup cleanup,
and a manual restore procedure.

These tools give an operator a repeatable way to maintain the server
and check its state.

## Users and groups

CloudByte runs with twelve staff across three teams: Engineering, Marketing, and Operations. Each team has its own group, and two Operations staff also sit in the `admins` group for sysadmin work. Every user has a standard home directory and a shell login.

| Username | Full name | Group(s) | Department |
|---|---|---|---|
| alice | Alice Tan | engineering | Engineering |
| bob | Bob Patel | engineering | Engineering |
| carol | Carol O'Sullivan | engineering | Engineering |
| dave | Dave Yamamoto | engineering | Engineering |
| emma | Emma Kowalski | marketing | Marketing |
| frank | Frank Nguyen | marketing | Marketing |
| grace | Grace Okafor | marketing | Marketing |
| henry | Henry Mendez | operations | Operations |
| iris | Iris Brennan | operations | Operations |
| jack | Jack Hossain | operations | Operations |
| kate | Kate Reilly | operations, admins | Operations |
| leo | Leo Costa | operations, admins | Operations |

| Group | Members | Access |
|---|---|---|
| engineering | alice, bob, carol, dave | Read/write to `/shared/engineering` |
| marketing | emma, frank, grace | Read/write to `/shared/marketing` |
| operations | henry, iris, jack, kate, leo | Read/write to `/shared/operations` |
| admins | kate, leo | Write to `/shared/company-docs` and `/logs/reports`; read dropbox submissions |

Admins post to the company notice board and reports directories and triage the dropbox; team members write only to their own folder. Least-privilege as usual.

## Server layout

Team files, company documents, submissions, and backups live under
`/shared`. Administrative reports are stored under `/logs/reports`.

| Path | Owner and group | Mode | Purpose |
|---|---|---|---|
| `/shared` | `root:root` | `0755` | Parent directory for shared data |
| `/shared/engineering` | `root:engineering` | `2770` | Engineering team files |
| `/shared/marketing` | `root:marketing` | `2770` | Marketing team files |
| `/shared/operations` | `root:operations` | `2770` | Operations team files |
| `/shared/company-docs` | `root:admins` | `0775` | Company notice board |
| `/shared/dropbox` | `root:admins` | `1773` | Staff submissions for admins to review |
| `/shared/backups` | `root:admins` | `2770` | Compressed backup archives |
| `/logs/reports` | `root:admins` | `0775` | Administrative reports |

The setgid bit on the team and backup directories makes new files
inherit the directory's group.

## Scripts inventory

The maintenance scripts are stored in `scripts/` in the repository.
Inside Lima, they are available under `/host/scripts/`.

| Script | Purpose | Trigger |
|---|---|---|
| `onboard-user.sh` | Create accounts interactively or from a CSV, assign team groups, and optionally log successful creations | Manual |
| `backup-shared.sh` | Create a dated compressed archive of `/shared`, excluding `/shared/backups` | Daily via root's cron, or manual |
| `cleanup-backups.sh` | Remove backup archives older than seven days, with a `--preview` option | Sundays via root's cron, or manual |
| `restore-backup.sh` | Extract a backup archive after asking for confirmation | Manual |

Backup and retention run on a schedule. Account creation and recovery
start when an operator requests them.

## Scheduled jobs

Root's crontab runs the backup every night and checks for old archives
on Sundays. Both schedules use the VM's local time.

| Schedule | Command | Log |
|---|---|---|
| Daily at 02:00 (`0 2 * * *`) | `/host/scripts/backup-shared.sh` | `/var/log/cloudbyte-backup.log` |
| Sundays at 03:00 (`0 3 * * 0`) | `/host/scripts/cleanup-backups.sh` | `/var/log/cloudbyte-cleanup.log` |

Both entries append standard output and standard error to their logs
so an operator can review each run.

## Common operations

Run these commands inside Lima. The `/host` paths point to the project
directory shared from the Mac.

| Task | Command |
|---|---|
| Onboard one user interactively | `sudo bash /host/scripts/onboard-user.sh` |
| Preview onboarding from the sample CSV | `sudo bash /host/scripts/onboard-user.sh --csv /host/data/new-hires.csv --dry-run` |
| Create today's backup manually | `sudo /host/scripts/backup-shared.sh` |
| Preview old backups eligible for removal | `sudo /host/scripts/cleanup-backups.sh --preview` |
| Start a restore and review the confirmation prompt | `sudo bash /host/scripts/restore-backup.sh` |
| Read the last ten backup log lines | `sudo tail -n 10 /var/log/cloudbyte-backup.log` |

Use the previews to review account creation and archive removal before
running either operation live.

## Self-checks

Run the verifiers inside Lima to check the server after changes or to
find which part of the setup needs attention.

| Command | What it checks |
|---|---|
| `bash /host/verify-foundations.sh` | Staff accounts, group membership, base directories, and the setup log |
| `bash /host/verify-permissions.sh` | Team directory permissions, group inheritance, and dropbox behavior |
| `bash /host/verify-onboarding.sh` | Script and CSV, help, dry-run, account creation, and repeat runs |
| `bash /host/verify-backup.sh` | Backup directory, scripts, archive contents, root's cron entries, and the cron service |

Read the failing check before changing the server. It identifies which
part of the setup to inspect first.
