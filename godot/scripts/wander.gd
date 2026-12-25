extends Node2D
## WANDERER: the free life. No quest, no king - the whole world is open from the first step.
##  · the Wanderer's Book [B]: travel anywhere, rule the sky, summon horses, ships, sworn blades and foes, bend the rules
##  · the kingdom map: point anywhere, press T, and be there
##  · the law of the realm: harm its people where someone can see it, and the crown's knights come for you (crowns 1..5)
## Kept in its own save; the story is never touched. Everything the player switches on lives in Game.flags["w"].

const E := preload("res://scripts/enemy.gd")
const TABS := ["TRAVEL", "SKY", "SUMMON", "KAEL", "ARMS", "LAW"]
const R := Rect2(40, 14, 400, 236)
const ROWS := 11
const T := 16.0

var main: Node
var pl: Node2D
var t := 0.0
# ---- the law
var stars := 0
var heat := 0.0
var last_seen := Vector2.ZERO
var lost_t := 0.0
var wave_t := 0.0
var hunters: Array = []
var folk_t := 0.0
var fire_t := 0.0
# ---- the book
var tab := 0
var sel := 0
var top := 0
var lists := {}
var mouse_was := false
var mouse_at := Vector2.ZERO
var pals: Array = []
var mask0 := -1

func on(k: String) -> bool:
	return bool(_w().get(k, false))

func _w() -> Dictionary:
	if not Game.flags.has("w"): Game.flags["w"] = {}
	return Game.flags["w"]

## Before the ships are put where they were left: the Wanderer's own.
func early() -> void:
	for id in Game.flags.get("boats", {}).keys() + [str(Game.flags.get("helm", ""))]:
		if str(id).begins_with("w_"): _my_ship(str(id).substr(2))

func _ready() -> void:
	pl = main.player
	_chart.call_deferred()
	main.sea_force = float(_w().get("season", -1.0))
	for i in int(_w().get("pals", 0)): _pal(false)

## He knows the land: every place is on his map.
func _chart() -> void:
	for p in main.pois:
		Game.discovered["%s@%d,%d" % [p[1], int(p[0].x), int(p[0].y)]] = true
	for I in main.ocean.all: Game.flags["seen_" + I.k] = true
	Game.flags["isle_seen"] = true

func hello(fresh: bool) -> void:
	main.hud.zone_banner("WANDERER", "The whole world is yours" if fresh else "The road goes on")
	main.hud.toast("The Wanderer's Book: press B" if not TouchUI.active else "The Wanderer's Book: the star button above")

# ================================================================== every frame
func _physics_process(dt: float) -> void:
	t += dt
	pl = main.player
	if pl == null: return
	if on("god") and not pl.dead:
		Game.hp = Game.mhp
		Game.exposure = 100.0
	if on("breath"): Game.st = Game.mst
	if on("rage"): Game.fury = 100.0
	var ghost := on("ghost") and main.mine == null and main.inside == null
	if mask0 < 0: mask0 = pl.collision_mask
	var want := 0 if ghost else mask0
	if pl.collision_mask != want:
		pl.collision_mask = want
		if not ghost and pl.sailing == null and not main.ocean.dry(pl.global_position) and main.water_at(pl.global_position) == 0:
			pl.global_position = land(pl.global_position)      # never left standing inside a wall
	_law(dt)
	fire_t -= dt
	if fire_t <= 0.0:
		fire_t = 0.4
		for f in main._by("fire", main.fires.values() if main.by_new("fire") else []):
			if not f.lit and f.global_position.distance_to(pl.global_position) < 250.0:
				f.lit = true          # wherever he comes, the fire is burning
				f._apply()
	folk_t -= dt
	if folk_t <= 0.0:
		folk_t = 5.0
		_folk_return()

# ================================================================== going places
## The nearest place a man can stand near p, or INF.
func land(p: Vector2, r := 16) -> Vector2:
	var S = main.ocean
	if S.dry(p): return p
	var c := (p / T).floor()
	for k in range(1, r + 1):
		for dy in range(-k, k + 1):
			for dx in range(-k, k + 1):
				if maxi(absi(dx), absi(dy)) != k: continue
				var q := (c + Vector2(dx, dy)) * T + Vector2(8, 10)
				if S.dry(q): return q
	return Vector2.INF

func _water(p: Vector2, r := 40) -> Vector2:
	var S = main.ocean
	# a keel needs room: water all round
	for k in range(0, r + 1, 2):
		for i in maxi(1, k * 4):
			var q := p + Vector2.from_angle(TAU * i / maxf(1.0, k * 4.0)) * k * T
			var ok: bool = S.open_water(q)
			for a in 8:
				if not ok: break
				ok = S.open_water(q + Vector2.from_angle(a * PI / 4.0) * 88.0)
			if ok: return q
	return Vector2.INF

