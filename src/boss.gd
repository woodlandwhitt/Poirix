class_name Boss extends Node3D
## Something Poirix began and left. It rages because it is unfinished. You don't kill it. You finish it.
var game
var world: World
var title := ""
var sittings := []           # {name, ghost, old, note, say, enough}
var done_ := 0
var stage := "sleep"         # sleep, storm, still, calm
var clock := 0.0
var t := 0.0
var retries := 0
var plate: Texture2D
var pulses := []             # rings of water or wind: {at, r, speed, reach, hurt, high}
var marks := []              # places about to be struck: {at, r, t, node, fn}
var _still_ends := 0.0
var asked := false

func _init(g, w: World) -> void:
	game = g
	world = w

func _ready() -> void: build()
func build() -> void: pass
func animate(_dt: float) -> void: pass
func attack(_n: int) -> void: pass
func kneel(_on: bool) -> void: pass
func gain(_part: int) -> void: pass

func _process(dt: float) -> void:
	clock += dt
	t += dt
	animate(dt)
	if game.playing or game.quick:
		_pulses(dt)
		_marks(dt)

## The fight, start to finish.
func face_it() -> void:
	while done_ < sittings.size() and world.alive:
		stage = "storm"
		var blows := 2 + mini(done_, 1) if retries == 0 else 1
		if game.quick: blows = 1
		for i in blows:
			if not world.alive: return
			await world.until(func(): return game.playing)
			await attack(i)
			await world.pause(0.9)
		stage = "still"
		kneel(true)
		game.sound.fx("still", -4.0)
		asked = false
		_still_ends = 16.0
		game.ui.tell("It has gone still. Open the book.", 5.0)
		if done_ == 0 and retries == 0 and sittings[0].has("coach"): game.director.aside(sittings[0].coach, 0.4)
		var ok := false
		while _still_ends > 0.0 and world.alive:
			await get_tree().process_frame
			if game.playing: _still_ends -= get_process_delta_time()
			if asked or game.quick:
				asked = false
				ok = await sit()
				break
		kneel(false)
		if ok:
			retries = 0
			done_ += 1
			await gain(done_)
		else: retries += 1
	stage = "calm"

## One sitting: the old page, the missing lines, and your hand.
func sit() -> bool:
	var s: Dictionary = sittings[done_]
	if game.quick: return true
	game.playing = false
	var old := []
	for i in done_: old.append_array(sittings[i].ghost)
	var r: Dictionary = await game.journal.ask({"mode": "trace", "title": title, "note": s.note, "ghost": s.ghost, "old": old, "seal": "Finish", "enough": s.get("enough", 0.74), "art": plate})
	game.playing = true
	if r.closed: return false
	game.save.page(s.name, old + r.strokes)
	return true

# ---------------------------------------------------------------- blows
func pulse(at: Vector3, speed: float, reach: float, hurt: float, high: float) -> void:
	pulses.append({"at": at, "r": 1.0, "speed": speed, "reach": reach, "hurt": hurt, "high": high, "hit": false})

func _pulses(dt: float) -> void:
	for p: Dictionary in pulses.duplicate():
		p.r += p.speed * dt
		on_pulse(p)
		if p.r > p.reach:
			pulses.erase(p)
			on_pulse_end(p)
			continue
		var pl: Player = game.player
		var d := Vector2(pl.global_position.x - p.at.x, pl.global_position.z - p.at.z).length()
		if not p.hit and p.r > d:
			p.hit = true
			if absf(p.r - d) < 3.0 and pl.global_position.y < p.at.y + p.high and not sheltered(p.at): pl.hurt(p.hurt, p.at)
			elif sheltered(p.at): on_blocked()

func on_pulse(_p: Dictionary) -> void: pass
func on_pulse_end(_p: Dictionary) -> void: pass
func on_blocked() -> void: game.sound.fx("splash", -8.0)

## Is there something solid between you and it, close enough to hide behind?
func sheltered(from: Vector3) -> bool:
	var p: Vector3 = game.player.global_position + Vector3.UP * 0.9
	var d := (Vector3(from.x, p.y, from.z) - p).normalized()
	var q := PhysicsRayQueryParameters3D.create(p, p + d * 5.5, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return not h.is_empty()

## Warn, then strike.
func mark(at: Vector3, r: float, wait: float, fn: Callable, c := Color(0.05, 0.03, 0.03)) -> void:
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(r, r) * 2.0
	m.mesh = q
	m.material_override = Kit.shader("mark", {"ink": c, "k": 0.0})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	m.global_position = at + Vector3.UP * 0.07
	marks.append({"at": at, "r": r, "t": 0.0, "wait": wait, "node": m, "fn": fn})

func _marks(dt: float) -> void:
	for m: Dictionary in marks.duplicate():
		m.t += dt
		(m.node.material_override as ShaderMaterial).set_shader_parameter("k", clampf(m.t / m.wait, 0.0, 1.0))
		if m.t >= m.wait:
			marks.erase(m)
			var d := Vector2(game.player.global_position.x - m.at.x, game.player.global_position.z - m.at.z).length()
			m.fn.call(d < m.r and absf(game.player.global_position.y - m.at.y) < 3.0)
			create_tween().tween_callback(m.node.queue_free).set_delay(0.05)

static var _stone := {}
const TONE := {"namaqualand_boulder_05": Color(0.62, 0.62, 0.64), "boulder_01": Color(1.0, 1.06, 1.12), "namaqualand_boulder_02": Color(0.92, 1.0, 1.08), "namaqualand_cliff_01": Color(0.88, 0.92, 0.96), "dutch_ship_medium": Color(1.5, 1.45, 1.4)}
func rock(id: String, parent: Node3D, at: Vector3, size: Vector3, turn := Vector3.ZERO, tint: Material = null) -> Node3D:
	## A scan squeezed to a given size, for building a body.
	var n := Kit.scan(id)
	parent.add_child(n)
	var b := AABB()
	for m in Kit.meshes(n):
		b = b.merge(m.get_aabb()) if b.size != Vector3.ZERO else m.get_aabb()
		if tint is BaseMaterial3D and m.mesh.surface_get_material(0) is BaseMaterial3D:
			var key := id + tint.resource_name
			if not _stone.has(key):
				var d: BaseMaterial3D = m.mesh.surface_get_material(0).duplicate()
				d.albedo_color = (tint as BaseMaterial3D).albedo_color * (TONE.get(id, Color.WHITE))
				d.roughness = 0.55
				d.metallic_specular = 0.6
				_stone[key] = d
			m.material_override = _stone[key]
	n.scale = size / b.size.max(Vector3.ONE * 0.01)
	n.rotation = turn
	n.position = at - n.basis * b.get_center()
	return n
