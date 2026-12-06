"""Clover Woods creature remakes (Dec 6): six new hand-designed characters.

The shipped biome-0 creatures were flat lathed primitives with no faces. These
are rebuilt as rounded sculpt-like characters: fused metaball bodies, eyes with
sclera and pupils, stubby animated limbs on Leg*/Arm* pivots, a Head pivot for
idle sway and the GlassCore health orb in a chest socket. Node names, pivots
and the core socket match the shipped contract so StyleModel and bake_models
pick them up unchanged.

Metaball segments shrink inside their radius, so every limb/ear/sprout starts
deep inside the parent volume and ends where the surface should read, otherwise
the joint detaches into a floating stick.

Run: blender -b --factory-startup -P scripts/blender/remake_clover0.py -- <output folder>
Blender axes: x right, y front, z up (glTF -Z front after export).
"""
import math
import os
import sys
import bpy
from mathutils import Vector

sys.path.append(os.path.dirname(__file__))
import forge

TAU = math.tau

# Clover Woods palette: fresh greens, warm bark, cream paper, one pop per creature.
GREEN = '6fae5c'
DEEP = '4c8a44'
MOLD = '5d9a4e'
TAN = 'd9b06a'
BARK = '8a5a3b'
CREAM = 'f4e9d0'
PALE = 'dfe6da'
POP = 'e2725b'
BUTTER = 'f2d16b'
INK = '2b2320'
WHITE = 'f7f3e8'


def top_light(obj, light):
    """Painted top-down light so forms read as lit volumes (forge.paint already
    baked the cavity; this only lifts the upward-facing rolls)."""
    mesh = obj.data
    attribute = mesh.color_attributes['Col']
    zs = [(obj.matrix_world @ v.co).z for v in mesh.vertices]
    low, high = min(zs), max(zs)
    for i, z in enumerate(zs):
        f = (1 - light) + light * ((z - low) / max(high - low, 1e-4)) * 1.4
        r, g, b, a = attribute.data[i].color
        attribute.data[i].color = (min(1, r * f), min(1, g * f), min(1, b * f), a)
    return obj


def finish_painted(obj, hex_value, parent, cavity=1.0, light=.30):
    forge.finish(obj, hex_value, parent, cavity)
    return top_light(obj, light)


def bake_ready():
    """Make a scene the shipped Godot pipeline can actually read.

    PaintedBatch.collect only walks Node3D children and stops at any mesh, so a
    pivot parented under a mesh is invisible to the bake (the first Clover bake
    merged only the Body and dropped every limb, eye and core). Re-attach any
    child of a mesh to the mesh's own parent, preserving world transforms, so
    every part hangs off a Root-level pivot or mesh.

    The toon bake takes flat per-node color from the imported material albedo,
    and the glTF exporter writes baseColorFactor from the unlinked Base Color
    default; forge.material drives Base Color from the 'Col' vertex-color node,
    which exports as white and rendered the whole creature pale. Restore the
    flat hex as the material default (vertex colors stay for the non-baked path).
    """
    bpy.context.view_layer.update()
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']

    def depth(obj):
        d = 0
        parent = obj.parent
        while parent:
            d += 1
            parent = parent.parent
        return d

    for mesh in sorted(meshes, key=depth, reverse=True):
        for child in list(mesh.children):
            world = child.matrix_world.copy()
            basis = child.matrix_basis.copy()
            child.parent = mesh.parent
            if mesh.parent:
                child.matrix_parent_inverse = mesh.parent.matrix_world.inverted() @ world @ basis.inverted()
            else:
                child.matrix_basis = world
    for mat in bpy.data.materials:
        if not mat.name.startswith('Flesh_'):
            continue
        tree = mat.node_tree
        for node in list(tree.nodes):
            if node.type == 'VERTEX_COLOR':
                for output in node.outputs:
                    for link in list(output.links):
                        tree.links.remove(link)
                tree.nodes.remove(node)
        tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value = (
            *forge.srgb(mat.name[6:]), 1)


def export(path, height):
    bake_ready()
    forge.export(path, height)


def blob(name, elements, hex_value, parent=None, cavity=1.0, light=.30, voxel=.02):
    # forge.blob already smooths, paints the cavity and attaches; add top light only.
    obj = forge.blob(name, elements, hex_value, parent, cavity, voxel)
    return top_light(obj, light)


