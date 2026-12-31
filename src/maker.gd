class_name Maker extends Node3D
## Takes a drawing and its name and puts the thing in the world.
const KIND := {
	"bridge": "span", "ladder": "climb", "stairs": "climb", "snake": "climb",
	"sailboat": "boat", "canoe": "boat", "whale": "raft", "fish": "raft", "leaf": "raft", "crab": "raft", "octopus": "raft",
	"hot air balloon": "balloon", "cloud": "balloon", "umbrella": "float", "parachute": "float", "feather": "float",
	"bird": "wings", "butterfly": "wings", "airplane": "wings", "dragon": "wings",
	"lantern": "light", "candle": "light", "campfire": "light", "sun": "light", "moon": "light", "star": "light", "lighthouse": "light", "lightning": "light",
	"key": "key", "door": "door", "mushroom": "spring", "rabbit": "spring",
	"house": "wall", "tent": "wall", "castle": "wall", "fence": "wall", "mountain": "wall", "anvil": "wall", "tree": "wall", "book": "wall", "skull": "wall"}
const DOES := {
	"span": "It will carry you across.", "climb": "It will take you up.", "boat": "It will float.", "raft": "Unorthodox. But it will float.", "balloon": "Hold UP to rise.", "float": "Jump, and you will fall slowly.",
	"wings": "Look down for speed, up to climb.", "light": "It will burn.", "key": "It will fit something.", "door": "Doors go somewhere. That is what they are for.", "spring": "Bouncy, I should think.", "wall": "Something to stand behind.", "curio": "It will be itself."}
var game
var made: Array[Node3D] = []
var sweeps := []             # things still arriving
var fading := []

func _init(g) -> void: game = g

static func kind_of(word: String) -> String: return KIND.get(word, "curio")

func _process(dt: float) -> void:
	for s: Dictionary in sweeps.duplicate():
		s.t += dt
		var k := clampf(s.t / s.dur, 0.0, 1.0)
		for m: ShaderMaterial in s.mats:
			m.set_shader_parameter("reach", k * s.far)
			m.set_shader_parameter("grow", ease(k, 0.7))
		if k >= 1.0:
			for m: ShaderMaterial in s.mats: m.set_shader_parameter("reach", 1000.0)
			sweeps.erase(s)
	for f: Array in fading.duplicate():
		f[1] += dt * 1.4
		if not is_instance_valid(f[0]):
			fading.erase(f)
			continue
		for m in f[0].get_meta("mats", []): m.set_shader_parameter("fade", f[1])
		if f[1] >= 1.0:
			f[0].queue_free()
			fading.erase(f)

# ---------------------------------------------------------------- materials that can arrive and leave
func stuff(id: String, scale := 0.7, tint := Color.WHITE, metal := 0.0) -> ShaderMaterial:
	return Kit.shader("made", {"skin": Kit.tex(id), "bumps": Kit.tex(id, "nor"), "arm": Kit.tex(id, "arm"), "scale": scale, "tint": tint, "metal": metal, "reach": 0.0})

func skin(strokes: Array, flutter := 0.0) -> ShaderMaterial:
	return Kit.shader("vellum", {"page": load("res://art/tex/vellum.jpg"), "ink": Shape.print_ink(strokes), "grow": 0.0, "flutter": flutter, "ink_glow": 1.6 if game.save.sea_ink else 0.0})

func arrive(root: Node3D, mats: Array, from: Vector3, far: float, dur: float) -> void:
	root.set_meta("mats", mats)
	for m: ShaderMaterial in mats: m.set_shader_parameter("from_point", from)
	sweeps.append({"mats": mats, "t": 0.0, "dur": dur, "far": far})

func retire(n: Node3D) -> void:
	if not is_instance_valid(n) or n.has_meta("gone"): return
	n.set_meta("gone", true)
	made.erase(n)
	for b in n.find_children("*", "CollisionShape3D", true, false): b.set_deferred("disabled", true)
	for b in n.find_children("*", "Light3D", true, false): b.queue_free()
	fading.append([n, 0.0])

func keep(n: Node3D, kind: String, limit := 7) -> void:
	n.set_meta("kind", kind)
	made.append(n)
	while made.size() > limit: retire(made[0])

func clear() -> void:
	for n in made.duplicate(): retire(n)
	if is_instance_valid(game.player.brolly): retire(game.player.brolly)
	game.player.float_on = false

