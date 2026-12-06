"""Held weapon remakes, wave B (Dec 6): the elemental seven.

ice, lightning, poison and ghost get runtime add-ons from
weapon_identity.gd at fixed landmarks (crystals at z -.62, prongs at y .27,
flask at y .3, ghost orb at y .3), so the bodies are sized to meet them and
any mesh named "Tank" stays hidden for those four ids. bubble, gravity and
horn have no identity add-ons and are free to design.

Contract as in wave A: Root pivot, forward -Z, up +Y, named Muzzle pivot.

Run: blender -b --factory-startup -P scripts/blender/remake_weapons7b.py -- <output folder>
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
ICE = '7fd4d9'
BOLT = 'f2d16b'
POISON = '8fff5a'
FLASK = 'b3e774'
GHOST = 'b9f1d9'
NEB = '9a6fb8'
BRASS = 'd9a441'
CHERRY = 'c6486a'
CREAM = 'f6ead2'


def export(path, height):
    bake_ready()
    forge.export(path, height)


def weapon_ice(out):
    """Ice gun: dark body under the identity crystal cluster at z -.62."""
    root = pivot('Root', (0, 0, 0))
    slab('Body', (0, .08, -.28), (.09, .11, .56), DARK, root)
    slab('Grip', (0, -.08, .04), (.07, .18, .09), DARK, root)
    ball('Frost', (0, .10, -.12), (.055, .055, .055), ICE, root, light=.15)
    pivot('Muzzle', (0, .10, -.85), root)
    export(os.path.join(out, 'weapon_ice.glb'), height=.70)


def weapon_lightning(out):
    """Lightning gun: slim body between the identity gold prongs at y .27."""
    root = pivot('Root', (0, 0, 0))
    slab('Body', (0, .08, -.22), (.08, .10, .44), DARK, root)
    slab('Grip', (0, -.08, .04), (.07, .18, .09), WOOD, root)
    ball('Charge', (0, .08, -.46), (.045, .045, .060), BOLT, root, light=.15)
    pivot('Muzzle', (0, .08, -.62), root)
    export(os.path.join(out, 'weapon_lightning.glb'), height=.55)


def weapon_poison(out):
    """Poison gun: dark body under the identity flask stack at y .3."""
    root = pivot('Root', (0, 0, 0))
    slab('Body', (0, .06, -.20), (.09, .11, .40), DARK, root)
    slab('Collar', (0, .06, -.38), (.10, .12, .08), POISON, root)
    slab('Grip', (0, -.08, .04), (.07, .18, .09), WOOD, root)
    pivot('Muzzle', (0, .06, -.55), root)
    export(os.path.join(out, 'weapon_poison.glb'), height=.52)


def weapon_ghost(out):
    """Ghost gun: slim emitter inside the identity pale orb at y .3."""
    root = pivot('Root', (0, 0, 0))
    slab('Body', (0, .08, -.18), (.07, .09, .36), DARK, root)
    slab('Grip', (0, -.08, .04), (.07, .18, .09), WOOD, root)
    ball('Wisp', (0, .08, -.40), (.040, .040, .060), GHOST, root, light=.15)
    pivot('Muzzle', (0, .08, -.55), root)
    export(os.path.join(out, 'weapon_ghost.glb'), height=.50)


def weapon_bubble(out):
    """Bubble wand: shaft, wand ring and a soapy pearl at the tip."""
    root = pivot('Root', (0, 0, 0))
    slab('Shaft', (0, .06, -.20), (.06, .07, .38), CHERRY, root)
    bpy.ops.mesh.primitive_torus_add(major_radius=.09, minor_radius=.025, location=(0, .06, -.44))
    ring = bpy.context.view_layer.objects.active
    ring.name = 'Ring'
    ring.rotation_euler.x = math.radians(90)
    bpy.ops.object.transform_apply(rotation=True)
    from remake_clover0 import finish_painted
    finish_painted(ring, BRASS, root, 0.0, .1)
    ball('Pearl', (0, .06, -.44), (.060, .060, .060), ICE, root, light=.2)
    slab('Grip', (0, -.08, .04), (.06, .16, .08), WOOD, root)
    pivot('Muzzle', (0, .06, -.52), root)
    export(os.path.join(out, 'weapon_bubble.glb'), height=.55)


def weapon_gravity(out):
    """Gravity device: dark orb between two curved arms with a nebula core."""
    root = pivot('Root', (0, 0, 0))
    blob('Core', [('ellipsoid', (0, .08, -.16), .085, (1.0, 1.0, 1.20))], DARK, root, cavity=.7)
    for s in (-1, 1):
        blob('Arm' + str(s), [
            ('segment', (s * .06, .08, -.16), (s * .17, .08, -.16), .040),
        ], STEEL, root, cavity=.4)
    ball('Singularity', (0, .08, -.16), (.045, .045, .045), NEB, root, light=.2)
    slab('Grip', (0, -.02, -.16), (.07, .20, .09), WOOD, root)
    pivot('Muzzle', (0, .08, -.50), root)
    export(os.path.join(out, 'weapon_gravity.glb'), height=.50)


def weapon_horn(out):
    """War horn: tapered bell on a wrapped shaft, blown like a launcher."""
    root = pivot('Root', (0, 0, 0))
    blob('Shaft', [
        ('segment', (0, .08, .02), (0, .08, -.22), .035),
    ], WOOD, root, cavity=.5)
    blob('Bell', [
        ('segment', (0, .08, -.22), (0, .08, -.40), .050),
        ('ellipsoid', (0, .08, -.44), .085, (1.0, 1.0, .55)),
    ], BRASS, root, cavity=.6)
    ball('Mouth', (0, .08, .02), (.045, .045, .045), DARK, root, light=.1)
    pivot('Muzzle', (0, .08, -.50), root)
    export(os.path.join(out, 'weapon_horn.glb'), height=.50)


BUILDERS = [weapon_ice, weapon_lightning, weapon_poison, weapon_ghost,
            weapon_bubble, weapon_gravity, weapon_horn]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)