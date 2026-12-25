extends CanvasLayer
## AAA-style pixel HUD: level badge, segmented health/stamina/xp, gold, quest tracker, minimap,
## clock, hotbar, boss bar, zone banners, interaction prompts, dialogue with portraits,
## cinematic boss card, pause menu, death and victory screens. Everything in crisp pixel fonts.

var talking := false
var paused := false
var boss: Node = null
var toast_txt := ""
var toast_t := 0.0
var banner := ["", ""]
var banner_t := 0.0
var dlg_lines: Array = []
var dlg_i := 0
var dlg_chars := 0.0
var dlg_cb: Callable
var prompt_txt := ""
var prompt_pos := Vector2.ZERO
var big := ""
var big_sub := ""
var big_t := 0.0
var big_col := Color("e9dcbd")
var died := false
var card: Control
var card_t := -1.0
var card_boss: Node
var pause_sel := 0
var shown_hp := 100.0
var map_open := false
var t := 0.0
var bars: Control
var pclip: Control
var pdraw: Control
var mini: Control
var portraits := {}
var art_butcher: Texture2D = preload("res://assets/art/boss_butcher.png")
var crest: Texture2D = preload("res://assets/art/crest.png")
var main: Node
# bonfire menu
var fire: Node = null
var fire_mode := "main"
var fire_sel := 0
var fire_t := 0.0
var fire_ids: Array = []
var big_dur := 6.0
var hint_title := ""
var hint_txt := ""
var hint_t := 0.0
var big_style := ""   # "died" | "felled" | "lit"
# equipment / merchant menus
var menu := ""        # "" | "inv" | "shop"
var menu_sel := 0
var menu_t := 0.0
var shop_items: Array = []
var i_hit := false
var inv_ui: Control
var wmap: Control
var show_fps := true

func _input(e: InputEvent) -> void:
	if info != "":
		if (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_ESCAPE, KEY_E, KEY_ENTER, KEY_SPACE]) or (e is InputEventMouseButton and e.pressed):
			info = ""
			Sfx.play("ui")
			get_viewport().set_input_as_handled()
			return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and side_menu and not blocking() and not talking and not died:
		var mi := _menu_at(TouchUI.at(bars))
		if mi >= 0:
			menu_click_f = Engine.get_process_frames()
			get_viewport().set_input_as_handled()
			_menu_activate(MENU_ITEMS[mi][1])
			return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_I:
		i_hit = true
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_N and main:
		mini_zoom = (mini_zoom + 1) % 3
		mini_target = [main.WORLD.x * 1.04, main.WORLD.x / 6.0, 1800.0][mini_zoom]
		Sfx.play("ui")
	if e is InputEventKey and e.pressed and main and not blocking():
		if e.physical_keycode in [KEY_EQUAL, KEY_KP_ADD]:
			mini_zoom_by(0.7)
		elif e.physical_keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			mini_zoom_by(1.4)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F3:
		show_fps = not show_fps
var SHOP: Dictionary = {}          # filled by open_shop(): the smith's common arms, and those of the land

func _ready() -> void:
	add_to_group("hud")
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in ["hero", "npc_man", "npc_woman", "npc_elder", "boss_butcher"]:
		portraits[k] = load("res://assets/portraits/%s.png" % k)
	for k in ["pl_king", "pl_general", "pl_commander", "pl_guard", "pl_advisor"]:
		if ResourceLoader.exists("res://assets/portraits/%s.png" % k):
			portraits[k] = load("res://assets/portraits/%s.png" % k)
	mini = Control.new()
	mini.position = Vector2(MM.position)
	mini.size = MM.size
	var cm := ShaderMaterial.new()
	cm.shader = preload("res://shaders/circle.gdshader")
	cm.set_shader_parameter("center", MM.size / 2.0)
	cm.set_shader_parameter("radius", MM.size.x / 2.0)
	mini.material = cm
	mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini.draw.connect(_draw_mini)
	add_child(mini)
	for q in [["status", _draw_status], ["quest", _draw_quest], ["frame", _draw_minimap_frame], ["hotbar", _draw_hot], ["log", _draw_log], ["ops", func(): main.ops.draw_panel(self)], ["skull", func(): main.stealth.draw_hud(self)], ["law", func(): main.wander.draw_law(self)]]:
		var c := Control.new()
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		c.draw.connect(_layer_draw.bind(c, q[1]))
		add_child(c)
		layers[q[0]] = [c, ""]
	bars = Control.new()
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bars.draw.connect(_draw_hud)
	add_child(bars)
	pclip = Control.new()
	pclip.position = Vector2(63, 195)
	pclip.size = Vector2(62, 62)
	pclip.clip_contents = true
	pclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pclip)
	pdraw = Control.new()
	pdraw.size = Vector2(62, 62)
	pdraw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pdraw.draw.connect(_draw_portrait)
	pclip.add_child(pdraw)
	shown_hp = Game.hp
	kael_face = load("res://assets/portraits/kael_hud.png")
	inv_ui = preload("res://scripts/inventory.gd").new()
	add_child(inv_ui)
	wmap = preload("res://scripts/world_map.gd").new()
	add_child(wmap)

func blocking() -> bool:
	return info != "" or talking or paused or fire != null or died or menu != "" or (inv_ui != null and inv_ui.visible) or (wmap != null and wmap.visible) or card_t >= 0.0 and card_t < 0.6

var mini_rt := 0.0
func _process(dt: float) -> void:
	t += dt
	main = get_tree().get_first_node_in_group("main")
	toast_t = maxf(0.0, toast_t - dt)
	banner_t = maxf(0.0, banner_t - dt)
	sub_t = maxf(0.0, sub_t - dt)
	lore_t = maxf(0.0, lore_t - dt)
	hint_t = maxf(0.0, hint_t - dt)
	big_t += dt
	shown_hp = lerpf(shown_hp, Game.hp, minf(1.0, dt * 3.0)) if shown_hp > Game.hp else Game.hp
	if talking and dlg_i < dlg_lines.size():
		dlg_chars += dt * 60.0
	speed_t = maxf(0.0, speed_t - dt)
	if card_t >= 0.0:
		card_t += dt
		if card_t > 3.0:
			card_t = -1.0
			if not paused:
				get_tree().paused = false
	if fire:
		fire_t += dt
		_fire_input()
	if menu != "":
		menu_t += dt
		_menu_input()
	if i_hit:
		i_hit = false
		if menu == "" and not inv_ui.visible and not paused and not talking and fire == null and not died:
			open_inv()
	if Input.is_action_just_pressed("map") and not paused and not talking and fire == null and not wmap.visible and Engine.get_process_frames() - wmap.closed_f > 2 and not inv_ui.visible:
		map_open = true
	if main and main.wander and Input.is_action_just_pressed("book") and not blocking() and not died and not main.player.dead and menu_t >= 0.0:
		main.wander.open()
	if map_open and not wmap.visible:
		wmap.open()
	elif not map_open and wmap.visible:
		wmap.close()
	if not wmap.visible:
		map_open = false
	if Input.is_action_just_pressed("pause") and not died and fire == null and menu == "" and menu_t >= 0.0 and not inv_ui.visible and Engine.get_process_frames() - inv_ui.closed_f > 2 and not wmap.visible and Engine.get_process_frames() - wmap.closed_f > 2:
		set_paused(not paused)
	if paused:
		if Input.is_action_just_pressed("up"):
			pause_sel = (pause_sel + 2) % 3
			Sfx.play("ui")
		if Input.is_action_just_pressed("down"):
			pause_sel = (pause_sel + 1) % 3
			Sfx.play("ui")
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm"):
			_pause_fire()
	if menu == "" and not Input.is_action_pressed("pause"):
		menu_t = 0.0
	# the system cursor hides during play; a pixel crosshair takes its place
	var menu_up := blocking() or died
	var want := Input.MOUSE_MODE_VISIBLE if menu_up else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != want:
		Input.mouse_mode = want
	_layers()
	bars.queue_redraw()
	# the minimap is costly to build: 30 updates a second are plenty
	mini_rt -= dt
	if mini_rt <= 0.0:
		mini_rt = 1.0 / 30.0
		mini.queue_redraw()
	pclip.visible = talking and dlg_i < dlg_lines.size() and not paused
	if pclip.visible:
		pdraw.queue_redraw()

# The panels of the HUD each live on a sheet of their own, drawn again only when something on them changes:
# rebuilding every frame and letter sixty times a second cost more than the whole world behind it.
var layers := {}
func _layer_draw(c: Control, f: Callable) -> void:
	var b := bars
	bars = c          # the drawing helpers all write on "bars"
	f.call()
	bars = b

func _draw_hot() -> void:
	var pl = get_tree().get_first_node_in_group("player")
	if pl: _draw_hotbar(pl)

func _layer(n: String, on: bool, key: Array) -> void:
	var L: Array = layers[n]
	var c: Control = L[0]
	if c.visible != on: c.visible = on
	if not on: return
	var k := hash(key)
	if L[1] is int and L[1] == k: return
	L[1] = k
	c.queue_redraw()

## On a phone wider than 16:9 the panels keep to the edges of the glass, clear of the camera hole.
var fit_k := Vector3.ZERO
func _hug() -> void:
	var k := Vector3(Game.PX, Game.PY, Game.SL * 1000.0 + Game.SR)
	if k == fit_k: return
	fit_k = k
	var l := Vector2(-Game.PX + Game.SL, -Game.PY)
	for n in ["status", "quest", "skull", "ops"]: layers[n][0].position = l
	var r := Vector2(Game.PX - Game.SR, -Game.PY)
	layers["frame"][0].position = r
	mini.position = Vector2(MM.position) + r

func mini_off() -> Vector2: return mini.position - Vector2(MM.position)

## Lines of the open menu that a finger can choose: [where, which]. Filled while they are drawn.
var taps: Array = []
func tap(p: Vector2) -> bool:
	if info != "" or talking or died: TouchUI.me.press_key(KEY_E); return true
	if not (paused or fire != null or menu in ["inv", "shop"]): return false
	for q in taps:
		if q[0].has_point(p):
			var i: int = q[1]
			if paused: pause_sel = i
			elif fire != null: fire_sel = i
			else:
				var same := menu_sel == i
				menu_sel = i
				# in a shop the first tap shows the thing, the second takes it
				if not same and _menu_items()[i] != "leave":
					Sfx.play("ui")
					return true
			TouchUI.me.press_key(KEY_E)
			return true
	return false

func _layers() -> void:
	if not is_inside_tree(): return
	if TouchUI.active: _hug()
	var pl = get_tree().get_first_node_in_group("player")
	mini.visible = not racing()
	var on: bool = pl != null and not racing() and not talking and not died and not (card_t >= 0.0 and card_boss)
	var tick := int(t * 20.0)       # things that pulse do it 20 times a second
	var full := Game.gold >= Game.xp_next()
	_layer("status", on, [Game.hp, Game.mhp, shown_hp, int(Game.st), roundf(70.0 * Game.st / Game.mst), Game.mst, Game.fury, Game.gold, Game.lv, Game.flags.get("prologue", 0), Game.xp_next(),
		tick if full or Game.fury >= 50.0 or Game.hp < Game.mhp * 0.3 else 0])
	var q: Array = Game.quest_text()
	var g = main.guide if main else null
	var tgt: Vector2 = g.goal() if g and main.mine == null and main.inside == null else Vector2.INF
	_layer("quest", on, [q[0], q[1], g.dist_txt(main.world_pos().distance_to(tgt)) if tgt != Vector2.INF else "", main != null and main.mine != null, tick if g and g.flash > 0.0 else 0])
	_layer("frame", on, [main.zone_title(), Game.clock(), Game.day, main.season_name() if main.has_method("season_name") else ""] if main else [])
	var bag := 0
	for k in Game.inv: bag += int(Game.inv[k])
	_layer("hotbar", on and not TouchUI.active, [Game.weapon, ceilf(clampf((pl.dodge_cd if pl else 0.0) / 0.5, 0.0, 1.0) * 18.0), Game.fury, Game.potions, Game.quick, Game.count(Game.quick), bag, tick if Game.fury >= 50.0 else 0])
	_layer("ops", on and main and not main.inside and not main.mine, [int(t * 6.0), quest_end])
	_layer("skull", on and main and main.stealth != null, [Game.exec_g, tick if Game.exec_g >= 100.0 or (pl and pl.crouch) else 0, pl != null and pl.crouch])
	_layer("law", on and main and main.wander != null and main.wander.stars > 0, main.wander.law_key() if main and main.wander else [])
	_layer("log", on, [log_lines.size(), String(log_lines[-1][0]) if not log_lines.is_empty() else "", int(t * 4.0), TouchUI.active and g != null and not g.ann.is_empty()])

func set_paused(v: bool) -> void:
	paused = v
	pause_sel = 0
	get_tree().paused = v
	Sfx.play("ui")

func _pause_fire() -> void:
	match pause_sel:
		0: set_paused(false)
		1:
			Game.save_game(main.world_pos())
			toast("GAME SAVED")
			set_paused(false)
		2:
			get_tree().paused = false
			get_tree().change_scene_to_file("res://title.tscn")

# ---------------------------------------------------------------- drawing helpers
func _txt(s: String, p: Vector2, c: Color, f: Font = null, sz := 8, sh := true) -> void:
	if f == null:
		f = Game.font_s
	if sh:
		bars.draw_string(f, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, c.a * 0.85))
	bars.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func _w(s: String, f: Font = null, sz := 8) -> float:
	if f == null:
		f = Game.font_s
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func _panel(r: Rect2, a := 0.82) -> void:
	bars.draw_rect(r, Color(0.04, 0.03, 0.05, a))
	Puppet.box(bars, r, Color(0.42, 0.33, 0.2, a))
	Puppet.box(bars, r.grow(-2), Color(0.2, 0.14, 0.1, a * 0.6))

func _bar(x: float, y: float, w: float, h: float, k: float, c: Color, ghost := -1.0, segs := 0) -> void:
	bars.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), Color(0, 0, 0, 0.85))
	bars.draw_rect(Rect2(x, y, w, h), c.darkened(0.75))
	if ghost > k:
		bars.draw_rect(Rect2(x, y, w * ghost, h), Color(0.95, 0.85, 0.7))
	bars.draw_rect(Rect2(x, y, w * k, h), c)
	bars.draw_rect(Rect2(x, y, w * k, 1), c.lightened(0.35))
	bars.draw_rect(Rect2(x, y + h - 1, w * k, 1), c.darkened(0.3))
	if segs > 0:
		for i in range(1, segs):
			bars.draw_rect(Rect2(x + w * i / segs, y, 1, h), Color(0, 0, 0, 0.45))

