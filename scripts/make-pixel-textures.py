"""Author the HD pixel Destiny texture pack for Wildforge (see docs/hd-pixel-style.md).

Seeded and deterministic: every run produces byte-identical PNGs. Textures are
authored at their true pixel size with hard edges (no anti-aliasing), one ordered
Bayer 4x4 dither style per surface, and ramps hue-shifted cool-in-shadow /
warm-in-highlight from the master palette. Output: native/assets/pixeldestiny/
plus a contact sheet (pd-sheet.png) for visual review.
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "native" / "assets" / "pixeldestiny"
OUT.mkdir(parents=True, exist_ok=True)

FAMILIES = {
    "void": ["0b0b16", "16182b", "232742", "354066", "4d5b8c"],
    "steel": ["101826", "1d2c40", "2f4560", "4a6584", "7392b0"],
    "teal": ["0e2f33", "14545c", "1f8a94", "3fc4cc", "8aeef0"],
    "gold": ["3a2410", "7a4a16", "c47f24", "f2b23e", "ffe08a"],
    "ember": ["331109", "6b2410", "b04517", "e87a2e", "ffc069"],
    "crimson": ["2a0a12", "5c1626", "99243c", "d8455c", "ff8a94"],
    "verdant": ["0f2416", "1d4a2a", "357a44", "5cae62", "a3dd8f"],
    "violet": ["1a0f2e", "33205c", "553a8c", "7f5fbd", "b79ae0"],
    "bone": ["26262e", "4a4a55", "808090", "c2c4d2", "f2f4fa"],
}
NEUTRAL = ["14141c", "3c3c48", "6c6c7a", "a8a8b4", "e4e4ec"]
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(fam, t):
    steps = FAMILIES[fam]
    return [rgb(c) for c in steps], steps


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def dithered(steps, t, x, y):
    """Ordered-dither pick between two adjacent ramp steps."""
    pos = max(0.0, min(0.9999, t)) * (len(steps) - 1)
    i = int(pos)
    frac = pos - i
    thresh = (BAYER[y % 4][x % 4] + 0.5) / 16.0
    idx = i if frac < thresh else min(i + 1, len(steps) - 1)
    return rgb(steps[idx])


def noise_grid(seed, size, cells):
    rng = random.Random(seed)
    grid = [[rng.random() for _ in range(cells + 1)] for _ in range(cells + 1)]
    return grid


def sample(grid, x, y, size, cells):
    gx = x / size * cells
    gy = y / size * cells
    x0, y0 = int(gx), int(gy)
    fx, fy = gx - x0, gy - y0
    x1, y1 = min(x0 + 1, cells), min(y0 + 1, cells)
    a = grid[y0][x0] * (1 - fx) + grid[y0][x1] * fx
    b = grid[y1][x0] * (1 - fx) + grid[y1][x1] * fx
    return a * (1 - fy) + b * fy


def selout_top_left(img, step_delta=1):
    """Hard-edged light from top-left: a pixel lighter than its left/up
    neighbour gets one ramp step brighter (selective outline, not pillow)."""
    px = img.load()
    w, h = img.size
    base = [[lum(px[x, y]) for x in range(w)] for y in range(h)]
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            lift = False
            if x > 0 and px[x - 1, y][3] > 0 and base[x - 1][y] < base[x][y] - 18:
                lift = True
            if y > 0 and px[x, y - 1][3] > 0 and base[x][y - 1] < base[x][y] - 18:
                lift = True
            if lift:
                r, g, b, a = px[x, y]
                px[x, y] = (min(255, r + 26), min(255, g + 26), min(255, b + 24), a)


def new_img(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def make_grass(fam="verdant", tuft_fam=None, blossom_fam="gold", seed=21):
    """Ground grain: dithered ramp, chunky 2px tufts, sparse Light blossoms.
    Defaults reproduce the original Clover Woods grain byte-for-byte."""
    size = 64
    img = new_img(size, size)
    steps = FAMILIES[fam]
    tufts = FAMILIES[tuft_fam or fam]
    n1 = noise_grid(seed - 10, size, 8)   # seed 21 (default) keeps 11/12
    n2 = noise_grid(seed - 9, size, 16)
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = 0.35 + 0.35 * sample(n1, x, y, size, 8) + 0.2 * sample(n2, x, y, size, 16)
            px[x, y] = dithered(steps, t, x, y) + (255,)
    rng = random.Random(seed)
    for _ in range(240):  # chunky tufts: 2px wide, hard edges
        x = rng.randrange(1, size - 2)
        y = rng.randrange(3, size - 1)
        hgt = rng.randrange(2, 5)
        for dy in range(hgt):
            px[x, y - dy] = rgb(tufts[3]) + (255,)
        px[x, y - hgt] = rgb(tufts[4]) + (255,)
        px[x - 1, y] = rgb(tufts[2]) + (255,)
        px[x - 1, y - 1] = rgb(tufts[3]) + (255,)
    for _ in range(26):  # sparse Light blossoms
        x = rng.randrange(size)
        y = rng.randrange(size)
        px[x, y] = rgb(FAMILIES[blossom_fam][3]) + (255,)
    selout_top_left(img)
    return img


def make_rock(fam="steel", dark_fam="void", seed=31):
    """Rock face: dithered ramp, bright chip cells, hard single-pixel cracks.
    Defaults reproduce the original steel/void rock byte-for-byte."""
    size = 64
    img = new_img(size, size)
    steps = FAMILIES[fam]
    dark = FAMILIES[dark_fam]
    n1 = noise_grid(seed, size, 11)
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = 0.30 + 0.55 * sample(n1, x, y, size, 11)
            if sample(n1, x, y, size, 11) > 0.68:
                px[x, y] = rgb(steps[3]) + (255,)
            else:
                px[x, y] = dithered(steps, t, x, y) + (255,)
    rng = random.Random(seed + 1)         # seed 31 (default) keeps 32
    for _ in range(6):  # hard cracks
        x, y = rng.randrange(size), rng.randrange(size)
        for _s in range(34):
            px[x, y] = rgb(dark[0]) + (255,)
            x = (x + rng.choice([-1, 0, 1])) % size
            y = (y + rng.choice([0, 1])) % size
    selout_top_left(img)
    return img


# Task-6 sweep: one authored surface pair per realm, palette-matched to the
# biome the player walks in. Index 7 is the Red Moon arena (biome -1).
BIOME_SURFACES = [
    ("steel", "void", "verdant", "verdant", "gold"),      # 0 Clover Woods
    ("void", "teal", "teal", "teal", "violet"),           # 1 Puffcap Marsh
    ("bone", "steel", "bone", "bone", "violet"),          # 2 Moon Craters
    ("steel", "bone", "bone", "teal", "gold"),            # 3 Cloudwilds
    ("void", "ember", "ember", "ember", "gold"),          # 4 Candy Hell
    ("steel", "void", "void", "teal", "gold"),            # 5 Starfall Space
    ("ember", "steel", "gold", "gold", "verdant"),        # 6 Junkyard Planet
    ("void", "crimson", "crimson", "crimson", "ember"),   # 7 The Red Moon
]


def make_biome_surfaces():
    images = []
    for i, (rock_fam, rock_dark, grass_fam, tuft_fam, blossom_fam) in enumerate(BIOME_SURFACES):
        images.append((f"pd_rock_{i}", make_rock(rock_fam, rock_dark, 31 + i * 5)))
        images.append((f"pd_grass_{i}", make_grass(grass_fam, tuft_fam, blossom_fam, 21 + i * 7)))
    return images


def make_metal():
    size = 64
    img = new_img(size, size)
    steps = FAMILIES["steel"]
    gold = FAMILIES["gold"]
    px = img.load()
    for y in range(size):
        for x in range(size):
            px_, py_ = x % 32, y % 32
            if px_ == 0 or py_ == 0:
                px[x, y] = rgb(FAMILIES["void"][0]) + (255,)
                continue
            if 14 <= py_ <= 17:  # gold trim band
                row = {14: 4, 15: 3, 16: 3, 17: 1}[py_]
                px[x, y] = rgb(gold[row]) + (255,)
                continue
            t = 0.30 + 0.45 * (py_ / 31.0) + 0.12 * ((x * 7 + y * 3) % 5) / 4.0
            px[x, y] = dithered(steps, t, x, y) + (255,)
    for cy in (5, 26):
        for cx in (5, 26):
            for oy in (0, 32):
                for ox in (0, 32):
                    x, y = cx + ox, cy + oy
                    if y < size:
                        px[x, y] = rgb(steps[4]) + (255,)
                        px[x + 1, y] = rgb(FAMILIES["void"][1]) + (255,)
                        px[x, y + 1] = rgb(FAMILIES["void"][1]) + (255,)
    return img


def make_foliage():
    size = 64
    img = new_img(size, size)
    steps = FAMILIES["verdant"]
    px = img.load()
    rng = random.Random(41)
    for _ in range(34):
        cx, cy = rng.randrange(8, size - 8), rng.randrange(8, size - 8)
        r = rng.randrange(3, 6)
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if 0 <= x < size and 0 <= y < size and (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    d = (x - cx) + (y - cy)
                    step = 4 if d < -r * 0.4 else (1 if d > r * 0.5 else 3)
                    px[x, y] = rgb(steps[step]) + (255,)
    return img


def make_sky():
    w, h = 16, 96
    img = new_img(w, h)
    stops = [(0.0, "void", 0), (0.35, "void", 2), (0.62, "teal", 1), (0.82, "gold", 2), (1.0, "gold", 4)]
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        for i in range(len(stops) - 1):
            t0, f0, s0 = stops[i]
            t1, f1, s1 = stops[i + 1]
            if t <= t1 or i == len(stops) - 2:
                frac = (t - t0) / max(1e-6, (t1 - t0))
                ca, cb = rgb(FAMILIES[f0][s0]), rgb(FAMILIES[f1][s1])
                for x in range(w):
                    thresh = (BAYER[y % 4][x % 4] + 0.5) / 16.0
                    c = ca if frac < thresh else cb
                    px[x, y] = c + (255,)
                break
    return img


def make_orb():
    size = 32
    c = size // 2
    img = new_img(size, size)
    px = img.load()
    gold = FAMILIES["gold"]
    for y in range(size):
        for x in range(size):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            if d > 15:
                continue
            if d <= 4:
                col = rgb(FAMILIES["bone"][4])
            elif d <= 7:
                col = rgb(gold[4])
            elif d <= 11:
                col = dithered(gold, 0.72, x, y)
            else:
                col = dithered(gold, 0.52, x, y)
            px[x, y] = col + (255,)
    return img


def make_armor():
    size = 64
    img = new_img(size, size)
    bone = FAMILIES["bone"]
    steel = FAMILIES["steel"]
    gold = FAMILIES["gold"]
    px = img.load()
    for y in range(size):
        for x in range(size):
            edge = min(x, y, size - 1 - x, size - 1 - y)
            if edge == 0:  # hard bevel: lit top-left, shaded bottom-right
                col = rgb(bone[4] if x + y < size else bone[1])
            elif edge == 1:
                col = rgb(bone[3] if x + y < size else bone[2])
            else:
                t = 0.55 + 0.2 * ((x * 3 + y * 5) % 7) / 6.0
                col = dithered(bone, t, x, y)
            px[x, y] = col + (255,)
    for y in range(4, size - 4):  # glowing Light line down the chest plate
        px[31, y] = rgb(gold[3]) + (255,)
        px[32, y] = rgb(gold[4]) + (255,)
    rng = random.Random(51)
    for _ in range(18):  # hard scratches
        x, y = rng.randrange(6, size - 6), rng.randrange(6, size - 6)
        for _s in range(rng.randrange(3, 8)):
            px[x, y] = rgb(steel[2]) + (255,)
            x += 1
    selout_top_left(img)
    return img


def make_veil():
    """Radial teal Light-veil for the portal disc: bright core, dithered rings,
    binary-dithered transparent edge (hard pixels, no AA)."""
    size = 32
    c = size // 2
    img = new_img(size, size)
    px = img.load()
    teal = FAMILIES["teal"]
    for y in range(size):
        for x in range(size):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            if d > 15:
                continue
            if d > 13 and BAYER[y % 4][x % 4] < 8:
                continue
            if d <= 3:
                col = rgb(FAMILIES["bone"][4])
            elif d <= 6:
                col = rgb(teal[4])
            else:
                col = dithered(teal, 0.85 - d / 15.0 * 0.7, x, y)
            px[x, y] = col + (255,)
    return img


def make_ember():
    size = 32
    c = size // 2
    img = new_img(size, size)
    px = img.load()
    ember = FAMILIES["ember"]
    for y in range(size):
        for x in range(size):
            d = ((x - c) ** 2 + (y - c) ** 2) ** 0.5
            if d > 14:
                continue
            if d > 12 and BAYER[y % 4][x % 4] < 8:
                continue  # binary dithered transparency edge, no AA
            if d <= 4:
                col = rgb(FAMILIES["bone"][4])
            else:
                col = dithered(ember, 1.0 - d / 14.0, x, y)
            px[x, y] = col + (255,)
    return img


def contact_sheet(images, cols=4):
    zoom = 3
    cell = 64 * zoom + 8
    rows = (len(images) + cols - 1) // cols
    w = cols * cell + 8
    h = rows * cell + 8 + 9 * 5 * 10 + 40
    sheet = Image.new("RGBA", (w, h), (10, 10, 18, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (name, img) in enumerate(images):
        cx = 8 + (i % cols) * cell
        cy = 8 + (i // cols) * cell
        big = img.resize((img.width * zoom, img.height * zoom), Image.NEAREST)
        sheet.paste(big, (cx, cy), big)
        draw.text((cx, cy + img.height * zoom + 2), name, fill=(228, 228, 236, 255))
    y0 = rows * cell + 12
    draw.text((8, y0 - 2), "master palette", fill=(228, 228, 236, 255))
    y = y0 + 12
    for fam, steps in FAMILIES.items():
        for i, hexv in enumerate(steps):
            draw.rectangle([8 + i * 22, y, 8 + i * 22 + 20, y + 8], fill=rgb(hexv))
        draw.text((8 + 5 * 22 + 6, y), fam, fill=(168, 168, 180, 255))
        y += 10
    for i, hexv in enumerate(NEUTRAL):
        draw.rectangle([8 + i * 22, y, 8 + i * 22 + 20, y + 8], fill=rgb(hexv))
    draw.text((8 + 5 * 22 + 6, y), "neutral", fill=(168, 168, 180, 255))
    return sheet


def main():
    images = [
        ("pd_grass", make_grass()),
        ("pd_rock", make_rock()),
        ("pd_metal", make_metal()),
        ("pd_foliage", make_foliage()),
        ("pd_sky", make_sky()),
        ("pd_orb", make_orb()),
        ("pd_veil", make_veil()),
        ("pd_armor", make_armor()),
        ("pd_ember", make_ember()),
    ]
    for name, img in images:
        img.save(OUT / f"{name}.png")
    contact_sheet(images).save(OUT / "pd-sheet.png")
    biome_images = make_biome_surfaces()
    for name, img in biome_images:
        img.save(OUT / f"{name}.png")
    contact_sheet(biome_images, cols=2).save(OUT / "pd-biome-sheet.png")
    print("wrote", len(images) + len(biome_images), "textures + 2 sheets to", OUT)


if __name__ == "__main__":
    main()