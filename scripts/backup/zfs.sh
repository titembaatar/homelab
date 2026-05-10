#!/usr/bin/env bash

DATASETS="vault/files flash/docker"
RETENTION_LOG=50

FREQUENCY=$1

DIR_HOMELAB="$(getent passwd 1000 | cut -d: -f6)/personal/homelab"
DIR_BACKUP="/mnt/backup/zfs_backup"
DIR_LOGS="$DIR_BACKUP/logs"
DATE=$(date '+%y%m%d_%H%M%S')

. "${DIR_HOMELAB}/scripts/utils/logs.sh"
log_init
log_set_context "$FREQUENCY" "$DIR_LOGS"
trap 'rm -f "$LOG_FILE"' EXIT

if [[ ! $FREQUENCY =~ ^(hourly|daily|weekly|monthly|yearly)$ ]]; then
	log err "Usage: $0 (hourly|daily|weekly|monthly|yearly). Used $0 $1"
fi

case $FREQUENCY in
	hourly)  RETENTION=24 ;;
	daily)   RETENTION=7  ;;
	weekly)  RETENTION=4  ;;
	monthly) RETENTION=12 ;;
	yearly)  RETENTION=2  ;;
	*)       RETENTION=0  ;;
esac

for dataset in $DATASETS; do
	log inf "Backing up $dataset..."

	snapshot="${dataset}@${DATE}_${FREQUENCY}_backup"
	dataset_name=${dataset//\//_}
	backup="${DATE}_${FREQUENCY}_${dataset_name}.zfs"
	backup_path="$DIR_BACKUP/${FREQUENCY}/$backup"

	if ! zfs snapshot "$snapshot"; then
		log err "$dataset snapshot failed."
	fi

	if ! zfs send "$snapshot" > "$backup_path"; then
		log err "$dataset send failed."
	fi

	if ! zfs destroy "$snapshot"; then
		log war "Could not remove snapshot $snapshot"
	fi

	log suc "$dataset backed up."

	log inf "Applying $FREQUENCY retention ($RETENTION) for $dataset..."
	find "$DIR_BACKUP/$FREQUENCY" -maxdepth=1 -type f -name "*_${dataset_name}.zfs" \
		| sort \
		| head -n -"$RETENTION" \
		| xargs -r -d '\n' rm --
	log suc "Retention applied for $FREQUENCY backups of $dataset."
done

log inf "Applying logs retention ($RETENTION_LOG)..."
log_retention "$DIR_LOGS" "$RETENTION_LOG"
log suc "Retention applied for logs"

log_finish || exit 1

