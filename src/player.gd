class_name Player extends CharacterBody3D
## You: a pair of eyes, two feet, and whatever you last drew to travel by.
enum { WALK, CLIMB, BOAT, BALLOON, WINGS, RIDE, STILL }
const EYE := 1.62
var game
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var mode := WALK
var stick := Vector2.ZERO
var look := Vector2.ZERO
var craft: Node3D            # the boat, balloon or wings in use
var ladder := {}             # base, top, out
var float_on := false        # an open umbrella
var brolly: Node3D
var flaps := 3
var health := 100.0
var safe := Vector3.ZERO
var stride := 0.0
var speed := 0.0
var shake := 0.0
var air := 0.0
var grounded := true
var drift := Vector3.ZERO    # wind, set by the chapter each tick
var lift := 0.0
var hurt_wait := 0.0
var swim := 0.0
var up_held := false
var _bob := 0.0
var _roll := 0.0
var _fov := 72.0

func _init(g) -> void:
	game = g

func _ready() -> void:
	add_child(cam)
	cam.position.y = EYE
	cam.near = 0.05
	cam.far = 1800.0
	cam.fov = _fov
	cam.attributes = lens
	cam.current = true
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.32
	s.height = 1.76
	c.shape = s
	c.position.y = 0.9
	add_child(c)
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(52)
	collision_layer = 2
	collision_mask = 1

func put(p: Vector3, yaw := 0.0, pitch := 0.0) -> void:
	leave_craft()
	global_position = p
	safe = p
	rotation = Vector3(0, yaw, 0)
	cam.rotation = Vector3(pitch, 0, 0)
	cam.position = Vector3(0, EYE, 0)
	velocity = Vector3.ZERO
	mode = WALK

func face(at: Vector3) -> void:
	var d := at - (global_position + Vector3.UP * EYE)
	rotation.y = atan2(-d.x, -d.z)
	cam.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), 0, 0)

func ahead() -> Vector3:
	return -global_basis.z

func turn(by: Vector2) -> void:
	rotation.y -= by.x
	cam.rotation.x = clampf(cam.rotation.x - by.y, -1.35, 1.35)

func hurt(n: float, from := Vector3.ZERO) -> void:
	if hurt_wait > 0.0 or game.calm: return
	hurt_wait = 1.1
	health -= n
	shake = maxf(shake, 0.5)
	game.sound.fx("thud", -4.0)
	game.ui.flash(0.55)
	if from != Vector3.ZERO and mode in [WALK, WINGS]:
		velocity += ((global_position - from) * Vector3(1, 0, 1)).normalized() * 6.0 + Vector3.UP * 2.0
	if health <= 0.0: game.rubbed_out()

func jump() -> void:
	match mode:
		WALK:
			if grounded or air < 0.12:
				velocity.y = 5.6
				grounded = false
				air = 0.2
				game.sound.fx("step", -10.0)
		CLIMB:
			mode = WALK
			velocity = ladder.out * -2.5 + Vector3.UP * 2.0
		BOAT: leave_craft()
		WINGS:
			if flaps > 0:
				flaps -= 1
				velocity.y = maxf(velocity.y, 0.0) + 6.4
				game.sound.fx("flap")
				if craft: craft.set_meta("flap", 1.0)
		BALLOON: pass

func leave_craft() -> void:
	if mode in [BOAT, BALLOON, WINGS]:
		if mode == BOAT:
			var g: float = game.world.land_near(global_position)
			velocity = Vector3(0, 3.6, 0) + ahead() * 2.6
			global_position.y = maxf(global_position.y, g + 0.3)
		game.maker.retire(craft)
		craft = null
	if mode != RIDE: mode = WALK

func board(kind: int, thing: Node3D) -> void:
	if mode in [BOAT, BALLOON, WINGS]: leave_craft()
	mode = kind
	craft = thing
	flaps = 5 if game.save.heavy else 3

func _physics_process(dt: float) -> void:
	hurt_wait = maxf(0.0, hurt_wait - dt)
	if health < 100.0 and hurt_wait <= 0.0: health = minf(100.0, health + dt * 5.0)
	if mode in [STILL, RIDE] or not game.playing:
		velocity = Vector3.ZERO
		return
	var keys := Vector2(Input.get_axis("left", "right"), Input.get_axis("up", "down"))
	var push := (stick + keys).limit_length()
	var wish := global_basis * Vector3(push.x, 0, push.y)
	var rise := up_held or Input.is_action_pressed("jump")
	match mode:
		WALK: _walk(dt, wish, push)
		CLIMB: _climb(dt, push)
		BOAT: _boat(dt, push)
		BALLOON: _balloon(dt, wish, rise)
		WINGS: _wings(dt, push)
	_eyes(dt, push)
	if global_position.y < game.world.sea_level - 1.1 and mode == WALK: _sink(dt)
	else: swim = 0.0

