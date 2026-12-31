class_name Shape extends RefCounted
## Geometry from strokes.

static func fit(strokes: Array) -> Array:
	## Centred, longest side 2, y up.
	var b := Hand.bounds(strokes)
	var k := 2.0 / maxf(maxf(b.size.x, b.size.y), 1.0)
	var out := []
	for s: PackedVector2Array in strokes:
		var q := PackedVector2Array()
		for p in s:
			var v := (p - b.get_center()) * k
			q.append(Vector2(v.x, -v.y))
		out.append(q)
	return out

static func outline(strokes: Array) -> PackedVector2Array:
	var f := fit(strokes)
	var best := PackedVector2Array()
	var area := 0.0
	var all := PackedVector2Array()
	for s: PackedVector2Array in f:
		all.append_array(s)
		if s.size() > 7 and s[0].distance_to(s[-1]) < 0.45:
			var p := thin(s, 0.05)
			if p.size() > 3 and not Geometry2D.triangulate_polygon(p).is_empty():
				var a := absf(poly_area(p))
				if a > area:
					area = a
					best = p
	var hull := Geometry2D.convex_hull(all)
	if hull.size() > 1: hull.remove_at(hull.size() - 1)
	if area < absf(poly_area(hull)) * 0.45: best = hull
	if best.size() < 3 or absf(poly_area(best)) < 0.05: best = PackedVector2Array([Vector2(-1, -.2), Vector2(1, -.2), Vector2(1, .2), Vector2(-1, .2)])
	if Geometry2D.is_polygon_clockwise(best): best.reverse()
	return best

static func thin(s: PackedVector2Array, d: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in s:
		if o.is_empty() or o[-1].distance_to(p) > d: o.append(p)
	if o.size() > 2 and o[0].distance_to(o[-1]) < d: o.remove_at(o.size() - 1)
	return o

static func poly_area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i].cross(p[(i + 1) % p.size()])
	return a * 0.5

static func extrude(p: PackedVector2Array, size: float, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(p)
	for side: float in [1.0, -1.0]:
		for i in range(0, tri.size(), 3):
			for j in ([2, 1, 0] if side > 0.0 else [0, 1, 2]):
				var v := p[tri[i + j]]
				st.set_normal(Vector3(0, 0, side))
				st.set_uv(Vector2(v.x * 0.5 + 0.5, 0.5 - v.y * 0.5))
				st.set_color(Color(0.3, 0, 0))
				st.add_vertex(Vector3(v.x * size, v.y * size, depth * 0.5 * side))
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		for v: Array in [[a, 1], [b, -1], [b, 1], [a, 1], [a, -1], [b, -1]]:
			st.set_normal(n)
			st.set_uv(Vector2(v[0].x * 0.5 + 0.5, 0.5 - v[0].y * 0.5))
			st.set_color(Color(0.3, 0, 0))
			st.add_vertex(Vector3(v[0].x * size, v[0].y * size, depth * 0.5 * v[1]))
	return st.commit()

## Spin the drawing round its middle: a balloon has exactly the belly you gave it.
static func lathe(strokes: Array, radius: float, tall: float) -> ArrayMesh:
	var p := outline(strokes)
	var lo := INF
	var hi := -INF
	for v in p:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var rows := 18
	var prof := PackedFloat32Array()
	var most := 0.001
	for i in rows + 1:
		var y := lerpf(lo, hi, clampf(i / float(rows), 0.01, 0.99))
		var w := 0.0
		for k in p.size():
			var a := p[k]
			var b := p[(k + 1) % p.size()]
			if (a.y - y) * (b.y - y) <= 0.0 and a.y != b.y: w = maxf(w, absf(lerpf(a.x, b.x, (y - a.y) / (b.y - a.y))))
		prof.append(w)
		most = maxf(most, w)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 28
	for i in rows + 1:
		var t := i / float(rows)
		# However it was drawn, it has to hold air: lean the shape toward a real balloon.
		var real := sqrt(maxf(0.0, 1.0 - pow(absf(t - 0.62) / (0.62 if t < 0.62 else 0.385), 2.2)))
		var r := lerpf(prof[i] / most, real, 0.45) * radius
		r = maxf(r, 0.34 if i == 0 else 0.0) * (0.0 if i == rows else 1.0)
		for k in seg + 1:
			var a := TAU * k / seg
			var gore := 1.0 + 0.025 * absf(sin(a * 7.0))
			st.set_uv(Vector2(absf(fposmod(k / float(seg) * 2.0 + 0.5, 2.0) - 1.0), 1.0 - t))
			st.set_color(Color(0.15, 0, 0))
			st.add_vertex(Vector3(sin(a) * r * gore, t * tall, cos(a) * r * gore))
	for i in rows:
		for k in seg:
			var a := i * (seg + 1) + k
			var b := a + seg + 1
			for v in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(v)
	st.generate_normals()
	return st.commit()

## Lay the drawing flat and bend it into wings.
static func wings(strokes: Array, span: float, chord: float) -> ArrayMesh:
	var f := outline(strokes)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for v in f:
		lo = lo.min(v)
		hi = hi.max(v)
	var half := (hi - lo) * 0.5
	var mid := (hi + lo) * 0.5
	var fine := PackedVector2Array()
	for i in f.size():
		var a := f[i]
		var b := f[(i + 1) % f.size()]
		var n := maxi(1, int(a.distance_to(b) / 0.16))
		for k in n: fine.append(a.lerp(b, k / float(n)))
	var tri := Geometry2D.triangulate_delaunay(fine)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tri.size(), 3):
		var c := (fine[tri[i]] + fine[tri[i + 1]] + fine[tri[i + 2]]) / 3.0
		if not Geometry2D.is_point_in_polygon(c, f): continue
		for j in 3:
			var v := fine[tri[i + j]]
			var u := (v - mid) / half.max(Vector2(0.05, 0.05))
			st.set_uv(Vector2(v.x * 0.5 + 0.5, 0.5 - v.y * 0.5))
			st.set_color(Color(absf(u.x), 0, 0))
			st.add_vertex(Vector3(u.x * span * 0.5, absf(u.x) * 0.42 - u.x * u.x * 0.25 + (1.0 - u.y * u.y) * 0.10, -u.y * chord * 0.5))
	st.generate_normals()
	return st.commit()

