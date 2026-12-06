"""Candy Heel creature remakes (Dec 6): seven new hand-designed characters.

The shipped biome-4 creatures were flat lathed primitives with painted faces.
These are rebuilt with the same contract as the earlier remakes (Root pivot,
Body mesh, Head/Leg*/Arm* pivots, GlassCore chest orb) but with a candy palette:
strawberry gumdrop, mint stripe, chocolate and caramel, so the row reads as a
sweet-tooth menagerie instead of a recolored forest.

Metaball segments shrink inside their radius, so every limb/leaf starts deep
inside the parent volume and ends where the surface should read.

Run: blender -b --factory-startup -P scripts/blender/remake_candyheel4.py -- <output folder>
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import (ball, bake_ready, blob, core, eyes, finish_painted,
                            limb, pivot, top_light)

# Candy Heel palette: gumdrop pink, mint, chocolate, caramel, icing cream.
BERRY = 'e8798f'
CHERRY = 'c6486a'
MINT = '7fd4b9'
CHOC = '7a4a32'
CARA = 'd99a4e'
CREAM = 'f6ead2'
ICE = 'f7f3e8'
INK = '2b2320'


def export(path, height):
    bake_ready()
    forge.export(path, height)


# ---------------------------------------------------------------- creature 4_0
def gumdrop(out):
    """Gumdrop sprite: a glossy pink gumdrop body with sugar dots on the shoulders."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .50), .32, (1.00, .95, 1.15)),   # gumdrop dome
        ('ellipsoid', (0, .08, .38), .18, (.9, .9, .9)),      # belly push
    ], BERRY, root, cavity=1.0)
    head = pivot('Head', (0, .04, .62), body)
    eyes('gum', (0, .24, .58), .09, .065, head)
    for s in (-1, 1):
        ball('SugarDot' + str(s), (s * .19, .24, .60), (.04, .035, .035), ICE, body, light=.1)
        leg = pivot('Leg' + str(s), (s * .14, 0, .24), body)
        limb('LegMesh', (s * .12, 0, .28), (s * .16, .04, .05), .080, BERRY, leg)
        ball('FootPad' + str(s), (s * .16, .08, .04), (.10, .15, .06), CREAM, leg)
    core('gum', (0, .26, .42), .08, body)
    export(os.path.join(out, 'creature_4_0.glb'), height=1.10)


