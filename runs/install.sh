#!/usr/bin/env bash
set -e

homelab_bin="$HOME/personal/homelab/bin"
local_bin="$HOME/.local/bin"

chmod +x "$homelab_bin"/*
mkdir -p "$local_bin"
ln -sf "$homelab_bin/homelab" "$local_bin"
ln -sf "$homelab_bin/homelab-rsync" "$local_bin"
