#!/usr/bin/env bash

DATASETS="vault/files flash/docker"

FREQUENCY=$1

DATE=$(date '+%y%m%d_%H%M%S')
DIR_BACKUP="/mnt/backup/zfs_backup"
DIR_LOGS="$DIR_BACKUP/logs"
LOG_TAG=$FREQUENCY

if ! mountpoint -q "$(dirname $DIR_BACKUP)"; then
    echo "[ERROR] $(dirname $DIR_BACKUP) is not mounted." >&2
    exit 1
fi

mkdir -p "$DIR_LOGS"

_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home

. "${DIR_HOMELAB}/scripts/utils/logs.sh"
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
esac

for dataset in $DATASETS; do
	log inf "Backing up $dataset..."

	snapshot="${dataset}@${DATE}_${FREQUENCY}_backup"
	dataset_name=${dataset//\//_}
	backup_name="${DATE}_${FREQUENCY}_${dataset_name}.zfs"
	backup_file="$DIR_BACKUP/${FREQUENCY}/$backup_name"

	if ! zfs snapshot "$snapshot"; then
		log war "$dataset snapshot failed."
		continue
	fi

	if ! zfs send "$snapshot" > "$backup_file"; then
		log war "$dataset send failed."
		continue
	fi

	chown 1000:1000 "$backup_file"

	if ! zfs destroy "$snapshot"; then
		log war "Could not remove snapshot $snapshot"
	fi

	log suc "$dataset backed up."
done

for dataset in $DATASETS; do
	dataset_name=${dataset//\//_}

	log inf "Applying $FREQUENCY retention ($RETENTION) for $dataset..."
	find "$DIR_BACKUP/$FREQUENCY" -maxdepth 1 -type f -name "*_${dataset_name}.zfs" \
		| sort \
		| head -n -"$RETENTION" \
		| tr '\n' '\0' \
		| xargs -r -0 rm --
	log suc "Retention applied for $FREQUENCY backups of $dataset."
done

log_finish || exit 1

