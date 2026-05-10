#!/usr/bin/env sh

IP_NAS="10.0.0.10"

MY_HOST=$(cat /etc/hostname)
MY_USER=$(getent passwd 1000 | cut -d: -f1)

DIR_HOME=$(getent passwd 1000 | cut -d: -f6)
DIR_CONFIG="${DIR_HOME}/.config"
DIR_BTOP="${DIR_CONFIG}/btop"
DIR_SSH="${DIR_HOME}/.ssh"
DIR_DOCKER="/docker"
DIR_HOMELAB="${DIR_HOME}/personal/homelab"
DIR_ASSETS="${DIR_HOMELAB}/assets"
DIR_COMPOSE="${DIR_HOMELAB}/docker"

PKGS=""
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
	name_container="$1"
	dir_container="${DIR_DOCKER}/${name_container}/"

	mkdir -p "$dir_container"
	chown "${MY_USER}:${MY_USER}" "$dir_container"

	if [ "$MY_HOST" = "nas" ]; then
		rsync -avz --delete \
			"/flash/docker/${name_container}/" \
			"$dir_container"
	else
		rsync -avz --delete -e "ssh" \
			"${IP_NAS}:/flash/docker/${name_container}/" \
			"$dir_container"
	fi
}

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

if ! nc -z "$IP_NAS" 22; then
	echo "[ERROR] NAS's SSH port not open"
	exit 1
fi

. "${DIR_HOMELAB}/scripts/config/hosts.sh"
get_host_config "$MY_HOST" || exit 1

apk update && apk upgrade
apk add $PKGS
chsh -s /bin/bash "$MY_USER"
if ! groups "$MY_USER" | grep -qw 'docker'; then
	addgroup "$MY_USER" docker
fi

mkdir -p "$DIR_DOCKER" "$DIR_BTOP/themes"
chown -R "${MY_USER}:${MY_USER}" "$DIR_DOCKER" "$DIR_BTOP"
ln -sf "${DIR_ASSETS}/btop.conf" "${DIR_BTOP}/btop.conf"
ln -sf "${DIR_ASSETS}/btop_sarnai.theme" "${DIR_BTOP}/themes/sarnai.theme"
crontab -u "$MY_USER" "${DIR_ASSETS}/_etc_crontabs_${MY_USER}"

case $MY_HOST in
	nas)
		crontab "${DIR_ASSETS}/_etc_crontabs_root"
		append_asset_to "${DIR_ASSETS}/_etc_exports" /etc/exports || exit 1
		append_asset_to "${DIR_ASSETS}/_etc_fstab_nas" /etc/fstab || exit 1
		exportfs -afv
		;;
	*)
		mkdir -p /mnt/data /mnt/docker /mnt/files "$DIR_SSH"
		chown "${MY_USER}:${MY_USER}" \
			/mnt/data /mnt/docker /mnt/files "$DIR_SSH"

		append_asset_to "${DIR_ASSETS}/_etc_fstab" /etc/fstab || exit 1
		append_asset_to "${DIR_ASSETS}/_etc_fail2ban_jail.d_homelab.conf" \
			/etc/fail2ban/jail.d/homelab.conf \
			|| exit 1

		ssh_key="${DIR_SSH}/internal_${MY_USER}@${MY_HOST}"
		if [ ! -f "$ssh_key" ]; then
			passphrase=$(cat "${DIR_HOMELAB}/secrets/ssh-passphrase-${MY_HOST}")
			ssh-keygen -t ed25519 -f "$ssh_key" -N "$passphrase"
		fi

		chmod 700 "$DIR_SSH"
		chmod 644 "${ssh_key}.pub"
		chmod 600 "${ssh_key}"

		if ! ssh-copy-id -n -i "$ssh_key" "${MY_USER}@${IP_NAS}" 2>/dev/null; then
			ssh-copy-id -o StrictHostKeyChecking=accept-new \
				-i "$ssh_key" "${MY_USER}@${IP_NAS}"
		fi

		if ! mount -a; then
			echo "[ERROR] Couldn't mount NFS shares to /mnt/"
			exit 1
		fi
		;;
esac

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

