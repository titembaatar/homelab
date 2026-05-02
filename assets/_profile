if [ "$(id -u)" -eq 0 ]; then
	PS1='\[\e[31m\]\u\[\e[0m\]@\[\e[33m\]\h\[\e[0m\] \[\e[36m\]\w\[\e[0m\] % '
else
	PS1='\[\e[35m\]\u\[\e[0m\]@\[\e[33m\]\h\[\e[0m\] \[\e[36m\]\w\[\e[0m\] \$ '
fi

alias dps="docker ps --format 'table {{.State}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}' | sed -E 's/,? ?\[::\]:[^, ]+//g; s/0.0.0.0://g'"
alias dr="docker restart"
alias dlogs="docker logs -f"

. $(getent passwd 1000 | cut -d: -f6)/personal/homelab/scripts/config/hosts.sh
get_host_config "$(cat /etc/hostname)"

dck() {
	case $1 in
		up) suffix="up -d --remove-orphans" ;;
		down) suffix="down" ;;
	esac

	for stack in $STACKS; do
		docker compose -f "$HOME/personal/homelab/docker/${stack}/docker-compose.yml" $suffix
	done
}

