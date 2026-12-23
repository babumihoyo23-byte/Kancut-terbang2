"""Generates every sprite in assets/sprites. Run: python3 tools/make_art.py
Original pixel art, drawn at half resolution and shown at 2x in the game."""
import math
import random
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites"
DARK = (38, 30, 28, 255)
GLASS = (48, 78, 112, 255)
SHINE = (150, 190, 220, 255)
TEAMS = {
    # base, light, shade, camo patch
    "blue": ((190, 156, 104), (230, 204, 152), (132, 100, 66), (100, 72, 48)),
    "red": ((118, 124, 112), (164, 170, 152), (76, 82, 76), (112, 56, 48)),
}


def canvas(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def outline(im, color=DARK):
    src = im.load()
    out = im.copy()
    dst = out.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0 and any(
                0 <= x + dx < w and 0 <= y + dy < h and src[x + dx, y + dy][3] > 0
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                dst[x, y] = color
    return out


def camo(im, base, patch, seed, count=9):
    """Paints blotches, but only over pixels already using the base colour."""
    rnd = random.Random(seed)
    px = im.load()
    w, h = im.size
    for _ in range(count):
        cx, cy = rnd.randrange(w), rnd.randrange(h)
        rx, ry = rnd.randint(4, 9), rnd.randint(2, 5)
        tone = patch if rnd.random() < 0.65 else (238, 232, 214)
        for y in range(max(0, cy - ry), min(h, cy + ry)):
            for x in range(max(0, cx - rx), min(w, cx + rx)):
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1 and px[x, y] == (*base, 255):
                    px[x, y] = (*tone, 255)


def save(im, name):
    im.save(OUT / f"{name}.png")


def helicopter(team, seed):
    base, light, shade, patch = TEAMS[team]
    im, d = canvas(112, 42)
    d.polygon([(4, 7), (11, 7), (20, 17), (52, 15), (52, 23), (14, 23), (8, 18)], fill=base)  # tail
    d.polygon([(2, 3), (8, 3), (13, 14), (7, 15)], fill=shade)  # fin
    d.polygon([(46, 14), (58, 9), (76, 9), (90, 15), (105, 21), (108, 26), (100, 31), (60, 32), (46, 27)], fill=base)
    d.line([(58, 10), (76, 10), (89, 15)], fill=light)
    d.polygon([(48, 27), (60, 31), (99, 30), (96, 33), (62, 34)], fill=shade)
    camo(im, base, patch, seed, 14)
    d = ImageDraw.Draw(im)
    d.polygon([(79, 13), (89, 17), (100, 22), (80, 22)], fill=GLASS)  # cockpit
    d.line([(82, 15), (90, 19)], fill=SHINE)
    d.rectangle([63, 16, 74, 27], fill=DARK)  # open door and gunner
    d.rectangle([66, 19, 70, 26], fill=(92, 98, 70))
    d.rectangle([66, 16, 70, 19], fill=(206, 160, 120))
    d.rectangle([60, 5, 70, 9], fill=shade)  # engine hump and mast
    d.rectangle([64, 1, 66, 6], fill=DARK)
    d.rectangle([100, 27, 109, 29], fill=DARK)  # nose gun
    d.line([(64, 33), (61, 39)], fill=DARK, width=2)
    d.line([(90, 31), (93, 39)], fill=DARK, width=2)
    d.line([(52, 40), (101, 40), (105, 37)], fill=DARK, width=2)  # skid
    d.ellipse([2, 6, 12, 16], outline=(70, 66, 62, 255))  # tail rotor
    d.line([(7, 6), (7, 16)], fill=DARK)
    save(outline(im), f"helicopter_{team}")


def tank(team, name, length, turret, barrel, seed):
    base, light, shade, patch = TEAMS[team]
    w = length + barrel
    im, d = canvas(w, 36)
    d.rounded_rectangle([1, 24, length, 34], radius=5, fill=(58, 50, 44))  # tracks
    for x in range(6, length - 3, 9):
        d.ellipse([x - 3, 26, x + 3, 32], fill=(118, 104, 86))
        d.point((x, 29), fill=DARK)
    for x in range(3, length - 1, 3):
        d.point((x, 34), fill=(150, 134, 108))
    d.polygon([(3, 24), (8, 18), (length - 12, 18), (length - 1, 24)], fill=base)
    d.line([(9, 18), (length - 13, 18)], fill=light)
    left, right, top = length // 5, length // 5 + turret, 9
    d.polygon([(left, 18), (left + 4, top + 1), (left + 10, top), (right - 6, top), (right + 3, 18)], fill=base)
    d.line([(left + 5, top + 1), (right - 7, top + 1)], fill=light)
    d.rectangle([left + 8, top - 4, left + 17, top], fill=shade)  # hatch
    d.line([(left + 6, top - 4), (left + 2, 0)], fill=DARK)  # antenna
    d.rectangle([right - 1, 12, w - 3, 14], fill=shade)
    d.rectangle([w - 7, 11, w - 2, 15], fill=DARK)
    camo(im, base, patch, seed, 8)
    save(outline(im), f"{name}_{team}")


def jeep(team):
    base, light, shade, patch = TEAMS[team]
    im, d = canvas(66, 38)
    d.polygon([(3, 27), (4, 19), (38, 19), (42, 14), (46, 20), (61, 21), (63, 29), (3, 29)], fill=base)
    d.line([(4, 19), (37, 19)], fill=light)
    camo(im, base, patch, 4, 6)
    d = ImageDraw.Draw(im)
    d.line([(42, 14), (38, 7)], fill=DARK, width=2)  # windscreen
    for x in (28,):
        d.rectangle([x, 10, x + 6, 19], fill=(92, 98, 70))
        d.ellipse([x, 4, x + 6, 10], fill=(214, 168, 124))
        d.rectangle([x, 3, x + 6, 6], fill=shade)
    d.rectangle([12, 14, 18, 19], fill=shade)  # anti-aircraft mount
    d.line([(15, 14), (35, 0)], fill=DARK, width=2)
    d.line([(19, 16), (39, 3)], fill=DARK, width=2)
    for cx in (15, 50):
        d.ellipse([cx - 8, 22, cx + 8, 37], fill=(44, 38, 34))
        d.ellipse([cx - 3, 27, cx + 3, 32], fill=(150, 138, 118))
    save(outline(im), f"spaag_{team}")


def soldier(team, name, frame, bazooka):
    base, light, shade, patch = TEAMS[team]
    im, d = canvas(28, 28)
    legs = [((11, 17), (8, 26)), ((15, 17), (18, 26))] if frame == 0 else [((12, 17), (12, 26)), ((14, 17), (15, 26))]
    for a, b in legs:
        d.line([a, b], fill=shade, width=3)
        d.rectangle([b[0] - 1, 25, b[0] + 2, 26], fill=DARK)
    d.rectangle([7, 9, 10, 15], fill=patch)  # backpack
    d.polygon([(10, 8), (16, 8), (17, 18), (10, 18)], fill=base)
    d.ellipse([11, 2, 16, 8], fill=(214, 168, 124))
    d.pieslice([10, 0, 17, 8], 180, 360, fill=shade)
    if bazooka:
        d.line([(6, 9), (25, 7)], fill=(70, 82, 58), width=3)
        d.rectangle([24, 5, 26, 9], fill=DARK)
    else:
        d.line([(11, 13), (25, 11)], fill=DARK, width=2)
        d.line([(15, 13), (16, 17)], fill=DARK)
    d.line([(13, 10), (18, 12)], fill=light, width=2)  # arm
    save(outline(im), f"{name}_{team}_{frame}")


def fighter(team):
    base, light, shade, patch = TEAMS[team]
    im, d = canvas(84, 30)
    d.polygon([(2, 4), (12, 4), (24, 13), (62, 11), (78, 15), (82, 18), (62, 21), (10, 21), (6, 17)], fill=base)
    d.line([(25, 13), (61, 11), (76, 15)], fill=light)
    d.polygon([(34, 17), (50, 17), (30, 28), (22, 28)], fill=shade)
    d.polygon([(8, 19), (20, 19), (6, 25), (2, 25)], fill=shade)
    camo(im, base, patch, 8, 8)
    d = ImageDraw.Draw(im)
    d.polygon([(56, 12), (64, 8), (71, 14)], fill=GLASS)
    d.rectangle([2, 16, 6, 19], fill=(240, 150, 60))
    save(outline(im), f"fighter_{team}")


def adobe(name, w, h, tower):
    im, d = canvas(w, h)
    wall, light, shade = (206, 170, 116), (232, 204, 150), (160, 124, 82)
    top = 16 if tower else 4
    if tower:
        d.rectangle([w // 4, 3, w * 3 // 4, top + 2], fill=wall)
        d.rectangle([w // 4 - 3, 1, w * 3 // 4 + 3, 5], fill=light)
        d.rectangle([w // 2 - 9, 8, w // 2 - 2, 12], fill=DARK)
        d.rectangle([w // 2 + 4, 8, w // 2 + 11, 12], fill=DARK)
    d.rectangle([3, top + 4, w - 4, h - 1], fill=wall)
    d.rectangle([0, top, w - 1, top + 5], fill=light)
    d.rectangle([w - 14, top + 6, w - 4, h - 1], fill=shade)
    d.rectangle([w // 2 - 7, h - 18, w // 2 + 6, h - 1], fill=(62, 44, 32))
    for x in (9, w - 30):
        d.rectangle([x, top + 12, x + 9, top + 19], fill=(62, 44, 32))
        d.line([(x, top + 21), (x + 9, top + 21)], fill=light)
    rnd = random.Random(w)
    for _ in range(w):
        x, y = rnd.randrange(5, w - 16), rnd.randrange(top + 8, h - 2)
        if im.getpixel((x, y))[:3] == wall:
            d.line([(x, y), (x + 2, y)], fill=shade)
    for x in range(2, w - 2, 9):  # sandbags
        d.ellipse([x, h - 6, x + 9, h], fill=(170, 146, 104), outline=shade)
    save(outline(im), name)


def palm():
    im, d = canvas(56, 72)
    for i in range(9):
        y = 70 - i * 6
        x = 26 + int(4 * math.sin(i / 8 * math.pi / 2))
        d.rectangle([x - 2, y - 6, x + 2, y], fill=(128, 92, 60))
        d.line([(x - 2, y), (x + 2, y)], fill=(86, 60, 40))
    cx, cy = 30, 16
    for tx, ty in [(3, 26), (6, 8), (18, 1), (38, 0), (52, 9), (54, 27), (16, 30), (43, 31)]:
        mx, my = (cx + tx) / 2, min(cy, ty) - 3
        d.polygon([(cx, cy), (mx, my), (tx, ty), (mx, my + 6)], fill=(74, 112, 62))
        d.line([(cx, cy), (mx, my + 1), (tx, ty)], fill=(128, 160, 84))
    save(outline(im, (44, 62, 40, 255)), "palm")


def mountains():
    w, h = 640, 130
    im, d = canvas(w, h)
    rnd = random.Random(11)

    def ridge(center, width, height, colors):
        pts = [(center - width // 2, h)]
        steps = 14
        for i in range(1, steps):
            t = i / steps
            rise = min(1.0, math.sin(t * math.pi) * 1.35)
            pts.append((center - width // 2 + width * t, h - height * rise + rnd.randint(-6, 6)))
        pts.append((center + width // 2, h))
        d.polygon(pts, fill=colors[0])
        for px, py in pts[2:-2]:  # sunlit faces and gullies
            d.polygon([(px, py + 2), (px + rnd.randint(8, 18), h), (px + rnd.randint(1, 6), h)], fill=colors[1])
            d.line([(px, py + 2), (px - rnd.randint(4, 14), py + rnd.randint(20, 50))], fill=colors[2])

    ridge(90, 220, 62, ((214, 176, 164), (232, 198, 180), (188, 150, 148)))
    ridge(470, 260, 54, ((214, 176, 164), (232, 198, 180), (188, 150, 148)))
    ridge(300, 210, 108, ((160, 112, 108), (196, 146, 128), (122, 82, 90)))
    ridge(580, 150, 80, ((176, 128, 118), (206, 158, 138), (136, 94, 98)))
    px = im.load()
    for y in range(h):  # haze towards the desert floor
        fade = max(0.0, (y - (h - 40)) / 40)
        for x in range(w):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (int(r + (236 - r) * fade), int(g + (214 - g) * fade), int(b + (176 - b) * fade), 255)
    save(im, "mountains")


def cloud(name, w, h, seed):
    im, d = canvas(w, h)
    rnd = random.Random(seed)
    for tone, lift in (((196, 208, 236, 255), 3), ((232, 236, 250, 255), 0), ((255, 255, 255, 255), -3)):
        for _ in range(22):
            t = rnd.random()
            r = int((h * 0.28) * math.sin((0.1 + 0.8 * t) * math.pi)) + 2
            x = 8 + t * (w - 16)
            y = h * 0.68 + lift - rnd.random() * h * 0.2
            d.ellipse([x - r * 1.5, y - r * (0.8 if lift < 0 else 1), x + r * 1.5, y + r * 0.5], fill=tone)
    save(im, name)


def ground():
    w, h = 256, 110
    im, d = canvas(w, h)
    for y in range(h):
        t = y / h
        d.line([(0, y), (w, y)], fill=(int(240 - 26 * t), int(218 - 40 * t), int(174 - 56 * t), 255))
    rnd = random.Random(3)
    for _ in range(320):
        x, y = rnd.randrange(w), rnd.randrange(2, h)
        tone = rnd.choice([(250, 236, 200, 255), (206, 172, 122, 255), (222, 192, 140, 255)])
        d.line([(x, y), (x + rnd.randint(0, 5), y)], fill=tone)
    for _ in range(14):  # dry shrubs
        x, y = rnd.randrange(8, w - 8), rnd.randrange(4, 24)
        for k in range(-4, 5, 2):
            d.line([(x, y + 3), (x + k, y - 3 + abs(k) // 2)], fill=(150, 138, 92, 255))
    save(im, "ground")


def pad():
    im, d = canvas(100, 10)
    d.polygon([(6, 0), (93, 0), (99, 9), (0, 9)], fill=(128, 122, 112))
    for x in range(8, 92, 8):
        d.line([(x, 2), (x + 4, 7)], fill=(240, 204, 80), width=2)
    save(outline(im), "pad")


def parachute():
    im, d = canvas(44, 36)
    d.pieslice([2, 1, 41, 34], 180, 360, fill=(232, 224, 200))
    for x in (12, 22, 31):
        d.line([(22, 2), (x, 17)], fill=(170, 160, 136))
    for x in (3, 13, 30, 40):
        d.line([(x, 17), (22, 35)], fill=(70, 60, 52))
    save(outline(im), "parachute")


def icon_stars():
    im, d = canvas(11, 11)
    pts = []
    for i in range(10):
        r = 5.4 if i % 2 == 0 else 2.3
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((5 + r * math.cos(a), 5.4 + r * math.sin(a)))
    d.polygon(pts, fill=(255, 255, 255))
    save(im, "star")


OUT.mkdir(parents=True, exist_ok=True)
for team, seed in (("blue", 2), ("red", 5)):
    helicopter(team, seed)
    tank(team, "light_tank", 50, 26, 18, seed)
    tank(team, "medium_tank", 60, 32, 22, seed + 1)
    tank(team, "heavy_tank", 70, 42, 26, seed + 2)
    jeep(team)
    fighter(team)
    for frame in (0, 1):
        soldier(team, "m4_infantry", frame, False)
        soldier(team, "bazooka_infantry", frame, True)
adobe("bunker", 80, 50, False)
adobe("command_center", 110, 80, True)
palm()
mountains()
cloud("cloud_a", 120, 40, 1)
cloud("cloud_b", 170, 52, 9)
cloud("cloud_c", 80, 28, 4)
ground()
pad()
parachute()
icon_stars()
