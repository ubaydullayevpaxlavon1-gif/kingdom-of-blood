extends RefCounted
## THE ARMOURY (tools/forge.py): every weapon a man, a knight or a lord carries in these lands. Six ways to fight (kind);
## each weapon bends its own numbers, has its own model for the hand at 48 angles, and icons struck from the same relief.
const DIR := "res://assets/arms/"
const BASE := {
	"sword": {"spd": 1.0, "dmg": 1.0, "reach": 1.0, "st": 1.0, "poise": 1.0, "arc": 1.0, "crit": 0.12},
	"greatsword": {"spd": 1.55, "dmg": 1.8, "reach": 1.28, "st": 1.6, "poise": 2.2, "arc": 1.25, "crit": 0.1},
	"axe": {"spd": 1.25, "dmg": 1.42, "reach": 0.95, "st": 1.3, "poise": 1.7, "arc": 1.05, "crit": 0.16},
	"spear": {"spd": 1.08, "dmg": 1.05, "reach": 1.5, "st": 1.05, "poise": 0.8, "arc": 0.45, "crit": 0.14},
	"dagger": {"spd": 0.58, "dmg": 0.6, "reach": 0.72, "st": 0.55, "poise": 0.5, "arc": 0.8, "crit": 0.32},
	"bow": {"spd": 1.0, "dmg": 0.95, "reach": 1.0, "st": 1.1, "poise": 0.4, "arc": 1.0, "crit": 0.15}}
const KIND_N := {"sword": "Sword", "greatsword": "Greatsword", "axe": "Axe & Mace", "spear": "Polearm", "dagger": "Dagger", "bow": "Bow"}
const EL_N := {"fire": "Burning edge", "frost": "Bitter cold", "shadow": "Shadow-touched", "blood": "Drinks blood", "bleed": "Opens veins", "poison": "Venomous", "holy": "Dawnlit"}
const EL_C := {"fire": Color(1.0, 0.55, 0.2), "frost": Color(0.6, 0.85, 1.0), "shadow": Color(0.7, 0.45, 1.0), "blood": Color(0.95, 0.2, 0.22), "bleed": Color(0.9, 0.25, 0.2), "poison": Color(0.55, 0.9, 0.35), "holy": Color(1.0, 0.9, 0.55)}
const LORD := {"butcher": "the Butcher", "mirewitch": "the Mire Witch", "hollowking": "the Hollow King", "demon": "the Ashen King", "regent": "Aldric, the Blood King", "sylvaine": "Sylvaine, the Rooted Queen",
	"ozymar": "Ozymar, the Sand-Risen King", "halvard": "Ser Halvard, the Frozen Knight", "colossus": "the Rift Colossus", "champion": "the Champion of the Arena"}
const LAND := {"town": "the Great Kingdom", "forest": "Blackwood", "desert": "the Sunscar", "snow": "Frostmourne", "high": "the Ironfang Highlands", "swamp": "the Mire", "hollow": "Hollowveil", "japan": "Sakuragawa", "lava": "the Ashen Reach",
	"sunken": "the drowned shores", "blood": "Bloodfall", "capital": "Valdoria", "jungle": "the jungles", "coral": "the pirate ports", "aval": "the bright lands", "sava": "the red plains"}

static var db: Dictionary = {}
static var idx: Dictionary = {}
static var idx_i: Dictionary = {}
static var icons: Texture2D
static var small: Texture2D
static var items: Texture2D
static var items_s: Texture2D
static var model_id := ""
static var model: ImageTexture

static func all() -> Dictionary:
	var out := {}
	db = preload("res://scripts/arms_db.gd").DB
	for i in db.arms.size():
		var a: Dictionary = db.arms[i]
		var w: Dictionary = (BASE[a.kind] as Dictionary).duplicate()
		w.merge(a.get("mod", {}), true)
		for k in ["name", "desc", "kind", "zone", "boss", "price", "el"]: if a.has(k): w[k] = a[k]
		w["rar"] = int(a.rar)
		out[a.id] = w
		idx[a.id] = i
	for i in db.items.size(): idx_i[db.items[i]] = i
	return out

