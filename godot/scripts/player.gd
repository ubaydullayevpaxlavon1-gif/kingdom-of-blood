extends CharacterBody2D
## Kael. WASD move · LMB/J attack (3-hit combo, finisher) · Shift+LMB/L heavy attack · RMB/K block (tap = parry)
## Space dodge-roll (i-frames) · F/MMB lock-on · Q estus flask · E interact.

signal died

const Arms = preload("res://scripts/arms.gd")
var key_n := -1
## Another weapon into the hand.
func take_arm(id: String) -> void:
	if id == "" or id == Game.weapon or not id in Game.weapons: return
	Game.weapon = id
	switch_t = 0.36
	Sfx.play("lock")
	if hud_(): hud_().toast(Game.W().name.to_upper())
func hud_() -> Node: return get_tree().get_first_node_in_group("hud")

const SPEED := 80.0
var rad := 5.0
var face := Vector2.RIGHT
var ph := 0.0
var moving := false
var swing := 0.0
var swing_len := 0.22
var combo := 0
var combo_t := 0.0
var hit_done := false
var dodge := 0.0
var dodge_cd := 0.0
var dodge_dir := Vector2.ZERO
var flash := 0.0
var hurt_t := 0.0
var drink := 0.0
var lvl_fx := 0.0
var t := 0.0
var ghosts: Array = []
var dead := false
# weapon arts (C / U): each weapon has a signature technique paid for with Fury
var art_t := 0.0
var art_len := 0.5
var art_kind := ""
var art_step := 0
var art_hits := {}
var art_target: Node = null
var dodge_atk_t := 0.0     # a window right after a roll for a lunging counter-stab
var lunge_t := 0.0
var dash_atk := false
var perfect_cd := 0.0
const ART_NAME := {"sword": "MOONLIT FLASH CUT", "greatsword": "EARTHSPLITTER", "axe": "RENDING FURY", "spear": "PIERCING LUNGE", "dagger": "SHADOWSTEP", "bow": "ARROW STORM"}
const ART_LEN := {"sword": 0.72, "greatsword": 0.62, "axe": 0.6, "spear": 0.3, "dagger": 0.36, "bow": 0.42}
var heavy := false       # current swing is a charged heavy attack
var blood_strike := false   # BLOOD RITE: Kael pays in his own blood for a crimson burst
var parry_t := 0.0       # active parry window
var parry_anim := 0.0
var riposte_fx := 0.0
var shot_done := false
# ---- swimming
var swimming := false
var swim_fi := -1
var water := 0            # 0 land, 1 shallow, 2 deep
var swim_t := 0.0
var dead_t := 0.0
var cut: Node = null
var wake_t := 0.0
var drown_t := 0.0
var splash_t := 0.0
var mouse_aim := false       # the weapon follows the mouse cursor once the mouse is used
var touch_aim := Vector2.ZERO  # phones: dragging the attack button points the blade
var swim_vp: SubViewport      # the hero is rendered here, then only the part above the waterline is shown
var swim_body: Node2D
# ---- procedural body pose (AAA-style secondary animation layered over the sprite frames)
# sq: height scale with the feet pinned; ln: lean in world px at head height; off: whole-body nudge
var pz_sq := 1.0
var pz_sqv := 0.0
var pz_ln := 0.0
var pz_lnv := 0.0
var pz_off := Vector2.ZERO
var pz_offv := Vector2.ZERO
var idle_t := 0.0
var run_t := 0.0
var last_inp := Vector2.ZERO
var prev_vx := 0.0
var prev_phase := ""
var prev_dodge := 0.0
var prev_hurt := 0.0
var smear_t := 0.0
# ---- action layer: extra one-shot animations on top of the sheet (see _act_pose)
var knock_t := 0.0          # thrown down by a crushing blow, then getting back up
const KNOCK_LEN := 1.05
var parry_ok := 0.0         # a parry that landed: the blade sweeps the enemy weapon aside
var block_hit := 0.0        # a blow taken on the guard: the sword jolts back
var vict_t := 0.0           # sword raised to the sky (level up, a boss falls)
var switch_t := 0.0         # drawing a new weapon
var turn_t := 0.0           # turning on the spot through the front
var twirl_t := 0.0          # a flourish of the blade after the finisher
var crouch_t := 0.0         # reaching down to open / take something
var spin_dir := 1.0
var crouch := false         # stealth: down low, slow and quiet (scripts/stealth.gd)
var exec := {}              # a silent kill or an execution being carried out (see _exec_update)
# ---- afflictions from the foes' signature moves
var slow_t := 0.0          # webbed / chilled: legs drag
var slow_k := 1.0
var frost := false
var root_t := 0.0          # held fast by roots
var burn_t := 0.0
var poison_t := 0.0
var pull_t := 0.0          # hauled in by a hook, a harpoon, a sandstorm
var pull_src: Node2D = null
var pull_k := 1.0
var dot_tick := 0.0
var stfx: Node2D = null
var prev_sx := 1.0
var prints_node: Node2D
var prints: Array = []

class Arrow extends Node2D:
	var dir := Vector2.RIGHT
	var life := 0.9
	var dmg := 10.0
	var pierce := false
	var hit_set := {}
	func _process(dt: float) -> void:
		life -= dt
		position += dir * 330.0 * dt
		var mn := get_tree().get_first_node_in_group("main")
		if mn and mn.wander and mn.wander.hit_folk(global_position + Vector2(0, 8), 5.0, Vector2.ZERO, 0.0, dmg, hit_set) > 0:
			Sfx.play("arrow_hit")
			if not pierce:
				queue_free()
				return
		for e in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("breakable"):
			if e.dead or hit_set.has(e):
				continue
			if (e.global_position + Vector2(0, -8)).distance_to(global_position) < e.rad + 6.0:
				hit_set[e] = true
				var crit: bool = randf() < float(Game.W().crit) + Game.crit_bonus()
				e.take_hit(dmg * (1.8 if crit else 1.0), dir, crit, 0.4 if not pierce else 1.2)
				if mn: mn.sparks(global_position, 4)
				Sfx.play("arrow_hit")
				if not pierce:
					queue_free()
					return
		if life <= 0.0:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		var a := dir.angle()
		draw_set_transform(Vector2.ZERO, a, Vector2.ONE)
		draw_rect(Rect2(-9, -0.5, 12, 1), Color("8a6a3a"))
		Puppet.poly(self, PackedVector2Array([Vector2(3, -2), Vector2(7, 0), Vector2(3, 2)]), Color("d8dcd4"))
		draw_rect(Rect2(-10, -2, 3, 1), Color("c84a3a"))
		draw_rect(Rect2(-10, 1, 3, 1), Color("c84a3a"))
		if pierce:
			draw_rect(Rect2(-14, -1, 6, 2), Color(1, 0.8, 0.4, 0.6))
var step_i := 0
var st_regen_wait := 0.0
var lantern: PointLight2D
var main: Node

var hp: float:
	get: return Game.hp
	set(v): Game.hp = v
var mhp: float:
	get: return Game.mhp

func _ready() -> void:
	add_to_group("player")
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(8, 5)
	cs.shape = sh
	cs.position = Vector2(0, -2)
	add_child(cs)
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.name = "Cam"
	add_child(cam)
	lantern = Game.light(Color(1.0, 0.82, 0.6), 0.0, 1.5)
	lantern.position = Vector2(0, -12)
	lantern.shadow_enabled = true
	lantern.shadow_color = Color(0, 0, 0, 0.5)
	add_child(lantern)
	prints_node = Node2D.new()
	prints_node.top_level = true
	prints_node.z_index = -1
	prints_node.draw.connect(_draw_prints)
	add_child(prints_node)
	Game.leveled.connect(func(_l):
		vict_t = 1.5
		lvl_fx = 1.6
		Sfx.play("level"))

func _physics_process(dt: float) -> void:
	t += dt
	dead_t = dead_t + dt if dead else 0.0
	if dead: queue_redraw()
	main = get_tree().get_first_node_in_group("main")
	if main and main.mine and main.mine.has_method("drive"):
		lantern.visible = false       # in the saddle on the racing ground: the race moves him and draws him
		main.mine.drive(self)
		queue_redraw()
		return
	lantern.energy = Game.night() * (0.5 if main and main.zone in ["snow", "high"] else 0.9) + (0.25 if main and main.zone == "forest" else 0.0)
	lantern.visible = lantern.energy > 0.03 or (main != null and (main.mine != null or main.inside != null))
	if main and main.mine:
		lantern.energy = 1.05 if not main.mine.has_method("view") else 0.3
		lantern.texture_scale = 2.2
		lantern.shadow_enabled = false
	else:
		lantern.shadow_enabled = true
		lantern.texture_scale = 1.5
	for k in ["flash", "hurt_t", "dodge_cd", "combo_t", "drink", "lvl_fx", "st_regen_wait", "parry_t", "parry_anim", "riposte_fx", "dodge_atk_t", "lunge_t", "perfect_cd",
			"knock_t", "whistle_t", "parry_ok", "block_hit", "vict_t", "switch_t", "turn_t", "twirl_t", "crouch_t", "slow_t", "root_t", "burn_t", "poison_t", "pull_t"]:
		set(k, maxf(0.0, get(k) - dt))
	for g in ghosts:
		g.l -= dt
	ghosts = ghosts.filter(func(g): return g.l > 0.0)
	if dead:
		queue_redraw()
		return
	if sailing:
		var hd = get_tree().get_first_node_in_group("hud")
		var iv := Input.get_vector("left", "right", "up", "down")
		if hd and hd.blocking():
			iv = Vector2.ZERO
		sailing.steer(dt, iv, Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("dodge") or (TouchUI.active and iv.length() > 0.92))
		if main.ocean and not (hd and hd.blocking()) and _atk_pressed():
			main.ocean.life.broadside(get_global_mouse_position())
		if sailing == null:
			return
		global_position = sailing.global_position
		velocity = Vector2.ZERO
		face = sailing.fwd()
		swimming = false
		moving = false
		Game.st = minf(Game.mst, Game.st + dt * 32.0)
		return
	_swim_update(dt)
	_afflictions(dt)
	if st_regen_wait <= 0.0 and not swimming:
		Game.st = minf(Game.mst, Game.st + dt * 32.0 * Game.st_regen_mult())
	var hud = get_tree().get_first_node_in_group("hud")
	var inp := Input.get_vector("left", "right", "up", "down")
	if hud and hud.blocking():
		inp = Vector2.ZERO
	last_inp = inp
	if not (hud and hud.blocking()):
		if Input.is_action_just_pressed("mount"):
			try_mount(hud)
		elif Input.is_action_just_pressed("whistle"):
			whistle(hud)
	if riding:
		_ride(dt, inp, hud)
		if hop_t > 0.0:
			_hop_update(dt)
		return
	if not exec.is_empty():
		_exec_update(dt)
		_pose(dt)
		queue_redraw()
		return
	if Input.is_action_just_pressed("crouch") and not (hud and hud.blocking()) and not swimming and main and main.stealth.on():
		crouch = not crouch
		pz_sqv += -2.0 if crouch else 1.5
		Sfx.play("equip", -14.0)
	if crouch and (swimming or hurt_t > 0.2 or knock_t > 0.0 or drink > 0.7 or heavy and swing > 0.0): crouch = false
	if whistle_t > 0.0:
		inp = Vector2.ZERO
	if approach_t > 0.0:
		var hz := horse()
		approach_t -= dt
		if inp.length() > 0.1 or hz == null or not hz.visible:
			approach_t = 0.0              # the player took over
		else:
			var dv: Vector2 = hz.global_position + Vector2(-hz.fs * 16.0, 4.0) - global_position
			if dv.length() < 12.0 or global_position.distance_to(hz.global_position) < MOUNT_R - 8.0:
				approach_t = 0.0
				try_mount(hud)
				return
			inp = dv.normalized()
	if hop_t > 0.0:
		_hop_update(dt)
	if art_t > 0.0:
		_art_update(dt)
	elif knock_t > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 420.0 * dt)
		if knock_t < 0.5 and knock_t + dt >= 0.5 and main:
			main.dust(global_position + Vector2(0, 1), 5)    # pushing off the ground
	elif dodge > 0.0:
		dodge -= dt
		if dodge <= 0.0:
			dodge_atk_t = 0.3
		velocity = dodge_dir * 215.0 * (0.35 + dodge / 0.26)
		if int(dodge * 60.0) % 3 == 0:
			ghosts.append({"p": global_position, "l": 0.22, "fs": 1.0 if face.x >= 0.0 else -1.0})
	else:
		var locked: Node = main.lock if main else null
		if locked and is_instance_valid(locked) and swing <= 0.0:
			face = (locked.global_position - global_position).normalized()
		elif touch_aim != Vector2.ZERO and not (hud and hud.blocking()):
			face = touch_aim
		elif mouse_aim and swing <= 0.0 and not (hud and hud.blocking()):
			var to_m := Game.mouse_world(self) - (global_position + Vector2(0, -10))
			if to_m.length() > 3.0:
				face = to_m.normalized()
		elif inp.length() > 0.1 and swing <= 0.0:
			face = inp.normalized()
		var sp := SPEED * (0.3 if swing > 0.0 else (0.5 if drink > 0.0 or Input.is_action_pressed("block") else (0.78 if locked else 1.0)))
		if swimming:
			sp = SPEED * (0.5 if water == 1 else 0.42)
		if Game.w("swift"): sp *= 1.9
		# Shift while moving: run (burns stamina)
		if crouch and (Input.is_key_pressed(KEY_SHIFT) or TouchUI.run) and inp.length() > 0.1: crouch = false      # up and running
		if crouch: sp *= 0.55
		sprinting = (Input.is_key_pressed(KEY_SHIFT) or TouchUI.run) and not swimming and swing <= 0.0 and inp.length() > 0.1 and not locked and Game.st > 2.0 and drink <= 0.0
		if sprinting:
			sp *= 1.55
			Game.st = maxf(0.0, Game.st - 12.0 * dt)
			st_regen_wait = 0.35
		if slow_t > 0.0:
			sp *= slow_k
		if root_t > 0.0:
			sp = 0.0
		# eased starts and stops: a short build-up and a short slide instead of instant velocity
		var want := inp * sp
		var acc := (520.0 if swimming else 1500.0) if want.length() >= velocity.length() else (380.0 if swimming else 1250.0)
		velocity = velocity.move_toward(want, acc * dt)
		if lunge_t > 0.0:
			velocity = face * 175.0
		if pull_t > 0.0 and is_instance_valid(pull_src):
			var pv: Vector2 = pull_src.global_position - global_position
			if pv.length() > 22.0:
				velocity = velocity * (1.0 - 0.7 * pull_k) + pv.normalized() * 230.0 * pull_k
		if not (hud and hud.blocking()) and not swimming:
			var kn := -1
			for wi in 6: if Input.is_key_pressed(KEY_1 + wi): kn = wi
			if kn != key_n and kn >= 0 and swing <= 0.0: take_arm(Game.next_of(Game.KINDS[kn]))
			key_n = kn
			if Input.is_action_just_pressed("restart") and swing <= 0.0:
				var q: String = Game.quick
				if Game.count(q) <= 0:
					if hud: hud.toast("NO %s LEFT" % Game.ITEMS.get(q, {"name": "ITEM"}).name.to_upper())
				else:
					var r := Game.use_item(q)
					if r == "ok":
						Sfx.play("potion" if Game.ITEMS[q].use == "heal" else "kindle")
						if main:
							main.heal_fx(global_position) if Game.ITEMS[q].use == "heal" else main.sparks(global_position + Vector2(0, -12), 10)
							main.popup(global_position + Vector2(0, -30), Game.ITEMS[q].name.to_upper(), false, Game.RAR_COL[Game.ITEMS[q].rar])
					elif hud and r != "":
						hud.toast(r.to_upper())
			if Input.is_action_just_pressed("interact") and swing <= 0.0 and not moving and approach_t <= 0.0 and not (horse() != null and horse().visible and horse().global_position.distance_to(global_position) < REACH_R):
				crouch_t = 0.34
			if Input.is_action_just_pressed("blood") and swing <= 0.0 and art_t <= 0.0:
				_try_blood(hud)
			elif Input.is_action_just_pressed("art") and swing <= 0.0:
				_try_art(hud)
			elif Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0 and Game.st >= 22.0:
				Game.st -= 22.0
				st_regen_wait = 0.5
				dodge = 0.26
				dodge_cd = 0.5
				dodge_dir = inp.normalized() if inp.length() > 0.1 else face
				swing = 0.0
				Sfx.play("dodge")
				if main:
					main.dust(global_position, 6)
					main.stealth.make_noise(62.0)
			elif (Input.is_action_just_pressed("heavy") or (_atk_pressed() and Input.is_key_pressed(KEY_SHIFT))) and swing <= 0.0 and Game.st >= 20.0:
				heavy = true
				shot_done = false
				combo = 2
				spin_dir = -1.0 if face.x < 0.0 else 1.0
				swing_len = 0.52 * Game.W().spd
				swing = swing_len
				Game.st -= 28.0 * Game.W().st
				st_regen_wait = 0.7
				hit_done = false
				combo_t = 0.0
				Sfx.play("heavy_wind")
			elif Input.is_action_just_pressed("block") and swing <= 0.0 and Game.st >= 8.0:
				parry_t = 0.2
				parry_anim = 0.3
				Game.st -= 8.0
				st_regen_wait = 0.4
				Sfx.play("parry_try")
			elif _atk_pressed() and swing <= 0.0 and Game.st >= 10.0:
				heavy = false
				shot_done = false
				combo = (combo + 1) % 3 if combo_t > 0.0 else 0
				dash_atk = false
				if dodge_atk_t > 0.0 and Game.wk() != "bow":
					# out of a roll straight into a lunging stab
					dash_atk = true
					combo = 1
					lunge_t = 0.12
					dodge_atk_t = 0.0
				if Game.wk() == "bow":
					combo = 0
				swing_len = (0.3 if combo == 2 else 0.2) * Game.W().spd * (1.6 if Game.wk() == "bow" else 1.0)
				swing = swing_len
				Game.st -= (10.0 if combo < 2 else 18.0) * Game.W().st
				st_regen_wait = 0.45
				hit_done = false
				combo_t = 0.65
				if combo == 2:
					_bark(["h_die", "h_come", "h_father", "h_nottoday", "h_isthat"][randi() % 5], 0.18)
				velocity += face * 60.0
			elif Input.is_action_just_pressed("potion") and drink <= 0.0:
				if Game.potions > 0 and Game.hp < Game.mhp:
					Game.potions -= 1
					drink = 0.9
					Game.hp = minf(Game.mhp, Game.hp + Game.estus_heal())
					Sfx.play("estus")
					if main:
						main.heal_fx(global_position)
				elif Game.potions <= 0 and hud:
					hud.toast("ESTUS FLASK IS EMPTY")
	moving = velocity.length() > 5.0 and dodge <= 0.0
	if moving:
		var p0 := ph
		ph += dt * (8.0 + velocity.length() * 0.07)
		if floor(p0 / PI) != floor(ph / PI):
			step_i += 1
			var sk := _step_kind()
			Sfx.play(sk, -11.0 if crouch else 0.0)
			if sk == "step_snow" or sk == "step_sand":
				_footprint(sk == "step_snow")
			if main and not swimming and not crouch:
				if sprinting:
					main.dust(global_position - velocity.normalized() * 4.0 + Vector2(0, 1), 3)
				elif step_i % 2 == 0:
					main.dust(global_position + Vector2(0, 1), 2)
	move_and_slide()
	if swing > 0.0:
		swing -= dt
		if swing <= 0.0 and combo == 2 and not heavy and not dash_atk and Game.wk() == "sword":
			twirl_t = 0.45      # the finisher ends in a flourish of the blade
		var pr := 1.0 - swing / swing_len
		if pr > (0.62 if heavy else 0.35) and not hit_done:
			hit_done = true
			_strike()
			_slash_fx()
	_pose(dt)
	# turning on the spot from one side to the other: a beat facing the camera in between
	var sxn := -1.0 if face.x < 0.0 else 1.0
	if sxn != prev_sx and absf(face.y) <= 0.45 and not moving and swing <= 0.0 and dodge <= 0.0:
		turn_t = 0.09
	prev_sx = sxn
	if not prints.is_empty():
		for f in prints:
			f.l -= dt
		prints = prints.filter(func(f): return f.l > 0.0)
		prints_node.queue_redraw()
	queue_redraw()

