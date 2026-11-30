#!/bin/sh
# The installer's automatic mode ("Erase disk and install") installs on Btrfs with the layout of the
# build host (an archinstall-style Arch system):
#
#   GPT  p1  1 GiB  EFI system partition, vfat     -> /boot/efi
#        p2  rest   Btrfs, type "Linux root (x86-64)" (inside LUKS when encryption is ticked)
#            @ -> /   @home -> /home   @log -> /var/log   @pkg -> /var/cache/apt
#            mount options rw,relatime,compress=zstd:3 (ssd and discard=async are automatic)
#   swap: zram the size of RAM (systemd-zram-generator), no swap partition or swapfile
#   snapshots: Timeshift in Btrfs mode, one before every package change, bootable from the GRUB
#   menu (shown for 5 s) through grub-btrfs
#
# Kernels stay in /boot inside @, so a Timeshift restore brings back the matching kernel and modules.
# Manual partitioning is unchanged. Runs inside the chroot.
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get -y install btrfs-progs systemd-zram-generator inotify-tools

# ---------------------------------------------------------------- installer patches
python3 - <<'EOF'
import sys
LI = "/usr/lib/live-installer/"

def patch(name, swaps):
    path = LI + name
    s = open(path).read()
    for old, new in swaps:
        if s.count(old) != 1:
            sys.exit("%s: expected code not found (upstream code changed):\n%s" % (name, old))
        s = s.replace(old, new)
    open(path, "w").write(s)

patch("partitioning.py", [
    # 1 GiB EFI partition, Btrfs root
    ("(installer.setup.gptonefi, EFI_MOUNT_POINT, 'vfat', 'mkfs.vfat {} -F 32 ', 300),",
     "(installer.setup.gptonefi, EFI_MOUNT_POINT, 'vfat', 'mkfs.vfat {} -F 32 ', 1024),"),
    ("(True, '/', 'ext4', 'mkfs.ext4 -F {}', 0),",
     "(True, '/', 'btrfs', 'mkfs.btrfs -f {}', 0),"),
    # mark the root partition "Linux root (x86-64)", as on the host
    ("""    if installer.setup.gptonefi:
        run_parted('set 1 boot on')
    return ((i[1], i[2]) for i in mkpart if i[0])""",
     """    if installer.setup.gptonefi:
        run_parted('set 1 boot on')
    if disk_label == 'gpt':
        run_parted('type {} 4f68bce3-e8cd-4db1-96e7-fbcaf984b709'.format(partition_number))
        os.system("udevadm settle 2>/dev/null")
    return ((i[1], i[2]) for i in mkpart if i[0])"""),
])

patch("installer.py", [
    # Btrfs inside LUKS too
    ('''            if os.system("mkfs.ext4 -F %s" % self.auto_root_partition) != 0:''',
     '''            if os.system("mkfs.btrfs -f %s" % self.auto_root_partition) != 0:'''),
    # subvolumes instead of a plain ext4 root
    ('''        self.do_mount(self.auto_root_partition, "/target", "ext4", None)
        if (self.auto_boot_partition is not None):''',
     '''        self.mount_btrfs_layout(self.auto_root_partition)
        if (self.auto_boot_partition is not None):'''),
    ('''    def create_swapfile(self):''',
     '''    # Linux Mint KDE Plasma: automatic installs use the build host's Btrfs layout
    BTRFS_SUBVOLUMES = (("@", "/"), ("@home", "/home"), ("@log", "/var/log"), ("@pkg", "/var/cache/apt"))
    BTRFS_OPTIONS = "rw,relatime,compress=zstd:3"

    def mount_btrfs_layout(self, device):
        print(" --> Creating Btrfs subvolumes on %s" % device)
        self.do_mount(device, "/target", "btrfs", None)
        for name, mount_point in self.BTRFS_SUBVOLUMES:
            if os.system("btrfs subvolume create /target/%s" % name) != 0:
                raise Exception(_("The partition %s could not be formatted. The installation will stop. Restart the computer and try again.") % device)
        self.do_unmount("/target")
        for name, mount_point in self.BTRFS_SUBVOLUMES:   # @ first, then the ones inside it
            target = "/target" + mount_point.rstrip("/")
            os.makedirs(target or "/target", exist_ok=True)
            self.do_mount(device, target or "/target", "btrfs", "%s,subvol=%s" % (self.BTRFS_OPTIONS, name))

    def create_swapfile(self):'''),
    # fstab: one line per subvolume
    ('''                fstab.write("# %s\\n" % self.auto_root_partition)
                fstab.write("%s /  ext4 defaults 0 1\\n" % self.get_blkid(self.auto_root_partition))''',
     '''                fstab.write("# %s\\n" % self.auto_root_partition)
                root_id = self.get_blkid(self.auto_root_partition)
                for name, mount_point in self.BTRFS_SUBVOLUMES:
                    fstab.write("%s %s btrfs %s,subvol=%s 0 0\\n" % (root_id, mount_point, self.BTRFS_OPTIONS, name))'''),
])

# no swapfile in automatic installs: swap is zram, as on the host
patch("main.py", [
    ('''        if self.setup.automated:
            try:
                disk_mb = partitioning.get_disk_size_mb(self.setup.disk)''',
     '''        if self.setup.automated:
            return False, 0     # Linux Mint KDE Plasma: Btrfs root, swap is zram
            try:
                disk_mb = partitioning.get_disk_size_mb(self.setup.disk)'''),
])
EOF
for f in partitioning.py installer.py main.py; do
    python3 -m py_compile "/usr/lib/live-installer/$f"
