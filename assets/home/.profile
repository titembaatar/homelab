ps1_user='\[\e[35m\]\u\[\e[0m\]'
ps1_root='\[\e[31m\]\u\[\e[0m\]'
ps1_hostname='\[\e[33m\]\h\[\e[0m\]'
ps1_path='\[\e[34m\]\w\[\e[0m\]'
ps1_symbol_user='\[\e[36m\]\$\[\e[0m\]'
ps1_symbol_root='\[\e[36m\]%\[\e[0m\]'
if [ "$(id -u)" -eq 0 ]; then
	PS1="${ps1_root}@${ps1_hostname} ${ps1_path} ${ps1_symbol_root} "
else
	PS1="${ps1_user}@${ps1_hostname} ${ps1_path} ${ps1_symbol_user} "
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

