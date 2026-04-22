#!/usr/bin/env bash
set -e

config="$HOME/personal/homelab/scripts/backup/config.yaml"
script="$HOME/personal/homelab/scripts/backup/zfs_backup.sh"

check_prerequisite(){
    if ! command -v yq; then
        sudo apt update && sudo apt install yq -y
    fi

    if [ ! -f $script ]; then
        echo "[ERROR] No script found."
        exit 1
    fi

    if [ ! -x $script ]; then
        chmod +x "$script"
    fi

    if [ ! -f $config ]; then
        echo "[ERROR] No config found."
        exit 1
    fi
}

setup_cron(){
    local tmp_cron
    tmp_cron=$(mktemp)
    trap 'rm -f "$tmp_cron"' EXIT

    (crontab -l 2>/dev/null | grep -v -e "$script" -e "^# --- ZFS BACKUP JOBS ---" || true) > "$tmp_cron"

    echo "# --- ZFS BACKUP JOBS ---" >> "$tmp_cron"

    for type in hourly daily weekly monthly yearly; do
        enabled=$(yq -r ".backup_schedule.${type}.enabled" "$config")
        cron=$(yq -r ".backup_schedule.${type}.cron // empty" "$config")

        if [[ "$enabled" == "true" && -n "$cron" ]]; then
            echo "$cron $script $type" >> "$tmp_cron"
        fi
    done

    crontab "$tmp_cron"
}

setup_zfs_passwordless(){
    local sudoers_file="/etc/sudoers.d/zfs-backup"
    local zfs_path
    zfs_path="$(command -v zfs)"

    if [ -z "$zfs_path" ]; then
        echo "[ERROR] zfs command not found"
        exit 1
    fi

    echo "$USER ALL=(root) NOPASSWD: $zfs_path" | sudo tee "$sudoers_file" > /dev/null

    sudo chmod 0440 "$sudoers_file"
}

main(){
    check_prerequisite
    setup_cron
    setup_zfs_passwordless
}

main