static func _load() -> void:
	icons = load(DIR + "icons.png"); small = load(DIR + "small.png"); items = load(DIR + "items.png"); items_s = load(DIR + "items_s.png")

static func _cell(i: int, c: int) -> Rect2:
	return Rect2((i % int(db.cols)) * c, (i / int(db.cols)) * c, c, c)

## The big icon (44 px art) of a weapon or a thing, centred at p; k screen pixels to one of the art's.
static func icon(ci: CanvasItem, id: String, p: Vector2, k: float, mod := Color.WHITE) -> void:
	if icons == null: _load()
	var r := Rect2(p - Vector2(22, 22) * k, Vector2(44, 44) * k)
	if id == "sphere":
		ci.draw_texture_rect(load("res://assets/m2/cine/sphere%s.png" % ("_on" if Game.flags.get("sphere_on", false) else "")), r.grow(-4.0 * k), false, mod)
	elif idx.has(id): ci.draw_texture_rect_region(icons, r, _cell(idx[id], 44), mod)
	elif idx_i.has(id): ci.draw_texture_rect_region(items, r, _cell(idx_i[id], 44), mod)

## The small one, 20x20, corner at p.
static func mini_(ci: CanvasItem, id: String, p: Vector2, mod := Color.WHITE) -> void:
	if icons == null: _load()
	if id == "sphere": ci.draw_texture_rect(load("res://assets/m2/props/sphere.png"), Rect2(p, Vector2(20, 20)), false, mod)
	elif idx.has(id): ci.draw_texture_rect_region(small, Rect2(p, Vector2(20, 20)), _cell(idx[id], 20), mod)
	elif idx_i.has(id): ci.draw_texture_rect_region(items_s, Rect2(p, Vector2(20, 20)), _cell(idx_i[id], 20), mod)

static func _book(o: Array) -> PackedByteArray:
	var f := FileAccess.open(DIR + "arms.dat", FileAccess.READ)
	f.seek(int(o[0]))
	return f.get_buffer(int(o[1]))

static func _forge(id: String) -> void:
	model_id = id
	var c := int(db.cell); var n := int(db.ang)
	var sets := 3 if db.arms[idx[id]].kind == "bow" else 1
	var raw := _book(db.arms[idx[id]].o).decompress(c * c * 4 * n * sets, FileAccess.COMPRESSION_ZSTD)
	var src := Image.create_from_data(c, c * n * sets, false, Image.FORMAT_RGBA8, raw)
	var im := Image.create(c * 12, c * 4 * sets, false, Image.FORMAT_RGBA8)
	for i in n * sets: im.blit_rect(src, Rect2i(0, i * c, c, c), Vector2i((i % 12) * c, (i / 12) * c))
	model = ImageTexture.create_from_image(im)

## The model in the hand: grip at p, pointing along angle a (radians), drawn upright - every angle was lit on its own.
static func hold(ci: CanvasItem, id: String, p: Vector2, a: float, mod := Color.WHITE, pull := 0) -> void:
	if not idx.has(id): return
	if model_id != id: _forge(id)
	var n := int(db.ang); var c := int(db.cell)
	var f := posmod(roundi(a / TAU * n), n) + pull * n
	ci.draw_texture_rect_region(model, Rect2(p.round() - Vector2(c, c) * 0.5, Vector2(c, c)), Rect2((f % 12) * c, (f / 12) * c, c, c), mod)

static func source(w: Dictionary) -> String:
	if w.has("boss"): return "Still in the hands of %s." % LORD.get(w.boss, "its master")
	if w.has("zone"): return "Sold by the merchants of %s for %d souls." % [LAND.get(w.zone, w.zone), int(w.price)]
	return "Sold by wandering merchants for %d souls." % int(w.get("price", 0))
