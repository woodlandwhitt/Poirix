extends World
## One. A beach, a bridge with no middle, a lighthouse with no stair, and something in the channel with no eye.
const TOWER := Vector3(7, 0, -30)
const ARENA := Vector3(-5, 0, -21)
const DEEP := Vector3(-27, 0, -20)
const GALLERY := 8.6
var finn: Actor
var mara: Actor
var boss: BossKeeper
var lens_mat: ShaderMaterial
var beams := Node3D.new()
var sea_mesh: MeshInstance3D
var lit := false
var step := 0
var nz: FastNoiseLite
var tried := 0

func height(x: float, z: float) -> float:
	var n := nz.get_noise_2d(x, z)
	var n2 := nz.get_noise_2d(x * 4.0 + 90.0, z * 4.0)
	# The beach you wake on.
	var shore := 11.0 + sin(x * 0.09) * 3.0 + n * 5.0 - 4.5 * exp(-x * x / 26.0)
	var a := lerpf(-4.5, 0.0, smoothstep(shore - 9.0, shore, z)) + 1.5 * smoothstep(shore, shore + 13.0, z) + 2.4 * smoothstep(shore + 14.0, shore + 34.0, z) + n2 * 0.16
	a += smoothstep(26.0, 44.0, absf(x)) * smoothstep(18.0, 34.0, z) * 3.5
	# The lighthouse rock.
	var d := Vector2((x - 4.0) * 0.92, z + 27.0).length() + n * 5.0
	var b := lerpf(-9.0, 2.2, smoothstep(24.0, 15.5, d)) + 1.0 * smoothstep(13.0, 6.0, Vector2(x - TOWER.x, z - TOWER.z).length()) + n2 * 0.22
	# A landing for the old bridge.
	b = maxf(b, 1.25 - 3.2 * smoothstep(1.6, 4.6, absf(x)) - 5.0 * smoothstep(-9.0, -5.5, z))
	return maxf(maxf(a, b), -9.0)

