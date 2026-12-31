extends World
## Three. Needles of rock in a gale. There is no one right way across. There never was.
const STACKS := [[0.0, 2.0, 12.0, 9.0], [-3.0, -32.0, 8.0, 9.6], [12.0, -60.0, 7.5, 24.0], [-24.0, -96.0, 8.5, 13.0], [6.0, -146.0, 17.0, 21.0]]
var nz: FastNoiseLite
var boss: BossHeron
var rain: GPUParticles3D
var flash_ := 0.0
var next_flash := 6.0
var blow_t := 0.0
var reached := 0
var sun0 := 1.0
var said_ways := false
var stormy := true

func height(x: float, z: float) -> float:
	var h := -12.0
	for i in STACKS.size():
		var s: Array = STACKS[i]
		var d := Vector2(x - s[0], z - s[1])
		var a := atan2(d.y, d.x)
		var r: float = s[2] * (1.0 + 0.16 * nz.get_noise_2d(cos(a) * 40.0 + i * 100.0, sin(a) * 40.0))
		var t := d.length() - r
		if t > 9.0: continue
		var top: float = s[3] + nz.get_noise_2d(x * 2.2, z * 2.2) * 0.8 - 0.05 * d.length()
		var side := lerpf(top, -12.0, smoothstep(-0.4, 5.0 + 1.5 * nz.get_noise_2d(a * 30.0, s[3]), t))
		h = maxf(h, side)
	return h

func build() -> void:
	nz = Kit.noise(21, 0.04, 4)
	g = Kit.ground(self, func(x, z): return height(x, z - 72.0), 220.0, 220, Kit.earth("coast_sand_01", "seaside_rock", "forest_ground_05", {"rocky": 0.86, "turf_from": 7.0, "rain": 1.0, "rock_tint": Color(0.52, 0.56, 0.60), "bright": 1.9, "turf_tint": Color(0.80, 0.98, 0.62)}))
	(g.node as Node3D).position.z = -72.0
	sky = Kit.air(self, {"sky": "storm", "seen": 0.75, "ambient": 1.25, "sun": Vector3(-0.35, 0.75, -0.55), "sun_color": Color(0.78, 0.86, 1.0), "sun_energy": 0.85, "fog": 0.0085, "fog_color": Color(0.36, 0.40, 0.45), "exposure": 1.45, "saturation": 0.82, "contrast": 1.10, "shadows": 50.0, "rub": Vector4(-0.8, 0.10, -0.6, 0.30), "aerial": 0.35})
	sun0 = (sky.sun as DirectionalLight3D).light_energy
	var sea := Kit.sea(self, g, {"swell": 0.42, "storm": 0.9, "chop": 1.5, "shallow": Color(0.10, 0.17, 0.18), "deep": Color(0.016, 0.034, 0.042), "rub": Vector4(-0.8, 0.10, -0.6, 0.30)})
	sea.set_meta("follow", true)
	(sea.material_override as ShaderMaterial).set_shader_parameter("bed_at", Vector2(0, -72))
	music = "gale"
	weather = {"storm": -9.0, "waves": -13.0, "rain": -17.0}
	ceiling = 44.0
	for i in STACKS.size():
		var s: Array = STACKS[i]
		var n := 5 if i != 4 else 8
		for k in n:
			var a := TAU * k / n + i * 0.7
			var r: float = s[2] + 1.1
			var id: String = ["mountainside", "namaqualand_cliff_01", "rock_face_01"][(k + i) % 3]
			var size: float = {"mountainside": 0.95, "namaqualand_cliff_01": 1.45, "rock_face_01": 2.2}[id]
			var y := {"mountainside": s[3] - 9.6, "namaqualand_cliff_01": s[3] - 6.6, "rock_face_01": s[3] - 7.2}[id] as float
			Kit.put(self, id, Vector3(s[0] + cos(a) * r, y, s[1] + sin(a) * r), 90.0 - rad_to_deg(a) , size, 1)
			if s[3] > 12.0: Kit.put(self, "namaqualand_cliff_02", Vector3(s[0] + cos(a + 0.5) * (r + 1.5), y - 7.5, s[1] + sin(a + 0.5) * (r + 1.5)), 90.0 - rad_to_deg(a + 0.5), 0.95, 0)
		for k in 3: Kit.put(self, "boulder_01", Vector3(s[0] + cos(k * 2.4 + i) * (s[2] + 5.0), -1.2, s[1] + sin(k * 2.4 + i) * (s[2] + 5.0)), k * 70.0, 3.2, 1)
	rocks("boulder_01", 46, 9, func(x, z, h): return h > 6.0, 0.35, 1.25, 0.2)
	ground_z = -72.0
	grass(4200, 13, func(x, z, h): return h > 7.0 and _on_top(x, z), 0.95, 36.0, Color(0.10, 0.15, 0.08), Color(0.46, 0.54, 0.34), 2.6)
	Kit.put(self, "island_tree_02", Vector3(-5.5, land_near(Vector3(-5.5, 0, 4)) - 0.1, 4), 210.0, 1.1, 0, Vector3(0, 0, -0.35))
	Kit.put(self, "dead_tree_trunk_02", Vector3(4.5, land_near(Vector3(4.5, 0, 6)) + 0.1, 6), 70.0, 1.0, 1)
	# What is left of the ones who tried it by sea.
	Kit.put(self, "dutch_ship_medium", Vector3(20, -5.5, -28), 200.0, 1.0, 1, Vector3(0.35, 0, 0.55))
	Kit.put(self, "dutch_ship_large_01", Vector3(-60, -9, -70), 80.0, 1.0, 0, Vector3(-0.2, 0, -0.75))
	var skiff := Kit.add(self, game.maker._hull(), Vector3(3.2, land_near(Vector3(3.2, 0, 9)) + 0.1, 9), Kit.surface("weathered_planks", 0.8, Color(0.55, 0.62, 0.62)), true)
	skiff.rotation = Vector3(0.1, 1.2, 0.35)
	lantern(Vector3(1.2, land_near(Vector3(1.2, 0, -5.5)), -5.5), true, 0.5)
	for i in range(1, 4): lantern(Vector3(STACKS[i][0], land_near(Vector3(STACKS[i][0], 0, STACKS[i][1] + 3.0)), STACKS[i][1] + 3.0), true, 0.5)
	winds = [
		{"at": Vector3(5, 0, -46), "r": 6.5, "top": 36.0, "lift": 9.5},
		{"at": Vector3(-7, 0, -77), "r": 7.0, "top": 30.0, "lift": 8.0},
		{"at": Vector3(-12, 0, -115), "r": 8.5, "top": 36.0, "lift": 9.5},
		{"at": Vector3(-1, 0, -124), "r": 7.0, "top": 38.0, "lift": 9.5}]
	for w: Dictionary in winds: _column(w)
	_rain()
	boss = BossHeron.new(game, self)
	boss.scale = Vector3.ONE * 1.4
	add_child(boss)
	var top: Array = STACKS[4]
	boss.global_position = Vector3(top[0] + 1.0, land_near(Vector3(top[0] + 1.0, 0, top[1] - 7.0)) - 0.1, top[1] - 7.0)

