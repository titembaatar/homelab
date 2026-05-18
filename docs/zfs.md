# ZFS
## Pools and datasets
Pools:
- `vault` : HDDs, for data
- `flash` : NVMe, for docker services

Datasets:
- `vault/data`   : *arr stack media
- `vault/files`  : photos and documents
- `flash/docker` : docker services

## Optimizations
```sh
# ZFS optimisation
zfs set compression=lz4 vault flash
zfs set atime=off vault flash
zfs set xattr=sa vault flash
zfs set recordsize=1M vault/data
zfs set recordsize=16k vault/files flash/docker
zfs set logbias=latency flash/docker

# Permissions
chown 1000:1000 /vault/data /vault/files /flash/docker
chmod 0775 /vault/data /vault/files /flash/docker
chmod g+s /vault/data /vault/files /flash/docker
```

- `compression=lz4` : good default for all pools
- `atime=off`       : disables access time updates on read, reduces write amplification
- `xattr=sa`        : stores extended attributes in inodes instead of hidden files, improves performance for small files
- `recordsize=1M`   : large record size for sequential media files
- `recordsize=16k`  : smaller record size for mixed random/sequential workloads (docker, documents)
- `logbias=latency` : prefers low-latency writes for the docker dataset, avoids ZIL (ZFS intent log) for sync writes
- `g+s`             : setgid, new files inherit the group (1000), avoids permission issues across containers

## Backup
Handled by `scripts/backup/zfs.sh`, see [docs/scripts.md](./scripts.md).
