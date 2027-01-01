class_name OldHand extends RefCounted
## The lines Poirix started and never finished. Page units: 1000 by 775.

static func arc(c: Vector2, r: Vector2, a: float, b: float, n := 26) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in n + 1:
		var t := deg_to_rad(lerpf(a, b, i / float(n)))
		o.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
	return o

static func curve(p: Array, n := 10) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in p.size() - 1:
		var a: Vector2 = p[maxi(0, i - 1)]
		var b: Vector2 = p[i]
		var c: Vector2 = p[i + 1]
		var d: Vector2 = p[mini(p.size() - 1, i + 2)]
		for k in n: o.append(b.cubic_interpolate(c, a, d, k / float(n)))
	o.append(p[-1])
	return o

static func v(x: float, y: float) -> Vector2: return Vector2(x, y)

static func lid() -> Array:
	return [curve([v(190, 400), v(330, 275), v(500, 230), v(670, 275), v(810, 400)]), curve([v(190, 400), v(330, 495), v(500, 530), v(670, 495), v(810, 400)])]
static func iris() -> Array: return [arc(v(500, 380), v(118, 118), -90, 270, 34)]
static func pupil() -> Array:
	var o := [arc(v(500, 380), v(46, 46), -90, 270, 20)]
	for i in 5:
		var a := deg_to_rad(-140.0 + i * 25.0)
		o.append(PackedVector2Array([v(500, 380) + Vector2(cos(a), sin(a)) * 190.0, v(500, 380) + Vector2(cos(a), sin(a)) * 290.0]))
	return o

static func bone() -> Array: return [curve([v(140, 560), v(290, 330), v(480, 235), v(680, 215), v(870, 300)])]
static func quills() -> Array:
	var o := []
	for i in 6:
		var t := i / 5.0
		var top := v(lerpf(270, 850, t), lerpf(370, 290, t) - 60.0 * sin(t * PI))
		o.append(curve([top, top + v(8, 130), top + v(-14, 270 - t * 40)], 8))
	return o
static func tips() -> Array: return [curve([v(140, 560), v(255, 655), v(330, 600), v(395, 670), v(470, 605), v(540, 660), v(610, 590), v(690, 630), v(760, 545), v(830, 560), v(870, 300)])]

static func upper_lip() -> Array: return [curve([v(230, 400), v(370, 325), v(455, 300), v(500, 325), v(545, 300), v(630, 325), v(770, 400)])]
static func lower_lip() -> Array: return [curve([v(230, 400), v(360, 490), v(500, 525), v(640, 490), v(770, 400)])]
static func between() -> Array: return [curve([v(230, 400), v(370, 392), v(500, 412), v(630, 392), v(770, 400)])]

static func whole_eye() -> Array: return lid() + iris()
static func whole_wing() -> Array: return bone() + tips()
static func whole_mouth() -> Array: return upper_lip() + lower_lip()

# ---------------------------------------------------------------- the map
const MAP := {"crossing": Vector2(170, 640), "market": Vector2(455, 560), "gale": Vector2(745, 420), "library": Vector2(520, 230), "page": Vector2(850, 130)}

static func map_lines() -> Array:
	var o := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for k in MAP:
		var c: Vector2 = MAP[k]
		var r := 62.0 if k != "page" else 40.0
		var p := PackedVector2Array()
		var jag := []
		for i in 14: jag.append(rng.randf_range(0.65, 1.15))
		for i in 57:
			var a := i / 56.0 * 14.0
			var j := lerpf(jag[int(a) % 14], jag[(int(a) + 1) % 14], a - int(a))
			p.append(c + Vector2(cos(i / 56.0 * TAU) * r * j * 1.25, sin(i / 56.0 * TAU) * r * j * 0.8))
		o.append(p)
	# A tower, an awning, a wing, an arch, and a blank square.
	var t: Vector2 = MAP.crossing
	o.append(PackedVector2Array([t + v(-10, 10), t + v(-6, -34), t + v(6, -34), t + v(10, 10)]))
	t = MAP.market
	o.append(PackedVector2Array([t + v(-26, 12), t + v(-26, -10), t + v(0, -26), t + v(26, -10), t + v(26, 12)]))
	t = MAP.gale
	for i in 3: o.append(curve([t + v(-30, -14 + i * 14), t + v(-8, -24 + i * 14), t + v(10, -8 + i * 14), t + v(32, -18 + i * 14)], 5))
	t = MAP.library
	o.append(arc(t + v(0, 6), v(20, 30), 180, 360, 14))
	o.append(PackedVector2Array([t + v(-20, 6), t + v(-20, 18), t + v(20, 18), t + v(20, 6)]))
	t = MAP.page
	o.append(PackedVector2Array([t + v(-16, -20), t + v(16, -20), t + v(16, 20), t + v(-16, 20), t + v(-16, -20)]))
	for i in 16:
		var w := Vector2(rng.randf_range(60, 940), rng.randf_range(60, 720))
		var ok := true
		for k in MAP: ok = ok and w.distance_to(MAP[k]) > 105.0
		if ok: o.append(curve([w, w + v(12, -7), w + v(24, 0), w + v(36, -7), w + v(48, 0)], 4))
	return o

## He drew a great many pears.
static func pear(i := 0) -> Array:
	var k := 1.0 + 0.06 * sin(i * 2.3)
	var o := [curve([v(500, 250), v(560, 300), v(585 * k, 400), v(660 * k, 500), v(640, 620), v(500, 670), v(360, 620), v(340 / k, 500), v(415 / k, 400), v(440, 300), v(500, 250)], 8)]
	o.append(curve([v(500, 255), v(505 + 14 * sin(i * 1.7), 205), v(530 + 22 * cos(i * 2.1), 165)], 6))
	if i % 2: o.append(curve([v(520, 200), v(590, 170), v(640, 195), v(585, 225), v(520, 200)], 5))
	for j in 5: o.append(curve([v(560 + j * 14, 480 + j * 9), v(590 + j * 10, 540 + j * 6), v(570 + j * 8, 600 + j * 3)], 4))
	return o