func build() -> void:
	nz = Kit.noise(7, 0.03, 4)
	g = Kit.ground(self, height, 132.0, 176, Kit.earth("coast_sand_01", "seaside_rock", "forest_ground_05", {"turf_from": 2.0, "turf_blend": 1.2, "turf_tint": Color(0.66, 0.86, 0.46), "sand_tint": Color(0.98, 0.93, 0.90)}))
	sky = Kit.air(self, {"sky": "belfast", "yaw": 150.0, "seen": 0.9, "ambient": 0.85, "sun": Vector3(-0.72, 0.17, -0.62), "sun_color": Color(1.0, 0.72, 0.50), "sun_energy": 2.3, "fog": 0.0032, "fog_color": Color(0.74, 0.66, 0.74), "bounce": Color(0.74, 0.58, 0.46), "exposure": 1.0, "shadows": 70.0, "rub": Vector4(0.62, 0.20, -0.75, 0.42), "rub2": Vector4(-0.9, 0.12, 0.42, 0.34)})
	sea_mesh = Kit.sea(self, g, {"swell": 0.15, "shallow": Color(0.16, 0.30, 0.32), "deep": Color(0.015, 0.05, 0.075), "rub": Vector4(0.62, 0.20, -0.75, 0.42), "rub2": Vector4(-0.9, 0.12, 0.42, 0.34)})
	music = "crossing"
	weather = {"waves": -9.0, "wind": -24.0}
	# Cliffs behind the beach, a headland each side.
	Kit.put(self, "coastal_cliff_04", Vector3(4, 0.6, 58), 180.0, 1.0, 1)
	Kit.put(self, "coastal_cliff_02", Vector3(-46, -0.8, 36), 74.0, 1.15, 1)
	Kit.put(self, "coastal_cliff_02", Vector3(50, -0.8, 34), -80.0, 1.2, 1)
	Kit.put(self, "namaqualand_cliff_02", Vector3(-31, -0.8, 19), 150.0, 0.8, 1)
	Kit.put(self, "coast_land_rocks_02", Vector3(15, 0.2, 15), 30.0, 1.1, 1)
	Kit.put(self, "coast_land_rocks_03", Vector3(-15, 0.1, 13), 100.0, 1.2, 1)
	Kit.put(self, "coast_land_rocks_02", Vector3(24, 0.4, 24), 200.0, 1.0, 1)
	Kit.put(self, "namaqualand_boulder_02", Vector3(-6.5, 0.7, 25), 20.0, 1.0, 1)
	Kit.put(self, "namaqualand_boulder_02", Vector3(9.5, 0.9, 27), 220.0, 1.3, 1)
	Kit.put(self, "dead_tree_trunk_02", Vector3(5.0, land_near(Vector3(5, 0, 22)) + 0.1, 22), 35.0, 1.0, 1)
	Kit.put(self, "lambis_shell", Vector3(1.6, land_near(Vector3(1.6, 0, 33)) + 0.02, 33), 40.0, 1.0)
	Kit.put(self, "wooden_crate_01", Vector3(-1.8, land_near(Vector3(-1.8, 0, 21)) - 0.12, 21), 60.0, 1.0, 2, Vector3(0.2, 0, 0.12))
	Kit.put(self, "wine_barrel_01", Vector3(3.2, land_near(Vector3(3.2, 0, 19)) - 0.05, 19), 10.0, 0.9, 2, Vector3(0.14, 0, 0.1))
	# The rock the light stands on.
	Kit.put(self, "namaqualand_cliff_02", Vector3(21, -1.4, -38), -60.0, 1.0, 1)
	Kit.put(self, "namaqualand_cliff_01", Vector3(19, -1.0, -20), -95.0, 1.3, 1)
	Kit.put(self, "coastal_cliff_01", Vector3(6, -4.5, -49), 180.0, 0.55, 1)
	Kit.put(self, "namaqualand_cliff_01", Vector3(-11, -1.6, -36), 130.0, 1.2, 1)
	Kit.put(self, "namaqualand_boulder_02", Vector3(-9.5, land_near(Vector3(-9.5, 0, -17.5)) - 0.1, -17.5), 15.0, 1.35, 1)
	Kit.put(self, "namaqualand_boulder_02", Vector3(-8.0, land_near(Vector3(-8, 0, -26)) - 0.1, -26), 80.0, 1.2, 1)
	Kit.put(self, "island_tree_01", Vector3(14.5, land_near(Vector3(14.5, 0, -24)) - 0.1, -24), 40.0, 1.1)
	Kit.put(self, "island_tree_02", Vector3(1.0, land_near(Vector3(1, 0, -39)) - 0.1, -39), 160.0, 1.1)
	Kit.put(self, "dutch_ship_large_01", Vector3(-95, -6, -95), 120.0, 1.0, 0, Vector3(0.12, 0, 0.42))
	rocks("namaqualand_boulder_05", 90, 5, func(x, z, h): return h > -0.7 and h < 0.7 and absf(x) > 3.5, 0.5, 2.4, 0.15)
	rocks("boulder_01", 26, 8, func(x, z, h): return h > -1.6 and h < 0.2 and absf(x) > 6.0, 0.6, 2.0, 0.3)
	grass(3600, 3, func(x, z, h): return h > 1.9 and nz.get_noise_2d(x * 3.2, z * 3.2) + (h - 2.4) * 0.12 > -0.12 and Vector2(x - TOWER.x, z - TOWER.z).length() > 3.9 and not (absf(x + 3.0) < 3.4 and absf(z - 30.0) < 3.4), 0.95, 40.0)
	grass(700, 4, func(x, z, h): return h > 1.2 and h < 2.1 and absf(x) > 2.6 and nz.get_noise_2d(x * 5.0, z * 5.0) > 0.12, 0.85, 34.0, Color(0.17, 0.14, 0.07), Color(0.62, 0.52, 0.30))
	_bridge_ends()
	_tower()
	_boat_ashore()
	gulls(7, Vector3(0, 0, -10), 34.0)
	finn = person("finn", Vector3(-3.1, land_near(Vector3(-3.1, 0, 28.75)), 28.75), 1.66)
	finn.rotation.y = 0.5
	mara = person("mara", Vector3(0.6, land_near(Vector3(0.6, 0, -19.5)), -19.5), 1.50)
	_low_wall(Vector3(0.6, 0, -18.95), 4.2)
	boss = BossKeeper.new(game, self)
	boss.sea_mat = sea_mesh.material_override
	add_child(boss)
	boss.global_position = DEEP
	boss.rotation.y = PI / 2

