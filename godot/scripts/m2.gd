extends Node2D
## MISSION II · FORGOTTEN SHORES, after the user's own story. Game.flags.m2 holds the chapter:
##  1 the King's invitation   2 the Crimson Crown waits at Greenvale Harbour   3 the voyage to Hrimfell   4 the march to the outpost
##  5 inside   6 back to the ship   7 the voyage home: black sails   8 the wreck on the Forest shore: find the living
##  9 the tracks, the dead village, the letter   10 the old watchtower   11 the beacon, the last fight   12 the scholars   13 done
## After it the sphere sleeps until Kael has found SPHERE_N places of the world.
const Crew = preload("res://scripts/crew.gd")
const Captain = preload("res://scripts/captain.gd")
const Room = preload("res://scripts/m2_room.gd")
const Ship = preload("res://scripts/ship.gd")
const OP := Vector2(25700, -9840)         # the doorstep of the outpost on Hrimfell
const BEACH := Vector2(37536, 1130)       # where the Forest meets the snow
const VILL := Vector2(36320, 1960)        # the dead village
const TOWER := Vector2(36010, 2900)
const HALL_AT := Vector2(-36000, -15000)
const KEEP_AT := Vector2(-40000, -15000)
const SPHERE_N := 690
const MEN := ["Corporal Hale", "Old Bram", "Private Ferris"]
var main: Node
var ship: Node2D
var esc: Node2D
var cap: Node2D
var men: Array = []
var land := {}                 # name -> container of scenery
var t := 0.0
var wait := 0.0
var fight_t := 0.0
var waves := 0
var foes: Array = []
var marks: Array = []          # footprints
var lost_men: Array = []
var finds: Array = []
var beacon := false
var said := {}
var busy := false
var aboard := false
var calm_t := 0.0

var st: int:
	get: return int(Game.flags.get("m2", 0))
	set(x): Game.flags["m2"] = x

func on() -> bool: return st in range(1, 13)
func castle_door() -> Vector2: return main.villages.town.castle + preload("res://scripts/castle.gd").THRONE + Vector2(0, -8)
func dock() -> Vector2:
	var P: Dictionary = main.ocean.J.ports.town
	return Vector2(P.x - 8, P.y)
func hrim_pier() -> Vector2:
	var a: Array = main.ocean.far.L.hrim.J.lm.pier1
	return Vector2(a[0], a[1])

# ------------------------------------------------------------------ the ground it all stands on (before the world is laid out)
func _clear(c: Vector2, rx: float, ry: float) -> void:
	var ins := func(p: Vector2) -> bool: return absf(p.x - c.x) < rx and absf(p.y - c.y) < ry
	for i in main.scatter_pos.size():
		if ins.call(main.scatter_pos[i]): main.scatter_kind[i] = 255
	main.specs = main.specs.filter(func(sp): return not (sp[2] is Vector2 and ins.call(sp[2])))
	main.spawns = main.spawns.filter(func(sp): return not (absf(sp[1].x - c.x) < rx + 160.0 and absf(sp[1].y - c.y) < ry + 160.0))
	main.elite_specs = main.elite_specs.filter(func(sp): return not (absf(sp[1].x - c.x) < rx + 160.0 and absf(sp[1].y - c.y) < ry + 160.0))
	main.chest_specs = main.chest_specs.filter(func(sp): return not ins.call(sp[1]))

## Where the tracks of the raiders run, a way is trodden through the undergrowth.
func _on_track(a: Vector2, b: Vector2, u: float) -> Vector2:
	return a.lerp(b, u) + (b - a).normalized().orthogonal() * sin(u * a.distance_to(b) / 15.0 * 0.13) * 46.0

func _lane(a: Vector2, b: Vector2) -> void:
	var pts: Array = []
	for i in 61: pts.append(_on_track(a, b, i / 60.0))
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(110.0)
	for i in main.scatter_pos.size():
		var p: Vector2 = main.scatter_pos[i]
		if main.scatter_kind[i] == 255 or not box.has_point(p): continue
		for q in pts:
			if absf(p.x - q.x) < 40.0 and p.y - q.y < 62.0 and p.y - q.y > -26.0: main.scatter_kind[i] = 255; break

func place_land() -> void:
	y_sort_enabled = true
	_clear(BEACH + Vector2(0, 40), 290, 215)
	_clear(VILL + Vector2(0, 40), 340, 290)
	_clear(TOWER + Vector2(0, 40), 200, 200)
	for q in [[BEACH + Vector2(-60, 110), VILL + Vector2(60, 30)], [VILL + Vector2(-60, 90), TOWER + Vector2(10, 60)]]: _lane(q[0], q[1])
	main.fire_spots.append(["m2_shore", "The Forgotten Shore", BEACH + Vector2(-150, 60), "forest"])
	main.pois.append([VILL, "The Silent Village", "hamlet"])
	main.pois.append([TOWER, "The Old Watchtower", "hamlet"])

func keeps_clear(p: Vector2) -> bool: return absf(p.x - OP.x) < 330.0 and p.y > OP.y - 330.0 and p.y < OP.y + 210.0

func place_isle() -> void:
	_clear(OP + Vector2(0, -60), 330, 270)
	main.fire_spots.append(["m2_keep", "The Abandoned Outpost", OP + Vector2(150, 74), "snow"])
	main.pois.append([OP + Vector2(0, 40), "The Abandoned Outpost", "hamlet"])
	_scene_keep(); _scene_shore(); _scene_village(); _scene_tower()