func _draw_hud() -> void:
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	if card_t >= 0.0 and card_boss:
		_draw_card()
		return
	var ui_on := not talking and not died
	if racing():
		if ui_on: main.mine.draw_hud(self)
		ui_on = false
	if ui_on:
		if main and main.stealth: main.stealth.draw_bands(self)
	# the hit chain
	if Game.chain >= 3:
		var ca := clampf(Game.chain_t / 0.6, 0.0, 1.0)
		var cs := "x%d" % Game.chain
		var cc := Color(1.0, 0.85, 0.4, ca) if Game.chain < 15 else Color(1.0, 0.45 + 0.2 * sin(t * 9.0), 0.25, ca)
		_txt(cs, Vector2(392 - _w(cs, Game.font_h, 16), 112), cc, Game.font_h, 16)
		_txt("HITS  +%d%%" % int((Game.chain_mult() - 1.0) * 100.0), Vector2(346, 121), Color(0.9, 0.85, 0.7, ca))
	# ---- vault keys: counter and a compass toward the nearest one
	if main and main.mine and main.mine.has_method("next_key"):
		var dg = main.mine
		var nk: int = dg.switches_on()
		var tot: int = dg.switches.size()
		_panel(Rect2(188, 24, 104, 15), 0.75)
		_txt("VAULT KEYS", Vector2(194, 34), Color("e6c14a"))
		for i in tot:
			var kx := 262.0 + i * 9.0
			var got := i < nk
			var kc2 := Color("f2cc62") if got else Color(0.35, 0.3, 0.22)
			bars.draw_arc(Vector2(kx, 31), 2.2, 0, TAU, 8, kc2, 1.2)
			bars.draw_rect(Rect2(kx + 1.5, 30.5, 4, 1), kc2)
			bars.draw_rect(Rect2(kx + 4.5, 31, 1, 2), kc2)
		if nk >= tot:
			_txt("VAULT OPEN", Vector2(206, 48), Color(1.0, 0.85, 0.4, 0.6 + 0.4 * sin(t * 3.0)))
		else:
			var key = dg.next_key(pl.global_position)
			if key:
				var d: Vector2 = key.global_position - pl.global_position
				if d.length() > 90.0:
					var sp: Vector2 = pl.get_global_transform_with_canvas().origin + Vector2(0, -14)
					var dn := d.normalized()
					var ap := sp + dn * 34.0
					var pul := 0.6 + 0.4 * sin(t * 5.0)
					Puppet.poly(bars, PackedVector2Array([ap + dn * 6.0, ap + dn.orthogonal() * 4.0, ap - dn.orthogonal() * 4.0]), Color(1.0, 0.82, 0.35, pul))
					Puppet.poly(bars, PackedVector2Array([ap + dn * 4.0, ap + dn.orthogonal() * 2.0, ap - dn.orthogonal() * 2.0]), Color(1.0, 0.95, 0.7, pul))
					_txt("%dm" % int(d.length() / 8.0), ap + dn * 10.0 + Vector2(-6, 3), Color(1.0, 0.9, 0.6, pul))
	if ui_on and main and main.guide: main.guide.draw_hud(self)
	if ui_on:
		pass
	if ui_on:
		_draw_side_menu()

	# ---- boss bar
	if boss != null and is_instance_valid(boss) and boss.aggro and not boss.dead:
		var bw := 240.0
		var bx := 240.0 - bw / 2.0
		_txt(boss.title.to_upper(), Vector2(240 - _w(boss.title.to_upper(), Game.font_h, 14) / 2.0, 226), Color("f0e2c0"), Game.font_h, 14)
		_bar(bx, 230, bw, 5, boss.hp / boss.mhp, Color("a01818") if not boss.enraged else Color(0.8 + 0.2 * sin(t * 9.0), 0.1, 0.1), -1.0, 0)
		bars.draw_rect(Rect2(bx - 3, 229, 2, 7), Color("8a6a3a"))
		bars.draw_rect(Rect2(bx + bw + 1, 229, 2, 7), Color("8a6a3a"))
	# ---- prompt
	if prompt_txt != "" and not talking:
		var sp := get_viewport().get_canvas_transform() * prompt_pos
		var pw := _w(prompt_txt) + 18
		_panel(Rect2(sp.x - pw / 2.0, sp.y - 12, pw, 13), 0.85)
		bars.draw_rect(Rect2(sp.x - pw / 2.0 + 3, sp.y - 10, 9, 9), Color("e6c14a"))
		_txt("E", Vector2(sp.x - pw / 2.0 + 5, sp.y - 3), Color("1a1008"), null, 8, false)
		_txt(prompt_txt, Vector2(sp.x - pw / 2.0 + 15, sp.y - 3), Color("f3e6c0"))
	# ---- zone banner
	if banner_t > 0.0 and big == "" and fire == null:
		var a := minf(1.0, banner_t) * minf(1.0, (4.0 - banner_t) * 2.0)
		# zone name: a slim band low on the screen, clear of Kael, the quest panel and the minimap
		var zs := 14
		var bw2 := _w(banner[0], Game.font_big, zs)
		if bw2 > 320.0:
			zs = maxi(8, int(zs * 320.0 / bw2))
			bw2 = _w(banner[0], Game.font_big, zs)
		for i in 12:
			var k := 1.0 - absf(i - 6.0) / 6.0
			bars.draw_rect(Rect2(-Game.PX, 178 + i * 3, Game.VW, 3), Color(0, 0, 0, 0.5 * k * a))
		bars.draw_line(Vector2(240 - bw2 / 2 - 24, 183), Vector2(240 + bw2 / 2 + 24, 183), Color(0.8, 0.65, 0.3, 0.8 * a), 1.0)
		bars.draw_line(Vector2(240 - bw2 / 2 - 24, 209), Vector2(240 + bw2 / 2 + 24, 209), Color(0.8, 0.65, 0.3, 0.8 * a), 1.0)
		_txt(banner[0], Vector2(240 - bw2 / 2.0, 198), Color(0.95, 0.9, 0.78, a), Game.font_big, zs)
		_txt(banner[1], Vector2(240 - _w(banner[1]) / 2.0, 207), Color(0.75, 0.65, 0.5, a))
	# ---- dialogue
	if talking and dlg_i < dlg_lines.size():
		var L: Array = dlg_lines[dlg_i]
		var r2 := Rect2(56, 188, 368, 76)
		_panel(r2, 0.94)
		var pr := Rect2(62, 194, 64, 64)
		bars.draw_rect(pr, Color("1a0c0e"))
		Puppet.box(bars, pr, Color("6a4a2a"))
		_txt(L[0], Vector2(134, 204), Color("e6c14a"), Game.font_h, 14)
		var full: String = L[1]
		var shown := full.substr(0, int(dlg_chars))
		var lines := _wrap(shown, 280)
		for i in lines.size():
			_txt(lines[i], Vector2(134, 218 + i * 10), Color("e9dcbd"))
		if int(dlg_chars) >= full.length() and fmod(t, 1.0) < 0.6:
			_txt("E ▸" if not TouchUI.active else "▸", Vector2(404, 259), Color("e6c14a"))
	# ---- boss card
	if speed_t > 0.0:
		_draw_speedlines()
	# ---- big centre text (death / victory)
	if big != "" and not paused:
		_draw_big()
	# ---- spoken subtitle
	if sub_t > 0.0 and not talking and not paused:
		var sa := minf(1.0, sub_t * 2.0)
		var line := (sub_who + ": " if sub_who != "" else "") + sub_txt
		var ls := _wrap(line, 300)
		for i in ls.size():
			var lw := _w(ls[i])
			bars.draw_rect(Rect2(240 - lw / 2.0 - 4, 206 + i * 10, lw + 8, 10), Color(0, 0, 0, 0.55 * sa))
			_txt(ls[i], Vector2(240 - lw / 2.0, 214 + i * 10), Color(0.95, 0.88, 0.72, sa))
	# ---- lore card (biome legend)
	if lore_t > 0.0 and not paused:
		var la := minf(1.0, minf(lore_t, 9.0 - lore_t) * 1.5) if lore_t < 9.0 else 0.0
		var ll := _wrap(lore_txt, 220)
		var hh := 26 + ll.size() * 10
		var r := Rect2(240 - 122, 54, 244, hh)
		bars.draw_rect(r, Color(0.04, 0.03, 0.05, 0.8 * la))
		Puppet.box(bars, r, Color(0.55, 0.42, 0.22, la))
		Puppet.box(bars, Rect2(r.position.x + 3, r.position.y + 3, r.size.x - 6, r.size.y - 6), Color(0.3, 0.2, 0.1, la * 0.8))
		_txt(lore_title, Vector2(240 - _w(lore_title, Game.font_h, 14) / 2.0, 72), Color(0.9, 0.75, 0.42, la), Game.font_h, 14)
		for i in ll.size():
			_txt(ll[i], Vector2(240 - _w(ll[i]) / 2.0, 88 + i * 10), Color(0.82, 0.76, 0.64, la))
	# ---- world map
	_draw_waypoint()
	_draw_crosshair()
	# ---- tutorial hint card
	if hint_t > 0.0 and not paused and fire == null and not died:
		var ha := minf(1.0, minf(hint_t, 8.0 - hint_t) * 2.0) if hint_t < 8.0 else 0.0
		var hl := _wrap(hint_txt, 150)
		var hr := Rect2(4, 88, 160, 20 + hl.size() * 10)
		bars.draw_rect(hr, Color(0.03, 0.02, 0.03, 0.82 * ha))
		bars.draw_rect(Rect2(hr.position, Vector2(2, hr.size.y)), Color(0.85, 0.6, 0.25, ha))
		_txt(hint_title, Vector2(12, 100), Color(0.95, 0.78, 0.42, ha))
		for i in hl.size():
			_txt(hl[i], Vector2(12, 111 + i * 10), Color(0.86, 0.8, 0.68, ha))
	# ---- bonfire menu
	if fire:
		_draw_fire()
	if menu != "":
		_draw_menu()
	if info != "":
		_draw_info()
	if show_fps and not TouchUI.active:
		var fp := Engine.get_frames_per_second()
		_txt("FPS %d" % fp, Vector2(214, 10), Color("9ad08a") if fp >= 50 else (Color("e0c060") if fp >= 40 else Color("d06a5a")))
	# ---- pause menu
	if paused:
		bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, 0.6))
		bars.draw_texture_rect(crest, Rect2(212, 40, 56, 57), false)
		_txt("PAUSED", Vector2(240 - _w("PAUSED", Game.font_big, 18) / 2.0, 116), Color("f3e6c0"), Game.font_big, 18)
		_txt("SOUL LEVEL %d   ·   VIG %d  END %d  STR %d   ·   DEATHS %d" % [Game.lv, Game.vig, Game.endu, Game.strn, Game.deaths], Vector2(240 - _w("SOUL LEVEL %d   ·   VIG %d  END %d  STR %d   ·   DEATHS %d" % [Game.lv, Game.vig, Game.endu, Game.strn, Game.deaths]) / 2.0, 128), Color("a89a80"))
		var keys := "LMB attack · Shift+LMB heavy · RMB parry · Space roll · C weapon art · F lock-on · Q estus · Shift run · G horse · H ride"
		if not TouchUI.active: _txt(keys, Vector2(240 - _w(keys) / 2.0, 226), Color("6a5a4a"))
		var opts := ["RESUME", "SAVE GAME", "QUIT TO TITLE"]
		for i in 3:
			var on := i == pause_sel
			var s: String = opts[i]
			var x := 240 - _w(s, Game.font_h, 14) / 2.0
			if on:
				bars.draw_rect(Rect2(x - 10, 136 + i * 18, 4, 4), Color("c8402f"))
			_txt(s, Vector2(x, 144 + i * 18), Color("f3e6c0") if on else Color("8a7a6a"), Game.font_h, 14)
			if i == 0: taps.clear()
			taps.append([Rect2(140, 131 + i * 18, 200, 18), i])
		if TouchUI.active: return
		_txt("W/S select · E confirm · ESC resume", Vector2(240 - _w("W/S select · E confirm · ESC resume") / 2.0, 214), Color("6a5a4a"))

func _draw_portrait() -> void:
	if not talking or dlg_i >= dlg_lines.size():
		return
	var L: Array = dlg_lines[dlg_i]
	var k: String = L[2]
	pdraw.draw_rect(Rect2(0, 0, 62, 62), Color(0.16, 0.06, 0.07))
	Puppet.disc(pdraw, Vector2(31, 40), 30, Color(0.24, 0.08, 0.09))
	if k == "hero" and kael_face:
		pdraw.draw_texture_rect(kael_face, Rect2(1, 1, 60, 60), false)
	elif k == "hero":
		HeroArt.draw(pdraw, Vector2(31, 52), 4.0, {"face": Vector2(0.2, 1).normalized(), "t": t})
		pdraw.draw_set_transform(Vector2.ZERO)
	elif k == "npc_elder" and main and main.elder:
		VillArt.draw(pdraw, {"t": t, "wk": 0.0, "mv": false, "sl": 0.0}, main.elder.Pd, 1.0, false, Transform2D(0.0, Vector2(3, 3), 0.0, Vector2(26, 86)))
		pdraw.draw_set_transform(Vector2.ZERO)
	elif k == "crow":
		# Mora, close up: black feathers, a red eye
		Puppet.poly(pdraw, PackedVector2Array([Vector2(8, 52), Vector2(30, 22), Vector2(46, 18), Vector2(52, 30), Vector2(44, 46), Vector2(30, 60), Vector2(10, 62)]), Color("0e0a10"))
		Puppet.poly(pdraw, PackedVector2Array([Vector2(46, 22), Vector2(62, 28), Vector2(48, 32)]), Color("3a3238"))
		Puppet.poly(pdraw, PackedVector2Array([Vector2(14, 50), Vector2(30, 30), Vector2(36, 34), Vector2(24, 56)]), Color("2a2230"))
		pdraw.draw_rect(Rect2(41, 23, 4, 4), Color(1.0, 0.1, 0.12))
		pdraw.draw_rect(Rect2(42, 24, 1, 1), Color(1, 0.8, 0.8))
	elif portraits.has(k):
		var ptex: Texture2D = portraits[k]
		var sc := maxf(1.0, floor(minf(62.0 / ptex.get_width(), 62.0 / ptex.get_height())))
		var sz := ptex.get_size() * sc
		pdraw.draw_texture_rect(ptex, Rect2(Vector2((62 - sz.x) / 2.0, 62 - sz.y), sz), false)

