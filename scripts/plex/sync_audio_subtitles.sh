#!/usr/bin/env bash

TOKEN=$(cat "${HOME}/personal/homelab/secrets/plex-token")

get_libraries() {
	curl -s \
		--header "Accept: application/json" \
		--header "X-Plex-Token: ${TOKEN}" \
		--request GET "https://plex.titem.top/library/sections" \
		| jq -r '.MediaContainer.Directory[]
			| "\(.title):\(.key)"
			'
}

get_library_items() {
	local lib_key=$1

	curl -s \
		--header "Accept: application/json" \
		--header "X-Plex-Token: ${TOKEN}" \
		--request GET "https://plex.titem.top/library/sections/${lib_key}/all" \
		| jq -r '.MediaContainer.Metadata[]
			| select(.key | test("/children$") | not)
			| .key
			'
}

get_items_audio_subtitles() {
	local item_key=$1

	curl -s \
		--header "Accept: application/json" \
		--header "X-Plex-Token: ${TOKEN}" \
		--request GET "https://plex.titem.top${item_key}/tree" \
		| jq -r '.MediaContainer.Setting // []
			| .[]
			| select(.id == "audioLanguage" or .id == "subtitleLanguage" or .id == "subtitleMode")
			| "\(.id): \(.value)"
			'
}

LIBRARIES=$(get_libraries)

for library in $LIBRARIES; do
	lib_key=${library#*:}
	ITEMS=$(get_library_items "$lib_key")
	for item_key in $ITEMS; do
		get_items_audio_subtitles "$item_key"
	done
done