func _walk(dt: float, wish: Vector3, push: Vector2) -> void:
	var top := 4.4 if push.length() > 0.92 else 3.0
	var water: float = game.world.sea_level - global_position.y
	if water > 0.25: top *= 0.62
	var want := wish * top + drift * (1.0 if not grounded or float_on else 0.35)
	var grip := 16.0 if grounded else (3.4 if float_on else 5.0)
	velocity.x = move_toward(velocity.x, want.x, grip * dt)
	velocity.z = move_toward(velocity.z, want.z, grip * dt)
	velocity.y -= 14.5 * dt
	if float_on and not grounded:
		var fall := -1.7
		if lift > 0.0: velocity.y = move_toward(velocity.y, lift, dt * 26.0)
		elif velocity.y < fall: velocity.y = lerpf(velocity.y, fall, minf(1.0, dt * 7.0))
	elif lift > 0.0 and not grounded: velocity.y += lift * dt * 0.8
	var before := velocity.y
	move_and_slide()
	var now := is_on_floor()
	air = 0.0 if now else air + dt
	if now and not grounded and before < -5.0:
		_bob = minf(0.22, -before * 0.018)
		game.sound.fx("land", clampf(-16.0 - before, -14.0, -2.0))
		if before < -15.0 and not float_on: hurt(minf(45.0, (-before - 14.0) * 6.0))
	grounded = now
	if grounded:
		if water < 0.1 and global_position.y > game.world.sea_level: safe_step(dt)
		speed = Vector2(velocity.x, velocity.z).length()
		var was := stride
		stride += speed * dt
		if int(stride / 1.55) != int(was / 1.55) and speed > 0.8:
			game.sound.step(game.world.surface_at(global_position), water > 0.02)
	if is_instance_valid(brolly): brolly.visible = float_on

var _safe_t := 0.0
func safe_step(dt: float) -> void:
	_safe_t += dt
	if _safe_t > 0.7:
		_safe_t = 0.0
		if game.world.is_firm(global_position): safe = global_position

func _climb(dt: float, push: Vector2) -> void:
	var top: Vector3 = ladder.top
	var base: Vector3 = ladder.base
	var a: Vector3 = base.lerp(top, clampf((global_position.y - base.y) / maxf(0.1, top.y - base.y), 0.0, 1.0)) - ladder.out * 0.42
	global_position = global_position.lerp(Vector3(a.x, global_position.y, a.z), minf(1.0, dt * 8.0))
	var v := -push.y * 2.5
	global_position.y += v * dt
	var was := stride
	stride += absf(v) * dt
	if int(stride / 0.42) != int(was / 0.42): game.sound.fx("rung", -12.0)
	if global_position.y > top.y + 0.02:
		global_position = top + ladder.out * 0.75 + Vector3.UP * 0.12
		velocity = ladder.out * 2.0
		mode = WALK
	elif global_position.y < base.y - 0.05:
		global_position.y = base.y + 0.02
		mode = WALK
		velocity = -ladder.out * 2.2

func _boat(dt: float, push: Vector2) -> void:
	rotation.y -= push.x * dt * 0.9
	var sp := velocity.dot(ahead())
	sp = move_toward(sp, maxf(0.0, -push.y) * 6.4 - maxf(0.0, push.y) * 1.8, dt * 3.2)
	velocity = ahead() * sp + drift * 0.3
	velocity.y = 0.0
	var next := global_position + velocity * dt
	var bed: float = game.world.land_near(next)
	if bed > game.world.sea_level - 0.35:
		velocity *= 0.0
		if sp > 0.4 and game.world.land_near(next + ahead() * 1.6) > game.world.sea_level - 0.9:
			global_position = Vector3(next.x, maxf(bed, game.world.sea_level) + 0.4, next.z)
			leave_craft()
			game.sound.fx("land", -8.0)
			return
	move_and_slide()
	var t := Time.get_ticks_msec() * 0.001
	global_position.y = game.world.sea_level + 0.14 + sin(t * 1.3) * 0.05 + sin(t * 0.7 + 1.0) * 0.05
	if is_instance_valid(craft):
		craft.global_position = global_position + Vector3(0, -0.28, 0) + ahead() * 0.55
		craft.rotation = Vector3(sin(t * 1.1) * 0.03, rotation.y, sin(t * 0.8) * 0.04 - push.x * 0.06)
	_roll = lerpf(_roll, sin(t * 0.8) * 0.018, dt * 2.0)
	speed = absf(sp)

