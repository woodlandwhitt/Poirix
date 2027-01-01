extends Node
## Plays the game without a hand. --test walks the whole story; --shots takes pictures.
var game
var args: PackedStringArray
var out := "res://build/shots"

func _init(g, a: PackedStringArray) -> void:
	game = g
	args = a

func opt(name_: String, d := "") -> String:
	for a in args:
		if a.begins_with("--" + name_ + "="): return a.split("=", true, 1)[1]
	return d

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	out = opt("out", ProjectSettings.globalize_path(out))
	if "--test" in args: _test.call_deferred()
	else: _shots.call_deferred()

func snap(name_: String, frames := 12) -> void:
	for i in frames: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name_], 0.9)
	print("SHOT ", name_, "  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

## --chapter=1 --cams="name:x,y,z,tx,ty,tz,fov;..." --do="call;call"
func _shots() -> void:
	var c := int(opt("chapter", "1"))
	game.save.quality = int(opt("quality", "1"))
	for f in opt("flags").split(",", false): game.save.flags[f.split(":")[0]] = int(f.split(":")[1])
	if opt("heavy") != "": game.save.heavy = true
	game.menu.hide_all()
	game.live = true
	if c == 0:
		game.menu.title()
		await snap("title", 40)
		get_tree().quit()
		return
	game.world = load(game.PLACES[c]).new(game)
	game.add_child(game.world)
	game.world.build()
	game.settings()
	var s: Array = game.world.start_at()
	game.player.put(s[0], s[1])
	game.ui.black.color.a = 0.0
	game.playing = true
	if opt("do") != "":
		for line in opt("do").split(";", false):
			if line.begins_with("wait"):
				for i in int(line.substr(4)): await get_tree().process_frame
				continue
			if line.begins_with("snap "):
				await snap(line.substr(5), 2)
				continue
			if line.begins_with("await "):
				line = line.substr(6)
				var w := Expression.new()
				if w.parse(line, ["game", "world", "bot"]) != OK: print("BAD ", line, " ", w.get_error_text())
				await w.execute([game, game.world, self], self)
				continue
			var e := Expression.new()
			if e.parse(line, ["game", "world", "bot"]) != OK: print("BAD ", line, " ", e.get_error_text())
			e.execute([game, game.world, self], self)
			if e.has_execute_failed(): print("FAILED ", line, " ", e.get_error_text())
	if opt("clean") != "":
		game.ui.lens("vignette", 0.0)
		game.ui.lens("grain", 0.0)
	if opt("cams") == "": await snap("start", 20)
	for v in opt("cams").split(";", false):
		var p := v.split(":")
		var n := p[1].split_floats(",")
		game.playing = opt("hud") != ""
		game.ui.hud.visible = opt("hud") != ""
		game.director.on = true
		game.director.cam.current = true
		game.director.shot = {}
		game.director.lens.dof_blur_far_enabled = n.size() > 7 and n[7] > 0.0
		if n.size() > 7:
			game.director.lens.dof_blur_far_distance = n[7]
			game.director.lens.dof_blur_far_transition = n[7] * 1.4
		game.director.cam.look_at_from_position(Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]))
		game.director.cam.fov = n[6] if n.size() > 6 else 60.0
		await snap(p[0], int(opt("frames", "8")))
	print("DONE")
	OS.kill(OS.get_process_id())      # Leaving politely takes minutes on a software renderer.

func doodle(w: String) -> Array:
	var c := Vector2(500, 390)
	match w:
		"span": return [PackedVector2Array([Vector2(100, 460), Vector2(300, 380), Vector2(500, 350), Vector2(700, 380), Vector2(900, 460)]), PackedVector2Array([Vector2(100, 520), Vector2(900, 520)])]
		"box": return [PackedVector2Array([Vector2(250, 200), Vector2(750, 200), Vector2(750, 600), Vector2(250, 600), Vector2(250, 205)])]
		"wing": return [PackedVector2Array([Vector2(500, 330), Vector2(350, 230), Vector2(120, 260), Vector2(60, 380), Vector2(260, 400), Vector2(420, 460), Vector2(500, 600), Vector2(580, 460), Vector2(740, 400), Vector2(940, 380), Vector2(880, 260), Vector2(650, 230), Vector2(500, 330)])]
		"balloon": return [OldHand.arc(Vector2(500, 300), Vector2(210, 230), 115, 425, 40), PackedVector2Array([Vector2(410, 508), Vector2(450, 640), Vector2(550, 640), Vector2(590, 508)]), PackedVector2Array([Vector2(300, 300), Vector2(700, 300)])]
	return [OldHand.arc(c, Vector2(200, 200), 0, 360, 40)]

