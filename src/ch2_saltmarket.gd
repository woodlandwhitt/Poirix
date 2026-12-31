extends World
## Two. A market where everyone has lost something, and somebody who will buy what you draw.
const QUAY := 1.3
const PRICE := 60
var vance: Actor
var folk := {}               # who: {want, at, spot, thing}
var gate: Node3D
var gate_up := 0.0
var hung := 0
var lines_ := []
const WANTS := {
	"bess": {"ask": "b1", "yes": "b2", "no": "wrong1", "want": ["lantern", "candle", "campfire", "sun", "lighthouse", "moon", "star"], "pay": 14, "title": "Bess Orrin", "note": "A lamp-shaped bit of nothing. She wants light to mend by."},
	"hobb": {"ask": "h1", "yes": "h2", "no": "wrong2", "want": ["umbrella", "parachute", "mushroom", "tent"], "pay": 14, "title": "Corporal Hobb", "note": "Not a roof. He was very clear. To stand in the rain, and not be bothered by it."},
	"ilka": {"ask": "i1", "yes": "i2", "no": "wrong3", "want": ["cat", "dog", "rabbit"], "pay": 16, "title": "Ilka", "note": "Small, and warm, and very rude. It came in by the window."},
	"dunmore": {"ask": "d1", "yes": "d2", "no": "wrong4", "want": ["key"], "pay": 16, "title": "Harbourmaster Dunmore", "note": "A gate, a lock on the gate, and nothing to put in the lock."}}

func height(x: float, z: float) -> float:
	var h := QUAY
	if z > 10.4: h = lerpf(QUAY, -6.0, clampf((z - 10.4) / 0.8, 0.0, 1.0))
	if x > 25.0 and z > -8.0: h = lerpf(QUAY, -6.0, clampf((x - 25.0) / 0.8, 0.0, 1.0))
	return h

func build() -> void:
	g = Kit.ground(self, height, 96.0, 120, Kit.earth("cobblestone_floor_08", "medieval_blocks_02", "cobblestone_floor_08", {"rocky": 0.6, "wet_reach": 0.4, "turf_from": 40.0, "sand_tint": Color(1.0, 0.96, 0.9)}))
	sky = Kit.air(self, {"sky": "harbour", "seen": 0.95, "ambient": 0.80, "sun": Vector3(-0.80, 0.30, 0.55), "sun_color": Color(1.0, 0.70, 0.42), "sun_energy": 3.4, "fog": 0.0035, "fog_color": Color(0.80, 0.66, 0.52), "exposure": 1.02, "shadows": 55.0, "rub": Vector4(0.75, 0.22, 0.62, 0.40)})
	Kit.sea(self, g, {"swell": 0.05, "chop": 0.8, "shallow": Color(0.12, 0.24, 0.22), "deep": Color(0.02, 0.055, 0.06), "rub": Vector4(0.75, 0.22, 0.62, 0.40)})
	music = "market"
	weather = {"waves": -20.0, "harbour": -13.0}
	ceiling = 22.0
	_walls()
	_quay()
	_ships()
	_stalls()
	_strings()
	gulls(8, Vector3(0, 4, 14), 24.0)

func _walls() -> void:
	var f := "modular_fort_01"
	for i in 4: Kit.piece(self, f, "wall_thin_straight_02" if i % 2 else "wall_thin_straight_01", Vector3(-22.0 + i * 14.6, QUAY - 0.3, -26.0), 90.0, 1.0, 1)
	Kit.piece(self, f, "tower_round", Vector3(-30.0, QUAY - 0.5, -24.0), 0.0, 1.0, 1)
	for i in 2: Kit.piece(self, f, "wall_thick_straight_02" if i else "wall_thick_straight_01", Vector3(-30.0, QUAY - 0.4, -9.6 + i * 14.4), 180.0, 1.0, 1)
	Kit.piece(self, f, "tower_round", Vector3(33.0, QUAY - 0.5, -24.0), 90.0, 0.9, 1)
	# The sea gate, east, and the wall it is let into.
	Kit.piece(self, f, "wall_thin_straight_01", Vector3(24.2, QUAY - 0.3, -15.6), 0.0, 1.0, 1)
	Kit.piece(self, f, "wall_thin_gate_01", Vector3(24.2, QUAY - 0.3, -4.6), 0.0, 1.0, 1)
	Kit.piece(self, f, "wall_thin_end_01" if false else "wall_thick_end_02", Vector3(24.2, QUAY - 0.3, 1.4), 180.0, 1.0, 1)
	gate = Node3D.new()
	add_child(gate)
	gate.position = Vector3(24.2, QUAY, -4.6)
	var iron := Kit.put(gate, "large_iron_gate", Vector3.ZERO, 90.0, 1.0, 2)
	iron.scale = Vector3(1.05, 1.18, 1.0)

