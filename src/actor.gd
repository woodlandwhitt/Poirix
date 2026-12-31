class_name Actor extends Node3D
## Somebody. A photograph in relief whose face really speaks: a handful of filmed expressions, blended along the way the skin moves.
static var _plane: PlaneMesh
static var _faces := {}
const TALL := 1.06
const FPS := 25.0
const KEYS := 18                # 0 at rest, 1 eyes shut, 2.. what they do when they talk
var game
var id := ""
var mat: ShaderMaterial
var rim: ShaderMaterial
var mesh := MeshInstance3D.new()
var watching := true
var talking := false
var yaw0 := 0.0
var eye := 1.58
var greeted := false
var on_use: Callable         # what happens when you speak to them
var label := "Speak"
var play := PackedByteArray()
var clock := 0.0
var now := PackedFloat32Array()     # how much of each expression is on the face
var nod := Vector3.ZERO
var blink := 0.0
var next_blink := 1.0
var rnd := RandomNumberGenerator.new()
var seed_ := 0.0

func _init(g, who: String, eye_height := 1.58) -> void:
	game = g
	id = who
	eye = eye_height
	now.resize(KEYS)

func _ready() -> void:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.orientation = PlaneMesh.FACE_Z
		_plane.size = Vector2(TALL * 576.0 / 832.0, TALL)
		_plane.subdivide_width = 60
		_plane.subdivide_depth = 86
		var p := "res://art/people/faces.json"
		if FileAccess.file_exists(p): _faces = JSON.parse_string(FileAccess.get_file_as_string(p))
	rnd.seed = hash(id)
	seed_ = rnd.randf() * 50.0
	var fr: Array = _faces.get(id, [0.25, 0.04, 0.5, 0.36, 0.34])
	var all := {"body": _tex(id), "relief": _tex(id + "_d"), "face": Vector4(fr[0], fr[1], fr[2], fr[3]), "chin": fr[4]}
	mat = Kit.shader("actor", all)
	rim = Kit.shader("actor_edge", all)
	mat.next_pass = rim
	var k := _tex(id + "_keys")
	var f := _tex(id + "_flow")
	if k and f:
		dress("keys", k)
		dress("flow", f)
		dress("alive", 1.0)
	mesh.mesh = _plane
	mesh.material_override = mat
	# Portraits are framed as they please; people's heads are much of a size.
	var k_ := clampf(0.385 / (fr[3] * TALL), 0.84, 1.22)
	mesh.scale = Vector3(k_, k_, k_)
	mesh.position.y = eye + TALL * k_ * ((fr[1] + fr[3] * 0.42) - 0.5)
	mesh.extra_cull_margin = 0.4
	mesh.visibility_range_end = 90.0
	add_child(mesh)
	yaw0 = rotation.y
	if fr.size() >= 10: _coat(mesh.position.y - TALL * k_ * 0.5, Color(fr[5], fr[6], fr[7]), (fr[8] - 0.5) * _plane.size.x * k_, (fr[9] - 0.5) * _plane.size.x * k_)

## The rest of them, below the edge of the photograph: a coat and trousers, or heavy cloth to the ankle, and boots.
func _coat(top: float, c: Color, left: float, right: float) -> void:
	var mid := (left + right) * 0.5
	var half := minf((right - left) * 0.5, 0.29)
	var dark := Color(0.13, 0.115, 0.10)
	if id in ["finn", "hobb", "dunmore", "poirix"]:
		_cloth(mid, half, 0.13, top + 0.05, top - 0.07, c, 0.0, 0.4)
		for x: float in [-0.095, 0.095]: _cloth(mid + x, 0.105, 0.105, top - 0.02, 0.09, dark, -0.02, 0.5)
	else: _cloth(mid, half, 0.135, top + 0.05, 0.09, c, 0.07, 1.0)
	var hide := Kit.plain(Color(0.06, 0.045, 0.035), 0.55)
	for x: float in [-0.10, 0.10]:
		Kit.pole(self, Vector3(mid + x, 0.0, -0.03), 0.055, 0.06, 0.24, hide)
		var toe := Kit.add(self, SphereMesh.new(), Vector3(mid + x * 1.15, 0.045, 0.05), hide)
		toe.scale = Vector3(0.105, 0.09, 0.25)

