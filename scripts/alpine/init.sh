#!/usr/bin/env sh

MY_HOST=$(cat /etc/hostname)
MY_USER=$(stat -c %U "$(tty)")
HOME_DIR=$(getent passwd 1000 | cut -d: -f6)
NAS_IP="10.0.0.10"

CONFIG_DIR="${HOME_DIR}/.config"
BTOP_DIR="${CONFIG_DIR}/btop"
SSH_DIR="${HOME_DIR}/.ssh"
DOCKER_DIR="/docker"
HOMELAB_DIR="${HOME_DIR}/personal/homelab"
ASSETS_DIR="${HOMELAB_DIR}/assets"
COMPOSE_DIR="${HOMELAB_DIR}/docker"

CONTAINERS=""
STACKS=""
SERVICES=""

append_asset_to() {
	asset="$1"
	src="$2"

	if [ ! -f "$asset" ]; then
		echo "[ERROR] Could not append $asset to $src : missing $asset"
		return 1
	elif [ ! -f "$src" ]; then
		echo "[ERROR] Could not append $asset to $src : missing $src"
		return 1
	fi

	if ! grep -qxFf "$asset" "$src"; then
		cat "$asset" >> "$src"
	fi
}

rsync_container_config() {
	container="$1"

	mkdir -p "${DOCKER_DIR}/${container}/"
	chown "${MY_USER}:${MY_USER}" "${DOCKER_DIR}/${container}/"

	rsync -avz --delete -e "ssh" \
		"${NAS_IP}:/flash/docker/${container}/" \
		"${DOCKER_DIR}/${container}/"
set_profile() {
	file_profile="${DIR_HOME}/.profile"

	[ ! -f "$file_profile" ] && touch "$file_profile"

	append_asset_to "${DIR_ASSETS}/_profile" "$file_profile" || exit 1
	ln -sf "$file_profile" /root/.profile
	chown "${MY_USER}:${MY_USER}" "$file_profile"

	for file_path in "${DIR_HOME}/.bashrc" "${DIR_HOME}/.bash_profile" \
		/root/.bashrc /root/.bash_profile; do
		dir=$(dirname "$file_path")
		echo "[[ -f $dir/.profile ]] && . $dir/.profile" > "$file_path"
		if [ "$dir" = "$DIR_HOME" ]; then
			chown "${MY_USER}:${MY_USER}" "$file_path"
		fi
	done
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

. "${HOMELAB_DIR}/scripts/config/hosts.sh"
get_host_config "$MY_HOST"

apk update
apk upgrade
apk add bash bash-completion docker docker-compose-cli nfs-utils rsync btop

case $MY_HOST in
	nas)     apk add zfs      ;;
	worker1) apk add fail2ban ;;
esac

chsh -s /bin/bash "$MY_USER"
addgroup "$MY_USER" docker

mkdir -p "$HOMELAB_DIR" "$DOCKER_DIR" "$BTOP_DIR/themes"
chown -R "${MY_USER}:${MY_USER}" "$HOMELAB_DIR" "$DOCKER_DIR" "$CONFIG_DIR"

ln -sf "${ASSETS_DIR}/btop.conf" "${BTOP_DIR}/btop.conf"
ln -sf "${ASSETS_DIR}/btop_sarnai.theme" "${BTOP_DIR}/themes/sarnai.theme"

if [ "$MY_HOST" = "nas" ]; then
	append_asset_to "${ASSETS_DIR}/_etc_exports" /etc/exports
	append_asset_to "${ASSETS_DIR}/_etc_fstab_nas" /etc/fstab
	crontab "${ASSETS_DIR}/_etc_crontabs_root"
	exportfs -afv
else
	append_asset_to "${ASSETS_DIR}/_etc_fail2ban_jail.d_homelab.conf" \
		/etc/fail2ban/jail.d/homelab.conf
	append_asset_to "${ASSETS_DIR}/_etc_fstab" /etc/fstab
	crontab -u "$MY_USER" "${ASSETS_DIR}/_etc_crontabs_${MY_USER}"

	mkdir -p /mnt/data /mnt/docker /mnt/files
	chown "${MY_USER}:${MY_USER}" /mnt/data /mnt/docker /mnt/files

	mount -a || echo "[WARN ] Couldn't mount NFS share to /mnt/"

	mkdir -p "$SSH_DIR"
	ssh_key="${SSH_DIR}/${MY_HOST}"
	[ -f "$ssh_key" ] || ssh-keygen -f "$ssh_key" -N ''

	chown -R "${MY_USER}:${MY_USER}" "$SSH_DIR"
	chmod 700 "$SSH_DIR"
	chmod 644 "${ssh_key}.pub"
	chmod 600 "${ssh_key}"

	ssh-copy-id -i "$ssh_key" "${MY_USER}@${NAS_IP}" >/dev/null 2>&1 || true
fi



set_profile

for service in $SERVICES; do
	rc-update add "$service" default
	rc-service "$service" status || rc-service "$service" start
done

for stack in $STACKS; do
	compose_file="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	if [ ! -f "$compose_file" ]; then
		echo "[WARN ] $compose_file not found"
		continue
	fi

	containers=$(grep -v '^\s*#' "$compose_file" \
		| grep 'container_name' \
		| awk '{print $2}')

	for container in $containers; do
		rsync_container_config "$container" &
	done
	wait

	docker compose -f "$compose_file" up -d --remove-orphans
done

