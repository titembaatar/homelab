# Networking

## Generate CrowdSec API Key
After starting CrowdSec container:
```bash
docker exec crowdsec cscli bouncers add caddy-bouncer
```

Copy in `docker/crowdsec/.env`

## Generate Cloudflare API Token
* In Cloudflare Dashboard -> My Profile -> API Tokens
* Create Token -> Use template Edit zone DNS
* Permissions:
    * Zone -> DNS -> Edit
    * Zone -> Zone -> Read
* Zone Resources: domain name
* Create token

Save in `docker/crowdsec/.env`

## Open Ports on Router
Forward these ports to Caddy host:
* 80/TCP -> 80
* 443/TCP -> 443
* 443/UDP -> 443

