extends CanvasLayer
## KAEL'S PACK: arms, rings, provisions, ores, keepsakes and tips, laid out as in the user's own painting (tools/pack_art.py)
## in full resolution over the paused world. Kael stands in the middle and holds what he fights with.
## W/A/S/D or mouse, Q/E tabs, Enter or click to use, R quick slot, I or Esc to close.
const Arms = preload("res://scripts/arms.gd")
const D := "res://assets/pack/"
const BITS := preload("res://scripts/pack_db.gd").BITS
const K := 1920.0 / 1668.0                       # one pixel of the painting on this screen
const OY := 9.6
const CREAM := Color("ecd9b4")
const GOLD := Color("e6bd7a")
const DIM := Color("9a8a74")
const TABS := [["Weapons", "weapon", "i_weapon"], ["Rings", "ring", "i_ring"], ["Items", "item", "i_item"], ["Materials", "mat", "i_mat"], ["Key Items", "key", "i_key"], ["Tips", "tips", ""]]
const COLS := 4
const ROWS := 5
const BARS := [["Speed", Color("82b8cc")], ["Reach", Color("5a9ad0")], ["Poise", Color("a4acd8")], ["Crit", Color("a070c4")]]
const WORN := {"eq_hood": ["Ranger's Hood", "Hood", "Nobody in the kingdom can say what the man beneath it looks like. Kael prefers it so."], "eq_mail": ["Wolfsfur Mantle", "Mantle", "The pelt of the first wolf he killed, over the coat his father was buried without."],
	"eq_glove": ["Rider's Gauntlets", "Gloves", "Hardened leather, brass at the knuckle. The grip never slips, even when it is wet."], "eq_boot": ["Border Boots", "Boots", "They have walked from Ölland to the edge of the chart. They will walk back, too."],
	"eq_shield": ["Lion of Ölland", "Shield", "Hold [K] or the right button to guard. Raise it at the last moment and the blow is turned aside."], "eq_lamp": ["Kael's Lantern", "Lantern", "Your father's lantern. It lights itself at dusk and in the deep places."]}

var owner_: Control
var main: Node
var tab := 0
var sel := 0
var top := 0                                     # first row shown
var t := 0.0
var fade := 0.0
var msg := ""
var msg_t := 0.0
var ring_slot := 0
var sc := 1.0
var org := Vector2.ZERO
var ptr := Vector2(-999, -999)
var over := ""                                   # a worn thing under the pointer
var touch := false
var drag_y := -1.0
var drag_n := 0
var closing := false
var bg: Node2D
var pix: Node2D
var fr: Node2D
var f_reg: FontFile
var f_bold: FontFile
var tx := {}
var hidden: Array = []
var glow: GradientTexture2D
var btn: Array = []
var swap_t := 9.0                                # since the weapon in his hand changed
var list: Array = []

# ------------------------------------------------------------------ coming and going
func open(m: Node) -> void:
	main = m
	layer = 130
	add_to_group("own_touch")
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	main.hud.process_mode = Node.PROCESS_MODE_DISABLED
	for n in main.find_children("*", "CanvasLayer", true, false) + [main]:
		if n.visible: n.visible = false; hidden.append(n)
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(1920, 1080)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	touch = TouchUI.active or DisplayServer.is_touchscreen_available()
	f_reg = load("res://assets/fonts/libre-baskerville-latin-400-normal.woff"); f_bold = load("res://assets/fonts/libre-baskerville-latin-700-normal.woff")
	for f in [f_reg, f_bold]: f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	tx["plate"] = load(D + "plate.webp"); tx["held"] = load("res://assets/arms/held.png")
	var bits: Texture2D = load(D + "bits.png")
	for n in BITS:
		var a := AtlasTexture.new(); a.atlas = bits; a.region = Rect2(BITS[n][0], BITS[n][1], BITS[n][2], BITS[n][3]); tx[n] = a
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
	glow = GradientTexture2D.new(); glow.gradient = g; glow.fill = GradientTexture2D.FILL_RADIAL; glow.fill_from = Vector2(0.5, 0.5); glow.fill_to = Vector2(1.0, 0.5); glow.width = 128; glow.height = 128
	bg = Node2D.new(); pix = Node2D.new(); fr = Node2D.new()
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; fr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; pix.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n in [bg, pix, fr]: add_child(n)
	bg.draw.connect(_draw_bg); pix.draw.connect(_draw_pix); fr.draw.connect(_draw_fr)
	list = entries()
	sel = maxi(0, list.find(Game.weapon))
	_scroll()