func _my_ship(kind: String) -> Node:
	for s in main.ocean.ships:
		if s.id == "w_" + kind: return s
	var sp: Vector2 = main.ocean.ships[0].global_position if not main.ocean.ships.is_empty() else Vector2.ZERO
	return main.ocean._ship("w_" + kind, kind, "The Wanderer's " + ("Carrack" if kind == "carrack" else "Sloop"), sp, 0.0)

## Anywhere at all: dry ground on foot, deep water at the helm of the Wanderer's sloop.
func go(p: Vector2, nm := "") -> void:
	if pl.dead: return
	var S = main.ocean
	p = p.clamp(S.OPEN.position + Vector2(400, 400), S.OPEN.end - Vector2(400, 400))
	var q := land(p, 10)
	var w := Vector2.INF
	if q == Vector2.INF: w = _water(p)
	if q == Vector2.INF and w == Vector2.INF: q = land(p, 40)
	if q == Vector2.INF and w == Vector2.INF:
		main.hud.toast("NO WAY TO STAND OR SAIL THERE")
		Sfx.play("deny")
		return
	Sfx.play("whistle", -10.0)
	main.fade_mode = "diamond"
	main._fade(func():
		main.step_out()
		if pl.sailing: S.leave_ship(pl.global_position)
		pl.velocity = Vector2.ZERO
		if q != Vector2.INF:
			pl.global_position = q
			pl.visible = true
		else:
			var s := _my_ship("sloop")
			s.global_position = w
			s.spd = 0.0
			s.trail.clear()
			S.board(s)
		main.lock = null
		pl.get_node("Cam").reset_smoothing()
		main.zone = ""
		main.cull_t = 0.0
		for k in pals:
			if is_instance_valid(k): k.global_position = pl.global_position + Vector2(-14, 8)
		if stars > 0: _give_up()
		Game.save_game(main.world_pos()))
	if nm != "": main.hud.toast("You travel to %s" % nm)

func nice(s: String) -> String:
	var o: Array = []
	for w in s.to_lower().split(" "): o.append(w if w == "of" else "-".join(Array(w.split("-")).map(func(q): return q.capitalize())))
	return " ".join(o)

func _places() -> Array:
	var a: Array = []
	for z in main.ZN:
		var c: Vector2 = main.villages[z].c + Vector2(0, 52)
		a.append([nice(main.ZTITLE[z]), "The heart of the region. Danger level %d." % main.ZLV[z], func(): _to(c, nice(main.ZTITLE[z]))])
	if main.castle:
		var gt: Vector2 = main.castle.position + main.Castle.GATE + Vector2(0, 46)
		a.append(["Stormhold Castle", "The seat of King Stefan XV.", func(): _to(gt, "Stormhold")])
	a.append(["The Coliseum of Blood", "Wager your souls against its champions.", func(): _to(main.AR_POS + Vector2(0, 44), "the Coliseum")])
	for z: String in main.RC:
		var rp: Vector2 = main.RC[z][0] + Vector2(0, 46)
		a.append([main.RC[z][1], "Nine horses, one purse. " + ("Racing under the oaks." if z == "town" else "Racing on the frozen north."), func(): _to(rp, main.RC[z][1])])
	if main.home_pos != Vector2.INF: a.append(["Kael's House", "Four walls of your own.", func(): _to(main.home_pos + Vector2(0, 26), "your house")])
	if main.uw_gate_pos != Vector2.INF: a.append(["The Goblin Hole", "Something stirs below.", func(): _to(main.uw_gate_pos + Vector2(0, 44), "the Goblin Hole")])
	for I in main.ocean.all:
		var pr := Vector2.INF
		for P in main.ocean.piers:
			if P.isle == I.k: pr = P.p
		if pr == Vector2.INF: pr = I.rect.get_center()
		a.append([nice(main.ZTITLE[I.k]), (str(main.Wild.D[I.k].e) + "." if main.Wild.D.has(I.k) else "An island far out at sea."), func(): _to(pr, nice(main.ZTITLE[I.k]))])
	a.append(["The Open Sea", "At the helm of your own sloop, with nothing but water around.", func(): _to(Vector2(-9000, main.WORLD.y * 0.45), "the open sea")])
	for d in main.dungeon_specs:
		a.append([str(d[1]), "The door of a dungeon.", func(): _to((d[3] as Vector2) + Vector2(0, 40), str(d[1]))])
	return a

func _to(p: Vector2, nm: String) -> void:
	_shut()
	go(p, nm)

