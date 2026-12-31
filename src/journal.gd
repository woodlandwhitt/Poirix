class_name Journal extends CanvasLayer
## Poirix's book. Everything in the game that is drawn is drawn here, by you, in ink.
signal finished(result: Dictionary)
const ART := Vector2(1920, 1080)
const RIGHT := Rect2(752, 132, 1040, 806)
const LEFT := Rect2(118, 138, 560, 800)
const BROWN := Color("3a2415")
const EASY := [["bridge", "a bridge"], ["ladder", "a ladder"], ["stairs", "stairs"], ["sailboat", "a boat"], ["hot air balloon", "a balloon"], ["bird", "wings"], ["umbrella", "an umbrella"], ["door", "a door"], ["lantern", "a light"], ["fence", "a wall"], ["mushroom", "a spring"], ["key", "a key"]]
var game
var root := Control.new()
var dim := ColorRect.new()
var book := Control.new()
var art := TextureRect.new()
var turn_ := TextureRect.new()
var sheet := Sheet.new()
var head := Label.new()
var note := Label.new()
var guess := Label.new()
var does := Label.new()
var others := HFlowContainer.new()
var seal := TextureButton.new()
var seal_text := Label.new()
var undo := Button.new()
var wipe := Button.new()
var shut := Button.new()
var pages_b := Button.new()
var gallery := Control.new()
var plate := TextureRect.new()
var chart := TextureRect.new()      # the sea, under the page you draw a route on
var ship := Control.new()
var sail := -1.0
var opts := {}
var word := ""
var chance := 0.0
var showing := false
var task := -1
var reading: Array = []
var again := false
var _pen_t := 0.0

func _init(g) -> void: game = g

func _ready() -> void:
	layer = 5
	add_to_group("scratch")
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.color = Color(0.02, 0.012, 0.01, 1.0)
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(book)
	art.texture = load("res://art/journal/open.webp") if ResourceLoader.exists("res://art/journal/open.webp") else null
	art.size = ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(art)
	plate.position = Vector2(LEFT.position.x + 20, 470)
	plate.size = Vector2(LEFT.size.x - 40, 330)
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(plate)
	chart.texture = load("res://art/journal/map.webp") if ResourceLoader.exists("res://art/journal/map.webp") else null
	chart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chart.position = RIGHT.position
	chart.size = RIGHT.size
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chart.hide()
	book.add_child(chart)
	sheet.position = RIGHT.position
	sheet.size = RIGHT.size
	book.add_child(sheet)
	sheet.inked.connect(_inked)
	ship.material = Kit.shader("ink")
	ship.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ship.draw.connect(_ship)
	sheet.add_child(ship)
	_label(head, "IMFellEnglish-Italic", 54, Vector2(LEFT.position.x, 150), Vector2(LEFT.size.x, 70))
	_label(note, "LaBelleAurore", 43, Vector2(LEFT.position.x + 8, 226), Vector2(LEFT.size.x - 16, 300))
	note.add_theme_constant_override("line_spacing", -12)
	_label(guess, "HomemadeApple", 40, Vector2(LEFT.position.x, 560), Vector2(LEFT.size.x, 80))
	_label(does, "IMFellEnglish-Italic", 31, Vector2(LEFT.position.x + 4, 636), Vector2(LEFT.size.x - 8, 80))
	book.add_child(others)
	others.position = Vector2(LEFT.position.x, 706)
	others.size = Vector2(LEFT.size.x, 170)
	others.add_theme_constant_override("h_separation", 10)
	others.add_theme_constant_override("v_separation", 8)
	seal.texture_normal = load("res://art/journal/seal.webp") if ResourceLoader.exists("res://art/journal/seal.webp") else null
	seal.ignore_texture_size = true
	seal.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	seal.position = Vector2(1590, 716)
	seal.size = Vector2(230, 230)
	seal.pivot_offset = seal.size * 0.5
	seal.focus_mode = Control.FOCUS_NONE
	book.add_child(seal)
	seal.pressed.connect(_press)
	_label(seal_text, "Cinzel", 25, Vector2(0, 88), Vector2(230, 60))
	seal_text.reparent(seal)
	seal_text.position = Vector2(0, 84)
	seal_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_text.add_theme_color_override("font_color", Color("ffe9d2"))
	seal_text.add_theme_color_override("font_outline_color", Color(0.25, 0.03, 0.02, 0.8))
	seal_text.add_theme_constant_override("outline_size", 7)
	for b: Array in [[undo, "take back a line", Vector2(770, 868)], [wipe, "begin again", Vector2(1030, 868)], [shut, "close the book", Vector2(1270, 868)], [pages_b, "my pages", Vector2(LEFT.position.x, 868)]]:
		_ink_button(b[0], b[1], 32)
		book.add_child(b[0])
		b[0].position = b[2]
	undo.pressed.connect(func():
		sheet.undo()
		game.sound.fx("scratch", -16.0))
	wipe.pressed.connect(func():
		sheet.wipe()
		game.sound.fx("page", -10.0)
		_inked())
	shut.pressed.connect(func(): _end({"closed": true}))
	pages_b.pressed.connect(func(): show_pages(0))
	turn_.texture = load("res://art/journal/leaf.webp") if ResourceLoader.exists("res://art/journal/leaf.webp") else null
	turn_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	turn_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn_.position = Vector2(716, 96)
	turn_.size = Vector2(1120, 890)
	book.add_child(turn_)
	turn_.hide()
	book.add_child(gallery)
	gallery.hide()
	root.resized.connect(layout)
	root.hide()
	layout()