## Open the book on a page with something already on it.
func show_book(o: Dictionary, strokes: Array, taps := true) -> void:
	game.journal.ask(o)
	for i in 70: await get_tree().process_frame
	game.journal.sheet.strokes = strokes
	game.journal.sheet.ages = strokes.map(func(_s): return 3.0)
	game.journal.sheet.queue_redraw()
	if taps: game.journal._inked()
	for i in 90: await get_tree().process_frame

func make(word: String, d: String) -> void:
	for q in 1: await game.made({"word": word, "strokes": doodle(d), "chance": 0.9, "length": 1500.0, "closed": false})

# ---------------------------------------------------------------- the whole story, at a run
var bad := []
func check(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok: bad.append(what)

func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func until(f: Callable, what: String, most := 900) -> bool:
	for i in most:
		if f.call():
			check(true, what)
			return true
		await get_tree().physics_frame
	check(false, what)
	return false

func spot_named(label: String) -> Dictionary:
	for s: Dictionary in game.world.spots:
		if s.on and s.label.begins_with(label): return s
	return {}

func go(at: Vector3, yaw := 0.0) -> void:
	game.player.put(at, yaw)
	await ticks(6)

func _test() -> void:
	var p: Player = game.player
	print("READING")
	Hand.ready()
	var seen := Hand.read(doodle("balloon"))
	check(seen.size() == 5 and seen[0][1] > 0.0, "the book reads a drawing: " + str(seen[0]))
	check(Sheet.follow(OldHand.iris(), OldHand.iris()) > 0.95, "a perfect trace scores")
	check(Sheet.follow(OldHand.quills(), OldHand.upper_lip()) < 0.55, "a wrong one does not")
	print("ONE")
	game.save.fresh()
	await game.enter(1)
	await until(func(): return game.playing, "you wake")
	await go(Vector3(0, 1.6, 9.0))
	await make("bridge", "span")
	check(game.maker.made.size() == 1 and game.maker.made[0].get_meta("ends")[1].z < -5.5, "a bridge reaches the far side")
	p.stick = Vector2(0, -1)
	await until(func(): return p.global_position.z < -8.0, "you can walk across it", 1200)
	p.stick = Vector2.ZERO
	check(p.global_position.y > 1.0, "without falling through")
	await go(Vector3(0, 1.7, 9.0))
	p.global_position = Vector3(0, 1.7, 12.0)
	game.maker.clear()
	await go(Vector3(5.0, game.world.land_near(Vector3(5, 0, 13)) + 0.2, 13))
	await make("sailboat", "box")
	check(p.mode == Player.BOAT, "a boat takes you aboard")
	p.stick = Vector2(0, -1)
	await until(func(): return p.mode == Player.WALK, "and puts you ashore", 1500)
	p.stick = Vector2.ZERO
	await go(Vector3(0, 1.7, -8.0))
	await until(func(): return game.save.flags.get("c1", 0) == 1, "the story sees you cross")
	await go(game.world.mara.global_position + Vector3(0, 0.3, 2.2))
	await until(func(): return not spot_named("Light").is_empty(), "Mara asks for a way up")
	await go(game.world.TOWER + Vector3(-5.5, game.world.land_near(game.world.TOWER + Vector3(-5.5, 0, 0)) + 0.2, 0.0), -PI / 2)
	await make("ladder", "box")
	check(game.maker.made[-1].has_meta("ladder"), "a ladder stands")
	var top: Vector3 = game.maker.made[-1].get_meta("ladder").top
	check(top.y > 8.0, "and reaches the gallery at %.1f" % top.y)
	p.stick = Vector2(0, -1)
	await until(func(): return p.global_position.y > top.y - 0.2 and p.mode == Player.WALK, "and can be climbed", 1500)
	p.stick = Vector2.ZERO
	await ticks(20)
	check(p.global_position.y > 7.5, "to stand on the gallery")
	var s := spot_named("Light")
	check(not s.is_empty() and s.at.distance_to(p.global_position + Vector3.UP) < s.r, "within reach of the lamp")
	s.fn.call()
	await until(func(): return game.world.boss.stage == "calm", "the Tide Keeper is finished", 6000)
	await until(func(): return not spot_named("Set out").is_empty(), "and you may leave")
	print("TWO")
	await game.next(2)
	await until(func(): return game.save.flags.has("c2") or not spot_named("Speak").is_empty() or game.world.vance != null, "the market is there")
	await go(game.world.vance.global_position + Vector3(0, 0.3, 2.8))
	await until(func(): return not spot_named("Draw for").is_empty(), "Vance will deal")
	for w: String in game.world.WANTS:
		game.world._deliver(w, doodle("box"))
		game.world._paid(15, {"word": "key", "strokes": doodle("box")}, w)
	check(game.save.crowns == 60, "four sales make sixty crowns")
	await game.world._vance()
	check(game.save.heavy, "which buys heavy ink")
	check(game.world.hung >= 4, "and the drawings hang over the square")
	print("THREE")
	await game.next(3)
	await until(func(): return game.playing, "the gale")
	for i in 5:
		var q: Array = game.world.STACKS[i]
		check(game.world.land_near(Vector3(q[0], 0, q[1])) > q[3] - 2.0, "stack %d stands" % i)
	await make("bridge", "span")
	await go(Vector3(-0.8, game.world.land_near(Vector3(-0.8, 0, -7)) + 0.3, -7.0), 0.08)
	await make("bridge", "span")
	check(game.maker.made[-1].get_meta("ends")[1].z < -22.0, "a bridge spans the first gap")
	await make("bird", "wing")
	check(p.mode == Player.WINGS, "wings lift you")
	await ticks(40)
	check(p.global_position.y > 10.0, "off the ground, at %.1f" % p.global_position.y)
	p.leave_craft()
	await go(Vector3(5, 14, -46))
	await make("hot air balloon", "balloon")
	p.up_held = true
	await until(func(): return p.global_position.y > 24.0, "a balloon climbs the rising air", 1500)
	p.up_held = false
	p.leave_craft()
	await make("umbrella", "balloon")
	check(p.float_on, "an umbrella opens")
	for i in range(1, 5):
		var q: Array = game.world.STACKS[i]
		await go(Vector3(q[0], game.world.land_near(Vector3(q[0], 0, q[1] + 2.0)) + 0.3, q[1] + 2.0))
		await until(func(): return game.world.reached >= i, "stack %d counts" % i, 200)
	await until(func(): return game.world.boss.stage == "calm", "the Heron is finished", 6000)
	print("FOUR")
	await game.next(4)
	await until(func(): return game.playing, "the library")
	await go(game.world.caul.global_position + Vector3(-0.6, 0.3, 2.6))
	await ticks(30)
	var held := 0
	for sl: Dictionary in game.world.slabs: held += int(not sl.col.disabled)
	check(held == 0, "no floor in the dark")
	await go(Vector3(0, 0.8, 12.6))
	await make("lantern", "box")
	await ticks(80)
	held = 0
	for sl: Dictionary in game.world.slabs: held += int(not sl.col.disabled)
	check(held >= 2, "a light brings %d slabs" % held)
	await go(Vector3(0, 0.8, -21.5))
	await until(func(): return game.save.flags.get("c4", 0) == 1, "the hall is crossed")
	await make("key", "box")
	check(game.world.door_open, "a key opens the door")
	await go(Vector3(0, 0.8, -29.0))
	await until(func(): return game.world.boss.stage == "calm", "the Archivist is finished", 6000)
	print("FIVE")
	await game.next(5)
	await until(func(): return game.playing, "the last page")
	await go(Vector3(0, 0.1, -2.5))
	await until(func(): return game.save.finished, "the story ends", 9000)
	check(game.save.ending == "gave", "with the page given away")
	await ticks(30)
	print("POIRIX PASS" if bad.is_empty() else "POIRIX FAILED %s" % str(bad))
	get_tree().quit(0 if bad.is_empty() else 1)

## What costs what.
func weigh(root: Node = null) -> void:
	var sum := {}
	var total := 0
	for n in (root if root else game.world).find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D else null)
		if m == null: continue
		var t := 0
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			t += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
		var c: int = n.multimesh.instance_count if n is MultiMeshInstance3D else 1
		var k := "%s x%d" % [m.resource_path.get_file() if m.resource_path else m.get_class(), t]
		if n.name.begins_with("@") == false: k = n.name + " " + k
		sum[k] = sum.get(k, 0) + t * c
		total += t * c
	var l := []
	for k in sum: l.append([sum[k], k])
	l.sort_custom(func(a, b): return a[0] > b[0])
	print("WEIGHT ", total)
	for i in mini(22, l.size()): print("   ", l[i][0], "  ", l[i][1])

