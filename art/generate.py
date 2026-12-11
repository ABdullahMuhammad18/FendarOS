#!/usr/bin/env python3
"""Render every FendarOS image from code, so the artwork can be rebuilt.

Brand: chrome blade "F" (art/mark.svg, art/logo.svg), violet light on near-black,
"Fendar" in silver + "OS" in violet (Montserrat SemiBold), body text in Inter.

Needs: python3-pil, python3-numpy, librsvg2-bin (rsvg-convert), the Inter and
Montserrat fonts, and grub-common (grub-mkfont) for the boot-menu fonts.
Usage: python3 art/generate.py            (writes into fendaros/files/... etc.)
       python3 art/generate.py boot       (only the start-up and shutdown screens)
       python3 art/generate.py wallpapers (only the extra wallpapers and colour-theme wallpapers)
"""
import math
import os
import shutil
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
FILES = os.path.join(ROOT, "fendaros", "files")
CALAMARES = os.path.join(ROOT, "fendaros", "calamares", "branding", "fendaros")
ISOART = os.path.join(ROOT, "iso", "config", "fendaros-art")
LOGO = os.path.join(ART, "logo.svg")   # app icon (tile)
MARK = os.path.join(ART, "mark.svg")   # bare mark for boot screens

# Palette
NIGHT_TOP = "#07060F"
NIGHT_BOTTOM = "#130C2C"
VIOLET = "#8B5CF6"
VIOLET_DEEP = "#6D3DF5"
LAVENDER = "#C9B8FF"
SILVER = (236, 234, 245)

FONT_DIRS = ["/usr/share/fonts/opentype/inter", "/usr/share/fonts/truetype/inter", "/usr/share/fonts/inter",
             "/usr/share/fonts/truetype/google-fonts/ofl/montserrat", "/usr/share/fonts/truetype/montserrat",
             "/usr/share/fonts/opentype/montserrat", os.path.expanduser("~/.fonts")]


def _find(names):
    for d in FONT_DIRS:
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p):
                return p
    return None


def font(weight, size):
    """Inter (body text)."""
    names = {"semibold": ["Inter-SemiBold.otf", "Inter-SemiBold.ttf"],
             "medium": ["Inter-Medium.otf", "Inter-Medium.ttf"],
             "regular": ["Inter-Regular.otf", "Inter-Regular.ttf"]}[weight]
    p = _find(names)
    if not p:
        sys.exit("Inter font not found (apt install fonts-inter)")
    return ImageFont.truetype(p, size)


def brand_font(weight, size):
    """Montserrat (brand lettering); variable or static files both work."""
    var = _find(["Montserrat[wght].ttf", "Montserrat-VariableFont_wght.ttf"])
    if var:
        f = ImageFont.truetype(var, size)
        f.set_variation_by_name({"semibold": "SemiBold", "medium": "Medium", "regular": "Regular"}[weight])
        return f
    p = _find([f"Montserrat-{weight.capitalize()}.ttf", f"Montserrat-{weight.capitalize()}.otf"])
    if not p:
        sys.exit("Montserrat font not found (apt install fonts-montserrat)")
    return ImageFont.truetype(p, size)


def out(*parts):
    p = os.path.join(*parts)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    return p


def svg_png(svg, size):
    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as t:
        tmp = t.name
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), svg, "-o", tmp], check=True)
    im = Image.open(tmp).convert("RGBA")
    im.load()
    os.unlink(tmp)
    return im


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255.0


def grain(img, rng, amount=1.2):
    return img + rng.normal(0, amount / 255, img.shape).astype(np.float32)


def to_image(arr):
    return Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")


# ----------------------------------------------------------------- backgrounds
# Colour themes: the same silk scene in other colours (the default is violet).
#   night/day: top and bottom of the sky; glows: three soft lights; silk: the
#   light curves on the dark and on the light picture.
PALETTES = {
    "Violet": dict(night=(NIGHT_TOP, NIGHT_BOTTOM), day=("#F6F4FF", "#E3DCFF"),
                   glows=("#7C4DFF", "#6D3DF5", "#3B2A8C"), silk=("#A88BFF", "#7C4DFF")),
    "Ocean": dict(night=("#030812", "#0A1B33"), day=("#F2F8FF", "#D3E6FF"),
                  glows=("#2563EB", "#0EA5E9", "#1E3A8A"), silk=("#7DD3FC", "#0369A1")),
    "Aurora": dict(night=("#02090C", "#0A1A2C"), day=("#F0FBF9", "#D9F1EE"),
                   glows=("#14B8A6", "#7C3AED", "#15803D"), silk=("#5EEAD4", "#0F766E")),
    "Rose": dict(night=("#0E050A", "#2A0B1D"), day=("#FFF5F9", "#FFDCEB"),
                 glows=("#DB2777", "#F472B6", "#831843"), silk=("#F9A8D4", "#BE185D")),
    "Ember": dict(night=("#0E0704", "#2A1206"), day=("#FFF8F1", "#FFE4C7"),
                  glows=("#EA580C", "#F59E0B", "#7C2D12"), silk=("#FDBA74", "#C2410C")),
    "Forest": dict(night=("#030B07", "#0A2117"), day=("#F3FBF6", "#D6F1E1"),
                   glows=("#16A34A", "#10B981", "#14532D"), silk=("#86EFAC", "#047857")),
    "Graphite": dict(night=("#060709", "#17191E"), day=("#F7F8FA", "#E1E4EA"),
                     glows=("#64748B", "#94A3B8", "#334155"), silk=("#CBD5E1", "#475569")),
}