# ================================================================== summoning
func _spot(a: float, b: float) -> Vector2:
	for i in 40:
		var q := pl.global_position + Vector2.from_angle(randf() * TAU) * randf_range(a, b)
		if main.ocean.dry(q): return q
	return Vector2.INF

func _foes(kinds: Array, n: int) -> void:
	if not _outside(): return
	_shut()
	var z: String = main.zone if main.zone != "" else "town"
	var made := 0
	for i in n:
		var p := _spot(95.0, 170.0) if n > 1 else _spot(75.0, 105.0)
		if p == Vector2.INF: continue
		var e = E.new()
		e.setup(kinds[i % kinds.size()], p, z, clampi(int(main.ZLV.get(z, 3)), 1, 12))
		e.add_to_group("w_foe")
		main.ents.add_child(e)
		main.dust(p, 8)
		e.aggro = not e.is_boss
		made += 1
	if made > 0: Sfx.play("beast_roar" if n < 3 else "goblin_shriek")
	else: _no("NO ROOM FOR THEM HERE")

func _no(s: String) -> void:
	Sfx.play("deny")
	main.hud.toast(s)

func _outside() -> bool:
	if main.mine or main.inside or pl.sailing:
		_no("ON OPEN GROUND ONLY")
		return false
	return true

func _pal(tell := true) -> void:
	pals = pals.filter(func(k): return is_instance_valid(k))
	if pals.size() >= 3:
		_no("THREE BLADES ARE SWORN TO YOU ALREADY")
		return
	var k = preload("res://scripts/companion.gd").new()
	var z: String = ["town", "forest", "desert"][pals.size()]
	var p := land(pl.global_position + Vector2(-18.0 + 18.0 * pals.size(), 14))
	k.setup_knight(z, 6 + Game.lv / 4, p if p != Vector2.INF else pl.global_position, pals.size() + 5)
	k.side = -1.0 if pals.size() % 2 == 1 else 1.0
	k.add_to_group("w_pal")
	main.ents.add_child(k)
	k.title_n = ["Sergeant Doran", "Dame Elsa", "Sir Tybalt"][pals.size()]
	k.npc_name = k.title_n
	pals.append(k)
	_w()["pals"] = pals.size()
	if tell:
		k.say("My sword is yours.")
		main.dust(k.global_position, 8)
		Sfx.play("equip")

func _ship_here(kind: String) -> void:
	if main.mine or main.inside: _no("ON THE SHORE ONLY"); return
	var w := _water(pl.global_position, 46)
	if w == Vector2.INF: _no("NO WATER DEEP ENOUGH NEAR HERE"); return
	_shut()
	var s := _my_ship(kind)
	if pl.sailing == s: return
	if pl.sailing: main.ocean.leave_ship(pl.global_position)
	s.global_position = w
	s.spd = 0.0
	s.trail.clear()
	main.ocean.board(s)
	pl.get_node("Cam").reset_smoothing()
	Sfx.play("sail")

func _raid() -> void:
	if not _outside(): return
	var st: Array = []
	var bd := 700.0
	for s in main.settles:
		var d: float = (s[0] as Vector2).distance_to(pl.global_position)
		if d < bd: bd = d; st = s
	if st.is_empty(): _no("NO VILLAGE NEARBY"); return
	_shut()
	main.raid_force(st)

func _clear() -> void:
	_shut()
	for e in get_tree().get_nodes_in_group("w_foe") + main.raid_mobs:
		if is_instance_valid(e):
			main.dust(e.global_position, 6)
			e.queue_free()
	main.raid_mobs = []
	main.hud.boss = null
	main.fog_boss = null

# ================================================================== the law
## Blows from Kael that land on people. c: centre, dir ZERO = all round. Children, and those the realm's story needs, are never touched.
func hit_folk(c: Vector2, r: float, dir: Vector2, cone: float, dmg: float, seen := {}) -> int:
	if on("peace") or main.mine or main.inside: return 0
	var n := 0
	for f in get_tree().get_nodes_in_group("npc_t"):
		if f.dead or not f.visible or seen.has(f) or f.kid or f.npc_name != "" or f.process_mode == Node.PROCESS_MODE_DISABLED: continue
		var d: Vector2 = f.global_position - c
		if d.length() > r + 5.0 or dir != Vector2.ZERO and d.length() > 6.0 and absf(dir.angle_to(d)) > cone: continue
		seen[f] = true
		var kn: bool = f.is_in_group("knight")
		f.take_hit(dmg, pl.global_position, pl)
		main.sparks(f.global_position + Vector2(0, -10), 4)
		_crime((0.9 if kn else 0.7) if f.dead else (0.4 if kn else 0.25), f)
		if f.dead: Game.add_curse(0.6)
		n += 1
	return n