func _cloth(mid: float, half: float, deep: float, top: float, low: float, c: Color, flare: float, folds: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 48
	var rows := 12
	for i in rows + 1:
		var t := i / float(rows)
		var y := lerpf(top, low, t)
		for k in sides + 1:
			var a := TAU * k / sides
			var fold := 0.018 * folds * t * (sin(a * 9.0 + seed_ + t * 0.8) + 0.6 * sin(a * 17.0 + seed_ * 2.0 - t))
			if folds < 1.0: fold = 0.008 * sin(y * 34.0 + seed_ + sin(a * 2.0) * 1.6) * smoothstep(0.25, 1.0, t)
			var w := half * (1.0 - 0.12 * sin(t * PI * 0.55)) + flare * t * t + fold
			var z := deep + flare * 0.7 * t + fold
			st.set_uv(Vector2(k / float(sides) * half * 5.0, y))
			st.add_vertex(Vector3(mid + cos(a) * w, y, sin(a) * z - 0.045))
	for i in rows:
		for k in sides:
			var a := i * (sides + 1) + k
			var b := a + sides + 1
			for v in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(v)
	st.generate_normals()
	st.generate_tangents()
	var m := Kit.surface("hessian_230", 1.6, Color.WHITE, 1.0, false).duplicate() as StandardMaterial3D
	m.albedo_color = Color(minf(1.0, c.r * 1.25), minf(1.0, c.g * 1.25), minf(1.0, c.b * 1.25))
	m.normal_scale = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	Kit.add(self, st.commit(), Vector3.ZERO, m).visibility_range_end = 60.0

## Set something on the whole of them.
func dress(what: String, v: Variant) -> void:
	mat.set_shader_parameter(what, v)
	rim.set_shader_parameter(what, v)

func _tex(n: String) -> Texture2D:
	for e in [".webp", ".png"]:
		if ResourceLoader.exists("res://art/people/" + n + e): return load("res://art/people/" + n + e)
	return null

func _process(dt: float) -> void:
	var c: Camera3D = game.view()
	var d := c.global_position - global_position
	if watching: rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, dt * 5.0))
	if d.length() > 14.0: return
	var want := PackedFloat32Array()
	want.resize(KEYS)
	var t := Time.get_ticks_msec() * 0.001 + seed_
	var turn := Vector3(sin(t * 0.61) * 0.7 + sin(t * 1.27) * 0.4, sin(t * 0.37 + 1.0) * 1.4 + sin(t * 0.83) * 0.6, sin(t * 0.47 + 2.0) * 0.6)
	if talking:
		clock += dt
		var heard: float = game.sound.voice_at()
		if heard >= 0.0: clock = lerpf(clock, heard, 0.25)
		var x := clock * FPS
		var n := play.size() / 9
		var i := int(x)
		if i >= n - 1: talking = false
		else:
			var k := x - i
			for s in 2:
				var o := (i + s) * 9
				var w := (1.0 - k) if s == 0 else k
				for j in 3: want[play[o + j]] += play[o + 3 + j] / 255.0 * w
				turn += Vector3(play[o + 6] - 128.0, play[o + 7] - 128.0, play[o + 8] - 128.0) / 6.0 * w * 0.75
	next_blink -= dt
	if next_blink < 0.0: next_blink = rnd.randf_range(0.25, 0.4) if rnd.randf() < 0.12 else rnd.randf_range(1.8, 5.2)
	blink = maxf(0.0, 1.0 - absf(next_blink - 0.09) / 0.09) if next_blink < 0.18 else 0.0
	var ease_ := 1.0 - exp(-dt * (38.0 if talking else 9.0))
	for i in KEYS: now[i] = lerpf(now[i], want[i], ease_)
	nod = nod.lerp(turn, 1.0 - exp(-dt * 7.0))
	# Lean toward the strongest: half of one mouth and half of another is nobody's mouth.
	var rest := 1.0
	var loud := PackedFloat32Array()
	loud.resize(KEYS)
	for i in range(2, KEYS): rest -= now[i]
	var sum := pow(maxf(0.0, rest), 1.6)
	for i in range(2, KEYS):
		loud[i] = pow(maxf(0.0, now[i]), 1.6)
		sum += loud[i]
	# The four strongest expressions go to the card.
	var at := Vector4(2, 3, 4, 5)
	var amt := Vector4.ZERO
	for i in range(2, KEYS):
		for j in 4:
			if loud[i] / sum > amt[j]:
				for m in range(3, j, -1):
					amt[m] = amt[m - 1]
					at[m] = at[m - 1]
				amt[j] = loud[i] / sum
				at[j] = i
				break
	dress("at", at)
	dress("amt", amt)
	dress("shut", smoothstep(0.0, 1.0, blink))
	dress("nod", nod * (PI / 180.0))

func speak(line: String) -> void:
	var p := "res://art/talk/%s.bin" % line
	if not FileAccess.file_exists(p): return
	play = FileAccess.get_file_as_bytes(p)
	clock = 0.0
	talking = play.size() >= 18

func quiet() -> void: talking = false

func eyes() -> Vector3: return global_position + Vector3.UP * eye
