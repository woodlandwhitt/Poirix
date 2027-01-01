extends World
## Five. The last page. White to the edges, and the man who drew everything sitting in the middle of it.
var floor_y := 0.0
var poirix: Actor
var bust := Node3D.new()
var stone: Array[ShaderMaterial] = []
var rise := 0.0
var want_rise := 0.0
var keeper: BossKeeper
var heron: BossHeron
var archivist: BossArchivist
var paper: ShaderMaterial
var ink_r := 60.0            # how much floor is left
var want_r := 60.0
var storm := false
var calls := []
var wind_ := 0.0
var hands := []
const DESK := Vector3(0, 0, -6)

func build() -> void:
	g = {}
	sky = Kit.air(self, {"sky": "white", "seen": 1.0, "ambient": 1.15, "sun": Vector3(0.5, 0.8, 0.45), "sun_color": Color(1.0, 0.97, 0.92), "sun_energy": 0.9, "fog": 0.010, "fog_color": Color(0.93, 0.91, 0.87), "fog_sky": 0.7, "exposure": 0.92, "saturation": 0.86, "shadows": 40.0, "aerial": 0.0})
	(sky.sky as ShaderMaterial).set_shader_parameter("white", 0.75)
	music = "page"
	weather = {"white": -20.0}
	ceiling = 18.0
	sea_level = -6.0
	paper = Kit.shader("lastpage", {"page": load("res://art/tex/vellum.jpg"), "r": 60.0})
	var q := PlaneMesh.new()
	q.size = Vector2(400, 400)
	Kit.add(self, q, Vector3.ZERO, paper).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	b.add_child(c)
	add_child(b)
	_leftovers()
	_desk()
	poirix = person("poirix", DESK + Vector3(0, 0, -0.55), 1.22)
	_bust()

func land_near(_p: Vector3) -> float: return 0.0
func surface_at(_p: Vector3) -> String: return "paper"
func is_firm(_p: Vector3) -> bool: return true
func door_exit(_p: Vector3, _f: Vector3) -> Variant: return null
func start_at() -> Array: return [Vector3(0, 0.1, 26.0), 0.0]
func recover() -> Vector3: return Vector3(0, 0.1, 3.0)

func _leftovers() -> void:
	# Pieces of the coast he hasn't got round to yet, coming to bits at the edges.
	var white := Color(0.95, 0.93, 0.89)
	for q: Array in [["namaqualand_cliff_02", -16, 6, 20.0, 0.9], ["dutch_ship_medium", 24, -14, 70.0, 0.9], ["namaqualand_cliff_01", 15, 12, 200.0, 1.0], ["coast_land_rocks_02", -9, -14, 40.0, 1.0], ["island_tree_01", 9, -13, 0.0, 1.2], ["wooden_bookshelf_worn", -6.5, 1.5, 60.0, 1.2], ["large_castle_door", 7.5, 3.5, -40.0, 1.1], ["wine_barrel_01", 5.2, 9.5, 0.0, 1.0], ["gothic_statue", -7.5, 12.5, 150.0, 1.3], ["Lantern_01", 2.4, 15.0, 0.0, 1.3], ["wooden_stool_01", -3.6, 17.0, 10.0, 1.0]]:
		var n := Kit.put(self, q[0], Vector3(q[1], 0 if q[0] != "dutch_ship_medium" else -2.0, q[2]), q[3], q[4], 2 if q[0] != "dutch_ship_medium" else 0, Vector3(0, 0, 0.3 if q[0] == "dutch_ship_medium" else 0.0))
		var over := Kit.shader("rubbing", {"paper": white, "k": randf_range(0.42, 0.58)})
		for m in Kit.meshes(n): m.material_overlay = over
	for i in 46:
		var a := randf() * TAU
		var r := randf_range(5.0, 34.0)
		var l := PageView3D.make(OldHand.pear(i), randf_range(0.5, 0.9), game.maker)
		add_child(l)
		l.position = Vector3(cos(a) * r, 0.02, sin(a) * r - 2.0)
		l.rotation = Vector3(-PI / 2, randf() * TAU, 0)

