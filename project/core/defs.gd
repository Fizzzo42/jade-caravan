class_name Defs
## Static, serialisable game data for Jade Caravan. All names and text are original.
## Shared by client and (future) server: never put engine nodes in here.

const GAME_NAME := "Jade Caravan"
const TOWN := "Lanmen"
const FIELD := "Reedwind Plain"
const MAX_LEVEL := 20
const BAG_SIZE := 32
const STORAGE_SIZE := 48
const TOWN_HALF := 30.0          # walls from -30..30 on x and z
const GATE_HALF := 4.0           # gate gap on the south wall (z = +30)
const SPAWN := Vector2(0, 6)     # revive point (town plaza)

const RARITY := ["Common", "Fine", "Rare", "Epic", "Unique"]
const RARITY_COLOR := [Color(0.92, 0.9, 0.85), Color(0.45, 0.9, 0.45), Color(0.4, 0.65, 1.0), Color(0.78, 0.45, 1.0), Color(1.0, 0.75, 0.2)]

const CLASSES := {
	"blade": {"name": "Bladeguard", "weapon": "blade", "str": 24, "int": 16, "model": "pc_blade",
		"desc": "Sabre and shield. Sturdy front-liner who shrugs off hits and answers with heavy cuts."},
	"glaive": {"name": "Glaivedancer", "weapon": "glaive", "str": 22, "int": 18, "model": "pc_glaive",
		"desc": "Long moon-glaive. Sweeping strikes hit every foe around you; ideal for pulling packs."},
	"bow": {"name": "Windarcher", "weapon": "bow", "str": 18, "int": 22, "model": "pc_bow",
		"desc": "Horn bow. Strikes from range and kites. Pairs well with Lantern Arts for an INT build."},
}

const TREES := {
	"blade": {"name": "Steelwall Sabre", "stat": "str", "desc": "Sabre & shield techniques"},
	"glaive": {"name": "Moon Glaive", "stat": "str", "desc": "Sweeping polearm forms"},
	"bow": {"name": "Wind Bow", "stat": "str", "desc": "Archery and fleet movement"},
	"ember": {"name": "Lantern Arts", "stat": "int", "desc": "Inner fire, magical damage (INT)"},
	"jade": {"name": "Jade Breath", "stat": "int", "desc": "Healing, wards and focus (INT)"},
}

