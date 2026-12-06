"""PuffRap Marsh creature remakes (Dec 6): seven new hand-designed characters.

The shipped biome-1 creatures were flat lathed primitives with painted faces.
These are rebuilt with the same contract as the Clover remakes (Root pivot,
Body mesh, Head/Leg*/Arm* pivots, GlassCore chest orb) but with a marsh
palette: water teal, lily green, mud brown and mist lilac, so the row reads
as wetlands instead of a recolored forest.

Metaball segments shrink inside their radius, so every limb/leaf starts deep
inside the parent volume and ends where the surface should read.

Run: blender -b --factory-startup -P scripts/blender/remake_puffrap1.py -- <output folder>
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import (ball, bake_ready, blob, core, eyes, finish_painted,
                            limb, pivot, top_light)

# PuffRap Marsh palette: wet teal, lily green, mud, mist, one amber pop.
TEAL = '5b8f85'
DEEP = '3f6b62'
MUD = '8a6a4a'
LILY = '7fae62'
PAD = '4c8a44'
MIST = 'c9d8e0'
AMBER = 'e2a03f'
BERRY = 'c66a86'
INK = '2b2320'
WHITE = 'f7f3e8'
TAN = 'd9b06a'


def export(path, height):
    bake_ready()
    forge.export(path, height)


# ---------------------------------------------------------------- creature 1_0
def reed_sprite(out):
    """Slim reed-child: tall teal body, leaf crown, watching the water line."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .60), .30, (.90, .85, 1.25)),    # slim upright body
        ('ellipsoid', (0, .02, 1.02), .22, (1.0, .95, .95)),  # head bump
        ('ellipsoid', (0, .10, .45), .16, (.8, .8, .9)),      # belly push
    ], TEAL, root, cavity=1.0)
    head = pivot('Head', (0, .02, 1.02), body)
    eyes('reed', (0, .20, 1.06), .10, .070, head)
    # Reed-leaf crown rooted inside the skull, leaves fanning apart.
    for s in (-1, 0, 1):
        blob('Reed' + str(s), [
            ('segment', (s * .04, .02, 1.14), (s * .13, .02, 1.44), .045),
            ('ellipsoid', (s * .15, .02, 1.50), .07, (1.0, .45, .9)),
        ], PAD, head, cavity=.4)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .24, 0, .70), body)
        limb('ArmMesh', (s * .20, 0, .72), (s * .40, .08, .46), .070, TEAL, arm)
        leg = pivot('Leg' + str(s), (s * .14, 0, .30), body)
        limb('LegMesh', (s * .12, 0, .34), (s * .16, .04, .07), .080, TEAL, leg)
        ball('FootPad' + str(s), (s * .16, .09, .06), (.10, .16, .07), TAN, leg)
    core('reed', (0, .24, .62), .08, body)
    export(os.path.join(out, 'creature_1_0.glb'), height=1.55)