func _low_wall(at: Vector3, w: float) -> void:
	var stone := Kit.surface("medieval_blocks_02", 0.6)
	Kit.box(self, at + Vector3.UP * (land_near(at) + 0.32), Vector3(w, 1.0, 0.42), stone, true)
	Kit.box(self, at + Vector3.UP * (land_near(at) + 0.86), Vector3(w + 0.1, 0.12, 0.52), Kit.surface("slate_floor_02", 0.8))

func _bridge_ends() -> void:
	var wood := Kit.surface("weathered_planks", 0.55)
	var dark := Kit.surface("old_planks_02", 1.1, Color(0.62, 0.52, 0.44))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for e: Array in [[14.6, 8.4, -1.0], [-6.9, -11.5, -1.0]]:
		var xf := []
		var z: float = e[0]
		while z > e[1]:
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)), Vector3(rng.randf_range(-0.03, 0.03), 1.46 + rng.randf_range(-0.012, 0.012), z)))
			z -= 0.32
		var p := BoxMesh.new()
		p.size = Vector3(2.0, 0.06, 0.29)
		Kit.scatter(self, p, xf, true, 120.0, wood)
		var len_: float = e[0] - e[1]
		var body := Kit.box(self, Vector3(0, 1.42, (e[0] + e[1]) * 0.5), Vector3(2.0, 0.12, len_ + 0.2), dark, true)
		body.visible = false
		for k: float in [-0.8, 0.8]:
			Kit.beam(self, Vector3(k, 1.32, e[0]), Vector3(k, 1.32, e[1]), 0.09, dark)
			for i in 3:
				var pz := lerpf(e[0] - 0.2, e[1] + 0.25, i / 2.0)
				Kit.beam(self, Vector3(k * 1.2, -4.0, pz), Vector3(k * 1.2, 2.45 - 0.2 * absf(sin(pz * 7.0)), pz), 0.085, dark)
	# Where the middle was: a few last planks fading out.
	for i in 3:
		var q := Kit.box(self, Vector3(0.1 * i, 1.46, 8.2 - i * 0.32), Vector3(1.9 - i * 0.5, 0.05, 0.28), Kit.plain(Color(0.94, 0.93, 0.90), 1.0, 0.0, 0.25))
		q.rotation.y = 0.05 * i

func _boat_ashore() -> void:
	# Dragged up out of reach of the white, propped on one side. Finn stands behind it.
	var at := Vector3(-3.1, 0, 29.75)
	var paint := Kit.surface("weathered_planks", 0.8, Color(0.74, 0.88, 0.92), 1.0, false)
	var wood := Kit.surface("old_planks_02", 0.9, Color(0.95, 0.85, 0.72))
	var n := Node3D.new()
	add_child(n)
	# Lie along the slope of the beach rather than hover over it.
	var ax := Vector3(1, 0, -0.12).normalized()
	var bow := at + ax * 1.7
	var stern := at - ax * 1.7
	bow.y = land_near(bow)
	stern.y = land_near(stern)
	n.position = (bow + stern) * 0.5 + Vector3.DOWN * 0.05
	n.look_at(bow + Vector3.DOWN * 0.05, Vector3.UP)
	var h := Kit.add(n, game.maker._hull(), Vector3(0, 0.12, 0), paint, true)
	h.scale = Vector3.ONE * 1.3
	h.rotation.z = 0.10
	for z: float in [-1.0, 0.1, 1.0]: Kit.box(n, Vector3(0, 0.72, z), Vector3(1.1 if z < 0.5 else 1.3, 0.05, 0.26), wood)
	Kit.beam(n, Vector3(0.75, 0.98, -1.9), Vector3(0.55, 0.92, 1.9), 0.028, wood)
	Kit.beam(n, Vector3(0.9, 0.05, -0.8), Vector3(0.72, 0.62, -0.8), 0.05, wood)
	for i in 5: Kit.rope(n, Vector3(0.30, 0.80, -0.5 + i * 0.09), Vector3(-0.30, 0.80, -0.45 + i * 0.09), -0.04, 0.02)
	lantern(n.to_global(Vector3(0.1, 0.75, 1.0)), true, 0.42)
	var b := n.to_global(Vector3(1.6, 0, 1.6))
	Kit.put(self, "wooden_bucket_01", Vector3(b.x, land_near(b), b.z), 30.0, 0.8, 2)

