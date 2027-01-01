class_name BossHeron extends Boss
## The Heron: wreckage, driftwood and feathers on a rock in the wind, with one wing and a grievance.
var body := Node3D.new()
var neck := []
var head := Node3D.new()
var wings := [Node3D.new(), Node3D.new()]    # right is his, left is yours
var spread := 0.35
var want_spread := 0.35
var beat := 0.0
var crouch := 0.0
var want_crouch := 0.0
var strike := 0.0
var want_strike := 0.0
var aim := Vector3.ZERO
var blow := 0.0
var bones: Array = []
var quills: Array = []
var tips: Array = []
var dust: GPUParticles3D

func build() -> void:
	title = "The Heron"
	plate = load("res://art/journal/heron.webp") if ResourceLoader.exists("res://art/journal/heron.webp") else null
	sittings = [
		{"name": "the heron's bone", "ghost": OldHand.bone(), "note": "One long line, shoulder to tip. I practised it on the back of a bill."},
		{"name": "the heron's quills", "ghost": OldHand.quills(), "note": "Then the quills, hanging from it like washing. Somebody knocked, and I went to the door.", "enough": 0.62},
		{"name": "the heron's wing", "ghost": OldHand.tips(), "note": "And the edge, where it meets the air. It needn't match the other."}]
	add_child(body)
	body.position.y = 5.6
	var bleached := Kit.surface("weathered_planks", 0.5, Color(0.75, 0.74, 0.74))
	var plume := Kit.shader("feather", {"plume": load("res://art/tex/plume.webp")})
	var dark := Kit.shader("feather", {"plume": load("res://art/tex/plume.webp"), "tint": Color(0.16, 0.18, 0.24)})
	# A ribcage of driftwood with a coat of feathers over it.
	rock("dead_tree_trunk_02", body, Vector3(0, 0.1, 0.2), Vector3(1.5, 1.4, 5.2), Vector3(0.0, PI / 2, 0.0))
	rock("dead_tree_trunk", body, Vector3(0, 0.3, -0.4), Vector3(4.6, 1.2, 1.1), Vector3(0.0, 0.9, 0.12))
	for i in 150:
		var a := randf() * TAU
		var z := randf_range(-2.6, 2.1)
		var r := 1.15 * sqrt(maxf(0.05, 1.0 - pow(z / 3.0, 2.0)))
		var p := Vector3(cos(a) * r * 0.9, sin(a) * r, z)
		var n := Vector3(cos(a), sin(a), -0.2).normalized()
		_feather(body, p, (Vector3(0, -0.35, -1.0) + n * 0.28).normalized(), n, randf_range(1.0, 1.7), 0.34, plume if randf() > 0.25 else dark)
	for i in 11: _feather(body, Vector3((i - 5) * 0.14, 0.1, -2.4), Vector3((i - 5) * 0.09, -0.12, -1.0).normalized(), Vector3.UP, 2.7, 0.42, dark)
	var pale := Kit.shader("feather", {"plume": load("res://art/tex/plume.webp"), "tint": Color(0.92, 0.90, 0.86)})
	var skin := Kit.plain(Color(0.085, 0.095, 0.125), 0.9)
	# Neck: a chain that can be folded or flung.
	var p := Vector3(0, 0.6, 1.9)
	var on: Node3D = body
	for i in 7:
		var j := Node3D.new()
		on.add_child(j)
		j.position = p if i == 0 else Vector3(0, 0, 0.86)
		neck.append(j)
		var th := lerpf(0.5, 0.26, i / 6.0)
		rock("dead_tree_trunk", j, Vector3(0, 0, 0.43), Vector3(th, th, 1.0) * 0.8, Vector3(0, PI / 2, 0))
		Kit.add(j, SphereMesh.new(), Vector3.ZERO, skin).scale = Vector3.ONE * th * 0.86
		var sleeve := Kit.pole(j, Vector3(0, 0, 0.43), th * 0.36, th * 0.43, 0.92, skin, false, 12)
		sleeve.rotation.x = PI / 2
		for r in 3:
			for k in 12:
				var a := TAU * (k + r * 0.5) / 12.0 + i
				var n := Vector3(cos(a), sin(a), 0)
				# Pale down the front of the throat, with a broken dark stripe.
				var m := pale if sin(a) < -0.35 else plume
				if sin(a) < -0.82 and (k + i) % 2: m = dark
				_feather(j, n * th * 0.42 + Vector3(0, 0, 0.18 + r * 0.29), (Vector3(0, 0, -1) + n * 0.17).normalized(), n, 0.72, 0.22, m)
		on = j
	on.add_child(head)
	head.position = Vector3(0, 0, 0.86)
	var skull := Kit.add(head, SphereMesh.new(), Vector3(0, 0.05, 0.22), skin)
	skull.scale = Vector3(0.52, 0.56, 1.20)
	var horn := StandardMaterial3D.new()
	horn.vertex_color_use_as_albedo = true
	horn.roughness = 0.34
	horn.normal_enabled = false
	for k: float in [1.0, -1.0]: Kit.add(head, _bill(k), Vector3(0, 0.0, 0), horn)
	var glass := Kit.shader("birdeye")
	for k: float in [-1.0, 1.0]:
		var e := Kit.add(head, SphereMesh.new(), Vector3(0.212 * k, 0.12, 0.50), glass)
		e.scale = Vector3.ONE * 0.17
		e.rotation = Vector3(-0.10, k * 1.12, 0)
		var lid := Kit.add(head, SphereMesh.new(), Vector3(0.196 * k, 0.135, 0.485), skin)
		lid.scale = Vector3(0.10, 0.215, 0.225)
		lid.rotation.y = k * 0.30
	# The head: small feathers laid like slates, dark over the eye and white on the cheek.
	for r in 9:
		var t := r / 8.0
		var z := lerpf(0.74, -0.32, t)
		var w := sqrt(maxf(0.02, 1.0 - pow((z - 0.22) / 0.62, 2.0)))
		for k in 16:
			var a := TAU * (k + 0.5 * (r % 2)) / 16.0
			var n := Vector3(cos(a), sin(a), 0)
			var at := Vector3(cos(a) * 0.262 * w, 0.05 + sin(a) * 0.282 * w, z)
			if absf(at.y - 0.13) < 0.085 and z > 0.36 and z < 0.66 and absf(cos(a)) > 0.6: continue
			var m := pale if sin(a) < 0.18 or sin(a) > 0.93 else dark
			_feather(head, at, (Vector3(0, 0.02, -1) + n * 0.12).normalized(), n, 0.34, 0.125, m)
	for i in 5: _feather(head, Vector3((i - 2) * 0.05, 0.27, -0.05), Vector3((i - 2) * 0.10, 0.10 + 0.05 * (i % 2), -1.0).normalized(), Vector3.UP, 2.1 - 0.3 * absf(i - 2.0), 0.17, dark)
	for k: float in [-1.0, 1.0]:
		Kit.beam(self, Vector3(0.55 * k, 5.2, 0.1), Vector3(0.75 * k, 2.6, -0.6), 0.14, bleached)
		Kit.beam(self, Vector3(0.75 * k, 2.6, -0.6), Vector3(0.65 * k, 0.1, 0.2), 0.11, bleached)
		for t2: float in [-0.7, 0.0, 0.7]: Kit.beam(self, Vector3(0.65 * k, 0.12, 0.2), Vector3(0.65 * k + sin(t2) * 1.2, 0.02, 0.2 + cos(t2) * 1.2), 0.06, bleached)
		Kit.beam(self, Vector3(0.65 * k, 0.12, 0.2), Vector3(0.65 * k, 0.03, -0.7), 0.06, bleached)
	for k in 2: _wing(k, 1.0 if k == 0 else -1.0, bleached, plume, dark)
	_sow()
	dust = GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(9, 4, 2)
	pm.direction = Vector3(0, 0.05, 1)
	pm.spread = 8.0
	pm.initial_velocity_min = 16.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	pm.scale_max = 1.4
	dust.process_material = pm
	dust.amount = 160
	dust.lifetime = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 1.1)
	q.orientation = PlaneMesh.FACE_Y
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(0.85, 0.88, 0.92, 0.22)
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = dm
	dust.draw_pass_1 = q
	dust.position = Vector3(0, 3, 4)
	dust.emitting = false
	dust.visibility_aabb = AABB(Vector3(-20, -10, -5), Vector3(40, 20, 60))
	add_child(dust)