func _crime(v: float, victim: Node2D) -> void:
	if on("nolaw"): return
	var eyes := 0
	for f in get_tree().get_nodes_in_group("npc_t"):
		if f == victim and f.dead or f.dead or not f.visible or f.is_in_group("companion"): continue
		if f.global_position.distance_to(victim.global_position) < 230.0: eyes += 1
	if eyes == 0 and stars == 0:
		if victim.dead: main.hud.toast("Nobody saw it.")
		return
	heat = minf(5.0, heat + v * (1.0 if stars < 3 else 0.6))
	lost_t = 0.0
	last_seen = pl.global_position
	_rise(clampi(int(ceilf(heat)), 1, 5))

func _rise(n: int) -> void:
	if n <= stars: return
	stars = n
	heat = maxf(heat, float(n) - 0.99)
	wave_t = minf(wave_t, 2.5)
	last_seen = pl.global_position
	lost_t = 0.0
	Sfx.play("war_horn", -4.0)
	main.hud.toast(["", "The knights of the crown are after you!", "Riders carry your name to every village.", "The crown has sworn to have your head.", "The King's champions take up the hunt.", "THE WHOLE REALM IS HUNTING YOU"][n])
	main.hud.hint("law", "THE LAW", "Harm the people of the realm where others can see it, and its knights come for you. The crowns at the top of the screen show how badly they want you. Break away and stay out of sight until the crowns fade, or pay the fine in the Wanderer's Book. Nobody hunts a man nobody saw.")

## Would this knight go for Kael now?
func after(k: Node2D) -> bool:
	if stars <= 0 or pl == null or pl.dead or pl.sailing or main.mine or main.inside or k.is_in_group("companion"): return false
	var d := k.global_position.distance_to(pl.global_position)
	var sight: float = 300.0 * clampf(main.stealth.vis, 0.22, 1.15)
	return d < (380.0 if k.foe == pl else sight)

func fine() -> int:
	return 400 * stars

func _law(dt: float) -> void:
	hunters = hunters.filter(func(k): return is_instance_valid(k))
	if stars <= 0:
		for k in hunters:
			if k.global_position.distance_to(pl.global_position) > 330.0: k.queue_free()
			elif k.state == "patrol": k.post = pl.global_position + (k.global_position - pl.global_position).normalized() * 700.0; k.target = k.post; k.wait = 0.0; k.speed = 60.0
		return
	if pl.dead: return
	var close := false
	for k in main.knights + hunters:
		if is_instance_valid(k) and not k.dead and k.foe == pl: close = true
	if close:
		lost_t = 0.0
		last_seen = pl.global_position
	else:
		lost_t += dt
		if lost_t > 14.0:
			lost_t = 7.0
			stars -= 1
			heat = float(stars)
			if stars <= 0:
				_give_up()
				main.hud.toast("The crown has lost your trail.")
				Sfx.play("objective")
				return
	wave_t -= dt
	if wave_t > 0.0 or main.mine or main.inside or pl.sailing: return
	wave_t = 6.0
	var alive := 0
	for k in hunters:
		if not k.dead: alive += 1
		if k.global_position.distance_to(pl.global_position) > 1000.0: k.queue_free()
		elif not k.dead and k.foe != pl:
			# they comb the ground where he was last seen
			k.post = last_seen + Vector2.from_angle(randf() * TAU) * randf_range(10, 150)
			k.target = k.post; k.wait = 0.0
	var most: int = [0, 1, 3, 5, 7, 9][stars]
	for i in mini(2 if stars < 4 else 3, most - alive): _hunter(i == 0 and stars >= 4)

func _hunter(champion: bool) -> void:
	for i in 24:
		var p := last_seen + Vector2.from_angle(randf() * TAU) * randf_range(290.0, 360.0)
		if not main.ocean.dry(p) or p.distance_to(pl.global_position) < 265.0: continue
		var k = preload("res://scripts/knight.gd").new()
		var z: String = main.zone if main.zone in ["forest", "desert", "snow"] else "town"
		k.setup_knight(z, clampi(1 + stars + Game.lv / 8, 2, 14), p, randi() % 18)
		k.hunter = true
		if champion:
			k.champion = true
			k.mhp *= 2.2; k.hp = k.mhp; k.dmg *= 1.5
			k.title_n = "The King's Champion"
		main.ents.add_child(k)
		k.post = last_seen; k.target = last_seen; k.wait = 0.0
		hunters.append(k)
		return

func _give_up() -> void:
	stars = 0; heat = 0.0; lost_t = 0.0
	for k in main.knights + hunters:
		if is_instance_valid(k) and k.foe == pl:
			k.foe = null; k.state = "patrol"; k.atk_wind = 0.0

