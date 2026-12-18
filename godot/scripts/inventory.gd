extends Control
## AAA-style inventory: tabbed item grid, paper-doll with equipment slots, live stats, and a detail
## pane with comparisons. Keyboard (W/A/S/D, Q/E tabs, Enter/Space use, I/Esc close) and mouse.

const TABS := ["WEAPONS", "RINGS", "ITEMS", "MATERIALS", "KEY ITEMS", "TIPS"]
const TAB_CAT := ["weapon", "ring", "item", "mat", "key", "tips"]
const COLS := 6
const ROWS := 5
const SLOT := 26.0
const GX := 160.0
const GY := 52.0
var tab := 0
var sel := 0
var t := 0.0
var open_t := 0.0
var ring_slot := 0           # which ring slot the next equip goes to
var msg := ""
var msg_t := 0.0
var mouse_cell := -1

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func open() -> void:
	visible = true
	open_t = 0.0
	sel = 0
	Sfx.play("ui")

var closed_f := -10
func close() -> void:
	visible = false
	closed_f = Engine.get_process_frames()
	Sfx.play("ui")

func entries() -> Array:
	var out: Array = []
	var cat: String = TAB_CAT[tab]
	if cat == "weapon":
		for w in Game.WORDER:
			if w in Game.weapons:
				out.append(w)
		return out
	if cat == "tips":
		for k in Game.hints:
			if Game.hints[k] is Array:
				out.append(k)
		return out
	if cat == "key":
		out.append("estus")
	for id in Game.ITEMS:
		if Game.ITEMS[id].cat == cat and Game.count(id) > 0:
			out.append(id)
	return out

func _say(s: String) -> void:
	msg = s
	msg_t = 2.0

func _activate(id: String) -> void:
	var cat: String = TAB_CAT[tab]
	if cat == "tips":
		return
	match cat:
		"weapon":
			if Game.weapon != id:
				Game.weapon = id
				Sfx.play("equip")
				_say(Game.WEAPONS[id].name + " equipped")
		"ring":
			if id in Game.rings:
				Game.rings[Game.rings.find(id)] = ""
				_say("Removed " + Game.ITEMS[id].name)
			else:
				var slot := Game.rings.find("")
				if slot < 0:
					slot = ring_slot
					ring_slot = 1 - ring_slot
				Game.rings[slot] = id
				_say(Game.ITEMS[id].name + " worn")
			Sfx.play("equip")
			var hp_k := Game.hp / Game.mhp
			Game.recalc()
			Game.hp = Game.mhp * hp_k
		"item":
			var r := Game.use_item(id)
			if r == "ok":
				Sfx.play("potion" if Game.ITEMS[id].use == "heal" else "kindle")
				_say("Used " + Game.ITEMS[id].name)
			elif r != "":
				Sfx.play("deny")
				_say(r)
		_:
			Sfx.play("deny")

func _set_quick(id: String) -> void:
	if TAB_CAT[tab] == "tips":
		return
	if TAB_CAT[tab] == "item":
		Game.quick = id
		Sfx.play("lock")
		_say(Game.ITEMS[id].name + " set to quick slot [R]")

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var p: Vector2 = get_global_mouse_position()
		mouse_cell = _cell_at(p) if TAB_CAT[tab] != "tips" else _tip_at(p)
		if mouse_cell >= 0 and mouse_cell < entries().size() and mouse_cell != sel and e is InputEventMouseMotion:
			sel = mouse_cell
		if e is InputEventMouseButton and e.pressed:
			for i in TABS.size():
				if _tab_rect(i).has_point(p):
					_switch(i)
					get_viewport().set_input_as_handled()
					return
			if mouse_cell >= 0 and mouse_cell < entries().size():
				sel = mouse_cell
				if e.button_index == MOUSE_BUTTON_LEFT:
					_activate(entries()[sel])
				elif e.button_index == MOUSE_BUTTON_RIGHT:
					_set_quick(entries()[sel])
			get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var n := entries().size()
	match e.physical_keycode:
		KEY_ESCAPE, KEY_I:
			if open_t > 0.15:
				close()
		KEY_Q:
			_switch((tab + TABS.size() - 1) % TABS.size())
		KEY_E:
			_switch((tab + 1) % TABS.size())
		KEY_A, KEY_LEFT:
			if n > 0: sel = (sel + n - 1) % n; Sfx.play("ui")
		KEY_D, KEY_RIGHT:
			if n > 0: sel = (sel + 1) % n; Sfx.play("ui")
		KEY_W, KEY_UP:
			var st := 1 if TAB_CAT[tab] == "tips" else COLS
			if sel - st >= 0: sel -= st; Sfx.play("ui")
		KEY_S, KEY_DOWN:
			var st2 := 1 if TAB_CAT[tab] == "tips" else COLS
			if sel + st2 < n: sel += st2; Sfx.play("ui")
		KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
			if n > 0: _activate(entries()[sel])
		KEY_R:
			if n > 0: _set_quick(entries()[sel])
	get_viewport().set_input_as_handled()

