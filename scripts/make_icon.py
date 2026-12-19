"""Server-Icon zeichnen: Messing-Zahnrad (Create) mit Kolonie-Haus (MineColonies).

    python scripts/make_icon.py

Schreibt assets/server-icon.png (64x64, fuer die Minecraft-Serverliste),
assets/logo-512.png (512x512, z. B. als Discord-Servericon) und
assets/profilbild.png (512x512 mit Versionsnummer aus pack/pack.json, Bild des
CurseForge-Profils). Nach jeder Versionsaenderung neu ausfuehren, build_pack.py
prueft das. Braucht Pillow.
"""
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont, PngImagePlugin

S = 1024  # Zeichengroesse, wird am Ende herunterskaliert
C = S / 2
ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets"
VERSION_KEY = "createa-version"  # PNG-Textfeld, liest build_pack.py ohne Pillow


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def vertical_gradient(size, top, bottom):
    img = Image.new("RGBA", size)
    d = ImageDraw.Draw(img)
    for y in range(size[1]):
        d.line([(0, y), (size[0], y)], fill=lerp(top, bottom, y / (size[1] - 1)))
    return img


def radial_glow(color, radius, alpha):
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([C - radius, C - radius, C + radius, C + radius], fill=color + (alpha,))
    return glow.filter(ImageFilter.GaussianBlur(radius / 2.5))


def gear_polygon(cx, cy, r_out, r_root, teeth, tooth_frac=0.5, tip_frac=0.32):
    pts = []
    step = 2 * math.pi / teeth
    for i in range(teeth):
        a = i * step - math.pi / 2
        base_half = step * tooth_frac / 2
        tip_half = step * tip_frac / 2
        for ang, r in ((a - base_half, r_root), (a - tip_half, r_out), (a + tip_half, r_out), (a + base_half, r_root)):
            pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
        # Bogen am Fuss bis zum naechsten Zahn
        for k in range(1, 4):
            ang = a + base_half + (step - 2 * base_half) * k / 4
            pts.append((cx + r_root * math.cos(ang), cy + r_root * math.sin(ang)))
    return pts


def masked(fill_img, mask):
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(fill_img, (0, 0), mask)
    return out


