extends Node
## Living settlements: daily routine, a raid on Greenvale, knights answering the cry for help.
var main: Node
var t := 0.0
var st := 0
var shots := []
var tod := 0.45
var c := Vector2.ZERO
var fk = null
var ft := 0.0
func _ready() -> void:
	process_priority = -10
func _shot() -> void:
	shots.append(get_viewport().get_texture().get_image())
func _vis() -> Array:
	var n := 0
	var near := 0
	var dead := 0
	for v in get_tree().get_nodes_in_group("villager"):
		if v.is_in_group("knight"): continue
		if v.visible and v.global_position.distance_to(c) < 400: n += 1
		if v.visible and v.plaza != Vector2.INF and v.plaza != Vector2.ZERO and v.global_position.distance_to(v.plaza) < 70: near += 1
	return [n, near]
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = tod
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	match st:
		0:
			Game.flags["prologue"] = 3
			print("settles ", main.settles.size(), " knights ", main.knights.size())
			c = main.settles[0][0]
			main.player.global_position = c + Vector2(0, 40)
			main.raid_cd = 9999.0
			st = 1; t = 2.0
		1:
			if t > 8.0:
				var pz := {}
				for v in get_tree().get_nodes_in_group("villager"):
					if v.global_position.distance_to(c) < 400 and not v.is_in_group("knight"): pz[str(v.plaza.round())] = pz.get(str(v.plaza.round()), 0) + 1
				print("plazas ", pz, " c ", c)
				print("day: visible folk ", _vis())
				_shot()
				tod = 0.74
				st = 2; t = 2.0
		2:
			if t > 14.0:
				print("dusk: visible folk / by the fire ", _vis())
				_shot()
				tod = 0.5
				main.raid_force(main.settles[0])
				print("raiders ", main.raid_mobs.size())
				main.player.global_position = c + Vector2(0, 40)
				st = 3; t = 2.0
		3:
			if int(t) % 6 == 0 and int(t - dt) % 6 != 0:
				for e in main.raid_mobs: print("  raider ", e.kind, " d=", int(e.global_position.distance_to(c)), " aggro ", e.aggro, " hp ", int(e.hp), " pm ", e.process_mode, " tgt ", e.npc_t.name if e.npc_t else "pl")
				for k in main.settles[0][3]: print("  knight ", k.state, " foe ", int(k.foe.global_position.distance_to(k.global_position)) if is_instance_valid(k.foe) else -1, " hp ", int(k.hp), " pm ", k.process_mode, " v ", k.velocity.round())
			if shots.size() < 3 and t > 3.0 and fk == null:
				for k in main.settles[0][3]:
					if k.state == "fight" and is_instance_valid(k.foe) and k.foe.global_position.distance_to(k.global_position) < 40.0:
						fk = k; ft = t
						main.player.global_position = k.global_position + Vector2(30, 60)
						break
			if fk != null and shots.size() < 3 and t > ft + 0.8:
				var ks := []
				for k in main.settles[0][3]: ks.append(k.state)
				print("knights mid-raid ", ks)
				_shot()
			if main.raid_mobs.is_empty() or t > 60.0:
				var dead := 0
				for v in get_tree().get_nodes_in_group("npc_t"):
					pass
				var kd := 0
				for k in main.settles[0][3]:
					if k.dead: kd += 1
				var kn := 0
				for k in main.settles[0][3]: kn += k.kills_n
				print("raid over in ", snappedf(t - 2.0, 0.1), "s; raiders left ", main.raid_mobs.size(), "; knight kills ", kn, "; knights fallen ", kd, " (", "PASS" if main.raid_mobs.is_empty() else "FAIL", ")")
				_shot()
				tod = 0.93
				st = 4; t = 2.0
		4:
			if t > 14.0:
				for v in get_tree().get_nodes_in_group("villager"):
					if v.visible and not v.is_in_group("knight") and v.global_position.distance_to(c) < 400:
						print("  ", v.npc_name, " fear ", v.fear, " abed ", v.abed, " hid ", v.hidden_t, " door ", int(v.door.distance_to(v.global_position)), " vel ", v.velocity.round(), " pm ", v.process_mode, " owl ", v.owl)
				print("night: visible folk ", _vis())
				_shot()
				var out := Image.create(480 * 3, 270 * 2, false, shots[0].get_format())
				for k in mini(shots.size(), 6):
					out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
				out.save_png("/tmp/life.png")
				get_tree().quit()