func _switch(i: int) -> void:
	tab = i
	sel = 0
	Sfx.play("ui")

func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	open_t += dt
	msg_t = maxf(0.0, msg_t - dt)
	sel = clampi(sel, 0, maxi(0, entries().size() - 1))
	queue_redraw()

# ---------------------------------------------------------------- layout helpers
func _tab_rect(i: int) -> Rect2:
	return Rect2(158 + i * 51, 30, 50, 14)

func _tip_rect(i: int) -> Rect2:
	return Rect2(GX, GY + i * 13, 120, 12)

func _tip_at(p: Vector2) -> int:
	for i in entries().size():
		if _tip_rect(i).has_point(p):
			return i
	return -1

func _cell_rect(i: int) -> Rect2:
	return Rect2(GX + (i % COLS) * (SLOT + 2), GY + (i / COLS) * (SLOT + 2), SLOT, SLOT)

func _cell_at(p: Vector2) -> int:
	for i in COLS * ROWS:
		if _cell_rect(i).has_point(p):
			return i
	return -1

func _txt(s: String, p: Vector2, c: Color, f: Font = null, sz := 8) -> void:
	if f == null:
		f = Game.font_s
	draw_string(f, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.8 * c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func _w(s: String, f: Font = null, sz := 8) -> float:
	return (f if f else Game.font_s).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func _wrap(s: String, w: float) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var tryl := word if line == "" else line + " " + word
		if _w(tryl) > w and line != "":
			out.append(line)
			line = word
		else:
			line = tryl
	if line != "":
		out.append(line)
	return out

func _frame(r: Rect2, a := 1.0, fill := Color(0.05, 0.035, 0.035, 0.94)) -> void:
	draw_rect(r, Color(fill.r, fill.g, fill.b, fill.a * a))
	draw_rect(r, Color(0.5, 0.36, 0.18, a), false, 1.0)
	draw_rect(r.grow(-2), Color(0.25, 0.15, 0.07, a * 0.8), false, 1.0)
	for c in [r.position, Vector2(r.end.x - 3, r.position.y), Vector2(r.position.x, r.end.y - 3), r.end - Vector2(3, 3)]:
		draw_rect(Rect2(c, Vector2(3, 3)), Color(0.85, 0.65, 0.3, a))

func _icon(id: String, p: Vector2, size: float) -> void:
	if Game.WEAPONS.has(id):
		draw_set_transform(p, 0.0, Vector2(size / 20.0, size / 20.0))
		WeaponArt.icon(self, id, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
	else:
		ItemArt.draw(self, id, p, size)

func _rar(id: String) -> int:
	if Game.WEAPONS.has(id):
		return mini(3, 1 + Game.wlv.get(id, 0) / 3) if Game.wlv.get(id, 0) > 0 else (0 if id == "sword" else 1)
	if id == "estus":
		return 2
	return int(Game.ITEMS[id].rar)

func _slot(r: Rect2, id: String, on: bool, rar := 0, label := "") -> void:
	var rc: Color = Game.RAR_COL[rar]
	draw_rect(r, Color(0.08, 0.06, 0.06, 0.95))
	if id != "":
		draw_rect(r.grow(-1), Color(rc.r, rc.g, rc.b, 0.08))
		draw_rect(Rect2(r.position.x + 1, r.end.y - 3, r.size.x - 2, 2), Color(rc.r, rc.g, rc.b, 0.5))
	draw_rect(r, Color(0.32, 0.24, 0.16) if not on else Color(1.0, 0.85, 0.45), false, 1.0)
	if on:
		var g := 0.5 + 0.5 * sin(t * 6.0)
		draw_rect(r.grow(1), Color(1.0, 0.75, 0.3, 0.35 + 0.3 * g), false, 1.0)
	if id != "":
		_icon(id, r.position + Vector2(r.size.x / 2.0 - 8, r.size.y / 2.0 - 9), 16.0)
	elif label != "":
		_txt(label, r.position + Vector2(r.size.x / 2.0 - _w(label) / 2.0, r.size.y / 2.0 + 3), Color(0.4, 0.33, 0.26))

# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var a := clampf(open_t * 5.0, 0.0, 1.0)
	draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.01, 0.0, 0.01, 0.72 * a))
	_frame(Rect2(6, 6, 468, 258), a)
	_txt("INVENTORY", Vector2(16, 24), Color(0.95, 0.78, 0.45, a), Game.font_h, 14)
	var sl := "SOULS  %d" % Game.gold
	_txt(sl, Vector2(462 - _w(sl, Game.font_m, 9), 22), Color("d8eef8"), Game.font_m, 9)
	draw_line(Vector2(14, 28), Vector2(466, 28), Color(0.5, 0.36, 0.18, a), 1.0)
	# tabs
	_txt("Q", Vector2(148, 41), Color(0.55, 0.45, 0.35))
	_txt("E", Vector2(467, 41), Color(0.55, 0.45, 0.35))
	for i in TABS.size():
		var r := _tab_rect(i)
		var on := i == tab
		if on:
			draw_rect(r, Color(0.45, 0.26, 0.1, 0.55))
			draw_rect(Rect2(r.position.x, r.end.y - 1, r.size.x, 1), Color(1.0, 0.8, 0.4))
		var tl: String = TABS[i]
		_txt(tl, Vector2(r.position.x + r.size.x / 2.0 - _w(tl) / 2.0, r.position.y + 10), Color("f3e6c0") if on else Color("8a7a6a"))
	_draw_doll()
	if TAB_CAT[tab] == "tips":
		_draw_tips()
	else:
		_draw_grid()
		_draw_detail()
	# footer
	var help := "WASD move  ·  Q/E tab  ·  ENTER use/equip  ·  R quick slot  ·  I close  ·  mouse"
	_txt(help, Vector2(240 - _w(help) / 2.0, 258), Color(0.5, 0.42, 0.34))
	if msg_t > 0.0:
		var ma := minf(1.0, msg_t * 2.0)
		var mw := _w(msg) + 16
		draw_rect(Rect2(240 - mw / 2.0, 232, mw, 14), Color(0.05, 0.03, 0.02, 0.9 * ma))
		draw_rect(Rect2(240 - mw / 2.0, 232, mw, 14), Color(0.7, 0.5, 0.25, ma), false, 1.0)
		_txt(msg, Vector2(240 - _w(msg) / 2.0, 242), Color(0.95, 0.88, 0.7, ma))

