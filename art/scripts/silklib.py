# Jade Caravan asset helpers (original low-poly). Blender Z-up, metres. Run inside Blender via MCP.
import bpy, bmesh, math
from mathutils import Euler, Vector, Matrix
OUT = "/workspace/silk-road-mmo/art/glb/"
def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
    for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)
def mat(name, col, rough=0.8, metal=0.0, emit=None, es=2.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    col = tuple(c ** 2.2 for c in col)   # palette is authored in sRGB; Blender/glTF base colour is linear
    if emit: emit = tuple(c ** 2.2 for c in emit)
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1); b.inputs["Emission Strength"].default_value = es
    return m
def _mk(name, bm, m, loc, rot, smooth=False):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    o.location = loc; o.rotation_euler = Euler([math.radians(a) for a in rot], 'XYZ')
    me.materials.append(m)
    for p in me.polygons: p.use_smooth = smooth
    return o
def box(size, loc, m, rot=(0, 0, 0), name="box"):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0); bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    return _mk(name, bm, m, loc, rot)
def cyl(r, h, loc, m, seg=12, r2=None, rot=(0, 0, 0), smooth=False, name="cyl"):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=h)
    return _mk(name, bm, m, loc, rot, smooth)
def sph(r, loc, m, scale=(1, 1, 1), seg=10, rings=7, rot=(0, 0, 0), smooth=True, name="sph"):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    return _mk(name, bm, m, loc, rot, smooth)
def roof(w, d, h, loc, m, flare=0.35, name="roof"):
    """Hip roof with flared eaves and upturned corners (stylised Tang-era look)."""
    bm = bmesh.new()
    x, y = w / 2, d / 2; fx, fy = x + flare, y + flare
    rx, ry = max(x * 0.25, 0.05), max(y * 0.05, 0.05)
    lo = [bm.verts.new(v) for v in [(-fx, -fy, 0.15), (fx, -fy, 0.15), (fx, fy, 0.15), (-fx, fy, 0.15)]]
    mid = [bm.verts.new(v) for v in [(-x * 0.8, -y * 0.8, h * 0.35), (x * 0.8, -y * 0.8, h * 0.35), (x * 0.8, y * 0.8, h * 0.35), (-x * 0.8, y * 0.8, h * 0.35)]]
    top = [bm.verts.new(v) for v in [(-rx, -ry, h), (rx, -ry, h), (rx, ry, h), (-rx, ry, h)]]
    for i in range(4):
        j = (i + 1) % 4
        bm.faces.new((lo[i], lo[j], mid[j], mid[i])); bm.faces.new((mid[i], mid[j], top[j], top[i]))
    bm.faces.new(top); bm.faces.new(list(reversed(lo)))
    o = _mk(name, bm, m, loc, (0, 0, 0))
    for sx, sy in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:   # upturned corner tips
        c = cyl(0.12, 0.6, (loc[0] + sx * fx * 1.02, loc[1] + sy * fy * 1.02, loc[2] + 0.35), m, seg=4, r2=0.0,
                rot=(-sy * 35, sx * 35, 0))
    ridge = box((rx * 2 + 0.3, 0.25, 0.25), (loc[0], loc[1], loc[2] + h + 0.08), m)
    return o
def export(name, root_offset=None):
    C = bpy.context; objs = [o for o in C.scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    C.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join(); o = C.object; o.name = name
    tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", use_selection=True, export_format='GLB', export_apply=True, export_materials='EXPORT')
    return tris