func _quay() -> void:
	var stone := Kit.surface("medieval_blocks_02", 0.45, Color(0.85, 0.82, 0.78))
	var cap := Kit.surface("slate_floor_02", 0.6)
	Kit.box(self, Vector3(-2.5, -1.4, 10.7), Vector3(56, 5.4, 1.2), stone, true)
	Kit.box(self, Vector3(-2.5, QUAY + 0.06, 10.75), Vector3(56, 0.24, 1.3), cap, true)
	Kit.box(self, Vector3(25.3, -1.4, 1.5), Vector3(1.2, 5.4, 19.0), stone, true)
	Kit.box(self, Vector3(25.35, QUAY + 0.06, 1.5), Vector3(1.3, 0.24, 19.0), cap, true)
	Kit.box(self, Vector3(25.3, -1.4, -17.0), Vector3(1.2, 5.4, 17.0), stone)
	for i in 6:
		var x := -26.0 + i * 9.6
		Kit.pole(self, Vector3(x, QUAY + 0.45, 10.6), 0.16, 0.2, 0.62, Kit.plain(Color(0.06, 0.06, 0.065), 0.5, 0.7), true)
	# The landing beyond the gate, and the skiff.
	for i in 3: Kit.piece(self, "modular_wooden_pier", "section_0%d" % (i + 1), Vector3(27.6 + i * 3.3, -2.1, -4.6), 90.0, 1.0, 1)
	var deck := Kit.box(self, Vector3(31.0, 0.98, -4.6), Vector3(11.5, 0.12, 2.3), stone, true)
	deck.visible = false
	var skiff := Kit.add(self, game.maker._hull(), Vector3(35.5, 0.12, -2.3), Kit.surface("weathered_planks", 0.8, Color(0.55, 0.62, 0.62)))
	skiff.rotation.y = PI / 2
	Kit.piece(self, "modular_wooden_pier", "section_01", Vector3(-12, -1.8, 13.0), 0.0, 1.0, 1)
	Kit.piece(self, "modular_wooden_pier", "section_02", Vector3(-12, -1.8, 16.3), 0.0, 1.0, 1)
	Kit.piece(self, "modular_wooden_pier", "section_04", Vector3(-12, -1.8, 19.5), 0.0, 1.0, 1)

func _ships() -> void:
	Kit.put(self, "dutch_ship_large_01", Vector3(-8, -2.6, 33), 78.0, 1.0)
	Kit.put(self, "dutch_ship_medium", Vector3(20, -2.2, 42), 120.0, 1.0)
	Kit.put(self, "dutch_ship_medium", Vector3(-58, -2.2, 60), 40.0, 1.0)
	Kit.put(self, "dutch_ship_large_01", Vector3(85, -3.0, 90), 160.0, 1.0)

