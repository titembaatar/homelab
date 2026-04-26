#!/usr/bin/env sh

MY_HOST=$(cat /etc/hostname)
MY_USER=$(stat -c %U "$(tty)")
HOME_DIR=$(grep "^${MY_USER}:" /etc/passwd | cut -d: -f6)
NAS_IP="10.0.0.10"

DOCKER_DIR="${HOME_DIR}/docker"
HOMELAB_DIR="${HOME_DIR}/personal/homelab"
ASSETS_DIR="${HOMELAB_DIR}/assets"
COMPOSE_DIR="${HOMELAB_DIR}/docker"

CONTAINERS=""
STACKS=""
SERVICES=""

case "$MY_HOST" in
	nas)
		CONTAINERS="plex jellyfin"
		STACKS="$CONTAINERS"
		SERVICES="crond nfs docker"
		;;
	worker1)
		CONTAINERS="nzbget qbittorrent qui autobrr slskd prowlarr sonarr \
			fr-sonarr radarr fr-radarr lidarr bazarr seerr fr-seerr \
			profilarr tautulli"
		STACKS="stack_arr"
		SERVICES="crond nfsmount docker"
		;;
	worker2)
		CONTAINERS="bentopdf filebrowser immich radicale searxng \
			vaultwarden"
		STACKS="$CONTAINERS"
		SERVICES="crond nfsmount docker"
		;;
	worker3)
		CONTAINERS="caddy crowdsec pihole"
		STACKS="$CONTAINERS"
		SERVICES="crond nfsmount docker"
		;;
esac

append_asset_to() {
	asset="$1"
	src="$2"

	if [ ! -f "$asset" ] || [ ! -f "$src" ]; then
		echo "[ERROR] Could not append $asset to $src"
		exit 1
	fi

	while IFS= read -r line; do
		grep -qxF "$line" "$src" || echo "$line" >> "$src"
	done < "$asset"
}

start_service() {
	service="$1"
	rc-update add "$service" default
	rc-service "$service" start
}

setup_ssh() {
	ssh_dir="${HOME_DIR}/.ssh"
	ssh_key="${ssh_dir}/${MY_HOST}"

	mkdir -p "$ssh_dir"
	[ -f "$ssh_key" ] || ssh-keygen -f "$ssh_key" -N ''

	chown -R "${MY_USER}:${MY_USER}" "$ssh_dir"
	chmod 700 "$ssh_dir"
	chmod 644 "${ssh_key}.pub"
	chmod 600 "${ssh_key}"

	ssh-copy-id -i "$ssh_key" "${MY_USER}@${NAS_IP}" >/dev/null 2>&1 || true
}

rsync_container_config() {
	container="$1"

	mkdir -p "${DOCKER_DIR}/${container}/"
	chown "${MY_USER}:${MY_USER}" "${DOCKER_DIR}/${container}/"

	rsync -avz --delete -e "ssh" \
		"${NAS_IP}:/flash/docker/${container}/" \
		"${DOCKER_DIR}/${container}/"
}

deploy_stack() {
	stack="$1"
	compose_file="${COMPOSE_DIR}/${stack}/docker-compose.yml"

	if [ -f "$compose_file" ]; then
		docker compose -f "$compose_file" up -d --remove-orphans
	else
		echo "[WARN ] $compose_file not found"
	fi
}

if [ "$(id -u)" -ne 0 ]; then
	echo "[ERROR] $0 must be run as root"
	exit 1
fi

if [ "$MY_HOST" != "nas" ]; then
	if ! ping -c1 "$NAS_IP" >/dev/null 2>&1; then
		echo "[ERROR] NAS not reachable"
		exit 1
	fi
fi

apk update
apk upgrade
apk add bash bash-completion docker docker-compose-cli nfs-utils rsync

chsh -s /bin/bash "$MY_USER"
addgroup "$MY_USER" docker

mkdir -p "$HOMELAB_DIR" "$DOCKER_DIR"
chown "${MY_USER}:${MY_USER}" "$HOMELAB_DIR" "$DOCKER_DIR"

if [ "$MY_HOST" = "nas" ]; then
	append_asset_to "${ASSETS_DIR}/_etc_exports" /etc/exports
	crontab "${ASSETS_DIR}/_etc_crontabs_root"
	exportfs -afv
else
	append_asset_to "${ASSETS_DIR}/_etc_fstab" /etc/fstab
	crontab -u "$MY_USER" "${ASSETS_DIR}/_etc_crontabs_${MY_USER}"

	mkdir -p /mnt/data /mnt/docker /mnt/files
	chown "${MY_USER}:${MY_USER}" /mnt/data /mnt/docker /mnt/files

	mount -a || echo "[WARN ] Couldn't mount NFS share to /mnt/"

	setup_ssh
fi

PROFILE_FILE="${HOME_DIR}/.profile"
[ ! -f "$PROFILE_FILE" ] && touch "$PROFILE_FILE"

append_asset_to "${ASSETS_DIR}/_profile" "$PROFILE_FILE"
chown "${MY_USER}:${MY_USER}" "$PROFILE_FILE"

ln -sf "$PROFILE_FILE" "${HOME_DIR}/.bash_profile"
ln -sf "$PROFILE_FILE" /root/.profile
ln -sf "$PROFILE_FILE" /root/.bash_profile

for service in $SERVICES; do
	start_service "$service"
done

if [ "$MY_HOST" != "nas" ]; then
	for container in $CONTAINERS; do
		rsync_container_config "$container" &
	done
	wait
fi

for stack in $STACKS; do
	deploy_stack "$stack"
done

