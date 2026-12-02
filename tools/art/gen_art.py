#!/usr/bin/env python3
"""Procedural art generator for Ruinbound (all original artwork).

Everything is drawn with Pillow primitives at 4x resolution and downsampled
(supersampling) to 128 px tiles, giving a clean "illustrated pixel-era" look.
Run:  python3 tools/art/gen_art.py   -> writes game/assets/sprites/**
"""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "sprites")
FONTS = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "fonts")
T = 128          # output tile size
SS = 4           # supersampling factor
S = T * SS       # working size

THEMES = {
    "jungle": dict(
        stone=["#d6c595", "#b9a674", "#8f7c52", "#5d5036", "#3a3222"],
        moss=["#86a845", "#5e7f2f", "#3f5a20"],
        floor=["#2c4a2b", "#355a33", "#264026", "#4b7a3f"],
        bush=["#22501f", "#3c7d31", "#5fa346", "#93cf5d"],
        accent="#e2b04a",
        boulder=["#a59e8d", "#867f70", "#5f594e", "#c9c2b0"],
    ),
    "frost": dict(
        stone=["#c9dcec", "#9fb9d0", "#7591ac", "#4a627b", "#2b3b4e"],
        moss=["#f2fbff", "#d3ecfb", "#a8cde6"],
        floor=["#1f3550", "#27425f", "#1a2d44", "#3b6488"],
        bush=["#7fb3d9", "#a9d3f0", "#d4ecfb", "#ffffff"],
        accent="#8fe3ff",
        boulder=["#a7b3c0", "#808d9b", "#59636f", "#d0d9e2"],
    ),
}


def rgb(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    a, b = rgb(c1) if isinstance(c1, str) else c1, rgb(c2) if isinstance(c2, str) else c2
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(4))


def canvas(w=S, h=S):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def finish(img, size=T):
    return img.resize((size, size) if isinstance(size, int) else size, Image.LANCZOS)


def save(img, *path):
    p = os.path.join(OUT, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


def noise_layer(size, scale, seed, alpha=60, col=(0, 0, 0)):
    rnd = random.Random(seed)
    small = Image.new("L", (max(2, size // scale), max(2, size // scale)))
    small.putdata([rnd.randint(0, 255) for _ in range(small.size[0] * small.size[1])])
    big = small.resize((size, size), Image.BICUBIC)
    layer = Image.new("RGBA", (size, size), col + (0,))
    layer.putalpha(big.point(lambda v: int(v / 255 * alpha)))
    return layer


def soft_shadow(img, offset=(0, 18), blur=18, alpha=110):
    a = img.split()[3].point(lambda v: min(255, int(v * alpha / 255)))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sh.putalpha(a)
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    out = canvas(*img.size)
    out.alpha_composite(sh, offset)
    out.alpha_composite(img)
    return out

# ----------------------------------------------------------------- terrain

def floor_tile(th, seed):
    P = THEMES[th]
    rnd = random.Random(seed)
    img = Image.new("RGBA", (S, S), rgb(P["floor"][0]))
    d = ImageDraw.Draw(img)
    # flagstones
    rows = [(0, 260), (260, 512)]
    for (y0, y1) in rows:
        x = -rnd.randint(0, 200)
        while x < S:
            w = rnd.randint(180, 300)
            c = mix(P["floor"][1], P["floor"][2], rnd.random() * 0.6)
            d.rounded_rectangle([x + 8, y0 + 8, x + w - 8, y1 - 8], radius=26, fill=c)
            d.rounded_rectangle([x + 8, y0 + 8, x + w - 8, y0 + 22], radius=10, fill=mix(c, "#ffffff", 0.08))
            x += w
    img.alpha_composite(noise_layer(S, 16, seed, 50))
    # vines / frost veins
    vc = rgb(P["floor"][3], 150)
    for _ in range(3):
        x, y = rnd.randint(0, S), rnd.randint(0, S)
        ang = rnd.random() * math.tau
        pts = []
        for i in range(24):
            ang += rnd.uniform(-0.5, 0.5)
            x += math.cos(ang) * 22
            y += math.sin(ang) * 22
            pts.append((x, y))
        d.line(pts, fill=vc, width=7, joint="curve")
        for (lx, ly) in pts[::4]:
            r = 13
            d.ellipse([lx - r, ly - r * 0.6, lx + r, ly + r * 0.6], fill=vc)
    return finish(img)


def wall_tile(th, seed, front):
    """front=True: the tile below is open, so show the carved front face."""
    P = THEMES[th]
    st = P["stone"]
    rnd = random.Random(seed)
    img = Image.new("RGBA", (S, S), rgb(st[2]))
    d = ImageDraw.Draw(img)
    top_h = S if not front else int(S * 0.42)
    # top surface: big blocks
    y = 0
    while y < top_h:
        bh = rnd.choice([120, 136, 128])
        x = -rnd.randint(0, 120)
        while x < S:
            bw = rnd.randint(150, 260)
            c = mix(st[0], st[1], rnd.random() * 0.7)
            d.rounded_rectangle([x + 6, y + 6, x + bw - 6, min(top_h, y + bh) - 6], radius=18, fill=c)
            d.line([(x + 14, y + 12), (x + bw - 14, y + 12)], fill=mix(c, "#ffffff", 0.25), width=6)
            x += bw
        y += bh
    if front:
        # front face: darker courses with carved relief band
        fy = top_h
        d.rectangle([0, fy, S, S], fill=rgb(st[3]))
        d.rectangle([0, fy, S, fy + 14], fill=rgb(st[4]))
        y = fy + 14
        k = 0
        while y < S:
            bh = 92
            x = -60 * (k % 2)
            while x < S:
                bw = 150
                c = mix(st[2], st[3], rnd.random() * 0.5)
                d.rectangle([x + 5, y + 5, x + bw - 5, y + bh - 5], fill=c)
                d.line([(x + 10, y + bh - 10), (x + bw - 10, y + bh - 10)], fill=rgb(st[4]), width=6)
                x += bw
            y += bh
            k += 1
        # carved lotus motif in the middle course
        cx, cy = S // 2 + rnd.randint(-60, 60), fy + 130
        for i in range(5):
            a = math.pi + i * math.pi / 4
            px, py = cx + math.cos(a) * 36, cy + math.sin(a) * 36
            d.ellipse([px - 16, py - 16, px + 16, py + 16], outline=rgb(st[4]), width=6)
        d.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], fill=rgb(st[4]))
    img.alpha_composite(noise_layer(S, 12, seed + 7, 60))
    # moss / frost on top edges
    mc = P["moss"]
    for _ in range(rnd.randint(2, 5)):
        x = rnd.randint(0, S)
        y = rnd.randint(0, max(1, top_h - 40))
        for j in range(rnd.randint(4, 9)):
            r = rnd.randint(14, 30)
            ox, oy = x + rnd.randint(-50, 50), y + rnd.randint(-20, 20)
            d.ellipse([ox - r, oy - r, ox + r, oy + r], fill=rgb(rnd.choice(mc), 230))
    return finish(img)


def bush_tile(th, seed):
    P = THEMES[th]
    rnd = random.Random(seed)
    img = canvas()
    d = ImageDraw.Draw(img)
    cols = P["bush"]
    # base clumps from dark to light (painter's order)
    for layer, col in enumerate(cols):
        n = [16, 18, 14, 9][layer]
        for _ in range(n):
            cx = rnd.randint(70, S - 70)
            cy = rnd.randint(90 + layer * 10, S - 60)
            if th == "jungle":
                L = rnd.randint(70, 120) - layer * 12
                ang = rnd.uniform(-math.pi, 0)
                tip = (cx + math.cos(ang) * L, cy + math.sin(ang) * L)
                left = (cx + math.cos(ang + 1.6) * L * 0.3, cy + math.sin(ang + 1.6) * L * 0.3)
                right = (cx + math.cos(ang - 1.6) * L * 0.3, cy + math.sin(ang - 1.6) * L * 0.3)
                d.polygon([left, tip, right, (cx, cy + 10)], fill=rgb(col))
            else:
                r = rnd.randint(40, 70) - layer * 8
                pts = []
                for k in range(6):
                    a = k * math.pi / 3 + rnd.uniform(-0.2, 0.2)
                    pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r * 0.8))
                d.polygon(pts, fill=rgb(col))
    out = soft_shadow(img, (0, 20), 16, 120)
    return finish(out)