# type: attack | aoe | buff | heal | dot | shield.  dmg: phys | mag.  range 0 = weapon range.
# aoe_on: "self" (around caster) or "target" (around target).  rank adds +12% power per rank.
const SKILLS := {
	# Steelwall Sabre
	"riverstone_cut": {"name": "Riverstone Cut", "tree": "blade", "req": 1, "type": "attack", "dmg": "phys", "mult": 1.7, "cd": 3.0, "mp": 12, "icon": "RC", "desc": "A heavy downward cut."},
	"tortoise_stance": {"name": "Tortoise Stance", "tree": "blade", "req": 3, "type": "buff", "cd": 30.0, "mp": 25, "dur": 90.0, "fx": {"pdef_pct": 30, "mdef_pct": 10}, "icon": "TS", "desc": "Brace behind the shield: +30% physical, +10% magic defence."},
	"twin_crane": {"name": "Twin Crane Slash", "tree": "blade", "req": 5, "type": "attack", "dmg": "phys", "mult": 1.25, "hits": 2, "cd": 6.0, "mp": 22, "icon": "TC", "desc": "Two quick rising slashes."},
	"shield_bash": {"name": "Shield Bash", "tree": "blade", "req": 7, "type": "attack", "dmg": "phys", "mult": 1.5, "stun": 2.0, "cd": 12.0, "mp": 30, "icon": "SB", "desc": "Slam the shield, stunning the foe for 2 s."},
	"iron_oath": {"name": "Iron Oath", "tree": "blade", "req": 9, "type": "buff", "cd": 60.0, "mp": 40, "dur": 120.0, "fx": {"hp_pct": 15, "patk_pct": 10}, "icon": "IO", "desc": "+15% max HP and +10% physical attack."},
	"gate_breaker": {"name": "Gatebreaker", "tree": "blade", "req": 12, "type": "aoe", "aoe_on": "self", "radius": 3.0, "dmg": "phys", "mult": 2.2, "cd": 14.0, "mp": 45, "icon": "GB", "desc": "A shield-led charge that shakes everything near you."},
	"thousand_walls": {"name": "Thousand Walls", "tree": "blade", "req": 15, "type": "buff", "cd": 90.0, "mp": 60, "dur": 45.0, "fx": {"pdef_pct": 45, "hp_pct": 20, "block": 0}, "icon": "TW", "desc": "Become an unbreakable rampart: +45% physical defence, +20% max HP."},
	# Moon Glaive
	"crescent_sweep": {"name": "Crescent Sweep", "tree": "glaive", "req": 1, "type": "aoe", "aoe_on": "self", "radius": 3.0, "dmg": "phys", "mult": 1.35, "cd": 4.0, "mp": 15, "icon": "CS", "desc": "Sweep the glaive in a full circle."},
	"dragon_thrust": {"name": "Rising Dragon Thrust", "tree": "glaive", "req": 3, "type": "attack", "dmg": "phys", "mult": 2.3, "cd": 7.0, "mp": 22, "icon": "DT", "desc": "A lunging thrust that lifts the blade skyward."},
	"battle_fervor": {"name": "Battle Fervor", "tree": "glaive", "req": 4, "type": "buff", "cd": 30.0, "mp": 25, "dur": 60.0, "fx": {"aspd_pct": 25}, "icon": "BF", "desc": "+25% attack speed."},
	"windmill": {"name": "Turning Windmill", "tree": "glaive", "req": 6, "type": "aoe", "aoe_on": "self", "radius": 3.6, "dmg": "phys", "mult": 1.9, "cd": 10.0, "mp": 35, "icon": "TW", "desc": "Spin the glaive overhead, cutting all around."},
	"heaven_split": {"name": "Heaven Splitter", "tree": "glaive", "req": 9, "type": "attack", "dmg": "phys", "mult": 3.6, "cd": 18.0, "mp": 50, "icon": "HS", "desc": "Leap and bring the glaive down like lightning."},
	"tide_of_blades": {"name": "Tide of Blades", "tree": "glaive", "req": 12, "type": "aoe", "aoe_on": "target", "radius": 4.0, "dmg": "phys", "mult": 2.6, "cd": 16.0, "mp": 55, "icon": "TB", "desc": "A rolling flurry that floods the target's area."},
	"crescent_storm": {"name": "Crescent Storm", "tree": "glaive", "req": 15, "type": "aoe", "aoe_on": "self", "radius": 5.0, "dmg": "phys", "mult": 3.4, "cd": 24.0, "mp": 75, "icon": "CR", "desc": "A storm of moon-arcs scything everything within 5 m."},
	# Wind Bow
	"swift_shot": {"name": "Swift Shot", "tree": "bow", "req": 1, "type": "attack", "dmg": "phys", "mult": 1.55, "cd": 3.0, "mp": 10, "icon": "SS", "desc": "A quick, well-aimed arrow."},
	"hawk_eye": {"name": "Hawk Eye", "tree": "bow", "req": 3, "type": "buff", "cd": 30.0, "mp": 20, "dur": 90.0, "fx": {"range": 4.0, "crit": 10}, "icon": "HE", "desc": "+4 m range and +10% critical chance."},
	"fleet_foot": {"name": "Fleet Foot", "tree": "bow", "req": 4, "type": "buff", "cd": 30.0, "mp": 18, "dur": 60.0, "fx": {"speed_pct": 25}, "icon": "FF", "desc": "+25% movement speed."},
	"scatter_rain": {"name": "Scatter Rain", "tree": "bow", "req": 5, "type": "aoe", "aoe_on": "target", "radius": 4.0, "dmg": "phys", "mult": 1.6, "cd": 10.0, "mp": 32, "icon": "VR", "desc": "Loose a volley that rains around the target."},
	"piercing_gale": {"name": "Piercing Gale", "tree": "bow", "req": 7, "type": "attack", "dmg": "phys", "mult": 2.9, "cd": 9.0, "mp": 30, "icon": "PG", "desc": "An arrow wrapped in a howling wind."},
	"sky_lance": {"name": "Sky Lance", "tree": "bow", "req": 11, "type": "attack", "dmg": "phys", "mult": 4.0, "cd": 20.0, "mp": 55, "icon": "SL", "desc": "A charged shot that falls from high above."},
	"falling_star": {"name": "Falling Star Volley", "tree": "bow", "req": 15, "type": "aoe", "aoe_on": "target", "radius": 5.0, "dmg": "phys", "mult": 2.9, "cd": 22.0, "mp": 70, "icon": "FS", "desc": "Arrows fall like a meteor shower around the target."},
	# Lantern Arts (INT, any class)
	"ember_dart": {"name": "Ember Dart", "tree": "ember", "req": 1, "type": "attack", "dmg": "mag", "mult": 1.6, "range": 16.0, "cd": 2.5, "mp": 14, "icon": "ED", "desc": "Flick a spark of inner fire."},
	"flame_lotus": {"name": "Flame Lotus", "tree": "ember", "req": 4, "type": "aoe", "aoe_on": "target", "radius": 3.5, "dmg": "mag", "mult": 2.0, "range": 14.0, "cd": 9.0, "mp": 35, "icon": "FL", "desc": "A lotus of flame blooms under the target."},
	"burning_mark": {"name": "Burning Mark", "tree": "ember", "req": 6, "type": "dot", "dmg": "mag", "mult": 0.55, "ticks": 6, "range": 14.0, "cd": 12.0, "mp": 26, "icon": "BM", "desc": "Brand the foe; it burns every second for 6 s."},
	"lantern_ward": {"name": "Lantern Glow", "tree": "ember", "req": 3, "type": "buff", "cd": 30.0, "mp": 22, "dur": 90.0, "fx": {"matk_pct": 15}, "icon": "LG", "desc": "+15% magical attack."},
	"phoenix_ascent": {"name": "Phoenix Ascent", "tree": "ember", "req": 9, "type": "attack", "dmg": "mag", "mult": 3.7, "range": 15.0, "cd": 20.0, "mp": 60, "icon": "PA", "desc": "A firebird bursts from your palm."},
	"ember_ring": {"name": "Ring of Embers", "tree": "ember", "req": 12, "type": "aoe", "aoe_on": "self", "radius": 4.0, "dmg": "mag", "mult": 2.4, "cd": 15.0, "mp": 55, "icon": "RE", "desc": "Inner fire erupts in a ring around you."},
	# Jade Breath (INT, any class)
	"jade_mend": {"name": "Jade Mend", "tree": "jade", "req": 1, "type": "heal", "base": 40, "mult": 1.1, "cd": 8.0, "mp": 30, "icon": "JM", "desc": "Restore HP (scales with magical attack)."},
	"jade_skin": {"name": "Jade Skin", "tree": "jade", "req": 3, "type": "buff", "cd": 30.0, "mp": 25, "dur": 120.0, "fx": {"mdef_pct": 25, "pdef_pct": 10}, "icon": "JS", "desc": "+25% magic and +10% physical defence."},
	"flowing_qi": {"name": "Flowing Qi", "tree": "jade", "req": 5, "type": "buff", "cd": 45.0, "mp": 10, "dur": 60.0, "fx": {"mp_regen": 6.0}, "icon": "FQ", "desc": "Regain 6 MP every second."},
	"spring_rain": {"name": "Spring Rain", "tree": "jade", "req": 11, "type": "heal", "base": 120, "mult": 1.8, "cd": 20.0, "mp": 60, "icon": "SR", "desc": "A great restoring breath (scales with magical attack)."},
	"celestial_ward": {"name": "Celestial Ward", "tree": "jade", "req": 8, "type": "shield", "pct": 30, "cd": 60.0, "mp": 45, "dur": 30.0, "icon": "CW", "desc": "A ward absorbing damage equal to 30% of max HP."},
}