def ball(name, center, size, hex_value, parent=None, light=.25):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, location=center)
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return finish_painted(obj, hex_value, parent, 0.0, light)


def eyes(tag, center, spread, radius, parent):
    """Sclera + pupil pair on the +Y face; parented so the head sway carries them."""
    x, y, z = center
    for s in (-1, 1):
        ball(tag + 'EyeWhite', (x + s * spread, y, z), (radius, radius * .8, radius), WHITE, parent, light=.10)
        ball(tag + 'EyePupil', (x + s * spread, y + radius * .72, z + radius * .05), (radius * .45, radius * .4, radius * .5), INK, parent, light=.0)


def core(tag, position, radius, parent):
    orb = ball(tag + 'GlassCore', position, (radius, radius, radius), 'ff5a4e', parent, light=.0)
    orb.name = 'GlassCore'
    return orb


def limb(tag, hip, foot, radius, hex_value, parent, foot_size=None):
    """A tapered stub leg/arm: one segment capsule plus an optional foot pad.
    hip must sit inside the parent body so the joint reads attached."""
    a, b = Vector(hip), Vector(foot)
    obj = blob(tag, [('segment', tuple(a), tuple(b), radius)], hex_value, parent, cavity=.6, light=.22)
    if foot_size:
        ball(tag + 'Foot', foot, foot_size, hex_value, parent)
    return obj


def pivot(name, location, parent=None):
    return forge.pivot(name, location, parent)


# ---------------------------------------------------------------- creature 0_0
def sprout_imp(out):
    """Round sprout-headed imp: the first face players meet."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .55), .40, (.95, .85, 1.00)),   # belly
        ('ellipsoid', (0, .04, 1.02), .30, (1.0, .92, .85)),  # head bump
        ('ellipsoid', (0, .20, .48), .22, (.8, .8, .9)),      # tummy push
    ], GREEN, root, cavity=1.0)
    head = pivot('Head', (0, .04, 1.02), body)
    eyes('sprout', (0, .26, 1.06), .12, .085, head)
    # Leaf sprout crown rooted inside the skull, leaves tilting apart.
    for s in (-1, 1):
        blob('Sprout' + str(s), [
            ('segment', (s * .03, .02, 1.16), (s * .16, .02, 1.42), .06),
            ('ellipsoid', (s * .19, .02, 1.46), .10, (1.1, .5, .8)),
        ], DEEP, head, cavity=.4)
    for s in (-1, 1):
        arm = pivot('Arm' + str(s), (s * .30, 0, .72), body)
        limb('ArmMesh', (s * .24, 0, .74), (s * .48, .10, .46), .085, GREEN, arm)
        leg = pivot('Leg' + str(s), (s * .17, 0, .34), body)
        limb('LegMesh', (s * .15, 0, .40), (s * .20, .05, .08), .09, GREEN, leg)
        # Feet in warm tan so the stance reads against the grass.
        ball('FootPad' + str(s), (s * .20, .10, .07), (.13, .19, .08), TAN, leg)
    core('sprout', (0, .30, .60), .10, body)
    export(os.path.join(out, 'creature_0_0.glb'), height=1.37)


# ---------------------------------------------------------------- creature 0_1
def thistle_sprite(out):
    """Round sprite in a fused spiky thistle collar, wide and low."""
    root = pivot('Root', (0, 0, 0))
    # Clean sprite silhouette: one round body, one head bump, two ear tufts.
    els = [('ellipsoid', (0, 0, .50), .36, (1.05, .95, .95)),
           ('ellipsoid', (0, .06, .82), .22, (.95, .9, .8))]
    body = blob('Body', els, POP, root, cavity=1.0)
    head = pivot('Head', (0, .06, .82), body)
    eyes('thistle', (0, .24, .84), .10, .075, head)
    for s in (-1, 1):
        blob('EarTuft' + str(s), [('segment', (s * .09, .04, .96), (s * .20, .02, 1.20), .07)], DEEP, head, cavity=.4)
        arm = pivot('Arm' + str(s), (s * .28, .05, .55), body)
        limb('ArmMesh', (s * .22, .05, .56), (s * .38, .14, .40), .08, POP, arm)
    core('thistle', (0, .26, .40), .09, body)
    export(os.path.join(out, 'creature_0_1.glb'), height=1.09)


# ---------------------------------------------------------------- creature 0_2
def breeze_puff(out):
    """Tall three-lobe cloud puff with long ears: vertical silhouette."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .48), .40, (1.0, .9, .95)),
        ('ellipsoid', (0, 0, .86), .34, (1.0, .9, .95)),
        ('ellipsoid', (0, .02, 1.24), .28, (1.0, .9, .9)),
        ('segment', (0, -.24, .45), (0, -.50, .78), .09),  # tail wisp behind
    ], PALE, root, cavity=.9)
    head = pivot('Head', (0, .02, 1.24), body)
    eyes('puff', (0, .24, 1.26), .09, .07, head)
    for s in (-1, 1):
        blob('Ear' + str(s), [('segment', (s * .08, 0, 1.30), (s * .17, -.02, 1.84), .07)], DEEP, head, cavity=.4)
        arm = pivot('Arm' + str(s), (s * .24, 0, .88), body)
        limb('ArmMesh', (s * .18, 0, .90), (s * .34, .08, .68), .08, PALE, arm)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .15, 0, .28), body)
        limb('LegMesh', (s * .13, 0, .34), (s * .16, .03, .08), .08, PALE, leg)
        ball('FootPad' + str(s), (s * .16, .08, .07), (.11, .16, .07), TAN, leg)
    core('puff', (0, .28, .88), .09, body)
    export(os.path.join(out, 'creature_0_2.glb'), height=1.75)


