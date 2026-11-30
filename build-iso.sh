#!/bin/sh
# Build "Linux Mint 27 KDE Plasma": the Linux Mint Cinnamon ISO remastered with KDE Plasma 6,
# SDDM and Mint Breeze Dark as the default look, for the live session and installed systems.
#
#   sudo ./build-iso.sh [-i linuxmint-27-cinnamon-64bit.iso] [-o linuxmint-27-kde-plasma-64bit.iso] [-w workdir]
#                       [-t mint-breeze-green]   (the theme; default: ../mint-theme/mint-breeze-green)
# Without -i, the input is the Linux Mint Cinnamon ISO in lmiso/ (put exactly one there).
# Needs root (chroot, apt), xorriso, squashfs-tools and internet access for apt.
# The steps that change the system are chroot/NN-*.sh, run in order inside the chroot.
set -eu
here=$(cd "$(dirname "$0")" && pwd)

IN=${IN:-}          # default: the Cinnamon ISO in lmiso/
OUT=${OUT:-$here/out/linuxmint-27-kde-plasma-64bit.iso}
WORK=${WORK:-$here/work}
# Mint Breeze lives in its own project (mint-theme), next to this one
THEME=${THEME:-$(dirname "$here")/mint-theme/mint-breeze-green}
EDITION="KDE Plasma"
VOLID="Linux Mint 27 KDE Plasma 64-bit"     # 31 of the 32 characters an ISO label may have
# grub-btrfs is not packaged in Ubuntu: a pinned release, checked against its sha256
GRUB_BTRFS_URL=https://github.com/Antynea/grub-btrfs/archive/refs/tags/v4.14.tar.gz
GRUB_BTRFS_SHA256=4fe2f8a49b39e3e561fc51bbc5a0f81a7222c1e9ef8672e014e0ba3bedad20c6

while getopts i:o:w:t:h opt; do
    case $opt in
        i) IN=$OPTARG ;; o) OUT=$OPTARG ;; w) WORK=$OPTARG ;; t) THEME=$OPTARG ;;
        *) sed -n '2,9p' "$0"; exit 2 ;;
    esac
done

[ "$(id -u)" = 0 ] || { echo "run as root: sudo $0" >&2; exit 1; }
for t in xorriso unsquashfs mksquashfs chroot curl sha256sum; do
    command -v $t >/dev/null || { echo "missing: $t" >&2; exit 1; }
