class_name World extends Node3D
## A place in the story. Each chapter builds itself, then tells itself.
var game
var g := {}                  # the ground
var sky := {}
var sea_level := 0.0
var ceiling := 26.0
var actors := {}
var spots := []              # things you can do: {at, r, label, fn, on}
var goal_point: Variant = null
var alive := true
var things_to_say := {}
var winds := []              # {at, r, top, lift}
var gust := Vector3.ZERO
var music := ""
var weather := {}
var clock := 0.0
var ground_z := 0.0          # where the middle of the ground is

func _init(g_) -> void: game = g_

func _exit_tree() -> void: alive = false

func build() -> void: pass
func start_at() -> Array: return [Vector3(0, 2, 0), 0.0]
func story() -> void: pass
func tick(_dt: float) -> void: pass

# ---------------------------------------------------------------- questions the player and the maker ask
func land_near(p: Vector3) -> float: return Kit.height_at(g, p.x, p.z) if not g.is_empty() else -20.0

func surface_at(p: Vector3) -> String:
	return "sand" if land_near(p) > p.y - 0.35 else "wood"

func is_firm(p: Vector3) -> bool: return p.y > sea_level + 0.15 and land_near(p) > p.y - 1.6

func door_exit(p: Vector3, f: Vector3) -> Variant:
	# The next firm ground beyond the gap you are facing.
	var gap := false
	var d := 3.0
	while d < 60.0:
		var h := land_near(p + f * d)
		if h < sea_level - 0.2: gap = true
		elif gap and h > sea_level + 0.4: return Vector3(p.x + f.x * (d + 1.5), land_near(p + f * (d + 1.5)) + 0.3, p.z + f.z * (d + 1.5))
		d += 0.5
	return null

func goal_at() -> Variant: return goal_point

func lift_at(p: Vector3) -> float:
	var l := 0.0
	for w: Dictionary in winds:
		var d := Vector2(p.x - w.at.x, p.z - w.at.z).length()
		if d < w.r and p.y < w.top and p.y > w.at.y - 2.0: l = maxf(l, w.lift * smoothstep(w.r, w.r * 0.5, d) * smoothstep(w.top, w.top - 4.0, p.y))
	return l

## What the journal shows when you open it here.
func page() -> Dictionary:
	return {"mode": "free", "title": "", "note": "Draw what you need.", "seal": "Make it"}

## True when the story has its own use for the open book just now.
func wants_page() -> bool:
	var b: Variant = get("boss")
	if b is Boss and (b as Boss).stage == "still":
		(b as Boss).asked = true
		return true
	return false

func on_made(_word: String, _out: Dictionary) -> void: pass
func on_washed() -> void: pass
func recover() -> Vector3: return game.player.safe + Vector3.UP * 0.2

# ---------------------------------------------------------------- telling
func person(who: String, at: Vector3, eye := 1.56) -> Actor:
	var a := Actor.new(game, who, eye)
	add_child(a)
	a.global_position = at
	actors[who] = a
	return a

func spot(at: Vector3, r: float, label: String, fn: Callable) -> Dictionary:
	var s := {"at": at, "r": r, "label": label, "fn": fn, "on": true}
	spots.append(s)
	return s

func nearest_spot() -> Dictionary:
	var best := {}
	var bd := INF
	for s: Dictionary in spots:
		if not s.on: continue
		var d: float = s.at.distance_to(game.player.global_position + Vector3.UP)
		if d < s.r and d < bd:
			bd = d
			best = s
	return best

func goal(text: String, at: Variant = null) -> void:
	goal_point = at
	game.ui.set_goal(text)

## Wait until something is so. Gives up quietly if the place is gone.
func until(test: Callable) -> void:
	while alive and is_inside_tree():
		if test.call(): return
		await get_tree().process_frame

func near(p: Vector3, r: float) -> void:
	await until(func(): return game.playing and Vector2(game.player.global_position.x - p.x, game.player.global_position.z - p.z).length() < r and absf(game.player.global_position.y - p.y) < maxf(r, 4.0))

func pause(s: float) -> void:
	if game.quick: return
	await get_tree().create_timer(s).timeout

func _process(dt: float) -> void:
	clock += dt
	if game.playing: tick(dt)

# ---------------------------------------------------------------- furniture
func lantern(at: Vector3, on := true, size := 0.5) -> void:
	var n := Kit.put(self, "wooden_lantern_01", at, randf() * 360.0)
	var b := AABB()
	for m in Kit.meshes(n): b = b.merge(m.get_aabb())
	n.scale = Vector3.ONE * size / maxf(0.05, b.size.y)
	if on:
		var f := Kit.add(self, SphereMesh.new(), at + Vector3.UP * size * 0.42, Kit.plain(Color(1.0, 0.62, 0.25), 1.0, 0.0, 8.0))
		f.scale = Vector3(0.04, 0.075, 0.04)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Kit.lamp(self, at + Vector3.UP * size * 0.9, Color(1.0, 0.62, 0.3), 1.6, 6.5)

## Tussocks of sea grass. The colour says how dry.
func grass(count: int, seed_: int, ok: Callable, size := 1.0, far := 34.0, root := Color(0.10, 0.13, 0.05), tip := Color(0.50, 0.48, 0.24), wind := 1.0) -> void:
	if game.quick: return
	count = int(count * [0.35, 0.7, 1.0][game.save.quality])
	var mat := Kit.shader("blade", {"root": root, "tip": tip, "wind": wind})
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var cells := {}
	var half: float = g.size * 0.5
	var tries := 0
	var made := 0
	while made < count and tries < count * 16:
		tries += 1
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half) + ground_z
		var h := land_near(Vector3(x, 0, z))
		if not ok.call(x, z, h): continue
		made += 1
		var key := Vector3i(int(floorf(x / 14.0)), int(floorf(z / 14.0)), rng.randi() % 3)
		if not cells.has(key): cells[key] = []
		var s := size * rng.randf_range(0.6, 1.35)
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.75, 1.25), s)), Vector3(x, h - 0.04, z)))
	for k in cells: Kit.scatter(self, Kit.tuft(k.z), cells[k], false, far, mat)

func rocks(id: String, count: int, seed_: int, ok: Callable, lo: float, hi: float, sink := 0.25, solid := false) -> void:
	var p := Kit.part(id)
	if p.is_empty(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var half: float = g.size * 0.5
	var list := []
	var tries := 0
	while list.size() < count and tries < count * 40:
		tries += 1
		var x := rng.randf_range(-half, half)
		var z := rng.randf_range(-half, half)
		var h := land_near(Vector3(x, 0, z))
		if not ok.call(x, z, h): continue
		var s := lerpf(lo, hi, pow(rng.randf(), 2.2))
		var t: Transform3D = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)) * Basis().scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), Vector3(x, h - sink * s, z)) * p[1]
		list.append(t)
		if solid and s > (lo + hi) * 0.4:
			var b := StaticBody3D.new()
			var c := CollisionShape3D.new()
			c.shape = p[0].create_convex_shape(true, true)
			b.add_child(c)
			add_child(b)
			b.global_transform = t
	Kit.scatter(self, p[0], list, true, 110.0)

func gulls(n: int, at: Vector3, r: float) -> void:
	for i in n:
		var b := Gull.new()
		b.home = at
		b.reach = r * randf_range(0.6, 1.3)
		b.t = randf() * 60.0
		b.high = randf_range(8.0, 20.0)
		add_child(b)
