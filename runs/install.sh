#!/usr/bin/env bash
set -e

homelab_dir="$HOME/personal/homelab"
local_bin="$HOME/.local/bin"

mkdir -p "$local_bin"
ln -sf "$homelab_dir/bin/homelab" "$local_bin/homelab"
chmod +x "$local_bin/homelab"
