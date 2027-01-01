class_name BossArchivist extends Boss
## The Archivist: a tower of everything Poirix tore out, with a face that was never given a mouth.
var body := Node3D.new()
var head := Node3D.new()
var arms := []
var leaves: MultiMeshInstance3D
var leaf_at := []
var bow := 0.0
var want_bow := 0.0
var reach_ := [0.0, 0.0]
var want_reach := [0.0, 0.0]
var whirl := 1.0
var want_whirl := 1.0
var face: Array[MeshInstance3D] = []
var speak := 0.0
var halo := OmniLight3D.new()

func build() -> void:
	title = "The Archivist"
	plate = load("res://art/journal/archivist.webp") if ResourceLoader.exists("res://art/journal/archivist.webp") else null
	sittings = [
		{"name": "the archivist's upper lip", "ghost": OldHand.upper_lip(), "note": "It was to remember everything I threw away. I thought it better that it couldn't tell."},
		{"name": "the archivist's lower lip", "ghost": OldHand.lower_lip(), "note": "I told myself a mouth was difficult. Mouths are not difficult."},
		{"name": "the archivist's mouth", "ghost": OldHand.between(), "note": "A little open. As though about to say something."}]
	add_child(body)
	var cloth := Kit.surface("hessian_230", 0.6, Color(0.30, 0.25, 0.22))
	# A skirt of shelves and stacked books, narrowing to the shoulders.
	for ring in 7:
		var r := lerpf(2.5, 0.75, ring / 6.0)
		var n := int(lerpf(9, 4, ring / 6.0))
		for i in n:
			var a := TAU * i / n + ring * 0.37
			var b := rock("book_encyclopedia_set_01", body, Vector3(sin(a) * r, 0.45 + ring * 0.82, cos(a) * r), Vector3(lerpf(1.9, 1.05, ring / 6.0), 0.80, 0.62), Vector3(randf_range(-0.06, 0.06), a, randf_range(-0.05, 0.05)))
			b.name = "Stack"
	var core := Kit.pole(body, Vector3(0, 2.9, 0), 0.55, 2.3, 5.8, Kit.plain(Color(0.03, 0.025, 0.02), 1.0))
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mantle := Shape.lathe([PackedVector2Array([Vector2(10, 100), Vector2(25, 30), Vector2(50, 0), Vector2(75, 30), Vector2(90, 100), Vector2(10, 100)])], 1.75, 1.5)
	Kit.add(body, mantle, Vector3(0, 5.35, 0), cloth)
	head.position = Vector3(0, 6.35, 0.12)
	body.add_child(head)
	var bust := rock("marble_bust_01", head, Vector3(0, 0.95, 0), Vector3(1.75, 2.7, 1.55))
	for m in Kit.meshes(bust):
		face.append(m)
		m.material_override = _marble(m)
	for i in 7:
		var a := TAU * i / 7.0
		var c := Vector3(sin(a) * 0.62, 2.25 + 0.05 * cos(i * 3.0), cos(a) * 0.62 - 0.1)
		Kit.pole(head, c, 0.045, 0.055, 0.42, Kit.plain(Color(0.86, 0.80, 0.66), 0.6))
		Kit.add(head, SphereMesh.new(), c + Vector3(0, 0.3, 0), Kit.plain(Color(1.0, 0.68, 0.30), 1.0, 0.0, 9.0)).scale = Vector3(0.05, 0.11, 0.05)
	halo.position = Vector3(0, 9.0, 2.0)
	halo.light_color = Color(1.0, 0.66, 0.34)
	halo.omni_range = 16.0
	halo.light_energy = 2.4
	body.add_child(halo)
	var low := Kit.lamp(body, Vector3(0, 2.6, 4.2), Color(1.0, 0.62, 0.32), 2.2, 9.0)
	low.distance_fade_enabled = false
	for k: float in [-1.0, 1.0]:
		var a := Node3D.new()
		body.add_child(a)
		a.position = Vector3(1.35 * k, 5.9, 0.2)
		var sleeve := Shape.lathe([PackedVector2Array([Vector2(20, 100), Vector2(35, 40), Vector2(50, 0), Vector2(65, 40), Vector2(80, 100), Vector2(20, 100)])], 0.62, 2.9)
		var s := Kit.add(a, sleeve, Vector3(0, 0, 2.6), cloth)
		s.rotation.x = -PI / 2
		var f := Node3D.new()
		a.add_child(f)
		f.position = Vector3(0, 0, 2.5)
		var bone := Kit.surface("weathered_planks", 0.7, Color(0.85, 0.78, 0.66))
		for j in 5:
			var t2 := (j - 2) * 0.26
			var knuckle := Vector3(sin(t2) * 0.8, 0.0, cos(t2) * 0.9)
			Kit.beam(f, Vector3(sin(t2) * 0.15, 0, 0), knuckle, 0.05, bone)
			Kit.beam(f, knuckle, knuckle + Vector3(sin(t2) * 0.5, -0.55, 0.75), 0.036, bone)
		arms.append([a, f])
	var page := PlaneMesh.new()
	page.size = Vector2(0.34, 0.46)
	page.subdivide_depth = 2
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = page
	mm.instance_count = 170
	leaves = MultiMeshInstance3D.new()
	leaves.multimesh = mm
	leaves.material_override = Kit.shader("leafage", {"page": load("res://art/tex/vellum.jpg")})
	leaves.custom_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 18, 28))
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaves)
	for i in 170: leaf_at.append([randf() * TAU, randf_range(3.2, 10.5), randf_range(0.4, 11.0), randf_range(0.25, 0.8), randf() * TAU])

