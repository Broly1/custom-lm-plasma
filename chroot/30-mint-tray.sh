#!/bin/sh
# Mint's tray icons (Update Manager, System Reports, ...) in the Plasma system tray, natively.
# They are XApp status icons, which need Cinnamon's tray applet; without one they fall back to an
# X11 icon that a Plasma Wayland session cannot show. xapp-sni-bridge publishes them as Plasma
# tray items instead, so the apps stay Wayland clients. Runs inside the chroot.
set -e
install -m 755 /tmp/mintkde/files/xapp-sni-bridge /usr/libexec/xapp-sni-bridge
cat > /etc/xdg/autostart/xapp-sni-bridge.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=XApp tray icons for Plasma
Comment=Shows Update Manager and other Linux Mint tray icons in the Plasma system tray
Exec=/usr/libexec/xapp-sni-bridge
OnlyShowIn=KDE;
NoDisplay=true
X-KDE-autostart-phase=1
DESKTOP
python3 -m py_compile /usr/libexec/xapp-sni-bridge && rm -rf /usr/libexec/__pycache__
echo "tray: Mint tray icons bridged to the Plasma system tray"