func _group(k: String, c: Vector2) -> Node2D:
	var n := Node2D.new()
	n.y_sort_enabled = true
	main.ents.add_child(n)
	land[k] = [n, c]
	return n

func _put(n: Node2D, k: String, p: Vector2, solid := Vector2.ZERO, flip := false, flat := false) -> Sprite2D:
	var s: Sprite2D = Room.spr(k)
	s.position = p.round(); s.flip_h = flip
	if flat: s.z_index = -4
	n.add_child(s)
	if solid.x > 0.0:
		var sb := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = solid; cs.shape = sh; cs.position = p + Vector2(0, -solid.y / 2.0)
		sb.add_child(cs); n.add_child(sb)
	return s

func _glow(n: Node2D, p: Vector2, c: Color, e: float, s: float) -> PointLight2D:
	var l := Game.light(c, e, s); l.position = p; n.add_child(l)
	return l

func _scene_keep() -> void:
	var n := _group("keep", OP)
	var f := _put(n, "front", OP)
	var sb := StaticBody2D.new(); n.add_child(sb)
	for r in [Rect2(-168, -96, 146, 86), Rect2(22, -96, 190, 86), Rect2(-24, -96, 48, 66)]:
		var cs := CollisionShape2D.new(); var sh := RectangleShape2D.new(); sh.size = r.size; cs.shape = sh; cs.position = OP + r.get_center(); sb.add_child(cs)
	f.set_meta("w", 0)
	for q in [["fence", -300, 90, 1], ["fence", -196, 128, 0], ["fence", 226, 130, 1], ["fence", 306, 66, 0], ["shed", 268, -40, 0], ["gate", -280, -30, 0], ["cairn", -250, 40, 0], ["rock", 236, 170, 0], ["rock", -310, -130, 0], ["crates_s", 200, 30, 0],
		["barrel_s", 164, 22, 0], ["rub_s", -120, 90, 0], ["tree", -240, -140, 0], ["tree", 300, -160, 1], ["tree", -170, 180, 0], ["tree", 110, 176, 1], ["bush", -96, 150, 0], ["bush", 176, 108, 0], ["fir", -320, 170, 0], ["fir", 330, 190, 0], ["fir", -300, -210, 0], ["fir", 262, -224, 0], ["flag", -62, 74, 0], ["flag", 70, 74, 1]]:
		var tw: float = Room.data().props[q[0]][0]
		_put(n, q[0], OP + Vector2(q[1], q[2]), Vector2(tw * (0.86 if q[0] in ["fence", "shed", "rock", "cairn", "crates_s", "rub_s"] else 0.24), 9), q[3] == 1)
	for s in [-1.0, 1.0]:
		_put(n, "lamp", OP + Vector2(s * 108.0, 66), Vector2(8, 6), s < 0.0)
		_glow(n, OP + Vector2(s * 108.0 + s * 24.0, 20), Color(1.0, 0.72, 0.36), 0.8, 0.9)

func _scene_shore() -> void:
	var n := _group("shore", BEACH)
	_put(n, "wreck_stern", BEACH + Vector2(86, 12), Vector2(110, 40)); _put(n, "wreck_bow", BEACH + Vector2(-70, -40), Vector2(104, 34)); _put(n, "wreck_sail", BEACH + Vector2(10, 84), Vector2.ZERO, false, true)
	for q in [["planks0", -20, 20], ["planks1", 50, 60], ["planks2", -120, 24], ["planks0", 150, 66], ["planks1", -40, 110], ["planks2", 110, 104], ["planks0", -170, -30]]: _put(n, q[0], BEACH + Vector2(q[1], q[2]), Vector2.ZERO, q[1] > 0, true)
	for q in [["barrel", 24, 34], ["crates", 168, 30], ["boxes", -104, 62], ["cask", 60, 120], ["cannon", -70, 74], ["rope", 130, 52]]: _put(n, q[0], BEACH + Vector2(q[1], q[2]), Vector2(20, 7))

func _scene_village() -> void:
	var n := _group("vill", VILL)
	for q in [["ruin_a", -190, -70], ["ruin_b", 20, -112], ["ruin_c", 206, -40], ["ruin_c", -180, 120], ["ruin_a", 190, 140]]: _put(n, q[0], VILL + Vector2(q[1], q[2]), Vector2(140, 44))
	for q in [["barrel", -96, -40], ["crates", 104, -60], ["table_s", -8, 40], ["bench", -8, 58], ["stool", 34, 44], ["weapons", 96, 60], ["rope", -110, 60], ["stand", -40, -30], ["barrels", 110, 160], ["boxes", -80, 140], ["table_l", -30, 150]]: _put(n, q[0], VILL + Vector2(q[1], q[2]), Vector2(22, 8))
	_put(n, "bottles", VILL + Vector2(-14, 32))

func _scene_tower() -> void:
	var n := _group("tower", TOWER)
	_put(n, "tower", TOWER, Vector2(78, 34))
	for q in [["crates", 74, 6], ["barrel", -70, 4], ["bench", 60, 64], ["rub_a", -100, 40], ["rub_b", 112, -20], ["fence", -130, 90], ["fence", 130, 96]]:
		var s := _put(n, q[0], TOWER + Vector2(q[1], q[2]), Vector2(26, 8), q[1] > 100)
		if q[0] == "fence": s.modulate = Color(0.72, 0.66, 0.6)