func _marble(m: MeshInstance3D) -> ShaderMaterial:
	var src := m.mesh.surface_get_material(0) as BaseMaterial3D
	var b := m.get_aabb()
	return Kit.shader("marble", {"skin": src.albedo_texture if src else null, "bumps": src.normal_texture if src else null, "low": b.position, "size": b.size, "rubbed": 1.0, "whole": 0.0})

func animate(dt: float) -> void:
	bow = lerpf(bow, want_bow, minf(1.0, dt * 1.5))
	whirl = lerpf(whirl, want_whirl, minf(1.0, dt * 1.2))
	speak = move_toward(speak, 0.0, dt * 0.4)
	body.rotation = Vector3(bow * 0.30, 0, sin(clock * 0.5) * 0.02)
	body.position.y = sin(clock * 0.8) * 0.12 + 0.1
	var p: Vector3 = game.view().global_position
	rotation.y = lerp_angle(rotation.y, atan2(p.x - global_position.x, p.z - global_position.z), dt * 1.3)
	head.rotation = Vector3(bow * 0.42 + sin(clock * 0.9) * 0.03, sin(clock * 0.6) * 0.05, sin(clock * 0.45) * 0.09)
	for k in 2:
		reach_[k] = lerpf(reach_[k], want_reach[k], minf(1.0, dt * 3.2))
		var s := -1.0 if k == 0 else 1.0
		(arms[k][0] as Node3D).rotation = Vector3(0.75 - reach_[k] * 1.35 + bow * 0.4 + sin(clock * 0.8 + k * 2.0) * 0.06, s * (0.45 - reach_[k] * 0.25), 0)
	halo.light_energy = 2.2 + sin(clock * 11.0) * 0.12 + sin(clock * 7.3) * 0.15
	var mm := leaves.multimesh
	for i in leaf_at.size():
		var l: Array = leaf_at[i]
		l[0] += dt * l[3] * whirl
		var y: float = l[2] + sin(clock * 0.7 + l[4]) * 0.7
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(clock * l[3] * whirl * 1.6 + l[4], l[0], l[4] + clock * 0.4)), Vector3(sin(l[0]) * l[1], y, cos(l[0]) * l[1])))

func erase() -> void:
	want_reach = [1.0, 1.0]
	want_whirl = 5.0
	game.sound.at("whisper", global_position + Vector3.UP * 7.0, 3.0, 100.0)
	await world.pause(1.0)
	for i in 3 + done_ * 2:
		if not world.alive: return
		var p: Vector3 = game.player.global_position
		var at: Vector3 = p + (Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)) if i % 2 else game.player.velocity * 0.5)
		at.y = world.floor_y
		mark(at, 2.2, 1.45, func(hit: bool):
			game.sound.at("erase", at, 0.0, 60.0)
			world.rub(at, 2.4)
			if hit: game.player.hurt(26.0, at), Color(0.93, 0.92, 0.88))
		await world.pause(0.62)
	await world.pause(1.5)
	want_reach = [0.0, 0.0]
	want_whirl = 1.0

func snuff() -> void:
	want_reach = [0.0, 1.0]
	want_whirl = 3.0
	game.sound.at("breath", global_position + Vector3.UP * 7.0, 4.0, 100.0)
	await world.pause(1.4)
	world.snuff()
	game.player.shake = 0.4
	await world.pause(0.6)
	pulse(Vector3(global_position.x, world.floor_y, global_position.z), 9.0, 26.0, 24.0, 3.0)
	await world.pause(2.6)
	want_reach = [0.0, 0.0]
	want_whirl = 1.0

func attack(n: int) -> void:
	if n % 2 == 0: await erase()
	else: await snuff()

func on_blocked() -> void: game.sound.fx("page", -4.0)

func kneel(on: bool) -> void:
	want_bow = 1.0 if on else 0.0
	want_whirl = 0.12 if on else 1.0

func gain(part: int) -> void:
	game.sound.fx("gain", -3.0)
	var a := 1.0 - (part - 1) / 3.0
	var b := 1.0 - part / 3.0
	for m in face: create_tween().tween_method(func(k: float): (m.material_override as ShaderMaterial).set_shader_parameter("rubbed", k), a, b, 1.8)
	await world.pause(1.9)
