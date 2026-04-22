#!/usr/bin/env bash

if ! command -v fail2ban-client; then
    sudo apt update && sudo apt install fail2ban -y
fi

sudo cp \
    $HOME/personal/homelab/scripts/network/template_fail2ban.conf \
    /etc/fail2ban/jail.d/homelab.conf

sudo systemctl restart fail2ban