func _on_top(x: float, z: float) -> bool:
	for s: Array in STACKS:
		if Vector2(x - s[0], z - s[1]).length() < s[2] - 0.8: return true
	return false

func land_near(p: Vector3) -> float: return Kit.height_at(g, p.x, p.z + 72.0)

func rocks(id: String, count: int, seed_: int, ok: Callable, lo: float, hi: float, sink := 0.25, _solid := false) -> void:
	var p := Kit.part(id)
	if p.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var list := []
	for i in count:
		var s: Array = STACKS[rng.randi() % STACKS.size()]
		var a := rng.randf() * TAU
		var r: float = sqrt(rng.randf()) * s[2]
		var at := Vector3(s[0] + cos(a) * r, 0, s[1] + sin(a) * r)
		at.y = land_near(at)
		if not ok.call(at.x, at.z, at.y): continue
		var k := lerpf(lo, hi, pow(rng.randf(), 2.0))
		list.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k), at + Vector3.DOWN * sink * k) * p[1])
	Kit.scatter(self, p[0], list, true, 100.0)

func _column(w: Dictionary) -> void:
	# Rising air, seen by what it carries: spray, leaves, a few torn pages.
	var n := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = w.r * 0.8
	m.emission_ring_inner_radius = 0.5
	m.emission_ring_height = 2.0
	m.direction = Vector3.UP
	m.spread = 6.0
	m.initial_velocity_min = 9.0
	m.initial_velocity_max = 14.0
	m.gravity = Vector3.ZERO
	m.orbit_velocity_min = 0.10
	m.orbit_velocity_max = 0.22
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -200.0
	m.angular_velocity_max = 200.0
	m.scale_min = 0.3
	m.scale_max = 1.2
	n.process_material = m
	n.amount = 90
	n.lifetime = 3.2
	n.preprocess = 3.0
	var q := QuadMesh.new()
	q.size = Vector2(0.10, 0.34)
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.86, 0.90, 0.95, 0.55)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = s
	n.draw_pass_1 = q
	n.position = w.at
	n.visibility_aabb = AABB(Vector3(-10, 0, -10), Vector3(20, 46, 20))
	add_child(n)

