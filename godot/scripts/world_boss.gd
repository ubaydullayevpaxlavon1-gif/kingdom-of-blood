extends "res://scripts/enemy.gd"
## WORLD BOSS - The Rift Colossus (inspired by NOSTRA's three-phase world boss).
##   Phase I   "THE WALL"         - a slow giant: ground slams and a telegraphed charge. Hit it hard while it
##                                  winds up the charge (or parry / perfect-dodge it) and the charge BREAKS.
##   Phase II  "THE RIFT WIDENS"  - three rift orbs circle it and shield it: smash the orbs to hurt it again.
##   Phase III "OVERLOAD"         - rings of rift energy burst out (roll through them); every ring hits harder.

const VIEWS := ["s", "e", "n"]
var vt := {}
var phase := 1
var mode := "idle"        # idle · walk · slam_wind · charge_wind · charge · stunned · ring_wind
var mt := 0.0             # time in the current mode
var charge_cd := 4.0
var slam_cd := 1.5
var ring_cd := 3.0
var rings: Array = []     # [radius, dmg, hit_done]
var ring_n := 0
var orbs: Array = []
var orbs_spawned := false
var wind_hits := 0
var face_v := Vector2.DOWN
var started := false
var big := 2.2
var glow: PointLight2D

func setup_wb(pos: Vector2) -> void:
	kind = "colossus"
	title = "The Rift Colossus"
	is_boss = true
	position = pos
	home = pos
	hp = 1900.0
	mhp = hp
	dmg = 20.0
	speed = 34.0
	rad = 14.0
	reach = 34.0
	aggro_r = 190.0
	xp = 1200
	lvl = 6
	mob_h = 80.0
	for v in VIEWS:
		vt[v] = load("res://assets/sprites/ai/colossus_%s.png" % v)

func height() -> float:
	return 84.0

func _ready() -> void:
	super._ready()
	(col.shape as CircleShape2D).radius = 13.0
	glow = Game.light(Color(0.7, 0.3, 1.0), 1.2, 1.6)
	glow.position = Vector2(0, -40)
	add_child(glow)

func _main() -> Node:
	return get_tree().get_first_node_in_group("main")

func _physics_process(dt: float) -> void:
	t += dt
	mt += dt
	flash = maxf(0.0, flash - dt)
	riposte = maxf(0.0, riposte - dt)
	hit_t = maxf(0.0, hit_t - dt)
	glow.energy = 1.0 + 0.4 * sin(t * 3.0) + (0.8 if phase == 3 else 0.0)
	if dead:
		die_t += dt
		for o in orbs:
			if is_instance_valid(o): o.queue_free()
		modulate.a = clampf(1.6 - die_t * 0.4, 0.0, 1.0)
		if die_t > 4.5:
			queue_free()
		queue_redraw()
		return
	var pl: Node2D = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	var to := pl.global_position - global_position
	var dist := to.length()
	if not started:
		if dist < aggro_r:
			started = true
			aggro = true
			var hud := get_tree().get_first_node_in_group("hud")
			hud.boss = self
			hud.big_text("THE RIFT COLOSSUS", "World Boss  ·  I · THE WALL", Color("b070ff"), 3.5, "lit")
			Sfx.play("heavy")
			_main().shake(8.0)
		queue_redraw()
		return
	if dist > 520.0:
		# the player fled: it heals and waits
		hp = minf(mhp, hp + mhp * 0.05 * dt)
	# ---- phase changes
	var want := 1 if hp > mhp * 0.66 else (2 if hp > mhp * 0.33 else 3)
	if want > phase:
		phase = want
		var nm: String = ["", "I · THE WALL", "II · THE RIFT WIDENS", "III · OVERLOAD"][phase]
		get_tree().get_first_node_in_group("hud").big_text(nm, "The Rift Colossus", Color("b070ff"), 2.6, "lit")
		_main().shake(10.0)
		Sfx.play("stagger")
		mode = "idle"; mt = 0.0
		if phase == 2:
			_spawn_orbs()
		if phase == 3:
			speed = 46.0
	if abs(to.x) > abs(to.y) * 0.8:
		face_v = Vector2(signf(to.x), 0)
	else:
		face_v = Vector2(0, signf(to.y))
	charge_cd -= dt; slam_cd -= dt; ring_cd -= dt
	var dirv := to.normalized()
	velocity = Vector2.ZERO
	match mode:
		"stunned":
			if mt > 2.6: mode = "idle"; mt = 0.0
		"idle", "walk":
			if phase == 3 and ring_cd <= 0.0:
				mode = "ring_wind"; mt = 0.0
			elif charge_cd <= 0.0 and dist > 50.0 and dist < 260.0:
				mode = "charge_wind"; mt = 0.0; aim = dirv; wind_hits = 0
				Sfx.play("heavy")
			elif dist < reach + 14.0 and slam_cd <= 0.0:
				mode = "slam_wind"; mt = 0.0
			else:
				velocity = dirv * speed
				mode = "walk"
		"slam_wind":
			if mt > (0.95 if phase < 3 else 0.7):
				_slam(pl)
				slam_cd = 2.2 if phase < 3 else 1.4
				mode = "idle"; mt = 0.0
		"charge_wind":
			aim = aim.slerp(dirv, minf(1.0, dt * 2.0))
			if mt > 1.15:
				mode = "charge"; mt = 0.0; dash_hit = false
		"charge":
			velocity = aim * (270.0 if phase < 3 else 320.0)
			if not dash_hit and dist < 26.0:
				dash_hit = true
				pl.take_hit(dmg * 1.5 * _rage(), global_position, self)
				_main().shake(9.0)
			if mt > 0.62:
				mode = "idle"; mt = 0.0
				charge_cd = 5.5 if phase < 3 else 3.8
		"ring_wind":
			if mt > 0.8:
				rings.append([10.0, dmg * 0.8 * _rage(), false])
				ring_n += 1
				_main().shake(5.0)
				Sfx.play("slam")
				ring_cd = 3.6
				mode = "idle"; mt = 0.0
	move_and_slide()
	# ---- rift rings expand; the player must roll through them
	for r in rings:
		r[0] += dt * 120.0
		var band := absf(dist - r[0])
		if not r[2] and band < 7.0:
			r[2] = true
			pl.take_hit(r[1], global_position, self, true)
	rings = rings.filter(func(r): return r[0] < 260.0)
	orbs = orbs.filter(func(o): return is_instance_valid(o) and not o.dead)
	queue_redraw()