# ---------------------------------------------------------------- creature 1_1
def lily_toad(out):
    """Squat lily toad: wide water-green body, pad hat, eyes on the skull top."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .40), .36, (1.15, 1.00, .72)),   # squat wide body
        ('ellipsoid', (0, .12, .34), .22, (.9, .9, .8)),      # throat push
    ], LILY, root, cavity=1.0)
    head = pivot('Head', (0, .06, .52), body)
    eyes('lily', (0, .16, .62), .13, .090, head)
    # Lily-pad hat: a flat disc rooted into the skull, notch carved by a second lobe.
    blob('PadHat', [
        ('ellipsoid', (0, -.02, .68), .26, (1.30, 1.30, .22)),
        ('segment', (0, -.02, .58), (0, -.02, .66), .10),
        ('carve', (0, .30, .68), (0, .02, .68), .05),
    ], PAD, head, cavity=.6)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .26, -.10, .26), body)
        limb('LegMesh', (s * .22, -.08, .30), (s * .34, -.16, .06), .095, LILY, leg)
        ball('FootPad' + str(s), (s * .34, -.10, .05), (.12, .17, .07), PAD, leg)
        arm = pivot('Arm' + str(s), (s * .24, .10, .30), body)
        limb('ArmMesh', (s * .20, .08, .32), (s * .30, .22, .10), .070, LILY, arm)
    core('lily', (0, .30, .34), .09, body)
    export(os.path.join(out, 'creature_1_1.glb'), height=1.00)


# ---------------------------------------------------------------- creature 1_2
def bog_turtle(out):
    """Bog turtle: low mud shell with a deep rim, teal head and stubby feet."""
    root = pivot('Root', (0, 0, 0))
    shell = blob('Body', [
        ('ellipsoid', (0, 0, .40), .36, (1.10, 1.15, .68)),   # shell dome
        ('ellipsoid', (0, 0, .30), .40, (1.16, 1.22, .38)),   # rim flare
        ('ellipsoid', (0, .10, .44), .20, (.9, .9, .7)),      # shell crown push
    ], MUD, root, cavity=1.0)
    head = pivot('Head', (0, .38, .40), shell)
    ball('Snout', (0, .54, .40), (.13, .13, .11), TEAL, head)
    eyes('turtle', (0, .46, .52), .065, .050, head)
    blob('Tail', [('ellipsoid', (0, -.46, .30), .07, (1.0, 1.2, 1.0))], MUD, shell, cavity=.5)
    for s in (-1, 1):
        for k, y in enumerate((.20, -.16)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .26, y, .22), shell)
            limb('LegMesh', (s * .22, y, .26), (s * .30, y * 1.2, .05), .080, MUD, leg)
            ball('FootPad%d' % (0 if s < 0 else 2) + str(k), (s * .30, y * 1.2 + .03, .04), (.10, .14, .06), TAN, leg)
    core('turtle', (0, .40, .24), .08, shell)
    export(os.path.join(out, 'creature_1_2.glb'), height=0.90)


# ---------------------------------------------------------------- creature 1_3
def mist_jelly(out):
    """Mist jelly: a floating pale dome with four trailing tendrils and no feet."""
    root = pivot('Root', (0, 0, 0))
    dome = blob('Body', [
        ('ellipsoid', (0, 0, .78), .34, (1.05, 1.05, .85)),   # dome bell
        ('ellipsoid', (0, 0, .62), .28, (1.0, 1.0, .55)),     # bell skirt
    ], MIST, root, cavity=.8)
    head = pivot('Head', (0, .10, .78), dome)
    eyes('mist', (0, .26, .80), .10, .070, head)
    for s in (-1, 1):
        for k, y in enumerate((.14, -.14)):
            blob('Tendril%d' % (0 if s < 0 else 2) + str(k), [
                ('segment', (s * .14, y, .60), (s * .18, y * 1.3, .34), .035),
                ('segment', (s * .18, y * 1.3, .34), (s * .14, y * 1.1, .16), .030),
            ], DEEP, dome, cavity=.3)
    core('mist', (0, .22, .70), .07, dome)
    export(os.path.join(out, 'creature_1_3.glb'), height=1.10)


# ---------------------------------------------------------------- creature 1_4
def cattail_sprite(out):
    """Cattail sprite: deep-teal body under a brown cattail spike head."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .28, (1.0, .90, 1.20)),    # upright body
        ('ellipsoid', (0, .06, .42), .16, (.85, .85, .9)),    # belly push
        ('ellipsoid', (0, .02, .86), .18, (1.0, .95, .90)),   # neck into the spike
    ], DEEP, root, cavity=1.0)
    head = pivot('Head', (0, .02, .92), body)
    # The cattail spike: fat sausage rooted into the skull, tapering to a stem tip.
    blob('Spike', [
        ('ellipsoid', (0, .02, 1.08), .12, (.80, .80, 1.50)),
        ('segment', (0, .02, 1.22), (0, .02, 1.38), .035),
    ], MUD, head, cavity=.7)
    eyes('cattail', (0, .10, 1.10), .055, .045, head)
    for s in (-1, 1):
        # Long drooping leaf arms rooted inside the body.
        blob('Leaf' + str(s), [
            ('segment', (s * .20, 0, .66), (s * .42, .06, .40), .055),
            ('ellipsoid', (s * .46, .07, .34), .06, (1.2, .5, .8)),
        ], PAD, body, cavity=.4)
        leg = pivot('Leg' + str(s), (s * .13, 0, .28), body)
        limb('LegMesh', (s * .11, 0, .32), (s * .15, .04, .06), .075, DEEP, leg)
        ball('FootPad' + str(s), (s * .15, .08, .05), (.10, .15, .06), TAN, leg)
    core('cattail', (0, .24, .55), .08, body)
    export(os.path.join(out, 'creature_1_4.glb'), height=1.45)


