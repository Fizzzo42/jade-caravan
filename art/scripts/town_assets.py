# Original town assets for "Jade Caravan" (Lanmen walled trade town). Each fn builds + exports one GLB.
EARTH = mat("earth", (0.62, 0.47, 0.31)); EARTH2 = mat("earth_dark", (0.5, 0.37, 0.24))
TILE = mat("tile", (0.17, 0.22, 0.24), 0.6); TILE_R = mat("tile_red", (0.45, 0.16, 0.1), 0.6)
RED = mat("lacquer", (0.62, 0.1, 0.06), 0.45); WOOD = mat("wood", (0.36, 0.22, 0.12)); WOOD2 = mat("wood_l", (0.55, 0.38, 0.22))
GOLD = mat("gold", (0.85, 0.65, 0.2), 0.35, 0.6); PLASTER = mat("plaster", (0.86, 0.8, 0.68))
STONE = mat("stone", (0.55, 0.53, 0.5)); CLOTH_B = mat("cloth_b", (0.15, 0.35, 0.55)); CLOTH_Y = mat("cloth_y", (0.85, 0.62, 0.18))
CLOTH_G = mat("cloth_g", (0.2, 0.45, 0.3)); CLOTH_R = mat("cloth_r", (0.7, 0.18, 0.12))
LAMP = mat("lamp", (0.95, 0.25, 0.12), 0.5, 0, (1.0, 0.35, 0.1), 3.0)
LEAF = mat("leaf", (0.35, 0.5, 0.22)); LEAF2 = mat("leaf2", (0.5, 0.55, 0.25)); BARK = mat("bark", (0.33, 0.25, 0.18))
JADE = mat("jade", (0.25, 0.75, 0.55), 0.3, 0, (0.2, 0.9, 0.6), 1.5)
R = {}
def wall():  # 10 m segment along X, crenellated rammed earth
    clear(); box((10, 2.6, 6), (0, 0, 3), EARTH); box((10.2, 2.8, 0.4), (0, 0, 0.2), EARTH2)
    for i in range(5):
        box((1.2, 0.5, 0.9), (-4 + i * 2, -1.1, 6.45), EARTH); box((1.2, 0.5, 0.9), (-4 + i * 2, 1.1, 6.45), EARTH)
    for i in range(4): box((10.02, 2.62, 0.06), (0, 0, 1.2 + i * 1.3), EARTH2)
    R["wall"] = export("wall")
def tower():
    clear(); box((4.4, 4.4, 8), (0, 0, 4), EARTH); box((4.8, 4.8, 0.4), (0, 0, 8.2), EARTH2)
    for x in (-1.7, 1.7):
        for y in (-1.7, 1.7): cyl(0.15, 2.4, (x, y, 9.6), RED, 6)
    roof(4.0, 4.0, 2.0, (0, 0, 10.8), TILE, 0.7); box((0.6, 0.15, 1.2), (0, -2.25, 5.5), WOOD)
    R["tower"] = export("tower")
def gatehouse():  # gate gap 8 m wide along X, passage along Y
    clear()
    for s in (-1, 1):
        box((4, 5, 8), (s * 6, 0, 4), EARTH); box((4.2, 5.2, 0.5), (s * 6, 0, 0.25), STONE)
    box((16, 5, 2.2), (0, 0, 8.6), EARTH)   # lintel bridge
    box((8, 0.3, 0.6), (0, -2.6, 7.3), RED); box((2.6, 0.2, 1.0), (0, -2.75, 8.3), GOLD)  # name plaque (blank, original)
    box((14, 6, 0.4), (0, 0, 9.9), WOOD)
    for x in (-5.5, -2, 2, 5.5):
        for y in (-2.3, 2.3): cyl(0.22, 3.2, (x, y, 11.6), RED, 8)
    box((13, 5, 0.5), (0, 0, 13.3), WOOD); roof(12.5, 5.5, 3.2, (0, 0, 13.5), TILE, 1.2)
    box((10, 4, 2.0), (0, 0, 15.4), WOOD); roof(8, 3.4, 2.4, (0, 0, 16.2), TILE, 0.9)
    for x in (-4.5, 4.5): sph(0.4, (x, -2.8, 12.4), LAMP, (1, 1, 1.3), 8, 6)
    R["gatehouse"] = export("gatehouse")