func _rage() -> float:
	# Overload: every ring and every charge hits a little harder than the last
	return 1.0 + 0.12 * ring_n

func _slam(pl: Node2D) -> void:
	var m := _main()
	m.shake(10.0)
	m.pfx("impacts/blunt-hit", global_position + face_v * 20.0, {"z": 22})
	Sfx.play("slam")
	if pl.global_position.distance_to(global_position + face_v * 18.0) < 40.0:
		pl.take_hit(dmg * _rage(), global_position, self)

func _spawn_orbs() -> void:
	for i in 3:
		var o = preload("res://scripts/world_boss.gd").Orb.new()
		o.boss = self
		o.ang = TAU * i / 3.0
		o.global_position = global_position
		get_parent().add_child(o)
		orbs.append(o)
	get_tree().get_first_node_in_group("hud").toast("SMASH THE RIFT ORBS · the Colossus is shielded")

## Hits on the colossus: shielded while orbs live; hits during the charge wind-up break the charge.
func take_hit(d: float, dir: Vector2, crit := false, pz := 1.0, dot := false) -> void:
	if dead:
		return
	if not started:
		started = true
	if not orbs.is_empty():
		d *= 0.08
		_main().popup(global_position + Vector2(0, -height()), "SHIELDED", false, Color(0.75, 0.5, 1.0))
	if mode == "charge_wind" and not dot:
		wind_hits += 1
		if wind_hits >= 3 or pz >= 2.5:
			_break_charge()
	super.take_hit(d, dir, crit, 0.0, dot)

func parried() -> void:
	if mode in ["charge", "charge_wind"]:
		_break_charge()

func expose() -> void:
	if mode == "charge":
		_break_charge()

func _break_charge() -> void:
	mode = "stunned"; mt = 0.0
	riposte = 2.6
	charge_cd = 6.0
	velocity = Vector2.ZERO
	var m := _main()
	m.popup(global_position + Vector2(0, -height() - 8), "CHARGE BROKEN", true, Color(1.0, 0.8, 0.4))
	m.shake(7.0)
	m.hitstop(0.2)
	Sfx.play("stagger")