def silk_lines(img, u, v, dark, seed, pal=None):
    """Thin luminous curves, like light caught on silk (as in the brand sheet)."""
    rng = np.random.default_rng(seed)
    pal = pal or PALETTES["Violet"]
    curves = [  # (base y, amplitude, frequency, phase, thickness, brightness, x fade centre)
        (0.10, 0.20, 0.55, 0.3, 0.0030, 0.95, 0.18),
        (0.16, 0.18, 0.60, 0.6, 0.0016, 0.55, 0.22),
        (0.88, -0.22, 0.50, 2.1, 0.0036, 1.30, 0.75),
        (0.92, -0.20, 0.55, 2.4, 0.0020, 0.75, 0.80),
    ]
    col = hexrgb(pal["silk"][0]) if dark else hexrgb(pal["silk"][1])
    for (yb, amp, fr, ph, th, br, xc) in curves:
        ph += rng.uniform(-0.05, 0.05)
        y = yb + amp * np.sin(2 * math.pi * (u * fr) + ph) * (1 - u if yb < 0.5 else u)
        d = np.abs(v - y)
        line = np.exp(-(d ** 2) / (2 * th ** 2)) + 0.35 * np.exp(-(d ** 2) / (2 * (th * 8) ** 2))
        fade = np.exp(-((u - xc) ** 2) / 0.09)
        a = (line * fade * br)[..., None]
        if dark:
            img = img + col[None, None, :] * a
        else:
            img = img * (1 - a * 0.5) + col[None, None, :] * a * 0.5
    return img


def wallpaper(w, h, dark=True, seed=7, pal=None):
    """Night violet (or day lavender): soft glows and two bands of silk light."""
    pal = pal or PALETTES["Violet"]
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    top, bot = (hexrgb(c) for c in (pal["night"] if dark else pal["day"]))
    img = top[None, None, :] * (1 - v[..., None]) + bot[None, None, :] * v[..., None]
    g1, g2, g3 = pal["glows"]
    glows = [(0.62, 0.02, 0.30, g1, 0.55), (0.98, 0.78, 0.35, g2, 0.45), (0.10, 0.65, 0.30, g3, 0.35)]
    for gx, gy, r, c, s in glows:
        g = np.exp(-(((u - gx) * w / h) ** 2 + (v - gy) ** 2) / (2 * r ** 2))
        cc = hexrgb(c)
        if dark:
            img = img + cc[None, None, :] * (g * s * 0.55)[..., None]
        else:
            img = img * (1 - (g * s * 0.35)[..., None]) + cc[None, None, :] * (g * s * 0.35)[..., None]
    img = silk_lines(img, u, v, dark, seed, pal)
    if dark:
        vig = 1 - 0.30 * ((u - 0.5) ** 2 + (v - 0.5) ** 2) * 1.6
        img = img * vig[..., None]
    return to_image(grain(img, rng))


def ridge(n, rng, rough=0.55, octaves=7):
    """1-D fractal ridge line in 0..1."""
    xs = np.linspace(0, 1, n)
    hgt = np.zeros(n)
    amp, freq = 1.0, 2.0
    for _ in range(octaves):
        pts = rng.uniform(-1, 1, int(freq) + 2)
        hgt += amp * np.interp(xs * (len(pts) - 1), np.arange(len(pts)), pts)
        amp *= rough
        freq *= 2.1
    hgt = (hgt - hgt.min()) / (hgt.max() - hgt.min())
    return hgt


