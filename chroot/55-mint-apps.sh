#!/bin/sh
# Make Mint's own tools first-class Plasma apps: visible in the menu, and their windows tied to their
# menu entries so the task manager and window switcher show the right icon.
#
#  - Driver Manager, Backup Tool, System Reports and Welcome have KDE entries of their own in
#    applications/kde4/ (OnlyShowIn=KDE); their generic entries say NotShowIn=KDE and must stay
#    hidden, or each shows twice. Those get the fixes below in their kde4/ entries.
#  - Most tools never set a program name, so their Wayland app id is their script's file name
#    ("mintdrivers.py", measured with KWin on the test VM), which matches no desktop entry: Plasma
#    showed the generic Wayland icon. StartupWMClass ties the window to its entry.
#  - The KDE entries for the USB tools use the generic system-run icon.
#
# The adjusted copies go in /usr/local/share/applications, which comes before /usr/share in
# XDG_DATA_DIRS and which package upgrades leave alone. Runs inside the chroot.
set -e
SRC=/usr/share/applications
DST=/usr/local/share/applications
mkdir -p "$DST"

# entry  app-id(StartupWMClass, - = keep)  icon(- = keep)
adjust() {
    entry=$1 wmclass=$2 icon=$3
    [ -f "$SRC/$entry" ] || { echo "mint-apps: $entry not installed, skipped"; return 0; }
    mkdir -p "$(dirname "$DST/$entry")"
    python3 - "$SRC/$entry" "$DST/$entry" "$wmclass" "$icon" <<'EOF'
import sys
src, dst, wmclass, icon = sys.argv[1:]
out, section = [], None
for line in open(src, encoding="utf-8"):
    s = line.rstrip("\n")
    if s.startswith("["):
        section = s
        out.append(s)
        if section == "[Desktop Entry]" and wmclass != "-":
            out.append("StartupWMClass=" + wmclass)
        continue
    if section == "[Desktop Entry]":
        key = s.split("=", 1)[0]
        if key == "StartupWMClass" and wmclass != "-":
            continue
        if key == "Icon" and icon != "-":
            s = "Icon=" + icon
    out.append(s)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
EOF
    return 0
}

adjust kde4/mintdrivers.desktop     mintdrivers.py  -
adjust kde4/mintbackup.desktop      mintbackup.py   -
adjust kde4/mintwelcome.desktop     mintwelcome.py  -
adjust mintsources.desktop          mintSources.py  -
adjust mintinstall-kde.desktop      mintinstall.py  mintinstall
adjust mintlocale.desktop           mintlocale.py   -
adjust mintstick-kde.desktop        mintstick.py    mintstick
adjust mintstick-format-kde.desktop -               mintstick

# Each Mint tool exactly once in the menu: the generic entries of the tools with a kde4/ entry stay
# hidden in Plasma, and no copy made here may un-hide one.
for n in mintdrivers mintbackup mintreport mintwelcome; do
    [ -f "$SRC/kde4/$n.desktop" ] || continue
    for f in "$SRC/$n.desktop" "$DST/$n.desktop"; do
        [ -f "$f" ] || continue
        grep -q '^NotShowIn=.*KDE' "$f" || { echo "mint-apps: $f would show $n twice in Plasma" >&2; exit 1; }
    done
done

echo "mint-apps: each Mint tool is in the Plasma menu once and shows its own icon"