# ---------------------------------------------------------------- creature 0_3
def moss_toad(out):
    """Squat mossy toad: carved smile, top-set eyes, four stubby legs."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .42), .48, (1.20, 1.05, .80)),
        ('ellipsoid', (0, .10, .72), .32, (1.15, .90, .70)),
        ('carve', (-.24, .44, .58), (.24, .44, .58), .06),  # smile groove
    ], MOLD, root, cavity=1.1)
    head = pivot('Head', (0, .10, .72), body)
    for s in (-1, 1):
        ball('EyeBump' + str(s), (s * .20, .02, .92), (.12, .12, .12), MOLD, head, light=.2)
    eyes('toad', (0, .18, .98), .20, .10, head)
    for i, (x, y) in enumerate([(-.26, -.30), (.26, -.30), (0, -.40)]):
        ball('Nub' + str(i), (x, y, .80), (.09, .09, .07), TAN, body, light=.2)
    for s in (-1, 1):
        for k, y in enumerate((.18, -.16)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .34, y, .24), body)
            limb('LegMesh', (s * .30, y, .26), (s * .52, y + .05, .05), .09, MOLD, leg)
            ball('FootPad' + str(s) + str(k), (s * .54, y + .07, .05), (.12, .16, .06), TAN, leg)
    core('toad', (0, .40, .48), .10, body)
    export(os.path.join(out, 'creature_0_3.glb'), height=1.49)


# ---------------------------------------------------------------- creature 0_4
def moth_bunny(out):
    """Fluffy bunny with side wings and outward-swept ears: wide soft mass."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .52), .38, (1.0, .95, 1.0)),
        ('ellipsoid', (0, .06, .92), .26, (.95, .9, .85)),
    ], TAN, root, cavity=1.0)
    head = pivot('Head', (0, .06, .92), body)
    eyes('bunny', (0, .24, .94), .10, .08, head)
    for s in (-1, 1):
        blob('Ear' + str(s), [
            ('segment', (s * .06, .02, 1.00), (s * .26, -.02, 1.44), .075),
            ('ellipsoid', (s * .29, -.03, 1.48), .09, (.9, .6, 1.3)),
        ], CREAM, head, cavity=.4)
        # Vertical oval wings swept fully behind the torso.
        ball('Wing' + str(s), (s * .30, -.28, .72), (.06, .30, .36), CREAM, body, light=.2)
        arm = pivot('Arm' + str(s), (s * .24, .06, .58), body)
        limb('ArmMesh', (s * .20, .06, .60), (s * .40, .16, .36), .07, TAN, arm)
    for s in (-1, 1):
        leg = pivot('Leg' + str(s), (s * .16, 0, .26), body)
        limb('LegMesh', (s * .14, 0, .32), (s * .18, .04, .07), .085, TAN, leg)
        ball('FootPad' + str(s), (s * .18, .09, .06), (.12, .17, .07), BARK, leg)
    ball('TailNub', (0, -.32, .40), (.10, .08, .10), CREAM, body, light=.2)
    core('bunny', (0, .30, .58), .09, body)
    export(os.path.join(out, 'creature_0_4.glb'), height=1.33)