## Springs that drive squash/stretch, lean and nudges: anticipation before a swing, follow-through after it,
## run lean, skids, turn-arounds, recoil, roll take-off and landing, breathing and idle weight shifts.
func _pose(dt: float) -> void:
	smear_t = maxf(0.0, smear_t - dt)
	var fs := 1.0 if face.x >= 0.0 else -1.0
	var speed := velocity.length()
	var low := Game.hp < Game.mhp * 0.3
	var tsq := 1.0
	var tln := 0.0
	var toff := Vector2.ZERO
	var pr := 1.0 - swing / swing_len if swing > 0.0 else 0.0
	var wind_at := 0.55 if heavy else 0.22
	var phase := ""
	if dodge > 0.0: phase = "roll"
	elif hurt_t > 0.2: phase = "hurt"
	elif swing > 0.0: phase = "wind" if pr < wind_at else "strike"
	elif art_t > 0.0 or lunge_t > 0.0: phase = "art"
	elif drink > 0.0: phase = "drink"
	elif parry_anim > 0.12: phase = "parry"
	elif moving: phase = "run"
	if swimming: phase = "swim"
	idle_t = idle_t + dt if phase == "" else 0.0
	run_t = run_t + dt if (phase == "run" and speed > 60.0) else (run_t if phase == "run" else 0.0)
	match phase:
		"run":
			tln = clampf(velocity.x / SPEED, -1.2, 1.2) * 1.8
			tsq = 1.0 - 0.025 * absf(sin(ph))          # contact squash on every footfall
			if sprinting and velocity.length() > 95.0:
				# sprint: driven forward over the front foot, a bound between strides, hard landings
				var mv := velocity.normalized()
				tln = signf(mv.x) * 3.4 if absf(mv.x) > 0.3 else fs * 1.2
				tsq = 1.0 - 0.07 * absf(sin(ph)) + 0.03 * absf(cos(ph))
				toff = Vector2(0, -1.6 * absf(cos(ph))) + mv * 1.5
			if low:
				tln += sin(ph) * 0.9                    # a wounded hitch in the stride
				tsq -= 0.03 * maxf(0.0, sin(ph))
		"":
			tsq = 1.0 + (0.045 if low else 0.032) * (0.5 + 0.5 * sin(t * (3.6 if low else 2.3)))   # chest rising
			if low:
				tln = fs * 0.9                         # hunched over the wound
			if idle_t > 4.0:
				tln += sin((idle_t - 4.0) * 1.3) * 0.9  # shifting weight from foot to foot
		"wind":
			tsq = 0.87 if heavy else 0.93
			tln = -fs * (2.6 if heavy else 1.5)
			toff = -face * (1.5 if heavy else 1.0)
		"strike":
			var big := heavy or combo == 2
			tsq = 1.06 if big else 1.03
			tln = fs * (3.0 if big else 2.2)
			toff = face * (4.0 if heavy else (3.0 if combo == 2 else 2.0))
		"art":
			tln = fs * 2.4
			tsq = 1.04
		"drink":
			tln = -fs * 1.1                            # head tipped back with the flask
			tsq = 1.02
		"parry":
			tln = -fs * 1.4
			tsq = 0.95
		"hurt":
			tln = signf(velocity.x if absf(velocity.x) > 5.0 else -fs) * 2.6      # head snapped away from the blow
			tsq = 0.92
		"roll":
			var k := 1.0 - dodge / 0.26
			tsq = 0.86 if k < 0.14 else (0.9 if k > 0.8 else 0.97)
			tln = clampf(dodge_dir.x, -1.0, 1.0) * (4.5 if k < 0.8 else -1.5)   # driving forward, then braking back
	if crouch and phase in ["", "run"]:
		tsq = 0.86 + (0.012 * sin(t * 2.3) if phase == "" else 0.02 * absf(cos(ph)))
		tln = fs * 1.6 if phase == "" else clampf(velocity.x / SPEED, -1.0, 1.0) * 4.0 + fs * 0.8
	if dead:
		tsq = 1.0; tln = 0.0; toff = Vector2.ZERO
	# ---- one-shot accents on state changes
	if phase != prev_phase:
		if phase == "wind":
			pz_sqv -= 2.2 if heavy else 1.2
		elif phase == "strike":
			pz_sqv += 3.0 if (heavy or combo == 2) else 2.0
			pz_offv += face * (60.0 if heavy else 35.0)
			smear_t = 0.08
		elif phase == "hurt":
			pz_lnv += signf(velocity.x if absf(velocity.x) > 5.0 else -fs) * 45.0
			pz_sqv -= 2.0
		elif phase == "parry":
			pz_sqv -= 1.5
		elif prev_phase == "run" and phase == "" and run_t > 0.35 and last_inp.length() < 0.1:
			# skid to a stop: the body pitches forward over planted feet, a scuff of dust
			pz_lnv += signf(prev_vx) * 60.0
			pz_sqv -= 1.2
			if main: main.dust(global_position + Vector2(signf(prev_vx) * 4.0, 1), 4)
			run_t = 0.0
	if prev_dodge <= 0.0 and dodge > 0.0:
		pz_sq = 0.84                                 # crouch to spring into the roll
	elif prev_dodge > 0.0 and dodge <= 0.0 and not dead:
		pz_sq = 0.86                                 # land heavy out of it
		pz_sqv = 0.0
		if main: main.dust(global_position + Vector2(0, 1), 7)
	if phase == "run" and absf(velocity.x) > 35.0 and absf(prev_vx) > 35.0 and signf(velocity.x) != signf(prev_vx):
		pz_sq = 0.9                                  # plant and turn
		pz_lnv += signf(velocity.x) * 25.0
		if main: main.dust(global_position + Vector2(0, 1), 3)
	prev_phase = phase
	prev_dodge = dodge
	prev_vx = velocity.x
	# ---- springs (underdamped: a little overshoot reads as weight)
	pz_sqv += ((tsq - pz_sq) * 340.0 - pz_sqv * 20.0) * dt
	pz_sq = clampf(pz_sq + pz_sqv * dt, 0.8, 1.18)
	pz_lnv += ((tln - pz_ln) * 260.0 - pz_lnv * 18.0) * dt
	pz_ln = clampf(pz_ln + pz_lnv * dt, -5.0, 5.0)
	pz_offv += ((toff - pz_off) * 420.0 - pz_offv * 30.0) * dt
	pz_off = (pz_off + pz_offv * dt).limit_length(6.0)

const SLASH_FX := {"sword": ["melee/sword-slash", "melee/double-slash", "melee/sword-slash"], "greatsword": ["melee/heavy-cleave"],
	"axe": ["melee/hammer-smash"], "spear": ["melee/thrust"], "dagger": ["melee/dagger-flurry"]}

## Small hand-made animation layers on top of the sprite sheet.
func _draw_extra(anim: String, pr: float) -> void:
	var fs := -1.0 if face.x < 0.0 else 1.0
	if anim == "drink" and whistle_t > 0.0 and drink <= 0.0:
		# whistling: two fingers raised to the lips
		var k3 := 1.0 - whistle_t / 0.7
		var up3 := sin(clampf(k3 * 3.0, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.8, 1.0, k3))
		var hp3 := Vector2(fs * (6.0 - 2.0 * up3), -12.0 - 10.0 * up3)
		draw_rect(Rect2(hp3 + Vector2(-1, -1), Vector2(3, 3)), Color(0.12, 0.1, 0.1))
		draw_rect(Rect2(hp3 + Vector2(0, -3), Vector2(1, 2)), Color(0.78, 0.6, 0.5))
		draw_rect(Rect2(hp3 + Vector2(1, -3), Vector2(1, 2)), Color(0.78, 0.6, 0.5))
	elif anim == "drink":
		# Estus: the flask is raised to the lips, tipped, lowered; its ember light flickers on the hood
		var k := 1.0 - drink / 0.9
		var up := sin(clampf(k * 1.4, 0.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.75, 1.0, k))
		var hp := Vector2(fs * (7.0 - 3.0 * up), -12.0 - 9.0 * up)
		var tilt := up * 0.9 * fs
		draw_set_transform(hp, tilt, Vector2.ONE)
		draw_rect(Rect2(-2, -4, 4, 6), Color(0.08, 0.06, 0.05))
		draw_rect(Rect2(-1, -3, 2, 4), Color(0.95, 0.42, 0.12))
		draw_rect(Rect2(-1, -6, 2, 2), Color(0.25, 0.2, 0.16))
		draw_set_transform(Vector2.ZERO)
		Puppet.disc(self, hp, 5.0, Color(1.0, 0.45, 0.15, 0.12 + 0.05 * sin(t * 18.0)))
	elif anim == "wind" and heavy:
		# charging a heavy blow: crimson embers drawn up along the blade
		var k2 := clampf(pr / 0.55, 0.0, 1.0)
		for i in 6:
			var ph2 := fmod(t * 2.5 + i / 6.0, 1.0)
			var p2 := Vector2(fs * (6.0 + sin(i * 2.1 + t * 3.0) * 5.0), -6.0 - ph2 * 22.0)
			draw_rect(Rect2(p2.round(), Vector2(1, 1 + int(k2 * 2.0))), Color(0.9, 0.18, 0.12, (1.0 - ph2) * k2))
		Puppet.disc(self, Vector2(fs * 8.0, -12.0), 3.0 + 3.0 * k2, Color(0.8, 0.1, 0.08, 0.15 * k2))
	elif anim == "" and Game.hp < Game.mhp * 0.3 and fmod(t, 2.4) < 0.5:
		# hurt badly: a cold breath at the mouth and a drop of blood falling now and then
		var bk := fmod(t, 2.4) / 0.5
		Puppet.disc(self, Vector2(fs * (4.0 + bk * 4.0), -22.0 - bk * 2.0), 1.0 + bk * 2.0, Color(0.8, 0.82, 0.86, 0.25 * (1.0 - bk)))
		draw_rect(Rect2(Vector2(fs * -2.0, -10.0 + bk * 10.0).round(), Vector2(1, 1)), Color(0.55, 0.05, 0.05, 1.0 - bk))

