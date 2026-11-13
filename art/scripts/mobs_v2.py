# Jade Caravan - creature pass 2 (original designs). Chunky stylised MMO beasts built from primitives.
# Parts are exported as separate named meshes with pivots at joints so Godot can animate them:
#   body, head, tail, leg_fl/leg_fr/leg_bl/leg_br, wing_l/wing_r.  Facing +Y (Blender) == -Z in Godot.
R = {}
def ori(a, b):
    a = Vector(a); b = Vector(b); d = b - a
    q = d.normalized().to_track_quat('Z', 'Y'); e = q.to_euler('XYZ')
    return tuple((a + b) / 2), d.length, tuple(math.degrees(v) for v in e)
def seg(a, b, r1, r2, m, s=8, smooth=True):
    c, L, rot = ori(a, b); return cyl(r1, L, c, m, s, r2, rot=rot, smooth=smooth)
def spike(a, b, r, m, s=6): return seg(a, b, r, 0.0, m, s, smooth=False)
def tube(pts, r0, r1, m, s=8, joints=True):
    n = len(pts) - 1
    for i in range(n):
        ra = r0 + (r1 - r0) * i / n; rb = r0 + (r1 - r0) * (i + 1) / n
        seg(pts[i], pts[i + 1], ra, rb, m, s)
        if joints and i > 0: sph(ra, pts[i], m, seg=s, rings=5)
def arc(p0, d, n, bend, length):
    """points of a curve starting at p0, initial dir d, bending by vector `bend` per step."""
    pts = [Vector(p0)]; d = Vector(d).normalized(); b = Vector(bend)
    for i in range(n):
        d = (d + b).normalized(); pts.append(pts[-1] + d * (length / n))
    return [tuple(p) for p in pts]
def eye(p, r, iris, glow=None, look=(0, 1, 0.2)):
    sph(r, p, mat("eye_" + str(iris) + str(glow), iris, 0.15, 0, glow, 3) if glow else EYE, seg=8, rings=6)
    l = Vector(look).normalized() * r * 0.55; h = Vector(p) + l + Vector((0, 0, r * 0.35))
    sph(r * 0.28, tuple(h), mat("eye_hi", (1, 1, 1), 0.1, 0, (1, 1, 1), 1.5), seg=6, rings=4)
