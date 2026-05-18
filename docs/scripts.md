# Scripts
## TLDR

`init_alpine.sh` bootstraps a new machine from a bare Alpine Extended install.  
`containers.sh` backs up bindmounted docker volumes daily.  
`zfs.sh` snapshots ZFS datasets on a schedule.  
`logs.sh` and `ntfy.sh` are utilities used for logging and push notifications.  
`env.sh` and `hosts.sh` provide shared configuration.  

---

## config/
### `env.sh`
Defines all shared path and configuration variables used across scripts.

Every script bootstraps with:
```sh
_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home
```

### `hosts.sh`
Defines per-host configuration via `get_host_config <hostname>`. Sets `PKGS`,
`SERVICES`, `STACKS`, and `DIR_DOCKER` for each host.

## utils/
### `ntfy.sh`
Provides two functions for push notifications via a self-hosted ntfy.sh instance.

- `ntfy_msg <title> <priority> <message>`    : sends a text notification
- `ntfy_file <title> <priority> <file_path>` : uploads a file as attachment

Credentials read from `secrets/ntfy-user-password` at source time.

### `logs.sh`
Provides logging and notification via ntfy.sh on finish.  
Sourced by backup scripts.  
Initializes automatically at source time.

Variables that can be set before sourcing to override defaults:
- `DIR_LOGS`      : log output directory (default: `~/log`)
- `LOG_TAG`       : tag used in log filenames (default: `cat /etc/hostname`)
- `LOG_RETENTION` : number of log files to keep (default: `50`)

Functions:
- `log <level> <message>` : levels are `inf`, `war`, `suc`, `err`.
  - `err` saves the log, sends a ntfy notification, and exits immediately.
- `log_finish` : saves the log, applies retention, sends a SUCCESS or WARN
  notification.

Log files are named `YYMMDD_HHMMSS_<LOG_TAG>_<STATUS>.log`.

## `init_alpine.sh`
Bootstraps a new machine from a bare Alpine Extended install. Must be run as root.

```sh
doas ~/personal/homelab/scripts/init_alpine.sh
```

- Installs packages and sets up the user environment (shell, groups, btop, profile)
- Configures host-specific services, fstab, crontabs
- On workers: generates an SSH key, copies it to the NAS, mounts NFS shares,
  sets up fail2ban
- On NAS: configures NFS exports
- Pulls container configs from the NAS via rsync and starts all stacks

Requires the `secrets/` directory to be populated before running on workers

## backup/
### `containers.sh`
Stops all docker stacks, rsyncs each container's volume in the stack to the NAS,
then restarts all stacks. Runs on workers only.

Skips regenerable data (logs, cache, temp files, media covers). Tolerates
partial transfers due to container-owned files (exit codes 23/24 are not
treated as failures).

Intended to run as a cron job (see [asset](../assets/_etc_crontabs_titem))

### `zfs.sh`
Takes a ZFS snapshot of each dataset, sends it to backup NAS, then destroys the
snapshot. Applies per-frequency retention after each run.  
Retention per frequency: hourly-24, daily-7, weekly-4, monthly-12, yearly-2

```sh
# frequency: hourly | daily | weekly | monthly | yearly
~/personal/homelab/scripts/backup/zfs.sh <frequency>
```

Intended to run on the NAS via cron at each frequency (see [asset](../assets/_etc_crontabs_root)).