# Creatures of Reedwind Plain (original). zone: centre + radius in world x/z. aggro radius 0 = passive.
const MOBS := {
	"hopper": {"name": "Dune Tusker", "level": 1, "hp": 70, "atk": 9, "def": 4, "mdef": 4, "xp": 14, "gold": [3, 9], "speed": 3.2, "aggro": 0.0, "range": 1.6, "aspd": 1.8, "model": "mob_hopper", "scale": 1.0},
	"fox": {"name": "Reedtail Fox", "level": 3, "hp": 150, "atk": 18, "def": 9, "mdef": 7, "xp": 34, "gold": [6, 16], "speed": 4.2, "aggro": 7.0, "range": 1.8, "aspd": 1.6, "model": "mob_fox", "scale": 1.0},
	"vulture": {"name": "Dust Kite", "level": 4, "hp": 170, "atk": 22, "def": 8, "mdef": 12, "xp": 42, "gold": [8, 18], "speed": 4.6, "aggro": 0.0, "range": 1.8, "aspd": 1.5, "model": "mob_vulture", "scale": 1.0},
	"boar": {"name": "Ashback Boar", "level": 5, "hp": 320, "atk": 30, "def": 16, "mdef": 10, "xp": 66, "gold": [12, 26], "speed": 3.8, "aggro": 8.0, "range": 2.2, "aspd": 2.0, "model": "mob_boar", "scale": 1.0},
	"skink": {"name": "Sunscale Skink", "level": 7, "hp": 440, "atk": 42, "def": 22, "mdef": 20, "xp": 98, "gold": [18, 36], "speed": 4.0, "aggro": 9.0, "range": 2.2, "aspd": 1.7, "model": "mob_skink", "scale": 1.0},
	"greywhisker": {"name": "Greywhisker, Fox of the Mist", "level": 6, "hp": 1500, "atk": 40, "def": 18, "mdef": 22, "xp": 420, "gold": [120, 220], "speed": 5.0, "aggro": 10.0, "range": 2.0, "aspd": 1.3, "model": "mob_fox_unique", "scale": 1.0, "unique": true, "respawn": 180.0},
	"scorpion": {"name": "Glassback Scorpion", "level": 9, "hp": 620, "atk": 58, "def": 34, "mdef": 18, "xp": 150, "gold": [24, 48], "speed": 3.6, "aggro": 8.0, "range": 2.2, "aspd": 1.8, "model": "mob_scorpion", "scale": 1.0},
	"ram": {"name": "Ridgehorn Ram", "level": 11, "hp": 860, "atk": 70, "def": 40, "mdef": 26, "xp": 215, "gold": [30, 60], "speed": 4.4, "aggro": 0.0, "range": 2.3, "aspd": 2.0, "model": "mob_ram", "scale": 1.0},
	"tuskara": {"name": "Tuskara, the Ember Sow", "level": 10, "hp": 9500, "atk": 96, "def": 56, "mdef": 40, "xp": 1100, "gold": [300, 520], "speed": 4.2, "aggro": 12.0, "range": 3.4, "aspd": 2.2, "model": "mob_boar_king", "scale": 1.0, "unique": true, "respawn": 300.0, "slam": {"radius": 5.0, "mult": 1.6, "cd": 9.0}},
}
const ZONES := [
	{"mob": "hopper", "center": Vector2(-14, 44), "radius": 11.0, "count": 9},
	{"mob": "hopper", "center": Vector2(16, 42), "radius": 9.0, "count": 6},
	{"mob": "fox", "center": Vector2(-26, 66), "radius": 12.0, "count": 8},
	{"mob": "vulture", "center": Vector2(24, 64), "radius": 12.0, "count": 6},
	{"mob": "boar", "center": Vector2(0, 86), "radius": 14.0, "count": 9},
	{"mob": "skink", "center": Vector2(-30, 104), "radius": 13.0, "count": 8},
	{"mob": "skink", "center": Vector2(30, 102), "radius": 11.0, "count": 6},
	{"mob": "tuskara", "center": Vector2(0, 122), "radius": 4.0, "count": 1},
	{"mob": "greywhisker", "center": Vector2(-40, 76), "radius": 5.0, "count": 1},
	{"mob": "scorpion", "center": Vector2(50, 94), "radius": 12.0, "count": 8},
	{"mob": "ram", "center": Vector2(48, 124), "radius": 13.0, "count": 7},
]
const FIELD_RECT := Rect2(-70, 30, 140, 110)   # x, z, w, h of walkable plain outside the south gate

