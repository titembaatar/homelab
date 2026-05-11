#!/usr/bin/env bash

_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home

DIR_BACKUP="/mnt/docker"

if ! mountpoint -q "$DIR_BACKUP"; then
	echo "[ERROR] ${DIR_BACKUP} is not mounted." >&2
	exit 1
fi

DIR_LOGS="${DIR_BACKUP}/logs"
mkdir -p "$DIR_LOGS"

. "${DIR_HOMELAB}/scripts/utils/logs.sh"
trap 'rm -f "$LOG_FILE"' EXIT

. "${DIR_HOMELAB}/scripts/config/hosts.sh"
get_host_config "$MY_HOST" || exit 1

for stack in $STACKS; do
	file_compose="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	if [[ ! -f $file_compose ]]; then
		log war "[${MY_HOST}/${stack}] ${file_compose} does not exists"
		continue
	fi

	log inf "[${MY_HOST}/${stack}] Shutting down..."
	if ! docker compose -f "$file_compose" down; then
		log war "[${MY_HOST}/${stack}] Shutdown failed"
		continue
	fi

	log suc "[${MY_HOST}/${stack}] Shutdown complete"
done

while read -r container; do
	if [[ ! -d "${DIR_DOCKER}/${container}" ]]; then
		log war "[${MY_HOST}/${container}] Volume not found"
		continue
	fi

	mkdir -p "${DIR_BACKUP}/${container}"

	log inf "[${MY_HOST}/${container}] Backing up..."
	rsync -avh --delete --omit-dir-times --ignore-errors \
		--exclude="data/caddy/" \
		--exclude="valkey_data/" \
		--exclude="logs/" \
		--exclude="log/" \
		--exclude="Sentry/" \
		--exclude="cache/" \
		--exclude="Cache/" \
		--exclude="var/cache/" \
		--exclude="MediaCover/" \
		--exclude="icon_cache/" \
		--exclude="tmp/" \
		--exclude=".*.XXXXXX" \
		"${DIR_DOCKER}/${container}/" \
		"${DIR_BACKUP}/${container}/"

	case $? in
		0)     log suc "[${MY_HOST}/${container}] Backup completed" ;;
		23|24) log suc "[${MY_HOST}/${container}] Backup completed (with skips)" ;;
		*)     log war "[${MY_HOST}/${container}] Backup failed ($rsync_exit)" ;;
	esac
done < <(find "$DIR_DOCKER" -mindepth 1 -maxdepth 1 -type d \
	-exec basename {} \;)

for stack in $STACKS; do
	file_compose="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	if [[ ! -f $file_compose ]]; then
		log war "[${MY_HOST}/${stack}] ${file_compose} does not exists"
		continue
	fi

	log inf "[${MY_HOST}/${stack}] Restarting..."
	if ! docker compose -f "$file_compose" up -d; then
		log war "[${MY_HOST}/${stack}] Restart failed"
		continue
	fi

	log suc "[${MY_HOST}/${stack}] Restart completed"
done

log suc "[${MY_HOST}] All containers backed up"
log_finish || exit 1

