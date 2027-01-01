class_name Ui extends CanvasLayer
## Everything flat: sticks, prompts, the film over the lens, subtitles, menus.
const PAPER := Color("efe2c4")
const INK := Color("2a1c14")
const GOLD := Color("e9c27a")
var game
var root := Control.new()
var film := ColorRect.new()
var hud := Control.new()
var bars := [ColorRect.new(), ColorRect.new()]
var black := ColorRect.new()
var turning := Label.new()      # shown while a chapter is being put together
var hurt := ColorRect.new()
var who := Label.new()
var line := Label.new()
var shade := TextureRect.new()
var goal := Label.new()
var hint := Label.new()
var mark := Control.new()
var mark_text := Label.new()
var purse := Label.new()
var use := Button.new()
var book := TextureButton.new()
var jump := Button.new()
var drop := Button.new()
var pause := Button.new()
var wheel := Control.new()
var nub := Vector2.ZERO
var choices := VBoxContainer.new()
var chapter_a := Label.new()
var chapter_b := Label.new()
var skip := Button.new()
var menu: Control
var move_id := -1
var look_id := -1
var origin := Vector2.ZERO
var fonts := {}
var goal_t := 0.0
var bar := 0.0
var tapped := false

func _init(g) -> void: game = g

func font(n: String) -> Font:
	if not fonts.has(n): fonts[n] = load("res://fonts/%s.ttf" % n)
	return fonts[n]

func style(l: Control, f: String, size: int, c := PAPER, outline := 0) -> void:
	l.add_theme_font_override("font", font(f))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if outline:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.035, 0.03, 0.75))

func full(c: Control, parent: Node = root) -> Control:
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _ready() -> void:
	layer = 2
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.material = Kit.shader("film")
	full(film)
	hurt.color = Color(0.93, 0.92, 0.88, 0.0)
	full(hurt)
	full(hud)
	_build_hud()
	for i in 2:
		bars[i].color = Color.BLACK
		root.add_child(bars[i])
		bars[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.72)])
	g.fill_to = Vector2(0, 1)
	shade.texture = g
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(shade)
	for l in [who, line]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(l)
	style(who, "Cinzel", 18, Color("f3cf86"), 6)
	style(line, "EBGaramond", 29, Color("f7efdf"), 6)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	line.add_theme_constant_override("line_spacing", -4)
	root.add_child(choices)
	choices.alignment = BoxContainer.ALIGNMENT_END
	choices.add_theme_constant_override("separation", 10)
	for l in [chapter_a, chapter_b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.modulate.a = 0.0
		root.add_child(l)
	style(chapter_a, "Cinzel", 20, GOLD, 4)
	style(chapter_b, "IMFellEnglish-Italic", 64, Color("f7efdf"), 8)
	black.color = Color.BLACK
	full(black)
	style(turning, "IMFellEnglish-Italic", 30, Color("b79a68"))
	turning.text = "Turning the page…"
	turning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	turning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full(turning)
	turning.hide()
	plain_button(skip, "Skip  ›", 19)
	root.add_child(skip)
	skip.pressed.connect(func(): game.director.skipping = true)
	skip.hide()
	root.resized.connect(layout)
	layout()

func plain_button(b: Button, text: String, size := 24, f := "EBGaramond-Italic") -> void:
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	style(b, f, size, PAPER)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.07, 0.05, 0.04, 0.55)
	n.set_corner_radius_all(4)
	n.content_margin_left = 20
	n.content_margin_right = 20
	n.content_margin_top = 8
	n.content_margin_bottom = 10
	n.border_color = Color(0.91, 0.76, 0.48, 0.35)
	n.border_width_bottom = 1
	n.border_width_top = 1
	var h := n.duplicate()
	h.bg_color = Color(0.20, 0.13, 0.08, 0.8)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", h)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", n)

func round_button(b: Button, text: String, d: float, size := 20) -> void:
	plain_button(b, text, size, "Cinzel")
	b.size = Vector2(d, d)
	for s in ["normal", "hover", "pressed", "disabled"]:
		var x := StyleBoxFlat.new()
		x.bg_color = Color(0.07, 0.05, 0.04, 0.42) if s != "pressed" else Color(0.91, 0.76, 0.48, 0.45)
		x.set_corner_radius_all(int(d / 2))
		x.border_color = Color(0.94, 0.85, 0.68, 0.55)
		x.set_border_width_all(2)
		x.anti_aliasing_size = 1.2
		b.add_theme_stylebox_override(s, x)

