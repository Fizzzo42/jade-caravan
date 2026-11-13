# Original characters, NPCs and creatures. Facing +Y (Blender) == -Z forward in Godot.
SKIN = mat("skin", (0.86, 0.66, 0.5)); HAIR = mat("hair", (0.08, 0.06, 0.05)); STEEL = mat("steel", (0.75, 0.77, 0.8), 0.3, 0.8)
WOODW = mat("woodw", (0.4, 0.25, 0.12)); GOLDW = mat("goldw", (0.9, 0.68, 0.2), 0.35, 0.7); EYE = mat("eye", (0.05, 0.04, 0.03), 0.3)
R = {}
def human(robe, trim, sash, hat=None, beard=False, scale=1.0):
    s = scale
    for x in (-0.13, 0.13):
        cyl(0.08 * s, 0.8 * s, (x * s, 0, 0.4 * s), mat("boot", (0.2, 0.15, 0.12)), 8)
    cyl(0.42 * s, 0.75 * s, (0, 0, 0.75 * s), robe, 10, 0.22 * s)        # robe skirt
    cyl(0.23 * s, 0.6 * s, (0, 0, 1.35 * s), robe, 10, 0.26 * s)          # torso
    cyl(0.25 * s, 0.1 * s, (0, 0, 1.12 * s), sash, 10)                     # sash
    box((0.12 * s, 0.06 * s, 0.55 * s), (0.08 * s, 0.22 * s, 1.35 * s), trim, rot=(0, 18, 0))  # crossed collar
    box((0.12 * s, 0.06 * s, 0.55 * s), (-0.08 * s, 0.22 * s, 1.35 * s), trim, rot=(0, -18, 0))
    for x in (-1, 1):
        cyl(0.075 * s, 0.6 * s, (x * 0.33 * s, 0, 1.33 * s), robe, 8, 0.1 * s, rot=(0, x * 12, 0))
        sph(0.07 * s, (x * 0.37 * s, 0.03 * s, 1.0 * s), SKIN, seg=8, rings=5)
    sph(0.17 * s, (0, 0, 1.83 * s), SKIN, (1, 1, 1.1), 10, 7)
    sph(0.175 * s, (0, -0.03 * s, 1.88 * s), HAIR, (1, 1, 1.0), 10, 7)  # hair back
    sph(0.07 * s, (0, -0.05 * s, 2.05 * s), HAIR, seg=8, rings=5)        # top knot
    for x in (-0.06, 0.06): sph(0.022 * s, (x * s, 0.155 * s, 1.86 * s), EYE, seg=6, rings=4)
    if beard: cyl(0.08 * s, 0.25 * s, (0, 0.12 * s, 1.66 * s), mat("grey", (0.7, 0.7, 0.68)), 6, 0.01)
    if hat == "cone": cyl(0.42 * s, 0.22 * s, (0, 0, 2.06 * s), mat("straw", (0.82, 0.7, 0.42)), 12, 0.02)
    if hat == "cap": cyl(0.19 * s, 0.18 * s, (0, 0, 2.02 * s), HAIR, 10, 0.16 * s); box((0.5 * s, 0.04 * s, 0.03 * s), (0, -0.05 * s, 2.08 * s), HAIR)
def pc(name, robe, trim, weapon):
    clear(); human(robe, trim, mat(name + "_sash", (0.85, 0.65, 0.2)))
    box((0.5, 0.3, 0.18), (0, 0, 1.55), mat(name + "_plate", (0.35, 0.36, 0.4), 0.4, 0.5))  # shoulder guard
    if weapon == "blade":
        box((0.05, 0.08, 0.95), (0.4, 0.25, 1.25), STEEL, rot=(70, 0, 0)); box((0.25, 0.06, 0.05), (0.4, 0.07, 1.02), GOLDW)
        cyl(0.32, 0.06, (-0.42, 0.12, 1.25), mat("shield", (0.55, 0.12, 0.08), 0.5), 12, rot=(90, 0, 90)); sph(0.07, (-0.46, 0.12, 1.25), GOLDW, seg=8, rings=5)
    elif weapon == "glaive":
        cyl(0.03, 2.1, (0.38, 0.1, 1.2), WOODW, 6); box((0.05, 0.22, 0.5), (0.38, 0.18, 2.4), STEEL)
        cyl(0.06, 0.12, (0.38, 0.1, 2.12), mat("tassel", (0.8, 0.1, 0.08)), 6)
    elif weapon == "bow":
        for k in range(7):
            a = math.radians(-60 + k * 20)
            box((0.04, 0.04, 0.28), (-0.4, 0.15 + 0.12 * math.cos(a) - 0.12, 1.25 + 0.6 * math.sin(a)), WOODW, rot=(-math.degrees(a) * 0.6, 0, 0))
        cyl(0.006, 1.15, (-0.4, 0.02, 1.25), mat("string", (0.9, 0.9, 0.85)), 4)
        cyl(0.08, 0.6, (0.2, -0.25, 1.5), WOODW, 8, rot=(20, 0, 0))   # quiver
    R[name] = export(name)
