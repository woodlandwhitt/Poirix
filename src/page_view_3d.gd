class_name PageView3D extends MeshInstance3D
## A loose leaf with a drawing on it.
static var _cache := {}
static func make(strokes: Array, size: float, maker: Maker) -> PageView3D:
	var n := PageView3D.new()
	var key := strokes.size() * 1000 + int(Hand.bounds(strokes).size.x)
	if not _cache.has(key):
		var m := maker.skin(strokes, 0.0)
		m.set_shader_parameter("grow", 1.0)
		m.set_shader_parameter("ink_glow", 0.0)
		_cache[key] = m
	var p := PlaneMesh.new()
	p.orientation = PlaneMesh.FACE_Z
	p.size = Vector2(size * 0.8, size)
	n.mesh = p
	n.material_override = _cache[key]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
