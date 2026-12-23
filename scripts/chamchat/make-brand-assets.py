#!/usr/bin/env python3
"""Draw ChamChat's logo, icons, badges and chat wallpapers into the app's resources.

Everything here is original ChamChat artwork. It replaces SimpleX's artwork, which its
licence does not let forks use, under the same file names, so the code stays unchanged.

Needs rsvg-convert (librsvg2-bin), png2icns (icnsutils), Pillow, and the Inter font
from moko-resources/fonts installed for the current user.
"""
import math, random, subprocess
from pathlib import Path
from PIL import Image

MP = Path(__file__).resolve().parents[2] / "apps/multiplatform"
IMG = MP / "common/src/commonMain/moko-resources/images"
ARES = MP / "android/src/main/res"
CARES = MP / "common/src/androidMain/res"
DIST = MP / "desktop/src/jvmMain/resources/distribute"
GREEN, DEEP, INK, WHITE, RED = "#0B7A55", "#075C40", "#111A15", "#FFFFFF", "#E53935"

def svg(w, h, body): return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>'

def png(path, s, w, h):
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "-o", str(path)], input=s.encode(), check=True)

def bubble(cx, cy, size, stroke, width=2.0, fill="none"):
    """The speech bubble of the mockup: 16 x 15 units around (12, 12.5)."""
    k = size / 16
    return (f'<g transform="translate({cx - 12 * k} {cy - 12.5 * k}) scale({k})">'
            f'<path d="M4 5h16v11H8l-4 4z" fill="{fill}" stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round"/></g>')

def app_icon(bg, shape):
    s = {"square": f'<rect width="100" height="100" rx="22" fill="{bg}"/>',
         "round": f'<circle cx="50" cy="50" r="50" fill="{bg}"/>', "none": ""}[shape]
    # an adaptive icon's foreground is masked to its middle two thirds
    return svg(100, 100, s + bubble(50, 50, 32 if shape == "none" else 50, WHITE))

def logo(ink):
    return svg(768, 190, f'<rect x="4" y="25" width="140" height="140" rx="31" fill="{GREEN}"/>' + bubble(74, 95, 70, WHITE)
               + f'<text x="170" y="136" font-family="Inter" font-weight="700" font-size="116" letter-spacing="-3" fill="{ink}">ChamChat</text>')

def mark(dot=False, light=False):
    b = f'<rect x="8" y="8" width="104" height="104" rx="24" fill="{"#1FA374" if light else GREEN}"/>' + bubble(60, 60, 54, WHITE)
    return svg(120, 120, b + (f'<circle cx="96" cy="96" r="20" fill="{RED}"/>' if dot else ""))

def server(color):
    rows = "".join(f'<rect x="18" y="{y}" width="64" height="26" rx="6" fill="none" stroke="{color}" stroke-width="6"/>'
                   f'<circle cx="32" cy="{y + 13}" r="4" fill="{color}"/>' for y in (20, 54))
    return svg(100, 100, rows)

def operator(name, ink):
    return svg(1080, 336, f'<g transform="translate(20 68) scale(2)">{server(GREEN)}</g>'
               f'<text x="250" y="212" font-family="Inter" font-weight="600" font-size="118" fill="{ink}">{name}</text>')

def star(cx, cy, r, inner=0.4, n=5, rot=-90):
    p = [(cx + (r if i % 2 == 0 else r * inner) * math.cos(math.radians(rot + i * 180 / n)),
          cy + (r if i % 2 == 0 else r * inner) * math.sin(math.radians(rot + i * 180 / n))) for i in range(2 * n)]
    return "M" + "L".join(f"{x:.2f} {y:.2f}" for x, y in p) + "z"

def badge(color):
    return svg(24, 24, f'<circle cx="12" cy="12" r="11" fill="{color}"/><path d="{star(12, 12.4, 7)}" fill="{WHITE}"/>')

# ---- wallpapers: line patterns that repeat without a seam
def tile(shapes, w=500, h=500, sw=3):
    body = "".join(f'<g transform="translate({dx} {dy})">{shapes}</g>' for dx in (-w, 0, w) for dy in (-h, 0, h))
    return svg(w, h, f'<g fill="none" stroke="#000" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{body}</g>')

