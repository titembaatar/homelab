#!/usr/bin/env bash

DOCKER_HOST=$(cat /etc/hostname)

HOME_DIR=$(getent passwd 1000 | cut -d: -f6)
HOMELAB_DIR="${HOME_DIR}/personal/homelab"
COMPOSE_DIR="${HOME_DIR}/personal/homelab/docker"
VOLUME_DIR="/docker"
BACKUP_DIR="/mnt/docker"

LOGS_DIR="$BACKUP_DIR/logs"
LOG_RETENTION=50
. "${HOMELAB_DIR}/scripts/utils/logs.sh"
log_init
log_set_context "$DOCKER_HOST" "$LOGS_DIR"
trap 'cp "$LOG_FILE" "$LOGS_DIR/${LOG_DATE}_${DOCKER_HOST}_ERROR.log"' INT
trap 'rm -f "$LOG_FILE"' EXIT

if [[ -z $DOCKER_HOST ]]; then
	log err "Usage : $0 [HOSTNAME]"
fi

if ! mountpoint -q "$BACKUP_DIR"; then
    log err "$BACKUP_DIR is not mounted."
fi

mkdir -p "$LOGS_DIR"

. "${HOMELAB_DIR}/scripts/config/hosts.sh"
get_host_config "$DOCKER_HOST"

for stack in $STACKS; do
	COMPOSE_FILE="${COMPOSE_DIR}/${stack}/docker-compose.yml"

	if [[ ! -f $COMPOSE_FILE ]]; then
		log war "[$stack] $COMPOSE_FILE does not exists"
		continue
	fi

	log inf "[$stack] Shutting down..."
	if ! docker compose -f "$COMPOSE_FILE" down; then
		log war "[$stack] Shutdown failed"
		continue
	fi

	log suc "[$stack] Shutdown complete"
done

while read -r container; do
	if [[ ! -d "${VOLUME_DIR}/${container}" ]]; then
		log war "[$container] Volume not found"
		continue
	fi

	mkdir -p "$BACKUP_DIR/$container"
	log inf "[$container] Backing up..."
	if ! rsync -avh --delete --progress --stats \
		--exclude="**/Cache/**" \
		--exclude="**/cache/**" \
		--exclude="**/logs/**" \
		--exclude="**/MediaCover/**" \
		--exclude="**/images/**" \
		"$VOLUME_DIR/$container/" "$BACKUP_DIR/$container/"; then
		log war "[$container] Backup failed"
		continue
	fi

	log suc "[$container] Backup completed"
done < <(find "$VOLUME_DIR" -mindepth 1 -maxdepth 1 -type d \
	-exec basename {} \;)

for stack in $STACKS; do
	COMPOSE_FILE="${COMPOSE_DIR}/${stack}/docker-compose.yml"

	log inf "[$stack] Restarting..."
	if ! docker compose -f "$COMPOSE_FILE" up -d; then
		 log war "[$stack] Restart failed"
		continue
	fi

	log suc "[$stack] Restart completed"
done

log inf "Applying logs retention ($LOG_RETENTION)..."
log_retention "$LOGS_DIR" "$LOG_RETENTION"
log suc "Retention applied for logs"

log suc "[$DOCKER_HOST] All containers backed up"
log_finish || exit 1