func _tower() -> void:
	var y := land_near(TOWER) - 0.3
	var wall := Kit.surface("coral_fort_wall_01", 0.34, Color(1.04, 1.0, 0.95))
	var stone := Kit.surface("medieval_blocks_02", 0.42)
	var iron := Kit.plain(Color(0.07, 0.075, 0.08), 0.45, 0.8)
	Kit.pole(self, TOWER + Vector3.UP * (y + 0.5), 3.05, 3.35, 1.4, stone, true, 40)
	Kit.pole(self, TOWER + Vector3.UP * (y + GALLERY * 0.5), 1.95, 2.75, GALLERY, wall, true, 40)
	for i in 3: Kit.pole(self, TOWER + Vector3.UP * (y + 2.9 + i * 2.35), 2.52 - i * 0.215, 2.56 - i * 0.215, 0.16, stone, false, 40)
	Kit.pole(self, TOWER + Vector3.UP * (y + GALLERY + 0.02), 3.0, 2.25, 0.42, stone, true, 40)
	Kit.pole(self, TOWER + Vector3.UP * (y + GALLERY + 0.27), 3.12, 3.12, 0.10, Kit.surface("slate_floor_02", 0.7), true, 40)
	for i in 20:
		var a := TAU * i / 20.0
		var p := TOWER + Vector3(cos(a) * 3.0, y + GALLERY + 0.3, sin(a) * 3.0)
		if i in [4, 5, 6]: continue
		Kit.beam(self, p, p + Vector3.UP * 1.0, 0.022, iron)
		if (i + 1) % 20 in [4]: continue
		var b := TAU * (i + 1) / 20.0
		var q := TOWER + Vector3(cos(b) * 3.0, y + GALLERY + 0.3, sin(b) * 3.0)
		Kit.beam(self, p + Vector3.UP, q + Vector3.UP, 0.026, iron)
		Kit.beam(self, p + Vector3.UP * 0.5, q + Vector3.UP * 0.5, 0.014, iron)
	var top := TOWER + Vector3.UP * (y + GALLERY + 0.32)
	Kit.pole(self, top + Vector3.UP * 0.4, 1.55, 1.6, 0.8, wall, true, 32)
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.75, 0.85, 0.85, 0.13)
	glass.roughness = 0.03
	glass.metallic_specular = 0.9
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	Kit.pole(self, top + Vector3.UP * 1.75, 1.5, 1.5, 1.9, glass, false, 16)
	for i in 8:
		var a := TAU * i / 8.0
		var p := top + Vector3(cos(a) * 1.5, 0.8, sin(a) * 1.5)
		Kit.beam(self, p, p + Vector3.UP * 1.95, 0.035, iron)
	Kit.pole(self, top + Vector3.UP * 3.15, 0.18, 1.78, 0.95, Kit.surface("slate_floor_02", 0.5, Color(0.42, 0.46, 0.48)), false, 24)
	Kit.pole(self, top + Vector3.UP * 3.85, 0.02, 0.05, 1.0, iron)
	Kit.add(self, SphereMesh.new(), top + Vector3.UP * 3.72, iron).scale = Vector3.ONE * 0.34
	lens_mat = Kit.shader("lens", {"lit": 0.0})
	Kit.pole(self, top + Vector3.UP * 1.7, 0.62, 0.62, 1.35, lens_mat, false, 32)
	beams.position = top + Vector3.UP * 1.7
	add_child(beams)
	for k in 2:
		var c := CylinderMesh.new()
		c.top_radius = 5.5
		c.bottom_radius = 0.35
		c.height = 70.0
		c.radial_segments = 20
		c.cap_top = false
		c.cap_bottom = false
		var m := Kit.add(beams, c, Vector3(0, 0, 35.0 * (1 if k else -1)), Kit.shader("beam", {"power": 0.0}))
		m.rotation.x = PI / 2 * (1 if k else -1)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beams.hide()
	# The door, the window, and the ghost of a stair.
	var d := Kit.put(self, "large_castle_door", TOWER + Vector3(0, y + 1.15, 2.62), 0.0, 0.62)
	d.rotation.x = -0.06
	for i in 2:
		var w := Kit.box(self, TOWER + Vector3(0.0, y + 4.6 + i * 2.2, 2.38 - i * 0.19), Vector3(0.5, 0.8, 0.2), Kit.plain(Color(0.02, 0.025, 0.03), 0.12))
		w.rotation.x = -0.08
	for i in 9:
		var a := 1.1 + i * 0.27
		var r := 2.75 - i * 0.02
		var s := Kit.box(self, TOWER + Vector3(cos(a) * r, y + 1.4 + i * 0.26, sin(a) * r), Vector3(0.9, 0.12, 0.34), stone if i < 4 else Kit.plain(Color(0.93, 0.92, 0.89), 1.0, 0.0, 0.2), i < 4)
		s.rotation.y = -a
		s.scale = Vector3.ONE * (1.0 if i < 5 else 1.0 - (i - 4) * 0.2)
	lantern(TOWER + Vector3(1.5, y + 1.22, 3.2), true, 0.5)