def hall(name="hall", w=9, d=6, roofm=TILE, body=PLASTER):
    clear(); box((w + 1, d + 1, 0.7), (0, 0, 0.35), STONE); box((w, d, 3.6), (0, 0, 2.5), body)
    for i in range(5):
        x = -w / 2 + 0.2 + i * (w - 0.4) / 4
        cyl(0.2, 3.6, (x, -d / 2 - 0.35, 2.5), RED, 8); cyl(0.2, 3.6, (x, d / 2 + 0.35, 2.5), RED, 8)
    box((1.6, 0.12, 2.4), (0, -d / 2 - 0.02, 1.9), WOOD)
    for x in (-w / 4 - 0.5, w / 4 + 0.5): box((1.4, 0.12, 1.1), (x, -d / 2 - 0.02, 2.6), WOOD2)
    box((w + 1.6, d + 1.6, 0.3), (0, 0, 4.4), WOOD); roof(w + 0.8, d + 0.8, 3.0, (0, 0, 4.5), roofm, 1.1)
    for x in (-1.3, 1.3): sph(0.3, (x, -d / 2 - 0.9, 3.6), LAMP, (1, 1, 1.3), 8, 6)
    R[name] = export(name)
def pagoda():
    clear(); box((7, 7, 1), (0, 0, 0.5), STONE)
    for i in range(5):
        s = 5 - i * 0.75; z = 1 + i * 3.0
        box((s, s, 2.4), (0, 0, z + 1.2), PLASTER if i % 2 == 0 else RED)
        roof(s + 0.6, s + 0.6, 1.0, (0, 0, z + 2.3), TILE_R, 1.0)
    cyl(0.12, 3.5, (0, 0, 17.5), GOLD, 6)
    for k in range(4): sph(0.35, (0, 0, 16.4 + k * 0.7), GOLD, (1, 1, 0.5), 8, 5)
    R["pagoda"] = export("pagoda")
def stall(name, cloth):
    clear(); box((3, 1.6, 0.9), (0, 0, 0.45), WOOD2); box((3.2, 1.8, 0.1), (0, 0, 0.95), WOOD)
    for x in (-1.45, 1.45):
        for y in (-0.8, 0.8): cyl(0.07, 2.6, (x, y, 1.3), WOOD, 6)
    roof(3.0, 1.8, 0.6, (0, 0, 2.55), cloth, 0.35)
    for i, c in enumerate([CLOTH_Y, CLOTH_R, JADE, GOLD]):
        box((0.4, 0.4, 0.3), (-1 + i * 0.65, 0, 1.15), c)
    sph(0.18, (1.5, -0.95, 2.3), LAMP, (1, 1, 1.4), 8, 6)
    R[name] = export(name)
def lantern():
    clear(); cyl(0.08, 3.2, (0, 0, 1.6), WOOD, 6); box((1.1, 0.1, 0.1), (0.5, 0, 3.15), WOOD)
    cyl(0.25, 0.08, (0, 0, 0.04), STONE, 8); sph(0.32, (0.95, 0, 2.6), LAMP, (1, 1, 1.35), 10, 7)
    cyl(0.18, 0.08, (0.95, 0, 3.05), GOLD, 8); cyl(0.18, 0.08, (0.95, 0, 2.15), GOLD, 8)
    R["lantern"] = export("lantern")
