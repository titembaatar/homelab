#!/usr/bin/env bash

scripts_path="$HOME/personal/homelab/scripts/remote"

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
  "caddy"
  "pihole"
)

for worker in "${workers[@]}"; do
  for script in "${setup_scripts[@]}"; do
    homelab $worker $scripts_path/$script
  done
done

homelab worker1 $scripts_path/docker_service.sh stack_arr servarr

for service in "${independant_services[@]}"; do
  homelab worker2 $scripts_path/docker_service.sh $service
done

for service in "${network_services[@]}"; do
  homelab worker3 $scripts_path/docker_service.sh $service
done

homelab nas $scripts_path/backup_setup.sh
