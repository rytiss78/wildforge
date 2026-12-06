"""Held weapon remakes, wave C (Dec 6): the five turret variants + meteor.

weapon_identity.gd trims a "-turret" id to its base and applies the base's
add-ons, so every turret head is sized to meet the base weapon's landmarks:
flame nozzle z -.48..-.82 and side tanks at y .21, ice crystals at z -.62,
lightning hoops z -.3..-.5 with prongs at y .27, poison flask at y .14..46,
rocket fins at (+-0.15, .08, -.56). Meshes named "Tank" stay hidden for the
flame family. The plain turret and meteor have no identity add-ons.

Contract as in wave A: Root pivot, forward -Z, up +Y, named Muzzle pivot.

Run: blender -b --factory-startup -P scripts/blender/remake_weapons7c.py -- <output folder>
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
BOLT = 'f2d16b'
POISON = '8fff5a'
EMBER = 'f2a13f'
NEB = '9a6fb8'


def export(path, height):
    bake_ready()
    forge.export(path, height)


def turret_base(root, head_hex):
    """Shared pedestal + dome head + short barrel stub for every turret."""
    blob('Pedestal', [
        ('ellipsoid', (0, -.10, 0), .130, (1.0, 1.10, 1.0)),
        ('segment', (0, -.02, 0), (0, .06, 0), .070),
    ], DARK, root, cavity=.8)
    ball('Head', (0, .14, 0), (.115, .115, .115), head_hex, root, light=.12)


def weapon_turret(out):
    """Generic turret: dome head with a twin-barrel nozzle block."""
    root = pivot('Root', (0, 0, 0))
    turret_base(root, STEEL)
    for s in (-1, 1):
        blob('Barrel' + str(s), [
            ('segment', (s * .05, .14, -.06), (s * .05, .14, -.42), .035),
        ], DARK, root, cavity=.4)
    slab('Block', (0, .14, -.06), (.14, .12, .12), DARK, root)
    ball('Sensor', (0, .24, -.02), (.040, .040, .040), EMBER, root, light=.15)
    pivot('Muzzle', (0, .14, -.46), root)
    export(os.path.join(out, 'weapon_turret.glb'), height=.45)


def weapon_fire_turret(out):
    """Flame turret: head meets the identity side tanks and steel nozzle."""
    root = pivot('Root', (0, 0, 0))
    turret_base(root, CHERRY)
    slab('Wand', (0, .14, -.24), (.07, .08, .50), DARK, root)
    pivot('Muzzle', (0, .08, -.84), root)
    export(os.path.join(out, 'weapon_fire-turret.glb'), height=.45)


def weapon_ice_turret(out):
    """Ice turret: head and stub barrel inside the identity crystal cluster."""
    root = pivot('Root', (0, 0, 0))
    turret_base(root, ICE)
    blob('Barrel', [('segment', (0, .14, -.06), (0, .14, -.44), .045)], DARK, root, cavity=.4)
    ball('Frost', (0, .16, -.16), (.050, .050, .050), ICE, root, light=.15)
    pivot('Muzzle', (0, .10, -.85), root)
    export(os.path.join(out, 'weapon_ice-turret.glb'), height=.45)


def weapon_lightning_turret(out):
    """Lightning turret: head between identity prongs, barrel inside the hoops."""
    root = pivot('Root', (0, 0, 0))
    turret_base(root, BOLT)
    # barrel sits at the identity hoops' plane (y .08) so the hoops ring it
    blob('Barrel', [('segment', (0, .08, -.06), (0, .08, -.48), .040)], DARK, root, cavity=.4)
    pivot('Muzzle', (0, .08, -.62), root)
    export(os.path.join(out, 'weapon_lightning-turret.glb'), height=.45)


def weapon_poison_turret(out):
    """Poison turret: head under the identity flask stack."""
    root = pivot('Root', (0, 0, 0))
    turret_base(root, POISON)
    blob('Barrel', [('segment', (0, .12, -.06), (0, .12, -.40), .040)], DARK, root, cavity=.4)
    slab('Collar', (0, .12, -.36), (.09, .10, .07), POISON, root)
    pivot('Muzzle', (0, .12, -.42), root)
    export(os.path.join(out, 'weapon_poison-turret.glb'), height=.45)


def weapon_rocket_turret(out):
    """Rocket turret: tube head that the identity fins wrap at z -.56."""
    root = pivot('Root', (0, 0, 0))
    turret_base(root, DARK)
    blob('Tube', [('segment', (0, .14, -.02), (0, .14, -.46), .060)], DARK, root, cavity=.6)
    ball('Warhead', (0, .14, -.52), (.070, .070, .090), CHERRY, root, light=.1)
    pivot('Muzzle', (0, .14, -.66), root)
    export(os.path.join(out, 'weapon_rocket-turret.glb'), height=.45)


def weapon_meteor(out):
    """Meteor launcher: orb magazine on a stub barrel with a nebula core."""
    root = pivot('Root', (0, 0, 0))
    ball('Magazine', (0, .10, .02), (.100, .100, .100), DARK, root, light=.1)
    blob('Barrel', [('segment', (0, .10, -.06), (0, .10, -.44), .050)], STEEL, root, cavity=.5)
    ball('Core', (0, .10, .02), (.045, .045, .045), NEB, root, light=.2)
    slab('Grip', (0, -.08, .02), (.07, .18, .09), WOOD, root)
    pivot('Muzzle', (0, .10, -.50), root)
    export(os.path.join(out, 'weapon_meteor.glb'), height=.45)


BUILDERS = [weapon_turret, weapon_fire_turret, weapon_ice_turret,
            weapon_lightning_turret, weapon_poison_turret, weapon_rocket_turret,
            weapon_meteor]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)