func died() -> void:
	_give_up()
	for k in hunters: if is_instance_valid(k): k.queue_free()
	hunters = []

## Do people run from him? While the crown hunts him, yes.
func feared(p: Vector2) -> bool:
	return stars >= 2 and pl != null and main.stealth.vis > 0.3 and p.distance_to(pl.global_position) < 90.0

## Life goes on: some time later, out of his sight, somebody else lives in the house.
func _folk_return() -> void:
	for f in main.ents.get_children():
		if f.get("die_t") == null or not f.dead or f.is_in_group("knight") or f.get("pl_tint") == null: continue
		if f.die_t < 40.0 and f.global_position.distance_to(pl.global_position) < 500.0: continue
		if f.global_position.distance_to(pl.global_position) < 360.0 or f.home.distance_to(pl.global_position) < 360.0: continue
		f.dead = false; f.remove_from_group("fallen"); f.hp = f.mhp; f.die_t = 0.0; f.fear = 0.0; f.hidden_t = 0.0; f.abed = false
		f.global_position = f.home
		f.target = f.home
		f.add_to_group("villager")
		if not f.kid: f.add_to_group("npc_t")
		if not f in f.group: f.group.append(f)
		for c in f.get_children():
			if c is CollisionShape2D: c.set_deferred("disabled", false)
		f.queue_redraw()

# ================================================================== the book
func open() -> void:
	var h = main.hud
	h.menu = "book"
	h.menu_t = 0.0
	mouse_was = true
	lists.clear()
	_fix()
	Sfx.play("ui")

func _shut() -> void:
	main.hud.menu = ""
	main.hud.menu_t = -1.0

func _flip(k: String) -> void:
	_w()[k] = not on(k)
	Sfx.play("lock" if on(k) else "unlock")