func _build_hud() -> void:
	for l in [goal, hint, mark_text, purse]: l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(goal)
	style(goal, "IMFellEnglish-Italic", 27, Color("f3e6cb"), 7)
	hud.add_child(hint)
	style(hint, "EBGaramond-Italic", 27, Color("fff3d6"), 9)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(purse)
	style(purse, "Cinzel", 20, GOLD, 5)
	purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(mark)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func():
		var c := Color(GOLD, 0.9)
		mark.draw_colored_polygon(PackedVector2Array([Vector2(0, -11), Vector2(6, 0), Vector2(0, 11), Vector2(-6, 0)]), c)
		mark.draw_polyline(PackedVector2Array([Vector2(0, -16), Vector2(10, 0), Vector2(0, 16), Vector2(-10, 0), Vector2(0, -16)]), Color(0.05, 0.03, 0.02, 0.6), 2.0, true))
	mark.add_child(mark_text)
	style(mark_text, "Cinzel", 14, Color("f3e6cb"), 5)
	mark_text.position = Vector2(-40, 16)
	mark_text.size = Vector2(80, 20)
	mark_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_button(jump, "UP", 104, 21)
	round_button(drop, "LAND", 82, 16)
	round_button(pause, "II", 58, 18)
	plain_button(use, "Speak", 27)
	for b in [jump, drop, pause, use]: hud.add_child(b)
	book.texture_normal = load("res://art/journal/button.webp") if ResourceLoader.exists("res://art/journal/button.webp") else null
	book.ignore_texture_size = true
	book.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	book.focus_mode = Control.FOCUS_NONE
	hud.add_child(book)
	hud.add_child(wheel)
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.draw.connect(func():
		wheel.draw_arc(Vector2.ZERO, 78, 0, TAU, 56, Color(0.95, 0.88, 0.72, 0.30), 2.0, true)
		wheel.draw_circle(nub * 52.0, 30, Color(0.95, 0.88, 0.72, 0.20))
		wheel.draw_arc(nub * 52.0, 30, 0, TAU, 40, Color(0.95, 0.88, 0.72, 0.65), 2.0, true))
	jump.button_down.connect(func():
		game.player.up_held = true
		game.player.jump())
	jump.button_up.connect(func(): game.player.up_held = false)
	drop.pressed.connect(func(): game.player.leave_craft())
	book.pressed.connect(func(): game.open_journal())
	pause.pressed.connect(func(): game.pause())
	use.pressed.connect(func(): game.use())

func layout() -> void:
	var s := root.size
	var k := maxf(0.0, bar)
	var h := s.y * 0.115 * k
	bars[0].position = Vector2(0, h - s.y * 0.12)
	bars[0].size = Vector2(s.x, s.y * 0.12)
	bars[1].position = Vector2(0, s.y - h)
	bars[1].size = Vector2(s.x, s.y * 0.12)
	shade.position = Vector2(0, s.y * 0.62)
	shade.size = Vector2(s.x, s.y * 0.38)
	who.position = Vector2(s.x * 0.5 - 300, s.y - 172 + 46 * k)
	who.size = Vector2(600, 24)
	line.position = Vector2(s.x * 0.5 - 430, s.y - 148 + 48 * k)
	line.size = Vector2(860, 120)
	choices.position = Vector2(s.x * 0.5 - 300, s.y * 0.45)
	choices.size = Vector2(600, s.y * 0.42)
	chapter_a.position = Vector2(0, s.y * 0.36)
	chapter_a.size = Vector2(s.x, 30)
	chapter_b.position = Vector2(0, s.y * 0.40)
	chapter_b.size = Vector2(s.x, 90)
	skip.position = Vector2(s.x - 150, 18)
	goal.position = Vector2(46, 22)
	goal.size = Vector2(s.x * 0.6, 40)
	purse.position = Vector2(s.x - 330, 32)
	purse.size = Vector2(220, 30)
	hint.position = Vector2(s.x * 0.5 - 330, s.y - 214)
	hint.size = Vector2(660, 60)
	pause.position = Vector2(s.x - 92, 20)
	jump.position = Vector2(s.x - 150, s.y - 268)
	drop.position = Vector2(s.x - 266, s.y - 262)
	book.size = Vector2(168, 150)
	book.position = Vector2(s.x - 214, s.y - 166)
	use.position = Vector2(s.x * 0.5 - 90, s.y - 128)
	wheel.position = Vector2(158, s.y - 150)