## Posts, a counter, a cloth that has seen weather.
func stall(at: Vector3, yaw: float, wide: float, cloth: Color, stripe := Color(0.86, 0.80, 0.68)) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = at
	n.rotation.y = deg_to_rad(yaw)
	var wood := Kit.surface("old_planks_02", 0.9, Color(0.72, 0.60, 0.50), 1.0, false)
	var plank := Kit.surface("weathered_planks", 0.6, Color(0.88, 0.80, 0.72))
	var h := wide * 0.5
	for x: float in [-h, h]:
		Kit.beam(n, Vector3(x, 0, 0.55), Vector3(x, 2.35, 0.55), 0.05, wood)
		Kit.beam(n, Vector3(x, 0, -1.5), Vector3(x, 2.85, -1.5), 0.055, wood)
		Kit.beam(n, Vector3(x, 2.35, 0.55), Vector3(x, 2.85, -1.5), 0.035, wood)
	Kit.beam(n, Vector3(-h - 0.15, 2.35, 0.55), Vector3(h + 0.15, 2.35, 0.55), 0.035, wood)
	Kit.beam(n, Vector3(-h - 0.15, 2.85, -1.5), Vector3(h + 0.15, 2.85, -1.5), 0.035, wood)
	var c := Kit.box(n, Vector3(0, 0.90, 0.32), Vector3(wide, 0.07, 0.75), plank)
	Kit.solidify(c, true)
	var front := Kit.box(n, Vector3(0, 0.45, 0.60), Vector3(wide - 0.1, 0.85, 0.05), plank)
	Kit.solidify(front, true)
	for k in 2: Kit.box(n, Vector3((k * 2 - 1) * (h - 0.05), 0.45, 0.3), Vector3(0.05, 0.85, 0.6), plank)
	# The awning: sagging between its poles, striped, with a ragged hem.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 24
	var nz := 9
	for j in nz + 1:
		for i in nx + 1:
			var u := i / float(nx)
			var v := j / float(nz)
			var p := Vector3((u - 0.5) * (wide + 0.5), lerpf(2.90, 2.38, minf(v / 0.86, 1.0)), lerpf(-1.6, 0.72, minf(v / 0.86, 1.0)))
			p.y -= 0.13 * sin(v * PI) * (0.6 + 0.4 * sin(u * PI)) + 0.012 * sin(u * 31.0)
			if v > 0.86: p += Vector3(0, -(v - 0.86) * 2.0, 0.03 + 0.02 * sin(u * 40.0))
			st.set_uv(Vector2(u * wide * 1.2, v * 2.0))
			st.set_color(cloth if int(u * nx / 3.0) % 2 == 0 else stripe)
			st.add_vertex(p)
	for j in nz:
		for i in nx:
			var a := j * (nx + 1) + i
			for q in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]: st.add_index(q)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_texture = Kit.tex("hessian_230")
	m.normal_enabled = true
	m.normal_texture = Kit.tex("hessian_230", "nor")
	m.normal_scale = 0.5
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.35, 1.3, 1.25)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color(0.42, 0.28, 0.16)
	m.roughness = 0.95
	Kit.add(n, st.commit(), Vector3.ZERO, m)
	return n

func _on(n: Node3D, id: String, at: Vector3, size: float, yaw := 0.0) -> void:
	var s := Kit.scan(id)
	n.add_child(s)
	var b := AABB()
	for m in Kit.meshes(s): b = b.merge(m.get_aabb()) if b.size != Vector3.ZERO else m.get_aabb()
	var k := size / maxf(0.02, maxf(b.size.x, maxf(b.size.y, b.size.z)))
	s.scale = Vector3.ONE * k
	s.rotation.y = deg_to_rad(yaw)
	s.position = at

