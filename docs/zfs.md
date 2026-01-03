# ZFS pools/datasets
ZFS pools:
* `vault` HDDs pool for data
* `flash` NVIMe pool for docker services

ZFS datasets:
* `vault/data` for *arr stack media
* `vault/files` for photos/documents
* `flash/docker` for docker services

## ZFS datasets config
```bash
zfs set compression=lz4 vault flash
zfs set atime=off vault flash
zfs set recordsize=1M vault/data
zfs set recordsize=128k vault/files flash/docker
```

## users and groups setup
```bash
groupadd -g 2000 nfs-share || echo "Group nfs-share already exists"
getent group nfs-share
adduser titem
usermod -aG nfs-share,sudo titem
```

> [NOTE]
>
> GID 2000 for `nfs-share` is used for SMB grouping. NFS access uses `all_squash` mapping.


### directory permissions
```bash
chown -R 1000:1000 /vault/data /vault/files /flash/docker
chmod -R 775 /vault/data /vault/files /flash/docker
chmod g+s /vault/data /vault/files /flash/docker
```

## NFS
```bash
apt update && apt install nfs-kernel-server -y
```

### exports (`/etc/exports`)
```ini
/vault/data   10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
/vault/files  10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
/flash/docker 10.0.0.0/24(rw,sync,no_subtree_check,all_squash,anonuid=1000,anongid=1000)
```

Then restart:
```bash
exportfs -ra
systemctl restart nfs-kernel-server
systemctl enable nfs-kernel-server
systemctl status nfs-kernel-server
showmount -e localhost
```

The output should show all configured exports with the `10.0.0.0/24` client specification.

## SMB/Samba
```bash
apt update && apt install samba samba-common -y
```

### shares
Back up existing configuration and create new setup:
```bash
cp /etc/samba/smb.conf /etc/samba/smb.conf.backup.$(date +%F)
```

Add the following to `/etc/samba/smb.conf`:
```ini
[global]
    workgroup = WORKGROUP
    server string = File Server
    security = user
    map to guest = bad user
    log file = /var/log/samba/%m.log
    max log size = 50
    passdb backend = tdbsam

[data]
    path = /vault/data
    comment = Media Files (vault/data)
    browseable = yes
    writable = yes
    create mask = 0664
    directory mask = 0775
    valid users = @nfs-share

[files]
    path = /vault/files
    comment = Photos and Documents (vault/files)
    browseable = yes
    writable = yes
    create mask = 0664
    directory mask = 0775
    valid users = @nfs-share

[docker]
    path = /flash/docker
    comment = Docker Services (flash/docker)
    browseable = yes
    writable = yes
    create mask = 0664
    directory mask = 0775
    valid users = @nfs-share
```

finally, setup password and restart:
```bash
smbpasswd -a titem
systemctl enable --now smbd nmbd
systemctl status smbd nmbd
```

## client access
```bash
sudo dnf update && dnf install nfs-utils cifs-utils -y
sudo mkdir -p /mnt/{data,files,docker}
```

**NFS Mounts:**
```fstab
10.0.0.10:/vault/data   /mnt/data   nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
10.0.0.10:/vault/files  /mnt/files  nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
10.0.0.10:/flash/docker /mnt/docker nfs rw,defaults,soft,_netdev,noatime,nodiratime 0 0
```

And mount all shares:
```bash
sudo mount -a
```