func sown() -> void:
	for n in game.world.get_children():
		if n is MultiMeshInstance3D: print("SOWN ", n.multimesh.instance_count, " ", n.multimesh.mesh.resource_path.get_file(), " box ", n.get_aabb(), " first ", n.multimesh.get_instance_transform(0), " mesh ", n.multimesh.mesh.get_aabb(), " vis ", n.visibility_range_end)

func maplines() -> Array: return OldHand.map_lines()

## A close look at somebody, part of the way through a line. sec < 0 is at rest.
func face(who: Actor, sec: float, shut := 0.0, near := 1.0) -> void:
	game.director.on = true
	game.director.cam.current = true
	game.playing = false
	game.ui.hud.hide()
	game.director.on_face(who, 1.0, near)
	var l: String = opt("line", "f1")
	for i in 14:
		if sec >= 0.0:
			who.play = FileAccess.get_file_as_bytes("res://art/talk/%s.bin" % l)
			who.talking = true
			who.clock = sec
		who.next_blink = 3.0
		await get_tree().process_frame
	who.set_process(false)
	who.dress("shut", shut)
	for i in 2: await get_tree().process_frame
	who.set_process.call_deferred(shut == 0.0)

## Somebody from head to foot, from dist away at angle deg.
func whole(who: Actor, dist: float, deg: float) -> void:
	game.playing = false
	game.ui.hud.hide()
	game.director.on = true
	game.director.shot = {}
	game.director.lens.dof_blur_far_enabled = false
	game.director.cam.current = true
	var p := who.global_position + Vector3.UP * 1.05
	game.director.cam.fov = 50.0
	game.director.cam.look_at_from_position(p + Vector3(sin(deg_to_rad(deg)), 0.12, cos(deg_to_rad(deg))) * dist, p)
	for i in 24: await get_tree().process_frame

