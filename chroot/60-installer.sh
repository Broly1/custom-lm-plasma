#!/bin/sh
# live-installer configures the login manager for LightDM only: "log in automatically" edits
# /etc/lightdm/lightdm.conf and OEM mode drops a LightDM file. Point both at SDDM instead.
# Runs inside the chroot.
set -e
f=/usr/lib/live-installer/installer.py
[ -f "$f" ] || { echo "installer: $f missing" >&2; exit 1; }
grep -q 'sddm.conf.d/20-autologin.conf' "$f" && exit 0
dpkg-divert --quiet --local --divert "$f.dist" --add "$f" 2>/dev/null || true

python3 - "$f" <<'EOF'
import sys
p = sys.argv[1]
s = open(p).read()
swaps = [
    # OEM mode: autologin the oem user into the OEM session
    ('''            os.system("cp /usr/share/live-installer/lightdm-oem-config.conf /target/etc/lightdm/lightdm.conf.d/90-oem-config.conf")''',
     '''            os.system("mkdir -p /target/etc/sddm.conf.d && printf '[Autologin]\\\\nUser=oem\\\\nSession=oem-session.desktop\\\\n' > /target/etc/sddm.conf.d/90-oem-config.conf")'''),
    # "Log in automatically"
    ('''            self.do_run_in_chroot(r"sed -i -r 's/^#?(autologin-user)\\s*=.*/\\1={user}/' /etc/lightdm/lightdm.conf".format(user=self.setup.username))''',
     '''            self.do_run_in_chroot(r"mkdir -p /etc/sddm.conf.d && printf '[Autologin]\\nUser={user}\\nSession=plasma\\n' > /etc/sddm.conf.d/20-autologin.conf".format(user=self.setup.username))'''),
    # end of OEM setup
    ('''        os.system("rm -f /etc/lightdm/lightdm.conf.d/90-oem-config.conf")''',
     '''        os.system("rm -f /etc/lightdm/lightdm.conf.d/90-oem-config.conf /etc/sddm.conf.d/90-oem-config.conf")'''),
]
for old, new in swaps:
    if s.count(old) != 1:
        sys.exit("installer.py: expected line not found (upstream code changed):\n" + old)
    s = s.replace(old, new)
open(p, "w").write(s)
EOF
python3 -m py_compile "$f"
echo "installer: autologin and OEM mode now configure SDDM"
