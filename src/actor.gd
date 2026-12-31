class_name Actor extends Node3D
## Somebody. A photograph in relief, with their face filmed for every line they speak.
static var _plane: PlaneMesh
static var _faces := {}
const TALL := 1.06
var game
var id := ""
var mat: ShaderMaterial
var mesh := MeshInstance3D.new()
var film := VideoStreamPlayer.new()
var idle: VideoStream
var watching := true
var talking := false
var yaw0 := 0.0
var eye := 1.58
var greeted := false
var on_use: Callable         # what happens when you speak to them
var label := "Speak"

func _init(g, who: String, eye_height := 1.58) -> void:
	game = g
	id = who
	eye = eye_height

func _ready() -> void:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.orientation = PlaneMesh.FACE_Z
		_plane.size = Vector2(TALL * 576.0 / 832.0, TALL)
		_plane.subdivide_width = 46
		_plane.subdivide_depth = 66
		_faces = JSON.parse_string(FileAccess.get_file_as_string("res://art/people/faces.json")) if FileAccess.file_exists("res://art/people/faces.json") else {}
	var fr: Array = _faces.get(id, [0.25, 0.1, 0.5, 0.35])
	mat = Kit.shader("actor", {"body": _tex(id), "relief": _tex(id + "_d"), "face": Vector4(fr[0], fr[1], fr[2], fr[3])})
	mesh.mesh = _plane
	mesh.material_override = mat
	mesh.position.y = eye + TALL * ((fr[1] + fr[3] * 0.47) - 0.5)
	mesh.extra_cull_margin = 0.4
	mesh.visibility_range_end = 90.0
	add_child(mesh)
	yaw0 = rotation.y
	film.bus = "Voice"
	film.volume_db = -80.0
	film.modulate.a = 0.0
	film.size = Vector2(4, 4)
	film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(film)
	var p := "res://art/talk/%s_idle.ogv" % id
	if ResourceLoader.exists(p): idle = load(p)
	film.finished.connect(_again)

func _exit_tree() -> void:
	if is_instance_valid(film): film.queue_free()

func _tex(n: String) -> Texture2D:
	var p := "res://art/people/%s.webp" % n
	return load(p) if ResourceLoader.exists(p) else null

func _process(dt: float) -> void:
	var c: Camera3D = game.view()
	var d := c.global_position - global_position
	if watching:
		var want := atan2(d.x, d.z)
		rotation.y = lerp_angle(rotation.y, want, minf(1.0, dt * 5.0))
	var near := d.length() < 9.0
	if not talking:
		if near and idle and not film.is_playing(): _again()
		elif not near and film.is_playing(): film.stop()
	if film.is_playing() and film.get_video_texture():
		mat.set_shader_parameter("film", film.get_video_texture())
		if film.stream_position > 0.05: mat.set_shader_parameter("talk", 1.0)

func _again() -> void:
	talking = false
	if idle and is_inside_tree():
		film.stream = idle
		film.play()

func speak(line: String) -> void:
	var p := "res://art/talk/%s.ogv" % line
	if not ResourceLoader.exists(p): return
	talking = true
	film.stream = load(p)
	film.play()

func quiet() -> void:
	if talking:
		film.stop()
		_again()

func eyes() -> Vector3: return global_position + Vector3.UP * eye