## Every action gets its own body language. Returns a pose override for HeroArt: which body frame and view,
## and where/how Kael holds his longsword (sprite-space degrees: 0 = forward in side view, -90 = up, 90 = down).
func _act_pose(anim: String, pr: float) -> Dictionary:
	if HeroArt.texbody == null or swimming or dead:
		return {}
	var kd_ := Game.wk()
	var isw := kd_ != "bow"                 # everything but a bow is carried and swung in Kael's own hand
	var v := 0 if face.y > 0.45 else (2 if face.y < -0.45 else 1)
	var sxv := -1.0 if (v == 1 and face.x < 0.0) else 1.0
	var F: float = [90.0, 0.0, -90.0][v]                    # "forward" in sprite space for this view
	var fwd: Vector2 = [Vector2(0, 2), Vector2(3, 0), Vector2(0, -2)][v]
	var wind_at := 0.55 if heavy else 0.22
	if art_t > 0.0 and isw and kd_ != "sword":
		var ak := 1.0 - art_t / art_len
		match kd_:
			"greatsword":
				var g := 1.0 - pow(1.0 - clampf((ak - 0.35) / 0.25, 0.0, 1.0), 3.0)
				return {"fi": 8 if g <= 0.0 else 9, "swa": lerpf([-115.0, -130.0, -65.0][v], [95.0, 55.0, -100.0][v], g), "hoff": Vector2(0, -3.0 * (1.0 - g)) + fwd * g, "behind": false}
			"axe":
				var q := fmod(ak * 3.0, 1.0); var dr := 1.0 if int(ak * 3.0) % 2 == 0 else -1.0
				return {"fi": 9, "swa": F + (-75.0 + 150.0 * q) * dr, "hoff": fwd}
			_: return {"fi": 9, "swa": F, "hoff": fwd * (1.0 + 2.0 * sin(ak * PI))}
	match anim:
		"roll":
			# DASH: no tumble - a low, committed lunge. Crouch-launch, a held forward-driving pose with the
			# blade trailing behind, then a braking skid back into guard.
			var kd := 1.0 - dodge / 0.26
			var dv := dodge_dir if dodge_dir.length() > 0.1 else face
			var vd := 0 if dv.y > 0.45 else (2 if dv.y < -0.45 else 1)
			var sxd := -1.0 if (vd == 1 and dv.x < 0.0) else 1.0
			var Fd: float = [90.0, 0.0, -90.0][vd]
			var trail: float = Fd + (160.0 if vd == 1 else 170.0)
			if kd < 0.14:
				return {"fi": 8, "view": vd, "sx": sxd, "swa": trail - 30.0, "dy": 1.0}
			if kd < 0.8:
				return {"fi": 9, "view": vd, "sx": sxd, "swa": trail, "dy": 1.0, "hoff": Vector2(-1, 1) if vd == 1 else Vector2.ZERO}
			return {"fi": 8, "view": vd, "sx": sxd, "swa": trail - 50.0 * (kd - 0.8) / 0.2, "dy": 1.0}
		"knock", "hurt":
			return {}
		"wind", "strike":
			if not isw:
				return {}
			if blood_strike and anim == "wind":
				# the rite: down on one knee, the blade drawn across the palm
				var kk := pr / wind_at
				return {"fi": 14, "view": 3, "sx": -1.0 if face.x < 0.0 else 1.0, "swa": lerpf(-10.0, 25.0, kk), "hoff": Vector2(-2, -3)}
			if kd_ == "spear" and not (heavy and pr < wind_at * 0.5):
				# the long thrust: drawn back past the hip, then driven out to the end of the arm
				if anim == "wind": return {"fi": 8, "swa": F, "hoff": -fwd * (1.0 + clampf(pr / wind_at, 0.0, 1.0))}
				return {"fi": 9, "swa": F + (4.0 if combo == 1 else -3.0), "hoff": fwd * (0.6 + 3.0 * sin(clampf((pr - wind_at) / (1.0 - wind_at) * 1.15, 0.0, 1.0) * PI))}
			if heavy and kd_ == "sword":
				if anim == "wind":
					# coiled low, the blade swept back behind him, gathering
					var kk2 := clampf(pr / wind_at, 0.0, 1.0)
					return {"fi": 8, "swa": F + 180.0 - 25.0 * kk2, "hoff": -fwd, "dy": 1.0}
				# WHIRLWIND: the whole body turns through every facing with the blade held straight out
				var sp := clampf((pr - wind_at) / (1.0 - wind_at) * 1.25, 0.0, 1.0)
				var d := face.rotated(spin_dir * sp * TAU)
				var vv := 0 if d.y > 0.45 else (2 if d.y < -0.45 else 1)
				var sxx := -1.0 if (vv == 1 and d.x < 0.0) else 1.0
				var ang := rad_to_deg(Vector2(d.x * (sxx if vv == 1 else 1.0), d.y).angle())
				if vv == 1:
					ang = rad_to_deg(Vector2(absf(d.x), d.y).angle())
				return {"fi": 9 if sp < 1.0 else 11, "view": vv, "sx": sxx, "swa": ang, "L": 16}
			if dash_atk:
				# out of the roll: a straight lunging stab, arm fully extended
				var e := sin(clampf(pr / 0.6, 0.0, 1.0) * PI * 0.5)
				return {"fi": 9, "swa": F, "hoff": fwd * (1.0 + 1.5 * e), "L": 16}
			if combo == 2 or heavy:
				# finisher: a leaping overhead cleave that splits the ground
				var up: float = [-115.0, -130.0, -65.0][v]
				var dn: float = [95.0, 55.0, -100.0][v]
				if anim == "wind":
					var kk3 := clampf(pr / wind_at, 0.0, 1.0)
					return {"fi": 8, "swa": lerpf(F - 20.0 if v != 1 else 20.0, up, kk3), "hoff": Vector2(0, -3 * kk3), "dy": -roundf(2.0 * kk3), "behind": false}
				var e2 := clampf((pr - wind_at) / (1.0 - wind_at) * 2.2, 0.0, 1.0)
				e2 = 1.0 - pow(1.0 - e2, 3.0)
				return {"fi": 9, "swa": lerpf(up, dn, e2), "hoff": Vector2(0, -3.0 * (1.0 - e2)) + fwd * e2, "dy": -roundf(2.0 * (1.0 - e2)), "L": 16}
			return {}
		"drink":
			# the sword hangs from the other hand, point to the ground, while he drinks
			return {"swa": [100.0, 96.0, 80.0][v], "hoff": Vector2(0, 2)} if isw else {}
		"kneel":
			return {}
	if crouch and parry_ok <= 0.0 and parry_anim <= 0.0 and riposte_fx <= 0.25 and not Input.is_action_pressed("block"):
		# stalking: knees bent, head down, the blade held low and back so that it catches no light
		var C := {"dy": 2.0} if moving else {"fi": 8, "dy": 2.0}
		if isw: C.merge({"swa": [150.0, 165.0, 40.0][v], "hoff": Vector2(-1, 2), "L": 13})
		return C
	if not isw:
		return {}
	# ---- states outside the strike
	if riposte_fx > 0.25:
		# riposte: driven in to the hilt, then twisted
		var tw := 0.0 if riposte_fx > 0.4 else sin(t * 60.0) * 6.0
		return {"fi": 9, "swa": F + tw, "hoff": fwd * 2.0, "L": 16}
	if parry_ok > 0.0:
		# deflection: the enemy steel is batted aside with a sharp outward sweep
		var e3 := 1.0 - parry_ok / 0.3
		var a0: float = [-70.0, -70.0, -110.0][v]
		var a1: float = [10.0, 30.0, -170.0][v]
		return {"fi": 9, "swa": lerpf(a0, a1, ease(e3, 0.3)), "hoff": Vector2(1, -4)}
	if parry_anim > 0.0:
		# the parry: blade snapped up across the body to meet the blow
		var e4 := clampf((0.3 - parry_anim) / 0.06, 0.0, 1.0)
		return {"fi": 8, "swa": [-70.0, -70.0, -110.0][v], "w": e4, "hoff": Vector2(1, -4) * e4}
	if Input.is_action_pressed("block") and swing <= 0.0 and art_t <= 0.0 and not (main and main.hud and main.hud.blocking()):
		# guard: the longsword held up and forward, ready
		var j := Vector2(-2, 1) * (block_hit / 0.2)
		var G := {"swa": [-25.0, -40.0, -155.0][v], "hoff": [Vector2(5, -6), Vector2(3, -4), Vector2(-3, -5)][v] + j, "behind": v == 2}
		if not moving:
			G["fi"] = 11
		return G
	if twirl_t > 0.0:
		# finisher flourish: a full twirl of the blade before it settles
		var e5 := 1.0 - twirl_t / 0.45
		return {"spin": -360.0 * ease(e5, -1.8) * (1.0 if v != 0 else -1.0), "hoff": Vector2(0, -1)}
	if switch_t > 0.0:
		# drawing the steel: pulled from behind the back and brought round to the guard
		var e6 := 1.0 - switch_t / 0.36
		return {"fi": 8 if e6 < 0.5 else 11, "swa": F + 200.0, "w": 1.0 - ease(e6, 0.5), "glint": e6 > 0.7 and e6 < 0.85}
	if vict_t > 0.0 and swing <= 0.0 and not moving:
		# triumph: the sword raised to the sky, a glint at the point
		var e7 := clampf((1.5 - vict_t) / 0.2, 0.0, 1.0) * clampf(vict_t / 0.25, 0.0, 1.0)
		return {"fi": 8, "view": v, "swa": -90.0 + (8.0 if v == 1 else -6.0), "w": e7, "hoff": Vector2(0, -6) * e7, "glint": e7 > 0.95 and fmod(t, 0.5) < 0.12, "behind": false}
	if crouch_t > 0.0:
		# reaching down to the chest / the item: knees bent, the blade lowered out of the way
		return {"fi": 8, "swa": [110.0, 80.0, 70.0][v], "dy": 2.0 if crouch_t > 0.08 and crouch_t < 0.28 else 1.0}
	if turn_t > 0.0:
		return {"view": 0, "fi": 11}
	if anim == "" and not moving and swing <= 0.0 and idle_t > 5.0:
		# idle variants: plant the sword, rest it on the shoulder, look around
		var it := idle_t - 5.0
		var ph2 := fmod(it, 7.0)
		var w := clampf(ph2 / 0.35, 0.0, 1.0) * clampf((6.6 - ph2) / 0.35, 0.0, 1.0)
		match int(it / 7.0) % 3:
			0:
				return {"fi": 11, "swa": [90.0, 88.0, 88.0][v], "hoff": [Vector2(6, -3), Vector2(4, -3), Vector2(-6, -2)][v] * w, "w": w, "L": 14, "behind": false}
			1:
				return {"fi": 11, "swa": [-125.0, -145.0, -60.0][v], "hoff": [Vector2(3, -9), Vector2(-1, -7), Vector2(-3, -8)][v] * w, "w": w}
			2:
				if ph2 > 1.0 and ph2 < 2.4:
					return {"view": 1, "sx": -1.0, "fi": 11} if v != 1 else {"view": 1, "sx": -sxv, "fi": 11}
				if ph2 > 3.4 and ph2 < 4.8:
					return {"view": 1, "sx": 1.0, "fi": 11} if v != 1 else {"view": 0, "fi": 11}
	return {}

## LMB attacks - unless the click landed on the HUD's side menu
func _atk_pressed() -> bool:
	if not Input.is_action_just_pressed("attack"):
		return false
	return not (main and main.hud and main.hud.has_method("mouse_on_menu") and main.hud.mouse_on_menu())

func victory() -> void:
	vict_t = 1.5

func _footprint(snow: bool) -> void:
	var side := Vector2(-face.y, face.x) * (1.5 if step_i % 2 == 0 else -1.5)
	prints.append({"p": (global_position + side).round(), "l": 9.0 if snow else 6.0, "snow": snow, "d": face})
	if prints.size() > 60:
		prints.pop_front()

func _draw_prints() -> void:
	for f in prints:
		var a := clampf(f.l / 3.0, 0.0, 1.0) * (0.35 if f.snow else 0.28)
		var c := Color(0.32, 0.36, 0.46, a) if f.snow else Color(0.3, 0.2, 0.1, a)
		var p: Vector2 = f.p
		if absf(f.d.x) > absf(f.d.y):
			prints_node.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(3, 1)), c)
		else:
			prints_node.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 2)), c)
			prints_node.draw_rect(Rect2(p + Vector2(1, -1), Vector2(1, 2)), c)

func _slash_fx() -> void:
	## pixelfx swing over the code-drawn trail: side swings only (the sheets are drawn facing sideways)
	if main == null or absf(face.x) < 0.45 or swimming:
		return
	var list: Array = SLASH_FX.get(Game.wk(), [])
	if list.is_empty():
		return
	var id: String = list[combo % list.size()]
	if heavy and Game.wk() == "sword":
		id = "melee/heavy-cleave"
	# cold steel for the combo, a crimson edge on the finisher and heavy blows - no rainbow colours
	var tint := Color(0.86, 0.84, 0.82) if combo < 2 and not heavy else Color(0.95, 0.22, 0.18)
	main.pfx(id, global_position, {"flip": face.x < 0.0, "speed": 1.25, "tint": tint})

## The sound of the ground underfoot; rain turns earth to mud and stone slick.
func _step_kind() -> String:
	var k := _ground_kind()
	if main and main.ground_wet > 0.4 and not main.inside and not main.mine:
		if k in ["step_grass", "step_dirt"]:
			return "step_mud"
		if k in ["step_stone", "step_wood"]:
			return "step_wet"
	return k

func _ground_kind() -> String:
	if main == null:
		return "step"
	if swimming:
		return "step_water"
	if main.inside:
		return "step_wood"
	if main.mine:
		return "step_stone"
	if main.ocean and main.ocean.on_pier(global_position):
		return "step_wood"
	var tp := Vector2i(global_position / 16.0)
	if tp.x < 0 or tp.y < 0 or tp.x >= main.MW or tp.y >= main.MH:
		var om: int = main.ocean.mat_out(global_position) if main.ocean else 0
		return {2: "step_snow", 14: "step_snow", 6: "step_sand", 15: "step_sand", 8: "step_stone", 13: "step_stone", 16: "step_stone", 12: "step_dirt", 17: "step_water", 19: "step_water"}.get(om, "step_grass")
	var k: int = tp.y * main.MW + tp.x
	var m: int = main.mat[k]
	if main.face[k] != 0:
		return "step_stone"
	match m:
		2, 14: return "step_snow"
		6, 15: return "step_sand"
		12: return "step_dirt"
		9, 13, 16: return "step_stone"
		17, 18, 19: return "step_water"
	if main.zone_at(global_position) == "lava":
		return "step_dirt"
	return "step_grass"

func _input(e: InputEvent) -> void:
	if TouchUI.active:
		# phones: a browser turns every tap into a fake mouse click too - those must not turn Kael round
		mouse_aim = false
		return
	if e is InputEventMouseMotion and e.relative.length() > 0.5:
		mouse_aim = true
	elif e is InputEventMouseButton and e.pressed:
		mouse_aim = true
	elif e is InputEventJoypadMotion:
		mouse_aim = false

func _swim_update(dt: float) -> void:
	var w: int = main.water_at(global_position) if main else 0
	var was := swimming
	water = w
	swimming = w > 0 and dodge <= 0.0
	if swimming and dodge > 0.0:
		dodge = 0.0
	if swimming != was:
		# splash in or out
		Sfx.play("step_water")
		Sfx.play("dodge")
		splash_t = 0.5
		if main:
			for i in 14:
				main._part(global_position + Vector2(randf_range(-6, 6), -2), Vector2(randf_range(-40, 40), randf_range(-90, -30)), randf_range(0.3, 0.6), Color(0.75, 0.88, 1.0, 0.9), 1, 260.0)
		if swimming:
			swing = 0.0
			_hud_toast("SWIMMING · stamina drains in water")
	if not swimming:
		drown_t = 0.0
		return
	swim_t += dt * (1.0 + velocity.length() * 0.02)
	# a stroke sound each time the arms sweep through the water
	var sfi := int(swim_t * (5.0 if velocity.length() > 10.0 else 3.0)) % 8
	if sfi != swim_fi and (sfi == 2 or (sfi == 6 and velocity.length() <= 10.0)):
		Sfx.play("swim")
	swim_fi = sfi
	splash_t = maxf(0.0, splash_t - dt)
	# stamina drains while afloat, faster in deep sea; when it runs out you start to drown
	var drain := (3.0 if water == 1 else 8.0) * (1.6 if velocity.length() > 10.0 else 1.0)
	Game.st = maxf(0.0, Game.st - drain * dt)
	st_regen_wait = 0.2
	if Game.st <= 0.0:
		drown_t += dt
		if drown_t > 0.6:
			drown_t = 0.0
			Game.hp -= Game.mhp * 0.06
			flash = 0.1
			Sfx.play("hurt")
			if main:
				main.popup(global_position + Vector2(0, -26), "DROWNING", true, Color(0.5, 0.75, 1.0))
				main.hurt_flash()
			if Game.hp <= 0.0:
				Game.hp = 0.0
				dead = true
				if riding: dismount(true)
				died.emit()
	# wake ripples behind a moving swimmer
	wake_t -= dt
	if wake_t <= 0.0 and main:
		wake_t = 0.12 if velocity.length() > 10.0 else 0.4
		main._part(global_position + Vector2(randf_range(-4, 4), 1), -velocity * 0.15 + Vector2(randf_range(-6, 6), 0), 0.7, Color(0.85, 0.95, 1.0, 0.55), 1, 0.0, 2.0)

func _ensure_swim_vp() -> void:
	if swim_vp:
		return
	swim_vp = SubViewport.new()
	swim_vp.size = Vector2i(40, 44)
	swim_vp.transparent_bg = true
	swim_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	swim_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(swim_vp)
	swim_body = Node2D.new()
	swim_vp.add_child(swim_body)
	swim_body.draw.connect(func():
		HeroArt.draw(swim_body, Vector2(20, 26), 1.0, {"face": face, "flash": flash > 0.0, "zone": _zone(), "walk": true, "ph": swim_t * 4.0, "speed": 20.0, "t": t, "x": global_position.x}))

func _hud_toast(s: String) -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and not Game.hints.has("swim"):
		Game.hints["swim"] = true
		hud.hint("swim", "SWIMMING", "You can swim in rivers, lakes and the sea. Water drains stamina - deep sea drains it fast. With no stamina left you drown.")

func _draw_swim() -> void:
	var tex := HeroArt.swim_tex(flash > 0.0) if Game.hero8 else null
	if tex == null:
		_draw_swim_old()
		return
	var moving := velocity.length() > 10.0
	var view := 0 if face.y > 0.45 else (2 if face.y < -0.45 else 1)
	var sx := -1.0 if (view == 1 and face.x < 0.0) else 1.0
	var fi := int(swim_t * (5.0 if moving else 3.0)) % 8
	var bob := roundf(sin(swim_t * 2.6) * 0.8)
	var wl := -6.0 + bob
	var C := HeroArt.PL_C
	var W := HeroArt.SWIM_WL
	var rx := 9.0 if view == 1 else 11.0
	# disturbed water: ripple rings drifting out (calm when treading, trailing when moving)
	for i in 3:
		var k := fmod(swim_t * (0.35 if moving else 0.5) + i / 3.0, 1.0)
		draw_set_transform(-velocity.normalized() * k * 10.0 if moving else Vector2.ZERO, 0.0, Vector2(1, 0.36))
		draw_arc(Vector2(0, wl / 0.36), rx * 0.7 + k * 16.0, 0, TAU, 24, Color(0.86, 0.96, 1.0, 0.38 * (1.0 - k)), 1.0)
	draw_set_transform(Vector2.ZERO)
	# V-shaped wake behind a moving swimmer
	if moving:
		var back := -velocity.normalized()
		var side := Vector2(-back.y, back.x)
		for s2: float in [-1.0, 1.0]:
			for j in 6:
				var d := 4.0 + j * 4.0 + fmod(swim_t * 9.0, 4.0)
				var p: Vector2 = Vector2(0, wl) + back * d + side * s2 * (rx * 0.55 + d * 0.45)
				var a := 0.55 * (1.0 - j / 6.0)
				draw_rect(Rect2(p.round(), Vector2(2, 1)), Color(0.9, 0.97, 1.0, a))
	# darker water where the body sits, and the far half of the foam collar
	draw_set_transform(Vector2(0, wl), 0.0, Vector2(1, 0.32))
	Puppet.disc(self, Vector2.ZERO, rx + 1.0, Color(0.04, 0.14, 0.22, 0.42))
	draw_set_transform(Vector2.ZERO)
	_foam_arc(wl, rx, PI, TAU)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, 1.0))
	# below the waterline: tinted, wobbling, squashed (refraction), fading with depth
	for r in range(W, W + 22):
		var depth := float(r - W) / 22.0
		var off := roundf(sin(t * 4.0 + r * 0.8) * (0.4 + depth))
		var y := wl + (r - W) * 0.78
		draw_texture_rect_region(tex, Rect2(-HeroArt.PL_CX + off, y, C, 1.0), Rect2(fi * C, view * C + r, C, 1),
			Color(0.36, 0.58, 0.7, 0.62 * (1.0 - depth)))
	# above the waterline: head, hood, shoulders and the stroking arms
	draw_texture_rect_region(tex, Rect2(-HeroArt.PL_CX, wl - W, C, W), Rect2(fi * C, view * C, C, W))
	draw_set_transform(Vector2.ZERO)
	# near half of the foam collar, lapping against the chest
	_foam_arc(wl, rx, 0.0, PI)
	# splashes where the hands break the surface
	var splash_f := [2, 3] if view == 1 else [3, 4]
	if moving and fi in splash_f:
		var hs: Array = [Vector2(sx * 13.0, wl)] if view == 1 else [Vector2(-14, wl), Vector2(14, wl)]
		for h in hs:
			for k2 in 4:
				var ph := fmod(swim_t * 5.0, 1.0)
				var q: Vector2 = h + Vector2((k2 - 1.5) * 2.0, -1.0 - absf(sin(k2 * 1.7 + ph * 3.0)) * 3.0 * (1.0 - ph))
				draw_rect(Rect2(q.round(), Vector2(1, 1)), Color(1, 1, 1, 0.85))
	if Game.st <= 0.0 and fmod(t, 0.4) < 0.2:
		Puppet.disc(self, Vector2(sx * 3.0, wl - 16), 1.5, Color(0.8, 0.9, 1.0, 0.8))
		Puppet.disc(self, Vector2(-sx * 2.0, wl - 2), 1.0, Color(0.8, 0.9, 1.0, 0.7))

