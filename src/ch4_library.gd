extends World
## Four. A library under the moon and half under the water, where the floor is only there when somebody is looking at it.
var floor_y := 0.6
var caul: Actor
var boss: BossArchivist
var slabs := []              # {node, mat, body, k}
var rubbed := []
var door: Node3D
var door_open := false
const HALL := 30.0           # the dark stretch, from z 12 to z -18
const ROUND := Vector3(0, 0, -40)

func height(x: float, z: float) -> float:
	var h := -3.4
	if z > 11.0 and z < 27.0 and absf(x) < 11.0: h = floor_y - 0.12
	if z < -19.0 and z > -25.5 and absf(x) < 9.0: h = floor_y - 0.12
	if Vector2(x - ROUND.x, z - ROUND.z).length() < 15.6: h = floor_y - 0.12
	return h

func build() -> void:
	g = Kit.ground(self, height, 110.0, 110, Kit.earth("slate_floor_02", "medieval_blocks_02", "slate_floor_02", {"rocky": 0.7, "turf_from": 40.0, "wet_reach": 0.9, "rain": 0.55, "sand_tint": Color(0.72, 0.74, 0.80)}))
	sky = Kit.air(self, {"sky": "night", "seen": 0.55, "ambient": 0.95, "sun": Vector3(0.55, 0.52, -0.62), "sun_color": Color(0.62, 0.76, 1.0), "sun_energy": 1.15, "fog": 0.009, "fog_color": Color(0.05, 0.075, 0.11), "exposure": 1.55, "saturation": 0.92, "contrast": 1.08, "shadows": 48.0, "aerial": 0.1, "rub": Vector4(-0.3, 0.35, -0.9, 0.30)})
	Kit.sea(self, g, {"swell": 0.02, "chop": 0.35, "shallow": Color(0.03, 0.07, 0.075), "deep": Color(0.006, 0.016, 0.022), "foam_col": Color(0.25, 0.32, 0.36)})
	music = "library"
	weather = {"night": -16.0, "drips": -20.0}
	ceiling = 13.0
	_shell()
	_hall()
	_porch()
	_rotunda()
	boss = BossArchivist.new(game, self)
	add_child(boss)
	boss.global_position = ROUND + Vector3(0, floor_y, -4.5)

func _arch(at: Vector3, yaw: float, wide := 4.2, tall := 7.0) -> void:
	var stone := Kit.surface("medieval_blocks_02", 0.45, Color(0.80, 0.82, 0.86))
	var n := Node3D.new()
	add_child(n)
	n.position = at
	n.rotation.y = deg_to_rad(yaw)
	for k: float in [-1.0, 1.0]:
		Kit.box(n, Vector3(k * wide * 0.5, tall * 0.5 - 1.7, 0), Vector3(0.85, tall + 3.4, 0.85), stone, true)
		Kit.box(n, Vector3(k * wide * 0.5, tall * 0.62, 0), Vector3(1.1, 0.3, 1.1), stone)
	var parts := 9
	for i in parts:
		var a := PI * (i + 0.5) / parts
		var b := Kit.box(n, Vector3(cos(a) * wide * 0.5, tall * 0.62 + sin(a) * wide * 0.62, 0), Vector3(0.8, wide * 0.24, 0.8), stone)
		b.rotation.z = a

func _shell() -> void:
	var f := "modular_fort_01"
	for k: float in [-1.0, 1.0]:
		for i in 5:
			var at := Vector3(k * 13.0, -1.6, 20.0 - i * 14.6)
			Kit.piece(self, f, ["wall_thin_straight_02", "wall_thin_straight_01", "wall_thin_straight_02", "wall_thin_straight_01", "wall_thin_straight_02"][i], at, 0.0 if k > 0 else 180.0, 1.0, 1)
		for i in 5: _arch(Vector3(k * 8.4, 0, 8.0 - i * 6.2), 90.0, 4.4, 6.6)
	Kit.piece(self, f, "wall_thin_straight_01", Vector3(0, -1.6, 28.5), 90.0, 1.0, 1)
	Kit.piece(self, f, "wall_thin_corner_01", Vector3(-11, -1.6, 27.0), 90.0, 1.0, 1)
	Kit.piece(self, f, "wall_thin_corner_01", Vector3(11, -1.6, 27.0), 0.0, 1.0, 1)
	Kit.piece(self, f, "tower_round", Vector3(-24, -3.0, -52), 0.0, 1.1, 0)
	Kit.put(self, "island_tree_01", Vector3(-9.5, floor_y - 0.2, 22.0), 60.0, 1.15)

