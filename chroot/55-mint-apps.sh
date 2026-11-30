#!/bin/sh
# Make Mint's own tools first-class Plasma apps: visible in the menu once, and their windows tied to
# their menu entries so the title bar, task manager and window switcher show the right icon.
#
#  - Driver Manager, Backup Tool, System Reports and Welcome have KDE entries of their own in
#    applications/kde4/ (OnlyShowIn=KDE); their generic entries say NotShowIn=KDE and must stay
#    hidden, or each shows twice.
#  - Plasma ties a window to the menu entry whose desktop-file id is the window's Wayland app id.
#    Most Mint tools never set a program name, so their app id is their script's file name
#    ("mintdrivers.py", measured with KWin on the image), which matched no entry: Plasma showed the
#    generic Wayland icon. KWin does not use StartupWMClass for Wayland windows, so those tools'
#    entries are published under their app id (mintdrivers.py.desktop) and the originals hidden.
#  - The KDE entries for the USB tools use the generic system-run icon.
#
# The adjusted copies go in /usr/local/share/applications, which comes before /usr/share in
# XDG_DATA_DIRS and which package upgrades leave alone. Runs inside the chroot.
set -e
SRC=/usr/share/applications
DST=/usr/local/share/applications
mkdir -p "$DST"

# hide ENTRY: keep it installed but out of the menu
hide() {
    [ -f "$SRC/$1" ] || { echo "mint-apps: $1 not installed, skipped"; return 0; }
    mkdir -p "$(dirname "$DST/$1")"
    awk '/^\[/ { section = $0 } !(section == "[Desktop Entry]" && /^NoDisplay=/) { print }
         $0 == "[Desktop Entry]" { print "NoDisplay=true" }' "$SRC/$1" > "$DST/$1"
}

# adjust ENTRY APP-ID ICON: publish ENTRY as APP-ID.desktop (the original is hidden), so a window with
# that app id gets the entry's icon; "-" keeps the entry's id or icon
adjust() {
    entry=$1 appid=$2 icon=$3
    [ -f "$SRC/$entry" ] || { echo "mint-apps: $entry not installed, skipped"; return 0; }
    if [ "$appid" = - ]; then out=$entry; else out=$appid.desktop; fi
    mkdir -p "$(dirname "$DST/$out")"
    python3 - "$SRC/$entry" "$DST/$out" "$appid" "$icon" <<'EOF'
import sys
src, dst, appid, icon = sys.argv[1:]
out, section = [], None
for line in open(src, encoding="utf-8"):
    s = line.rstrip("\n")
    if s.startswith("["):
        section = s
        out.append(s)
        if section == "[Desktop Entry]" and appid != "-":
            out.append("StartupWMClass=" + appid)     # the same tie for X11 windows
        continue
    if section == "[Desktop Entry]":
        key = s.split("=", 1)[0]
        if key == "StartupWMClass" and appid != "-":
            continue
        if key == "Icon" and icon != "-":
            s = "Icon=" + icon
    out.append(s)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
EOF
    [ "$out" = "$entry" ] || hide "$entry"
    return 0
}

#      entry                          window app id   icon
adjust kde4/mintdrivers.desktop       mintdrivers.py  -
adjust kde4/mintbackup.desktop        mintbackup.py   -
adjust kde4/mintwelcome.desktop       mintwelcome.py  -
adjust mintsources.desktop            mintSources.py  -
adjust mintinstall-kde.desktop        mintinstall.py  mintinstall
adjust mintlocale.desktop             mintlocale.py   -
adjust mintstick-kde.desktop          mintstick.py    mintstick
adjust mintstick-format-kde.desktop   -               mintstick
adjust org.gnome.DiskUtility.desktop  gnome-disks     -
# (USB Stick Formatter is the same program as USB Image Writer: its window shares that entry's icon.
#  System Reports, Web Apps and Update Manager set a program name that has a desktop entry already.)

# the panel's Software Manager launcher (20-theme.sh) must exist
[ -f "$DST/mintinstall.py.desktop" ] ||
    { echo "mint-apps: mintinstall.py.desktop missing, the panel launcher would be blank" >&2; exit 1; }