def path(d, x=0, y=0, rot=0, s=1): return f'<path transform="translate({x} {y}) rotate({rot}) scale({s})" d="{d}"/>'

def khatam():  # the eight-pointed star of Damascene tiles
    out = []
    for i in range(4):
        for j in range(4):
            x, y = 62.5 + i * 125, 62.5 + j * 125
            out += [path(star(0, 0, 50, 0.765, 8, -90), x, y), path(star(0, 0, 24, 0.765, 8, -90), x, y),
                    path("M0-12L12 0L0 12L-12 0z", x + 62.5, y + 62.5)]
            out += [path("M50 0H75", x, y), path("M0 50V75", x, y)]
    return tile("".join(out))

def grid(draw, n, jitter=0, seed=1):
    r, c, out = random.Random(seed), 500 / n, []
    for i in range(n):
        for j in range(n):
            out.append(draw(r, (i + .5) * c + r.uniform(-jitter, jitter), (j + .5) * c + r.uniform(-jitter, jitter)))
    return tile("".join(out))

def flower(r, x, y):
    n, s, rot = r.choice((5, 6, 8)), r.uniform(.7, 1.15), r.uniform(0, 90)
    return "".join(path("M0-9C-13-22-9-34 0-36C9-34 13-22 0-9z", x, y, rot + k * 360 / n, s) for k in range(n)) + f'<circle cx="{x}" cy="{y}" r="{8 * s}"/>'

def heart(r, x, y): return path("M0 14C-26-4-18-24-6-20Q-1-18 0-11Q1-18 6-20C18-24 26-4 0 14z", x, y, r.uniform(-25, 25), r.uniform(.6, 1.35))

def paw(r, x, y):
    e = "".join(f'<ellipse cx="{a}" cy="{b}" rx="5" ry="7"/>' for a, b in ((-15, -6), (-6, -16), (6, -16), (15, -6)))
    return f'<g transform="translate({x} {y}) rotate({r.uniform(-40, 40)}) scale({r.uniform(.8, 1.2)})"><path d="M0-3C10-3 17 10 11 16C6 20 3 16 0 16C-3 16-6 20-11 16C-17 10-10-3 0-3z"/>{e}</g>'

def toy(r, x, y):
    d = r.choice((star(0, 0, 22), "M-16-16H16V16H-16z", "M0-19L20 15H-20z", "M-20 0A20 20 0 1 0 20 0A20 20 0 1 0-20 0z", "M-22 8Q-11-14 0 8T22 8"))
    return path(d, x, y, r.uniform(0, 90), r.uniform(.7, 1.15))

def trip(r, x, y):
    d = r.choice(("M-22 14L-6-14L4 2L10-6L22 14z", "M0 20C-16 0-14-18 0-18S16 0 0 20zM-5-5A5 5 0 1 0 5-5A5 5 0 1 0-5-5z",
                  "M-22 4L22-14L8 18L0 6zM0 6L22-14", "M-20 8H20Q14 20 0 20T-20 8zM0 8V-20L16 2H0"))
    return path(d, x, y, r.uniform(-12, 12), r.uniform(.8, 1.2))

