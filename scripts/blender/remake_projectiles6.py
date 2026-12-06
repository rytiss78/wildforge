"""Projectile mesh remakes (Dec 6): the four baked combat props.

brass_bullet, weapon_boomerang, weapon_disc and weapon_bomb are the meshes
every gun run sees in flight. The shipped ones were lathed primitives; these
are rebuilt by hand with the same export contract as the creature waves
(forge helpers + bake_ready so the toon bake reads flat albedo).

Projectiles point down -Z because game code aims them with look_at().

Run: blender -b --factory-startup -P scripts/blender/remake_projectiles6.py -- <output folder>
"""
import math
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import bake_ready, ball, blob, pivot

BRASS = 'd9a441'
DEEPB = 'a8762c'
ORANGE = 'e2803f'
EMBER = 'f2a13f'
STEEL = 'b8c4cc'
SLATE = '6d7885'
INK = '333844'
TAN = 'c9a06a'


def export(path, height):
    bake_ready()
    forge.export(path, height)


def brass_bullet(out):
    """A pointed brass cartridge: body, ogive tip and a deep rim at the base."""
    root = pivot('Root', (0, 0, 0))
    blob('Body', [
        ('segment', (0, 0, .05), (0, 0, -.03), .030),
        ('ellipsoid', (0, 0, -.045), .030, (.90, .90, 1.40)),  # ogive tip
    ], BRASS, root, cavity=.6)
    ball('Rim', (0, 0, .048), (.038, .038, .016), DEEPB, root, light=.1)
    export(os.path.join(out, 'brass_bullet.glb'), height=.12)


def weapon_boomerang(out):
    """A V boomerang: two rounded arms meeting at a blunt bend, warm wood orange."""
    root = pivot('Root', (0, 0, 0))
    blob('Body', [
        ('segment', (-.18, 0, .05), (0, 0, -.06), .045),
        ('segment', (0, 0, -.06), (.18, 0, .05), .045),
        ('ellipsoid', (0, 0, -.06), .050, (1.0, 1.0, .80)),    # bend pad
    ], ORANGE, root, cavity=.6)
    for s in (-1, 1):
        ball('Tip' + str(s), (s * .18, 0, .05), (.045, .045, .045), EMBER, root, light=.1)
    export(os.path.join(out, 'weapon_boomerang.glb'), height=.30)


def weapon_disc(out):
    """A saw disc: flat steel blade with eight blunt teeth and a dark hub."""
    root = pivot('Root', (0, 0, 0))
    blob('Blade', [
        ('ellipsoid', (0, 0, 0), .16, (1.0, 1.0, .22)),
    ], STEEL, root, cavity=.5)
    for i in range(8):
        a = i * math.tau / 8
        x, y = math.cos(a) * .16, math.sin(a) * .16
        ball('Tooth' + str(i), (x, y, 0), (.035, .035, .030), SLATE, root)
    ball('Hub', (0, 0, 0), (.050, .050, .030), SLATE, root, light=.1)
    export(os.path.join(out, 'weapon_disc.glb'), height=.30)


def weapon_bomb(out):
    """A round bomb: dark sphere, tan fuse and a lit ember at the tip."""
    root = pivot('Root', (0, 0, 0))
    blob('Body', [
        ('ellipsoid', (0, 0, .14), .13, (1.0, 1.0, 1.0)),
    ], INK, root, cavity=1.0)
    ball('Fuse', (0, .01, .28), (.016, .016, .060), TAN, root, light=.1)
    ball('Ember', (0, .02, .36), (.035, .035, .035), EMBER, root, light=.15)
    export(os.path.join(out, 'weapon_bomb.glb'), height=.35)


BUILDERS = [brass_bullet, weapon_boomerang, weapon_disc, weapon_bomb]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)