func start_at() -> Array:
	step = game.save.flags.get("c1", 0)
	if step == 0: return [Vector3(0.4, land_near(Vector3(0.4, 0, 33.6)) + 0.1, 33.6), 0.12]
	if step == 1: return [Vector3(0, 1.7, -10.5), 0.0]
	return [Vector3(-2, land_near(Vector3(-2, 0, -20)) + 0.2, -20), 1.3]

func page() -> Dictionary:
	var o := {"mode": "free", "title": "The Broken Crossing", "seal": "Make it", "note": "I built this bridge in an afternoon. It looked so sure of itself."}
	if step >= 1 and not lit: o.merge({"title": "The Light", "note": "Ninety-one steps. I drew every one, and never the last."}, true)
	if boss.stage in ["storm", "still"]:
		if boss.stage == "still": o = {}
		else: o.merge({"title": "The Tide Keeper", "note": "Stone holds against water. For a while."}, true)
	return o

func on_made(word: String, out: Dictionary) -> void:
	if step == 0 and out.ok and out.kind in ["span", "boat", "raft", "balloon", "wings", "door", "float"]:
		if not things_to_say.has("f5"):
			things_to_say.f5 = true
			if out.kind != "span": game.director.aside("f6", 1.0)
	tried += 1
	if step == 0 and tried == 2 and not out.ok: game.ui.tell("Stand at the end of the planks and face the far side.", 5.0)

func story() -> void:
	if step == 0: await waking()
	if not alive: return
	if step <= 1: await the_light()
	if not alive: return
	await the_keeper()

