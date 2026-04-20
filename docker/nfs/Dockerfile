FROM alpine:latest

RUN apk add --no-cache --update --verbose nfs-utils bash iproute2 && \
	rm -rf /var/cache/apk /tmp /sbin/halt /sbin/poweroff /sbin/reboot && \
	mkdir -p /var/lib/nfs/rpc_pipefs /var/lib/nfs/v4recovery && \
	echo "rpc_pipefs    /var/lib/nfs/rpc_pipefs rpc_pipefs      defaults        0       0" >> /etc/fstab && \
	echo "nfsd  /proc/fs/nfsd   nfsd    defaults        0       0" >> /etc/fstab

COPY exports /etc/
COPY nfsd.sh /usr/bin/nfsd.sh

RUN chmod +x /usr/bin/nfsd.sh

HEALTHCHECK --interval=30s --timeout=10s --start-period=20s --retries=3 \
	CMD sh -c 'pidof rpc.nfsd && pidof rpc.mountd && exportfs | grep -q /mnt || exit 1'

ENTRYPOINT ["/usr/bin/nfsd.sh"]
