#!/usr/bin/env bash

DOCKER_HOST="$1"

HOME_DIR="/home/titem"
COMPOSE_DIR="$HOME_DIR/personal/homelab/docker"
VOLUME_DIR="$HOME_DIR/docker"
BACKUP_DIR="/mnt/docker"
LOGS_DIR="$BACKUP_DIR/logs"
LOG_RETENTION=50
DATE=$(date '+%y%m%d_%H%M%S')
LOG_FILE=$(mktemp)
trap 'cp "$LOG_FILE" "$LOGS_DIR/${DATE}_${DOCKER_HOST}_ERROR.log"' SIGINT
trap 'rm -f "$LOG_FILE"' EXIT
WARNINGS=0

log() {
	level=$1
	msg=$2
	date=$(date '+%y%m%d.%H%M%S')
	level_display=""

	case $level in
		inf) level_display="INFO " ;;
		err) level_display="ERROR" ;;
		war) level_display="WARN ";  (( WARNINGS+=1 ));;
		suc) level_display="YATA!" ;;
		*)   level_display="INFO " ;;
	esac

	printf '[%s] [%s] %s\n' "$date" "$level_display" "$msg" >> "$LOG_FILE"

	if [[ $level == 'err' ]]; then
		cp "$LOG_FILE" "$LOGS_DIR/${DATE}_${DOCKER_HOST}_ERROR.log"
		exit 1
	fi
}

if ! mountpoint -q "$BACKUP_DIR"; then
    log err "$BACKUP_DIR is not mounted."
fi

mkdir -p "$LOGS_DIR"

CONTAINERS=()

case $DOCKER_HOST in
	worker1)
		STACKS=(stack_arr)
		CONTAINERS=(nzbget qbittorrent qui autobrr slskd prowlarr sonarr
			fr-sonarr radarr fr-radarr lidarr bazarr seerr fr-seerr
			profilarr tautulli)
		;;
	worker2)
		STACKS=(bentopdf filebrowser immich radicale searxng vaultwarden)
		;;
	worker3)
		STACKS=(caddy crowdsec pihole)
		;;
	*) log err "Usage: $0 (worker1|worker2|worker3). Used $0 $1" ;;
esac

for stack in "${STACKS[@]}"; do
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

	log inf "[$stack] Backing up..."
	if (( ${#CONTAINERS[@]} > 0 )); then
		for container in "${CONTAINERS[@]}"; do
			mkdir -p "$BACKUP_DIR/$container"
			log inf "[$stack] [$container] Backing up..."
			if ! rsync -avh --delete --progress --stats \
				--exclude="**/Cache/**" \
				--exclude="**/cache/**" \
				--exclude="**/logs/**" \
				--exclude="**/MediaCover/**" \
				--exclude="**/images/**" \
				--exclude="**/session_metadata/**" \
				"$VOLUME_DIR/$container/" "$BACKUP_DIR/$container/"; then
				log war "[$stack] [$container] Backup failed"
				continue
			fi
			log suc "[$stack] [$container] Backup completed"
		done
	else
		mkdir -p "$BACKUP_DIR/$stack"
		if ! rsync -avh --delete --progress --stats \
			--exclude="**/Cache/**" \
			--exclude="**/cache/**" \
			--exclude="**/logs/**" \
			--exclude="**/MediaCover/**" \
			--exclude="**/images/**" \
			--exclude="**/session_metadata/**" \
			"$VOLUME_DIR/$stack/" "$BACKUP_DIR/$stack/"; then
				log war "[$stack] Backup failed"
				continue
		fi
	fi
	log suc "[$stack] Backup completed"

	log inf "[$stack] Restarting..."
	if ! docker compose -f "$COMPOSE_FILE" up -d; then
		 log war "[$stack] Restart failed"
		continue
	fi
	log suc "[$stack] Restart completed"
done

log inf "Applying logs retention ($LOG_RETENTION)..."
find "$LOGS_DIR" -maxdepth 1 -type f -name "*.log" \
	| sort \
	| head -n -"$LOG_RETENTION" \
	| xargs -r rm --
log suc "Retention applied for logs"

if (( WARNINGS > 0 )); then
    log war "[$DOCKER_HOST] Backup complete with $WARNINGS warnings"
    cp "$LOG_FILE" "$LOGS_DIR/${DATE}_${DOCKER_HOST}_WARNING.log"
    exit 1
fi

log suc "[$DOCKER_HOST] All containers backed up"
cp "$LOG_FILE" "$LOGS_DIR/${DATE}_${DOCKER_HOST}_SUCCESS.log"