def door_tile(th, kind):
    P = THEMES[th]
    st = P["stone"]
    img = canvas()
    d = ImageDraw.Draw(img)
    metal = ["#f5cf5a", "#c58f1d", "#7a5512"] if kind == "gold" else ["#eef3f7", "#a9b6c2", "#5d6b78"]
    d.rounded_rectangle([20, 20, S - 20, S - 20], radius=30, fill=rgb(st[3]))
    d.rounded_rectangle([48, 40, S - 48, S - 30], radius=60, fill=rgb("#3b2a18"))
    for i in range(4):
        x = 80 + i * 95
        d.rectangle([x, 50, x + 60, S - 40], fill=rgb("#5a3d20"))
        d.line([(x + 8, 60), (x + 8, S - 50)], fill=rgb("#7a5530"), width=6)
    for y in (130, 380):
        d.rectangle([48, y, S - 48, y + 34], fill=rgb(metal[1]))
        d.line([(52, y + 6), (S - 52, y + 6)], fill=rgb(metal[0]), width=6)
        for x in range(80, S - 60, 80):
            d.ellipse([x - 8, y + 9, x + 8, y + 25], fill=rgb(metal[2]))
    # lock plate
    cx, cy = S // 2, 270
    d.ellipse([cx - 70, cy - 70, cx + 70, cy + 70], fill=rgb(metal[1]), outline=rgb(metal[2]), width=10)
    d.ellipse([cx - 22, cy - 40, cx + 22, cy + 4], fill=rgb("#1a120a"))
    d.polygon([(cx - 14, cy - 6), (cx + 14, cy - 6), (cx + 22, cy + 42), (cx - 22, cy + 42)], fill=rgb("#1a120a"))
    d.arc([cx - 60, cy - 60, cx + 60, cy + 60], 200, 300, fill=rgb(metal[0]), width=10)
    return finish(img)


def checkpoint_tile(th, active):
    P = THEMES[th]
    img = canvas()
    d = ImageDraw.Draw(img)
    c = S // 2
    ring = rgb(P["accent"]) if active else rgb(P["stone"][2])
    d.ellipse([60, 60, S - 60, S - 60], fill=rgb(P["stone"][3]), outline=rgb(P["stone"][4]), width=12)
    d.ellipse([100, 100, S - 100, S - 100], outline=ring, width=14)
    for i in range(8):
        a = i * math.pi / 4 + math.pi / 8
        r1, r2 = 70, 130
        pts = [(c + math.cos(a) * r2, c + math.sin(a) * r2),
               (c + math.cos(a + 0.18) * r1, c + math.sin(a + 0.18) * r1),
               (c + math.cos(a - 0.18) * r1, c + math.sin(a - 0.18) * r1)]
        d.polygon(pts, fill=ring)
    d.ellipse([c - 40, c - 40, c + 40, c + 40], fill=ring)
    if active:
        glow = canvas()
        ImageDraw.Draw(glow).ellipse([40, 40, S - 40, S - 40], fill=rgb(P["accent"], 120))
        glow = glow.filter(ImageFilter.GaussianBlur(40))
        glow.alpha_composite(img)
        img = glow
    return finish(img)