## One row: [name, what it does, do, state (optional)]
func rows() -> Array:
	if lists.has(tab): return lists[tab]
	var a: Array = []
	var sw := func(nm: String, k: String, ds: String): a.append([nm, ds, func(): _flip(k), func(): return "ON" if on(k) else "off"])
	match tab:
		0: a = _places()
		1:
			for q in [["Dawn", 0.27], ["Morning", 0.36], ["High Noon", 0.5], ["Golden Evening", 0.69], ["Dusk", 0.78], ["Midnight", 0.0]]:
				a.append([q[0], "Turn the sun and the moon.", func(): Game.tod = q[1]; main.amb.color = Game.ambient(); Sfx.play("bell")])
			sw.call("Time Stands Still", "stop", "The hour you chose never passes.")
			for q in [["Clear Sky", "clear"], ["Clouds", "cloudy"], ["Soft Rain", "light"], ["Heavy Rain", "heavy"], ["Thunderstorm", "storm"]]:
				a.append([q[0], "Rain falls as snow in the north and as sand in the desert.", func(): _sky(q[1]), func(): return "NOW" if main.wx_state == q[1] else ""])
			for q in [["Summer", 0.5], ["Autumn", 1.5], ["Winter", 2.5], ["Spring", 3.5], ["Seasons Turn by Themselves", -1.0]]:
				a.append([q[0], "The leaves, the grass and the water follow the season.", func(): _w()["season"] = q[1]; main.sea_force = q[1]; Sfx.play("lock"), func(): return "NOW" if is_equal_approx(main.sea_force, q[1]) else ""])
			a.append(["The Blood Moon", "The sky turns red. The dead are stronger, and they hunt.", func(): Game.day += (3 - Game.day % 3) % 3; Game.tod = 0.92; _shut()])
		2:
			a.append(["Shadowmane", "Your warhorse, wherever you are. H climbs into the saddle.", func(): if _outside(): _shut(); pl.whistle(main.hud)])
			a.append(["A Sloop", "Fast and nimble. Needs deep water nearby.", func(): _ship_here("sloop")])
			a.append(["A Carrack", "Heavy, with ten guns. Needs deep water nearby.", func(): _ship_here("carrack")])
			a.append(["A Sworn Blade", "A knight who follows you and fights for you. Up to three.", func(): _pal(), func(): return "%d / 3" % pals.filter(func(k): return is_instance_valid(k)).size()])
			a.append(["Send the Blades Home", "Your companions go their own way.", func(): _pals_home()])
			for q in [["A Wolf Pack", ["wolf"], 5], ["Bandits", ["bandit", "rogue", "thug"], 5], ["The Restless Dead", ["skel", "ghoul"], 6], ["An Orc Warband", ["orc", "goblin", "goblin"], 6], ["Two Trolls", ["troll"], 2],
				["A Witches' Coven", ["witch"], 4], ["Fallen Knights", ["knight"], 4], ["Fiends of the Pit", ["fiend", "imp", "imp"], 6], ["Ice Bears", ["polarbear"], 3]]:
				a.append([q[0], "They come for you at once.", func(): _foes(q[1], q[2])])
			for k in E.BOSS: a.append([E.BOSS[k][0], "A lord of the Twelve Wounds. Be ready.", func(): _foes([k], 1)])
			a.append(["Raiders on the Village", "The bells ring. Its knights take up arms.", _raid])
			a.append(["Banish Them All", "Everything you called is gone.", _clear])
		3:
			sw.call("Cannot Be Killed", "god", "No blade, cold or water can harm Kael.")
			sw.call("Endless Breath", "breath", "Run, swim and roll without tiring.")
			sw.call("Endless Fury", "rage", "The weapon art is always ready.")
			sw.call("Hand of Wrath", "wrath", "Every blow lands five times as hard.")
			sw.call("Swift as Wind", "swift", "Kael and Shadowmane are far faster.")
			sw.call("Walk Through Walls", "ghost", "Cliffs, houses and trees are no obstacle.")
			a.append(["Heal", "Health, breath and flasks are full.", func(): Game.hp = Game.mhp; Game.st = Game.mst; Game.potions = Game.estus_max; main.heal_fx(pl.global_position); Sfx.play("potion")])
			a.append(["+5000 Souls", "Coin of the dead.", func(): Game.gold += 5000; Sfx.play("coin"), func(): return str(Game.gold)])
			for q in [["Young Kael", 1], ["Seasoned Kael", 20], ["Mighty Kael", 50], ["Legend", 99]]:
				a.append([q[0], "Soul level %d." % q[1], func(): Game.set_level(q[1]); Sfx.play("level"), func(): return "NOW" if Game.lv == q[1] else ""])
			a.append(["Wash Off the Curse", "The red leaves his eyes.", func(): Game.curse = 0.0; Sfx.play("rest"), func(): return "%d" % int(Game.curse)])
		4:
			for k in Game.WORDER:
				a.append([Game.WEAPONS[k].name, Game.WEAPONS[k].desc, func(): Game.weapon = k; Sfx.play("equip"), func(): return "IN HAND" if Game.weapon == k else "+%d" % int(Game.wlv.get(k, 0))])
			a.append(["Reinforce the Weapon", "One step sharper, up to +6. Free of charge.", func(): Game.wlv[Game.weapon] = mini(6, Game.wl() + 1); Sfx.play("level"), func(): return "+%d" % Game.wl()])
			for k in Game.ITEMS:
				if Game.ITEMS[k].cat == "ring":
					a.append([Game.ITEMS[k].name, Game.ITEMS[k].desc, func(): _ring(k), func(): return "WORN" if Game.ring_on(k) else ""])
			for k in ["herb", "ember", "stoneskin", "blood_crystal"]:
				a.append([Game.ITEMS[k].name + " x5", Game.ITEMS[k].desc, func(): Game.add_item(k, 5); Sfx.play("coin"), func(): return str(Game.count(k))])
		5:
			a.append(["Pay the Fine", "The crown forgets, for a price: 400 souls for each crown.", func(): _pay(), func(): return "%d" % fine() if stars > 0 else "nothing owed"])
			sw.call("Above the Law", "nolaw", "No knight will ever hunt you.")
			sw.call("Gentle Hand", "peace", "Your blade passes harmlessly by townsfolk and knights.")
			for n in range(1, 6):
				a.append(["Wanted: %s" % ["one crown", "two crowns", "three crowns", "four crowns", "five crowns"][n - 1], "Let them come.", func(): _want(n)])
	lists[tab] = a
	return a

func _sky(s: String) -> void:
	main.wx_state = s
	main.wx_t = 900.0
	main.wx_k = main.WX_LEVEL[s]
	main.wx_cloud = main.WX_CLOUD[s]
	Sfx.play("thunder" if s == "storm" else "lock")

func _ring(k: String) -> void:
	if Game.ring_on(k): Game.rings[Game.rings.find(k)] = ""
	else:
		if Game.count(k) == 0: Game.add_item(k)
		var i := Game.rings.find("")
		Game.rings[i if i >= 0 else 0] = k
	Game.recalc()
	Sfx.play("equip")

func _pay() -> void:
	if stars <= 0: _no("THE CROWN WANTS NOTHING OF YOU"); return
	if Game.gold < fine(): _no("NOT ENOUGH SOULS"); return
	Game.gold -= fine()
	_give_up()
	Sfx.play("buy")
	main.hud.toast("The fine is paid. Walk free.")

func _want(n: int) -> void:
	if on("nolaw"): _no("YOU STAND ABOVE THE LAW"); return
	_shut()
	if n < stars: stars = 0
	_rise(n)