def npc(name, robe, trim, hat=None, beard=False):
    clear(); human(robe, trim, trim, hat, beard); R[name] = export(name)
def quad(body, legs_h, length, width, height, legm, z0):
    for x in (-1, 1):
        for y in (-1, 1): cyl(width * 0.18, legs_h, (x * width * 0.35, y * length * 0.32, legs_h / 2), legm, 6)
    return sph(0.5, (0, 0, z0), body, (width, length, height), 10, 7)
def hopper():
    clear(); fur = mat("sand_fur", (0.83, 0.68, 0.45)); belly = mat("belly", (0.95, 0.9, 0.8))
    sph(0.3, (0, 0, 0.32), fur, (1, 1.2, 1.0)); sph(0.18, (0, 0.05, 0.25), belly, (1, 1, 0.8))
    sph(0.17, (0, 0.33, 0.52), fur); 
    for x in (-1, 1):
        sph(0.06, (x * 0.07, 0.3, 0.86), fur, (0.6, 0.3, 2.4)); sph(0.03, (x * 0.08, 0.47, 0.56), EYE, seg=6, rings=4)
        sph(0.1, (x * 0.15, -0.05, 0.12), fur, (0.8, 1.8, 0.6))
    cyl(0.03, 0.7, (0, -0.55, 0.3), fur, 6, 0.01, rot=(75, 0, 0)); sph(0.06, (0, -0.88, 0.22), mat("tuft", (0.2, 0.15, 0.1)))
    R["mob_hopper"] = export("mob_hopper")
def fox():
    clear(); fur = mat("fox_fur", (0.85, 0.42, 0.15)); wh = mat("fox_w", (0.95, 0.92, 0.85))
    quad(fur, 0.4, 1.0, 0.45, 0.4, mat("fox_leg", (0.2, 0.12, 0.08)), 0.55)
    sph(0.18, (0, 0.55, 0.75), fur, (1, 1.1, 0.95)); cyl(0.09, 0.25, (0, 0.75, 0.7), wh, 6, 0.02, rot=(-90, 0, 0))
    for x in (-1, 1):
        cyl(0.07, 0.2, (x * 0.1, 0.52, 0.95), fur, 4, 0.0); sph(0.03, (x * 0.08, 0.7, 0.8), EYE, seg=6, rings=4)
    sph(0.15, (0, -0.65, 0.6), fur, (1, 2.6, 1), rot=(-25, 0, 0)); sph(0.1, (0, -1.0, 0.75), mat("reed_tip", (0.55, 0.6, 0.6)))
    R["mob_fox"] = export("mob_fox")
def boar(name="mob_boar", hide=(0.35, 0.3, 0.27), tusk=(0.95, 0.92, 0.82), mane=(0.15, 0.13, 0.12), s=1.0):
    clear(); fur = mat(name + "_hide", hide); tk = mat(name + "_tusk", tusk, 0.3, 0.5 if s > 1 else 0)
    quad(fur, 0.35 * s, 1.4 * s, 0.75 * s, 0.7 * s, mat(name + "_leg", (0.15, 0.12, 0.1)), 0.7 * s)
    sph(0.35 * s, (0, 0.7 * s, 0.7 * s), fur, (0.9, 1.1, 0.85)); cyl(0.13 * s, 0.2 * s, (0, 1.05 * s, 0.62 * s), mat(name + "_snout", (0.6, 0.45, 0.42)), 8, rot=(-90, 0, 0))
    for x in (-1, 1):
        cyl(0.04 * s, 0.32 * s, (x * 0.15 * s, 1.05 * s, 0.6 * s), tk, 6, 0.005, rot=(-40, x * 25, 0))
        sph(0.04 * s, (x * 0.17 * s, 0.95 * s, 0.85 * s), EYE, seg=6, rings=4); cyl(0.07 * s, 0.15 * s, (x * 0.2 * s, 0.6 * s, 1.02 * s), fur, 4, 0)
    for k in range(6): cyl(0.06 * s, 0.3 * s, (0, (0.5 - k * 0.2) * s, (1.05 - k * 0.02) * s), mat(name + "_mane", mane), 4, 0)
    if s > 1:
        for x in (-1, 1): sph(0.12 * s, (x * 0.4 * s, 0.3 * s, 1.0 * s), mat(name + "_jewel", (0.9, 0.2, 0.1), 0.3, 0, (1, 0.3, 0.1), 2))
    R[name] = export(name)