var _fm: PlaneMesh
func _feather(on: Node3D, at: Vector3, along: Vector3, out: Vector3, long: float, wide: float, m: Material) -> void:
	if _fm == null:
		_fm = PlaneMesh.new()
		_fm.orientation = PlaneMesh.FACE_Z
		_fm.size = Vector2.ONE
		_fm.subdivide_depth = 3
		_fm.center_offset = Vector3(0, -0.5, 0)
	var y := -along
	var z := (out - y * out.dot(y)).normalized()
	if z.length() < 0.5: z = y.cross(Vector3.RIGHT).normalized()
	var x := y.cross(z)
	var key := [on, m]
	if not _batch.has(key): _batch[key] = []
	_batch[key].append(Transform3D(Basis(x * wide, y * long, z), at))

var _batch := {}
## Hundreds of feathers, a few dozen draws.
func _sow() -> void:
	for key: Array in _batch:
		var l: Array = _batch[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _fm
		mm.instance_count = l.size()
		for i in l.size(): mm.set_instance_transform(i, l[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = key[1]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(key[0] as Node3D).add_child(n)
	_batch.clear()

## Half a bill: a long horn blade, yellow at the root and dark at the tip.
func _bill(up: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 22
	var sides := 14
	for i in rows + 1:
		var t := i / float(rows)
		var w := 0.165 * pow(1.0 - t, 0.72) * (1.0 if up > 0.0 else 0.86) + 0.006
		var h := (0.19 if up > 0.0 else 0.12) * pow(1.0 - t, 0.80) + 0.006
		for k in sides + 1:
			var a := PI * k / sides
			var ridge := 1.0 + 0.10 * pow(sin(a), 8.0)
			st.set_color(Color(0.80, 0.56, 0.20).lerp(Color(0.10, 0.085, 0.07), smoothstep(0.25, 0.95, t + 0.16 * sin(a) * up + 0.03 * sin(t * 60.0 + a * 3.0))))
			st.set_uv(Vector2(k / float(sides), t * 4.0))
			st.add_vertex(Vector3(cos(a) * w, sin(a) * h * up * ridge - 0.10 * t * t * (1.0 if up > 0.0 else 0.8) + 0.012 * up, 0.62 + t * 2.35))
	for i in rows:
		for k in sides:
			var a := i * (sides + 1) + k
			var b := a + sides + 1
			for v in ([a, b, a + 1, a + 1, b, b + 1] if up < 0.0 else [a, a + 1, b, a + 1, b + 1, b]): st.add_index(v)
	st.generate_normals()
	return st.commit()

func _wing(i: int, k: float, bone: Material, plume: Material, dark: Material) -> void:
	var w: Node3D = wings[i]
	body.add_child(w)
	w.position = Vector3(0.75 * k, 0.75, 0.7)
	var b := bone
	var f1 := plume
	var f2 := dark
	if i == 1:
		b = Kit.shader("made", {"skin": Kit.tex("weathered_planks"), "bumps": Kit.tex("weathered_planks", "nor"), "arm": Kit.tex("weathered_planks", "arm"), "scale": 0.6, "tint": Color(0.95, 0.92, 0.85), "reach": 0.0})
		f1 = Kit.shader("feather", {"plume": load("res://art/tex/plume.webp"), "grow": 0.0, "tint": Color(0.86, 0.80, 0.68)})
		f2 = Kit.shader("feather", {"plume": load("res://art/tex/plume.webp"), "grow": 0.0, "tint": Color(0.60, 0.48, 0.36)})
		bones.append(b)
		quills.append(f1)
		tips.append(f2)
	var pts := [Vector3.ZERO, Vector3(1.5 * k, 0.9, -0.2), Vector3(3.3 * k, 0.75, 0.45), Vector3(5.6 * k, 0.2, -0.2)]
	for j in 3: Kit.beam(w, pts[j], pts[j + 1], 0.15 - j * 0.035, b)
	for j in 26:
		var t2 := j / 25.0
		var s := t2 * 3.0
		var a: Vector3 = pts[mini(int(s), 2)].lerp(pts[mini(int(s), 2) + 1], s - int(minf(s, 2.0)))
		var fan := lerpf(0.05, 0.95, t2 * t2)
		_feather(w, a, Vector3(k * fan, -0.10, -1.0).normalized(), Vector3.UP, lerpf(2.3, 3.6, sin(t2 * 2.2)), 0.55, f2 if j % 2 or t2 > 0.7 else f1)
		_feather(w, a + Vector3(0, 0.08, 0.05), Vector3(k * fan * 0.8, 0.02, -1.0).normalized(), Vector3.UP, 1.5, 0.42, f1)
		_feather(w, a + Vector3(0, 0.13, 0.12), Vector3(k * fan * 0.6, 0.06, -1.0).normalized(), Vector3.UP, 0.8, 0.34, f1)

func animate(dt: float) -> void:
	spread = lerpf(spread, want_spread, minf(1.0, dt * 3.0))
	crouch = lerpf(crouch, want_crouch, minf(1.0, dt * 1.8))
	strike = lerpf(strike, want_strike, minf(1.0, dt * (16.0 if want_strike > strike else 2.4)))
	beat += dt * (2.0 + blow * 9.0)
	body.position.y = 5.6 - crouch * 2.6 + sin(clock * 1.3) * 0.08
	body.rotation.x = -0.28 + crouch * 0.12 + strike * 0.35
	var limp := 0.14 if done_ == 0 else 0.0
	body.rotation.z = sin(clock * 0.9) * 0.03 + limp
	for i in 2:
		var k := 1.0 if i == 0 else -1.0
		var s := spread if (i == 0 or done_ > 0) else 0.15
		(wings[i] as Node3D).rotation = Vector3(0.1 * s, k * lerpf(1.25, 0.05, s), k * (lerpf(-0.35, 0.18, s) + sin(beat) * 0.55 * blow))
	var p: Vector3 = game.view().global_position
	if stage != "calm" or game.playing:
		var want := atan2(p.x - global_position.x, p.z - global_position.z)
		if stage != "still": rotation.y = lerp_angle(rotation.y, want, dt * 1.2)
	# The neck: an S at rest, a spear when it strikes.
	var bends := [-1.05, 0.62, 0.55, 0.42, 0.30, 0.15, 0.05]
	var spear := [0.55, 0.12, 0.08, 0.05, 0.0, 0.0, 0.0]
	var droop := [0.1, 0.35, 0.32, 0.25, 0.15, 0.1, 0.1]
	for i in 7:
		var b: float = lerpf(lerpf(bends[i], droop[i], crouch), spear[i], strike)
		(neck[i] as Node3D).rotation = Vector3(b + sin(clock * 1.1 + i * 0.6) * 0.02, sin(clock * 0.7 + i * 0.5) * 0.03, 0)
	# It looks at you the way birds do: with one eye, and then, thoughtfully, with the other.
	var side := sin(clock * 0.42)
	side = signf(side) * smoothstep(0.0, 0.35, absf(side)) * 0.95 * (1.0 - strike)
	head.rotation = Vector3(lerpf(lerpf(-0.48, -0.7, crouch), 0.1, strike) + sin(clock * 1.7) * 0.03, side, 0)

func gale() -> void:
	game.sound.at("cry_heron", global_position + Vector3.UP * 8.0, 4.0, 140.0)
	want_spread = 1.0
	if done_ == 0 and retries == 0: game.director.aside("j9", 0.3)
	await world.pause(1.7)
	blow = 1.0
	dust.emitting = true
	game.sound.at("gust", global_position, 6.0, 140.0)
	var e := 0.0
	while e < 3.6 and world.alive and not game.quick:
		await get_tree().process_frame
		if not game.playing: continue
		e += get_process_delta_time()
		var pl: Player = game.player
		var d := (pl.global_position - global_position) * Vector3(1, 0, 1)
		var hid := sheltered(global_position)
		world.gust = Vector3.ZERO if hid else d.normalized() * (15.0 + done_ * 1.5)
		pl.shake = maxf(pl.shake, 0.12 if hid else 0.32)
	world.gust = Vector3.ZERO
	blow = 0.0
	dust.emitting = false
	want_spread = 0.35

func stab() -> void:
	for i in 1 + done_:
		if not world.alive: return
		aim = game.player.global_position
		aim.y = world.land_near(aim) if world.land_near(aim) > 0.5 else aim.y
		var spot := aim
		mark(spot, 1.9, 1.25, func(hit: bool):
			want_strike = 1.0
			game.player.shake = 0.7
			game.sound.at("slam", spot, 2.0, 80.0)
			if hit: game.player.hurt(30.0, spot))
		await world.pause(1.55)
		want_strike = 0.0
		await world.pause(0.55)

func attack(n: int) -> void:
	if n % 2 == 0: await gale()
	else: await stab()

func kneel(on: bool) -> void:
	want_crouch = 1.0 if on else 0.0
	want_spread = 0.75 if on else 0.35

func on_blocked() -> void: pass

func gain(part: int) -> void:
	game.sound.fx("gain", -3.0)
	want_spread = 0.95
	var c := wings[1].global_position as Vector3
	if part == 1:
		for m: ShaderMaterial in bones:
			m.set_shader_parameter("from_point", c)
			create_tween().tween_method(func(k: float): m.set_shader_parameter("reach", k), 0.0, 9.0, 1.8)
	else:
		for m: ShaderMaterial in (quills if part == 2 else tips): create_tween().tween_method(func(k: float): m.set_shader_parameter("grow", k), 0.0, 1.05, 1.8)
	await world.pause(2.0)
	for m: ShaderMaterial in bones: m.set_shader_parameter("reach", 1000.0)
	want_spread = 0.35