func _foam_arc(wl: float, rx: float, a0: float, a1: float) -> void:
	var n := 14
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		var wob := sin(swim_t * 6.0 + a * 3.0) * 0.5
		var p := Vector2(cos(a) * (rx + wob), wl + sin(a) * 2.6)
		var c := Color(0.9, 0.97, 1.0, 0.85 if a1 <= PI + 0.01 else 0.5)
		draw_rect(Rect2(p.round(), Vector2(2 if absf(cos(a)) > 0.5 else 1, 1)), c)

func _draw_swim_old() -> void:
	# body sunk to the chest, bobbing on the swell
	var bob := sin(swim_t * 3.0) * 1.0
	var stroke := sin(swim_t * 5.0)
	var fs := 1.0 if face.x >= 0.0 else -1.0
	# soft ring of disturbed water
	for i in 3:
		var k := fmod(swim_t * 0.6 + i / 3.0, 1.0)
		draw_set_transform(Vector2(0, 0), 0.0, Vector2(1, 0.38))
		draw_arc(Vector2.ZERO, 6.0 + k * 12.0, 0, TAU, 20, Color(0.85, 0.95, 1.0, 0.45 * (1.0 - k)), 1.0)
	draw_set_transform(Vector2.ZERO)
	# the hero, sunk to the chest: only the part above the waterline is drawn
	_ensure_swim_vp()
	swim_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	swim_body.queue_redraw()
	var cut := 27.0          # rows of the 44 px render kept above water (head, hood, shoulders)
	draw_texture_rect_region(swim_vp.get_texture(), Rect2(-20, -6 + bob - cut, 40, cut), Rect2(0, 0, 40, cut))
	# darker water just around the body, where it sits in the swell
	draw_set_transform(Vector2(0, -6 + bob), 0.0, Vector2(1, 0.4))
	Puppet.disc(self, Vector2.ZERO, 8.0, Color(0.08, 0.2, 0.3, 0.35))
	draw_set_transform(Vector2.ZERO)
	# foam line at the waterline
	for x in range(-8, 9, 2):
		var y := -6.5 + bob + sin(swim_t * 6.0 + x * 0.7) * 0.6
		draw_rect(Rect2(x, y, 2, 1), Color(0.88, 0.96, 1.0, 0.85))
	# arms pulling through the water: front stroke on one side, recovery on the other
	var arm_c := Color("2a2a32")
	var hand_c := Color("d8a880")
	var a1 := Vector2(fs * (5.0 + stroke * 3.0), -9.0 + bob - absf(stroke) * 3.0)
	var a2 := Vector2(-fs * (5.0 - stroke * 3.0), -8.0 + bob - absf(cos(swim_t * 5.0)) * 2.0)
	draw_line(Vector2(fs * 2.0, -10.0 + bob), a1, arm_c, 2.0)
	draw_rect(Rect2(a1 - Vector2(1, 1), Vector2(2, 2)), hand_c)
	draw_line(Vector2(-fs * 2.0, -10.0 + bob), a2, arm_c, 2.0)
	draw_rect(Rect2(a2 - Vector2(1, 1), Vector2(2, 2)), hand_c)
	# little splashes from the strokes
	if absf(stroke) > 0.92 and velocity.length() > 10.0:
		draw_rect(Rect2(a1 + Vector2(0, -2), Vector2(1, 1)), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(a1 + Vector2(fs * 2.0, -3), Vector2(1, 1)), Color(1, 1, 1, 0.6))
	if Game.st <= 0.0 and fmod(t, 0.4) < 0.2:
		Puppet.disc(self, Vector2(fs * 3.0, -16 + bob), 1.5, Color(0.8, 0.9, 1.0, 0.8))

func _shoot() -> void:
	var ar := Arrow.new()
	ar.dir = face
	ar.global_position = global_position + Vector2(0, -10) + face * 8.0
	ar.dmg = randf_range(11, 15) * Game.dmg_mult() * (2.2 if heavy else 1.0)
	ar.pierce = heavy
	ar.life = 1.2 if heavy else 0.85
	if main:
		main.fx.add_child(ar)
	Sfx.play("bow")

## Blood magic: a share of Kael's own life buys a burst of crimson force around him. Risk for power.
func _try_blood(hud: Node) -> void:
	var cost := maxf(6.0, Game.mhp * 0.12)
	if Game.hp <= cost + 1.0:
		if hud: hud.toast("TOO LITTLE BLOOD LEFT TO SPEND")
		Sfx.play("deny")
		return
	Game.hp -= cost
	Game.add_curse(1.5)
	blood_strike = true
	heavy = true
	combo = 2
	shot_done = false
	swing_len = 0.46
	swing = swing_len
	hit_done = false
	combo_t = 0.0
	Sfx.play("heavy_wind")
	if main:
		main.blood(global_position + Vector2(0, -14), 10)
		main.popup(global_position + Vector2(0, -44), "BLOOD RITE  -%d" % int(cost), true, Color(0.95, 0.2, 0.22))
		main.hurt_k = maxf(main.hurt_k, 0.4)
	if hud: hud.hint("blood_rite", "BLOOD RITE", "Pay in your own blood: V spends 12% of your life for a crimson burst that strikes all around you, bleeds your foes and drinks a little back. Every use deepens the curse.")

func _blood_burst() -> void:
	blood_strike = false
	var dealt := 0.0
	var any := false
	for e in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("breakable"):
		if e.dead:
			continue
		var d: Vector2 = e.global_position - global_position
		if d.length() < 50.0 + e.rad:
			var dmg := randf_range(14, 18) * 2.6 * Game.dmg_mult() * Game.chain_mult()
			e.take_hit(dmg, d.normalized(), true, 3.5)
			if e.has_method("bleed"):
				e.bleed(3.0)
			dealt += dmg
			any = true
			if e.is_in_group("enemy"):
				Game.add_chain(1)
				Game.add_fury(6.0)
			if main: main.blood(e.global_position + Vector2(0, -12), 10)
	Game.hp = minf(Game.mhp, Game.hp + minf(dealt * 0.2, Game.mhp * 0.15))
	Sfx.play("heavy")
	if main:
		main.pfx("melee/spin-slash", global_position, {"tint": Color(0.95, 0.1, 0.14), "scale": 1.5})
		main.shake(6.0 if any else 3.0)
		main.impact(1.2 if any else 0.5)
		if any: main.hitstop(0.14)

func _strike() -> void:
	if blood_strike:
		_blood_burst()
		return
	if Game.wk() == "bow":
		_shoot()
		return
	var Wp: Dictionary = Game.W()
	var reach: float = (34.0 if heavy else (32.0 if combo == 2 else 26.0)) * float(Wp.reach)
	var any := false
	var rip := false
	if main and main.stealth: main.stealth.make_noise(110.0 if heavy else 70.0)
	if heavy:
		Sfx.play("heavy")
		if main: main.dust(global_position + face * 18.0, 8)
	for e in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("breakable"):
		if e.dead:
			continue
		var d: Vector2 = e.global_position - global_position
		if d.length() < reach + e.rad + (8.0 if e.riposte > 0.0 else 0.0) and ((heavy and Game.wk() == "sword") or absf(face.angle_to(d)) < (1.6 if heavy else 1.35) * float(Wp.arc) + (0.15 if Game.wk() == "spear" else 0.0)):
			var crit: bool = randf() < float(Wp.crit) + Game.crit_bonus()
			var dmg := randf_range(12, 17) * (2.4 if heavy else (1.7 if combo == 2 else 1.0)) * (1.8 if crit else 1.0) * Game.dmg_mult() * float(Wp.dmg) * Game.chain_mult()
			var poise: float = (3.0 if heavy else (1.6 if combo == 2 else 1.0)) * float(Wp.poise)
			if dash_atk:
				dmg *= 1.5
				poise += 1.0
			# from behind: an unaware foe takes a sneak attack, an engaged one a backstab
			var efs = e.get("fs")
			if efs != null and e.is_in_group("enemy") and not e.is_boss and e.riposte <= 0.0 and signf(efs) == signf(d.x) and absf(d.x) > 3.0:
				if not e.aggro:
					dmg *= 3.0
					crit = true
					if main: main.popup(e.global_position + Vector2(0, -e.height() - 14), "SNEAK ATTACK", true, Color(0.75, 0.6, 1.0))
				elif e.wind > 0.0 or e.cd > 0.0:
					dmg *= 1.5
					if main: main.popup(e.global_position + Vector2(0, -e.height() - 14), "BACKSTAB", true, Color(0.9, 0.7, 1.0))
			if e.riposte > 0.0:
				# critical strike on a parried / staggered foe
				dmg = randf_range(14, 18) * Game.dmg_mult() * (5.0 if not e.is_boss else 3.4) * (1.5 if Game.wk() == "dagger" else float(Wp.dmg))
				e.riposte = 0.0
				rip = true
				crit = true
				poise = 0.0
				if main:
					main.popup(e.global_position + Vector2(0, -e.height() - 14), "RIPOSTE", true, Color(1.0, 0.85, 0.4))
					main.blood(e.global_position + Vector2(0, -12), 22)
			e.take_hit(dmg, d.normalized(), crit, poise)
			any = true
			_bite(e, dmg, crit)
			if e.is_in_group("enemy") or e.get("dead") == true:
				Game.add_chain(1)
				Game.add_fury(15.0 if rip else (8.0 if heavy else 5.0))
			if Game.wk() in ["axe", "dagger"] and crit and e.has_method("bleed"):
				e.bleed(2.5)
			if main:
				main.sparks(e.global_position + Vector2(0, -10) - d.normalized() * 4.0, 8 if crit else 5)
	if main and main.wander:
		if main.wander.hit_folk(global_position, reach, face, (1.6 if heavy else 1.35) * float(Wp.arc), randf_range(12, 17) * (2.4 if heavy else (1.7 if combo == 2 else 1.0)) * Game.dmg_mult() * float(Wp.dmg)) > 0: any = true
	if rip:
		riposte_fx = 0.5
		Sfx.play("riposte")
		if main:
			main.shake(7.0)
			main.hitstop(0.22)
			main.impact(1.0)
	elif any and main:
		main.shake(5.0 if heavy else (3.5 if combo == 2 else 1.6))
		main.hitstop(0.12 if heavy else (0.09 if combo == 2 else 0.045))
		if heavy:
			main.impact(0.6)

## Weapons of the lords and the kingdoms carry something of their masters: fire, frost, venom, hunger.
func _bite(e: Node, dmg: float, crit: bool) -> void:
	var el: String = Game.W().get("el", "")
	if el == "" or main == null: return
	match el:
		"blood": Game.hp = minf(Game.mhp, Game.hp + minf(dmg * 0.05, Game.mhp * 0.03))
		"bleed", "poison", "fire": if (crit or randf() < 0.3) and e.has_method("bleed"): e.bleed(3.0 if el != "fire" else 2.0)
		"frost": if e.get("cd") != null and not e.get("is_boss"): e.cd = maxf(float(e.cd), 0.55)
		"shadow": Game.add_fury(2.0)
		"holy": if randf() < 0.25: Game.st = minf(Game.mst, Game.st + 12.0)
	for i in 5: main._part(e.global_position + Vector2(randf_range(-4, 4), randf_range(-18, -6)), Vector2(randf_range(-45, 45), randf_range(-60, -10)), randf_range(0.25, 0.5), Arms.EL_C[el], 1, -30.0 if el in ["fire", "shadow", "holy"] else 120.0, 2.0)

# ---------------------------------------------------------------- weapon arts
func _try_art(hud: Node) -> void:
	if Game.fury < 50.0:
		if hud: hud.toast("NOT ENOUGH FURY")
		Sfx.play("ui")
		return
	var w: String = Game.wk()
	art_target = null
	if w == "dagger":
		var best := 150.0
		for e in get_tree().get_nodes_in_group("enemy"):
			var dd: float = e.global_position.distance_to(global_position)
			if not e.dead and dd < best:
				best = dd
				art_target = e
		if art_target == null:
			if hud: hud.toast("NO TARGET IN REACH")
			return
	Game.fury -= 50.0
	art_kind = w
	art_len = ART_LEN[w]
	art_t = art_len
	art_step = 0
	art_hits = {}
	swing = 0.0
	Game.st = maxf(0.0, Game.st - 10.0)
	st_regen_wait = 0.6
	Sfx.play("heavy_wind")
	if main:
		main.popup(global_position + Vector2(0, -50), ART_NAME[w], true, Color(1.0, 0.75, 0.3))
		main.sparks(global_position + Vector2(0, -12), 10)
	if w == "sword" and main:
		cut = preload("res://scripts/flash_cut.gd").new()
		cut.main = main
		cut.a = global_position + Vector2(0, -10)
		main.add_child(cut)
	if w == "dagger":
		# vanish, and step out of the shadow behind the foe
		for i in 4:
			ghosts.append({"p": global_position.lerp(art_target.global_position, i / 4.0), "l": 0.3, "fs": 1.0 if face.x >= 0.0 else -1.0})
		var away: Vector2 = (art_target.global_position - global_position).normalized()
		global_position = art_target.global_position + away * 14.0
		face = -away
		Sfx.play("dodge")

func _art_inv() -> bool:
	if art_t <= 0.0:
		return false
	var k := 1.0 - art_t / art_len
	return art_kind in ["spear", "dagger"] or (art_kind == "greatsword" and k < 0.6) or (art_kind == "sword" and k < 0.7)