func _stalls() -> void:
	# Oriel Vance, in the best light.
	var v := stall(Vector3(0, QUAY, -11.0), 0.0, 4.6, Color(0.36, 0.16, 0.24))
	for i in 5: _sheet(OldHand.pear(i), v, Vector3(-1.9 + i * 0.95, 2.12 - 0.05 * absf(i - 2.0), -1.42), 0.62)
	_on(v, "book_encyclopedia_set_01", Vector3(-1.7, 0.94, 0.25), 0.62, 6.0)
	_on(v, "brass_candleholders", Vector3(1.55, 0.94, 0.2), 0.5, 15.0)
	_on(v, "treasure_chest", Vector3(1.4, 0.0, -1.1), 0.95, 20.0)
	Kit.box(v, Vector3(0.55, 0.96, 0.32), Vector3(0.46, 0.02, 0.34), Kit.surface("hessian_230", 1.2, Color(0.95, 0.85, 0.68))).rotation.y = 0.2
	vance = person("vance", Vector3(-0.15, QUAY, -11.6), 1.60)
	# Bess, with her nets.
	var b := stall(Vector3(-9.6, QUAY, -4.2), 52.0, 3.0, Color(0.22, 0.34, 0.38))
	folk.bess = {"stall": b}
	person("bess", b.to_global(Vector3(0.1, 0, -0.35)), 1.50)
	for i in 6: Kit.rope(b, Vector3(-1.4, 2.2 - i * 0.22, -1.3), Vector3(1.4, 2.25 - i * 0.2, -1.35), 0.22 + i * 0.03, 0.013)
	for i in 9: Kit.rope(b, Vector3(-1.3 + i * 0.32, 2.2, -1.32), Vector3(-1.2 + i * 0.31, 0.7, -1.28), 0.03, 0.011)
	_on(b, "wicker_basket_01", Vector3(-1.0, 0.94, 0.3), 0.5, 10.0)
	_on(b, "wooden_barrels_01", Vector3(2.6, 0, 0.2), 3.2, 30.0)
	# Corporal Hobb, on parade.
	var h := stall(Vector3(9.2, QUAY, -6.4), -46.0, 2.8, Color(0.45, 0.13, 0.10))
	folk.hobb = {"stall": h}
	person("hobb", h.to_global(Vector3(0, 0, -0.35)), 1.63)
	_on(h, "wooden_crate_01", Vector3(-0.8, 0.94, 0.3), 0.6, 5.0)
	_on(h, "lion_head", Vector3(0.9, 0.94, 0.25), 0.42, 0.0)
	_on(h, "wine_barrel_01", Vector3(2.0, 0, 0.1), 0.95, 0.0)
	# Ilka, near the wall.
	var i_ := stall(Vector3(-7.4, QUAY, -12.4), 26.0, 2.8, Color(0.24, 0.32, 0.20))
	folk.ilka = {"stall": i_}
	person("ilka", i_.to_global(Vector3(0, 0, -0.35)), 1.52)
	_on(i_, "wicker_basket_01", Vector3(0.9, 0.94, 0.3), 0.55, 70.0)
	_on(i_, "spinning_wheel_01", Vector3(-2.1, 0, -0.2), 1.1, 40.0)
	_on(i_, "wooden_stool_01", Vector3(2.0, 0, 0.3), 0.5, 0.0)
	# Dunmore, at his gate.
	var d := stall(Vector3(18.0, QUAY, -8.4), -58.0, 2.4, Color(0.13, 0.17, 0.30))
	folk.dunmore = {"stall": d}
	person("dunmore", d.to_global(Vector3(0, 0, -0.35)), 1.66)
	_on(d, "seadogs_compass", Vector3(-0.6, 0.94, 0.35), 0.2, 20.0)
	_on(d, "decorative_book_set_01" if ResourceLoader.exists("res://art/scans/decorative_book_set_01.gltf") else "book_encyclopedia_set_01", Vector3(0.6, 0.94, 0.3), 0.55, 0.0)
	_clutter()
	# Two that nobody tends any more: half there.
	for q: Array in [[Vector3(-16.5, QUAY, 2.0), 80.0], [Vector3(7.4, QUAY, -13.6), -14.0], [Vector3(-15.0, QUAY, -9.8), 40.0], [Vector3(12.8, QUAY, 1.6), -96.0]]:
		var s := stall(q[0], q[1], 2.6, Color(0.42, 0.36, 0.28))
		for m in Kit.meshes(s):
			if m.position.x > 0.3 or m.position.z < -1.0: m.material_override = Kit.plain(Color(0.94, 0.92, 0.88), 1.0, 0.0, 0.18)
	for q: Array in [["wine_barrel_01", -20, 8, 0.0], ["wine_barrel_01", -19.1, 8.3, 40.0], ["wooden_crate_01", -17.8, 8.6, 25.0], ["wooden_crate_01", 6.0, 8.8, -15.0], ["wine_barrel_01", 7.2, 8.9, 0.0], ["treasure_chest", 16.0, 8.4, 200.0], ["wooden_bucket_01", 3.2, -9.4, 0.0], ["wicker_basket_01", -3.6, -9.6, 30.0]]:
		Kit.put(self, q[0], Vector3(q[1], QUAY, q[2]), q[3], 1.0 if q[0] != "wicker_basket_01" else 1.6, 2)

