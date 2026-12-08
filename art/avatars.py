#!/usr/bin/env python3
"""FendarOS built-in profile pictures (Settings > Users > choose a picture, and the
Welcome app). Original artwork: simple shapes and gradients, no photos.

    python3 art/avatars.py      writes fendaros/files/usr/share/plasma/avatars/fendaros-*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "fendaros", "files", "usr", "share", "plasma", "avatars")
S = 1024          # drawn big, saved at 512 for smooth edges
FINAL = 512


def lerp(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def vgradient(top, bottom, size=S):
    img = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(img)
    for y in range(size):
        d.line([(0, y), (size, y)], fill=lerp(top, bottom, y / (size - 1)))
    return img


def glow(img, xy, radius, color, strength=0.8):
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = xy
    for i in range(40, 0, -1):
        r = radius * i / 40
        a = int(255 * strength * (1 - i / 40) ** 1.6 / 6)
        d.ellipse([x - r, y - r, x + r, y + r], fill=color + (a,))
    return Image.alpha_composite(img.convert("RGBA"), layer)


def ridge_points(base, amp, rng, step=16):
    pts = []
    h = base
    for x in range(0, S + step, step):
        h += rng.uniform(-amp, amp)
        h = max(base - amp * 5, min(base + amp * 5, h))
        pts.append((x, h))
    return pts


def dusk():
    img = vgradient((46, 16, 101), (236, 112, 160))
    img = glow(img, (S * 0.68, S * 0.42), 260, (255, 214, 170), 1.0)
    d = ImageDraw.Draw(img)
    d.ellipse([S * 0.58, S * 0.32, S * 0.78, S * 0.52], fill=(255, 226, 196, 255))
    rng = random.Random(4)
    for base, col in [(560, (120, 52, 150)), (660, (84, 30, 120)), (770, (52, 18, 86)), (880, (30, 10, 56))]:
        pts = ridge_points(base, 22, rng)
        d.polygon(pts + [(S, S), (0, S)], fill=col)
    return img


def aurora():
    img = vgradient((8, 12, 40), (24, 14, 60)).convert("RGBA")
    rng = random.Random(11)
    for i, col in enumerate([(124, 92, 246), (45, 212, 191), (167, 139, 250)]):
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        y0 = 300 + i * 90
        for x in range(0, S, 4):
            y = y0 + 80 * math.sin(x / 150 + i) + 30 * math.sin(x / 47 + i * 2)
            d.line([(x, y - 140), (x, y + 30)], fill=col + (70,), width=5)
        layer = layer.filter(ImageFilter.GaussianBlur(28))
        img = Image.alpha_composite(img, layer)
    d = ImageDraw.Draw(img)
    for _ in range(120):
        x, y, r = rng.uniform(0, S), rng.uniform(0, S * 0.6), rng.uniform(1, 3)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, int(rng.uniform(80, 220))))
    pts = ridge_points(860, 14, rng)
    d.polygon(pts + [(S, S), (0, S)], fill=(6, 8, 24, 255))
    return img


def sunrise():
    img = vgradient((255, 176, 90), (240, 82, 120))
    img = glow(img, (S / 2, S * 0.58), 380, (255, 240, 200), 1.0)
    d = ImageDraw.Draw(img)
    d.ellipse([S * 0.3, S * 0.38, S * 0.7, S * 0.78], fill=(255, 236, 200, 255))
    for i, y in enumerate(range(640, 1024, 56)):
        d.rectangle([0, y, S, y + 26 + i * 3], fill=(240, 82, 120, 255))
    return img


def ocean():
    img = vgradient((14, 116, 220), (8, 36, 96)).convert("RGBA")
    for i in range(6):
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        y0 = 360 + i * 110
        pts = [(x, y0 + 36 * math.sin(x / 90 + i * 1.3)) for x in range(0, S + 8, 8)]
        col = lerp((125, 211, 252), (12, 74, 160), i / 5)
        d.polygon(pts + [(S, S), (0, S)], fill=col + (235,))
        img = Image.alpha_composite(img, layer)
    return img


def forest():
    img = vgradient((190, 242, 200), (22, 101, 52))
    img = glow(img, (S * 0.3, S * 0.3), 220, (255, 255, 230), 0.9)
    d = ImageDraw.Draw(img)
    rng = random.Random(5)
    for row, (base, col) in enumerate([(640, (34, 139, 84)), (760, (21, 101, 62)), (900, (10, 64, 40))]):
        x = -60 + row * 40
        while x < S + 60:
            w = rng.uniform(90, 150)
            h = rng.uniform(220, 360)
            d.polygon([(x, base), (x + w / 2, base - h), (x + w, base)], fill=col)
            x += w * 0.7
        d.rectangle([0, base, S, S], fill=col)
    return img


def orbit():
    img = vgradient((20, 10, 44), (58, 22, 110))
    rng = random.Random(9)
    d = ImageDraw.Draw(img)
    for _ in range(90):
        x, y, r = rng.uniform(0, S), rng.uniform(0, S), rng.uniform(1, 3.5)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(255, 255, 255, int(rng.uniform(90, 230))))
    img = glow(img, (S / 2, S / 2), 360, (167, 139, 250), 0.9)
    planet = Image.new("RGBA", img.size, (0, 0, 0, 0))
    pd = ImageDraw.Draw(planet)
    for i in range(300, 0, -1):
        t = i / 300
        pd.ellipse([S / 2 - i, S / 2 - i, S / 2 + i, S / 2 + i], fill=lerp((250, 204, 21), (139, 92, 246), t) + (255,))
    ring = Image.new("RGBA", img.size, (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    rd.ellipse([S / 2 - 470, S / 2 - 120, S / 2 + 470, S / 2 + 120], outline=(237, 233, 254, 230), width=26)
    ring = ring.rotate(-18, resample=Image.BICUBIC, center=(S / 2, S / 2))
    front = ring.copy()
    # the ring passes behind the top of the planet and in front of the bottom
    back_mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(back_mask).rectangle([0, 0, S, S / 2], fill=255)
    img = Image.alpha_composite(img, Image.composite(ring, Image.new("RGBA", img.size, (0, 0, 0, 0)), back_mask))
    img = Image.alpha_composite(img, planet)
    front_mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(front_mask).rectangle([0, S / 2, S, S], fill=255)
    img = Image.alpha_composite(img, Image.composite(front, Image.new("RGBA", img.size, (0, 0, 0, 0)), front_mask))
    return img


def bloom():
    img = vgradient((253, 230, 255), (244, 114, 182)).convert("RGBA")
    cx = cy = S / 2
    for ring, (n, r, length, col) in enumerate([(12, 0, 380, (217, 70, 239)), (12, 15, 300, (236, 72, 153)), (8, 0, 200, (250, 204, 255))]):
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        for i in range(n):
            a = math.radians(i * 360 / n + r)
            px, py = cx + math.cos(a) * length * 0.5, cy + math.sin(a) * length * 0.5
            w = length * 0.28
            d.ellipse([px - w, py - w, px + w, py + w], fill=col + (150,))
        img = Image.alpha_composite(img, layer)
    d = ImageDraw.Draw(img)
    d.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=(254, 240, 138, 255))
    return img


def blade():
    img = vgradient((167, 139, 250), (76, 29, 149)).convert("RGBA")
    img = glow(img, (S * 0.35, S * 0.3), 420, (255, 255, 255), 0.6)
    import subprocess
    import tempfile
    with tempfile.NamedTemporaryFile(suffix=".png") as t:
        subprocess.run(["rsvg-convert", "-w", "600", "-h", "600", os.path.join(ROOT, "art", "mark.svg"), "-o", t.name], check=True)
        mark = Image.open(t.name).convert("RGBA")
        mark.load()
    shadow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    shadow.alpha_composite(Image.new("RGBA", mark.size, (30, 0, 60, 0)), (0, 0))
    a = mark.getchannel("A").point(lambda v: v // 3)
    sh = Image.new("RGBA", mark.size, (30, 0, 60, 255))
    sh.putalpha(a)
    shadow.alpha_composite(sh, (int((S - mark.width) / 2), int((S - mark.height) / 2) + 18))
    img = Image.alpha_composite(img, shadow.filter(ImageFilter.GaussianBlur(18)))
    img.alpha_composite(mark, (int((S - mark.width) / 2), int((S - mark.height) / 2)))
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in [("dusk", dusk), ("aurora", aurora), ("sunrise", sunrise), ("ocean", ocean),
                     ("forest", forest), ("orbit", orbit), ("bloom", bloom), ("blade", blade)]:
        img = fn().convert("RGB").resize((FINAL, FINAL), Image.LANCZOS)
        path = os.path.join(OUT, f"fendaros-{name}.png")
        img.save(path, optimize=True)
        print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
