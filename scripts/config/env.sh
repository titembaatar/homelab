#!/usr/bin/env sh

MY_HOST=$(cat /etc/hostname)
MY_USER=$(getent passwd 1000 | cut -d: -f1)

DIR_HOME=$(getent passwd 1000 | cut -d: -f6)

DIR_CONFIG="${DIR_HOME}/.config"
DIR_BTOP="${DIR_CONFIG}/btop"

DIR_SSH="${DIR_HOME}/.ssh"

DIR_HOMELAB="${DIR_HOME}/personal/homelab"
DIR_ASSETS="${DIR_HOMELAB}/assets"
DIR_COMPOSE="${DIR_HOMELAB}/docker"
DIR_SCRIPTS="${DIR_HOMELAB}/scripts"
DIR_SECRETS="${DIR_HOMELAB}/secrets"

DIR_DOCKER="/docker"

NTFY_EMAIL="titem@titem.top"
NTFY_URL="https://ntfy.titem.top/homelab"

export MY_HOST MY_USER DIR_HOME DIR_CONFIG DIR_BTOP DIR_SSH DIR_HOMELAB \
	DIR_ASSETS DIR_COMPOSE DIR_SCRIPTS DIR_SECRETS DIR_DOCKER NTFY_EMAIL \
	NTFY_URL