# ------------------------------------------------------------------ her ship and her crew
func ready_ship() -> void:
	if Game.wander or not st in [2, 3, 4, 5, 6, 7]: 
		if str(Game.flags.get("helm", "")) == "royal": Game.flags.erase("helm")
		_people()
		return
	_ship()
	if st == 7 and str(Game.flags.get("helm", "")) != "royal": st = 6
	_people()

func _ship() -> void:
	if ship != null: return
	var o := dock()
	var home := o + Vector2(-100, -205) if st <= 3 else hrim_pier() + Vector2(100, 224)
	var hd := -PI / 2.0 if st <= 3 else PI / 2.0
	ship = Ship.new()
	ship.main = main; ship.skin = "royal"
	ship.setup("royal", "carrack", "The Crimson Crown", home, hd)
	var sv: Dictionary = Game.flags.get("boats", {})
	if sv.has("royal") and main.ocean.open_water(Vector2(sv.royal[0], sv.royal[1])):
		ship.position = Vector2(sv.royal[0], sv.royal[1]); ship.head = float(sv.royal[2])
	main.ents.add_child(ship)
	ship.mhp = 520.0; ship.hp = 520.0
	main.ocean.ships.append(ship)

func _ship_off() -> void:
	if ship == null: return
	main.ocean.ships.erase(ship)
	Game.flags.get("boats", {}).erase("royal")
	ship.queue_free(); ship = null

func _escort(on_: bool) -> void:
	if on_ and esc == null and ship != null:
		esc = Ship.new()
		esc.main = main; esc.skin = "royal"; esc.trader = true; esc.sails = true
		esc.setup("royal2", "carrack", "The Faithful", ship.global_position - ship.fwd() * 250.0 + ship.fwd().orthogonal() * 130.0, ship.head)
		main.ents.add_child(esc)
	elif not on_ and esc != null: esc.queue_free(); esc = null

func _man(i: int, p: Vector2, stay := Vector2.INF) -> Node2D:
	var c: Node2D = Captain.new() if i < 0 else Crew.new()
	if i >= 0: c.nm = MEN[i]
	c.setup_knight("town", maxi(2, Game.lv), p, 1 + i)
	c.side = 1.0 if i % 2 == 0 else -1.0
	c.slot = 0 if i < 0 else 1 + i
	c.stay = stay
	main.ents.add_child(c)
	c.global_position = p
	return c

func _drop_people() -> void:
	for c in men + [cap]:
		if c != null and is_instance_valid(c): c.queue_free()
	men.clear(); cap = null

## Who stands where at this point of the tale.
func _people() -> void:
	_drop_people()
	for c in lost_men: if is_instance_valid(c.n): c.n.queue_free()
	lost_men.clear(); finds.clear()
	if Game.wander: return
	var pp: Vector2 = main.player.global_position
	match st:
		2:
			var o := dock() + Vector2(0, 20)
			cap = _man(-1, o + Vector2(-30, -60), o + Vector2(-30, -60))
			for i in 3: men.append(_man(i, o + Vector2(-32 + i * 26, -96 - i * 18), o + Vector2(-32 + i * 26, -96 - i * 18)))
		4, 5, 6:
			if main.player.sailing == null:
				var at := pp if main.zone_at(pp) == "hrim" else OP + Vector2(0, 60)
				cap = _man(-1, at + Vector2(-16, 14)); 
				for i in 2: men.append(_man(i, at + Vector2(14 + i * 14, 18)))
		8:
			var k: Array = Game.flags.get("m2men", [])
			var L := [BEACH + Vector2(176, -16), BEACH + Vector2(-190, 24), BEACH + Vector2(40, 170)]
			for i in 3:
				if i in k: men.append(_man(i, pp + Vector2(12 * i - 12, 18)))
				else:
					var c := _man(i, L[i], L[i])
					c.hp = c.mhp * 0.4
					lost_men.append({"n": c, "i": i, "p": L[i]})
			var g: Array = Game.flags.get("m2find", [])
			var F := [["Search the crates", BEACH + Vector2(168, 40), "herb", 2], ["Search the barrel", BEACH + Vector2(24, 42), "bread", 3], ["Search the boxes", BEACH + Vector2(-104, 70), "iron", 2], ["Look under the sail", BEACH + Vector2(10, 92), "silver", 1]]
			for i in F.size(): if not i in g: finds.append([i] + F[i])
		9, 10: for i in 3: men.append(_man(i, pp + Vector2(12 * i - 12, 18)))
		11, 12:
			if st == 11 or main.zone_at(pp) == "town" and pp.distance_to(dock()) < 900.0:
				cap = _man(-1, pp + Vector2(-16, 14))
				for i in 3: men.append(_man(i, pp + Vector2(12 * i - 12, 24)))
	if st == 10 or st == 11 and not beacon:
		if cap == null: cap = _man(-1, TOWER + Vector2(-26, 26), TOWER + Vector2(-26, 26))

func gather() -> void:
	var pp: Vector2 = main.player.global_position
	for c in men + [cap]:
		if c != null and is_instance_valid(c) and c.stay == Vector2.INF:
			c.global_position = pp + Vector2(randf_range(-14, 14), 10); c.state = "patrol"; c.foe = null

func _hide_people(h: bool) -> void:
	for c in men + [cap]:
		if c != null and is_instance_valid(c) and (c.stay == Vector2.INF or h):
			c.visible = not h; c.process_mode = Node.PROCESS_MODE_DISABLED if h else Node.PROCESS_MODE_INHERIT
	if not h: gather()

func crew_say(s: String) -> void:
	var c = cap if cap != null and is_instance_valid(cap) else (men[0] if not men.is_empty() else null)
	if c == null: return
	c.say(s); c.bubble_t = 4.6

