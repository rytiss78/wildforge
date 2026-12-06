"""Moon Craters creature remakes (Dec 6): seven new hand-designed characters.

The shipped biome-3 creatures were flat lathed primitives with painted faces.
These are rebuilt with the same contract as the Clover, Marsh and Cloudfields
remakes (Root pivot, Body mesh, Head/Leg*/Arm* pivots, GlassCore chest orb)
but with a lunar palette: crater grey, regolith dust and a crystal cyan pop,
so the row reads as moon rock and starlight instead of a recolored forest.

Metaball segments shrink inside their radius, so every limb/leaf starts deep
inside the parent volume and ends where the surface should read.

Run: blender -b --factory-startup -P scripts/blender/remake_mooncraters3.py -- <output folder>
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import (ball, bake_ready, blob, core, eyes, finish_painted,
                            limb, pivot, top_light)

# Moon Craters palette: crater grey, regolith dust, crystal cyan, star gold.
ROCK = '9a93a8'
DEEP = '6b6478'
DUST = 'd8d2c2'
CRYS = '7fd4d9'
STAR = 'f0e6b8'
INK = '2b2320'
WHITE = 'f7f3e8'


def export(path, height):
    bake_ready()
    forge.export(path, height)


# ---------------------------------------------------------------- creature 3_0
def rock_pup(out):
    """Rock pup: a low moon-hound with dust snout and crystal back-spikes."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .45), .32, (1.10, 1.00, .85)),   # low body
        ('ellipsoid', (0, .20, .60), .20, (1.0, .95, .9)),    # head bump
        ('ellipsoid', (0, .08, .38), .16, (.9, .9, .8)),      # chest push
    ], ROCK, root, cavity=1.0)
    head = pivot('Head', (0, .20, .60), body)
    ball('Snout', (0, .36, .54), (.09, .09, .07), DUST, head)
    eyes('pup', (0, .30, .66), .075, .055, head)
    for s in (-1, 1):
        blob('Ear' + str(s), [
            ('segment', (s * .13, .18, .70), (s * .22, .14, .50), .055),
            ('ellipsoid', (s * .24, .13, .46), .06, (.8, .6, 1.1)),
        ], ROCK, head, cavity=.4)
    # Crystal back-spikes rooted inside the spine.
    for s in (-1, 0, 1):
        blob('Shard' + str(s), [
            ('segment', (s * .10, -.12, .58), (s * .14, -.18, .80), .040),
        ], CRYS, body, cavity=.3)
    blob('Tail', [('ellipsoid', (0, -.36, .44), .06, (1.0, 1.2, 1.0))], ROCK, body, cavity=.5)
    for s in (-1, 1):
        for k, y in enumerate((.14, -.14)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .22, y, .22), body)
            limb('LegMesh', (s * .19, y, .26), (s * .26, y * 1.2, .05), .075, ROCK, leg)
            ball('FootPad%d' % (0 if s < 0 else 2) + str(k), (s * .26, y * 1.2 + .03, .04), (.09, .13, .06), DUST, leg)
    core('pup', (0, .28, .40), .08, body)
    export(os.path.join(out, 'creature_3_0.glb'), height=1.00)


# ---------------------------------------------------------------- creature 3_1
def crater_toad(out):
    """Crater toad: squat grey body, dust belly and eyes on the skull top."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .40), .36, (1.15, 1.00, .75)),   # squat body
        ('ellipsoid', (0, .12, .32), .20, (.9, .9, .8)),      # dust belly push
    ], ROCK, root, cavity=1.0)
    head = pivot('Head', (0, .06, .52), body)
    eyes('toad', (0, .14, .60), .12, .085, head)
    for s in (-1, 1):
        blob('Spot' + str(s), [
            ('ellipsoid', (s * .16, -.16, .50), .10, (1.0, 1.0, .5)),
        ], DUST, body, cavity=.5)
        leg = pivot('Leg' + str(s), (s * .26, -.08, .26), body)
        limb('LegMesh', (s * .22, -.06, .30), (s * .34, -.14, .06), .095, ROCK, leg)
        ball('FootPad' + str(s), (s * .34, -.08, .05), (.12, .17, .07), DUST, leg)
        arm = pivot('Arm' + str(s), (s * .24, .10, .30), body)
        limb('ArmMesh', (s * .20, .08, .32), (s * .30, .20, .10), .070, ROCK, arm)
    core('toad', (0, .30, .34), .09, body)
    export(os.path.join(out, 'creature_3_1.glb'), height=1.00)


# ---------------------------------------------------------------- creature 3_2
def shard_sprite(out):
    """Shard sprite: a floating cluster of crystal shards with one watching eye-line."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .75), .26, (.90, .90, 1.30)),    # central shard
        ('ellipsoid', (0, .04, .55), .16, (.85, .85, .9)),    # base knot
    ], CRYS, root, cavity=.7)
    for s in (-1, 1):
        blob('SideShard' + str(s), [
            ('segment', (s * .16, 0, .58), (s * .26, 0, .95), .060),
            ('ellipsoid', (s * .28, 0, 1.00), .07, (.7, .5, 1.2)),
        ], CRYS, body, cavity=.4)
    head = pivot('Head', (0, .06, .78), body)
    eyes('shard', (0, .18, .80), .08, .060, head)
    core('shard', (0, .16, .62), .07, body)
    export(os.path.join(out, 'creature_3_2.glb'), height=1.10)


