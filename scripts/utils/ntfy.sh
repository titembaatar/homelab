#!/usr/bin/env sh

_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home

NTFY_SECRET=$(cat "${DIR_SECRETS}/ntfy-user-password")

ntfy_msg() {
	title=${1:-"no title"}
	priority=${2:-"3"}
	msg=${3:-"no message"}

	curl --retry 3 \
		--retry-delay 5 \
		--connect-timeout 16 \
		-u "$SECRET" \
		-H "Title: $title" \
		-H "Priority: $priority" \
		-H "Email: titem@titem.top" \
		-d "$msg" \
		https://ntfy.titem.top/homelab
}

ntfy_file() {
	title=${1:-"no title"}
	priority=${2:-"3"}
	file_path=$3
	file_name=$(basename "$file_path")

	curl --retry 3 \
		--retry-delay 5 \
		--connect-timeout 16 \
		-u "$SECRET" \
		-H "Title: $title" \
		-H "Priority: $priority" \
		-H "Email: titem@titem.top" \
		-T "$file_path" \
		-H "Filename: $file_name" \
		https://ntfy.titem.top/homelab
}

