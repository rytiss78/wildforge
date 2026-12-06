"""Review helper: re-export glbs rotated so the weapon's up (+Y) becomes world
+Z, because preview.py frames models the way it frames creatures (Z up).
Review copies only; never shipped.

Run: blender -b --factory-startup -P scripts/blender/upright_for_preview.py -- <in folder> <out folder>
"""
import math
import os
import sys
import bpy
from mathutils import Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
src, out = argv[0], argv[1]
os.makedirs(out, exist_ok=True)
for name in sorted(os.listdir(src)):
    if not name.endswith('.glb'):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(src, name))
    # Cyclic axis permutation: old +Y (gun up) -> world +Z, old -Z (forward)
    # -> world +X, so the preview's Z-up front camera shows the side profile.
    rot = Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    for obj in bpy.context.scene.objects:
        if obj.parent is None:
            obj.matrix_world = rot @ obj.matrix_world
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name), export_format='GLB', export_yup=True)
    print('UPRIGHT', name)