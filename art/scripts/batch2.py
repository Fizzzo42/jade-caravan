# Batch 2: more original creatures + town life props.
EYE = mat("eye", (0.05, 0.04, 0.03), 0.3); WOOD = mat("wood", (0.36, 0.22, 0.12)); RED = mat("lacquer", (0.62, 0.1, 0.06), 0.45)
GOLD = mat("gold", (0.85, 0.65, 0.2), 0.35, 0.6); CLOTH_Y = mat("cloth_y", (0.85, 0.62, 0.18)); CLOTH_B = mat("cloth_b", (0.15, 0.35, 0.55))
R = {}
def scorpion():
    clear(); sh = mat("scorp", (0.55, 0.35, 0.18), 0.35); gl = mat("scorp_glass", (0.9, 0.55, 0.2), 0.2, 0, (1, 0.5, 0.1), 1.5)
    sph(0.35, (0, 0, 0.35), sh, (1.2, 1.6, 0.5)); sph(0.22, (0, 0.6, 0.32), sh, (1.2, 1, 0.5))
    for k in range(5): sph(0.16 - k * 0.015, (0, -0.55 - k * 0.22, 0.45 + k * 0.2), sh, (1, 1, 0.9))
    sph(0.13, (0, -1.4, 1.35), gl, (0.8, 1.2, 0.8)); cyl(0.04, 0.3, (0, -1.3, 1.55), gl, 5, 0.0, rot=(-60, 0, 0))
    for x in (-1, 1):
        for k in range(3): cyl(0.035, 0.75, (x * 0.5, 0.25 - k * 0.3, 0.2), sh, 5, rot=(0, x * 70, k * 10 * x))
        cyl(0.05, 0.5, (x * 0.35, 0.85, 0.3), sh, 5, rot=(-80, 0, x * -25)); sph(0.13, (x * 0.42, 1.15, 0.3), sh, (0.8, 1.4, 0.6))
        sph(0.035, (x * 0.08, 0.78, 0.45), mat("scorp_eye", (1, 0.3, 0.1), 0.3, 0, (1, 0.2, 0), 2), seg=6, rings=4)
    R["mob_scorpion"] = export("mob_scorpion")
def ram():
    clear(); wool = mat("ram_wool", (0.82, 0.76, 0.66)); hn = mat("ram_horn", (0.45, 0.38, 0.3), 0.5); face = mat("ram_face", (0.3, 0.24, 0.2))
    for x in (-1, 1):
        for y in (-1, 1): cyl(0.07, 0.6, (x * 0.25, y * 0.4, 0.3), face, 6)
    sph(0.5, (0, 0, 0.85), wool, (0.85, 1.35, 0.8), 9, 6, smooth=False); sph(0.2, (0, 0.72, 1.05), face, (0.8, 1.3, 0.9))
    for x in (-1, 1):
        for k in range(6):
            a = k * 0.9; sph(0.09 - k * 0.006, (x * (0.22 + 0.12 * math.cos(a)), 0.6 + 0.14 * math.sin(a) - k * 0.02, 1.25 - k * 0.05), hn)
        sph(0.03, (x * 0.12, 0.92, 1.12), EYE, seg=6, rings=4)
    R["mob_ram"] = export("mob_ram")
def fox_unique():
    clear(); fur = mat("ghost_fur", (0.8, 0.82, 0.88)); tip = mat("ghost_tip", (0.4, 0.75, 1.0), 0.3, 0, (0.3, 0.7, 1.0), 2.5)
    for x in (-1, 1):
        for y in (-1, 1): cyl(0.08, 0.4, (x * 0.16, y * 0.32, 0.2), mat("ghost_leg", (0.3, 0.32, 0.38)), 6)
    sph(0.5, (0, 0, 0.55), fur, (0.45, 1.0, 0.4)); sph(0.18, (0, 0.55, 0.75), fur, (1, 1.1, 0.95)); cyl(0.09, 0.25, (0, 0.75, 0.7), fur, 6, 0.02, rot=(-90, 0, 0))
    for x in (-1, 1):
        cyl(0.07, 0.22, (x * 0.1, 0.52, 0.96), fur, 4, 0.0); sph(0.035, (x * 0.08, 0.7, 0.8), tip, seg=6, rings=4)
    for k in range(3):
        a = (k - 1) * 0.5; sph(0.13, (math.sin(a) * 0.35, -0.65, 0.6 + k * 0.05), fur, (1, 2.6, 1), rot=(-25, 0, math.degrees(a)))
        sph(0.09, (math.sin(a) * 0.62, -0.98, 0.75), tip)
    R["mob_fox_unique"] = export("mob_fox_unique")
