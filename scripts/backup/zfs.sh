#!/usr/bin/env bash

FREQUENCY=$1

HOMELAB_DIR="$(getent passwd 1000 | cut -d: -f6)/personal/homelab"
DATE=$(date '+%y%m%d_%H%M%S')
BACKUP_DIR="/mnt/backup/zfs_backup"

LOGS_DIR="$BACKUP_DIR/logs"
LOG_RETENTION=50
. "${HOMELAB_DIR}/scripts/utils/logs.sh"
log_init
log_set_context "$FREQUENCY" "$LOGS_DIR"
trap 'rm -f "$LOG_FILE"' EXIT

DATASETS="vault/files flash/docker"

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
	backup_path="$BACKUP_DIR/${FREQUENCY}/$backup"

	if ! zfs snapshot "$snapshot"; then
		log err "$dataset snapshot failed."
	fi

	if ! zfs send "$snapshot" > "$backup_path"; then
		log err "$dataset send failed."
	fi

	if zfs destroy "$snapshot"; then
		log war "Could not remove snapshot $snapshot"
	fi

	log suc "$dataset backed up."

	log inf "Applying $FREQUENCY retention ($RETENTION) for $dataset..."
	find "$BACKUP_DIR/$FREQUENCY" -maxdepth=1 -type f -name "*_${dataset_name}.zfs" \
		| sort \
		| head -n -"$RETENTION" \
		| xargs -r -d '\n' rm --
	log suc "Retention applied for $FREQUENCY backups of $dataset."
done

log inf "Applying logs retention ($LOG_RETENTION)..."
log_retention "$LOGS_DIR" "$LOG_RETENTION"
log suc "Retention applied for logs"

log_finish || exit 1

