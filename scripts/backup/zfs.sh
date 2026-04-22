#!/usr/bin/env bash

FREQUENCY=$1

DATASETS=(
	vault/files
	flash/docker
)
BACKUP_DIR="/mnt/backup/zfs_backup"
LOG_DIR="$BACKUP_DIR/log"
LOG_RETENTION=50
DATE=$(date '+%y%m%d_%H%M%S')
LOG_FILE=$(mktemp)
trap 'rm -f "$LOG_FILE"' EXIT

log() {
	level=$1
	msg=$2
	date=$(date '+%y%m%d.%H%M%S')
	level_display=""

	case $level in
		inf) level_display="INFO " ;;
		err) level_display="ERROR" ;;
		war) level_display="WARN " ;;
		suc) level_display="YATA!" ;;
		*)   level_display="INFO " ;;
	esac

	printf '[%s] [%s] %s\n' "$date" "$level_display" "$msg" >> "$LOG_FILE"

	if [[ $level == 'err' ]]; then
		cp "$LOG_FILE" "$LOG_DIR/${DATE}_${FREQUENCY}_ERROR.log"
		exit 1
	fi
}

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

for dataset in "${DATASETS[@]}"; do
	log inf "Backing up $dataset..."

	snapshot="${dataset}@${DATE}_${FREQUENCY}_backup"
	dataset_name=${dataset//\//_}
	backup="${DATE}_${FREQUENCY}_${dataset_name}.zfs"
	backup_path="$BACKUP_DIR/${FREQUENCY}/$backup"

	zfs snapshot "$snapshot"              || log err "$dataset snapshot failed."
	zfs send "$snapshot" > "$backup_path" || log err "$dataset send failed."
	zfs destroy "$snapshot"               || log war "Could not remove snapshot $snapshot"
	log suc "$dataset backed up."

	log inf "Applying $FREQUENCY retention ($RETENTION) for $dataset..."
	find "$BACKUP_DIR/$FREQUENCY" -maxdepth=1 -type f -name "*_${dataset_name}.zfs" \
		| sort \
		| head -n -"$RETENTION" \
		| xargs -r -d '\n' rm --
	log suc "Retention applied for $FREQUENCY backups of $dataset."
done

log inf "Applying logs retention ($LOG_RETENTION)..."
find "$LOG_DIR" -maxdepth=1 -type f -name "*.log" \
	| sort \
	| head -n -"$LOG_RETENTION" \
	| xargs -r -d '\n' rm --
log suc "Retention applied for logs."

cp "$LOG_FILE" "$LOG_DIR/${DATE}_${FREQUENCY}_SUCCESS.log"

