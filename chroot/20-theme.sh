#!/bin/sh
# Install Mint Breeze system-wide and make Mint Breeze Dark the default for every user:
# the files go to /usr/share, the global theme's settings are baked into /etc/xdg so the very
# first login (and the live session) already has them, and a once-per-user autostart applies
# the global theme properly (kdedefaults, GTK colours, wallpaper).
# The theme is copied to /tmp/mint-breeze-green by build-iso.sh. Runs inside the chroot.
set -e
src=/tmp/mint-breeze-green
LIGHT=org.mintbreezegreen.light.desktop
DARK=org.mintbreezegreen.dark.desktop
WALL=/usr/share/wallpapers/MintBreezeGreen

# ---------------------------------------------------------------- files
mkdir -p /usr/share/icons /usr/share/color-schemes /usr/share/plasma/look-and-feel /usr/share/wallpapers
cp -a "$src/icons/." /usr/share/icons/
cp -a "$src/color-schemes/." /usr/share/color-schemes/
cp -a "$src/look-and-feel/." /usr/share/plasma/look-and-feel/
cp -a "$src/wallpapers/." /usr/share/wallpapers/
chown -R root:root /usr/share/icons/MintBreeze* /usr/share/color-schemes/MintBreezeGreen* \
    /usr/share/plasma/look-and-feel/org.mintbreezegreen.* "$WALL"
# Mint Breeze draws the Mint tools' app icons (mintupdate, mintinstall...). KDE's icon loader then
# resolves a status or category icon such as mintupdate-up-to-date-symbolic (tray) or
# mintinstall-games-symbolic (Software Manager) to that app icon, by shortening the name, before it
# looks in hicolor where the exact icon is. Link those exact icons into the themes so they win.
for t in MintBreeze MintBreeze-Dark; do
    for app in /usr/share/icons/$t/scalable/apps/mint*.svg; do
        prefix=$(basename "$app" .svg)
        for f in /usr/share/icons/hicolor/scalable/*/"$prefix"-*.svg /usr/share/icons/hicolor/48x48/*/"$prefix"-*.png; do
            [ -e "$f" ] || continue
            dest="/usr/share/icons/$t/scalable/apps/$(basename "$f")"
            [ -e "$dest" ] || ln -s "$f" "$dest"
        done
    done
done
for t in MintBreeze MintBreeze-Dark; do gtk-update-icon-cache -q -f "/usr/share/icons/$t" || true; done

# mintsystem copies Mint's stock logo over /usr/share/icons/*/scalable/places/{start-here,distributor-logo}.svg
# at every boot (15-mint-logos.overwrite). cp follows symlinks, so a symlink there would get the menu
# logo it points to (start-here-kde.svg) replaced with the stock one: those must be regular files.
for f in /usr/share/icons/MintBreeze*/scalable/places/start-here.svg \
         /usr/share/icons/MintBreeze*/scalable/places/distributor-logo.svg; do
    [ -L "$f" ] && { echo "theme: $f is a symlink; mintsystem would overwrite its target" >&2; exit 1; }
done

# The layouts load the wallpaper from ~/.local/share (where install.sh puts it); here it is in /usr/share.
for lnf in $LIGHT $DARK; do
    sed -i 's|"file://" + userDataPath("wallpapers", "MintBreezeGreen")|"file://'"$WALL"'"|' \
        "/usr/share/plasma/look-and-feel/$lnf/contents/layouts/org.kde.plasma.desktop-layout.js"
    grep -q "file://$WALL" "/usr/share/plasma/look-and-feel/$lnf/contents/layouts/org.kde.plasma.desktop-layout.js" ||
        { echo "theme: could not repoint the wallpaper in $lnf's layout" >&2; exit 1; }
done

# Plasma's default panel pins Discover, which this edition removes (it showed as a blank launcher):
# pin Mint's Software Manager in its place (mintinstall-kde.desktop is its entry for Plasma).
for lnf in $LIGHT $DARK; do
    cat >> "/usr/share/plasma/look-and-feel/$lnf/contents/layouts/org.kde.plasma.desktop-layout.js" <<'EOF'

// Linux Mint KDE Plasma: Software Manager instead of Discover in the task manager
var allPanels = panels()
for (var p = 0; p < allPanels.length; p++) {
    var tasks = allPanels[p].widgets("org.kde.plasma.icontasks")
    for (var t = 0; t < tasks.length; t++) {
        tasks[t].currentConfigGroup = ["General"]
        tasks[t].writeConfig("launchers", ["applications:systemsettings.desktop",
            "applications:mintinstall-kde.desktop", "preferred://filemanager", "preferred://browser"])
    }
}
EOF
done
[ -f /usr/share/applications/mintinstall-kde.desktop ] ||
    { echo "theme: mintinstall-kde.desktop missing, the panel launcher would be blank" >&2; exit 1; }

# Mint's own wallpapers in Plasma's wallpaper picker, as on the VM
mkdir -p /usr/share/wallpapers/LinuxMint
for f in /usr/share/backgrounds/linuxmint*/*.jpg /usr/share/backgrounds/linuxmint*/*.png; do
    [ -f "$f" ] && ln -sf "$f" /usr/share/wallpapers/LinuxMint/
done

# ---------------------------------------------------------------- system-wide defaults (/etc/xdg)
# kdeglobals: the colour scheme's colours themselves (apps read the [Colors:*] groups, not the
# scheme name) plus everything the global theme's contents/defaults sets.
python3 - "$src/color-schemes/MintBreezeGreenDark.colors" <<'EOF'
import configparser, sys
def load(path):
    c = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    c.optionxform = str
    c.read(path)
    return c
