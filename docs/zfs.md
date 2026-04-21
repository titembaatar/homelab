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
zfs set xattr=sa vault flash
zfs set recordsize=1M vault/data
zfs set recordsize=16k vault/files flash/docker
zfs set logbias=latency flash/docker

chown 1000:1000 /vault/data /vault/files /flash/docker
chmod 0775 /vault/data /vault/files /flash/docker
chmod g+s /vault/data /vault/files /flash/docker
```

## Alpine LXC
### LXC config
The LXC must be **Privileged** and features enabled:
```bash
pct set 100 -features nesting=1,mount=nfs -mp0 /vault/data,mp=/vault/data -mp1 /vault/files,mp=/vault/files -mp2 /flash/docker,mp=/flash/docker
```

### NFS server
```bash
apk update && apk add nfs-utils
cat <<EOF >> /etc/exports
/vault/data    10.0.0.0/24(rw,async,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
/vault/files   10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
/flash/docker  10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
EOF
exportfs -afv
rc-update add nfs
rc-service nfs start
```

## Client access
install `nfs-utils` then run:
```bash
sudo mkdir -p /mnt/{data,files,docker}
cat <<EOF >> /etc/fstab
10.0.0.10:/vault/data    /mnt/data   nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
10.0.0.10:/vault/files   /mnt/files  nfs rw,defaults,hard,_netdev,noatime,nodiratime 0 0
10.0.0.10:/flash/docker  /mnt/docker nfs rw,defaults,hard,_netdev,noatime,nodiratime 0 0
EOF
sudo systemctl daemon-reload
sudo mount -a
```
