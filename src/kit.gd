class_name Kit extends RefCounted
## Materials, scans, ground, sea and sky. Everything the chapters are built from.
static var _mats := {}
static var _scans := {}

static func tex(id: String, part := "diff") -> Texture2D:
	var p := "res://art/tex/%s_%s.jpg" % [id, part]
	return load(p) if ResourceLoader.exists(p) else null

## A photographed surface, laid over things in world space so nothing needs unwrapping.
static func surface(id: String, scale := 0.5, tint := Color.WHITE, rough := 1.0, world := true) -> StandardMaterial3D:
	var key := "%s|%.3f|%s|%.2f|%s" % [id, scale, tint.to_html(), rough, world]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex(id)
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = tex(id, "nor")
	m.roughness_texture = tex(id, "arm")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.roughness = rough
	m.ao_enabled = true
	m.ao_texture = tex(id, "arm")
	m.ao_light_affect = 0.4
	m.uv1_triplanar = world
	m.uv1_world_triplanar = world
	m.uv1_scale = Vector3.ONE * scale
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m

static func plain(c: Color, rough := 0.8, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [c.to_html(), rough, metal, glow]
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m

static func shader(path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % path)
	for k in params: m.set_shader_parameter(k, params[k])
	return m

# ---------------------------------------------------------------- scans
static func scan(id: String) -> Node3D:
	if not _scans.has(id):
		var p := "res://art/scans/%s.gltf" % id
		if not ResourceLoader.exists(p):
			push_warning("No scan called " + id)
			return Node3D.new()
		_scans[id] = load(p)
		var one: Node3D = _scans[id].instantiate()
		for m in meshes(one):
			for i in m.mesh.get_surface_count():
				var b := m.mesh.surface_get_material(i) as BaseMaterial3D
				if b == null: continue
				b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					# Leaves: cut out rather than blended, seen from both sides, with the light coming through.
					b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					b.alpha_scissor_threshold = 0.36
					b.cull_mode = BaseMaterial3D.CULL_DISABLED
					b.backlight_enabled = true
					b.backlight = Color(0.22, 0.26, 0.10)
					b.normal_enabled = false
					b.roughness = 0.9
		if "cliff" in id or id == "mountainside":
			# Thinned scans have hairline cracks. A darker skin just beneath keeps the sky out of them.
			var under := StandardMaterial3D.new()
			under.albedo_color = Color(0.13, 0.115, 0.10)
			under.roughness = 1.0
			under.cull_mode = BaseMaterial3D.CULL_DISABLED
			under.grow = true
			under.grow_amount = -0.20
			for m in meshes(one):
				for i in m.mesh.get_surface_count(): m.mesh.surface_get_material(i).next_pass = under
		one.free()
	return _scans[id].instantiate()

static func meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D: out.append(n)
	for c in n.get_children(): out.append_array(meshes(c))
	return out

## Put a scan in the world. solid: 0 nothing to bump into, 1 its real shape, 2 its box.
static func put(parent: Node3D, id: String, at: Vector3, yaw := 0.0, size := 1.0, solid := 0, tilt := Vector3.ZERO) -> Node3D:
	var n := scan(id)
	parent.add_child(n)
	n.position = at
	n.rotation = Vector3(tilt.x, deg_to_rad(yaw), tilt.z)
	n.scale = Vector3.ONE * size
	for m in meshes(n):
		m.visibility_range_end = clampf(90.0 * size * maxf(1.0, m.get_aabb().size.length() * 0.35), 60.0, 900.0)
		if solid: solidify(m, solid == 2)
	return n

## One piece out of a modular scan, standing on its own middle.
static func piece(parent: Node3D, id: String, name_: String, at: Vector3, yaw := 0.0, size := 1.0, solid := 0) -> Node3D:
	var all := scan(id)
	var root := Node3D.new()
	parent.add_child(root)
	for m in meshes(all):
		if not m.name.ends_with(name_): continue
		var x := Transform3D.IDENTITY
		var p: Node = m
		while p != all and p is Node3D:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		var b := x * m.get_aabb()
		var n := MeshInstance3D.new()
		n.mesh = m.mesh
		n.transform = Transform3D(Basis(), -Vector3(b.get_center().x, b.position.y, b.get_center().z)) * x
		root.add_child(n)
		if solid: solidify(n, solid == 2)
		break
	all.free()
	root.position = at
	root.rotation.y = deg_to_rad(yaw)
	root.scale = Vector3.ONE * size
	return root

static func solidify(m: MeshInstance3D, as_box := false) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	if as_box:
		var s := BoxShape3D.new()
		s.size = m.get_aabb().size
		c.shape = s
		c.position = m.get_aabb().get_center()
	else:
		c.shape = m.mesh.create_trimesh_shape()
		(c.shape as ConcavePolygonShape3D).backface_collision = true
	b.add_child(c)
	m.add_child(b)
	return b

## The first mesh in a scan with its material, for scattering by the hundred.
static func part(id: String, index := 0) -> Array:
	var n := scan(id)
	var l := meshes(n)
	if l.is_empty(): return []
	var m: MeshInstance3D = l[index % l.size()]
	var x := Transform3D.IDENTITY
	var p: Node = m
	while p != n and p is Node3D:
		x = (p as Node3D).transform * x
		p = p.get_parent()
	# Stand it on its own middle: some scans are laid out in a row.
	var b := x * m.get_aabb()
	x = Transform3D(Basis(), -Vector3(b.get_center().x, b.position.y, b.get_center().z)) * x
	var r := [m.mesh, x, l.size()]
	n.free()
	return r

static func scatter(parent: Node3D, mesh: Mesh, at: Array, shadows := false, far := 70.0, mat: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	if mat: n.material_override = mat
	if not shadows: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = far
	n.visibility_range_end_margin = 8.0
	n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(n)
	return n

# ---------------------------------------------------------------- simple shapes
static func add(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	parent.add_child(m)
	m.position = at
	if solid: solidify(m, mesh is BoxMesh)
	return m

static func box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, solid := false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return add(parent, b, at, mat, solid)

static func pole(parent: Node3D, at: Vector3, top: float, bottom: float, h: float, mat: Material, solid := false, sides := 14) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = sides
	c.rings = 1
	return add(parent, c, at, mat, solid)

## A pole from one point to another.
static func beam(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material, solid := false, sides := 8) -> MeshInstance3D:
	var m := pole(parent, (a + b) * 0.5, r, r, a.distance_to(b), mat, solid, sides)
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.y) > 0.95 else Vector3.UP).normalized()
	m.basis = Basis(x, y, x.cross(y))
	return m

## Rope that hangs between two points.
static func rope(parent: Node3D, a: Vector3, b: Vector3, sag := 0.4, r := 0.02, mat: Material = null) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array()
	for i in 11:
		var t := i / 10.0
		pts.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	tube(st, pts, r, 5)
	st.generate_normals()
	return add(parent, st.commit(), Vector3.ZERO, mat if mat else surface("hessian_230", 3.0, Color(0.72, 0.62, 0.5)))

static func tube(st: SurfaceTool, p: PackedVector3Array, r: float, sides := 6) -> void:
	var prev := []
	for i in p.size():
		var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var y := x.cross(d)
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			ring.append(p[i] + (x * cos(a) + y * sin(a)) * r)
		if i:
			for k in sides:
				var n := (k + 1) % sides
				for v in [prev[k], ring[k], ring[n], prev[k], ring[n], prev[n]]:
					st.set_uv(Vector2(float(k) / sides, i * 0.2))
					st.add_vertex(v)
		prev = ring

static func lamp(parent: Node3D, at: Vector3, c := Color(1.0, 0.68, 0.36), energy := 2.0, reach := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.position = at
	l.light_specular = 0.4
	l.distance_fade_enabled = true
	l.distance_fade_begin = 38.0
	l.distance_fade_length = 10.0
	parent.add_child(l)
	return l

static var _tufts: Array[ArrayMesh] = []
## A tussock: blades fanning out of one root, no two leaning alike.
static func tuft(i: int) -> ArrayMesh:
	while _tufts.size() <= i:
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + _tufts.size()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b in 26:
			var a := rng.randf() * TAU
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var p := out * rng.randf_range(0.0, 0.16)
			var h := rng.randf_range(0.28, 0.62)
			var lean := rng.randf_range(0.10, 0.62)
			var w := rng.randf_range(0.008, 0.017)
			var ring := []
			for s in 4:
				var t := s / 3.0
				ring.append(p + out * lean * h * t * t * 1.3 + Vector3.UP * h * (t - 0.28 * lean * t * t))
			for s in 3:
				var t0 := s / 3.0
				var t1 := (s + 1) / 3.0
				var w0 := side * w * (1.0 - t0 * 0.85)
				var w1 := side * w * (1.0 - t1 * 0.95)
				for v: Array in [[ring[s] - w0, 0.0, t0], [ring[s + 1] - w1, 0.0, t1], [ring[s] + w0, 1.0, t0], [ring[s] + w0, 1.0, t0], [ring[s + 1] - w1, 0.0, t1], [ring[s + 1] + w1, 1.0, t1]]:
					st.set_uv(Vector2(v[1], v[2]))
					st.set_normal((out * 0.4 + Vector3.UP * 0.6).normalized())
					st.add_vertex(v[0])
		_tufts.append(st.commit())
	return _tufts[i]

# ---------------------------------------------------------------- ground
## Ground from a height function, with something to stand on and a height picture for the sea to read.
static func ground(parent: Node3D, height: Callable, size: float, cells: int, mat: ShaderMaterial) -> Dictionary:
	var step := size / cells
	var n := cells + 1
	var hs := PackedFloat32Array()
	hs.resize(n * n)
	var img := Image.create(n, n, false, Image.FORMAT_RH)
	for z in n:
		for x in n:
			var h: float = height.call(x * step - size * 0.5, z * step - size * 0.5)
			hs[z * n + x] = h
			img.set_pixel(x, z, Color(h, 0, 0))
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(n * n)
	norms.resize(n * n)
	for z in n:
		for x in n:
			var i := z * n + x
			verts[i] = Vector3(x * step - size * 0.5, hs[i], z * step - size * 0.5)
			var l := hs[z * n + maxi(x - 1, 0)]
			var r := hs[z * n + mini(x + 1, cells)]
			var u := hs[maxi(z - 1, 0) * n + x]
			var d := hs[mini(z + 1, cells) * n + x]
			norms[i] = Vector3(l - r, 2.0 * step, u - d).normalized()
	var root := Node3D.new()
	parent.add_child(root)
	# In tiles, so that what is behind you costs nothing, and without the deep sea floor.
	var tile := 24
	for tz in range(0, cells, tile):
		for tx in range(0, cells, tile):
			var idx := PackedInt32Array()
			for z in range(tz, mini(tz + tile, cells)):
				for x in range(tx, mini(tx + tile, cells)):
					var a := z * n + x
					if maxf(maxf(hs[a], hs[a + 1]), maxf(hs[a + n], hs[a + n + 1])) < -5.0: continue
					idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
			if idx.is_empty(): continue
			var map := {}
			var v2 := PackedVector3Array()
			var n2 := PackedVector3Array()
			for k in idx.size():
				var a := idx[k]
				if not map.has(a):
					map[a] = v2.size()
					v2.append(verts[a])
					n2.append(norms[a])
				idx[k] = map[a]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v2
			arr[Mesh.ARRAY_NORMAL] = n2
			arr[Mesh.ARRAY_INDEX] = idx
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			add(root, am, Vector3.ZERO, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = hs
	col.shape = shape
	col.scale = Vector3(step, 1, step)
	body.add_child(col)
	root.add_child(body)
	return {"node": root, "map": ImageTexture.create_from_image(img), "size": size, "h": hs, "n": n, "step": step}

static func height_at(g: Dictionary, x: float, z: float) -> float:
	var n: int = g.n
	var fx := clampf((x + g.size * 0.5) / g.step, 0.0, n - 1.001)
	var fz := clampf((z + g.size * 0.5) / g.step, 0.0, n - 1.001)
	var i := int(fz) * n + int(fx)
	var h: PackedFloat32Array = g.h
	var tx := fx - int(fx)
	var tz := fz - int(fz)
	return lerpf(lerpf(h[i], h[i + 1], tx), lerpf(h[i + n], h[i + n + 1], tx), tz)

static func earth(sand := "coast_sand_01", rock := "seaside_rock", turf := "forest_ground_05", params := {}) -> ShaderMaterial:
	var m := shader("ground", {"sand_d": tex(sand), "sand_n": tex(sand, "nor"), "rock_d": tex(rock), "rock_n": tex(rock, "nor"), "turf_d": tex(turf), "turf_n": tex(turf, "nor")})
	for k in params: m.set_shader_parameter(k, params[k])
	return m

# ---------------------------------------------------------------- sea and sky
static func sea(parent: Node3D, g: Dictionary, params := {}) -> MeshInstance3D:
	var mat := shader("sea", {"bed": g.map, "bed_size": g.size, "ripple": load("res://art/tex/ripple.png")})
	for k in params: mat.set_shader_parameter(k, params[k])
	# Fine near the shore, coarse to the horizon.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [0.0]
	var r := 1.2
	while r < 1500.0:
		rings.append(r)
		r = r + maxf(1.1, r * 0.045)
	var seg := 144
	for i in rings.size():
		for k in seg + 1:
			var a := TAU * k / seg
			st.add_vertex(Vector3(cos(a) * rings[i], 0, sin(a) * rings[i]))
	for i in rings.size() - 1:
		for k in seg:
			var a := i * (seg + 1) + k
			var b := a + seg + 1
			for v in [a, b, a + 1, a + 1, b, b + 1]: st.add_index(v)
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-1500, -4, -1500), Vector3(3000, 8, 3000))
	var m := add(parent, mesh, Vector3.ZERO, mat)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## o: sky, yaw, seen, energy, ambient, sun (Vector3 toward it), sun_color, sun_energy, fog, fog_color, exposure, shadows
const SUN_AZ := {"belfast": 219.6, "harbour": 216.4, "storm": 168.8, "night": 216.0, "white": 217.8}
static func air(parent: Node3D, o: Dictionary) -> Dictionary:
	# Turn the picture so that its sun stands where the light comes from.
	var toward: Vector3 = o.get("sun", Vector3(0.3, 0.4, -1))
	o["yaw"] = SUN_AZ.get(o.sky, 180.0) - 180.0 - rad_to_deg(atan2(toward.x, -toward.z))
	var e := Environment.new()
	var sm := shader("sky", {"seen": load("res://art/sky/%s.jpg" % o.sky), "glow": load("res://art/sky/%s.hdr" % o.sky), "yaw": deg_to_rad(o.get("yaw", 0.0)), "gain": o.get("seen", 1.0), "tint": o.get("tint", Color.WHITE), "white": 0.0, "bounce": o.get("bounce", (o.fog_color as Color) * 0.75), "rub": o.get("rub", Vector4.ZERO), "rub2": o.get("rub2", Vector4.ZERO)})
	var sky := Sky.new()
	sky.sky_material = sm
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	e.sky = sky
	e.background_mode = Environment.BG_SKY
	e.background_energy_multiplier = 1.0
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 1.0
	e.ambient_light_energy = o.get("ambient", 1.0)
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = o.get("exposure", 1.0)
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.1
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	e.fog_enabled = true
	e.fog_light_color = o.get("fog_color", Color(0.7, 0.72, 0.8))
	e.fog_density = o.get("fog", 0.004)
	e.fog_sky_affect = o.get("fog_sky", 0.0)
	e.fog_aerial_perspective = o.get("aerial", 0.55)
	e.fog_sun_scatter = 0.12
	e.adjustment_enabled = true
	e.adjustment_saturation = o.get("saturation", 0.96)
	e.adjustment_contrast = o.get("contrast", 1.05)
	var w := WorldEnvironment.new()
	w.environment = e
	parent.add_child(w)
	var s := DirectionalLight3D.new()
	parent.add_child(s)
	var d: Vector3 = o.get("sun", Vector3(0.3, 0.4, -1)).normalized()
	s.look_at_from_position(d * 10.0, Vector3.ZERO, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)
	s.light_color = o.get("sun_color", Color(1, 0.86, 0.7))
	s.light_energy = o.get("sun_energy", 2.0)
	s.light_angular_distance = 0.6
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	s.directional_shadow_max_distance = o.get("shadows", 60.0)
	s.directional_shadow_split_1 = 0.22
	s.shadow_blur = 1.4
	s.shadow_bias = 0.04
	s.shadow_normal_bias = 1.6
	return {"env": e, "sky": sm, "sun": s, "node": w}

static func noise(seed_: int, freq := 0.03, oct := 4) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	n.fractal_octaves = oct
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n
