#!/usr/bin/env sh

IP_NAS="10.0.0.10"

DEFAULT_SERVICES="crond sshd docker nfsmount"
DEFAULT_PKGS="bash bash-completion docker docker-compose-cli nfs-utils rsync \
	btop"

get_host_config() {
	case "$1" in
		nas)
			PKGS="${DEFAULT_PKGS} zfs"
			SERVICES="${DEFAULT_SERVICES} nfs zfs-import zfs-mount"
			STACKS="plex jellyfin"
			;;
		worker1)
			PKGS="${DEFAULT_PKGS} fail2ban"
			SERVICES="${DEFAULT_SERVICES} fail2ban"
			STACKS="crowdsec tinyauth caddy ntfy dufs radicale \
				vaultwarden immich searxng bentopdf \
				stack_arr"
			;;
		*)
			echo "[ERROR] Unknown host: $1" >&2
			return 1
			;;
	esac
}

export IP_NAS PKGS SERVICES STACKS
