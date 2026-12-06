"""Held weapon remakes, wave D (Dec 6): the five odd weapons.

bottle-barrage, flowers, ninja-shuriken, smoke-censer and supra-backfire have
no weapon_identity add-ons, so every part is free to design. Contract as in
wave A: Root pivot, forward -Z, up +Y, named Muzzle pivot.

Run: blender -b --factory-startup -P scripts/blender/remake_weapons7d.py -- <output folder>
"""
import math
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import bake_ready, ball, blob, pivot
from remake_weapons7a import slab

STEEL = '8f9aa8'
DARK = '4a5160'
WOOD = '8a5a3b'
BRASS = 'd9a441'
CHERRY = 'c6486a'
ICE = '7fd4d9'
POISON = '8fff5a'
EMBER = 'f2a13f'
CREAM = 'f6ead2'
POP = 'ff6fae'
LEAF = '5aa04b'
GLASS = '9fd4c0'


def export(path, height):
    bake_ready()
    forge.export(path, height)


def weapon_bottle_barrage(out):
    """Bottle barrage: crate body with a rack of three glass bottles on top."""
    root = pivot('Root', (0, 0, 0))
    slab('Crate', (0, .04, -.10), (.16, .16, .34), WOOD, root)
    slab('Rail', (0, .16, -.10), (.18, .04, .30), DARK, root)
    for i, s in enumerate((-1, 0, 1)):
        ball('Bottle' + str(i), (s * .055, .22, -.10), (.035, .055, .035), GLASS, root, light=.15)
        ball('Cork' + str(i), (s * .055, .27, -.10), (.016, .016, .016), WOOD, root)
    slab('Grip', (0, -.10, .06), (.07, .16, .09), DARK, root)
    pivot('Muzzle', (0, .16, -.30), root)
    export(os.path.join(out, 'weapon_bottle-barrage.glb'), height=.42)


def weapon_flowers(out):
    """Flower cannon: leaf stem, bloom head and a petal ring at the muzzle."""
    root = pivot('Root', (0, 0, 0))
    blob('Stem', [('segment', (0, .02, .04), (0, .10, -.24), .035)], LEAF, root, cavity=.5)
    ball('Bloom', (0, .12, -.30), (.075, .075, .075), POP, root, light=.15)
    for i in range(5):
        a = i * math.tau / 5
        ball('Petal' + str(i), (math.cos(a) * .085, .12 + math.sin(a) * .085, -.30),
             (.035, .035, .030), CREAM, root, light=.1)
    ball('Heart', (0, .12, -.36), (.035, .035, .035), BRASS, root, light=.15)
    slab('Grip', (0, -.08, .06), (.07, .16, .09), LEAF, root)
    pivot('Muzzle', (0, .12, -.40), root)
    export(os.path.join(out, 'weapon_flowers.glb'), height=.42)


def weapon_ninja_shuriken(out):
    """Shuriken launcher: dark handle under a four-point steel star."""
    root = pivot('Root', (0, 0, 0))
    slab('Handle', (0, -.06, .02), (.06, .18, .07), DARK, root)
    ball('Hub', (0, .08, -.16), (.045, .045, .030), BRASS, root, light=.1)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        ball('Blade' + str(i), (math.cos(a) * .10, .08 + math.sin(a) * .10, -.16),
             (.055, .055, .018), STEEL, root, light=.1)
    pivot('Muzzle', (0, .08, -.30), root)
    export(os.path.join(out, 'weapon_ninja-shuriken.glb'), height=.35)


def weapon_smoke_censer(out):
    """Smoke censer: hanging brass ball on a chain with a pierced lid."""
    root = pivot('Root', (0, 0, 0))
    # held from the top: grip, chain down to the swinging bowl, smoke above lid
    slab('Grip', (0, .16, .02), (.06, .14, .07), WOOD, root)
    for i in range(3):
        ball('Link' + str(i), (0, .08 - i * .05, -.02), (.020, .020, .020), BRASS, root, light=.1)
    ball('Bowl', (0, -.10, -.06), (.085, .085, .075), BRASS, root, light=.12)
    ball('Lid', (0, -.03, -.06), (.055, .040, .055), DARK, root, light=.1)
    ball('Puff', (0, .06, -.06), (.040, .040, .040), CREAM, root, light=.2)
    pivot('Muzzle', (0, .10, -.06), root)
    export(os.path.join(out, 'weapon_smoke-censer.glb'), height=.30)


def weapon_supra_backfire(out):
    """Supra backfire: cherry pressure tank feeding a flared steel horn."""
    root = pivot('Root', (0, 0, 0))
    blob('Tank', [('ellipsoid', (0, -.02, .06), .095, (1.0, 1.10, 1.20))], CHERRY, root, cavity=.7)
    blob('Neck', [('segment', (0, .06, -.02), (0, .10, -.16), .035)], STEEL, root, cavity=.4)
    blob('Horn', [('segment', (0, .10, -.16), (0, .10, -.34), .040),
                  ('ellipsoid', (0, .10, -.40), .085, (1.0, 1.0, .50))], STEEL, root, cavity=.6)
    ball('Backflash', (0, .10, -.44), (.045, .045, .030), EMBER, root, light=.2)
    slab('Grip', (0, -.10, .06), (.06, .16, .08), WOOD, root)
    pivot('Muzzle', (0, .10, -.48), root)
    export(os.path.join(out, 'weapon_supra-backfire.glb'), height=.42)


BUILDERS = [weapon_bottle_barrage, weapon_flowers, weapon_ninja_shuriken,
            weapon_smoke_censer, weapon_supra_backfire]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)