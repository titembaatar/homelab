#!/usr/bin/env bash
set -e

username="titem"

if ! command -v docker >/dev/null 2>&1; then
    sudo apt update
    sudo apt install ca-certificates curl
    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc

    sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
EOF

    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

sudo usermod -aG docker "$username"

sudo curl https://raw.githubusercontent.com/jesseduffield/lazydocker/master/scripts/install_update_linux.sh | bash

user_home=$(getent passwd "$username" | cut -d: -f6)
user_bashrc="$user_home/.bashrc"
path_line="export PATH=\$HOME/.local/bin:\$PATH"
alias_line="alias lzd=\"lazydocker\""

if ! grep -qF "$path_line" "$user_bashrc" 2>/dev/null; then
    echo "$path_line" >> "$user_bashrc"
fi

if ! grep -qF "$alias_line" "$user_bashrc" 2>/dev/null; then
    echo "$alias_line" >> "$user_bashrc"
fi

echo "Log out and back in for group membership to take effect"