def skink():
    clear(); sc = mat("skink", (0.45, 0.5, 0.3)); st = mat("skink_s", (0.75, 0.55, 0.25))
    sph(0.3, (0, 0, 0.32), sc, (1, 2.4, 0.6)); sph(0.2, (0, 0.75, 0.35), sc, (1, 1.4, 0.65))
    for k in range(4): box((0.36, 0.06, 0.03), (0, 0.45 - k * 0.3, 0.5), st)
    for x in (-1, 1):
        for y in (-0.35, 0.4): cyl(0.05, 0.4, (x * 0.35, y, 0.15), sc, 5, rot=(0, x * 60, 0))
        sph(0.04, (x * 0.12, 0.9, 0.45), mat("skink_eye", (0.9, 0.7, 0.1), 0.3, 0, (0.8, 0.6, 0.0), 1), seg=6, rings=4)
    cyl(0.14, 1.3, (0, -1.25, 0.25), sc, 6, 0.01, rot=(95, 0, 0))
    R["mob_skink"] = export("mob_skink")
def vulture():
    clear(); fe = mat("vult", (0.25, 0.2, 0.18)); hd = mat("vult_h", (0.85, 0.55, 0.5))
    sph(0.35, (0, 0, 1.0), fe, (0.9, 1.3, 0.9)); cyl(0.07, 0.4, (0, 0.35, 1.3), hd, 6, rot=(-30, 0, 0)); sph(0.13, (0, 0.5, 1.48), hd)
    cyl(0.05, 0.15, (0, 0.65, 1.45), mat("beak", (0.9, 0.8, 0.4)), 5, 0.0, rot=(-100, 0, 0))
    for x in (-1, 1):
        box((0.9, 0.5, 0.05), (x * 0.7, 0, 1.15), fe, rot=(0, x * -15, 0)); cyl(0.03, 0.6, (x * 0.12, 0, 0.45), hd, 5)
    box((0.3, 0.4, 0.04), (0, -0.6, 0.95), fe, rot=(15, 0, 0))
    R["mob_vulture"] = export("mob_vulture")
def misc():
    clear(); bag = mat("bag", (0.6, 0.45, 0.25)); sph(0.25, (0, 0, 0.22), bag, (1, 1, 0.85)); cyl(0.08, 0.15, (0, 0, 0.48), mat("rope", (0.8, 0.2, 0.1)), 6)
    R["loot_bag"] = export("loot_bag")
pc("pc_blade", mat("robe_b", (0.2, 0.3, 0.55)), mat("trim_b", (0.9, 0.85, 0.7)), "blade")
pc("pc_glaive", mat("robe_g", (0.55, 0.15, 0.1)), mat("trim_g", (0.15, 0.1, 0.08)), "glaive")
pc("pc_bow", mat("robe_w", (0.25, 0.45, 0.3)), mat("trim_w", (0.85, 0.75, 0.5)), "bow")
npc("npc_smith", mat("n1", (0.35, 0.25, 0.18)), mat("n1t", (0.6, 0.2, 0.1)), "cap", True)
npc("npc_tailor", mat("n2", (0.6, 0.35, 0.5)), mat("n2t", (0.95, 0.85, 0.6)))
npc("npc_herbal", mat("n3", (0.3, 0.5, 0.35)), mat("n3t", (0.9, 0.9, 0.8)), "cone", True)
npc("npc_keeper", mat("n4", (0.45, 0.4, 0.3)), mat("n4t", (0.2, 0.2, 0.25)), "cap")
npc("npc_sage", mat("n5", (0.85, 0.85, 0.8)), mat("n5t", (0.2, 0.5, 0.6)), None, True)
npc("npc_guard", mat("n6", (0.5, 0.12, 0.08)), mat("n6t", (0.3, 0.3, 0.32)), "cap")
hopper(); fox(); boar(); skink(); vulture()
boar("mob_boar_king", (0.4, 0.22, 0.15), (0.95, 0.75, 0.25), (0.8, 0.15, 0.08), 1.8)
misc()
result = R