def font(size):
    for name in ("arialbd.ttf", "DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default(size)


def stempeln(logo, version):
    """Versions-Banner unten ueber dem Logo, gross genug fuer die kleine Profilkachel."""
    img = logo.copy()
    text = f"v{version}"
    d = ImageDraw.Draw(img)
    f = font(230)
    while d.textlength(text, font=f) > S - 220:
        f = font(f.size - 10)
    x0, y0, x1, y1 = d.textbbox((0, 0), text, font=f)
    w, h = x1 - x0, y1 - y0
    bx0, bx1 = (S - w) / 2 - 50, (S + w) / 2 + 50
    by1 = S - 40
    by0 = by1 - h - 70
    d.rounded_rectangle([bx0, by0 + 12, bx1, by1 + 12], radius=60, fill=(0, 0, 0, 150))
    d.rounded_rectangle([bx0, by0, bx1, by1], radius=60, fill=(150, 30, 24, 255), outline=(255, 214, 120, 255), width=14)
    d.text(((S - w) / 2 - x0, by0 + 35 - y0), text, font=f, fill=(255, 245, 225, 255))
    return img


def zeichnen():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # Hintergrund: abgerundetes Quadrat, Nachtblau mit warmem Leuchten
    bg_mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(bg_mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=190, fill=255)
    bg = vertical_gradient((S, S), (28, 48, 72), (8, 14, 24))
    bg.alpha_composite(radial_glow((255, 170, 60), 380, 90))
    img.alpha_composite(masked(bg, bg_mask))

    # Rahmen innen
    ImageDraw.Draw(img).rounded_rectangle([14, 14, S - 15, S - 15], radius=178, outline=(214, 160, 70, 140), width=10)

    # Zahnrad-Maske
    r_out, r_root, r_hole = 430, 350, 262
    gear_mask = Image.new("L", (S, S), 0)
    gd = ImageDraw.Draw(gear_mask)
    gd.polygon(gear_polygon(C, C, r_out, r_root, 12), fill=255)
    gd.ellipse([C - r_hole, C - r_hole, C + r_hole, C + r_hole], fill=0)

    # Schatten
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 170), (0, 0), gear_mask)
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    img.alpha_composite(shadow, (0, 16))

    # Messing mit Verlauf + Kanten-Licht
    brass = vertical_gradient((S, S), (255, 214, 120), (156, 96, 26))
    img.alpha_composite(masked(brass, gear_mask))
    edge = gear_mask.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.MaxFilter(9))
    edge_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    edge_layer.paste((92, 52, 12, 255), (0, 0), edge)
    img.alpha_composite(edge_layer)

    d = ImageDraw.Draw(img)
    # Nieten auf dem Ring
    r_rivet = (r_hole + r_root) / 2 + 4
    for i in range(6):
        a = i * math.pi / 3 + math.pi / 6
        x, y = C + r_rivet * math.cos(a), C + r_rivet * math.sin(a)
        d.ellipse([x - 20, y - 20, x + 20, y + 20], fill=(120, 72, 18, 255))
        d.ellipse([x - 13, y - 16, x + 9, y + 6], fill=(255, 226, 150, 255))

    # Fenster im Zahnrad: Abendhimmel
    win_mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(win_mask).ellipse([C - r_hole + 6, C - r_hole + 6, C + r_hole - 6, C + r_hole - 6], fill=255)
    sky = vertical_gradient((S, S), (34, 62, 112), (240, 140, 70))
    scene = sky.copy()
    sd = ImageDraw.Draw(scene)
    # Sterne
    for sx, sy, sr in ((410, 330, 7), (600, 310, 6), (660, 380, 5), (360, 400, 5), (520, 290, 4)):
        sd.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(255, 245, 210, 255))
    # Huegel / Wiese
    sd.ellipse([C - 420, 640, C + 420, 1000], fill=(58, 120, 52, 255))
    sd.ellipse([C - 330, 660, C + 120, 900], fill=(76, 148, 62, 255))
    # Haus: Wand, Dach, Kamin, Tuer, Fenster
    hx0, hx1, hy0, hy1 = 412, 612, 520, 690
    sd.rectangle([hx0, hy0, hx1, hy1], fill=(214, 186, 140, 255))
    sd.rectangle([hx0, hy0, hx1, hy0 + 14], fill=(150, 110, 70, 255))
    sd.rectangle([560, 395, 592, 470], fill=(110, 70, 50, 255))  # Kamin
    sd.polygon([(hx0 - 36, hy0 + 6), (C, 400), (hx1 + 36, hy0 + 6)], fill=(170, 52, 40, 255))
    sd.polygon([(hx0 - 36, hy0 + 6), (C, 400), (C, 418), (hx0 - 6, hy0 + 6)], fill=(205, 74, 56, 255))
    sd.rectangle([492, 600, 532, 690], fill=(96, 58, 30, 255))  # Tuer
    for wx in (432, 552):
        sd.rectangle([wx, 556, wx + 40, 596], fill=(255, 214, 110, 255))
        sd.line([(wx + 20, 556), (wx + 20, 596)], fill=(150, 110, 70, 255), width=5)
        sd.line([(wx, 576), (wx + 40, 576)], fill=(150, 110, 70, 255), width=5)
    # Rauch
    for i, (rx, ry, rr) in enumerate(((582, 370, 16), (600, 336, 20), (624, 300, 24))):
        sd.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=(230, 230, 236, 200 - i * 40))
    img.alpha_composite(masked(scene, win_mask))

    # Innenkante des Rings
    d.ellipse([C - r_hole, C - r_hole, C + r_hole, C + r_hole], outline=(92, 52, 12, 255), width=12)
    return img


def main():
    img = zeichnen()
    OUT.mkdir(exist_ok=True)
    img.resize((512, 512), Image.LANCZOS).save(OUT / "logo-512.png", optimize=True)
    small = img.resize((256, 256), Image.LANCZOS).resize((64, 64), Image.LANCZOS)
    small.save(OUT / "server-icon.png", optimize=True)
    version = json.loads((ROOT / "pack" / "pack.json").read_text(encoding="utf-8"))["version"]
    info = PngImagePlugin.PngInfo()
    info.add_text(VERSION_KEY, version)
    stempeln(img, version).resize((512, 512), Image.LANCZOS).save(OUT / "profilbild.png", optimize=True, pnginfo=info)
    print(f"assets/server-icon.png (64x64), assets/logo-512.png (512x512), assets/profilbild.png (v{version})")


if __name__ == "__main__":
    main()