def exit_tile(th, opened):
    P = THEMES[th]
    st = P["stone"]
    img = canvas()
    d = ImageDraw.Draw(img)
    # temple doorway with stepped lintel
    d.rectangle([10, 60, S - 10, S - 6], fill=rgb(st[2]))
    d.polygon([(10, 60), (S // 2, 0), (S - 10, 60)], fill=rgb(st[1]))
    d.polygon([(60, 60), (S // 2, 22), (S - 60, 60)], fill=rgb(st[0]))
    d.rectangle([10, 60, S - 10, 86], fill=rgb(st[0]))
    inner = [90, 120, S - 90, S - 6]
    if opened:
        d.rounded_rectangle(inner, radius=80, fill=rgb("#fff1b8"))
        glow = canvas()
        ImageDraw.Draw(glow).rounded_rectangle([60, 90, S - 60, S], radius=100, fill=rgb(P["accent"], 200))
        glow = glow.filter(ImageFilter.GaussianBlur(30))
        img.alpha_composite(glow)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([120, 160, S - 120, S - 6], radius=60, fill=rgb("#fffbe8"))
    else:
        d.rounded_rectangle(inner, radius=80, fill=rgb("#14100a"))
        d.line([(S // 2, 140), (S // 2, S - 6)], fill=rgb(st[3]), width=10)
        # gem sockets showing the quota motif
        for i, x in enumerate((150, 256, 362)):
            d.polygon([(x, 92), (x + 20, 108), (x, 124), (x - 20, 108)], fill=rgb("#7b2fd1"))
    for x in (24, S - 70):
        d.rectangle([x, 96, x + 46, S - 6], fill=rgb(st[1]))
        for y in range(120, S, 70):
            d.line([(x + 4, y), (x + 42, y)], fill=rgb(st[3]), width=6)
    img.alpha_composite(noise_layer(S, 14, 99, 45))
    return finish(img)


def spikes_tile(th, up):
    P = THEMES[th]
    img = canvas()
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([30, 30, S - 30, S - 30], radius=30, fill=rgb(P["stone"][3]))
    for gy in range(3):
        for gx in range(3):
            cx = 120 + gx * 136
            cy = 140 + gy * 130
            d.ellipse([cx - 30, cy - 12, cx + 30, cy + 22], fill=rgb("#1b1610"))
            if up:
                d.polygon([(cx - 26, cy + 8), (cx, cy - 110), (cx + 26, cy + 8)], fill=rgb("#cfd6dc"))
                d.polygon([(cx, cy - 110), (cx + 26, cy + 8), (cx + 6, cy + 8)], fill=rgb("#8b949c"))
    if up:
        img = soft_shadow(img, (10, 14), 10, 90)
    return finish(img)


def statue_tile(th, direction):
    """Stone guardian head that breathes fire; drawn facing right then rotated."""
    P = THEMES[th]
    st = P["stone"]
    img = canvas()
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([30, 40, S - 60, S - 30], radius=70, fill=rgb(st[1]), outline=rgb(st[3]), width=12)
    d.ellipse([90, 60, 250, 170], fill=rgb(st[0]))  # brow
    d.ellipse([250, 130, 330, 200], fill=rgb("#20160c"))  # eye
    d.ellipse([272, 146, 304, 178], fill=rgb("#ff9a2e"))
    d.polygon([(300, 260), (S - 20, 220), (S - 20, 360), (300, 330)], fill=rgb(st[2]))  # snout
    d.rectangle([S - 90, 250, S - 20, 330], fill=rgb("#1b120a"))  # mouth
    for i in range(3):
        x = S - 84 + i * 22
        d.polygon([(x, 250), (x + 10, 280), (x + 20, 250)], fill=rgb("#efe6d0"))
    d.arc([60, 300, 260, 460], 180, 360, fill=rgb(st[3]), width=12)
    for k in range(5):
        a = math.pi * (0.6 + k * 0.18)
        d.line([(160, 260), (160 + math.cos(a) * 140, 260 + math.sin(a) * 150)], fill=rgb(st[2]), width=10)
    img.alpha_composite(noise_layer(S, 12, 5, 50))
    rot = {"r": 0, "d": -90, "l": 180, "u": 90}[direction]
    img = img.rotate(rot, resample=Image.BICUBIC)
    if direction == "l":
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
    return finish(soft_shadow(img, (0, 14), 12, 110))


def flame_frames():
    frames = []
    for f in range(4):
        rnd = random.Random(f * 13)
        img = canvas()
        for layer, col in enumerate(["#ff5a1f", "#ff9b2e", "#ffd45c", "#fff6c9"]):
            lay = canvas()
            d = ImageDraw.Draw(lay)
            for _ in range(10 - layer * 2):
                x = rnd.randint(40, S - 40)
                y = S // 2 + rnd.randint(-120, 120) * (1 - layer * 0.2)
                r = rnd.randint(70, 130) - layer * 22
                d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=rgb(col, 220))
            lay = lay.filter(ImageFilter.GaussianBlur(10 + (3 - layer) * 4))
            img.alpha_composite(lay)
        frames.append(finish(img))
    return frames


def plate_tile(th, pressed):
    P = THEMES[th]
    img = canvas()
    d = ImageDraw.Draw(img)
    off = 16 if pressed else 0
    d.rounded_rectangle([60, 70, S - 60, S - 50], radius=30, fill=rgb(P["stone"][4]))
    d.rounded_rectangle([76, 66 + off, S - 76, S - 76 + off], radius=26, fill=rgb(P["stone"][1] if not pressed else P["stone"][2]))
    d.rounded_rectangle([110, 100 + off, S - 110, S - 110 + off], radius=20, outline=rgb(P["accent"]), width=10)
    return finish(img)


def gate_tile(th, opened):
    img = canvas()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 10, S, 50], fill=rgb("#3d3a36"))
    d.rectangle([0, 10, S, 22], fill=rgb("#6c6760"))
    if opened:
        for x in range(30, S, 90):
            d.rectangle([x, 40, x + 30, 90], fill=rgb("#5b5650"))
            d.polygon([(x, 90), (x + 15, 120), (x + 30, 90)], fill=rgb("#5b5650"))
    else:
        for x in range(30, S, 90):
            d.rectangle([x, 40, x + 30, S - 20], fill=rgb("#4a4641"))
            d.line([(x + 8, 44), (x + 8, S - 30)], fill=rgb("#8a847b"), width=6)
            d.polygon([(x, S - 20), (x + 15, S + 10), (x + 30, S - 20)], fill=rgb("#4a4641"))
        for y in (180, 380):
            d.rectangle([0, y, S, y + 26], fill=rgb("#3d3a36"))
    return finish(soft_shadow(img, (0, 14), 10, 100))


def pit_tile(th):
    P = THEMES[th]
    img = canvas()
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([10, 10, S - 10, S - 10], radius=40, fill=rgb("#050403"))
    for i in range(6):
        k = i / 6
        c = mix(P["stone"][3], "#050403", k)
        d.rounded_rectangle([10 + i * 10, 10 + i * 18, S - 10 - i * 10, S - 10 - i * 4], radius=40, outline=c, width=12)
    return finish(img)


def cracked_tile(th, seed=3):
    base = floor_tile(th, 1234).resize((S, S), Image.BICUBIC)
    d = ImageDraw.Draw(base)
    rnd = random.Random(seed)
    for _ in range(5):
        x, y = S // 2 + rnd.randint(-40, 40), S // 2 + rnd.randint(-40, 40)
        pts = [(x, y)]
        a = rnd.random() * math.tau
        for i in range(6):
            a += rnd.uniform(-0.6, 0.6)
            x += math.cos(a) * 40
            y += math.sin(a) * 40
            pts.append((x, y))
        d.line(pts, fill=rgb("#0c0a07"), width=12, joint="curve")
        d.line([(p[0] + 4, p[1] + 6) for p in pts], fill=rgb("#ffffff", 40), width=4)
    return finish(base)

# ----------------------------------------------------------------- objects

def boulder(th):
    P = THEMES[th]
    b = P["boulder"]
    img = canvas()
    d = ImageDraw.Draw(img)
    c = S // 2
    r = 210
    d.ellipse([c - r, c - r + 20, c + r, c + r + 20], fill=rgb(b[2]))
    d.ellipse([c - r + 10, c - r + 10, c + r - 18, c + r - 6], fill=rgb(b[1]))
    d.ellipse([c - r + 40, c - r + 24, c + r - 90, c + r - 110], fill=rgb(b[0]))
    d.ellipse([c - 120, c - 160, c - 30, c - 100], fill=rgb(b[3]))
    img.alpha_composite(noise_layer(S, 10, 77, 70))
    mask = canvas()
    ImageDraw.Draw(mask).ellipse([c - r, c - r + 10, c + r, c + r + 20], fill=(255, 255, 255, 255))
    img.putalpha(ImageChops.multiply(img.split()[3], mask.split()[3]))
    d = ImageDraw.Draw(img)
    # cracks and a carved spiral glyph (original motif)
    d.line([(c + 60, c - 120), (c + 90, c - 40), (c + 60, c + 20)], fill=rgb(b[2]), width=10)
    d.arc([c - 70, c + 10, c + 30, c + 110], 30, 320, fill=rgb(b[2]), width=12)
    d.arc([c - 45, c + 35, c + 5, c + 85], 30, 320, fill=rgb(b[2]), width=10)
    return finish(soft_shadow(img, (0, 22), 16, 130))


def gem(colors, sparkle=0):
    img = canvas()
    d = ImageDraw.Draw(img)
    c = S // 2
    top, mid, bot = 110, 220, 440
    L, R = 70, S - 70
    girdle = [(L, mid), (c - 90, top), (c + 90, top), (R, mid), (c, bot)]
    d.polygon(girdle, fill=rgb(colors[1]))
    d.polygon([(c - 90, top), (c + 90, top), (c + 50, mid), (c - 50, mid)], fill=rgb(colors[2]))
    d.polygon([(L, mid), (c - 90, top), (c - 50, mid)], fill=rgb(colors[0]))
    d.polygon([(R, mid), (c + 90, top), (c + 50, mid)], fill=rgb(colors[1]))
    d.polygon([(L, mid), (c - 50, mid), (c, bot)], fill=rgb(colors[1]))
    d.polygon([(c - 50, mid), (c + 50, mid), (c, bot)], fill=rgb(colors[0]))
    d.polygon([(c + 50, mid), (R, mid), (c, bot)], fill=rgb(colors[3]))
    d.polygon([(c - 60, top + 14), (c - 10, top + 14), (c - 34, mid - 20)], fill=rgb("#ffffff", 200))
    if sparkle:
        s2 = canvas()
        dd = ImageDraw.Draw(s2)
        sx, sy = c + 70, top + 10
        dd.polygon([(sx, sy - 80), (sx + 14, sy), (sx, sy + 80), (sx - 14, sy)], fill=rgb("#ffffff"))
        dd.polygon([(sx - 80, sy), (sx, sy - 14), (sx + 80, sy), (sx, sy + 14)], fill=rgb("#ffffff"))
        img.alpha_composite(s2)
    glow = canvas()
    ImageDraw.Draw(glow).ellipse([60, 80, S - 60, S - 40], fill=rgb(colors[2], 90))
    glow = glow.filter(ImageFilter.GaussianBlur(40))
    glow.alpha_composite(soft_shadow(img, (0, 26), 14, 110))
    return finish(glow)


def key_img(kind):
    metal = ["#ffe08a", "#f2b632", "#a8730f"] if kind == "gold" else ["#ffffff", "#c6d0d9", "#6f7d89"]
    img = canvas()
    d = ImageDraw.Draw(img)
    c = S // 2
    d.ellipse([90, 120, 270, 300], fill=rgb(metal[1]), outline=rgb(metal[2]), width=14)
    d.ellipse([140, 170, 220, 250], fill=(0, 0, 0, 0))
    d.ellipse([140, 170, 220, 250], outline=rgb(metal[2]), width=10)
    d.rectangle([250, 190, 440, 230], fill=rgb(metal[1]))
    d.rectangle([380, 228, 410, 300], fill=rgb(metal[1]))
    d.rectangle([330, 228, 356, 280], fill=rgb(metal[1]))
    d.line([(256, 198), (436, 198)], fill=rgb(metal[0]), width=8)
    d.arc([100, 130, 260, 290], 200, 280, fill=rgb(metal[0]), width=10)
    img = img.rotate(-30, resample=Image.BICUBIC, center=(c, c))
    return finish(soft_shadow(img, (0, 20), 12, 120))


def chest_img(opened=False):
    img = canvas()
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([70, 220, S - 70, S - 60], radius=24, fill=rgb("#7a4a22"), outline=rgb("#3f2410"), width=12)
    for x in (150, 256, 362):
        d.line([(x, 230), (x, S - 70)], fill=rgb("#5d3618"), width=8)
    d.rounded_rectangle([60, 120, S - 60, 240], radius=50, fill=rgb("#8f5a2b"), outline=rgb("#3f2410"), width=12)
    d.rectangle([60, 210, S - 60, 250], fill=rgb("#e0a83b"))
    d.rectangle([228, 190, 284, 290], fill=rgb("#f2c14e"), outline=rgb("#8a5a12"), width=8)
    d.ellipse([244, 220, 268, 244], fill=rgb("#3f2410"))
    # heart emblem (extra life)
    hx, hy = 256, 360
    d.ellipse([hx - 44, hy - 30, hx, hy + 10], fill=rgb("#ff5a6e"))
    d.ellipse([hx, hy - 30, hx + 44, hy + 10], fill=rgb("#ff5a6e"))
    d.polygon([(hx - 42, hy - 2), (hx + 42, hy - 2), (hx, hy + 48)], fill=rgb("#ff5a6e"))
    return finish(soft_shadow(img, (0, 18), 12, 120))

# ----------------------------------------------------------------- characters

SKIN = "#9a5b3a"
SKIN_SH = "#7a4329"
WRAP = "#1f9e96"
WRAP_SH = "#14706b"
SCARF = "#f06a3a"
VEST = "#6b7a3a"
SHIRT = "#f1e3c2"
PANTS = "#3a3f52"
BOOT = "#4a2e1a"
STRAP = "#8a5a2b"
HAIR = "#1d1410"
GOGGLE = "#ffb33b"


def ell(d, cx, cy, rx, ry, fill, outline=None, w=0):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=fill, outline=outline, width=w)


def player_frame(direction, frame, mode="walk"):
    """Mira Vale: cartographer-explorer. Teal head-wrap with a trailing tail,
    amber goggles, orange scarf, olive vest, satchel. Chibi 3/4 top-down."""
    img = canvas()
    d = ImageDraw.Draw(img)
    c = S // 2
    ol = rgb("#1a120c")
    phase = [0, 1, 0, -1][frame % 4] if mode == "walk" else 0
    bob = abs(phase) * -8
    side = direction in ("left", "right")
    # shadow
    ell(d, c, 470, 120, 30, (0, 0, 0, 90))
    # legs
    if side:
        for k, s in ((0, -1), (1, 1)):
            off = phase * s * 34
            x = c + off
            d.rounded_rectangle([x - 26, 360 + bob, x + 26, 450], radius=14, fill=rgb(PANTS), outline=ol, width=6)
            d.rounded_rectangle([x - 30 + (12 if direction == "right" else -12), 430, x + 34 + (12 if direction == "right" else -12), 470], radius=14, fill=rgb(BOOT), outline=ol, width=6)
    else:
        for s in (-1, 1):
            lift = (phase * s) * 16
            x = c + s * 44
            d.rounded_rectangle([x - 28, 360 + bob, x + 28, 452 - max(0, lift)], radius=14, fill=rgb(PANTS), outline=ol, width=6)
            d.rounded_rectangle([x - 32, 428 - max(0, lift), x + 32, 468 - max(0, lift)], radius=14, fill=rgb(BOOT), outline=ol, width=6)
    # torso
    ty = 250 + bob
    d.rounded_rectangle([c - 96, ty, c + 96, 390 + bob], radius=40, fill=rgb(SHIRT), outline=ol, width=7)
    d.rounded_rectangle([c - 96, ty + 10, c - 30, 388 + bob], radius=30, fill=rgb(VEST))
    d.rounded_rectangle([c + 30, ty + 10, c + 96, 388 + bob], radius=30, fill=rgb(VEST))
    d.rounded_rectangle([c - 96, 350 + bob, c + 96, 376 + bob], radius=10, fill=rgb(STRAP))  # belt
    d.rectangle([c - 14, 348 + bob, c + 14, 378 + bob], fill=rgb(GOGGLE))
    if direction != "up":
        d.line([(c - 80, ty + 6), (c + 60, 360 + bob)], fill=rgb(STRAP), width=18)  # satchel strap
    else:
        d.rounded_rectangle([c - 70, ty + 30, c + 70, 340 + bob], radius=24, fill=rgb("#9a6a35"), outline=ol, width=6)  # satchel on back
        d.rectangle([c - 70, ty + 60, c + 70, ty + 76], fill=rgb(STRAP))
    # arms
    swing = phase * 30
    for s in (-1, 1):
        ax = c + s * 112
        a_off = swing * s if not side else swing
        if mode == "push" and side:
            ax = c + (1 if direction == "right" else -1) * 120
            d.rounded_rectangle([ax - 26, ty + 40, ax + 26, ty + 80], radius=16, fill=rgb(SKIN), outline=ol, width=6)
            continue
        d.rounded_rectangle([ax - 24, ty + 20 + a_off * 0.3, ax + 24, ty + 120 + a_off * 0.3], radius=20, fill=rgb(SHIRT), outline=ol, width=6)
        ell(d, ax, ty + 130 + a_off * 0.3, 22, 22, rgb(SKIN), ol, 6)
    # scarf
    d.rounded_rectangle([c - 84, ty - 18, c + 84, ty + 30], radius=22, fill=rgb(SCARF), outline=ol, width=6)
    if direction == "up":
        d.polygon([(c + 20, ty + 10), (c + 60, ty + 90), (c + 30, ty + 96)], fill=rgb(SCARF), outline=ol)
    # head
    hy = 150 + bob
    ell(d, c, hy, 132, 122, rgb(SKIN), ol, 8)
    # hair + head-wrap
    if direction == "up":
        ell(d, c, hy - 6, 134, 120, rgb(HAIR))
        d.chord([c - 140, hy - 140, c + 140, hy + 60], 180, 360, fill=rgb(WRAP), outline=ol, width=8)
        d.polygon([(c - 10, hy + 20), (c + 40, hy + 120), (c + 6, hy + 128), (c - 30, hy + 30)], fill=rgb(WRAP_SH), outline=ol)
    else:
        d.chord([c - 138, hy - 140, c + 138, hy + 40], 180, 360, fill=rgb(WRAP), outline=ol, width=8)
        d.arc([c - 130, hy - 120, c + 130, hy + 30], 200, 340, fill=rgb(WRAP_SH), width=14)
        # wrap tail trailing behind
        tail_side = -1 if direction == "right" else 1
        tx = c + tail_side * 120
        d.polygon([(tx, hy - 40), (tx + tail_side * 70, hy + 10 + phase * 10), (tx + tail_side * 40, hy + 40), (tx - tail_side * 10, hy - 6)], fill=rgb(WRAP), outline=ol)
        # smooth scalloped fringe under the wrap
        sgn = 0 if not side else (1 if direction == "right" else -1)
        x0, x1 = c - 118, c + 118
        if sgn == 1:
            x0, x1 = c - 118, c + 30
        elif sgn == -1:
            x0, x1 = c - 30, c + 118
        top = [(x, hy - 58) for x in range(int(x0), int(x1) + 1, 8)]
        bot = [(x, hy - 26 + 9 * math.sin((x - x0) / 22.0)) for x in range(int(x1), int(x0) - 1, -8)]
        d.polygon(top + bot, fill=rgb(HAIR))
        # goggles on the wrap
        gy = hy - 72
        if side:
            gx = c + (40 if direction == "right" else -40)
            ell(d, gx, gy, 30, 26, rgb(GOGGLE), ol, 7)
            ell(d, gx - 6, gy - 6, 10, 8, rgb("#fff1cf"))
        else:
            for s in (-1, 1):
                ell(d, c + s * 44, gy, 34, 28, rgb(GOGGLE), ol, 7)
                ell(d, c + s * 44 - 8, gy - 8, 10, 8, rgb("#fff1cf"))
            d.line([(c - 10, gy), (c + 10, gy)], fill=ol, width=8)
        # face
        if mode == "dead":
            for s in (-1, 1):
                ex = c + s * 46
                d.line([(ex - 16, hy + 16), (ex + 16, hy + 44)], fill=ol, width=9)
                d.line([(ex + 16, hy + 16), (ex - 16, hy + 44)], fill=ol, width=9)
            ell(d, c, hy + 82, 20, 12, rgb("#5a2a1a"))
        else:
            if side:
                s = 1 if direction == "right" else -1
                ex = c + s * 62
                ell(d, ex, hy + 30, 14, 20, ol)
                ell(d, ex + s * 4, hy + 22, 5, 6, rgb("#ffffff"))
                d.arc([ex - s * 4 - 22, hy + 60, ex - s * 4 + 22, hy + 86], 20, 160, fill=ol, width=6)
                ell(d, c + s * 128, hy + 44, 12, 16, rgb(SKIN_SH))  # nose bump
            else:
                for s in (-1, 1):
                    ex = c + s * 46
                    ell(d, ex, hy + 30, 15, 21, ol)
                    ell(d, ex + 4, hy + 22, 5, 6, rgb("#ffffff"))
                    ell(d, ex + s * 30, hy + 62, 16, 9, rgb("#c26a4a", 160))  # blush
                d.arc([c - 22, hy + 62, c + 22, hy + 92], 20, 160, fill=ol, width=6)
    img = img.resize((S, S), Image.LANCZOS)
    return finish(img)


def snake_frame(th, frame, direction="right"):
    green = ["#5fae3b", "#3d7f26", "#a8d96a", "#e9c74a"] if th == "jungle" else ["#6fb6e8", "#3f7fb0", "#c9e9ff", "#ffffff"]
    img = canvas()
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(30):
        x = 70 + i * 12
        y = 330 + math.sin(i * 0.45 + frame * 1.3) * 50
        pts.append((x, y))
    for i, (x, y) in enumerate(pts):
        r = 30 + 18 * math.sin(i / 29 * math.pi) if i < 26 else 40
        ell(d, x, y, r, r, rgb(green[1]))
    for i, (x, y) in enumerate(pts):
        r = 22 + 14 * math.sin(i / 29 * math.pi) if i < 26 else 32
        ell(d, x, y - 6, r, r * 0.85, rgb(green[0]))
        if i % 3 == 0:
            ell(d, x, y - 12, r * 0.35, r * 0.3, rgb(green[3]))
    hx, hy = pts[-1][0] + 20, pts[-1][1] - 20
    ell(d, hx, hy, 64, 50, rgb(green[0]), rgb(green[1]), 8)
    ell(d, hx + 18, hy - 18, 13, 15, rgb("#fff6d6"))
    ell(d, hx + 22, hy - 18, 6, 11, rgb("#1a120c"))
    if frame % 2 == 0:
        d.line([(hx + 60, hy + 10), (hx + 100, hy + 10)], fill=rgb("#e23b4b"), width=8)
        d.line([(hx + 100, hy + 10), (hx + 116, hy - 2)], fill=rgb("#e23b4b"), width=6)
        d.line([(hx + 100, hy + 10), (hx + 116, hy + 22)], fill=rgb("#e23b4b"), width=6)
    img = soft_shadow(img, (0, 18), 12, 110)
    if direction == "left":
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    return finish(img)


def beetle_frame(th, frame):
    shell = ["#2a8c8a", "#16585a", "#7de0cf"] if th == "jungle" else ["#8a7be0", "#4f3f9c", "#d4cbff"]
    img = canvas()
    d = ImageDraw.Draw(img)
    c = S // 2
    for s in (-1, 1):
        for k in range(3):
            a = (k - 1) * 0.6 + (0.2 if (frame + k) % 2 else -0.2)
            x0, y0 = c + s * 90, c - 40 + k * 70
            x1 = x0 + s * 110 * math.cos(a)
            y1 = y0 + 110 * math.sin(a)
            d.line([(x0, y0), (x1, y1)], fill=rgb("#1c140e"), width=16)
    ell(d, c, c - 150, 70, 56, rgb("#1c140e"))
    for s in (-1, 1):
        d.line([(c + s * 30, c - 190), (c + s * 80, c - 250)], fill=rgb("#1c140e"), width=10)
        ell(d, c + s * 30, c - 162, 14, 14, rgb("#ff6b3d"))
    ell(d, c, c + 20, 120, 170, rgb(shell[1]), rgb("#0d1414"), 10)
    d.line([(c, c - 140), (c, c + 180)], fill=rgb("#0d1414"), width=10)
    ell(d, c - 50, c - 40, 40, 70, rgb(shell[0]))
    ell(d, c + 50, c - 40, 40, 70, rgb(shell[0]))
    ell(d, c - 60, c - 70, 14, 26, rgb(shell[2]))
    return finish(soft_shadow(img, (0, 16), 12, 110))

# ----------------------------------------------------------------- particles & UI

def particle(kind):
    size = 64 * SS
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = size // 2
    if kind == "spark":
        d.polygon([(c, 0), (c + 18, c), (c, size), (c - 18, c)], fill=rgb("#ffffff"))
        d.polygon([(0, c), (c, c - 18), (size, c), (c, c + 18)], fill=rgb("#ffffff"))
    elif kind == "dust":
        ell(d, c, c, c - 10, c - 10, rgb("#ffffff", 200))
        img = img.filter(ImageFilter.GaussianBlur(20))
    elif kind == "leaf":
        d.polygon([(20, c), (c, 30), (size - 20, c), (c, size - 30)], fill=rgb("#ffffff"))
    elif kind == "ember":
        ell(d, c, c, c - 30, c - 30, rgb("#ffffff"))
        img = img.filter(ImageFilter.GaussianBlur(12))
    return img.resize((64, 64), Image.LANCZOS)


def ui_panel():
    img = Image.new("RGBA", (96 * SS, 96 * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    W = 96 * SS
    d.rounded_rectangle([0, 0, W - 1, W - 1], radius=28 * SS // 2, fill=rgb("#16221c", 235), outline=rgb("#c99a3c"), width=3 * SS)
    d.rounded_rectangle([5 * SS, 5 * SS, W - 5 * SS, W - 5 * SS], radius=24 * SS // 2, outline=rgb("#5f4a22"), width=SS)
    return img.resize((96, 96), Image.LANCZOS)


def ui_button(state):
    W, H = 96 * SS, 96 * SS
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base = {"normal": ("#e2b04a", "#a8761e"), "pressed": ("#c99632", "#7d5513"), "hover": ("#f0c562", "#b88524"), "disabled": ("#6b6558", "#4b463c")}[state]
    dy = 3 * SS if state == "pressed" else 0
    d.rounded_rectangle([0, 6 * SS, W - 1, H - 1], radius=18 * SS, fill=rgb("#3b2a10"))
    d.rounded_rectangle([0, dy, W - 1, H - 7 * SS + dy], radius=18 * SS, fill=rgb(base[1]))
    d.rounded_rectangle([3 * SS, dy + 3 * SS, W - 3 * SS, H - 12 * SS + dy], radius=16 * SS, fill=rgb(base[0]))
    d.rounded_rectangle([8 * SS, dy + 6 * SS, W - 8 * SS, dy + 20 * SS], radius=10 * SS, fill=rgb("#ffffff", 60))
    return img.resize((96, 96), Image.LANCZOS)


def dpad_button(direction, pressed):
    W = 160 * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = W // 2
    fill = "#2a3a30" if not pressed else "#4c6a4f"
    d.ellipse([6 * SS, 6 * SS, W - 6 * SS, W - 6 * SS], fill=rgb(fill, 235), outline=rgb("#c99a3c"), width=4 * SS)
    d.ellipse([16 * SS, 16 * SS, W - 16 * SS, W - 16 * SS], outline=rgb("#5f4a22"), width=2 * SS)
    r = 34 * SS
    tri = [(c, c - r), (c + r, c + r * 0.6), (c - r, c + r * 0.6)]
    d.polygon(tri, fill=rgb("#f4e9cf" if not pressed else "#ffffff"))
    rot = {"up": 0, "left": 90, "down": 180, "right": -90}[direction]
    img = img.rotate(rot, resample=Image.BICUBIC)
    return img.resize((160, 160), Image.LANCZOS)


def round_icon(kind):
    W = 128 * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = W // 2
    d.ellipse([6 * SS, 6 * SS, W - 6 * SS, W - 6 * SS], fill=rgb("#2a3a30", 235), outline=rgb("#c99a3c"), width=4 * SS)
    ink = rgb("#f4e9cf")
    if kind == "pause":
        d.rounded_rectangle([c - 26 * SS, c - 28 * SS, c - 8 * SS, c + 28 * SS], radius=4 * SS, fill=ink)
        d.rounded_rectangle([c + 8 * SS, c - 28 * SS, c + 26 * SS, c + 28 * SS], radius=4 * SS, fill=ink)
    elif kind == "rewind":
        d.arc([c - 34 * SS, c - 34 * SS, c + 34 * SS, c + 34 * SS], 120, 420, fill=ink, width=9 * SS)
        d.polygon([(c - 40 * SS, c - 30 * SS), (c - 6 * SS, c - 40 * SS), (c - 26 * SS, c - 6 * SS)], fill=ink)
    elif kind == "back":
        d.polygon([(c - 30 * SS, c), (c + 10 * SS, c - 34 * SS), (c + 10 * SS, c + 34 * SS)], fill=ink)
        d.rectangle([c + 4 * SS, c - 12 * SS, c + 34 * SS, c + 12 * SS], fill=ink)
    elif kind == "gear":
        for i in range(8):
            a = i * math.pi / 4
            d.line([(c, c), (c + math.cos(a) * 42 * SS, c + math.sin(a) * 42 * SS)], fill=ink, width=16 * SS)
        ell(d, c, c, 32 * SS, 32 * SS, ink)
        ell(d, c, c, 14 * SS, 14 * SS, rgb("#2a3a30"))
    return img.resize((128, 128), Image.LANCZOS)


def star_icon(filled):
    W = 128 * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = W / 2
    pts = []
    for i in range(10):
        r = (W * 0.46) if i % 2 == 0 else (W * 0.2)
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((c + math.cos(a) * r, c + 6 * SS + math.sin(a) * r))
    if filled:
        d.polygon(pts, fill=rgb("#f6c445"), outline=rgb("#8a5a12"))
        d.line(pts + [pts[0]], fill=rgb("#8a5a12"), width=5 * SS)
        inner = [(c + (x - c) * 0.55, c + (y - c) * 0.55 - 8 * SS) for (x, y) in pts]
        d.polygon(inner, fill=rgb("#ffe596"))
    else:
        d.polygon(pts, fill=rgb("#26322b"))
        d.line(pts + [pts[0]], fill=rgb("#6b6558"), width=5 * SS)
    return img.resize((128, 128), Image.LANCZOS)


def lock_icon():
    W = 128 * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.arc([34 * SS, 14 * SS, 94 * SS, 84 * SS], 180, 360, fill=rgb("#b9b2a0"), width=12 * SS)
    d.line([(40 * SS, 50 * SS), (40 * SS, 64 * SS)], fill=rgb("#b9b2a0"), width=12 * SS)
    d.line([(88 * SS, 50 * SS), (88 * SS, 64 * SS)], fill=rgb("#b9b2a0"), width=12 * SS)
    d.rounded_rectangle([24 * SS, 58 * SS, 104 * SS, 118 * SS], radius=12 * SS, fill=rgb("#8f8877"), outline=rgb("#4b463c"), width=4 * SS)
    d.ellipse([56 * SS, 74 * SS, 72 * SS, 90 * SS], fill=rgb("#2b2820"))
    d.rectangle([60 * SS, 86 * SS, 68 * SS, 104 * SS], fill=rgb("#2b2820"))
    return img.resize((128, 128), Image.LANCZOS)


def medallion(state):
    W = 160 * SS
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rim, face = {"open": ("#e2b04a", "#2d4a36"), "done": ("#f6c445", "#3a5a2c"), "locked": ("#6b6558", "#25302a")}[state]
    d.ellipse([6 * SS, 10 * SS, W - 6 * SS, W - 2 * SS], fill=rgb("#0a0f0c", 200))
    d.ellipse([6 * SS, 4 * SS, W - 6 * SS, W - 8 * SS], fill=rgb(rim))
    d.ellipse([18 * SS, 16 * SS, W - 18 * SS, W - 20 * SS], fill=rgb(face))
    for i in range(12):
        a = i * math.pi / 6
        cx, cy = W / 2 + math.cos(a) * 66 * SS, W / 2 - 2 * SS + math.sin(a) * 66 * SS
        d.ellipse([cx - 4 * SS, cy - 4 * SS, cx + 4 * SS, cy + 4 * SS], fill=rgb("#00000060".replace("60", ""), 90))
    return img.resize((160, 160), Image.LANCZOS)


def hud_life_icon():
    # Mira's head for the lives counter
    f = player_frame("down", 0).resize((T * SS, T * SS), Image.LANCZOS)
    head = f.crop((0, 0, T * SS, int(T * SS * 0.62)))
    sq = Image.new("RGBA", (T * SS, T * SS), (0, 0, 0, 0))
    sq.alpha_composite(head, (0, int(T * SS * 0.19)))
    return sq.resize((96, 96), Image.LANCZOS)


def app_icon(size=512, foreground_only=False, background_only=False):
    W = size * 2
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if not foreground_only:
        for i in range(W // 4):
            t = i / (W / 4)
            col = mix("#1e4d2b", "#0b1a12", t)
            d.rectangle([0, i * 4, W, i * 4 + 4], fill=col)
        # temple silhouette
        d.polygon([(W * 0.15, W * 0.85), (W * 0.5, W * 0.35), (W * 0.85, W * 0.85)], fill=rgb("#2f5a36"))
        d.rectangle([W * 0.1, W * 0.82, W * 0.9, W], fill=rgb("#24452a"))
    if background_only:
        return img.resize((size, size), Image.LANCZOS)
    g = gem(["#b15cff", "#7b2fd1", "#e3b8ff", "#5a1ea3"], sparkle=1).resize((int(W * 0.62), int(W * 0.62)), Image.LANCZOS)
    img.alpha_composite(g, (int(W * 0.19), int(W * 0.16)))
    if not foreground_only:
        mask = Image.new("L", (W, W), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, W - 1, W - 1], radius=int(W * 0.22), fill=255)
        img.putalpha(ImageChops.multiply(img.split()[3], mask))
    return img.resize((size, size), Image.LANCZOS)


def title_backdrop():
    W, H = 720, 1280
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=mix("#0e2a1c", "#06100b", t))
    rnd = random.Random(4)
    # distant temple towers
    for k, (cx, base, hgt, col) in enumerate([(160, 900, 460, "#16382a"), (560, 900, 520, "#16382a"), (360, 860, 680, "#1d4632")]):
        w = hgt * 0.42
        for i in range(6):
            yy = base - i * hgt / 6
            ww = w * (1 - i / 7)
            d.rectangle([cx - ww / 2, yy - hgt / 6, cx + ww / 2, yy], fill=rgb(col))
            d.rectangle([cx - ww / 2, yy - hgt / 6, cx + ww / 2, yy - hgt / 6 + 10], fill=mix(col, "#ffffff", 0.07))
        d.polygon([(cx - 30, base - hgt), (cx, base - hgt - 90), (cx + 30, base - hgt)], fill=rgb(col))
    # jungle canopy silhouettes
    for layer, col in enumerate(["#0f2a1a", "#0b2014", "#07150d"]):
        for _ in range(26):
            x = rnd.randint(-60, W + 60)
            y = [980, 1080, 1180][layer] + rnd.randint(-40, 40)
            r = rnd.randint(80, 160)
            d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=rgb(col))
        d.rectangle([0, [1000, 1100, 1200][layer], W, H], fill=rgb(col))
    # hanging vines
    for _ in range(14):
        x = rnd.randint(0, W)
        L = rnd.randint(120, 420)
        pts = [(x + math.sin(i * 0.3) * 10, i * 10) for i in range(L // 10)]
        d.line(pts, fill=rgb("#173d24"), width=5)
        for (vx, vy) in pts[::5]:
            d.ellipse([vx - 10, vy - 5, vx + 10, vy + 5], fill=rgb("#1f5230"))
    # light rays
    rays = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    for i in range(5):
        x = 140 + i * 120
        rd.polygon([(x, 0), (x + 60, 0), (x + 260, H * 0.8), (x + 120, H * 0.8)], fill=(255, 230, 160, 18))
    rays = rays.filter(ImageFilter.GaussianBlur(14))
    img.alpha_composite(rays)
    return img


def frost_backdrop():
    img = title_backdrop()
    # recolor to icy blues via channel shuffle + tint
    r, g, b, a = img.split()
    img = Image.merge("RGBA", (r, g, ImageChops.add(g, b, scale=1.0), a))
    tint = Image.new("RGBA", img.size, (90, 140, 200, 70))
    img.alpha_composite(tint)
    return img


def main():
    random.seed(1)
    for th in THEMES:
        for i in range(4):
            save(floor_tile(th, 100 + i), th, f"floor_{i}.png")
            save(wall_tile(th, 200 + i, False), th, f"wall_top_{i}.png")
            save(wall_tile(th, 300 + i, True), th, f"wall_front_{i}.png")
        for i in range(3):
            save(bush_tile(th, 400 + i), th, f"bush_{i}.png")
        save(door_tile(th, "gold"), th, "door_gold.png")
        save(door_tile(th, "silver"), th, "door_silver.png")
        save(checkpoint_tile(th, False), th, "checkpoint_off.png")
        save(checkpoint_tile(th, True), th, "checkpoint_on.png")
        save(exit_tile(th, False), th, "exit_closed.png")
        save(exit_tile(th, True), th, "exit_open.png")
        save(spikes_tile(th, True), th, "spikes_up.png")
        save(spikes_tile(th, False), th, "spikes_down.png")
        for dname in ("r", "l", "d", "u"):
            save(statue_tile(th, dname), th, f"statue_{dname}.png")
        save(plate_tile(th, False), th, "plate_up.png")
        save(plate_tile(th, True), th, "plate_down.png")
        save(gate_tile(th, False), th, "gate_closed.png")
        save(gate_tile(th, True), th, "gate_open.png")
        save(pit_tile(th), th, "pit.png")
        save(cracked_tile(th), th, "cracked.png")
        save(boulder(th), th, "boulder.png")
        for f in range(4):
            save(snake_frame(th, f, "right"), th, f"snake_r_{f}.png")
            save(snake_frame(th, f, "left"), th, f"snake_l_{f}.png")
            save(beetle_frame(th, f), th, f"beetle_{f}.png")
    for i, fr in enumerate(flame_frames()):
        save(fr, "common", f"flame_{i}.png")
    save(gem(["#b15cff", "#7b2fd1", "#e3b8ff", "#5a1ea3"]), "common", "diamond.png")
    save(gem(["#b15cff", "#7b2fd1", "#e3b8ff", "#5a1ea3"], 1), "common", "diamond_sparkle.png")
    save(gem(["#ff4d5e", "#b3122a", "#ffb3bb", "#7a0a1a"]), "common", "red_gem.png")
    save(gem(["#ff4d5e", "#b3122a", "#ffb3bb", "#7a0a1a"], 1), "common", "red_gem_sparkle.png")
    save(key_img("gold"), "common", "key_gold.png")
    save(key_img("silver"), "common", "key_silver.png")
    save(chest_img(), "common", "chest.png")
    for dname in ("down", "up", "left", "right"):
        for f in range(4):
            save(player_frame(dname, f), "player", f"walk_{dname}_{f}.png")
        save(player_frame(dname, 0, "push"), "player", f"push_{dname}.png")
    save(player_frame("down", 0, "dead"), "player", "dead.png")
    for k in ("spark", "dust", "leaf", "ember"):
        save(particle(k), "fx", f"{k}.png")
    save(ui_panel(), "ui", "panel.png")
    for st in ("normal", "pressed", "hover", "disabled"):
        save(ui_button(st), "ui", f"button_{st}.png")
    for dname in ("up", "down", "left", "right"):
        save(dpad_button(dname, False), "ui", f"dpad_{dname}.png")
        save(dpad_button(dname, True), "ui", f"dpad_{dname}_pressed.png")
    for k in ("pause", "rewind", "back", "gear"):
        save(round_icon(k), "ui", f"icon_{k}.png")
    save(hud_life_icon(), "ui", "life.png")
    save(star_icon(True), "ui", "star_full.png")
    save(star_icon(False), "ui", "star_empty.png")
    save(lock_icon(), "ui", "lock.png")
    for st in ("open", "done", "locked"):
        save(medallion(st), "ui", f"medallion_{st}.png")
    save(gem(["#b15cff", "#7b2fd1", "#e3b8ff", "#5a1ea3"]).resize((64, 64), Image.LANCZOS), "ui", "hud_diamond.png")
    save(gem(["#ff4d5e", "#b3122a", "#ffb3bb", "#7a0a1a"]).resize((64, 64), Image.LANCZOS), "ui", "hud_red.png")
    save(key_img("gold").resize((64, 64), Image.LANCZOS), "ui", "hud_key_gold.png")
    save(key_img("silver").resize((64, 64), Image.LANCZOS), "ui", "hud_key_silver.png")
    save(title_backdrop(), "ui", "title_bg.png")
    save(frost_backdrop(), "ui", "frost_bg.png")
    save(app_icon(512), "icon.png")
    save(app_icon(432, foreground_only=True), "icon_fg.png")
    save(app_icon(432, background_only=True), "icon_bg.png")
    save(app_icon(192), "icon_192.png")
    print("art done")


if __name__ == "__main__":
    main()
