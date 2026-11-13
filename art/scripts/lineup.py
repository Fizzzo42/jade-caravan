import sys, json, math; sys.path.insert(0, "/workspace/blender-fish-test/B/mcp")
from client import run, shot
names = sys.argv[2].split(","); out = sys.argv[1]; dist = float(sys.argv[3]) if len(sys.argv) > 3 else 40
code = f"""
import bpy, math
from mathutils import Euler, Vector
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
x = 0.0
for n in {names!r}:
    bpy.ops.import_scene.gltf(filepath='/workspace/silk-road-mmo/art/glb/' + n + '.glb')
    objs = bpy.context.selected_objects
    w = max(max(o.dimensions.x, o.dimensions.y) for o in objs)
    for o in objs: o.location.x += x + w / 2
    x += w + 1.5
for a in bpy.context.screen.areas:
    if a.type == 'VIEW_3D':
        sp = a.spaces.active; sp.shading.type = 'MATERIAL'; sp.overlay.show_overlays = False
        r = sp.region_3d; r.view_perspective = 'PERSP'
        r.view_rotation = Euler((math.radians(70), 0, math.radians(20)), 'XYZ').to_quaternion()
        r.view_location = Vector((x / 2, 0, 3)); r.view_distance = {dist}; sp.lens = 50
"""
print(run(code).get("status")); print(shot(out, 1400))