func _draw_doll() -> void:
	var r := Rect2(12, 32, 142, 128)
	draw_rect(r, Color(0.06, 0.04, 0.05, 0.9))
	# soft light behind the figure
	for i in 6:
		draw_circle(Vector2(83, 100), 46.0 - i * 7.0, Color(0.5, 0.25, 0.12, 0.05))
	draw_rect(Rect2(40, 136, 86, 2), Color(0, 0, 0, 0.4))
	HeroArt.draw(self, Vector2(83, 132), 2.4, {"face": Vector2.DOWN, "zone": "town", "t": t, "body": true, "blade": false})
	draw_set_transform(Vector2(83, 132) + Vector2(9, -12) * 2.4, 1.15, Vector2(1.8, 1.8))
	WeaponArt.draw(self, Game.weapon, 0.0)
	draw_set_transform(Vector2.ZERO)
	# equipment slots
	_slot(Rect2(16, 40, 24, 24), Game.weapon, false, _rar(Game.weapon))
	_txt("R.HAND", Vector2(16, 72), Color(0.5, 0.42, 0.34))
	if Game.wl() > 0:
		_txt("+%d" % Game.wl(), Vector2(32, 62), Color("f0d890"))
	_slot(Rect2(16, 80, 24, 24), "", false, 0, "SHLD")
	_txt("L.HAND", Vector2(16, 112), Color(0.5, 0.42, 0.34))
	for i in 2:
		var rid: String = Game.rings[i]
		_slot(Rect2(126, 40 + i * 40, 24, 24), rid, false, _rar(rid) if rid != "" else 0, "RING")
		_txt("RING %d" % (i + 1), Vector2(124, 72 + i * 40), Color(0.5, 0.42, 0.34))
	_slot(Rect2(126, 120, 24, 24), Game.quick if Game.count(Game.quick) > 0 else "", false, _rar(Game.quick) if Game.count(Game.quick) > 0 else 0, "QUICK")
	if Game.count(Game.quick) > 0:
		_txt(str(Game.count(Game.quick)), Vector2(144, 142), Color.WHITE)
	_txt("[R]", Vector2(130, 152), Color(0.5, 0.42, 0.34))
	# stats
	var sr := Rect2(12, 164, 142, 84)
	draw_rect(sr, Color(0.06, 0.04, 0.05, 0.9))
	var ar := int(15.0 * Game.dmg_mult() * float(Game.W().dmg))
	var stats := [["LEVEL", str(Game.lv)], ["HP", "%d / %d" % [int(Game.hp), int(Game.mhp)]], ["STAMINA", str(int(Game.mst))],
		["ATTACK", str(ar)], ["DEFENSE", "%d%%" % int(round((1.0 - Game.def_mult()) * 100.0))], ["ESTUS", "%d / %d" % [Game.potions, Game.estus_max]]]
	for i in stats.size():
		var y := 176 + i * 12
		_txt(stats[i][0], Vector2(18, y), Color(0.62, 0.54, 0.44))
		_txt(stats[i][1], Vector2(148 - _w(stats[i][1]), y), Color("f3e6c0"))
	if Game.buff_dmg > 0.0:
		_txt("WRATH %ds" % int(Game.buff_dmg), Vector2(70, 176), Color("ff8a4a"))
	if Game.buff_def > 0.0:
		_txt("STONE %ds" % int(Game.buff_def), Vector2(70, 188), Color("a8c0a0"))

