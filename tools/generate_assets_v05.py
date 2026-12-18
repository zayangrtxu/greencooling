#!/usr/bin/env python3
"""Procedural crisp PNG asset generator for GreenCooling v0.5."""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
UI_DIR = os.path.join(ROOT, "assets", "ui")
ICON_DIR = os.path.join(ROOT, "assets", "icons")
os.makedirs(UI_DIR, exist_ok=True)
os.makedirs(ICON_DIR, exist_ok=True)


def save_png(img: Image.Image, path: str) -> None:
    img.save(path, "PNG", optimize=True)


def make_territory_septentrionaux() -> None:
    w, h = 480, 240
    img = Image.new("RGBA", (w, h), (18, 52, 68, 255))
    d = ImageDraw.Draw(img)
    # Sky gradient
    for y in range(int(h * 0.58)):
        t = y / (h * 0.58)
        r = int(78 + t * 75)
        g = int(142 + t * 62)
        b = int(196 + t * 38)
        d.line([(0, y), (w, y)], fill=(r, g, b, 255))
    # Soft clouds
    for cx, cy, rx in [(95, 42, 34), (125, 46, 26), (340, 34, 40), (375, 40, 28)]:
        d.ellipse((cx - rx, cy - 14, cx + rx, cy + 14), fill=(242, 248, 252, 210))
    # Distant mountains / hills
    pts_far = [(0, h)]
    for x in range(0, w + 16, 16):
        y = int(h * 0.54 - 22 * math.sin(x * 0.014) - 10 * math.cos(x * 0.032))
        pts_far.append((x, y))
    pts_far.append((w, h))
    d.polygon(pts_far, fill=(72, 118, 102, 255))
    # Mid green permaculture hills
    pts_mid = [(0, h)]
    for x in range(0, w + 12, 12):
        y = int(h * 0.64 - 16 * math.sin(x * 0.018 + 1.2))
        pts_mid.append((x, y))
    pts_mid.append((w, h))
    d.polygon(pts_mid, fill=(64, 146, 84, 255))
    # River winding through valley
    river = [(185, h), (220, 195), (255, 168), (288, 145), (315, 145), (290, 175), (255, 204), (225, h)]
    d.polygon(river, fill=(66, 158, 208, 255))
    # Foreground meadow
    pts_fg = [(0, h)]
    for x in range(0, w + 12, 12):
        y = int(h * 0.78 + 10 * math.sin(x * 0.02 + 0.5))
        pts_fg.append((x, y))
    pts_fg.append((w, h))
    d.polygon(pts_fg, fill=(88, 168, 92, 255))
    # Wind turbines
    for tx, ty, sc in [(385, 128, 1.0), (425, 134, 0.8)]:
        d.line([(tx, ty), (tx, ty - int(46 * sc))], fill=(240, 245, 248, 255), width=3)
        for ang in (0, 120, 240):
            rad = math.radians(ang - 25)
            bx = tx + int(math.cos(rad) * 20 * sc)
            by = ty - int(46 * sc) + int(math.sin(rad) * 20 * sc)
            d.line([(tx, ty - int(46 * sc)), (bx, by)], fill=(245, 250, 252, 255), width=2)
    # Modular timber village houses & cultural hall
    for hx, hy, hw, hh in [(56, 150, 42, 28), (112, 156, 36, 24), (156, 164, 34, 22)]:
        d.rectangle((hx, hy, hx + hw, hy + hh), fill=(228, 214, 186, 255), outline=(120, 88, 60, 255), width=2)
        d.polygon([(hx - 5, hy), (hx + hw // 2, hy - 16), (hx + hw + 5, hy)], fill=(182, 92, 62, 255))
        d.rectangle((hx + hw // 2 - 4, hy + hh - 12, hx + hw // 2 + 4, hy + hh), fill=(96, 68, 44, 255))
    # Trees (permaculture orchards)
    for tx, ty in [(34, 178), (94, 188), (144, 194), (324, 186), (360, 196), (410, 188), (446, 198)]:
        d.rectangle((tx - 2, ty, tx + 2, ty + 14), fill=(98, 68, 42, 255))
        d.ellipse((tx - 12, ty - 14, tx + 12, ty + 6), fill=(42, 118, 56, 255))
    # Border frame
    d.rectangle((0, 0, w - 1, h - 1), outline=(156, 214, 192, 255), width=4)
    save_png(img, os.path.join(UI_DIR, "territory_septentrionaux.png"))


def make_territory_tropicaux() -> None:
    w, h = 480, 240
    img = Image.new("RGBA", (w, h), (220, 154, 72, 255))
    d = ImageDraw.Draw(img)
    # Warm Saharan sky gradient
    for y in range(int(h * 0.56)):
        t = y / (h * 0.56)
        r = int(242 - t * 14)
        g = int(172 + t * 28)
        b = int(84 + t * 32)
        d.line([(0, y), (w, y)], fill=(r, g, b, 255))
    # Bright sun with glow
    d.ellipse((325, 16, 405, 96), fill=(255, 238, 172, 170))
    d.ellipse((340, 31, 390, 81), fill=(255, 246, 206, 255))
    # Far golden dunes
    pts1 = [(0, h)]
    for x in range(0, w + 12, 12):
        y = int(h * 0.56 + 14 * math.sin(x * 0.015 + 0.4))
        pts1.append((x, y))
    pts1.append((w, h))
    d.polygon(pts1, fill=(218, 158, 76, 255))
    # Mid dunes with greening corridor
    pts2 = [(0, h)]
    for x in range(0, w + 12, 12):
        y = int(h * 0.67 + 16 * math.sin(x * 0.018 + 2.0))
        pts2.append((x, y))
    pts2.append((w, h))
    d.polygon(pts2, fill=(198, 146, 68, 255))
    # Oasis water & green belt
    d.ellipse((150, 156, 315, 214), fill=(52, 152, 186, 255))
    pts3 = [(0, h)]
    for x in range(0, w + 12, 12):
        y = int(h * 0.78 + 10 * math.sin(x * 0.02 + 3.2))
        pts3.append((x, y))
    pts3.append((w, h))
    d.polygon(pts3, fill=(84, 156, 78, 255))
    # Solar glass-brick domes
    for gx, gy, gr in [(68, 168, 20), (108, 174, 15), (376, 176, 18)]:
        d.pieslice((gx - gr, gy - gr, gx + gr, gy + gr), 180, 360, fill=(192, 232, 238, 255), outline=(92, 146, 158, 255), width=2)
        d.line([(gx - gr, gy), (gx + gr, gy)], fill=(120, 164, 170, 255), width=2)
    # Date palms around oasis
    for px, py in [(142, 178), (168, 184), (310, 182), (338, 188), (426, 186)]:
        d.line([(px, py + 16), (px + 3, py - 14)], fill=(124, 82, 42, 255), width=4)
        for ang in (-140, -100, -50, -15, 20):
            rad = math.radians(ang)
            d.line([(px + 3, py - 14), (px + 3 + int(math.cos(rad) * 18), py - 14 + int(math.sin(rad) * 14))], fill=(46, 136, 58, 255), width=3)
    # Border frame
    d.rectangle((0, 0, w - 1, h - 1), outline=(245, 202, 112, 255), width=4)
    save_png(img, os.path.join(UI_DIR, "territory_tropicaux.png"))


def make_solar_radiance() -> None:
    w, h = 256, 128
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, cy = w / 2.0, h / 2.0
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / (w * 0.5)
            dy = (y - cy) / (h * 0.5)
            dist = math.sqrt(dx * dx + dy * dy)
            ang = math.atan2(dy, dx)
            rays = 0.85 + 0.15 * math.sin(ang * 12.0)
            glow = max(0.0, 1.0 - dist / rays)
            glow = glow ** 1.4
            if glow > 0.01:
                r = 255
                g = int(186 + 66 * glow)
                b = int(52 + 160 * (glow ** 2))
                a = int(min(255, glow * 235))
                px[x, y] = (r, g, b, a)
    img = img.filter(ImageFilter.GaussianBlur(radius=1.5))
    save_png(img, os.path.join(UI_DIR, "solar_radiance.png"))


def make_icon_base(bg_hex: str, border_hex: str = "#f4efe1", size: int = 64):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    bg = tuple(int(bg_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    bd = tuple(int(border_hex.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
    d.rounded_rectangle((3, 3, size - 4, size - 4), radius=14, fill=bg, outline=bd, width=3)
    return img, d


def make_category_icons() -> None:
    # 1. eau
    img, d = make_icon_base("#1f6ea8", "#9ad8ff")
    d.polygon([(32, 12), (47, 34), (32, 52), (17, 34)], fill=(120, 212, 255, 255))
    d.ellipse((19, 28, 45, 52), fill=(120, 212, 255, 255))
    d.arc((24, 34, 38, 46), 190, 260, fill=(235, 250, 255, 255), width=3)
    save_png(img, os.path.join(ICON_DIR, "cat_eau.png"))

    # 2. rd
    img, d = make_icon_base("#5c46a8", "#cbb8ff")
    d.rectangle((26, 12, 38, 24), fill=(235, 240, 255, 255))
    d.polygon([(26, 24), (38, 24), (48, 50), (16, 50)], fill=(154, 232, 255, 255), outline=(245, 245, 255, 255), width=2)
    d.ellipse((24, 36, 30, 42), fill=(255, 236, 132, 255))
    d.ellipse((34, 32, 40, 38), fill=(132, 255, 198, 255))
    save_png(img, os.path.join(ICON_DIR, "cat_rd.png"))

    # 3. agriculture
    img, d = make_icon_base("#2f7d44", "#a8e6a3")
    d.line([(32, 52), (32, 18)], fill=(238, 224, 152, 255), width=4)
    for y in (22, 30, 38):
        d.ellipse((18, y - 4, 32, y + 6), fill=(156, 232, 128, 255))
        d.ellipse((32, y - 4, 46, y + 6), fill=(182, 242, 146, 255))
    save_png(img, os.path.join(ICON_DIR, "cat_agriculture.png"))

    # 4. education
    img, d = make_icon_base("#2b6e78", "#9ce8f0")
    d.polygon([(32, 16), (52, 26), (32, 36), (12, 26)], fill=(246, 228, 168, 255))
    d.rectangle((20, 34, 44, 46), fill=(216, 198, 142, 255))
    d.line([(50, 26), (50, 46)], fill=(255, 196, 84, 255), width=3)
    save_png(img, os.path.join(ICON_DIR, "cat_education.png"))

    # 5. loisirs
    img, d = make_icon_base("#c47a2c", "#ffe099")
    d.polygon([(10, 50), (30, 26), (54, 50)], fill=(244, 206, 122, 255))
    d.circle((44, 19), 7, fill=(255, 242, 178, 255))
    d.line([(16, 44), (42, 28)], fill=(255, 255, 255, 255), width=3)
    save_png(img, os.path.join(ICON_DIR, "cat_loisirs.png"))

    # 6. militaire
    img, d = make_icon_base("#7c3333", "#ffadad")
    d.polygon([(32, 12), (48, 20), (46, 38), (32, 52), (18, 38), (16, 20)], fill=(214, 188, 146, 255), outline=(255, 245, 230, 255), width=2)
    d.polygon([(32, 20), (36, 30), (44, 30), (38, 35), (40, 44), (32, 39), (24, 44), (26, 35), (20, 30), (28, 30)], fill=(138, 42, 42, 255))
    save_png(img, os.path.join(ICON_DIR, "cat_militaire.png"))

    # 7. diplomatique
    img, d = make_icon_base("#3b5c99", "#b8d2ff")
    d.ellipse((14, 14, 50, 50), outline=(232, 242, 255, 255), width=3)
    d.line([(14, 32), (50, 32)], fill=(232, 242, 255, 255), width=2)
    d.ellipse((24, 14, 40, 50), outline=(232, 242, 255, 255), width=2)
    save_png(img, os.path.join(ICON_DIR, "cat_diplomatique.png"))

    # 8. financier
    img, d = make_icon_base("#8c6b1f", "#ffe388")
    d.ellipse((15, 15, 49, 49), fill=(246, 202, 74, 255), outline=(255, 244, 198, 255), width=3)
    d.ellipse((23, 23, 41, 41), outline=(146, 102, 20, 255), width=3)
    save_png(img, os.path.join(ICON_DIR, "cat_financier.png"))

    # 9. industriel
    img, d = make_icon_base("#525e66", "#c8d6df")
    d.rectangle((14, 32, 50, 50), fill=(214, 224, 230, 255))
    d.polygon([(14, 32), (26, 22), (26, 32), (38, 22), (38, 32), (50, 22), (50, 32)], fill=(176, 190, 198, 255))
    d.rectangle((40, 12, 48, 24), fill=(234, 154, 72, 255))
    save_png(img, os.path.join(ICON_DIR, "cat_industriel.png"))

    # 10. commercial
    img, d = make_icon_base("#267569", "#98f0e2")
    d.rectangle((16, 26, 48, 48), fill=(244, 224, 178, 255), outline=(120, 88, 52, 255), width=2)
    d.polygon([(12, 26), (52, 26), (48, 16), (16, 16)], fill=(230, 106, 86, 255))
    d.rectangle((26, 34, 38, 48), fill=(76, 148, 134, 255))
    save_png(img, os.path.join(ICON_DIR, "cat_commercial.png"))


def make_rg_icons() -> None:
    specs = [
        ("rg_t_eau", "#2980b9", "drop"),
        ("rg_t_agri", "#2e9b4e", "leaf"),
        ("rg_t_compost", "#7a5c38", "cycle"),
        ("rg_t_habitat", "#d49b3b", "dome"),
        ("rg_t_edu", "#2f7c8a", "cap"),
        ("rg_t_loisirs", "#d97a29", "dune"),
        ("rg_t_militaire", "#943535", "shield"),
        ("rg_t_diplo", "#3e5fa3", "globe"),
        ("rg_t_finance", "#a88220", "coin"),
        ("rg_t_industrie", "#5b6973", "gear"),
        ("rg_s_eau", "#2471a3", "wave"),
        ("rg_s_permaculture", "#388e3c", "tree"),
        ("rg_s_phosphore", "#6d597a", "cycle"),
        ("rg_s_infra", "#457b9d", "wheel"),
        ("rg_s_culture", "#b55d86", "star"),
        ("rg_s_edu", "#2a7886", "book"),
        ("rg_s_social", "#4a8c6f", "hands"),
        ("rg_s_militaire", "#8a3232", "wing"),
        ("rg_s_finance", "#9a7b24", "coin"),
        ("rg_s_industrie", "#4f5d6b", "factory"),
    ]
    for rg_id, col, motif in specs:
        img, d = make_icon_base(col, "#f4efe1")
        fg = (248, 244, 232, 255)
        acc = (255, 224, 130, 255)
        if motif == "drop":
            d.polygon([(32, 14), (46, 36), (32, 50), (18, 36)], fill=fg)
            d.ellipse((20, 30, 44, 50), fill=fg)
        elif motif == "leaf":
            d.ellipse((18, 16, 46, 46), fill=fg)
            d.line([(20, 48), (44, 18)], fill=(46, 120, 62, 255), width=3)
        elif motif == "cycle":
            d.arc((16, 16, 48, 48), 20, 160, fill=fg, width=5)
            d.arc((16, 16, 48, 48), 200, 340, fill=acc, width=5)
        elif motif == "dome":
            d.pieslice((14, 20, 50, 54), 180, 360, fill=fg)
            d.rectangle((14, 38, 50, 48), fill=acc)
        elif motif == "cap":
            d.polygon([(32, 18), (50, 28), (32, 38), (14, 28)], fill=fg)
            d.rectangle((22, 36, 42, 46), fill=acc)
        elif motif == "dune":
            d.polygon([(12, 48), (30, 22), (52, 48)], fill=acc)
            d.line([(16, 42), (44, 26)], fill=fg, width=3)
        elif motif == "shield":
            d.polygon([(32, 14), (48, 22), (45, 40), (32, 50), (19, 40), (16, 22)], fill=fg)
        elif motif == "globe":
            d.ellipse((16, 16, 48, 48), outline=fg, width=3)
            d.line([(16, 32), (48, 32)], fill=fg, width=2)
            d.line([(32, 16), (32, 48)], fill=fg, width=2)
        elif motif == "coin":
            d.ellipse((16, 16, 48, 48), fill=acc, outline=fg, width=3)
        elif motif == "gear":
            d.ellipse((18, 18, 46, 46), outline=fg, width=6)
            d.ellipse((27, 27, 37, 37), fill=acc)
        elif motif == "wave":
            for y in (24, 34, 44):
                d.arc((14, y - 6, 32, y + 6), 180, 360, fill=fg, width=3)
                d.arc((32, y - 6, 50, y + 6), 0, 180, fill=fg, width=3)
        elif motif == "tree":
            d.rectangle((29, 34, 35, 50), fill=acc)
            d.ellipse((18, 14, 46, 38), fill=fg)
        elif motif == "wheel":
            d.ellipse((16, 16, 48, 48), outline=fg, width=4)
            d.line([(16, 32), (48, 32)], fill=acc, width=2)
            d.line([(32, 16), (32, 48)], fill=acc, width=2)
        elif motif == "star":
            pts = []
            for i in range(10):
                ang = math.radians(i * 36 - 90)
                rad = 18 if i % 2 == 0 else 8
                pts.append((32 + rad * math.cos(ang), 32 + rad * math.sin(ang)))
            d.polygon(pts, fill=acc)
        elif motif == "book":
            d.rectangle((16, 18, 31, 46), fill=fg)
            d.rectangle((33, 18, 48, 46), fill=acc)
        elif motif == "hands":
            d.ellipse((16, 20, 34, 44), fill=fg)
            d.ellipse((30, 20, 48, 44), fill=acc)
        elif motif == "wing":
            d.polygon([(14, 36), (50, 18), (44, 34), (50, 44)], fill=fg)
        elif motif == "factory":
            d.rectangle((16, 30, 48, 48), fill=fg)
            d.polygon([(16, 30), (28, 20), (28, 30), (40, 20), (40, 30)], fill=acc)
        save_png(img, os.path.join(ICON_DIR, f"{rg_id}.png"))


def make_misc_icons() -> None:
    # Sun (48x48)
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(8):
        ang = math.radians(i * 45)
        d.line([(24 + 13 * math.cos(ang), 24 + 13 * math.sin(ang)),
                (24 + 21 * math.cos(ang), 24 + 21 * math.sin(ang))], fill=(255, 214, 78, 255), width=3)
    d.ellipse((13, 13, 35, 35), fill=(255, 224, 96, 255), outline=(255, 246, 196, 255), width=2)
    save_png(img, os.path.join(ICON_DIR, "sun.png"))

    # Moon (48x48)
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((10, 10, 38, 38), fill=(236, 232, 188, 255))
    d.ellipse((19, 8, 43, 32), fill=(0, 0, 0, 0))
    save_png(img, os.path.join(ICON_DIR, "moon.png"))

    # Cute monkey helper (64x64)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Ears
    d.ellipse((6, 22, 22, 38), fill=(142, 92, 52, 255))
    d.ellipse((42, 22, 58, 38), fill=(142, 92, 52, 255))
    d.ellipse((10, 26, 18, 34), fill=(236, 196, 152, 255))
    d.ellipse((46, 26, 54, 34), fill=(236, 196, 152, 255))
    # Head
    d.ellipse((12, 10, 52, 52), fill=(142, 92, 52, 255), outline=(255, 220, 110, 255), width=2)
    # Face mask
    d.ellipse((18, 18, 34, 34), fill=(238, 202, 158, 255))
    d.ellipse((30, 18, 46, 34), fill=(238, 202, 158, 255))
    d.ellipse((18, 28, 46, 50), fill=(238, 202, 158, 255))
    # Eyes & smile
    d.ellipse((23, 23, 29, 29), fill=(36, 24, 16, 255))
    d.ellipse((35, 23, 41, 29), fill=(36, 24, 16, 255))
    d.ellipse((24, 24, 26, 26), fill=(255, 255, 255, 255))
    d.ellipse((36, 24, 38, 26), fill=(255, 255, 255, 255))
    d.arc((24, 34, 40, 46), 15, 165, fill=(92, 48, 24, 255), width=3)
    save_png(img, os.path.join(ICON_DIR, "monkey_tip.png"))

    # Oil well (48x48)
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(14, 44), (24, 10), (34, 44)], outline=(42, 46, 52, 255), fill=(72, 78, 84, 255))
    d.line([(16, 32), (32, 32)], fill=(230, 180, 62, 255), width=2)
    d.line([(19, 22), (29, 22)], fill=(230, 180, 62, 255), width=2)
    d.ellipse((19, 4, 29, 12), fill=(28, 28, 32, 255))
    save_png(img, os.path.join(ICON_DIR, "oil_well.png"))

    # Small hostile tank (48x48)
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((6, 28, 42, 40), radius=6, fill=(76, 86, 62, 255), outline=(220, 74, 68, 255), width=2)
    d.rounded_rectangle((14, 18, 34, 30), radius=4, fill=(96, 108, 78, 255), outline=(220, 74, 68, 255), width=2)
    d.line([(32, 23), (45, 20)], fill=(52, 58, 46, 255), width=4)
    save_png(img, os.path.join(ICON_DIR, "tank.png"))

    # Military truck (48x48)
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((6, 18, 30, 34), radius=3, fill=(92, 118, 72, 255), outline=(240, 235, 210, 255), width=2)
    d.rounded_rectangle((30, 22, 42, 34), radius=3, fill=(116, 144, 92, 255), outline=(240, 235, 210, 255), width=2)
    d.ellipse((10, 31, 18, 39), fill=(32, 34, 36, 255))
    d.ellipse((32, 31, 40, 39), fill=(32, 34, 36, 255))
    save_png(img, os.path.join(ICON_DIR, "truck.png"))

    # Fighter plane (48x48)
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(44, 24), (24, 18), (12, 6), (18, 20), (6, 22), (6, 26), (18, 28), (12, 42), (24, 30)],
              fill=(218, 228, 238, 255), outline=(64, 92, 128, 255))
    save_png(img, os.path.join(ICON_DIR, "plane.png"))

    # Citizen sprites (32x32) - respectful, cute, distinct palette for the two imaginary peoples
    for fname, tunic, head_acc in [
        ("citizen_tropicaux.png", (236, 178, 76, 255), (248, 242, 224, 255)),
        ("citizen_septentrionaux.png", (74, 152, 206, 255), (218, 126, 86, 255)),
    ]:
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.ellipse((11, 5, 21, 15), fill=(238, 204, 172, 255))
        d.arc((11, 4, 21, 12), 180, 360, fill=head_acc, width=3)
        d.rounded_rectangle((10, 15, 22, 25), radius=4, fill=tunic, outline=(36, 44, 48, 255), width=1)
        d.line([(13, 25), (12, 30)], fill=(54, 58, 64, 255), width=2)
        d.line([(19, 25), (20, 30)], fill=(54, 58, 64, 255), width=2)
        save_png(img, os.path.join(ICON_DIR, fname))


if __name__ == "__main__":
    make_territory_septentrionaux()
    make_territory_tropicaux()
    make_solar_radiance()
    make_category_icons()
    make_rg_icons()
    make_misc_icons()
    print("Generated all v0.5 procedural assets.")
