# SSH
SSH keys are stored in Proton Pass, one key per device:
* using Proton Pass CLI as SSH agent, no private key on disk
* servers only accept public keys, no password login, no root login

## Devices
### install pass-cli
```bash
curl -fsSL https://proton.me/download/pass-cli/install.sh | bash
pass-cli login
pass-cli --version
```

### keys
Keys are stored in the `ssh_keys` vault.

Generate a new key:
```bash
pass-cli item create ssh-key generate --vault-name ssh_keys --title desktop
```

Or import an existing one:
```bash
pass-cli item create ssh-key import --from-private-key ~/.ssh/id_ed25519 --vault-name ssh_keys --title laptop
```

### agent service
Create a personal access token in Proton Pass (scoped to the `ssh_keys` vault, read-only) in `~/.ssh/proton_agent.env`:
```env
PROTON_PASS_PERSONAL_ACCESS_TOKEN=pst_...::...
```

Create `~/.config/systemd/user/proton_pass_ssh_agent.service`:
```ini
[Unit]
Description=Proton Pass SSH agent
After=graphical-session.target

[Service]
EnvironmentFile=%h/.ssh/proton_agent.env
ExecStartPre=-%h/.local/bin/pass-cli logout --force
ExecStartPre=%h/.local/bin/pass-cli login
ExecStart=%h/.local/bin/pass-cli ssh-agent start --vault-name ssh_keys
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
```

Then enable:
```bash
systemctl --user daemon-reload
systemctl --user enable --now proton_pass_ssh_agent.service
systemctl --user status proton_pass_ssh_agent.service
```

### ssh config `~/.ssh/config`
```
Host  *
  User  titem
  IdentityAgent ~/.ssh/proton-pass-agent.sock
```

## Servers
Change ssh config `/etc/ssh/sshd_config` to:
```
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
```

Then add the proton keys to `~/.ssh/authorized_keys`

Finally restart sshd:
```bash
doas rc-service sshd restart
```

## Troubleshooting
```bash
systemctl --user status proton_pass_ssh_agent.service
journalctl --user -u proton_pass_ssh_agent -e
pass-cli ssh-agent debug --vault-name ssh_keys
```

* `start-limit-hit`: run the `ExecStart` command by hand to see the error, then `systemctl --user reset-failed proton_pass_ssh_agent.service`
* exits right away: not logged in, `pass-cli login`
* wrong vault name: `pass-cli vault list`