func book_trace(id: String) -> void:
	var g: Array = OldHand.iris() if id == "eye" else (OldHand.quills() if id == "wing" else OldHand.upper_lip())
	await show_book({"mode": "trace", "title": "The Tide Keeper", "note": "I never gave it anything to see with.", "ghost": g, "seal": "Finish", "enough": 0.74}, g.slice(0, g.size() / 2), false)

func book_map() -> void:
	var a: Vector2 = OldHand.MAP.crossing
	var b: Vector2 = OldHand.MAP.market
	var l := PackedVector2Array()
	for i in 30: l.append(a.lerp(b, i / 29.0) + Vector2(sin(i * 0.4) * 30.0, cos(i * 0.3) * 22.0) * sin(i / 29.0 * PI))
	await show_book({"mode": "map", "title": "The way there", "note": "I never drew the roads. I thought people would rather find their own.", "from": a, "to": b, "old": OldHand.map_lines(), "hint": "Draw your route, from the Crossing to Saltmarket.", "seal": "Go"}, [l])

func near_boss(from: Vector3, look: Vector3, fov: float) -> void:
	game.playing = false
	game.ui.hud.hide()
	game.director.on = true
	game.director.shot = {}
	game.director.lens.dof_blur_far_enabled = false
	game.director.cam.current = true
	game.director.cam.fov = fov
	var b: Vector3 = game.world.boss.global_position
	game.director.cam.look_at_from_position(b + from, b + look)
	for i in 14: await get_tree().process_frame

## Look at the last thing made.
func thing(from: Vector3, up := 1.0, fov := 55.0) -> void:
	game.playing = false
	game.ui.hud.hide()
	game.director.on = true
	game.director.shot = {}
	game.director.cam.current = true
	game.director.cam.fov = fov
	var t: Node3D = game.maker.made[-1] if not game.maker.made.is_empty() else game.player
	var c: Vector3 = t.global_position if t.global_position.length() > 0.5 else game.player.global_position
	game.director.cam.look_at_from_position(c + from, c + Vector3.UP * up)
	for i in 24: await get_tree().process_frame

func stand(x: float, y: float, z: float, yaw := 0.0) -> void:
	game.player.put(Vector3(x, y, z), deg_to_rad(yaw))
	for i in 6: await get_tree().physics_frame

## Watch a scene, and keep stills of it: "waking@2,5,9". Answers whatever it is asked.
func film(what: String, name_: String, at: Array) -> void:
	game.playing = true
	game.world.call(what)
	var t := 0.0
	var i := 0
	while i < at.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= at[i]:
			await snap("%s%d" % [name_, i], 0)
			i += 1
			for b in game.ui.choices.get_children():
				if b is Button and game.ui.choices.visible: b.pressed.emit()

## The credits, with some drawings in them.
func credits() -> void:
	game.ui.hud.hide()
	game.ui.black.color.a = 0.0
	for w: Array in [["a bridge", "span"], ["a balloon", "balloon"], ["wings", "wing"], ["the keeper's eye", "x"]]: game.save.page(w[0], doodle(w[1]))
	var e := load("res://src/epilogue.gd").new(game) as Node
	game.add_child(e)
	e.play()
	for i in 120: await get_tree().process_frame
	await snap("cr0", 0)
	game.director.skipping = true
	for i in 12: await get_tree().process_frame
	for k in 3:
		for i in 90: await get_tree().process_frame
		await snap("cr%d" % (k + 1), 0)
