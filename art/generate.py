#!/usr/bin/env python3
"""Render every FendarOS image from code, so the artwork can be rebuilt.

Needs: python3-pil, python3-numpy, librsvg2-bin (rsvg-convert) and the Inter font.
Usage: python3 art/generate.py            (writes into fendaros/files/...)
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

FONT_DIRS = ["/usr/share/fonts/opentype/inter", "/usr/share/fonts/truetype/inter",
             "/usr/share/fonts/inter", os.path.expanduser("~/.fonts")]


def font(weight, size):
    names = {"semibold": ["Inter-SemiBold.otf", "Inter-SemiBold.ttf"],
             "medium": ["Inter-Medium.otf", "Inter-Medium.ttf"],
             "regular": ["Inter-Regular.otf", "Inter-Regular.ttf"],
             "light": ["Inter-Light.otf", "Inter-Light.ttf"]}[weight]
    for d in FONT_DIRS:
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p):
                return ImageFont.truetype(p, size)
    sys.exit("Inter font not found (apt install fonts-inter)")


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


# ----------------------------------------------------------------- wallpaper
def wallpaper(w, h, dark=True, seed=7):
    """Night (or day) glass: soft aurora ribbons behind two large glass lenses."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u, v = x / w, y / h
    if dark:
        top, bot = hexrgb("#050714"), hexrgb("#0B1236")
        ribbons = [("#2F7BFF", 0.62, 0.55), ("#22D8E6", 0.42, 0.40), ("#6A4DFF", 0.30, 0.78)]
        ribbon_gain = 0.95
    else:
        top, bot = hexrgb("#F4F7FF"), hexrgb("#DCE6FF")
        ribbons = [("#4F8BFF", 0.62, 0.60), ("#3CD6E6", 0.42, 0.50), ("#8F7BFF", 0.30, 0.65)]
        ribbon_gain = 0.75
    img = top[None, None, :] * (1 - v[..., None]) + bot[None, None, :] * v[..., None]

    # Flowing ribbons: a gaussian band around a slow sine wave.
    for i, (col, yc, strength) in enumerate(ribbons):
        c = hexrgb(col)
        phase = rng.uniform(0, 2 * math.pi)
        centre = yc + 0.10 * np.sin(2 * math.pi * (u * 0.9 + phase / 6)) + 0.05 * np.sin(2 * math.pi * (u * 2.1 + phase))
        width = 0.07 + 0.05 * (0.5 + 0.5 * np.sin(2 * math.pi * (u * 1.3 + i)))
        band = np.exp(-((v - centre) ** 2) / (2 * width ** 2))
        fade = 0.35 + 0.65 * np.exp(-((u - (0.35 + 0.2 * i)) ** 2) / 0.18)
        a = (band * fade * strength * ribbon_gain)[..., None]
        if dark:
            img = img + c[None, None, :] * a * 0.85          # light adds on a dark sky
        else:
            img = img * (1 - a * 0.55) + c[None, None, :] * a * 0.55

    # Two big glass lenses: faint body, bright rim on the lit side.
    for cx, cy, r, tint in ((0.70, 0.38, 0.30, "#9FD4FF"), (0.24, 0.74, 0.20, "#B7A8FF")):
        cxp, cyp, rp = cx * w, cy * h, r * h
        d = np.sqrt((x - cxp) ** 2 + (y - cyp) ** 2) / rp
        body = np.clip(1 - d, 0, 1) ** 0.6 * (d < 1)
        rim = np.exp(-((d - 1) ** 2) / 0.0009)
        ang = np.arctan2(y - cyp, x - cxp)
        lit = 0.5 + 0.5 * np.cos(ang + 2.3)            # light comes from the upper left
        t = hexrgb(tint)
        k = 0.05 if dark else 0.10
        img = img + (t[None, None, :] - img) * (body * k)[..., None]
        if dark:
            img = img + t[None, None, :] * (rim * lit * 0.30)[..., None]
        else:
            img = img + (np.array([1.0, 1.0, 1.0], np.float32)[None, None, :] - img) * (rim * lit * 0.55)[..., None]

    # Vignette and fine grain (grain stops 8-bit banding in the gradients).
    vig = 1 - 0.35 * (((u - 0.5) ** 2 + (v - 0.55) ** 2) * 1.6) if dark else 1 - 0.06 * ((u - 0.5) ** 2 + (v - 0.5) ** 2)
    img = img * vig[..., None]
    img = img + rng.normal(0, 1.2 / 255, img.shape).astype(np.float32)
    return Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB")


