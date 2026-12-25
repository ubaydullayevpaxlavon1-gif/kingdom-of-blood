extends Node
## Every page of the game opened and closed by finger only, on a wide screen.
var main: Node
func w(s: float): await get_tree().create_timer(s, true).timeout
func ck(n, ok, x = ""): print("PASS  " if ok else "FAIL  ", n, "  ", x)
func shot(nm: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/ph/%s.png" % nm)
func raw(p: Vector2, hold := 0.08):
	var q: Vector2 = get_viewport().get_screen_transform() * (p * TouchUI.me.unit)
	for d in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0; e.position = q; e.pressed = d
		Input.parse_input_event(e)
		if d: await w(hold)
	await w(0.35)
func hudtap(p: Vector2): await raw(p + Vector2(Game.PX, Game.PY))
func b(id: String): await raw(TouchUI.me._pos(TouchUI.me._btn(id)))
func _ready(): process_mode = Node.PROCESS_MODE_ALWAYS; _go()
func _go():
	await w(2.5)
	var h = main.hud
	Game.flags["prologue"] = 3; main.raid_cd = 9999.0; Game.gold = 9000
	await w(0.5); await shot("g_world")
	await b("pause"); ck("pause opens", h.paused); await shot("g_pause")
	await hudtap(Vector2(240, 158)); ck("tap SAVE GAME", not h.paused, h.toast_txt if "toast_txt" in h else "")
	await b("pause"); await hudtap(Vector2(240, 140)); ck("tap RESUME", not h.paused)
	await b("pause"); await b("back"); ck("back closes pause", not h.paused)
	await b("map"); ck("map opens", h.wmap.visible); await shot("g_map")
	var c0: Vector2 = h.wmap.center
	var q: Vector2 = get_viewport().get_screen_transform() * Vector2(300, 140)
	var e := InputEventScreenTouch.new(); e.index = 0; e.position = q; e.pressed = true; Input.parse_input_event(e)
	for i in 8:
		await w(0.03)
		var d := InputEventScreenDrag.new(); d.index = 0; d.position = q + Vector2(-20 * i, -10 * i); Input.parse_input_event(d)
	e = e.duplicate(); e.pressed = false; e.position = q + Vector2(-140, -70); Input.parse_input_event(e); await w(0.2)
	ck("map drags", h.wmap.center.distance_to(c0) > 5, str(c0, h.wmap.center))
	var n0 = Game.markers.size(); await b("ok"); ck("map marker", Game.markers.size() > n0)
	await b("zin"); await b("back"); ck("map closes", not h.wmap.visible)
	Game.weapons.append("greatsword")
	await b("bag"); await w(0.6); ck("bag opens", h.inv_ui.visible); await shot("g_bag")
	var pk = h.inv_ui.pack
	if pk:
		print("pack sc ", pk.sc, " org ", pk.org, " vs ", get_viewport().get_visible_rect().size)
		TouchUI.me._key(KEY_ESCAPE, true); TouchUI.me._key(KEY_ESCAPE, false); await w(1.0)
	ck("bag closes", not h.inv_ui.visible)
	await shot("g_after")
	var w0 = Game.weapon; await b("swap"); ck("swap weapon", Game.weapon != w0)
	Game.pages["r1"] = true if Game.pages is Dictionary else true
	var ks = main.story
	await b("journal"); ck("journal opens", ks.jr_open); await shot("g_journal")
	await hudtap(Vector2(20, 20)); ck("journal closes", not ks.jr_open)
	h.dialogue([["Kael", "One line of talk to see.", "hero"], ["Kael", "And another one.", "hero"]]); await w(0.8); await shot("g_talk")
	for i in 6:
		if h.talking: await hudtap(Vector2(240, 100))
	ck("talk ends by tapping", not h.talking)
	h.open_shop(); await w(0.6); await shot("g_shop")
	var g0 = Game.gold; await hudtap(Vector2(120, 107)); ck("shop select", h.menu_sel == 2, h.menu_sel); await hudtap(Vector2(120, 107)); ck("shop buys", Game.gold < g0)
	await b("back"); ck("shop closes", h.menu == "")
	h.open_arena(); await w(0.6); await shot("g_arena")
	await hudtap(h._ar_rects().rows[2].get_center()); ck("arena row", h.menu_sel == 2, h.menu_sel)
	await b("back"); ck("arena closes", h.menu == "")
	h.open_race("snow"); await w(0.6); await shot("g_race")
	await hudtap(h.RC_ROW[2].get_center()); ck("race row", h.menu_sel == 2, h.menu_sel)
	await b("back"); ck("race closes", h.menu == "")
	var f = main.fires.values()[0]; f.lit = true; Game.lit[f.id] = true
	h.open_fire(f); await w(0.7); await shot("g_fire")
	await hudtap(Vector2(60, 108)); ck("fire: level up opens", h.fire_mode == "level", h.fire_mode)
	var lv = Game.vig; Game.gold = 99999; await hudtap(Vector2(60, 108)); ck("vigor up", Game.vig > lv)
	await b("back"); await b("back"); ck("fire closes", h.fire == null)
	await w(0.1)
	await w(0.1)
	await shot("g_after2")
	print("mode ", TouchUI.me.mode, " scale ", get_tree().root.content_scale_size)
	Game.hp = 0.0; main.player.take_hit(9999.0, Vector2.RIGHT) if main.player.has_method("take_hit") else null
	await w(4.5); await shot("g_dead"); ck("dead", h.died)
	await hudtap(Vector2(240, 130)); await w(2.0); ck("tap brings him back", not main.player.dead)
	get_tree().quit()