func shelf(at: Vector3, yaw: float, full := 0.8) -> void:
	var n := Kit.put(self, "wooden_bookshelf_worn", at, yaw, 1.25, 2)
	if game.quick: return
	for r in 5:
		if randf() > full: continue
		var b := Kit.scan("book_encyclopedia_set_01")
		n.add_child(b)
		b.position = Vector3(randf_range(-0.28, 0.28), 0.155 + r * 0.365, 0.03)
		b.scale = Vector3(1.0, randf_range(0.9, 1.15), 1.0) * 1.02
		for m in Kit.meshes(b): m.visibility_range_end = 15.0

func _porch() -> void:
	caul = person("caul", Vector3(2.9, floor_y, 14.0), 1.52)
	caul.dress("key", Color(0.70, 0.84, 1.0))      # by moonlight
	caul.dress("gain", 0.9)
	# His lectern hides nothing he'd be ashamed of.
	var wood := Kit.surface("old_planks_02", 0.9, Color(0.62, 0.5, 0.42))
	var c := Vector3(2.9, floor_y, 14.6)
	Kit.box(self, c + Vector3(0, 0.5, 0), Vector3(0.95, 1.0, 0.42), wood, true)
	var top := Kit.box(self, c + Vector3(0, 1.06, 0.03), Vector3(1.1, 0.06, 0.62), wood)
	top.rotation.x = 0.25
	Kit.put(self, "brass_candleholders", c + Vector3(-0.75, 0.0, 0.1), 20.0, 1.0)
	lantern(c + Vector3(1.1, 0, 0.4), true, 0.55)
	lantern(Vector3(-3.4, floor_y, 21.0), true, 0.5)
	for i in 4: shelf(Vector3(-9.6, floor_y, 14.0 + i * 1.9), 90.0, 0.55)
	for i in 3: shelf(Vector3(9.9, floor_y, 15.0 + i * 1.9), -90.0, 0.7)
	for i in 14:
		var p := Vector3(randf_range(-7, 7), floor_y, randf_range(12, 25))
		Kit.put(self, "book_encyclopedia_set_01", p, randf() * 360.0, 1.0, 0, Vector3(PI / 2 if i % 2 else 0.0, 0, 0))

