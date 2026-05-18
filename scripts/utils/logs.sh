#!/usr/bin/env sh

_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home

. "${DIR_HOMELAB}/scripts/utils/ntfy.sh"

PARENT_SCRIPT=$(realpath "$0")
PARENT_SCRIPT_SHORT="${PARENT_SCRIPT#"${DIR_SCRIPTS}/"}"

DIR_LOGS=${DIR_LOGS:-"${DIR_HOME}/log"}

if [ "$DIR_LOGS" = "${DIR_HOME}/log" ]; then
	mkdir -p "${DIR_HOME}/log"
fi

LOG_TAG=${LOG_TAG:-"$MY_HOST"}
LOG_RETENTION=${LOG_RETENTION:-"50"}
LOG_FILE=${LOG_FILE:-$(mktemp)}
LOG_DATE=$(date '+%y%m%d_%H%M%S')
LOG_WARNINGS=0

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

	printf '[%s] [%s] %s\n' "$now" "$tag" "$msg" | tee -a "$LOG_FILE"

	if [ "$level" = "err" ]; then
		dated_log_file="${DIR_LOGS}/${LOG_DATE}_${LOG_TAG}_ERROR.log"
		cp "$LOG_FILE" "$dated_log_file"
		ntfy_file "[ERROR] ${PARENT_SCRIPT_SHORT}" "5" "$dated_log_file"
		exit 1
	fi
}

log_finish() {
	log inf "Applying logs retention (${LOG_RETENTION})..."
	find "$DIR_LOGS" -maxdepth 1 -type f -name "*.log" \
		| sort \
		| head -n -"$LOG_RETENTION" \
		| xargs -r rm --
	log suc "Retention applied for logs"

	if [ "$LOG_WARNINGS" -gt 0 ]; then
		dated_log_file="${DIR_LOGS}/${LOG_DATE}_${LOG_TAG}_WARNING.log"
		cp "$LOG_FILE" "$dated_log_file"
		ntfy_file "[WARN] (${LOG_WARNINGS}) ${PARENT_SCRIPT_SHORT}" "4" \
			"$dated_log_file"
	else
		cp "$LOG_FILE" "${DIR_LOGS}/${LOG_DATE}_${LOG_TAG}_SUCCESS.log"
		ntfy_msg "[SUCCESS] ${PARENT_SCRIPT_SHORT}" "3" "No issues."
	fi
}

