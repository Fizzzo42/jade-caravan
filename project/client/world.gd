extends Node3D
## Builds the static world from Layout + the Blender GLBs: Lanmen town, Reedwind Plain, horizon, sky.
const A := "res://assets/"
var scenes := {}

func model(n: String) -> Node3D:
	if not scenes.has(n): scenes[n] = load(A + n + ".glb")
	return scenes[n].instantiate()

func put(n: String, p: Vector2, yaw: float = 0.0, s: float = 1.0, y: float = 0.0) -> Node3D:
	var m := model(n); add_child(m)
	m.position = Vector3(p.x, y, p.y); m.rotation.y = deg_to_rad(yaw); m.scale = Vector3.ONE * s
	return m

func build() -> void:
	var noise := NoiseTexture2D.new(); noise.width = 256; noise.height = 256; noise.seamless = true
	var fn := FastNoiseLite.new(); fn.frequency = 0.02; noise.noise = fn
	# ground: plain
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(520, 520); pm.subdivide_width = 1; g.mesh = pm
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/ground.gdshader"); sm.set_shader_parameter("noise", noise)
	g.material_override = sm; g.position = Vector3(0, -0.02, 60); add_child(g)
	var town := MeshInstance3D.new(); var tp := PlaneMesh.new(); tp.size = Vector2(60, 60); town.mesh = tp
	var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/paving.gdshader"); tm.set_shader_parameter("noise", noise)
	town.material_override = tm; town.position = Vector3(0, 0.01, 0); add_child(town)
	var gate_road := MeshInstance3D.new(); var gp := PlaneMesh.new(); gp.size = Vector2(8, 6); gate_road.mesh = gp
	gate_road.material_override = tm; gate_road.position = Vector3(0, 0.012, 30); add_child(gate_road)
	# click plane (layer 1)
	var body := StaticBody3D.new(); body.collision_layer = 1; var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(600, 0.2, 600); cs.shape = bs; body.add_child(cs); body.position = Vector3(0, -0.1, 60); add_child(body)
	# walls
	var h := Defs.TOWN_HALF
	for i in range(6):
		var x := -25.0 + i * 10.0
		put("wall", Vector2(x, -h))
		put("wall", Vector2(-h, x), 90); put("wall", Vector2(h, x), 90)
	for x in [-25.0, -15.0, 15.0, 25.0]: put("wall", Vector2(x, h))
	var w1 := put("wall", Vector2(-11.0, h)); w1.scale = Vector3(0.6, 1.0, 0.99)
	var w2 := put("wall", Vector2(11.0, h)); w2.scale = Vector3(0.6, 1.0, 0.99)
	for b in Layout.BUILDINGS: put(b["m"], b["p"], b["yaw"])
	for l in Layout.LANTERNS: put("lantern", l, 0.0 if l.x < 0 else 180.0)
	# banners along the avenue (simple cloth quads)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	# Reedwind Plain: trees, rocks, reeds, grass, props
	for i in range(70):
		var p := Vector2(rng.randf_range(-75, 75), rng.randf_range(34, 140))
		if abs(p.x) < 6: continue
		put("rock", p, rng.randf() * 360, rng.randf_range(0.5, 1.6))
	for i in range(55):
		var p2 := Vector2(rng.randf_range(-80, 80), rng.randf_range(36, 120))
		if abs(p2.x) < 7: continue
		put("poplar" if rng.randf() < 0.6 else "willow", p2, rng.randf() * 360, rng.randf_range(0.8, 1.3))
	for i in range(26):   # outside the walls: trees along the west/east/north for depth
		var side := -1.0 if i % 2 == 0 else 1.0
		put("poplar", Vector2(side * rng.randf_range(36, 70), rng.randf_range(-60, 28)), rng.randf() * 360, rng.randf_range(0.9, 1.4))
	put("cart", Vector2(5, 40), 160); put("props", Vector2(6.5, 42), 30); put("stele", Vector2(-6, 38), 0, 0.6)
	# town life: banners along the avenue, tea tables, drum tower, camels resting outside the gate
	for z in [-2.0, 8.0, 18.0]:
		put("banner", Vector2(-4.6, z), 0); put("banner", Vector2(4.6, z), 180)
	put("tea_set", Vector2(-3.5, 4.5), 0); put("tea_set", Vector2(3.5, 4.5), 40); put("tea_set", Vector2(-14, -10), 10)
	put("camel", Vector2(-9, 37), 70); put("camel", Vector2(-11.5, 38.5), 95); put("camel", Vector2(10, 35.5), -80)
	put("cart", Vector2(-13, 35), 10)
	for i in range(40):   # reed beds in the western marsh
		put("reeds", Vector2(rng.randf_range(-60, -18), rng.randf_range(55, 85)), rng.randf() * 360, rng.randf_range(0.8, 1.4))
	_grass(rng)
	_mountains(rng)
	_ember_pit()

