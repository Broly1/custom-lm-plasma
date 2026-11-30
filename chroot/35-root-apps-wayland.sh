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
#!/bin/sh
# Linux Mint KDE Plasma: open this administrator tool as a native Wayland window under pkexec.
# The real program is $app.real (diverted with dpkg-divert).
if [ "\$(id -u)" = 0 ] && [ -z "\$WAYLAND_DISPLAY" ] && [ -n "\$PKEXEC_UID" ]; then
    for s in /run/user/"\$PKEXEC_UID"/wayland-[0-9]*; do
        case \$s in *.lock) continue ;; esac
        if [ -S "\$s" ]; then
            export WAYLAND_DISPLAY="\$s" GDK_BACKEND=wayland QT_QPA_PLATFORM=wayland
            break
        fi
    done
fi
exec $app.real "\$@"
WRAPPER
    chmod 755 "$app"
done

# Software Sources never sets a program name, so its Wayland app id is "mintSources.py" (from the
# script's file name), which matches no desktop entry: Plasma showed the generic Wayland icon for it
# in the task manager. A copy of its entry with StartupWMClass ties the window to it; it goes in
# /usr/local/share/applications, which comes first in XDG_DATA_DIRS and which package upgrades
# leave alone. (System Administration sets "mintsysadm" itself and already matches.)
mkdir -p /usr/local/share/applications
grep -v '^StartupWMClass=' /usr/share/applications/mintsources.desktop |
    sed '/^\[Desktop Entry\]/a StartupWMClass=mintSources.py' > /usr/local/share/applications/mintsources.desktop
grep -q '^StartupWMClass=mintSources.py$' /usr/local/share/applications/mintsources.desktop ||
    { echo "root-apps: could not add StartupWMClass to Software Sources' entry" >&2; exit 1; }

# root's GTK look: Breeze with the Mint Breeze Dark colours, Mint Breeze icons
for v in gtk-3.0 gtk-4.0; do
    mkdir -p "/root/.config/$v"
    install -m 644 /tmp/mintkde/files/gtk/colors.css "/root/.config/$v/colors.css"
    echo "@import 'colors.css';" > "/root/.config/$v/gtk.css"
done
cat > /root/.config/gtk-3.0/settings.ini <<'INI'
[Settings]
gtk-theme-name=Breeze
gtk-application-prefer-dark-theme=true
gtk-icon-theme-name=MintBreeze-Dark
gtk-cursor-theme-name=breeze_cursors
gtk-cursor-theme-size=24
gtk-font-name=Noto Sans,  10
gtk-decoration-layout=icon:minimize,maximize,close
INI
grep -v -E 'gtk-theme-name|decoration-layout' /root/.config/gtk-3.0/settings.ini > /root/.config/gtk-4.0/settings.ini
echo "root-apps: Software Sources, System Administration and Timeshift open as Wayland windows"