func _desk() -> void:
	var t := Kit.put(self, "wooden_table_02", DESK + Vector3(0, 0, 0.12), 0.0, 1.0, 2)
	t.scale = Vector3(1.75, 1.0, 1.25)
	Kit.put(self, "brass_candleholders", DESK + Vector3(0.72, 0.8, 0.0), 15.0, 0.5)
	Kit.lamp(self, DESK + Vector3(0.72, 1.45, 0.3), Color(1.0, 0.72, 0.42), 1.5, 4.0)
	Kit.box(self, DESK + Vector3(0, 0.42, 0.52), Vector3(1.9, 0.78, 0.03), Kit.surface("old_planks_02", 0.8, Color(0.6, 0.48, 0.4)))
	for i in 9:
		var l := PageView3D.make(OldHand.pear(i + 3), 0.3, game.maker)
		add_child(l)
		l.position = DESK + Vector3(randf_range(-0.75, 0.55), 0.805 + i * 0.002, randf_range(-0.12, 0.35))
		l.rotation = Vector3(-PI / 2, randf_range(-0.8, 0.8), 0)
	Kit.pole(self, DESK + Vector3(-0.72, 0.85, 0.12), 0.035, 0.045, 0.09, Kit.plain(Color(0.03, 0.03, 0.05), 0.08))

func _bust() -> void:
	# What he became when he stopped: something very large, with no face.
	add_child(bust)
	bust.position = Vector3(0, -40, -34)
	var n := Kit.scan("marble_bust_01")
	bust.add_child(n)
	n.scale = Vector3.ONE * 58.0
	for m in Kit.meshes(n):
		var src := m.mesh.surface_get_material(0) as BaseMaterial3D
		var b := m.get_aabb()
		var s := Kit.shader("marble", {"skin": src.albedo_texture, "bumps": src.normal_texture, "low": b.position, "size": b.size, "rubbed": 0.0, "whole": 1.0, "lost": 0.45, "tint": Color(0.96, 0.95, 0.93)})
		m.material_override = s
		m.visibility_range_end = 0.0
		m.extra_cull_margin = 5.0
		stone.append(s)

func page() -> Dictionary:
	return {"mode": "free", "title": "", "note": "", "seal": "Make it"}

func _process(dt: float) -> void:
	super(dt)
	rise = move_toward(rise, want_rise, dt * 0.16)
	bust.position.y = lerpf(-40.0, -7.0, smoothstep(0.0, 1.0, rise)) + sin(clock * 0.4) * 0.4
	bust.rotation = Vector3(0.10 + sin(clock * 0.31) * 0.02, sin(clock * 0.23) * 0.07, 0)
	ink_r = move_toward(ink_r, want_r, dt * 2.6)
	paper.set_shader_parameter("r", ink_r)
	if storm and game.playing:
		var p: Vector3 = game.player.global_position
		var d := Vector2(p.x, p.z + 1.0).length()
		if d > ink_r - 0.3: game.player.hurt(16.0)
		game.player.shake = maxf(game.player.shake, 0.10)
	for n: Node3D in hands: n.visible = rise > 0.1

func story() -> void:
	var d: Director = game.director
	d.open()
	game.ui.black.color.a = 0.0
	game.ui.lens("white", 1.0)
	create_tween().tween_method(func(k: float): game.ui.lens("white", k), 1.0, 0.0, 4.0 if not game.quick else 0.01)
	d.move(Vector3(3, 10, 34), Vector3(0, 0, 4), Vector3(1.5, 3.0, 28), Vector3(0, 1.2, -4), 9.0, 50.0)
	game.card(5)
	await d.wait(7.0)
	d.close(DESK + Vector3.UP * 1.3)
	goal("There is somebody at the desk", poirix.eyes())
	await near(DESK, 5.0)
	if not alive: return
	d.open()
	d.on_face(poirix, 1.0, 1.7, 28.0)
	await d.say("x1", poirix)
	d.on_face(poirix, -1.0, 1.4, 25.0)
	await d.say("x2", poirix)
	d.on_face(poirix, 1.0, 1.3, 24.0)
	await d.say("x3", poirix)
	await game.ui.choose(["“You drew me.”"]) if not d.skipping else null
	d.on_face(poirix, -1.0, 1.15, 23.0)
	await d.say("x4", poirix)
	game.sound.score("unmaker", -6.0, 1.0)
	game.sound.fx("erase", 0.0)
	want_rise = 1.0
	want_r = 24.0
	storm = true
	weather = {"white": -12.0, "storm": -14.0}
	game.sound.weather(weather)
	d.move(Vector3(3.5, 1.4, 6.0), Vector3(0, 4, -20), Vector3(2.0, 1.2, 8.0), Vector3(0, 13, -34), 7.0, 58.0)
	game.player.shake = 1.0
	await d.wait(3.4)
	d.on_face(poirix, 1.0, 1.35, 25.0)
	await d.say("x5", poirix)
	game.player.put(Vector3(0, 0.1, 5.0), 0.0)
	d.close(Vector3(0, 12, -34))
	await _three_calls()
	if not alive: return
	await _last_page()