func _draw_world_map(pl: Node2D) -> void:
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, 0.75))
	var r := Rect2(80, 30, 320, 180)
	bars.draw_rect(r.grow(3), Color("2a2018"))
	Puppet.box(bars, r.grow(2), Color("8a6a3a"))
	bars.draw_texture_rect(main.minimap, r, false)
	bars.draw_rect(r, Color(0.1, 0.05, 0.02, 0.15))
	var sc: float = r.size.x / main.WORLD.x
	for z in main.ZN:
		var c: Vector2 = main.villages[z].c * sc + r.position
		bars.draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), Color("e9dcbd"))
		var nm: String = main.ZTITLE[z]
		_txt(nm, Vector2(c.x - _w(nm) / 2.0, c.y - 5), Color(0.95, 0.88, 0.7, 0.9))
	# discovered places: towns, hamlets, shrines, mines
	var kc := {"town": Color("f0d890"), "tavern": Color("ff9a3c"), "hamlet": Color("c8b08a"), "shrine": Color("8ac8ff"), "mine": Color("a89080"), "village": Color("e9dcbd"), "lair": Color("c0202a"), "dungeon": Color("c88aff"), "city": Color("6af0d0"), "rift": Color("b070ff"), "home": Color("ffb060"), "mission": Color("ff4a2a"), "arena": Color("ffb040"), "race": Color("f0d070")}
	var nd := 0
	for p in main.pois:
		var key: String = "%s@%d,%d" % [p[1], int(p[0].x), int(p[0].y)]
		if not Game.discovered.has(key):
			continue
		nd += 1
		var mp: Vector2 = p[0] * sc + r.position
		var col: Color = kc.get(p[2], Color.WHITE)
		match p[2]:
			"town": bars.draw_rect(Rect2(mp - Vector2(1.5, 1.5), Vector2(3, 3)), col)
			"shrine": Puppet.disc(bars, mp, 1.5, col)
			"hamlet": bars.draw_rect(Rect2(mp - Vector2(1, 1), Vector2(2, 2)), col)
			"mine": bars.draw_rect(Rect2(mp - Vector2(1, 0.5), Vector2(2, 1)), col)
	for id in main.fires:
		if Game.lit.has(id):
			var fp: Vector2 = main.fires[id].global_position * sc + r.position
			bars.draw_rect(Rect2(fp - Vector2(1, 1), Vector2(2, 2)), Color("ff9a3a"))
	_txt("DISCOVERED  %d / %d" % [nd, main.pois.size()], Vector2(84, 222), Color(0.7, 0.62, 0.5))
	for z in main.lairs:
		var lp: Vector2 = main.lairs[z] * sc + r.position
		var dead: bool = Game.bosses.get(main.LAIRS[z], false)
		Puppet.disc(bars, lp, 3, Color("3a3a3a") if dead else Color("c0202a"))
		bars.draw_line(lp - Vector2(2, 2), lp + Vector2(2, 2), Color.BLACK, 1.0)
		bars.draw_line(lp + Vector2(-2, 2), lp + Vector2(2, -2), Color.BLACK, 1.0)
	var qt: Vector2 = main.quest_target() * sc + r.position
	if Game.quest < 7 and fmod(t, 0.8) < 0.5:
		Puppet.box(bars, Rect2(qt - Vector2(3, 3), Vector2(6, 6)), Color("e6c14a"))
	var pp: Vector2 = main.world_pos() * sc + r.position
	bars.draw_rect(Rect2(pp - Vector2(2, 2), Vector2(4, 4)), Color.WHITE)
	bars.draw_rect(Rect2(pp - Vector2(1, 1), Vector2(2, 2)), Color("c8402f"))
	_txt("VALDORIA", Vector2(240 - _w("VALDORIA", Game.font_h, 14) / 2.0, 24), Color("e6c14a"), Game.font_h, 14)
	_txt("M / TAB close", Vector2(240 - _w("M / TAB close") / 2.0, 226), Color("8a7a6a"))

func _wrap(s: String, w: float) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" "):
		var tst := word if line == "" else line + " " + word
		if _w(tst) > w and line != "":
			out.append(line)
			line = word
		else:
			line = tst
	if line != "":
		out.append(line)
	return out

func _draw_card() -> void:
	var k := card_t
	var a := 1.0 - clampf((k - 2.5) / 0.5, 0.0, 1.0)
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, 0.92 * a))
	var ink := Color(0.04, 0.03, 0.04, a)
	var paper := Color(0.92, 0.9, 0.86, a)
	var red := Color(0.8, 0.06, 0.1, a)
	var rr := RandomNumberGenerator.new()
	rr.seed = 99
	# panel 1: the boss, huge, against rushing focus lines
	var p1 := PackedVector2Array([Vector2(10, 10), Vector2(262, 10), Vector2(222, 260), Vector2(10, 260)])
	var k1 := clampf(k / 0.25, 0.0, 1.0)
	if k1 > 0.0:
		Puppet.poly(bars, p1, paper)
		var c := Vector2(130, 150)
		for i in 60:
			var an := rr.randf() * TAU
			bars.draw_line(c + Vector2.from_angle(an) * rr.randf_range(60, 90), c + Vector2.from_angle(an) * 260.0, Color(0, 0, 0, 0.8 * a), 1.0 if i % 3 else 2.0)
		if card_boss and card_boss.tex:
			var tx: Texture2D = card_boss.tex
			var sc := floorf(220.0 / tx.get_height())
			var sz := tx.get_size() * sc
			var off := (1.0 - ease(k1, 0.3)) * 60.0
			bars.draw_texture_rect(tx, Rect2(Vector2(128 - sz.x / 2.0 + off, 258 - sz.y), sz), false, Color(1, 1, 1, a))
		# re-ink the slanted edge over the art
		Puppet.poly(bars, PackedVector2Array([Vector2(262, 0), Vector2(480, 0), Vector2(480, 270), Vector2(222, 270), Vector2(222, 260), Vector2(262, 10)]), Color(0, 0, 0, 0.92 * a))
		bars.draw_polyline(PackedVector2Array([Vector2(10, 10), Vector2(262, 10), Vector2(222, 260), Vector2(10, 260), Vector2(10, 10)]), ink, 3.0)
	# panel 2: the name
	var k2 := clampf((k - 0.3) / 0.2, 0.0, 1.0)
	if k2 > 0.0 and card_boss:
		var p2 := PackedVector2Array([Vector2(270, 10), Vector2(470, 10), Vector2(470, 140), Vector2(252, 140)])
		Puppet.poly(bars, p2, Color(0.06, 0.04, 0.05, a))
		bars.draw_polyline(PackedVector2Array([Vector2(270, 10), Vector2(470, 10), Vector2(470, 140), Vector2(252, 140), Vector2(270, 10)]), paper, 2.0)
		var nm: String = String(card_boss.title).to_upper()
		var parts := nm.split(",")
		_txt(parts[0].strip_edges(), Vector2(274, 70), Color(0.95, 0.92, 0.85, a * k2), Game.font_big, 22)
		if parts.size() > 1:
			_txt(parts[1].strip_edges(), Vector2(276, 92), Color(0.85, 0.2, 0.2, a * k2), Game.font_m, 9)
		bars.draw_line(Vector2(274, 100), Vector2(274 + 180 * k2, 100), red, 2.0)
		_txt("B O S S", Vector2(276, 30), Color(0.7, 0.6, 0.5, a * k2))
	# panel 3: Kael's eyes, halftone
	var k3 := clampf((k - 0.6) / 0.2, 0.0, 1.0)
	if k3 > 0.0:
		Puppet.poly(bars, PackedVector2Array([Vector2(250, 150), Vector2(470, 150), Vector2(470, 260), Vector2(232, 260)]), paper)
		for yy in range(152, 258, 5):
			for xx in range(240, 470, 5):
				var dd := absf(yy - 205.0) / 55.0
				Puppet.disc(bars, Vector2(xx + (yy / 5 % 2) * 2.5, yy), 1.6 * dd, Color(0, 0, 0, 0.6 * a))
		bars.draw_rect(Rect2(250, 192, 220, 26), Color(0.05, 0.03, 0.04, a))
		for ex in [310.0, 400.0]:
			Puppet.poly(bars, PackedVector2Array([Vector2(ex - 22, 205), Vector2(ex, 197), Vector2(ex + 22, 204), Vector2(ex, 212)]), paper)
			Puppet.disc(bars, Vector2(ex + 2, 205), 6.0, Color(0.15, 0.1, 0.08, a))
			Puppet.disc(bars, Vector2(ex + 2, 205), 2.5, Color(0, 0, 0, a))
			bars.draw_rect(Rect2(ex, 202, 2, 2), Color(1, 1, 1, a))
		bars.draw_polyline(PackedVector2Array([Vector2(250, 150), Vector2(470, 150), Vector2(470, 260), Vector2(232, 260), Vector2(250, 150)]), ink, 3.0)

## Minimap: N cycles WORLD (the whole kingdom) -> REGION -> LOCAL.
const MM := Rect2(404, 8, 66, 66)
var mini_zoom := 0
var mini_span := 2600.0       # world px across the minimap (smoothly animated)
var mini_target := 2600.0
func _mini_span() -> Vector2:
	return Vector2(mini_span, mini_span * MM.size.y / MM.size.x)

func mini_zoom_by(f: float) -> void:
	var W: Vector2 = main.WORLD
	mini_target = clampf(mini_target * f, 700.0, W.x * 1.04)
	Sfx.play("ui")

func _draw_mini() -> void:
	if main == null or main.minimap == null:
		return
	var W: Vector2 = main.WORLD
	mini_span = lerpf(mini_span, mini_target, 0.18)
	var span := _mini_span()
	var me: Vector2 = main.world_pos()
	# zoomed far out the whole kingdom is centred; zoomed in the map follows you
	var follow := clampf((W.x - span.x) / (W.x * 0.5), 0.0, 1.0)
	if me.x < 0.0 or me.y < 0.0 or me.x > W.x or me.y > W.y:
		follow = 1.0          # out at sea the map always follows
	var o: Vector2 = (W / 2.0).lerp(me, follow) - span / 2.0
	var k: float = MM.size.x / span.x            # minimap px per world px
	var tk: float = main.minimap.get_width() / W.x  # texture px per world px
	mini.draw_rect(Rect2(Vector2.ZERO, MM.size), Color("1e4a6a"))
	# only the part of the view that lies on the map is drawn from the texture (sea around it)
	var vis := Rect2(o, span).intersection(Rect2(Vector2.ZERO, W))
	mini.draw_texture_rect_region(main.minimap, Rect2((vis.position - o) * k, vis.size * k), Rect2(vis.position * tk, vis.size * tk))
	var to := func(p: Vector2) -> Vector2: return (p - o) * k
	for I in main.ocean.all:
		if main.ocean.known(I) and I.rect.intersects(Rect2(o, span)):
			mini.draw_texture_rect(I.tmap(), Rect2((I.rect.position - o) * k, I.rect.size * k), false)
	# discovered places and lit bonfires
	for p in main.pois:
		var key: String = "%s@%d,%d" % [p[1], int(p[0].x), int(p[0].y)]
		if Game.discovered.has(key):
			var q: Vector2 = to.call(p[0])
			if Rect2(Vector2.ZERO, MM.size).has_point(q):
				var col: Color = {"town": Color("f0d890"), "tavern": Color("ff9a3c"), "village": Color("ffffff"), "shrine": Color("8ac8ff"), "lair": Color("ff4040"), "dungeon": Color("c88aff"), "city": Color("6af0d0"), "port": Color("9fd8ff"), "gate": Color("9fd8ff")}.get(p[2], Color("c8b08a"))
				mini.draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), col)
	for id in main.fires:
		if Game.lit.has(id):
			var q: Vector2 = to.call(main.fires[id].global_position)
			if Rect2(Vector2.ZERO, MM.size).has_point(q):
				mini.draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color("ff9a3a"))
	for m in main.ops.marks():
		var oq: Vector2 = to.call(m[0])
		if oq.distance_to(MM.size / 2.0) < MM.size.x / 2.0 - 3.0:
			main.ops.icon(mini, oq, m, 0.6)
	# markers; the tracked waypoint is pinned to the rim when it is off the minimap
	var mcen := MM.size / 2.0
	for i in Game.markers.size():
		var m: Array = Game.markers[i]
		var q: Vector2 = to.call(Vector2(m[0], m[1]))
		if q.distance_to(mcen) < MM.size.x / 2.0 - 3.0:
			preload("res://scripts/world_map.gd").marker_icon(mini, q + Vector2(0, 3), int(m[2]))
		elif i == Game.waypoint:
			var dir: Vector2 = (q - mcen).normalized()
			var rp: Vector2 = mcen + dir * (MM.size.x / 2.0 - 5.0)
			Puppet.poly(mini, PackedVector2Array([rp + dir * 4.0, rp + dir.rotated(2.3) * 3.0, rp + dir.rotated(-2.3) * 3.0]), preload("res://scripts/world_map.gd").KCOL[int(m[2])])
	if span.x < 2600.0:
		for e in get_tree().get_nodes_in_group("enemy"):
			var ep: Vector2 = to.call(e.global_position)
			if Rect2(Vector2.ZERO, MM.size).has_point(ep):
				mini.draw_rect(Rect2(ep - Vector2(1, 1), Vector2(2 if not e.is_boss else 3, 2 if not e.is_boss else 3)), Color("e03030"))
	if main.guide: main.guide.draw_mini(mini, to, MM.size)
	# the player: a blinking arrow
	var pp: Vector2 = to.call(me)
	var fdir: Vector2 = main.player.face if main.player else Vector2.DOWN
	var tri := PackedVector2Array([pp + fdir * 4.0, pp + fdir.rotated(2.4) * 3.0, pp + fdir.rotated(-2.4) * 3.0])
	Puppet.poly(mini, tri, Color.WHITE if fmod(t, 0.8) < 0.6 else Color("c8402f"))
	if span.x > W.x * 0.6:
		# region dots on the whole-world view
		for z in main.ZN:
			var zc: Vector2 = to.call(main.villages[z].c)
			mini.draw_rect(Rect2(zc - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1, 0.7))