func _balloon(dt: float, wish: Vector3, rise: bool) -> void:
	var want := wish * 3.4 + drift * 0.55
	want.y = 3.1 if rise else -1.15
	if lift > 0.0: want.y += lift * 0.5
	if global_position.y > game.world.ceiling: want.y = minf(want.y, -0.4)
	velocity = velocity.lerp(want, minf(1.0, dt * 0.9))
	move_and_slide()
	if is_on_floor() and not rise and air > 1.5:
		game.sound.fx("land", -10.0)
		leave_craft()
		return
	air += dt
	grounded = false
	if is_instance_valid(craft):
		craft.global_position = global_position
		craft.rotation = Vector3(velocity.z * 0.012, craft.rotation.y, -velocity.x * 0.012)
		craft.set_meta("burn", 1.0 if rise else 0.0)
	if global_position.y < game.world.sea_level - 0.2: global_position.y = game.world.sea_level - 0.2
	speed = velocity.length()

func _wings(dt: float, push: Vector2) -> void:
	# A glider: look down for speed, look up to spend it.
	rotation.y -= push.x * dt * 1.0
	var pitch := cam.rotation.x
	var sp := Vector2(velocity.x, velocity.z).length()
	sp = move_toward(sp, clampf(9.5 - pitch * 11.0 - push.y * 2.0, 4.5, 19.0), dt * (6.0 if pitch < 0.0 else 4.0))
	var vy := sin(pitch) * sp * 0.75 - 1.1 - clampf(6.0 - sp, 0.0, 6.0) * 0.55
	velocity.y = move_toward(velocity.y, vy + lift, dt * 9.0)
	if global_position.y > game.world.ceiling: velocity.y = minf(velocity.y, -1.0)
	var f := ahead() * sp + drift * 0.8
	velocity.x = lerpf(velocity.x, f.x, minf(1.0, dt * 2.6))
	velocity.z = lerpf(velocity.z, f.z, minf(1.0, dt * 2.6))
	move_and_slide()
	air += dt
	grounded = false
	_roll = lerpf(_roll, -push.x * 0.22, dt * 3.0)
	if is_instance_valid(craft):
		craft.global_transform = Transform3D(global_basis * Basis(Vector3.RIGHT, pitch * 0.45) * Basis(Vector3.BACK, _roll * 1.4), global_position + Vector3.UP * (EYE + 0.62))
	speed = sp
	if (is_on_floor() or (is_on_wall() and air > 0.6)) and air > 0.6:
		game.sound.fx("land", -8.0)
		leave_craft()

func _sink(dt: float) -> void:
	swim += dt
	velocity.y = maxf(velocity.y, -1.2)
	if swim > 0.55:
		swim = 0.0
		game.washed_up()

func _eyes(dt: float, _push: Vector2) -> void:
	_bob = move_toward(_bob, 0.0, dt * 0.7)
	shake = move_toward(shake, 0.0, dt * 1.1)
	var y := EYE - _bob
	var x := 0.0
	if mode == WALK and grounded:
		y += sin(stride * TAU / 1.55) * 0.022 * clampf(speed / 3.0, 0.0, 1.0)
		x = cos(stride * TAU / 3.1) * 0.018 * clampf(speed / 3.0, 0.0, 1.0)
		_roll = lerpf(_roll, 0.0, dt * 4.0)
	elif mode == BOAT: y = EYE - 0.35
	cam.position = cam.position.lerp(Vector3(x, y, 0), minf(1.0, dt * 14.0))
	var s := shake * shake * 0.06
	cam.rotation.z = _roll + randf_range(-s, s)
	cam.h_offset = randf_range(-s, s)
	cam.v_offset = randf_range(-s, s)
	var want := _fov + clampf(speed - 5.0, 0.0, 14.0) * 0.9
	cam.fov = lerpf(cam.fov, want, minf(1.0, dt * 3.0))
