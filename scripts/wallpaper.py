#!/usr/bin/env python3
"""Print Plasma's wallpaper for the primary screen as JSON:
{"image": path or null, "fillMode": int, "color": "#rrggbb"}.
Only the plain image wallpaper is known; slideshows and other plugins give null."""
import configparser, json, os, re, urllib.parse

path = os.path.expanduser("~/.config/plasma-org.kde.plasma.desktop-appletsrc")
groups = {}
cur = None
try:
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.rstrip("\n")
            if line.startswith("["):
                cur = tuple(re.findall(r"\[([^\]]*)\]", line))
                groups.setdefault(cur, {})
            elif cur is not None and "=" in line:
                k, v = line.split("=", 1)
                groups[cur][k] = v
except OSError:
    pass

out = {"image": None, "fillMode": 2, "color": "#000000"}
for g, kv in groups.items():
    if len(g) != 2 or g[0] != "Containments":
        continue
    if kv.get("formfactor", "0") != "0" or kv.get("location", "0") != "0" or kv.get("lastScreen") != "0":
        continue
    if not kv.get("activityId"):
        continue
    plugin = kv.get("wallpaperplugin", "org.kde.image")
    if plugin != "org.kde.image":
        break
    w = groups.get((*g, "Wallpaper", "org.kde.image", "General"), {})
    img = w.get("Image", "")
    if img.startswith("file://"):
        img = urllib.parse.unquote(img[7:])
    if img and os.path.isdir(img):
        # A wallpaper package: take its largest image.
        imgs = []
        for root, _, files in os.walk(os.path.join(img, "contents", "images")):
            imgs += [os.path.join(root, f) for f in files]
        img = max(imgs, key=os.path.getsize) if imgs else ""
    if img and os.path.isfile(img):
        out["image"] = img
    try:
        out["fillMode"] = int(w.get("FillMode", 2))
    except ValueError:
        pass
    c = w.get("Color", "")
    if re.fullmatch(r"\d+,\d+,\d+", c):
        out["color"] = "#%02x%02x%02x" % tuple(int(x) for x in c.split(","))
    elif c.startswith("#"):
        out["color"] = c
    break
print(json.dumps(out))