func close() -> void:
	if closing: return
	closing = true
	Sfx.play("ui")
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_size = Vector2i(480, 270)
	for n in hidden: if is_instance_valid(n): n.visible = true
	visible = false
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	main.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	owner_.gone()
	queue_free()

# ------------------------------------------------------------------ what is in it
func cat() -> String: return TABS[tab][1]

func entries() -> Array:
	var out: Array = []
	match cat():
		"weapon":
			# what he owns, the rarest last; then the shapes of what he has yet to win
			for r in 4: for w in Game.WORDER: if w in Game.weapons and int(Game.WEAPONS[w].rar) == r: out.append(w)
			for r in 4: for w in Game.WORDER: if not w in Game.weapons and int(Game.WEAPONS[w].rar) == r: out.append(w)
			return out
		"tips":
			for k in Game.hints: if Game.hints[k] is Array: out.append(k)
			return out
		"key": out.append("estus")
	for id in Game.ITEMS: if Game.ITEMS[id].cat == cat() and Game.count(id) > 0: out.append(id)
	return out

func locked(id: String) -> bool: return Game.WEAPONS.has(id) and not id in Game.weapons

func rar(id: String) -> int:
	if Game.WEAPONS.has(id): return int(Game.WEAPONS[id].rar)
	return 2 if id == "estus" else int(Game.ITEMS[id].rar)

func amount(id: String) -> int: return Game.potions if id == "estus" else Game.count(id)

func say(s: String) -> void: msg = s; msg_t = 2.2

func use(id: String) -> void:
	if locked(id):
		Sfx.play("deny"); say(Arms.source(Game.WEAPONS[id])); return
	match cat():
		"weapon":
			if Game.weapon != id:
				Game.weapon = id; swap_t = 0.0; Sfx.play("equip"); say(Game.WEAPONS[id].name + " in hand")
		"ring":
			if id in Game.rings:
				Game.rings[Game.rings.find(id)] = ""; say("Removed " + Game.ITEMS[id].name)
			else:
				var s := Game.rings.find("")
				if s < 0: s = ring_slot; ring_slot = 1 - ring_slot
				Game.rings[s] = id; say(Game.ITEMS[id].name + " worn")
			Sfx.play("equip"); _rings()
		"item":
			var r := Game.use_item(id)
			if r == "ok": Sfx.play("potion" if Game.ITEMS[id].use == "heal" else "kindle"); say("Used " + Game.ITEMS[id].name)
			elif r != "": Sfx.play("deny"); say(r)
			list = entries(); sel = clampi(sel, 0, maxi(0, list.size() - 1))
		_: Sfx.play("deny", -8.0)

func _rings() -> void:
	var k := Game.hp / Game.mhp
	Game.recalc(); Game.hp = Game.mhp * k

func quick(id: String) -> void:
	if cat() != "item": return
	Game.quick = id; Sfx.play("lock"); say(Game.ITEMS[id].name + " set to the quick slot")

func turn(i: int) -> void:
	tab = posmod(i, TABS.size()); sel = 0; top = 0; list = entries()
	if cat() == "weapon": sel = maxi(0, list.find(Game.weapon)); _scroll()
	Sfx.play("ui")

func _scroll() -> void:
	if cat() == "tips": top = clampi(top, maxi(0, sel - 12), sel); return
	var r := sel / COLS
	top = clampi(top, maxi(0, r - ROWS + 1), r)

func rows() -> int: return (list.size() + COLS - 1) / COLS

# ------------------------------------------------------------------ hands
func _process(dt: float) -> void:
	if closing: return
	t += dt; swap_t += dt; fade = minf(1.0, fade + dt * 5.0); msg_t = maxf(0.0, msg_t - dt)
	var vs := get_viewport().get_visible_rect().size
	sc = minf(vs.x / 1920.0, vs.y / 1080.0); org = ((vs - Vector2(1920, 1080) * sc) / 2.0).round()
	for n in [bg, pix, fr]: n.position = org; n.scale = Vector2(sc, sc); n.modulate.a = fade; n.queue_redraw()
	_buttons()

