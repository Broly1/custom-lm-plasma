#!/bin/sh
# Swap Cinnamon + LightDM for KDE Plasma + SDDM, keeping the Linux Mint tools.
#
# Based on how the mint27 test VM was converted, with two changes:
#  - minimal Plasma plus a chosen set of KDE apps instead of kde-standard, which also brings
#    KMail/KOrganizer/Akonadi (Mint already ships Thunderbird)
#  - generic GNOME/GTK apps are replaced by their KDE counterparts; Mint's own apps
#    (Update Manager, Software Manager, Timeshift, Warpinator, Hypnotix, Sticky...) all stay.
# Runs inside the chroot.
set -e
export DEBIAN_FRONTEND=noninteractive
APT="apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold"

KDE_PACKAGES="
    kde-plasma-desktop plasma-session-wayland plasma-nm plasma-pa bluedevil powerdevil kscreen
    plasma-widgets-addons plasma-wallpapers-addons plasma-runners-addons plasma-dataengines-addons
    polkit-kde-agent-1 xdg-desktop-portal-kde kde-config-gtk-style breeze-gtk-theme
    sddm sddm-theme-breeze kde-config-sddm kde-config-screenlocker kde-config-flatpak
    kinfocenter kmenuedit khelpcenter plasma-systemmonitor plasma-disks plasma-firewall
    plasma-browser-integration kio-extras kio-admin ffmpegthumbs kdegraphics-thumbnailers
    dolphin konsole kate okular gwenview ark kcalc kcharselect kwalletmanager
    filelight print-manager kde-spectacle haruna elisa skanpage kolourpaint
    qbittorrent kdeconnect libreoffice-kf6"

# Apps with a KDE counterpart above (Cinnamon's own apps are in CINNAMON_PACKAGES), so the menu has
# one app per job. Thingy (Mint's document library) needs Xreader; Okular replaces both. Mint 27's
# System Monitor (superlight), Terminal (velocitty) and Archive Manager (unfold): Plasma System
# Monitor, Konsole and Ark. KWrite (only recommended by kde-baseapps): Kate. Book Reader (xepub):
# Okular reads EPUB. KFind (only recommended by kde-baseapps): Dolphin's search.
GTK_REPLACED="
    xed xreader xviewer pix drawing celluloid rhythmbox transmission-gtk transmission-common
    gnome-calculator gnome-font-viewer gucharmap seahorse simple-scan
    system-config-printer gnome-screenshot gnome-system-monitor baobab gnome-terminal
    onboard gufw blueman touchegg libreoffice-gtk3 thingy
    superlight velocitty unfold kwrite xepub kfind"

CINNAMON_PACKAGES="
    mint-meta-cinnamon cinnamon cinnamon-core cinnamon-session cinnamon-common
    cinnamon-control-center cinnamon-settings-daemon cinnamon-screensaver cinnamon-desktop-data muffin
    nemo nemo-data nemo-emblems nemo-share nemo-preview python-nemo lightdm slick-greeter lightdm-settings
    cinnamon-control-center-data cinnamon-l10n cinnamon-session-common libcinnamon-control-center1
    libcinnamon-menu-3-0 libcinnamon-menu-3-0-dbg cinnamon-dbg cinnamon-control-center-dbg"

# Left behind by Mint's Cinnamon ISO, which marks every package as manually installed, so autoremove
# never takes them: Cinnamon's JavaScript engine and window manager data, Nemo's extension library,
# LightDM's library, the XApp desktop portal (Cinnamon/MATE/Xfce only), and a MATE panel with Mint's
# MATE menu and Metacity. Nothing else depends on them (checked against the built image).
DESKTOP_LEFTOVERS="
    cjs libcjs0 libcjs-dbg muffin-common gir1.2-nemo-3.0 libnemo-extension1 liblightdm-gobject-1-0
    xdg-desktop-portal-xapp
    mintmenu mate-panel mate-panel-common mate-desktop mate-desktop-common mate-menus mate-polkit
    mate-polkit-common metacity metacity-common libmetacity3 libmateweather1t64 libmateweather-common
    libmate-panel-applet-4-1 libmate-menu2 libmate-desktop-2-17t64 gir1.2-matepanelapplet-4.0
    gir1.2-matemenu-2.0 gir1.2-matedesktop-2.0"

# One updater: Update Manager. It already updates Plasma (Plasma comes from the Ubuntu archive like
# every other package) and Flatpaks. Discover would be a second updater with its own notifier, and it
# pulls in unattended-upgrades, a third one that installs updates on its own; stock Mint ships
# neither. Plasma Welcome duplicates Mint Welcome. Discover's snap backend is useless on Mint, which blocks snapd.
PLASMA_DUPLICATES="plasma-discover plasma-discover-notifier plasma-discover-backend-snap
    plasma-discover-backend-fwupd plasma-discover-backend-flatpak plasma-discover-common plasma-welcome"