def boot_background(w, h, seed=3):
    """Boot and splash background: night sky, violet horizon glow, dark mountains."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    top, bot = hexrgb("#06050C"), hexrgb("#120B26")
    img = top[None, None, :] * (1 - v[..., None]) + bot[None, None, :] * v[..., None]
    horizon = np.exp(-((v - 0.80) ** 2) / (2 * 0.10 ** 2)) * np.exp(-((u - 0.55) ** 2) / 0.5)
    img = img + hexrgb("#5B37D6")[None, None, :] * (horizon * 0.22)[..., None]
    layers = [  # (base, height, crest colour, foot colour, seed)
        (0.80, 0.19, "#2B2445", "#0F0C1B", 11),
        (0.90, 0.14, "#1A1528", "#060509", 23),
    ]
    for base, height, ct, cb, sd in layers:
        r = ridge(w, np.random.default_rng(sd), rough=0.5, octaves=7)
        crest = base - height * r                       # y (0..1) of the ridge per column
        below = (v - crest[None, :]) * h                 # pixels below the crest
        inside = below >= 0
        t = np.clip(below / (0.22 * h), 0, 1) ** 0.6     # lighter near the crest, darker at the foot
        col = hexrgb(ct)[None, None, :] * (1 - t[..., None]) + hexrgb(cb)[None, None, :] * t[..., None]
        rim = np.exp(-(below ** 2) / 4.0)                # thin violet light along the ridge
        col = col + hexrgb("#9C7DFF")[None, None, :] * (rim * 0.30)[..., None]
        img = np.where(inside[..., None], col, img)
        # mist rising in front of each range
        mist = np.exp(-((v - base) ** 2) / (2 * 0.025 ** 2)) * 0.10
        img = img + hexrgb("#3A2B78")[None, None, :] * mist[..., None]
    return to_image(grain(img, rng, 1.0))


def dunes(w, h, dark=True, seed=17):
    """Soft rolling dunes under a low sun (day) or a violet dusk with a moon (night)."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    if dark:
        sky = ("#0B0820", "#3A1C5C", "#C2547A")       # top, middle, horizon
        sun, sun_c, haze = (0.70, 0.40), "#FFE3F0", "#F472B6"
        layers = [("#5B2A6E", "#2E1640"), ("#3E1D57", "#1C0F30"), ("#28133F", "#110922"), ("#170B27", "#07040E")]
    else:
        sky = ("#BFD6FF", "#F7D9E8", "#FFE3C2")
        sun, sun_c, haze = (0.70, 0.42), "#FFF6E0", "#FFB38A"
        layers = [("#F3C6B5", "#E9A99A"), ("#E7A693", "#D4877A"), ("#D08672", "#B5665D"), ("#A85A52", "#7E3F40")]
    t = np.clip(v / 0.62, 0, 1)[..., None]
    a, b, c = (hexrgb(k) for k in sky)
    img = np.where(t < 0.6, a * (1 - t / 0.6) + b * (t / 0.6), b * (1 - (t - 0.6) / 0.4) + c * ((t - 0.6) / 0.4))
    d2 = ((u - sun[0]) * w / h) ** 2 + (v - sun[1]) ** 2
    img = img + hexrgb(haze)[None, None, :] * (np.exp(-d2 / (2 * 0.16 ** 2)) * (0.30 if dark else 0.22))[..., None]
    disc = np.clip((0.055 - np.sqrt(d2)) / 0.004, 0, 1)
    img = img * (1 - disc[..., None]) + hexrgb(sun_c)[None, None, :] * disc[..., None]
    if dark:   # a few stars
        stars = (rng.random((h, w)) > 0.99965) * rng.uniform(0.3, 1.0, (h, w)) * (v < 0.5)
        img = img + (stars * 0.8)[..., None]
    bases = (0.60, 0.70, 0.80, 0.92)
    heights = (0.07, 0.09, 0.11, 0.13)
    xs = u[0]
    for i, ((ct, cb), base, hgt) in enumerate(zip(layers, bases, heights)):
        lr = np.random.default_rng(seed + 31 * i)
        r = np.zeros_like(xs)
        for f, a in ((0.6, 1.0), (1.3, 0.45), (2.7, 0.18)):      # long smooth swells
            r += a * np.sin(2 * math.pi * (f * xs + lr.uniform(0, 1)))
        r = (r - r.min()) / (r.max() - r.min())
        slope = np.gradient(r) * w / 3.0
        crest = base - hgt * r
        below = (v - crest[None, :]) * h
        inside = below >= 0
        tt = np.clip(below / (0.25 * h), 0, 1) ** 0.7
        side = 0.5 + 0.5 * np.tanh(slope)[None, :]                 # the side facing the sun is lighter
        col = hexrgb(ct)[None, None, :] * (1 - tt[..., None]) + hexrgb(cb)[None, None, :] * tt[..., None]
        col = col * (0.9 + 0.16 * side)[..., None]
        rim = np.exp(-(below ** 2) / 6.0) * (0.30 if dark else 0.20)
        col = col + hexrgb(haze)[None, None, :] * rim[..., None]
        img = np.where(inside[..., None], col, img)
    return to_image(grain(img, rng, 1.0))