done
if [ -z "$IN" ]; then
    # the Linux Mint Cinnamon ISO dropped into lmiso/ (not a Plasma ISO this project made)
    set -- "$here"/lmiso/*cinnamon*.iso
    if [ ! -f "$1" ]; then
        echo "no input ISO: download the Linux Mint 27 Cinnamon ISO into $here/lmiso/ (or pass it with -i)" >&2; exit 1
    elif [ $# -gt 1 ]; then
        echo "more than one Cinnamon ISO in $here/lmiso/: keep only one there, or pass the one to use with -i" >&2; exit 1
    fi
    IN=$1
fi
[ -f "$IN" ] || { echo "input ISO not found: $IN (check the path given to -i)" >&2; exit 1; }
[ -f "$THEME/install.sh" ] || { echo "Mint Breeze theme not found: $THEME (use -t)" >&2; exit 1; }
THEME=$(cd "$THEME" && pwd)
case $(findmnt -no FSTYPE -T "$(dirname "$WORK")") in
    vfat|exfat|ntfs|ntfs3|fuseblk) echo "workdir must be on a Linux filesystem" >&2; exit 1 ;;
esac

iso=$WORK/iso        # ISO contents
root=$WORK/root      # the live system
log() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

# ---------------------------------------------------------------- mounts for the chroot
mounted=""
# private binds: systemd makes / shared, and a mount made inside a shared bind of /dev would also
# appear on the host's /dev
bind() { mkdir -p "$root$1"; mount --bind "$1" "$root$1"; mounted="$root$1 $mounted"; mount --make-private "$root$1"; }
# Everything mounted under the workdir, deepest first. The chroot binds the host's /dev, /proc and
# /sys there: deleting the workdir while one is still mounted deletes the host's own device files.
work_mounts() { findmnt -rn -o TARGET | awk -v p="$WORK/" 'index($0, p) == 1' | sort -r; }
unmount_work() {
    for m in $(work_mounts); do umount "$m" 2>/dev/null || umount -l "$m" || true; done
    if [ -n "$(work_mounts)" ]; then
        echo "still mounted under $WORK; unmount these, then run the build again:" >&2
        work_mounts >&2
        exit 1
    fi
}
# Delete the workdir safely: only once nothing is mounted under it, and never crossing into a mount.
remove_work() {
    unmount_work
    rm -rf --one-file-system "$WORK"
}
cleanup() {
    for m in $mounted; do umount "$m" 2>/dev/null || umount -l "$m" 2>/dev/null || true; done
    mounted=""
    unmount_work
    rm -f "$root/usr/sbin/policy-rc.d"
    if [ -e "$root/etc/resolv.conf.mintkde" ] || [ -L "$root/etc/resolv.conf.mintkde" ]; then
        rm -f "$root/etc/resolv.conf"; mv "$root/etc/resolv.conf.mintkde" "$root/etc/resolv.conf"
    fi
}
trap cleanup EXIT
# stop on Ctrl+C, a closed terminal or kill: the EXIT trap then unmounts everything
trap 'exit 130' INT; trap 'exit 129' HUP; trap 'exit 143' TERM

# ---------------------------------------------------------------- 1. unpack
log "Unpacking $IN"
remove_work; mkdir -p "$iso" "$(dirname "$OUT")"
log "Downloading grub-btrfs"
curl -fsSL -o "$WORK/grub-btrfs.tar.gz" "$GRUB_BTRFS_URL"
echo "$GRUB_BTRFS_SHA256  $WORK/grub-btrfs.tar.gz" | sha256sum -c --quiet ||
    { echo "grub-btrfs download does not match its checksum" >&2; exit 1; }
xorriso -osirrox on -indev "$IN" -extract / "$iso" 2>/dev/null
chmod -R u+w "$iso"
unsquashfs -f -d "$root" "$iso/casper/filesystem.squashfs"
kernel_before=$(ls "$root"/boot/vmlinuz-* | sort -V | tail -1)

# ---------------------------------------------------------------- 2. customise inside the chroot
log "Preparing the chroot"
bind /dev; bind /dev/pts; bind /proc; bind /sys
# a private /run: the host's would let package scripts reach the host's D-Bus and systemd
mount -t tmpfs tmpfs "$root/run"; mounted="$root/run $mounted"
mv "$root/etc/resolv.conf" "$root/etc/resolv.conf.mintkde"
cp -L /etc/resolv.conf "$root/etc/resolv.conf"
printf '#!/bin/sh\nexit 101\n' > "$root/usr/sbin/policy-rc.d"; chmod 755 "$root/usr/sbin/policy-rc.d"   # start no services
rm -rf "$root/tmp/mint-breeze-green" "$root/tmp/mintkde"
cp -a "$THEME" "$root/tmp/mint-breeze-green"
cp -a "$here/chroot" "$root/tmp/mintkde"
cp -a "$here/files" "$root/tmp/mintkde/files"
mkdir -p "$root/tmp/mintkde/grub-btrfs"
tar -xzf "$WORK/grub-btrfs.tar.gz" -C "$root/tmp/mintkde/grub-btrfs" --strip-components=1

for step in "$root"/tmp/mintkde/[0-9][0-9]-*.sh; do
    log "chroot: $(basename "$step")"
    chroot "$root" /usr/bin/env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8 \
        /bin/sh "/tmp/mintkde/$(basename "$step")"
done
cleanup
rm -rf "$root/tmp/mint-breeze-green" "$root/tmp/mintkde"

# ---------------------------------------------------------------- 3. kernel (only if apt brought a new one)
kernel_after=$(ls "$root"/boot/vmlinuz-* | sort -V | tail -1)
if [ "$kernel_after" != "$kernel_before" ]; then
    log "New kernel $(basename "$kernel_after"): updating casper's kernel and initrd"
    v=${kernel_after#*vmlinuz-}
    cp "$kernel_after" "$iso/casper/vmlinuz"
    cp "$root/boot/initrd.img-$v" "$iso/casper/initrd.lz"
fi

# ---------------------------------------------------------------- 4. live filesystem
log "Writing the manifest and squashfs (xz, this takes a while)"
chroot "$root" dpkg-query -W --showformat='${Package}\t${Version}\n' > "$iso/casper/filesystem.manifest"
# packages the installer removes afterwards: keep only those still in the image
if [ -f "$iso/casper/filesystem.manifest-remove" ]; then
    cut -f1 "$iso/casper/filesystem.manifest" | sed 's/:amd64$//' > "$WORK/installed"
    grep -Fxf "$WORK/installed" "$iso/casper/filesystem.manifest-remove" > "$WORK/remove" || true
    mv "$WORK/remove" "$iso/casper/filesystem.manifest-remove"
fi
du -sx --block-size=1 "$root" | cut -f1 > "$iso/casper/filesystem.size"
rm -f "$iso/casper/filesystem.squashfs"
mksquashfs "$root" "$iso/casper/filesystem.squashfs" -comp xz -b 1M -Xbcj x86 -noappend -quiet

# ---------------------------------------------------------------- 5. boot menus and disc info
log "Renaming Cinnamon to $EDITION in the boot menus"
sed -i "s/Cinnamon/$EDITION/g" "$iso/boot/grub/grub.cfg" "$iso/isolinux/"*.cfg "$iso/.disk/info" 2>/dev/null || true
[ -f "$iso/.disk/README.diskdefines" ] && sed -i "s/Cinnamon/$EDITION/g" "$iso/.disk/README.diskdefines"
grep -q "$EDITION" "$iso/boot/grub/grub.cfg" || { echo "grub.cfg was not renamed" >&2; exit 1; }

rm -f "$iso/isolinux/boot.cat"     # xorriso writes a new boot catalog
(cd "$iso" && find . -type f ! -name md5sum.txt ! -path ./isolinux/isolinux.bin -print0 |
    sort -z | xargs -0 md5sum > md5sum.txt)

# ---------------------------------------------------------------- 6. ISO
# Same options Mint used (.disk/mkisofs): hybrid BIOS (isolinux) + UEFI (shim/grub in efi.img) image,
# with the MBR boot code taken from the input ISO.
log "Writing $OUT"
dd if="$IN" of="$WORK/isohdpfx.bin" bs=432 count=1 status=none
rm -f "$OUT"
xorriso -as mkisofs -R -r -J -joliet-long -l -cache-inodes -iso-level 3 \
    -isohybrid-mbr "$WORK/isohdpfx.bin" -partition_offset 16 \
    -A "Linux Mint Live" -publisher "Linux Mint" -V "$VOLID" \
    -b isolinux/isolinux.bin -c isolinux/boot.cat -no-emul-boot -boot-load-size 4 -boot-info-table \
    -eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot -isohybrid-gpt-basdat -isohybrid-apm-hfsplus \
    -o "$OUT" "$iso"
[ -s "$OUT" ] || { echo "xorriso failed" >&2; exit 1; }
xorriso -indev "$OUT" -report_el_torito plain 2>/dev/null | grep -E 'El Torito boot img|Volume Id' || true
[ -n "${SUDO_UID:-}" ] && chown "$SUDO_UID:$SUDO_GID" "$OUT" "$(dirname "$OUT")"
(cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256")
log "Done: $OUT ($(du -h "$OUT" | cut -f1))"
echo "Workdir kept for inspection: $WORK (the next build deletes it; by hand: sudo rm -rf --one-file-system '$WORK')"