# ----------------------------------------------------------------- helpers
def wordmark(size, color=(255, 255, 255, 255), tracking=0.02):
    f = font("semibold", size)
    text = "FendarOS"
    # Draw letter by letter for gentle tracking.
    widths = [f.getbbox(ch)[2] - f.getbbox(ch)[0] for ch in text]
    adv = [f.getlength(ch) for ch in text]
    total = int(sum(adv) + tracking * size * (len(text) - 1)) + size // 2
    im = Image.new("RGBA", (total, int(size * 1.35)), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    xpos = size // 4
    for ch, a in zip(text, adv):
        d.text((xpos, 0), ch, font=f, fill=color)
        xpos += a + tracking * size
    return im.crop(im.getbbox())


def radial(size, color, alpha=1.0, power=2.0):
    y, x = np.mgrid[0:size, 0:size].astype(np.float32)
    c = (size - 1) / 2
    d = np.sqrt((x - c) ** 2 + (y - c) ** 2) / c
    a = np.clip(1 - d, 0, 1) ** power * alpha
    rgb = np.array(color, dtype=np.float32)
    arr = np.zeros((size, size, 4), np.float32)
    arr[..., :3] = rgb
    arr[..., 3] = a * 255
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def pill(w, h, fill, outline=None, outline_w=2, radius=None):
    s = 4  # supersample for smooth edges
    im = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = (radius if radius is not None else h / 2) * s
    d.rounded_rectangle((0, 0, w * s - 1, h * s - 1), r, fill=fill, outline=outline, width=outline_w * s)
    return im.resize((w, h), Image.LANCZOS)


def glass_panel(w, h, radius, dark=True):
    """Frosted panel: translucent body, bright top rim, soft shadow baked around it."""
    pad = 40
    im = Image.new("RGBA", (w + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    sh = pill(w, h, (0, 0, 0, 110 if dark else 50), radius=radius)
    im.alpha_composite(sh, (pad, pad + 10))
    im = im.filter(ImageFilter.GaussianBlur(18))
    # cut the shadow out from under the glass so the body stays clear, not grey
    hole = Image.new("L", im.size, 255)
    hole.paste(Image.eval(pill(w, h, (255, 255, 255, 255), radius=radius).split()[3], lambda a: 255 - a), (pad, pad))
    im.putalpha(Image.fromarray(np.minimum(np.array(im.split()[3]), np.array(hole)).astype(np.uint8)))
    body = pill(w, h, (190, 210, 255, 34) if dark else (255, 255, 255, 150),
                outline=(255, 255, 255, 70) if dark else (255, 255, 255, 220), outline_w=2, radius=radius)
    im.alpha_composite(body, (pad, pad))
    # top sheen
    sheen = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    g = np.zeros((h, w, 4), np.uint8)
    g[..., :3] = 255
    g[..., 3] = (np.clip(1 - np.linspace(0, 1, h) * 2.4, 0, 1) * (36 if dark else 60)).astype(np.uint8)[:, None]
    sheen = Image.fromarray(g, "RGBA")
    mask = pill(w, h, (255, 255, 255, 255), radius=radius).split()[3]
    sheen.putalpha(Image.fromarray(np.minimum(np.array(sheen.split()[3]), np.array(mask)).astype(np.uint8)))
    im.alpha_composite(sheen, (pad, pad))
    return im, pad


def grub_extras():
    """Menu highlight (9-slice pill) and bitmap fonts for the GRUB theme."""
    gdir = os.path.join(FILES, "usr/share/fendaros/grub")
    r, size = 12, 48
    hl = pill(size, size, (150, 185, 255, 58), outline=(200, 220, 255, 120), outline_w=1, radius=r)
    boxes = {"nw": (0, 0, r, r), "n": (r, 0, size - r, r), "ne": (size - r, 0, size, r),
             "w": (0, r, r, size - r), "c": (r, r, size - r, size - r), "e": (size - r, r, size, size - r),
             "sw": (0, size - r, r, size), "s": (r, size - r, size - r, size), "se": (size - r, size - r, size, size)}
    for k, b in boxes.items():
        hl.crop(b).save(out(gdir, f"select_{k}.png"))
    if not shutil.which("grub-mkfont"):
        print("grub-mkfont missing: keeping the committed GRUB fonts")
        return
    for weight, sizes in (("Regular", (16, 18, 20)), ("Medium", (20,))):
        src = None
        for d in FONT_DIRS:
            for ext in ("otf", "ttf"):
                cand = os.path.join(d, f"Inter-{weight}.{ext}")
                if os.path.exists(cand):
                    src = cand
        if not src:
            sys.exit(f"Inter-{weight} not found")
        for sz in sizes:
            # -n gives each weight its own family, so GRUB can tell them apart:
            # "Inter Regular <size>" and "Inter Medium Regular <size>".
            subprocess.run(["grub-mkfont", "-s", str(sz), "-n", f"Inter {weight}" if weight != "Regular" else "Inter",
                            "-o", out(gdir, f"inter-{weight.lower()}-{sz}.pf2"), src], check=True, stderr=subprocess.DEVNULL)


def main():
    logo_svg = os.path.join(ART, "logo.svg")

    # --- icons
    for s in (16, 22, 24, 32, 48, 64, 128, 256, 512):
        svg_png(logo_svg, s).save(out(FILES, f"usr/share/icons/hicolor/{s}x{s}/apps/fendaros.png"))
    with open(logo_svg) as f, open(out(FILES, "usr/share/icons/hicolor/scalable/apps/fendaros.svg"), "w") as g:
        g.write(f.read())
    with open(logo_svg) as f, open(out(FILES, "usr/share/fendaros/logo.svg"), "w") as g:
        g.write(f.read())
    svg_png(logo_svg, 256).save(out(FILES, "usr/share/fendaros/logo-256.png"))
    svg_png(logo_svg, 128).save(out(FILES, "usr/share/pixmaps/fendaros.png"))
    wordmark(96).save(out(FILES, "usr/share/fendaros/wordmark-white.png"))
    wordmark(96, color=(16, 20, 40, 255)).save(out(FILES, "usr/share/fendaros/wordmark-dark.png"))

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
                '        "Name": "FendarOS Glass"\n    }\n}\n')
    dark1080 = dark4k.resize((1920, 1080), Image.LANCZOS)

    # --- login screen background: the wallpaper, softly blurred and dimmed
    sddm = dark1080.filter(ImageFilter.GaussianBlur(28))
    sddm = Image.blend(sddm, Image.new("RGB", sddm.size, (5, 7, 20)), 0.25)
    sddm.save(out(FILES, "usr/share/fendaros/login-background.jpg"), quality=92)

    # --- GRUB: background with a glass panel where the menu sits
    grub = dark1080.filter(ImageFilter.GaussianBlur(6)).convert("RGBA")
    grub = Image.alpha_composite(grub, Image.new("RGBA", grub.size, (4, 6, 18, 90)))
    panel, pad = glass_panel(760, 360, 28)
    grub.alpha_composite(panel, ((1920 - 760) // 2 - pad, 470 - pad))
    lg = svg_png(logo_svg, 120)
    grub.alpha_composite(lg, ((1920 - 120) // 2, 250))
    wm = wordmark(44)
    grub.alpha_composite(wm, ((1920 - wm.width) // 2, 390))
    grub.convert("RGB").save(out(FILES, "usr/share/fendaros/grub/background.png"), optimize=True)
    grub_extras()

    # --- Plymouth boot splash pieces
    ply = os.path.join(FILES, "usr/share/plymouth/themes/fendaros")
    svg_png(logo_svg, 168).save(out(ply, "logo.png"))
    radial(520, (60, 130, 255), alpha=0.55, power=2.4).save(out(ply, "glow.png"))
    wordmark(40).save(out(ply, "wordmark.png"))
    pill(220, 6, (255, 255, 255, 38)).save(out(ply, "track.png"))
    # moving light: a short bright pill with soft ends
    sh = np.zeros((6, 80, 4), np.uint8)
    sh[..., :3] = (180, 225, 255)
    xs = np.linspace(-1, 1, 80)
    sh[..., 3] = (np.clip(1 - np.abs(xs) ** 2, 0, 1) * 255).astype(np.uint8)[None, :]
    shine = Image.fromarray(sh, "RGBA")
    shine.putalpha(Image.fromarray(np.minimum(np.array(shine.split()[3]), np.array(pill(80, 6, (255, 255, 255, 255)).split()[3]))))
    shine.save(out(ply, "shine.png"))
    box, bpad = glass_panel(360, 64, 32)
    box.save(out(ply, "entry.png"))
    b = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
    ImageDraw.Draw(b).ellipse((1, 1, 12, 12), fill=(255, 255, 255, 235))
    b.save(out(ply, "bullet.png"))
    # lock glyph
    L = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(L)
    d.rounded_rectangle((18, 42, 78, 88), 10, fill=(255, 255, 255, 235))
    d.arc((28, 10, 68, 58), 180, 360, fill=(255, 255, 255, 235), width=8)
    d.line((28, 34, 28, 44), fill=(255, 255, 255, 235), width=8)
    d.line((67, 34, 67, 44), fill=(255, 255, 255, 235), width=8)
    d.ellipse((42, 56, 54, 68), fill=(30, 60, 160, 255))
    L.resize((32, 32), Image.LANCZOS).save(out(ply, "lock.png"))

    # --- Plasma splash (after login) and global-theme previews
    lnf = os.path.join(FILES, "usr/share/plasma/look-and-feel/org.fendaros.desktop/contents")
    svg_png(logo_svg, 384).save(out(lnf, "splash/images/logo.png"))
    wordmark(96).save(out(lnf, "splash/images/wordmark.png"))
    radial(520, (60, 130, 255), alpha=0.55, power=2.4).save(out(lnf, "splash/images/glow.png"))
    prev = dark1080.convert("RGBA")
    d = ImageDraw.Draw(prev)
    top = pill(1920, 44, (255, 255, 255, 30), radius=0)
    prev.alpha_composite(top, (0, 0))
    dock = pill(720, 84, (255, 255, 255, 40), outline=(255, 255, 255, 80), radius=26)
    prev.alpha_composite(dock, ((1920 - 720) // 2, 1080 - 110))
    for i in range(7):
        ic = svg_png(logo_svg, 60) if i == 0 else pill(60, 60, (255, 255, 255, 60 + 15 * i), radius=16)
        prev.alpha_composite(ic, ((1920 - 720) // 2 + 30 + i * 96, 1080 - 98))
    prev.convert("RGB").save(out(lnf, "previews/fullscreenpreview.jpg"), quality=90)
    prev.convert("RGB").resize((480, 270), Image.LANCZOS).save(out(lnf, "previews/preview.png"))
    prev.convert("RGB").resize((480, 270), Image.LANCZOS).save(out(lnf, "previews/splash.png"))

    # --- Installer (Calamares) branding
    svg_png(logo_svg, 128).save(out(CALAMARES, "logo.png"))
    ban = wallpaper(1600, 560, dark=True, seed=11).convert("RGBA")
    lg = svg_png(logo_svg, 200)
    ban.alpha_composite(lg, (170, 180))
    wm = wordmark(110)
    ban.alpha_composite(wm, (420, 215))
    sub = Image.new("RGBA", ban.size, (0, 0, 0, 0))
    ImageDraw.Draw(sub).text((424, 360), "Glass-smooth desktop on a Debian 13 base", font=font("regular", 40), fill=(205, 220, 255, 230))
    ban.alpha_composite(sub)
    ban.convert("RGB").resize((800, 280), Image.LANCZOS).save(out(CALAMARES, "welcome.png"))

    # --- Live ISO boot menus: GRUB (UEFI) runs at 800x600, syslinux (BIOS) at 640x480.
    #     Logo and name sit in the upper part; the menus are drawn below them.
    base = dark4k.crop((480, 0, 3360, 2160)).filter(ImageFilter.GaussianBlur(10)).convert("RGBA")
    base = Image.alpha_composite(base, Image.new("RGBA", base.size, (4, 6, 18, 110)))
    for (W, H, name, logo_px, word_px, top) in ((800, 600, "splash-uefi.png", 84, 30, 54), (640, 480, "splash-bios.png", 64, 24, 40)):
        sp = base.resize((W, H), Image.LANCZOS)
        sp.alpha_composite(svg_png(logo_svg, logo_px), ((W - logo_px) // 2, top))
        wm = wordmark(word_px)
        sp.alpha_composite(wm, ((W - wm.width) // 2, top + logo_px + 14))
        sp.convert("RGB").save(out(ISOART, name), optimize=True)
    print("artwork written")


if __name__ == "__main__":
    main()