func _hall() -> void:
	# Drowned shelves either side, and between them a floor that will not commit itself.
	for k: float in [-1.0, 1.0]:
		for i in 9: shelf(Vector3(k * 10.6, -1.2 + 0.3 * sin(i * 2.0), 8.0 - i * 3.0), 90.0 if k < 0 else -90.0, 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var x := 0.0
	var z := 10.4
	while z > -18.6:
		x = clampf(x + rng.randf_range(-1.9, 1.9), -4.6, 4.6)
		_slab(Vector3(x, floor_y - 0.12, z), Vector3(rng.randf_range(2.3, 3.0), 0.24, rng.randf_range(1.9, 2.3)), rng.randf_range(-0.12, 0.12))
		if rng.randf() < 0.3: _slab(Vector3(x + signf(rng.randf() - 0.5) * 2.7, floor_y - 0.16, z + 0.3), Vector3(1.8, 0.24, 1.7), rng.randf_range(-0.2, 0.2))
		z -= 2.12

func _slab(at: Vector3, size: Vector3, yaw: float) -> void:
	var m := Kit.shader("slab", {"skin": Kit.tex("slate_floor_02"), "bumps": Kit.tex("slate_floor_02", "nor"), "k": 0.0})
	var b := Kit.box(self, at, size, m)
	b.rotation.y = yaw
	var body := Kit.solidify(b, true)
	var c := body.get_child(0) as CollisionShape3D
	c.disabled = true
	slabs.append({"at": at, "mat": m, "col": c, "k": 0.0})

func _rotunda() -> void:
	door = Node3D.new()
	add_child(door)
	door.position = Vector3(0, floor_y, -24.6)
	var d := Kit.put(door, "large_castle_door", Vector3.ZERO, 0.0, 1.15, 2)
	d.name = "Leaf"
	var stone := Kit.surface("medieval_blocks_02", 0.45, Color(0.80, 0.82, 0.86))
	for k: float in [-1.0, 1.0]: Kit.box(self, Vector3(k * 5.4, 2.2, -24.8), Vector3(8.4, 8.0, 0.9), stone, true)
	Kit.box(self, Vector3(0, 5.35, -24.8), Vector3(2.6, 2.0, 0.9), stone, true)
	for i in 12:
		var a := TAU * i / 12.0
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.3: continue
		var p := ROUND + Vector3(cos(a) * 14.6, floor_y, sin(a) * 14.6)
		shelf(p, 90.0 - rad_to_deg(a) + 180.0, 0.85)
		if i % 2 == 0: _arch(ROUND + Vector3(cos(a + 0.26) * 15.6, floor_y, sin(a + 0.26) * 15.6), 90.0 - rad_to_deg(a + 0.26), 4.0, 7.5)
	for i in 5:
		var a := TAU * i / 5.0 + 0.5
		lantern(ROUND + Vector3(cos(a) * 11.6, floor_y, sin(a) * 11.6), true, 0.55)
	Kit.put(self, "gothic_statue", ROUND + Vector3(-9.0, floor_y, 6.5), 130.0, 1.5, 2)
	Kit.put(self, "horse_statue_01", ROUND + Vector3(9.0, floor_y, 6.5), -130.0, 9.0, 2)

# ---------------------------------------------------------------- the floor and the light
func lights() -> Array:
	var o := []
	for n in game.maker.made:
		if n.has_meta("light") and not n.has_meta("gone"): o.append(n.global_position)
	if game.save.sea_ink:
		for n in game.maker.made: o.append(n.global_position)
	return o

func tick(dt: float) -> void: _floor(dt)

func _floor(dt: float) -> void:
	var l := lights()
	for s: Dictionary in slabs:
		var near := INF
		for p: Vector3 in l: near = minf(near, p.distance_to(s.at))
		var want := 1.0 if near < (9.5 if game.save.sea_ink else 8.0) else 0.0
		if s.k == want: continue
		s.k = move_toward(s.k, want, dt * 1.6)
		s.mat.set_shader_parameter("k", s.k)
		s.col.disabled = s.k < 0.35

func snuff() -> void:
	game.sound.fx("snuff", -2.0)
	for n in game.maker.made.duplicate():
		if n.has_meta("light"): game.maker.retire(n)

func rub(at: Vector3, r: float) -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.2
	m.mesh = q
	var s := Kit.shader("mark", {"ink": Color(0.94, 0.93, 0.89), "k": 1.0})
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at + Vector3.UP * 0.05
	var t := create_tween()
	t.tween_interval(4.0)
	t.tween_method(func(k: float): s.set_shader_parameter("k", k), 1.0, 0.0, 2.0)
	t.tween_callback(m.queue_free)

func surface_at(p: Vector3) -> String: return "wet" if p.z > -18.0 and p.z < 11.0 else "stone"
func is_firm(p: Vector3) -> bool: return p.y > floor_y - 0.3 and land_near(p) > floor_y - 0.4
func door_exit(p: Vector3, _f: Vector3) -> Variant:
	return Vector3(0, floor_y + 0.2, -22.0) if p.z > -18.0 else Vector3(0, floor_y + 0.2, -28.5)

func start_at() -> Array:
	var c: int = game.save.flags.get("c4", 0)
	return [Vector3(0, floor_y + 0.1, 24.5), 0.0] if c == 0 else [Vector3(0, floor_y + 0.1, -21.0), 0.0]

func page() -> Dictionary:
	if boss.stage == "storm": return {"mode": "free", "title": "The Archivist", "note": "Forgive me, it's very well organised.", "seal": "Make it"}
	if game.player.global_position.z < -17.0: return {"mode": "free", "title": "A locked door", "note": "I locked it. The key is in your hand. It has a nib.", "seal": "Make it"}
	return {"mode": "free", "title": "The Drowned Library", "note": "A floor's a shy thing. It wants to be seen.", "seal": "Make it"}

func on_made(word: String, out: Dictionary) -> void:
	if out.kind == "light" and not things_to_say.has("lit"):
		things_to_say.lit = true
		game.ui.tell("The floor holds as far as the light does. Go on, and make another.", 5.0)
	if word == "key" and game.player.global_position.distance_to(door.global_position) < 8.0: _open()

func _open() -> void:
	if door_open: return
	door_open = true
	game.sound.at("door", door.global_position, 4.0, 60.0)
	for b in door.find_children("*", "CollisionShape3D", true, false): b.set_deferred("disabled", true)
	create_tween().tween_property(door, "rotation:y", 1.9, 2.4).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(door, "position:x", -1.3, 2.4).set_trans(Tween.TRANS_SINE)

func story() -> void:
	var d: Director = game.director
	if game.save.flags.get("c4", 0) == 0:
		d.open()
		game.ui.fade(0.0, 2.5)
		d.move(Vector3(0, 9.5, 27), Vector3(0, 3, 0), Vector3(0, 4.2, 23), Vector3(0, 2.0, -10), 9.0, 58.0)
		game.card(4)
		await d.wait(6.5)
		d.close(caul.eyes())
		goal("Speak to the monk", caul.eyes())
		await near(caul.global_position, 3.6)
		if not alive: return
		d.open()
		d.on_face(caul, -1.0, 1.55, 28.0)
		await d.say("c1", caul)
		d.on_face(caul, 1.0, 1.4, 26.0)
		await d.say("c2", caul)
		var c: int = await game.ui.choose(["“Doesn't the dark bother you?”", "“Why did he stop?”"]) if not d.skipping else 0
		d.on_face(caul, -1.0, 1.35, 25.0)
		await d.say("c_dark" if c == 0 else "c_why", caul)
		d.on_face(caul, 1.0, 1.5, 27.0)
		await d.say("c3", caul)
		d.close(Vector3(0, 1.2, 0))
		game.director.aside("j10", 0.6)
		goal("Cross the hall", Vector3(0, 2.0, -21))
		await until(func(): return game.player.global_position.z < -19.0 and game.player.global_position.y > floor_y - 0.4 and game.player.grounded)
		if not alive: return
		game.save.flags.c4 = 1
		game.save.write()
	else:
		game.ui.fade(0.0, 1.0)
		game.playing = true
	if game.player.global_position.z > -25.0 and not door_open:
		goal("Get past the locked door", Vector3(0, 2.4, -24.6))
	await until(func(): return game.player.global_position.z < -27.5)
	if not alive: return
	await _archivist()

func _archivist() -> void:
	var d: Director = game.director
	d.open()
	game.sound.score("archivist", -7.0, 1.5)
	game.player.put(ROUND + Vector3(0, floor_y + 0.1, 8.5), 0.0)
	var b := boss.global_position
	d.move(b + Vector3(-7, 1.4, 10.5), b + Vector3(0, 3.5, 0), b + Vector3(-4.5, 2.6, 9.0), b + Vector3(0, 6.8, 0), 9.0, 52.0)
	await d.say("j11")
	d.move(b + Vector3(1.4, 7.0, 5.2), b + Vector3(0, 7.5, 0), b + Vector3(1.0, 7.1, 4.2), b + Vector3(0, 7.45, 0), 5.0, 36.0)
	await d.wait(3.0)
	d.close(b + Vector3.UP * 5.0)
	goal("Give the Archivist its mouth", null)
	await boss.face_it()
	if not alive: return
	game.save.flags.erase("c4")
	d.open()
	game.sound.score("library", -10.0, 3.0)
	boss.want_bow = 0.35
	d.move(b + Vector3(1.6, 6.6, 5.6), b + Vector3(0, 7.0, 0.4), b + Vector3(1.1, 6.7, 4.6), b + Vector3(0, 7.0, 0.4), 8.0, 36.0)
	await d.say("a1")
	await d.say("a2")
	d.on_face(caul, -1.0, 1.35, 25.0)
	await d.say("c4", caul)
	d.close(b + Vector3.UP * 3.0)
	goal("Turn to the last page", b + Vector3(0, 2.4, 3.0))
	spot(b + Vector3(0, 1.5, 3.4), 5.0, "Turn the page", func(): game.next(5))
