#!/usr/bin/env sh

HOME_DIR=$(getent passwd 1000 | cut -d: -f6)
SECRET_FILE="${HOME_DIR}/personal/homelab/secrets/ntfy-user-password"
SECRET=$(cat "$SECRET_FILE")

ntfy() {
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
	msg=${3:-"no message"}
	file_path=$4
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
		-d "$msg" \
		https://ntfy.titem.top/homelab
}