func _art_update(dt: float) -> void:
	art_t -= dt
	var k := 1.0 - art_t / art_len
	var Wp: Dictionary = Game.W()
	var r: float = 30.0 * float(Wp.reach)
	velocity = Vector2.ZERO
	match art_kind:
		"sword":
			# iaido draw: hold still while the world darkens, then cross the gap in one cut
			if art_step == 0 and k > 0.36:
				art_step = 1
				var from := global_position
				var mv := face.normalized() * 112.0
				var foes_now := get_tree().get_nodes_in_group("enemy")
				for e in foes_now:
					if e is PhysicsBody2D: add_collision_exception_with(e)
				var hitc := move_and_collide(mv, true)
				for e in foes_now:
					if e is PhysicsBody2D: remove_collision_exception_with(e)
				if hitc:
					mv = hitc.get_travel()
				for i in 5:
					ghosts.append({"p": from.lerp(from + mv, i / 5.0), "l": 0.35, "fs": 1.0 if face.x >= 0.0 else -1.0})
				global_position = from + mv
				var n := 0
				for e in get_tree().get_nodes_in_group("enemy"):
					if e.dead:
						continue
					var q: Vector2 = Geometry2D.get_closest_point_to_segment(e.global_position, from, from + mv)
					if q.distance_to(e.global_position) < 22.0:
						var dmg: float = randf_range(14, 18) * Game.dmg_mult() * 3.0 * Game.chain_mult()
						e.take_hit(dmg, face, true, 2.0)
						if e.has_method("bleed"):
							e.bleed(3.0)
						n += 1
						if main:
							main.blood(e.global_position + Vector2(0, -12), 12)
				if n > 0:
					Game.add_chain(n)
				if is_instance_valid(cut):
					cut.fire(global_position + Vector2(0, -10))
				Sfx.play("riposte")
				Sfx.play("swing")
				if main:
					main.hitstop(0.13 if n > 0 else 0.05)
					main.shake(7.0)
		"greatsword":
			if k < 0.55:
				velocity = face * 140.0
				if int(k * 40.0) % 3 == 0:
					ghosts.append({"p": global_position, "l": 0.18, "fs": 1.0 if face.x >= 0.0 else -1.0})
			elif art_step == 0:
				art_step = 1
				Sfx.play("slam")
				if main: main.pfx("impacts/ground-slam", global_position + face * 10.0, {"z": 3})
				var n := _area(global_position + face * 10.0, 60.0, Vector2.ZERO, 0.0, 2.8, 5.0, 0.0, {})
				if main:
					main.shake(9.0)
					main.dust(global_position + face * 10.0, 22)
					main.hitstop(0.1 if n > 0 else 0.04)
		"axe":
			if art_step < 3 and k > 0.15 + art_step * 0.28:
				art_step += 1
				Sfx.play("swing")
				if main: main.pfx("melee/spin-slash", global_position, {"flip": face.x < 0.0, "tint": Color(0.95, 0.25, 0.2)})
				_area(global_position, r + 6.0, face, 1.4, 1.25, 1.4, 3.5, {})
				velocity = face * 60.0
		"spear":
			velocity = face * 320.0
			if int(k * 60.0) % 2 == 0:
				ghosts.append({"p": global_position, "l": 0.15, "fs": 1.0 if face.x >= 0.0 else -1.0})
			_area(global_position + face * 8.0, 20.0, Vector2.ZERO, 0.0, 2.3, 2.0, 0.0, art_hits)
		"dagger":
			if art_step == 0 and k > 0.35:
				art_step = 1
				if is_instance_valid(art_target) and not art_target.dead:
					var dmg: float = randf_range(14, 18) * Game.dmg_mult() * 4.2 * Game.chain_mult()
					art_target.take_hit(dmg, face, true, 2.0)
					if main: main.pfx("melee/dagger-flurry", global_position, {"flip": face.x < 0.0, "tint": Color(0.6, 0.15, 0.2)})
					if art_target.has_method("bleed"):
						art_target.bleed(4.0)
					Game.add_chain(1)
					if main:
						main.blood(art_target.global_position + Vector2(0, -12), 18)
						main.hitstop(0.14)
						main.shake(5.0)
					Sfx.play("riposte")
		"bow":
			if art_step == 0 and k > 0.3:
				art_step = 1
				for i in 7:
					var ar := Arrow.new()
					ar.dir = face.rotated((i - 3) * 0.13)
					ar.global_position = global_position + Vector2(0, -10) + ar.dir * 8.0
					ar.dmg = randf_range(11, 15) * Game.dmg_mult() * 1.7
					ar.pierce = true
					ar.life = 1.0
					if main: main.fx.add_child(ar)
				Sfx.play("bow")
	if art_t <= 0.0:
		art_t = 0.0
		art_target = null

## Strike every foe in a circle (or a cone when dir is given). Returns how many were hit.
func _area(c: Vector2, r: float, dir: Vector2, cone: float, mult: float, pz: float, bleed_s: float, seen: Dictionary) -> int:
	var Wp: Dictionary = Game.W()
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy") + get_tree().get_nodes_in_group("breakable"):
		if e.dead or seen.has(e):
			continue
		var d: Vector2 = e.global_position - c
		if d.length() > r + e.rad:
			continue
		if dir != Vector2.ZERO and absf(dir.angle_to(d)) > cone:
			continue
		seen[e] = true
		var crit: bool = randf() < float(Wp.crit) + Game.crit_bonus() + 0.1
		var dmg := randf_range(12, 17) * Game.dmg_mult() * float(Wp.dmg) * mult * (1.6 if crit else 1.0) * Game.chain_mult()
		if e.riposte > 0.0:
			dmg *= 2.0
		e.take_hit(dmg, d.normalized() if d.length() > 0.1 else face, crit, pz)
		if bleed_s > 0.0 and e.has_method("bleed"):
			e.bleed(bleed_s)
		if main: main.sparks(e.global_position + Vector2(0, -10), 5)
		n += 1
	if main and main.wander: main.wander.hit_folk(c, r, dir, cone, randf_range(12, 17) * Game.dmg_mult() * float(Wp.dmg) * mult, seen)
	if n > 0:
		Game.add_chain(n)
		if main and art_kind != "greatsword":
			main.hitstop(0.05)
			main.shake(3.0)
	return n

func _draw_art(hand: Vector2, a: float) -> void:
	var k := 1.0 - art_t / art_len
	match art_kind:
		"sword":
			var s := k * TAU * 2.0 + a
			draw_arc(hand, 24.0, s - 2.5, s, 18, Color(1.0, 0.95, 0.8, 0.6), 3.0)
			draw_arc(hand, 30.0, s - 2.0, s, 18, Color(1.0, 0.6, 0.3, 0.4), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
			draw_arc(Vector2.ZERO, 34.0, 0, TAU, 32, Color(1.0, 0.7, 0.3, 0.25 * (1.0 - k)), 2.0)
			draw_set_transform(Vector2.ZERO)
		"greatsword":
			if k > 0.55:
				var q := (k - 0.55) / 0.45
				draw_set_transform(face * 10.0, 0.0, Vector2(1, 0.4))
				draw_arc(Vector2.ZERO, 10.0 + q * 55.0, 0, TAU, 36, Color(1.0, 0.55, 0.2, 0.8 * (1.0 - q)), 4.0)
				draw_arc(Vector2.ZERO, 6.0 + q * 40.0, 0, TAU, 36, Color(1.0, 0.9, 0.6, 0.6 * (1.0 - q)), 2.0)
				draw_set_transform(Vector2.ZERO)
		"axe":
			draw_arc(hand, 22.0, a - 1.3, a + 1.3, 16, Color(0.9, 0.15, 0.1, 0.5 * (1.0 - fmod(k * 3.0, 1.0))), 3.0)
		"spear":
			draw_line(hand - face * 30.0, hand + face * 18.0, Color(0.8, 0.9, 1.0, 0.5), 3.0)
			draw_line(hand - face * 40.0, hand + face * 22.0, Color(1, 1, 1, 0.3), 1.0)
		"dagger":
			for i in 6:
				var p := Vector2(sin(i * 2.1 + k * 9.0), cos(i * 1.7 + k * 7.0)) * 10.0 + Vector2(0, -10)
				Puppet.disc(self, p, 3.0 * (1.0 - k), Color(0.45, 0.25, 0.7, 0.5))
		"bow":
			draw_arc(hand, 14.0, a - 0.5, a + 0.5, 10, Color(1.0, 0.85, 0.4, 0.7 * (1.0 - k)), 2.0)

func _bark(id: String, chance: float) -> void:
	var txt := Voice.say_hero(id, chance, 7.0)
	var hd = get_tree().get_first_node_in_group("hud")
	if txt != "" and hd:
		hd.subtitle("Kael", txt, 2.6)

func take_hit(d: float, from: Vector2, attacker: Node = null, unblockable := false) -> void:
	if dead or sailing or not exec.is_empty() or Game.w("god"):
		return
	if dodge > 0.0 and (0.26 - dodge) < 0.17 and perfect_cd <= 0.0 and attacker != null:
		# rolled through the blow at the last instant: time slows, the attacker is left open
		perfect_cd = 1.2
		Game.st = minf(Game.mst, Game.st + 30.0)
		Game.add_fury(15.0)
		if attacker.has_method("expose"):
			attacker.expose()
		Sfx.play("parry_try")
		if main:
			main.slowmo(0.5, 0.3)
			main.popup(global_position + Vector2(0, -32), "PERFECT DODGE", true, Color(0.6, 0.9, 1.0))
		return
	if dodge > 0.0 or hurt_t > 0.0 or _art_inv():
		return
	# perfect parry: the attacker reels, open for a riposte
	if parry_t > 0.0 and not unblockable and attacker and absf(face.angle_to(from - global_position)) < 1.5:
		parry_t = 0.0
		parry_ok = 0.3
		attacker.parried()
		Sfx.play("parry")
		Game.st = minf(Game.mst, Game.st + 15.0)
		Game.add_fury(20.0)
		if main:
			main.sparks(global_position + Vector2(0, -12) + face * 10.0, 16)
			main.pfx("impacts/parry", global_position + Vector2(0, -10) + face * 8.0, {"flip": face.x < 0.0, "tint": Color(0.9, 0.88, 0.85)})
			main.shake(3.0)
			main.hitstop(0.16)
			main.popup(global_position + Vector2(0, -30), "PARRY", true, Color(0.95, 0.95, 1.0))
		return
	if Input.is_action_pressed("block") and not unblockable and swing <= 0.0 and Game.st > 5.0 and absf(face.angle_to(from - global_position)) < 1.3:
		Game.st = maxf(0.0, Game.st - d * 1.6)
		st_regen_wait = 0.6
		d *= 0.2
		block_hit = 0.2
		pz_offv -= face * 45.0
		Sfx.play("block")
		if main:
			main.sparks(global_position + Vector2(0, -10) + face * 8.0, 6)
			main.pfx("impacts/shield-block", global_position, {"flip": face.x < 0.0, "tint": Color(0.7, 0.68, 0.66)})
			main.shake(1.5)
	d *= Game.def_mult()
	Game.hp -= d
	Game.add_fury(4.0)
	Game.chain = 0
	Game.chain_t = 0.0
	flash = 0.12
	hurt_t = 0.4
	velocity = (global_position - from).normalized() * 130.0
	if (d >= Game.mhp * 0.2 or (unblockable and d >= Game.mhp * 0.1)) and Game.hp > 0.0 and not swimming:
		# a crushing blow throws Kael off his feet (he is untouchable while he gets back up)
		knock_t = KNOCK_LEN
		hurt_t = KNOCK_LEN
		swing = 0.0
		velocity = (global_position - from).normalized() * 190.0
	if main:
		main.shake(4.0)
		main.hitstop(0.06)
		main.blood(global_position + Vector2(0, -12), 8)
		main.hurt_flash()
	Sfx.play("hurt")
	if Game.hp > 0.0 and Game.hp < Game.mhp * 0.25 and Game.potions <= 0:
		_bark("h_potion", 0.7)
	elif Game.hp > 0.0 and Game.hp < Game.mhp * 0.4:
		_bark("h_bleed", 0.5)
	elif randf() < 0.1:
		_bark(["h_back", "h_slow"][randi() % 2], 1.0)
	if Game.hp <= 0.0 and main and main.mine and main.mine.has_method("ko_player"):
		main.mine.ko_player(self)       # on the Coliseum's sand a man is beaten, not buried
		return
	if Game.hp <= 0.0:
		Game.hp = 0.0
		dead = true
		if riding: dismount(true)
		died.emit()

## Status from a foe's move: "slow" (webbed), "frost" (chilled), "root", "burn", "poison", "pull".
func afflict(k: String, dur: float, src: Node2D = null) -> void:
	if not exec.is_empty(): return
	if dead or (dodge > 0.0 and k != "drag") or _art_inv():
		return
	var label := ""
	match k:
		"slow", "frost":
			if slow_t <= 0.0: label = "WEBBED" if k == "slow" else "CHILLED"
			slow_t = maxf(slow_t, dur)
			slow_k = 0.5 if k == "slow" else 0.45
			frost = k == "frost"
		"root":
			if root_t <= 0.0: label = "ROOTED"
			root_t = maxf(root_t, minf(dur, 1.2))
		"burn":
			if burn_t <= 0.0: label = "BURNING"
			burn_t = maxf(burn_t, dur)
		"poison":
			if poison_t <= 0.0: label = "POISONED"
			poison_t = maxf(poison_t, dur)
		"pull", "drag":
			pull_t = maxf(pull_t, dur)
			pull_src = src
			pull_k = 1.0 if k == "pull" else 0.4
	if label != "" and main:
		main.popup(global_position + Vector2(0, -34), label, false, {"WEBBED": Color(0.9, 0.9, 0.85), "CHILLED": Color(0.6, 0.85, 1.0), "ROOTED": Color(0.5, 0.85, 0.4),
			"BURNING": Color(1.0, 0.55, 0.2), "POISONED": Color(0.6, 1.0, 0.35)}[label])

func _afflictions(dt: float) -> void:
	if stfx == null:
		stfx = Node2D.new()
		stfx.z_index = 1
		stfx.draw.connect(_draw_status)
		add_child(stfx)
	if burn_t > 0.0 or poison_t > 0.0:
		dot_tick -= dt
		if dot_tick <= 0.0:
			dot_tick = 0.5
			# burning and poison wear him down but never deliver the killing blow
			var dd := Game.mhp * ((0.014 if burn_t > 0.0 else 0.0) + (0.01 if poison_t > 0.0 else 0.0))
			Game.hp = maxf(1.0, Game.hp - dd)
			if main:
				main.popup(global_position + Vector2(randf_range(-6, 6), -26), str(maxi(1, int(dd))), false, Color(1.0, 0.55, 0.2) if burn_t > 0.0 else Color(0.6, 1.0, 0.35))
	if slow_t > 0.0 or root_t > 0.0 or burn_t > 0.0 or poison_t > 0.0 or stfx.visible:
		stfx.visible = slow_t > 0.0 or root_t > 0.0 or burn_t > 0.0 or poison_t > 0.0
		stfx.queue_redraw()

func _draw_status() -> void:
	var c := stfx
	if slow_t > 0.0 and not frost:
		# web strands clinging to the legs
		for i in 5:
			var x := -6.0 + i * 3.0
			c.draw_line(Vector2(x, -2), Vector2(x * 0.4 + sin(t * 2.0 + i) * 1.5, -11), Color(0.92, 0.92, 0.88, 0.6), 1.0)
		c.draw_line(Vector2(-7, -6), Vector2(7, -7), Color(0.92, 0.92, 0.88, 0.5), 1.0)
	if slow_t > 0.0 and frost:
		for i in 6:
			var p := Vector2(-7 + i * 2.8, -1 - (i * 7) % 5).round()
			c.draw_rect(Rect2(p, Vector2(1, 2)), Color(0.75, 0.92, 1.0, 0.85))
		c.draw_rect(Rect2(-8, -1, 16, 1), Color(0.7, 0.9, 1.0, 0.5))
	if root_t > 0.0:
		for i in 4:
			var x := -6.0 + i * 4.0
			var h := 6.0 + (i % 2) * 3.0
			c.draw_line(Vector2(x, 0), Vector2(x + sin(t * 3.0 + i) * 2.0, -h), Color("3e6a2a"), 2.0)
			c.draw_rect(Rect2(Vector2(x + 1, -h + 1).round(), Vector2(1, 1)), Color("6aa040"))
	if burn_t > 0.0:
		for i in 5:
			var k := fmod(t * 2.5 + i * 0.23, 1.0)
			var p := Vector2(-6 + i * 3 + sin(t * 9.0 + i) * 1.5, -6 - k * 18.0).round()
			c.draw_rect(Rect2(p, Vector2(1, 2)), Color(1.0, 0.75 - k * 0.5, 0.2, 1.0 - k))
	if poison_t > 0.0:
		for i in 4:
			var k := fmod(t * 1.2 + i * 0.31, 1.0)
			Puppet.disc(c, Vector2(-5 + i * 3.5, -8 - k * 16.0), 0.6 + k * 1.2, Color(0.55, 1.0, 0.3, (1.0 - k) * 0.8))

func revive(pos: Vector2) -> void:
	slow_t = 0.0; root_t = 0.0; burn_t = 0.0; poison_t = 0.0; pull_t = 0.0
	dead = false
	global_position = pos
	velocity = Vector2.ZERO
	swing = 0.0
	dodge = 0.0
	drink = 0.0
	flash = 0.0
	hurt_t = 1.0
	parry_t = 0.0
	art_t = 0.0
	lunge_t = 0.0
	knock_t = 0.0
	ghosts.clear()
	lvl_fx = 1.2
	queue_redraw()

# ---------------------------------------------------------------- SHADOWMANE, the warhorse
## G whistles for her: she gallops over from wherever she was left. H next to her climbs into the saddle,
## H on her back climbs down and leaves her to graze where she stands. Shift: gallop (burns stamina).
## Drawing steel, going indoors or underground also puts Kael on foot.
var riding := false
var sailing: Node2D = null     # the ship whose helm he holds (scripts/ship.gd)
var ride_ph := 0.0
var ride_side := 1.0
var ride_anim := "idle"
var ride_view := "e"
var hop_t := 0.0             # climbing on / off: a short hop
var whistle_t := 0.0
var sprinting := false
var hop_on := true
var hop_from := Vector2.ZERO
const MOUNT_LEN := 0.55
const MOUNT_R := 40.0
const REACH_R := 110.0      # E within this: Kael goes to her himself, then climbs up
var approach_t := 0.0

func horse() -> Node:
	return get_tree().get_first_node_in_group("horse")

func can_ride() -> String:
	if main == null:
		return "no"
	if int(Game.flags.get("prologue", 3)) in [1, 2]:
		return "You have no horse of your own yet"
	if main.inside or main.mine:
		return "Your horse cannot hear you here"
	if swimming or dead:
		return "no"
	return ""

func whistle(hud: Node) -> void:
	if crouch and main and main.stealth:
		# down in the grass it is not for the horse: a low whistle, and somebody comes to see
		Sfx.play("whistle", -9.0)
		whistle_t = 0.7
		main.stealth.lure()
		return
	var why := can_ride()
	if why != "":
		if hud and why != "no": hud.toast(why.to_upper())
		return
	Sfx.play("whistle")
	whistle_t = 0.7          # two fingers to the lips
	velocity = Vector2.ZERO
	var h := horse()
	if h == null and main:
		h = preload("res://scripts/horse.gd").new()
		main.ents.add_child(h)
		h.global_position = global_position + Vector2(260, 0)
	get_tree().create_timer(0.5).timeout.connect(func():
		if is_instance_valid(h):
			h.come()
			Sfx.play("whinny"))
	if hud:
		hud.hint("horse", "SHADOWMANE", "The horseshoe button on the left whistles for your warhorse. Tap it again beside her to ride, and again to climb down. The boot button makes her gallop (burns stamina). Drawing your weapon also puts you on foot." if TouchUI.active else "G whistles for your warhorse; she gallops to you from wherever she is. H beside her to ride, H again to climb down - she stays and grazes where you leave her. Shift: gallop (burns stamina). Drawing your weapon or going indoors also puts you on foot.")

func try_mount(hud: Node) -> void:
	if hop_t > 0.0:
		return
	if riding:
		dismount()
		return
	var why := can_ride()
	var h := horse()
	if why == "" and h != null and h.visible and h.global_position.distance_to(global_position) > MOUNT_R and h.global_position.distance_to(global_position) < REACH_R:
		approach_t = 2.0          # walk over to her, then mount
		h.stay_t = maxf(h.stay_t, 5.0)
		if h.state != "come" and h.state != "ridden":
			h.state = "graze"
		return
	if why != "" or h == null or not h.visible or h.global_position.distance_to(global_position) > MOUNT_R:
		if hud:
			hud.toast(why.to_upper() if why not in ["", "no"] else "SHADOWMANE IS NOT HERE - PRESS G TO WHISTLE")
		return
	# climb up: step to her flank, hand on the saddle, foot in the stirrup, swing up
	hop_on = true
	hop_t = MOUNT_LEN
	hop_from = global_position
	ride_side = h.fs
	global_position = h.global_position
	h.set_ridden(true)
	riding = true
	ride_anim = "idle"
	swing = 0.0
	velocity = Vector2.ZERO
	Sfx.play("equip")

## Climbing down plays out on her back first (riding stays on until Kael's boots touch the ground).
func dismount(quiet := false) -> void:
	if not riding:
		return
	if quiet:
		_finish_dismount()
		return
	if hop_t > 0.0:
		return
	hop_on = false
	hop_t = MOUNT_LEN * 0.8
	velocity = Vector2.ZERO
	Sfx.play("equip")

func _dis_side() -> Vector2:
	var side := Vector2(0, 14)
	if main and main.water_at(global_position + side) > 0:
		side = Vector2(0, -8)
	return side

func _finish_dismount() -> void:
	riding = false
	hop_t = 0.0
	var h := horse()
	if h:
		h.set_ridden(false)
		h.global_position = global_position
		h.fs = ride_side
		h.stay_t = 25.0
	global_position += _dis_side()
	velocity = Vector2.ZERO
	pz_sq = 0.86             # land on bent knees
	if main:
		main.dust(global_position, 6)
	Sfx.play("step_dirt")

## Hoofbeats fall on the animation: walk = four even beats, trot = two, gallop = ba-da-dum and a breath.
const HOOF := {"step_grass": "hoof_grass", "step_dirt": "hoof_dirt", "step_stone": "hoof_stone", "step_wood": "hoof_stone",
	"step_snow": "hoof_snow", "step_sand": "hoof_sand", "step_water": "hoof_water", "step_mud": "hoof_wet", "step_wet": "hoof_stone"}
const BEATS := {"walk": [0.0, 1.5, 3.0, 4.5], "trot": [0.0, 3.0], "gallop": [0.0, 1.1, 2.3]}

func _hoofbeats(p0: float, p1: float, gait: String) -> void:
	for b: float in BEATS[gait]:
		if floorf((p1 - b) / 6.0) != floorf((p0 - b) / 6.0):
			var db := -4.0 if gait == "walk" else (-1.5 if gait == "trot" else (1.0 if b == 2.3 else -1.0))
			Sfx.play(HOOF.get(_step_kind(), "hoof_grass"), db)
			return

func _ride(dt: float, inp: Vector2, hud: Node) -> void:
	if swimming or main.inside or main.mine:
		dismount(true)
		return
	if hop_t > 0.0:
		velocity = Vector2.ZERO
		moving = false
		ride_anim = "idle"
		queue_redraw()
		return
	if not (hud and hud.blocking()) and (_atk_pressed() or Input.is_action_just_pressed("block") or Input.is_action_just_pressed("art")):
		dismount()
		return
	var sprint: bool = (Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("dodge") or TouchUI.run) and Game.st > 1.0 and inp.length() > 0.1
	var sp := (250.0 if sprint else 150.0) * (1.6 if Game.w("swift") else 1.0)
	if sprint:
		Game.st = maxf(0.0, Game.st - 14.0 * dt)
		st_regen_wait = 0.4
	if slow_t > 0.0:
		sp *= slow_k
	if inp.length() > 0.1:
		face = inp.normalized()
		if absf(inp.x) > 0.2:
			ride_side = signf(inp.x)
	var want := inp * sp
	velocity = velocity.move_toward(want, (380.0 if want.length() >= velocity.length() else 480.0) * dt)
	if main.water_at(global_position + velocity.normalized() * 16.0) >= 2:
		velocity = Vector2.ZERO
	var v := velocity.length()
	moving = v > 6.0
	ride_view = preload("res://scripts/horse.gd").view_for(velocity, ride_view)
	ride_anim = "gallop" if v > 165.0 else ("walk" if v > 6.0 else "idle")
	var rp0 := ride_ph
	ride_ph += dt * (14.0 if ride_anim == "gallop" else (8.0 * clampf(v / 90.0, 0.7, 1.6) if ride_anim == "walk" else 3.0))
	if ride_anim != "idle":
		_hoofbeats(rp0, ride_ph, "gallop" if ride_anim == "gallop" else ("trot" if v > 90.0 else "walk"))
	if ride_anim == "gallop" and int(ride_ph) % 2 == 0:
		main.dust(global_position + Vector2(-ride_side * 12.0, 1), 1)
	move_and_slide()
	queue_redraw()

func _hop_update(dt: float) -> void:
	var was := hop_t
	hop_t = maxf(0.0, hop_t - dt)
	if hop_on:
		# the leap off the ground and the landing in the saddle
		if was > MOUNT_LEN * 0.55 and hop_t <= MOUNT_LEN * 0.55 and main:
			main.dust(hop_from, 4)
		if was > 0.0 and hop_t <= 0.0:
			Sfx.play("snort")
			if main: main.dust(global_position + Vector2(0, 1), 5)
	elif was > 0.0 and hop_t <= 0.0:
		_finish_dismount()
	queue_redraw()

func _draw_ride() -> void:
	var f := int(ride_ph) % (4 if ride_anim == "idle" else 6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.28))
	Puppet.disc(self, Vector2.ZERO, 20.0, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)
	var HorseS = preload("res://scripts/horse.gd")
	# the instant a rider's weight lands she dips a pixel
	var dip := Vector2(0, 1) if (hop_on and hop_t > 0.0 and hop_t < 0.08) else Vector2.ZERO
	var vw := ride_view if hop_t <= 0.0 else "e"
	if vw == "e" and hop_t <= 0.0:
		# side on: the painted rider-and-horse frames (Kael sits, bobs, leans into the gallop)
		var fr2 := f % 4 if ride_anim == "idle" else f % 6
		if HorseS.draw_rider(self, ride_anim, fr2, ride_side, dip, Color(1, 1, 1) if flash <= 0.0 else Color(2, 2, 2)):
			return
	if vw != "e" and HorseS.sheet(("gallop_" if ride_anim == "gallop" else "walk_") + vw) != null:
		var b2 := 0.0
		if ride_anim == "gallop": b2 = [0.0, -1.0, -2.0, -1.0, 0.0, 1.0][f % 6]
		elif ride_anim == "walk": b2 = [0.0, -1.0, 0.0, 0.0, -1.0, 0.0][f % 6]
		if vw == "s":
			# riding toward the camera: her head and neck are in front of Kael
			HeroArt.draw(self, Vector2(0, -30 + b2), 1.0, {"face": Vector2(0, 1), "zone": _zone(), "t": t, "flash": flash > 0.0, "sq": 1.0 - 0.05 * absf(b2) / 2.0})
			HorseS.draw_horse(self, ride_anim, f, ride_side, dip, Color(1, 1, 1), "s")
		else:
			# riding away: her head beyond Kael, Kael's back in the saddle, her rump and tail over his legs
			HorseS.draw_fb_rows(self, ride_anim, "n", f, dip, Color(1, 1, 1), 0, 21)
			HeroArt.draw(self, Vector2(0, -24 + b2), 1.0, {"face": Vector2(0, -1), "zone": _zone(), "t": t, "flash": flash > 0.0, "sq": 1.0 - 0.05 * absf(b2) / 2.0})
			HorseS.draw_fb_rows(self, ride_anim, "n", f, dip, Color(1, 1, 1), 21, 48)
		return
	HorseS.draw_horse(self, ride_anim, f, ride_side, dip, Color(1, 1, 1))
	var bob := 0.0
	if ride_anim == "gallop":
		bob = [0.0, -1.0, -2.0, -1.0, 0.0, 1.0][f]
	elif ride_anim == "walk":
		bob = [0.0, -1.0, 0.0, 0.0, -1.0, 0.0][f]
	var seat := Vector2(-ride_side * 1.0, -27.0 + bob)
	var sq := 1.0
	var ln := 0.0
	var kface := Vector2(ride_side, 0)
	if hop_t > 0.0:
		var ground := (hop_from - global_position if hop_on else _dis_side()) + Vector2(0, -10)
		var flank := Vector2(ride_side * -3.0, -6.0)         # standing at her side, a little in front
		if hop_on:
			var k := 1.0 - hop_t / MOUNT_LEN
			if k < 0.45:
				# step in to her flank, then sink low on the bent leg (foot in the stirrup)
				var k1 := k / 0.45
				seat = ground.lerp(flank, smoothstep(0.0, 0.7, k1))
				sq = 1.0 - 0.14 * smoothstep(0.55, 1.0, k1)
				ln = -ride_side * 1.5 * smoothstep(0.55, 1.0, k1)
			else:
				# swing up: stretch on the push, arc over, settle with a squash
				var k2 := (k - 0.45) / 0.55
				var e := 1.0 - pow(1.0 - k2, 2.2)
				var top := Vector2(-ride_side * 1.0, -27.0)
				seat = flank.lerp(top, e) + Vector2(0, -sin(k2 * PI) * 9.0)
				sq = 1.12 if k2 < 0.35 else (0.9 if k2 > 0.85 else 1.0)
				ln = ride_side * 2.0 * sin(k2 * PI)
		else:
			# climbing down: lean, swing the leg over, drop to the ground and bend the knees
			var k := 1.0 - hop_t / (MOUNT_LEN * 0.8)
			var e := k * k
			seat = seat.lerp(ground, e) + Vector2(0, -sin(k * PI) * 7.0)
			sq = 1.08 if k < 0.4 else (0.88 if k > 0.85 else 1.0)
			ln = -ride_side * 2.0 * sin(k * PI)
			kface = Vector2(ride_side * 0.6, 0.8).normalized() if k > 0.5 else kface
	var stepping := hop_t > 0.0 and hop_on and (1.0 - hop_t / MOUNT_LEN) < 0.3
	HeroArt.draw(self, seat, 1.0, {"face": kface, "zone": _zone(), "t": t, "flash": flash > 0.0, "sq": sq, "ln": ln,
		"walk": stepping, "ph": t * 12.0, "speed": 70.0})