done
rm -rf /usr/lib/live-installer/__pycache__

# ---------------------------------------------------------------- zram swap, like the host
cat > /etc/systemd/zram-generator.conf <<'EOF'
# Linux Mint KDE Plasma: compressed swap in RAM instead of a swap partition or swapfile
[zram0]
zram-size = ram
compression-algorithm = zstd
EOF

# ---------------------------------------------------------------- Timeshift: Btrfs mode by default
if [ -f /etc/timeshift/default.json ]; then
    sed -i 's/"btrfs_mode" : "false"/"btrfs_mode" : "true"/' /etc/timeshift/default.json
    grep -q '"btrfs_mode" : "true"' /etc/timeshift/default.json ||
        { echo "btrfs: could not switch Timeshift to Btrfs mode" >&2; exit 1; }
fi

# ---------------------------------------------------------------- grub-btrfs (not packaged in Ubuntu)
# build-iso.sh downloads the pinned release and checks its sha256. Installed as its Makefile does.
src=/tmp/mintkde/grub-btrfs
install -Dm755 "$src/41_snapshots-btrfs" /etc/grub.d/41_snapshots-btrfs
install -Dm644 "$src/config" /etc/default/grub-btrfs/config
install -Dm744 "$src/grub-btrfsd" /usr/bin/grub-btrfsd
install -Dm644 "$src/grub-btrfsd.service" /usr/lib/systemd/system/grub-btrfsd.service
install -Dm644 "$src/LICENSE" /usr/share/doc/grub-btrfs/LICENSE
# watch Timeshift's snapshots instead of /.snapshots (snapper)
mkdir -p /etc/systemd/system/grub-btrfsd.service.d
cat > /etc/systemd/system/grub-btrfsd.service.d/timeshift.conf <<'EOF'
[Service]
ExecStart=
ExecStart=/usr/bin/grub-btrfsd --syslog --timeshift-auto
EOF
systemctl enable grub-btrfsd.service

# ---------------------------------------------------------------- GRUB menu: reachable snapshots
# Mint hides the GRUB menu (timeout 0), so grub-btrfs's "snapshots" submenu could only be reached
# by pressing Esc at the right moment. Show it for 5 seconds, as Arch does.
cat > /etc/default/grub.d/60_mint-kde.cfg <<'EOF'
# Linux Mint KDE Plasma: show the boot menu, with its Btrfs snapshots submenu (grub-btrfs)
GRUB_TIMEOUT_STYLE=menu
GRUB_TIMEOUT=5
EOF

# ---------------------------------------------------------------- snapshot before every update
# Like snap-pac on Arch: before apt or Update Manager changes packages, Timeshift takes a Btrfs
# snapshot, so a bad update can be undone from Timeshift or by booting the snapshot from GRUB.
# Only once Timeshift has been set up in Btrfs mode, never in the live session, at most one per
# 10 minutes (apt runs dpkg several times per upgrade), and the newest 5 of them are kept.
# It can never stop an update.
cat > /usr/libexec/mint-kde-apt-snapshot <<'EOF'
#!/bin/sh
# Linux Mint KDE Plasma: Timeshift snapshot before package changes (DPkg::Pre-Invoke)
conf=/etc/timeshift/timeshift.json
stamp=/run/mint-kde-apt-snapshot
keep=5
comment="Before package changes"
command -v timeshift >/dev/null || exit 0
grep -qs '"btrfs_mode" : "true"' "$conf" && grep -qs '"do_first_run" : "false"' "$conf" || exit 0
grep -qs 'boot=casper' /proc/cmdline && exit 0
[ "$(stat -c %d:%i /)" = "$(stat -c %d:%i /proc/1/root/. 2>/dev/null)" ] || exit 0   # not in a chroot
if [ -e "$stamp" ] && [ $(( $(date +%s) - $(stat -c %Y "$stamp") )) -lt 600 ]; then exit 0; fi
touch "$stamp"
echo "Creating a Timeshift snapshot before the package changes..."
timeshift --create --comments "$comment" --tags O --scripted >/dev/null 2>&1 || {
    echo "Timeshift could not create a snapshot; continuing"; exit 0; }
# keep the newest $keep of these snapshots (snapshot names are dates, so they sort by age)
timeshift --list --scripted 2>/dev/null |
    awk -v c="$comment" 'index($0, c) { for (i = 1; i <= NF; i++) if ($i ~ /^[0-9]{4}-[0-9]{2}-[0-9]{2}_/) print $i }' |
    sort -r | tail -n +$((keep + 1)) |
    while read -r snap; do timeshift --delete --snapshot "$snap" --scripted >/dev/null 2>&1; done
exit 0
EOF
chmod 755 /usr/libexec/mint-kde-apt-snapshot
cat > /etc/apt/apt.conf.d/80mint-kde-timeshift <<'EOF'
// Linux Mint KDE Plasma: a Timeshift snapshot before package changes (see the script)
DPkg::Pre-Invoke { "if [ -x /usr/libexec/mint-kde-apt-snapshot ]; then /usr/libexec/mint-kde-apt-snapshot; fi || true"; };
EOF

echo "btrfs: automatic installs use Btrfs (@ @home @log @pkg), zram, Timeshift (snapshot before updates) + grub-btrfs"
