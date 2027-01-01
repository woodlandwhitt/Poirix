extends CanvasLayer
## Afterwards. Three voices, the coast put back, and every page you filled.
var game
var pic := TextureRect.new()
var mat: ShaderMaterial
var roll := Control.new()
func _init(g) -> void: game = g

const CREDITS := [
	["Poirix", ""], ["", "WhitCo Productions"], ["Drawn by", "you"], ["", ""],
	["The voices", "Every voice was made by a machine and belongs to nobody. VoxCPM2 by OpenBMB, from Hugging Face"],
	["The faces", "None of them exists. FLUX.2 klein by Black Forest Labs. Moved by Ditto, by Ant Group"],
	["The coast", "Photographed stones, ships, trees and skies from Poly Haven, given away for nothing"],
	["The sea and the weather", "Recordings from OpenGameArt, in the public domain"],
	["The book that reads", "Taught with Quick, Draw! sketches by millions of strangers, collected by Google"],
	["The letters", "IM Fell English, EB Garamond, Cinzel, La Belle Aurore, Homemade Apple"],
	["Made with", "Godot Engine"], ["", ""], ["", "Nothing drawn is ever quite finished."], ["", "Let some of them go."]]

func play() -> void:
	layer = 4
	mat = Kit.shader("drawn", {"page": load("res://art/tex/vellum.jpg"), "k": 0.0})
	pic.material = mat
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(pic)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var d: Director = game.director
	d.on = true
	d.skipping = false
	game.playing = false
	game.ui.layer = 5
	game.ui.skip.show()
	game.sound.weather({"waves": -16.0})
	game.sound.score("finished" if game.save.ending == "gave" else "title", -10.0, 2.0)
	game.ui.lens("white", 0.0)
	for q: Array in [[4, "e1"], [5, "e2"], [6, "e3"]]:
		if d.skipping: break
		pic.texture = load("res://art/journal/plate_%d.webp" % q[0]) if ResourceLoader.exists("res://art/journal/plate_%d.webp" % q[0]) else null
		mat.set_shader_parameter("k", 0.0)
		create_tween().tween_method(func(k: float): mat.set_shader_parameter("k", k), 0.0, 1.0, 5.0)
		pic.pivot_offset = pic.size * 0.5
		pic.scale = Vector2.ONE
		create_tween().tween_property(pic, "scale", Vector2.ONE * 1.07, 12.0)
		await d.wait(0.8)
		await d.say(q[1], null, 1.6)
	d.skipping = false
	await _credits()
	game.ui.layer = 2
	game.ui.skip.hide()
	d.on = false
	game.live = false
	if game.quick:
		queue_free()
		return
	await game.ui.fade(1.0, 1.5)
	if is_instance_valid(game.world):
		game.world.alive = false
		game.world.queue_free()
		game.world = null
	game.menu.title()
	queue_free()

func _credits() -> void:
	if game.quick: return
	pic.texture = null
	mat.set_shader_parameter("k", 0.0)
	pic.scale = Vector2.ONE
	add_child(roll)
	var s: Vector2 = game.ui.root.size
	roll.position = Vector2(0, s.y)
	var y := 0.0
	var pages: Array = game.save.pages
	var each := maxf(1.0, float(pages.size()) / CREDITS.size())
	var k := 0
	for i in CREDITS.size():
		var a := Label.new()
		var b := Label.new()
		game.ui.style(a, "Cinzel" if i else "IMFellEnglish-Regular", 17 if i else 96, Color("6b4526"))
		game.ui.style(b, "IMFellEnglish-Italic", 30, Color("2a1a10"))
		a.text = CREDITS[i][0]
		b.text = CREDITS[i][1]
		for l: Label in [a, b]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size = Vector2(620, 40)
			roll.add_child(l)
		a.position = Vector2(s.x * 0.5 - 310, y)
		y += 120.0 if i == 0 else (28.0 if a.text != "" else 0.0)
		b.position = Vector2(s.x * 0.5 - 310, y)
		y += 118.0
		# Your own drawings, up both margins, in the order you made them.
		while k < int((i + 1) * each) and k < pages.size():
			var p := PageView.new()
			p.strokes = pages[k].s
			p.size = Vector2(210, 170)
			p.position = Vector2(s.x * 0.5 + (-560.0 if k % 2 else 350.0), y - 150.0 + (k % 3) * 24.0)
			roll.add_child(p)
			var l := Label.new()
			game.ui.style(l, "LaBelleAurore", 24, Color("4a2f1c"))
			l.text = pages[k].n
			l.position = p.position + Vector2(0, 168)
			l.size = Vector2(210, 30)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			roll.add_child(l)
			k += 1
			if k % 2 == 0: y += 110.0
		y += 26.0
	var time := (y + s.y) / 62.0
	var t := create_tween()
	t.tween_property(roll, "position:y", -y, time)
	while t.is_running() and not game.director.skipping: await get_tree().process_frame
	t.kill()