func _buttons() -> void:
	btn = [[R(734, 886, 190, 32), "close", "Close", true]]
	if list.is_empty() or cat() == "tips" or over != "": return
	var id: String = list[sel]
	var b := func(x: float, w: float, a: String, s: String, on := true) -> void: btn.append([R(x, 684, w, 44), a, s, on])
	match cat():
		"weapon": if not locked(id): b.call(1214, 368, "use", "In hand" if id == Game.weapon else "Equip", id != Game.weapon)
		"ring": b.call(1214, 368, "use", "Take off" if id in Game.rings else "Wear")
		"item": b.call(1214, 178, "use", "Use"); b.call(1404, 178, "quick", "Quick slot" if Game.quick != id else "Quick  [R]", Game.quick != id)

func _input(e: InputEvent) -> void:
	if closing: return
	get_viewport().set_input_as_handled()
	if fade < 0.4: return
	if e is InputEventScreenTouch and TouchUI.me.on_x(e.position):
		if e.pressed: close()
		return
	if e is InputEventScreenTouch:
		touch = true; ptr = (e.position - org) / sc
		if e.pressed: drag_y = ptr.y; drag_n = 0
		else:
			if drag_n == 0: _tap(true)
			drag_y = -1.0
	elif e is InputEventScreenDrag:
		ptr = (e.position - org) / sc
		if drag_y >= 0.0 and absf(ptr.y - drag_y) > 100.0 and cat() != "tips":
			top = clampi(top - int(signf(ptr.y - drag_y)), 0, maxi(0, rows() - ROWS)); drag_y = ptr.y; drag_n += 1
	elif e is InputEventMouse:
		if DisplayServer.is_touchscreen_available() and e.device == InputEvent.DEVICE_ID_EMULATION: return
		ptr = (e.position - org) / sc
		if e is InputEventMouseMotion:
			var i := _at(ptr)
			if i >= 0 and i != sel: sel = i; Sfx.play("ui", -10.0)
			over = _worn_at(ptr)
		elif e is InputEventMouseButton and e.pressed:
			match e.button_index:
				MOUSE_BUTTON_LEFT: _tap(false)
				MOUSE_BUTTON_RIGHT: if _at(ptr) >= 0: quick(list[sel])
				MOUSE_BUTTON_WHEEL_DOWN: top = mini(top + 1, maxi(0, (rows() - ROWS) if cat() != "tips" else list.size() - 13))
				MOUSE_BUTTON_WHEEL_UP: top = maxi(0, top - 1)
	elif e is InputEventKey and e.pressed: _key(e.physical_keycode, e.echo)

func _unhandled_input(_e: InputEvent) -> void: get_viewport().set_input_as_handled()

func _tap(finger: bool) -> void:
	for b in btn:
		if (b[0].grow(16) if finger else b[0]).has_point(ptr):
			if not b[3]: Sfx.play("deny", -8.0); return
			match b[1]:
				"close": close()
				"use": use(list[sel])
				"quick": quick(list[sel])
			return
	for i in TABS.size(): if _tab_r(i).has_point(ptr): turn(i); return
	if R(36, 104, 66, 62).has_point(ptr): turn(tab - 1); return
	if R(1570, 104, 66, 62).has_point(ptr): turn(tab + 1); return
	var i := _at(ptr)
	if i >= 0:
		var same := i == sel
		sel = i; over = ""
		if cat() == "tips": Sfx.play("ui"); return
		if not finger or same: use(list[sel])
		else: Sfx.play("ui")
		return
	over = _worn_at(ptr)
	match over:
		"weapon": if cat() != "weapon": turn(0)
		"quick": if cat() != "item": turn(2)
		"ring0", "ring1":
			var n := int(over.right(1))
			if Game.rings[n] != "": say("Removed " + Game.ITEMS[Game.rings[n]].name); Game.rings[n] = ""; Sfx.play("equip"); _rings()
			elif cat() != "ring": turn(1)

