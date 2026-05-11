#!/usr/bin/env sh

_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home

NTFY_SECRET=$(cat "${DIR_SECRETS}/ntfy-user-password")

ntfy_msg() {
	title=${1:-"no title"}
	priority=${2:-"3"}
	msg=${3:-"no message"}

	if ! curl --retry 3 \
		--retry-delay 5 \
		--connect-timeout 16 \
		-u "$NTFY_SECRET" \
		-H "Title: ${title}" \
		-H "Priority: ${priority}" \
		-H "Email: ${NTFY_EMAIL}" \
		-d "${msg}" \
		"$NTFY_URL" >/dev/null; then
		echo "[ERROR] ntfy curl failed"
		return 1
	fi
}

ntfy_file() {
	title=${1:-"no title"}
	priority=${2:-"3"}
	file_path=$3

	if [ -z "$file_path" ]; then
		echo "[ERROR] missing file path argument" >&2
		return 1
	fi

	if [ ! -f "$file_path" ]; then
		echo "[ERROR] file not found: $file_path" >&2
		return 1
	fi

	file_name=$(basename "$file_path")

	if ! curl --retry 3 \
		--retry-delay 5 \
		--connect-timeout 16 \
		-u "$NTFY_SECRET" \
		-H "Title: ${title}" \
		-H "Priority: ${priority}" \
		-H "Email: ${NTFY_EMAIL}" \
		-T "$file_path" \
		-H "Filename: ${file_name}" \
		"$NTFY_URL" >/dev/null; then
		echo "[ERROR] ntfy curl failed"
		return 1
	fi
}

