"""High-detail kit for Wildforge remakes.

Metaball blobs read as plain clay; this kit adds the detail that makes a prop
or character read as professional: bevelled hard-surface primitives that catch
light, panel seams, rivets, straps and buckles, expressive faces (brows, nose,
mouth, blush) instead of dot eyes, and multi-tone vertex paint (height
gradients, grain jitter) so surfaces are not one flat colour.
All colours are sRGB hex. Everything parents like the forge helpers.
"""
import math
import random
import bpy
import bmesh
from mathutils import Vector
import forge


def _active(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def _bevel(o, width, segments=3):
    if width <= 0:
        return
    m = o.modifiers.new('Bevel', 'BEVEL')
    m.width = width
    m.segments = segments
    m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(40)
    _active(o)
    bpy.ops.object.modifier_apply(modifier=m.name)


def _scale_apply(o, scale):
    o.scale = scale
    _active(o)
    bpy.ops.object.transform_apply(scale=True)


def box(name, loc, scale, hex, parent=None, bevel=.02, cavity=.35):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.active_object
    o.name = name
    _scale_apply(o, scale)
    if parent:
        o.parent = parent
    _bevel(o, bevel)
    forge.paint(o, hex, cavity=cavity)
    return o


def cyl(name, loc, r, depth, hex, parent=None, rot=(0, 0, 0), verts=16, bevel=.012, cavity=.3):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth,
                                        location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if parent:
        o.parent = parent
    _bevel(o, bevel)
    for p in o.data.polygons:
        p.use_smooth = True
    forge.paint(o, hex, cavity=cavity)
    return o


def cone(name, loc, r1, r2, depth, hex, parent=None, rot=(0, 0, 0), verts=12, cavity=.2):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2,
                                    depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    if parent:
        o.parent = parent
    _bevel(o, .008)
    forge.paint(o, hex, cavity=cavity)
    return o


def sphere(name, loc, size, hex, parent=None, cavity=.15, seg=20, ring=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=ring, location=loc)
    o = bpy.context.active_object
    o.name = name
    _scale_apply(o, size)
    if parent:
        o.parent = parent
    for p in o.data.polygons:
        p.use_smooth = True
    forge.paint(o, hex, cavity=cavity)
    return o


def tint(obj, hex, amount, top=False):
    """Blend vertex colours toward hex; with top=True fade in from below."""
    mesh = obj.data
    attr = mesh.color_attributes['Col']
    base = forge.srgb(hex)
    zs = [v.co.z for v in mesh.vertices]
    lo, hi = min(zs), max(zs)
    span = max(1e-6, hi - lo)
    for i, v in enumerate(mesh.vertices):
        c = attr.data[i].color
        t = amount
        if top:
            f = (v.co.z - lo) / span
            t = amount * (0.25 + 0.75 * f)
        attr.data[i].color = (c[0] + (base[0] - c[0]) * t,
                              c[1] + (base[1] - c[1]) * t,
                              c[2] + (base[2] - c[2]) * t, 1)


def grain(obj, hex, amount, seed=7):
    """Per-vertex random jitter toward hex: matte cloth / crust texture."""
    rnd = random.Random(seed)
    mesh = obj.data
    attr = mesh.color_attributes['Col']
    base = forge.srgb(hex)
    for i in range(len(mesh.vertices)):
        j = (rnd.random() - .5) * amount
        c = attr.data[i].color
        attr.data[i].color = (min(1, max(0, c[0] + base[0] * j)),
                              min(1, max(0, c[1] + base[1] * j)),
                              min(1, max(0, c[2] + base[2] * j)), 1)


def rivets(name, points, r, hex, parent):
    for i, p in enumerate(points):
        sphere(name + str(i), p, (r, r, r), hex, parent, cavity=0, seg=8, ring=6)


def seam(name, loc, scale, hex='1a1d26', parent=None):
    """Thin dark inset strip: panel line, gap or trim."""
    return box(name, loc, scale, hex, parent, bevel=0, cavity=0)


def strap(name, loc, scale, hex, parent, buckle_hex=None):
    o = box(name, loc, scale, hex, parent, bevel=.012, cavity=.25)
    if buckle_hex:
        box(name + 'Buckle', (loc[0], loc[1], loc[2]),
            (scale[0] * .28, scale[1] * 1.25, scale[2] * 1.25), buckle_hex,
            parent, bevel=.008, cavity=.1)
    return o


def face(head, R, ink='232733', white='ffffff', brow=None, blush=None,
         mouth='grin', tilt=.22):
    """Expressive face on a head pivot, front = +Y, radius R."""
    bh = brow or ink
    for sx in (-1, 1):
        sphere('EyeW', (sx * .34 * R, .80 * R, .08 * R),
               (.16 * R, .10 * R, .18 * R), white, head, cavity=0, seg=12, ring=8)
        sphere('EyeI', (sx * .34 * R, .88 * R, .07 * R),
               (.07 * R, .05 * R, .07 * R), ink, head, cavity=0, seg=10, ring=8)
        sphere('EyeGlint', (sx * .30 * R, .92 * R, .13 * R),
               (.03 * R, .02 * R, .03 * R), white, head, cavity=0, seg=8, ring=6)
        b = box('Brow', (sx * .34 * R, .82 * R, .30 * R),
                (.17 * R, .06 * R, .05 * R), bh, head, bevel=.008, cavity=0)
        b.rotation_euler = (0, sx * tilt, 0)
    sphere('Nose', (0, .96 * R, -.06 * R), (.10 * R, .12 * R, .10 * R),
           ink, head, cavity=0, seg=10, ring=8)
    if mouth == 'grin':
        sphere('Mouth', (0, .90 * R, -.30 * R), (.22 * R, .06 * R, .10 * R),
               ink, head, cavity=0, seg=12, ring=8)
        sphere('Tongue', (0, .92 * R, -.34 * R), (.12 * R, .04 * R, .05 * R),
               'ff6a7a', head, cavity=0, seg=10, ring=8)
    elif mouth == 'smile':
        sphere('Mouth', (0, .92 * R, -.28 * R), (.16 * R, .05 * R, .07 * R),
               ink, head, cavity=0, seg=12, ring=8)
    else:  # flat
        seam('Mouth', (0, .95 * R, -.28 * R), (.14 * R, .02 * R, .03 * R), ink, head)
    if blush:
        for sx in (-1, 1):
            sphere('Blush', (sx * .52 * R, .72 * R, -.12 * R),
                   (.11 * R, .05 * R, .08 * R), blush, head, cavity=0, seg=10, ring=8)