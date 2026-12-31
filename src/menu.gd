class_name Menu extends CanvasLayer
var game
var root := Control.new()
var box := VBoxContainer.new()
var pic := TextureRect.new()
var veil := TextureRect.new()
var name_ := Label.new()
var sub := Label.new()
var credit := Label.new()
var paused := false
var t := 0.0

func _init(g) -> void: game = g

func _ready() -> void:
	layer = 6
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.texture = load("res://art/journal/title.webp") if ResourceLoader.exists("res://art/journal/title.webp") else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(pic)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.02, 0.015, 0.015, 0.92), Color(0.02, 0.015, 0.015, 0.0)])
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0.62, 0)
	veil.texture = g
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	root.add_child(veil)
	for c in [pic, veil]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(name_)
	root.add_child(sub)
	root.add_child(credit)
	game.ui.style(name_, "IMFellEnglish-Regular", 118, Color("f7ead0"), 0)
	game.ui.style(sub, "IMFellEnglish-Italic", 31, Color("e0c795"))
	game.ui.style(credit, "Cinzel", 14, Color("a89878"))
	root.add_child(box)
	box.add_theme_constant_override("separation", 12)
	root.resized.connect(_lay)
	root.hide()

func _lay() -> void:
	var s := root.size
	pic.size = s
	veil.size = s
	name_.position = Vector2(84, s.y * 0.10)
	sub.position = Vector2(92, s.y * 0.10 + 132)
	box.position = Vector2(88, s.y * 0.10 + 206)
	box.size = Vector2(430, 100)
	credit.position = Vector2(s.x - 330, s.y - 44)
	credit.size = Vector2(290, 24)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _process(dt: float) -> void:
	if not root.visible or not pic.texture: return
	t += dt
	var k := 1.06 + 0.03 * sin(t * 0.09)
	pic.pivot_offset = root.size * Vector2(0.62, 0.5)
	pic.scale = Vector2.ONE * k

func add(text: String, fn: Callable) -> Button:
	var b := Button.new()
	if paused: game.ui.plain_button(b, text, 30)
	else: game.journal._ink_button(b, text, 36)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		game.sound.fx("click", -10.0)
		fn.call())
	box.add_child(b)
	return b

func _clear() -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func title() -> void:
	paused = false
	root.show()
	root.modulate.a = 1.0
	pic.show()
	veil.hide()
	# The title is written on the half of the page he drew.
	name_.add_theme_color_override("font_color", Color("2a170c"))
	sub.add_theme_color_override("font_color", Color("4a2c18"))
	_lay()
	_clear()
	game.sound.score("title", -9.0, 2.0)
	game.sound.weather({"waves": -20.0})
	name_.text = "Poirix"
	sub.text = "Nothing drawn is ever quite finished."
	credit.text = "WHITCO PRODUCTIONS"
	if game.save.chapter > 0: add("Continue   ·   " + game.CHAPTERS[game.save.chapter][1], func(): game.begin(game.save.chapter))
	add("New story", func():
		if game.save.chapter > 0: _sure()
		else: game.begin(0))
	if game.save.finished: add("Chapters", chapters)
	add("Settings", func(): options(title))
	game.ui.fade(0.0, 1.6)

func _sure() -> void:
	_clear()
	sub.text = "This rubs out the story you have."
	add("Begin again", func():
		game.save.fresh()
		game.begin(0))
	add("Keep it", title)

func chapters() -> void:
	_clear()
	for i in range(1, 6): add(game.CHAPTERS[i][0] + "   ·   " + game.CHAPTERS[i][1], func(): game.begin(i))
	add("Back", title)

func pause() -> void:
	paused = true
	root.show()
	pic.hide()
	veil.show()
	sub.add_theme_color_override("font_color", Color("e0c795"))
	_lay()
	_clear()
	name_.text = ""
	sub.text = "Page kept."
	credit.text = ""
	add("Go on", resume)
	add("My pages", func():
		root.hide()
		game.journal.opts = {"mode": "look"}
		game.journal.root.show()
		game.journal.showing = true
		game.journal.shut.show()
		game.journal.seal.hide()
		game.journal.show_pages(0)
		await game.journal.finished
		pause())
	add("Settings", func(): options(pause))
	add("Leave for the title", func():
		game.live = false
		game.save.write()
		await game.ui.fade(1.0, 0.6)
		game.director.on = false
		title())

func resume() -> void:
	paused = false
	root.hide()
	game.playing = true

func hide_all() -> void:
	paused = false
	root.hide()

func options(back: Callable) -> void:
	_clear()
	var s: Save = game.save
	add("Picture:  " + ["Light", "Balanced", "Finest"][s.quality], func():
		s.quality = (s.quality + 1) % 3
		game.settings()
		options(back))
	add("Danger:  " + ("Gentle, nothing can hurt you" if s.calm else "As written"), func():
		s.calm = not s.calm
		game.settings()
		options(back))
	add("Turning:  " + {0.7: "Slow", 1.0: "Even", 1.4: "Quick"}.get(s.look, "Even"), func():
		s.look = {0.7: 1.0, 1.0: 1.4, 1.4: 0.7}.get(s.look, 1.0)
		options(back))
	add("Sound:  " + ("Off" if s.mute else "On"), func():
		s.mute = not s.mute
		game.settings()
		options(back))
	add("Back", func():
		s.write()
		back.call())