func _label(l: Label, f: String, size: int, at: Vector2, box: Vector2) -> void:
	game.ui.style(l, f, size, BROWN)
	l.position = at
	l.size = box
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book.add_child(l)

func _ink_button(b: Button, text: String, size: int) -> void:
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	game.ui.style(b, "IMFellEnglish-Italic", size, BROWN)
	b.add_theme_color_override("font_pressed_color", Color("9a3a1c"))
	b.add_theme_color_override("font_hover_color", BROWN)
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.45, 0.30, 0.16, 0.10)
	e.border_color = Color(0.30, 0.18, 0.10, 0.55)
	e.border_width_bottom = 2
	e.set_corner_radius_all(3)
	e.content_margin_left = 16
	e.content_margin_right = 16
	e.content_margin_top = 6
	e.content_margin_bottom = 10
	for s in ["normal", "hover", "pressed", "disabled"]: b.add_theme_stylebox_override(s, e)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func layout() -> void:
	var s := root.size
	var k := maxf(s.x / ART.x, s.y / ART.y)
	# On a long phone keep the writing on the glass: fit the pages' height rather than the table's width.
	k = minf(k, s.y / 860.0)
	book.scale = Vector2.ONE * k
	book.position = (s - ART * k) * 0.5
	if ART.x * k < s.x: book.position.x = (s.x - ART.x * k) * 0.5

func scratch(v: float) -> void: game.sound.fx("scratch", clampf(-26.0 + v * 0.6, -26.0, -13.0), 0.2)

# ---------------------------------------------------------------- opening the book
## o: mode (free, order, sell, trace, last, map), title, note, seal, ghost, old, art, must (no closing)
func ask(o: Dictionary) -> Dictionary:
	opts = o
	word = ""
	chance = 0.0
	reading = []
	sheet.wipe()
	sheet.open = true
	sheet.ghost = o.get("ghost", [])
	sheet.show_ghost = 1.0 if o.mode in ["trace"] else 0.0
	chart.visible = o.mode == "map" and chart.texture != null
	sail = -1.0
	ship.queue_redraw()
	sheet.old = [] if chart.visible else o.get("old", [])
	undo.visible = o.mode != "map"
	wipe.visible = o.mode != "map"
	shut.position = Vector2(LEFT.position.x if o.mode == "map" else 1270.0, 868)
	sheet.limit = 40
	head.text = o.get("title", "")
	note.text = o.get("note", "")
	guess.text = ""
	does.text = o.get("hint", "")
	plate.texture = o.get("art", null)
	plate.modulate = Color(1, 1, 1, 0.85)
	seal_text.text = o.get("seal", "Make it")
	seal.hide()
	shut.visible = not o.get("must", false)
	pages_b.visible = o.mode in ["free", "sell"] and not game.save.pages.is_empty()
	gallery.hide()
	for c in others.get_children(): c.queue_free()
	if o.mode == "free" and plate.texture == null: _offer_all()
	await _rise()
	return await finished