func _key(k: int, echo: bool) -> void:
	var n := list.size()
	var st := 1 if cat() == "tips" else COLS
	over = ""
	match k:
		KEY_ESCAPE, KEY_I, KEY_TAB: if not echo: close()
		KEY_Q: if not echo: turn(tab - 1)
		KEY_E: if not echo: turn(tab + 1)
		KEY_A, KEY_LEFT: if n: sel = posmod(sel - 1, n); _scroll(); Sfx.play("ui")
		KEY_D, KEY_RIGHT: if n: sel = posmod(sel + 1, n); _scroll(); Sfx.play("ui")
		KEY_W, KEY_UP: if sel - st >= 0: sel -= st; _scroll(); Sfx.play("ui")
		KEY_S, KEY_DOWN: if sel + st < n: sel += st; _scroll(); Sfx.play("ui")
		KEY_ENTER, KEY_SPACE, KEY_KP_ENTER: if n and not echo: use(list[sel])
		KEY_R: if n and not echo: quick(list[sel])

# ------------------------------------------------------------------ where things lie (in pixels of the painting)
func R(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x * K, (y + OY) * K, w * K, h * K)
func P(x: float, y: float) -> Vector2: return Vector2(x * K, (y + OY) * K)
func _tab_r(i: int) -> Rect2: return R(112 + i * 242.0, 99, 232, 72)
func _cell_r(i: int) -> Rect2: return R(66 + (i % COLS) * 101.4, 262 + (i / COLS - top) * 102.6, 95, 95)
func _tip_r(i: int) -> Rect2: return R(66, 262 + (i - top) * 39.0, 400, 36)

func _at(p: Vector2) -> int:
	for i in list.size():
		var r := i - top if cat() == "tips" else i / COLS - top
		if r < 0 or r >= (13 if cat() == "tips" else ROWS): continue
		if (_tip_r(i) if cat() == "tips" else _cell_r(i)).has_point(p): return i
	return -1

const LEFT := ["eq_hood", "eq_mail", "eq_glove", "eq_boot", "quick"]
const RIGHT := ["weapon", "eq_shield", "ring0", "ring1", "eq_lamp"]
func _worn_r(side: int, i: int) -> Rect2: return R(556 if side == 0 else 1020, 257 + i * 94.0, 88, 88)
func _worn_at(p: Vector2) -> String:
	for i in 5:
		if _worn_r(0, i).has_point(p): return LEFT[i]
		if _worn_r(1, i).has_point(p): return RIGHT[i]
	return ""

