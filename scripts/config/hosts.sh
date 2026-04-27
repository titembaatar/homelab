#!/usr/bin/env sh

DEFAULT_SERVICES="crond docker"

get_host_config() {
	case "$1" in
		nas)
			STACKS="plex jellyfin"
			SERVICES="$DEFAULT_SERVICES nfs"
			;;

		worker1)
			STACKS="stack_arr"
			SERVICES="$DEFAULT_SERVICES nfsmount"
			;;

		worker2)
			STACKS="bentopdf filebrowser immich radicale \
				searxng vaultwarden"
			SERVICES="$DEFAULT_SERVICES nfsmount"
			;;

		worker3)
			STACKS="caddy crowdsec pihole"
			SERVICES="$DEFAULT_SERVICES nfsmount"
			;;

		*)
			echo "[ERROR] Unknown host: $1" >&2
			return 1
			;;
	esac
}

