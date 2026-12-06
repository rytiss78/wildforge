"""Held weapon remakes, wave A (Dec 6): the seven classic firearms.

The shipped weapon glbs were lathed primitives from the old python builders.
These are hand-designed rounded-cartoon bodies in the same style as the
creature waves. Contract (weapon_model.gd / style_model.gd):
  * Root pivot, parts hang off Root, forward is -Z, up is +Y (look_at aims -Z).
  * A named "Muzzle" pivot at the muzzle tip; flash and shots spawn there.
  * The saw's spinning blade parts must be named Disc*/Tooth* (weapon_model
    spins them around the forward axis at (0,.07,-.27)).
No bake step: weapon glbs load straight from disk at runtime.

Run: blender -b --factory-startup -P scripts/blender/remake_weapons7a.py -- <output folder>
"""
import math
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import bake_ready, ball, blob, pivot

# Shared cartoon metal / wood / accent palette.
STEEL = '8f9aa8'
DARK = '4a5160'
WOOD = '8a5a3b'
BRASS = 'd9a441'
MINT = '7fd4b9'
CHERRY = 'c6486a'
EMBER = 'f2a13f'
ICE = '7fd4d9'
CREAM = 'f6ead2'


def slab(name, pos, size, hex_value, parent, light=.12):
    """A rounded box: cube primitive painted like the rest (hard-ish edges read
    as gun bodies against the metaball rolls)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    bev = obj.modifiers.new('Bevel', 'BEVEL')
    bev.width = min(size) * .30
    bev.segments = 2
    bpy.ops.object.modifier_apply(modifier=bev.name)
    from remake_clover0 import finish_painted
    return finish_painted(obj, hex_value, parent, 0.0, light)


def export(path, height):
    bake_ready()
    forge.export(path, height)


def mint_pistol(out):
    """Compact mint pistol: dark slide, mint grip and a brass muzzle ring."""
    root = pivot('Root', (0, 0, 0))
    slab('Slide', (0, .06, -.16), (.09, .10, .34), DARK, root)
    slab('Grip', (0, -.06, .02), (.08, .22, .10), MINT, root)
    blob('Barrel', [('segment', (0, .06, -.30), (0, .06, -.40), .035)], STEEL, root, cavity=.4)
    ball('Ring', (0, .06, -.38), (.045, .045, .030), BRASS, root, light=.1)
    pivot('Muzzle', (0, .06, -.42), root)
    export(os.path.join(out, 'mint_pistol.glb'), height=.40)


def weapon_shotgun(out):
    """Pump shotgun: long steel barrel over a wood pump and a dark stock."""
    root = pivot('Root', (0, 0, 0))
    blob('Barrel', [('segment', (0, .08, -.10), (0, .08, -.62), .040)], STEEL, root, cavity=.5)
    blob('Pump', [('segment', (0, .02, -.22), (0, .02, -.40), .050)], WOOD, root, cavity=.5)
    slab('Receiver', (0, .05, -.06), (.10, .12, .22), DARK, root)
    blob('Stock', [('segment', (0, .02, .04), (0, -.06, .26), .045)], WOOD, root, cavity=.5)
    ball('Bead', (0, .13, -.60), (.020, .020, .020), BRASS, root, light=.1)
    pivot('Muzzle', (0, .08, -.66), root)
    export(os.path.join(out, 'weapon_shotgun.glb'), height=.62)


def weapon_rail(out):
    """Rail rifle: slim body between two glowing rails and a charge cell."""
    root = pivot('Root', (0, 0, 0))
    # weapon_identity.gd adds the twin rails and scope at fixed spots
    # (rails span z -.10..-.77 at x +-0.095), so the body reaches past them.
    slab('Body', (0, .05, -.32), (.08, .11, .60), DARK, root)
    blob('Cell', [('ellipsoid', (0, -.04, -.02), .055, (1.0, 1.2, 1.0))], ICE, root, cavity=.4)
    slab('Grip', (0, -.08, .06), (.07, .18, .09), DARK, root)
    ball('Tip', (0, .09, -.70), (.030, .030, .045), ICE, root, light=.15)
    pivot('Muzzle', (0, .09, -.78), root)
    export(os.path.join(out, 'weapon_rail.glb'), height=.55)


def weapon_harpoon(out):
    """Harpoon gun: reel drum, shaft and a spear point with barbs."""
    root = pivot('Root', (0, 0, 0))
    blob('Reel', [('ellipsoid', (0, .02, -.02), .085, (1.0, 1.0, .80))], CHERRY, root, cavity=.5)
    ball('Shaft', (0, .06, -.33), (.022, .022, .24), STEEL, root, light=.1)
    ball('Point', (0, .06, -.60), (.035, .035, .070), BRASS, root, light=.1)
    for s in (-1, 1):
        ball('Barb' + str(s), (s * .045, .06, -.52), (.016, .016, .040), DARK, root)
    slab('Grip', (0, -.08, .06), (.07, .18, .09), WOOD, root)
    pivot('Muzzle', (0, .06, -.64), root)
    export(os.path.join(out, 'weapon_harpoon.glb'), height=.62)


def weapon_rocket(out):
    """Rocket launcher: fat tube, warhead cone at the front and a rear blast cap."""
    root = pivot('Root', (0, 0, 0))
    blob('Tube', [('segment', (0, .07, -.02), (0, .07, -.52), .065)], DARK, root, cavity=.6)
    ball('Warhead', (0, .07, -.56), (.075, .075, .110), CHERRY, root, light=.1)
    blob('Cap', [('segment', (0, .07, .02), (0, .07, .10), .050)], STEEL, root, cavity=.4)
    slab('Grip', (0, -.08, -.06), (.07, .18, .09), WOOD, root)
    slab('Sight', (0, .16, -.20), (.030, .060, .16), BRASS, root)
    pivot('Muzzle', (0, .07, -.66), root)
    export(os.path.join(out, 'weapon_rocket.glb'), height=.60)


def weapon_saw(out):
    """Cutting saw: motor body with a big spinning Disc blade and Tooth ring.

    The blade parts are named Disc0/Tooth* so weapon_model.gd spins them
    around the forward axis; the blade sits centred at (0,.07,-.27)."""
    root = pivot('Root', (0, 0, 0))
    slab('Body', (0, .04, .02), (.11, .13, .26), CHERRY, root)
    blob('Handle', [('segment', (0, -.06, .06), (0, -.14, .16), .040)], WOOD, root, cavity=.4)
    disc = ball('Disc0', (0, .07, -.27), (.16, .16, .022), STEEL, root, light=.1)
    for i in range(10):
        a = i * math.tau / 10
        ball('Tooth' + str(i), (math.cos(a) * .16, .07 + math.sin(a) * .16, -.27),
             (.028, .028, .020), DARK, root)
    ball('Hub', (0, .07, -.27), (.045, .045, .035), BRASS, root, light=.1)
    pivot('Muzzle', (0, .07, -.45), root)
    export(os.path.join(out, 'weapon_saw.glb'), height=.55)


def weapon_flame(out):
    """Flamethrower: backpack tank, hose-less wand and a flared ember nozzle."""
    root = pivot('Root', (0, 0, 0))
    # weapon_identity.gd hides any "Tank" mesh for flame and adds its own side
    # tanks plus a steel nozzle at z -.48..-.82, so the backpack is named
    # Backpack (kept visible) and the wand runs to the identity nozzle.
    blob('Backpack', [('ellipsoid', (0, -.02, .10), .110, (1.0, 1.0, 1.30))], CHERRY, root, cavity=.7)
    slab('Wand', (0, .08, -.26), (.06, .07, .44), DARK, root)
    slab('Grip', (0, -.06, -.06), (.06, .16, .08), WOOD, root)
    pivot('Muzzle', (0, .08, -.84), root)
    export(os.path.join(out, 'weapon_flame.glb'), height=.58)


BUILDERS = [mint_pistol, weapon_shotgun, weapon_rail, weapon_harpoon,
            weapon_rocket, weapon_saw, weapon_flame]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)