## Height along the top of the drawing, 0 at both ends, in units of its own width. This is the arch of a bridge.
static func profile(strokes: Array, bins := 13) -> PackedFloat32Array:
	var b := Hand.bounds(strokes)
	var top := PackedFloat32Array()
	top.resize(bins)
	top.fill(INF)
	for s: PackedVector2Array in strokes:
		for i in s.size() - 1:
			for k in 6:
				var p := s[i].lerp(s[i + 1], k / 6.0)
				var x := clampi(int((p.x - b.position.x) / maxf(b.size.x, 1.0) * bins), 0, bins - 1)
				top[x] = minf(top[x], p.y)
	var last := b.end.y
	for i in bins:
		if top[i] == INF: top[i] = last
		last = top[i]
	var out := PackedFloat32Array()
	for i in bins:
		var t := i / float(bins - 1)
		out.append(clampf((lerpf(top[0], top[bins - 1], t) - top[i]) / maxf(b.size.x, 1.0), 0.0, 0.32))
	for pass_ in 3:
		for i in range(1, bins - 1): out[i] = (out[i - 1] + out[i] * 2.0 + out[i + 1]) * 0.25
	return out

## The strokes as a picture: ink in red, for printing on things.
static func print_ink(strokes: Array, side := 320) -> ImageTexture:
	var buf := PackedByteArray()
	buf.resize(side * side)
	var r := side * 0.013
	for s: PackedVector2Array in fit(strokes):
		for i in maxi(1, s.size() - 1):
			var a := (Vector2(s[i].x, -s[i].y) * 0.47 + Vector2(0.5, 0.5)) * side
			var e := s[mini(i + 1, s.size() - 1)]
			var b := (Vector2(e.x, -e.y) * 0.47 + Vector2(0.5, 0.5)) * side
			var ab := b - a
			var ll := maxf(ab.length_squared(), 1e-4)
			for y in range(maxi(0, int(minf(a.y, b.y) - r - 1)), mini(side, int(maxf(a.y, b.y) + r + 2))):
				for x in range(maxi(0, int(minf(a.x, b.x) - r - 1)), mini(side, int(maxf(a.x, b.x) + r + 2))):
					var p := Vector2(x, y)
					var d := p.distance_to(a + ab * clampf((p - a).dot(ab) / ll, 0.0, 1.0))
					var c := int(clampf(r + 0.7 - d, 0.0, 1.0) * 255.0)
					if c > buf[y * side + x]: buf[y * side + x] = c
	var img := Image.create_from_data(side, side, false, Image.FORMAT_R8, buf)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