def main():
    for name, ink in (("logo", INK), ("logo_light", WHITE)):
        png(IMG / f"{name}@4x.png", logo(ink), 768, 190)
        png(ARES / f"drawable/{name}.png", logo(ink), 768, 190)
    for name, s in (("ic_simplex", mark()), ("ic_simplex_tray_light", mark(light=True)),
                    ("ic_simplex_tray_dot", mark(dot=True)), ("ic_simplex_tray_dot_light", mark(True, True)),
                    ("badge_supporter", badge("#3C7DC4")), ("badge_legend", badge("#C98A1B")), ("badge_investor", badge("#6B5BB5"))):
        (IMG / f"{name}.svg").write_text(s + "\n")
    png(IMG / "ic_simplex_dark@4x.png", app_icon(DEEP, "square"), 180, 180)
    png(IMG / "ic_simplex_light@4x.png", app_icon(GREEN, "square"), 300, 300)
    png(IMG / "icon_foreground_common@4x.png", app_icon(GREEN, "round"), 432, 432)
    png(CARES / "drawable/icon_foreground_android_common.png", app_icon(GREEN, "round"), 432, 432)
    png(IMG / "ic_heart@4x.png", svg(100, 100, f'<g fill="{RED}">{path("M0 14C-26-4-18-24-6-20Q-1-18 0-11Q1-18 6-20C18-24 26-4 0 14z", 50, 54, 0, 2.5)}</g>'), 200, 200)
    png(IMG / "operator_simplex@4x.png", operator("SimpleX Chat", INK), 1080, 336)
    png(IMG / "operator_simplex_light@4x.png", operator("SimpleX Chat", WHITE), 1080, 336)
    png(IMG / "flux_logo@4x.png", operator("Flux", INK), 1080, 336)
    png(IMG / "flux_logo_light@4x.png", operator("Flux", WHITE), 1080, 336)
    png(IMG / "flux_logo_symbol@4x.png", server(GREEN), 336, 336)
    lock = f'<rect x="30" y="46" width="40" height="30" rx="6" fill="{WHITE}"/><path d="M38 46V38a12 12 0 0 1 24 0v8" fill="none" stroke="{WHITE}" stroke-width="6"/>'
    shield = svg(80, 100, f'<path d="M40 2L78 16V50C78 74 60 90 40 98C20 90 2 74 2 50V16z" fill="{GREEN}"/>' + bubble(40, 46, 34, WHITE))
    for scale, k in (("1x", 1), ("1.5x", 1.5), ("2x", 2), ("3x", 3), ("4x", 4)):
        q = round(70 * k)
        png(IMG / f"decentralized@{scale}.png", server(GREEN), q, q)
        png(IMG / f"decentralized_light@{scale}.png", server("#1FA374"), q, q)
        png(IMG / f"privacy@{scale}.png", svg(100, 100, f'<circle cx="50" cy="50" r="50" fill="{GREEN}"/>' + lock), q, q)
        png(IMG / f"shield@{scale}.png", shield, round(64 * k), round(80 * k))
    for k in (1, 2, 3):  # covers text marked as secret
        n = 8 * k
        r, im = random.Random(k), Image.new("RGBA", (n, n))
        im.putdata([r.choice(((11, 122, 85, 255), (7, 92, 64, 255), (91, 102, 95, 255), (47, 160, 120, 255))) for _ in range(n * n)])
        im.save(IMG / f"vertical_logo@{k}x.png")
    for name, s in (("school", khatam()), ("cats", grid(paw, 7, 10)), ("flowers", grid(flower, 5, 8, 2)),
                    ("hearts", grid(heart, 8, 8, 3)), ("kids", grid(toy, 7, 9, 4)), ("travel", grid(trip, 7, 8, 5))):
        png(IMG / f"wallpaper_{name}@4x.png", s, 500, 500)

    for d, k in (("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)):
        m = ARES / f"mipmap-{d}"
        for suffix, bg in (("", GREEN), ("_dark_blue", DEEP)):
            png(m / f"icon{suffix}.png", app_icon(bg, "square"), round(48 * k), round(48 * k))
            png(m / f"icon{suffix}_round.png", app_icon(bg, "round"), round(48 * k), round(48 * k))
            png(m / f"icon{suffix}_foreground.png", app_icon(bg, "none"), round(108 * k), round(108 * k))
        n = round(24 * k)
        png(ARES / f"drawable-{d}/ntf_icon.png", svg(24, 24, bubble(12, 12.3, 17, WHITE, 2.2)), n, n)
        png(ARES / f"drawable-{d}/ntf_service_icon.png", svg(24, 24, bubble(12, 12.3, 17, WHITE, 2.2) + f'<path d="M8.5 10.7h7" stroke="{WHITE}" stroke-width="2" stroke-linecap="round"/>'), n, n)
    png(ARES / "drawable-hdpi/icon.png", app_icon(GREEN, "square"), 784, 784)
    for f, c in (("icon_background", GREEN), ("icon_dark_blue_background", DEEP)):
        (ARES / f"values/{f}.xml").write_text(f'<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="{f}">{c}</color>\n</resources>\n')

    png(DIST / "chamchat.png", app_icon(GREEN, "square"), 512, 512)
    Image.open(DIST / "chamchat.png").save(DIST / "chamchat.ico", sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
    subprocess.run(["png2icns", str(DIST / "chamchat.icns"), str(DIST / "chamchat.png")], check=True, stdout=subprocess.DEVNULL)

main()
