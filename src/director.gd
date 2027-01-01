class_name Director extends Node
## Runs the scenes: where the camera stands, who speaks, when you may answer.
var game
var cam := Camera3D.new()
var lens := CameraAttributesPractical.new()
var on := false
var skipping := false
var shot := {}
var t := 0.0
var speaker: Actor

func _init(g) -> void: game = g

func _ready() -> void:
	add_child(cam)
	cam.near = 0.05
	cam.far = 1800.0
	cam.attributes = lens
	process_priority = 10

func wait(s: float) -> void:
	if game.quick or skipping: return
	var e := 0.0
	while e < s and not skipping:
		await get_tree().process_frame
		e += get_process_delta_time()

## Begin a scene: the bars close in and the world waits.
func open(bars := true) -> void:
	if on: return
	on = true
	skipping = false
	game.playing = false
	game.player.up_held = false
	game.player.stick = Vector2.ZERO
	cam.global_transform = game.player.cam.global_transform
	cam.fov = game.player.cam.fov
	shot = {}
	cam.current = true
	if bars: game.ui.letterbox(true)
	game.ui.skip.show()

func close(face: Variant = null) -> void:
	if not on: return
	hush()
	game.ui.letterbox(false)
	game.ui.skip.hide()
	lens.dof_blur_far_enabled = false
	if face != null: game.player.face(face)
	game.player.cam.current = true
	on = false
	skipping = false
	game.playing = true

func hush() -> void:
	game.sound.hush()
	game.ui.say("", "")
	if is_instance_valid(speaker): speaker.quiet()
	speaker = null

## A moving shot. a and b are camera positions, ta and tb what it looks at.
func move(a: Vector3, ta: Vector3, b: Vector3, tb: Vector3, time: float, fov := 50.0, fov_b := -1.0, blur := 0.0) -> void:
	shot = {"a": a, "b": b, "ta": ta, "tb": tb, "time": maxf(0.01, time), "fa": fov, "fb": fov if fov_b < 0.0 else fov_b, "roll": 0.0, "ease": true}
	t = 0.0
	lens.dof_blur_far_enabled = blur > 0.0
	lens.dof_blur_far_distance = blur
	lens.dof_blur_far_transition = blur * 1.4
	lens.dof_blur_amount = 0.09
	_place(0.0)

func still(a: Vector3, look: Vector3, fov := 50.0) -> void: move(a, look, a + (look - a).normalized() * 0.15, look, 8.0, fov)

## Somebody's face, close, with the place soft behind them.
func on_face(who: Actor, side := 1.0, near := 1.45, fov := 27.0, high := 0.03) -> void:
	var from: Vector3 = who.global_basis.z
	var p: Vector3 = who.eyes()
	var d: Vector3 = game.player.global_position - who.global_position
	d.y = 0.0
	if d.length() > 0.4: from = d.normalized()
	from = from.rotated(Vector3.UP, 0.20 * side)
	var r := from.cross(Vector3.UP)
	var look := p + Vector3.DOWN * 0.07 + r * 0.115 * side
	move(p + from * near + Vector3.UP * high, look, p + from * (near - 0.17) + Vector3.UP * (high * 0.6), look + r * 0.01 * side, 11.0, fov, -1.0, near + 0.9)

func _process(dt: float) -> void:
	if not on or shot.is_empty(): return
	t += dt
	_place(clampf(t / shot.time, 0.0, 1.0))

func _place(k: float) -> void:
	var e := smoothstep(0.0, 1.0, k) if shot.ease else k
	var n := Time.get_ticks_msec() * 0.001
	var sway := Vector3(sin(n * 0.71) + sin(n * 1.33) * 0.5, sin(n * 0.93 + 2.0) + sin(n * 1.71) * 0.4, 0) * 0.0035
	var p: Vector3 = shot.a.lerp(shot.b, e)
	var l: Vector3 = shot.ta.lerp(shot.tb, e)
	if p.distance_to(l) < 0.01: return
	cam.look_at_from_position(p + sway * minf(1.0, p.distance_to(l) * 0.3), l, Vector3.UP if absf((l - p).normalized().y) < 0.985 else Vector3.FORWARD)
	cam.fov = lerpf(shot.fa, shot.fb, e)

## Speak a line and wait for it. A tap moves on.
func say(id: String, who: Actor = null, tail := 0.35) -> void:
	var l: Dictionary = game.script_.lines.get(id, {})
	if l.is_empty() or game.quick or skipping: return
	if is_instance_valid(speaker) and speaker != who: speaker.quiet()
	speaker = who
	game.ui.say(game.script_.cast[l.who].name, l.text)
	var n: float = game.sound.say(id)
	if who: who.speak(id)
	if n <= 0.0: n = 0.9 + l.text.length() * 0.055
	game.ui.tapped = false
	var e := 0.0
	while e < n + tail and not skipping:
		await get_tree().process_frame
		e += get_process_delta_time()
		if e > 0.35 and game.ui.tapped: break
	game.ui.tapped = false
	game.sound.hush()
	game.ui.say("", "")
	if is_instance_valid(who): who.quiet()

## A line heard while you play on.
func aside(id: String, delay := 0.0) -> void:
	if game.quick: return
	if delay > 0.0: await get_tree().create_timer(delay).timeout
	if on: return
	var l: Dictionary = game.script_.lines.get(id, {})
	if l.is_empty(): return
	var n: float = game.sound.say(id)
	if n <= 0.0: n = 0.9 + l.text.length() * 0.055
	game.ui.say(game.script_.cast[l.who].name, l.text)
	await get_tree().create_timer(n + 0.5).timeout
	if game.ui.line.text == l.text: game.ui.say("", "")
