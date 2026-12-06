"""Junkyard Planet (biome 6) glb pilot: Trashcan Stan, Bolt Bug, Lamp Lurker.

Three replacement candidates for the procedural CartoonBook builds, authored on the
same helper stack as the October pilot (bmesh cages, creases, subdivision, baked
cavity and top-down light) with the shipped node contract: Body pivot, CoreSocket
pivot, GlassCore + gilt rims. Designs and win test: native/docs/model-designs-2026-12.md.

Run: blender -b --factory-startup -P scripts/blender/pilot_junkyard.py -- <output folder>
Writes creature_6_0.glb, creature_6_4.glb, creature_6_6.glb into the folder.
Blender axes: x right, y front, z up (glTF -Z front after export).
"""
import math
import os
import sys

sys.path.append(os.path.dirname(__file__))
import forge
from pilot import TAU, cone, core, ellipsoid, flat_special_surfaces, grid_shell, lathe, slab, torus, tube


def stan(out):
    """Trashcan Stan: upright dented tin, lid hinged open, two stalk eyes over the rim."""
    forge.reset()
    body = forge.pivot('Body', (0, 0, 0))
    tin = '3fd0c9'; dark = '23857f'; tooth = 'f4ecd8'
    # Two-tone shell: the dark lower half gives the silhouette a readable waist
    # at gameplay distance (Dec 6 win test: one flat teal read as a plain can).
    lathe('BinShellLow', [(.16, .34, .34, 0), (.34, .40, .38, 0), (.62, .44, .40, 0)], dark,
          body, segments=10, level=1, creased=(1,), crease_value=.85)
    lathe('BinShellHigh', [(.62, .44, .40, 0), (.86, .42, .38, 0), (1.02, .40, .36, 0)], tin,
          body, segments=10, level=1, creased=(1,), crease_value=.85)
    torus('BinRim', (0, .62, 0), .45, .05, dark, body)
    socket = forge.pivot('CoreSocket', (0, .72, 0), body)
    core(socket, .40, .21, .27)
    # Rim teeth point up; they are the grin the front view reads at distance.
    for x in (-.30, -.15, 0, .15, .30):
        cone('RimTooth', (x, .36, 1.06), (x * .92, .38, 1.28), .075, tooth, body)
    # The lid is hinged at the back rim: build it flat in world space, parent it to the
    # Lid pivot, then rotate the pivot so the whole lid + its face teeth swing together.
    lid = forge.pivot('Lid', (0, -.34, 1.06), body)
    slab('LidTop', [(-.40, -.34), (-.42, -.10), (-.34, .30), (-.16, .40),
                    (.16, .40), (.34, .30), (.42, -.10), (.40, -.34)], .06, tin,
         lid, 'xy', (0, 0, 1.06), level=1, crease_value=.85)
    slab('LidGrin', [(-.30, .96), (.30, .96), (.24, .88), (.16, .94), (.08, .86),
                     (0, .92), (-.08, .86), (-.16, .94), (-.24, .88)], .03, tooth,
         lid, 'xz', (0, .42, 0), level=0)
    for y in (.02, .14, .26):
        slab('PeelStrip', [(-.12, y), (.26, y - .05), (.30, y + .02), (-.10, y + .07)],
             .02, 'c9e85a', lid, 'xy', (0, 0, 1.12), level=0)
    lid.rotation_euler = (.55, 0, 0)
    for s in (-1, 1):
        tube('Stalk', (s * .16, 1.02, -.10), (s * .26, 1.42, -.16), .075, .05, 'ff9a3c', body)
        ellipsoid('EyeSclera', (s * .26, 1.46, -.17), (.17, .17, .17), tooth, body)
        ellipsoid('EyeIris', (s * .26, 1.46, -.32), (.07, .07, .04), '2b2bff', body)
    for hip, foot in [((-.24, .20, -.15), (-.34, .04, -.20)), ((.24, .20, -.15), (.34, .04, -.20)),
                      ((0, .20, .25), (0, .04, .38))]:
        tube('Leg', hip, foot, .07, .05, 'ff9a3c', body)
        cone('Boot', foot, (foot[0] * 1.3, foot[1], foot[2] * 1.5 - .06), .08, '8a4a2a', body)
    flat_special_surfaces()
    forge.export(os.path.join(out, 'creature_6_0.glb'))