func _draw() -> void:
	# telegraphs on the ground
	if mode == "slam_wind":
		var k := clampf(mt / 0.95, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		Puppet.disc(self, face_v * 36.0, 40.0 * k, Color(1.0, 0.15, 0.1, 0.18))
		draw_arc(face_v * 36.0, 40.0, 0, TAU, 32, Color(1.0, 0.3, 0.2, 0.5), 1.0)
		draw_set_transform(Vector2.ZERO)
	if mode == "charge_wind":
		var k2 := clampf(mt / 1.15, 0.0, 1.0)
		var e := aim * 170.0
		draw_line(Vector2(0, -4), e, Color(1.0, 0.2, 0.15, 0.25 + 0.35 * k2), 18.0 * k2 + 2.0)
		draw_line(Vector2(0, -4), e, Color(1.0, 0.6, 0.3, 0.6), 1.0)
	for r in rings:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.5))
		draw_arc(Vector2.ZERO, r[0], 0, TAU, 48, Color(0.8, 0.4, 1.0, 0.85), 4.0)
		draw_arc(Vector2.ZERO, r[0] - 3.0, 0, TAU, 48, Color(1.0, 0.85, 1.0, 0.6), 1.0)
		draw_set_transform(Vector2.ZERO)
	# shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
	Puppet.disc(self, Vector2.ZERO, 26.0, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	# body
	var v := "s"
	var fl := false
	if face_v.x != 0.0:
		v = "e"; fl = face_v.x < 0.0
	elif face_v.y < 0.0:
		v = "n"
	var tx: Texture2D = vt.get(v)
	if tx:
		var bob := sin(t * (2.0 if mode != "walk" else 7.0)) * 1.5
		var sq := 1.0
		if mode == "slam_wind": sq = 1.0 - 0.1 * clampf(mt / 0.95, 0.0, 1.0)
		if mode == "charge_wind": bob -= 2.0
		var shake := Vector2(randf_range(-1, 1), 0) if mode in ["charge_wind", "ring_wind"] else Vector2.ZERO
		var mod := Color(1, 0.6, 0.6) if flash > 0.0 else (Color(1.2, 1.0, 1.3) if phase == 3 else Color.WHITE)
		if mode == "stunned": mod = Color(0.8, 0.8, 1.0)
		draw_set_transform(shake + Vector2(0, bob), 0.0, Vector2(big * (-1.0 if fl else 1.0), big * sq))
		draw_texture(tx, Vector2(-tx.get_width() / 2.0, -tx.get_height() + 1), mod)
		draw_set_transform(Vector2.ZERO)
	if mode == "stunned":
		for i in 3:
			var a := t * 4.0 + TAU * i / 3.0
			Puppet.disc(self, Vector2(cos(a) * 14.0, -height() - 4 + sin(a) * 4.0), 2.0, Color(1, 0.9, 0.4))

## A rift orb: circles the colossus and shields it until smashed.
class Orb extends "res://scripts/enemy.gd":
	var boss: Node2D
	var ang := 0.0
	func _init() -> void:
		kind = "riftorb"
		title = "Rift Orb"
		hp = 90.0
		mhp = 90.0
		xp = 30
		rad = 7.0
		mob_h = 14.0
	func height() -> float:
		return 18.0
	func _physics_process(dt: float) -> void:
		t += dt
		flash = maxf(0.0, flash - dt)
		if dead:
			die_t += dt
			if die_t > 0.6: queue_free()
			queue_redraw()
			return
		if not is_instance_valid(boss) or boss.dead:
			queue_free()
			return
		ang += dt * 0.9
		global_position = boss.global_position + Vector2(cos(ang) * 62.0, sin(ang) * 34.0)
		queue_redraw()
	func take_hit(d: float, dir: Vector2, crit := false, pz := 1.0, dot := false) -> void:
		super.take_hit(d, Vector2.ZERO, crit, 0.0, dot)
	func _draw() -> void:
		var a := 1.0 - (die_t / 0.6 if dead else 0.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
		Puppet.disc(self, Vector2.ZERO, 6.0, Color(0, 0, 0, 0.35 * a))
		draw_set_transform(Vector2.ZERO)
		var y := -16.0 + sin(t * 3.0) * 2.0
		var c := Color(1, 1, 1, a) if flash > 0.0 else Color(0.72, 0.38, 1.0, a)
		Puppet.disc(self, Vector2(0, y), 7.0, Color(0.35, 0.1, 0.6, 0.5 * a))
		Puppet.disc(self, Vector2(0, y), 5.0, c)
		Puppet.disc(self, Vector2(-1.5, y - 1.5), 1.8, Color(1, 0.9, 1, a))
		draw_arc(Vector2(0, y), 8.0 + sin(t * 5.0), 0, TAU, 16, Color(0.8, 0.5, 1.0, 0.5 * a), 1.0)
