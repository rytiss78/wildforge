"""Author the HD-pixel weapon icon pack (PLAN-hd-pixel.md, HUD icon pass).

One 64x64 icon per weapon key on a 16x16 logical grid (4 px blocks), hard
edges, palette from docs/hd-pixel-style.md. Symbols stay readable at the 34-80
px the HUD shows them. Originals in assets/illustrated are untouched.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "native/assets/pixelicons"
OUT.mkdir(parents=True, exist_ok=True)

VOID = "#0b0b16"
STEEL_D = "#1d2c40"
STEEL = "#2f4560"
STEEL_L = "#4a6584"
BONE = "#c2c4d2"
GOLD = "#f2b23e"
GOLD_D = "#c47f24"
TEAL = "#3fc4cc"
EMBER = "#e87a2e"
EMBER_D = "#b04517"
CRIMSON = "#d8455c"
VERDANT = "#5cae62"
VIOLET = "#7f5fbd"
WHITE = "#f2f4fa"

KEYS = """blackhole blood-pump bomb boomerang bottle-barrage bottle-rockets bubble button-barrage
chilli-sprayer comet-cracker confetti-cannon cork-launcher dice disc ember-lantern fire-trail
fire-turret flame flowers foam-party fork-lightning frost-cleaver frost-trail ghost gravity
grudge-blade gun hail-hose halo harpoon heal-turret hero-blade horn horseshoe-hook ice inferno
katana kazoo-chorus knitting-needles lightning lightning-turret marble-mine marble-rain meteor
needle-driver ninja-shuriken orbit-lids pebble-blunderbuss pepper-sentry pizza-wheel
pocket-black-hole poison popcorn-repeater pretzel-twister pulse-turret pumpkin-fuse rail
ricochet-ruler rocket rocket-turret saw scythe shotgun sleepy-tuba slime-soap smoke-censer
snip-knife snow-globe staple-sentry steam-iron steam-sentry supra-backfire teacup-singularity
tesla-yo-yo thunderstorm toaster-sentry tornado trident turret venom-anchor venom-candle
vinyl-spinner wasp-injector whip winter-lantern""".split()

# key -> (glyph, accent color)
FAMILY = {
    "gun": ("pistol", GOLD), "needle-driver": ("pistol", TEAL), "staple-sentry": ("pistol", BONE),
    "shotgun": ("spread", GOLD), "pebble-blunderbuss": ("spread", EMBER), "confetti-cannon": ("spread", CRIMSON),
    "flame": ("flame", EMBER), "inferno": ("flame", EMBER), "chilli-sprayer": ("flame", CRIMSON),
    "fire-trail": ("flame", EMBER_D), "ember-lantern": ("flame", GOLD), "pumpkin-fuse": ("flame", EMBER_D),
    "poison": ("drop", VERDANT), "venom-anchor": ("drop", VERDANT), "venom-candle": ("drop", VERDANT),
    "wasp-injector": ("drop", GOLD), "slime-soap": ("drop", TEAL), "blood-pump": ("drop", CRIMSON),
    "ice": ("flake", TEAL), "frost-cleaver": ("flake", TEAL), "frost-trail": ("flake", TEAL),
    "hail-hose": ("flake", WHITE), "snow-globe": ("flake", WHITE), "winter-lantern": ("flake", TEAL),
    "rail": ("bolt", TEAL), "fork-lightning": ("bolt", GOLD), "lightning": ("bolt", GOLD),
    "lightning-turret": ("bolt", GOLD), "thunderstorm": ("bolt", VIOLET), "tesla-yo-yo": ("bolt", TEAL),
    "saw": ("saw", BONE), "pizza-wheel": ("saw", GOLD), "disc": ("saw", BONE),
    "boomerang": ("saw", GOLD_D), "vinyl-spinner": ("saw", VOID), "ninja-shuriken": ("saw", STEEL_L),
    "orbit-lids": ("saw", STEEL), "marble-mine": ("saw", VIOLET),
    "rocket": ("rocket", EMBER), "rocket-turret": ("rocket", EMBER), "bottle-rockets": ("rocket", CRIMSON),
    "comet-cracker": ("rocket", GOLD), "meteor": ("rocket", EMBER_D), "marble-rain": ("rain", VIOLET),
    "ghost": ("vortex", WHITE), "pocket-black-hole": ("vortex", VIOLET), "blackhole": ("vortex", VIOLET),
    "teacup-singularity": ("vortex", BONE), "gravity": ("vortex", TEAL),
    "flowers": ("bloom", CRIMSON), "foam-party": ("bloom", WHITE), "bubble": ("bubble", TEAL),
    "popcorn-repeater": ("bubble", GOLD), "bottle-barrage": ("bottle", VERDANT),
    "button-barrage": ("bottle", GOLD), "bomb": ("bomb", VOID), "turret": ("turret", STEEL_L),
    "fire-turret": ("turret", EMBER), "heal-turret": ("turret", VERDANT), "pulse-turret": ("turret", TEAL),
    "pepper-sentry": ("turret", CRIMSON), "steam-sentry": ("turret", BONE), "toaster-sentry": ("turret", GOLD),
    "katana": ("blade", BONE), "hero-blade": ("blade", TEAL), "grudge-blade": ("blade", CRIMSON),
    "scythe": ("blade", BONE), "snip-knife": ("blade", STEEL_L), "trident": ("blade", GOLD),
    "whip": ("whip", GOLD_D), "horseshoe-hook": ("hook", GOLD), "harpoon": ("hook", STEEL_L),
    "dice": ("dice", WHITE), "halo": ("horseshoe", GOLD), "horn": ("horn", GOLD),
    "kazoo-chorus": ("horn", CRIMSON), "sleepy-tuba": ("horn", GOLD_D),
    "steam-iron": ("steam", WHITE), "smoke-censer": ("censer", VIOLET), "pretzel-twister": ("swirl", GOLD_D),
    "ricochet-ruler": ("ruler", GOLD), "supra-backfire": ("car", BONE), "knitting-needles": ("needle", TEAL),
    "tornado": ("swirl", STEEL_L), "cork-launcher": ("pistol", GOLD_D),
}


def grid(d: ImageDraw.ImageDraw, accent: str):
    d.rectangle([0, 0, 63, 63], fill=VOID)
    d.rectangle([4, 4, 59, 59], fill=STEEL_D)


def px(d, x, y, w, h, color):
    d.rectangle([x * 4, y * 4, (x + w) * 4 - 1, (y + h) * 4 - 1], fill=color)


def glyph(g, accent):
    img = Image.new("RGB", (64, 64))
    d = ImageDraw.Draw(img)
    grid(d, accent)
    if g == "pistol":
        px(d, 3, 5, 9, 3, STEEL_L); px(d, 9, 3, 3, 2, accent); px(d, 3, 8, 3, 5, STEEL); px(d, 6, 8, 2, 3, GOLD)
    elif g == "spread":
        px(d, 2, 6, 7, 3, STEEL_L)
        for i, y in enumerate((3, 6, 9)):
            px(d, 9 + i, y, 2 + i, 2, accent)
    elif g == "flame":
        px(d, 6, 3, 4, 4, accent); px(d, 5, 7, 6, 4, accent); px(d, 4, 11, 8, 2, EMBER_D); px(d, 7, 8, 2, 3, GOLD)
    elif g == "drop":
        px(d, 7, 3, 2, 3, accent); px(d, 5, 6, 6, 6, accent); px(d, 6, 8, 2, 2, WHITE)
    elif g == "flake":
        px(d, 7, 2, 2, 12, accent); px(d, 2, 7, 12, 2, accent)
        px(d, 4, 4, 2, 2, accent); px(d, 10, 4, 2, 2, accent); px(d, 4, 10, 2, 2, accent); px(d, 10, 10, 2, 2, accent)
    elif g == "bolt":
        px(d, 8, 2, 4, 5, accent); px(d, 5, 6, 6, 3, accent); px(d, 6, 9, 4, 5, accent)
    elif g == "saw":
        px(d, 4, 4, 8, 8, BONE); px(d, 6, 6, 4, 4, VOID); px(d, 2, 6, 2, 4, BONE); px(d, 12, 6, 2, 4, BONE)
        px(d, 6, 2, 4, 2, BONE); px(d, 6, 12, 4, 2, BONE); px(d, 7, 7, 2, 2, accent)
    elif g == "rocket":
        px(d, 6, 2, 4, 8, BONE); px(d, 5, 10, 6, 2, STEEL_L); px(d, 4, 12, 2, 2, accent); px(d, 10, 12, 2, 2, accent)
        px(d, 7, 4, 2, 2, CRIMSON)
    elif g == "vortex":
        px(d, 4, 4, 8, 2, accent); px(d, 4, 10, 8, 2, accent); px(d, 4, 6, 2, 4, accent); px(d, 10, 6, 2, 4, accent)
        px(d, 7, 7, 2, 2, WHITE)
    elif g == "bloom":
        px(d, 6, 2, 4, 3, accent); px(d, 6, 11, 4, 3, accent); px(d, 2, 6, 3, 4, accent); px(d, 11, 6, 3, 4, accent)
        px(d, 6, 6, 4, 4, GOLD)
    elif g == "bubble":
        px(d, 4, 4, 5, 5, accent); px(d, 9, 8, 4, 4, accent); px(d, 5, 5, 2, 2, WHITE); px(d, 10, 9, 1, 1, WHITE)
    elif g == "bottle":
        px(d, 6, 2, 4, 3, STEEL_L); px(d, 5, 5, 6, 9, accent); px(d, 6, 7, 2, 4, WHITE)
    elif g == "bomb":
        px(d, 5, 6, 7, 7, STEEL); px(d, 7, 2, 2, 3, GOLD_D); px(d, 9, 3, 2, 2, EMBER); px(d, 6, 7, 2, 2, STEEL_L)
    elif g == "turret":
        px(d, 3, 8, 10, 5, STEEL); px(d, 5, 4, 6, 4, STEEL_L); px(d, 10, 5, 4, 2, accent); px(d, 6, 9, 2, 2, GOLD)
    elif g == "blade":
        px(d, 4, 3, 3, 9, BONE); px(d, 7, 3, 2, 7, BONE); px(d, 3, 11, 8, 2, GOLD_D); px(d, 6, 2, 1, 1, WHITE)
    elif g == "whip":
        for i in range(6):
            px(d, 3 + i, 4 + (i % 2) * 2, 2, 2, accent)
        px(d, 11, 6, 2, 4, GOLD_D)
    elif g == "hook":
        px(d, 6, 2, 2, 8, STEEL_L); px(d, 4, 8, 6, 2, STEEL_L); px(d, 4, 6, 2, 2, STEEL_L); px(d, 9, 6, 2, 2, accent)
    elif g == "dice":
        px(d, 3, 3, 10, 10, WHITE)
        for x, y in ((5, 5), (9, 5), (7, 7), (5, 9), (9, 9)):
            px(d, x, y, 2, 2, VOID)
    elif g == "horseshoe":
        px(d, 4, 3, 8, 3, accent); px(d, 4, 6, 2, 6, accent); px(d, 10, 6, 2, 6, accent); px(d, 4, 10, 8, 2, GOLD_D)
    elif g == "horn":
        px(d, 3, 6, 6, 4, accent); px(d, 9, 4, 2, 8, accent); px(d, 11, 3, 2, 10, GOLD_D)
    elif g == "steam":
        px(d, 4, 8, 8, 5, STEEL_L); px(d, 5, 3, 2, 3, WHITE); px(d, 8, 2, 2, 4, WHITE); px(d, 11, 4, 2, 2, WHITE)
    elif g == "censer":
        px(d, 5, 8, 6, 5, GOLD_D); px(d, 7, 5, 2, 3, STEEL_L); px(d, 6, 2, 2, 2, accent); px(d, 9, 3, 2, 2, accent)
    elif g == "swirl":
        px(d, 4, 4, 8, 2, accent); px(d, 4, 4, 2, 6, accent); px(d, 6, 8, 6, 2, accent); px(d, 10, 6, 2, 4, accent)
        px(d, 6, 6, 4, 2, GOLD_D)
    elif g == "ruler":
        px(d, 2, 7, 12, 3, GOLD)
        for x in (4, 7, 10):
            px(d, x, 5, 1, 2, GOLD_D)
    elif g == "car":
        px(d, 3, 7, 10, 3, accent); px(d, 5, 4, 6, 3, STEEL_L); px(d, 4, 10, 2, 2, VOID); px(d, 10, 10, 2, 2, VOID)
        px(d, 12, 7, 2, 2, EMBER)
    elif g == "needle":
        px(d, 7, 2, 2, 10, STEEL_L); px(d, 6, 12, 4, 2, accent); px(d, 7, 3, 1, 6, WHITE)
    elif g == "rain":
        px(d, 3, 3, 10, 4, STEEL_L)
        for x in (4, 7, 10):
            px(d, x, 9, 2, 4, accent)
    return img


def main():
    made = 0
    for key in KEYS:
        glyph_name, accent = FAMILY[key]
        img = glyph(glyph_name, accent)
        img.save(OUT / (key + ".png"))
        made += 1
    print("pixel icons:", made)


if __name__ == "__main__":
    main()