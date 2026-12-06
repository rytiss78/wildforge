"""Cloudfields creature remakes (Dec 6): seven new hand-designed characters.

The shipped biome-2 creatures were flat lathed primitives with painted faces.
These are rebuilt with the same contract as the Clover and Marsh remakes
(Root pivot, Body mesh, Head/Leg*/Arm* pivots, GlassCore chest orb) but with
a sky palette: cloud cream, wind blue, storm slate and a yolk yellow pop, so
the row reads as high-altitude fluff instead of a recolored forest.

Metaball segments shrink inside their radius, so every limb/leaf starts deep
inside the parent volume and ends where the surface should read.

Run: blender -b --factory-startup -P scripts/blender/remake_cloudfields2.py -- <output folder>
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import (ball, bake_ready, blob, core, eyes, finish_painted,
                            limb, pivot, top_light)

# Cloudfields palette: cloud cream, wind blue, storm slate, yolk pop.
CLOUD = 'f4e9d0'
WHITE = 'f7f3e8'
SKY = '7fb2d9'
DEEP = '4f7fa8'
STORM = '8a93a3'
SLATE = '5d6675'
BEAK = 'e2a03f'
CHEEK = 'e8a0a8'
YOLK = 'f2d16b'
INK = '2b2320'


def export(path, height):
    bake_ready()
    forge.export(path, height)


# ---------------------------------------------------------------- creature 2_0
def puffling(out):
    """Round cloud puffling: cream body, wind-blue wings and a seed beak."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .32, (1.0, .95, 1.0)),    # round body
        ('ellipsoid', (0, .04, .95), .24, (1.0, .95, .95)),  # head bump
        ('ellipsoid', (0, .10, .45), .16, (.85, .85, .85)),  # belly push
    ], CLOUD, root, cavity=1.0)
    head = pivot('Head', (0, .04, .95), body)
    eyes('puff', (0, .22, .98), .10, .070, head)
    ball('Beak', (0, .28, .88), (.06, .09, .05), BEAK, head)
    for s in (-1, 1):
        blob('Wing' + str(s), [
            ('segment', (s * .22, 0, .62), (s * .40, .06, .44), .080),
            ('ellipsoid', (s * .44, .07, .40), .07, (1.2, .5, .8)),
        ], SKY, body, cavity=.4)
        leg = pivot('Leg' + str(s), (s * .14, 0, .28), body)
        limb('LegMesh', (s * .12, 0, .32), (s * .16, .04, .06), .075, CLOUD, leg)
        ball('FootPad' + str(s), (s * .16, .08, .05), (.10, .15, .06), BEAK, leg)
    core('puff', (0, .26, .55), .08, body)
    export(os.path.join(out, 'creature_2_0.glb'), height=1.25)


# ---------------------------------------------------------------- creature 2_1
def cloud_pup(out):
    """Cloud pup: four stubby legs, floppy ears and a soft snout under a cloud back."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .48), .34, (1.10, 1.05, .85)),  # low cloud body
        ('ellipsoid', (0, -.14, .60), .24, (1.0, .9, .7)),   # back hump
        ('ellipsoid', (0, .22, .62), .21, (1.0, .95, .9)),   # head bump
    ], WHITE, root, cavity=1.0)
    head = pivot('Head', (0, .22, .62), body)
    ball('Snout', (0, .40, .56), (.10, .10, .08), CLOUD, head)
    eyes('pup', (0, .34, .70), .08, .055, head)
    for s in (-1, 1):
        blob('Ear' + str(s), [
            ('segment', (s * .15, .20, .72), (s * .24, .16, .50), .055),
            ('ellipsoid', (s * .26, .15, .46), .06, (.8, .6, 1.1)),
        ], CLOUD, head, cavity=.4)
    blob('Tail', [('ellipsoid', (0, -.40, .50), .07, (1.0, 1.2, 1.0))], CLOUD, body, cavity=.5)
    for s in (-1, 1):
        for k, y in enumerate((.14, -.14)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .22, y, .24), body)
            limb('LegMesh', (s * .19, y, .28), (s * .26, y * 1.2, .05), .075, WHITE, leg)
            ball('FootPad%d' % (0 if s < 0 else 2) + str(k), (s * .26, y * 1.2 + .03, .04), (.09, .13, .06), CLOUD, leg)
    core('pup', (0, .30, .42), .08, body)
    export(os.path.join(out, 'creature_2_1.glb'), height=1.00)


# ---------------------------------------------------------------- creature 2_2
def ray_glider(out):
    """Ray glider: a flat wind-blue ray drifting on the thermals, no legs at all."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .75), .32, (1.45, .90, .32)),   # wide flat disc
        ('ellipsoid', (0, .10, .78), .20, (1.0, .9, .4)),    # head ridge
    ], SKY, root, cavity=.8)
    for s in (-1, 1):
        blob('WingTip' + str(s), [
            ('ellipsoid', (s * .48, -.02, .72), .16, (1.2, .8, .28)),
        ], DEEP, body, cavity=.5)
    blob('Tail', [
        ('segment', (0, -.28, .72), (0, -.70, .66), .05),
        ('segment', (0, -.70, .66), (0, -.88, .62), .03),
    ], DEEP, body, cavity=.3)
    head = pivot('Head', (0, .10, .78), body)
    eyes('ray', (0, .22, .86), .08, .060, head)
    core('ray', (0, .16, .74), .07, body)
    export(os.path.join(out, 'creature_2_2.glb'), height=1.00)