# must survive: the live session and installer, and the Mint tools
KEEP="live-installer mint-live-session casper mintwelcome mintupdate mintinstall mintsources mintdrivers
    mintreport mintstick mintbackup mintsystem mintsysadm mintlocale mint-common mint-info-cinnamon
    mint-artwork mint-themes mint-x-icons mint-y-icons mint-l-icons mint-mirrors mint-translations
    timeshift warpinator webapp-manager hypnotix sticky bulky captain fingwit gnome-disk-utility
    mint-backgrounds-wallpapers xapps-common python3-xapp gir1.2-xapp-1.0 firefox thunderbird
    libreoffice-writer libreoffice-calc libreoffice-impress flatpak"

installed() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'ok installed'; }
only_installed() { for p in "$@"; do installed "$p" && printf '%s ' "$p"; done; return 0; }

apt-get update

echo "sddm shared/default-x-display-manager select sddm" | debconf-set-selections
$APT install $KDE_PACKAGES

# keep the Mint tools and the KDE apps when metapackages go
# shellcheck disable=SC2046  # one package name per word
keep="$(only_installed $KEEP $(dpkg-query -W -f='${Package}\n' 'mint-backgrounds-*' 2>/dev/null)) $KDE_PACKAGES"
apt-mark manual $keep >/dev/null

purge=$(only_installed $CINNAMON_PACKAGES $DESKTOP_LEFTOVERS $GTK_REPLACED $PLASMA_DUPLICATES budgie-sddm-theme)

# dry run first: stop if the purge would take anything we keep
gone=$(apt-get -s purge $purge | sed -n 's/^Purg \([^ ]*\).*/\1/p')
bad=""
for p in $keep; do echo "$gone" | grep -qx "$p" && bad="$bad $p"; done
if [ -n "$bad" ]; then
    echo "packages: the purge would also remove:$bad" >&2
    exit 1
fi
$APT purge $purge
rm -f /etc/sddm.conf.d/50-ubuntu-budgie.conf
$APT autoremove --purge

# Update Manager must be the only updater
others=$(only_installed plasma-discover plasma-discover-notifier unattended-upgrades packagekit-tools apper)
[ -n "$others" ] && $APT purge $others
rm -f /etc/apt/apt.conf.d/20auto-upgrades /etc/apt/apt.conf.d/50unattended-upgrades
for p in plasma-discover-notifier unattended-upgrades; do
    installed "$p" && { echo "packages: $p is still installed; Update Manager must be the only updater" >&2; exit 1; }
done
installed mintupdate || { echo "packages: mintupdate is missing" >&2; exit 1; }
# no trace of Discover's tray notifier (the "Updates" icon) may be left to autostart
for f in /etc/xdg/autostart/org.kde.discover.notifier.desktop \
         /usr/lib/x86_64-linux-gnu/libexec/DiscoverNotifier \
         /usr/share/applications/org.kde.discover.notifier.desktop; do
    [ -e "$f" ] && { echo "packages: $f is still there" >&2; exit 1; }
done
grep -qs '^OnlyShowIn=\|^NotShowIn=.*KDE' /etc/xdg/autostart/mintupdate.desktop &&
    { echo "packages: Update Manager's autostart does not run in Plasma" >&2; exit 1; }

# keep Discover out for good: a KDE package that recommends it must not bring it back
cat > /etc/apt/preferences.d/no-discover.pref <<'EOF'
# Linux Mint KDE Plasma: Update Manager and Software Manager replace Discover.
# Delete this file to allow installing Discover.
Package: plasma-discover plasma-discover-notifier plasma-discover-backend-* unattended-upgrades
Pin: release a=*
Pin-Priority: -10
EOF

# SDDM is the display manager
echo /usr/bin/sddm > /etc/X11/default-display-manager
ln -sf /usr/lib/systemd/system/sddm.service /etc/systemd/system/display-manager.service

# Plasma is the desktop now: Update Manager does not need to offer Cinnamon spice updates
cat > /usr/share/glib-2.0/schemas/zz-mint-kde.gschema.override <<'EOF'
[com.linuxmint.updates]
show-cinnamon-updates=false
auto-update-cinnamon-spices=false
EOF
glib-compile-schemas /usr/share/glib-2.0/schemas

# nothing of Cinnamon, LightDM or the MATE panel may be left
left=$(dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' 2>/dev/null | awk '$1 ~ /^ii/ {print $2}' |
    grep -E '^(cinnamon|nemo|muffin|cjs$|libcjs0|libcjs-dbg|lightdm|slick-greeter|mintmenu|mate-panel|metacity)' || true)
[ -z "$left" ] || { echo "packages: still installed:" $left >&2; exit 1; }

echo "packages: KDE Plasma + SDDM installed, Cinnamon + LightDM removed"
