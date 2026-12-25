extends RefCounted
## THE CAST (tools/folk/): every people of the realm with its own cut of clothes, every kingdom with its own
## men-at-arms, all of them animated frame by frame in three views. The pictures hold palette indices, so each
## person gets colours, skin and hair of his own: no two neighbours look alike.

const DIR := "res://assets/folk/cast/"
## which people live where
const PEOPLE := {"hrim": "snow", "skarn": "lava", "verd": "jungle", "aval": "aval", "coral": "coral", "grave": "sunken", "isle": "sunken", "veil": "hollow", "sea": "coral",
	"xoch": "jungle", "myce": "swamp", "crys": "aval", "pale": "forest", "amber": "forest", "prism": "aval", "mang": "jungle", "bloom": "town", "storm": "high", "star": "hollow",
	"cany": "sava", "sava": "sava", "salt": "desert", "bone": "blood", "heath": "high"}
## the far lands dye their cloth in colours of their own: [main cloth, second, third]
const DYES := {
	"hrim": [["c8d4e0", "9ab4cc", "e0e0e4"], ["5a7088", "48586c"], ["3a6a9a", "5a4a8a", "8ab8d0"]],
	"skarn": [["3a2a30", "4a2420"], ["241c1e"], ["d05a18", "a8281c"]],
	"grave": [["3a4a50", "44505a", "2e3c44"], ["262e34"], ["7a8a80", "8a7a5a"]],
	"xoch": [["e0d4b0", "2c8a5c", "c8402c"], ["1f7a8a", "d8a030"], ["d09a28", "1f8a5a"]],
	"verd": [["6a9a3a", "c8b888", "3a7a4a"], ["8a4a2a", "c87a2a"], ["b83a5a", "e0a840"]],
	"mang": [["3a7a70", "5a6a4a", "b89a68"], ["2a4a4a", "6a3a4a"], ["c86a4a", "4aa090"]],
	"myce": [["7a5a7a", "5c4a6c", "8a6a5a"], ["3a2e40", "4a3a34"], ["b0607a", "6a4a8a", "a89060"]],
	"crys": [["8a7ab0", "b0a0c8", "6a6aa0"], ["4a3f6a"], ["c080c0", "60a0c0"]],
	"pale": [["b8b8a8", "8a9a90", "a8a0a0"], ["5a5c58", "6a5a50"], ["7a9aa0", "9a8a9a", "5a6a68"]],
	"amber": [["a8642a", "8a4a24", "b8863a"], ["4a3020", "5a3a28"], ["c88a2a", "7a2c20"]],
	"prism": [["d8a878", "70b0a8", "d0c080"], ["8a5a48", "4a7a80"], ["c86a50", "4a8ab0", "d0a040"]],
	"bloom": [["c87a90", "8aa860", "a888b8", "d8c080"], ["5a5a48", "6a4a5a"], ["d0607a", "7a9a4a", "e0b050"]],
	"storm": [["4a5a70", "5a6068", "3a4a5a"], ["2e343e"], ["2a3040", "6a7a98"]],
	"star": [["2c3058", "3a2c5a", "24405a"], ["1a1c30"], ["b0a050", "5a5aa0"]],
	"cany": [["b8562c", "c88a4a", "8a3a24"], ["5a2e20"], ["2a7a80", "d0a04a", "7a2a2a"]],
	"salt": [["e4dcd4", "c8b8b8", "d8c8c8"], ["a89090", "8a8a98"], ["c87a80", "5a90a0"]],
	"bone": [["c0b090", "8a6a58", "6a4a44"], ["3a2c2a"], ["7a2a24", "4a3a34"]],
	"heath": [["7a5a88", "5c6a48", "8a6a78"], ["4a4048"], ["4a2c58", "3a4a34", "8a4a6a"]]}
const RAMP := {7: [0.26, 0.50, 0.80, 1.14, 1.55], 12: [0.26, 0.50, 0.80, 1.14, 1.55], 8: [0.30, 0.56, 0.86, 1.18, 1.55], 0: [0.40, 0.68, 0.88, 1.04, 1.16]}
const BASIC := {0: "d6a27c", 1: "4a3222", 2: "6a4a32", 3: "4a4048", 4: "7a2a2a", 5: "5a3c24", 6: "33261c", 7: "8d98a4", 8: "c09a4a", 9: "8a6640", 10: "a89478", 11: "a83030", 12: "aab2ba", 13: "7a2a2a", 14: "c8bca0", 15: "f0ead8"}

static var db: Dictionary = {}
static var live: Dictionary = {}       # sheet name -> WeakRef(ImageTexture): a land's people leave memory with it
static var sh: Shader

static func open() -> bool:
	if db.is_empty():
		var p := DIR + "cast.json"
		if FileAccess.file_exists(p):
			var d = JSON.parse_string(FileAccess.get_file_as_string(p))
			if d is Dictionary: db = d
	return not db.is_empty()

static func has(n: String) -> bool:
	return open() and db.who.has(n)

static func people(zone: String) -> String:
	return PEOPLE.get(zone, zone)

## Who is this person? A design of his own people that fits sex, age and trade.
static func pick(look: Dictionary, zone: String, h: int) -> String:
	var z := people(zone)
	if not has(z + "_m1"): z = "town"
	if look.get("kid", false): return z + ("_g" if look.get("fem", false) else "_b")
	if look.get("old", false): return z + ("_ow" if look.get("fem", false) else "_om")
	if look.get("fem", false): return z + ("_w1" if h % 2 == 0 else "_w2")
	match String(look.get("role", "")):
		"farmer", "shepherd", "fisher", "forager": return z + "_m1"
		"smith", "miner", "woodcut": return z + "_m2"
		"merchant", "noble", "porter": return z + "_m3"
	return z + ["_m1", "_m2", "_m3"][h % 3]

