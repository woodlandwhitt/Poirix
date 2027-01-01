class_name Save extends RefCounted
## What is remembered. One file on the phone, nothing sent anywhere.
const FILE := "user://poirix.save"
var chapter := 0
var crowns := 0
var heavy := false
var oak_ink := false
var sea_ink := false
var gold_ink := false
var pages: Array = []        # {n: name, s: strokes, sold: to whom}
var sold := {}
var served := {}
var flags := {}
var finished := false
var ending := ""
var music_db := -2.0
var look := 1.0
var quality := 1
var calm := false
var mute := false
var keep := true

func load_file() -> void:
	if not FileAccess.file_exists(FILE): return
	var d: Variant = FileAccess.open(FILE, FileAccess.READ).get_var()
	if d is Dictionary:
		for k in d:
			if k in self: set(k, d[k])

func write() -> void:
	if not keep: return
	var d := {}
	for k in ["chapter", "crowns", "heavy", "oak_ink", "sea_ink", "gold_ink", "pages", "sold", "served", "flags", "finished", "ending", "music_db", "look", "quality", "calm", "mute"]: d[k] = get(k)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_var(d)

func fresh() -> void:
	chapter = 0
	crowns = 0
	heavy = false
	oak_ink = false
	sea_ink = false
	gold_ink = false
	pages = []
	sold = {}
	served = {}
	flags = {}
	ending = ""

func page(name_: String, strokes: Array) -> void:
	pages.append({"n": name_, "s": strokes.duplicate(true)})
	if pages.size() > 80: pages.remove_at(0)
