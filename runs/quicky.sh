#!/usr/bin/env bash

scripts_path="$HOME/personal/homelab/scripts"
remote_scripts="$scripts_path/remote"

workers=(
    "worker1"
    "worker2"
    "worker3"
)

setup_scripts=(
    "mount_datasets.sh"
    "docker_install.sh"
)

independant_services=(
    "immich"
    "filebrowser"
    "radicale"
    "mealie"
)

network_services=(
    "crowdsec"
    "caddy"
    "pihole"
)

for worker in "${workers[@]}"; do
    for script in "${setup_scripts[@]}"; do
        homelab $worker $remote_scripts/$script
    done

    homelab $worker $scripts_path/network/fail2ban.sh
done

homelab worker1 $remote_scripts/docker_service.sh stack_arr servarr

for service in "${independant_services[@]}"; do
    homelab worker2 $remote_scripts/docker_service.sh $service
done

for service in "${network_services[@]}"; do
    homelab worker3 $remote_scripts/docker_service.sh $service
done

homelab nas $remote_scripts/backup_setup.sh

$scripts_path/network/tailscale.sh
