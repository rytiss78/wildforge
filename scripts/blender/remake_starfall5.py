"""Starfall Space creature remakes (Dec 6): seven new hand-designed characters.

The shipped biome-5 creatures were flat lathed primitives with painted faces.
These are rebuilt with the same contract as the earlier remakes (Root pivot,
Body mesh, Head/Leg*/Arm* pivots, GlassCore chest orb) but with a deep-space
palette: void navy, nebula violet, comet ice and star gold, so the row reads as
a starfall bestiary instead of a recolored forest.

Metaball segments shrink inside their radius, so every limb/spike starts deep
inside the parent volume and ends where the surface should read.

Run: blender -b --factory-startup -P scripts/blender/remake_starfall5.py -- <output folder>
"""
import os
import sys
import bpy

sys.path.append(os.path.dirname(__file__))
import forge
from remake_clover0 import (ball, bake_ready, blob, core, eyes, finish_painted,
                            limb, pivot, top_light)

# Starfall palette: void navy, nebula violet, comet ice, star gold, panel blue.
VOID = '2e2a4a'
NEB = '9a6fb8'
STAR = 'f2d16b'
COMET = 'dfe8f0'
PANEL = '4f7fa8'
CHERRY = 'c6486a'
ICE = 'f7f3e8'
INK = '2b2320'


def export(path, height):
    bake_ready()
    forge.export(path, height)


# ---------------------------------------------------------------- creature 5_0
def comet_pup(out):
    """Comet pup: an ice-white pup with a trailing comet tail and a star crest."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .45), .28, (1.00, .95, .90)),    # round body
        ('ellipsoid', (0, .16, .58), .16, (1.0, .95, .9)),    # head bump
    ], COMET, root, cavity=1.0)
    # Comet tail: two shrinking segments trailing down-back.
    blob('Tail', [
        ('segment', (0, -.18, .42), (0, -.45, .50), .160),
        ('segment', (0, -.45, .50), (0, -.70, .60), .100),
    ], COMET, body, cavity=.4)
    head = pivot('Head', (0, .16, .58), body)
    eyes('comet', (0, .28, .56), .08, .055, head)
    blob('Crest', [
        ('segment', (0, .06, .68), (0, .06, .88), .050),
        ('ellipsoid', (0, .06, .90), .055, (.8, .8, 1.3)),
    ], STAR, head, cavity=.3)
    for s in (-1, 1):
        ball('Ear' + str(s), (s * .11, .12, .64), (.05, .04, .07), COMET, head)
        leg = pivot('Leg' + str(s), (s * .14, 0, .22), body)
        limb('LegMesh', (s * .12, 0, .26), (s * .16, .04, .05), .075, COMET, leg)
        ball('FootPad' + str(s), (s * .16, .08, .04), (.09, .14, .06), STAR, leg)
    core('comet', (0, .24, .38), .08, body)
    export(os.path.join(out, 'creature_5_0.glb'), height=1.00)


# ---------------------------------------------------------------- creature 5_1
def nebula_jelly(out):
    """Nebula jelly: a violet dome with star freckles and deep tentacle stubs."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .50), .34, (1.05, 1.00, .85)),   # dome
        ('ellipsoid', (0, 0, .28), .30, (1.15, 1.10, .35)),   # skirt frill
    ], NEB, root, cavity=1.0)
    head = pivot('Head', (0, .04, .52), body)
    eyes('neb', (0, .30, .45), .09, .060, head)
    for s in (-1, 1):
        ball('Freckle' + str(s), (s * .12, .30, .55), (.04, .035, .04), STAR, body, light=.1)
    ball('FreckleTop', (0, .31, .62), (.04, .035, .04), STAR, body, light=.1)
    for s in (-1, 1):
        for k, x in enumerate((.10, .22)):
            blob('Tent%d' % (0 if s < 0 else 2) + str(k), [
                ('segment', (s * x, 0, .24), (s * x * 1.15, 0, .08), .055),
            ], VOID, body, cavity=.3)
    core('neb', (0, .28, .36), .09, body)
    export(os.path.join(out, 'creature_5_1.glb'), height=1.10)


# ---------------------------------------------------------------- creature 5_2
def astro_crab(out):
    """Astro crab: a cherry crab with pincer arms under a comet-glass helmet dome."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .40), .30, (1.20, .95, .70)),    # wide crab body
        ('ellipsoid', (0, .10, .50), .16, (1.0, .95, .9)),    # head bump
    ], CHERRY, root, cavity=1.0)
    # Helmet: comet-glass dome over the head bump.
    blob('Helmet', [('ellipsoid', (0, .08, .50), .24, (1.00, 1.00, .85))], COMET, body, cavity=.2)
    head = pivot('Head', (0, .10, .50), body)
    eyes('astro', (0, .30, .50), .07, .055, head)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .26, .08, .38), body)
        limb('ArmMesh', (s * .22, .06, .40), (s * .38, .22, .42), .085, CHERRY, arm)
        ball('Claw' + str(s), (s * .44, .28, .44), (.10, .09, .09), CHERRY, arm)
        ball('Pincer' + str(s), (s * .46, .30, .52), (.05, .05, .06), ICE, arm, light=.1)
        leg = pivot('Leg' + str(s), (s * .22, -.06, .26), body)
        limb('LegMesh', (s * .18, -.04, .28), (s * .28, -.12, .05), .070, CHERRY, leg)
    core('astro', (0, .26, .34), .08, body)
    export(os.path.join(out, 'creature_5_2.glb'), height=0.95)


# ---------------------------------------------------------------- creature 5_3
def rocket_sprite(out):
    """Rocket sprite: a little rocket body with cherry nose, fins and star thruster."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .26, (.85, .85, 1.50)),    # tall hull
    ], COMET, root, cavity=1.0)
    blob('Nose', [
        ('ellipsoid', (0, 0, .95), .18, (.70, .70, 1.20)),
    ], CHERRY, body, cavity=.4)
    for s in (-1, 1):
        blob('Fin' + str(s), [
            ('ellipsoid', (s * .22, 0, .30), .12, (1.10, .50, 1.30)),
        ], CHERRY, body, cavity=.4)
    blob('RearFin', [('ellipsoid', (0, -.22, .30), .12, (.50, 1.10, 1.30))], CHERRY, body, cavity=.4)
    head = pivot('Head', (0, .04, .62), body)
    eyes('rocket', (0, .22, .62), .07, .050, head)
    ball('Thruster', (0, 0, .16), (.07, .07, .07), STAR, body, light=.15)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .10, 0, .20), body)
        limb('LegMesh', (s * .09, 0, .24), (s * .12, .04, .05), .055, CHERRY, leg)
    core('rocket', (0, .22, .48), .07, body)
    export(os.path.join(out, 'creature_5_3.glb'), height=1.20)