func _draw() -> void:
	if main and main.mine and main.mine.has_method("drive"):
		return
	if riding and not dead:
		_draw_ride()
		return
	if swimming and not dead:
		_draw_swim()
		return
	if king_b: king_b.visible = false
	if int(Game.flags.get("prologue", 0)) == 1:
		_draw_king()
		return
	if not exec.is_empty() and not dead:
		_draw_exec()
		return
	var fs := 1.0 if face.x >= 0.0 else -1.0
	# dodge afterimages
	for g in ghosts:
		if Game.hero8: break      # the dash draws its own trail of afterimages
		HeroArt.draw(self, g.p - global_position + Vector2(0, -10), 1.0, {"face": face, "alpha": g.l * 1.6, "zone": _zone()})
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
	Puppet.disc(self, Vector2.ZERO, 7.0, Color(0, 0, 0, 0.35))
	# level-up pillar
	if lvl_fx > 0.0:
		var k := minf(1.0, lvl_fx / 0.4) * minf(1.0, (1.6 - lvl_fx) * 5.0)
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(-8, -70, 16, 70), Color(0.6, 0.08, 0.1, 0.22 * k))
		draw_rect(Rect2(-3, -70, 6, 70), Color(0.9, 0.86, 0.8, 0.28 * k))
	var rot := 0.0
	var lift := 0.0
	if dodge > 0.0:
		var k2 := 1.0 - dodge / 0.26
		rot = fs * k2 * TAU
		lift = 0.0 if Game.hero8 else sin(k2 * PI) * 3.0      # the dash stays low and grounded
	if dead:
		rot = fs * 1.45
	var pr := 1.0 - swing / swing_len if swing > 0.0 else 0.0
	var low := Game.hp < Game.mhp * 0.3
	var br := 0.0 if moving else roundf(sin(t * (3.6 if low else 2.3)) * 0.5)
	var anim := ""
	if dodge > 0.0:
		anim = "roll"
	elif dead:
		anim = "dead"
	elif knock_t > 0.0:
		anim = "knock"
	elif hurt_t > 0.2:
		anim = "hurt"
	elif swing > 0.0:
		anim = "wind" if pr < (0.55 if heavy else 0.22) else "strike"
	elif art_t > 0.0 or lunge_t > 0.0:
		anim = "strike"
	elif drink > 0.0 or whistle_t > 0.0:
		anim = "drink"
	elif main and main.hud and main.hud.fire != null:
		anim = "kneel"       # resting at a bonfire: down on one knee, sword planted
	if Game.hero8:
		# 8-bit Kael: frame-based roll / strike / hurt (no free rotation - it would smear the pixels)
		var po := pz_off.round()
		if anim == "wind" and heavy and fmod(t, 0.08) < 0.04:
			po.x += 1.0                                # straining: a 1-px tremble while the heavy charges
		var P := _act_pose(anim, pr)
		var isw := Game.weapon == "sword"       # the longsword is baked into Kael's own sheet
		var arm := "" if Game.wk() == "bow" else Game.weapon
		var rev := combo == 1 and not heavy and not dash_atk and arm != ""
		if smear_t > 0.0 and anim == "strike":
			# smear frame: a dark afterimage dragged behind the strike for a couple of frames
			HeroArt.draw(self, Vector2(0, -10) + po - face * (3.0 + smear_t * 40.0), 1.0, {"face": face, "zone": _zone(), "t": t,
				"anim": anim, "pr": pr, "alpha": smear_t * 6.0, "tint": Color(0.35, 0.06, 0.08), "sq": pz_sq, "ln": pz_ln,
				"pose": P, "rev": rev, "body": not isw, "blade": arm != "", "arm": arm})
		if sprinting and moving and anim == "" and velocity.length() > 95.0:
			# speed: two crimson-dark afterimages trailing the run
			for gi in [2, 1]:
				HeroArt.draw(self, Vector2(0, -10) + po - velocity.normalized() * (4.0 * gi), 1.0, {"face": face, "zone": _zone(), "t": t,
					"walk": true, "ph": ph - 0.35 * gi, "speed": velocity.length(), "alpha": 0.16 / gi, "tint": Color(0.3, 0.05, 0.07),
					"sq": pz_sq, "ln": pz_ln, "pose": P, "body": not isw, "blade": arm != "", "arm": arm})
		HeroArt.draw(self, Vector2(0, -10 - roundf(lift)) + po, 1.0, {"face": face, "flash": flash > 0.0, "zone": _zone(),
			"walk": moving and anim == "" and not P.has("fi"), "ph": ph, "speed": velocity.length(), "t": t, "x": global_position.x,
			"anim": anim, "k": 1.0 - dodge / 0.26, "pr": pr, "dk": dead_t if dead else 1.0 - knock_t / KNOCK_LEN, "dr": drink,
			"gv": -velocity.normalized() * 5.0 if dodge > 0.0 else Vector2.ZERO,
			"sq": 1.0 if dead else pz_sq, "ln": 0.0 if dead else pz_ln, "pose": P, "rev": rev, "body": not isw, "blade": arm != "", "arm": arm})
		_draw_extra(anim, pr)
	elif dodge > 0.0 or dead:
		# rolling / fallen: draw through a rotated transform around the body centre
		var xf := Transform2D(rot, Vector2(0, -6 - lift))
		HeroArt.draw(self, Vector2.ZERO, 1.0, {"face": face, "flash": flash > 0.0, "zone": _zone(), "t": t, "xf": xf})
	else:
		HeroArt.draw(self, Vector2(0, -10 + br + (1.0 if hurt_t > 0.25 else 0.0)), 1.0, {"face": face, "flash": flash > 0.0, "zone": _zone(),
			"walk": moving, "ph": ph, "speed": velocity.length(), "t": t, "x": global_position.x})
	draw_set_transform(Vector2.ZERO)
	if sprinting and moving and velocity.length() > 95.0 and Game.hero8 and dodge <= 0.0:
		var bk := -velocity.normalized()
		var sd := bk.orthogonal()
		for i in 3:
			var off := sd * float([-6, 1, 7][i]) + Vector2(0, -12 + i * 3)
			var ln := 6.0 + float((i * 5 + int(t * 30.0)) % 7)
			var st := off + bk * (8.0 + float(i % 2) * 3.0)
			draw_line(st.round(), (st + bk * ln).round(), Color(0.85, 0.82, 0.78, 0.28), 1.0)
	if dodge > 0.0 and Game.hero8:
		# speed streaks: thin hard lines torn off the body, opposite the dash
		var kd := 1.0 - dodge / 0.26
		if kd > 0.1 and kd < 0.85:
			var back := -(dodge_dir if dodge_dir.length() > 0.1 else face)
			var side := back.orthogonal()
			for i in 5:
				var off := side * float([-9, -4, 0, 4, 8][i]) + Vector2(0, -10)
				var ln := 10.0 + float((i * 7 + int(t * 40.0)) % 9)
				var st := off + back * (6.0 + float(i % 2) * 4.0)
				var c := Color(0.85, 0.82, 0.78, 0.55) if i % 2 == 0 else Color(0.6, 0.1, 0.1, 0.5)
				draw_line(st.round(), (st + back * ln).round(), c, 1.0)
	if whistle_t > 0.0:
		# the whistle carrying out over the land
		var wk := 1.0 - whistle_t / 0.7
		for i in 3:
			var r := 6.0 + (wk * 30.0 + i * 8.0)
			var a := clampf(1.0 - (wk + i * 0.2), 0.0, 1.0)
			draw_arc(Vector2(4.0 * (1.0 if face.x >= 0.0 else -1.0), -24), r, -0.9, 0.9, 10, Color(1.0, 0.95, 0.8, 0.9 * a), 1.0)
			draw_arc(Vector2(-4.0 * (1.0 if face.x >= 0.0 else -1.0), -24), r, PI - 0.9, PI + 0.9, 10, Color(1.0, 0.95, 0.8, 0.9 * a), 1.0)
	if dead or dodge > 0.0 or knock_t > 0.0:
		return
	# aim chevron: shows where the weapon will strike
	if (mouse_aim or touch_aim != Vector2.ZERO) and not swimming:
		var cp := Vector2(0, -10) + face * 19.0
		var ca := 0.35 + 0.15 * sin(t * 6.0)
		Puppet.poly(self, PackedVector2Array([cp + face * 3.0, cp + face.rotated(2.2) * 2.5, cp + face.rotated(-2.2) * 2.5]), Color(1.0, 0.9, 0.7, ca))
	# potion in hand while drinking
	if drink > 0.0:
		draw_rect(Rect2(5 * fs - 1, -15, 3, 4), Color("c0202a"))
		draw_rect(Rect2(5 * fs, -16, 1, 1), Color("d8d0c0"))
	# the sword in Kael's hand
	var hand := Vector2(0, -10) + (pz_off.round() + Vector2(roundf(pz_ln * 0.4), 0.0) if Game.hero8 else Vector2.ZERO)
	var a := face.angle()
	var arc := 2.4 if combo == 2 else 1.8
	var a0 := a - arc / 2.0 if combo != 1 else a + arc / 2.0
	var a1 := a + arc / 2.0 if combo != 1 else a - arc / 2.0
	var wa: float
	var wind_at := 0.55 if heavy else 0.22
	if heavy:
		arc = 3.0
		a0 = a - 1.9
		a1 = a + 1.1
	if swing > 0.0 and heavy and pr < wind_at:
		# raised overhead, gathering strength
		wa = a0 - 0.5 - pr * 0.6
		if fmod(t, 0.12) < 0.06:
			draw_rect(Rect2(hand + Vector2.from_angle(wa) * 20.0 - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 0.9, 0.9))
	elif swing > 0.0:
		var e := 0.0 if pr < wind_at else ease((pr - wind_at) / (1.0 - wind_at), 0.35)
		wa = lerpf(a0 - 0.25 * sign(a1 - a0), a1, e)
		if pr > wind_at:
			var from := minf(a0, wa)
			var to := maxf(a0, wa)
			if Game.hero8 and heavy and Game.wk() == "sword":
				# whirlwind: a full ring of steel trailing the spinning blade
				var sp := clampf((pr - wind_at) / (1.0 - wind_at) * 1.25, 0.0, 1.0)
				var th := a + spin_dir * sp * TAU
				var tail := a + spin_dir * maxf(0.0, sp * TAU - 3.2)
				if sp < 1.0:
					var rim2 := Color("a3221e") if not blood_strike else Color("c01818")
					_crescent(hand, minf(tail, th), maxf(tail, th), 28.0, 9.0, rim2)
					_crescent(hand, minf(tail, th), maxf(tail, th), 26.0, 5.0, Color("d9d4cb"))
			elif Game.wk() == "bow": pass          # an arrow leaves no arc
			elif Game.hero8:
				# 8-bit slash: a solid, chunky crescent (no soft alpha) - bright core, coloured rim, gone in a blink
				var life := 1.0 - (pr - wind_at) / (1.0 - wind_at)
				if life > 0.12:
					var rim := Color("5d626b")
					if combo == 2: rim = Color("8a1c1c")
					if heavy: rim = Color("a3221e")
					var R := 26.0 if heavy else 22.0
					if combo == 2 or heavy:
						# the finisher: a wide blood-red crescent flung out past the blade, like a hand-drawn smear
						var k := clampf(life * 1.4, 0.0, 1.0)
						_crescent(hand, from - 0.25, to + 0.25, R + 11.0, 8.0, Color(0.32, 0.02, 0.05, 0.85 * k))
						_crescent(hand, from - 0.15, to + 0.15, R + 8.0, 5.0, Color(0.75, 0.06, 0.1, 0.95 * k))
						_crescent(hand, from, to, R + 5.0, 2.0, Color(1.0, 0.45, 0.4, k))
					_crescent(hand, from, to, R + 2.0, 9.0 if heavy else 7.0, rim)
					_crescent(hand, from, to, R, 5.0 if heavy else 4.0, Color("d9d4cb"))
			else:
				var c := Color(1, 0.96, 0.86, 0.7 * (1.0 - pr))
				draw_arc(hand, 20.0, from, to, 14, c, 3.0)
				draw_arc(hand, 16.0, from, to, 14, Color(1, 1, 1, 0.35 * (1.0 - pr)), 1.0)
				if combo == 2:
					draw_arc(hand, 24.0, from, to, 14, Color(0.9, 0.25, 0.2, 0.5 * (1.0 - pr)), 2.0)
				if heavy:
					draw_arc(hand, 28.0, from, to, 18, Color(1.0, 0.6, 0.3, 0.6 * (1.0 - pr)), 3.0)
	else:
		wa = a + (sin(ph) * 0.08 if moving else sin(t * 2.2) * 0.03)
	if art_t > 0.0:
		var ak := 1.0 - art_t / art_len
		match art_kind:
			"sword": wa = a + ak * TAU * 2.0
			"greatsword": wa = a - 1.9 + clampf((ak - 0.35) / 0.25, 0.0, 1.0) * 3.0
			"axe": wa = a - 1.2 + fmod(ak * 3.0, 1.0) * 2.4 * (1.0 if int(ak * 3.0) % 2 == 0 else -1.0)
			_: wa = a
	if Game.wk() == "bow":
		wa = a
	elif Game.wk() == "spear" and swing > 0.0:
		wa = a  # thrust straight ahead
	var thrust := 0.0
	if Game.wk() == "spear" and swing > 0.0:
		thrust = sin(clampf((pr - wind_at) / (1.0 - wind_at), 0.0, 1.0) * PI) * 10.0
	if art_t > 0.0:
		_draw_art(hand, a)
	draw_set_transform(hand + Vector2.from_angle(wa) * thrust, wa, Vector2.ONE)
	if Game.wk() == "bow":
		draw_set_transform(Vector2.ZERO)
		var pull := 0
		if swing > 0.0 and pr < 0.62: pull = 2 if pr > 0.3 else (1 if pr > 0.1 else 0)
		elif art_t > 0.0: pull = 1 + int(t * 12.0) % 2
		Arms.hold(self, Game.weapon, hand + Vector2(1, 0).rotated(wa) * -1.0, wa, Color(1.8, 1.5, 1.5) if flash > 0.0 else Color.WHITE, pull)
	draw_set_transform(Vector2.ZERO)
	if dodge_atk_t > 0.0 and Game.wk() != "bow":
		draw_arc(Vector2(0, -10), 12.0, 0, TAU, 16, Color(0.75, 0.2, 0.2, dodge_atk_t * 1.5), 1.0)
	if (Input.is_action_pressed("block") or parry_anim > 0.0) and swing <= 0.0 and not (Game.hero8 and HeroArt.texbody != null and Game.wk() != "bow"):
		var push := 3.0 * (parry_anim / 0.3) if parry_anim > 0.0 else 0.0
		draw_set_transform(Vector2(0, -10) + face * (8.0 + push), a + PI / 2.0, Vector2.ONE)
		Puppet.poly(self, PackedVector2Array([Vector2(-5, -6), Vector2(5, -6), Vector2(6, 2), Vector2(0, 8), Vector2(-6, 2)]), Color("1b2025"))
		Puppet.poly(self, PackedVector2Array([Vector2(-3, -4), Vector2(3, -4), Vector2(4, 1), Vector2(0, 5), Vector2(-4, 1)]), Color("667581"))
		draw_rect(Rect2(-1, -4, 2, 9), Color("c6a452"))
		draw_rect(Rect2(-4, -1, 8, 2), Color("c6a452"))
		draw_set_transform(Vector2.ZERO)

