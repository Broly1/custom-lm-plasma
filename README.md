# Linux Mint 27 KDE Plasma ISO

Remasters the Linux Mint 27 Cinnamon ISO into a KDE Plasma edition with **Mint Breeze Dark** as the
default look. It follows the steps used to convert the `mint27` test VM.

```sh
sudo ./build-iso.sh                         # input: ~/Music/linuxmint-27-cinnamon-64bit-beta.iso
sudo ./build-iso.sh -i other.iso -o out.iso -w /path/to/workdir -t /path/to/mint-breeze-green
```

The theme comes from the separate [Mint Breeze](../mint-theme) project: by default `../mint-theme/mint-breeze-green`
(override with `-t` or `THEME=`).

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
| `chroot/55-mint-apps.sh` | Keeps each Mint tool in the Plasma menu once (Driver Manager, Backup Tool, System Reports and Welcome use Mint's own KDE entries in `applications/kde4/`; their generic entries stay hidden; GParted, kept for the live installer, and IBus Preferences are hidden too; the build fails if two menu entries share a name). Sets the default apps (`/etc/xdg/kde-mimeapps.list`): Mint's list with the KDE apps that replace the removed GTK ones (Okular, Gwenview, Haruna, Elisa, Ark, Kate, Dolphin), Captain for `.deb` and `apt://`, and publishes each Mint tool's entry under its window's Wayland app id (e.g. `mintdrivers.py.desktop`, measured under KWin), so the title bar, task manager and window switcher show its icon instead of the generic Wayland one (KWin ignores `StartupWMClass` for Wayland windows). |
| `chroot/60-installer.sh` | Makes live-installer's "log in automatically" and OEM mode configure SDDM instead of LightDM. |
| `chroot/70-btrfs-install.sh` | "Erase disk and install" uses the build host's layout: 1 GiB EFI (`/boot/efi`), plus one Btrfs partition typed "Linux root (x86-64)" holding subvolumes `@` `@home` `@log` `@pkg` (`/var/cache/apt`), mounted `compress=zstd:3`. Also: zram swap the size of RAM, Timeshift in Btrfs mode with a snapshot before every package change (apt or Update Manager, newest 5 kept, once Timeshift is set up), and grub-btrfs (pinned 4.14, sha256-checked) for booting snapshots from the GRUB menu, which is shown for 5 seconds. |
| `chroot/90-cleanup.sh` | Clears apt caches, logs, the machine id and SSH host keys. |

The boot menu and the ISO label are renamed to "Linux Mint 27 KDE Plasma".

Files the build patches (`/etc/linuxmint/info`, Mint Welcome, live-installer, the root-app wrappers) are protected with
`dpkg-divert`, so package upgrades do not undo the changes.

Plasma Login Manager is not packaged for Ubuntu 26.04 (the base of Mint 27), so the ISO uses SDDM.