func _pals_home() -> void:
	for k in pals:
		if is_instance_valid(k): main.dust(k.global_position, 8); k.queue_free()
	pals = []
	_w()["pals"] = 0
	Sfx.play("unlock")

func _fix() -> void:
	var n := rows().size()
	sel = clampi(sel, 0, n - 1)
	top = clampi(top, maxi(0, sel - ROWS + 1), sel)
	top = clampi(top, 0, maxi(0, n - ROWS))

func _tab_r(i: int) -> Rect2:
	return Rect2(R.position.x + 8 + i * 64.0, R.position.y + 26, 62, 15)
func _row_r(i: int) -> Rect2:
	return Rect2(R.position.x + 8, R.position.y + 48 + i * 15.0, 214, 14)
const UP_R := Rect2(268, 206, 30, 18)
const DN_R := Rect2(304, 206, 30, 18)
const DO_R := Rect2(342, 206, 90, 18)

func input(h: Node) -> void:
	if h.menu_t < 0.2: return
	var n := rows().size()
	var o := sel
	var go_ := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("confirm")
	var ds := int(Input.is_action_just_pressed("right")) - int(Input.is_action_just_pressed("left"))
	if Input.is_action_just_pressed("up"): sel = posmod(sel - 1, n)
	if Input.is_action_just_pressed("down"): sel = posmod(sel + 1, n)
	if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("book"):
		_shut()
		Sfx.play("ui")
		return
	var m: Vector2 = h.bars.get_local_mouse_position()
	var click := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if m.distance_to(mouse_at) > 1.0 or click and not mouse_was:
		mouse_at = m
		for i in ROWS:
			if top + i < n and _row_r(i).has_point(m):
				if click and not mouse_was:
					# a finger picks first and acts on the second tap; a mouse has already hovered
					go_ = not TouchUI.active or sel == top + i
				sel = top + i
	if click and not mouse_was:
		for i in TABS.size():
			if _tab_r(i).grow(1).has_point(m): ds = i - tab
		if UP_R.grow(3).has_point(m): sel = maxi(0, sel - ROWS + 1)
		if DN_R.grow(3).has_point(m): sel = mini(n - 1, sel + ROWS - 1)
		if DO_R.grow(3).has_point(m): go_ = true
	mouse_was = click
	if ds != 0:
		tab = posmod(tab + ds, TABS.size())
		sel = 0; top = 0
		Sfx.play("ui")
		return
	if sel != o:
		Sfx.play("ui", -6.0)
	_fix()
	if go_: rows()[sel][2].call()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and main.hud.menu == "book" and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		wheel(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
		get_viewport().set_input_as_handled()

func wheel(d: int) -> void:
	top = clampi(top + d, 0, maxi(0, rows().size() - ROWS))
	sel = clampi(sel, top, mini(rows().size() - 1, top + ROWS - 1))

func draw_book(h: Node) -> void:
	var b: Control = h.bars
	var a := clampf(h.menu_t * 5.0, 0.0, 1.0)
	b.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.01, 0.02, 0.45 * a))
	b.draw_rect(R, Color(0.05, 0.035, 0.035, 0.95))
	Puppet.box(b, R, Color(0.6, 0.42, 0.2))
	Puppet.box(b, R.grow(-3), Color(0.32, 0.2, 0.12, 0.9))
	h._txt("THE WANDERER'S BOOK", R.position + Vector2(10, 18), Color(0.96, 0.78, 0.45), Game.font_h, 14)
	var ck: String = Game.clock() + "  ·  " + main.season_name()
	h._txt(ck, Vector2(R.end.x - 10 - h._w(ck), R.position.y + 16), Color(0.7, 0.62, 0.5))
	for i in TABS.size():
		var q := _tab_r(i)
		var on_ := i == tab
		b.draw_rect(q, Color(0.42, 0.1, 0.1) if on_ else Color(0.1, 0.07, 0.07))
		Puppet.box(b, q, Color("e8b050") if on_ else Color(0.35, 0.25, 0.16))
		h._ctxt(TABS[i], q.get_center().x, q.end.y - 4, Color("fff0d0") if on_ else Color("9a8a74"))
	var L := rows()
	for i in ROWS:
		if top + i >= L.size(): break
		var q := _row_r(i)
		var r: Array = L[top + i]
		var on_ := top + i == sel
		if on_:
			b.draw_rect(q, Color(0.36, 0.2, 0.1, 0.6))
			Puppet.box(b, q, Color(0.75, 0.52, 0.25))
		var st: String = str(r[3].call()) if r.size() > 3 else ""
		if st != "": h._txt(st, Vector2(q.end.x - 5 - h._w(st), q.end.y - 4), Color("9ad08a") if st in ["ON", "NOW", "WORN", "IN HAND"] else Color("8a7a6a"))
		var nm: String = r[0]
		while h._w(nm) > 150.0 and nm.length() > 4: nm = nm.substr(0, nm.length() - 2)
		h._txt(nm if nm == r[0] else nm + "…", Vector2(q.position.x + 6, q.end.y - 4), Color("f3e6c0") if on_ else Color("b0a088"))
	if L.size() > ROWS:
		var sb := Rect2(R.position.x + 225, R.position.y + 48, 2, ROWS * 15.0)
		b.draw_rect(sb, Color(0.2, 0.14, 0.1))
		b.draw_rect(Rect2(sb.position.x, sb.position.y + sb.size.y * top / L.size(), 2, sb.size.y * ROWS / L.size()), Color(0.75, 0.52, 0.25))
	# ---- the page on the right
	var x := R.position.x + 236
	var cur: Array = L[sel]
	var y := R.position.y + 60
	for s in h._wrap(cur[0], 150):
		h._txt(s, Vector2(x, y), Color("ffd890"), Game.font_m, 9)
		y += 12
	b.draw_line(Vector2(x, y - 4), Vector2(R.end.x - 10, y - 4), Color(0.5, 0.36, 0.2), 1.0)
	y += 8
	for s in h._wrap(cur[1], 150):
		h._txt(s, Vector2(x, y), Color("c8b898"))
		y += 11
	if tab == 0:
		y += 6
		for s in h._wrap("Or open the map, point anywhere at all, and press T." if not TouchUI.active else "Or open the map, tap anywhere at all, and tap the boot.", 150):
			h._txt(s, Vector2(x, y), Color("8a7a6a"))
			y += 11
	if tab == 5:
		crowns(b, Vector2(x + 40, y + 14))
	for q in [[UP_R, "▲"], [DN_R, "▼"], [DO_R, "GO" if tab == 0 else "DO IT"]]:
		b.draw_rect(q[0], Color(0.42, 0.1, 0.1) if q[0] == DO_R else Color(0.14, 0.1, 0.09))
		Puppet.box(b, q[0], Color("e8b050") if q[0] == DO_R else Color(0.45, 0.32, 0.18))
		var c: Vector2 = q[0].get_center()
		if q[0] == DO_R: h._ctxt(q[1], c.x, c.y + 3, Color("fff0d0"))
		else:
			var s := -1.0 if q[0] == UP_R else 1.0
			Puppet.poly(b, PackedVector2Array([c + Vector2(-5, -3 * s), c + Vector2(5, -3 * s), c + Vector2(0, 4 * s)]), Color("e8d4a8"))
	var help := "A/D page · W/S choose · E do · B close" if not TouchUI.active else "Tap a line to choose it, tap again to do it"
	h._txt(help, Vector2(R.position.x + 12, R.end.y - 7), Color(0.6, 0.5, 0.38))

