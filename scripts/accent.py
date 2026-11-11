#!/usr/bin/env python3
"""Print the strongest colour of an image as "#rrggbb", or nothing when the
image is grey. Usage: accent.py PATH-or-URL (file://, http(s)://, or a path).

Pixels are bucketed by hue and weighted by how colourful they are, so a few
vivid dots on black (a wallpaper pattern) beat a large dull area. Needs Pillow."""
import colorsys, io, sys, urllib.parse, urllib.request

try:
    from PIL import Image
except ImportError:
    sys.exit(0)


def load(src):
    if src.startswith(("http://", "https://")):
        req = urllib.request.Request(src, headers={"User-Agent": "m3-widgets"})
        with urllib.request.urlopen(req, timeout=8) as r:
            return Image.open(io.BytesIO(r.read(8_000_000)))
    if src.startswith("file://"):
        src = urllib.parse.unquote(urllib.parse.urlparse(src).path)
    return Image.open(src)


def main():
    if len(sys.argv) < 2 or not sys.argv[1]:
        return
    try:
        img = load(sys.argv[1]).convert("RGB")
    except Exception:
        return
    # Sample pixels instead of averaging them: averaging would blend fine
    # detail (dots, thin lines) into the background around it.
    scale = min(1.0, 320 / max(img.size))
    img = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.NEAREST)
    buckets = [[0.0, 0.0, 0.0, 0.0] for _ in range(36)]   # weight, r, g, b
    total = 0
    for r, g, b in (img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()):
        total += 1
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        w = (s * v) ** 2                 # vivid and bright counts most
        if s < 0.2 or v < 0.15:
            continue
        k = buckets[int(h * 36) % 36]
        k[0] += w; k[1] += r * w; k[2] += g * w; k[3] += b * w
    # Neighbouring hues belong together: score each bucket with its two neighbours.
    best, score = None, 0.0
    for i in range(36):
        s = sum(buckets[(i + d) % 36][0] for d in (-1, 0, 1))
        if s > score:
            best, score = i, s
    # Ignore an essentially grey image (a handful of tinted pixels).
    if best is None or score < total * 0.004:
        return
    w = r = g = b = 0.0
    for d in (-1, 0, 1):
        k = buckets[(best + d) % 36]
        w += k[0]; r += k[1]; g += k[2]; b += k[3]
    print("#%02x%02x%02x" % (round(r / w), round(g / w), round(b / w)))


main()