# Each Mint tool exactly once in the menu: the generic entries of the tools with a kde4/ entry stay
# hidden in Plasma, and no copy made here may un-hide one.
for n in mintdrivers mintbackup mintreport mintwelcome; do
    [ -f "$SRC/kde4/$n.desktop" ] || continue
    for f in "$SRC/$n.desktop" "$DST/$n.desktop"; do
        [ -f "$f" ] || continue
        grep -q '^NotShowIn=.*KDE' "$f" || { echo "mint-apps: $f would show $n twice in Plasma" >&2; exit 1; }
    done
done

# Installed but kept out of the menu: GParted is there only for the live installer's manual
# partitioning (the installer removes both from the installed system; KDE Partition Manager is the
# menu's partition editor), and IBus's own preferences duplicate Mint's Input Method tool.
hide gparted.desktop
hide org.freedesktop.IBus.Setup.desktop

# Default apps: Mint's list (mintsystem copies it over /usr/share/applications/mimeapps.list at every
# boot) names the Cinnamon edition's GTK apps, which this edition removes, so most file types had no
# installed default and Plasma fell back on whatever claimed the type first (PDFs went to Okular's
# hidden helper entry, EPUB to the removed Book Reader).
# /etc/xdg/kde-mimeapps.list comes first in Plasma and mintsystem leaves it alone: Mint's list with
# each removed app replaced by the app that replaces it here, and music in Elisa.
python3 - /usr/share/ubuntu-system-adjustments/mimeapps.list /etc/xdg/kde-mimeapps.list "$DST" "$SRC" <<'EOF'
import os, sys
src, dst, *appdirs = sys.argv[1:]
REPLACE = {
    "io.github.celluloid_player.Celluloid.desktop": "org.kde.haruna.desktop",
    "xviewer.desktop": "org.kde.gwenview.desktop", "org.gnome.eog.desktop": "org.kde.gwenview.desktop",
    "shotwell.desktop": "org.kde.gwenview.desktop",
    "org.gnome.FileRoller.desktop": "org.kde.ark.desktop", "engrampa.desktop": "org.kde.ark.desktop",
    "xreader.desktop": "org.kde.okular.desktop", "xepub.desktop": "org.kde.okular.desktop",
    "org.gnome.Rhythmbox3.desktop": "org.kde.elisa.desktop",
    "org.x.editor.desktop": "org.kde.kate.desktop",
    "nemo.desktop": "org.kde.dolphin.desktop", "caja-folder-handler.desktop": "org.kde.dolphin.desktop",
    "thunar.desktop": "org.kde.dolphin.desktop",
    "yelp.desktop": "org.kde.khelpcenter.desktop",
    "gdebi.desktop": "captain.desktop", "apturl.desktop": "captain.desktop",
}
installed = set()
for base in appdirs:
    for d, _, files in os.walk(base):
        installed |= {os.path.relpath(os.path.join(d, f), base).replace("/", "-") for f in files if f.endswith(".desktop")}
out, section = ["# Linux Mint KDE Plasma: Mint's default apps, with the KDE apps that replace the removed GTK ones",
                "[Default Applications]"], None
for line in open(src, encoding="utf-8"):
    line = line.strip()
    if line.startswith("["):
        section = line
        continue
    if section != "[Default Applications]" or "=" not in line:
        continue
    mime, apps = line.split("=", 1)
    chain = []
    for app in apps.split(";"):
        if mime.startswith("audio/") and app == "io.github.celluloid_player.Celluloid.desktop":
            app = "org.kde.elisa.desktop"      # music in the music player, as Plasma does
        app = REPLACE.get(app, app)
        if app and app in installed and app not in chain:
            chain.append(app)
    if chain:
        out.append(mime + "=" + ";".join(chain) + ";")
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
EOF
for check in application/pdf=org.kde.okular image/jpeg=org.kde.gwenview video/mp4=org.kde.haruna audio/mpeg=org.kde.elisa \
             application/zip=org.kde.ark text/plain=org.kde.kate inode/directory=org.kde.dolphin \
             x-scheme-handler/apt=captain; do
    grep -q "^${check%%=*}=${check#*=}.desktop;" /etc/xdg/kde-mimeapps.list ||
        { echo "mint-apps: ${check%%=*} does not open in ${check#*=}" >&2; exit 1; }
done

# One entry per name in the menu
dups=$(python3 /tmp/mintkde/files/menu-duplicates.py "$DST" "$SRC")
[ -z "$dups" ] || { printf 'mint-apps: the Plasma menu would show these twice:\n%s\n' "$dups" >&2; exit 1; }

echo "mint-apps: each app is in the Plasma menu once, and Mint tools show their own icons"