func _clutter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# Cargo in heaps: along the wall, by the bollards, behind the stalls.
	for c: Array in [[-13, -22, 7], [2, -23, 8], [14, -21.5, 7], [-22, -3, 5], [-21.5, 6.5, 6], [19.5, 5.5, 6], [-4.5, 7.8, 5], [11.5, -14.0, 5], [-12.4, -15.4, 5], [4.6, -15.0, 4]]:
		for i in int(c[2]):
			var id: String = ["wine_barrel_01", "wooden_crate_01", "wooden_crate_01", "wine_barrel_01", "wicker_basket_01"][rng.randi() % 5]
			var a := rng.randf() * TAU
			var r := rng.randf_range(0.2, 1.7)
			var at := Vector3(c[0] + cos(a) * r, QUAY, c[1] + sin(a) * r * 0.8)
			var k := rng.randf_range(1.0, 1.35) if id != "wicker_basket_01" else 1.8
			Kit.put(self, id, at, rng.randf() * 360.0, k, 2)
			if id == "wooden_crate_01" and rng.randf() < 0.6: Kit.put(self, id, at + Vector3(rng.randf_range(-0.1, 0.1), 0.35 * k, 0), rng.randf() * 360.0, k * 0.95, 0)
	for c: Array in [[-13.6, -21.4, 0.0], [15.0, -21.0, 90.0]]: Kit.piece(self, "modular_wooden_pier", "planks", Vector3(c[0], QUAY - 0.02, c[1]), c[2], 1.0)
	# Sails and nets hung on the wall to dry, and washing between the towers.
	for i in 7:
		var a := Vector3(-20.0 + i * 5.9, QUAY + 5.4 + 0.4 * sin(i * 2.0), -23.9)
		var st := game.maker._sail(3.2, 2.4 + 0.5 * sin(i * 1.3)) as ArrayMesh
		var m := Kit.surface("hessian_230", 0.9, [Color(0.85, 0.78, 0.66), Color(0.55, 0.30, 0.24), Color(0.42, 0.48, 0.52)][i % 3], 1.0, false).duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		Kit.add(self, st, a, m)

func _sheet(strokes: Array, on: Node3D, at: Vector3, size: float) -> void:
	var m := game.maker.skin(strokes, 0.03) as ShaderMaterial
	m.set_shader_parameter("grow", 1.0)
	m.set_shader_parameter("ink_glow", 0.0)
	var p := PlaneMesh.new()
	p.orientation = PlaneMesh.FACE_Z
	p.size = Vector2(size, size * 1.1)
	p.subdivide_depth = 4
	Kit.add(on, p, at + Vector3(0, -size * 0.5, 0), m).rotation.z = randf_range(-0.03, 0.03)

func _strings() -> void:
	var tall := Kit.surface("old_planks_02", 0.9, Color(0.62, 0.5, 0.42))
	var poles := [Vector3(-5.2, QUAY, -6.6), Vector3(5.2, QUAY, -7.6), Vector3(-6.4, QUAY, 2.6), Vector3(6.2, QUAY, 2.2), Vector3(-15, QUAY, -12.5), Vector3(14.5, QUAY, -1.0)]
	for p in poles: Kit.beam(self, p, p + Vector3.UP * 3.9, 0.055, tall, true)
	var top := Vector3.UP * 3.82
	for e: Array in [[0, 1], [0, 2], [1, 3], [2, 3], [0, 4], [1, 5], [4, 2]]:
		var a: Vector3 = poles[e[0]] + top
		var b: Vector3 = poles[e[1]] + top
		Kit.rope(self, a, b, 0.75, 0.016)
		lines_.append([a, b])
		for i in 3:
			var t := (i + 1) / 4.0
			var q := a.lerp(b, t) + Vector3.DOWN * (0.75 * 4.0 * t * (1.0 - t) + 0.36)
			var glow := Kit.add(self, SphereMesh.new(), q, Kit.plain(Color(1.0, 0.66, 0.32), 1.0, 0.0, 3.2))
			glow.scale = Vector3(0.17, 0.22, 0.17)
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if i == 1 and e[0] < 3: Kit.lamp(self, q + Vector3.DOWN * 0.3, Color(1.0, 0.64, 0.34), 1.1, 7.5)
	for i in game.save.sold.size(): pass
	for p: Dictionary in game.save.pages:
		if p.get("market", false): hang(p.s)

