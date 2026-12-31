class_name BossKeeper extends Boss
## The Tide Keeper: a harbour's worth of rock that was meant to watch over the boats, and was never given an eye.
var body := Node3D.new()
var head := Node3D.new()
var arms := []
var lid: Node3D
var ball := MeshInstance3D.new()
var beam := SpotLight3D.new()
var glow := OmniLight3D.new()
var rise := 0.0              # 0 under the sea, 1 standing
var want_rise := 0.0
var bend := 0.0
var want_bend := 0.0
var lift := [0.0, 0.0]
var want_lift := [0.0, 0.0]
var listen := 0.0
var turn := 0.0
var wet: StandardMaterial3D
var sea_mat: ShaderMaterial
var weed := []

func build() -> void:
	title = "The Tide Keeper"
	plate = load("res://art/journal/keeper.webp") if ResourceLoader.exists("res://art/journal/keeper.webp") else null
	sittings = [
		{"name": "the keeper's lid", "ghost": OldHand.lid(), "note": "I drew the shoulders, and the hands, and the weed in its beard. Then I came to the eye.", "coach": "j4"},
		{"name": "the keeper's iris", "ghost": OldHand.iris(), "note": "Round, I thought. As a lamp is round. I had the compasses in my hand."},
		{"name": "the keeper's eye", "ghost": OldHand.pupil(), "note": "And a light in it. So it could find them in the dark.", "enough": 0.66}]
	wet = StandardMaterial3D.new()
	wet.resource_name = "wet"
	wet.albedo_color = Color(0.60, 0.64, 0.62)
	add_child(body)
	# Shoulders and chest: one cliff, and boulders grown into it.
	rock("namaqualand_cliff_01", body, Vector3(0, 3.0, 0), Vector3(9.5, 7.5, 5.5), Vector3.ZERO, wet)
	rock("boulder_01", body, Vector3(-4.2, 5.4, 0.2), Vector3(4.4, 3.6, 4.2), Vector3(0.3, 1.1, 0.2), wet)
	rock("boulder_01", body, Vector3(4.4, 5.2, 0.1), Vector3(4.6, 3.8, 4.4), Vector3(0.1, 4.0, -0.3), wet)
	rock("namaqualand_boulder_02", body, Vector3(0, 6.2, -0.6), Vector3(6.4, 2.6, 3.8), Vector3(0, 0.4, 0), wet)
	# A ship it has been carrying about without knowing.
	var ship := rock("dutch_ship_medium", body, Vector3(5.2, 8.2, -1.4), Vector3(2.4, 8.2, 8.0), Vector3(0.5, 0.7, -0.75), wet)
	ship.name = "Wreck"
	head.position = Vector3(0, 8.4, 0.9)
	body.add_child(head)
	rock("boulder_01", head, Vector3(0, 0.75, -0.25), Vector3(4.6, 4.7, 4.0), Vector3(0.0, 2.2, 0.0), wet)
	rock("boulder_01", head, Vector3(0, 2.15, 1.05), Vector3(3.9, 1.5, 2.3), Vector3(0.35, 0.5, 0.05), wet)
	rock("boulder_01", head, Vector3(-1.0, 2.95, -0.2), Vector3(2.0, 1.1, 2.2), Vector3(0.1, 1.9, 0.2), wet)
	rock("boulder_01", head, Vector3(-1.5, -0.2, 1.0), Vector3(1.7, 2.0, 1.7), Vector3(0.0, 0.6, 0.3), wet)
	rock("boulder_01", head, Vector3(1.5, -0.25, 1.0), Vector3(1.7, 2.0, 1.7), Vector3(0.0, 3.4, -0.3), wet)
	rock("boulder_01", head, Vector3(0, -1.05, 1.0), Vector3(2.5, 1.5, 2.0), Vector3(0.2, 0.9, 0.0), wet)
	var hole := Kit.add(head, SphereMesh.new(), Vector3(0, 1.05, 1.30), Kit.plain(Color(0.010, 0.010, 0.012), 0.3))
	hole.scale = Vector3(2.6, 1.9, 0.9)
	lid = rock("namaqualand_boulder_05", head, Vector3(0, 1.02, 1.62), Vector3(2.45, 1.70, 0.95), Vector3(0.0, 0.0, 0.0), wet)
	ball.mesh = SphereMesh.new()
	ball.scale = Vector3(1.75, 1.65, 1.35)
	ball.position = Vector3(0, 1.05, 1.42)
	ball.material_override = Kit.shader("eye", {"open": 0.0})
	head.add_child(ball)
	ball.hide()
	beam.position = Vector3(0, 1.12, 2.3)
	beam.rotation.y = PI
	beam.light_color = Color(1.0, 0.86, 0.6)
	beam.spot_range = 70.0
	beam.spot_angle = 16.0
	beam.light_energy = 0.0
	head.add_child(beam)
	glow.position = Vector3(0, 1.1, 3.0)
	glow.light_color = Color(1.0, 0.8, 0.5)
	glow.omni_range = 16.0
	glow.light_energy = 0.0
	head.add_child(glow)
	rock("root_cluster_01", head, Vector3(0, -1.5, 1.6), Vector3(3.0, 2.8, 1.6), Vector3(0.2, 0.0, 0.0), wet)
	for k: float in [-1.0, 1.0]:
		var a := Node3D.new()
		body.add_child(a)
		a.position = Vector3(5.3 * k, 5.6, 0.4)
		rock("boulder_01", a, Vector3(0.5 * k, -1.3, 0.4), Vector3(2.4, 3.8, 2.4), Vector3(0, k, 0.2 * k), wet)
		var f := Node3D.new()
		a.add_child(f)
		f.position = Vector3(0.9 * k, -3.0, 0.8)
		rock("boulder_01", f, Vector3(0, -0.2, 1.6), Vector3(2.3, 2.3, 4.2), Vector3(0.0, 0.3 * k, 0.0), wet)
		for i in 4:
			# Each finger two stones long, hooked at the end.
			var x := (i - 1.5) * 0.62
			var z := 4.0 + 0.45 * sin(i * 1.05)
			rock("boulder_01", f, Vector3(x, -0.35, z), Vector3(0.66, 0.74, 1.6), Vector3(0.12, 0.0, 0.1 * i), wet)
			rock("boulder_01", f, Vector3(x * 1.08, -0.72, z + 1.15), Vector3(0.52, 0.56, 1.25), Vector3(0.55, 0.0, 0.2 * i), wet)
		rock("boulder_01", f, Vector3(-1.45 * k, -0.5, 2.6), Vector3(0.7, 0.7, 1.7), Vector3(0.3, -0.8 * k, 0.0), wet)
		arms.append([a, f])
	var strip := Kit.shader("weed", {})
	for i in 26:
		var p := PlaneMesh.new()
		p.orientation = PlaneMesh.FACE_Z
		var h := randf_range(1.6, 4.2)
		p.size = Vector2(randf_range(0.25, 0.5), h)
		p.subdivide_depth = 6
		p.center_offset = Vector3(0, -h * 0.5, 0)
		var on: Node3D = head if i < 9 else body
		var at := Vector3(randf_range(-1.7, 1.7), randf_range(0.0, 1.6), randf_range(1.2, 2.2)) if i < 9 else Vector3(randf_range(-5.8, 5.8), randf_range(4.6, 7.2), randf_range(1.0, 2.6))
		if i < 9 and absf(at.x) < 1.0: at.x = signf(at.x) * 1.3
		var m := Kit.add(on, p, at, strip)
		m.rotation.y = randf_range(-0.7, 0.7)
	body.position.y = -15.0
	visible = false