def group(name, pivot, fn):
    before = set(bpy.context.scene.objects); fn()
    new = [o for o in bpy.context.scene.objects if o not in before and o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in new: o.select_set(True)
    bpy.context.view_layer.objects.active = new[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(new) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name
    bpy.context.scene.cursor.location = pivot; bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.context.scene.cursor.location = (0, 0, 0)
    return o
def export_parts(name):
    C = bpy.context; objs = [o for o in C.scene.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", use_selection=True, export_format='GLB', export_apply=True, export_materials='EXPORT')
    return tris
EYE = mat("eye", (0.04, 0.03, 0.03), 0.15)
HOOF = mat("hoof", (0.13, 0.1, 0.09), 0.5)

# ------------------------------------------------------------------ tusked beasts (L1 tusker, L5 boar, boss)
def tusked(name, s, hide, belly, mane, mane2, tusk, snout, head_k=1.0, leg_k=1.0, plates=None, stripes=None,
           ember=None, tusks4=False, horn=None, eye_glow=None, frontlet=None):
    clear()
    HI = mat(name + "_hide", hide, 0.85); BE = mat(name + "_belly", belly, 0.9); MA = mat(name + "_mane", mane, 0.95)
    MB = mat(name + "_mane2", mane2, 0.95); TK = mat(name + "_tusk", tusk, 0.35); SN = mat(name + "_snout", snout, 0.6)
    lh = 0.42 * leg_k   # hip height above the knee line
    def body():
        sph(0.55 * s, (0, 0.28 * s, (0.5 + lh) * s), HI, (1.05, 0.95, 1.02), 16, 10)          # big shoulders
        sph(0.48 * s, (0, -0.3 * s, (0.42 + lh) * s), HI, (0.95, 1.05, 0.9), 16, 10)          # hindquarters
        sph(0.42 * s, (0, 0.0, (0.3 + lh) * s), BE, (0.82, 1.35, 0.62), 14, 8)                # belly
        # shaggy mane: layered rows of tufts along the spine and down the shoulders
        for k in range(9):
            y = (0.62 - k * 0.15) * s; z = (1.0 + lh - 0.02 * k - (0.08 if k > 5 else 0)) * s
            h = (0.34 - k * 0.025) * s
            spike((0, y + 0.05 * s, z - 0.12 * s), (0, y - 0.3 * s, z + h * 0.8), 0.13 * s, MA if k % 2 == 0 else MB)
            for x in (-1, 1):
                if k < 7:
                    spike((x * 0.16 * s, y + 0.04 * s, z - 0.14 * s), (x * 0.36 * s, y - 0.26 * s, z + h * 0.35), 0.11 * s, MB if k % 2 == 0 else MA)
                if k < 4:
                    spike((x * 0.38 * s, y + 0.05 * s, z - 0.3 * s), (x * 0.58 * s, y - 0.12 * s, z - 0.42 * s), 0.1 * s, MA)
        # cheek / chest fringe
        for x in (-0.25, 0, 0.25):
            spike((x * s, 0.6 * s, (0.45 + lh) * s), (x * 1.2 * s, 0.75 * s, (0.12 + lh) * s), 0.08 * s, MB)
        if stripes:
            ST = mat(name + "_stripe", stripes, 0.9)
            for k in range(4):
                y = (0.25 - k * 0.22) * s
                sph(0.5 * s, (0, y - 0.1 * s, (0.5 + lh - 0.03 * k) * s), ST, (0.99, 0.09, 0.97), 16, 8)
        if plates:
            PL = mat(name + "_plate", plates, 0.45, 0.35 if ember else 0.0)
            for k in range(4):
                y = (0.35 - k * 0.26) * s; z = (1.02 + lh - 0.05 * k) * s
                sph(0.3 * s, (0, y, z - 0.04 * s), PL, (0.95 - k * 0.08, 0.72, 0.3), 10, 6, rot=(-14, 0, 0), smooth=False)
                for x in (-1, 1): sph(0.2 * s, (x * 0.36 * s, y, z - 0.18 * s), PL, (0.5, 0.75, 0.3), 8, 5, rot=(-10, x * 40, 0), smooth=False)
            if ember:
                EM = mat(name + "_ember", ember, 0.4, 0, ember, 1.6)
                for k in range(3):
                    box((0.5 * s, 0.05 * s, 0.05 * s), (0, (0.22 - k * 0.26) * s, (1.08 + lh - 0.05 * k) * s), EM, rot=(-14, 0, 0))
                for k in range(8):   # flame crest: ember tongues between dark mane tufts
                    y = (0.6 - k * 0.15) * s
                    for x in (-0.08, 0.08):
                        spike((x * s, y, (1.1 + lh) * s), (x * 2 * s, y - 0.2 * s, (1.38 + lh - 0.02 * k) * s), 0.06 * s, EM if k % 2 else MA)
    group("body", (0, 0, 0), body)
    hz = (0.62 + lh) * s; hy = 0.72 * s; k = head_k * s
    def head():
        sph(0.3 * k, (0, hy + 0.12 * k, hz + 0.02 * k), HI, (1.05, 1.1, 0.95), 14, 9)             # skull
        sph(0.24 * k, (0, hy + 0.2 * k, hz - 0.14 * k), HI, (1.0, 1.0, 0.8), 12, 7)               # jowl / jaw
        seg((0, hy + 0.3 * k, hz - 0.02 * k), (0, hy + 0.56 * k, hz - 0.1 * k), 0.17 * k, 0.15 * k, HI, 12)  # snout
        cyl(0.155 * k, 0.06 * k, (0, hy + 0.58 * k, hz - 0.105 * k), SN, 14, rot=(-80, 0, 0), smooth=True)  # nose disc
        for x in (-1, 1):
            sph(0.035 * k, (x * 0.055 * k, hy + 0.615 * k, hz - 0.1 * k), EYE, seg=6, rings=4)   # nostrils
            # tusks curve forward, out and up
            tube(arc((x * 0.13 * k, hy + 0.46 * k, hz - 0.2 * k), (x * 0.55, 0.55, 0.1), 5, (x * 0.06, -0.12, 0.42), 0.46 * k),
                 0.075 * k, 0.012 * k, TK, 8)
            if tusks4:
                tube(arc((x * 0.16 * k, hy + 0.3 * k, hz - 0.22 * k), (x * 0.8, 0.3, 0.0), 3, (0, -0.1, 0.5), 0.26 * k), 0.045 * k, 0.01 * k, TK, 8)
            dv = Vector((x * 0.5, 0.78, 0.38)).normalized(); ep = Vector((dv.x * 0.3 * 1.05, dv.y * 0.3 * 1.1, dv.z * 0.3 * 0.95)) * k * 0.97
            ep = Vector((0, hy + 0.12 * k, hz + 0.02 * k)) + ep
            eye(tuple(ep), 0.055 * k, (0.05, 0.03, 0.02), eye_glow, (x * 0.6, 1, 0.1))
            seg((ep.x - x * 0.05 * k, ep.y - 0.02 * k, ep.z + 0.07 * k), (ep.x + x * 0.07 * k, ep.y + 0.0 * k, ep.z + 0.04 * k), 0.025 * k, 0.02 * k, MA, 5)  # angry brow
            # ears: flattened cones tilted out & back, inner ear lighter
            e0 = (x * 0.18 * k, hy + 0.04 * k, hz + 0.22 * k); e1 = (x * 0.42 * k, hy - 0.12 * k, hz + 0.36 * k)
            o = seg(e0, e1, 0.1 * k, 0.0, HI, 6, smooth=False); o.scale = (1, 1, 1)
            seg((e0[0] * 1.05, e0[1] + 0.03 * k, e0[2]), (e1[0] * 0.92, e1[1] + 0.03 * k, e1[2] - 0.02 * k), 0.06 * k, 0.0, SN, 5, smooth=False)
        for i in range(3):   # forelock
            spike((0, hy + 0.1 * k - i * 0.05 * k, hz + 0.24 * k), (0, hy + 0.2 * k - i * 0.12 * k, hz + 0.44 * k), 0.06 * k, MA if i % 2 else MB)
        if horn:
            seg((0, hy + 0.32 * k, hz + 0.08 * k), (0, hy + 0.4 * k, hz + 0.24 * k), 0.05 * k, 0.0, mat(name + "_horn", horn, 0.4), 6)
        if frontlet:
            FR = mat(name + "_front", frontlet, 0.3, 0.8)
            sph(0.2 * k, (0, hy + 0.3 * k, hz + 0.16 * k), FR, (1.2, 0.55, 0.5), 10, 6, rot=(30, 0, 0), smooth=False)
            sph(0.06 * k, (0, hy + 0.4 * k, hz + 0.2 * k), mat("jade_gem", (0.2, 0.85, 0.55), 0.15, 0, (0.2, 0.9, 0.55), 2.5), seg=8, rings=5)
    group("head", (0, hy - 0.1 * s, hz), head)
    def leg(x, y, front):
        top = (0.6 + lh) * s if front else (0.5 + lh) * s
        tube([(x, y, top), (x, y + (0.02 if front else -0.06) * s, (lh * 0.55 + 0.12) * s), (x, y + 0.02 * s, 0.13 * s)], 0.15 * s, 0.09 * s, HI, 10)
        sph(0.17 * s, (x, y, top - 0.06 * s), HI, (1, 1.1, 1.3), 10, 6)
        cyl(0.11 * s, 0.13 * s, (x, y + 0.02 * s, 0.065 * s), HOOF, 10, 0.09 * s)
        box((0.03 * s, 0.24 * s, 0.13 * s), (x, y + 0.02 * s, 0.065 * s), EYE)   # cloven split
        for a in range(3):  # fur cuff
            aa = a * 2.1
            spike((x + math.cos(aa) * 0.06 * s, y + math.sin(aa) * 0.06 * s, 0.26 * s), (x + math.cos(aa) * 0.14 * s, y + math.sin(aa) * 0.14 * s, 0.12 * s), 0.05 * s, MA)
    for nm, x, y, fr in [("leg_fl", -0.3, 0.38, True), ("leg_fr", 0.3, 0.38, True), ("leg_bl", -0.3, -0.42, False), ("leg_br", 0.3, -0.42, False)]:
        group(nm, (x * s, y * s, ((0.6 if fr else 0.5) + lh) * s), lambda x=x, y=y, fr=fr: leg(x * s, y * s, fr))
    def tail():
        tube(arc((0, -0.72 * s, (0.62 + lh) * s), (0, -1, 0.3), 4, (0.12, 0, -0.25), 0.32 * s), 0.04 * s, 0.02 * s, HI, 6)
        sph(0.07 * s, (0.1 * s, -1.0 * s, (0.5 + lh) * s), MA, (1, 1, 1.6), 8, 5)
    group("tail", (0, -0.72 * s, (0.62 + lh) * s), tail)
    R[name] = export_parts(name)

# ------------------------------------------------------------------ foxes (L3 fox, elite spirit fox)
def foxlike(name, s, fur, white, dark, tails=1, tip=None, glow_eye=None, ruff=None):
    clear()
    FU = mat(name + "_fur", fur, 0.9); WH = mat(name + "_white", white, 0.95); DK = mat(name + "_dark", dark, 0.8)
    TP = mat(name + "_tip", tip, 0.4, 0, tip, 2.5) if tip else WH
    hip = 0.55 * s
    def body():
        sph(0.3 * s, (0, 0.28 * s, hip + 0.08 * s), FU, (0.85, 1.1, 1.0), 14, 9)
        sph(0.28 * s, (0, -0.06 * s, hip + 0.04 * s), FU, (0.75, 1.5, 0.78), 14, 9)
        sph(0.25 * s, (0, -0.38 * s, hip + 0.04 * s), FU, (0.9, 1.0, 0.95), 12, 8)
        sph(0.2 * s, (0, 0.05 * s, hip - 0.1 * s), WH, (0.75, 1.5, 0.5), 10, 6)
        for i in range(7):   # chest ruff
            a = (i - 3) * 0.35
            spike((math.sin(a) * 0.14 * s, 0.4 * s, hip + 0.15 * s), (math.sin(a) * 0.24 * s, 0.56 * s, hip - 0.12 * s), 0.08 * s, WH)
        for k in range(6):   # back fur layers
            y = (0.35 - k * 0.15) * s
            spike((0, y, hip + 0.28 * s), (0, y - 0.2 * s, hip + 0.4 * s - k * 0.01 * s), 0.06 * s, FU if k % 2 else DK)
        if ruff:
            RU = mat(name + "_ruff", ruff, 0.5, 0, ruff, 1.2)
            for i in range(10):
                a = i / 10 * math.tau
                spike((math.cos(a) * 0.18 * s, 0.38 * s, hip + 0.22 * s + math.sin(a) * 0.15 * s),
                      (math.cos(a) * 0.36 * s, 0.24 * s, hip + 0.24 * s + math.sin(a) * 0.3 * s), 0.06 * s, RU)
    group("body", (0, 0, 0), body)
    hy = 0.5 * s; hz = hip + 0.3 * s
    def head():
        sph(0.18 * s, (0, hy + 0.08 * s, hz + 0.04 * s), FU, (1.15, 1.05, 0.95), 14, 9)
        seg((0, hy + 0.16 * s, hz), (0, hy + 0.42 * s, hz - 0.05 * s), 0.09 * s, 0.035 * s, FU, 10)
        seg((0, hy + 0.17 * s, hz - 0.05 * s), (0, hy + 0.4 * s, hz - 0.08 * s), 0.07 * s, 0.03 * s, WH, 10)
        sph(0.035 * s, (0, hy + 0.43 * s, hz - 0.045 * s), EYE, seg=8, rings=5)
        for x in (-1, 1):
            spike((x * 0.12 * s, hy + 0.06 * s, hz - 0.02 * s), (x * 0.28 * s, hy - 0.02 * s, hz - 0.1 * s), 0.07 * s, WH)   # cheek fluff
            seg((x * 0.09 * s, hy + 0.04 * s, hz + 0.14 * s), (x * 0.17 * s, hy + 0.0, hz + 0.42 * s), 0.08 * s, 0.0, FU, 4, smooth=False)
            seg((x * 0.095 * s, hy + 0.06 * s, hz + 0.15 * s), (x * 0.16 * s, hy + 0.025 * s, hz + 0.36 * s), 0.045 * s, 0.0, DK, 4, smooth=False)
            eye((x * 0.085 * s, hy + 0.21 * s, hz + 0.07 * s), 0.035 * s, (0.95, 0.65, 0.1) if not glow_eye else glow_eye, glow_eye or (0.9, 0.55, 0.05), (x * 0.5, 1, 0.1))
    group("head", (0, hy - 0.05 * s, hz - 0.1 * s), head)
    def leg(x, y, front):
        top = hip + (0.05 if front else 0.0) * s
        tube([(x, y, top), (x, y + (0.0 if front else -0.08) * s, 0.22 * s), (x, y + 0.03 * s, 0.03 * s)], 0.08 * s, 0.045 * s, FU, 8)
        tube([(x, y - 0.0, 0.2 * s), (x, y + 0.03 * s, 0.03 * s)], 0.05 * s, 0.05 * s, DK, 8)   # dark socks
        sph(0.06 * s, (x, y + 0.06 * s, 0.03 * s), DK, (1, 1.4, 0.6), 8, 5)
    for nm, x, y, fr in [("leg_fl", -0.14, 0.3, True), ("leg_fr", 0.14, 0.3, True), ("leg_bl", -0.15, -0.38, False), ("leg_br", 0.15, -0.38, False)]:
        group(nm, (x * s, y * s, hip + (0.05 if fr else 0.0) * s), lambda x=x, y=y, fr=fr: leg(x * s, y * s, fr))
    def tail():
        for t in range(tails):
            a = (t - (tails - 1) / 2) * 0.55
            pts = arc((0, -0.5 * s, hip + 0.08 * s), (math.sin(a) * 0.8, -1, 0.5), 4, (math.sin(a) * 0.05, 0, 0.12), 0.7 * s)
            tube(pts[:3], 0.07 * s, 0.17 * s, FU, 12)
            sph(0.17 * s, pts[2], FU, seg=12, rings=8)
            tube(pts[2:], 0.17 * s, 0.07 * s, TP, 12)
            end = Vector(pts[-1]) + (Vector(pts[-1]) - Vector(pts[-2])).normalized() * 0.05 * s
            sph(0.08 * s, tuple(end), TP, seg=10, rings=6)
            for i in range(4):   # fluffy tufts along the tail
                q = Vector(pts[1 + i % 3]); spike(tuple(q), tuple(q + Vector(((i % 2 - 0.5) * 0.3 * s, -0.12 * s, 0.1 * s))), 0.06 * s, FU)
    group("tail", (0, -0.5 * s, hip + 0.08 * s), tail)
    R[name] = export_parts(name)

# ------------------------------------------------------------------ dust kite (vulture-like raptor)
def kite():
    clear(); s = 1.0
    FE = mat("kite_fe", (0.36, 0.26, 0.2), 0.9); F2 = mat("kite_f2", (0.55, 0.42, 0.3), 0.9); SK = mat("kite_skin", (0.86, 0.5, 0.42), 0.7)
    CR = mat("kite_ruff", (0.93, 0.88, 0.75), 0.95); BK = mat("kite_beak", (0.95, 0.8, 0.35), 0.35); TL = mat("kite_tl", (0.2, 0.15, 0.12), 0.6)
    def body():
        sph(0.36, (0, 0, 1.0), FE, (0.9, 1.25, 1.0), 14, 9, rot=(25, 0, 0))
        sph(0.27, (0, 0.05, 0.86), F2, (0.8, 1.0, 0.8), 12, 7)
        for i in range(12):   # cream neck ruff
            a = i / 12 * math.tau
            spike((math.cos(a) * 0.16, 0.3 + math.sin(a) * 0.05, 1.22 + math.sin(a) * 0.12), (math.cos(a) * 0.32, 0.24, 1.2 + math.sin(a) * 0.26), 0.08, CR)
        for k in range(5):   # layered back feathers
            box((0.5 - k * 0.05, 0.22, 0.04), (0, 0.15 - k * 0.17, 1.33 - k * 0.07), FE if k % 2 else F2, rot=(-28, 0, 0))
        for i in range(5):   # tail fan
            a = (i - 2) * 0.22
            box((0.11, 0.55, 0.03), (math.sin(a) * 0.25, -0.62 - math.cos(a) * 0.1, 0.86), FE if i % 2 else F2, rot=(12, 0, math.degrees(a)))
        for x in (-1, 1):
            tube([(x * 0.12, 0.0, 0.72), (x * 0.13, 0.05, 0.38), (x * 0.13, 0.08, 0.1)], 0.045, 0.03, SK, 6)
            for t in range(3):
                spike((x * 0.13, 0.08, 0.08), (x * 0.13 + (t - 1) * 0.08, 0.24, 0.0), 0.022, TL, 5)
            spike((x * 0.13, 0.06, 0.08), (x * 0.13, -0.1, 0.0), 0.022, TL, 5)
    group("body", (0, 0, 0), body)
    def head():
        tube([(0, 0.3, 1.22), (0, 0.44, 1.38), (0, 0.52, 1.46)], 0.075, 0.06, SK, 8)
        sph(0.14, (0, 0.56, 1.5), SK, (0.9, 1.1, 0.95), 12, 8)
        tube(arc((0, 0.66, 1.5), (0, 1, 0), 4, (0, 0, -0.35), 0.24), 0.055, 0.01, BK, 8)
        for x in (-1, 1):
            eye((x * 0.08, 0.6, 1.55), 0.03, (0.9, 0.45, 0.05), None, (x * 0.6, 1, 0.1))
            box((0.08, 0.04, 0.025), (x * 0.08, 0.6, 1.59), TL, rot=(0, x * -20, 0))
    group("head", (0, 0.3, 1.22), head)
    def wing(x):
        sph(0.18, (x * 0.35, 0.05, 1.18), FE, (1.8, 1.1, 0.35), 10, 6)
        for k in range(3):   # coverts
            box((0.55, 0.28, 0.035), (x * (0.4 + k * 0.22), 0.06 - k * 0.04, 1.17 - k * 0.02), F2 if k % 2 == 0 else FE, rot=(0, x * -6, 0))
        for i in range(6):   # primaries fanning out
            a = i * 0.16
            L = 0.75 - i * 0.04
            c = Vector((x * (0.9 + math.cos(a) * L * 0.5), -0.05 - math.sin(a) * L * 0.5, 1.14))
            box((L, 0.1, 0.03), tuple(c), FE if i % 2 else TL, rot=(0, 0, math.degrees(-a * x)))
    group("wing_l", (-0.25, 0.05, 1.2), lambda: wing(-1))
    group("wing_r", (0.25, 0.05, 1.2), lambda: wing(1))
    R["mob_vulture"] = export_parts("mob_vulture")

# ------------------------------------------------------------------ sunscale skink (frilled lizard)
def skink():
    clear(); SC = mat("skink2", (0.42, 0.55, 0.3), 0.6); BA = mat("skink2_band", (0.85, 0.6, 0.2), 0.5)
    BE = mat("skink2_belly", (0.9, 0.85, 0.6), 0.8); FR = mat("skink2_frill", (0.9, 0.35, 0.12), 0.5); DK = mat("skink2_dk", (0.2, 0.25, 0.15), 0.6)
    def body():
        sph(0.3, (0, 0.15, 0.36), SC, (1.05, 1.7, 0.7), 14, 8); sph(0.26, (0, -0.4, 0.33), SC, (1.0, 1.4, 0.66), 12, 8)
        sph(0.24, (0, -0.1, 0.25), BE, (0.95, 2.3, 0.45), 12, 6)
        for k in range(6):
            sph(0.09, (0, 0.42 - k * 0.17, 0.53 - abs(k - 2) * 0.015), BA, (1.3, 0.8, 0.5), 8, 5, smooth=False)
            spike((0, 0.42 - k * 0.17, 0.55), (0, 0.36 - k * 0.17, 0.72 - k * 0.012), 0.05, DK)
    group("body", (0, 0, 0), body)
    def head():
        sph(0.17, (0, 0.72, 0.42), SC, (1.1, 1.5, 0.72), 12, 8)
        sph(0.12, (0, 0.88, 0.37), BE, (1.0, 1.2, 0.4), 10, 6)
        for i in range(9):   # frill
            a = (i - 4) * 0.35
            spike((math.sin(a) * 0.12, 0.58, 0.45 + math.cos(a) * 0.05), (math.sin(a) * 0.42, 0.5, 0.45 + math.cos(a) * 0.3), 0.09, FR if i % 2 else BA)
        for x in (-1, 1):
            eye((x * 0.12, 0.82, 0.5), 0.04, (0.95, 0.75, 0.1), (0.9, 0.6, 0.0), (x, 0.6, 0.2))
    group("head", (0, 0.55, 0.4), head)
    def leg(x, y):
        tube([(x * 0.22, y, 0.33), (x * 0.45, y + 0.05, 0.3), (x * 0.5, y + 0.1, 0.04)], 0.07, 0.045, SC, 6)
        for t in range(3): spike((x * 0.5, y + 0.1, 0.04), (x * 0.5 + (t - 1) * 0.07, y + 0.24, 0.0), 0.02, DK, 4)
    for nm, x, y in [("leg_fl", -1, 0.3), ("leg_fr", 1, 0.3), ("leg_bl", -1, -0.45), ("leg_br", 1, -0.45)]:
        group(nm, (x * 0.22, y, 0.33), lambda x=x, y=y: leg(x, y))
    def tail():
        pts = arc((0, -0.65, 0.32), (0, -1, -0.1), 6, (0.04, 0, 0), 1.3)
        tube(pts, 0.15, 0.015, SC, 8)
        for i in range(1, 6, 2): sph(0.12 - i * 0.017, pts[i], BA, (1.1, 0.7, 0.5), 8, 5)
    group("tail", (0, -0.65, 0.32), tail)
    R["mob_skink"] = export_parts("mob_skink")


# ------------------------------------------------------------------ glassback scorpion
def scorpion():
    clear(); SH = mat("sc2_shell", (0.5, 0.3, 0.16), 0.35); DK = mat("sc2_dark", (0.22, 0.13, 0.08), 0.4)
    GL = mat("sc2_glass", (1.0, 0.6, 0.2), 0.15, 0, (1.0, 0.5, 0.1), 1.8); EY = (1.0, 0.25, 0.05)
    def body():
        for k in range(5):   # overlapping carapace plates
            sph(0.32 - abs(k - 1.5) * 0.03, (0, 0.35 - k * 0.2, 0.42 - k * 0.01), SH if k % 2 == 0 else DK, (1.25, 0.6, 0.45), 12, 7)
            box((0.18, 0.06, 0.04), (0, 0.35 - k * 0.2, 0.57 - k * 0.01), GL, rot=(0, 0, 0))   # glowing glass ridge
        sph(0.3, (0, 0.0, 0.32), DK, (1.1, 1.8, 0.4), 12, 6)
    group("body", (0, 0, 0), body)
    def head():
        sph(0.22, (0, 0.62, 0.4), SH, (1.2, 0.9, 0.55), 12, 7)
        for x in (-1, 1):
            eye((x * 0.08, 0.78, 0.5), 0.035, EY, EY, (x * 0.4, 1, 0.3))
            tube([(x * 0.2, 0.65, 0.38), (x * 0.45, 0.85, 0.34), (x * 0.5, 1.1, 0.32)], 0.07, 0.06, SH, 8)
            sph(0.16, (x * 0.52, 1.25, 0.32), SH, (0.8, 1.3, 0.55), 10, 7)
            spike((x * 0.47, 1.35, 0.33), (x * 0.38, 1.62, 0.33), 0.07, DK)
            spike((x * 0.6, 1.33, 0.31), (x * 0.62, 1.6, 0.31), 0.06, DK)
    group("head", (0, 0.5, 0.4), head)
    def leg(x, y):
        tube([(x * 0.25, y, 0.36), (x * 0.6, y + 0.05, 0.5), (x * 0.82, y + 0.08, 0.02)], 0.045, 0.02, DK, 6)
    for nm, x, y in [("leg_fl", -1, 0.3), ("leg_fr", 1, 0.3), ("leg_ml", -1, 0.05), ("leg_mr", 1, 0.05), ("leg_bl", -1, -0.2), ("leg_br", 1, -0.2)]:
        group(nm, (x * 0.25, y, 0.36), lambda x=x, y=y: leg(x, y))
    def tail():
        pts = arc((0, -0.45, 0.42), (0, -1, 0.6), 6, (0, 0.18, 0.2), 1.6)
        tube(pts, 0.14, 0.09, DK, 10)
        for i, p in enumerate(pts[1:]):
            sph(0.15 - i * 0.01, p, SH, (1.1, 1, 0.9), 10, 6)
        tip = Vector(pts[-1]); sph(0.16, tuple(tip + Vector((0, 0.1, 0.05))), GL, (0.85, 1.2, 0.85), 10, 7)
        spike(tuple(tip + Vector((0, 0.18, 0.05))), tuple(tip + Vector((0, 0.42, -0.2))), 0.05, DK)
    group("tail", (0, -0.45, 0.42), tail)
    R["mob_scorpion"] = export_parts("mob_scorpion")

# ------------------------------------------------------------------ ridgehorn ram
def ram():
    clear(); WO = mat("ram2_wool", (0.86, 0.8, 0.68), 1.0); W2 = mat("ram2_wool2", (0.74, 0.68, 0.56), 1.0)
    FA = mat("ram2_face", (0.3, 0.23, 0.18), 0.8); HN = mat("ram2_horn", (0.55, 0.45, 0.32), 0.45); RG = mat("ram2_ridge", (0.35, 0.28, 0.2), 0.5)
    def body():
        sph(0.5, (0, 0, 0.98), WO, (0.92, 1.4, 0.82), 14, 9)
        for i in range(26):   # lumpy layered fleece
            a = i * 2.399; r = math.sqrt((i + 0.5) / 26)
            sph(0.19, (math.cos(a) * 0.38 * r * 1.1, math.sin(a) * 0.62 * r, 1.12 + (1 - r) * 0.22), WO if i % 3 else W2, (1, 1, 0.8), 8, 6)
        for x in (-1, 1):
            for k in range(4): sph(0.17, (x * 0.42, 0.45 - k * 0.3, 0.92), W2 if k % 2 else WO, (0.7, 1, 1), 8, 6)
        for k in range(5): spike((0, 0.5 - k * 0.25, 1.36), (0, 0.38 - k * 0.25, 1.55), 0.08, RG)   # horny ridge
    group("body", (0, 0, 0), body)
    def head():
        sph(0.21, (0, 0.78, 1.18), FA, (0.85, 1.3, 0.95), 12, 8)
        sph(0.13, (0, 0.98, 1.08), FA, (0.9, 1, 0.8), 10, 6)
        sph(0.17, (0, 0.65, 1.38), WO, (1.2, 1, 0.6), 8, 6)   # forelock
        for x in (-1, 1):
            pts = []
            for i in range(11):
                th = i / 10 * 1.6 * math.pi; r = 0.24 - 0.05 * th / math.pi
                pts.append((x * (0.2 + 0.035 * th), 0.66 - r * math.sin(th) - 0.04, 1.26 + r * math.cos(th)))
            tube(pts, 0.1, 0.03, HN, 10)
            for i in range(1, 10, 2): cyl(0.1 - i * 0.006, 0.03, pts[i], RG, 10, rot=(0, 90, 0))
            eye((x * 0.13, 0.9, 1.24), 0.035, (0.85, 0.65, 0.15), None, (x, 0.6, 0.1))
            seg((x * 0.16, 0.76, 1.22), (x * 0.33, 0.7, 1.14), 0.05, 0.0, FA, 5, smooth=False)
    group("head", (0, 0.6, 1.15), head)
    def leg(x, y):
        tube([(x, y, 0.8), (x, y - 0.02, 0.4), (x, y + 0.02, 0.1)], 0.085, 0.06, FA, 8)
        sph(0.13, (x, y, 0.8), WO, (1, 1, 1.2), 8, 6)
        cyl(0.075, 0.1, (x, y + 0.02, 0.05), HOOF, 8, 0.065)
    for nm, x, y in [("leg_fl", -0.24, 0.42), ("leg_fr", 0.24, 0.42), ("leg_bl", -0.24, -0.42), ("leg_br", 0.24, -0.42)]:
        group(nm, (x, y, 0.85), lambda x=x, y=y: leg(x, y))
    def tail(): sph(0.13, (0, -0.72, 1.0), WO, (1, 1, 1.2), 8, 6)
    group("tail", (0, -0.68, 1.05), tail)
    R["mob_ram"] = export_parts("mob_ram")

def j_tusker():   # L1 "Dune Tusker": stocky, big-headed sandy piglet-beast with stubby tusks and a brow nub
    tusked("mob_hopper", 0.62, (0.86, 0.62, 0.36), (0.97, 0.88, 0.7), (0.45, 0.27, 0.14), (0.62, 0.4, 0.2), (0.98, 0.95, 0.85),
           (0.85, 0.55, 0.5), head_k=1.25, leg_k=0.75, stripes=(0.55, 0.34, 0.18), horn=(0.95, 0.9, 0.8))
def j_boar():     # L5 "Ashback Boar": hunched grey-brown boar with ash-white bone plates along the spine
    tusked("mob_boar", 1.05, (0.42, 0.36, 0.32), (0.62, 0.55, 0.48), (0.12, 0.1, 0.1), (0.25, 0.2, 0.18), (0.98, 0.94, 0.82),
           (0.55, 0.42, 0.4), plates=(0.86, 0.84, 0.78), tusks4=False)
def j_boss():     # L10 boss "Tuskara": huge ember sow, bronze plates with glowing seams, flame crest, four tusks
    tusked("mob_boar_king", 2.0, (0.3, 0.13, 0.1), (0.55, 0.3, 0.2), (0.12, 0.06, 0.05), (0.35, 0.1, 0.06), (1.0, 0.86, 0.5),
           (0.5, 0.25, 0.22), plates=(0.72, 0.5, 0.22), ember=(1.0, 0.45, 0.08), tusks4=True, eye_glow=(1.0, 0.5, 0.05),
           frontlet=(0.8, 0.6, 0.25))
def j_fox():      # L3 "Reedtail Fox"
    foxlike("mob_fox", 1.0, (0.88, 0.45, 0.16), (0.97, 0.94, 0.86), (0.22, 0.13, 0.09), 1, (0.97, 0.94, 0.86) and None)
def j_ghost():    # L6 elite "Greywhisker": silver mist fox with three glowing tails
    foxlike("mob_fox_unique", 1.25, (0.78, 0.8, 0.86), (0.95, 0.96, 1.0), (0.3, 0.32, 0.42), 3, (0.35, 0.75, 1.0), (0.4, 0.8, 1.0), (0.55, 0.8, 1.0))
ALLJ = {"tusker": j_tusker, "boar": j_boar, "boss": j_boss, "fox": j_fox, "ghost": j_ghost, "kite": kite, "skink": skink, "scorpion": scorpion, "ram": ram}
for k in globals().get("ONLY", list(ALLJ.keys())): ALLJ[k]()
result = R
