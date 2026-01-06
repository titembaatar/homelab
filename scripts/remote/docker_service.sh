#!/usr/bin/env bash
set -e

service_name="$1"
docker_network="${2:-}"
docker_dir="$HOME/personal/homelab/docker"
service_dir="$docker_dir/$service_name"
docker_compose="$service_dir/docker-compose.yml"

if [ -z "$service_name" ]; then
    echo "Usage: '$(basename $0) <service> [docker_network]'"
    exit 1
fi

if [ ! -d "$service_dir" ]; then
    echo "[ERROR] $service_dir does not exists."
    echo "Available services:"
    ls -1 "$docker_dir" 2>/dev/null || echo "  (none)"
    exit 1
fi

if [ -n "$docker_network" ] && ! docker network ls | grep "$docker_network"; then
    docker network create "$docker_network"
fi

docker compose -f $docker_compose up -d