# ---------------------------------------------------------------- creature 5_4
def void_moth(out):
    """Void moth: a navy moth body with violet wings freckled with stars."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .50), .22, (.80, .90, 1.20)),    # slim body
        ('ellipsoid', (0, .04, .80), .15, (1.0, .95, .9)),    # head bump
    ], VOID, root, cavity=1.0)
    head = pivot('Head', (0, .04, .80), body)
    eyes('void', (0, .16, .82), .07, .055, head)
    for s in (-1, 1):
        blob('Wing' + str(s), [
            ('ellipsoid', (s * .30, -.08, .60), .26, (1.30, .20, 1.10)),
        ], NEB, body, cavity=.4)
        ball('WingStar' + str(s), (s * .32, -.03, .62), (.05, .03, .05), STAR, body, light=.1)
        blob('Antenna' + str(s), [
            ('segment', (s * .05, .08, .90), (s * .14, .12, 1.04), .025),
        ], VOID, head, cavity=.3)
        ball('AntTip' + str(s), (s * .15, .13, 1.06), (.035, .035, .035), STAR, head, light=.1)
        leg = pivot('Leg' + str(s), (s * .10, 0, .26), body)
        limb('LegMesh', (s * .09, 0, .30), (s * .12, .04, .06), .050, VOID, leg)
    core('void', (0, .18, .50), .07, body)
    export(os.path.join(out, 'creature_5_4.glb'), height=1.00)


# ---------------------------------------------------------------- creature 5_5
def satellite_sprite(out):
    """Satellite sprite: a comet box body with solar panel wings and a dish face."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .50), .26, (1.00, .80, 1.00)),   # boxy body
    ], COMET, root, cavity=1.0)
    for s in (-1, 1):
        blob('Strut' + str(s), [
            ('segment', (s * .20, 0, .50), (s * .30, 0, .50), .030),
        ], ICE, body, cavity=.3)
        blob('Panel' + str(s), [
            ('ellipsoid', (s * .40, 0, .50), .20, (1.20, .15, .80)),
        ], PANEL, body, cavity=.4)
    blob('Dish', [('ellipsoid', (0, .24, .55), .10, (1.00, .50, 1.00))], ICE, body, cavity=.3)
    head = pivot('Head', (0, .04, .56), body)
    eyes('sat', (0, .20, .56), .08, .055, head)
    blob('Mast', [
        ('segment', (0, 0, .74), (0, 0, .92), .030),
        ('ellipsoid', (0, 0, .94), .045, (.8, .8, 1.2)),
    ], STAR, body, cavity=.3)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .12, 0, .26), body)
        limb('LegMesh', (s * .10, 0, .30), (s * .14, .04, .05), .060, COMET, leg)
    core('sat', (0, .20, .42), .07, body)
    export(os.path.join(out, 'creature_5_5.glb'), height=0.95)


# ---------------------------------------------------------------- creature 5_6
def star_brute(out):
    """Star brute: a gold star-bodied brute with five blunt spikes and stub arms."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .65), .40, (1.15, 1.00, 1.05)),  # broad body
        ('ellipsoid', (0, .06, .50), .25, (.95, .95, .9)),    # chest push
    ], STAR, root, cavity=1.0)
    # Five blunt star spikes rooted deep inside the body.
    blob('Spikes', [
        ('segment', (0, 0, .95), (0, 0, 1.28), .100),         # top
        ('segment', (.34, 0, .72), (.58, 0, .80), .090),      # right
        ('segment', (-.34, 0, .72), (-.58, 0, .80), .090),    # left
        ('segment', (0, .32, .62), (0, .54, .66), .090),      # front
        ('segment', (0, -.32, .62), (0, -.54, .66), .090),    # back
    ], STAR, body, cavity=.4)
    head = pivot('Head', (0, .08, .80), body)
    eyes('brute', (0, .36, .75), .09, .070, head)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .34, 0, .48), body)
        limb('ArmMesh', (s * .30, 0, .50), (s * .50, .10, .26), .095, STAR, arm)
        leg = pivot('Leg' + str(s), (s * .18, 0, .28), body)
        limb('LegMesh', (s * .16, 0, .32), (s * .22, .04, .05), .095, STAR, leg)
        ball('FootPad' + str(s), (s * .22, .08, .04), (.11, .16, .06), COMET, leg)
    core('brute', (0, .34, .58), .10, body)
    export(os.path.join(out, 'creature_5_6.glb'), height=1.45)


BUILDERS = [comet_pup, nebula_jelly, astro_crab, rocket_sprite, void_moth, satellite_sprite, star_brute]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)