# ---------------------------------------------------------------- creature 0_5
def beetle_tank(out):
    """Dome-shelled tank beetle: carved seam, six hook legs, cream horn."""
    root = pivot('Root', (0, 0, 0))
    # Dome shell over a belly lobe: the belly gives the six legs something to
    # root into (the dome alone is too narrow at leg height).
    shell = blob('Body', [
        ('ellipsoid', (0, -.10, .95), .48, (1.10, 1.15, .95)),
        ('ellipsoid', (0, 0, .55), .34, (1.10, 1.10, .80)),
        ('ellipsoid', (0, .52, .62), .32, (.95, .90, .90)),   # head juts out front
        ('carve', (0, -.60, 1.10), (0, .20, 1.32), .030),     # shell seam groove
    ], DEEP, root, cavity=1.1)
    head = pivot('Head', (0, .52, .62), shell)
    eyes('beetle', (0, .76, .64), .12, .075, head)
    for s in (-1, 1):
        for k, y in enumerate((.22, 0, -.22)):
            leg = pivot('Leg%d' % (0 if s < 0 else 3) + str(k), (s * .30, y, .45), shell)
            limb('LegMesh', (s * .26, y, .48), (s * .72, y * 1.3, .04), .075, BARK, leg)
    core('beetle', (0, .30, .42), .10, shell)
    export(os.path.join(out, 'creature_0_5.glb'), height=1.76)


# ---------------------------------------------------------------- creature 0_6
def truffle_hog(out):
    """Plump forest hog with a tan snout, deep ear tufts and spine nubs:
    the seventh Clover face, rooted low and wide like a burrower."""
    root = pivot('Root', (0, 0, 0))
    body = blob('Body', [
        ('ellipsoid', (0, 0, .48), .38, (1.05, .95, .85)),     # barrel belly
        ('ellipsoid', (0, .06, .68), .24, (1.0, .9, .9)),      # neck filler
        ('ellipsoid', (0, .10, .86), .26, (1.12, .95, .90)),   # head bump
        ('ellipsoid', (0, .18, .40), .20, (.9, .9, .8)),       # chest push
    ], BARK, root, cavity=1.0)
    head = pivot('Head', (0, .10, .86), body)
    # Snout juts from the face with two dark nostril dots.
    ball('Snout', (0, .34, .78), (.13, .12, .10), TAN, head)
    for s in (-1, 1):
        ball('Nostril' + str(s), (s * .05, .45, .79), (.022, .02, .026), INK, head, light=.0)
    eyes('hog', (0, .28, .94), .11, .075, head)
    for s in (-1, 1):
        blob('Ear' + str(s), [
            ('segment', (s * .12, .06, .98), (s * .22, .02, 1.10), .06),
            ('ellipsoid', (s * .25, .02, 1.13), .08, (1.1, .6, .8)),
        ], DEEP, head, cavity=.4)
    # Spine nubs and a stub tail read as burrow armour from behind.
    for k, (y, z, r) in enumerate([(-.30, .68, .10), (-.36, .50, .08), (-.34, .34, .06)]):
        blob('Nub' + str(k), [('ellipsoid', (0, y, z), r, (1.0, .8, 1.0))], DEEP, body, cavity=.5)
    blob('Tail', [('ellipsoid', (0, -.44, .58), .07, (1.0, 1.2, 1.0))], DEEP, body, cavity=.5)
    for s in (-1, 1):
        for k, y in enumerate((.16, -.16)):
            leg = pivot('Leg%d' % (0 if s < 0 else 2) + str(k), (s * .20, y, .28), body)
            limb('LegMesh', (s * .17, y, .34), (s * .24, y * 1.2, .06), .085, BARK, leg)
            ball('FootPad%d' % (0 if s < 0 else 2) + str(k), (s * .24, y * 1.2 + .04, .05), (.11, .15, .07), TAN, leg)
    core('hog', (0, .30, .48), .09, body)
    export(os.path.join(out, 'creature_0_6.glb'), height=1.20)


BUILDERS = [sprout_imp, thistle_sprite, breeze_puff, moss_toad, moth_bunny, beetle_tank, truffle_hog]

if __name__ == '__main__':
    out = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else '.'
    os.makedirs(out, exist_ok=True)
    for build in BUILDERS:
        forge.reset()
        build(out)