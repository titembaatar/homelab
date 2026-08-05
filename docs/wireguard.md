# wireguard
## setup
### server
#### install
```sh
doas apk update
doas apk add wireguard-tools
```

#### keys generation
To generate the pair of wireguard's keys:
```sh
$(umask 077; wg genkey | tee privatekey | wg pubkey > publickey)
```

#### `/etc/wireguard/wg0.conf`
```ini
[Interface]
Address = 10.10.0.11/24 # address of the server on VPN
ListenPort = 51820 # default port
PrivateKey = <server-private-key>

# Peers added below, one [Peer] block per client
# [Peer]
# PublicKey = <client-public-key>
# AllowedIPs = 10.10.0.X/32 # client address on VPN
```

> [!NOTE]
> after adding a peer, reload config with
> `wg-quick down wg0 && wg-quick up wg0`

#### start wireguard's service
```sh
rc-update add wg-quick.wg0 default
rc-service wg-quick.wg0 start
```

> [!NOTE]
> possibility to check status with
> `wg show`

### Clients
#### install
1. fedora: `sudo dnf in wireguard-tools`
2. gentoo: `doas emerge --ask net-vpn/wireguard-tools`
3. alpine: `doas apk add wireguard-tools`

#### keys generation
To generate the pair of wireguard's keys:
```sh
$(umask 077; wg genkey | tee privatekey | wg pubkey > publickey)
```

#### `/etc/wireguard/wg0.conf`
```ini
[Interface]
PrivateKey = <client-private-key>
Address = 10.10.0.X/24 # client address on vpn
DNS = 1.1.1.1 # default

[Peer]
PublicKey = <server-public-key>
Endpoint = <server-public-ip>:51820 # /!\ need open port on router
AllowedIPs = 10.10.0.0/24
PersistentKeepalive = 25
```

#### start wireguard's service
1. fedora: `sudo systemctl enable --now wg-quick@wg0`
2. gentoo: `rc-update add wg-quick.wg0 default && rc-service wg-quick.wg0 start`
3. alpine: `rc-update add wg-quick.wg0 default && rc-service wg-quick.wg0 start`

## Exit node / full tunnel (optional)
Routes all client internet traffic through the server.

### Server
#### `/etc/sysctl.conf`
```
net.ipv4.ip_forward=1
```

and reload with `sysctl -p`

#### `wg0.conf`
add PostUp/PostDown to the `[Interface]`
```ini
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE
```

> [!NOTE]
> replace `eth0` with the actual outbound iface

### Client
#### `wg0.conf`
replace the `AllowedIPs` line of the `[Peer]`
```ini
AllowedIPs = 0.0.0.0/0, ::/0
```

## Troubleshooting
- No handshake: check `Endpoint` is the server's **public** IP:port, not the tunnel IP
- Handshake OK but nothing routes: forwarding/NAT rules missing on server (see exit node section)
- SSH/TCP hangs after connecting: MTU issue, lower `MTU = 1280` under `[Interface]` on the client