out = load("/etc/xdg/kdeglobals")
scheme = load(sys.argv[1])
for sec in scheme.sections():
    if sec == "General":
        continue                      # holds the scheme's display name, not settings
    if not out.has_section(sec):
        out.add_section(sec)
    for k, v in scheme.items(sec):
        out.set(sec, k, v)
settings = {
    "General": {"ColorScheme": "MintBreezeGreenDark", "accentColorFromWallpaper": "false"},
    "KDE": {"LookAndFeelPackage": "org.mintbreezegreen.dark.desktop",
            "DefaultDarkLookAndFeel": "org.mintbreezegreen.dark.desktop",
            "DefaultLightLookAndFeel": "org.mintbreezegreen.light.desktop",
            "widgetStyle": "Breeze"},
    "Icons": {"Theme": "MintBreeze-Dark"},
}
for sec, kv in settings.items():
    if not out.has_section(sec):
        out.add_section(sec)
    for k, v in kv.items():
        out.set(sec, k, v)
with open("/etc/xdg/kdeglobals", "w") as f:
    out.write(f, space_around_delimiters=False)
EOF

# GTK apps (Mint Welcome autostarts in the live session) do not read kdeglobals: until the first-login
# script applies the global theme they would open in Mint's light Mint-Y-Aqua, then turn dark.
# Start them dark: Breeze with the Mint Breeze Dark colours for every new user (/etc/skel, which the
# live user and installed users are made from), and the same as the system-wide GTK defaults.
for v in gtk-3.0 gtk-4.0; do
    mkdir -p "/etc/skel/.config/$v"
    install -m 644 /tmp/mintkde/files/gtk/colors.css "/etc/skel/.config/$v/colors.css"
    echo "@import 'colors.css';" > "/etc/skel/.config/$v/gtk.css"
done
cat > /etc/skel/.config/gtk-3.0/settings.ini <<'INI'
[Settings]
gtk-theme-name=Breeze
gtk-application-prefer-dark-theme=true
gtk-icon-theme-name=MintBreeze-Dark
gtk-cursor-theme-name=breeze_cursors
gtk-cursor-theme-size=24
gtk-font-name=Noto Sans,  10
gtk-decoration-layout=icon:minimize,maximize,close
INI
grep -v -E 'gtk-theme-name|decoration-layout' /etc/skel/.config/gtk-3.0/settings.ini \
    > /etc/skel/.config/gtk-4.0/settings.ini
# GTK on Wayland reads its theme from GSettings, where mint-artwork sets Mint-Y-Aqua; a later
# override file wins (10-packages.sh already has zz-mint-kde.gschema.override)
cat > /usr/share/glib-2.0/schemas/zz-mint-kde-gtk.gschema.override <<'EOF'
# Linux Mint KDE Plasma: GTK apps start in Mint Breeze Dark
[org.gnome.desktop.interface]
gtk-theme='Breeze'
icon-theme='MintBreeze-Dark'
cursor-theme='breeze_cursors'
color-scheme='prefer-dark'
EOF
glib-compile-schemas /usr/share/glib-2.0/schemas
[ "$(GSETTINGS_BACKEND=memory gsettings get org.gnome.desktop.interface gtk-theme)" = "'Breeze'" ] ||
    { echo "theme: the GTK theme default is not Breeze" >&2; exit 1; }

w() { f=$1; shift; kwriteconfig6 --file "/etc/xdg/$f" "$@"; }
w plasmarc     --group Theme --key name default
w kcminputrc   --group Mouse --key cursorTheme breeze_cursors
w kwinrc       --group org.kde.kdecoration2 --key library org.kde.breeze
w kwinrc       --group org.kde.kdecoration2 --key theme Breeze
w kwinrc       --group WindowSwitcher --key LayoutName org.kde.breeze.desktop
w ksplashrc    --group KSplash --key Theme "$DARK"
w ksplashrc    --group KSplash --key Engine KSplashQML
w kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
w kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General \
    --key Image "file://$WALL"

# ---------------------------------------------------------------- first login: apply the global theme once
cat > /usr/libexec/mint-kde-firstlogin <<EOF
#!/bin/sh
# Linux Mint KDE Plasma: apply Mint Breeze Dark once per user on their first Plasma login.
marker="\${XDG_CONFIG_HOME:-\$HOME/.config}/mint-kde-firstlogin.done"
[ -e "\$marker" ] && exit 0
sleep 3   # let plasmashell finish loading the first-run layout
plasma-apply-lookandfeel -a $DARK >/dev/null 2>&1 || true
plasma-apply-wallpaperimage $WALL >/dev/null 2>&1 || true
mkdir -p "\$(dirname "\$marker")" && touch "\$marker"
EOF
chmod 755 /usr/libexec/mint-kde-firstlogin
cat > /etc/xdg/autostart/mint-kde-firstlogin.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Mint Breeze first login
Exec=/usr/libexec/mint-kde-firstlogin
OnlyShowIn=KDE;
NoDisplay=true
X-KDE-autostart-phase=2
EOF

# ---------------------------------------------------------------- login screen (SDDM, Breeze theme)
mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/zz-mint-kde.conf <<'EOF'
# Linux Mint KDE Plasma
[General]
InputMethod=

[Theme]
Current=breeze
CursorTheme=breeze_cursors
EOF
printf '[General]\nbackground=%s/contents/images_dark/3840x2160.png\n' "$WALL" \
    > /usr/share/sddm/themes/breeze/theme.conf.user

echo "theme: Mint Breeze Dark is the default (desktop, splash, lock screen, login screen)"