# ---------------------------------------------------------------- creature 4_1
def lolly_golem(out):
    """Lolly golem: a small chocolate body under a two-tone swirl lollipop head."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .40), .26, (1.00, .90, 1.00)),   # choc body
        ('ellipsoid', (0, .08, .32), .15, (.85, .85, .9)),    # chest push
    ], CHOC, root, cavity=1.0)
    # Lollipop head: cream disc with a pink swirl lobe, on a stick rooted in the body.
    blob('Stick', [('segment', (0, 0, .55), (0, 0, .80), .040)], CREAM, body, cavity=.3)
    head = pivot('Head', (0, 0, .95), body)
    blob('Disc', [
        ('ellipsoid', (0, 0, .95), .26, (1.00, .35, 1.00)),
        ('ellipsoid', (0, .07, .95), .17, (1.00, .30, 1.00)),
    ], CREAM, head, cavity=.6)
    blob('Swirl', [('ellipsoid', (0, .10, .95), .12, (1.00, .28, 1.00))], BERRY, head, cavity=.4)
    eyes('lolly', (0, .16, .98), .08, .055, head)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .22, 0, .46), body)
        limb('ArmMesh', (s * .19, 0, .48), (s * .34, .06, .28), .065, CHOC, arm)
        leg = pivot('Leg' + str(s), (s * .13, 0, .22), body)
        limb('LegMesh', (s * .11, 0, .26), (s * .15, .04, .05), .075, CHOC, leg)
        ball('FootPad' + str(s), (s * .15, .08, .04), (.09, .14, .06), CREAM, leg)
    core('lolly', (0, .22, .38), .08, body)
    export(os.path.join(out, 'creature_4_1.glb'), height=1.25)


# ---------------------------------------------------------------- creature 4_2
def choco_cub(out):
    """Choco cub: a chocolate block body with an icing drip cap over the eyes."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .50), .34, (1.05, 1.00, 1.00)),  # blocky body
        ('ellipsoid', (0, .08, .40), .18, (.9, .9, .9)),      # chest push
    ], CHOC, root, cavity=1.0)
    # Icing cap: a flat white lid with one drip running down the front.
    blob('Icing', [
        ('ellipsoid', (0, 0, .72), .30, (1.05, 1.00, .55)),
        ('segment', (0, .30, .60), (0, .32, .44), .050),
    ], ICE, body, cavity=.5)
    head = pivot('Head', (0, .06, .62), body)
    eyes('cub', (0, .30, .60), .09, .060, head)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .28, 0, .50), body)
        limb('ArmMesh', (s * .25, 0, .52), (s * .40, .06, .30), .070, CHOC, arm)
        leg = pivot('Leg' + str(s), (s * .15, 0, .24), body)
        limb('LegMesh', (s * .13, 0, .28), (s * .17, .04, .05), .080, CHOC, leg)
        ball('FootPad' + str(s), (s * .17, .08, .04), (.10, .15, .06), CREAM, leg)
    core('cub', (0, .30, .44), .08, body)
    export(os.path.join(out, 'creature_4_2.glb'), height=1.10)


# ---------------------------------------------------------------- creature 4_3
def mint_pup(out):
    """Mint pup: a cream round pup striped with mint bands, ears and tail included."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .45), .30, (1.10, 1.00, .90)),   # round body
        ('ellipsoid', (0, .18, .62), .18, (1.0, .95, .9)),    # head bump
        ('ellipsoid', (0, .06, .38), .15, (.85, .85, .85)),   # chest push
    ], CREAM, root, cavity=1.0)
    for k, x in enumerate((-.13, .00, .13)):
        blob('Stripe' + str(k), [
            ('ellipsoid', (x, 0, .45), .32, (.22, 1.06, .92)),
        ], MINT, body, cavity=.5)
    head = pivot('Head', (0, .18, .62), body)
    eyes('mint', (0, .32, .66), .07, .050, head)
    for s in (-1, 1):
        blob('Ear' + str(s), [
            ('segment', (s * .09, .13, .68), (s * .20, .12, .52), .050),
            ('ellipsoid', (s * .22, .11, .48), .055, (.8, .6, 1.1)),
        ], MINT, head, cavity=.4)
    blob('Tail', [('ellipsoid', (0, -.34, .44), .06, (1.0, 1.2, 1.0))], MINT, body, cavity=.5)
    for s in (-1, 1):
        for k, y in enumerate((.14, -.14)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .20, y, .22), body)
            limb('LegMesh', (s * .17, y, .26), (s * .24, y * 1.2, .05), .070, CREAM, leg)
            ball('FootPad%d' % (0 if s < 0 else 2) + str(k), (s * .24, y * 1.2 + .03, .04), (.09, .13, .06), MINT, leg)
    core('mint', (0, .26, .38), .08, body)
    export(os.path.join(out, 'creature_4_3.glb'), height=0.95)


# ---------------------------------------------------------------- creature 4_4
def toffee_toad(out):
    """Toffee toad: a squat caramel body, cream belly and chocolate drips on the back."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .40), .34, (1.15, 1.00, .75)),   # squat toad body
        ('ellipsoid', (0, .12, .32), .19, (.9, .9, .8)),      # cream belly push
    ], CARA, root, cavity=1.0)
    blob('Belly', [('ellipsoid', (0, .14, .30), .18, (.9, .8, .7))], CREAM, body, cavity=.5)
    head = pivot('Head', (0, .06, .52), body)
    eyes('toffee', (0, .14, .60), .12, .085, head)
    for s in (-1, 1):
        blob('Drip' + str(s), [
            ('ellipsoid', (s * .14, -.10, .62), .09, (1.0, 1.0, .55)),
            ('segment', (s * .15, -.12, .40), (s * .16, -.14, .32), .045),
        ], CHOC, body, cavity=.4)
        leg = pivot('Leg' + str(s), (s * .25, -.08, .26), body)
        limb('LegMesh', (s * .21, -.06, .30), (s * .33, -.14, .06), .095, CARA, leg)
        ball('FootPad' + str(s), (s * .33, -.08, .05), (.12, .17, .07), CREAM, leg)
        arm = pivot('Arm' + str(s), (s * .23, .10, .30), body)
        limb('ArmMesh', (s * .19, .08, .32), (s * .29, .20, .10), .070, CARA, arm)
    core('toffee', (0, .28, .32), .09, body)
    export(os.path.join(out, 'creature_4_4.glb'), height=1.00)


