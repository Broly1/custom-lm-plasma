#!/bin/sh
# Leave the image as clean as Mint ships it. Runs inside the chroot.
set -e
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* /root/.bash_history /root/.cache
rm -f /var/crash/* /var/log/apt/*.log /var/log/dpkg.log /var/cache/debconf/*-old
find /var/log -type f -name '*.gz' -delete
# an image must not carry a machine id or SSH host keys
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id /etc/ssh/ssh_host_*
echo "cleanup: done"
