#!/usr/bin/env bash
set -e

nas_ip="10.0.0.10"
mount_points=(
    "/mnt/data:vault/data"
    "/mnt/files:vault/files"
    "/mnt/docker:flash/docker"
)

sudo apt update && sudo apt install -y nfs-common

for mount_point in "${mount_points[@]}"; do
    local_dir="${mount_point%%:*}"
    dataset="${mount_point##*:}"

    sudo mkdir -p "$local_dir"

    fstab_entry="$nas_ip:/$dataset $local_dir nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0"

    if ! grep -q "$fstab_entry" /etc/fstab; then
        echo "$fstab_entry" | sudo tee -a /etc/fstab
    fi
done

sudo systemctl daemon-reload
sudo mount -a
