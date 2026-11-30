#!/bin/sh
# Leave the image as clean as Mint ships it. Runs inside the chroot.
set -e
apt-get clean
# Keep /var/lib/apt/lists, as Mint does: Update Manager reports "Your APT configuration is corrupt"
# when `apt-cache policy` shows no Mint repository (which needs the lists), and Software Manager
# would start empty. Only the partial downloads go.
rm -rf /var/lib/apt/lists/partial/* /tmp/* /var/tmp/* /root/.bash_history /root/.cache
rm -f /var/crash/* /var/log/apt/*.log /var/log/dpkg.log /var/cache/debconf/*-old
find /var/log -type f -name '*.gz' -delete
# an image must not carry a machine id or SSH host keys
: > /etc/machine-id
rm -f /var/lib/dbus/machine-id /etc/ssh/ssh_host_*
# the Mint layer must be visible to apt, or Update Manager refuses to work
LC_ALL=C apt-cache policy >/tmp/policy.out 2>/tmp/policy.err
grep -q '^ *700 .*/upstream.*Packages' /tmp/policy.out ||
    { echo "cleanup: apt-cache policy shows no Mint repository; Update Manager would call APT corrupt" >&2; exit 1; }
[ -s /tmp/policy.err ] && { echo "cleanup: apt-cache policy warns:" >&2; cat /tmp/policy.err >&2; exit 1; }
rm -f /tmp/policy.out /tmp/policy.err
echo "cleanup: done"
