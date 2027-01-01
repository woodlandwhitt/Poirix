extends Node3D
## POIRIX. The unmaking of a coast, and the book that can put it back.
const CHAPTERS := [
	["Prologue", ""],
	["One", "The Broken Crossing"], ["Two", "Saltmarket"], ["Three", "The Long Gale"], ["Four", "The Drowned Library"], ["Five", "The Last Page"]]
const PLACES := {1: "res://src/ch1_crossing.gd", 2: "res://src/ch2_saltmarket.gd", 3: "res://src/ch3_gale.gd", 4: "res://src/ch4_library.gd", 5: "res://src/ch5_page.gd"}
var script_: Dictionary
var save := Save.new()
var ui: Ui
var sound: Sound
var journal: Journal
var director: Director
var player: Player
var maker: Maker
var world: World
var menu: Menu
var playing := false
var quick := false            # tests: no waiting, no fades
var calm := false
var live := false
var sun_q := 1
var _use := {}
var _fps_t := 0.0

func _ready() -> void:
	script_ = JSON.parse_string(FileAccess.get_file_as_string("res://story/script.json"))
	var args := OS.get_cmdline_user_args()
	quick = "--test" in args
	save.keep = not quick and not ("--shots" in args)
	if save.keep: save.load_file()
	_keys()
	ui = Ui.new(self)
	add_child(ui)
	sound = Sound.new(self)
	add_child(sound)
	maker = Maker.new(self)
	add_child(maker)
	player = Player.new(self)
	add_child(player)
	director = Director.new(self)
	add_child(director)
	journal = Journal.new(self)
	add_child(journal)
	menu = Menu.new(self)
	add_child(menu)
	settings()
	Hand.ready()
	if quick or "--shots" in args or "--tour" in args:
		add_child(load("res://ci/bot.gd").new(self, args))
		return
	menu.title()

func _keys() -> void:
	for a: Array in [["left", KEY_A], ["right", KEY_D], ["up", KEY_W], ["down", KEY_S], ["jump", KEY_SPACE], ["use", KEY_E], ["book", KEY_TAB], ["pause", KEY_ESCAPE]]:
		if not InputMap.has_action(a[0]): InputMap.add_action(a[0])
		var e := InputEventKey.new()
		e.physical_keycode = a[1]
		InputMap.action_add_event(a[0], e)

func settings() -> void:
	calm = save.calm
	AudioServer.set_bus_mute(0, save.mute)
	var v := get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = SHARP[save.quality]
	_slow = 0.0
	_frames = 0
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][save.quality]
	v.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X][save.quality]
	v.mesh_lod_threshold = [2.5, 1.4, 1.0][save.quality]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 3072][save.quality], true)
	Engine.max_fps = [30, 60, 60][save.quality]
	if world and not world.sky.is_empty(): (world.sky.sun as DirectionalLight3D).shadow_enabled = save.quality > 0

## Keep it smooth: give up a little sharpness when the phone is struggling, and take it back when it is not.
const SHARP := [0.62, 0.80, 1.0]
var _slow := 0.0
var _frames := 0
func _pace(dt: float) -> void:
	if quick or not live or get_viewport().disable_3d or not OS.has_feature("mobile"): return
	_slow += dt
	_frames += 1
	if _slow < 2.0: return
	var fps := _frames / _slow
	_slow = 0.0
	_frames = 0
	var v := get_viewport()
	var most: float = SHARP[save.quality]
	var goal_ := 28.0 if save.quality == 0 else 40.0
	if fps < goal_ * 0.55 and save.quality > 0 and v.scaling_3d_scale <= 0.52:
		save.quality -= 1
		settings()
	elif fps < goal_: v.scaling_3d_scale = maxf(0.5, v.scaling_3d_scale - (0.10 if fps < goal_ * 0.7 else 0.05))
	elif fps > goal_ * 1.35 or (save.quality == 0 and fps > 29.0): v.scaling_3d_scale = minf(most, v.scaling_3d_scale + 0.03)

func view() -> Camera3D: return director.cam if director.on else player.cam

# ---------------------------------------------------------------- going places
func begin(chapter: int) -> void:
	live = true
	playing = false
	menu.hide_all()
	sound.score("", 0, 1.5)
	await ui.fade(1.0, 0.9)
	if chapter == 0:
		await prologue()
		chapter = 1
	save.chapter = chapter
	save.write()
	await enter(chapter)