func _rise() -> void:
	showing = true
	root.show()
	game.sound.fx("book", -4.0)
	if game.quick: return
	layout()
	var home := book.position
	root.modulate.a = 0.0
	book.position = home + Vector2(0, root.size.y * 0.55)
	book.rotation = 0.05
	note.visible_ratio = 0.0
	head.visible_ratio = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(root, "modulate:a", 1.0, 0.22)
	t.tween_property(book, "position", home, 0.5)
	t.tween_property(book, "rotation", 0.0, 0.5)
	t.tween_property(head, "visible_ratio", 1.0, 0.5).set_delay(0.35)
	t.tween_property(note, "visible_ratio", 1.0, 0.9).set_delay(0.45)
	# The book covers everything: stop drawing the world under it.
	t.tween_callback(func(): get_viewport().disable_3d = showing).set_delay(0.55)
	leaf()

## Turn a leaf.
func leaf() -> void:
	if turn_.texture == null or game.quick: return
	turn_.show()
	turn_.scale = Vector2(1, 1)
	turn_.modulate = Color(1, 1, 1, 1)
	turn_.pivot_offset = Vector2(0, 445)
	game.sound.fx("page", -6.0)
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(turn_, "scale", Vector2(0.02, 1.06), 0.26).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(turn_, "modulate", Color(0.62, 0.58, 0.52), 0.26)
	t.tween_property(turn_, "scale", Vector2(-0.60, 1.0), 0.26).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(turn_, "modulate", Color(0.95, 0.93, 0.9, 0.0), 0.28)
	t.tween_callback(turn_.hide)

func _end(r: Dictionary) -> void:
	if not showing: return
	showing = false
	get_viewport().disable_3d = false
	r.merge({"word": word, "chance": chance, "strokes": sheet.strokes.duplicate(true), "length": sheet.ink_length()})
	if not game.quick:
		game.sound.fx("book_shut", -5.0)
		var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		t.tween_property(root, "modulate:a", 0.0, 0.28)
		t.tween_property(book, "position:y", book.position.y + root.size.y * 0.35, 0.28)
		await t.finished
	root.hide()
	layout()
	finished.emit(r)

