#!/bin/sh
# Rename the edition from "Cinnamon" to "KDE Plasma" (Mint Welcome, GRUB title, system info)
# and teach Mint Welcome's Settings / Colors buttons about KDE.
# Runs inside the chroot.
set -e

EDITION="KDE Plasma"

# /etc/linuxmint/info belongs to mint-info-cinnamon: divert it so an upgrade of that
# package writes its copy aside instead of putting "Cinnamon" back.
info=/etc/linuxmint/info
dpkg-divert --quiet --local --rename --divert "$info.cinnamon" --add "$info" 2>/dev/null || true
[ -f "$info" ] || cp -a "$info.cinnamon" "$info"
sed -i \
    -e "s/^EDITION=.*/EDITION=\"$EDITION\"/" \
    -e "s/^DESKTOP=.*/DESKTOP=KDE/" \
    -e "s/^TOOLKIT=.*/TOOLKIT=QT/" \
    -e "s/^GRUB_TITLE=.*/GRUB_TITLE=Linux Mint 27 $EDITION/" \
    "$info"

# Mint Welcome only knows Cinnamon/MATE/Xfce and hides "Settings" and "Colors" on anything
# else. Add a KDE branch: System Settings, the Global Theme page for the themes button, and
# Plasma's firewall settings for the Firewall button (gufw is replaced by plasma-firewall), with
# those pages' icons (the Firewall and Colors icons, gufw and cs-color, went with gufw and Cinnamon).
mw=/usr/lib/linuxmint/mintwelcome/mintwelcome.py
if [ -f "$mw" ] && ! grep -q 'XDG_CURRENT_DESKTOP") == "KDE"' "$mw"; then
    dpkg-divert --quiet --local --divert "$mw.dist" --add "$mw" 2>/dev/null || true
    python3 - "$mw" <<'EOF'
import sys
p = sys.argv[1]
s = open(p).read()
s = s.replace(
    '''        elif os.getenv("XDG_CURRENT_DESKTOP") == "XFCE":
            builder.get_object("button_settings").connect("clicked", self.launch, "xfce4-settings-manager")
''',
    '''        elif os.getenv("XDG_CURRENT_DESKTOP") == "XFCE":
            builder.get_object("button_settings").connect("clicked", self.launch, "xfce4-settings-manager")
        elif os.getenv("XDG_CURRENT_DESKTOP") == "KDE":
            builder.get_object("button_settings").connect("clicked", self.launch, "systemsettings")
''', 1)
s = s.replace(
    '''        elif os.getenv("XDG_CURRENT_DESKTOP") == "XFCE":
            subprocess.Popen(["xfce4-appearance-settings"])
''',
    '''        elif os.getenv("XDG_CURRENT_DESKTOP") == "XFCE":
            subprocess.Popen(["xfce4-appearance-settings"])
        elif os.getenv("XDG_CURRENT_DESKTOP") == "KDE":
            subprocess.Popen(["systemsettings", "kcm_lookandfeel"])
''', 1)
s = s.replace(
    '''        builder.get_object("button_gufw").connect("clicked", self.launch, "gufw")
''',
    '''        if os.getenv("XDG_CURRENT_DESKTOP") == "KDE":
            builder.get_object("button_gufw").connect("clicked", lambda b: subprocess.Popen(["systemsettings", "kcm_firewall"]))
            # the pages' own icons: gufw's and Cinnamon's (cs-color) were removed with them
            builder.get_object("image_gufw").set_from_icon_name("preferences-security-firewall", Gtk.IconSize.DIALOG)
            builder.get_object("image_new_features7").set_from_icon_name("preferences-desktop-theme-global", Gtk.IconSize.DIALOG)
        else:
            builder.get_object("button_gufw").connect("clicked", self.launch, "gufw")
''', 1)
if s.count('== "KDE"') != 3:
    sys.exit("mintwelcome.py: KDE patch did not apply (upstream code changed)")
open(p, "w").write(s)
EOF
fi
echo "branding: edition is now \"$EDITION\""
