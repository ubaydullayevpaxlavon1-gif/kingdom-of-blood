extends Node
## Taking an outpost end to end: small (town_0), fortress (town_1); waves, archers, prisoner, banner, garrison, tribute, rest, save data.
var main: Node
var t := 0.0
func _ck(n: String, ok: bool, x = "") -> void: print(("PASS " if ok else "FAIL ") + n, " ", x)
func _w(s: float) -> void: await get_tree().create_timer(s).timeout
func _shot(n): get_viewport().get_texture().get_image().save_png("/tmp/op_%s.png" % n)
func _process(_d): Game.hp = Game.mhp; Game.tod = 0.45 if not has_meta("n") else 0.96; main.wx_state = "clear"; main.wx_t = 999.0
func _kill(o: Dictionary, keep_cap := false) -> void:
	for i in o.live.keys():
		if is_instance_valid(o.live[i]) and not (keep_cap and o.men[i].role == "cap"):
			var e = o.live[i]
			e.reformed = true
			e.take_hit(99999.0, Vector2.RIGHT, false, 3.0)
func _ready() -> void:
	await _w(1.5)
	Game.flags["prologue"] = 3
	Game.flags.erase("op"); Game.flags.erase("op_free"); Game.flags.erase("op_z")
	var O = main.ops; var pl = main.player
	_ck("84 outposts, 7 per land", O.all.size() == 84 and main.ZN.all(func(z): return O.all.filter(func(o): return o.z == z).size() == 7))
	var bad := []
	for o in O.all:
		for q in [o.pole, o.fire, o.chest] + (o.base.filter(func(b): return b.role != "arch").map(func(b): return b.p)):
			if not O._clear(o, q, 3.0) and q != o.pole: bad.append([o.id, q])
		if o.base.size() < [6, 12, 19][o.s] - 1: bad.append([o.id, o.base.size()])
	_ck("men and fires stand on open ground", bad.is_empty(), str(bad.slice(0, 8)))
	var o: Dictionary = O.by.town_0
	# through the gate on foot
	pl.global_position = o.c + Vector2(0, o.half.y + 70)
	await _w(1.2)
	_ck("built", o.up and o.live.size() == o.men.size(), o.men.size())
	Input.action_press("up"); await _w(1.0); Input.action_release("up")
	_ck("the gate can be walked through", pl.global_position.y < o.c.y + o.half.y - 6.0, pl.global_position - o.c)
	pl.global_position = o.c + Vector2(-o.half.x + 30, 20)
	Input.action_press("left"); await _w(1.0); Input.action_release("left")
	_ck("the palisade holds", pl.global_position.x > o.c.x - o.half.x, pl.global_position - o.c)
	pl.global_position = o.c + o.pole + Vector2(0, 8)
	await _w(0.4); _shot("fight")
	_ck("no banner before the fight is won", not O.ready_to_take(o)); O.interact(); _ck("pole refuses", O.raise_t < 0.0)
	# archer from below
	var ar = o.live.values().filter(func(e): return e.get("foot") != null)
	_ck("an archer keeps the tower", ar.size() == 1)
	_kill(o); await _w(0.6)
	_ck("all down", O.left(o) == 0 and O.ready_to_take(o), O.left(o))
	var g0: int = Game.gold
	pl.global_position = o.c + o.pole + Vector2(0, 8); await _w(0.3); _ck("pole answers", O.interact()); await _w(1.4); _shot("raise"); await _w(1.6)
	_ck("taken", O.held(o) and Game.gold > g0, Game.gold - g0); _shot("taken")
	_ck("bonfire", main.fires.has("op_town_0") and main.fires.op_town_0.lit)
	_ck("garrison", o.nodes.filter(func(n): return is_instance_valid(n) and n.is_in_group("knight")).size() == 2)
	_ck("strongbox", main.wchests.any(func(c): return c.id == "op_town_0"))
	Game.day += 2; var tr: int = O.tribute(o); g0 = Game.gold; await _w(0.3); O.interact(); _ck("tribute", tr > 0 and Game.gold == g0 + tr and O.tribute(o) == 0, tr)
	# leave and return: nobody comes back
	pl.global_position = o.c + Vector2(3000, 0); await _w(1.0); _ck("dropped when far", not o.up)
	main.respawn_world(); pl.global_position = o.c + Vector2(0, 90); await _w(1.0)
	_ck("stays taken after rest", o.up and o.live.is_empty() and O.held(o))
	# the fortress
	set_meta("n", 1)
	var f: Dictionary = O.by.town_1
	pl.global_position = f.c + f.pit + Vector2(0, 50); await _w(1.5); _shot("fort")
	var n0: int = f.men.size()
	_kill(f, true); await _w(0.6)
	_ck("the horn brings a wave", f.men.size() > n0, "%d -> %d" % [n0, f.men.size()]); await _w(2.0); _shot("wave")
	var inside: bool = f.live.values().any(func(e): return is_instance_valid(e) and absf(e.global_position.y - f.c.y) < f.half.y)
	_ck("the wave gets in", inside)
	pl.global_position = f.c + f.cage + Vector2(-30, 30); await _w(0.4); _shot("caged")
	_kill(f); await _w(0.6); _kill(f); await _w(0.6); _kill(f); await _w(0.5)
	_ck("fortress cleared", O.ready_to_take(f), "%d men, wave %d" % [f.men.size(), f.wave])
	pl.global_position = f.c + f.cage + Vector2(0, 14); await _w(0.3); _shot("cage"); g0 = Game.gold; O.interact(); await _w(0.3); _ck("prisoner freed", Game.gold > g0 and Game.flags.op_free.has("town_1"))
	pl.global_position = f.c + f.pole + Vector2(0, 8); await _w(0.3); O.interact(); await _w(3.0); _ck("fortress taken", O.held(f)); await _w(1.0); _shot("held")
	# rest wakes an untaken one
	var h: Dictionary = O.by.town_2
	pl.global_position = h.c + h.pit + Vector2(0, 50); await _w(1.2)
	h.live.values()[0].reformed = true; h.live.values()[0].take_hit(99999.0, Vector2.RIGHT); await _w(0.5); _ck("one down", O.left(h) == h.men.size() - 1)
	main.respawn_world(); await _w(0.5); _ck("rest brings him back", O.left(h) == h.men.size() and h.live.size() == h.men.size())
	main.hud.map_open = true; await _w(0.6); main.hud.wmap.zoom = 3.4; main.hud.wmap.center = main.villages.town.c; await _w(0.4); _shot("map")
	var js := JSON.stringify(Game.flags); var back: Dictionary = JSON.parse_string(js); _ck("save keeps it", back.op.has("town_0") and back.op.has("town_1"))
	get_tree().quit()