# ---------------------------------------------------------------- the one door in
## Returns what happened: {ok, kind, say}
func make(word: String, strokes: Array) -> Dictionary:
	var kind := kind_of(word)
	var p: Player = game.player
	var at := p.global_position
	var f := p.ahead()
	var r := {"ok": true, "kind": kind, "say": ""}
	game.sound.fx("ink")
	match kind:
		"span": r = _span(strokes, at, f)
		"climb": r = _climb(word, strokes, at, f)
		"boat", "raft": r = _boat(kind, strokes, at, f)
		"balloon": _balloon(strokes, at)
		"wings": _wings(strokes)
		"float": _float(word, strokes)
		"light": _light(word, strokes, at, f)
		"door": r = _door(strokes, at, f)
		"spring": _spring(strokes, at, f)
		"wall": _wall(word, strokes, at, f)
		"key": _curio(strokes, at + f * 1.6 + Vector3.UP * 1.1, f, 0.32, true)
		_: _curio(strokes, floor_under(at + f * 2.6 + Vector3.UP * 3.0) , f, 0.95, false)
	r.kind = kind
	return r

func ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	return get_world_3d().direct_space_state.intersect_ray(q)

func floor_under(p: Vector3, down := 30.0) -> Vector3:
	var h := ray(p, p + Vector3.DOWN * down)
	return h.position if h else Vector3(p.x, game.world.sea_level, p.z)

