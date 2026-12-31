class_name PageView extends Control
## A drawing, shown small.
var strokes: Array = []
var weight := 9.0
var amount := 1.0
var tint := Color(0.12, 0, 0, 1)

func _ready() -> void:
	material = Kit.shader("ink")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if strokes.is_empty(): return
	var b := Hand.bounds(strokes)
	var k := minf(size.x / maxf(b.size.x, 60.0), size.y / maxf(b.size.y, 60.0)) * 0.82
	var off := size * 0.5 - b.get_center() * k
	var total := 0
	for s in strokes: total += s.size()
	var left := int(total * amount)
	for s: PackedVector2Array in strokes:
		if left <= 0: break
		var q := PackedVector2Array()
		for i in mini(s.size(), left): q.append(s[i] * k + off)
		left -= s.size()
		if q.size() > 1: Sheet.stroke(self, q, 1.0, maxf(2.0, weight * k), tint)
