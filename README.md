## usage
```bash
git clone ssh://git@codeberg.org/titembaatar/homelab.git $HOME/personal/homelab/
cd $HOME/personal/homelab/
chmod +x $HOME/personal/homelab/runs/install.sh
./runs/install.sh
```

Then use the `homelab` cmd :
```bash
homelab <target_host> <script_path> [script_args...]
```

> [!NOTE]
>
> It's best to have a `~/.ssh/config` configured

## quicky
Turn on all machines with barebone Debian 13 and run:
```bash
chmod +x $HOME/personal/homelab/runs/quicky.sh
$HOME/personal/homelab/runs/quicky.sh
```

> [!WARNING]
>
> check [docs/network.md](./docs/network.md) because it needs some manual steps for networking.

## backup jobs
Must run to initiate and whenever there is a change in the [config.yaml](./scripts/backup/config.yaml) :
```bash
homelab nas $HOME/personal/homelab/scripts/remote/backup_setup.sh
```
