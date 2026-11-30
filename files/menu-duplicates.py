#!/usr/bin/env python3
"""Print the names that Plasma's application menu would show more than once.

Arguments: the applications directories in XDG order (the first one wins for a desktop-file id),
e.g. /usr/local/share/applications /usr/share/applications. Prints "Name: id id..." per duplicate.
"""
import collections
import os
import sys

ids = {}
for base in reversed(sys.argv[1:]):
    for d, _, files in os.walk(base):
        for f in files:
            if f.endswith(".desktop"):
                ids[os.path.relpath(os.path.join(d, f), base).replace("/", "-")] = os.path.join(d, f)

names = collections.defaultdict(list)
for desktop_id, path in ids.items():
    kv, section = {}, None
    for line in open(path, encoding="utf-8", errors="ignore"):
        line = line.rstrip("\n")
        if line.startswith("["):
            section = line
        elif section == "[Desktop Entry]" and "=" in line:
            k, v = line.split("=", 1)
            kv.setdefault(k.strip(), v.strip())
    if kv.get("Type") != "Application" or "true" in (kv.get("NoDisplay"), kv.get("Hidden")):
        continue
    if "KDE" in kv.get("NotShowIn", "").split(";"):
        continue
    if kv.get("OnlyShowIn") and "KDE" not in kv["OnlyShowIn"].split(";"):
        continue
    names[kv.get("Name")].append(desktop_id)

for name, found in sorted(names.items(), key=lambda x: str(x[0])):
    if len(found) > 1:
        print(f"{name}: {' '.join(sorted(found))}")