# ------------------------------------------------------------------ pens
func _txt(s: String, x: float, y: float, sz: float, c: Color, al := 0, f: Font = null, w := 0.0) -> float:
	## al 0 left, 1 centred, 2 right; w > 0: shrink to fit
	if f == null: f = f_reg
	var z := int(round(sz * K))
	var l := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	while w > 0.0 and l > w * K and z > 10:
		z -= 1; l = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x
	var p := P(x, y) - Vector2(l * [0.0, 0.5, 1.0][al], 0)
	fr.draw_string(f, (p + Vector2(0, 2)).round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(0, 0, 0, 0.85 * c.a))
	fr.draw_string(f, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
	return l / K

func _para(s: String, x: float, y: float, w: float, sz: float, lead: float, c: Color) -> float:
	var z := int(round(sz * K)); var line := ""
	for word in s.split(" "):
		var q := word if line == "" else line + " " + word
		if f_reg.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > w * K and line != "":
			_txt(line, x, y, sz, c); y += lead; line = word
		else: line = q
	if line != "": _txt(line, x, y, sz, c); y += lead
	return y

func _cap(tn: String, r: Rect2, cl: int, cr: int, m0: int, m1: int, mod := Color.WHITE) -> void:
	## a frame of any width out of one painted frame: both ends as they are, a plain strip stretched between
	var x: Texture2D = tx[tn]; var h := float(x.get_height()); var k := r.size.y / h
	bg.draw_texture_rect_region(x, Rect2(r.position, Vector2(cl * k, r.size.y)), Rect2(0, 0, cl, h), mod)
	bg.draw_texture_rect_region(x, Rect2(r.position + Vector2(cl * k, 0), Vector2(r.size.x - (cl + cr) * k, r.size.y)), Rect2(m0, 0, m1 - m0, h), mod)
	bg.draw_texture_rect_region(x, Rect2(r.end - Vector2(cr * k, r.size.y), Vector2(cr * k, r.size.y)), Rect2(x.get_width() - cr, 0, cr, h), mod)

func _halo(x: float, y: float, r: float, c: Color) -> void:
	bg.draw_texture_rect(glow, Rect2(P(x, y) - Vector2(r, r) * K, Vector2(r, r) * 2.0 * K), false, c)

# ------------------------------------------------------------------ the painting
func _draw_bg() -> void:
	bg.draw_rect(Rect2(-3000, -3000, 9000, 9000), Color("0b090b"))
	bg.draw_texture_rect(tx.plate, R(0, 0, 1668, 919), false)
	# candles breathe
	for q in [[15, 742, 90, 0.0], [60, 778, 80, 1.7], [1612, 795, 80, 3.1], [1643, 752, 90, 4.4]]:
		var f := 0.13 + 0.035 * sin(t * 7.3 + q[3]) + 0.025 * sin(t * 13.7 + q[3] * 2.0)
		_halo(q[0], q[1], q[2], Color(1.0, 0.6, 0.22, f)); _halo(q[0], q[1], q[2] * 0.35, Color(1.0, 0.8, 0.45, f * 1.3))
	# tabs
	bg.draw_texture_rect(tx.arr_l, R(40, 110, 58, 50), false); bg.draw_texture_rect(tx.arr_r, R(1574, 110, 56, 50), false)
	for i in TABS.size():
		var r := _tab_r(i); var on := i == tab
		if on: _cap("tab_on", r.grow_individual(8, 8, 8, 8), 34, 34, 34, 38)
		else: _cap("tab_off", r.grow_individual(4, 4, 4, 4), 40, 40, 42, 52, Color.WHITE if not r.has_point(ptr) else Color(1.5, 1.4, 1.25))
	# the grid
	if cat() != "tips":
		for i in COLS * ROWS:
			var j := i + top * COLS; var r := _cell_r(j)
			if j == sel and j < list.size(): bg.draw_texture_rect(tx.slot_on, r.grow(8), false, Color(1, 1, 1, 0.88 + 0.12 * sin(t * 5.0)))
			else: bg.draw_texture_rect(tx.slot, r.grow(2), false)
			if j < list.size() and not locked(list[j]) and rar(list[j]) > 0:
				var c: Color = Game.RAR_COL[rar(list[j])]
				bg.draw_texture_rect(glow, r.grow(-6), false, Color(c.r, c.g, c.b, 0.15))
	else:
		for i in range(top, mini(list.size(), top + 13)):
			if i == sel: bg.draw_rect(_tip_r(i), Color(0.55, 0.32, 0.12, 0.35)); bg.draw_rect(Rect2(_tip_r(i).position, Vector2(4, _tip_r(i).size.y)), GOLD)
	# what he wears
	for s in 2:
		for i in 5:
			var n: String = (LEFT if s == 0 else RIGHT)[i]; var r := _worn_r(s, i); var on: bool = over == n
			var full: bool = tx.has(n)
			bg.draw_texture_rect(tx[n] if full else (tx.eq_on if n == "weapon" else tx.eq), r.grow(2), false, Color(1.3, 1.22, 1.1) if on else Color.WHITE)
	if swap_t < 0.6: _halo(915, 530, 190, Color(1.0, 0.72, 0.35, 0.35 * (1.0 - swap_t / 0.6)))
	if cat() != "tips" and not list.is_empty() or over != "": bg.draw_texture_rect(tx.frame, R(1204, 255, 124, 125), false)
	bg.draw_texture_rect(tx.div, R(1204, 390, 386, 30), false)

# ------------------------------------------------------------------ the things themselves, hard-edged
func _held() -> void:
	var id := Game.weapon
	var hi: int = Arms.idx[id]
	var o: Vector2 = {"spear": Vector2(35, 95), "bow": Vector2(46, 45)}.get(Game.wk(), Vector2(34, 34))
	var at := P(892, 482)
	if id == "crossbow": o = Vector2(45, 34)
	elif Game.wk() == "spear": at = P(906, 482)
	var k := 2.5 * K
	var drop := 14.0 * pow(1.0 - minf(1.0, swap_t / 0.22), 2.0)
	pix.draw_texture_rect_region(tx.held, Rect2((at - o * k - Vector2(0, drop)).round(), Vector2(120, 200) * k), Rect2((hi % 12) * 120, (hi / 12) * 200, 120, 200), Color(0.93, 0.9, 0.88, minf(1.0, swap_t / 0.15)))

func _draw_pix() -> void:
	_held()
	if cat() != "tips":
		for i in COLS * ROWS:
			var j := i + top * COLS
			if j >= list.size(): break
			var id: String = list[j]; var r := _cell_r(j)
			var c := r.get_center().round()
			Arms.icon(pix, id, c, 2.0, Color(0.2, 0.17, 0.18, 1.0) if locked(id) else Color(0.95, 0.93, 0.9))
	Arms.icon(pix, Game.weapon, _worn_r(1, 0).get_center().round(), 1.75, Color(0.95, 0.93, 0.9))
	for i in 2: if Game.rings[i] != "": Arms.icon(pix, Game.rings[i], _worn_r(1, 2 + i).get_center().round(), 1.5)
	if Game.count(Game.quick) > 0: Arms.icon(pix, Game.quick, _worn_r(0, 4).get_center().round(), 1.5)
	var d := _shown()
	if d.id != "" and not tx.has(d.id): Arms.icon(pix, d.id, P(1266, 317).round(), 2.4, Color(0.2, 0.17, 0.18) if locked(d.id) else Color.WHITE)
	Arms.icon(pix, "estus", P(1212, 851).round(), 1.0)

## What the right page speaks of: the thing worn under the pointer, or the one chosen in the pack.
func _shown() -> Dictionary:
	if over != "":
		match over:
			"weapon": return _about(Game.weapon)
			"quick": return _about(Game.quick) if Game.count(Game.quick) > 0 else {"id": "", "name": "Quick Slot", "kind": "Empty", "rar": 0, "desc": "Choose a provision and press [R]: it will always be within reach."}
			"ring0", "ring1":
				var q: String = Game.rings[int(over.right(1))]
				return _about(q) if q != "" else {"id": "", "name": "Ring Finger", "kind": "Empty", "rar": 0, "desc": "Two rings may be worn at once. Lords and deep places keep them."}
		return {"id": over, "name": WORN[over][0], "kind": WORN[over][1], "rar": 1, "desc": WORN[over][2]}
	if cat() == "tips" or list.is_empty(): return {"id": "", "name": "", "kind": "", "rar": 0, "desc": ""}
	return _about(list[sel])

func _about(id: String) -> Dictionary:
	if Game.WEAPONS.has(id):
		var w: Dictionary = Game.WEAPONS[id]; var n := int(Game.wlv.get(id, 0))
		return {"id": id, "name": w.name + (" +%d" % n if n > 0 else ""), "kind": Arms.KIND_N[w.kind], "rar": int(w.rar), "desc": w.desc if not locked(id) else Arms.source(w), "el": w.get("el", "")}
	if id == "estus": return {"id": id, "name": "Estus Flask", "kind": "Key item", "rar": 2, "desc": "Refills at every bonfire. Drink with [Q] to restore %d HP. Shards found in the world add to it." % int(Game.estus_heal())}
	var it: Dictionary = Game.ITEMS[id]
	return {"id": id, "name": it.name, "kind": {"item": "Provision", "mat": "Material", "ring": "Ring", "key": "Key item"}[it.cat], "rar": int(it.rar), "desc": it.desc + ("  %d of 14 pages found." % Game.pages.size() if id == "journal" else "")}

# ------------------------------------------------------------------ words
func _attack(id: String) -> float:
	return 15.0 * Game.dmg_mult() / (1.0 + 0.1 * Game.wl()) * float(Game.WEAPONS[id].dmg) * (1.0 + 0.1 * int(Game.wlv.get(id, 0)))

func _draw_fr() -> void:
	_txt("Kael", 829, 231, 29, CREAM, 1)
	_txt(_num(Game.gold), 1606, 47, 28, CREAM, 2, null, 96)
	for i in TABS.size():
		var on := i == tab; var c := CREAM if on else Color("cbb48e"); var x := 112 + i * 242.0
		if TABS[i][2] != "":
			var im: Texture2D = tx[TABS[i][2]]; var s := im.get_size() * 0.84
			fr.draw_texture_rect(im, R(x + 25, 135 - s.y / 2.0, s.x, s.y), false)
			_txt(TABS[i][0], x + 78, 145, 25, c, 0, null, 138)
		else: _txt(TABS[i][0], x + 116, 145, 25, c, 1)
	if cat() == "tips": _tips()
	else: _grid()
	var S := _shown()
	if S.id != "" and tx.has(S.id): fr.draw_texture_rect(tx[S.id], R(1210, 261, 112, 113), false)
	if S.name != "": _page(S)
	for i in range(0, btn.size()):
		var b: Array = btn[i]; var hot: bool = b[0].has_point(ptr) and b[3]
		fr.draw_rect(b[0], Color(0.30, 0.17, 0.07, 0.75) if hot else Color(0.13, 0.08, 0.05, 0.75))
		fr.draw_rect(b[0], Color("d8a45c") if hot else (Color("8a6238") if b[3] else Color("4a3a2c")), false, 2.0)
		_txt(b[2], b[0].get_center().x / K, b[0].get_center().y / K - OY + (8 if i else 6), 21 if i else 16, CREAM if b[3] else DIM, 1)
	# foot
	var st := [["s_hp", "HP", "%d / %d" % [int(Game.hp), int(Game.mhp)]], ["s_st", "Stamina", str(int(Game.mst))], ["s_at", "Attack", str(int(_attack(Game.weapon)))],
		["s_df", "Defense", "%d%%" % int(round((1.0 - Game.def_mult()) * 100.0))], ["", "Estus", "%d / %d" % [Game.potions, Game.estus_max]]]
	for i in 5:
		var x: float = [208, 474, 716, 944, 1190][i]
		if st[i][0] != "": fr.draw_texture_rect(tx[st[i][0]], R(x, 851 - tx[st[i][0]].get_height() / 2.0, tx[st[i][0]].get_width(), tx[st[i][0]].get_height()), false)
		var l := _txt(st[i][1], x + 46, 860, 23, Color("cfae84"))
		_txt(st[i][2], x + 46 + l + 22, 860, 23, CREAM)
	if not touch:
		_txt("W A S D  choose    ·    Q / E  tabs", 716, 909, 14.5, DIM, 2); _txt("Enter  use    ·    R  quick slot    ·    I  close", 942, 909, 14.5, DIM)
	if msg_t > 0.0:
		var a := minf(1.0, msg_t * 2.5); var l := f_reg.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * K)).x / K
		var r := R(829 - l / 2.0 - 24, 756, l + 48, 42)
		fr.draw_rect(r, Color(0.06, 0.04, 0.03, 0.94 * a)); fr.draw_rect(r, Color(0.78, 0.56, 0.3, a), false, 2.0)
		_txt(msg, 829, 784, 22, Color(CREAM.r, CREAM.g, CREAM.b, a), 1)