## Five crowns: how badly the realm wants him. They flicker while its knights have lost him.
func crowns(b: Control, c: Vector2) -> void:
	for i in 5:
		var on_ := i < stars
		var p := (c + Vector2((i - 2) * 15.0, 0)).round()
		var g := Color("ffce4a") if on_ else Color(0.16, 0.12, 0.12, 0.85)
		if on_ and lost_t > 1.0 and i == stars - 1 and int(t * 5.0) % 2 == 0: g = Color(0.55, 0.42, 0.2)
		var dk := Color(0.05, 0.03, 0.03, 0.9)
		b.draw_rect(Rect2(p + Vector2(-6, -5), Vector2(13, 10)), Color(dk, 0.55))
		for q in [[-5, -3, 2, 6], [4, -3, 2, 6], [-1, -4, 3, 7], [-5, 0, 11, 3], [-3, -1, 2, 2], [2, -1, 2, 2]]:
			b.draw_rect(Rect2(p + Vector2(q[0], q[1]), Vector2(q[2], q[3])), g)
		if on_:
			b.draw_rect(Rect2(p + Vector2(-5, 2), Vector2(11, 1)), g.darkened(0.4))
			b.draw_rect(Rect2(p + Vector2(0, 0), Vector2(1, 1)), Color("c0202a"))

func draw_law(h: Node) -> void:
	crowns(h.bars, Vector2(240, 22))
	var s := "THEY SEARCH FOR YOU" if lost_t > 1.0 else "WANTED BY THE CROWN"
	h._ctxt(s, 240, 36, Color("ffb070") if lost_t <= 1.0 else Color("b0a088"))

func law_key() -> Array:
	return [stars, lost_t > 1.0, int(t * 5.0) if lost_t > 1.0 else 0]
