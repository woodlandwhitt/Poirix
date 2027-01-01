class_name Hand extends RefCounted
## Reads a drawing. A small network trained on Google's Quick, Draw! sketches (CC BY 4.0) runs here, in script, offline.
## tools/train_hand.py makes story/hand.bin. The drawing never leaves the phone.
const SIDE := 28
static var names: PackedStringArray
static var _w: Array[PackedFloat32Array] = []

static func ready() -> void:
	if not _w.is_empty(): return
	names = PackedStringArray(JSON.parse_string(FileAccess.get_file_as_string("res://story/hand.json")))
	var f := FileAccess.open("res://story/hand.bin", FileAccess.READ)
	while f.get_position() < f.get_length():
		var n := f.get_32()
		var s := f.get_float()
		var raw := f.get_buffer(n * 2)
		var a := PackedFloat32Array()
		a.resize(n)
		for i in n: a[i] = raw.decode_s16(i * 2) * s
		_w.append(a)

## Strokes to the 28 by 28 picture the network was taught with: fitted to a square, drawn 16 wide on a 304 page.
static func raster(strokes: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIDE * SIDE)
	var box := bounds(strokes)
	var big := maxf(maxf(box.size.x, box.size.y), 1.0)
	var k := (255.0 / big) * (SIDE / 304.0)
	var off := Vector2(SIDE, SIDE) * 0.5 - box.get_center() * k
	var r := 8.0 * SIDE / 304.0
	for s: PackedVector2Array in strokes:
		for i in maxi(1, s.size() - 1):
			var a := s[i] * k + off
			var b := s[mini(i + 1, s.size() - 1)] * k + off
			var ab := b - a
			var ll := maxf(ab.length_squared(), 1e-6)
			for y in range(maxi(0, int(minf(a.y, b.y) - 1.6)), mini(SIDE, int(maxf(a.y, b.y) + 2.6))):
				for x in range(maxi(0, int(minf(a.x, b.x) - 1.6)), mini(SIDE, int(maxf(a.x, b.x) + 2.6))):
					var p := Vector2(x + 0.5, y + 0.5)
					var d := p.distance_to(a + ab * clampf((p - a).dot(ab) / ll, 0.0, 1.0))
					var c := clampf(r + 0.5 - d, 0.0, 1.0)
					var j := y * SIDE + x
					if c > out[j]: out[j] = c
	return out

static func bounds(strokes: Array) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for s: PackedVector2Array in strokes:
		for p in s:
			lo = lo.min(p)
			hi = hi.max(p)
	return Rect2(lo, hi - lo) if lo.x < INF else Rect2()

static func _conv(x: PackedFloat32Array, side: int, ci: int, co: int, w: PackedFloat32Array, bias: PackedFloat32Array) -> PackedFloat32Array:
	# A 3 by 3 convolution, a rectifier and a halving, in one pass over each output channel.
	var hs := side >> 1
	var out := PackedFloat32Array()
	out.resize(co * hs * hs)
	var acc := PackedFloat32Array()
	var ss := side * side
	for o in co:
		acc.resize(0)
		acc.resize(ss)
		acc.fill(bias[o])
		for i in ci:
			var wo := (o * ci + i) * 9
			var xo := i * ss
			for ky in 3:
				for kx in 3:
					var g := w[wo + ky * 3 + kx]
					if absf(g) < 0.004: continue
					var dy := ky - 1
					var dx := kx - 1
					var x0 := maxi(0, -dx)
					var x1 := mini(side, side - dx)
					for y in range(maxi(0, -dy), mini(side, side - dy)):
						var ar := y * side
						var br := xo + (y + dy) * side + dx
						for c in range(x0, x1):
							acc[ar + c] += g * x[br + c]
		var q := o * hs * hs
		for y in hs:
			var r := y * 2 * side
			for c in hs:
				var a := r + c * 2
				out[q + y * hs + c] = maxf(0.0, maxf(maxf(acc[a], acc[a + 1]), maxf(acc[a + side], acc[a + side + 1])))
	return out

static func _dense(x: PackedFloat32Array, n: int, w: PackedFloat32Array, bias: PackedFloat32Array, rect: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var m := x.size()
	for o in n:
		var v := bias[o]
		var r := o * m
		for i in m: v += w[r + i] * x[i]
		out[o] = maxf(0.0, v) if rect else v
	return out

static func scores(img: PackedFloat32Array) -> PackedFloat32Array:
	ready()
	var x := _conv(img, 28, 1, 16, _w[0], _w[1])
	x = _conv(x, 14, 16, 32, _w[2], _w[3])
	x = _conv(x, 7, 32, 64, _w[4], _w[5])
	x = _dense(x, 96, _w[6], _w[7], true)
	return _dense(x, names.size(), _w[8], _w[9], false)

## The best guesses, most likely first: [[name, chance], ...]
static func read(strokes: Array, count := 5) -> Array:
	if strokes.is_empty(): return []
	var s := scores(raster(strokes))
	var top := -INF
	for v in s: top = maxf(top, v)
	var sum := 0.0
	for i in s.size():
		s[i] = exp(s[i] - top)
		sum += s[i]
	var list := []
	for i in s.size(): list.append([names[i], s[i] / sum])
	list.sort_custom(func(a, b): return a[1] > b[1])
	return list.slice(0, count)
