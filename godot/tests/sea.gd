extends Node
## The sea end to end: boarding, sailing, the hull against a pier, the gate, the isle, the moonstones, the bell, save/load of boats.
var main: Node
var t := 0.0
var st := 0
var T0 := 0.0
var p0: Vector2
var S
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/sea_%s.png" % n)
func _ck(n, ok): print(n, ": ", "PASS" if ok else "FAIL")
func _go(n): st = n; T0 = t
func _keys(a: Array):
	for k in ["left", "right", "up", "down"]:
		if k in a: Input.action_press(k)
		else: Input.action_release(k)
func _e():
	for on in [true, false]:
		if not on: await get_tree().create_timer(0.3).timeout
		var ev := InputEventAction.new(); ev.action = "interact"; ev.pressed = on; Input.parse_input_event(ev)
func _at(p): main.player.global_position = p; main.player.get_node("Cam").reset_smoothing()
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	main.wx_state = "clear"; main.wx_t = 999.0
	var pl = main.player
	S = main.ocean
	var u := t - T0
	if st > 3 and st < 12 and pl.sailing == null: print("FAIL lost the helm at ", st); get_tree().quit(); return
	match st:
		0:
			Game.flags["prologue"] = 3; Game.flags.erase("boats"); Game.flags.erase("moon"); Game.flags.erase("helm")
			Game.tod = 0.42; Game.hp = 9999; Game.mhp = 9999
			var o := Vector2(S.J.ports.town.x, S.J.ports.town.y)
			_at(o + Vector2(0, 130)); _go(1)
		1:
			if u > 2.0: _shot("port1"); _at(Vector2(S.J.ports.town.x + 26, S.J.ports.town.y - 200)); _go(2)
		2:
			if u > 1.0:
				_shot("pier"); _ck("dry pier", main.water_at(pl.global_position) == 0 and not pl.swimming); _e(); _go(3)
		3:
			if u > 1.2:
				_ck("at the helm", pl.sailing != null); _shot("helm"); p0 = pl.global_position; _keys(["up"]); _go(4)
		4:
			if u > 6.0:
				_ck("sailed north", pl.global_position.y < p0.y - 300); print(pl.global_position - p0); _keys(["up", "left"]); _shot("sail1"); _go(5)
		5:
			if u > 3.0: _shot("sail2"); S.traders[0][1] = 11200.0; _keys(["left"]); Input.action_press("dodge"); _go(6)
		6:
			if u > 3.0: _shot("sail3"); Input.action_release("dodge"); _keys([]); pl.sailing.global_position = Vector2(S.J.ports.town.x - 160, S.J.ports.town.y - 520); pl.sailing.head = PI / 2; pl.sailing.spd = 200; _keys(["down"]); _go(7)
		7:
			if u > 5.0:
				_ck("quay stops her", pl.global_position.y < S.J.ports.town.y - 60); print("y ", pl.global_position.y - S.J.ports.town.y); _shot("bump")
				_keys([]); pl.sailing.global_position = S.GATE + Vector2(0, 560); pl.sailing.head = -PI / 2; pl.global_position = pl.sailing.global_position; _go(8)
		8:
			if u > 0.4: _keys(["up"])
			if pl.global_position.y < S.GATE.y + 70 and not has_meta("g"): set_meta("g", 1); _shot("gate"); print("arch ", main.ents.get_children().filter(func(c): return c.get("kind") == "arch").map(func(c): return [c.position, c.visible]))
			if u > 7.5:
				_keys(["down"]); _ck("through the gate", main.zone_at(pl.global_position) == "desert"); _go(9)
		9:
			if u > 2.5:
				_shot("lake"); _keys([]); pl.sailing.global_position = Vector2(S.J.lm.pier[0] + 170, S.J.lm.pier[1] + 700); pl.sailing.head = -PI / 2; _keys(["up"]); _go(10)
		10:
			if u > 2.4: _shot("isle1")
			if u > 3.2:
				_keys([]); pl.sailing.global_position = Vector2(S.J.lm.pier[0] + 86, S.J.lm.pier[1] + 170); pl.sailing.spd = 0; _go(11)
		11:
			if u > 0.8: _ck("isle zone", main.zone == "isle"); _e(); _go(12)
		12:
			if u > 1.8:
				_ck("ashore", pl.sailing == null and not pl.swimming and pl.visible); _ck("boat kept", Game.flags.get("boats", {}).size() == 1); _shot("isle2"); _at(Vector2(S.J.lm.pier[0], S.J.lm.pier[1] - 60)); _go(13)
		13:
			if u > 1.2: _shot("isle3"); _at(S.temple.position + Vector2(0, 40)); _go(14)
		14:
			if u > 1.2: _shot("temple"); Game.tod = 0.95; _at(S.stones.stone_tree.position + Vector2(0, 20)); _go(20)
		20:
			if u > 2.0:
				_shot("stone0"); _e(); _go(21)
		21:
			if u > 1.0:
				_ck("stone awake", S._woken().size() == 1); _shot("stone1")
				for id in S.STONES: S._wake(id)
				_at(S.temple.position + Vector2(0, -24)); _go(22)
		22:
			if u > 6.0: _shot("temple2"); _ck("temple open", S.temple.lit); _e(); _go(23)
		23:
			if u > 2.5: _ck("in the temple", main.mine != null); _shot("dungeon"); main.leave_mine(); _go(24)
		24:
			if u > 2.0:
				_ck("back on isle", main.mine == null and main.zone_at(pl.global_position) == "isle")
				_at(Vector2(S.J.ports.snow.x, S.J.ports.snow.y + 30)); Game.tod = 0.95; _go(25)
		25:
			if u > 1.5:
				_shot("night_snow"); _e(); _go(26)
		26:
			if u > 1.0:
				_ck("bell brings ships home", Game.flags.get("boats", {}).is_empty()); Game.tod = 0.42
				_at(Vector2(S.J.ports.desert.x, S.J.ports.desert.y + 60)); _go(27)
		27:
			if u > 1.5: _shot("desert"); _at(Vector2(S.J.ports.forest.x - 250, S.J.ports.forest.y + 60)); _go(28)
		28:
			if u > 1.5:
				_shot("forest"); main.hud.map_open = true; main.hud.wmap.open(); main.hud.wmap.zoom = 0.75; main.hud.wmap.center = Vector2(20000, 8000); _go(29)
		29:
			if u > 0.8: _shot("map"); get_tree().quit()