func wake() -> void:
	visible = true
	want_rise = 1.0
	game.sound.at("roar_keeper", global_position + Vector3.UP * 6.0, 6.0, 140.0)

func animate(dt: float) -> void:
	rise = move_toward(rise, want_rise, dt * 0.22)
	bend = lerpf(bend, want_bend, minf(1.0, dt * 1.6))
	var e := smoothstep(0.0, 1.0, rise)
	body.position.y = lerpf(-15.0, -0.6, e) + sin(clock * 0.7) * 0.18
	body.rotation = Vector3(0.05 + bend * 0.42, sin(clock * 0.31) * 0.05, sin(clock * 0.43) * 0.025)
	body.position.z = bend * 2.0
	var p: Vector3 = game.view().global_position
	var to := atan2(p.x - global_position.x, p.z - global_position.z) - global_rotation.y
	if done_ == 0 and stage != "calm":
		# Blind: the head casts about, and only settles when you make a noise.
		var loud: bool = game.player.speed > 1.0 and stage == "storm"
		turn = lerp_angle(turn, to if loud else sin(clock * 0.8) * 0.9, dt * (2.4 if loud else 1.0))
	else: turn = lerp_angle(turn, to, dt * 1.6)
	head.rotation = Vector3(-0.08 + bend * 0.35 + sin(clock * 0.9) * 0.03, clampf(wrapf(turn, -PI, PI), -1.0, 1.0), sin(clock * 0.8) * 0.06 * (1.0 if done_ == 0 else 0.3))
	for k in 2:
		lift[k] = lerpf(lift[k], want_lift[k], minf(1.0, dt * (9.0 if want_lift[k] < 0.0 else 1.9)))
		var a: Node3D = arms[k][0]
		var s := -1.0 if k == 0 else 1.0
		a.rotation = Vector3(-lift[k] * 2.3 + sin(clock * 0.9 + k) * 0.05, 0, s * (0.16 + maxf(0.0, lift[k]) * 0.25))
		(arms[k][1] as Node3D).rotation = Vector3(-0.45 + maxf(0.0, lift[k]) * 0.5 - bend * 0.3, 0, 0)