func _num(n: int) -> String:
	var s := str(n); var o := ""
	for i in s.length(): o += (" " if i > 0 and (s.length() - i) % 3 == 0 else "") + s[i]
	return o

func _grid() -> void:
	for i in COLS * ROWS:
		var j := i + top * COLS
		if j >= list.size(): break
		var id: String = list[j]; var x := 66 + (i % COLS) * 101.4; var y := 262 + (i / COLS) * 102.6
		if locked(id): _txt("?", x + 47, y + 60, 32, Color("5c4c3e"), 1, f_bold); continue
		var n := amount(id) if not Game.WEAPONS.has(id) else 0
		if n > 1 or id == "estus": _txt(str(n), x + 88, y + 88, 20, CREAM, 2, f_bold)
		if id == Game.weapon or id in Game.rings:
			fr.draw_circle(P(x + 13, y + 13), 7 * K, Color("d8622a")); _txt("E", x + 13, y + 18, 13, Color.WHITE, 1, f_bold)
		elif id == Game.quick: _txt("R", x + 13, y + 20, 15, GOLD, 1, f_bold)
		if int(Game.wlv.get(id, 0)) > 0: _txt("+%d" % Game.wlv[id], x + 88, y + 88, 17, GOLD, 2, f_bold)
	if list.is_empty(): _txt("Nothing here yet.", 266, 520, 24, DIM, 1)
	if rows() > ROWS:
		var h := 508.0; var k := float(ROWS) / rows()
		fr.draw_rect(R(471, 262, 3, h), Color(0.3, 0.2, 0.12, 0.6)); fr.draw_rect(R(470, 262 + h * float(top) / rows(), 5, h * k), Color("b8864a"))
	if cat() == "weapon": _txt("%d / %d" % [Game.weapons.size(), Game.WORDER.size()], 266, 250, 15, DIM, 1)