# ---------------------------------------------------------------- creature 1_5
def newt_drake(out):
    """Amber newt: low horizontal body, berry frills and a tapering tail."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .44), .28, (.90, 1.25, .80)),    # horizontal body
        ('ellipsoid', (0, .32, .52), .21, (1.0, .95, .90)),   # head bump
        ('segment', (0, -.30, .42), (0, -.70, .34), .10),     # tail base
        ('segment', (0, -.70, .34), (0, -.92, .30), .05),     # tail tip
    ], AMBER, root, cavity=.9)
    head = pivot('Head', (0, .32, .52), body)
    eyes('newt', (0, .46, .58), .09, .065, head)
    for s in (-1, 1):
        blob('Frill' + str(s), [
            ('ellipsoid', (s * .24, .24, .60), .09, (.35, 1.0, .85)),
        ], BERRY, head, cavity=.4)
    for s in (-1, 1):
        for k, y in enumerate((.16, -.14)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .20, y, .26), body)
            limb('LegMesh', (s * .17, y, .30), (s * .26, y * 1.2, .05), .070, AMBER, leg)
    core('newt', (0, .26, .38), .08, body)
    export(os.path.join(out, 'creature_1_5.glb'), height=0.95)


# ---------------------------------------------------------------- creature 1_6
def bog_brute(out):
    """Bog brute: broad mud body with moss shoulders, thick arms and a small head."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .60), .44, (1.10, 1.00, 1.05)),  # broad mud body
        ('ellipsoid', (0, .06, .50), .26, (.95, .95, .9)),    # chest push
        ('ellipsoid', (0, .08, 1.06), .24, (1.05, .95, .90)), # small head bump
    ], MUD, root, cavity=1.0)
    head = pivot('Head', (0, .08, 1.06), body)
    eyes('brute', (0, .26, 1.10), .10, .070, head)
    for s in (-1, 1):
        blob('Moss' + str(s), [
            ('ellipsoid', (s * .30, -.04, .84), .15, (1.1, 1.0, .7)),
        ], LILY, body, cavity=.6)
        arm = pivot('Arm' + str(s), (s * .36, 0, .72), body)
        limb('ArmMesh', (s * .32, 0, .74), (s * .48, .10, .32), .105, MUD, arm,
             foot_size=None)
        ball('Fist' + str(s), (s * .50, .12, .28), (.12, .12, .11), MUD, arm)
        leg = pivot('Leg' + str(s), (s * .20, 0, .28), body)
        limb('LegMesh', (s * .18, 0, .32), (s * .24, .04, .05), .110, MUD, leg)
        ball('FootPad' + str(s), (s * .24, .09, .04), (.13, .18, .07), TAN, leg)
    core('brute', (0, .34, .60), .10, body)
    export(os.path.join(out, 'creature_1_6.glb'), height=1.40)


BUILDERS = [reed_sprite, lily_toad, bog_turtle, mist_jelly, cattail_sprite, newt_drake, bog_brute]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)