## What you sell is hung up for everyone to see.
func hang(strokes: Array) -> void:
	var l: Array = lines_[hung % lines_.size()]
	var t := 0.14 + 0.24 * float((hung / lines_.size()) % 4)
	hung += 1
	var q: Vector3 = l[0].lerp(l[1], t) + Vector3.DOWN * (0.75 * 4.0 * t * (1.0 - t) + 0.02)
	var n := Node3D.new()
	add_child(n)
	n.position = q
	var d: Vector3 = l[1] - l[0]
	n.rotation.y = atan2(-d.z, d.x)
	_sheet(strokes, n, Vector3.ZERO, 0.8)

func start_at() -> Array: return [Vector3(-11.8, QUAY + 0.15, 8.2), -0.5]

func door_exit(p: Vector3, _f: Vector3) -> Variant:
	return Vector3(29.0, 1.2, -4.6) if p.x < 24.0 else Vector3(18.0, QUAY + 0.2, -3.0)

func surface_at(p: Vector3) -> String: return "wood" if p.x > 25.6 or p.z > 11.4 else "stone"
func is_firm(p: Vector3) -> bool: return p.y > 0.8 and p.y < 2.2

func page() -> Dictionary:
	return {"mode": "free", "title": "Saltmarket", "note": "Drawn on a Thursday, for the noise of it. I never did the faces.", "seal": "Make it"}

func story() -> void:
	var d: Director = game.director
	if not game.save.flags.has("c2"):
		d.open()
		game.ui.fade(0.0, 2.0)
		d.move(Vector3(-15, 9.0, 14), Vector3(0, 3, -6), Vector3(-6, 3.4, 5), Vector3(0, 2.7, -11), 8.0, 52.0)
		game.card(2)
		await d.wait(6.5)
		d.close(Vector3(0, 2.6, -13))
		goal("Find Oriel Vance", vance.eyes())
		await near(vance.global_position, 4.2)
		if not alive: return
		d.open()
		d.on_face(vance, 1.0, 1.7, 28.0)
		await d.say("v1", vance)
		d.on_face(vance, -1.0, 1.45, 26.0)
		await d.say("v2", vance)
		var c: int = await game.ui.choose(["“Did you know him?”", "“Is that fair?”"]) if not d.skipping else 0
		d.on_face(vance, 1.0, 1.35, 25.0)
		await d.say("v_him" if c == 0 else "v_fair", vance)
		d.on_face(vance, -1.0, 1.5, 27.0)
		await d.say("v3", vance)
		await d.say("v4", vance)
		d.on_face(vance, 1.0, 1.6, 28.0)
		await d.say("v5", vance)
		d.close(Vector3(-6, 2.4, -8))
		game.save.flags.c2 = 1
		game.save.write()
	else:
		game.ui.fade(0.0, 1.0)
		game.playing = true
	for w in WANTS: _customer(w)
	spot(vance.global_position + Vector3(0, 1, 1.2), 3.4, "Draw for Vance", func(): _vance())
	_goal()
	if game.save.served.has("dunmore"): _open_gate()
	spot(Vector3(33.5, 2.0, -4.0), 4.0, "Set out", func(): _leave())

func _goal() -> void:
	var s: Save = game.save
	if s.heavy: goal("Leave by the sea gate", Vector3(33, 2.2, -4.4))
	elif s.crowns >= PRICE: goal("Bring Oriel Vance her sixty crowns", vance.eyes())
	else: goal("Sell drawings. Sixty crowns buys the way on", null)

