extends Node
## Films vertical clips for the Shorts. --vid=<scout|swim|sea|horse>  (run with --write-movie for the real thing)
var main: Node
var pl: Node2D
var cam: Camera2D
var f0 := 0
var wx := "clear"
var calm := true
var pins := {}      # ship -> [offset from Kael's ship, heading]: keeps both in a narrow frame
func w(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func fr() -> void: await get_tree().process_frame
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/home/claude/vid/sc_%s.png" % n)
func key(k: int, d: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k; ev.keycode = k; ev.pressed = d
	Input.parse_input_event(ev)
func tap(k: int) -> void:
	key(k, true); await w(0.07); key(k, false)
func dir(v: Vector2) -> void:
	for a in [["right", v.x], ["left", -v.x], ["down", v.y], ["up", -v.y]]:
		if a[1] > 0.1: Input.action_press(a[0], minf(1.0, a[1]))
		else: Input.action_release(a[0])
func cut(n: String) -> void: f0 = Engine.get_process_frames(); print("CLIP ", n, " ", f0)
func end(n: String) -> void: print("END ", n, " ", Engine.get_process_frames())
func mark(n: String) -> void: print("MARK ", n, " ", Engine.get_process_frames() - f0)
func layers(n: Node) -> Array:
	var L := [n] if n is CanvasLayer else []
	for c in n.get_children(): L += layers(c)
	return L
func _process(_d: float) -> void:
	if main == null or main.player == null: return
	Game.hp = Game.mhp
	if calm:
		main.wx_state = wx; main.wx_t = 999.0
		if wx == "clear": main.wx_k = 0.0; main.wx_cloud = 0.0
	for f in pins.keys():
		if not is_instance_valid(f) or f.dead: pins.erase(f); continue
		f.global_position = pl.sailing.global_position + pins[f][0]
		f.head = pins[f][1]; f.spd = 60.0; f.ai.wind = -1.0
	for cl in layers(main.hud): cl.visible = false
	if main.fx: main.fx.pops = main.fx.pops.filter(func(q): return str(q.t).is_valid_int())
	if main.story and main.story.get("ui"): main.story.ui.visible = false
func no_foes() -> void:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(pl.global_position) < 1500: e.queue_free()
func go(p: Vector2, tod: float) -> void:
	Game.tod = tod
	pl.crouch = false; pl.velocity = Vector2.ZERO
	pl.global_position = p
	cam.reset_smoothing()
	await w(1.0)
	no_foes()
	pl.global_position = p; cam.reset_smoothing()
	await w(0.4)
func _ready() -> void:
	process_priority = 100
	run()
## North banks: open ground with a broad sheet of water just below it.
func banks() -> Array:
	var R := []
	var M: int = main.MW
	for y in range(130, main.MH - 130, 2):
		for x in range(130, M - 130, 4):
			if main.mat[y * M + x] >= 17 or main.mat[(y + 1) * M + x] < 17 or main.mat[(y + 5) * M + x] < 17: continue
			var n := 0
			for dx in range(-7, 8):
				if main.mat[(y + 1) * M + x + dx] >= 17 or main.mat[(y + 2) * M + x + dx] >= 17: n += 1
				if main.mat[(y + 5) * M + x + dx] >= 17: n += 1
				if main.mat[(y - 1) * M + x + dx] < 17: n += 1
			if n < 41 or main.blocked[y * M + x] != 0: continue
			# houses, trees and lamps standing on that bank make the better mirror
			var tr := 0
			for dy in range(-4, 1):
				for dx in range(-7, 8):
					if main.blocked[(y + dy) * M + x + dx] != 0: tr += 1
			R.append([Vector2(x * 16 + 8, y * 16 + 8), main.ZN[main.zmap[y * M + x]], tr])
	return R
func run() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	await w(1.0)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Voice"), true)
	pl = main.player; cam = pl.get_node("Cam")
	pl.mouse_aim = false
	Game.flags["prologue"] = 3
	var v := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vid="): v = a.get_slice("=", 1)
	await call(v)
	print("DONE")
	get_tree().quit()
func swim() -> void:
	var c := Vector2(13096, 7336)
	# a - along the bank, his double under his feet
	await go(c + Vector2(-34, 2), 0.45)
	dir(Vector2(0.6, 0)); await w(0.3)
	cut("a"); await w(2.6); end("a")
	dir(Vector2.ZERO)
	# b - dusk, a fire on the shore
	await go(c + Vector2(26, 2), 0.86)
	var f = await _fire(c + Vector2(-8, -6))
	pl.face = Vector2(-1, 0); await w(0.6)
	cut("b"); await w(1.2); dir(Vector2(0.45, 0)); await w(0.8); dir(Vector2.ZERO); pl.face = Vector2.LEFT; await w(2.6); end("b")
	main.fires.erase("film"); f.queue_free()
	# c - in he goes
	await go(c + Vector2(0, -50), 0.45)
	dir(Vector2(0, 1)); await w(0.12)
	cut("c"); await w(2.7); end("c")
	dir(Vector2.ZERO)
	# d - open sea, every way
	var o := Vector2(12000, -4200)
	main.ocean.life.ev_t = 999.0
	await go(o, 0.45)
	Game.st = Game.mst
	cut("d")
	for i in 100:
		dir(Vector2.from_angle(-0.9 + i * 0.03))
		await fr()
	end("d")
	# e - spent
	Game.st = 7.0
	dir(Vector2(1, 0.2))
	cut("e"); await w(2.6); end("e")
	dir(Vector2.ZERO)
	Game.st = Game.mst
	# f - fins
	var L = main.ocean.life
	await go(o + Vector2(3000, -900), 0.72)
	L.sharks.clear()
	for q in [Vector2(-105, -95), Vector2(100, 90), Vector2(20, -150)]:
		L._shark(pl.global_position + q)
	for k in L.sharks: k.st = "stalk"; k.t = 9.0; k.up = 1.0
	await w(0.7)
	cut("f")
	for i in 150:
		Game.st = Game.mst
		dir(Vector2.from_angle(0.6 + i * 0.012) * 0.5)
		if i == 88: L.sharks[0].st = "aim"; L.sharks[0].t = 0.75
		await fr()
	dir(Vector2.ZERO)
	await w(0.8)
	end("f")
func _fire(p: Vector2) -> Node:
	main._make_fire(["film", "", p, "town"])
	main.fires.film.lit = true
	return main.fires.film
func boom(L, from, to) -> void:
	from.rel = [0.0, 0.0]
	L.fire(from, to.global_position + to.fwd() * 26.0, 26.0, 9.0)
func pirate(L, n: int) -> Node:
	# n: sunk so far decides who comes - 1 cutter, 2 ship, 5 captain
	for k in 30:
		Game.flags["pirates"] = n if n == 5 else 2
		L._spawn_pirates(null)
		var f = L.foes[0]
		if L.foes.size() == 1 and (n == 1) == (f.kind == "sloop"): f.rel = [99.0, 99.0]; return f
		if n == 1 and L.foes.size() > 1:
			for x in L.foes.slice(1): x.queue_free()
			f.rel = [99.0, 99.0]; return f
		for x in L.foes: x.queue_free()
		L.foes.clear()
	return L.foes[0]
func fresh(s, h: float, tod: float) -> void:
	var L = main.ocean.life
	pins.clear()
	for x in L.foes: x.queue_free()
	L.foes.clear(); L.balls.clear(); L.beasts.clear(); L.sharks.clear(); L.ev_t = 999.0; L.pir_t = 999.0; L.krak_t = 999.0
	s.global_position = Vector2(12000, -5200); pl.global_position = s.global_position; s.head = h; s.hp = s.mhp; s.mhp = 320.0
	cam.reset_smoothing()
	Game.tod = tod
	dir(Vector2.from_angle(h))
	await w(2.0)
func sea() -> void:
	var S = main.ocean; var L = S.life
	var s = S.ships[0]
	S.board(s, true)
	# a - the hook: broadsides already flying
	await fresh(s, 0.0, 0.45)
	var f = pirate(L, 2)
	pins[f] = [Vector2(14, -122), 0.0]
	await w(0.7)
	boom(L, f, s)
	await w(0.12)
	cut("a")
	await w(0.45); boom(L, s, f); await w(0.9); boom(L, f, s); await w(0.5); boom(L, s, f); await w(1.0)
	end("a")
	# b - full sail, dolphins
	await fresh(s, -0.5, 0.45)
	L._event("dolphins"); L.ev_t = 999.0
	s.wind = 1.0; key(KEY_SHIFT, true)
	await w(4.6)
	print("dolphins ", L.beasts.map(func(b): return b.p - L.F))
	cut("b"); await w(4.2); end("b")
	key(KEY_SHIFT, false)
	# c - black sails
	await fresh(s, 0.0, 0.70)
	f = pirate(L, 2); var g = pirate(L, 2) if false else null
	cut("c")
	for i in 78:
		pins[f] = [Vector2(-70 + i * 0.7, -330 + i * 2.35), 1.25 - i * 0.012]
		await fr()
	end("c")
	# d - everything we have
	await fresh(s, 0.0, 0.45)
	f = pirate(L, 2); f.hp = 400.0
	pins[f] = [Vector2(6, 128), 0.0]
	await w(0.6)
	cut("d"); await w(0.75)
	boom(L, s, f); await w(1.0); f.hp = 40.0; boom(L, s, f); await w(2.4); end("d")
	# e - ramming
	await fresh(s, 0.0, 0.45)
	key(KEY_SHIFT, true); await w(1.2)
	f = pirate(L, 1); f.hp = 12.0
	cut("e")
	for i in 80:
		if i < 32: pins[f] = [Vector2(300 - i * 5.6, -4), PI / 2.0]
		elif i == 32: pins.clear()
		await fr()
	end("e")
	key(KEY_SHIFT, false)
	# f - the captain, and the storm
	wx = "storm"; main.wx_state = "storm"; main.wx_k = 1.0; main.wx_cloud = 1.0
	await fresh(s, 0.0, 0.5)
	f = pirate(L, 5); print("captain ", f.title)
	pins[f] = [Vector2(-6, -128), 0.0]
	main.wx_k = 1.0; main.wx_cloud = 1.0
	await w(0.5)
	cut("f")
	await w(0.25); main.flash_k = 1.0; Sfx.play("thunder"); await w(0.45); boom(L, f, s); await w(0.7); boom(L, s, f); await w(0.8); main.flash_k = 1.0; boom(L, f, s); await w(1.6)
	end("f")
	wx = "clear"
	# g - what lies under the Veil
	await fresh(s, 0.25, 0.86)
	s.spd = 0.0; dir(Vector2.ZERO)
	await w(0.8)
	cut("g")
	await w(0.35)
	L._wake_kraken()
	for i in 6:
		var a := i * TAU / 6.0 + 0.5
		L.kraken.arms.append({"p": pl.global_position + Vector2(cos(a) * 92.0, sin(a) * 112.0), "st": "rise", "t": 0.0, "k": 0.0, "hp": 46.0, "r": i * 1.3, "d": 0.0, "a": 0.0, "fl": 0.0, "hit": false})
		L.splash(L.kraken.arms[-1].p, 20.0)
		await w(0.1)
	for i in 6:
		await w(0.75)
		s.hp = s.mhp
		if L.kraken: s.rel = [0.0, 0.0]; L.fire(s, L.kraken.nearest(L.F), 24.0, 4.0)
	end("g")
func clear_run(z: String, L: float) -> Vector2:
	# the most open straight stretch round a land's chief town: nothing in front of the rider, little behind
	var c: Vector2 = main.villages[z].c
	var M: int = main.MW
	var best := Vector2.ZERO
	var bs := 1e9
	for r in range(6, 200 if z == "forest" else 110, 2):
		for a in 24:
			var p := c + Vector2.from_angle(a * TAU / 24.0) * (r * 48.0)
			var x0 := int(p.x / 16.0); var y0 := int(p.y / 16.0)
			if x0 < 40 or y0 < 40 or x0 > M - 120 or y0 > main.MH - 40: continue
			var sc := 0.0
			var lv: int = main.elev[y0 * M + x0]
			for dx in range(-4, int(L / 16.0) + 4, 2):
				for dy in [-5, -2, -1, 0, 1, 2, 3, 4, 5, 6]:
					var k: int = (y0 + dy) * M + x0 + dx
					var bad: bool = main.blocked[k] != 0 or main.mat[k] >= 17 or main.face[k] != 0 or main.elev[k] != lv
					if bad: sc += 1000.0 if absi(dy) <= 1 else (6.0 if dy > 0 else 1.0)
				if sc >= bs: break
			if sc < bs: bs = sc; best = p
	print("score ", z, " ", bs)
	return best
## Stands in the place itself and feels for trunks along the ride: the clearest of a handful of stretches.
func open_run(z: String) -> Vector2:
	if z == "desert": return clear_run(z, 760.0)
	var c: Vector2 = main.villages[z].c
	var best := Vector2.ZERO
	var bs := 1e9
	var sp := pl.get_world_2d().direct_space_state
	for i in 26:
		var p := c + Vector2.from_angle(i * 2.4) * (260.0 + i * 95.0)
		pl.global_position = p
		await w(0.34)
		for yy in range(-220, 221, 44):
			for xx in range(-240, 1, 120):
				var a := p + Vector2(xx, yy)
				var sc := 0.0
				for dy in [-8, 0, 8, 20, 34, 50, 66, 84, -26]:
					var q := PhysicsRayQueryParameters2D.create(a + Vector2(-20, dy), a + Vector2(420, dy), 1, [pl.get_rid()])
					var h := sp.intersect_ray(q)
					if not h.is_empty(): sc += (1000.0 if absi(dy) <= 8 else (30.0 if dy > 0 else 5.0)) * (1.0 - 0.6 * (h.position.x - a.x) / 420.0)
				for k in 27:
					if main.water_at(a + Vector2(k * 16, 0)) != 0: sc += 400.0
				if sc < bs: bs = sc; best = a
	print("open ", z, " ", bs, " ", best)
	return best
func mount() -> void:
	var h = pl.horse()
	if h == null:
		h = preload("res://scripts/horse.gd").new(); main.ents.add_child(h)
	h.global_position = pl.global_position; h.visible = true
	pl.hop_t = 0.0; pl.try_mount(main.hud); pl.hop_t = 0.0; pl.ride_side = 1.0
func horse() -> void:
	var p: Vector2 = clear_run("desert", 760.0)
	print("town run ", p)
	# a - the whistle
	await go(p + Vector2(380, 0), 0.45)
	var h = pl.horse()
	if h == null:
		h = preload("res://scripts/horse.gd").new(); main.ents.add_child(h)
	h.global_position = p + Vector2(130, 0); h.visible = true
	pl.face = Vector2(-1, 0)
	await w(0.3)
	h.global_position = p + Vector2(140, 0)
	cut("a")
	await tap(KEY_G)
	for i in 160:
		await fr()
		if i > 20 and h.global_position.distance_to(pl.global_position) < 30.0 and not has_meta("arr"): set_meta("arr", 1); mark("arrived")
	# b - up
	mark("mount"); pl.try_mount(main.hud)
	await w(1.4)
	mark("ride"); dir(Vector2(1, 0))
	await w(1.6)
	end("a")
	dir(Vector2.ZERO)
	# c - the gallop, in every land
	for q in [["c", "town", 0.45, 1.25], ["d", "forest", 0.45, 0.9], ["e", "snow", 0.45, 0.9], ["f", "desert", 0.71, 1.0], ["h", "capital", 0.93, 0.9], ["i", "japan", 0.45, 1.5]]:
		if pl.riding: pl.dismount(true)
		p = await open_run(q[1])
		print("run ", q, " ", p)
		if p == Vector2.ZERO: continue
		await go(p, q[2])
		Game.st = Game.mst
		mount()
		await fr()
		dir(Vector2(1, 0)); key(KEY_SHIFT, true)
		for i in 22: Game.st = Game.mst; await fr()
		print("v ", pl.velocity.length(), " ", pl.ride_anim)
		cut(q[0])
		for i in int(q[3] * 45.0): Game.st = Game.mst; await fr()
		end(q[0])
		dir(Vector2.ZERO); key(KEY_SHIFT, false)
	return
	# j - down, and she waits
	pl.dismount(true)
	p = clear_run("town", 400.0)
	await go(p + Vector2(200, 0), 0.47)
	mount(); await w(0.6)
	cut("j")
	await w(0.2); pl.dismount(); await w(1.3)
	dir(Vector2(-1, 0.1)); await w(0.9); dir(Vector2.ZERO); await w(2.0)
	end("j")

## The arms: a boss, his weapon, and all the others.
func foe(k: String, p: Vector2, lv := 1, hp := 0.0) -> Node:
	var e = preload("res://scripts/enemy.gd").new()
	e.setup(k, p, "town", lv); main.ents.add_child(e); e.global_position = p; e.aggro = true
	if hp > 0.0: e.hp = hp; e.mhp = hp
	return e
func act(a: String, t := 0.07) -> void:
	Input.action_press(a); var ev := InputEventAction.new(); ev.action = a; ev.pressed = true; Input.parse_input_event(ev); await w(t)
	Input.action_release(a); ev = ev.duplicate(); ev.pressed = false; Input.parse_input_event(ev)
const SP := {"meadow": Vector2(71139, 35028), "dusk": Vector2(71197, 33577), "sand": Vector2(49232, 17431), "sand2": Vector2(46978, 22375), "fire": Vector2(9975, 34926), "fire2": Vector2(6752, 32562), "snow": Vector2(49905, 10157), "snow2": Vector2(50227, 6089)}
func go2(p: Vector2, tod: float) -> void:
	await go(p, tod)
	for g in ["villager", "knight", "npc_t", "critter", "animal"]:
		for v in get_tree().get_nodes_in_group(g):
			if v is Node2D and v != pl and v.global_position.distance_to(pl.global_position) < 1000.0: v.queue_free()
	await w(0.1)
func arms() -> void:
	for k in Game.WORDER:
		if not k in Game.weapons: Game.weapons.append(k)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): only = a.get_slice("=", 1)
	Game.cfg["trail"] = false
	var p: Vector2 = SP.meadow
	print("ground ", p)
	if only == "" or "a" in only:
		# a - the butcher and his cleaver, and the end of him
		await go2(p, 0.42)
		Game.weapon = "sword"
		var b = foe("butcher", p + Vector2(74, -8), 1, 900.0)
		pl.face = Vector2.RIGHT
		cut("a")
		for i in 75:
			if i == 40 or i == 58: act("attack")
			await fr()
		mark("low"); b.hp = 6.0
		b.global_position = pl.global_position + Vector2(30, -2); pl.face = Vector2.RIGHT
		for i in 100:
			if not b.dead and i % 14 == 2: pl.face = (b.global_position - pl.global_position).normalized(); act("attack")
			if b.dead and not has_meta("bd"): set_meta("bd", 1); mark("dead")
			await fr()
		end("a")
		if is_instance_valid(b): b.queue_free()
	if only == "" or "c" in only:
		# c - one stroke of each
		for q in [["c", ["axe", "k_japan", "k_desert2", "morningstar", "k_forest", "k_swamp", "k_snow", "k_high", "k_coral", "k_jungle", "k_hollow", "k_aval"]]]:
			p = SP.sand
			await go2(p, 0.44)
			var e = foe("thug", p + Vector2(22, 0), 1, 90000.0)
			cut("c")
			for id in q[1]:
				Game.weapon = id; pl.combo = 0; pl.swing = 0.0
				if is_instance_valid(e): e.global_position = pl.global_position + Vector2(24, 0); e.cd = 9.0
				pl.global_position = p; pl.face = Vector2.RIGHT
				mark(id)
				pl.heavy = false; pl.swing_len = 0.42; pl.swing = 0.42
				for i in 14:
					if i == 5: pl._strike()
					await fr()
			end("c")
			if is_instance_valid(e): e.queue_free()
	for q in [["d", "b_demon", "fire", 0.6], ["e", "b_halvard", "snow", 0.45], ["f", "b_regent", "dusk", 0.72]]:
		if only != "" and not q[0] in only: continue
		var g: Vector2 = SP[q[2]]
		await go2(g, q[3])
		Game.weapon = q[1]; pl.combo = 0
		var E := []
		for i in 4: E.append(foe(["bandit", "thug", "bandit", "rogue"][i], g + Vector2.from_angle(-0.7 + i * 0.5) * 48.0, 1, 260.0))
		pl.face = Vector2.RIGHT
		await w(0.3)
		cut(q[0])
		for i in 90:
			var near = null
			for e in E:
				if is_instance_valid(e) and not e.dead and (near == null or e.global_position.distance_to(pl.global_position) < near.global_position.distance_to(pl.global_position)): near = e
			if near: pl.face = (near.global_position - pl.global_position).normalized()
			if i % 17 == 4: act("attack")
			if i == 52: Game.fury = 100.0; pl._try_art(main.hud)
			await fr()
		end(q[0])
		no_foes()
	if only == "" or "g" in only:
		# g - knights of three crowns against a warband
		var g: Vector2 = SP.sand2
		await go2(g, 0.44)
		Game.weapon = "k_town"
		for i in 5:
			var q := g + [Vector2(-56, -70), Vector2(30, -96), Vector2(-40, 66), Vector2(52, 60), Vector2(62, -14)][i] as Vector2
			var k = preload("res://scripts/knight.gd").new()
			k.setup_knight(["town", "snow", "desert", "forest", "japan"][i], 3, q, i); main.ents.add_child(k); k.mhp = 900.0; k.hp = 900.0
			var e = foe(["thug", "bandit", "rogue", "thug", "bandit"][i], q + Vector2(30, 4), 1, 500.0)
			k.foe = e; k.state = "fight"
		await w(1.0)
		cut("g")
		for i in 90:
			if i % 20 == 6: act("attack")
			await fr()
		end("g")
		no_foes()
		for k in get_tree().get_nodes_in_group("knight"): k.queue_free()
	if only == "" or "h" in only:
		# h - the next one
		for q in [["h", "colossus", "meadow", 0.88], ["i", "demon", "fire2", 0.6], ["j", "halvard", "snow2", 0.45]]:
			var g: Vector2 = SP[q[2]]
			await go2(g + Vector2(0, 40), q[3])
			var b = foe(q[1], g + Vector2(6, -64), 1, 5000.0)
			pl.face = Vector2.UP
			await w(0.5)
			cut(q[0])
			for i in 75: await fr()
			end(q[0])
			if is_instance_valid(b): b.queue_free()
	get_tree().quit()
func spots() -> void:
	var M: int = main.MW
	for z in ["forest", "snow", "desert", "town", "capital", "lava"]:
		var c: Vector2 = main.villages[z].c
		var L := []
		for i in 900:
			var p := c + Vector2.from_angle(i * 2.39996) * (900.0 + i * 4.5)
			var x0 := int(p.x / 16.0); var y0 := int(p.y / 16.0)
			if x0 < 60 or y0 < 60 or x0 > M - 60 or y0 > main.MH - 60: continue
			if main.zone_at(p) != z: continue
			var sc := 0.0
			var lv: int = main.elev[y0 * M + x0]
			for dy in range(-14, 16):
				for dx in range(-8, 9):
					var k: int = (y0 + dy) * M + x0 + dx
					var near := 4.0 if absi(dx) < 6 and absi(dy) < 7 else 1.0
					if main.blocked[k] != 0: sc += near
					if main.mat[k] >= 17: sc += near
					if main.elev[k] != lv or main.face[k] != 0: sc += near
			L.append([sc, p])
		L.sort_custom(func(a, b): return a[0] < b[0])
		var got := []
		for q in L:
			if got.size() >= 2: break
			if got.all(func(g): return g.distance_to(q[1]) > 400.0): got.append(q[1])
		for g in got:
			await go2(g, 0.45); await w(0.6)
			print("SPOT ", z, " ", g, " ", main.zone_at(g)); await shot("%s%d" % [z, got.find(g)])
	get_tree().quit()