func waking() -> void:
	var d: Director = game.director
	var p: Player = game.player
	d.open()
	game.ui.black.color.a = 1.0
	var e := p.global_position + Vector3(0, 0.42, 0)
	d.move(e, e + Vector3(-0.3, 3.0, -2.2), e + Vector3(0, 0.06, 0), e + Vector3(-0.4, 1.3, -3.0), 6.0, 62.0)
	game.ui.fade(0.0, 3.0)
	await d.wait(2.4)
	finn.yaw0 = 0.0
	var f := finn.eyes()
	d.move(e + Vector3(0, 0.1, 0), f + Vector3(0.4, 0.3, 0), p.global_position + Vector3(-0.8, 1.35, -1.4), f, 3.0, 55.0, 36.0)
	await d.wait(1.7)
	d.on_face(finn, 1.0, 1.5, 27.0)
	await d.say("f1", finn)
	d.on_face(finn, -1.0, 1.7, 29.0)
	await d.say("f2", finn)
	var c: int = await game.ui.choose(["“I don't know who I am.”", "“Where is this?”"]) if not d.skipping else 0
	d.on_face(finn, 1.0, 1.4, 26.0)
	await d.say("f_who" if c == 0 else "f_where", finn)
	d.move(Vector3(4.5, 3.4, 20.0), Vector3(0, 1.4, 4.0), Vector3(3.0, 3.0, 17.0), Vector3(0, 1.0, 0.0), 7.0, 46.0)
	await d.say("f3")
	d.on_face(finn, -1.0, 1.35, 25.0)
	await d.say("f4", finn)
	d.close(Vector3(0, 1.8, 8))
	game.card(1)
	goal("Cross the broken bridge", Vector3(0, 2.2, 9))
	await near(Vector3(0, 1.6, 9.6), 2.6)
	if not alive: return
	if game.maker.made.is_empty():
		game.director.aside("j1")
		game.ui.tell("Open the journal and draw a way across.", 6.0)
	spot(finn.global_position + Vector3.UP, 3.4, "Speak to Finn", func(): game.director.aside("f7"))
	await until(func(): return game.player.global_position.z < -7.0 and game.player.global_position.y > 0.6)
	if not alive: return
	if things_to_say.has("f5") and game.player.mode == Player.WALK: game.director.aside("f5")
	step = 1
	game.save.flags.c1 = 1
	game.save.write()

func the_light() -> void:
	game.ui.fade(0.0, 0.8)
	game.playing = true
	goal("Go up to the lighthouse", mara.eyes())
	var talk := spot(mara.global_position + Vector3.UP, 3.6, "Speak", func(): things_to_say.go = true)
	await until(func(): return things_to_say.has("go") or mara.global_position.distance_to(game.player.global_position) < 2.6)
	if not alive: return
	talk.on = false
	var d: Director = game.director
	d.open()
	d.on_face(mara, -1.0, 1.6, 28.0)
	await d.say("m1", mara)
	d.on_face(mara, 1.0, 1.4, 25.0)
	await d.say("m2", mara)
	d.move(TOWER + Vector3(-9, 4.0, 13), TOWER + Vector3(0, 5, 0), TOWER + Vector3(-6, 3.4, 12), TOWER + Vector3(0, 9.0, 0), 6.0, 44.0)
	await d.say("m3")
	var c: int = await game.ui.choose(["“You've seen this book before.”", "“Aren't you afraid of it?”"]) if not d.skipping else 0
	d.on_face(mara, -1.0, 1.35, 25.0)
	await d.say("m_book" if c == 0 else "m_fear", mara)
	d.on_face(mara, 1.0, 1.5, 27.0)
	await d.say("m4", mara)
	d.close(TOWER + Vector3.UP * 7.0)
	var gy := land_near(TOWER) - 0.3 + GALLERY
	goal("Find a way up to the lamp", TOWER + Vector3(0, gy + 1.8, 0))
	game.ui.tell("Face the tower and draw something that climbs. Or rises. Or bounces.", 6.0)
	var lamp_at := TOWER + Vector3(0, gy + 1.4, 0)
	var s := spot(lamp_at, 3.9, "Light the lamp", func(): things_to_say.lamp = true)
	await until(func(): return things_to_say.has("lamp"))
	if not alive: return
	s.on = false
	step = 2
	game.save.flags.c1 = 2
	game.save.write()

