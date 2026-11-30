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

# One entry per name in the menu
dups=$(python3 /tmp/mintkde/files/menu-duplicates.py "$DST" "$SRC")
[ -z "$dups" ] || { printf 'mint-apps: the Plasma menu would show these twice:\n%s\n' "$dups" >&2; exit 1; }

echo "mint-apps: each app is in the Plasma menu once, and Mint tools show their own icons"
