#!/bin/sh
# Make Mint's own tools first-class Plasma apps: visible in the menu, and their windows tied to their
# menu entries so the task manager and window switcher show the right icon.
#
#  - Several entries still say NotShowIn=KDE, left over from Mint's old KDE edition, so Driver
#    Manager, Backup Tool, System Reports and Welcome were missing from Plasma's menu.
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
        if key == "NotShowIn":
            kept = [d for d in s.split("=", 1)[1].split(";") if d and d != "KDE"]
            if not kept:
                continue
            s = "NotShowIn=" + ";".join(kept) + ";"
    out.append(s)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
EOF
    grep -q '^NotShowIn=.*KDE' "$DST/$entry" && { echo "mint-apps: $entry is still hidden in Plasma" >&2; exit 1; }
    return 0
}

adjust mintdrivers.desktop          mintdrivers.py  -
adjust mintbackup.desktop           mintbackup.py   -
adjust mintreport.desktop           -               -
adjust mintwelcome.desktop          mintwelcome.py  -
adjust mintsources.desktop          mintSources.py  -
adjust mintinstall-kde.desktop      mintinstall.py  mintinstall
adjust mintlocale.desktop           mintlocale.py   -
adjust mintstick-kde.desktop        mintstick.py    mintstick
adjust mintstick-format-kde.desktop -               mintstick

echo "mint-apps: Driver Manager, Backup Tool, System Reports and Welcome are in the Plasma menu; Mint tools show their own icons"