# Items. kind: weapon|shield|head|chest|legs|feet|ring|neck|potion|scroll|material
# Weapons have class (weapon type). tier ~ required level.
const ITEMS := {
	"sabre_1": {"name": "Bronze Sabre", "kind": "weapon", "wtype": "blade", "lvl": 1, "patk": 14, "matk": 6, "aspd": 1.2, "range": 2.2, "price": 40},
	"sabre_2": {"name": "Riverforged Sabre", "kind": "weapon", "wtype": "blade", "lvl": 4, "patk": 26, "matk": 11, "aspd": 1.2, "range": 2.2, "price": 260},
	"sabre_3": {"name": "Lantern-Steel Sabre", "kind": "weapon", "wtype": "blade", "lvl": 8, "patk": 44, "matk": 18, "aspd": 1.15, "range": 2.2, "price": 900},
	"glaive_1": {"name": "Ashwood Glaive", "kind": "weapon", "wtype": "glaive", "lvl": 1, "patk": 18, "matk": 5, "aspd": 1.5, "range": 2.8, "price": 45},
	"glaive_2": {"name": "Moonhook Glaive", "kind": "weapon", "wtype": "glaive", "lvl": 4, "patk": 33, "matk": 9, "aspd": 1.5, "range": 2.8, "price": 280},
	"glaive_3": {"name": "Crimson Crescent", "kind": "weapon", "wtype": "glaive", "lvl": 8, "patk": 55, "matk": 15, "aspd": 1.45, "range": 2.8, "price": 950},
	"bow_1": {"name": "Reed Bow", "kind": "weapon", "wtype": "bow", "lvl": 1, "patk": 13, "matk": 8, "aspd": 1.3, "range": 15.0, "price": 45},
	"bow_2": {"name": "Horn Bow", "kind": "weapon", "wtype": "bow", "lvl": 4, "patk": 24, "matk": 14, "aspd": 1.3, "range": 16.0, "price": 280},
	"bow_3": {"name": "Skywhistle Bow", "kind": "weapon", "wtype": "bow", "lvl": 8, "patk": 40, "matk": 22, "aspd": 1.25, "range": 17.0, "price": 950},
	"sabre_4": {"name": "Ninefold Dragon Sabre", "kind": "weapon", "wtype": "blade", "lvl": 12, "patk": 68, "matk": 28, "aspd": 1.1, "range": 2.3, "price": 2600},
	"glaive_4": {"name": "Moonfall Glaive", "kind": "weapon", "wtype": "glaive", "lvl": 12, "patk": 84, "matk": 22, "aspd": 1.4, "range": 2.9, "price": 2700},
	"bow_4": {"name": "Cloudpiercer Bow", "kind": "weapon", "wtype": "bow", "lvl": 12, "patk": 62, "matk": 34, "aspd": 1.2, "range": 18.0, "price": 2700},
	"shield_4": {"name": "Gatewarden Shield", "kind": "shield", "lvl": 12, "pdef": 30, "mdef": 17, "block": 20, "price": 2100},
	"head_4": {"name": "Gilded Lamellar Helm", "kind": "head", "lvl": 12, "pdef": 18, "mdef": 14, "price": 1500},
	"chest_4": {"name": "Gilded Lamellar Coat", "kind": "chest", "lvl": 12, "pdef": 33, "mdef": 22, "price": 2100},
	"legs_4": {"name": "Gilded Lamellar Tassets", "kind": "legs", "lvl": 12, "pdef": 23, "mdef": 17, "price": 1800},
	"feet_4": {"name": "Windstrider Boots", "kind": "feet", "lvl": 12, "pdef": 14, "mdef": 11, "speed": 0.6, "price": 1400},
	"ring_3": {"name": "Sunstone Ring", "kind": "ring", "lvl": 10, "mdef": 9, "hp": 80, "mp": 50, "price": 1100},
	"neck_3": {"name": "Phoenix Feather Torque", "kind": "neck", "lvl": 10, "mdef": 12, "mp": 90, "hp": 40, "price": 1200},
	"shield_1": {"name": "Wicker Shield", "kind": "shield", "lvl": 1, "pdef": 6, "mdef": 3, "block": 8, "price": 30},
	"shield_2": {"name": "Bronze Buckler", "kind": "shield", "lvl": 4, "pdef": 12, "mdef": 6, "block": 12, "price": 210},
	"shield_3": {"name": "Tortoise-Shell Shield", "kind": "shield", "lvl": 8, "pdef": 20, "mdef": 11, "block": 16, "price": 760},
	"head_1": {"name": "Hemp Hood", "kind": "head", "lvl": 1, "pdef": 3, "mdef": 3, "price": 20},
	"chest_1": {"name": "Hemp Tunic", "kind": "chest", "lvl": 1, "pdef": 6, "mdef": 4, "price": 30},
	"legs_1": {"name": "Hemp Trousers", "kind": "legs", "lvl": 1, "pdef": 4, "mdef": 3, "price": 24},
	"feet_1": {"name": "Straw Sandals", "kind": "feet", "lvl": 1, "pdef": 2, "mdef": 2, "speed": 0.2, "price": 18},
	"head_2": {"name": "Lacquered Cap", "kind": "head", "lvl": 4, "pdef": 7, "mdef": 6, "price": 150},
	"chest_2": {"name": "Lacquered Jerkin", "kind": "chest", "lvl": 4, "pdef": 13, "mdef": 9, "price": 220},
	"legs_2": {"name": "Lacquered Greaves", "kind": "legs", "lvl": 4, "pdef": 9, "mdef": 7, "price": 180},
	"feet_2": {"name": "Felt Riding Boots", "kind": "feet", "lvl": 4, "pdef": 5, "mdef": 4, "speed": 0.3, "price": 140},
	"head_3": {"name": "Scaled Helm", "kind": "head", "lvl": 8, "pdef": 12, "mdef": 9, "price": 520},
	"chest_3": {"name": "Scaled Coat", "kind": "chest", "lvl": 8, "pdef": 22, "mdef": 14, "price": 760},
	"legs_3": {"name": "Scaled Tassets", "kind": "legs", "lvl": 8, "pdef": 15, "mdef": 11, "price": 640},
	"feet_3": {"name": "Caravan Master Boots", "kind": "feet", "lvl": 8, "pdef": 9, "mdef": 7, "speed": 0.4, "price": 500},
	"ring_1": {"name": "Copper Knot Ring", "kind": "ring", "lvl": 1, "mdef": 2, "hp": 20, "price": 40},
	"ring_2": {"name": "Green Jade Ring", "kind": "ring", "lvl": 5, "mdef": 5, "hp": 40, "mp": 30, "price": 320},
	"neck_1": {"name": "Cord Amulet", "kind": "neck", "lvl": 1, "mdef": 3, "mp": 20, "price": 40},
	"neck_2": {"name": "Lotus Pendant", "kind": "neck", "lvl": 5, "mdef": 7, "mp": 50, "price": 340},
	"hp_s": {"name": "Red Herb Tonic", "kind": "potion", "restore": "hp", "amount": 140, "stack": 50, "price": 6},
	"hp_m": {"name": "Crimson Root Tonic", "kind": "potion", "restore": "hp", "amount": 380, "stack": 50, "price": 18, "lvl": 5},
	"mp_s": {"name": "Blue Dew Tonic", "kind": "potion", "restore": "mp", "amount": 110, "stack": 50, "price": 6},
	"mp_m": {"name": "Azure Dew Tonic", "kind": "potion", "restore": "mp", "amount": 300, "stack": 50, "price": 18, "lvl": 5},
	"scroll_return": {"name": "Homeward Scroll", "kind": "scroll", "stack": 20, "price": 25},
	"fang": {"name": "Fox Fang", "kind": "material", "stack": 50, "price": 0, "sell": 4},
	"hide": {"name": "Ashback Hide", "kind": "material", "stack": 50, "price": 0, "sell": 9},
	"scale": {"name": "Sun Scale", "kind": "material", "stack": 50, "price": 0, "sell": 14},
	"glass_sting": {"name": "Glass Sting", "kind": "material", "stack": 50, "price": 0, "sell": 22},
	"ridge_horn": {"name": "Ridge Horn", "kind": "material", "stack": 50, "price": 0, "sell": 30},
	"mist_pelt": {"name": "Mist Pelt", "kind": "material", "stack": 50, "price": 0, "sell": 120},
	"jade_shard": {"name": "Forge Jade Shard", "kind": "material", "stack": 50, "price": 40, "desc": "Used by the smith to enhance gear."},
	"ember_tusk": {"name": "Ember Tusk", "kind": "material", "stack": 50, "price": 0, "sell": 260},
}
const EQUIP_SLOTS := ["weapon", "shield", "head", "chest", "legs", "feet", "ring", "neck"]
const MOB_MATS := {"fox": "fang", "boar": "hide", "skink": "scale", "tuskara": "ember_tusk", "scorpion": "glass_sting", "ram": "ridge_horn", "greywhisker": "mist_pelt"}