func _customer(w: String) -> void:
	var a: Actor = actors[w]
	var o: Dictionary = WANTS[w]
	if game.save.served.has(w):
		_deliver(w, game.save.served[w])
		return
	var at := a.global_position + Vector3.UP + (a.global_position - (folk[w].stall as Node3D).global_position).normalized() * -1.2
	folk[w].spot = spot(at, 3.0, "Speak to " + o.title.replace("Harbourmaster ", ""), func(): _serve(w))

func _serve(w: String) -> void:
	var a: Actor = actors[w]
	var o: Dictionary = WANTS[w]
	var d: Director = game.director
	d.open()
	d.on_face(a, 1.0 if w in ["bess", "hobb"] else -1.0, 1.5, 27.0)
	if not folk[w].has("met"): await d.say(o.ask, a)
	folk[w].met = true
	d.close()
	game.playing = false
	var r: Dictionary = await game.journal.ask({"mode": "order", "title": o.title, "note": o.note, "seal": "Give", "hint": ""})
	if r.closed:
		game.playing = true
		return
	d.open()
	d.on_face(a, -1.0 if w in ["bess", "hobb"] else 1.0, 1.35, 25.0)
	if r.word in o.want:
		var pay := int(o.pay * (0.8 + 0.5 * clampf(r.chance, 0.0, 1.0)) * (1.5 if game.save.gold_ink else 1.0))
		_deliver(w, r.strokes)
		await d.say(o.yes, a)
		d.close()
		_paid(pay, r, w)
		game.save.served[w] = r.strokes
		folk[w].spot.on = false
		if w == "dunmore": _open_gate()
		if w == "bess" and game.save.crowns < PRICE: game.ui.tell("Every drawing you sell is hung over the square.", 5.0)
	else:
		await d.say(o.no, a)
		d.close()
		game.save.page(Journal.spoken(r.word) + ", not wanted", r.strokes)
	game.save.write()
	_goal()

func _paid(n: int, r: Dictionary, to: String) -> void:
	game.sound.fx("coins", -3.0)
	game.save.crowns += n
	game.save.sold[r.word] = game.save.sold.get(r.word, 0) + 1
	game.save.flags.sales = game.save.flags.get("sales", 0) + 1
	game.save.page(Journal.spoken(r.word) + ", " + str(n) + " crowns", r.strokes)
	game.save.pages[-1].market = true
	game.save.pages[-1].to = to
	hang(r.strokes)
	game.ui.tell("%d crowns" % n, 2.5)

## The thing itself turns up where it was missing.
func _deliver(w: String, strokes: Array) -> void:
	var s: Node3D = folk[w].stall
	match w:
		"bess":
			_on(s, "wooden_lantern_01", Vector3(0.95, 0.94, 0.35), 0.42)
			Kit.add(s, SphereMesh.new(), Vector3(0.95, 1.1, 0.35), Kit.plain(Color(1.0, 0.64, 0.28), 1.0, 0.0, 8.0)).scale = Vector3(0.04, 0.08, 0.04)
			Kit.lamp(s, Vector3(0.95, 1.45, 0.5), Color(1.0, 0.64, 0.32), 2.4, 6.0)
		"hobb":
			var m := game.maker.skin(strokes, 0.02) as ShaderMaterial
			m.set_shader_parameter("grow", 1.0)
			var cap := Kit.add(s, Shape.lathe([PackedVector2Array([Vector2(0, 40), Vector2(12, 14), Vector2(50, 0), Vector2(88, 14), Vector2(100, 40), Vector2(0, 40)])], 0.85, 0.42), Vector3(0.05, 1.98, -0.45), m)
			cap.rotation.z = 0.07
			Kit.beam(s, Vector3(0.42, 0.9, -0.35), Vector3(0.07, 2.35, -0.45), 0.014, Kit.surface("old_planks_02", 1.4))
		"ilka":
			var m := game.maker.skin(strokes, 0.012) as ShaderMaterial
			m.set_shader_parameter("grow", 1.0)
			var p := Shape.outline(strokes)
			var lo := INF
			for v in p: lo = minf(lo, v.y)
			Kit.add(s, Shape.extrude(p, 0.24, 0.05), Vector3(-0.72, 0.94 - lo * 0.24, 0.36), m).rotation.y = 0.25
			Kit.lamp(s, Vector3(-0.72, 1.5, 0.6), Color(1.0, 0.8, 0.6), 0.7, 2.5)
		"dunmore":
			var m := game.maker.skin(strokes) as ShaderMaterial
			m.set_shader_parameter("grow", 1.0)
			Kit.add(s, Shape.extrude(Shape.outline(strokes), 0.16, 0.025), Vector3(0.0, 1.16, 0.5), m)

