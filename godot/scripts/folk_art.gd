## 8-bit villagers (tools/folk8.py): indexed sheets recoloured per person by shaders/folk.gdshader.
## Rows front/side/back x frames walk0-3, work-raise, work-strike, hurt, breath (24x32 each).

static var TEX: Dictionary = {}
static var SH: Shader = null

static func _c(c) -> Color:
	return c if c is Color else Color(String(c))

static func head_of(Pd: Dictionary) -> String:
	if Pd.get("head", "hair") == "hood": return "hood"
	if Pd.get("head", "hair") == "bald": return "bald"
	match String(Pd.get("hat", "")):
		"long": return "long"
		"bun": return "bun"
		"straw", "kasa", "fur": return "hat"
		"cap", "kerchief", "turban", "veil": return "cap"
		"": return "hair"
	return "cap"

static func hat_col(Pd: Dictionary) -> Color:
	match String(Pd.get("hat", "")):
		"straw": return Color("c8a85a")
		"kasa": return Color("a8884a")
		"fur": return Color("5a4030")
	return _c(Pd.get("hc", "6a3a2a"))

static func tex_for(Pd: Dictionary) -> Texture2D:
	var key := "%s_%s" % ["robe" if Pd.has("robe") else "tunic", head_of(Pd)]
	if not TEX.has(key):
		TEX[key] = load("res://assets/folk/%s.png" % key)
	return TEX[key]

## A material carrying this person's palette (one per villager).
static func material_for(Pd: Dictionary) -> ShaderMaterial:
	if SH == null:
		SH = load("res://shaders/folk.gdshader")
	var m := ShaderMaterial.new()
	m.shader = SH
	var skin := _c(Pd.get("skin", "d8a880"))
	var hair := _c(Pd.get("hair", "3a2418"))
	var top := _c(Pd.get("robe", Pd.get("top", "6a5a48")))
	var low := _c(Pd.get("low", "4a4048"))
	var boots := _c(Pd.get("boots", "2a1e16"))
	var hood := _c(Pd.get("hood", top.darkened(0.2)))
	var hc := hat_col(Pd)
	var p := PackedVector4Array()
	p.resize(20)
	var cols := {1: Color(0.055, 0.047, 0.063), 2: skin, 3: skin.darkened(0.25), 4: Color(0.1, 0.06, 0.07), 5: hair, 6: hair.darkened(0.3),
		7: top, 8: top.darkened(0.3), 9: low, 10: low.darkened(0.3), 11: boots,
		12: _c(Pd.get("belt", top.darkened(0.42))), 13: _c(Pd.get("apron", top)),
		14: _c(Pd.get("beard", skin.darkened(0.25))) if Pd.has("beard") else skin.darkened(0.25),
		15: hc, 16: hc.darkened(0.3), 17: hood, 18: hood.darkened(0.3)}
	for i in cols:
		var c: Color = cols[i]
		p[i] = Vector4(c.r, c.g, c.b, 1.0)
	m.set_shader_parameter("pal", p)
	return m

## Draw one frame. view 0 front, 1 side (faces right; sx = -1 mirrors), 2 back.
static func draw(ci: CanvasItem, tex: Texture2D, view: int, fi: int, xf: Transform2D, al := 1.0) -> void:
	ci.draw_set_transform_matrix(xf)
	ci.draw_texture_rect_region(tex, Rect2(-12, -30, 24, 32), Rect2(fi * 24, view * 32, 24, 32), Color(1, 1, 1, al))
	ci.draw_set_transform(Vector2.ZERO)