func _press() -> void:
	if not seal.visible or not showing: return
	game.sound.fx("seal", -2.0)
	sheet.open = false
	if not game.quick:
		var t := create_tween()
		t.tween_property(seal, "scale", Vector2.ONE * 0.86, 0.07)
		t.tween_property(seal, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await t.finished
	if opts.mode == "map" and not game.quick: await _sail_there()
	_end({"closed": false})

## The little ship goes the way you drew.
func _sail_there() -> void:
	game.sound.fx("splash", -14.0)
	var t := create_tween()
	t.tween_method(func(v: float):
		sail = v
		ship.queue_redraw(), 0.0, 1.0, 3.0).set_trans(Tween.TRANS_SINE)
	await t.finished

func _ship() -> void:
	if sail < 0.0 or sheet.strokes.is_empty(): return
	var s: PackedVector2Array = Sheet.points([sheet.strokes[-1]], 6.0)
	if s.size() < 2: return
	var x := sail * (s.size() - 1)
	var i := mini(int(x), s.size() - 2)
	var p := s[i].lerp(s[i + 1], x - i)
	var d := s[mini(i + 6, s.size() - 1)] - s[maxi(0, i - 6)]
	var u := sheet.unit()
	var flip := -1.0 if d.x < 0.0 else 1.0
	ship.draw_set_transform(p * u, 0.10 * sin(sail * 34.0) + clampf(d.y / maxf(20.0, absf(d.x)), -0.5, 0.5) * 0.35 * flip, Vector2(flip, 1.0))
	var c := Color(0.35, 0, 0, 1)
	var flying: bool = opts.get("seal", "") == "Fly"
	if flying:
		ship.draw_circle(Vector2(0, -34) * u, 17.0 * u, Color(0, 0, 0, 0.55), true, -1.0, true)
		Sheet.stroke(ship, OldHand.arc(Vector2(0, -34), Vector2(17, 19), 0, 360, 26), u, 4.0, c, false)
		for l: Array in [[Vector2(-13, -21), Vector2(-6, -4)], [Vector2(13, -21), Vector2(6, -4)], [Vector2(-7, -4), Vector2(7, -4)], [Vector2(-6, -4), Vector2(-5, 5)], [Vector2(6, -4), Vector2(5, 5)], [Vector2(-5, 5), Vector2(5, 5)]]: Sheet.stroke(ship, PackedVector2Array(l), u, 4.0, c, false)
		return
	ship.draw_colored_polygon(PackedVector2Array([Vector2(-19, -6) * u, Vector2(-12, 5) * u, Vector2(13, 5) * u, Vector2(21, -8) * u]), Color(0.1, 0, 0, 0.95))
	Sheet.stroke(ship, PackedVector2Array([Vector2(0, -6), Vector2(0, -40)]), u, 4.0, c, false)
	ship.draw_colored_polygon(PackedVector2Array([Vector2(3, -38) * u, Vector2(19, -13) * u, Vector2(3, -11) * u]), Color(0, 0.35, 0, 0.9))
	ship.draw_colored_polygon(PackedVector2Array([Vector2(-3, -34) * u, Vector2(-14, -12) * u, Vector2(-3, -11) * u]), Color(0, 0.35, 0, 0.9))

# ---------------------------------------------------------------- reading what was drawn
func _inked() -> void:
	if sheet.strokes.is_empty():
		seal.hide()
		guess.text = ""
		does.text = opts.get("hint", "")
		plate.modulate.a = 0.85
		for c in others.get_children(): c.queue_free()
		if opts.mode == "free" and plate.texture == null: _offer_all()
		return
	match opts.mode:
		"trace": _follow()
		"map": _route()
		_:
			plate.modulate.a = 0.0
			_read()

func _read() -> void:
	if task != -1:
		again = true
		return
	var copy := sheet.strokes.duplicate(true)
	if game.quick:
		reading = Hand.read(copy)
		_said()
		return
	task = WorkerThreadPool.add_task(func(): reading = Hand.read(copy))

func _process(_dt: float) -> void:
	if task != -1 and WorkerThreadPool.is_task_completed(task):
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1
		if again:
			again = false
			_read()
		elif showing: _said()

const PLAIN := ["circle", "square", "triangle", "zigzag", "squiggle", "line"]
func _said() -> void:
	if reading.is_empty() or sheet.strokes.is_empty(): return
	var list := reading.filter(func(r): return r[0] not in PLAIN)
	# In a place that needs a crossing, a bridge is likelier than a sword.
	if opts.mode == "free":
		for r in list: r[1] *= 1.0 if Maker.kind_of(r[0]) != "curio" else 0.45
		list.sort_custom(func(a, b): return a[1] > b[1])
	pick(list[0][0], list[0][1])
	for c in others.get_children(): c.queue_free()
	for i in range(1, mini(4, list.size())): _other(list[i][0], "or " + spoken(list[i][0]) + "?", list[i][1])
	if opts.mode == "free":
		var b := Button.new()
		_ink_button(b, "none of these", 27)
		others.add_child(b)
		b.pressed.connect(_offer_all)

static func spoken(w: String) -> String:
	if w in ["stairs", "lightning"]: return w
	return ("an " if w[0] in "aeiou" else "a ") + w

func _other(w: String, text: String, p: float) -> void:
	var b := Button.new()
	_ink_button(b, text, 28)
	others.add_child(b)
	b.pressed.connect(func():
		game.sound.fx("scratch", -10.0)
		pick(w, maxf(p, 0.35)))

func _offer_all() -> void:
	for c in others.get_children(): c.queue_free()
	if sheet.strokes.is_empty():
		does.text = "Draw anything. The book will know it."
		return
	for e in EASY: _other(e[0], e[1], 0.35)

func pick(w: String, p: float) -> void:
	word = w
	chance = p
	guess.text = spoken(w) + ("." if p > 0.4 else "?")
	guess.visible_ratio = 0.0
	create_tween().tween_property(guess, "visible_ratio", 1.0, 0.35)
	does.text = Maker.DOES[Maker.kind_of(w)] if opts.mode == "free" else opts.get("hint", "")
	_show_seal()

func _show_seal() -> void:
	if seal.visible: return
	seal.show()
	seal.scale = Vector2.ONE * 1.6
	seal.modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(seal, "scale", Vector2.ONE, 0.3)
	t.tween_property(seal, "modulate:a", 1.0, 0.2)

func _follow() -> void:
	chance = Sheet.follow(sheet.strokes, sheet.ghost)
	word = "trace"
	var enough: float = opts.get("enough", 0.74)
	guess.text = "Yes. That's it." if chance > enough + 0.12 else ("Nearly there." if chance > enough else ("Go on." if chance > 0.3 else "Follow the old line."))
	if chance > enough: _show_seal()
	else: seal.hide()

func _route() -> void:
	var a: Vector2 = opts.from
	var b: Vector2 = opts.to
	var s: PackedVector2Array = sheet.strokes[-1]
	if sheet.strokes.size() > 1:
		sheet.strokes = [s]
		sheet.ages = [0.0]
	if s[0].distance_to(a) < 130.0 and s[-1].distance_to(b) < 130.0:
		guess.text = "That will do."
		word = "route"
		_show_seal()
	else:
		guess.text = "From here, to there."
		seal.hide()

# ---------------------------------------------------------------- everything you ever drew
func show_pages(from: int) -> void:
	leaf()
	gallery.show()
	for c in gallery.get_children(): c.queue_free()
	var cover := TextureRect.new()
	cover.texture = art.texture
	cover.size = ART
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	gallery.add_child(cover)
	var pages: Array = game.save.pages
	for i in 9:
		var k := pages.size() - 1 - from - i
		if k < 0: break
		var left := i < 3
		var col := i % 2 if left else (i - 3) % 3
		var row := i / 2 if left else (i - 3) / 3
		var cell := Vector2(265, 250) if left else Vector2(330, 330)
		var at := (LEFT.position if left else RIGHT.position) + Vector2(col * (cell.x + 14), 20 + row * (cell.y + 40))
		if left and i == 2: at.x += 140
		var p := PageView.new()
		p.strokes = pages[k].s
		p.position = at
		p.size = cell
		gallery.add_child(p)
		var l := Label.new()
		game.ui.style(l, "LaBelleAurore", 28, BROWN)
		l.text = pages[k].n
		l.position = at + Vector2(0, cell.y - 6)
		l.size = Vector2(cell.x, 40)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gallery.add_child(l)
	var back := Button.new()
	_ink_button(back, "back to the blank page", 30)
	back.position = Vector2(LEFT.position.x, 868)
	back.pressed.connect(func():
		gallery.hide()
		leaf())
	gallery.add_child(back)
	if pages.size() > from + 9:
		var more := Button.new()
		_ink_button(more, "older", 30)
		more.position = Vector2(1640, 868)
		more.pressed.connect(func(): show_pages(from + 9))
		gallery.add_child(more)
