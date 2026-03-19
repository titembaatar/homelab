# ZFS pools/datasets
ZFS pools:
* `vault` HDDs pool for data
* `flash` NVIMe pool for docker services

ZFS datasets:
* `vault/data` for *arr stack media
* `vault/files` for photos/documents
* `flash/docker` for docker services

## ZFS pools configuration
Run to optimize the datasets :
```bash
zfs set compression=lz4 vault flash
zfs set atime=off vault flash
zfs set recordsize=1M vault/data
zfs set recordsize=128k vault/files flash/docker

chown -R 1000:1000 /vault/data /vault/files /flash/docker
chmod -R 775 /vault/data /vault/files /flash/docker
chmod g+s /vault/data /vault/files /flash/docker
```

## Alpine LXC
### LXC config
The LXC must be **Privileged** and features enabled:
```bash
pct set 100 -features nesting=1,nfs=1
pct set 100 -mp0 /vault/data,mp=/vault/data
pct set 100 -mp1 /vault/files,mp=/vault/files
pct set 100 -mp2 /flash/docker,mp=/flash/docker
pct stop 100 && pct start 100
```

### NFS server
```bash
apk update && apk add nfs-utils
cat <<EOF >> /etc/exports
/mnt/data    10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
/mnt/files   10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
/mnt/docker  10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
EOF
exportfs -afv
rc-update add nfs
rc-service nfs start
```

## Client access
install `nfs-utils` then run:
```bash
sudo mkdir -p /mnt/{data,files,docker}
cat <<EOF >> /etc/exports
10.0.0.8:/mnt/data    /mnt/data   nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
10.0.0.8:/mnt/files   /mnt/files  nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
10.0.0.8:/mnt/docker  /mnt/docker nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
EOF
sudo systemctl daemon-reload
sudo mount -a
```