# Random bonus lines on Fine+ items.
const BONUSES := {
	"str": {"label": "STR", "min": 1, "max": 4}, "int": {"label": "INT", "min": 1, "max": 4},
	"hp": {"label": "Max HP", "min": 15, "max": 60}, "mp": {"label": "Max MP", "min": 15, "max": 60},
	"patk_pct": {"label": "Phys. attack %", "min": 3, "max": 9}, "matk_pct": {"label": "Magic attack %", "min": 3, "max": 9},
	"crit": {"label": "Critical %", "min": 1, "max": 4}, "pdef_pct": {"label": "Phys. defence %", "min": 3, "max": 9},
	"speed_pct": {"label": "Move speed %", "min": 2, "max": 6}, "hp_regen": {"label": "HP regen /s", "min": 1, "max": 3},
}

# Merchants: id -> what they sell.
const SHOPS := {
	"smith": {"title": "Weaponsmith Bao", "sells": ["sabre_1", "sabre_2", "sabre_3", "sabre_4", "glaive_1", "glaive_2", "glaive_3", "glaive_4", "bow_1", "bow_2", "bow_3", "bow_4", "shield_1", "shield_2", "shield_3", "shield_4", "jade_shard"]},
	"tailor": {"title": "Armourer Meilin", "sells": ["head_1", "chest_1", "legs_1", "feet_1", "head_2", "chest_2", "legs_2", "feet_2", "head_3", "chest_3", "legs_3", "feet_3", "head_4", "chest_4", "legs_4", "feet_4", "ring_1", "ring_2", "ring_3", "neck_1", "neck_2", "neck_3"]},
	"herbal": {"title": "Herbalist Old Fen", "sells": ["hp_s", "hp_m", "mp_s", "mp_m", "scroll_return"]},
}
# NPC placement in town (x, z, facing yaw degrees) -- see client/world_view.gd for the buildings.
const NPCS := {
	"smith": {"name": "Weaponsmith Bao", "model": "npc_smith", "pos": Vector2(-9, 4), "role": "shop"},
	"tailor": {"name": "Armourer Meilin", "model": "npc_tailor", "pos": Vector2(9, 4), "role": "shop"},
	"herbal": {"name": "Herbalist Old Fen", "model": "npc_herbal", "pos": Vector2(-8, 16), "role": "shop"},
	"keeper": {"name": "Warehouse Keeper Ruo", "model": "npc_keeper", "pos": Vector2(8, 16), "role": "storage"},
	"sage": {"name": "Waystone Sage Ilu", "model": "npc_sage", "pos": Vector2(0, -8), "role": "teleport"},
	"guard": {"name": "Gate Captain Hu", "model": "npc_guard", "pos": Vector2(-5.5, 25), "role": "talk"},
}
# Hunting contracts (original). giver = NPC id; kill = creature kind; reward gold/xp/item.
const QUESTS := {
	"q_hoppers": {"name": "Tuskers in the Grain", "giver": "guard", "kill": "hopper", "n": 10, "lvl": 1, "xp": 220, "gold": 80, "item": "hp_s", "item_n": 15, "text": "Dune tuskers are rooting under the caravan sheds and goring the grain sacks. Thin them out - ten should do."},
	"q_kites": {"name": "Eyes in the Sky", "giver": "guard", "kill": "vulture", "n": 8, "lvl": 3, "xp": 420, "gold": 140, "item": "mp_s", "item_n": 15, "text": "Dust kites dive at our lookouts. Bring down eight of them by the eastern rocks."},
	"q_foxes": {"name": "Reed Thieves", "giver": "herbal", "kill": "fox", "n": 10, "lvl": 3, "xp": 520, "gold": 160, "item": "ring_1", "item_n": 1, "text": "Reedtail foxes keep raiding my herb baskets. Ten fewer foxes and I'll part with a ring I found."},
	"q_boars": {"name": "Ashback Stampede", "giver": "smith", "kill": "boar", "n": 12, "lvl": 5, "xp": 1100, "gold": 300, "item": "jade_shard", "item_n": 4, "text": "Ashback boars trampled the charcoal pits. Twelve of them, and I'll pay you in forge jade."},
	"q_whisker": {"name": "The Pale Fox", "giver": "herbal", "kill": "greywhisker", "n": 1, "lvl": 6, "xp": 1500, "gold": 500, "item": "neck_2", "item_n": 1, "text": "Hunters speak of a pale fox in the western mist. Its pelt would cure a hundred fevers. Find it."},
	"q_skinks": {"name": "Sun-Baked Scales", "giver": "tailor", "kill": "skink", "n": 12, "lvl": 7, "xp": 2200, "gold": 450, "item": "jade_shard", "item_n": 5, "text": "Sunscale skin makes the finest lamellar. Twelve skinks from the southern dunes, please."},
	"q_scorpions": {"name": "Glass in the Sand", "giver": "keeper", "kill": "scorpion", "n": 10, "lvl": 9, "xp": 3600, "gold": 700, "item": "ring_3", "item_n": 1, "text": "Glassback scorpions nest under the eastern dunes and sting our porters. Ten of them."},
	"q_tuskara": {"name": "The Ember Sow", "giver": "guard", "kill": "tuskara", "n": 1, "lvl": 10, "xp": 6000, "gold": 1500, "item": "jade_shard", "item_n": 10, "text": "Tuskara has woken in the ember pit. Put her back to sleep - for good. Bring friends... or very many tonics."},
}
const ENHANCE_MAX := 9
const TALK := {
	"smith": "Steel remembers the hand that forges it. Bring me Forge Jade Shards and gold and I can enhance your gear - though the higher it climbs, the likelier the jade cracks.",
	"guard": "The plain beyond the gate is quiet near the walls - tuskers and kites. Past the reeds the foxes hunt in packs, the boars charge anything that moves, and in the south dunes the skinks bask. Something huge and burning sleeps in the old ember pit to the south, and hunters swear a pale fox walks in the western mist. East, past the dunes, glass-backed scorpions and ridgehorn rams roam. I'd stay clear until you're seasoned.",
	"sage": "This waystone links Lanmen to the caravan roads. The eastern routes are still closed, but for 20 gold I can send you to the edge of the reeds.",
}

static func xp_to_next(level: int) -> int:
	return int(80.0 * pow(level, 1.85) + 40.0 * level)

static func item_name(it: Dictionary) -> String:
	var d: Dictionary = ITEMS.get(it.get("base", ""), {})
	var n: String = d.get("name", "?")
	if it.get("plus", 0) > 0: n += " +%d" % it["plus"]
	return n

static func CLASSES_BY_WEAPON(w: String) -> String:
	for c in CLASSES:
		if CLASSES[c]["weapon"] == w: return CLASSES[c]["name"]
	return w