# ---------------------------------------------------------------- creature 4_5
def wafer_fairy(out):
    """Wafer fairy: cream body, caramel skirt and two flat icing wings on the back."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .24, (.85, .90, 1.20)),    # slim body
        ('ellipsoid', (0, .04, .92), .18, (1.0, .95, .9)),    # head bump
        ('ellipsoid', (0, 0, .38), .26, (1.20, 1.10, .50)),   # caramel skirt
    ], CREAM, root, cavity=1.0)
    head = pivot('Head', (0, .04, .92), body)
    eyes('fairy', (0, .18, .95), .08, .060, head)
    for s in (-1, 1):
        blob('Wing' + str(s), [
            ('ellipsoid', (s * .26, -.14, .64), .22, (1.20, .20, 1.00)),
        ], ICE, body, cavity=.4)
        leg = pivot('Leg' + str(s), (s * .11, 0, .22), body)
        limb('LegMesh', (s * .10, 0, .26), (s * .13, .04, .05), .055, CARA, leg)
    core('fairy', (0, .20, .52), .07, body)
    export(os.path.join(out, 'creature_4_5.glb'), height=1.15)


# ---------------------------------------------------------------- creature 4_6
def ginger_brute(out):
    """Ginger brute: a gingerbread body with icing cuffs, cherry buttons and a sugar grin row."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .60), .40, (1.15, 1.00, 1.05)),  # broad ginger body
        ('ellipsoid', (0, .06, .48), .25, (.95, .95, .9)),    # chest push
        ('ellipsoid', (0, .08, 1.05), .22, (1.05, .95, .9)),  # head bump
    ], CARA, root, cavity=1.0)
    head = pivot('Head', (0, .08, 1.05), body)
    eyes('brute', (0, .26, 1.08), .09, .065, head)
    for k, z in enumerate((.72, .56, .40)):
        ball('Button' + str(k), (0, .36, z), (.045, .04, .045), CHERRY, body, light=.1)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .36, 0, .70), body)
        limb('ArmMesh', (s * .32, 0, .72), (s * .48, .08, .36), .095, CARA, arm)
        ball('Cuff' + str(s), (s * .46, .07, .40), (.09, .09, .08), ICE, arm)
        leg = pivot('Leg' + str(s), (s * .20, 0, .28), body)
        limb('LegMesh', (s * .18, 0, .32), (s * .24, .04, .05), .095, CARA, leg)
        ball('FootPad' + str(s), (s * .24, .09, .04), (.12, .17, .06), ICE, leg)
    core('brute', (0, .30, .58), .10, body)
    export(os.path.join(out, 'creature_4_6.glb'), height=1.40)


BUILDERS = [gumdrop, lolly_golem, choco_cub, mint_pup, toffee_toad, wafer_fairy, ginger_brute]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)