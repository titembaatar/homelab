#!/usr/bin/env bash

nfs_server_ip="10.0.0.8"
mount_points=(
    "/mnt/data"
    "/mnt/files"
    "/mnt/docker"
)

sudo apt update && sudo apt install -y nfs-common

for mount_point in "${mount_points[@]}"; do
    sudo mkdir -p "$mount_point"
    fstab_entry="$nfs_server_ip:$mount_point	$mount_point	nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0"
    if ! grep -q "$fstab_entry" /etc/fstab; then
        echo "$fstab_entry" | sudo tee -a /etc/fstab
    fi
done

sudo systemctl daemon-reload
sudo mount -a