# ---------------------------------------------------------------- the three you finished come back
func _three_calls() -> void:
	var asks := [
		{"title": "It has no eye", "ghost": OldHand.whole_eye(), "note": "You know this one.", "say": "k2", "come": _keeper_comes},
		{"title": "It has no sky", "ghost": OldHand.whole_wing(), "note": "It needn't match the other.", "say": "r4", "come": _heron_comes},
		{"title": "It has no voice", "ghost": OldHand.whole_mouth(), "note": "A little open. As though about to say something.", "say": "a3", "come": _archivist_comes}]
	for i in 3:
		goal(["Stay on what is left of the page", "Keep drawing", "Once more"][i], null)
		want_r = 22.0 - i * 4.0
		await _rubbing(4 + i * 2)
		if not alive: return
		var ok := false
		while not ok and alive:
			game.ui.tell("Now. Open the book." if i == 0 else "Now.", 3.0)
			game.sound.fx("still", -4.0)
			await _ask_open()
			if game.quick:
				ok = true
				break
			game.playing = false
			var r: Dictionary = await game.journal.ask({"mode": "trace", "title": asks[i].title, "note": asks[i].note, "ghost": asks[i].ghost, "seal": "Finish", "enough": 0.70})
			game.playing = true
			ok = not r.closed
			if ok: game.save.page(["an eye", "a wing", "a mouth"][i] + ", by heart", r.strokes)
			else: await _rubbing(2)
		if not alive: return
		await asks[i].come.call(asks[i].say)
		for s in stone: s.set_shader_parameter("lost", 0.45 - 0.15 * (i + 1))

var _opened := false
func _ask_open() -> void:
	_opened = false
	calls = [true]
	var e := 0.0
	while alive and not _opened and not game.quick:
		await get_tree().process_frame
		e += get_process_delta_time()
		if e > 14.0:
			e = 0.0
			_strike(game.player.global_position)
			game.ui.tell("Open the book.", 3.0)
	calls = []

func wants_page() -> bool:
	if calls.is_empty(): return false
	_opened = true
	return true

func _rubbing(n: int) -> void:
	for i in n:
		if not alive or game.quick: return
		await until(func(): return game.playing)
		var p: Vector3 = game.player.global_position
		_strike(p + game.player.velocity * 0.45)
		if i % 2:
			var a := randf() * TAU
			_strike(Vector3(cos(a), 0, sin(a)) * randf_range(2.0, ink_r * 0.7))
		await pause(1.15)
	await pause(1.6)

func _strike(at: Vector3) -> void:
	at.y = 0.0
	keeper_mark(at)

