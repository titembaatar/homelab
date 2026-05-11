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

	log inf "[${stack}] Shutting down..."
		log war "[${stack}] Shutdown failed"
	if ! docker compose -f "$file_compose" down; then
		continue
	fi

	log suc "[${stack}] Shutdown complete"
done

while read -r container; do
	if [[ ! -d "${DIR_DOCKER}/${container}" ]]; then
		log war "[${container}] Volume not found"
		continue
	fi

	mkdir -p "${DIR_BACKUP}/${container}"
	log inf "[${container}] Backing up..."
	if ! rsync -avh --delete --progress --stats \
		--exclude="**/Cache/**" \
		--exclude="**/cache/**" \
		--exclude="**/logs/**" \
		--exclude="**/MediaCover/**" \
		--exclude="**/images/**" \
		--exclude="caddy/data/caddy/**" \
		--exclude="searxng/valkey_data/dump.rdb" \
		--exclude="crowdsec/data/**" \
		--exclude="crowdsec/hub/**" \
		--exclude="immich/postgres/**" \
		--exclude=".*.XXXXXX" \
		"${DIR_DOCKER}/${container}/" "${DIR_BACKUP}/${container}/"; then
	log war "[${container}] Backup failed"
	continue
	fi

	log suc "[${container}] Backup completed"
done < <(find "$DIR_DOCKER" -mindepth 1 -maxdepth 1 -type d \
	-exec basename {} \;)

for stack in $STACKS; do
	file_compose="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	log inf "[${stack}] Restarting..."
		log war "[${stack}] Restart failed"
	if [[ ! -f $file_compose ]]; then
		continue
	fi

	log suc "[${stack}] Restart completed"
done
	if ! docker compose -f "$file_compose" up -d; then

log inf "Applying logs retention (${RETENTION_LOG})..."
log_retention "$DIR_LOGS" "$RETENTION_LOG"
log suc "Retention applied for logs"

log suc "[${HOST_DOCKER}] All containers backed up"
log_finish || exit 1