func _grass(rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var blade := PrismMesh.new(); blade.size = Vector3(0.18, 0.7, 0.05); mm.mesh = blade
	mm.use_colors = true; mm.instance_count = 5000
	for i in range(mm.instance_count):
		var p := Vector2(rng.randf_range(-75, 75), rng.randf_range(32, 120))
		if abs(p.x) < 5: p.x += 10 * signf(p.x + 0.01)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.6)), Vector3(p.x, 0.3, p.y))
		mm.set_instance_transform(i, t)
		var reed := p.x < -12 and p.y < 80
		mm.set_instance_color(i, Color(0.55, 0.6, 0.3).lerp(Color(0.78, 0.7, 0.4), rng.randf()) if not reed else Color(0.6, 0.62, 0.35))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.roughness = 1.0
	mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

func _mountains(rng: RandomNumberGenerator) -> void:
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.62, 0.5, 0.38); mat.roughness = 1.0
	var snow := StandardMaterial3D.new(); snow.albedo_color = Color(0.92, 0.9, 0.86)
	for i in range(34):
		var a := TAU * i / 34.0 + rng.randf() * 0.1
		var d := rng.randf_range(190, 240)
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new()
		var hh := rng.randf_range(35, 80); cm.top_radius = rng.randf_range(0, 6); cm.bottom_radius = rng.randf_range(40, 70); cm.height = hh; cm.radial_segments = 7
		c.mesh = cm; c.material_override = mat; c.position = Vector3(cos(a) * d, hh / 2 - 2, 60 + sin(a) * d); c.rotation.y = rng.randf() * TAU
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(c)
		if hh > 65:
			var s := MeshInstance3D.new(); var sc := CylinderMesh.new(); sc.top_radius = 0; sc.bottom_radius = cm.bottom_radius * 0.22 + cm.top_radius; sc.height = hh * 0.22; sc.radial_segments = 7
			s.mesh = sc; s.material_override = snow; s.position = c.position + Vector3(0, hh * 0.39 + 0.5, 0); s.rotation.y = c.rotation.y; add_child(s)

func _ember_pit() -> void:
	## The boss lair: scorched ring of rocks with glowing embers at the far south.
	var c := Vector2(0, 122)
	for i in range(12):
		var a := TAU * i / 12.0
		put("rock", c + Vector2.from_angle(a) * 9.0, rad_to_deg(a), 1.3 + 0.4 * sin(i * 1.7))
	var m := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 8; cm.bottom_radius = 8; cm.height = 0.05; m.mesh = cm
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.25, 0.15, 0.1); mat.emission_enabled = true; mat.emission = Color(0.6, 0.18, 0.05); mat.emission_energy_multiplier = 0.6
	m.material_override = mat; m.position = Vector3(c.x, 0.02, c.y); add_child(m)

func environment(parent: Node) -> DirectionalLight3D:
	var we := WorldEnvironment.new(); var env := Environment.new()
	var sky := Sky.new(); var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.32, 0.5, 0.78); psm.sky_horizon_color = Color(0.86, 0.78, 0.66)
	psm.ground_horizon_color = Color(0.75, 0.66, 0.52); psm.ground_bottom_color = Color(0.45, 0.38, 0.3)
	psm.sun_angle_max = 20.0
	sky.sky_material = psm; env.sky = sky; env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.55; env.tonemap_exposure = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true; env.fog_light_color = Color(0.85, 0.77, 0.64); env.fog_density = 0.0022; env.fog_sky_affect = 0.3
	env.glow_enabled = true; env.glow_intensity = 0.5; env.glow_bloom = 0.0; env.glow_hdr_threshold = 1.2
	we.environment = env; parent.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.light_color = Color(1.0, 0.93, 0.8); sun.light_energy = 1.0; sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	parent.add_child(sun)
	return sun
