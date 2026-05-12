# Network
## TLDR
Public traffic hits the router, gets forwarded to Caddy. Caddy handles TLS,
geoblocking, and auth before proxying to services. CrowdSec watches logs and
feeds Caddy's bouncer. Fail2ban handles SSH brute force at the host level.

```
internet -> router -> caddy -> tinyauth -> service
                  ↕
               crowdsec
```

---

## Stack
### Router
Ports forwarded to Caddy host (`10.0.0.11`):
- `80/TCP`
- `443/TCP`
- `443/UDP` (HTTP/3)

### Fail2ban
Runs on the host, protects SSH. Config in [assets/](../assets/_etc_fail2ban_jail.d_homelab.conf)

### CrowdSec
Parses Caddy and SSH logs, detects threats, shares intelligence via the CrowdSec
network. The Caddy bouncer queries CrowdSec's local API on each request and
blocks flagged IPs.

Setup after first start:
```sh
docker exec crowdsec cscli bouncers add caddy-bouncer
```
Copy the key into `docker/crowdsec/.env` as `CROWDSEC_API_KEY`.

### Caddy
Custom build with three plugins:
- `caddy-dns/cloudflare`      : DNS-01 ACME challenge for wildcard certs
- `caddy-crowdsec-bouncer`    : blocks IPs flagged by CrowdSec
- `caddy-maxmind-geolocation` : country-level geoblocking

Cloudflare API token setup:
- Cloudflare Dashboard -> My Profile -> API Tokens
- Create Token -> Edit zone DNS template
- Permissions: Zone / DNS / Edit, Zone / Zone / Read
- Zone Resources: domain
- Save in `docker/caddy/.env` as `CF_API_TOKEN`

MaxMind license key:
- [maxmind.com](https://www.maxmind.com) -> account -> License Keys
- Save in `secrets/maxmind-license-key`

Caddyfile structure:
- Global                         : ACME via Cloudflare DNS, CrowdSec bouncer, access logging
- `(logging)` snippet            : per-service JSON log files
- `(geoblock)` snippet           : country allowlist via MaxMind, returns 403 otherwise
- `(tinyauth_forwarder)` snippet : forwards auth check to TinyAuth
- Catch-all on `:80`/`:443`        : returns 403 for unmatched hosts

### TinyAuth
Lightweight auth middleware. Caddy forwards requests to TinyAuth before proxying
to protected services. Users stored in `/docker/tinyauth/config/users`.