func _page(S: Dictionary) -> void:
	var rc: Color = Game.RAR_COL[S.rar]; var lk: bool = locked(S.id)
	_txt(S.name, 1350, 290, 29, Color("f0d8a8") if S.rar == 0 else rc.lerp(CREAM, 0.35), 0, null, 246)
	_txt(S.kind, 1350, 326, 22, Color("b09a7e")); _txt(Game.RAR_NAME[S.rar] if not lk else "Not yet yours", 1350, 356, 20, rc if not lk else Color("a86a4a"))
	var y := _para(S.desc, 1214, 446, 372, 20, 28, Color("d8c6a4"))
	if not Game.WEAPONS.has(S.id): return
	if S.get("el", "") != "": _txt(Arms.EL_N[S.el], 1214, y + 2, 19, Arms.EL_C[S.el].lerp(CREAM, 0.25)); y += 30
	var W: Dictionary = Game.WEAPONS[S.id]; var C: Dictionary = Game.W()
	var y0 := maxf(y + 10, 532.0) - (12 if y > 532 else 0)
	var pit := minf(33.0, (661.0 - y0) / 4.0)
	var at := _attack(S.id); var ca := _attack(Game.weapon); var full := 15.0 * Game.dmg_mult() * 2.3
	_bar(y0, "Attack", at / full, ca / full, Color("e8b468"), str(int(at)), int(at) - int(ca) if S.id != Game.weapon else 0)
	var v := func(w: Dictionary) -> Array: return [0.52 / float(w.spd) , float(w.reach) / 1.7, float(w.poise) / 3.0, float(w.crit) / 0.36]
	var a: Array = v.call(W); var b: Array = v.call(C)
	for i in 4: _bar(y0 + (i + 1) * pit, BARS[i][0], a[i], b[i], BARS[i][1], "", 0)