# ---------------------------------------------------------------- events
var sub_who := ""
var sub_txt := ""
var sub_t := 0.0
var lore_title := ""
var lore_txt := ""
var lore_t := 0.0

func subtitle(who: String, txt: String, secs := 3.6) -> void:
	sub_who = who
	sub_txt = txt
	sub_t = secs

func lore(title: String, txt: String) -> void:
	# region legends no longer cover the screen: they are filed under INVENTORY > TIPS
	var key := "lore_" + title
	if Game.hints.has(key):
		return
	Game.hints[key] = [title, txt]
	log_add("Legend: %s  (Inventory > Tips)" % title.capitalize())

func hint(key: String, title: String, txt: String) -> void:
	if Game.hints.has(key):
		return
	# no pop-up card any more: the tip is filed under INVENTORY > TIPS, with one short line in the log
	Game.hints[key] = [title, txt]
	log_add("New tip: %s  (Inventory > Tips)" % title.capitalize())

func toast(s: String) -> void:
	log_add(s)
	toast_txt = s
	toast_t = 3.0

func zone_banner(title: String, sub: String) -> void:
	banner = [title, sub]
	banner_t = 4.0

func prompt(txt: String, world_pos: Vector2) -> void:
	prompt_txt = txt
	prompt_pos = world_pos

func dialogue(lines: Array, cb: Callable = Callable()) -> void:
	dlg_lines = lines
	dlg_i = 0
	dlg_chars = 0.0
	dlg_cb = cb
	talking = true
	Sfx.play("ui")
	_line_vo()

func _line_vo() -> void:
	if dlg_i < dlg_lines.size() and (dlg_lines[dlg_i] as Array).size() > 3:
		Voice.narrate(dlg_lines[dlg_i][3])
	else:
		Voice.stop_story()

func advance() -> void:
	if not talking or dlg_i >= dlg_lines.size():
		return
	if int(dlg_chars) < String(dlg_lines[dlg_i][1]).length():
		dlg_chars = 9999.0
		return
	dlg_i += 1
	dlg_chars = 0.0
	Sfx.play("ui")
	_line_vo()
	if dlg_i >= dlg_lines.size():
		talking = false
		if dlg_cb.is_valid():
			dlg_cb.call()

## A boss's first appearance: the game freezes on a page of manga panels - the boss, its name,
## Kael's eyes - then snaps back into the fight. Shown once per boss.
func boss_card(b: Node) -> void:
	boss = b
	var key := "card_" + String(b.kind)
	if Game.flags.has(key):
		return
	Game.flags[key] = true
	card_boss = b
	card_t = 0.0
	get_tree().paused = true
	Sfx.play("heavy")

var speed_t := 0.0
## manga focus lines rushing in from the screen edges
func speedlines(d: float) -> void:
	speed_t = maxf(speed_t, d)

func _draw_speedlines() -> void:
	var k := clampf(speed_t / 0.25, 0.0, 1.0)
	var rr := RandomNumberGenerator.new()
	rr.seed = int(t * 30.0)
	var c := Vector2(240, 135)
	for i in 70:
		var a := rr.randf() * TAU
		var r0 := rr.randf_range(150.0, 230.0) - k * 40.0
		var d := Vector2.from_angle(a)
		var col := Color(1, 1, 1, 0.55 * k) if i % 3 else Color(0, 0, 0, 0.7 * k)
		bars.draw_line(c + d * Vector2(r0 * 1.5, r0), c + d * Vector2(400, 300), col, 1.0 if i % 4 else 2.0)

func victory(title: String) -> void:
	big_text("GREAT ENEMY FELLED", title, Color("e6c14a"), 6.0, "felled")
	Sfx.play("felled")
	Engine.time_scale = 0.3
	get_tree().create_timer(1.5, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func big_text(s: String, sub: String, col: Color, dur := 4.0, style := "lit") -> void:
	banner_t = 0.0
	big = s
	big_sub = sub
	big_col = col
	big_t = 0.0
	big_dur = dur
	big_style = style
	var mark := s
	get_tree().create_timer(dur, true, false, true).timeout.connect(func(): if not died and big == mark: big = "")

func death() -> void:
	banner_t = 0.0
	hint_t = 0.0
	died = true
	boss = null
	big = "YOU DIED"
	big_col = Color(0.62, 0.06, 0.06)
	if main and main.wander:
		big_sub = "The road goes on"
		big_t = 0.0; big_dur = 99.0; big_style = "died"
		Sfx.play("you_died")
		return
	var lost := Game.gold
	big_sub = ("%d souls lie where you fell" % lost) if lost > 0 else ""
	if not Game.stain.is_empty() and lost > 0:
		big_sub += "  ·  the older stain is lost"
	big_t = 0.0
	big_dur = 99.0
	big_style = "died"
	Sfx.play("you_died")

func revived() -> void:
	died = false
	big = ""
	toast("YOU AWAKEN AT THE BONFIRE")

func _draw_big() -> void:
	var ba := clampf(big_t / (2.2 if big_style == "died" else 0.8), 0.0, 1.0)
	if big_style != "died" and big_t > big_dur - 1.0:
		ba = minf(ba, clampf(big_dur - big_t, 0.0, 1.0))
	if big_style == "died":
		bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, 0.35 * ba))
	# death keeps the full-screen centre card; every other announcement is a slim band low on the screen,
	# sized to fit the screen, so it never sits on top of Kael or the fight
	var dead := big == "YOU DIED"
	var cy := 135.0 if dead else 196.0
	var rows := 30 if dead else 16
	for i in rows:
		var y := cy - rows + i * 2.0
		var k := 1.0 - absf(i - rows * 0.5) / (rows * 0.5)
		bars.draw_rect(Rect2(-Game.PX, y, Game.VW, 2), Color(0, 0, 0, (0.75 if dead else 0.5) * k * ba))
	var f: Font = Game.font_serif
	var sz := 30 if dead else 16
	var sc := 1.0 + (minf(big_t, 6.0) * 0.012 if dead else 0.0)
	var w := f.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var maxw := 400.0 if dead else 340.0
	if w * sc > maxw:
		sz = maxi(8, int(sz * maxw / (w * sc)))
		w = f.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	bars.draw_set_transform(Vector2(240, cy + sz * 0.34), 0.0, Vector2(sc, sc))
	var col := Color(big_col.r, big_col.g, big_col.b, ba)
	if not dead:
		# soft glow behind the letters
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			bars.draw_string(f, Vector2(-w / 2.0, 0) + o, big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(big_col.r, big_col.g * 0.7, 0.1, 0.22 * ba))
	bars.draw_string(f, Vector2(-w / 2.0, 0), big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	bars.draw_set_transform(Vector2.ZERO)
	if big_sub != "":
		var sa := clampf((big_t - 1.0) * 1.5, 0.0, 1.0) * ba
		_txt(big_sub, Vector2(240 - _w(big_sub) / 2.0, cy + (27.0 if dead else 15.0)), Color(0.78, 0.7, 0.58, sa))
	if big_style == "died" and big_t > 3.2 and fmod(t, 1.2) < 0.8:
		var h := "Press E to rise again" if not TouchUI.active else "Tap to rise again"
		_txt(h, Vector2(240 - _w(h) / 2.0, 230), Color(0.6, 0.52, 0.42))

# ---------------------------------------------------------------- bonfire menu
func open_fire(b: Node) -> void:
	fire = b
	fire_mode = "main"
	fire_sel = 0
	fire_t = 0.0
	big_text("BONFIRE", b.title, Color("f0c070"), 2.0, "lit")

func _fire_items() -> Array:
	match fire_mode:
		"level":
			return ["vig", "endu", "strn", "back"]
		"travel":
			return fire_ids + ["back"]
	var m := ["level", "reinforce", "travel"]
	if Game.count("ashen") > 0:
		m.append("ashen")
	m.append("leave")
	return m

func _fire_input() -> void:
	if fire_t < 0.3:
		return
	var items := _fire_items()
	if Input.is_action_just_pressed("up"):
		fire_sel = (fire_sel + items.size() - 1) % items.size(); Sfx.play("ui")
	if Input.is_action_just_pressed("down"):
		fire_sel = (fire_sel + 1) % items.size(); Sfx.play("ui")
	if Input.is_action_just_pressed("pause"):
		if fire_mode == "main":
			_close_fire()
		else:
			fire_mode = "main"; fire_sel = 0; Sfx.play("ui")
		return
	if not (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("attack")):
		return
	var k: String = items[fire_sel]
	match k:
		"level":
			fire_mode = "level"; fire_sel = 0; Sfx.play("ui")
		"travel":
			fire_ids = []
			for id in main.fires:
				if main.fires[id].lit:
					fire_ids.append(id)
			fire_mode = "travel"; fire_sel = 0; Sfx.play("ui")
		"leave":
			_close_fire()
		"reinforce":
			var c := Game.reinforce_cost()
			if c.is_empty():
				Sfx.play("deny"); toast("ALREADY AT +6")
			elif Game.reinforce():
				Sfx.play("level_up")
				main.sparks(main.player.global_position + Vector2(0, -14), 18)
				toast("%s REINFORCED TO +%d" % [Game.W().name.to_upper(), Game.wl()])
			else:
				Sfx.play("deny")
				toast("NEED %d %s AND %d SOULS" % [c[1], Game.ITEMS[c[0]].name.to_upper(), c[2]])
		"ashen":
			Game.take_item("ashen")
			Game.estus_max = mini(15, Game.estus_max + 1)
			Game.potions = Game.estus_max
			Sfx.play("kindle")
			toast("THE FLAME GROWS · ESTUS %d" % Game.estus_max)
		"back":
			fire_mode = "main"; fire_sel = 0; Sfx.play("ui")
		"vig", "endu", "strn":
			if Game.buy_level(k):
				Sfx.play("level_up")
				main.heal_fx(main.player.global_position)
			else:
				Sfx.play("deny")
				toast("NOT ENOUGH SOULS")
		_:
			if k != fire.id:
				Sfx.play("travel")
				main.travel_to(k)
				_close_fire()

func _close_fire() -> void:
	fire = null
	Sfx.play("ui")

func _draw_fire() -> void:
	var a := clampf(fire_t * 3.0, 0.0, 1.0)
	var r := Rect2(16, 70, 170, 150)
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.05, 0.02, 0.0, 0.25 * a))
	bars.draw_rect(r, Color(0.03, 0.02, 0.02, 0.9 * a))
	Puppet.box(bars, r, Color(0.55, 0.38, 0.18, a))
	Puppet.box(bars, r.grow(-3), Color(0.3, 0.18, 0.08, a * 0.8))
	_txt(fire.title.to_upper(), Vector2(26, 88), Color(0.95, 0.78, 0.45, a), Game.font_h, 14)
	bars.draw_line(Vector2(26, 93), Vector2(176, 93), Color(0.55, 0.38, 0.18, a), 1.0)
	var items := _fire_items()
	var labels := {"level": "Level Up", "reinforce": "Reinforce", "ashen": "Offer Ashen Heart", "travel": "Travel", "leave": "Leave", "back": "Back",
		"vig": "Vigor", "endu": "Endurance", "strn": "Strength"}
	var y := 110.0
	var first := 0
	if fire_mode == "travel" and items.size() > 9:
		first = clampi(fire_sel - 4, 0, items.size() - 9)
		if first > 0:
			_txt("^", Vector2(170, 104), Color(0.6, 0.5, 0.4))
		if first + 9 < items.size():
			_txt("v", Vector2(170, 212), Color(0.6, 0.5, 0.4))
	taps.clear()
	for i in range(first, items.size()):
		var k: String = items[i]
		var on := i == fire_sel
		taps.append([Rect2(18, y - 10, 166, 15.0 if fire_mode != "travel" else 11.0), i])
		var lab: String = labels.get(k, "")
		if lab == "" and main.fires.has(k):
			lab = main.fires[k].title + ("  (here)" if k == fire.id else "")
		var c := Color("f3e6c0") if on else Color("8a7a6a")
		if on:
			bars.draw_rect(Rect2(24, y - 6, 3, 3), Color("e0602a"))
		_txt(lab, Vector2(32, y), c, Game.font_m, 9)
		match k:
			"vig": _txt("%d   HP %d" % [Game.vig, int(Game.mhp)], Vector2(112, y), c)
			"endu": _txt("%d   ST %d" % [Game.endu, int(Game.mst)], Vector2(112, y), c)
			"strn": _txt("%d   x%.2f" % [Game.strn, Game.dmg_mult()], Vector2(112, y), c)
			"reinforce":
				var rc := Game.reinforce_cost()
				_txt("+%d" % Game.wl() if rc.is_empty() else "+%d > +%d" % [Game.wl(), Game.wl() + 1], Vector2(112, y), c)
		y += 15.0 if fire_mode != "travel" else 11.0
		if y > 212.0:
			break
	if fire_mode == "level":
		var cost := Game.xp_next()
		var ok := Game.gold >= cost
		_txt("SOUL LEVEL  %d" % Game.lv, Vector2(26, 180), Color("e9dcbd"))
		_txt("SOULS HELD  %d" % Game.gold, Vector2(26, 192), Color("d8eef8"))
		_txt("REQUIRED    %d" % cost, Vector2(26, 204), Color("9ad08a") if ok else Color("d06a5a"))
	else:
		_txt("Estus refilled · The dead have risen", Vector2(26, 212), Color(0.6, 0.52, 0.42, a))
	_txt("W/S select · E confirm · ESC back", Vector2(26, 232), Color(0.5, 0.42, 0.34, a))

# ---------------------------------------------------------------- equipment & merchant
func open_inv() -> void:
	inv_ui.open()

func open_shop() -> void:
	menu = "shop"
	shop_items = []
	SHOP = {}
	var folk := preload("res://scripts/cast.gd").people(main.zone_at(main.player.global_position) if main and main.player else "town")
	for own in [true, false]:
		for k in Game.WORDER:
			var W: Dictionary = Game.WEAPONS[k]
			if W.has("price") and W.has("zone") == own and (not own or W.zone == folk): SHOP[k] = int(W.price)
	for k in SHOP:
		if not k in Game.weapons:
			shop_items.append(k)
	if Game.shards_bought < 2:
		shop_items.append("shard")
	for id in ["herb", "bread", "ember", "stoneskin", "ring_wind", "ring_greed"]:
		if Game.ITEMS[id].cat == "ring" and (Game.count(id) > 0 or id in Game.rings):
			continue
		shop_items.append(id)
	shop_items.append("leave")
	menu_sel = 0
	menu_t = 0.0
	Sfx.play("ui")

