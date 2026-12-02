#!/usr/bin/env python3
"""v2 texture generator for the 2.5D/3D board, lobby, world map and HUD.

All original procedural artwork (Python 3 + Pillow). Re-uses the v1 stone
painters in gen_art.py with additional world palettes.
Run:  python3 tools/art/gen_textures3d.py  -> game/assets/tex3d/**, game/assets/ui2/**
"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import gen_art as G  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets")
TS = 256

G.THEMES.update({
    "castle": dict(
        stone=["#b9b6ad", "#9b978d", "#76736b", "#4d4b47", "#2d2c2a"],
        moss=["#5d7a4a", "#46603a", "#33482a"],
        floor=["#35353a", "#424248", "#2c2c31", "#6b2a2a"],
        bush=["#cfd6dd", "#b4bcc6", "#e6ebf0", "#ffffff"],
        accent="#c9a35a",
        boulder=["#9c9890", "#7b776f", "#57544e", "#c6c2b8"],
    ),
    "desert": dict(
        stone=["#ecd3a0", "#d9b77c", "#b8925a", "#86663a", "#5a4224"],
        moss=["#f3e2b8", "#e5c98f", "#cfae70"],
        floor=["#b48a52", "#c39a60", "#a57d48", "#8a6236"],
        bush=["#8a7a3a", "#a8954a", "#c7b26a", "#e0cf8f"],
        accent="#e0b25e",
        boulder=["#c9a676", "#a8865a", "#7d6040", "#e2c89c"],
    ),
    "volcano": dict(
        stone=["#6e625c", "#574c47", "#3f3633", "#2a2321", "#171211"],
        moss=["#ff8a3d", "#c8501d", "#7a2c12"],
        floor=["#2b2220", "#352a27", "#241c1a", "#7a2c12"],
        bush=["#3a3330", "#4d4440", "#655a55", "#857a74"],
        accent="#ff8a3d",
        boulder=["#5e5550", "#463f3b", "#2f2a27", "#7c726c"],
    ),
    "abyss": dict(
        stone=["#7fb5ad", "#5e9890", "#447870", "#2c544f", "#173331"],
        moss=["#e87a8a", "#c45a7a", "#f2b0a0"],
        floor=["#123a44", "#18495a", "#0f303a", "#2b7a7a"],
        bush=["#1f6b4a", "#2e8a5a", "#4fae6a", "#8fd49a"],
        accent="#4fd1c5",
        boulder=["#6a8f8c", "#4f706d", "#36504e", "#9cc0bb"],
    ),
})
THEMES = ["jungle", "castle", "frost", "desert", "volcano", "abyss"]


def big(fn, *a):
    """Run a v1 painter but keep 256 px output."""
    old = G.finish
    G.finish = lambda img, size=TS: img.resize((size, size) if isinstance(size, int) else size, Image.LANCZOS)
    try:
        return fn(*a)
    finally:
        G.finish = old


def save(img, *path):
    p = os.path.join(ROOT, *path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


def side_tile(th, seed):
    P = G.THEMES[th]
    st = P["stone"]
    rnd = random.Random(seed)
    S = 512
    img = Image.new("RGBA", (S, S), G.rgb(st[3]))
    d = ImageDraw.Draw(img)
    y, k = 0, 0
    while y < S:
        bh = 128
        x = -96 * (k % 2)
        while x < S:
            bw = 192
            c = G.mix(st[1], st[3], 0.35 + rnd.random() * 0.4)
            d.rectangle([x + 6, y + 6, x + bw - 6, y + bh - 6], fill=c)
            d.line([(x + 12, y + 12), (x + bw - 12, y + 12)], fill=G.mix(c, "#ffffff", 0.18), width=6)
            d.line([(x + 12, y + bh - 12), (x + bw - 12, y + bh - 12)], fill=G.rgb(st[4]), width=8)
            x += bw
        y += bh
        k += 1
    if th in ("jungle", "abyss"):
        cx, cy = S // 2 + rnd.randint(-80, 80), 190
        for i in range(6):
            a = math.pi + i * math.pi / 5
            px, py = cx + math.cos(a) * 46, cy + math.sin(a) * 46
            d.ellipse([px - 18, py - 18, px + 18, py + 18], outline=G.rgb(st[4]), width=7)
        d.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], fill=G.rgb(st[4]))
    elif th == "castle":
        # arrow slit
        cx = S // 2 + rnd.randint(-120, 120)
        d.rectangle([cx - 10, 150, cx + 10, 340], fill=G.rgb("#121212"))
        d.rectangle([cx - 34, 236, cx + 34, 254], fill=G.rgb("#121212"))
    elif th == "desert":
        for i in range(3):
            x0 = 60 + i * 150 + rnd.randint(-20, 20)
            d.polygon([(x0, 330), (x0 + 40, 230), (x0 + 80, 330)], outline=G.rgb(st[4]), width=8)
            d.ellipse([x0 + 28, 268, x0 + 52, 292], fill=G.rgb(st[4]))
    elif th == "volcano":
        for _ in range(4):
            x0, y0 = rnd.randint(0, S), rnd.randint(0, S)
            pts = [(x0, y0)]
            a = rnd.random() * math.tau
            for i in range(7):
                a += rnd.uniform(-0.7, 0.7)
                x0 += math.cos(a) * 40
                y0 += math.sin(a) * 40
                pts.append((x0, y0))
            d.line(pts, fill=G.rgb("#ff7a2a", 220), width=7, joint="curve")
    img.alpha_composite(G.noise_layer(S, 12, seed + 3, 70))
    # growth along the top edge
    mc = P["moss"]
    for _ in range(rnd.randint(3, 6)):
        x = rnd.randint(0, S)
        for j in range(rnd.randint(3, 7)):
            r = rnd.randint(14, 28)
            ox, oy = x + rnd.randint(-40, 40), rnd.randint(-10, 30)
            d.ellipse([ox - r, oy - r, ox + r, oy + r], fill=G.rgb(rnd.choice(mc), 220))
    return img.resize((TS, TS), Image.LANCZOS)


def flat_noise(base, seed, scale=10, alpha=70, size=TS, extra=None):
    img = Image.new("RGBA", (size, size), G.rgb(base))
    img.alpha_composite(G.noise_layer(size, scale, seed, alpha))
    img.alpha_composite(G.noise_layer(size, max(2, scale // 3), seed + 1, alpha // 2, (255, 255, 255)))
    if extra:
        extra(img)
    return img


def ice_tex():
    def deco(img):
        d = ImageDraw.Draw(img)
        rnd = random.Random(5)
        for _ in range(9):
            x, y = rnd.randint(0, TS), rnd.randint(0, TS)
            a = rnd.random() * math.tau
            L = rnd.randint(30, 90)
            d.line([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], fill=(255, 255, 255, 120), width=2)
        for i in range(3):
            d.line([(0, 40 + i * 90), (TS, 10 + i * 90)], fill=(255, 255, 255, 50), width=10)
    return flat_noise("#9fd6f2", 31, 8, 40, extra=deco)


def sand_tex():
    def deco(img):
        d = ImageDraw.Draw(img)
        for i in range(0, TS, 18):
            pts = [(x, i + math.sin(x / 22.0 + i) * 5) for x in range(0, TS + 8, 8)]
            d.line(pts, fill=(120, 80, 30, 90), width=3)
        d.ellipse([TS * 0.25, TS * 0.25, TS * 0.75, TS * 0.75], outline=(90, 60, 20, 90), width=6)
        d.ellipse([TS * 0.38, TS * 0.38, TS * 0.62, TS * 0.62], outline=(90, 60, 20, 110), width=5)
    return flat_noise("#d2a660", 41, 8, 60, extra=deco)


def magma_tex():
    img = Image.new("RGBA", (TS, TS), G.rgb("#ff9a2a"))
    img.alpha_composite(G.noise_layer(TS, 16, 51, 160, (120, 10, 0)))
    img.alpha_composite(G.noise_layer(TS, 6, 52, 120, (255, 230, 120)))
    d = ImageDraw.Draw(img)
    rnd = random.Random(53)
    for _ in range(12):
        x, y, r = rnd.randint(0, TS), rnd.randint(0, TS), rnd.randint(14, 34)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(40, 16, 10, 200))
    return img.filter(ImageFilter.GaussianBlur(1.2))


def vent_tex():
    """cooled crust ring around a lava vent (top face when dormant)."""
    img = flat_noise("#2a1d18", 61, 8, 80)
    d = ImageDraw.Draw(img)
    d.ellipse([30, 30, TS - 30, TS - 30], fill=(18, 10, 8, 255), outline=(90, 40, 20, 255), width=10)
    for k in range(8):
        a = k * math.tau / 8
        d.line([(TS / 2 + math.cos(a) * 40, TS / 2 + math.sin(a) * 40), (TS / 2 + math.cos(a) * 110, TS / 2 + math.sin(a) * 110)], fill=(255, 110, 30, 200), width=5)
    return img


def water_tex():
    img = Image.new("RGBA", (TS, TS), G.rgb("#1f7d8f"))
    img.alpha_composite(G.noise_layer(TS, 20, 71, 90, (5, 30, 50)))
    d = ImageDraw.Draw(img)
    for i in range(6):
        y = i * TS / 6 + 10
        # chevrons pointing "up" in texture space (the shader rotates per direction)
        for x in range(0, TS, 64):
            d.line([(x + 8, y + 26), (x + 32, y + 6), (x + 56, y + 26)], fill=(200, 255, 250, 150), width=6)
    return img


def rubble_tex():
    img = flat_noise("#6b625a", 81, 6, 90)
    d = ImageDraw.Draw(img)
    rnd = random.Random(82)
    for _ in range(26):
        x, y, r = rnd.randint(0, TS), rnd.randint(0, TS), rnd.randint(14, 36)
        c = G.mix("#8a8178", "#4a433e", rnd.random())
        d.ellipse([x - r, y - r * 0.8, x + r, y + r * 0.8], fill=c, outline=G.rgb("#2a2622"), width=4)
    return img


def rock_tex(th):
    b = G.THEMES[th]["boulder"]
    img = flat_noise(b[1], 91 + len(th), 6, 110)
    d = ImageDraw.Draw(img)
    rnd = random.Random(92)
    for _ in range(6):
        x, y = rnd.randint(0, TS), rnd.randint(0, TS)
        pts = [(x, y)]
        for i in range(5):
            x += rnd.randint(-30, 30)
            y += rnd.randint(-30, 30)
            pts.append((x, y))
        d.line(pts, fill=G.rgb(b[2]), width=5)
    d.arc([TS * 0.3, TS * 0.3, TS * 0.7, TS * 0.7], 30, 320, fill=G.rgb(b[2]), width=8)
    return img


def wood_tex(base="#7a4a22"):
    img = Image.new("RGBA", (TS, TS), G.rgb(base))
    d = ImageDraw.Draw(img)
    rnd = random.Random(101)
    for i in range(0, TS, 64):
        d.rectangle([0, i, TS, i + 60], fill=G.mix(base, "#3f2410", rnd.random() * 0.3))
        for k in range(8):
            yy = i + 6 + k * 7
            d.line([(0, yy + rnd.randint(-2, 2)), (TS, yy + rnd.randint(-2, 2))], fill=G.mix(base, "#2a160a", 0.35), width=2)
        d.line([(0, i + 61), (TS, i + 61)], fill=G.rgb("#24130a"), width=4)
    img.alpha_composite(G.noise_layer(TS, 8, 102, 50))
    return img


def fabric_tex():
    img = Image.new("RGBA", (128, 128), (255, 255, 255, 255))
    d = ImageDraw.Draw(img)
    for i in range(0, 128, 4):
        d.line([(i, 0), (i, 128)], fill=(235, 235, 235, 255), width=1)
        d.line([(0, i), (128, i)], fill=(225, 225, 225, 255), width=1)
    img.alpha_composite(G.noise_layer(128, 8, 111, 40))
    return img


def glyph_tex():
    """checkpoint rune ring (white, tinted in-engine)."""
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([16, 16, S - 16, S - 16], outline=(255, 255, 255, 255), width=10)
    d.ellipse([46, 46, S - 46, S - 46], outline=(255, 255, 255, 200), width=5)
    for k in range(8):
        a = k * math.tau / 8
        x, y = S / 2 + math.cos(a) * 96, S / 2 + math.sin(a) * 96
        d.polygon([(x, y - 10), (x + 8, y), (x, y + 10), (x - 8, y)], fill=(255, 255, 255, 255))
    d.polygon([(S / 2, 80), (S / 2 + 22, S / 2), (S / 2, S - 80), (S / 2 - 22, S / 2)], fill=(255, 255, 255, 255))
    return img.filter(ImageFilter.GaussianBlur(0.6))


def soft_dot(size=128, col=(255, 255, 255)):
    img = Image.new("RGBA", (size, size), col + (0,))
    a = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(a)
    for r in range(size // 2, 0, -1):
        v = int(255 * (1 - r / (size / 2)) ** 1.6)
        d.ellipse([size / 2 - r, size / 2 - r, size / 2 + r, size / 2 + r], fill=v)
    img.putalpha(a)
    return img


def ray_tex():
    W, H = 64, 256
    img = Image.new("RGBA", (W, H), (255, 240, 200, 0))
    a = Image.new("L", (W, H), 0)
    for y in range(H):
        for x in range(W):
            fx = 1 - abs(x - W / 2) / (W / 2)
            fy = (1 - y / H)
            a.putpixel((x, y), int(255 * max(0, fx) ** 2 * fy ** 1.2))
    img.putalpha(a)
    return img


# --------------------------------------------------------------- UI (landscape v2)

def ring(size, width, col, fill=None, inner=None):
    S = size * 4
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if fill:
        d.ellipse([0, 0, S - 1, S - 1], fill=fill)
    d.ellipse([width * 2, width * 2, S - width * 2, S - width * 2], outline=col, width=width * 4)
    if inner:
        inner(d, S)
    return img.resize((size, size), Image.LANCZOS)


def joystick_base():
    def deco(d, S):
        c = S / 2
        for k in range(4):
            a = k * math.pi / 2
            x, y = c + math.cos(a) * S * 0.38, c + math.sin(a) * S * 0.38
            pts = []
            for j in range(3):
                b = a + j * math.tau / 3
                pts.append((x + math.cos(b) * S * 0.045, y + math.sin(b) * S * 0.045))
            d.polygon(pts, fill=(242, 222, 170, 210))
        d.ellipse([c - S * 0.22, c - S * 0.22, c + S * 0.22, c + S * 0.22], outline=(242, 222, 170, 60), width=8)
    return ring(256, 6, (226, 176, 74, 230), fill=(12, 20, 16, 120), inner=deco)


def joystick_knob():
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([20, 34, S - 20, S - 6], fill=(0, 0, 0, 90))
    d.ellipse([20, 20, S - 20, S - 20], fill=G.rgb("#e2b04a"))
    d.ellipse([44, 40, S - 44, S - 60], fill=G.rgb("#f2cc6a"))
    d.ellipse([90, 70, S - 160, S - 220], fill=(255, 245, 210, 140))
    d.ellipse([20, 20, S - 20, S - 20], outline=G.rgb("#8a5a12"), width=14)
    img = img.filter(ImageFilter.GaussianBlur(1))
    return img.resize((160, 160), Image.LANCZOS)


def action_icon(kind):
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([10, 10, S - 10, S - 10], fill=(14, 22, 18, 200))
    d.ellipse([18, 18, S - 18, S - 18], outline=G.rgb("#e2b04a"), width=18)
    c = S / 2
    gold = G.rgb("#f2d08a")
    if kind == "open":   # chest lid lifting
        d.rounded_rectangle([140, 270, 372, 380], radius=18, fill=gold)
        d.polygon([(130, 250), (382, 250), (352, 170), (160, 170)], fill=gold)
        d.rectangle([236, 250, 276, 300], fill=(14, 22, 18, 255))
        for k in range(5):
            a = -math.pi / 2 + (k - 2) * 0.35
            d.line([(c + math.cos(a) * 110, 160 + math.sin(a) * 40), (c + math.cos(a) * 170, 150 + math.sin(a) * 90)], fill=gold, width=12)
    elif kind == "checkpoint":  # circular arrow
        d.arc([130, 130, 382, 382], 40, 320, fill=gold, width=34)
        d.polygon([(370, 160), (400, 270), (300, 230)], fill=gold)
        d.polygon([(c, 210), (c + 26, c), (c, 302), (c - 26, c)], fill=gold)
    elif kind == "map":
        pts = [(130, 160), (210, 130), (300, 160), (382, 130), (382, 352), (300, 382), (210, 352), (130, 382)]
        d.polygon(pts, outline=gold, width=20)
        d.line([(210, 130), (210, 352)], fill=gold, width=14)
        d.line([(300, 160), (300, 382)], fill=gold, width=14)
    elif kind == "pause":
        d.rounded_rectangle([170, 150, 228, 362], radius=14, fill=gold)
        d.rounded_rectangle([284, 150, 342, 362], radius=14, fill=gold)
    elif kind == "interact":
        d.ellipse([c - 70, c - 70, c + 70, c + 70], outline=gold, width=26)
        d.ellipse([c - 18, c - 18, c + 18, c + 18], fill=gold)
    elif kind == "skip":
        d.polygon([(170, 150), (290, c), (170, 362)], fill=gold)
        d.polygon([(270, 150), (390, c), (270, 362)], fill=gold)
    return img.resize((160, 160), Image.LANCZOS)


def relic_icon(kind, col):
    S = 512
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([60, 60, S - 60, S - 60], fill=G.rgb(col, 110))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(40)))
    c = S / 2
    if kind == 0:   # idol mask
        d.ellipse([150, 110, 362, 380], fill=G.rgb(col))
        d.ellipse([200, 200, 240, 240], fill=(20, 16, 10, 255))
        d.ellipse([272, 200, 312, 240], fill=(20, 16, 10, 255))
        d.rectangle([230, 300, 282, 316], fill=(20, 16, 10, 255))
    elif kind == 1:  # crown
        d.polygon([(130, 340), (150, 170), (210, 260), (256, 140), (302, 260), (362, 170), (382, 340)], fill=G.rgb(col))
        d.ellipse([240, 280, 272, 312], fill=G.rgb("#ff4d5e"))
    elif kind == 2:  # snow lotus
        for k in range(8):
            a = k * math.tau / 8
            d.ellipse([c + math.cos(a) * 80 - 50, c + math.sin(a) * 80 - 50, c + math.cos(a) * 80 + 50, c + math.sin(a) * 80 + 50], fill=G.rgb(col))
        d.ellipse([c - 50, c - 50, c + 50, c + 50], fill=(255, 255, 255, 255))
    elif kind == 3:  # scarab
        d.ellipse([170, 150, 342, 380], fill=G.rgb(col))
        d.line([(256, 150), (256, 380)], fill=(30, 20, 10, 255), width=10)
        for s in (-1, 1):
            for k in range(3):
                d.line([(256 + s * 80, 220 + k * 50), (256 + s * 140, 200 + k * 60)], fill=G.rgb(col), width=14)
    elif kind == 4:  # ember heart
        d.ellipse([140, 150, 262, 272], fill=G.rgb(col))
        d.ellipse([250, 150, 372, 272], fill=G.rgb(col))
        d.polygon([(146, 230), (366, 230), (256, 390)], fill=G.rgb(col))
    else:            # pearl shell
        d.pieslice([120, 150, 392, 420], 180, 360, fill=G.rgb(col))
        for k in range(6):
            a = math.pi + k * math.pi / 5
            d.line([(c, 285), (c + math.cos(a) * 130, 285 + math.sin(a) * 130)], fill=(30, 60, 60, 255), width=8)
        d.ellipse([226, 250, 286, 310], fill=(255, 255, 255, 255))
    d2 = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return img.resize((128, 128), Image.LANCZOS)


def world_map():
    """Illustrated adventure map, 2400x1200. Region layout must match
    WORLD_REGIONS in scenes/ui/world_map.gd (centres in map pixels)."""
    W, H = 2400, 1200
    img = Image.new("RGBA", (W, H), G.rgb("#e6d3a6"))
    img.alpha_composite(G.noise_layer(W, 40, 201, 70, (120, 80, 30)))
    img.alpha_composite(G.noise_layer(W, 8, 202, 30, (90, 60, 20)))
    d = ImageDraw.Draw(img)
    rnd = random.Random(203)
    # sea along the bottom-right
    sea = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sea)
    sd.polygon([(1650, H), (1750, 900), (1950, 820), (2200, 760), (W, 700), (W, H)], fill=(60, 130, 150, 230))
    sea = sea.filter(ImageFilter.GaussianBlur(6))
    img.alpha_composite(sea)
    for i in range(30):
        x, y = rnd.randint(1800, W - 40), rnd.randint(820, H - 30)
        d.arc([x, y, x + 40, y + 16], 200, 340, fill=(220, 245, 245, 200), width=3)

    def blob(cx, cy, rx, ry, col, n=18, seed=0):
        r2 = random.Random(seed)
        pts = []
        for k in range(n):
            a = k * math.tau / n
            f = 0.8 + r2.random() * 0.35
            pts.append((cx + math.cos(a) * rx * f, cy + math.sin(a) * ry * f))
        lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(lay).polygon(pts, fill=col)
        img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(14)))
    # regions (centres must match world_map.gd)
    blob(330, 820, 330, 260, (70, 120, 60, 170), seed=1)     # jungle
    blob(720, 380, 300, 240, (120, 120, 110, 150), seed=2)   # castle highlands
    blob(1160, 230, 330, 200, (235, 245, 250, 220), seed=3)  # frost peaks
    blob(1330, 760, 330, 240, (220, 180, 110, 180), seed=4)  # desert
    blob(1830, 360, 300, 240, (90, 50, 40, 170), seed=5)     # volcano
    blob(2120, 960, 260, 200, (40, 110, 130, 190), seed=6)   # abyss
    # jungle trees
    for _ in range(120):
        x, y = rnd.randint(80, 600), rnd.randint(640, 1060)
        r = rnd.randint(14, 26)
        d.ellipse([x - r, y - r, x + r, y + r], fill=G.mix("#2d5a2a", "#4f8a3a", rnd.random()))
    # temple
    for i in range(4):
        d.rectangle([300 - 70 + i * 16, 820 - i * 30, 300 + 70 - i * 16, 820 - i * 30 + 30], fill=G.rgb("#b9a674"), outline=G.rgb("#5d5036"), width=3)
    # castle highlands: hills + keep
    for _ in range(18):
        x, y = rnd.randint(470, 980), rnd.randint(240, 560)
        d.polygon([(x - 60, y + 40), (x, y - 40), (x + 60, y + 40)], fill=G.mix("#6f7a5a", "#8a8f7a", rnd.random()))
    d.rectangle([690, 300, 760, 400], fill=G.rgb("#8f8b82"), outline=G.rgb("#3a3936"), width=4)
    for k in range(4):
        d.rectangle([690 + k * 20, 286, 700 + k * 20, 300], fill=G.rgb("#8f8b82"))
    d.polygon([(760, 330), (790, 260), (820, 330)], fill=G.rgb("#7a2a2a"))
    d.rectangle([764, 330, 816, 400], fill=G.rgb("#8f8b82"), outline=G.rgb("#3a3936"), width=4)
    # frost peaks
    for _ in range(22):
        x, y = rnd.randint(880, 1460), rnd.randint(110, 360)
        s = rnd.randint(40, 90)
        d.polygon([(x - s, y + s), (x, y - s), (x + s, y + s)], fill=G.rgb("#9fb9d0"), outline=G.rgb("#4a627b"), width=3)
        d.polygon([(x - s * 0.35, y - s * 0.3), (x, y - s), (x + s * 0.35, y - s * 0.3)], fill=(255, 255, 255, 255))
    # desert dunes + pyramid
    for _ in range(26):
        x, y = rnd.randint(1050, 1620), rnd.randint(580, 960)
        d.arc([x - 80, y - 20, x + 80, y + 40], 200, 340, fill=G.rgb("#a8824a"), width=5)
    d.polygon([(1260, 820), (1340, 700), (1420, 820)], fill=G.rgb("#d9b77c"), outline=G.rgb("#86663a"), width=4)
    # volcano
    d.polygon([(1700, 470), (1800, 260), (1860, 260), (1960, 470)], fill=G.rgb("#4a3a34"), outline=G.rgb("#2a2321"), width=5)
    d.polygon([(1800, 262), (1830, 330), (1860, 262)], fill=G.rgb("#ff7a2a"))
    for k in range(5):
        d.line([(1830, 262), (1830 + (k - 2) * 26, 300 + k * 20)], fill=G.rgb("#ff8a3d"), width=6)
    # abyss ruins under water
    for k in range(5):
        x = 2040 + k * 36
        d.rectangle([x, 930 - (k % 3) * 20, x + 18, 1000], fill=(160, 210, 210, 200))
    # compass rose
    cx, cy = 2230, 170
    d.ellipse([cx - 90, cy - 90, cx + 90, cy + 90], outline=G.rgb("#5d4020"), width=6)
    d.polygon([(cx, cy - 110), (cx + 18, cy), (cx, cy + 110), (cx - 18, cy)], fill=G.rgb("#5d4020"))
    d.polygon([(cx - 110, cy), (cx, cy - 18), (cx + 110, cy), (cx, cy + 18)], fill=G.rgb("#8a6a3a"))
    # border
    d.rectangle([12, 12, W - 12, H - 12], outline=G.rgb("#5d4020"), width=10)
    d.rectangle([30, 30, W - 30, H - 30], outline=G.rgb("#8a6a3a"), width=4)
    vign = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vign)
    for i in range(40):
        vd.rectangle([i * 6, i * 6, W - i * 6, H - i * 6], outline=(60, 35, 10, 6))
    img.alpha_composite(vign)
    return img.convert("RGB")


def lobby_backdrop():
    """Distant painted temple skyline used behind the 3D lobby stage."""
    W, H = 1600, 900
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=G.mix("#21372c", "#0a1410", t))
    rnd = random.Random(301)
    for (cx, base, hgt, col) in [(260, 760, 420, "#183a2b"), (1340, 760, 460, "#183a2b"), (800, 720, 560, "#1e4633")]:
        w = hgt * 0.45
        for i in range(6):
            yy = base - i * hgt / 6
            ww = w * (1 - i / 7)
            d.rectangle([cx - ww / 2, yy - hgt / 6, cx + ww / 2, yy], fill=G.rgb(col))
        d.polygon([(cx - 30, base - hgt), (cx, base - hgt - 80), (cx + 30, base - hgt)], fill=G.rgb(col))
    for layer, col in enumerate(["#12301f", "#0d2416", "#08170e"]):
        for _ in range(36):
            x = rnd.randint(-60, W + 60)
            y = [700, 780, 860][layer] + rnd.randint(-40, 40)
            r = rnd.randint(80, 170)
            d.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=G.rgb(col))
    rays = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    for i in range(6):
        x = 300 + i * 180
        rd.polygon([(x, 0), (x + 70, 0), (x + 320, H * 0.85), (x + 160, H * 0.85)], fill=(255, 230, 160, 20))
    img.alpha_composite(rays.filter(ImageFilter.GaussianBlur(18)))
    return img.convert("RGB")


def marker(kind):
    """Colour-blind markers: shape + letter, white (tinted in-engine)."""
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2
    ol = (20, 16, 12, 255)
    if kind == "diamond":
        pts = [(c, 20), (S - 30, c), (c, S - 20), (30, c)]
    elif kind == "red":
        pts = [(c, 22), (S - 22, S - 40), (22, S - 40)]
    elif kind == "gold":
        pts = [(36, 36), (S - 36, 36), (S - 36, S - 36), (36, S - 36)]
    else:
        pts = [(c + math.cos(a) * 110, c + math.sin(a) * 110) for a in [k * math.tau / 6 for k in range(6)]]
    d.polygon(pts, fill=(255, 255, 255, 255), outline=ol, width=14)
    letter = {"diamond": "D", "red": "R", "gold": "G", "silver": "S"}[kind]
    try:
        f = ImageFont.truetype(os.path.join(G.FONTS, "Nunito.ttf"), 120)
    except Exception:
        f = ImageFont.load_default()
    tw = d.textlength(letter, font=f)
    d.text((c - tw / 2, c - 78 + (14 if kind == "red" else 0)), letter, font=f, fill=ol)
    return img.resize((96, 96), Image.LANCZOS)


def heart_icon():
    S = 256
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([20, 20, S - 20, S - 20], fill=(255, 120, 140, 120))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(24)))
    d.ellipse([56, 64, 132, 140], fill=G.rgb("#ff5a6e"))
    d.ellipse([124, 64, 200, 140], fill=G.rgb("#ff5a6e"))
    d.polygon([(60, 116), (196, 116), (128, 204)], fill=G.rgb("#ff5a6e"))
    d.ellipse([80, 80, 110, 104], fill=(255, 220, 225, 220))
    return img.resize((128, 128), Image.LANCZOS)


def main():
    for th in THEMES:
        for i in range(4):
            save(big(G.floor_tile, th, 100 + i), "tex3d", th, f"floor_{i}.png")
            save(big(G.wall_tile, th, 200 + i, False), "tex3d", th, f"wall_top_{i}.png")
        for i in range(2):
            save(side_tile(th, 300 + i), "tex3d", th, f"wall_side_{i}.png")
        save(rock_tex(th), "tex3d", th, "rock.png")
    save(ice_tex(), "tex3d", "common", "ice.png")
    save(sand_tex(), "tex3d", "common", "quicksand.png")
    save(magma_tex(), "tex3d", "common", "magma.png")
    save(vent_tex(), "tex3d", "common", "vent.png")
    save(water_tex(), "tex3d", "common", "current.png")
    save(rubble_tex(), "tex3d", "common", "rubble.png")
    save(wood_tex(), "tex3d", "common", "wood.png")
    save(wood_tex("#4a3a6a"), "tex3d", "common", "wood_secret.png")
    save(fabric_tex(), "tex3d", "common", "fabric.png")
    save(glyph_tex(), "tex3d", "common", "glyph.png")
    save(soft_dot(), "tex3d", "common", "soft_dot.png")
    save(ray_tex(), "tex3d", "common", "ray.png")
    save(joystick_base(), "ui2", "joy_base.png")
    save(joystick_knob(), "ui2", "joy_knob.png")
    for k in ("open", "checkpoint", "map", "pause", "interact", "skip"):
        save(action_icon(k), "ui2", f"act_{k}.png")
    cols = ["#d9b23a", "#e0c070", "#d8f0ff", "#3fb08a", "#ff6a3a", "#f2d0c0"]
    for k in range(6):
        save(relic_icon(k, cols[k]), "ui2", f"relic_{k}.png")
    for k in ("diamond", "red", "gold", "silver"):
        save(marker(k), "tex3d", "common", f"marker_{k}.png")
    save(heart_icon(), "ui2", "heart.png")
    save(world_map(), "ui2", "world_map.jpg")
    save(lobby_backdrop(), "ui2", "lobby_bg.jpg")
    print("tex3d done")


if __name__ == "__main__":
    main()
