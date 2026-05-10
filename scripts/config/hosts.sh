#!/usr/bin/env sh

DEFAULT_SERVICES="crond sshd docker nfsmount"
DEFAULT_PKGS="bash bash-completion docker docker-compose-cli nfs-utils rsync \
	btop"

get_host_config() {
	case "$1" in
		nas)
			PKGS="${DEFAULT_PKGS} zfs"
			STACKS="plex jellyfin"
			SERVICES="$DEFAULT_SERVICES nfs zfs-import zfs-mount"
			;;
		worker1)
			STACKS="stack_arr bentopdf immich radicale dufs searxng \
				vaultwarden caddy crowdsec tinyauth ntfy"
			SERVICES="$DEFAULT_SERVICES fail2ban"
			PKGS="${DEFAULT_PKGS} fail2ban"
			;;
		*)
			echo "[ERROR] Unknown host: $1" >&2
			return 1
			;;
	esac
}

export STACKS
export SERVICES