## A filled crescent from angle a0 to a1: outer radius R, thickest (w) in the middle, pointed at both ends.
func _crescent(c: Vector2, a0: float, a1: float, R: float, w: float, col: Color) -> void:
	if absf(a1 - a0) < 0.05:
		return
	var n := 14
	var pts := PackedVector2Array()
	for i in n + 1:
		var k := float(i) / n
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, k)) * R)
	for i in range(n, -1, -1):
		var k := float(i) / n
		var th := w * sin(k * PI) * (0.4 + 0.6 * k)   # the leading edge is the heaviest
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, k)) * (R - th))
	Puppet.poly(self, pts, col)

func _zone() -> String:
	return "forest" if main and (main.zone == "forest" or main.zone == "clearing") else "town"



## Book I prologue: the player rides as King Stefan XV (PixelLab sprite, 3 views + mirrored west).
var king_tex := {}
const Cast = preload("res://scripts/cast.gd")
var king_b: Node2D
var king_tx: ImageTexture
var king_an := "idle"
var king_t0 := 0.0
var king_blow := 0
var king_sw := false
func _draw_king_cast() -> void:
	var view := 1 if absf(face.x) > absf(face.y) * 0.8 else (0 if face.y >= 0.0 else 2)
	var a := "idle"
	if dead: a = "die"
	elif swing > 0.0:
		if not king_sw: king_blow += 1
		a = ["cut1", "cut2", "over"][king_blow % 3]
	elif flash > 0.0: a = "hurt"
	elif moving: a = "run" if velocity.length() > 62.0 else "walk"
	king_sw = swing > 0.0
	if a != king_an:
		king_an = a
		king_t0 = t
	var A: Array = Cast.table("king")[a]
	var f := Cast.frame(A, t - king_t0)
	if swing > 0.0: f = mini(int((0.3 + 0.7 * (1.0 - swing / swing_len)) * int(A[1])), int(A[1]) - 1)
	var gp := global_position
	Cast.draw(king_b, king_tx, "king", view, A, f, Transform2D(0.0, Vector2(-1.0 if view == 1 and face.x < 0.0 else 1.0, 1.0), 0.0, Vector2(0, 2) + gp.round() - gp), Color(1.6, 0.8, 0.8) if flash > 0.0 else Color.WHITE)

