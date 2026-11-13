# usage: preview.py out.png name1,name2 dist [yaw_deg] [zc]
import sys, json, math; sys.path.insert(0, "/workspace/blender-fish-test/B/mcp")
from client import run, shot
names = sys.argv[2].split(","); out = sys.argv[1]; dist = float(sys.argv[3]); yaw = float(sys.argv[4]) if len(sys.argv) > 4 else 150
code = f"""
import bpy, math
from mathutils import Euler, Vector
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
x = 0.0; hmax = 0.0
for n in {names!r}:
    bpy.ops.import_scene.gltf(filepath='/workspace/silk-road-mmo/art/glb/' + n + '.glb')
    objs = [o for o in bpy.context.selected_objects if o.type == 'MESH']
    xs = [ (o.matrix_world @ Vector(c)).x for o in objs for c in o.bound_box]
    zs = [ (o.matrix_world @ Vector(c)).z for o in objs for c in o.bound_box]
    w = max(xs) - min(xs); hmax = max(hmax, max(zs))
    for o in bpy.context.selected_objects:
        if o.parent is None: o.location.x += x - min(xs)
    x += w + 0.6
for a in bpy.context.screen.areas:
    if a.type == 'VIEW_3D':
        sp = a.spaces.active; sp.shading.type = 'MATERIAL'; sp.overlay.show_overlays = False
        r = sp.region_3d; r.view_perspective = 'PERSP'
        r.view_rotation = Euler((math.radians(72), 0, math.radians({yaw})), 'XYZ').to_quaternion()
        r.view_location = Vector((x / 2 - 0.3, 0, hmax * 0.45)); r.view_distance = {dist}; sp.lens = 50
"""
print(run(code).get("status")); r = shot(out, 1400); print(r.get("status"))
