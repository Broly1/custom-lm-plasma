#!/bin/sh
# Start KDE Plasma (Wayland) by default, in the live session and on installed systems.
# Live session: casper's 15autologin sees /usr/bin/sddm and /usr/share/wayland-sessions/plasma.desktop
# and writes [Autologin] User=mint Session=plasma.desktop to /etc/sddm.conf, so nothing else is
# needed there. Installed systems: Plasma is the only session left once Cinnamon is purged.
# Runs inside the chroot.
set -e

[ -f /usr/share/wayland-sessions/plasma.desktop ] || { echo "session: plasma.desktop missing" >&2; exit 1; }

cat >> /etc/sddm.conf.d/zz-mint-kde.conf <<'EOF'

[Autologin]
Session=plasma
EOF

# ---------------------------------------------------------------- default language: English (US)
# The image had no locale, so casper fell back to C.UTF-8 and Plasma's default clock showed a
# 24-hour time over "30 Nov 2026". With en_US.UTF-8 (already in locale-archive) the same default
# clock reads "11:44 AM" over "11/30/26". The clock itself is left at Plasma's defaults, and the
# timezone stays UTC in the live session. casper uses /etc/default/locale as is; the installer
# replaces the language and timezone with the user's choices.
localedef --list-archive | grep -qx 'en_US.utf8' ||
    { echo "session: en_US.UTF-8 is not compiled in" >&2; exit 1; }
echo 'LANG="en_US.UTF-8"' > /etc/default/locale

# ---------------------------------------------------------------- live session only
# Casper turns the screen locker off for GNOME and Kubuntu but not for Plasma on Mint.
# startplasma sources these scripts before the session starts, before the locker reads its config.
mkdir -p /etc/xdg/plasma-workspace/env
cat > /etc/xdg/plasma-workspace/env/mint-live-session.sh <<'EOF'
# Linux Mint KDE Plasma: live-ISO tweaks (does nothing on installed systems)
if grep -qw 'boot=casper' /proc/cmdline 2>/dev/null; then
    kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false
    kwriteconfig6 --file kscreenlockerrc --group Daemon --key LockOnResume false
    kwriteconfig6 --file kwalletrc --group Wallet --key Enabled false
fi
EOF

echo "session: SDDM starts KDE Plasma (Wayland)"