func enter(chapter: int) -> void:
	director.hush()
	if not quick:
		ui.turning.show()
		for i in 3: await get_tree().process_frame      # let the sign reach the glass before the work begins
	maker.clear()
	for n in maker.get_children(): n.queue_free()
	maker.made.clear()
	maker.sweeps.clear()
	maker.fading.clear()
	if is_instance_valid(world):
		world.alive = false
		world.queue_free()
		await get_tree().process_frame
	var began := Time.get_ticks_msec()
	world = load(PLACES[chapter]).new(self)
	add_child(world)
	world.build()
	settings()
	print("Chapter ", chapter, " ready in ", (Time.get_ticks_msec() - began) / 1000.0, " s")
	var s := world.start_at()
	player.put(s[0], s[1])
	player.health = 100.0
	player.drift = Vector3.ZERO
	player.lift = 0.0
	sound.weather(world.weather)
	sound.score(world.music)
	if not quick:
		await get_tree().process_frame
		await get_tree().process_frame
	ui.turning.hide()
	world.story()

func card(chapter: int) -> void:
	ui.title_card("CHAPTER " + CHAPTERS[chapter][0].to_upper(), CHAPTERS[chapter][1])

func next(chapter: int) -> void:
	playing = false
	save.chapter = chapter
	save.write()
	await ui.fade(1.0, 1.4)
	await enter(chapter)

func prologue() -> void:
	if quick: return
	var p: Node = load("res://src/prologue.gd").new(self)
	add_child(p)
	await p.play()
	p.queue_free()

# ---------------------------------------------------------------- the book
func open_journal() -> void:
	if not playing: return
	if world.wants_page(): return
	playing = false
	player.up_held = false
	var o: Dictionary = world.page()
	var r: Dictionary = await journal.ask(o)
	playing = true
	if r.closed: return
	await made(r)

func made(r: Dictionary) -> void:
	save.page(Journal.spoken(r.word), r.strokes)
	var out := maker.make(r.word, r.strokes)
	if out.say != "": ui.tell(out.say, 5.0)
	world.on_made(r.word, out)
	save.write()

func use() -> void:
	if playing and not _use.is_empty():
		sound.fx("click", -14.0)
		_use.fn.call()

func through_door(to: Vector3, yaw: float) -> void:
	if not playing: return
	playing = false
	sound.fx("door")
	await ui.fade(1.0, 0.25)
	player.put(to, yaw)
	await ui.fade(0.0, 0.5)
	playing = true

func washed_up() -> void:
	if not playing: return
	playing = false
	sound.fx("splash")
	await ui.fade(1.0, 0.35)
	player.leave_craft()
	var y := player.rotation.y
	player.put(player.safe + Vector3.UP * 0.2, y)
	player.health = maxf(player.health, 40.0)
	await ui.fade(0.0, 0.6)
	playing = true
	world.on_washed()

func rubbed_out() -> void:
	if not playing: return
	playing = false
	ui.flash(1.0)
	sound.fx("erase")
	await ui.fade(1.0, 0.8)
	player.health = 100.0
	var s: Vector3 = world.recover()
	player.put(s, player.rotation.y)
	await ui.fade(0.0, 0.8)
	ui.tell("You were nearly rubbed out. Draw something to stand behind.", 4.5)
	playing = true

# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	_pace(dt)
	if not playing or not is_instance_valid(world): return
	player.lift = world.lift_at(player.global_position)
	player.drift = world.gust
	var s := world.nearest_spot()
	_use = s
	ui.use.visible = not s.is_empty()
	if not s.is_empty(): ui.use.text = s.label
	ui.use.position.x = ui.root.size.x * 0.5 - ui.use.size.x * 0.5
	for n in maker.made:
		if n.has_meta("hover"): n.position.y = n.get_meta("hover") + sin(Time.get_ticks_msec() * 0.0012 + n.position.x) * 0.07
	if is_instance_valid(player.craft) and player.craft.has_meta("flame"):
		var l: OmniLight3D = player.craft.get_meta("flame")
		l.light_energy = lerpf(l.light_energy, 5.0 * player.craft.get_meta("burn", 0.0) + 0.7 + randf() * 0.4, dt * 9.0)

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if journal.showing and journal.shut.visible: journal._end({"closed": true})
		elif playing: pause()
		elif menu.paused: menu.resume()
		return
	if playing:
		if e.is_action_pressed("jump"): player.jump()
		elif e.is_action_pressed("use"): use()
		elif e.is_action_pressed("book"): open_journal()
	elif director.on and (e.is_action_pressed("jump") or e.is_action_pressed("use")): ui.tapped = true
	ui.handle(e)

func pause() -> void:
	if not playing: return
	playing = false
	menu.pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and live:
		save.write()
		if playing: pause()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if journal and journal.showing:
			if journal.shut.visible: journal._end({"closed": true})
		elif playing: pause()
		elif menu and menu.paused: menu.resume()
		elif menu and not live: get_tree().quit()
