# Linux Mint 27 KDE Plasma ISO (unofficial)

**English** · [Português (Brasil)](README.pt-BR.md) · [Español](README.es.md) · [Français](README.fr.md)

> [!WARNING]
> **This is a fan-made project. It is not affiliated with, endorsed by or supported by Linux Mint.**
>
> - **Use it at your own risk.** It is an experiment, built on the **Linux Mint 27 beta**, so it carries the
>   beta's bugs as well as its own. Do not install it on production machines or on any computer whose data
>   you cannot afford to lose.
> - **Do not report problems with it to the Linux Mint team**, on their forums or bug trackers. Anything that
>   goes wrong may well be caused by this remaster, not by Mint. Report it here instead.
> - "Linux Mint" and its logos belong to the Linux Mint project. They are used here only to say what this
>   ISO is built from.

## What it is

Linux Mint used to ship a KDE edition, up to Linux Mint 18.3. This project remasters the **Linux Mint 27
Cinnamon beta** into a KDE Plasma 6 edition that keeps everything that makes Mint Mint: Update Manager,
Software Manager, Timeshift, Driver Manager, Mint Welcome and the other Mint tools, all made to work properly
in Plasma.

Its look tries to bring back the feel of the **Linux Mint 17.3 era**: the green Mint menu logo, the classic
wallpaper and Mint's tool icons, redrawn in the Breeze style. That look comes from the companion
[Mint Breeze](https://github.com/Broly1/mint-breeze) theme, with **Mint Breeze Dark** as the default.

## Screenshots

![The desktop, with the classic Mint wallpaper and the green Mint menu logo](docs/screenshots/desktop.png)

| | |
|---|---|
| ![The application menu (Kickoff)](docs/screenshots/menu.png) | ![Mint's tools in the menu, with their Mint Breeze icons](docs/screenshots/menu-mint-tools.png) |
| The application menu (Kickoff) | Mint's tools in the menu, with their Mint Breeze icons |
| ![Dolphin and Konsole side by side](docs/screenshots/dolphin-konsole.png) | ![Mint Welcome's First Steps, adapted for Plasma](docs/screenshots/welcome-first-steps.png) |
| Dolphin and Konsole side by side | Mint Welcome's First Steps, adapted for Plasma |
| ![Software Manager, with Flathub](docs/screenshots/software-manager.png) | ![Update Manager, the only updater](docs/screenshots/update-manager.png) |
| Software Manager, with Flathub | Update Manager, the only updater |

## Download

Get the ISO and its `.sha256` file from **[SourceForge](https://sourceforge.net/projects/lm27-plasma/files/)**, then check the download before you use it:

```sh
sha256sum -c linuxmint-27-kde-plasma-64bit.iso.sha256    # must say: OK
```

Write it to a USB stick with Mint's USB Image Writer, Ventoy, `dd` or similar, or boot it in a virtual machine.
It boots on BIOS and UEFI, including Secure Boot.

## Building

Run these one step at a time, on a Linux machine with about 15 GB free.

**1. Install the tools**

```sh
sudo pacman -S --needed git libisoburn squashfs-tools curl    # Arch
sudo apt install git xorriso squashfs-tools curl               # Debian, Ubuntu, Mint
```

**2. Get this project and the theme, side by side in one folder**

```sh
mkdir mint-plasma && cd mint-plasma
git clone https://github.com/Broly1/custom-lm-plasma
git clone https://github.com/Broly1/mint-breeze mint-theme
cd custom-lm-plasma
```

The build looks for the theme in `../mint-theme/mint-breeze-green`, which is where the second clone puts it.

**3. Copy the Linux Mint 27 Cinnamon ISO into the `lmiso` folder** (download it from [linuxmint.com](https://www.linuxmint.com/download.php)).

**4. Run the script**

```sh
sudo ./build-iso.sh
```

The script finds the Cinnamon ISO in `lmiso/` by itself. Keep only one ISO there (ISO files in that folder are
ignored by git). Never use a `linuxmint-27-kde-plasma-64bit.iso` as the input: that is what this project produces.

Other options, only if you need them:

```sh
-i /path/to/cinnamon.iso       # an input ISO outside lmiso/
-o /path/to/output.iso         # where to write the ISO (default: out/linuxmint-27-kde-plasma-64bit.iso)
-w /path/to/workdir            # work folder, on a Linux filesystem (default: work/)
-t /path/to/mint-breeze-green  # the theme, if it is somewhere else (or THEME=...)
```

The build copies whatever is in the theme folder, committed or not.

Output: `out/linuxmint-27-kde-plasma-64bit.iso` (+ `.sha256`). It boots on BIOS and UEFI, including Secure Boot,
because Mint's signed shim and GRUB are kept. Needs root, `xorriso`, `squashfs-tools`, `curl`, internet access for
apt and the grub-btrfs download, and about 15 GB free in the workdir (`work/` by default, which must be on a Linux filesystem).

| Step | What it does |
|---|---|
| `chroot/10-packages.sh` | Installs minimal Plasma (Wayland), SDDM, a chosen set of KDE apps and LibreOffice's KDE integration. Purges Cinnamon and LightDM, and the GTK apps that KDE/Qt apps replace (xed→Kate, Xreader→Okular, Pix→Gwenview, Celluloid→Haruna, Rhythmbox→Elisa, Transmission→qBittorrent, gufw→Plasma firewall, Mint 27's System Monitor/Terminal/Archive Manager→Plasma System Monitor/Konsole/Ark, KWrite→Kate, Book Reader→Okular, KFind→Dolphin's search…). GNOME Disks stays. Also removes what Mint's ISO leaves of Cinnamon (cjs, muffin, Nemo's library, LightDM's library, the XApp portal) and a MATE panel with Mint's MATE menu and Metacity. Removes Discover, Plasma Welcome and unattended-upgrades, and pins them out of apt, so **Update Manager is the only updater** (it already updates Plasma and Flatpaks) and Software Manager the only store. Keeps every Mint tool. |
| `chroot/20-theme.sh` | Installs Mint Breeze into `/usr/share`. Bakes Mint Breeze Dark into `/etc/xdg`, and into the GTK defaults (`/etc/skel`, GSettings) so GTK apps such as Mint Welcome also start dark instead of flashing light. Applies the global theme once on each user's first login. Puts the wallpaper on the SDDM login screen. |
| `chroot/30-mint-tray.sh` | Installs `xapp-sni-bridge` (from `files/`), which shows Mint's XApp tray icons (Update Manager, System Reports…) as native Plasma tray items. Without it they fall back to X11 icons that a Wayland session can't show. |
| `chroot/35-root-apps-wayland.sh` | Software Sources, System Administration, Timeshift and the release upgrader run as root through pkexec. Wrappers make them open as Wayland windows, with root using Plasma's Mint Breeze Dark GTK colours (`files/gtk/`). |
| `chroot/40-session.sh` | Plasma (Wayland) is the default session. The live ISO autologins into it (casper sets this up for SDDM). Disables screen locking in the live session only. |
| `chroot/50-branding.sh` | Edition name "KDE Plasma" in Mint Welcome, GRUB and `/etc/linuxmint/info`. Mint Welcome's Settings, Themes and Firewall buttons open the Plasma equivalents. |
| `chroot/55-mint-apps.sh` | Shows each app in the Plasma menu once: Driver Manager, Backup Tool, System Reports and Welcome use Mint's own KDE entries (`applications/kde4/`) while their generic entries stay hidden, GParted (kept for the live installer) and IBus Preferences are hidden, and the build fails if two menu entries share a name. Publishes each Mint tool's entry under its window's Wayland app id (e.g. `mintdrivers.py.desktop`, measured under KWin), so the title bar, task manager and window switcher show its icon instead of the generic Wayland one (KWin ignores `StartupWMClass` for Wayland windows). Sets the default apps (`/etc/xdg/kde-mimeapps.list`): Mint's list with the KDE apps that replace the removed GTK ones (Okular, Gwenview, Haruna, Elisa, Ark, Kate, Dolphin), and Captain for `.deb` files and `apt://` links. |
| `chroot/60-installer.sh` | Makes live-installer's "log in automatically" and OEM mode configure SDDM instead of LightDM. |
| `chroot/70-btrfs-install.sh` | "Erase disk and install" uses the build host's layout: 1 GiB EFI (`/boot/efi`), plus one Btrfs partition typed "Linux root (x86-64)" holding subvolumes `@` `@home` `@log` `@pkg` (`/var/cache/apt`), mounted `compress=zstd:3`. Also: zram swap the size of RAM, Timeshift in Btrfs mode with a snapshot before every package change (apt or Update Manager, newest 5 kept, once Timeshift is set up), and grub-btrfs (pinned 4.14, sha256-checked) for booting snapshots from the GRUB menu, which is shown for 5 seconds. |
| `chroot/90-cleanup.sh` | Clears apt caches, logs, the machine id and SSH host keys. |

The boot menu and the ISO label are renamed to "Linux Mint 27 KDE Plasma".

Files the build patches (`/etc/linuxmint/info`, Mint Welcome, live-installer, the root-app wrappers) are protected with
`dpkg-divert`, so package upgrades do not undo the changes.

Plasma Login Manager is not packaged for Ubuntu 26.04 (the base of Mint 27), so the ISO uses SDDM.
