#!/bin/sh
# Mint's administrator tools that run as root (Software Sources, System Administration, Timeshift,
# the release upgrader) are started through pkexec, which only passes on the X11 display, so they
# would open through XWayland. Each gets a wrapper at its own path (so its polkit policy still
# matches) that points it at the Wayland socket of the user who ran pkexec ($PKEXEC_UID), and
# root gets Plasma's Mint Breeze Dark GTK colours, since a root app cannot read the user's
# theme settings over D-Bus. Runs inside the chroot.
set -e
APPS="/usr/bin/mintsources /usr/bin/mintsysadm /usr/bin/timeshift-gtk /usr/bin/mint-release-upgrade-root"

for app in $APPS; do
    [ -e "$app" ] || [ -e "$app.real" ] || { echo "root-apps: $app not installed, skipped"; continue; }
    dpkg-divert --quiet --local --rename --divert "$app.real" --add "$app"
    cat > "$app" <<WRAPPER
#!/bin/bash
# Linux Mint KDE Plasma: open this administrator tool as a native Wayland window under pkexec.
# The real program is $app.real (diverted with dpkg-divert). It runs under its own name (exec -a):
# a GTK program takes its Wayland app id from that name, and Plasma finds the window's icon
# through it ($(basename "$app") matches its menu entry, $(basename "$app").real matches nothing).
if [ "\$(id -u)" = 0 ] && [ -z "\$WAYLAND_DISPLAY" ] && [ -n "\$PKEXEC_UID" ]; then
    for s in /run/user/"\$PKEXEC_UID"/wayland-[0-9]*; do
        case \$s in *.lock) continue ;; esac
        if [ -S "\$s" ]; then
            export WAYLAND_DISPLAY="\$s" GDK_BACKEND=wayland QT_QPA_PLATFORM=wayland
            break
        fi
    done
fi
exec -a $app $app.real "\$@"
WRAPPER
    chmod 755 "$app"
done

# root's GTK look: the same dark Breeze setup 20-theme.sh gives new users in /etc/skel
mkdir -p /root/.config
for v in gtk-3.0 gtk-4.0; do
    [ -f "/etc/skel/.config/$v/settings.ini" ] || { echo "root-apps: /etc/skel/.config/$v missing" >&2; exit 1; }
    rm -rf "/root/.config/$v"; cp -a "/etc/skel/.config/$v" "/root/.config/$v"
done
echo "root-apps: Software Sources, System Administration and Timeshift open as Wayland windows"