func _bar(y: float, lab: String, v: float, cur: float, c: Color, num: String, d: int) -> void:
	_txt(lab, 1214, y + 7, 21, Color("cfae84"))
	if num != "": _txt(num, 1396, y + 7, 21, CREAM, 2)
	fr.draw_rect(R(1416, y - 8, 162, 15), Color("251d1f")); v = clampf(v, 0.02, 1.0)
	fr.draw_rect(R(1416, y - 8, 162 * v, 15), c); fr.draw_rect(R(1416, y - 8, 162 * v, 4), c.lightened(0.25)); fr.draw_rect(R(1416, y + 4, 162 * v, 3), c.darkened(0.25))
	if absf(cur - v) > 0.015: fr.draw_rect(R(1416 + 162 * clampf(cur, 0, 1) - 1, y - 11, 2.4, 21), Color(1, 0.95, 0.85, 0.75))
	if d != 0: _txt(("+%d" if d > 0 else "%d") % d, 1310, y + 7, 18, Color("8ad07a") if d > 0 else Color("e07060"))

func _tips() -> void:
	if list.is_empty(): _txt("No tips yet.", 266, 520, 24, DIM, 1); return
	for i in range(top, mini(list.size(), top + 13)): _txt(String(Game.hints[list[i]][0]).capitalize(), 82, 262 + (i - top) * 39.0 + 25, 20, CREAM if i == sel else Color("b09a7e"), 0, null, 372)
	var h: Array = Game.hints[list[sel]]
	_txt(String(h[0]).capitalize(), 1397, 330, 28, Color("f0d8a8"), 1, null, 372)
	_para(String(h[1]), 1214, 456, 372, 20, 30, Color("d8c6a4"))