def bolt(out):
    """Bolt Bug: a horizontal T — wide wing bar over a caged plug body with the orb exposed."""
    forge.reset()
    body = forge.pivot('Body', (0, 0, 0))
    steel = '5b5f63'; pale = 'e6fbff'
    # Three cage bars leave the glass orb readable between them; the nut and cap frame it.
    # Dec 6 win test: at distance the flat horizontal wing bar read as a puddle.
    # The body now sits higher on longer legs and the wings carry dihedral, so the
    # silhouette is a bug in flight rather than a slab on the ground.
    for i in range(3):
        a = TAU * i / 3 + TAU / 12
        tube('MetalCageBar', (math.cos(a) * .22, math.sin(a) * .22, .55),
             (math.cos(a) * .22, math.sin(a) * .22, 1.18), .04, .034, steel, body)
    lathe('MetalCap', [(1.18, .22, .22, 0), (1.26, .15, .15, 0), (1.34, .06, .06, 0)],
          '8f8f8f', body, segments=8, level=1)
    torus('MetalNut', (0, 0, .80), .25, .055, '8f8f8f', body)
    socket = forge.pivot('CoreSocket', (0, 0, .72), body)
    core(socket, .34, .18, .22)
    cone('SparkTerminal', (0, 1.34, 0), (0, 1.52, 0), .06, 'b6ff3a', body)
    for s in (-1, 1):
        def blade(u, v, s=s):
            return (s * (.20 + u * .90), (v - .5) * (.42 * (1 - u * .55)), .92 + u * .22)
        grid_shell('WingBlade', blade, 10, 4, .03, pale, body)
        def ridge(u, v, s=s):
            chord = .42 * (1 - u * .55)
            return (s * (.20 + u * .90), -chord * .5 + v * .04, .92 + u * .22)
        grid_shell('WingEdge', ridge, 10, 1, .02, '9ab8c4', body)
    ellipsoid('LensSocket', (0, .92, -.18), (.22, .07, .17), '2b2a2c', body)
    ellipsoid('LensEye', (0, .92, -.23), (.19, .12, .14), '7dfffb', body)
    for i in range(6):
        a = TAU * i / 6 + TAU / 12
        tube('WireLeg', (math.cos(a) * .16, math.sin(a) * .16, .55),
             (math.cos(a) * .34, math.sin(a) * .34, .02), .032, .018, steel, body)
    flat_special_surfaces()
    forge.export(os.path.join(out, 'creature_6_4.glb'))


def lurker(out):
    """Lamp Lurker: bent question-mark pole with a caged lantern head and a coiled cable tail."""
    forge.reset()
    body = forge.pivot('Body', (0, 0, 0))
    pole = '4fd0ff'; deep = '2b8ad6'; steel = '5b5f63'
    # Dec 6 win test: the thin pole vanished at distance. Heavier pole, wider cage
    # and a bigger lantern head keep the lamp-creature read at gameplay scale.
    lathe('Pedestal', [(0, .62, .62, 0), (.12, .56, .56, 0), (.26, .40, .40, 0)], deep,
          body, segments=10, level=1)
    tube('PoleLower', (0, .20, 0), (0, 1.40, .15), .16, .12, pole, body)
    ellipsoid('Elbow', (0, 1.40, .15), (.16, .16, .16), pole, body)
    tube('PoleUpper', (0, 1.40, .15), (0, 2.00, -.15), .13, .10, pole, body)
    tube('Cable', (0, .12, .25), (0, .40, .70), .05, .04, '2b2a2c', body)
    tube('Cable', (0, .40, .70), (0, .18, .95), .04, .03, '2b2a2c', body)
    tube('Cable', (0, .18, .95), (0, .06, 1.20), .03, .02, '2b2a2c', body)
    # Lantern cage: two rings and four bars around the orb, cap cone on top at 2.6 m.
    torus('MetalRingTop', (0, 2.15, -.15), .34, .045, steel, body)
    torus('MetalRingBottom', (0, 1.75, -.15), .34, .045, steel, body)
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        tube('MetalCageBar', (math.cos(a) * .32, -.15 + math.sin(a) * .32, 1.75),
             (math.cos(a) * .32, -.15 + math.sin(a) * .32, 2.15), .04, .04, steel, body)
    cone('MetalCap', (0, 2.40, -.15), (0, 2.62, -.15), .18, deep, body)
    socket = forge.pivot('CoreSocket', (0, 1.95, -.15), body)
    core(socket, .38, .20, .25)
    ellipsoid('BulbSocket', (0, 1.95, -.42), (.26, .21, .07), '2b2a2c', body)
    ellipsoid('BulbEye', (0, 1.95, -.47), (.24, .18, .12), 'fff36a', body)
    slab('Grin', [(-.16, .04), (.16, .04), (.14, -.02), (.08, -.08), (.02, -.02),
                  (-.04, -.09), (-.10, -.02), (-.16, 0)], .03, '2b2a2c', body,
         'xz', (0, -.40, 1.66), level=0)
    for s in (-1, 1):
        tube('Leg', (s * .22, .30, 0), (s * .34, .06, -.06), .12, .09, pole, body)
        cone('Foot', (s * .34, .06, -.06), (s * .46, .02, -.12), .09, '2b2a2c', body)
    flat_special_surfaces()
    forge.export(os.path.join(out, 'creature_6_6.glb'))


if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    stan(out); bolt(out); lurker(out)