def poplar():
    clear(); cyl(0.2, 3, (0, 0, 1.5), BARK, 6, 0.12)
    for i, (z, r) in enumerate([(3.2, 1.3), (4.6, 1.1), (5.8, 0.8)]):
        sph(r, (0, 0, z), LEAF if i % 2 == 0 else LEAF2, (1, 1, 1.4), 7, 5, smooth=False)
    R["poplar"] = export("poplar")
def willow():
    clear(); cyl(0.3, 2.6, (0, 0, 1.3), BARK, 7, 0.2)
    sph(2.2, (0, 0, 3.6), LEAF2, (1, 1, 0.7), 9, 6, smooth=False)
    for k in range(10):
        a = k * 0.628; cyl(0.25, 2.2, (math.cos(a) * 1.8, math.sin(a) * 1.8, 2.6), LEAF, 5, 0.05)
    R["willow"] = export("willow")
def rock():
    RK = mat("rock", (0.52, 0.45, 0.38)); clear(); sph(1.0, (0, 0, 0.4), RK, (1.3, 1.0, 0.7), 7, 5, smooth=False); sph(0.5, (0.9, 0.4, 0.2), RK, (1, 1, 0.8), 6, 4, smooth=False)
    R["rock"] = export("rock")
def props():
    clear()
    for i, (x, y) in enumerate([(0, 0), (0.7, 0.2), (0.3, 0.75)]):
        cyl(0.32, 0.8, (x, y, 0.4), EARTH2 if i else TILE_R, 10, 0.24, smooth=True)
    box((0.8, 0.8, 0.8), (-0.9, 0.2, 0.4), WOOD2); box((0.6, 0.6, 0.6), (-0.9, 0.2, 1.1), WOOD)
    R["props"] = export("props")
def cart():
    clear(); box((2.6, 1.4, 0.2), (0, 0, 0.9), WOOD2); box((2.6, 0.1, 0.5), (0, 0.7, 1.2), WOOD); box((2.6, 0.1, 0.5), (0, -0.7, 1.2), WOOD)
    for y in (-0.85, 0.85): cyl(0.6, 0.12, (0.2, y, 0.6), WOOD, 12, rot=(90, 0, 0))
    box((2.2, 0.08, 0.08), (2.2, 0.3, 0.8), WOOD); box((2.2, 0.08, 0.08), (2.2, -0.3, 0.8), WOOD)
    box((1.2, 1.0, 0.7), (-0.3, 0, 1.35), CLOTH_Y); box((0.8, 0.9, 0.5), (0.7, 0, 1.25), CLOTH_B)
    R["cart"] = export("cart")
def stele():  # teleporter placeholder
    clear(); box((3, 3, 0.4), (0, 0, 0.2), STONE); box((1.0, 0.5, 3.2), (0, 0, 2.0), STONE)
    sph(0.5, (0, 0, 4.0), JADE, (1, 1, 1), 8, 6); cyl(1.2, 0.1, (0, 0, 0.45), JADE, 16)
    R["stele"] = export("stele")
def well():
    clear(); cyl(1.1, 0.9, (0, 0, 0.45), STONE, 10); cyl(0.85, 0.92, (0, 0, 0.5), mat("water", (0.15, 0.3, 0.4), 0.1), 10)
    for x in (-1, 1): cyl(0.08, 2.0, (x, 0, 1.4), WOOD, 6)
    roof(2.4, 1.4, 0.7, (0, 0, 2.4), TILE, 0.3)
    R["well"] = export("well")
RUN = globals().get("RUN_ONLY")
for f in [wall, tower, gatehouse, lambda: hall("hall"), lambda: hall("hall_red", 7, 5, TILE_R, mat("plaster2", (0.78, 0.66, 0.5))),
          lambda: hall("shop", 5, 4, TILE, PLASTER), pagoda, lambda: stall("stall_b", CLOTH_B), lambda: stall("stall_r", CLOTH_R),
          lambda: stall("stall_g", CLOTH_G), lantern, poplar, willow, rock, props, cart, stele, well]:
    f()
result = R