func _open_gate() -> void:
	if gate_up > 0.0: return
	gate_up = 1.0
	game.sound.at("gate", gate.global_position, 2.0, 60.0)
	create_tween().tween_property(gate, "position:y", QUAY + 3.6, 3.5).set_trans(Tween.TRANS_SINE)

func _vance() -> void:
	var d: Director = game.director
	var s: Save = game.save
	if not s.heavy and s.crowns >= PRICE:
		d.open()
		d.on_face(vance, 1.0, 1.5, 27.0)
		await d.say("v6", vance)
		d.on_face(vance, -1.0, 1.35, 25.0)
		await d.say("v7", vance)
		d.close()
		s.crowns -= PRICE
		s.heavy = true
		s.write()
		game.sound.fx("gain", -4.0)
		game.ui.tell("Heavy ink. What you draw can carry you higher now, and further.", 6.0)
		_goal()
		if not s.served.has("dunmore"): game.ui.tell("The gate is still locked. Dunmore would like a key. Or there is always over the wall.", 7.0)
		return
	var shop := s.heavy or s.crowns >= 25
	var pick := 0
	if shop:
		game.playing = false
		var list := ["Sell her a drawing"]
		var buy := []
		for q: Array in [["oak_ink", "Oak-gall ink, 25 crowns. Longer bridges", 25], ["sea_ink", "Sea ink, 25 crowns. Your lines glow in the dark", 25], ["gold_ink", "Gold leaf, 30 crowns. Everything sells for more", 30]]:
			if not s.get(q[0]) and s.crowns >= q[2] and (s.heavy or s.crowns - q[2] >= 0):
				buy.append(q)
				list.append(q[1])
		list.append("Never mind")
		pick = await game.ui.choose(list)
		game.playing = true
		if pick == list.size() - 1: return
		if pick > 0:
			var q: Array = buy[pick - 1]
			s.set(q[0], true)
			s.crowns -= q[2]
			s.write()
			game.sound.fx("coins")
			_goal()
			return
	game.playing = false
	var r: Dictionary = await game.journal.ask({"mode": "sell", "title": "For Oriel Vance", "note": "She'd buy anything, if it was true.", "seal": "Sell", "hint": "The clearer the thing, and the more of yourself in it, the better she pays."})
	if r.closed:
		game.playing = true
		return
	d.open()
	d.on_face(vance, -1.0 if randf() < 0.5 else 1.0, 1.4, 26.0)
	var again: int = s.sold.get(r.word, 0)
	await d.say("n_" + r.word.replace(" ", "_"), vance, 0.15)
	var worth := 4.0 + 9.0 * clampf(r.chance, 0.0, 1.0) + 6.0 * clampf(r.length / 4200.0, 0.0, 1.0)
	worth *= pow(0.55, again) * (1.5 if s.gold_ink else 1.0)
	await d.say("v_again" if again > 0 else ("v_good" if worth > 14.0 else ("v_ok" if worth > 8.0 else "v_poor")), vance)
	d.close()
	_paid(maxi(2, int(worth)), r, "vance")
	s.write()
	_goal()

func _leave() -> void:
	if not game.save.heavy:
		game.ui.tell("You don't know where you are going yet. Oriel Vance does.", 5.0)
		return
	game.playing = false
	var r: Dictionary = await game.journal.ask({"mode": "map", "title": "Past the Long Gale", "note": "There's no harbour out there. There's only holding on.", "from": OldHand.MAP.market, "to": OldHand.MAP.gale, "old": OldHand.map_lines(), "hint": "Draw your route, from Saltmarket to the Long Gale.", "seal": "Go"})
	game.playing = true
	if r.closed: return
	game.save.flags.erase("c2")
	game.next(3)