# ---------------------------------------------------------------- across
func _span(strokes: Array, at: Vector3, f: Vector3) -> Dictionary:
	var most := 34.0 if game.save.oak_ink else 24.0
	var a := at + Vector3.UP * 0.02
	# Walk forward to the edge, then look for the far side.
	var edge := 0.0
	var d := 0.4
	while d < 7.0:
		var h := ray(a + f * d + Vector3.UP * 1.5, a + f * d + Vector3.DOWN * 1.2)
		if h.is_empty() or h.position.y < game.world.sea_level - 0.1: break
		edge = d
		d += 0.35
	var start := a + f * maxf(0.0, edge - 0.5)
	start.y = floor_under(start + Vector3.UP * 1.5, 4.0).y + 0.03
	var end := Vector3.ZERO
	var found := false
	d = 2.5
	while d < most:
		var q := start + f * d
		var h := ray(q + Vector3.UP * 6.5, q + Vector3.DOWN * 7.0)
		if h and h.position.y > game.world.sea_level + 0.12 and absf(h.position.y - start.y) < d * 0.62 and h.normal.y > 0.55:
			end = h.position + f * 0.8 + Vector3.UP * 0.05
			found = true
			break
		d += 0.4
	if edge > 6.0: found = false
	if not found: end = start + f * minf(most, 14.0)
	var length := start.distance_to(end)
	var arch := Shape.profile(strokes)
	var n := int(length / 0.34)
	var root := Node3D.new()
	add_child(root)
	var wood := stuff("weathered_planks", 0.55, Color(1.05, 0.98, 0.9))
	var dark := stuff("old_planks_02", 1.1, Color(0.62, 0.52, 0.44))
	var cord := stuff("hessian_230", 3.0, Color(0.8, 0.68, 0.52))
	var side := f.cross(Vector3.UP).normalized()
	var at_t := func(t: float) -> Vector3:
		var x := t * (arch.size() - 1)
		var i := mini(int(x), arch.size() - 2)
		var h := lerpf(arch[i], arch[i + 1], smoothstep(0.0, 1.0, x - i)) * minf(length, 16.0) * 0.55
		return start.lerp(end, t) + Vector3.UP * (h - 0.35 * sin(t * PI) * clampf(length / 20.0, 0.0, 1.0) * float(h < 0.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = strokes.size() * 91 + n
	var xf := []
	var stringer := [PackedVector3Array(), PackedVector3Array()]
	for i in n + 1:
		var t := i / float(n)
		var p: Vector3 = at_t.call(t)
		var q: Vector3 = at_t.call(minf(1.0, t + 0.02)) - at_t.call(maxf(0.0, t - 0.02))
		var up := side.cross(q.normalized())
		var b := Basis(side, up, -q.normalized()).rotated(up, rng.randf_range(-0.035, 0.035))
		xf.append(Transform3D(b.scaled_local(Vector3(rng.randf_range(0.93, 1.07), 1, rng.randf_range(0.88, 1.0))), p + up * rng.randf_range(-0.012, 0.012) - up * 0.04))
		for k in 2: stringer[k].append(p - up * 0.13 + side * (0.72 if k else -0.72))
	var plank := BoxMesh.new()
	plank.size = Vector3(1.9, 0.055, 0.29)
	Kit.scatter(root, plank, xf, true, 200.0, wood)
	for k in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		Kit.tube(st, stringer[k], 0.075, 6)
		st.generate_normals()
		Kit.add(root, st.commit(), Vector3.ZERO, dark)
		var posts := maxi(2, int(length / 2.6))
		var hang := PackedVector3Array()
		for i in posts + 1:
			var p: Vector3 = at_t.call(i / float(posts)) + side * (0.86 if k else -0.86)
			Kit.beam(root, p + Vector3.DOWN * 0.25, p + Vector3.UP * 0.98, 0.045, dark)
			if i:
				var o: Vector3 = at_t.call((i - 1) / float(posts)) + side * (0.86 if k else -0.86)
				for j in 6: hang.append(o.lerp(p, j / 6.0) + Vector3.UP * (0.92 - 0.55 * (j / 6.0) * (1.0 - j / 6.0)))
		hang.append(at_t.call(1.0) + side * (0.86 if k else -0.86) + Vector3.UP * 0.92)
		var rs := SurfaceTool.new()
		rs.begin(Mesh.PRIMITIVE_TRIANGLES)
		Kit.tube(rs, hang, 0.022, 5)
		rs.generate_normals()
		Kit.add(root, rs.commit(), Vector3.ZERO, cord)
	var body := StaticBody3D.new()
	root.add_child(body)
	var seg := 16
	for i in seg:
		var p: Vector3 = at_t.call(i / float(seg))
		var q: Vector3 = at_t.call((i + 1) / float(seg))
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(1.9, 0.12, p.distance_to(q) + 0.12)
		c.shape = s
		var fw := (q - p).normalized()
		c.transform = Transform3D(Basis(side, side.cross(fw), -fw), (p + q) * 0.5 - Vector3.UP * 0.055)
		body.add_child(c)
	root.set_meta("ends", [start, end])
	arrive(root, [wood, dark, cord], start, length + 3.0, clampf(length * 0.13, 1.4, 3.2))
	game.sound.fx("build")
	keep(root, "span")
	return {"ok": found, "say": "" if found else "It doesn't reach. Stand nearer the edge, facing the far side."}

# ---------------------------------------------------------------- up
func _climb(word: String, strokes: Array, at: Vector3, f: Vector3) -> Dictionary:
	var base := Vector3.ZERO
	var top := Vector3.ZERO
	var d := 0.5
	while d < 9.0:
		var q := at + f * d
		var h := ray(q + Vector3.UP * 15.0, q + Vector3.UP * 0.6)
		if h and h.normal.y > 0.6 and h.position.y - at.y > 1.1:
			top = h.position
			base = at + f * maxf(0.1, d - 0.35)
			break
		d += 0.3
	var found := top != Vector3.ZERO
	if not found:
		base = at + f * 1.4
		top = base + Vector3.UP * 5.0
	base.y = maxf(floor_under(base + Vector3.UP * 1.0 - f * 0.25, 4.0).y, game.world.sea_level - 0.3)
	var foot := base - f * clampf((top.y - base.y) * 0.16, 0.2, 1.3)
	var root := Node3D.new()
	add_child(root)
	var side := f.cross(Vector3.UP).normalized()
	var mats := []
	if word == "stairs":
		var stone := stuff("medieval_blocks_02", 0.55)
		mats = [stone]
		var steps := int((top.y - base.y) / 0.21)
		var run := minf(0.32, 5.0 / maxf(1.0, steps))
		var s0 := base - f * run * steps
		for i in steps:
			var y := (i + 1) * (top.y - base.y) / steps
			Kit.box(root, Vector3.ZERO, Vector3(1.5, 0.22, run + 0.12), stone, true).transform = Transform3D(Basis(side, Vector3.UP, -f), s0 + f * run * (i + 0.5) + Vector3.UP * (y - 0.11))
		arrive(root, mats, s0, steps * 0.4 + 2.0, 1.8)
		root.set_meta("ends", [s0, top])
	else:
		var wood := stuff("old_planks_02", 1.2, Color(0.95, 0.85, 0.72))
		mats = [wood]
		var over := top + (top - foot).normalized() * 0.9
		for k: float in [-0.29, 0.29]: Kit.beam(root, foot + side * k, over + side * k, 0.036, wood)
		var rungs := int(foot.distance_to(over) / 0.31)
		for i in range(1, rungs):
			var p := foot.lerp(over, i / float(rungs))
			Kit.beam(root, p - side * 0.31, p + side * 0.31, 0.021, wood)
		var area := Area3D.new()
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(1.0, 1.2, 1.1)
		c.shape = s
		area.collision_mask = 2
		area.add_child(c)
		root.add_child(area)
		area.global_position = foot + Vector3.UP * 0.8
		area.body_entered.connect(func(b):
			if b == game.player and game.player.mode == Player.WALK:
				game.player.ladder = {"base": foot, "top": top, "out": f}
				game.player.mode = Player.CLIMB
				game.player.grounded = false)
		root.set_meta("ladder", {"base": foot, "top": top, "out": f})
		arrive(root, mats, foot, foot.distance_to(over) + 1.0, 1.5)
	game.sound.fx("build")
	keep(root, "climb")
	return {"ok": found, "say": "" if found else "It leads nowhere in particular. Face something you want to climb."}

# ---------------------------------------------------------------- on the water
func _boat(kind: String, strokes: Array, at: Vector3, f: Vector3) -> Dictionary:
	var spot := Vector3.INF
	for ang: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
		var g := f.rotated(Vector3.UP, ang)
		var d := 1.0
		while d < 10.0:
			var q := at + g * d
			if game.world.land_near(q) < game.world.sea_level - 0.75:
				spot = q + g * 1.2
				f = g
				break
			d += 0.6
		if spot != Vector3.INF: break
	if spot == Vector3.INF:
		_curio(strokes, floor_under(at + f * 2.6 + Vector3.UP * 3.0), f, 0.9, false)
		return {"ok": false, "say": "It needs water. Stand closer to the sea."}
	var root := Node3D.new()
	add_child(root)
	var mats := []
	if kind == "boat":
		var wood := stuff("weathered_planks", 0.9, Color(0.78, 0.66, 0.54))
		var sail := skin(strokes, 0.05)
		Kit.add(root, _hull(), Vector3.ZERO, wood)
		Kit.box(root, Vector3(0, 0.34, 0.25), Vector3(1.05, 0.05, 0.3), wood)
		Kit.box(root, Vector3(0, 0.34, -0.85), Vector3(0.8, 0.05, 0.26), wood)
		Kit.beam(root, Vector3(0, 0.1, -0.95), Vector3(0, 3.75, -0.95), 0.045, wood)
		Kit.beam(root, Vector3(-0.92, 3.52, -0.72), Vector3(0.92, 3.40, -1.24), 0.03, wood)
		Kit.beam(root, Vector3(-0.92, 1.76, -0.72), Vector3(0.92, 1.70, -1.24), 0.03, wood)
		Kit.add(root, _sail(1.8, 1.72), Vector3(0, 2.60, -1.02), sail).rotation = Vector3(0, 0.28, -0.03)
		mats = [wood, sail]
	else:
		var hide := skin(strokes)
		var m := Kit.add(root, Shape.extrude(Shape.outline(strokes), 1.75, 0.3), Vector3(0, 0.12, 0), hide)
		m.rotation = Vector3(-PI / 2, 0, 0)
		mats = [hide]
	root.global_position = Vector3(spot.x, game.world.sea_level, spot.z)
	arrive(root, mats, root.global_position, 6.0, 1.4)
	game.player.global_position = Vector3(spot.x, game.world.sea_level + 0.2, spot.z)
	game.player.rotation.y = atan2(-f.x, -f.z)
	game.player.velocity = Vector3.ZERO
	game.player.board(Player.BOAT, root)
	game.sound.fx("splash")
	return {"ok": true, "say": ""}

func _hull() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 14
	var cols := 9
	for shell in 2:
		var inset := shell * 0.045
		for i in rows + 1:
			var t := i / float(rows)
			var z := lerpf(-1.95, 1.35, t)
			var w := (0.68 - inset) * pow(sin(clampf(t * 0.82 + 0.02, 0.0, 1.0) * PI * 0.72), 0.62)
			var sheer := 0.5 + 0.28 * pow(1.0 - t, 3.0) + 0.08 * t * t
			var keel := -0.12 + 0.34 * pow(maxf(0.0, 1.0 - t * 3.2), 2.0) + inset
			for k in cols + 1:
				var u := k / float(cols) * 2.0 - 1.0
				var x := w * signf(u) * pow(absf(u), 0.75)
				var y := lerpf(keel, sheer, pow(absf(u), 2.4))
				st.set_uv(Vector2(u * 0.95, z))
				st.add_vertex(Vector3(x, y, z))
		var o := shell * (rows + 1) * (cols + 1)
		for i in rows:
			for k in cols:
				var a := o + i * (cols + 1) + k
				var b := a + cols + 1
				for v in ([a, a + 1, b, a + 1, b + 1, b] if shell else [a, b, a + 1, a + 1, b, b + 1]): st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func _sail(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in 9:
		for x in 9:
			var u := x / 8.0
			var v := y / 8.0
			st.set_uv(Vector2(u, 1.0 - v))
			var b := sin(u * PI) * sin(v * PI)
			st.set_color(Color(b, 0, 0))
			st.add_vertex(Vector3((u - 0.5) * w * (0.92 + 0.08 * v), (v - 0.5) * h, -b * 0.36))
	for y in 8:
		for x in 8:
			var a := y * 9 + x
			for i in [a, a + 9, a + 1, a + 1, a + 9, a + 10]: st.add_index(i)
	st.generate_normals()
	return st.commit()

# ---------------------------------------------------------------- in the air
func _balloon(strokes: Array, at: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var cloth := skin(strokes, 0.02)
	var cord := stuff("hessian_230", 3.0, Color(0.7, 0.58, 0.44))
	Kit.add(root, Shape.lathe(strokes, 2.5, 5.6), Vector3(0, 3.7, 0), cloth)
	var b := Kit.scan("wicker_basket_01")
	root.add_child(b)
	var box := AABB()
	for m in Kit.meshes(b): box = box.merge(m.get_aabb())
	var k := 1.7 / maxf(0.05, box.size.x)
	b.scale = Vector3(k, 0.92 / maxf(0.05, box.size.y), k)
	b.position.y = -0.05
	for i in 8:
		var a := TAU * i / 8.0
		var r := 1.0 + 0.0 * i
		Kit.beam(root, Vector3(cos(a) * 0.78 * r, 0.85, sin(a) * 0.62), Vector3(cos(a) * 0.5, 3.86, sin(a) * 0.5), 0.012, cord, false, 5)
	var l := Kit.lamp(root, Vector3(0, 3.0, 0), Color(1.0, 0.6, 0.26), 0.0, 9.0)
	root.set_meta("flame", l)
	arrive(root, [cloth, cord], at, 12.0, 1.8)
	game.player.board(Player.BALLOON, root)
	game.player.air = 0.0
	game.player.velocity = Vector3.UP * 2.5
	game.sound.fx("burner")

func _wings(strokes: Array) -> void:
	var root := Node3D.new()
	add_child(root)
	var cloth := skin(strokes, 0.045)
	var wood := stuff("old_planks_02", 1.4, Color(0.9, 0.78, 0.62))
	var fb := Hand.bounds(strokes)
	var chord := clampf(5.6 * fb.size.y / maxf(1.0, fb.size.x), 1.7, 3.4)
	Kit.add(root, Shape.wings(strokes, 5.6, chord), Vector3(0, 0, -0.35), cloth)
	for k: float in [-1.0, 1.0]:
		Kit.beam(root, Vector3(0, 0.02, -0.75), Vector3(k * 2.65, 0.17, -0.25), 0.026, wood)
		Kit.beam(root, Vector3(0, 0.02, 0.45), Vector3(k * 1.7, 0.2, 0.2), 0.018, wood)
	Kit.beam(root, Vector3(0, 0.03, -1.1), Vector3(0, 0.05, 1.0), 0.026, wood)
	Kit.beam(root, Vector3(-0.42, -0.5, -0.62), Vector3(0.42, -0.5, -0.62), 0.018, wood)
	for k: float in [-1.0, 1.0]: Kit.beam(root, Vector3(k * 0.42, -0.5, -0.62), Vector3(k * 0.2, 0.04, -0.3), 0.012, wood)
	root.global_position = game.player.global_position + Vector3.UP * 2.0
	arrive(root, [cloth, wood], root.global_position, 7.0, 0.9)
	game.player.board(Player.WINGS, root)
	game.player.air = 0.0
	game.player.velocity = game.player.ahead() * 7.0 + Vector3.UP * (9.5 if game.save.heavy else 7.5)
	game.sound.fx("flap")

func _float(word: String, strokes: Array) -> void:
	var p: Player = game.player
	if is_instance_valid(p.brolly): retire(p.brolly)
	var root := Node3D.new()
	p.cam.add_child(root)
	var cloth := skin(strokes, 0.02)
	var wood := stuff("old_planks_02", 1.6, Color(0.6, 0.48, 0.38))
	if word == "feather":
		Kit.add(root, Shape.extrude(Shape.outline(strokes), 0.62, 0.02), Vector3(0.0, 0.75, -0.9), cloth).rotation.x = -1.1
	else:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 6:
			for k in 33:
				var a := TAU * k / 32.0
				var t := i / 5.0
				var scallop := 1.0 - 0.10 * t * absf(sin(a * 4.0))
				st.set_uv(Vector2(0.5 + sin(a) * t * 0.5, 0.5 - cos(a) * t * 0.5))
				st.set_color(Color(t * 0.4, 0, 0))
				st.add_vertex(Vector3(sin(a) * t * 1.05 * scallop, -t * t * 0.36, cos(a) * t * 1.05 * scallop))
		for i in 5:
			for k in 32:
				var a := i * 33 + k
				for v in [a, a + 1, a + 33, a + 1, a + 34, a + 33]: st.add_index(v)
		st.generate_normals()
		Kit.add(root, st.commit(), Vector3(0, 1.06, -0.3), cloth)
		for k in 8:
			var a := TAU * k / 8.0
			Kit.beam(root, Vector3(0, 1.05, -0.3), Vector3(sin(a) * 1.0, 0.72, cos(a) * 1.0 - 0.3), 0.007, wood, false, 4)
		Kit.beam(root, Vector3(0, 1.1, -0.3), Vector3(0.14, -0.45, -0.36), 0.013, wood)
	arrive(root, [cloth, wood], p.cam.global_position, 4.0, 0.9)
	root.set_meta("kind", "float")
	p.brolly = root
	p.float_on = true
	game.sound.fx("flap")

# ---------------------------------------------------------------- light, doors, walls
func _light(word: String, strokes: Array, at: Vector3, f: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	var pos := at + f * 1.6
	var mats := []
	var c := Color(1.0, 0.70, 0.38)
	var up := 1.0
	if word in ["lantern", "candle", "lighthouse"]:
		pos = floor_under(pos + Vector3.UP * 1.2, 5.0)
		root.global_position = pos
		var n := Kit.scan("wooden_lantern_01" if word != "candle" else "brass_candleholders")
		root.add_child(n)
		var box := AABB()
		for m in Kit.meshes(n): box = box.merge(m.get_aabb())
		n.scale = Vector3.ONE * (0.62 / maxf(0.05, box.size.y))
		Kit.add(root, SphereMesh.new(), Vector3(0, 0.26 if word != "candle" else 0.64, 0), Kit.plain(Color(1.0, 0.66, 0.28), 1.0, 0.0, 7.0)).scale = Vector3(0.045, 0.085, 0.045)
		up = 0.7
	else:
		if word in ["moon", "star", "lightning"]: c = Color(0.68, 0.82, 1.0)
		root.global_position = pos + Vector3.UP * 1.9
		var hide := skin(strokes)
		hide.set_shader_parameter("ink_glow", 0.0)
		var m := Kit.add(root, Shape.extrude(Shape.outline(strokes), 0.42, 0.05), Vector3.ZERO, hide)
		m.rotation.y = atan2(f.x, f.z) + PI
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mats.append(hide)
		root.set_meta("hover", root.global_position.y)
		up = 0.0
	var l := Kit.lamp(root, Vector3(0, up, 0), c, 0.0, 13.0 if game.save.sea_ink else 11.0)
	l.distance_fade_enabled = false
	l.shadow_enabled = false
	create_tween().tween_property(l, "light_energy", 3.4, 1.1)
	root.set_meta("light", true)
	arrive(root, mats, root.global_position, 3.0, 1.0)
	game.sound.fx("match")
	keep(root, "light", 9)

func _door(strokes: Array, at: Vector3, f: Vector3) -> Dictionary:
	var out: Variant = game.world.door_exit(at, f)
	var root := Node3D.new()
	add_child(root)
	var spots := [at + f * 2.4]
	if out != null: spots.append(out)
	for i in spots.size():
		var n := Node3D.new()
		root.add_child(n)
		n.global_position = floor_under(spots[i] + Vector3.UP * 1.5, 5.0)
		n.rotation.y = atan2(f.x, f.z)
		var d := Kit.scan("large_castle_door")
		n.add_child(d)
		var stone := stuff("medieval_blocks_02", 0.8)
		for k: float in [-1.0, 1.0]: Kit.box(n, Vector3(k * 1.22, 1.5, 0), Vector3(0.4, 3.0, 0.5), stone, true)
		Kit.box(n, Vector3(0, 3.15, 0), Vector3(2.84, 0.34, 0.55), stone, true)
		var hide := skin(strokes)
		var m := Kit.add(n, Shape.extrude(Shape.outline(strokes), 0.4, 0.03), Vector3(0, 2.0, 0.24 * (1 if i else -1)), hide)
		m.rotation.y = 0.0 if i else PI
		arrive(n, [stone, hide], n.global_position, 5.0, 1.4)
		if i == 0 and out != null:
			var area := Area3D.new()
			var c := CollisionShape3D.new()
			var s := BoxShape3D.new()
			s.size = Vector3(1.9, 2.4, 0.9)
			c.shape = s
			c.position.y = 1.2
			area.collision_mask = 2
			area.add_child(c)
			n.add_child(area)
			area.body_entered.connect(func(b):
				if b == game.player: game.through_door(out + f * 1.4, atan2(-f.x, -f.z)))
	game.sound.fx("build")
	keep(root, "door")
	return {"ok": out != null, "say": "" if out != null else "It opens on a wall. Try facing where you want to be."}

func _spring(strokes: Array, at: Vector3, f: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = floor_under(at + f * 1.9 + Vector3.UP * 1.5, 5.0)
	var hide := skin(strokes)
	var cap := Kit.add(root, Shape.lathe([PackedVector2Array([Vector2(0, 40), Vector2(20, 10), Vector2(50, 0), Vector2(80, 10), Vector2(100, 40), Vector2(0, 40)])], 1.0, 0.7), Vector3(0, 0.45, 0), hide)
	Kit.pole(root, Vector3(0, 0.3, 0), 0.24, 0.32, 0.6, hide)
	var area := Area3D.new()
	var c := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 1.05
	s.height = 1.3
	c.shape = s
	c.position.y = 0.65
	area.collision_mask = 2
	area.add_child(c)
	root.add_child(area)
	area.body_entered.connect(func(b):
		if b == game.player:
			game.player.velocity = Vector3(0, 15.5, 0) + game.player.ahead() * 3.0
			game.player.grounded = false
			game.player.air = 0.3
			game.sound.fx("boing")
			var t := create_tween()
			t.tween_property(cap, "scale", Vector3(1.2, 0.6, 1.2), 0.07)
			t.tween_property(cap, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))
	arrive(root, [hide], root.global_position, 3.0, 1.0)
	keep(root, "spring")

func _wall(word: String, strokes: Array, at: Vector3, f: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	var g := floor_under(at + f * 2.0 + Vector3.UP * 1.5, 5.0)
	root.global_position = g
	root.rotation.y = atan2(f.x, f.z)
	var stone := stuff("old_planks_02" if word == "fence" else "medieval_blocks_02", 0.45)
	var p := Shape.outline(strokes)
	var lo := INF
	for v in p: lo = minf(lo, v.y)
	Kit.add(root, Shape.extrude(p, 1.85, 0.55), Vector3(0, -lo * 1.85 - 0.12, 0), stone, true)
	arrive(root, [stone], g, 5.0, 0.8)
	root.set_meta("shelter", true)
	game.sound.fx("build")
	keep(root, "wall")

func _curio(strokes: Array, at: Vector3, f: Vector3, size: float, floats: bool) -> void:
	var root := Node3D.new()
	add_child(root)
	var hide := skin(strokes, 0.02)
	var p := Shape.outline(strokes)
	var lo := INF
	for v in p: lo = minf(lo, v.y)
	Kit.add(root, Shape.extrude(p, size, 0.05), Vector3(0, 0.0 if floats else -lo * size, 0), hide)
	root.global_position = at
	root.rotation.y = atan2(f.x, f.z) + PI
	if floats: root.set_meta("hover", at.y)
	arrive(root, [hide], at, 3.0, 1.2)
	keep(root, "key" if floats else "curio")