def orbit(w, h, dark=True, seed=23):
    """A glowing planet rising at the corner, with thin orbit rings around it."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    if dark:
        top, bot = hexrgb("#04050E"), hexrgb("#0C0A22")
        ring_c, glow_c, p0, p1 = hexrgb("#9DB4FF"), hexrgb("#6D5BFF"), hexrgb("#2A1F6E"), hexrgb("#8F7CFF")
    else:
        top, bot = hexrgb("#F4F6FF"), hexrgb("#DFE2FA")
        ring_c, glow_c, p0, p1 = hexrgb("#6E7FD9"), hexrgb("#B4A9FF"), hexrgb("#7F74E8"), hexrgb("#ECE9FF")
    img = top[None, None, :] * (1 - v[..., None]) + bot[None, None, :] * v[..., None]
    cx, cy, R = 0.80, 1.18, 0.62                     # planet centre (in height units) and radius
    px, py = u * w / h, v
    dx, dy = px - cx * w / h, py - cy
    dist = np.sqrt(dx ** 2 + dy ** 2)
    # glow around the planet
    img = img + glow_c[None, None, :] * (np.exp(-np.maximum(dist - R, 0) / 0.10) * (0.45 if dark else 0.16))[..., None]
    # thin tilted rings (ellipses)
    ang = -0.32
    ex = dx * math.cos(ang) - dy * math.sin(ang)
    ey = dx * math.sin(ang) + dy * math.cos(ang)
    for k, (rr, th, br) in enumerate(((0.92, 0.0016, 0.9), (1.10, 0.0011, 0.55), (1.34, 0.0019, 0.75),
                                      (1.62, 0.0010, 0.4), (1.95, 0.0014, 0.35))):
        e = np.sqrt((ex / rr) ** 2 + (ey / (rr * 0.42)) ** 2)
        line = np.exp(-((e - 1) ** 2) / (2 * (th / 0.42) ** 2))
        front = (ey > 0) | (dist > R)                 # hidden behind the planet
        a = (line * br * front)[..., None]
        img = img + ring_c[None, None, :] * a * (0.9 if dark else 0.6) if dark else img * (1 - a * 0.5) + ring_c[None, None, :] * a * 0.5
    # the planet: lit from the top left
    inside = dist <= R
    lx, ly = -0.55, -0.83
    nz = np.sqrt(np.clip(1 - (dist / R) ** 2, 0, 1))
    lit = np.clip((dx / R) * lx + (dy / R) * ly + nz * 0.25, 0, 1) ** 1.4
    planet = p0[None, None, :] * (1 - lit[..., None]) + p1[None, None, :] * lit[..., None]
    edge = np.clip((R - dist) / 0.003, 0, 1)[..., None]
    img = np.where(inside[..., None], img * (1 - edge) + planet * edge, img)
    if dark:
        stars = (rng.random((h, w)) > 0.9996) * rng.uniform(0.25, 1.0, (h, w)) * (dist > R + 0.05)
        img = img + (stars * 0.85)[..., None]
    return to_image(grain(img, rng, 1.0))


def wallpapers_extra():
    """More wallpapers: each colour theme's own (Ocean, Rose…), plus Dunes and Orbit.
    Each is a Plasma wallpaper package with a light and a dark picture."""
    names = {"Ocean": "FendarOS Ocean", "Aurora": "FendarOS Aurora", "Rose": "FendarOS Rose", "Ember": "FendarOS Ember",
             "Forest": "FendarOS Forest", "Graphite": "FendarOS Graphite", "Dunes": "Dunes", "Orbit": "Orbit"}
    for key, title in names.items():
        if key == "Dunes":
            dark, light = dunes(3840, 2160, True), dunes(3840, 2160, False)
        elif key == "Orbit":
            dark, light = orbit(3840, 2160, True), orbit(3840, 2160, False)
        else:
            dark = wallpaper(3840, 2160, dark=True, pal=PALETTES[key])
            light = wallpaper(3840, 2160, dark=False, pal=PALETTES[key])
        wp = os.path.join(FILES, f"usr/share/wallpapers/FendarOS-{key}")
        for (W, H) in ((3840, 2160), (1920, 1080)):
            dark.resize((W, H), Image.LANCZOS).save(out(wp, f"contents/images_dark/{W}x{H}.jpg"), quality=90)
            light.resize((W, H), Image.LANCZOS).save(out(wp, f"contents/images/{W}x{H}.jpg"), quality=90)
        dark.resize((400, 225), Image.LANCZOS).save(out(wp, "contents/screenshot.jpg"), quality=88)
        with open(out(wp, "metadata.json"), "w") as f:
            f.write('{\n    "KPlugin": {\n        "Authors": [{"Name": "FendarOS"}],\n'
                    f'        "Id": "FendarOS-{key}",\n        "License": "CC-BY-SA-4.0",\n'
                    f'        "Name": "{title}"\n    }}\n}}\n')
        print(f"  wallpaper {title}")


# ----------------------------------------------------------------- lettering
def _text_layer(text, f, fill_top, fill_bottom, tracking):
    adv = [f.getlength(ch) for ch in text]
    asc, desc = f.getmetrics()
    wdt = int(sum(adv) + tracking * (len(text) - 1)) + 8
    hgt = asc + desc + 8
    mask = Image.new("L", (wdt, hgt), 0)
    d = ImageDraw.Draw(mask)
    xpos = 4
    for ch, a in zip(text, adv):
        d.text((xpos, 4), ch, font=f, fill=255)
        xpos += a + tracking
    grad = np.zeros((hgt, wdt, 4), np.uint8)
    t = np.linspace(0, 1, hgt)[:, None]
    top, bot = np.array(fill_top, np.float32), np.array(fill_bottom, np.float32)
    grad[..., :3] = (top[None, None, :] * (1 - t[..., None]) + bot[None, None, :] * t[..., None]).astype(np.uint8)
    grad[..., 3] = np.array(mask)
    return Image.fromarray(grad, "RGBA")


def wordmark(size, on_dark=True):
    """"Fendar" in silver (or ink on light backgrounds) + "OS" in violet."""
    f = brand_font("semibold", size)
    tr = size * 0.01
    a = _text_layer("Fendar", f, (255, 255, 255) if on_dark else (24, 20, 44),
                    (214, 210, 230) if on_dark else (40, 34, 70), tr)
    b = _text_layer("OS", f, (186, 160, 255), (124, 77, 255), tr)
    gap = int(size * 0.02)
    im = Image.new("RGBA", (a.width + b.width + gap, max(a.height, b.height)), (0, 0, 0, 0))
    im.alpha_composite(a, (0, 0))
    im.alpha_composite(b, (a.width + gap - 8, 0))
    return im.crop(im.getbbox())


def wordmark_mono(size):
    """"FendarOS" all in silver-white (start-up and shutdown screens)."""
    f = brand_font("semibold", size)
    lay = _text_layer("FendarOS", f, (255, 255, 255), (214, 220, 232), size * 0.01)
    return lay.crop(lay.getbbox())


def tagline(size, color=(189, 182, 214, 255), text="A MODERN LINUX EXPERIENCE"):
    f = brand_font("medium", size)
    lay = _text_layer(text, f, color[:3], color[:3], size * 0.42)
    lay.putalpha(Image.eval(lay.split()[3], lambda p: p * color[3] // 255))
    return lay.crop(lay.getbbox())


def label(text, size, color=(205, 198, 230, 255)):
    f = font("regular", size)
    bbox = f.getbbox(text)
    im = Image.new("RGBA", (bbox[2] + 8, bbox[3] + 8), (0, 0, 0, 0))
    ImageDraw.Draw(im).text((4, 2), text, font=f, fill=color)
    return im.crop(im.getbbox())


# ----------------------------------------------------------------- shapes
def radial(size, color, alpha=1.0, power=2.0):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2
    d = np.sqrt((x - c) ** 2 + (y - c) ** 2) / c
    a = np.clip(1 - d, 0, 1) ** power * alpha
    arr = np.zeros((size, size, 4), np.float32)
    arr[..., :3] = np.array(color, dtype=np.float32)
    arr[..., 3] = a * 255
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def pill(w, h, fill, outline=None, outline_w=2, radius=None):
    s = 4
    im = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = (radius if radius is not None else h / 2) * s
    d.rounded_rectangle((0, 0, w * s - 1, h * s - 1), r, fill=fill, outline=outline, width=outline_w * s)
    return im.resize((w, h), Image.LANCZOS)


def gradient_pill(w, h, c0, c1):
    g = np.zeros((h, w, 4), np.uint8)
    t = np.linspace(0, 1, w)[None, :, None]
    g[..., :3] = (np.array(c0)[None, None, :] * (1 - t) + np.array(c1)[None, None, :] * t).astype(np.uint8)
    g[..., 3] = np.array(pill(w, h, (255, 255, 255, 255)).split()[3])
    return Image.fromarray(g, "RGBA")


def glass_panel(w, h, radius, dark=True):
    pad = 40
    im = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    im.alpha_composite(pill(w, h, (0, 0, 0, 110 if dark else 50), radius=radius), (pad, pad + 10))
    im = im.filter(ImageFilter.GaussianBlur(18))
    hole = Image.new("L", im.size, 255)
    hole.paste(Image.eval(pill(w, h, (255, 255, 255, 255), radius=radius).split()[3], lambda a: 255 - a), (pad, pad))
    im.putalpha(Image.fromarray(np.minimum(np.array(im.split()[3]), np.array(hole)).astype(np.uint8)))
    body = pill(w, h, (200, 185, 255, 30) if dark else (255, 255, 255, 150),
                outline=(201, 184, 255, 80) if dark else (255, 255, 255, 220), outline_w=2, radius=radius)
    im.alpha_composite(body, (pad, pad))
    g = np.zeros((h, w, 4), np.uint8)
    g[..., :3] = 255
    g[..., 3] = (np.clip(1 - np.linspace(0, 1, h) * 2.4, 0, 1) * (30 if dark else 60)).astype(np.uint8)[:, None]
    sheen = Image.fromarray(g, "RGBA")
    mask = pill(w, h, (255, 255, 255, 255), radius=radius).split()[3]
    sheen.putalpha(Image.fromarray(np.minimum(np.array(sheen.split()[3]), np.array(mask)).astype(np.uint8)))
    im.alpha_composite(sheen, (pad, pad))
    return im, pad


def centre(canvas, img, y):
    canvas.alpha_composite(img, ((canvas.width - img.width) // 2, int(y)))


# ----------------------------------------------------------------- pieces
def grub_extras():
    """Menu highlight (9-slice pill) and bitmap fonts for the GRUB theme."""
    gdir = os.path.join(FILES, "usr/share/fendaros/grub")
    r, size = 12, 48
    hl = pill(size, size, (139, 92, 246, 70), outline=(201, 184, 255, 140), outline_w=1, radius=r)
    boxes = {"nw": (0, 0, r, r), "n": (r, 0, size - r, r), "ne": (size - r, 0, size, r),
             "w": (0, r, r, size - r), "c": (r, r, size - r, size - r), "e": (size - r, r, size, size - r),
             "sw": (0, size - r, r, size), "s": (r, size - r, size - r, size), "se": (size - r, size - r, size, size)}
    for k, b in boxes.items():
        hl.crop(b).save(out(gdir, f"select_{k}.png"))
    if not shutil.which("grub-mkfont"):
        print("grub-mkfont missing: keeping the committed GRUB fonts")
        return
    for weight, sizes in (("Regular", (16, 18, 20)), ("Medium", (20,))):
        src = _find([f"Inter-{weight}.otf", f"Inter-{weight}.ttf"])
        if not src:
            sys.exit(f"Inter-{weight} not found")
        for sz in sizes:
            # -n gives each weight its own family, so GRUB can tell them apart:
            # "Inter Regular <size>" and "Inter Medium Regular <size>".
            subprocess.run(["grub-mkfont", "-s", str(sz), "-n", f"Inter {weight}" if weight != "Regular" else "Inter",
                            "-o", out(gdir, f"inter-{weight.lower()}-{sz}.pf2"), src], check=True, stderr=subprocess.DEVNULL)


# ----------------------------------------------------------------- start-up and shutdown screens
BOOT_BLUE = (105, 169, 255)    # #69a9ff
BOOT_CYAN = (112, 228, 255)    # #70e4ff


def boot_screens():
    """Pieces for the start-up and shutdown screens (fendaros-boot-screens puts
    them together with the text, drawn on the PC in its own language). Drawn at
    twice their size on a 1080p screen, so they stay sharp on 4K panels."""
    d = os.path.dirname(out(FILES, "usr/share/fendaros/boot/images/x"))
    # FendarOS mark in silver, without the violet (the screens' accent is blue)
    with open(MARK) as f:
        svg = f.read().replace("#A38DF2", "#C6D2E6").replace("#6D3DF5", "#93AACF")
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as t:
        t.write(svg)
    svg_png(t.name, 288).save(os.path.join(d, "mark.png"))
    os.unlink(t.name)
    wordmark_mono(80).save(os.path.join(d, "wordmark.png"))
    # a soft blue glow behind the middle of the screen
    radial(640, (40, 88, 170), alpha=0.30, power=2.6).save(os.path.join(d, "glow.png"))
    # power symbol: an open ring and a stem, in light blue with a faint halo
    s, P = 8, 128
    big = Image.new("RGBA", (P * s, P * s), (0, 0, 0, 0))
    dr = ImageDraw.Draw(big)
    col = (139, 197, 255, 255)
    w = 7 * s
    dr.arc((22 * s, 26 * s, 106 * s, 110 * s), 300, 240, fill=col, width=w)
    dr.rounded_rectangle((64 * s - w // 2, 14 * s, 64 * s + w // 2, 64 * s), w // 2, fill=col)
    icon = big.resize((P, P), Image.LANCZOS)
    halo = Image.new("RGBA", (P, P), (91, 170, 255, 0))
    halo.putalpha(icon.split()[3].filter(ImageFilter.GaussianBlur(9)).point(lambda a: int(a * 0.45)))
    halo.alpha_composite(icon)
    halo.save(os.path.join(d, "power.png"))
    # the thin line: a dim track, a moving blue-to-cyan segment, and a still line
    # for when motion is reduced
    pill(480, 6, (28, 39, 53, 255)).save(os.path.join(d, "track.png"))
    seg = gradient_pill(168, 6, BOOT_BLUE, BOOT_CYAN)
    a = np.array(seg.split()[3]).astype(np.float32)
    xs = np.linspace(0, 1, 168)
    a *= np.clip(np.minimum(xs / 0.18, (1 - xs) / 0.18), 0, 1)[None, :]
    seg.putalpha(Image.fromarray(a.astype(np.uint8)))
    seg.save(os.path.join(d, "segment.png"))
    still = gradient_pill(480, 6, BOOT_BLUE, BOOT_CYAN)
    still.putalpha(still.split()[3].point(lambda v: int(v * 0.85)))
    still.save(os.path.join(d, "line-still.png"))
    # password box for encrypted disks, its lock and dots
    pill(760, 104, (11, 16, 24, 235), outline=(38, 51, 72, 255), outline_w=2, radius=26).save(os.path.join(d, "entry.png"))
    b = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    ImageDraw.Draw(b).ellipse((2, 2, 25, 25), fill=(219, 232, 251, 240))
    b.save(os.path.join(d, "bullet.png"))
    L = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
    dl = ImageDraw.Draw(L)
    c = (139, 197, 255, 255)
    dl.rounded_rectangle((36, 84, 156, 176), 20, fill=c)
    dl.arc((56, 20, 136, 116), 180, 360, fill=c, width=16)
    dl.line((56, 68, 56, 88), fill=c, width=16)
    dl.line((135, 68, 135, 88), fill=c, width=16)
    dl.ellipse((84, 112, 108, 136), fill=(11, 16, 24, 255))
    L.resize((64, 64), Image.LANCZOS).save(os.path.join(d, "lock.png"))
    # tests only: a neutral stand-in for a PC maker's firmware logo (no real brand)
    fx = Image.new("RGB", (300, 120), (0, 0, 0))
    df = ImageDraw.Draw(fx)
    df.rounded_rectangle((2, 2, 297, 117), 18, outline=(255, 255, 255), width=4)
    df.text((150, 60), "FIRMWARE LOGO", font=font("semibold", 26), fill=(255, 255, 255), anchor="mm")
    fx.save(out(ROOT, "tests/fixtures/firmware-logo.bmp"))
    print("start-up and shutdown pieces written")


def main():
    # --- icons and logos
    for s in (16, 22, 24, 32, 48, 64, 128, 256, 512):
        svg_png(LOGO, s).save(out(FILES, f"usr/share/icons/hicolor/{s}x{s}/apps/fendaros.png"))
    shutil.copy(LOGO, out(FILES, "usr/share/icons/hicolor/scalable/apps/fendaros.svg"))
    shutil.copy(LOGO, out(FILES, "usr/share/fendaros/logo.svg"))
    shutil.copy(MARK, out(FILES, "usr/share/fendaros/mark.svg"))
    svg_png(LOGO, 256).save(out(FILES, "usr/share/fendaros/logo-256.png"))
    svg_png(LOGO, 128).save(out(FILES, "usr/share/pixmaps/fendaros.png"))
    wordmark(96).save(out(FILES, "usr/share/fendaros/wordmark-white.png"))
    wordmark(96, on_dark=False).save(out(FILES, "usr/share/fendaros/wordmark-dark.png"))

    # --- wallpapers (Plasma wallpaper package with light and dark images)
    wp = os.path.join(FILES, "usr/share/wallpapers/FendarOS")
    dark4k = wallpaper(3840, 2160, dark=True)
    light4k = wallpaper(3840, 2160, dark=False)
    for (W, H) in ((3840, 2160), (2560, 1440), (1920, 1080)):
        dark4k.resize((W, H), Image.LANCZOS).save(out(wp, f"contents/images_dark/{W}x{H}.jpg"), quality=93)
        light4k.resize((W, H), Image.LANCZOS).save(out(wp, f"contents/images/{W}x{H}.jpg"), quality=93)
    dark4k.resize((400, 225), Image.LANCZOS).save(out(wp, "contents/screenshot.jpg"), quality=90)
    with open(out(wp, "metadata.json"), "w") as f:
        f.write('{\n    "KPlugin": {\n        "Authors": [{"Name": "FendarOS"}],\n'
                '        "Id": "FendarOS",\n        "License": "CC-BY-SA-4.0",\n'
                '        "Name": "FendarOS Violet"\n    }\n}\n')
    dark1080 = dark4k.resize((1920, 1080), Image.LANCZOS)
    boot = boot_background(1920, 1080)

    # --- login screen: the boot scene, slightly blurred so the login box stays readable
    login = boot.filter(ImageFilter.GaussianBlur(3))
    login.save(out(FILES, "usr/share/fendaros/login-background.jpg"), quality=92)
    boot.save(out(FILES, "usr/share/fendaros/boot-background.jpg"), quality=92)

    # --- GRUB: background with mark, name and a glass panel for the menu
    grub = dark1080.filter(ImageFilter.GaussianBlur(4)).convert("RGBA")
    grub = Image.alpha_composite(grub, Image.new("RGBA", grub.size, (4, 3, 10, 90)))
    panel, pad = glass_panel(760, 360, 28)
    grub.alpha_composite(panel, ((1920 - 760) // 2 - pad, 470 - pad))
    centre(grub, svg_png(MARK, 150), 225)
    centre(grub, wordmark(46), 382)
    grub.convert("RGB").save(out(FILES, "usr/share/fendaros/grub/background.png"), optimize=True)
    grub_extras()

    # --- Start-up and shutdown screens: boot_screens() (fendaros-boot-screens
    #     builds the Plymouth theme from them on the PC)

    # --- Plasma splash (after login) and global-theme previews
    lnf = os.path.join(FILES, "usr/share/plasma/look-and-feel/org.fendaros.desktop/contents")
    boot.save(out(lnf, "splash/images/background.jpg"), quality=92)
    svg_png(MARK, 384).save(out(lnf, "splash/images/logo.png"))
    wordmark(96).save(out(lnf, "splash/images/wordmark.png"))
    radial(560, (124, 77, 255), alpha=0.42, power=2.2).save(out(lnf, "splash/images/glow.png"))
    label("Starting FendarOS…", 34).save(out(lnf, "splash/images/status.png"))
    prev = dark1080.convert("RGBA")
    prev.alpha_composite(pill(1920, 40, (255, 255, 255, 22), radius=0), (0, 0))
    prev.alpha_composite(pill(700, 84, (40, 30, 80, 120), outline=(201, 184, 255, 90), radius=26), ((1920 - 700) // 2, 1080 - 110))
    for i in range(7):
        ic = svg_png(LOGO, 60) if i == 0 else pill(60, 60, (200, 185, 255, 40 + 12 * i), radius=16)
        prev.alpha_composite(ic, ((1920 - 700) // 2 + 26 + i * 94, 1080 - 98))
    prev.convert("RGB").save(out(lnf, "previews/fullscreenpreview.jpg"), quality=90)
    prev.convert("RGB").resize((480, 270), Image.LANCZOS).save(out(lnf, "previews/preview.png"))
    sp = boot.convert("RGBA")
    centre(sp, svg_png(MARK, 160), 300)
    centre(sp, wordmark(44), 480)
    sp.convert("RGB").resize((480, 270), Image.LANCZOS).save(out(lnf, "previews/splash.png"))

    # --- Installer (Calamares) branding
    svg_png(LOGO, 128).save(out(CALAMARES, "logo.png"))
    ban = wallpaper(1600, 560, dark=True, seed=11).convert("RGBA")
    ban.alpha_composite(svg_png(MARK, 230), (150, 150))
    ban.alpha_composite(wordmark(118), (420, 205))
    ban.alpha_composite(tagline(30), (426, 352))
    ban.convert("RGB").resize((800, 280), Image.LANCZOS).save(out(CALAMARES, "welcome.png"))

    # --- Live ISO boot menus: GRUB (UEFI) at 800x600, syslinux (BIOS) at 640x480.
    base = boot_background(1440, 1080, seed=5).convert("RGBA")
    for (W, H, name, logo_px, word_px, top) in ((800, 600, "splash-uefi.png", 96, 30, 46), (640, 480, "splash-bios.png", 72, 24, 34)):
        sp = base.resize((W, H), Image.LANCZOS)
        centre(sp, svg_png(MARK, logo_px), top)
        centre(sp, wordmark(word_px), top + logo_px + 8)
        sp.convert("RGB").save(out(ISOART, name), optimize=True)

    # --- Brand sheet for the README
    sheet = dark1080.convert("RGBA")
    centre(sheet, svg_png(MARK, 300), 210)
    centre(sheet, wordmark(120), 545)
    centre(sheet, tagline(30), 705)
    sheet.convert("RGB").resize((1280, 720), Image.LANCZOS).save(out(ROOT, "docs/screens/brand.png"), optimize=True)
    print("artwork written")


if __name__ == "__main__":
    if sys.argv[1:] == ["boot"]:     # only the start-up and shutdown screens
        boot_screens()
    elif sys.argv[1:] == ["wallpapers"]:     # only the extra wallpapers
        wallpapers_extra()
    else:
        main()
        boot_screens()
        wallpapers_extra()