# ---------------------------------------------------------------- creature 3_3
def moon_moth(out):
    """Moon moth: dust-furred body under four wide wings with crystal spots."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .26, (.90, 1.00, 1.10)),   # furry body
        ('ellipsoid', (0, .06, .85), .18, (1.0, .95, .9)),    # head bump
    ], DUST, root, cavity=.9)
    head = pivot('Head', (0, .06, .85), body)
    eyes('moth', (0, .18, .88), .08, .060, head)
    for s in (-1, 1):
        blob('Antenna' + str(s), [
            ('segment', (s * .06, .06, .96), (s * .14, .10, 1.12), .025),
        ], DEEP, head, cavity=.2)
        blob('WingUp' + str(s), [
            ('ellipsoid', (s * .30, 0, .66), .26, (1.30, .25, 1.00)),
        ], DUST, body, cavity=.5)
        blob('WingLow' + str(s), [
            ('ellipsoid', (s * .26, -.02, .42), .20, (1.20, .25, .90)),
        ], ROCK, body, cavity=.5)
        ball('WingSpot' + str(s), (s * .34, .10, .66), (.05, .03, .05), CRYS, body, light=.1)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .10, 0, .28), body)
        limb('LegMesh', (s * .09, 0, .32), (s * .13, .04, .08), .055, DEEP, leg)
    core('moth', (0, .22, .55), .08, body)
    export(os.path.join(out, 'creature_3_3.glb'), height=1.15)


# ---------------------------------------------------------------- creature 3_4
def crystal_beetle(out):
    """Crystal beetle: a grey shell domed with three crystal ridges and six stub legs."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .45), .34, (1.15, 1.20, .80)),   # shell dome
        ('ellipsoid', (0, .34, .42), .16, (1.0, .95, .9)),    # head bump
    ], ROCK, root, cavity=1.0)
    for k, y in enumerate((-.16, .02, .20)):
        blob('Ridge' + str(k), [
            ('ellipsoid', (0, y, .62), .10, (.50, 1.20, .60)),
        ], CRYS, body, cavity=.4)
    head = pivot('Head', (0, .34, .42), body)
    eyes('beetle', (0, .50, .50), .06, .050, head)
    for s in (-1, 1):
        for k, y in enumerate((.18, 0, -.18)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .26, y, .20), body)
            limb('LegMesh', (s * .22, y, .24), (s * .32, y * 1.1, .04), .065, DEEP, leg)
    core('beetle', (0, .34, .28), .08, body)
    export(os.path.join(out, 'creature_3_4.glb'), height=0.90)


# ---------------------------------------------------------------- creature 3_5
def star_jumper(out):
    """Star jumper: slim body, long spring legs and a flat star crest."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .26, (.85, .90, 1.20)),    # slim upright body
        ('ellipsoid', (0, .04, .95), .20, (1.0, .95, .9)),    # head bump
    ], DEEP, root, cavity=1.0)
    head = pivot('Head', (0, .04, .95), body)
    eyes('jumper', (0, .20, .98), .09, .065, head)
    blob('Crest', [
        ('ellipsoid', (0, 0, 1.14), .09, (1.30, .35, 1.00)),  # flat star crest
        ('segment', (0, 0, 1.02), (0, 0, 1.12), .035),
    ], STAR, head, cavity=.3)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .20, 0, .68), body)
        limb('ArmMesh', (s * .17, 0, .70), (s * .30, .06, .48), .055, DEEP, arm)
        leg = pivot('Leg' + str(s), (s * .16, 0, .38), body)
        limb('LegMesh', (s * .14, 0, .42), (s * .28, -.08, .06), .090, DEEP, leg)
        ball('FootPad' + str(s), (s * .28, -.02, .05), (.10, .16, .06), DUST, leg)
    core('jumper', (0, .22, .55), .08, body)
    export(os.path.join(out, 'creature_3_5.glb'), height=1.25)


# ---------------------------------------------------------------- creature 3_6
def moon_brute(out):
    """Moon brute: broad crater-grey body with crystal shoulder shards and thick arms."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .60), .42, (1.15, 1.00, 1.05)),  # broad body
        ('ellipsoid', (0, .06, .48), .26, (.95, .95, .9)),    # chest push
        ('ellipsoid', (0, .08, 1.05), .22, (1.05, .95, .9)),  # small head bump
    ], ROCK, root, cavity=1.0)
    head = pivot('Head', (0, .08, 1.05), body)
    eyes('brute', (0, .26, 1.08), .09, .065, head)
    for s in (-1, 1):
        blob('Shoulder' + str(s), [
            ('segment', (s * .30, 0, .78), (s * .38, 0, 1.02), .070),
            ('ellipsoid', (s * .40, 0, 1.06), .08, (.7, .5, 1.2)),
        ], CRYS, body, cavity=.4)
        arm = pivot('Arm' + str(s), (s * .36, 0, .70), body)
        limb('ArmMesh', (s * .32, 0, .72), (s * .48, .08, .34), .100, DEEP, arm)
        ball('Fist' + str(s), (s * .50, .10, .30), (.11, .11, .10), DEEP, arm)
        leg = pivot('Leg' + str(s), (s * .20, 0, .28), body)
        limb('LegMesh', (s * .18, 0, .32), (s * .24, .04, .05), .100, DEEP, leg)
        ball('FootPad' + str(s), (s * .24, .09, .04), (.12, .17, .06), DUST, leg)
    core('brute', (0, .32, .58), .10, body)
    export(os.path.join(out, 'creature_3_6.glb'), height=1.40)


BUILDERS = [rock_pup, crater_toad, shard_sprite, moon_moth, crystal_beetle, star_jumper, moon_brute]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)