# ---------------------------------------------------------------- creature 2_3
def balloon_sprite(out):
    """Balloon sprite: a wind-blue balloon with a knot, string tendrils and cheeks."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .80), .32, (1.0, 1.0, 1.15)),   # balloon bell
        ('ellipsoid', (0, 0, .52), .14, (.7, .7, .8)),       # knot taper
    ], SKY, root, cavity=.7)
    head = pivot('Head', (0, .06, .84), body)
    eyes('balloon', (0, .24, .84), .10, .070, head)
    for s in (-1, 1):
        ball('Cheek' + str(s), (s * .17, .22, .74), (.045, .04, .04), CHEEK, head, light=.1)
    for s in (-1, 1):
        blob('String' + str(s), [
            ('segment', (s * .02, 0, .42), (s * .10, .03, .22), .020),
            ('segment', (s * .10, .03, .22), (s * .06, .01, .06), .018),
        ], DEEP, body, cavity=.2)
    core('balloon', (0, .28, .72), .07, body)
    export(os.path.join(out, 'creature_2_3.glb'), height=1.15)


# ---------------------------------------------------------------- creature 2_4
def nest_chick(out):
    """Nest chick: yolk body under an eggshell cap with a seed beak."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .48), .30, (1.0, .95, 1.05)),   # chick body
        ('ellipsoid', (0, .06, .40), .15, (.85, .85, .9)),   # belly push
    ], YOLK, root, cavity=1.0)
    head = pivot('Head', (0, .04, .70), body)
    eyes('chick', (0, .24, .60), .09, .065, head)
    ball('Beak', (0, .28, .52), (.05, .08, .045), BEAK, head)
    # Eggshell cap: a white bowl rooted onto the skull.
    blob('ShellCap', [
        ('ellipsoid', (0, -.02, .74), .24, (1.15, 1.10, .55)),
        ('carve', (0, .34, .70), (0, .02, .70), .04),
    ], WHITE, head, cavity=.6)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .13, 0, .24), body)
        limb('LegMesh', (s * .11, 0, .28), (s * .15, .04, .05), .070, YOLK, leg)
        ball('FootPad' + str(s), (s * .15, .08, .04), (.09, .14, .06), BEAK, leg)
    core('chick', (0, .24, .44), .08, body)
    export(os.path.join(out, 'creature_2_4.glb'), height=1.00)


# ---------------------------------------------------------------- creature 2_5
def storm_puff(out):
    """Storm puff: slate body over a darker underside with a yolk lightning crest."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .58), .34, (1.10, 1.0, 1.0)),   # storm body
        ('ellipsoid', (0, .02, .36), .28, (1.05, 1.0, .60)), # dark underside
    ], STORM, root, cavity=1.0)
    head = pivot('Head', (0, .04, .80), body)
    eyes('storm', (0, .26, .62), .10, .070, head)
    # Yolk lightning crest: a zigzag rooted into the skull.
    blob('Crest', [
        ('segment', (0, 0, .86), (0, .06, .98), .045),
        ('segment', (0, .06, .98), (0, -.02, 1.10), .040),
    ], YOLK, head, cavity=.3)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .28, 0, .60), body)
        limb('ArmMesh', (s * .24, 0, .62), (s * .42, .08, .40), .070, STORM, arm)
        leg = pivot('Leg' + str(s), (s * .15, 0, .26), body)
        limb('LegMesh', (s * .13, 0, .30), (s * .17, .04, .05), .080, SLATE, leg)
    core('storm', (0, .28, .52), .08, body)
    export(os.path.join(out, 'creature_2_5.glb'), height=1.15)


# ---------------------------------------------------------------- creature 2_6
def sky_brute(out):
    """Sky brute: a broad cloud body with wind-blue arms and cheek dots."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .60), .40, (1.25, 1.0, 1.0)),   # broad cloud
        ('ellipsoid', (0, -.22, .70), .22, (1.0, .9, .7)),   # back lobe
        ('ellipsoid', (0, .10, 1.02), .22, (1.05, .95, .9)), # small head bump
    ], WHITE, root, cavity=1.0)
    head = pivot('Head', (0, .10, 1.02), body)
    eyes('brute', (0, .26, 1.06), .09, .065, head)
    for s in (-1, 1):
        ball('Cheek' + str(s), (s * .15, .24, .98), (.045, .04, .04), CHEEK, head, light=.1)
        arm = pivot('Arm' + str(s), (s * .38, 0, .68), body)
        limb('ArmMesh', (s * .34, 0, .70), (s * .50, .08, .36), .100, SKY, arm)
        ball('Fist' + str(s), (s * .52, .10, .32), (.11, .11, .10), SKY, arm)
        leg = pivot('Leg' + str(s), (s * .20, 0, .26), body)
        limb('LegMesh', (s * .18, 0, .30), (s * .24, .04, .05), .100, WHITE, leg)
        ball('FootPad' + str(s), (s * .24, .09, .04), (.12, .17, .06), BEAK, leg)
    core('brute', (0, .32, .58), .10, body)
    export(os.path.join(out, 'creature_2_6.glb'), height=1.35)


BUILDERS = [puffling, cloud_pup, ray_glider, balloon_sprite, nest_chick, storm_puff, sky_brute]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)