class_name Sheet extends Control
## The page you draw on. Strokes are kept in page units: 1000 across, whatever the phone.
signal inked
const WIDE := 1000.0
var strokes: Array = []       # of PackedVector2Array
var ages: Array = []
var ghost: Array = []         # an old hand's lines, to follow
var old: Array = []           # finished lines already on the page
var pen := -1
var open := true
var limit := 40
var show_ghost := 0.0
var weight := 1.0
var _last := 0.0

func _ready() -> void:
	material = Kit.shader("ink")
	clip_contents = true

func unit() -> float: return size.x / WIDE

func _process(dt: float) -> void:
	var wet := false
	for i in ages.size():
		if ages[i] < 2.2:
			ages[i] += dt
			wet = true
	if wet or show_ghost > 0.0: queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if not open: return
	if e is InputEventScreenTouch:
		if e.pressed and pen == -1 and strokes.size() < limit:
			pen = e.index
			strokes.append(PackedVector2Array([e.position / unit()]))
			ages.append(0.0)
			queue_redraw()
		elif not e.pressed and e.index == pen: _lift()
	elif e is InputEventScreenDrag and e.index == pen and not strokes.is_empty():
		var p: Vector2 = e.position.clamp(Vector2.ZERO, size) / unit()
		var s: PackedVector2Array = strokes[-1]
		if s[-1].distance_to(p) > 5.0 and s.size() < 400:
			# Ease toward the finger, so a shaky line comes out as a sure one.
			s.append(s[-1].lerp(p, 0.72))
			strokes[-1] = s
			ages[-1] = 0.0
			var now := Time.get_ticks_msec() * 0.001
			if now - _last > 0.11:
				_last = now
				get_tree().call_group("scratch", "scratch", e.relative.length())
			queue_redraw()

func _lift() -> void:
	pen = -1
	inked.emit()

func undo() -> void:
	if strokes.is_empty(): return
	strokes.pop_back()
	ages.pop_back()
	pen = -1
	queue_redraw()
	inked.emit()

func wipe() -> void:
	strokes.clear()
	ages.clear()
	pen = -1
	queue_redraw()

func ink_length() -> float:
	var l := 0.0
	for s: PackedVector2Array in strokes:
		for i in s.size() - 1: l += s[i].distance_to(s[i + 1])
	return l

func _draw() -> void:
	var u := unit()
	for s: PackedVector2Array in old: Sheet.stroke(self, s, u, 5.0, Color(0, 0.45, 0, 0.8))
	if show_ghost > 0.0:
		var beat := 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
		for s: PackedVector2Array in ghost:
			var run := 0.0
			for i in s.size() - 1:
				var a := s[i] * u
				var b := s[i + 1] * u
				run += a.distance_to(b)
				if fmod(run, 22.0) < 13.0: draw_line(a, b, Color(0, 1, 0, show_ghost * beat), 5.0 * u + 1.0, true)
	for k in strokes.size():
		var wet: float = clampf(1.0 - ages[k] / 2.0, 0.0, 1.0)
		Sheet.stroke(self, strokes[k], u, 8.5 * weight, Color(wet, 0, 0, 1))

## A pen line: thick where the hand was slow, thin where it ran.
static func stroke(on: CanvasItem, s: PackedVector2Array, u: float, w: float, c: Color) -> void:
	if s.size() == 1:
		on.draw_circle(s[0] * u, w * 0.62 * u, c, true, -1.0, true)
		return
	var prev := w * 0.55
	for i in s.size() - 1:
		var a := s[i] * u
		var b := s[i + 1] * u
		var v := s[i].distance_to(s[i + 1])
		var tw := w * clampf(1.25 - v * 0.016, 0.5, 1.2)
		if i > s.size() - 6: tw *= 0.45 + 0.11 * (s.size() - i)
		prev = lerpf(prev, tw, 0.35)
		on.draw_line(a, b, c, prev * u, true)
		on.draw_circle(b, prev * 0.5 * u, c)

## How well one set of lines follows another: 0 to 1.
static func follow(mine: Array, theirs: Array, near := 52.0) -> float:
	var a := points(mine)
	var b := points(theirs)
	if a.is_empty() or b.is_empty(): return 0.0
	var on := func(p: PackedVector2Array, q: PackedVector2Array) -> float:
		var n := 0.0
		for v in p:
			var best := INF
			for w in q: best = minf(best, v.distance_squared_to(w))
			var d := sqrt(best)
			n += 1.0 if d < near else maxf(0.0, 1.0 - (d - near) / near)
		return n / p.size()
	var covered: float = on.call(b, a)
	var tidy: float = on.call(a, b)
	return 2.0 * covered * tidy / maxf(0.01, covered + tidy)

static func points(l: Array, gap := 24.0) -> PackedVector2Array:
	var o := PackedVector2Array()
	for s: PackedVector2Array in l:
		for i in s.size():
			if i == s.size() - 1 or s.size() == 1: o.append(s[i])
			else:
				var n := maxi(1, int(s[i].distance_to(s[i + 1]) / gap))
				if n > 1 or o.is_empty() or o[-1].distance_to(s[i]) >= gap * 0.6:
					for k in n: o.append(s[i].lerp(s[i + 1], k / float(n)))
	return o