func light_lamp() -> void:
	lit = true
	beams.show()
	create_tween().tween_method(func(k: float):
		lens_mat.set_shader_parameter("lit", k)
		for b in beams.get_children(): ((b as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("power", k), 0.0, 1.0, 2.2)
	Kit.lamp(self, beams.position, Color(1.0, 0.8, 0.5), 5.0, 18.0).distance_fade_enabled = false

func the_keeper() -> void:
	var d: Director = game.director
	var p: Player = game.player
	d.open()
	p.put(Vector3(-2.0, land_near(Vector3(-2, 0, -20.5)) + 0.15, -20.5), 1.35)
	mara.global_position = Vector3(3.4, land_near(Vector3(3.4, 0, -22.5)), -22.5)
	_low_wall(Vector3(3.0, 0, -22.2), 2.4)
	var top := beams.position
	d.move(top + Vector3(-3.4, 0.4, 3.0), top, top + Vector3(-2.6, 0.2, 2.6), top, 4.0, 42.0)
	game.sound.fx("match")
	game.ui.fade(0.0, 0.6)
	await d.wait(0.6)
	light_lamp()
	await d.wait(2.6)
	d.move(Vector3(-8, 5.0, -8), Vector3(-20, 1.0, -20), Vector3(-6, 6.5, -9), Vector3(-26, 5.0, -20), 6.5, 52.0)
	game.sound.score("keeper", -7.0, 1.5)
	boss.wake()
	create_tween().tween_method(func(k: float): (sea_mesh.material_override as ShaderMaterial).set_shader_parameter("storm", k), 0.0, 0.5, 5.0)
	await d.wait(3.0)
	game.director.t = maxf(game.director.t, 0.0)
	await d.say("m5")
	d.move(Vector3(-13, 6.0, -15), DEEP + Vector3(2, 8.5, 0), Vector3(-14.5, 7.5, -18.5), DEEP + Vector3(1, 9.2, 0), 7.0, 46.0)
	await d.say("j2")
	await d.say("j3")
	d.close(DEEP + Vector3.UP * 6.0)
	goal("Survive the Tide Keeper, and finish it", null)
	await boss.face_it()
	if not alive: return
	await dawn_after()

func tick(_dt: float) -> void:
	if lit: beams.rotation.y += _dt * 0.55

func _process(dt: float) -> void:
	super(dt)
	if lit and not game.playing: beams.rotation.y += dt * 0.55

func dawn_after() -> void:
	var d: Director = game.director
	d.open()
	game.sound.score("crossing", -10.0, 3.0)
	create_tween().tween_method(func(k: float): (sea_mesh.material_override as ShaderMaterial).set_shader_parameter("storm", k), 0.5, 0.0, 5.0)
	boss.want_bend = 0.65
	d.move(Vector3(-14, 5.0, -16), DEEP + Vector3(3, 8.0, 0), Vector3(-15.5, 5.6, -18.5), DEEP + Vector3(2, 8.0, 0), 8.0, 42.0)
	await d.wait(0.8)
	await d.say("k1")
	boss.want_bend = 0.0
	d.on_face(mara, 1.0, 1.5, 27.0)
	await d.say("m6", mara)
	d.on_face(mara, -1.0, 1.35, 25.0)
	await d.say("m7", mara)
	d.close(Vector3(2, 2, -40))
	game.save.flags.erase("c1")
	var quay := Vector3(-3.0, 0, -38.5)
	quay.y = maxf(land_near(quay), 0.4)
	goal("Set out for Saltmarket", Vector3(-3, quay.y + 1.6, -38.5))
	spot(quay + Vector3.UP, 5.0, "Set out", func(): _leave())

func _leave() -> void:
	game.playing = false
	var r: Dictionary = await game.journal.ask({"mode": "map", "title": "The way there", "note": "I never drew the roads. I thought people would rather find their own.", "from": OldHand.MAP.crossing, "to": OldHand.MAP.market, "old": OldHand.map_lines(), "hint": "Draw your route, from the Crossing to Saltmarket.", "seal": "Go"})
	game.playing = true
	if not r.closed: game.next(2)