func _process(dt: float) -> void:
	hurt.color.a = move_toward(hurt.color.a, 0.0, dt * 0.9)
	goal_t = maxf(0.0, goal_t - dt)
	goal.modulate.a = move_toward(goal.modulate.a, 1.0 if goal_t > 0.0 else 0.62, dt)
	hud.visible = game.playing
	if not game.playing: return
	var p: Player = game.player
	var fly := p.mode in [Player.BALLOON, Player.WINGS, Player.BOAT]
	drop.visible = fly
	drop.text = {Player.BALLOON: "LEAVE", Player.WINGS: "FOLD", Player.BOAT: "ASHORE"}.get(p.mode, "")
	drop.add_theme_font_size_override("font_size", 14)
	jump.text = {Player.BALLOON: "RISE", Player.WINGS: "FLAP\n%d" % p.flaps, Player.CLIMB: "LET GO"}.get(p.mode, "JUMP")
	jump.add_theme_font_size_override("font_size", 17)
	purse.text = "%d crowns" % game.save.crowns if game.save.chapter >= 2 and game.save.chapter < 4 else ""
	_mark()
	wheel.queue_redraw()

func _mark() -> void:
	var t: Variant = game.world.goal_at() if game.world else null
	if t == null:
		mark.hide()
		return
	var c: Camera3D = game.player.cam
	var d: float = c.global_position.distance_to(t)
	mark.visible = d > 5.0
	var s := root.size
	var q := c.unproject_position(t)
	if c.is_position_behind(t):
		q = Vector2(0.0 if c.to_local(t).x < 0.0 else s.x, s.y * 0.5)
	mark.position = q.clamp(Vector2(60, 90), s - Vector2(60, 260))
	mark.modulate.a = 0.85
	mark_text.text = "%d m" % int(d)
	mark.queue_redraw()

func set_goal(t: String) -> void:
	if goal.text == t: return
	goal.text = t
	goal.visible_ratio = 0.0
	create_tween().tween_property(goal, "visible_ratio", 1.0, 1.1)
	goal_t = 9.0

func tell(t: String, time := 5.0) -> void:
	hint.text = t
	hint.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(hint, "modulate:a", 1.0, 0.4)
	tw.tween_interval(time)
	tw.tween_property(hint, "modulate:a", 0.0, 0.8)

func flash(a: float) -> void: hurt.color.a = maxf(hurt.color.a, a)

func lens(what: String, v: Variant) -> void: (film.material as ShaderMaterial).set_shader_parameter(what, v)

func say(name_: String, text: String) -> void:
	who.text = name_
	line.text = text

func fade(to: float, time := 1.0) -> void:
	if time <= 0.0 or game.quick:
		black.color.a = to
		return
	var t := create_tween()
	t.tween_property(black, "color:a", to, time)
	await t.finished

func letterbox(on: bool, time := 0.7) -> void:
	var t := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_method(func(v: float):
		bar = v
		layout(), bar, 1.0 if on else 0.0, time if not game.quick else 0.01)

func title_card(a: String, b: String) -> void:
	chapter_a.text = a
	chapter_b.text = b
	var t := create_tween()
	t.tween_property(chapter_a, "modulate:a", 1.0, 1.0)
	t.parallel().tween_property(chapter_b, "modulate:a", 1.0, 1.6)
	t.tween_interval(2.6)
	t.tween_property(chapter_a, "modulate:a", 0.0, 1.2)
	t.parallel().tween_property(chapter_b, "modulate:a", 0.0, 1.2)

signal chosen(i: int)
func choose(list: Array) -> int:
	if game.quick: return 0
	for c in choices.get_children(): c.queue_free()
	for i in list.size():
		var b := Button.new()
		plain_button(b, list[i], 28)
		b.pressed.connect(func(): chosen.emit(i))
		b.modulate.a = 0.0
		choices.add_child(b)
		create_tween().tween_property(b, "modulate:a", 1.0, 0.35).set_delay(0.12 * i)
	var r: int = await chosen
	game.sound.fx("click", -12.0)
	for c in choices.get_children(): c.queue_free()
	return r

# ---------------------------------------------------------------- fingers
func handle(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed: tapped = true
	if not game.playing:
		move_id = -1
		look_id = -1
		nub = Vector2.ZERO
		game.player.stick = Vector2.ZERO
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			for b: Control in [jump, drop, pause, use, book]:
				if b.is_visible_in_tree() and b.get_global_rect().grow(6).has_point(e.position): return
			if e.position.x < root.size.x * 0.42 and move_id == -1:
				move_id = e.index
				origin = e.position if e.position.distance_to(wheel.position) > 110.0 else wheel.position
				_steer(e.position)
			elif look_id == -1: look_id = e.index
		else:
			if e.index == move_id:
				move_id = -1
				nub = Vector2.ZERO
				game.player.stick = Vector2.ZERO
			if e.index == look_id: look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == move_id: _steer(e.position)
		elif e.index == look_id: game.player.turn(e.relative * 0.0042 * game.save.look)

func _steer(p: Vector2) -> void:
	nub = ((p - origin) / 70.0).limit_length()
	game.player.stick = nub
