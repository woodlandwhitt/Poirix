class_name Gull extends Node3D
## A bird going about its business.
static var _m: ArrayMesh
var home := Vector3.ZERO
var reach := 20.0
var high := 12.0
var t := 0.0
var l := MeshInstance3D.new()
var r := MeshInstance3D.new()

func _ready() -> void:
	if _m == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0, -0.16), Vector3(0.36, 0.05, -0.10), Vector3(0, 0, 0.12), Vector3(0.36, 0.05, -0.10), Vector3(0.34, 0.05, 0.05), Vector3(0, 0, 0.12), Vector3(0.36, 0.05, -0.10), Vector3(0.80, 0.0, 0.10), Vector3(0.34, 0.05, 0.05)]: st.add_vertex(v)
		st.generate_normals()
		_m = st.commit()
	var m := Kit.plain(Color(0.86, 0.87, 0.9), 0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b := CapsuleMesh.new()
	b.radius = 0.055
	b.height = 0.46
	Kit.add(self, b, Vector3(0, -0.02, 0.02), m).rotation.x = PI / 2
	for w in [l, r]:
		w.mesh = _m
		w.material_override = m
		add_child(w)
		w.scale = Vector3.ONE * 1.35
	l.scale.x = -1.35

func _process(dt: float) -> void:
	t += dt
	var a := t * 0.16 + sin(t * 0.05) * 2.0
	var p := home + Vector3(cos(a) * reach, high + sin(t * 0.31) * 3.0, sin(a * 1.13) * reach)
	if p.distance_to(global_position) > 0.02: look_at_from_position(p, p + (p - global_position), Vector3.UP)
	var flap := sin(t * 7.0) * 0.5 * smoothstep(-0.2, 0.5, sin(t * 0.7)) + 0.12
	l.rotation.z = -flap
	r.rotation.z = flap