## The kingdom's own men-at-arms (some have two kinds).
static func guard(zone: String, h: int) -> String:
	var n := "k_" + people(zone)
	if not has(n): n = "k_town"
	return n + "2" if h % 3 == 2 and has(n + "2") else n

## The sheets lie side by side as <name>.dat, or bound together in one book (all.dat, with all.json as its index).
static var book: Dictionary = {}
static func _bytes(n: String) -> PackedByteArray:
	if FileAccess.file_exists(DIR + n + ".dat"): return FileAccess.get_file_as_bytes(DIR + n + ".dat")
	if book.is_empty(): book = JSON.parse_string(FileAccess.get_file_as_string(DIR + "all.json"))
	var f := FileAccess.open(DIR + "all.dat", FileAccess.READ)
	f.seek(int(book[n][0]))
	return f.get_buffer(int(book[n][1]))

static func tex(n: String) -> ImageTexture:
	var w = live.get(n)
	if w != null:
		var o = (w as WeakRef).get_ref()
		if o != null: return o
	var D: Dictionary = db.who[n]
	var C: Array = db.cell[D.t]
	var w1 := int(C[0]); var h1 := int(C[1]); var cnt := int(db.anim[D.t].n) * 3; var cols := int(D.w) / w1
	var raw := _bytes(n).decompress(w1 * h1 * cnt, FileAccess.COMPRESSION_ZSTD)
	var src := Image.create_from_data(w1, h1 * cnt, false, Image.FORMAT_L8, raw)      # frame under frame
	var im := Image.create(int(D.w), int(D.h), false, Image.FORMAT_L8)
	for i in cnt: im.blit_rect(src, Rect2i(0, i * h1, w1, h1), Vector2i((i % cols) * w1, (i / cols) * h1))
	var t := ImageTexture.create_from_image(im)
	live[n] = weakref(t)
	return t

static func _ramp(c: Color, m: int) -> Array:
	var g := c.r * 0.3 + c.g * 0.59 + c.b * 0.11
	c = Color(g + (c.r - g) * 0.86, g + (c.g - g) * 0.86, g + (c.b - g) * 0.86) * 0.94
	var f: Array = RAMP.get(m, [0.30, 0.56, 0.82, 1.08, 1.34])
	var out: Array = []
	for i in 5:
		var k: float = f[i]
		var t: float = (i - 2) * 0.275 if m != 7 else 0.0       # shadows lean cold, lights lean warm
		out.append(Color(clampf(c.r * k + 0.05 * t, 0, 1), clampf(c.g * k + 0.02 * t, 0, 1), clampf(c.b * k - 0.05 * t, 0, 1)))
	return out

## A set of dyes for one person.
static func mat(n: String, zone: String, h: int, over := {}) -> ShaderMaterial:
	if sh == null: sh = load("res://shaders/cast.gdshader")
	var pal: Dictionary = db.who[n].pal
	var im := Image.create(96, 1, false, Image.FORMAT_RGBA8)
	im.set_pixel(1, 0, Color("0b090e"))
	var dy: Array = DYES.get(zone, []) if n[1] != "_" else []       # (the king's men keep their colours)
	for m in 16:
		var L: Array = pal.get(str(m), [BASIC[m]])
		if not dy.is_empty() and m >= 2 and m <= 4: L = dy[m - 2]
		var c := Color(String(over.get(m, L[posmod((h >> (m % 7)) * 31 + m * 7 + h, L.size())])))
		if L.size() > 1 and m < 5: c = c.lerp(Color(c.v, c.v, c.v), 0.12 * float((h >> 3) % 3) - 0.08) * (0.92 + 0.05 * float((h >> 5) % 4))
		var R := _ramp(c, m)
		for i in 5: im.set_pixel(2 + m * 5 + i, 0, R[i])
	for i in 5: im.set_pixel(77 + i, 0, Color(0.94, 0.92, 0.85, 0.62))
	var gl := Color(String(pal.get("15", ["ffbe46"])[0]))
	im.set_pixel(90, 0, Color("100c12")); im.set_pixel(91, 0, Color("96463f")); im.set_pixel(92, 0, Color("ebe6dc")); im.set_pixel(93, 0, gl)
	var s := ShaderMaterial.new()
	s.shader = sh
	s.set_shader_parameter("pal", ImageTexture.create_from_image(im))
	return s

## anim table of a sheet: name -> [first frame, frames, fps, loops]
static func table(n: String) -> Dictionary:
	return db.anim[db.who[n].t].a

static func frame(A: Array, tm: float) -> int:
	var i := int(tm * float(A[2]))
	return posmod(i, int(A[1])) if int(A[3]) == 1 else mini(i, int(A[1]) - 1)

static func length(A: Array) -> float:
	return float(A[1]) / float(A[2])

## Draw frame f (within its animation) with the feet at xf's origin.
static func draw(ci: CanvasItem, t: Texture2D, n: String, view: int, A: Array, f: int, xf: Transform2D, mod := Color.WHITE) -> void:
	var ty: String = db.who[n].t
	var C: Array = db.cell[ty]
	var w := int(C[0]); var hh := int(C[1])
	var i: int = view * int(db.anim[ty].n) + int(A[0]) + f
	var cols := int(db.who[n].w) / w
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect_region(t, Rect2(-int(C[2]), -int(C[3]), w, hh), Rect2((i % cols) * w, (i / cols) * hh, w, hh), mod)
	ci.draw_set_transform(Vector2.ZERO)