## The tool in the hand, drawn as chunky 2px pixel strokes (no texture -> the shader passes colours through).
static func tool(ci: CanvasItem, wp: String, view: int, work: int, xf: Transform2D) -> void:
	wp = {"cutlass": "sword", "harpoon": "spear", "staff": "staff2"}.get(wp, wp)
	if wp == "none" or view == 2:
		return
	var hand := Vector2(7, -12) if view == 1 else Vector2(9, -10)
	if work == 1 and view == 1: hand = Vector2(7, -18)
	var wood := Color("5a3e26")
	var steel := Color("9aa2aa")
	var ang := -0.35 if work != 1 else -1.2
	if work == 2: ang = 0.6
	if wp in ["sword", "dagger", "spear", "scythe"]:
		ang = 1.0 if work == 0 else (-0.6 if work == 1 else 1.9)
		if view == 0: ang = 0.45
	var d := Vector2(sin(ang), -cos(ang))
	ci.draw_set_transform_matrix(xf)
	var h := hand
	match wp:
		"club", "axe", "pick", "hammer", "hoe", "pitchfork", "broom", "staff2", "cane", "fishrod":
			var ln: float = {"club": 12.0, "axe": 14.0, "pick": 14.0, "hammer": 10.0, "hoe": 20.0, "pitchfork": 22.0, "broom": 20.0, "staff2": 24.0, "cane": 12.0, "fishrod": 26.0}[wp]
			var a: Vector2 = h + d * 4.0
			var b: Vector2 = h - d * (ln - 4.0)
			if wp == "cane": b = h + Vector2(1, 10); a = h - Vector2(0, 2)
			ci.draw_line(a.round(), b.round(), wood, 2.0)
			var tip: Vector2 = b
			match wp:
				"axe": ci.draw_rect(Rect2(tip + Vector2(0, -1), Vector2(5, 5)), steel)
				"pick": ci.draw_line(tip + Vector2(-5, 2), tip + Vector2(5, -1), steel, 2.0)
				"hammer": ci.draw_rect(Rect2(tip + Vector2(-3, -2), Vector2(6, 4)), Color("6a6e78"))
				"club": ci.draw_line(tip, tip + d * 5.0, Color("4a3020"), 4.0)
				"hoe": ci.draw_rect(Rect2(tip + Vector2(0, 0), Vector2(5, 2)), steel)
				"pitchfork":
					for k in 3: ci.draw_rect(Rect2(tip + Vector2(-3 + k * 3, -4), Vector2(1, 4)), steel)
				"broom": ci.draw_rect(Rect2(tip + Vector2(-3, -1), Vector2(6, 5)), Color("b89a5a"))
				"staff2": ci.draw_rect(Rect2(tip + Vector2(-2, -3), Vector2(4, 4)), Color("8ad0ff"))
				"fishrod": ci.draw_line(tip, tip + Vector2(4, 10), Color(0.8, 0.8, 0.8, 0.5), 1.0)
		"sword", "dagger", "spear", "scythe":
			var ln2: float = {"sword": 14.0, "dagger": 7.0, "spear": 26.0, "scythe": 22.0}[wp]
			# weapons are held up, blade high
			var grip: Vector2 = h - d * 3.0
			if wp in ["spear", "scythe"]:
				ci.draw_line(grip.round(), (h + d * ln2).round(), wood, 2.0)
				var tp: Vector2 = h + d * ln2
				if wp == "spear": ci.draw_line(tp, tp + d * 5.0, steel, 2.0)
				else: ci.draw_line(tp, tp + Vector2(-8, 3), steel, 2.0)
			else:
				ci.draw_rect(Rect2(h + Vector2(-2, -1), Vector2(5, 2)), Color("6a5030"))
				ci.draw_line(h.round(), (h + d * ln2).round(), Color("c8d0d8"), 2.0)
		"lantern":
			ci.draw_rect(Rect2(h + Vector2(-2, 1), Vector2(5, 6)), Color("2a2018")); ci.draw_rect(Rect2(h + Vector2(-1, 2), Vector2(3, 4)), Color("ffc860"))
		"bucket":
			ci.draw_rect(Rect2(h + Vector2(-3, 1), Vector2(6, 6)), Color("6a5a48")); ci.draw_rect(Rect2(h + Vector2(-3, 1), Vector2(6, 1)), Color("4a8aa8"))
		"basket":
			ci.draw_rect(Rect2(h + Vector2(-4, 0), Vector2(8, 5)), Color("a8804a")); ci.draw_rect(Rect2(h + Vector2(-3, -1), Vector2(6, 1)), Color("c83a2a"))
		"book":
			ci.draw_rect(Rect2(h + Vector2(-2, -2), Vector2(5, 6)), Color("6a2a2a"))
		"mug":
			ci.draw_rect(Rect2(h + Vector2(-2, -2), Vector2(4, 4)), Color("8a6a40"))
		"flowers":
			ci.draw_rect(Rect2(h + Vector2(-1, -5), Vector2(1, 5)), Color("3a6a2a")); ci.draw_rect(Rect2(h + Vector2(-2, -7), Vector2(3, 2)), Color("d84a6a"))
	ci.draw_set_transform(Vector2.ZERO)