func strike_wave(k: int) -> void:
	want_lift[k] = 1.0
	game.sound.at("groan", global_position + Vector3.UP * 5.0, 2.0, 120.0)
	game.ui.tell("Get behind something, or draw it.", 2.6) if done_ == 0 and retries == 0 else null
	await world.pause(2.5)
	want_lift[k] = -0.25
	await world.pause(0.35)
	game.player.shake = 1.0
	game.sound.at("slam", global_position, 6.0, 140.0)
	var from := global_position + global_basis * Vector3((-1.0 if k == 0 else 1.0) * 5.0, 0, 6.5)
	pulse(Vector3(from.x, 0, from.z), 11.5, 60.0, 34.0, 4.2)
	await world.pause(1.6)
	want_lift[k] = 0.0

func throw_at_sound() -> void:
	game.ui.tell("It is listening. Keep still.", 2.6)
	game.sound.at("listen", global_position + Vector3.UP * 8.0, 0.0, 120.0)
	var heard := false
	var e := 0.0
	while e < 3.4 and world.alive and not game.quick:
		await get_tree().process_frame
		if not game.playing: continue
		e += get_process_delta_time()
		if e > 0.8 and game.player.speed > 0.9 and game.player.mode != Player.STILL:
			heard = true
			break
	if not heard:
		game.sound.fx("still", -10.0)
		return
	want_lift[1] = 0.8
	await world.pause(0.7)
	for i in 2 + done_:
		var at: Vector3 = game.player.global_position + (Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)) if i else Vector3.ZERO)
		at.y = maxf(world.land_near(at), 0.0)
		var stone := rock("namaqualand_boulder_05", world, Vector3.ZERO, Vector3(1.5, 1.2, 1.4), Vector3(randf() * 6.0, 0, 0))
		var a := global_position + Vector3(4, 11, 3)
		mark(at, 2.3, 1.5, func(hit: bool):
			game.player.shake = 0.7
			game.sound.at("slam", at, 0.0, 80.0)
			if is_instance_valid(stone): stone.queue_free()
			if hit: game.player.hurt(28.0, at))
		create_tween().tween_method(func(k: float):
			if is_instance_valid(stone):
				stone.global_position = a.lerp(at, k) + Vector3.UP * sin(k * PI) * 9.0
				stone.rotation.x += 0.1, 0.0, 1.0, 1.5)
		await world.pause(0.5)
	want_lift[1] = 0.0
	await world.pause(1.4)

func attack(n: int) -> void:
	if n % 2 == 0: await strike_wave(done_ % 2)
	else: await throw_at_sound()

func on_pulse(p: Dictionary) -> void:
	if sea_mat: sea_mat.set_shader_parameter("ring", Vector4(p.at.x, p.at.z, p.r, 1.6 * (1.0 - p.r / p.reach)))
func on_pulse_end(_p: Dictionary) -> void:
	if sea_mat: sea_mat.set_shader_parameter("ring", Vector4.ZERO)

func kneel(on: bool) -> void: want_bend = 1.0 if on else 0.0

func gain(part: int) -> void:
	game.sound.fx("gain", -3.0)
	if part == 1:
		var t2 := create_tween()
		t2.tween_property(lid, "position:y", lid.position.y + 0.95, 1.2).set_trans(Tween.TRANS_CUBIC)
		t2.parallel().tween_property(lid, "position:z", lid.position.z - 1.35, 1.2)
	else:
		ball.show()
		create_tween().tween_method(func(k: float): (ball.material_override as ShaderMaterial).set_shader_parameter("open", k), 0.0 if part == 2 else 0.5, 0.5 if part == 2 else 1.0, 1.6)
		if part == 3:
			create_tween().tween_property(beam, "light_energy", 22.0, 2.0)
			create_tween().tween_property(glow, "light_energy", 3.0, 2.0)
	await world.pause(1.6)
