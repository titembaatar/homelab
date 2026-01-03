#!/usr/bin/env bash
set -e

script="$HOME/personal/homelab/scripts/backup/zfs_backup.sh"
config="$HOME/personal/homelab/scripts/backup/config.yaml"

if ! command -v yq >/dev/null 2>&1; then
  sudo apt update && sudo apt install yq -y
fi

if [ ! -f $script ]; then
  echo "[ERROR] No script found."
  exit 1
fi

if [ ! -f $config ]; then
  echo "[ERROR] No config found."
  exit 1
fi

if [ ! -x $script ]; then
  chmod +x "$script"
fi

tmp_cron=$(mktemp)
trap 'rm -f "$tmp_cron"' EXIT

(crontab -l 2>/dev/null | grep -v "$script" || true) > "$tmp_cron"

echo "# --- ZFS BACKUP JOBS ---" >> "$tmp_cron"

for type in hourly daily weekly monthly yearly; do
    enabled=$(yq -r ".backup_schedule.${type}.enabled" "$config")
    cron=$(yq -r ".backup_schedule.${type}.cron // empty" "$config")

    if [[ "$enabled" == "true" && -n "$cron" ]]; then
        echo "$cron $script $type" >> "$tmp_cron"
    fi
done

crontab "$tmp_cron"