func _draw_grid() -> void:
	var list := entries()
	for i in COLS * ROWS:
		var r := _cell_rect(i)
		if i < list.size():
			var id: String = list[i]
			_slot(r, id, i == sel, _rar(id))
			var n := 0
			if Game.ITEMS.has(id):
				n = Game.count(id)
			elif id == "estus":
				n = Game.potions
			if n > 1 or id == "estus":
				var ns := str(n)
				_txt(ns, r.end - Vector2(_w(ns) + 2, 2), Color.WHITE)
			if id == Game.weapon or id in Game.rings:
				draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(5, 5)), Color("e0602a"))
				_txt("E", r.position + Vector2(2, 8), Color("f3e6c0"))
			if Game.WEAPONS.has(id) and Game.wlv.get(id, 0) > 0:
				_txt("+%d" % Game.wlv[id], r.position + Vector2(15, 8), Color("f0d890"))
		else:
			draw_rect(r, Color(0.06, 0.045, 0.045, 0.8))
			draw_rect(r, Color(0.2, 0.15, 0.1), false, 1.0)
	if list.is_empty():
		var e := "Nothing here yet."
		_txt(e, Vector2(GX + 84 - _w(e) / 2.0, GY + 74), Color(0.5, 0.42, 0.34))

func _draw_detail() -> void:
	var r := Rect2(334, 48, 136, 200)
	draw_rect(r, Color(0.06, 0.04, 0.05, 0.9))
	var list := entries()
	if list.is_empty():
		return
	var id: String = list[sel]
	var rar := _rar(id)
	var rc: Color = Game.RAR_COL[rar]
	var name: String
	var cat: String
	var desc: String
	if Game.WEAPONS.has(id):
		name = Game.WEAPONS[id].name + ("  +%d" % Game.wlv[id] if Game.wlv.get(id, 0) > 0 else "")
		cat = "Weapon"
		desc = Game.WEAPONS[id].desc
	elif id == "estus":
		name = "Estus Flask"
		cat = "Key item"
		desc = "Refills at every bonfire. Drink with Q to heal %d HP. Shards found in the world add charges." % int(Game.estus_heal())
	else:
		name = Game.ITEMS[id].name
		cat = {"item": "Consumable", "mat": "Material", "ring": "Ring", "key": "Key item"}[Game.ITEMS[id].cat]
		desc = Game.ITEMS[id].desc
		if id == "journal":
			desc += "  %d of %d pages found." % [Game.pages.size(), 14]
	# header with big icon
	var ib := Rect2(r.position + Vector2(6, 6), Vector2(36, 36))
	draw_rect(ib, Color(rc.r, rc.g, rc.b, 0.1))
	draw_rect(ib, rc, false, 1.0)
	_icon(id, ib.position + Vector2(2, 1), 32.0)
	var nl := _wrap(name, 86)
	for i in nl.size():
		_txt(nl[i], r.position + Vector2(46, 14 + i * 10), rc, Game.font_m, 9)
	_txt(cat, r.position + Vector2(46, 16 + nl.size() * 10), Color(0.6, 0.52, 0.42))
	_txt(Game.RAR_NAME[rar], r.position + Vector2(46, 26 + nl.size() * 10), Color(rc.r, rc.g, rc.b, 0.8))
	draw_line(r.position + Vector2(6, 50), r.position + Vector2(130, 50), Color(0.4, 0.28, 0.14), 1.0)
	var y := r.position.y + 62
	for ln in _wrap(desc, 124):
		_txt(ln, Vector2(r.position.x + 6, y), Color(0.82, 0.76, 0.64))
		y += 10
	y += 4
	if Game.WEAPONS.has(id):
		var W: Dictionary = Game.WEAPONS[id]
		var cur: float = 15.0 * Game.dmg_mult() / (1.0 + 0.1 * Game.wl()) * float(Game.W().dmg) * (1.0 + 0.1 * Game.wl())
		var mine: float = 15.0 * Game.dmg_mult() / (1.0 + 0.1 * Game.wl()) * float(W.dmg) * (1.0 + 0.1 * Game.wlv.get(id, 0))
		_txt("ATTACK", Vector2(r.position.x + 6, y), Color(0.62, 0.54, 0.44))
		_txt(str(int(mine)), Vector2(r.position.x + 70, y), Color("f3e6c0"))
		if id != Game.weapon:
			var dlt := int(mine) - int(cur)
			_txt(("+%d" if dlt >= 0 else "%d") % dlt, Vector2(r.position.x + 96, y), Color("8ad07a") if dlt >= 0 else Color("e07060"))
		y += 12
		for st in [["SPEED", 0.5 / float(W.spd), Color("e0c060")], ["REACH", float(W.reach) / 1.5, Color("7ab0d0")], ["POISE", float(W.poise) / 2.2, Color("a08ad0")], ["CRIT", float(W.crit) / 0.32, Color("e07090")]]:
			_txt(st[0], Vector2(r.position.x + 6, y), Color(0.62, 0.54, 0.44))
			draw_rect(Rect2(r.position.x + 52, y - 6, 76, 5), Color(0.12, 0.09, 0.08))
			draw_rect(Rect2(r.position.x + 52, y - 6, 76 * clampf(st[1], 0.0, 1.0), 5), st[2])
			y += 11
	var act := ""
	match TAB_CAT[tab]:
		"weapon": act = "Equipped" if id == Game.weapon else "[ENTER] Equip"
		"ring": act = "[ENTER] Remove" if id in Game.rings else "[ENTER] Wear"
		"item": act = "[ENTER] Use  [R] Quick"
		"mat": act = "Reinforce at bonfires" if id != "ashen" else "Offer it at a bonfire"
	if act != "":
		_txt(act, Vector2(r.position.x + 6, r.end.y - 8), Color(0.95, 0.8, 0.5))