func keeper_mark(at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * 5.4
	m.mesh = q
	var s := Kit.shader("mark", {"ink": Color(0.10, 0.07, 0.05), "k": 0.0})
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	m.global_position = at + Vector3.UP * 0.04
	var t := create_tween()
	t.tween_method(func(k: float): s.set_shader_parameter("k", k), 0.0, 1.0, 1.35)
	t.tween_callback(func():
		s.set_shader_parameter("ink", Color(0.99, 0.985, 0.97))
		game.sound.at("erase", at, 2.0, 60.0)
		if game.playing and Vector2(game.player.global_position.x - at.x, game.player.global_position.z - at.z).length() < 2.4 and game.player.global_position.y < 2.0: game.player.hurt(24.0, at))
	t.tween_interval(1.6)
	t.tween_property(m, "scale", Vector3(0.01, 1, 0.01), 0.7)
	t.tween_callback(m.queue_free)

func _keeper_comes(line: String) -> void:
	var d: Director = game.director
	keeper = BossKeeper.new(game, self)
	add_child(keeper)
	keeper.global_position = Vector3(-19, 0, -17)
	keeper.rotation.y = 0.75
	keeper.done_ = 3
	keeper.stage = "calm"
	keeper.visible = true
	keeper.lid.position += Vector3(0, 0.95, -1.35)
	keeper.ball.show()
	(keeper.ball.material_override as ShaderMaterial).set_shader_parameter("open", 1.0)
	keeper.beam.light_energy = 16.0
	keeper.glow.light_energy = 2.5
	keeper.want_rise = 1.0
	keeper.rise = 0.35
	d.open()
	game.sound.at("roar_keeper", keeper.global_position + Vector3.UP * 6.0, 6.0, 140.0)
	d.move(Vector3(-3, 1.6, 6), Vector3(-17, 6, -16), Vector3(-4.5, 1.8, 4.5), Vector3(-18, 9.0, -17), 6.0, 52.0)
	await d.wait(1.8)
	await d.say(line)
	d.close(Vector3(0, 12, -34))

func _heron_comes(line: String) -> void:
	var d: Director = game.director
	heron = BossHeron.new(game, self)
	add_child(heron)
	heron.global_position = Vector3(18, 9, -19)
	heron.done_ = 3
	heron.stage = "calm"
	for m: ShaderMaterial in heron.bones: m.set_shader_parameter("reach", 1000.0)
	for m: ShaderMaterial in heron.quills + heron.tips: m.set_shader_parameter("grow", 1.05)
	heron.want_spread = 1.0
	heron.blow = 0.5
	d.open()
	game.sound.at("cry_heron", heron.global_position + Vector3.UP * 5.0, 5.0, 140.0)
	d.move(Vector3(2, 1.6, 7), Vector3(17, 15, -18), Vector3(3.5, 2.2, 5.0), Vector3(17, 15.5, -18), 6.0, 54.0)
	create_tween().tween_property(heron, "global_position", Vector3(15.5, 0.0, -16), 4.5).set_trans(Tween.TRANS_SINE)
	await d.wait(1.6)
	await d.say(line)
	heron.blow = 0.0
	d.close(Vector3(0, 12, -34))

func _archivist_comes(line: String) -> void:
	var d: Director = game.director
	archivist = BossArchivist.new(game, self)
	add_child(archivist)
	archivist.global_position = Vector3(0.0, -9.0, -19)
	archivist.done_ = 3
	archivist.stage = "calm"
	for m in archivist.face: (m.material_override as ShaderMaterial).set_shader_parameter("rubbed", 0.0)
	d.open()
	game.sound.at("whisper", Vector3(0, 6, -19), 4.0, 100.0)
	d.move(Vector3(2.5, 1.7, 5), Vector3(0, 4, -19), Vector3(1.5, 2.2, 1.0), Vector3(0, 6.6, -19), 6.5, 50.0)
	create_tween().tween_property(archivist, "global_position:y", 0.0, 3.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await d.wait(2.0)
	await d.say(line)
	d.close(Vector3(0, 12, -34))

# ---------------------------------------------------------------- anything at all
func _last_page() -> void:
	var d: Director = game.director
	storm = false
	want_r = 80.0
	d.open()
	game.sound.score("page", -10.0, 4.0)
	game.sound.weather({"white": -24.0})
	create_tween().tween_method(func(k: float):
		for s in stone: s.set_shader_parameter("whole", k), 1.0, 0.0, 5.0)
	d.move(Vector3(2, 3.0, 4), Vector3(0, 14, -34), Vector3(1.0, 3.4, 1.0), Vector3(0, 13, -34), 6.5, 42.0)
	await d.wait(5.0)
	want_rise = 0.0
	poirix.global_position = DESK + Vector3(0, 0, -0.55)
	d.on_face(poirix, 1.0, 1.4, 26.0)
	await d.say("x6", poirix)
	await d.say("j12")
	d.close(DESK + Vector3.UP * 1.3)
	game.playing = false
	var r := {"word": "a line", "strokes": [], "chance": 1.0}
	if not game.quick: r = await game.journal.ask({"mode": "last", "title": "The last page", "note": "", "seal": "Leave it", "hint": "Anything. It doesn't have to be right.", "must": true})
	game.save.page("the last page", r.strokes)
	d.open()
	d.on_face(poirix, -1.0, 1.25, 24.0)
	await d.say("x7", poirix)
	var c: int = await game.ui.choose(["Give him the page", "Keep it"])
	d.on_face(poirix, 1.0, 1.25, 24.0)
	if c == 0:
		await d.say("x8", poirix)
		d.on_face(poirix, -1.0, 1.15, 23.0)
		await d.say("x9", poirix)
	else: await d.say("x10", poirix)
	game.save.ending = "gave" if c == 0 else "kept"
	game.save.finished = true
	game.save.write()
	if not game.quick:
		var t := create_tween()
		t.tween_method(func(k: float): game.ui.lens("white", k), 0.0, 1.0, 3.0)
		await t.finished
	d.hush()
	d.on = false
	game.playing = false
	if not game.quick: await get_tree().process_frame
	var e: Node = load("res://src/epilogue.gd").new(game)
	game.add_child(e)
	e.play()
