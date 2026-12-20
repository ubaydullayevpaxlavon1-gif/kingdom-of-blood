extends Node2D
## MISSION I · THE LOST SOLDIERS - the goblin warrens of the Underworld beneath the Mire of Whispers.
## A hand-laid level (tools/uw_gen.py paints it, tools/uw_props.py its props): the stair down from the
## Mire, the glowing grotto, the lava hall and its one bridge, the goblin camp, the den and the Pits
## where six of the King's soldiers hang in cages. The Jailer carries the keys. Free them all and the
## warrens wake: the old shaft the prisoners dug is the only way out - goblins pour from behind and
## out of the burrows, the roof comes down, and Kael has to get every man to the surface.
## Duck-types the mine interface (amb_col, theme, depth, up_pos, down_pos, exit_label, near_up,
## near_down, bounds, prompt, interact) so main treats it like any other underground level.

const T := 16
const SOLDIERS := ["Captain Edric", "Sergeant Holt", "Private Wynn", "Private Garet", "Private Lusk", "Private Ansel"]
const PROPS_SOLID := {"stalag_a": Vector2(10, 6), "stalag_b": Vector2(14, 7), "stalag_c": Vector2(7, 5), "basalt": Vector2(24, 8),
	"shroom_a": Vector2(8, 5), "shroom_b": Vector2(16, 5), "crystal_t": Vector2(16, 6), "crystal_v": Vector2(16, 6), "tent_a": Vector2(48, 10),
	"tent_b": Vector2(48, 10), "drum": Vector2(18, 7), "totem": Vector2(8, 5), "rack": Vector2(26, 6), "crates": Vector2(20, 9), "barrel": Vector2(11, 6),
	"banner": Vector2(5, 4), "brazier": Vector2(10, 5), "cart": Vector2(24, 8), "post": Vector2(6, 5), "chains": Vector2(6, 4), "roots": Vector2(14, 5)}

var theme := 2
var amb_col := Color(0.3, 0.26, 0.28)
var depth := 1
var zone := "swamp"
var title := "The Underworld"
var exit_label := "Climb back to the Mire"
var up_pos := Vector2.ZERO
var down_pos := Vector2(-99999, -99999)
var D: Dictionary = {}
var grid: Image
var size_px := Vector2.ZERO
var t := 0.0

var stage := 0              # 0 find them · 1 jailer slain · 2 freeing · 3 escape · 4 out
var seen_pits := false
var jailer: Node = null
var cages: Array = []       # {p, front, open, man}
var freed: Array = []
var rubble: Node2D = null
var escaped := false
var lights: Array = []      # [light, base energy, flicker kind, phase]
var light_t := 0.0
var fx: UFx
var chase_t := 4.0
var rock_t := 3.0
var chasers: Array = []
var burrow_done := {}
var prog := 0               # how far along the escape path Kael has come
var main: Node

# ------------------------------------------------------------------ build
func build() -> void:
	main = get_tree().get_first_node_in_group("main")
	D = JSON.parse_string(FileAccess.get_file_as_string("res://assets/underworld/uw.json"))
	size_px = Vector2(D.size[0], D.size[1])
	grid = (load("res://assets/underworld/uw_grid.png") as Texture2D).get_image()
	y_sort_enabled = true
	var bg := Sprite2D.new()
	bg.texture = load("res://assets/underworld/uw_bg.png")
	bg.centered = false
	bg.z_index = -6
	add_child(bg)
	var lv := Sprite2D.new()
	lv.texture = load("res://assets/underworld/uw_lava.png")
	lv.centered = false
	lv.scale = Vector2(4, 4)
	lv.z_index = -5
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/uw_lava.gdshader")
	lv.material = sm
	add_child(lv)
	_collision()
	_props()
	_lights()
	_cages()
	_enemies()
	_atmosphere()
	var ch := preload("res://scripts/world_chest.gd").new()
	ch.id = "uw_niche"
	ch.position = _v(D.chest)
	ch.reward = "shard"
	add_child(ch)
	up_pos = _v(D.entry)
	_obj_text()

