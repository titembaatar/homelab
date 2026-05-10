#!/usr/bin/env bash

RETENTION_LOG=50

HOST_DOCKER=$(cat /etc/hostname)

DIR_HOME=$(getent passwd 1000 | cut -d: -f6)
DIR_HOMELAB="${DIR_HOME}/personal/homelab"
DIR_COMPOSE="${DIR_HOME}/personal/homelab/docker"
DIR_DOCKER="/docker"
DIR_BACKUP="/mnt/docker"
DIR_LOGS="${DIR_BACKUP}/logs"

. "${DIR_HOMELAB}/scripts/utils/logs.sh"
log_init
log_set_context "$HOST_DOCKER" "$DIR_LOGS"
trap 'cp "$LOG_FILE" "${DIR_LOGS}/${LOG_DATE}_${DOCKER_HOST}_ERROR.log"' INT
trap 'rm -f "$LOG_FILE"' EXIT

if ! mountpoint -q "$DIR_BACKUP"; then
	log err "${DIR_BACKUP} is not mounted."
fi

mkdir -p "$DIR_LOGS"

. "${DIR_HOMELAB}/scripts/config/hosts.sh"
get_host_config "$HOST_DOCKER"

for stack in $STACKS; do
	FILE_COMPOSE="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	if [[ ! -f $FILE_COMPOSE ]]; then
		log war "[${stack}] ${FILE_COMPOSE} does not exists"
		continue
	fi

	log inf "[${stack}] Shutting down..."
	if ! docker compose -f "$FILE_COMPOSE" down; then
		log war "[${stack}] Shutdown failed"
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
	FILE_COMPOSE="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	log inf "[${stack}] Restarting..."
	if ! docker compose -f "$FILE_COMPOSE" up -d; then
		log war "[${stack}] Restart failed"
		continue
	fi

	log suc "[${stack}] Restart completed"
done

log inf "Applying logs retention (${RETENTION_LOG})..."
log_retention "$DIR_LOGS" "$RETENTION_LOG"
log suc "Retention applied for logs"

log suc "[${HOST_DOCKER}] All containers backed up"
log_finish || exit 1