func _rain() -> void:
	rain = GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(11, 0.5, 11)
	m.direction = Vector3(0.38, -1.0, 0.12)
	m.spread = 2.0
	m.initial_velocity_min = 17.0
	m.initial_velocity_max = 21.0
	m.gravity = Vector3.ZERO
	rain.process_material = m
	rain.amount = [250, 600, 1000][game.save.quality]
	rain.lifetime = 0.75
	var q := QuadMesh.new()
	q.size = Vector2(0.012, 0.62)
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.75, 0.82, 0.9, 0.22)
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = s
	rain.draw_pass_1 = q
	rain.visibility_aabb = AABB(Vector3(-16, -16, -16), Vector3(32, 26, 32))
	add_child(rain)

func surface_at(p: Vector3) -> String: return "stone" if land_near(p) > p.y - 0.5 else "wood"
func is_firm(p: Vector3) -> bool: return p.y > 5.0 and land_near(p) > p.y - 1.2

func start_at() -> Array:
	reached = game.save.flags.get("c3", 0)
	var s: Array = STACKS[reached]
	return [Vector3(s[0], land_near(Vector3(s[0], 0, s[1] + 4.0)) + 0.2, s[1] + 4.0), 0.0]

func door_exit(p: Vector3, _f: Vector3) -> Variant:
	var best := 0
	for i in STACKS.size():
		if Vector2(p.x - STACKS[i][0], p.z - STACKS[i][1]).length() < STACKS[i][2] + 3.0: best = i
	if best >= 4: return null
	var s: Array = STACKS[best + 1]
	return Vector3(s[0], land_near(Vector3(s[0], 0, s[1] + 3.0)) + 0.2, s[1] + 3.0)

func page() -> Dictionary:
	if boss.stage == "storm": return {"mode": "free", "title": "The Heron", "note": "It draws breath before it strikes.", "seal": "Make it"}
	return {"mode": "free", "title": "The Long Gale", "note": "Anything that has ever left the ground. A seed. A lid. A hat.", "seal": "Make it"}

func on_made(_word: String, out: Dictionary) -> void:
	if out.kind in ["wings", "balloon", "float", "door", "spring"] and not said_ways:
		said_ways = true
		game.director.aside("j7", 1.8)

func on_washed() -> void:
	if not things_to_say.has("wash"):
		things_to_say.wash = true
		game.ui.tell("Rising air lifts wings, balloons and umbrellas alike. Look for the spray going up.", 6.0)

func tick(dt: float) -> void:
	if boss.stage == "sleep" or boss.stage == "calm":
		# Weather, not malice: it leans on you, then lets go.
		blow_t += dt
		var k := maxf(0.0, sin(blow_t * 0.42)) * (1.0 if stormy else 0.2)
		var firm: bool = game.player.grounded
		gust = Vector3(1.0, 0, 0.35).normalized() * k * (0.8 if firm else 3.6)
	for i in range(reached + 1, STACKS.size()):
		var s: Array = STACKS[i]
		var p: Vector3 = game.player.global_position
		if game.player.grounded and Vector2(p.x - s[0], p.z - s[1]).length() < s[2] and p.y > s[3] - 3.0:
			reached = i
			game.save.flags.c3 = i
			game.save.write()
			_point()

func _process(dt: float) -> void:
	super(dt)
	var c: Camera3D = game.view()
	rain.global_position = c.global_position + Vector3(-3.0, 8.0, -1.0)
	next_flash -= dt
	if next_flash < 0.0 and stormy:
		next_flash = randf_range(7.0, 19.0)
		flash_ = 1.0
		get_tree().create_timer(randf_range(0.5, 2.2)).timeout.connect(func(): game.sound.fx("thunder", randf_range(-12.0, -4.0)))
	flash_ = move_toward(flash_, 0.0, dt * 2.6)
	var f := flash_ * (0.5 + 0.5 * sin(clock * 60.0))
	(sky.sun as DirectionalLight3D).light_energy = sun0 + f * 3.2
	(sky.sky as ShaderMaterial).set_shader_parameter("gain", 0.75 + f * 1.3)

func _point() -> void:
	if reached < 4:
		var s: Array = STACKS[reached + 1]
		goal("Cross the Long Gale", Vector3(s[0], s[3] + 2.0, s[1]))

func story() -> void:
	var d: Director = game.director
	if reached == 0:
		d.open()
		game.ui.fade(0.0, 1.6)
		d.move(Vector3(34, 20, 26), Vector3(0, 10, -30), Vector3(22, 17, 20), Vector3(2, 14, -60), 9.0, 56.0)
		game.card(3)
		await d.say("j5")
		await d.wait(2.0)
		d.move(Vector3(8, 13, 11), Vector3(-3, 10, -32), Vector3(5, 12, 9), Vector3(4, 18, -56), 6.0, 52.0)
		await d.say("j6")
		d.close(Vector3(-3, 11, -32))
	else:
		game.ui.fade(0.0, 1.2)
		game.playing = true
	_point()
	await until(func(): return reached >= 4)
	if not alive: return
	await _heron()

