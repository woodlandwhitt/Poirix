extends CanvasLayer
## The book opens. Five sentences, and the drawings they belong to.
var game
var pic := TextureRect.new()
var mat: ShaderMaterial
func _init(g) -> void: game = g

func plate(n: int) -> void:
	pic.texture = load("res://art/journal/plate_%d.webp" % n) if ResourceLoader.exists("res://art/journal/plate_%d.webp" % n) else load("res://art/tex/ripple.png")
	mat.set_shader_parameter("k", 0.0)
	mat.set_shader_parameter("gone", 0.0)

func draw_in(time: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_method(func(k: float): mat.set_shader_parameter("k", k), 0.0, 1.0, time)
	pic.pivot_offset = pic.size * 0.5
	pic.scale = Vector2.ONE
	t.tween_property(pic, "scale", Vector2.ONE * 1.07, time * 1.8)
	game.sound.fx("scribble", -12.0)

func play() -> void:
	layer = 1
	mat = Kit.shader("drawn", {"page": load("res://art/tex/vellum.jpg"), "k": 0.0})
	pic.material = mat
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var d: Director = game.director
	d.on = true
	d.skipping = false
	game.ui.skip.show()
	game.ui.letterbox(true, 0.1)
	game.sound.score("title", -14.0, 1.0)
	plate(1)
	game.ui.fade(0.0, 2.0)
	await d.wait(1.4)
	draw_in(5.0)
	await d.say("p1", null, 0.9)
	await d.say("p2", null, 0.8)
	if not d.skipping: plate(2)
	draw_in(4.0)
	await d.say("p3", null, 1.0)
	if not d.skipping: plate(3)
	draw_in(3.5)
	await d.say("p4", null, 0.6)
	create_tween().tween_method(func(k: float): mat.set_shader_parameter("gone", k), 0.0, 1.0, 5.5)
	game.sound.fx("erase", -4.0)
	await d.say("p5", null, 0.2)
	game.sound.score("", 0, 2.0)
	await game.ui.fade(1.0, 1.0 if not d.skipping else 0.2)
	game.ui.skip.hide()
	d.on = false
	d.skipping = false
