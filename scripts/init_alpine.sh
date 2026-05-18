#!/usr/bin/env sh

_dir_home=$(getent passwd 1000 | cut -d: -f6)
. "${_dir_home}/personal/homelab/scripts/config/env.sh"
unset _dir_home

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

	rsync -avz --delete -e "ssh" \
		"${IP_NAS}:/flash/docker/${name_container}/" \
		"$dir_container"
}

set_profile() {
	file_profile="${DIR_HOME}/.profile"

	[ ! -f "$file_profile" ] && touch "$file_profile"

	append_asset_to "${DIR_ASSETS}/home/.profile" "$file_profile" || exit 1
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

mkdir -p "$DIR_BTOP/themes"
chown -R "${MY_USER}:${MY_USER}" "$DIR_BTOP"
ln -sf "${DIR_ASSETS}/home/.config/btop/btop.conf" "${DIR_BTOP}/btop.conf"
ln -sf "${DIR_ASSETS}/home/.config/btop/themes/sarnai.theme" "${DIR_BTOP}/themes/sarnai.theme"

case $MY_HOST in
	nas)
		crontab "${DIR_ASSETS}/etc/crontabs/root"
		append_asset_to "${DIR_ASSETS}/etc/exports" /etc/exports || exit 1
		append_asset_to "${DIR_ASSETS}/etc/fstab_nas" /etc/fstab || exit 1
		append_asset_to "${DIR_ASSETS}/etc/ssh/sshd_config.d/homelab.conf" \
			/etc/ssh/sshd_config.d/homelab.conf || exit 1
		exportfs -afv
		;;
	*)
		mkdir -p /mnt/data /mnt/docker /mnt/files \
			"$DIR_SSH" "$DIR_DOCKER"
		chown "${MY_USER}:${MY_USER}" \
			/mnt/data /mnt/docker /mnt/files \
			"$DIR_SSH" "$DIR_DOCKER"

		crontab -u "$MY_USER" "${DIR_ASSETS}/etc/crontabs/${MY_USER}"
		append_asset_to "${DIR_ASSETS}/etc/fstab" /etc/fstab || exit 1
		append_asset_to "${DIR_ASSETS}/etc/fail2ban/jail.d/homelab.conf" \
			/etc/fail2ban/jail.d/homelab.conf \
			|| exit 1

		ssh_key="${DIR_SSH}/internal_${MY_USER}@${MY_HOST}"
		if [ ! -f "$ssh_key" ]; then
			passphrase=$(cat "${DIR_SECRETS}/ssh-passphrase-${MY_HOST}")
			ssh-keygen -t ed25519 -f "$ssh_key" -N "$passphrase"
		fi

		chmod 700 "$DIR_SSH"
		chmod 600 "${ssh_key}" "${ssh_key}.pub"

		if ! ssh-copy-id -n -i "$ssh_key" "${MY_USER}@${IP_NAS}" 2>/dev/null; then
			ssh-copy-id -o StrictHostKeyChecking=accept-new \
				-i "$ssh_key" "${MY_USER}@${IP_NAS}"
		fi

		if ! grep 'Host\tnas' "${DIR_SSH}/config" 1>/dev/null; then
			printf '%s\t%s\n\t%s\t%s\n\t%s\t\t%s\n\t%s\t%s\n' \
				"Host" "nas" \
				"HostName" "$IP_NAS" \
				"User" "$MY_USER" \
				"IdentityFile" "\~/.ssh/${ssh_key}" \
				| tee -a "${DIR_SSH}/config"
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
	if ! rc-service "$service" status; then
		rc-service "$service" start
	else
		rc-service "$service" restart
	fi
done

for stack in $STACKS; do
	compose_file="${DIR_COMPOSE}/${stack}/docker-compose.yml"

	if [ ! -f "$compose_file" ]; then
		echo "[WARN ] $compose_file not found"
		continue
	fi

	if [ "$MY_HOST" != "nas" ]; then
		containers=$(grep -v '^\s*#' "$compose_file" \
			| grep 'container_name' \
			| awk '{print $2}')

		for container in $containers; do
			rsync_container_config "$container" &
		done
		wait
	fi

	docker compose -f "$compose_file" up -d --remove-orphans
done