# ------------------------------------------------------------------ telling it
func cine(steps: Array, cb := Callable()) -> void:
	busy = true
	var c = preload("res://scripts/cine2.gd").new()
	main.add_child(c)
	main.player.velocity = Vector2.ZERO
	c.open(main, steps, func():
		busy = false
		if cb.is_valid(): cb.call())

func card(head: String, big: String, sub: String, sub2: String, dur := 5.5) -> void:
	var tc = preload("res://scripts/title_card.gd").new()
	tc.head = head; tc.big = big; tc.sub = sub; tc.sub2 = sub2; tc.dur = dur
	var tl := CanvasLayer.new()
	tl.layer = 110; tl.offset = Vector2(Game.PX, Game.PY)
	tl.add_child(tc); main.add_child(tl)

func obj(s: String) -> void:
	if str(Game.flags.get("m2_obj", "")) == s: return
	Game.flags["m2_obj"] = s
	Game.quest_changed.emit()

func to(n: int) -> void:
	st = n
	match n:
		1: obj("The King holds an evening of music. Go to Stormhold")
		2: obj("Meet the Captain at Greenvale Harbour")
		3: obj("Sail the Crimson Crown north to Hrimfell")
		4: obj("March to the abandoned outpost")
		6: obj("Take it all back to the ship")
		7: obj("Sail home")
		8: obj("Find the men who lived  0/3")
		9: obj("Follow the tracks from the shore")
		10: obj("Follow the tracks to the old watchtower")
		11: obj("Light the beacon on the watchtower")
		12: obj("Bring the sphere to Stormhold")
	if main.mine == null and main.inside == null and not main.player.dead: Game.save_game(main.world_pos())

func goal() -> Vector2:
	match st:
		1, 12: return castle_door() + Vector2(0, 34)
		2: return dock() + Vector2(-20, -30)
		3: return hrim_pier() + Vector2(0, 340) if main.player.sailing else (ship.global_position if ship else dock())
		4, 5: return OP + Vector2(0, 14)
		6: return ship.global_position if ship else hrim_pier()
		7: return dock() + Vector2(0, -400)
		8:
			var b := BEACH
			var bd := 1e9
			for c in lost_men:
				var d: float = main.player.global_position.distance_to(c.p)
				if d < bd: bd = d; b = c.p
			return b
		9: return VILL + Vector2(-8, 46)
		10, 11: return TOWER + Vector2(0, 40)
	return Vector2.INF

# ------------------------------------------------------------------ every moment
func _process(dt: float) -> void:
	t += dt
	if main == null or main.player == null or Game.wander or not main.get("built"): return
	var pl = main.player
	var pp: Vector2 = pl.global_position
	var out: bool = main.mine == null and main.inside == null
	for k in land: land[k][0].visible = out and (land[k][1] as Vector2).distance_squared_to(pp) < 1000000.0
	_sphere(dt)
	if busy: return
	if st == 0:
		# the first mission is done and the dust has settled: the King sends word
		var ok: bool = int(Game.flags.get("m1", 0)) >= 5 and int(Game.flags.get("prologue", 0)) >= 3 and out and pl.sailing == null and not pl.dead and not pl.riding and not main.cine_on and not main.hud.blocking() and not main.hud.talking and main.fog_boss == null
		if ok:
			for e in get_tree().get_nodes_in_group("enemy"):
				if e.aggro: ok = false; break
		wait = wait + dt if ok else maxf(0.0, wait - dt)
		if wait > 14.0: _invite()
		return
	if not on(): return
	if pl.sailing != null and pl.sailing == ship:
		if not aboard: aboard = true; _hide_people(true)
	elif aboard and pl.sailing == null:
		aboard = false; _ashore(pp)
	if cap != null and is_instance_valid(cap): cap.leash = 300.0 if out else 150.0
	for c in men: if is_instance_valid(c): c.leash = 300.0 if out else 150.0
	match st:
		3: _voyage(dt, pp)
		4: _march(pp)
		5: 
			if main.mine != null and main.mine.get("k") is Dictionary: obj(main.mine.objective()[0])
			elif main.mine == null: obj("Search the abandoned outpost")
		7: _home(dt, pp)
		9:
			if not said.has("v") and pp.distance_to(VILL) < 330.0:
				said["v"] = true
				main.hud.zone_banner("THE SILENT VILLAGE", "Nobody has lived here for a long time")
				crew_say("Look at the table, sir. Fresh bread. Somebody was here this morning.")
				_spawn(VILL + Vector2(60, -10), 4, 0)
				obj("Search the silent village")
		10:
			if pp.distance_to(TOWER + Vector2(0, 30)) < 130.0: _reunion()
		11: _siege(dt, pp)
	if st == 11 and beacon and Game.night() < 0.0: pass

func _invite() -> void:
	busy = true
	main.hud.dialogue([["Royal Herald", "Sir Kael! At last. I have ridden half the kingdom to find you.", "pl_guard"],
		["Royal Herald", "His Majesty King Stefan holds an evening of music at Stormhold tonight, and he asks for you by name. The great hall is open to you.", "pl_guard"],
		["Kael", "Music. I would rather fight another jailer. Tell him I am coming.", "hero"]], func():
			busy = false
			to(1)
			card("MISSION  II", "FORGOTTEN SHORES", "An evening of music", "Go to the great hall of Stormhold, the seat of King Stefan XV"))