func _v(a) -> Vector2:
	return Vector2(a[0], a[1])

func solid_at(p: Vector2) -> bool:
	var tx := int(p.x / T)
	var ty := int(p.y / T)
	if tx < 0 or ty < 0 or tx >= grid.get_width() or ty >= grid.get_height():
		return true
	return int(round(grid.get_pixel(tx, ty).r * 255.0 / 40.0)) != 1

func _collision() -> void:
	var sb := StaticBody2D.new()
	add_child(sb)
	var gw := grid.get_width()
	for y in grid.get_height():
		var run := -1
		for x in gw + 1:
			var solid := x < gw and int(round(grid.get_pixel(x, y).r * 255.0 / 40.0)) != 1
			if solid and run < 0:
				run = x
			elif not solid and run >= 0:
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2((x - run) * T, T)
				cs.shape = sh
				cs.position = Vector2((run + x) * T / 2.0, y * T + T / 2.0)
				sb.add_child(cs)
				run = -1

func _sprite(name: String, p: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/underworld/props/%s.png" % name)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = p
	add_child(s)
	return s

func _block(p: Vector2, sz: Vector2) -> StaticBody2D:
	var sb := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = sz
	cs.shape = sh
	cs.position = Vector2(0, -sz.y / 2.0)
	sb.add_child(cs)
	sb.position = p
	add_child(sb)
	return sb

func _props() -> void:
	for pr in D.props:
		var nm: String = pr[0]
		var p := Vector2(pr[1], pr[2])
		var s := _sprite(nm, p)
		if nm in ["stairs", "ladder"]:
			s.z_index = -4      # cut into the rock face: always behind
		if PROPS_SOLID.has(nm):
			_block(p, PROPS_SOLID[nm])
	rubble = _sprite("rubble", _v(D.rubble))
	var rb := _block(_v(D.rubble), Vector2(56, 34))
	rubble.set_meta("body", rb)

func _lights() -> void:
	for l in D.lights:
		var pl := Game.light(Color(l[2], l[3], l[4]), l[5], l[6])
		pl.position = Vector2(l[0], l[1])
		add_child(pl)
		lights.append([pl, float(l[5]), int(l[7]), randf() * TAU])

func _cages() -> void:
	for i in D.cages.size():
		var p := _v(D.cages[i])
		var back := _sprite("cage_back", p + Vector2(0, -6))
		back.offset.y += 6
		var front := _sprite("cage_front", p + Vector2(0, 2))
		front.offset.y -= 2
		_block(p, Vector2(30, 8))
		var man := preload("res://scripts/villager.gd").new()
		man.setup({"model": "guard", "wpn": "none", "s": 1.0}, p + Vector2(0, -4), p + Vector2(0, -4))
		man.npc_name = SOLDIERS[i]
		man.speed = 0.0
		add_child(man)
		man.set_physics_process(false)
		man.pl_tint = Color(0.78, 0.74, 0.72)
		cages.append({"p": p, "front": front, "open": false, "man": man})
		if i % 2 == 0:
			var tl := Game.light(Color(1.0, 0.6, 0.3), 0.7, 0.8)
			tl.position = p + Vector2(32, -30)
			add_child(tl)
			lights.append([tl, 0.7, 1, randf() * TAU])

func _enemy(k: String, p: Vector2, l: int) -> Node:
	var e := preload("res://scripts/enemy.gd").new()
	e.setup(k, global_position + p, zone, l)
	add_child(e)
	e.global_position = global_position + p
	return e

func _enemies() -> void:
	for e in D.enemies:
		_enemy(e[0], Vector2(e[1], e[2]), int(e[3]))
	jailer = _enemy("orc", _v(D.jailer), 2)
	jailer.elite = "Grubnak the Jailer"
	jailer.title = "Grubnak the Jailer"
	jailer.hp *= 2.6
	jailer.mhp = jailer.hp
	jailer.dmg *= 1.2
	jailer.xp *= 4
	jailer.aggro_r = 120.0

func _atmosphere() -> void:
	var fog := ColorRect.new()
	fog.size = size_px
	fog.z_index = 55
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/dungeon_fog.gdshader")
	fm.set_shader_parameter("size", size_px)
	fm.set_shader_parameter("tint", Color(0.62, 0.5, 0.5))
	fm.set_shader_parameter("strength", 0.2)
	fog.material = fm
	add_child(fog)
	fx = UFx.new()
	fx.uw = self
	add_child(fx)

# ------------------------------------------------------------------ play
func _process(dt: float) -> void:
	t += dt
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	if pl == null:
		return
	var pp := pl.global_position
	var lp := pp - global_position
	# lights: flicker, and only the nearest few burn (the laptop GPU pays per light)
	for l in lights:
		var L: PointLight2D = l[0]
		match l[2]:
			1: L.energy = l[1] * (0.85 + 0.12 * sin(t * 9.0 + l[3]) + 0.06 * sin(t * 23.0 + l[3] * 2.0))
			2: L.energy = l[1] * (0.8 + 0.2 * sin(t * 1.7 + l[3]))
	light_t -= dt
	if light_t <= 0.0:
		light_t = 0.25
		var ls := lights.duplicate()
		ls.sort_custom(func(a, b): return (a[0] as Node2D).global_position.distance_squared_to(pp) < (b[0] as Node2D).global_position.distance_squared_to(pp))
		for i in ls.size():
			ls[i][0].visible = i < 7 and ls[i][0].global_position.distance_to(pp) < 400.0
		for e in get_children():
			if e.is_in_group("enemy"):
				var far: bool = e.global_position.distance_to(pp) > 430.0 and not e.aggro
				var pm := Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
				if e.process_mode != pm:
					e.process_mode = pm
	# the prisoners call out the first time Kael sees the Pits
	if not seen_pits and lp.distance_to(_v(D.jailer)) < 190.0 and not main.hud.talking:
		seen_pits = true
		cages[0].man.say("Sir! Here! In the cages!")
		main.hud.dialogue([["Captain Edric", "Kael? The King sent YOU? Gods be thanked - six of us left, all alive.", "pl_guard"],
			["Captain Edric", "The big brute with the iron ring - Grubnak, their jailer. He keeps the keys on his belt.", "pl_guard"],
			["Kael", "Then he and I are going to have a word.", "hero"]])
		_obj_text()
	if stage == 0 and jailer != null and (not is_instance_valid(jailer) or jailer.dead):
		_keys()
	# the freed follow Kael in a loose column
	if not freed.is_empty():
		_follow(pp, dt)
	if stage == 3:
		_escape(pp, lp, dt)
	# shaking cage bars before they are opened
	for c in cages:
		if not c.open:
			c.man.fs = 1.0 if pp.x >= c.man.global_position.x else -1.0

func _keys() -> void:
	stage = 1
	Sfx.play("unlock")
	Sfx.play("coin")
	var kp: Vector2 = jailer.global_position if is_instance_valid(jailer) else global_position + _v(D.jailer)
	main.popup(kp + Vector2(0, -30), "JAILER'S KEYS", true, Color(1.0, 0.85, 0.4))
	main.hud.toast("You took the Jailer's keys")
	cages[0].man.say("The keys! Quickly, sir!")
	_obj_text()

func _follow(pp: Vector2, dt: float) -> void:
	var pl := get_tree().get_first_node_in_group("player")
	var back: Vector2 = -pl.face.normalized() if pl.face.length() > 0.1 else Vector2.DOWN
	var side := Vector2(-back.y, back.x)
	for i in freed.size():
		var m: Node2D = freed[i]
		if not is_instance_valid(m):
			continue
		var row := i / 2
		var off := side * (10.0 if i % 2 == 0 else -10.0) + back * (22.0 + row * 16.0)
		var want := pp + off
		if solid_at(want - global_position):
			want = pp + back * (18.0 + i * 6.0)
		var d := m.global_position.distance_to(want)
		if d > 260.0:
			m.global_position = pp + back * 20.0
		m.home = want
		m.target = want
		m.wait = 0.0
		m.speed = 112.0 if d > 40.0 else (70.0 if d > 14.0 else 30.0)

func prompt(p: Vector2) -> Array:
	var lp := p - global_position
	for c in cages:
		if not c.open and lp.distance_to(c.p + Vector2(0, 8)) < 26.0:
			if stage == 0:
				return ["Locked · the Jailer has the keys", global_position + c.p + Vector2(0, -52)]
			return ["Unlock the cage", global_position + c.p + Vector2(0, -52)]
	return []

func interact(p: Vector2) -> bool:
	var lp := p - global_position
	for c in cages:
		if not c.open and lp.distance_to(c.p + Vector2(0, 8)) < 26.0 and stage >= 1:
			_open(c)
			return true
	return false

func _open(c: Dictionary) -> void:
	c.open = true
	c.front.texture = load("res://assets/underworld/props/cage_open.png")
	Sfx.play("unlock")
	Sfx.play("door")
	main.sparks(global_position + c.p + Vector2(0, -20), 10)
	var man: Node = c.man
	man.set_physics_process(true)
	man.global_position = global_position + c.p + Vector2(0, 14)
	man.say(["For the King!", "Free... I'm free!", "I thought we'd die down here.", "Bless you, sir.", "My legs... I can walk. I can run!", "Get us out of here!"][freed.size() % 6])
	freed.append(man)
	stage = 2
	main.popup(global_position + c.p + Vector2(0, -44), "%s  FREED  %d / %d" % [man.npc_name.to_upper(), freed.size(), cages.size()], false, Color(0.7, 1.0, 0.7))
	_obj_text()
	if freed.size() == cages.size():
		get_tree().create_timer(0.8).timeout.connect(_alarm)

## Every lock in the Pits is open - and every goblin in the warrens heard it.
func _alarm() -> void:
	Sfx.play("war_horn")
	main.shake(3.0)
	main.hud.dialogue([["Captain Edric", "That horn - they know! The whole warren will be on us in a breath.", "pl_guard"],
		["Captain Edric", "East wall - behind the rocks. We dug a shaft there as their slaves. It runs up to the Mire!", "pl_guard"],
		["Kael", "Then we run. Stay behind me, all of you. Nobody gets left in this hole.", "hero"]], func():
			_clear_rubble()
			stage = 3
			up_pos = _v(D.exit)
			exit_label = "Climb out to the surface"
			Music.play_theme("boss")
			Sfx.play("war_drums")
			main.hud.big_text("ESCAPE", "Get every soldier out of the Underworld", Color("e04030"), 3.2, "lit")
			# the first wave comes out of the den behind them
			for i in 5:
				_chaser(_v(D.jailer) + Vector2(-140 - i * 14, randf_range(-20, 20)))
			_obj_text())

func _clear_rubble() -> void:
	if not is_instance_valid(rubble):
		return
	Sfx.play("slam")
	Sfx.play("rumble")
	main.shake(5.0)
	main.dust(rubble.global_position + Vector2(0, -16), 24)
	var b: Node = rubble.get_meta("body")
	b.queue_free()
	var tw := create_tween()
	tw.tween_property(rubble, "modulate:a", 0.0, 0.5)
	tw.tween_callback(rubble.queue_free)

func _chaser(p: Vector2) -> Node:
	var e := _enemy("goblin", p, 1 + int(randf() < 0.35))
	e.aggro = true
	e.aggro_r = 900.0
	e.speed *= 1.12
	e.xp = int(e.xp * 0.5)
	chasers.append(e)
	return e

func _escape(pp: Vector2, lp: Vector2, dt: float) -> void:
	# how far along the shaft are we?
	var path: Array = D.escape_path
	var best := 1e9
	for i in path.size():
		var d := lp.distance_to(_v(path[i]))
		if d < best:
			best = d
			prog = maxi(prog, i) if d < 90.0 else prog
	chasers = chasers.filter(func(e): return is_instance_valid(e) and not e.dead)
	# the horde behind: never more than a dozen at once
	chase_t -= dt
	if chase_t <= 0.0 and chasers.size() < 12:
		chase_t = randf_range(2.0, 2.8)
		var spawns: Array = D.back_spawns
		var cand: Array = []
		for s in spawns:
			var sp := _v(s)
			var dd := sp.distance_to(lp)
			# behind Kael and out of sight
			if dd > 230.0 and dd < 460.0 and _path_i(sp) < prog:
				cand.append(sp)
		if not cand.is_empty():
			var sp: Vector2 = cand.pick_random()
			for k in randi_range(2, 3):
				_chaser(sp + Vector2(randf_range(-16, 16), randf_range(-10, 10)))
			if randf() < 0.4:
				Sfx.play("goblin_shriek")
	# burrows: they burst out of the walls as Kael passes
	for i in D.burrows.size():
		if burrow_done.has(i):
			continue
		var bp := _v(D.burrows[i])
		if lp.distance_to(bp) < 130.0:
			burrow_done[i] = true
			Sfx.play("goblin_shriek")
			main.dust(global_position + bp, 14)
			for k in 2:
				_chaser(bp + Vector2(randf_range(-10, 10), randf_range(4, 12)))
	# the roof is coming down
	rock_t -= dt
	if rock_t <= 0.0:
		rock_t = randf_range(1.4, 2.2)
		var nx: Vector2 = _v(path[mini(prog + 1, path.size() - 1)])
		var ahead: Vector2 = (nx - lp).normalized() if nx.distance_to(lp) > 4.0 else Vector2.DOWN
		var at := lp + ahead * randf_range(20.0, 80.0) + Vector2(randf_range(-30, 30), randf_range(-20, 20))
		if not solid_at(at):
			var h = preload("res://scripts/hazard.gd").new()
			h.kind = "circle"
			h.r = 16.0
			h.delay = 0.95
			h.dmg = 9.0
			h.col = Color(0.75, 0.6, 0.45)
			h.src = null
			main.fx.add_child(h)
			h.global_position = global_position + at
			get_tree().create_timer(0.95).timeout.connect(func():
				if is_instance_valid(main):
					main.dust(global_position + at, 10)
					Sfx.play("rumble"))
	# the exit: they climb as soon as Kael gets there
	if lp.distance_to(_v(D.exit)) < 30.0:
		escaped = true

func _path_i(p: Vector2) -> int:
	var path: Array = D.escape_path
	var bi := 0
	var bd := 1e9
	for i in path.size():
		var d := p.distance_to(_v(path[i]))
		if d < bd:
			bd = d
			bi = i
	return bi

## What to do next, for the quest panel and the compass.
func objective() -> Array:
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	var lp := (pl.global_position - global_position) if pl else Vector2.ZERO
	match stage:
		0:
			if not seen_pits:
				return ["Find the captured soldiers", global_position + _v(D.jailer)]
			return ["Slay Grubnak the Jailer and take his keys", jailer.global_position if is_instance_valid(jailer) else global_position + _v(D.jailer)]
		1, 2:
			var best: Vector2 = Vector2.INF
			for c in cages:
				if not c.open and (best == Vector2.INF or lp.distance_to(c.p) < lp.distance_to(best)):
					best = c.p
			return ["Free the soldiers  %d / %d" % [freed.size(), cages.size()], global_position + best if best != Vector2.INF else null]
		3:
			var path: Array = D.escape_path
			return ["ESCAPE! Lead the soldiers to the surface", global_position + _v(path[mini(prog + 1, path.size() - 1)])]
	return ["", null]

func _obj_text() -> void:
	Game.flags["m1_obj"] = objective()[0]
	Game.quest_changed.emit()

func near_down(_p: Vector2) -> bool:
	return false

func near_up(p: Vector2) -> bool:
	var lp := p - global_position
	if stage == 3:
		return lp.distance_to(_v(D.exit)) < 30.0
	return lp.distance_to(_v(D.entry)) < 26.0

func bounds() -> Rect2:
	return Rect2(global_position, size_px)

# ------------------------------------------------------------------ dust in the air, embers over the lava, light from above
class UFx extends Node2D:
	var uw: Node
	var motes: Array = []
	var embers: Array = []
	var tt := 0.0
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		z_index = 60
		for i in 60:
			motes.append({"p": Vector2(randf_range(-260, 260), randf_range(-160, 160)), "ph": randf() * TAU, "v": Vector2(randf_range(-4, 4), randf_range(-5, 1))})
	func _cam() -> Vector2:
		var c := get_viewport().get_camera_2d()
		return c.get_screen_center_position() if c else Vector2.ZERO
	func _process(dt: float) -> void:
		tt += dt
		var cc := _cam() - global_position
		for m in motes:
			m.p += m.v * dt + Vector2(sin(tt * 0.7 + m.ph) * 3.0, cos(tt * 0.5 + m.ph) * 1.5) * dt
			var r: Vector2 = m.p - cc
			if r.x < -260: m.p.x += 520
			elif r.x > 260: m.p.x -= 520
			if r.y < -160: m.p.y += 320
			elif r.y > 160: m.p.y -= 320
		# embers rise from the lava that is on screen
		if embers.size() < 50:
			for k in 2:
				var p := cc + Vector2(randf_range(-240, 240), randf_range(-140, 140))
				var tx := int(p.x / 64.0)
				var ty := int(p.y / 64.0)
				if uw.solid_at(p) and int(round(uw.grid.get_pixel(clampi(int(p.x / 16), 0, uw.grid.get_width() - 1), clampi(int(p.y / 16), 0, uw.grid.get_height() - 1)).r * 255.0 / 40.0)) == 2:
					embers.append({"p": p, "v": Vector2(randf_range(-6, 6), randf_range(-26, -12)), "l": randf_range(1.0, 2.4)})
		for e in embers:
			e.p += e.v * dt
			e.v.x += sin(tt * 3.0 + e.p.y) * dt * 8.0
			e.l -= dt
		embers = embers.filter(func(e): return e.l > 0.0)
		queue_redraw()
	func _draw() -> void:
		for m in motes:
			var a := 0.1 + 0.08 * sin(tt * 1.3 + m.ph)
			draw_rect(Rect2(m.p.round(), Vector2(1, 1)), Color(0.9, 0.8, 0.7, a))
		for e in embers:
			var a: float = clampf(e.l, 0.0, 1.0)
			draw_rect(Rect2(e.p.round(), Vector2(1, 1)), Color(1.0, 0.55 + 0.3 * a, 0.2, a))
			if a > 0.6:
				draw_rect(Rect2(e.p.round() + Vector2(0, 1), Vector2(1, 1)), Color(1.0, 0.4, 0.1, a * 0.4))
		# shafts of daylight where the surface breaks through
		for sp in [uw.D.entry, uw.D.exit]:
			var top := Vector2(sp[0], sp[1] - 120)
			var bot := Vector2(sp[0], sp[1] - 4)
			for i in 5:
				var w := 22.0 + i * 6.0
				var a := 0.035 + 0.012 * sin(tt * 0.8 + i)
				draw_colored_polygon(PackedVector2Array([top + Vector2(-w * 0.4, 0), top + Vector2(w * 0.4, 0), bot + Vector2(w * 0.7, 0), bot + Vector2(-w * 0.7, 0)]), Color(1.0, 0.95, 0.8, a))
