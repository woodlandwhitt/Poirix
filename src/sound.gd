class_name Sound extends Node
## Music, weather, footsteps and voices.
var game
var music := [AudioStreamPlayer.new(), AudioStreamPlayer.new()]
var beds := {}               # weather: name -> player
var voice := AudioStreamPlayer.new()
var pool: Array[AudioStreamPlayer] = []
var now := ""
var turn := 0
var _i := 0
var _duck := 0.0
const FX := "res://audio/fx/%s.ogg"

func _init(g) -> void: game = g

func _ready() -> void:
	for b in ["Music", "Voice", "World"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	var rev := AudioEffectReverb.new()
	rev.room_size = 0.35
	rev.damping = 0.6
	rev.wet = 0.10
	rev.dry = 0.95
	AudioServer.add_bus_effect(AudioServer.get_bus_index("World"), rev)
	for m in music:
		m.bus = "Music"
		add_child(m)
	voice.bus = "Voice"
	add_child(voice)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "World"
		add_child(p)
		pool.append(p)

func _process(dt: float) -> void:
	# The music leans back when somebody speaks.
	_duck = move_toward(_duck, 1.0 if voice.playing else 0.0, dt * (3.0 if voice.playing else 0.8))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -9.0 * _duck + game.save.music_db)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), -4.0 * _duck)

func stream(path: String, loop := false) -> AudioStream:
	if not ResourceLoader.exists(path): return null
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis: (s as AudioStreamOggVorbis).loop = loop
	return s

func score(id: String, db := -11.0, fade := 3.0) -> void:
	if id == now: return
	now = id
	var old: AudioStreamPlayer = music[turn]
	turn = 1 - turn
	var new: AudioStreamPlayer = music[turn]
	if old.playing: create_tween().tween_property(old, "volume_db", -60.0, fade).finished.connect(old.stop)
	if id == "": return
	new.stream = stream("res://audio/music/%s.ogg" % id, true)
	if new.stream == null: return
	new.volume_db = -50.0
	new.play()
	create_tween().tween_property(new, "volume_db", db, fade * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

## Weather: {"waves": -12, "wind": -20}. Whatever isn't named fades away.
func weather(want: Dictionary, fade := 2.5) -> void:
	for k in want:
		if not beds.has(k):
			var s := stream(FX % ("bed_" + k), true)
			if s == null: continue
			var p := AudioStreamPlayer.new()
			p.stream = s
			p.bus = "World"
			p.volume_db = -60.0
			add_child(p)
			p.play(randf() * 4.0)
			beds[k] = p
		create_tween().tween_property(beds[k], "volume_db", want[k], fade)
	for k in beds.keys():
		if not want.has(k):
			var p: AudioStreamPlayer = beds[k]
			beds.erase(k)
			create_tween().tween_property(p, "volume_db", -60.0, fade).finished.connect(p.queue_free)

func fx(id: String, db := -6.0, pitch := 0.06) -> void:
	var n := id
	if not ResourceLoader.exists(FX % n): n = "%s_%d" % [id, randi() % 4 + 1]
	var s := stream(FX % n)
	if s == null: return
	_i = (_i + 1) % pool.size()
	var p := pool[_i]
	p.stream = s
	p.volume_db = db
	p.pitch_scale = randf_range(1.0 - pitch, 1.0 + pitch)
	p.play()

func at(id: String, where: Vector3, db := 0.0, reach := 60.0, pitch := 0.05) -> void:
	var s := stream(FX % id)
	if s == null: return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = "World"
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = reach * 2.0
	p.pitch_scale = randf_range(1.0 - pitch, 1.0 + pitch)
	game.world.add_child(p)
	p.global_position = where
	p.play()
	p.finished.connect(p.queue_free)

func step(what: String, wet: bool) -> void:
	fx("step_wet" if wet else "step_" + what, -13.0, 0.10)

func say(id: String) -> float:
	voice.stop()
	var s := stream("res://audio/vo/%s.ogg" % id)
	if s == null: return 0.0
	voice.stream = s
	voice.play()
	return s.get_length()

func hush() -> void: voice.stop()

## How far into the line we are, or -1.
func voice_at() -> float: return voice.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() if voice.playing else -1.0