# ---- the hall
func _enter(m: Node2D, at: Vector2, from: Vector2, theme_: String) -> void:
	busy = true
	Sfx.play("door")
	main.lock = null
	main.fade_mode = "dither"
	main._fade(func():
		busy = false
		main.mine_from = from
		var cam: Camera2D = main.player.get_node("Cam")
		main.mine_lim = [cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom]
		if main.player.riding: main.player.dismount(true)
		main.mine = m
		m.position = at
		main.ents.add_child(m)
		m.build()
		main.player.global_position = at + m.up_pos + Vector2(0, -26)
		main.player.face = Vector2.UP
		gather()
		m.frame_cam()
		main.wx_off = true
		Music.play_theme(theme_))

func hall_talk(h: Node2D) -> void:
	if h.mode == "ball":
		cine([["m2b1", "b1"], ["m2b2", "b1"], ["m2b3", "b2"], ["m2b4", "b2"], ["m2b5", "b3"], ["m2b6", "b3"], ["m2b7", "b4"], ["m2b8", "b4"], ["m2b9", "b5"], ["m2b10", "b5"], ["m2b11", "b6"], ["m2b12", "b6"], ["m2b13", "b7"], ["m2b14", "b7"]], func():
			to(2)
			_ship(); _people()
			h.cap.say("The Crimson Crown lies at Greenvale Harbour. I will be on the pier."); h.cap.bubble_t = 5.0
			main.hud.big_text("THE CAPTAIN'S OFFER", "Meet her at Greenvale Harbour", Color("ffd98a"), 3.6, "lit"))
	else:
		cine([["m2e1", "study"], ["m2e2", "study"], ["m2e3", "study"], ["m2e4", "study_far"]], _finish)

func _finish() -> void:
	st = 13
	Game.flags.erase("m2_obj")
	for k in ["m2men", "m2find"]: Game.flags.erase(k)
	if Game.count("sphere") == 0: Game.add_item("sphere")
	Game.gold += 2500
	Game.estus_max = mini(10, Game.estus_max + 1); Game.potions = Game.estus_max
	Game.add_item("silver", 3)
	_drop_people()
	card("MISSION  II", "COMPLETE", "The shores remember", "+2500 souls  ·  Estus flask +1  ·  The sphere is yours. It wakes when %d places are found" % SPHERE_N, 6.5)
	Game.quest_changed.emit()

# ---- E, out of doors
func prompt() -> void:
	if Game.wander or busy or not on(): return
	var a := _act()
	if not a.is_empty(): main.hud.prompt(a[1], a[2])

func _act() -> Array:
	var pl = main.player
	var p: Vector2 = pl.global_position
	if pl.sailing != null: return []
	match st:
		1, 12:
			if p.distance_to(castle_door() + Vector2(0, 14)) < 36.0: return ["hall", "Enter the great hall", castle_door() + Vector2(0, -52)]
		2:
			if cap and p.distance_to(cap.global_position) < 58.0 or ship and ship.hull_dist(p) < 52.0: return ["sail", "Board the Crimson Crown", p + Vector2(0, -50)]
		3, 6:
			if ship and ship.hull_dist(p) < 46.0: return ["helm", "Take the helm · The Crimson Crown", p + Vector2(0, -50)]
		4, 5:
			if p.distance_to(OP + Vector2(0, 6)) < 30.0: return ["keep", "Enter the abandoned outpost", OP + Vector2(0, -92)]
		8:
			for c in lost_men: if p.distance_to(c.p) < 28.0: return ["man", "Help him up", c.p + Vector2(0, -46), c]
			for f in finds: if p.distance_to(f[2]) < 26.0: return ["find", f[1], f[2] + Vector2(0, -34), f]
		9:
			for f in finds: if p.distance_to(f[2]) < 26.0: return ["find", f[1], f[2] + Vector2(0, -34), f]
			if p.distance_to(VILL + Vector2(-8, 46)) < 34.0: return ["note", "Read the letter on the table", VILL + Vector2(-8, -4)]
		11:
			if not beacon and p.distance_to(TOWER + Vector2(0, 14)) < 40.0: return ["beacon", "Light the beacon", TOWER + Vector2(0, -60)]
	return []

