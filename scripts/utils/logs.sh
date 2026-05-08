#!/usr/bin/env sh

HOME_DIR=$(getent passwd 1000 | cut -d: -f6)
HOMELAB_DIR="${HOME_DIR}/personal/homelab"
. "${HOMELAB_DIR}/scripts/utils/ntfy.sh"

PARENT_SCRIPT_BASENAME="${0##*/}"
PARENT_SCRIPT_DIRNAME="${0%/*}"
PARENT_SCRIPT_BASEDIRNAME="${PARENT_SCRIPT_DIRNAME##*/}"
PARENT_SCRIPT="${PARENT_SCRIPT_BASEDIRNAME}/${PARENT_SCRIPT_BASENAME}"

log_init() {
	LOG_FILE=${LOG_FILE:-$(mktemp)}
	LOG_DATE=$(date '+%y%m%d_%H%M%S')
	LOG_WARNINGS=0
}

log_set_context() {
	LOG_CONTEXT="$1"
	LOG_DIR="$2"
}

log() {
	level=$1
	msg=$2
	now=$(date '+%y%m%d.%H%M%S')

	case $level in
		inf) tag="INFO " ;;
		err) tag="ERROR" ;;
		war) tag="WARN "; LOG_WARNINGS=$((LOG_WARNINGS+1)) ;;
		suc) tag="YATA!" ;;
		*)   tag="INFO " ;;
	esac

	printf '[%s] [%s] %s\n' "$now" "$tag" "$msg" >> "$LOG_FILE"

	if [ "$level" = "err" ]; then
		dated_log_file="${LOG_DIR}/${LOG_DATE}_${LOG_CONTEXT}_ERROR.log"
		cp "$LOG_FILE" "$dated_log_file"
		ntfy_file "[ERROR] ${PARENT_SCRIPT}" "1" "$dated_log_file"
		exit 1
	fi
}

log_retention() {
	dir="$1"
	retention="$2"

	find "$dir" -maxdepth 1 -type f -name "*.log" \
		| sort \
		| head -n -"$retention" \
		| xargs -r rm --
}

log_finish() {
	if [ "$LOG_WARNINGS" -gt 0 ]; then
		dated_log_file="${LOG_DIR}/${LOG_DATE}_${LOG_CONTEXT}_WARNING.log"
		cp "$LOG_FILE" "$dated_log_file"
		ntfy_file "[WARN] $PARENT_SCRIPT" "2" "$dated_log_file"
	else
		cp "$LOG_FILE" "$LOG_DIR/${LOG_DATE}_${LOG_CONTEXT}_SUCCESS.log"
		ntfy_msg "[SUCCESS] $PARENT_SCRIPT" "3" "No issues."
	fi
}