# ---------------------------------------------------------------- the Coliseum: pick a man, put down a stake
const AR_DIFF := [["EASY", Color("8ac070")], ["HARD", Color("7ab0e0")], ["BRUTAL", Color("e06050")], ["DEADLY", Color("ffb040")]]
var ar_stake := 0
var ar_faces: Array = []

## Kael is on the racing ground: the race draws its own panel.
func racing() -> bool:
	return main != null and main.mine != null and main.mine.has_method("draw_hud")

const RC_ROW := [Rect2(62, 72, 172, 42), Rect2(62, 118, 172, 42), Rect2(62, 164, 172, 42)]
const RC_GO := Rect2(270, 194, 118, 18)
var rc_z := "town"
var rc_pic: Texture2D = null
var rc_h: Array = []

func open_race(z: String) -> void:
	menu = "race"
	menu_sel = 0
	menu_t = 0.0
	rc_z = z
	rc_pic = load("res://assets/race/%s_in.webp" % z)
	if rc_h.is_empty():
		for i in [2, 1, 3]: rc_h.append(load("res://assets/race/h%d.png" % i))
	Sfx.play("ui")

func _rc_input() -> void:
	if menu_t < 0.25: return
	var Rc = preload("res://scripts/race.gd")
	var go := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm")
	var o := menu_sel
	if Input.is_action_just_pressed("up"): menu_sel = (menu_sel + 2) % 3
	if Input.is_action_just_pressed("down"): menu_sel = (menu_sel + 1) % 3
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if not has_meta("ar_m"):
			set_meta("ar_m", true)
			var m := TouchUI.at(bars)
			for i in 3:
				if RC_ROW[i].has_point(m): menu_sel = i
			if RC_GO.grow(3).has_point(m): go = true
	elif has_meta("ar_m"): remove_meta("ar_m")
	if menu_sel != o:
		Sfx.play("ui")
		return
	if Input.is_action_just_pressed("pause"):
		menu = ""
		menu_t = -1.0
		Sfx.play("ui")
		return
	if not go: return
	if Rc.left() > 0 and Game.gold < int(Rc.CUPS[menu_sel].fee):
		Sfx.play("deny")
		toast("YOU CANNOT PAY THE ENTRY FEE")
		return
	menu = ""
	menu_t = -1.0
	Sfx.play("whinny")
	main.enter_race(rc_z, menu_sel)

func _draw_race_menu() -> void:
	var Rc = preload("res://scripts/race.gd")
	var a := clampf(menu_t * 4.0, 0.0, 1.0)
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.01, 0.02, 0.6 * a))
	var r := Rect2(50, 26, 380, 198)
	bars.draw_rect(r, Color(0.045, 0.035, 0.035, 0.96))
	Puppet.box(bars, r, Color(0.6, 0.42, 0.2))
	Puppet.box(bars, r.grow(-3), Color(0.4, 0.14, 0.1, 0.9) if rc_z == "town" else Color(0.14, 0.22, 0.45, 0.9))
	_txt(Rc.PLACE[rc_z], Vector2(62, 46), Color(0.96, 0.78, 0.45), Game.font_h, 14)
	var left: int = Rc.left()
	var ls := "PURSES TODAY  %d / %d" % [left, Rc.DAY_MAX]
	_txt(ls, Vector2(418 - _w(ls), 40), Color("9ad08a") if left > 0 else Color("d06a5a"))
	var gs := "SOULS  %d" % Game.gold
	_txt(gs, Vector2(418 - _w(gs), 51), Color("d8eef8"))
	bars.draw_line(Vector2(62, 58), Vector2(418, 58), Color(0.6, 0.42, 0.2), 1.0)
	_txt("CHOOSE YOUR RACE", Vector2(62, 68), Color(0.6, 0.5, 0.4))
	var bk: Dictionary = Game.flags.get("race", {})
	for i in 3:
		var C: Dictionary = Rc.CUPS[i]
		var q: Rect2 = RC_ROW[i]
		var on := i == menu_sel
		bars.draw_rect(q, Color(0.36, 0.2, 0.1, 0.5) if on else Color(0.09, 0.065, 0.07, 0.9))
		Puppet.box(bars, q, C.col if on else Color(0.3, 0.22, 0.16))
		var f := int(menu_t * 13.0) % 6 if on else 0
		bars.draw_texture_rect_region(rc_h[i], Rect2(q.position + Vector2(1, 3), Vector2(46, 38)), Rect2(f * 72 + 3, 122 if on else 2, 66, 56))
		_txt(C.name, q.position + Vector2(52, 14), Color("f3e6c0") if on else Color("9a8a74"))
		_txt("%d laps  ·  entry %d" % [C.laps, C.fee], q.position + Vector2(52, 25), Color("b8a888") if on else Color("7a6c5a"))
		_txt("1st  %d souls" % C.win[0], q.position + Vector2(52, 36), C.col if on else Color("7a6c5a"))
		var wn := int((bk.get("wins", {}) as Dictionary).get("%s_%d" % [rc_z, i], 0))
		if wn > 0: _txt("%dW" % wn, Vector2(q.end.x - _w("%dW" % wn) - 5, q.position.y + 14), Color("8ab07a"))
	# the course itself
	var pr := Rect2(244, 66, 174, 90)
	bars.draw_texture_rect(rc_pic, pr, false)
	Puppet.box(bars, pr, Color(0.6, 0.42, 0.2))
	var S: Dictionary = Rc.CUPS[menu_sel]
	_ctxt(S.sub, 331, 167, Color("c8b898"))
	_ctxt("Prizes   %d  /  %d  /  %d" % S.win if left > 0 else "No purse until dawn: ride for honour", 331, 178, Color("e8c060") if left > 0 else Color("a08a78"))
	var bt := float((bk.get("best", {}) as Dictionary).get("%s_%d" % [rc_z, menu_sel], 0.0))
	_ctxt("Your best   " + Rc.clk(bt) if bt > 0.0 else "Nine riders at the line", 331, 188, Color("8a9ab0"))
	var ok: bool = left <= 0 or Game.gold >= int(S.fee)
	var gp := 0.5 + 0.5 * sin(t * 5.0)
	bars.draw_rect(RC_GO, Color(0.42 + 0.14 * gp, 0.1, 0.08) if ok else Color(0.14, 0.12, 0.12))
	Puppet.box(bars, RC_GO, Color("e8b050") if ok else Color(0.35, 0.3, 0.28))
	_ctxt("TO THE LINE" if ok else "NOT ENOUGH SOULS", 329, 207, Color("fff0d0") if ok else Color("8a7a6a"), Game.font_m, 9)
	_ctxt("W/S race   ·   E ride   ·   ESC leave" if not TouchUI.active else "Tap a race, then TO THE LINE", 240, 220, Color(0.55, 0.46, 0.36))

func open_arena() -> void:
	menu = "arena"
	menu_sel = 0
	menu_t = 0.0
	ar_stake = 0
	if ar_faces.is_empty():
		for i in 4:
			ar_faces.append(load("res://assets/arena/glad_%d.png" % i))
	Sfx.play("ui")

func _ar_rects() -> Dictionary:
	return {"rows": [Rect2(62, 72, 162, 32), Rect2(62, 106, 162, 32), Rect2(62, 140, 162, 32), Rect2(62, 174, 162, 32)],
		"less": Rect2(238, 158, 18, 16), "more": Rect2(394, 158, 18, 16), "go": Rect2(268, 192, 114, 18)}

func _ar_input() -> void:
	if menu_t < 0.25:
		return
	var opts: Array = main.arena_stakes(menu_sel)
	var go := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm")
	var o := menu_sel
	if Input.is_action_just_pressed("up"): menu_sel = (menu_sel + 3) % 4
	if Input.is_action_just_pressed("down"): menu_sel = (menu_sel + 1) % 4
	var ds := int(Input.is_action_just_pressed("right")) - int(Input.is_action_just_pressed("left"))
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if not has_meta("ar_m"):
			set_meta("ar_m", true)
			var m := TouchUI.at(bars)
			var R := _ar_rects()
			for i in 4:
				if R.rows[i].has_point(m): menu_sel = i
			if R.less.grow(5).has_point(m): ds = -1
			if R.more.grow(5).has_point(m): ds = 1
			if R.go.grow(3).has_point(m): go = true
	elif has_meta("ar_m"):
		remove_meta("ar_m")
	if menu_sel != o:
		ar_stake = 0
		Sfx.play("ui")
		return
	if ds != 0 and opts.size() > 1:
		ar_stake = posmod(ar_stake + ds, opts.size())
		Sfx.play("ui")
	if Input.is_action_just_pressed("pause"):
		menu = ""
		menu_t = -1.0
		Sfx.play("ui")
		return
	if not go:
		return
	if main.arena_left() <= 0:
		Sfx.play("deny")
		toast("BOTH BOUTS ARE FOUGHT - RETURN AT DAWN")
	elif opts.is_empty():
		Sfx.play("deny")
		toast("YOU HAVE NOTHING WORTH THIS MAN'S TIME")
	else:
		menu = ""
		Sfx.play("war_horn")
		main.enter_arena(menu_sel, opts[clampi(ar_stake, 0, opts.size() - 1)])

func _draw_arena_menu() -> void:
	var a := clampf(menu_t * 4.0, 0.0, 1.0)
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.01, 0.02, 0.6 * a))
	var r := Rect2(50, 26, 380, 214)
	bars.draw_rect(r, Color(0.045, 0.03, 0.035, 0.96))
	Puppet.box(bars, r, Color(0.6, 0.42, 0.2))
	Puppet.box(bars, r.grow(-3), Color(0.36, 0.12, 0.1, 0.9))
	_txt("THE COLISEUM OF BLOOD", Vector2(62, 46), Color(0.96, 0.78, 0.45), Game.font_h, 14)
	var left: int = main.arena_left()
	var ls := "BOUTS TODAY  %d / %d" % [left, main.AR_BOUTS]
	_txt(ls, Vector2(418 - _w(ls), 40), Color("9ad08a") if left > 0 else Color("d06a5a"))
	var gs := "SOULS  %d" % Game.gold
	_txt(gs, Vector2(418 - _w(gs), 51), Color("d8eef8"))
	bars.draw_line(Vector2(62, 58), Vector2(418, 58), Color(0.6, 0.42, 0.2), 1.0)
	_txt("CHOOSE YOUR OPPONENT", Vector2(62, 68), Color(0.6, 0.5, 0.4))
	var Gl = preload("res://scripts/gladiator.gd")
	var R := _ar_rects()
	var wins: Dictionary = Game.flags.get("arena_w", {})
	for i in 4:
		var q: Rect2 = R.rows[i]
		var on := i == menu_sel
		var dc: Color = AR_DIFF[i][1]
		bars.draw_rect(q, Color(0.36, 0.2, 0.1, 0.5) if on else Color(0.09, 0.065, 0.07, 0.9))
		Puppet.box(bars, q, dc if on else Color(0.3, 0.22, 0.16))
		var fr := int(menu_t * 7.0) % 4 + 2 if on else 0
		bars.draw_texture_rect_region(ar_faces[i], Rect2(q.position + Vector2(2, 1), Vector2(32, 30)), Rect2((fr if fr != 2 else 4) * 40 + 4, 6, 32, 30))
		var nm: String = Gl.TIERS[i].name
		_txt(nm if _w(nm) < 122 else nm.split(" of ")[0].split(" the ")[0], q.position + Vector2(38, 12), Color("f3e6c0") if on else Color("9a8a74"))
		_txt(AR_DIFF[i][0], q.position + Vector2(38, 25), dc)
		var od := "x%s" % str(1.0 + main.AR_ODDS[i])
		_txt(od, Vector2(q.end.x - _w(od) - 5, q.position.y + 25), Color("e8c060"))
		if wins.has(str(i)):
			_txt("%dW" % int(wins[str(i)]), Vector2(q.end.x - _w("%dW" % int(wins[str(i)])) - 5, q.position.y + 12), Color("7a9a6a"))
	# ---- the man, large, and the wager
	var T: Dictionary = Gl.TIERS[menu_sel]
	bars.draw_rect(Rect2(232, 64, 58, 78), Color(0.1, 0.06, 0.06, 0.9))
	Puppet.box(bars, Rect2(232, 64, 58, 78), Color(0.45, 0.3, 0.15))
	bars.draw_texture_rect_region(ar_faces[menu_sel], Rect2(234, 66, 54, 74), Rect2((int(menu_t * 1.8) % 2) * 40 + 5, 6, 30, 42))
	var ln := _wrap(T.sub, 118)
	for j in ln.size():
		_txt(ln[j], Vector2(298, 74 + j * 10), Color("b8a888"))
	_stat_bar(298, 104, "HEALTH", float(T.hits) / 58.0, Color("c03a34"))
	_stat_bar(298, 116, "DAMAGE", float(T.dmg) / 0.25, Color("e08a3a"))
	_stat_bar(298, 128, "SPEED", (1.3 - float(T.pace)) / 0.55, Color("e0c860"))
	_stat_bar(298, 140, "MOVES", float((T.pool as Array).size() + (T.late as Array).size()) / 12.0, Color("8ab0e0"))
	var opts: Array = main.arena_stakes(menu_sel)
	_txt("YOUR STAKE", Vector2(238, 154), Color(0.6, 0.5, 0.4))
	bars.draw_rect(Rect2(258, 158, 134, 16), Color(0.09, 0.065, 0.07, 0.95))
	Puppet.box(bars, Rect2(258, 158, 134, 16), Color(0.45, 0.3, 0.15))
	for b in [["less", "<"], ["more", ">"]]:
		bars.draw_rect(R[b[0]], Color(0.2, 0.12, 0.08))
		Puppet.box(bars, R[b[0]], Color(0.6, 0.42, 0.2))
		_txt(b[1], R[b[0]].position + Vector2(6, 11), Color("f3e6c0"))
	if opts.is_empty():
		_txt("Nothing to wager", Vector2(325 - _w("Nothing to wager") / 2.0, 169), Color("d06a5a"))
		var nd := "Bring at least %d souls" % int(main.AR_STAKES[menu_sel][0])
		_txt(nd, Vector2(325 - _w(nd) / 2.0, 186), Color("8a7a6a"))
	else:
		var sk: Dictionary = opts[clampi(ar_stake, 0, opts.size() - 1)]
		var lab: String = "%d souls" % int(sk.gold) if sk.has("gold") else str(Game.ITEMS[sk.id].name)
		var x := 325.0 - _w(lab) / 2.0
		if sk.has("id"):
			ItemArt.draw(bars, sk.id, Vector2(x - 12, 159), 14.0)
			x += 6.0
		_txt(lab, Vector2(x, 169), Color("f3e6c0"))
		var wn := "WIN  +%d souls" % main.arena_prize(menu_sel, sk)
		_txt(wn, Vector2(325 - _w(wn) / 2.0, 186), Color("9ad08a"))
	var ok: bool = left > 0 and not opts.is_empty()
	var gp := 0.5 + 0.5 * sin(t * 5.0)
	bars.draw_rect(R.go, Color(0.42 + 0.14 * gp, 0.08, 0.08) if ok else Color(0.14, 0.12, 0.12))
	Puppet.box(bars, R.go, Color("e8b050") if ok else Color(0.35, 0.3, 0.28))
	var gt := "FIGHT" if left > 0 else "CLOSED UNTIL DAWN"
	_txt(gt, Vector2(325 - _w(gt, Game.font_m, 9) / 2.0, 205), Color("fff0d0") if ok else Color("8a7a6a"), Game.font_m, 9)
	var help := "W/S opponent · A/D stake · E fight · ESC leave" if not TouchUI.active else "Tap an opponent, set your stake, tap FIGHT"
	_txt(help, Vector2(240 - _w(help) / 2.0, 232), Color(0.55, 0.46, 0.36))

