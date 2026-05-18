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
Port forwards (80/TCP, 443/TCP, 443/UDP) go to the Caddy host (`10.0.0.11`)

### Security
- Fail2ban: Protects SSH on the host level
- CrowdSec: Parses Caddy and SSH logs, blocks bad IPs. Feeds the Caddy bouncer
- TinyAuth: Lightweight auth middleware. Caddy forwards requests to Tinyauth
before proxying to protected services. Users stored in `/docker/tinyauth/config/users`

### Caddy
Custom build with plugins:
- `caddy-dns/cloudflare`: DNS ACME challenge for wildcard certs
- `caddy-crowdsec-bouncer`: blocks IPs flagged by CrowdSec
- `caddy-maxmind-geolocation`: country-level geoblocking

#### Setup
##### Cloudflare
1. Dashboard -> My Profile -> API Tokens
2. Create Token -> Edit zone DNS template
3. Permissions: Zone / DNS / Edit, Zone / Zone / Read
4. Zone Resources: domain
5. Save in `docker/caddy/.env` as `CF_API_TOKEN`

##### Crowdsec
1. Run after starting crowdsec container :
```sh
docker exec crowdsec cscli bouncers add caddy-bouncer
```
2. Copy the key into `docker/crowdsec/.env` as `CROWDSEC_API_KEY`

##### Maxmind
1. [maxmind.com](https://www.maxmind.com) -> account -> License Keys
2. Save in `secrets/maxmind-license-key`

#### Caddyfile structure
- Global: ACME via Cloudflare DNS, CrowdSec bouncer, access logging
- `(logging)` snippet: per-service JSON log files
- `(geoblock)` snippet: country allowlist via MaxMind, returns 403 otherwise
- `(tinyauth_forwarder)` snippet: forwards auth check to TinyAuth
- Catch-all on `:80`/`:443`: returns 403 for unmatched hosts