func interact() -> bool:
	if Game.wander or busy or not on(): return false
	var a := _act()
	if a.is_empty(): return false
	match a[0]:
		"hall":
			var h = preload("res://scripts/m2_hall.gd").new()
			h.mode = "ball" if st == 1 else "court"
			_enter(h, HALL_AT, castle_door() + Vector2(0, 30), "ball" if st == 1 else "town")
		"sail":
			cine([["m2d1", "depart"], ["m2d2", "dusk_cap"]], func():
				to(3)
				main.ocean.life.pir_t = 9999.0; main.ocean.life.krak_t = 9999.0
				main.ocean.board(ship)
				_escort(true))
		"helm":
			if st == 6:
				main.ocean.board(ship); _escort(true)
				to(7)
				main.hud.subtitle("The Captain", "Everything is aboard. Take us home, Kael.", 3.6)
			else: main.ocean.board(ship); _escort(true)
		"keep":
			if st == 4: st = 5
			_enter(preload("res://scripts/m2_keep.gd").new(), KEEP_AT, OP + Vector2(0, 26), "hollow")
			get_tree().create_timer(1.2).timeout.connect(func():
				if main.mine: main.hud.zone_banner("THE ABANDONED OUTPOST", "Something else lives here now"))
		"man":
			var c: Dictionary = a[3]
			lost_men.erase(c)
			c.n.stay = Vector2.INF; c.n.hp = c.n.mhp
			men.append(c.n)
			var k: Array = Game.flags.get("m2men", [])
			k.append(c.i); Game.flags["m2men"] = k
			c.n.say(["I swallowed half the sea, sir.", "Is it... is it over? Where is the Captain?", "They took it all. I saw them take it all."][c.i]); c.n.bubble_t = 4.0
			Sfx.play("equip"); main.popup(c.p + Vector2(0, -50), "%s  %d / 3" % [MEN[c.i].to_upper(), k.size()], true, Color(0.7, 1.0, 0.7))
			if k.size() >= 3:
				to(9)
				get_tree().create_timer(2.5).timeout.connect(func():
					main.hud.dialogue([["Old Bram", "Tracks, sir. Boots, a dozen pairs, and something heavy dragged between them. They go inland.", "pl_guard"],
						["Kael", "Some of them may be ours. Stay close. We follow.", "hero"]]))
			else: obj("Find the men who lived  %d/3" % k.size())
		"find":
			var f: Array = a[3]
			finds.erase(f)
			var g: Array = Game.flags.get("m2find", [])
			g.append(f[0]); Game.flags["m2find"] = g
			Game.add_item(f[3], f[4]); Sfx.play("chest")
			main.popup(f[2] + Vector2(0, -34), "%s x%d" % [Game.ITEMS[f[3]].name.to_upper(), f[4]], false, Color("d8f0c0"))
			if f[3] == "bread": Game.potions = Game.estus_max
		"note":
			Sfx.play("ui")
			main.hud.lore("A letter, unsigned", "Third ship this season. My man in the harbour sends word before they sail, and we wait behind the fog, as agreed. The red one is next: gold from the old northern outpost. Leave the crew to the sea. Meet at the tower when it is done. - R.")
			to(10)
			get_tree().create_timer(3.0).timeout.connect(func(): crew_say("They knew. They were waiting for us, sir. And they are going to that tower."))
		"beacon": _light()
	return true

# ---- at sea
func _ashore(pp: Vector2) -> void:
	_hide_people(false)
	if st == 3 and main.zone_at(pp) == "hrim":
		_escort(false)
		to(4); _people()
		main.ocean.life.pir_t = 60.0
		crew_say("Hrimfell. Keep your hands moving, or you will lose them. The outpost is north-west of here.")
	elif st == 7:
		st = 6; _escort(false); _people()

func _follow_ship(dt: float) -> void:
	if esc == null or ship == null: return
	var want: Vector2 = ship.global_position - ship.fwd() * 210.0 + ship.fwd().orthogonal() * 150.0
	var d := want - esc.global_position
	if d.length() > 1500.0: esc.global_position = want; esc.head = ship.head
	esc.mul = 1.35 if d.length() > 260.0 else 1.0
	if d.length() > 40.0: esc.steer(dt, Vector2.from_angle(main.ocean.life.clear(esc.global_position, d.angle(), 190.0)) * clampf(d.length() / 140.0, 0.4, 1.0), d.length() > 130.0)
	else: esc.steer(dt, ship.fwd() * clampf(ship.spd / 200.0, 0.0, 1.0), false)

const TALK := [[6.0, "The Captain", "She answers to a light hand. Do not fight her, Kael."], [17.0, "Old Bram", "My brother served at that outpost. His last letter said the snow had begun to talk."],
	[30.0, "The Captain", "I have been at sea since I was eleven. The army only gave me a warmer coat."], [44.0, "Corporal Hale", "Ice on the ropes already. We are close."]]
var talk_n := 0
func _voyage(dt: float, pp: Vector2) -> void:
	if not aboard: return
	if esc == null: _escort(true)
	_follow_ship(dt)
	main.ocean.life.pir_t = maxf(main.ocean.life.pir_t, 60.0); main.ocean.life.krak_t = maxf(main.ocean.life.krak_t, 60.0)
	calm_t += dt
	if talk_n < TALK.size() and calm_t > TALK[talk_n][0] and not main.hud.talking:
		main.hud.subtitle(TALK[talk_n][1], TALK[talk_n][2], 4.4); talk_n += 1
	if not said.has("ice") and pp.distance_to(hrim_pier() + Vector2(0, 300)) < 900.0:
		said["ice"] = true
		main.hud.subtitle("The Captain", "There. Hrimfell. Bring her in slowly beside the jetty.", 4.0)

func _march(pp: Vector2) -> void:
	if not said.has("amb") and pp.distance_to(OP + Vector2(260, 260)) < 300.0 and pp.distance_to(OP) > 200.0:
		said["amb"] = true
		Sfx.play("beast_growl")
		_spawn(pp + (OP - pp).normalized() * 190.0, 4, 2)
		crew_say("Wolves! Backs together!")
	if not said.has("op") and pp.distance_to(OP) < 280.0:
		said["op"] = true
		main.hud.zone_banner("THE ABANDONED OUTPOST", "It has waited a long time")