func _menu_items() -> Array:
	return Game.WORDER if menu == "inv" else shop_items

func _shard_cost() -> int:
	return 900 + Game.shards_bought * 700

func _menu_input() -> void:
	if menu == "book":
		main.wander.input(self)
		return
	if menu == "race":
		_rc_input()
		return
	if menu == "arena":
		_ar_input()
		return
	if menu_t < 0.25:
		return
	var items := _menu_items()
	if Input.is_action_just_pressed("up"):
		menu_sel = (menu_sel + items.size() - 1) % items.size(); Sfx.play("ui")
	if Input.is_action_just_pressed("down"):
		menu_sel = (menu_sel + 1) % items.size(); Sfx.play("ui")
	if Input.is_action_just_pressed("pause"):
		menu = ""
		menu_t = -1.0
		Sfx.play("ui")
		return
	if not (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("attack")):
		return
	var k: String = items[menu_sel]
	if menu == "inv":
		if k in Game.weapons:
			Game.weapon = k
			Sfx.play("equip")
			toast(Game.W().name.to_upper() + " EQUIPPED")
		else:
			Sfx.play("deny")
		return
	if k == "leave":
		menu = ""
		Sfx.play("ui")
		return
	var cost: int = _shard_cost() if k == "shard" else (SHOP[k] if SHOP.has(k) else int(Game.ITEMS[k].price))
	if Game.gold < cost:
		Sfx.play("deny")
		toast("NOT ENOUGH SOULS")
		return
	Game.gold -= cost
	Sfx.play("buy")
	if Game.ITEMS.has(k):
		Game.add_item(k)
		toast(Game.ITEMS[k].name.to_upper() + " BOUGHT")
		var keep := menu_sel
		open_shop()
		menu_sel = mini(keep, shop_items.size() - 1)
		return
	if k == "shard":
		Game.shards_bought += 1
		Game.estus_max = mini(12, Game.estus_max + 1)
		Game.potions += 1
		toast("ESTUS FLASKS  %d" % Game.estus_max)
	else:
		Game.weapons.append(k)
		Game.weapon = k
		toast(Game.WEAPONS[k].name.to_upper() + " BOUGHT · EQUIPPED")
	open_shop()

func _stat_bar(x: float, y: float, lab: String, v: float, c: Color) -> void:
	_txt(lab, Vector2(x, y), Color("a89a80"))
	bars.draw_rect(Rect2(x + 44, y - 6, 70, 5), Color(0.1, 0.08, 0.08))
	bars.draw_rect(Rect2(x + 44, y - 6, 70 * clampf(v, 0.0, 1.0), 5), c)

func _draw_menu() -> void:
	if menu == "book":
		main.wander.draw_book(self)
		return
	if menu == "race":
		_draw_race_menu()
		return
	if menu == "arena":
		_draw_arena_menu()
		return
	var a := clampf(menu_t * 4.0, 0.0, 1.0)
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.01, 0.02, 0.55 * a))
	var r := Rect2(60, 40, 360, 190)
	bars.draw_rect(r, Color(0.04, 0.03, 0.03, 0.94))
	Puppet.box(bars, r, Color(0.55, 0.38, 0.18))
	Puppet.box(bars, r.grow(-3), Color(0.3, 0.18, 0.08, 0.8))
	var title := "EQUIPMENT" if menu == "inv" else "WANDERING MERCHANT"
	_txt(title, Vector2(72, 58), Color(0.95, 0.78, 0.45), Game.font_h, 14)
	_txt("SOULS  %d" % Game.gold, Vector2(408 - _w("SOULS  %d" % Game.gold), 58), Color("d8eef8"))
	bars.draw_line(Vector2(72, 63), Vector2(408, 63), Color(0.55, 0.38, 0.18), 1.0)
	var items := _menu_items()
	var y := 80.0
	var first := 0
	var last := items.size()
	if items.size() > 9:
		first = clampi(menu_sel - 4, 0, items.size() - 9)
		last = first + 9
		if first > 0: _txt("^", Vector2(210, 72), Color(0.6, 0.5, 0.4))
		if last < items.size(): _txt("v", Vector2(210, 218), Color(0.6, 0.5, 0.4))
	taps.clear()
	for i in range(first, last):
		var k: String = items[i]
		var on := i == menu_sel
		taps.append([Rect2(64, y - 11, 170, 15), i])
		var owned := menu == "inv" and k in Game.weapons
		var lab: String
		if k == "leave":
			lab = "Leave"
		elif k == "shard":
			lab = "Estus Shard"
		elif Game.ITEMS.has(k):
			lab = Game.ITEMS[k].name
		elif menu == "inv" and not owned:
			lab = "- unknown -"
		else:
			lab = Game.WEAPONS[k].name
		var c := Color("f3e6c0") if on else (Color("8a7a6a") if (owned or menu == "shop") else Color("4a4038"))
		if on:
			bars.draw_rect(Rect2(70, y - 13, 150, 20), Color(0.5, 0.3, 0.12, 0.25))
		if k in Game.WEAPONS and (owned or menu == "shop"):
			WeaponArt.icon(bars, k, Vector2(72, y - 14))
		elif k == "shard":
			Puppet.disc(bars, Vector2(82, y - 4), 5, Color("e8a030"))
		elif Game.ITEMS.has(k):
			ItemArt.draw(bars, k, Vector2(73, y - 13), 16.0)
		_txt(lab, Vector2(96, y), c, Game.font_m, 9)
		if menu == "inv" and k == Game.weapon:
			_txt("E", Vector2(208, y), Color("e0602a"))
		if menu == "shop" and k != "leave":
			var cost: int = _shard_cost() if k == "shard" else (SHOP[k] if SHOP.has(k) else int(Game.ITEMS[k].price))
			_txt(str(cost), Vector2(214 - _w(str(cost)), y), Color("9ad08a") if Game.gold >= cost else Color("d06a5a"))
		if menu == "inv" and i < 6:
			_txt(str(i + 1), Vector2(62 + 4, y), Color("5a4a3a"))
		y += 22.0 if items.size() <= 7 else 15.0
	# detail pane
	var sel: String = items[menu_sel]
	bars.draw_line(Vector2(230, 72), Vector2(230, 218), Color(0.4, 0.28, 0.14), 1.0)
	if sel in Game.WEAPONS and (menu == "shop" or sel in Game.weapons):
		var W: Dictionary = Game.WEAPONS[sel]
		_txt(W.name.to_upper(), Vector2(242, 84), Color("f3e6c0"), Game.font_m, 10)
		var wd := _wrap(W.desc, 166)
		for j in wd.size(): _txt(wd[j], Vector2(242, 96 + j * 9), Color("a89a80"))
		_stat_bar(242, 136, "DAMAGE", float(W.dmg) / 2.2, Color("d0603a"))
		_stat_bar(242, 150, "SPEED", 0.5 / float(W.spd), Color("e0c060"))
		_stat_bar(242, 164, "REACH", float(W.reach) / 1.5, Color("7ab0d0"))
		_stat_bar(242, 178, "POISE", float(W.poise) / 2.2, Color("a08ad0"))
		_stat_bar(242, 192, "CRIT", float(W.crit) / 0.32, Color("e07090"))
		_stat_bar(242, 206, "STAMINA", float(W.st) / 1.6, Color("6ab070"))
	elif Game.ITEMS.has(sel):
		var it: Dictionary = Game.ITEMS[sel]
		_txt(it.name.to_upper(), Vector2(242, 84), Game.RAR_COL[it.rar], Game.font_m, 10)
		var ln := _wrap(it.desc, 160)
		for j in ln.size():
			_txt(ln[j], Vector2(242, 100 + j * 11), Color("a89a80"))
		_txt("You own: %d" % Game.count(sel), Vector2(242, 100 + ln.size() * 11 + 8), Color("8a7a6a"))
	elif sel == "shard":
		_txt("ESTUS SHARD", Vector2(242, 84), Color("f3e6c0"), Game.font_m, 10)
		for j in [["Fuses with your flask:", 100], ["one more Estus per rest.", 112], ["Flasks now: %d" % Game.estus_max, 130]]:
			_txt(j[0], Vector2(242, j[1]), Color("a89a80"))
	elif menu == "shop":
		var lines := ["\"Coin's no good out here.", "Souls, friend. Souls.\"", "", "The merchant packs up at", "nightfall."]
		for j in lines.size():
			_txt(lines[j], Vector2(242, 90 + j * 12), Color("a89a80"))
	else:
		_txt("Found in chests and sold", Vector2(242, 90), Color("6a5a4a"))
		_txt("by merchants.", Vector2(242, 102), Color("6a5a4a"))
	var help := "W/S select · E equip · 1-6 quick swap · I/ESC close" if menu == "inv" else "W/S select · E buy · ESC leave"
	if TouchUI.active: help = "Tap to look, tap again to take it"
	_txt(help, Vector2(240 - _w(help) / 2.0, 224), Color(0.5, 0.42, 0.34))

## The tracked map marker shown in the world: a pin over the spot, or an arrow at the screen edge.
func _draw_waypoint() -> void:
	if main == null or Game.waypoint < 0 or Game.waypoint >= Game.markers.size() or wmap.visible or inv_ui.visible or main.inside or main.mine:
		return
	var m: Array = Game.markers[Game.waypoint]
	var wp := Vector2(m[0], m[1])
	var cam: Camera2D = main.player.get_node("Cam")
	var sp := wp - cam.get_screen_center_position() + Vector2(240, 135)
	var dist := int(main.player.global_position.distance_to(wp) / 8.0)
	if dist < 3:
		Game.markers.remove_at(Game.waypoint)
		Game.waypoint = -1
		toast("WAYPOINT REACHED")
		Sfx.play("confirm")
		return
	var col: Color = preload("res://scripts/world_map.gd").KCOL[int(m[2])]
	var ds := "%dm" % dist
	if Rect2(12, 12, 456, 220).has_point(sp):
		var bob := sin(t * 3.0) * 2.0
		preload("res://scripts/world_map.gd").marker_icon(bars, sp + Vector2(0, -6 + bob), int(m[2]), true)
		bars.draw_rect(Rect2(sp.x - 1, sp.y - 4 + bob, 2, 6), Color(col.r, col.g, col.b, 0.3))
		_txt(ds, Vector2(sp.x - _w(ds) / 2.0, sp.y - 22 + bob), Color.WHITE)
	else:
		var c := Vector2(240, 135)
		var dir := (sp - c).normalized()
		var k := minf(absf(210.0 / dir.x) if dir.x != 0.0 else 1e9, absf(105.0 / dir.y) if dir.y != 0.0 else 1e9)
		var ep := c + dir * k
		Puppet.poly(bars, PackedVector2Array([ep + dir * 6.0, ep + dir.rotated(2.4) * 5.0, ep + dir.rotated(-2.4) * 5.0]), col)
		_txt(ds, ep - dir * 12.0 - Vector2(_w(ds) / 2.0, -3), Color.WHITE)

func _draw_crosshair() -> void:
	if blocking() or died or main == null or TouchUI.active:
		return
	var q := TouchUI.at(bars)
	var hot := false
	var wm: Vector2 = Game.mouse_world(main.player)
	for e in get_tree().get_nodes_in_group("enemy"):
		if (e.global_position + Vector2(0, -10)).distance_to(wm) < 14.0:
			hot = true
			break
	var c := Color("ff5040") if hot else Color(1.0, 0.95, 0.85)
	var g := 3.0 + (1.0 if hot else 0.0) + sin(t * 6.0) * 0.5
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		bars.draw_line(q + d * g, q + d * (g + 3.0), Color(0, 0, 0, 0.6), 3.0)
		bars.draw_line(q + d * g, q + d * (g + 3.0), c, 1.0)
	bars.draw_rect(Rect2(q - Vector2(0.5, 0.5), Vector2(1, 1)), c)


# ================================================================ dark-gothic HUD (portrait, bars, quest,
# minimap frame, hotbar, system log, side menu) - drawn at the 480x270 pixel grid
var kael_face: Texture2D
var side_menu := false     # the side menu panel is switched off (not wanted)
var menu_click_f := -10
var info := ""          # "" | "char" | "skills" | "quests"
var log_lines: Array = []   # [text, time added]
const GOLD := Color("c9a052")
const GOLD_D := Color("6e5228")
const INK := Color(0.045, 0.032, 0.04, 0.9)
const CREAM := Color("efe2c2")
const MENU_ITEMS := [["Inventory", "inv", "I"], ["Character", "char", ""], ["Skills", "skills", ""], ["Quests", "quests", ""],
	["Map", "map", "M"], ["Journal", "journal", "O"], ["Settings", "opt", "Esc"], ["Save & Exit", "exit", ""]]