func _draw_king() -> void:
	if Cast.has("king"):
		if king_b == null:
			king_tx = Cast.tex("king")
			king_b = Node2D.new()
			king_b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			king_b.material = Cast.mat("king", "", 0)
			king_b.draw.connect(_draw_king_cast)
			add_child(king_b)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
		Puppet.disc(self, Vector2.ZERO, 8.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		king_b.visible = true
		king_b.queue_redraw()
		return
	if king_tex.is_empty():
		for d in ["s", "e", "n"]:
			king_tex[d] = load("res://assets/folk/pl_king_%s.png" % d)
	var v := "s"
	var fl := false
	if absf(face.x) > absf(face.y) * 0.8:
		v = "e"
		fl = face.x < 0.0
	elif face.y < 0.0:
		v = "n"
	var tex: Texture2D = king_tex[v]
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
	Puppet.disc(self, Vector2.ZERO, 8.0, Color(0, 0, 0, 0.35))
	var bob := 0.0
	var sq := 1.0
	if moving:
		bob = -absf(sin(t * 11.0)) * 1.5
		sq = 1.0 + 0.04 * sin(t * 22.0)
	elif not dead:
		sq = 1.0 + 0.015 * sin(t * 2.3)
	var mod := Color(1, 0.55, 0.55) if flash > 0.0 else Color.WHITE
	if dead:
		draw_set_transform(Vector2(0, -4), 1.45, Vector2(1, 1))
		draw_texture(tex, Vector2(-18, -18), mod)
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(Vector2(0, bob), 0.0, Vector2(-1.0 if fl else 1.0, sq))
	draw_texture(tex, Vector2(-18, -35), mod)
	draw_set_transform(Vector2.ZERO)
	# the royal sword: a bright arc while he strikes
	if swing > 0.0:
		var pr := 1.0 - swing / swing_len
		var a0 := face.angle() - 1.2
		var a := a0 + 2.4 * clampf(pr * 1.6, 0.0, 1.0)
		var c := Vector2(0, -14)
		draw_line(c, c + Vector2.from_angle(a) * 20.0, Color(0.85, 0.88, 0.95), 2.0)
		draw_arc(c, 18.0, a0, a, 10, Color(1, 0.95, 0.8, 0.5 * (1.0 - pr)), 2.0)


# ================================================================== the hidden blade and the executions
# len: how long it takes · hit: the blow lands · kill: the foe is let go · gap: how far from the foe he plants his feet
const EXEC := {
	"back": {"len": 1.0, "hit": 0.34, "kill": 0.70, "gap": 9.0},        # a hand over the mouth, the dagger under the ribs
	"throat": {"len": 0.95, "hit": 0.36, "kill": 0.62, "gap": 8.0},     # pulled back, the blade drawn across
	"pounce": {"len": 0.95, "hit": 0.30, "kill": 0.62, "gap": 5.0},     # out of the grass at a bound, both go down
	"knife": {"len": 0.62, "hit": 0.36, "kill": 0.37, "gap": -1.0},     # thrown up at the man in the tower
	"through": {"len": 1.25, "hit": 0.26, "kill": 0.86, "gap": 13.0},   # run through to the hilt, held, kicked off the blade
	"whirl": {"len": 1.2, "hit": 0.62, "kill": 0.66, "gap": 15.0},      # a cut to the knees, a full turn, the head-high stroke
	"sky": {"len": 1.15, "hit": 0.48, "kill": 0.56, "gap": 12.0}}       # up into the air and down with all his weight

func start_exec(e: Node2D, mode: String) -> void:
	var v := ""
	if mode == "finish": v = ["through", "whirl", "sky"][randi() % 3] if not e.is_boss else "sky"
	elif e.get("foot") != null: v = "knife"
	elif velocity.length() > 90.0: v = "pounce"
	else: v = ["back", "throat", "back", "pounce"][randi() % 4]
	begin_exec(e, mode, v)

func begin_exec(e: Node2D, mode: String, v: String) -> void:
	var d: Vector2 = (e.global_position - global_position).normalized()
	if d == Vector2.ZERO: d = face
	if mode == "stealth" and v != "knife":
		# straight behind him, along the way he is looking
		d = Vector2.from_angle(e.look_a)
		if absf(d.x) > 0.35: d = Vector2(signf(d.x), 0.0)
		else: d = Vector2(0.0, signf(d.y))
	elif absf(d.x) > 0.4: d = Vector2(signf(d.x), 0.0)
	var to: Vector2 = global_position
	if float(EXEC[v].gap) >= 0.0:
		to = e.global_position - d * (float(EXEC[v].gap) + e.rad * (0.35 if not e.is_boss else 0.9)) + Vector2(0, -1 if mode == "stealth" and d.x != 0.0 else 1) * absf(d.x)
		to = global_position.lerp(to, main.stealth.ray(global_position, to))
	exec = {"e": e, "m": mode, "v": v, "t": 0.0, "d": d, "from": global_position, "to": to, "hit": false, "kill": false, "cut": false, "at": e.global_position}
	face = d
	swing = 0.0; art_t = 0.0; dodge = 0.0; drink = 0.0; lunge_t = 0.0; approach_t = 0.0; crouch_t = 0.0; riposte_fx = 0.0
	hurt_t = 0.0
	heavy = false
	velocity = Vector2.ZERO
	sprinting = false
	moving = false
	e.exe = {}
	if mode == "finish":
		Game.exec_g = 0.0
		main.slowmo(0.25, 0.45)
		Sfx.play("heavy_wind")
	else: Sfx.play("dodge", -10.0)

func _exec_update(dt: float) -> void:
	var x := exec
	var E: Dictionary = EXEC[x.v]
	x.t += dt
	var tt: float = x.t
	var ok: bool = is_instance_valid(x.e)
	var e = x.e if ok else null
	velocity = Vector2.ZERO
	var arrive := 0.14 if x.v not in ["pounce", "sky"] else float(E.hit)
	global_position = (x.from as Vector2).lerp(x.to, ease(clampf(tt / arrive, 0.0, 1.0), 0.45 if arrive < 0.2 else 0.8))
	if tt < 0.14 and int(tt * 60.0) % 2 == 0: ghosts.append({"p": global_position, "l": 0.22, "fs": 1.0 if face.x >= 0.0 else -1.0})
	if ok and not x.kill and not e.dead:
		# the foe is held: no blow, no step until it is over
		e.stun = maxf(e.stun, 0.3)
		e.velocity = Vector2.ZERO
		e.kb = Vector2.ZERO
		e.wind = 0.0
		e.exe = _exec_foe(x.v, tt, E)
		e.queue_redraw()
	var c: Vector2 = x.at + Vector2(0, -12)
	if x.v == "whirl" and not x.cut and tt > 0.2:
		x.cut = true
		Sfx.play("hit")
		main.blood(c + Vector2(0, 5), 8)
		main.shake(2.5)
	if not x.hit and tt >= float(E.hit):
		x.hit = true
		if x.m == "stealth":
			Sfx.play("blade" if x.v != "knife" else "arrow_hit")
			main.blood(c, 14)
			main.hitstop(0.07)
			main.slowmo(0.45, 0.35)
			main.shake(2.0)
			if x.v == "pounce": main.dust(x.at, 8)
		else:
			Sfx.play("execute")
			main.blood(c, 26)
			main.sparks(c, 10)
			main.hitstop(0.14)
			main.slowmo(0.6, 0.28)
			main.shake(8.0 if x.v == "sky" else 5.0)
			main.impact(1.0)
			if x.v == "sky":
				main.dust(x.at, 14)
				main.pfx("impacts/blunt-hit", x.at, {})
	if x.hit and not x.kill and x.v in ["back", "through"] and int(tt * 60.0) % 5 == 0: main.blood(c, 2)
	if not x.kill and tt >= float(E.kill):
		x.kill = true
		if ok and not e.dead: _exec_kill(e, x)
	if tt >= float(E.len):
		if ok: e.exe = {}
		exec = {}
		hurt_t = 0.0

func _exec_kill(e: Node2D, x: Dictionary) -> void:
	e.exe = {}
	e.stun = 0.6
	if e.get("hushed") != null: e.hushed = true
	if e.get("reformed") != null: e.reformed = true          # this time the bones stay down
	var d: Vector2 = x.d
	var up := Vector2(0, -e.height() - 14)
	if x.m == "stealth":
		var full: bool = e.elite == ""
		var dmg: float = e.hp + 1.0 if full else e.mhp * 0.6
		if e.hp <= dmg:
			Game.add_xp(maxi(1, int(e.xp * 0.5)))
			Game.add_exec(8.0)
			main.popup(e.global_position + up, "SILENT KILL", true, Color(0.75, 0.7, 1.0))
		else: main.popup(e.global_position + up, "GRIEVOUS WOUND", true, Color(0.75, 0.7, 1.0))
		e.take_hit(dmg, d, false, 0.0)
		if not e.dead: e.hushed = false
		if e.dead:
			e.die_t = 0.22
			main.stealth.witness(e)
	else:
		if e.is_boss:
			e.riposte = 0.0
			e.take_hit(e.mhp * 0.14, d, true, 0.0)
			main.popup(e.global_position + up, "TORN OPEN", true, Color(1.0, 0.45, 0.3))
		else:
			e.take_hit(e.hp + 1.0, d, true, 0.0)
			e.kb = d * 190.0
			main.popup(e.global_position + up, "EXECUTED", true, Color(1.0, 0.45, 0.3))
		Game.hp = minf(Game.mhp, Game.hp + Game.mhp * 0.12)
		main.heal_fx(global_position)
		# those who saw it lose heart for a moment
		for o in get_tree().get_nodes_in_group("enemy"):
			if o != e and not o.dead and not o.is_boss and o.global_position.distance_to(global_position) < 90.0: o.stun = maxf(o.stun, 0.8)

## What the blade does to the body of the one it is in.
func _exec_foe(v: String, tt: float, E: Dictionary) -> Dictionary:
	var h: float = E.hit
	var after := clampf((tt - h) / maxf(0.05, float(E.kill) - h), 0.0, 1.0)
	var tw := 1 if int(tt * 40.0) % 2 == 0 else -1
	match v:
		"back", "throat":
			if tt < 0.13: return {}
			if tt < h: return {"arms": 0.8, "shake": tw, "sq": 1.04, "hy": -1}
			return {"arms": 0.7 * (1.0 - after), "kneel": after, "hy": 1 if after > 0.4 else -1, "sq": 1.07 - 0.12 * after}
		"pounce":
			return {} if tt < h else {"kneel": minf(1.0, after * 3.0), "sq": 0.8, "hy": 2, "arms": 0.4}
		"through":
			if tt < h: return {"arms": 0.3}
			return {"arms": 0.9 - 0.7 * after, "shake": tw if after < 0.4 else 0, "sq": 1.06 - 0.08 * after, "hy": -1 if after < 0.5 else 1, "kneel": after * 0.6}
		"whirl":
			return {} if tt < 0.2 else {"kneel": clampf((tt - 0.2) / 0.14, 0.0, 1.0), "hy": 1, "arms": 0.3}
		"sky":
			return {"arms": 0.8, "sq": 0.96, "hy": -1} if tt < h else {"kneel": 1.0, "sq": 0.78, "hy": 2}
	return {}

func _exec_pose(x: Dictionary) -> Dictionary:
	var v := 0 if face.y > 0.45 else (2 if face.y < -0.45 else 1)
	var F: float = [90.0, 0.0, -90.0][v]
	var fwd: Vector2 = [Vector2(0, 2), Vector2(3, 0), Vector2(0, -2)][v]
	var tt: float = x.t
	var E: Dictionary = EXEC[x.v]
	var h: float = E.hit
	var k: float = float(E.kill)
	var n: float = E.len
	match x.v:
		"back":
			if tt < 0.14: return {"fi": 9, "swa": F + 160.0, "L": 8, "dy": 1.0}
			if tt < h: return {"fi": 8, "swa": F + 170.0 - 20.0 * (tt - 0.14) / 0.2, "hoff": -fwd * 1.5 + Vector2(0, -2), "L": 8}
			if tt < k: return {"fi": 9, "swa": F + sin(tt * 50.0) * 5.0, "hoff": fwd * 1.2 + Vector2(0, -1), "L": 8, "dy": roundf(2.0 * (tt - h) / (k - h))}
			return {"fi": 8, "swa": lerpf(F + 20.0, F + 130.0, (tt - k) / (n - k)), "L": 8, "dy": 2.0, "glint": tt > n - 0.12}
		"throat":
			if tt < 0.14: return {"fi": 9, "swa": F + 160.0, "L": 8, "dy": 1.0}
			if tt < h: return {"fi": 11, "swa": F - 70.0, "hoff": fwd * 1.6 + Vector2(0, -7), "L": 8}
			if tt < k: return {"fi": 9, "swa": lerpf(F - 70.0, F + 110.0, ease((tt - h) / 0.14, 0.4) if tt - h < 0.14 else 1.0), "hoff": Vector2(0, -7), "L": 8}
			return {"fi": 8, "swa": F + 130.0, "L": 8, "dy": 1.0, "glint": tt > n - 0.12}
		"pounce":
			if tt < h: return {"fi": 9, "swa": F - 100.0, "hoff": Vector2(0, -7), "L": 8}
			if tt < k: return {"fi": 8, "swa": 80.0 if v == 1 else F, "hoff": fwd * 1.5, "L": 8, "dy": 2.0}
			return {"fi": 8, "swa": F + 140.0, "L": 8, "dy": 2.0 if tt < n - 0.12 else 1.0}
		"knife":
			if tt < 0.2: return {"fi": 8, "swa": F - 130.0, "hoff": Vector2(-1, -8), "L": 7}
			return {"fi": 9, "swa": F, "hoff": fwd + Vector2(0, -4), "L": 1}
		"through":
			if tt < 0.12: return {"fi": 8, "swa": F + 175.0, "hoff": -fwd}
			if tt < h: return {"fi": 9, "swa": F, "hoff": fwd, "L": 16}
			if tt < k - 0.14: return {"fi": 9, "swa": F + (sin(tt * 55.0) * 6.0 if tt < h + 0.25 else -4.0), "hoff": fwd * 2.0, "L": 16}
			if tt < k: return {"fi": 8, "swa": F - 6.0, "hoff": -fwd * 1.5, "L": 16}
			return {"fi": 11, "swa": lerpf(F - 60.0, F + 130.0, ease(clampf((tt - k) / 0.22, 0.0, 1.0), 0.4)), "glint": tt > n - 0.14}
		"whirl":
			if tt < 0.14: return {"fi": 8, "swa": F - 110.0, "hoff": Vector2(0, -3)}
			if tt < 0.3: return {"fi": 9, "swa": F + 40.0, "hoff": fwd, "L": 16}
			if tt < h + 0.08:
				var sp := clampf((tt - 0.3) / (h + 0.08 - 0.3), 0.0, 1.0)
				var d := face.rotated(-spin_dir * sp * TAU)
				var vv := 0 if d.y > 0.45 else (2 if d.y < -0.45 else 1)
				var sx := -1.0 if (vv == 1 and d.x < 0.0) else 1.0
				return {"fi": 9, "view": vv, "sx": sx, "swa": rad_to_deg(Vector2(absf(d.x) if vv == 1 else d.x, d.y).angle()), "hoff": Vector2(0, -5), "L": 16}
			return {"fi": 11 if tt > k + 0.2 else 9, "swa": F + (60.0 if v == 1 else 30.0), "hoff": Vector2(0, -1), "glint": tt > n - 0.14}
		"sky":
			if tt < 0.1: return {"fi": 8, "swa": F + 150.0, "dy": 2.0}
			if tt < h - 0.06: return {"fi": 8, "swa": [-100.0, -110.0, -80.0][v], "hoff": Vector2(0, -8), "L": 16, "glint": tt > 0.28 and tt < 0.36, "behind": false}
			if tt < k + 0.25: return {"fi": 8, "swa": [92.0, 62.0, -88.0][v], "hoff": fwd * 1.6, "L": 16, "dy": 2.0}
			return {"fi": 11, "swa": F + 120.0 * clampf((tt - k - 0.25) / 0.2, 0.0, 1.0)}
	return {}

func _draw_exec() -> void:
	var x := exec
	var tt: float = x.t
	var h: float = EXEC[x.v].hit
	var P := _exec_pose(x)
	var isw := Game.wk() != "bow"
	var fin: bool = x.m == "finish"
	var lift := 0.0
	if x.v == "pounce" and tt < h: lift = sin(clampf(tt / h, 0.0, 1.0) * PI) * 15.0
	if x.v == "sky" and tt > 0.1 and tt < h: lift = sin(pow(clampf((tt - 0.1) / (h - 0.1), 0.0, 1.0), 1.4) * PI) * 32.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
	Puppet.disc(self, Vector2.ZERO, 7.0 - lift * 0.08, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	var at := Vector2(0, -10 - roundf(lift))
	for g in ghosts:
		HeroArt.draw(self, g.p - global_position + Vector2(0, -10), 1.0, {"face": face, "alpha": g.l * 1.4, "zone": _zone(), "tint": Color(0.3, 0.05, 0.08), "pose": P, "body": true, "blade": false})
	if fin and tt < 0.5 or x.v == "sky" and lift > 0.0:
		HeroArt.draw(self, at - face * 4.0 + Vector2(0, 5 if x.v == "sky" else 0), 1.0, {"face": face, "alpha": 0.3, "zone": _zone(), "tint": Color(0.6, 0.05, 0.06), "pose": P, "body": true, "blade": false})
	var blade: bool = isw or not fin
	HeroArt.draw(self, at, 1.0, {"face": face, "zone": _zone(), "t": t, "x": global_position.x, "anim": "", "sq": pz_sq, "ln": pz_ln, "pose": P, "body": true, "blade": blade, "arm": Game.weapon if isw else "dagger"})
	if not blade:
		var sx: float = P.get("sx", -1.0 if (absf(face.y) <= 0.45 and face.x < 0.0) else 1.0)
		var wv := Vector2.from_angle(deg_to_rad(float(P.get("swa", 0.0)))) * Vector2(sx, 1)
		Arms.hold(self, Game.weapon, at + Vector2(3.0 * sx, 1), wv.angle())
		draw_set_transform(Vector2.ZERO)
	# the stroke itself: a hard crescent, gone in a blink
	var a := face.angle()
	var c := at + Vector2(0, -2)
	var hot := Color(0.75, 0.06, 0.1)
	if x.v == "whirl":
		if tt > 0.14 and tt < 0.26:
			_crescent(c + Vector2(0, 6), a - 1.1, a + 0.9, 23.0, 7.0, hot)
			_crescent(c + Vector2(0, 6), a - 1.0, a + 0.8, 21.0, 4.0, Color("f0e8dc"))
		elif tt > 0.32 and tt < h + 0.12:
			var sp := clampf((tt - 0.3) / (h + 0.08 - 0.3), 0.0, 1.0)
			var th := a - spin_dir * sp * TAU
			var tl := th + spin_dir * minf(sp * TAU, 2.6)
			_crescent(c, minf(tl, th), maxf(tl, th), 28.0, 9.0, hot)
			_crescent(c, minf(tl, th), maxf(tl, th), 26.0, 4.0, Color("f0e8dc"))
	elif x.v == "throat" and tt > h and tt < h + 0.12:
		_crescent(c + face * 5.0 + Vector2(0, -3), a - 1.2, a + 1.2, 9.0, 3.0, Color("f0e8dc"))
	elif x.v == "through" and tt > 0.12 and tt < h + 0.08:
		for i in 4: draw_line(c + face * -14.0 + face.orthogonal() * (i * 4.0 - 6.0), c + face * (6.0 - i % 2 * 6.0) + face.orthogonal() * (i * 4.0 - 6.0), Color(0.9, 0.85, 0.8, 0.5), 1.0)
	elif x.v == "sky" and tt > h - 0.07 and tt < h + 0.07:
		draw_rect(Rect2(face * 10.0 + Vector2(-3, -52), Vector2(6, 52)), Color(hot, 0.8))
		draw_rect(Rect2(face * 10.0 + Vector2(-1, -56), Vector2(2, 56)), Color("fff0e0"))
	elif x.v == "sky" and tt > h and tt < h + 0.35:
		var rk := (tt - h) / 0.35
		draw_set_transform(face * 10.0, 0.0, Vector2(1, 0.45))
		draw_arc(Vector2.ZERO, 10.0 + 34.0 * rk, 0, TAU, 32, Color(1.0, 0.5, 0.35, 1.0 - rk), 3.0)
		draw_set_transform(Vector2.ZERO)
	if x.v == "knife" and tt > 0.2 and tt < h:
		var kk := (tt - 0.2) / (h - 0.2)
		var kp := at.lerp(x.at - global_position + Vector2(0, -12), kk)
		draw_set_transform(kp, tt * 45.0)
		draw_rect(Rect2(-5, -1, 7, 2), Color("eef0ea"))
		draw_rect(Rect2(2, -1, 3, 2), Color("4a3323"))
		draw_set_transform(Vector2.ZERO)