def camel():
    clear(); fur = mat("camel", (0.72, 0.55, 0.35)); dk = mat("camel_dk", (0.5, 0.38, 0.25))
    for x in (-1, 1):
        for y in (-1, 1): cyl(0.08, 1.3, (x * 0.25, y * 0.55, 0.65), dk, 6, 0.06)
    sph(0.5, (0, 0, 1.55), fur, (0.75, 1.5, 0.7)); sph(0.3, (0, -0.25, 2.0), fur, (1, 1.2, 1)); sph(0.28, (0, 0.35, 1.98), fur, (1, 1.1, 0.9))
    cyl(0.12, 0.9, (0, 0.95, 2.05), fur, 7, 0.1, rot=(-35, 0, 0)); sph(0.16, (0, 1.3, 2.5), fur, (0.9, 1.5, 0.9))
    box((0.9, 0.7, 0.12), (0, 0.05, 2.05), CLOTH_B); box((1.0, 0.4, 0.5), (0, -0.05, 1.6), CLOTH_Y)
    for x in (-1, 1): box((0.25, 0.5, 0.4), (x * 0.5, 0.0, 1.45), mat("pack", (0.5, 0.3, 0.15)))
    R["camel"] = export("camel")
def banner():
    clear(); cyl(0.07, 5, (0, 0, 2.5), WOOD, 6); box((0.9, 0.04, 0.06), (0.4, 0, 4.9), WOOD)
    box((0.8, 0.03, 2.4), (0.45, 0, 3.6), RED); box((0.82, 0.035, 0.15), (0.45, 0, 2.35), GOLD); sph(0.1, (0, 0, 5.05), GOLD)
    R["banner"] = export("banner")
def teahouse_set():
    clear(); tw = mat("tea_wood", (0.5, 0.3, 0.16))
    cyl(0.6, 0.06, (0, 0, 0.75), tw, 10); cyl(0.08, 0.75, (0, 0, 0.37), tw, 6)
    for k in range(4):
        a = k * math.pi / 2; cyl(0.22, 0.45, (math.cos(a) * 1.0, math.sin(a) * 1.0, 0.22), tw, 8)
    for k in range(3): cyl(0.06, 0.1, (math.cos(k * 2) * 0.3, math.sin(k * 2) * 0.3, 0.83), mat("cup", (0.9, 0.9, 0.85)), 8)
    cyl(0.12, 0.2, (0, 0, 0.88), mat("teapot", (0.25, 0.5, 0.45), 0.3), 8, 0.08)
    R["tea_set"] = export("tea_set")
def drum_tower():
    clear(); st = mat("stone", (0.55, 0.53, 0.5)); pl = mat("plaster", (0.86, 0.8, 0.68)); tile = mat("tile", (0.17, 0.22, 0.24), 0.6)
    box((6, 6, 4), (0, 0, 2), st); box((5, 5, 3), (0, 0, 5.5), pl)
    for x in (-2.3, 2.3):
        for y in (-2.3, 2.3): cyl(0.2, 3, (x, y, 5.5), RED, 8)
    cyl(1.0, 1.0, (0, -2.6, 5.6), RED, 14, rot=(90, 0, 0)); cyl(0.95, 1.05, (0, -2.6, 5.6), mat("drumhead", (0.9, 0.85, 0.7)), 14, rot=(90, 0, 0))
    roof(5.5, 5.5, 2.4, (0, 0, 7.1), tile, 1.0)
    R["drum_tower"] = export("drum_tower")
def reeds():
    clear(); rd = mat("reed", (0.55, 0.58, 0.3)); tp = mat("reed_top", (0.45, 0.32, 0.18))
    for k in range(14):
        a = k * 2.4; r = 0.2 + (k % 5) * 0.12; h = 1.2 + (k % 4) * 0.25
        cyl(0.025, h, (math.cos(a) * r, math.sin(a) * r, h / 2), rd, 4, rot=((k % 3 - 1) * 6, (k % 2) * 5, 0))
        if k % 2 == 0: cyl(0.05, 0.25, (math.cos(a) * r, math.sin(a) * r, h + 0.05), tp, 5)
    R["reeds"] = export("reeds")
for f in [scorpion, ram, fox_unique, camel, banner, teahouse_set, drum_tower, reeds]: f()
result = R