const MENU_R := Rect2(404, 102, 72, 13)

func log_add(s: String) -> void:
	if s.strip_edges() == "":
		return
	log_lines.append([s, t])
	if log_lines.size() > 30:
		log_lines.pop_front()

## an ornate frame: ink fill, black rim, gold line, darker inner line, gold corner pieces
func _orn(r: Rect2, a := 1.0, fill := INK) -> void:
	r = Rect2(r.position.round(), r.size.round())
	bars.draw_rect(r, Color(fill.r, fill.g, fill.b, fill.a * a))
	Puppet.box(bars, r.grow(1), Color(0, 0, 0, 0.85 * a))
	Puppet.box(bars, r, Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, a))
	Puppet.box(bars, r.grow(-2), Color(0.25, 0.17, 0.1, 0.7 * a))
	var g := Color(GOLD.r, GOLD.g, GOLD.b, a)
	for c in [r.position, Vector2(r.end.x - 1, r.position.y), Vector2(r.position.x, r.end.y - 1), r.end - Vector2.ONE]:
		var sx := 1.0 if c.x <= r.get_center().x else -1.0
		var sy := 1.0 if c.y <= r.get_center().y else -1.0
		bars.draw_rect(Rect2(c, Vector2(1, 1)), g)
		bars.draw_rect(Rect2(c + Vector2(sx, 0), Vector2(1, 1)), g)
		bars.draw_rect(Rect2(c + Vector2(sx * 2, 0), Vector2(1, 1)), g)
		bars.draw_rect(Rect2(c + Vector2(0, sy), Vector2(1, 1)), g)
		bars.draw_rect(Rect2(c + Vector2(0, sy * 2), Vector2(1, 1)), g)
		bars.draw_rect(Rect2(c + Vector2(sx * 2, sy * 2), Vector2(1, 1)), Color(1, 0.85, 0.5, a))
		bars.draw_rect(Rect2(c + Vector2(sx * 3, sy * 3), Vector2(1, 1)), Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, a))

func _diamond_at(c: Vector2, rr: float, col: Color) -> void:
	Puppet.poly(bars, PackedVector2Array([c + Vector2(0, -rr), c + Vector2(rr, 0), c + Vector2(0, rr), c + Vector2(-rr, 0)]), col)

func _ctxt(s: String, cx: float, y: float, c: Color, f: Font = null, sz := 8) -> void:
	_txt(s, Vector2(roundf(cx - _w(s, f, sz) / 2.0), y), c, f, sz)

## a long bar with a bevel, a darker trough, a ghost of recent damage and the value written on it
func _fancy_bar(r: Rect2, k: float, c: Color, ghost := -1.0, label := "") -> void:
	bars.draw_rect(r.grow(1), Color(0, 0, 0, 0.9))
	Puppet.box(bars, r.grow(2), Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.9))
	bars.draw_rect(r, c.darkened(0.82))
	if ghost > k:
		bars.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(ghost, 0.0, 1.0), r.size.y)), Color(0.95, 0.85, 0.7, 0.85))
	var w := roundf(r.size.x * clampf(k, 0.0, 1.0))
	if w > 0:
		bars.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), c)
		bars.draw_rect(Rect2(r.position, Vector2(w, 1)), c.lightened(0.45))
		bars.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(w, 1)), c.lightened(0.2))
		bars.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 2), Vector2(w, 2)), c.darkened(0.35))
		bars.draw_rect(Rect2(r.position + Vector2(w - 1, 0), Vector2(1, r.size.y)), c.lightened(0.3))
	# a pointed cap on the right end, like a blade
	var e := r.end.x + 1
	Puppet.poly(bars, PackedVector2Array([Vector2(e, r.position.y - 1), Vector2(e + 3, r.get_center().y), Vector2(e, r.end.y + 1)]), Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.95))
	if label != "":
		_ctxt(label, r.get_center().x, r.end.y - 1, CREAM)

func _icon_heart(p: Vector2, col := Color("d8262e")) -> void:
	var rows := [[1, 2, 4, 5], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [1, 2, 3, 4, 5], [2, 3, 4], [3]]
	for y in rows.size():
		for x in rows[y]:
			bars.draw_rect(Rect2(p + Vector2(x, y), Vector2.ONE), col if not (y == 1 and x == 1) else Color(1, 0.75, 0.75))

func _icon_drop(p: Vector2, col := Color("3d8ae0")) -> void:
	var rows := [[2], [2], [1, 2, 3], [0, 1, 2, 3, 4], [0, 1, 2, 3, 4], [1, 2, 3]]
	for y in rows.size():
		for x in rows[y]:
			bars.draw_rect(Rect2(p + Vector2(x, y), Vector2.ONE), col if not (y == 3 and x == 1) else Color(0.8, 0.95, 1.0))

func _draw_status() -> void:
	# portrait
	var pr := Rect2(4, 4, 36, 38)
	_orn(pr, 1.0, Color(0.09, 0.03, 0.04, 1.0))
	if int(Game.flags.get("prologue", 0)) == 1 and portraits.has("pl_king"):
		var kt: Texture2D = portraits["pl_king"]      # the prologue is played as King Stefan XV
		bars.draw_texture_rect(kt, Rect2(pr.position + Vector2(3, 3), Vector2(30, 30)), false)
	elif kael_face:
		bars.draw_texture_rect(kael_face, Rect2(pr.position + Vector2(2, 2), Vector2(32, 34)), false)
	var hk := Game.hp / Game.mhp
	if hk < 0.3:
		bars.draw_rect(pr.grow(-2), Color(0.8, 0.05, 0.05, 0.25 + 0.15 * sin(t * 8.0)))
	_orn(pr, 1.0, Color(0, 0, 0, 0))
	# level tab
	var lv := Rect2(44, 4, 36, 11)
	_orn(lv, 1.0)
	var lvk := clampf(float(Game.gold) / Game.xp_next(), 0.0, 1.0)
	bars.draw_rect(Rect2(lv.position.x + 2, lv.end.y - 2, (lv.size.x - 4) * lvk, 1), Color(0.95, 0.8, 0.35) if lvk < 1.0 else Color(0.6 + 0.4 * sin(t * 5.0), 0.95, 1.0))
	_ctxt("Lv. %d" % Game.lv, lv.get_center().x, lv.end.y - 3, CREAM)
	# souls
	Puppet.disc(bars, Vector2(87, 10), 3, Color(0.35, 0.75, 1.0, 0.45))
	Puppet.disc(bars, Vector2(87, 10), 2, Color(0.85, 0.97, 1.0))
	_txt(str(Game.gold), Vector2(92, 13), Color("d8eef8"))
	# health
	var hc := Color("b81c26") if hk > 0.3 else Color(0.85 + 0.15 * sin(t * 10.0), 0.1, 0.12)
	_icon_heart(Vector2(44, 20))
	_fancy_bar(Rect2(54, 19, 86, 8), hk, hc, shown_hp / Game.mhp, "%d / %d" % [int(Game.hp), int(Game.mhp)])
	# stamina
	_icon_drop(Vector2(45, 30))
	_fancy_bar(Rect2(54, 30, 70, 7), Game.st / Game.mst, Color("2f6fc0"), -1.0, "%d / %d" % [int(Game.st), int(Game.mst)])
	# fury (weapon art): a thin ember line under the bars
	var fready := Game.fury >= 50.0
	var fcol := Color(1.0, 0.55 + 0.25 * sin(t * 7.0), 0.15) if fready else Color("b85a18")
	bars.draw_rect(Rect2(54, 40, 60, 2), Color(0, 0, 0, 0.8))
	bars.draw_rect(Rect2(54, 40, 60.0 * Game.fury / 100.0, 2), fcol)
	bars.draw_rect(Rect2(84, 39, 1, 4), Color(0.95, 0.9, 0.75, 0.8))
	if fready:
		_txt("C", Vector2(117, 44), fcol)

var quest_end := 82.0        # where the panel ends: the outposts panel hangs below it
func _draw_quest() -> void:
	var q := Game.quest_text()
	var obj: String = q[1]
	if main and main.guide and main.mine == null and main.inside == null:
		var tgt: Vector2 = main.guide.goal()
		if tgt != Vector2.INF and _wrap("- " + obj + "  (00.0km)", 98).size() <= 3: obj += "  (%s)" % main.guide.dist_txt(main.world_pos().distance_to(tgt))
	var ls := _wrap("- " + obj, 98)
	if ls.size() > 3:
		ls = ls.slice(0, 3)
	var r := Rect2(4, 48, 114, 16 + ls.size() * 9)
	quest_end = r.end.y
	_orn(r, 0.92)
	if main and main.guide and main.guide.flash > 0.0:
		var fl: float = minf(1.0, main.guide.flash) * (0.55 + 0.45 * sin(t * 7.0))
		Puppet.box(bars, r.grow(2), Color(1.0, 0.8, 0.35, fl * 0.8))
		bars.draw_rect(r, Color(1.0, 0.75, 0.3, fl * 0.14))
	_diamond_at(Vector2(11, 55), 3.5, GOLD)
	_diamond_at(Vector2(11, 55), 1.5, Color(0.1, 0.06, 0.03))
	var title: String = q[0]
	while _w(title) > 92 and title.length() > 4:
		title = title.substr(0, title.length() - 2)
	_txt(title if title == q[0] else title + "…", Vector2(17, 58), Color("e8c060"))
	_txt(">", Vector2(r.end.x - 7, 58), GOLD)
	for i in ls.size():
		_txt(("" if i == 0 else "  ") + ls[i], Vector2(10, 68 + i * 9), CREAM)

func _draw_minimap_frame() -> void:
	var mc := MM.get_center()
	var mr := MM.size.x / 2.0
	# a gold ring with a dark band, studs on the diagonals and lettered compass tabs
	bars.draw_arc(mc, mr + 1.0, 0, TAU, 64, Color(0, 0, 0, 0.95), 2.0)
	bars.draw_arc(mc, mr + 2.5, 0, TAU, 64, GOLD_D, 1.0)
	bars.draw_arc(mc, mr + 4.0, 0, TAU, 64, Color(0.08, 0.05, 0.04, 0.95), 2.0)
	bars.draw_arc(mc, mr + 5.5, 0, TAU, 64, GOLD, 1.0)
	for i in 4:
		var a := PI / 4.0 + i * PI / 2.0
		var p := (mc + Vector2.from_angle(a) * (mr + 4.0)).round()
		_diamond_at(p, 2.5, GOLD)
		_diamond_at(p, 1.0, Color(0.3, 0.06, 0.06))
	for d in [["N", -PI / 2.0], ["E", 0.0], ["S", PI / 2.0], ["W", PI]]:
		var c2 := (mc + Vector2.from_angle(d[1]) * (mr + 4.0)).round()
		bars.draw_rect(Rect2(c2 - Vector2(4, 4), Vector2(9, 9)), Color(0.05, 0.035, 0.04))
		Puppet.box(bars, Rect2(c2 - Vector2(4, 4), Vector2(9, 9)), GOLD)
		_ctxt(d[0], c2.x + 0.5, c2.y + 3, Color("f0d890"))
	# location plate
	if main:
		var zn: String = main.zone_title()
		var pw := maxf(52.0, _w(zn) + 12.0)
		var px := minf(mc.x, 478.0 - pw / 2.0)
		var plate := Rect2(px - pw / 2.0, MM.end.y + 9, pw, 11)
		if zn != "": _orn(plate, 1.0)
		_ctxt(zn, px, plate.end.y - 3, CREAM)
		var ck := Game.clock() + "  ·  Day %d" % Game.day
		if main.has_method("season_name"):
			ck += "  ·  " + main.season_name()
		_ctxt(ck, minf(mc.x, 477.0 - _w(ck) / 2.0), plate.end.y + 8, Color(0.66, 0.6, 0.5))

func _slot_frame(r: Rect2, hot := false) -> void:
	bars.draw_rect(r, Color(0.07, 0.04, 0.05, 0.95))
	Puppet.box(bars, r, Color("8a1c22") if hot else GOLD_D)
	Puppet.box(bars, r.grow(-1), Color(0.18, 0.1, 0.08, 0.9))
	bars.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 1)), Color(1, 1, 1, 0.06))

func _key_tab(s: String, cx: float, y: float) -> void:
	var w := maxf(9.0, _w(s) + 4.0)
	var r := Rect2(roundf(cx - w / 2.0), y, w, 8)
	bars.draw_rect(r, Color(0.06, 0.04, 0.04, 1.0))
	Puppet.box(bars, r, GOLD_D)
	_ctxt(s, cx, y + 7, Color("f0d890"))

var hb_tex := {}
func _hb(n: String) -> Texture2D:
	if not hb_tex.has(n):
		hb_tex[n] = load("res://assets/ui/hotbar/%s.png" % n)
	return hb_tex[n]

## A number in the slot's corner with a dark backing so it reads over any icon.
func _slot_count(s: String, r: Rect2, col: Color) -> void:
	var w := _w(s)
	var p := Vector2(r.end.x - w - 3, r.end.y - 3)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		_txt(s, p + o, Color(0, 0, 0, 0.9))
	_txt(s, p, col)