var hunt := 0            # 0 fair wind · 1 black sails · 2 they close in
func _home(dt: float, pp: Vector2) -> void:
	if not aboard: return
	if esc == null and hunt == 0: _escort(true)
	_follow_ship(dt)
	var L = main.ocean.life
	L.krak_t = maxf(L.krak_t, 60.0)
	if hunt == 0:
		L.pir_t = maxf(L.pir_t, 60.0)
		if pp.distance_to(hrim_pier()) > 1900.0 and L.port_dist(pp) > 1300.0 and L.wide(pp, 220.0) or pp.distance_to(hrim_pier()) > 4200.0 and L.wide(pp, 160.0):
			hunt = 1; fight_t = 0.0
			_pirates(3)
			main.hud.subtitle("The Captain", "Sails behind us! Black ones! Guns, everyone to the guns!", 4.2)
			obj("Black sails! Fight them off")
			Music.play_theme("boss")
	else:
		fight_t += dt
		var alive: int = L.foes.filter(func(s): return is_instance_valid(s) and not s.dead).size()
		ship.hp = maxf(ship.hp, 60.0)
		if hunt == 1 and (alive == 0 or fight_t > 34.0):
			hunt = 2
			_pirates(3)
			main.hud.subtitle("Corporal Hale", "More of them! Two... no, three more, out of the fog!", 4.0)
			if esc:
				Sfx.play("cannon"); Sfx.play("splinter")
				esc.trader = false; esc.dead = true; esc.remove_from_group("ship")
				var e := esc; esc = null
				get_tree().create_timer(4.4).timeout.connect(func(): if is_instance_valid(e): e.queue_free())
				main.hud.toast("THE FAITHFUL IS LOST")
		if ship.hp < ship.mhp * 0.34 and fight_t > 14.0 or fight_t > 80.0: _wreck()

func _pirates(n: int) -> void:
	var L = main.ocean.life
	var c: Vector2 = ship.global_position
	var a = ship.head + PI
	for i in n:
		var p := Vector2.INF
		for j in 24:
			var q := c + Vector2.from_angle(a + (i - 1) * 0.5 + j * 0.27 * (1 if j % 2 else -1)) * (620.0 + 60.0 * i)
			if L.wide(q, 90.0): p = q; break
		if p == Vector2.INF: continue
		var s = Ship.new()
		s.main = main; s.pirate = true; s.sails = true; s.mul = 1.0
		s.setup("foe", "carrack" if i == 1 else "sloop", ["The Gallows Bride", "Red Rask's Widow", "Black Tooth"][i % 3], p, (c - p).angle())
		s.mhp = 190.0 if i == 1 else 105.0; s.hp = s.mhp
		s.ai = {"k": 0, "dmg": 9.0 + 4.0 * float(i == 1), "pay": 160, "side": 1.0 if i % 2 == 0 else -1.0, "wind": -1.0, "prey": null, "far": 0.0}
		s.rel = [1.5, 1.5]; s.aggro = true
		main.ents.add_child(s)
		L.foes.append(s)
	Sfx.play("war_horn"); Sfx.play("war_drums")

## sea_life asks before it lets a ship of Kael's go down.
func ship_lost(s) -> bool:
	if s != ship: return false
	s.hp = 60.0
	if st == 7 and hunt > 0: _wreck.call_deferred()
	return true

func _wreck() -> void:
	if busy or st != 7: return
	busy = true
	main.shake(12.0); Sfx.play("splinter"); Sfx.play("cannon")
	get_tree().create_timer(0.9).timeout.connect(func():
		var L = main.ocean.life
		for f in L.foes: if is_instance_valid(f): f.remove_from_group("ship"); f.queue_free()
		L.foes.clear(); L.balls.clear(); main.hud.boss = null
		cine([["m2a1", "hunt"], ["m2a2", "board"], ["m2a3", "storm_cap"], ["m2a4", "sink"], ["m2w1", "shore"], ["m2w2", "shore_orb"], ["m2w3", "shore_kael"]], _wake))

func _wake() -> void:
	var pl = main.player
	main.ocean.leave_ship(BEACH + Vector2(-20, 40))
	_escort(false); _ship_off(); aboard = false; hunt = 0
	Game.flags["m2men"] = []; Game.flags["m2find"] = []
	Game.hp = maxf(1.0, Game.mhp * 0.45); Game.potions = 1
	Game.bonfire = "m2_shore"
	pl.global_position = BEACH + Vector2(-20, 40)
	pl.get_node("Cam").reset_smoothing()
	Game.tod = 0.30
	to(8); _people()
	main.zone = ""
	main.hud.big_text("THE FORGOTTEN SHORE", "Search the wreck. Find the men who lived.", Color(0.75, 0.9, 1.0), 4.0, "lit")

# ---- on foot
func _spawn(c: Vector2, n: int, kind: int) -> void:
	for i in n:
		var kd: String = [["pirate", "pirate", "bandit"], ["pirate", "pirate", "thug"], ["wolf", "wolf", "wolf"]][kind][i % 3]
		var e := preload("res://scripts/enemy.gd").new()
		var p := c + Vector2.from_angle(TAU * i / n + 0.5) * randf_range(26, 60)
		if not main.ocean.dry(p): p = c
		e.setup(kd, p, main.zone_at(c), clampi(Game.lv, 2, 9))
		main.ents.add_child(e)
		e.global_position = p
		e.aggro = true; e.aggro_r = 600.0
		foes.append(e)

func _reunion() -> void:
	if busy: return
	cine([["m2t1", "tower_cap"], ["m2t2", "tower_kael"], ["m2t3", "tower_cap"]], func():
		to(11)
		if cap: cap.stay = Vector2.INF
		main.hud.toast("THE CAPTAIN IS WITH YOU AGAIN"))

func _light() -> void:
	beacon = true; waves = 0; wait = 3.0; foes.clear()
	Sfx.play("kindle"); Sfx.play("war_horn")
	main.shake(3.0)
	main.hud.big_text("THE BEACON BURNS", "Every ship can see it. So can the pirates.", Color("ffb050"), 3.6, "lit")
	obj("Hold the watchtower")