## TIPS: every tutorial note Kael has come across, kept here instead of popping up on screen
func _draw_tips() -> void:
	var ids := entries()
	var lr := Rect2(GX - 2, GY - 2, 124, 196)
	draw_rect(lr, Color(0.06, 0.04, 0.05, 0.9))
	var dr := Rect2(GX + 128, GY - 2, 466 - GX - 128, 196)
	draw_rect(dr, Color(0.06, 0.04, 0.05, 0.9))
	if ids.is_empty():
		_txt("No tips yet.", Vector2(GX + 4, GY + 10), Color(0.6, 0.52, 0.42))
		return
	for i in ids.size():
		var r := _tip_rect(i)
		if r.end.y > lr.end.y:
			break
		var on := i == sel
		if on:
			draw_rect(r, Color(0.45, 0.26, 0.1, 0.55))
			draw_rect(Rect2(r.position.x, r.position.y, 2, r.size.y), Color(1.0, 0.8, 0.4))
		var tt: String = String(Game.hints[ids[i]][0]).capitalize()
		_txt(tt, Vector2(r.position.x + 5, r.position.y + 9), Color("f3e6c0") if on else Color(0.72, 0.64, 0.52))
	var h: Array = Game.hints[ids[clampi(sel, 0, ids.size() - 1)]]
	_txt(String(h[0]).to_upper(), Vector2(dr.position.x + 8, dr.position.y + 16), Color(0.95, 0.78, 0.45), Game.font_h, 14)
	var ls := _wrap(String(h[1]), dr.size.x - 16)
	for i in ls.size():
		_txt(ls[i], Vector2(dr.position.x + 8, dr.position.y + 34 + i * 11), Color("e9dcbd"))