func _draw_hotbar(pl: Node) -> void:
	var n := 6
	var sz := 24.0
	var gap := 3.0
	var tw := n * sz + (n - 1) * gap
	var x0 := roundf(240.0 - tw / 2.0)
	var y0 := 240.0
	var plate := _hb("plate")
	bars.draw_texture(plate, Vector2(roundf(240.0 - plate.get_width() / 2.0), y0 - 7))
	var keys := ["LMB", "SPC", "C", "Q", "R", "I"]
	for i in n:
		var r := Rect2(x0 + i * (sz + gap), y0, sz, sz)
		var ip := r.position + Vector2(2, 2)
		var hot := false
		match i:
			0:
				bars.draw_texture(_hb("slot"), r.position)
				WeaponArt.icon(bars, Game.weapon, ip)
			1:
				var dk := 1.0 - clampf(pl.dodge_cd / 0.5, 0.0, 1.0)
				bars.draw_texture(_hb("slot"), r.position)
				bars.draw_texture(_hb("dash") if dk >= 1.0 else _hb("dash_cd"), ip)
				if dk < 1.0:
					var hh := (sz - 6) * (1.0 - dk)
					bars.draw_rect(Rect2(r.position.x + 3, r.end.y - 3 - hh, sz - 6, hh), Color(0, 0, 0, 0.5))
			2:
				hot = Game.fury >= 50.0
				bars.draw_texture(_hb("slot_hot") if hot else _hb("slot"), r.position)
				var pul := 0.85 + 0.15 * sin(t * 6.0) if hot else 1.0
				bars.draw_texture(_hb("art_hot") if hot else _hb("art"), ip, Color(pul, pul, pul))
				# fury gauge along the bottom of the slot
				bars.draw_rect(Rect2(r.position.x + 3, r.end.y - 5, sz - 6, 2), Color(0.05, 0.02, 0.02))
				bars.draw_rect(Rect2(r.position.x + 3, r.end.y - 5, (sz - 6) * Game.fury / 100.0, 2), Color(1.0, 0.55, 0.15) if hot else Color(0.7, 0.25, 0.12))
				bars.draw_rect(Rect2(r.position.x + 3 + (sz - 6) * 0.5, r.end.y - 6, 1, 4), Color(1, 0.9, 0.6, 0.7))
			3:
				bars.draw_texture(_hb("slot"), r.position)
				var full := Game.potions > 0
				bars.draw_texture(_hb("estus") if full else _hb("estus_empty"), ip, Color(1, 1, 1, 1) if not full else Color(1.0, 0.92 + 0.08 * sin(t * 3.0), 0.92 + 0.08 * sin(t * 3.0)))
				_slot_count(str(Game.potions), r, CREAM if full else Color("8a6a5a"))
			4:
				bars.draw_texture(_hb("slot"), r.position)
				if Game.count(Game.quick) > 0:
					if ResourceLoader.exists("res://assets/ui/hotbar/i_%s.png" % Game.quick):
						bars.draw_texture(_hb("i_" + Game.quick), ip)
					else:
						ItemArt.draw(bars, Game.quick, r.position + Vector2(4, 3), 16.0)
					_slot_count(str(Game.count(Game.quick)), r, CREAM)
			5:
				bars.draw_texture(_hb("slot"), r.position)
				bars.draw_texture(_hb("bag"), ip)
				var tot := 0
				for k in Game.inv:
					tot += int(Game.inv[k])
				_slot_count(str(tot), r, CREAM)
		_keycap(keys[i], r.get_center().x, y0 - 5, hot)

func _keycap(s: String, cx: float, y: float, hot := false) -> void:
	var w := maxf(10.0, _w(s) + 6.0)
	var r := Rect2(roundf(cx - w / 2.0), y, w, 9)
	bars.draw_rect(r, Color(0.03, 0.02, 0.02, 1.0))
	bars.draw_rect(r.grow(-1), Color(0.16, 0.11, 0.09, 1.0))
	bars.draw_rect(Rect2(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1), Color(1, 0.9, 0.7, 0.12))
	Puppet.box(bars, r, Color("8a1c22") if hot else GOLD)
	_ctxt(s, cx, y + 8, Color("ffd890") if not hot else Color("ffb090"))

func _draw_log() -> void:
	if TouchUI.active and main and main.guide and not main.guide.ann.is_empty():
		return          # on phones the log sits where a mission is announced
	var r := Rect2(4, 222, 122, 44)
	if TouchUI.active:
		# phones: the thumbstick lives bottom-left, so the log sits under the top buttons and fades away
		if log_lines.is_empty() or t - float(log_lines[-1][1]) > 6.0:
			return
		r = Rect2(179, 24, 122, 44)
	_orn(r, 0.9, Color(0.04, 0.03, 0.035, 0.78))
	# newest at the bottom; each entry wrapped, the last 4 visual lines are shown
	var vis: Array = []
	for i in range(log_lines.size() - 1, -1, -1):
		var e: Array = log_lines[i]
		var ls := _wrap("[System] " + String(e[0]), 112)
		for j in range(ls.size() - 1, -1, -1):
			vis.push_front([ls[j], j == 0, float(e[1])])
		if vis.size() >= 4:
			break
	while vis.size() > 4:
		vis.pop_front()
	for i in vis.size():
		var y := r.position.y + 10 + i * 9
		var line: String = vis[i][0]
		var age := t - float(vis[i][2])
		var fresh := clampf(1.0 - age / 4.0, 0.0, 1.0)
		var base := CREAM.lerp(Color(1.0, 0.92, 0.6), fresh)
		base.a = 0.95 if age < 30.0 else 0.6
		if vis[i][1] and line.begins_with("[System]"):
			_txt("[System]", Vector2(r.position.x + 5, y), Color(0.85, 0.68, 0.32, base.a))
			_txt(line.substr(8), Vector2(r.position.x + 5 + _w("[System]"), y), base)
		else:
			_txt(line, Vector2(r.position.x + 5, y), base)
	if log_lines.is_empty():
		_txt("[System] Welcome to Valdoria.", Vector2(r.position.x + 5, r.position.y + 10), Color(0.85, 0.68, 0.32, 0.8))

func _menu_rect(i: int) -> Rect2:
	return Rect2(MENU_R.position + Vector2(0, i * (MENU_R.size.y + 2)), MENU_R.size)

func _menu_at(p: Vector2) -> int:
	for i in MENU_ITEMS.size():
		if _menu_rect(i).grow(1).has_point(p):
			return i
	return -1

func mouse_on_menu() -> bool:
	return side_menu and not blocking() and (_menu_at(TouchUI.at(bars)) >= 0 or Engine.get_process_frames() - menu_click_f < 3)

func _menu_icon(id: String, p: Vector2, col: Color) -> void:
	var d := col.darkened(0.45)
	match id:
		"inv":
			bars.draw_rect(Rect2(p + Vector2(2, 0), Vector2(5, 2)), d)
			bars.draw_rect(Rect2(p + Vector2(0, 2), Vector2(9, 7)), col)
			bars.draw_rect(Rect2(p + Vector2(0, 4), Vector2(9, 1)), d)
			bars.draw_rect(Rect2(p + Vector2(4, 4), Vector2(1, 2)), Color("f0d890"))
		"char":
			bars.draw_rect(Rect2(p + Vector2(1, 0), Vector2(7, 6)), col)
			bars.draw_rect(Rect2(p + Vector2(2, 3), Vector2(5, 1)), Color(0, 0, 0))
			bars.draw_rect(Rect2(p + Vector2(4, 3), Vector2(1, 4)), Color(0, 0, 0))
			bars.draw_rect(Rect2(p + Vector2(0, 6), Vector2(9, 3)), d)
		"skills":
			var c := p + Vector2(4.5, 4.5)
			for j in 4:
				var a := j * PI / 2.0
				bars.draw_line(c, c + Vector2.from_angle(a) * 5.0, col, 1.0)
			for j in 4:
				var a := PI / 4.0 + j * PI / 2.0
				bars.draw_line(c, c + Vector2.from_angle(a) * 3.0, d, 1.0)
		"quests":
			bars.draw_rect(Rect2(p + Vector2(1, 1), Vector2(7, 7)), Color("d8c59a"))
			bars.draw_rect(Rect2(p + Vector2(0, 0), Vector2(9, 2)), col)
			bars.draw_rect(Rect2(p + Vector2(0, 7), Vector2(9, 2)), col)
			for j in 2:
				bars.draw_rect(Rect2(p + Vector2(2, 3 + j * 2), Vector2(5, 1)), Color("6a5030"))
		"map":
			Puppet.poly(bars, PackedVector2Array([p + Vector2(0, 1), p + Vector2(3, 0), p + Vector2(6, 1), p + Vector2(9, 0), p + Vector2(9, 8), p + Vector2(6, 9), p + Vector2(3, 8), p + Vector2(0, 9)]), Color("cdb78a"))
			bars.draw_line(p + Vector2(3, 0), p + Vector2(3, 8), Color("8a7450"), 1.0)
			bars.draw_line(p + Vector2(6, 1), p + Vector2(6, 9), Color("8a7450"), 1.0)
			bars.draw_rect(Rect2(p + Vector2(4, 4), Vector2(1, 1)), Color("c8402f"))
		"journal":
			bars.draw_rect(Rect2(p + Vector2(0, 1), Vector2(9, 8)), Color("6a2a22"))
			bars.draw_rect(Rect2(p + Vector2(4, 1), Vector2(1, 8)), Color("2a0e0a"))
			bars.draw_rect(Rect2(p + Vector2(1, 2), Vector2(3, 6)), Color("d8c59a"))
			bars.draw_rect(Rect2(p + Vector2(5, 2), Vector2(3, 6)), Color("d8c59a"))
		"opt":
			var c2 := p + Vector2(4.5, 4.5)
			for j in 8:
				var a2 := j * TAU / 8.0
				bars.draw_rect(Rect2((c2 + Vector2.from_angle(a2) * 4.0).floor(), Vector2.ONE), col)
			Puppet.disc(bars, c2, 3.0, col)
			Puppet.disc(bars, c2, 1.2, Color(0.05, 0.04, 0.04))
		"exit":
			bars.draw_rect(Rect2(p + Vector2(0, 0), Vector2(6, 9)), d)
			bars.draw_rect(Rect2(p + Vector2(1, 1), Vector2(4, 8)), Color("3a2414"))
			bars.draw_rect(Rect2(p + Vector2(4, 4), Vector2(1, 1)), Color("f0d890"))
			bars.draw_line(p + Vector2(6, 4.5), p + Vector2(9, 4.5), col, 1.0)
			bars.draw_rect(Rect2(p + Vector2(8, 3), Vector2(1, 3)), col)

func _draw_side_menu() -> void:
	if not side_menu:
		return
	var hov := _menu_at(TouchUI.at(bars)) if not blocking() else -1
	for i in MENU_ITEMS.size():
		var it: Array = MENU_ITEMS[i]
		var r := _menu_rect(i)
		var on := i == hov
		if on:
			bars.draw_rect(r.grow(1), Color(0.55, 0.06, 0.08, 0.95))
			bars.draw_rect(r, Color(0.32, 0.04, 0.06, 0.95))
			Puppet.box(bars, r.grow(1), Color("e0504a"))
			Puppet.poly(bars, PackedVector2Array([Vector2(r.position.x - 5, r.get_center().y), Vector2(r.position.x - 1, r.position.y), Vector2(r.position.x - 1, r.end.y)]), Color("c8302a"))
		else:
			bars.draw_rect(r, Color(0.05, 0.035, 0.04, 0.82))
			Puppet.box(bars, r, GOLD_D)
		var ic := Color("e8d4a8") if on else Color("b8a47c")
		_menu_icon(it[1], r.position + Vector2(3, 2), ic)
		_txt(it[0], Vector2(r.position.x + 16, r.end.y - 3), Color(1, 0.95, 0.85) if on else CREAM)
		if it[2] != "" and on:
			_txt(it[2], Vector2(r.end.x - _w(it[2]) - 2, r.end.y - 3), Color(0.9, 0.75, 0.5, 0.8))
	_txt("H hide", Vector2(MENU_R.position.x + 20, _menu_rect(MENU_ITEMS.size() - 1).end.y + 8), Color(0.6, 0.52, 0.4, 0.55))

func _menu_activate(id: String) -> void:
	Sfx.play("ui")
	match id:
		"inv": open_inv()
		"map": map_open = true
		"journal":
			var st := get_tree().get_first_node_in_group("story")
			if st and st.has_method("open_journal"):
				st.open_journal()
		"opt": set_paused(true)
		"exit":
			if main:
				Game.save_game(main.world_pos())
			get_tree().paused = false
			get_tree().change_scene_to_file("res://title.tscn")
		_: info = id

func _draw_info() -> void:
	bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, 0.6))
	var r := Rect2(110, 40, 260, 190)
	_orn(r, 1.0, Color(0.05, 0.035, 0.04, 0.97))
	var title: String = {"char": "CHARACTER", "skills": "SKILLS", "quests": "QUESTS"}.get(info, "")
	_ctxt(title, 240, 60, Color("e8c060"), Game.font_h, 14)
	bars.draw_line(Vector2(130, 66), Vector2(350, 66), GOLD_D, 1.0)
	var rows: Array = []
	match info:
		"char":
			if kael_face:
				bars.draw_texture_rect(kael_face, Rect2(124, 74, 32, 34), false)
				Puppet.box(bars, Rect2(123, 73, 34, 36), GOLD_D)
			rows = [["Kael of Valdoria", ""], ["Soul level", str(Game.lv)], ["Vigor", str(Game.vig)], ["Endurance", str(Game.endu)], ["Strength", str(Game.strn)],
				["Health", "%d / %d" % [int(Game.hp), int(Game.mhp)]], ["Stamina", "%d / %d" % [int(Game.st), int(Game.mst)]], ["Souls", str(Game.gold)],
				["Weapon", str(Game.W().name)], ["Curse", "%d%%" % int(Game.curse)], ["Deaths", str(Game.deaths)]]
		"skills":
			rows = [["Attack", "LMB"], ["Heavy attack", "Shift + LMB"], ["Parry / block", "RMB"], ["Dodge dash", "Space"], ["Whistle for horse", "G"], ["Ride / dismount", "H"], ["Run / gallop", "Shift"], ["Weapon art", "C  (half fury)"],
				["Blood rite", "V  (costs blood)"], ["Lock-on", "F"], ["Sneak", "Z"], ["Silent kill", "F  from behind"], ["Execute", "F  when the skull is full"], ["Estus", "Q"], ["Quick item", "R"], ["Riposte", "strike a reeling foe"], ["Whirlwind", "heavy with the sword"]]
		"quests":
			var q := Game.quest_text()
			rows = [["Main quest", ""], [q[0], ""], ["  " + String(q[1]), ""], ["", ""], ["Journal pages", "%d" % Game.pages.size()], ["Bosses felled", str(Game.flags.keys().filter(func(k): return String(k).begins_with("card_")).size())]]
	for i in rows.size():
		var y := 82 + i * 12
		var x := 166 if info == "char" else 130
		var a: String = rows[i][0]
		var b: String = rows[i][1]
		_txt(a, Vector2(x, y), Color("e8c060") if b == "" and i == 0 else CREAM)
		if b != "":
			_txt(b, Vector2(350 - _w(b), y), Color(0.85, 0.78, 0.62))
	_ctxt("Esc / click to close", 240, 222, Color(0.6, 0.52, 0.4))
