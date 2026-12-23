#!/usr/bin/env python3
"""Generate AppIcon (1024x1024): gold crescent + star on teal gradient."""
import json, math, os
from PIL import Image, ImageDraw

S = 1024
img = Image.new("RGB", (S, S))
px = img.load()
top, bottom = (10, 51, 61), (5, 26, 36)  # teal gradient matching app design
for y in range(S):
    t = y / S
    c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    for x in range(S):
        px[x, y] = c

d = ImageDraw.Draw(img, "RGBA")
gold = (217, 184, 107, 255)

# decorative ring
d.ellipse([92, 92, S - 92, S - 92], outline=(217, 184, 107, 90), width=6)
d.ellipse([122, 122, S - 122, S - 122], outline=(217, 184, 107, 45), width=3)

# crescent: gold circle cut by background-coloured circle
cx, cy, r = S // 2 - 40, S // 2 + 10, 270
d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=gold)
# repaint cut with vertical gradient approximation
cut = Image.new("RGBA", (S, S), (0, 0, 0, 0))
cd = ImageDraw.Draw(cut)
ox, oy, orr = cx + 150, cy - 95, 235
cd.ellipse([ox - orr, oy - orr, ox + orr, oy + orr], fill=(255, 255, 255, 255))
mask = cut.split()[3]
bg = Image.new("RGB", (S, S))
bp = bg.load()
for y in range(S):
    t = y / S
    c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    for x in range(S):
        bp[x, y] = c
img.paste(bg, (0, 0), mask)
d = ImageDraw.Draw(img, "RGBA")

# eight-point star (khatam) at crescent opening
sx, sy, R, r2 = cx + 235, cy - 215, 105, 44
pts = []
for i in range(16):
    ang = math.pi / 8 * i - math.pi / 2
    rad = R if i % 2 == 0 else r2
    pts.append((sx + rad * math.cos(ang), sy + rad * math.sin(ang)))
d.polygon(pts, fill=gold)
d.ellipse([sx - 26, sy - 26, sx + 26, sy + 26], fill=(10, 51, 61, 255))

out_dir = os.path.join("AdhkarApp", "Assets.xcassets", "AppIcon.appiconset")
os.makedirs(out_dir, exist_ok=True)
img.save(os.path.join(out_dir, "AppIcon1024.png"))
contents = {"images": [{"filename": "AppIcon1024.png", "idiom": "iphone",
                        "scale": "1x", "size": "1024x1024"}],
            "info": {"author": "xcode", "version": 1}}
with open(os.path.join(out_dir, "Contents.json"), "w") as f:
    json.dump(contents, f, indent=2)
root_contents = {"info": {"author": "xcode", "version": 1}}
with open(os.path.join("AdhkarApp", "Assets.xcassets", "Contents.json"), "w") as f:
    json.dump(root_contents, f, indent=2)
print("icon generated")
