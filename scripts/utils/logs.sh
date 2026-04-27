#!/usr/bin/env sh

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
		cp "$LOG_FILE" "$LOG_DIR/${LOG_DATE}_${LOG_CONTEXT}_ERROR.log"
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
		cp "$LOG_FILE" "$LOG_DIR/${LOG_DATE}_${LOG_CONTEXT}_WARNING.log"
	else
		cp "$LOG_FILE" "$LOG_DIR/${LOG_DATE}_${LOG_CONTEXT}_SUCCESS.log"
	fi
}

