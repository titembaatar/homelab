#!/usr/bin/env bash

set -e

log() {
	case $1 in
		inf) echo "[$(date)] [ INFO ] $2" ;;
		err) echo "[$(date)] [ERROR ] $2" ;;
		suc) echo "[$(date)] [ YATA!] $2" ;;
		war) echo "[$(date)] [ WARN ] $2" ;;
		hlt) echo "[$(date)] [HEALTH] $2" ;;
	esac
}

log inf "NFS Server starting..."
mkdir -p /mnt/data /mnt/files /mnt/docker

log inf "Exporting file systems..."
exportfs -rav

log inf "Starting rpcbind..."
rpcbind -w

log inf "Starting NFS daemon..."
rpc.nfsd --no-udp --no-nfs-version 2 --no-nfs-version 3 8

log inf "Starting rpc.mountd..."
rpc.mountd --no-udp --no-nfs-version 2 --no-nfs-version 3

log suc "NFS Server startup completed"

log inf "Current exports:"
exportfs -v

log inf "RPC services status:"
rpcinfo -p localhost | cat

trap 'log err "SIGTERM received - shutting down NFS..."; exportfs -uav; rpc.nfsd 0; exit 0' TERM INT

log inf "Entering health monitoring loop"
while true; do
    if ! pidof rpc.mountd > /dev/null || ! pidof rpc.nfsd > /dev/null; then
        log err "NFS services (mountd or nfsd) have died! Container will restart."
        exit 1
    fi

    if [ $(( $(date +%s) % 300 )) -eq 0 ]; then   # every 5 minutes
        log hlt "NFS server is running normally | Exports:"
        exportfs -v | cat
    fi

    sleep 30
done
