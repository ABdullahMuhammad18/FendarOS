#!/usr/bin/env python3
"""FendarOS app icons for Settings and App Store (original designs, in the
style of the FendarOS "All apps" tile). Writes SVGs to
fendaros/files/usr/share/icons/hicolor/scalable/apps.   python3 art/app-icons.py"""
import math
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "fendaros", "files", "usr", "share", "icons", "hicolor", "scalable", "apps")

TILE = '''  <rect x="24" y="24" width="464" height="464" rx="108" fill="url(#tile)"/>
  <rect x="24" y="24" width="464" height="464" rx="108" fill="url(#shine)"/>
  <rect x="25" y="25" width="462" height="462" rx="107" fill="none" stroke="#ffffff" stroke-opacity="0.18" stroke-width="2"/>'''
SHINE = '<linearGradient id="shine" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff" stop-opacity="0.25"/><stop offset="0.55" stop-color="#ffffff" stop-opacity="0"/></linearGradient>'


def gear(cx, cy, r_out, r_in, teeth, tooth_frac=0.46):
    """A gear outline: flat-topped teeth with slanted sides."""
    pts = []
    step = 2 * math.pi / teeth
    half_top = step * tooth_frac / 2
    half_base = step * (tooth_frac + 0.16) / 2
    for i in range(teeth):
        a = i * step - math.pi / 2
        for ang, r in ((a - half_base, r_in), (a - half_top, r_out), (a + half_top, r_out), (a + half_base, r_in)):
            pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    return "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"


def settings():
    g = gear(256, 256, 172, 140, 12)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  <!-- FendarOS Settings: a brushed-metal gear on a graphite tile. -->
  <defs>
    <linearGradient id="tile" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8e93a0"/><stop offset="1" stop-color="#3b3f4a"/></linearGradient>
    {SHINE}
    <linearGradient id="metal" x1="0.2" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="0.45" stop-color="#d9dbe2"/><stop offset="0.7" stop-color="#a3a7b3"/><stop offset="1" stop-color="#e4e6ec"/></linearGradient>
    <linearGradient id="hub" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2b2e36"/><stop offset="1" stop-color="#4b4f5b"/></linearGradient>
    <filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="6" stdDeviation="8" flood-color="#000000" flood-opacity="0.35"/></filter>
  </defs>
{TILE}
  <g filter="url(#drop)">
    <path d="{g}" fill="url(#metal)"/>
    <circle cx="256" cy="256" r="104" fill="url(#hub)"/>
    <circle cx="256" cy="256" r="104" fill="none" stroke="#ffffff" stroke-opacity="0.25" stroke-width="3"/>
    <circle cx="256" cy="256" r="58" fill="url(#metal)"/>
    <circle cx="256" cy="256" r="26" fill="#2b2e36"/>
  </g>
</svg>
'''


def appstore():
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512">
  <!-- FendarOS App Store: a shopping bag with a download arrow on a blue-violet tile. -->
  <defs>
    <linearGradient id="tile" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#38bdf8"/><stop offset="0.55" stop-color="#6366f1"/><stop offset="1" stop-color="#8b5cf6"/></linearGradient>
    {SHINE}
    <linearGradient id="bag" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#e8e6ff"/></linearGradient>
    <filter id="drop" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="8" stdDeviation="10" flood-color="#1e1b4b" flood-opacity="0.4"/></filter>
  </defs>
{TILE}
  <g filter="url(#drop)">
    <path d="M 196 182 C 196 124 228 104 256 104 C 284 104 316 124 316 182" fill="none" stroke="#ffffff" stroke-width="22" stroke-linecap="round"/>
    <path d="M 142 182 L 370 182 C 382 182 390 190 391 202 L 402 374 C 404 396 390 410 368 410 L 144 410 C 122 410 108 396 110 374 L 121 202 C 122 190 130 182 142 182 Z" fill="url(#bag)"/>
    <path d="M 256 232 L 256 334" stroke="#6366f1" stroke-width="26" stroke-linecap="round"/>
    <path d="M 212 296 L 256 340 L 300 296" fill="none" stroke="#6366f1" stroke-width="26" stroke-linecap="round" stroke-linejoin="round"/>
  </g>
</svg>
'''


os.makedirs(OUT, exist_ok=True)
for name, svg in (("fendaros-settings", settings()), ("fendaros-appstore", appstore())):
    with open(os.path.join(OUT, name + ".svg"), "w") as f:
        f.write(svg)
    print("wrote", name + ".svg")