func _siege(dt: float, pp: Vector2) -> void:
	if not beacon: return
	if main.player.dead or pp.distance_to(TOWER) > 900.0: beacon = false; obj("Light the beacon on the watchtower"); return
	foes = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
	if not foes.is_empty(): wait = 2.6; return
	wait -= dt
	if wait > 0.0: return
	waves += 1
	if waves <= 3:
		var a := randf() * TAU
		_spawn(TOWER + Vector2(0, 40) + Vector2(cos(a), absf(sin(a)) * 0.8) * 210.0, 3 + waves, 1)
		Sfx.play("war_drums")
		main.hud.toast(["THEY ARE COMING", "MORE OF THEM", "RED RASK HIMSELF"][waves - 1])
		if waves == 3:
			var b = foes[0]
			b.elite = "Red Rask"; b.title = "Red Rask"; b.hp *= 3.2; b.mhp = b.hp; b.dmg *= 1.25; b.xp *= 6
			crew_say("That one signs his letters with an R!")
		wait = 2.6
	else:
		beacon = false
		cine([["m2t4", "rescue"]], func():
			main.fade_mode = "dither"
			main.player.global_position = dock() + Vector2(0, 60)
			main.player.get_node("Cam").reset_smoothing()
			Game.hp = Game.mhp; Game.potions = Game.estus_max
			Game.tod = 0.36
			main.zone = ""
			to(12); _people()
			crew_say("Home. I will not say I missed the smell. Go on, Kael. The King is waiting."))

func check() -> void:
	var m = main.mine
	if m == null or not m.has_method("complete"): return
	obj(m.objective()[0])
	if m.complete() and st == 5:
		st = 6
		main.hud.big_text("THE OUTPOST IS EMPTY", "Take it all back to the Crimson Crown", Color("ffd98a"), 3.8, "lit")
		crew_say("That is everything on my list, and one thing that is not. Back to the ship.")
		obj("Take it all back to the ship")

# ------------------------------------------------------------------ the sphere sleeps, and counts
var sph_t := 0.0
func _sphere(dt: float) -> void:
	if st < 13 or Game.flags.get("sphere_on", false): return
	sph_t -= dt
	if sph_t > 0.0: return
	sph_t = 2.0
	var n: int = Game.discovered.size()
	var step := n / 100
	if step > int(Game.flags.get("sphere_c", step)): main.hud.toast("THE SPHERE GROWS WARMER  %d / %d" % [mini(n, SPHERE_N), SPHERE_N])
	Game.flags["sphere_c"] = step
	if n >= SPHERE_N and main.mine == null and main.inside == null and not busy and not main.hud.blocking():
		Game.flags["sphere_on"] = true
		cine([["m2z1", "wake"], ["m2z2", "wake_kael"]], func():
			main.hud.big_text("THE SPHERE IS AWAKE", "The way into another world lies open", Color(0.5, 1.0, 1.0), 5.0, "felled")
			Game.save_game(main.world_pos()))

# ------------------------------------------------------------------ tracks in the sand, the beacon's fire
var trk: Node2D
var fire: Node2D
func _ready() -> void:
	trk = Node2D.new(); trk.z_index = -3; trk.draw.connect(_draw_tracks); add_child(trk)
	fire = Node2D.new(); fire.z_index = 40; fire.draw.connect(_draw_fire); add_child(fire)
	var m := CanvasItemMaterial.new(); m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED; fire.material = m

func _draw_tracks() -> void:
	if main == null or main.player == null or main.mine != null or Game.wander or not st in [8, 9, 10, 11]: return
	var pp: Vector2 = main.player.global_position
	if st >= 9: _tracks(BEACH + Vector2(-60, 110), VILL + Vector2(60, 30), pp)
	if st >= 10: _tracks(VILL + Vector2(-60, 90), TOWER + Vector2(10, 60), pp)

func _draw_fire() -> void:
	if beacon and main.mine == null:
		var o := TOWER + Vector2(0, -196)
		for i in 60:
			var u := fposmod(t * (0.8 + (i % 5) * 0.16) + i * 0.173, 1.0)
			var z := 9.0 * (1.0 - u) + 2.0
			fire.draw_rect(Rect2((o + Vector2(-26 + (i * 13) % 52 + sin(u * 6.0 + i) * 5.0, -u * (38.0 + (i % 6) * 8.0))).round(), Vector2(z, z)), Color(1.0, 0.9 - u * 0.62, 0.36 - u * 0.3, 1.0 - u * 0.6))

func _tracks(a: Vector2, b: Vector2, pp: Vector2) -> void:
	var n := int(a.distance_to(b) / 15.0)
	var d := (b - a).normalized()
	var s := d.orthogonal()
	for i in n:
		var q := a.lerp(b, float(i) / n) + s * sin(i * 0.13) * 46.0
		if q.distance_squared_to(pp) > 90000.0: continue
		for k in 3:
			var z := q + s * ((k - 1) * 11.0 + (3.0 if i % 2 else -3.0)) + d * fposmod(k * 7.3, 9.0)
			trk.draw_rect(Rect2(z.round(), Vector2(3, 5) if absf(d.y) > absf(d.x) else Vector2(5, 3)), Color(0.30, 0.20, 0.13, 0.85))
		if i % 2 == 0: trk.draw_rect(Rect2((q + s * 26.0).round(), Vector2(8, 2)), Color(0.24, 0.16, 0.11, 0.6))

func _physics_process(_dt: float) -> void: trk.queue_redraw(); fire.queue_redraw()