func _heron() -> void:
	var d: Director = game.director
	var p: Player = game.player
	var top: Array = STACKS[4]
	d.open()
	game.sound.score("heron", -7.0, 1.5)
	p.put(Vector3(top[0], land_near(Vector3(top[0], 0, top[1] + 8.0)) + 0.15, top[1] + 8.0), 0.0)
	var b := boss.global_position
	d.move(b + Vector3(-9, 2.0, 12), b + Vector3(0, 9.0, 1), b + Vector3(-7, 2.6, 12.5), b + Vector3(0, 12.0, 1), 9.0, 50.0)
	await d.say("j8")
	game.sound.at("cry_heron", b + Vector3.UP * 8.0, 4.0, 140.0)
	boss.want_spread = 1.0
	d.move(b + Vector3(6.5, 6.0, 12.5), b + Vector3(0, 11.5, 2), b + Vector3(5.0, 6.4, 11.0), b + Vector3(-1, 12.0, 2), 7.0, 42.0)
	await d.say("r1")
	boss.want_spread = 0.35
	d.close(b + Vector3.UP * 6.0)
	goal("Weather the Heron, and give it its wing", null)
	await boss.face_it()
	if not alive: return
	game.save.flags.erase("c3")
	d.open()
	stormy = false
	game.sound.score("crossing", -10.0, 3.0)
	create_tween().tween_property(sky.env, "fog_density", 0.004, 6.0)
	boss.want_spread = 1.0
	boss.want_crouch = 0.3
	d.move(b + Vector3(-7, 5.0, 11), b + Vector3(-1, 7.5, 1), b + Vector3(-8, 6.5, 9), b + Vector3(-1.5, 8.0, 1), 8.0, 50.0)
	await d.say("r2")
	boss.want_crouch = 1.0
	d.move(b + Vector3(4.0, 4.6, 7.0), b + Vector3(0, 6.5, 2.5), b + Vector3(3.4, 4.8, 6.4), b + Vector3(0, 6.6, 2.5), 7.0, 38.0)
	await d.say("r3")
	d.close(b + Vector3.UP * 5.0)
	goal("Climb onto the Heron's back", b + Vector3.UP * 3.0)
	things_to_say.erase("ride")
	spot(b + Vector3(0, 1.5, 2.0), 6.0, "Climb on", func(): things_to_say.ride = true)
	await until(func(): return things_to_say.has("ride"))
	if not alive: return
	await _fly()

func _fly() -> void:
	var d: Director = game.director
	game.playing = false
	var r: Dictionary = await game.journal.ask({"mode": "map", "title": "Where the books are", "note": "I had them carry the library down to the water. I said it was for the light.", "from": OldHand.MAP.gale, "to": OldHand.MAP.library, "old": OldHand.map_lines(), "hint": "Draw your flight, from the Long Gale to the Drowned Library.", "seal": "Fly", "must": true})
	d.open()
	boss.stage = "calm"
	boss.set_process(false)
	var t := 0.0
	var a := boss.global_position
	game.sound.fx("flap", 0.0)
	game.sound.at("cry_heron", a + Vector3.UP * 8.0, 2.0, 140.0)
	while t < 9.0 and not d.skipping and not game.quick and alive:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		boss.clock += dt
		boss.blow = 0.75
		boss.want_spread = 1.0
		boss.want_crouch = 0.0
		var k := t / 9.0
		boss.global_position = a + Vector3(sin(k * 2.0) * 14.0, 18.0 * k * (2.0 - k) + 1.0, -70.0 * k * k - 6.0 * k)
		boss.rotation = Vector3(-0.12, PI + sin(k * 2.0) * -0.3, -0.2 * sin(k * 3.0))
		var keep: float = boss.rotation.y
		boss.animate(dt)
		boss.rotation.y = keep
		for i in 7: (boss.neck[i] as Node3D).rotation.x = lerpf((boss.neck[i] as Node3D).rotation.x, 0.0, 0.7)
		var b := boss.global_position
		if t < 5.0: d.move(b + Vector3(11, 6.0, 9), b + Vector3(0, 6, 0), b + Vector3(11, 6.0, 9), b + Vector3(0, 6, 0), 0.01, 58.0)
		else: d.move(b + Vector3(0.9, 9.4, 3.4), b + Vector3(0, 6.6, -14), b + Vector3(0.9, 9.4, 3.4), b + Vector3(0, 6.6, -14), 0.01, 70.0)
	d.close()
	if alive: game.next(4)
