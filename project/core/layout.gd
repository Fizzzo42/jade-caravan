class_name Layout
## Shared world layout: the town's buildings and collision boxes. Used by the simulation (collision)
## and by the client (placing the Blender models). Pure data so a server can load the same file.
## Each entry: model, pos (x,z), yaw (deg), solid half-extents (x,z) or Vector2.ZERO for no collision.

const BUILDINGS := [
	{"m": "gatehouse", "p": Vector2(0, 30), "yaw": 0, "s": Vector2.ZERO},
	{"m": "tower", "p": Vector2(-30, -30), "yaw": 0, "s": Vector2(2.2, 2.2)},
	{"m": "tower", "p": Vector2(30, -30), "yaw": 0, "s": Vector2(2.2, 2.2)},
	{"m": "tower", "p": Vector2(-30, 30), "yaw": 0, "s": Vector2(2.2, 2.2)},
	{"m": "tower", "p": Vector2(30, 30), "yaw": 0, "s": Vector2(2.2, 2.2)},
	{"m": "pagoda", "p": Vector2(0, -20), "yaw": 0, "s": Vector2(3.5, 3.5)},
	{"m": "hall", "p": Vector2(-17, -18), "yaw": 0, "s": Vector2(5.0, 3.6)},
	{"m": "hall", "p": Vector2(17, -18), "yaw": 0, "s": Vector2(5.0, 3.6)},
	{"m": "hall_red", "p": Vector2(-20, 2), "yaw": 90, "s": Vector2(3.0, 4.0)},
	{"m": "hall_red", "p": Vector2(20, 2), "yaw": -90, "s": Vector2(3.0, 4.0)},
	{"m": "shop", "p": Vector2(-12, 1), "yaw": 90, "s": Vector2(2.3, 2.8)},
	{"m": "shop", "p": Vector2(12, 1), "yaw": -90, "s": Vector2(2.3, 2.8)},
	{"m": "hall_red", "p": Vector2(-21, 17), "yaw": 90, "s": Vector2(3.0, 4.0)},
	{"m": "hall_red", "p": Vector2(21, 17), "yaw": -90, "s": Vector2(3.0, 4.0)},
	{"m": "stall_r", "p": Vector2(-11, 16), "yaw": 90, "s": Vector2(1.0, 1.6)},
	{"m": "stall_b", "p": Vector2(11, 16), "yaw": -90, "s": Vector2(1.0, 1.6)},
	{"m": "stall_g", "p": Vector2(-6, 9.5), "yaw": 0, "s": Vector2(1.6, 0.9)},
	{"m": "stall_b", "p": Vector2(6, 9.5), "yaw": 0, "s": Vector2(1.6, 0.9)},
	{"m": "stall_r", "p": Vector2(-14, 9), "yaw": 0, "s": Vector2(1.6, 0.9)},
	{"m": "stall_g", "p": Vector2(14, 9), "yaw": 0, "s": Vector2(1.6, 0.9)},
	{"m": "stele", "p": Vector2(0, -4), "yaw": 0, "s": Vector2(0.8, 0.6)},
	{"m": "well", "p": Vector2(0, 6), "yaw": 0, "s": Vector2.ZERO},
	{"m": "cart", "p": Vector2(-4.5, 21), "yaw": 20, "s": Vector2(1.4, 1.0)},
	{"m": "props", "p": Vector2(9, 21), "yaw": 0, "s": Vector2(1.0, 0.8)},
	{"m": "props", "p": Vector2(-17, 9.5), "yaw": 70, "s": Vector2(0.9, 0.9)},
	{"m": "props", "p": Vector2(17, -10), "yaw": 30, "s": Vector2(0.9, 0.9)},
	{"m": "drum_tower", "p": Vector2(-23, -25), "yaw": 0, "s": Vector2(3.0, 3.0), "deco": true},
	{"m": "willow", "p": Vector2(-24, -6), "yaw": 0, "s": Vector2(0.5, 0.5)},
	{"m": "willow", "p": Vector2(24, -6), "yaw": 40, "s": Vector2(0.5, 0.5)},
	{"m": "poplar", "p": Vector2(-8, -12), "yaw": 0, "s": Vector2(0.4, 0.4)},
	{"m": "poplar", "p": Vector2(8, -12), "yaw": 0, "s": Vector2(0.4, 0.4)},
	{"m": "poplar", "p": Vector2(-25, 24), "yaw": 0, "s": Vector2(0.4, 0.4)},
	{"m": "poplar", "p": Vector2(25, 24), "yaw": 0, "s": Vector2(0.4, 0.4)},
]
const LANTERNS := [Vector2(-3, 26), Vector2(3, 26), Vector2(-3, 14), Vector2(3, 14), Vector2(-3, 1), Vector2(3, 1),
	Vector2(-4, -12), Vector2(4, -12), Vector2(-15, -8), Vector2(15, -8), Vector2(-15, 12), Vector2(15, 12)]

static func solids() -> Array:
	## Axis-aligned collision rects (Rect2 in x/z) for walls + buildings.
	var h := Defs.TOWN_HALF
	var g := Defs.GATE_HALF
	var r: Array = [
		Rect2(-h - 1.3, -h - 1.3, 2 * h + 2.6, 2.6),          # north wall
		Rect2(-h - 1.3, -h - 1.3, 2.6, 2 * h + 2.6),          # west
		Rect2(h - 1.3, -h - 1.3, 2.6, 2 * h + 2.6),           # east
		Rect2(-h - 1.3, h - 1.3, h + 1.3 - g, 2.6),           # south-left of gate
		Rect2(g, h - 1.3, h + 1.3 - g, 2.6),                  # south-right of gate
		Rect2(-8.0, h - 2.5, 4.0 - 0.1, 5.0),                 # gate piers
		Rect2(4.1, h - 2.5, 4.0, 5.0),
	]
	for b in BUILDINGS:
		var s: Vector2 = b["s"]
		if s == Vector2.ZERO: continue
		var yaw := int(b["yaw"])
		if abs(yaw) == 90: s = Vector2(s.y, s.x)
		r.append(Rect2(b["p"] - s, s * 2.0))
	return r

static func in_town(p: Vector2) -> bool:
	return abs(p.x) < Defs.TOWN_HALF and abs(p.y) < Defs.TOWN_HALF
