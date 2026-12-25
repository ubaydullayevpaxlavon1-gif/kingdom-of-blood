extends "res://scripts/villager.gd"
## A knight of one of the four human kingdoms. Walks his beat round the village, carries a torch after
## dark, answers when the townsfolk cry for help, and cuts down the mobs that come for them (or for Kael).
## Falls if the fight goes badly; another knight takes his post a while later.

const KTINT := {"town": Color(1, 1, 1), "forest": Color(0.78, 1.0, 0.8), "desert": Color(1.0, 0.92, 0.72), "snow": Color(0.86, 0.94, 1.08)}
const NAMES := ["Sir Aldric", "Sir Bram", "Sir Cedric", "Sir Doran", "Sir Edmund", "Dame Elsa", "Sir Garrick", "Sir Hollis",
	"Dame Isolde", "Sir Jorah", "Sir Leofric", "Dame Mira", "Sir Osric", "Sir Roland", "Dame Sabine", "Sir Tybalt", "Sir Ulric", "Sir Wendel"]

var zone := "town"
var lv := 1
var title_n := ""
var state := "patrol"       # patrol · help · fight
var foe: Node2D = null
var help_pos := Vector2.ZERO
var help_t := 0.0
var scan_t := 0.0
var atk_wind := 0.0
var atk_cd := 0.0
var strike_t := 0.0
var block_t := 0.0
var dmg := 12.0
var torch: PointLight2D = null
var post := Vector2.ZERO
var hunter := false         # sent by the crown after a wanted Wanderer (scripts/wander.gd)
var champion := false
var main_: Node = null
var kills_n := 0
var best_d := INF          # closing in? if not, something is in the way: go round it
var stall_t := 0.0
var detour_t := 0.0
var detour := Vector2.ZERO

func setup_knight(z: String, level: int, pos: Vector2, ix: int) -> void:
	zone = z
	lv = level
	setup({"model": "guard", "wpn": "sword", "s": 1.0, "zone": z}, pos, pos)
	post = pos
	title_n = NAMES[ix % NAMES.size()]
	mhp = 90.0 + 26.0 * lv
	hp = mhp
	dmg = 9.0 + 4.5 * lv
	speed = 22.0

func _ready() -> void:
	add_to_group("knight")
	super._ready()
	add_to_group("npc_t")
	torch = Game.light(Color(1.0, 0.62, 0.3), 0.0, 0.6)
	torch.position = Vector2(-6, -16)
	add_child(torch)

func _mk8() -> void:
	super._mk8()
	if cast_n != "": return
	pl_tint = KTINT.get(zone, Color.WHITE) if not champion else Color(1.35, 0.62, 0.55)
	if champion: body8.scale = Vector2(1.18, 1.18)

func _cast_dye() -> Dictionary:
	return {2: "7a1414", 4: "7a1414", 13: "2a1a1c", 7: "5a5560", 11: "d02020"} if champion else {}

# ---- the art of arms: every blow has its own wind-up, cut and recovery
const BLOWS := {"cut1": [0.30, 0.95], "cut2": [0.30, 0.95], "stab": [0.30, 1.0], "bash": [0.28, 0.7], "kick": [0.28, 0.6], "over": [0.44, 1.35], "spin": [0.40, 1.15]}
var blow := "cut1"
var blow_t := 9.0           # runs on from the wind-up through the follow-through
var blow_len := 0.3
var blow_n := 0
var par_t := 0.0
var win_t := 0.0
var win_an := "cheer"
var show_t := 0.0
var show_an := ""
var rise_t := 0.0
var dodge_t := 0.0
var flask := 1

func _wind_up() -> void:
	# a falling cut, the backhand after it, then something heavier
	blow_n += 1
	match blow_n % 5:
		1: blow = "cut1"
		2: blow = "cut2"
		3: blow = ["stab", "bash", "kick"][randi() % 3]
		4: blow = "cut1" if randf() < 0.4 else "stab"
		0: blow = "over" if randf() < 0.6 else "spin"
	blow_len = BLOWS[blow][0]
	atk_wind = blow_len
	blow_t = 0.0

func _gesture(a: String, sec: float) -> void:
	show_an = a
	show_t = sec

func _cast_state(mv: bool, sp: float) -> void:
	if dead: _set_an("die")
	elif rise_t > 0.0: _set_an("rise")
	elif dodge_t > 0.0: _set_an("dodge")
	elif par_t > 0.0: _set_an("parry")
	elif blow_t < blow_len + 0.34:
		# frames 0-3 are the wind-up, the blade lands on the 4th
		_set_an(blow)
		an_t = 0.0
		if foe != null and is_instance_valid(foe):
			var d: Vector2 = foe.global_position - global_position
			cast_view = 1 if absf(d.x) > absf(d.y) * 0.8 else (0 if d.y > 0.0 else 2)
	elif block_t > 0.0: _set_an("block")
	elif hurt_t > 0.0: _set_an("hurt")
	elif show_t > 0.0 and show_an == "shout": _set_an("shout")
	elif state == "fight" and foe != null and is_instance_valid(foe):
		var d: Vector2 = foe.global_position - global_position
		cast_view = 1 if absf(d.x) > absf(d.y) * 0.8 else (0 if d.y > 0.0 else 2)
		if mv: _set_an("run" if d.length() > 46.0 else "step")
		else: _set_an("guard")
	elif mv: _set_an("run" if sp > 38.0 else ("limp" if hp < mhp * 0.4 else "walk"))
	elif win_t > 0.0: _set_an(win_an)
	elif show_t > 0.0: _set_an(show_an)
	elif greet_t > 0.0 or an in ["salute", "bow", "wave"] and an_t < 1.0:
		_set_an("bow" if int(Game.flags.get("prologue", 0)) == 1 else ("wave" if is_in_group("companion") else "salute"))
	elif bubble_t > 0.0 and talk_t <= 0.0: _set_an("laugh" if bubble.begins_with("Is that all") else "talk")
	else:
		var lk := fmod(t + seed_v, 23.0)
		if lk > 4.0 and lk < 6.5: _set_an("look")
		elif lk > 7.0 and lk < 8.35: _set_an("stretch")
		elif lk > 20.0 and Game.night() > 0.4: _set_an("warm")
		elif lk > 11.0 and lk < 20.0: _set_an("sit" if cast_h % 4 == 0 and Game.night() > 0.4 else "rest")
		else: _set_an("idle")

func _cast_pick() -> void:
	super._cast_pick()
	if an == blow and blow_t < blow_len + 0.34:
		var n := int(cast_tab[an][1])
		var h := n / 2
		an_f = mini(int(blow_t / blow_len * h), h - 1) if blow_t < blow_len else mini(h + int((blow_t - blow_len) / 0.34 * (n - h)), n - 1)

## Kael turned his blow aside, or rolled through it: he stands open for a moment.
func parried() -> void:
	atk_wind = 0.0
	atk_cd = 1.9
	startle_t = 0.3
	par_t = 0.75
	blow_t = 9.0
	say("Ugh!")
	bubble_t = 0.8
func expose() -> void:
	atk_wind = 0.0
	blow_t = 9.0
	atk_cd = 1.2

## Somebody shouted. Run if it is close enough to matter.
func answer(p: Vector2) -> bool:
	if dead or state == "fight":
		return false
	state = "help"
	help_pos = p
	help_t = 14.0
	_gesture("point", 0.9)
	say(["I'm coming!", "Hold on!", "Stand back, I've got this!", "For the King!", "Get inside, now!"][randi() % 5])
	bubble_t = 2.0
	return true

func _physics_process(dt: float) -> void:
	t += dt
	if dead:
		die_t += dt
		if hunter and die_t > 9.0:
			queue_free()
		elif die_t > 45.0:
			_revive()
		elif die_t < 1.0 and body8:
			if cast_n != "": _cast_pick()
			body8.queue_redraw()
		return
	var pl = get_tree().get_first_node_in_group("player")
	if pl and pl.global_position.distance_squared_to(global_position) > 520.0 * 520.0 and state == "patrol":
		return
	for k in ["bubble_t", "turn_t", "startle_t", "flash", "strike_t", "block_t", "atk_cd", "greet_t", "hurt_t", "par_t", "win_t", "show_t", "rise_t", "dodge_t"]:
		set(k, maxf(0.0, get(k) - dt))
	blow_t += dt
	if torch:
		torch.energy = Game.night() * 0.75
	if fs != prev_fs:
		turn_t = 0.12
		prev_fs = fs
	if state == "patrol" and hp < mhp * 0.6 and flask > 0 and win_t <= 0.0 and velocity.length() < 2.0 and not dead:
		flask -= 1
		wait = maxf(wait, 1.8)
		_gesture("drink", 1.6)
		hp = minf(mhp, hp + mhp * 0.35)
	if state != "fight" and hp < mhp:
		hp = minf(mhp, hp + dt * 2.0)
	scan_t -= dt
	if scan_t <= 0.0:
		scan_t = 0.25
		_scan()
	var mv := Vector2.ZERO
	var run := 58.0 if foe != pl or pl == null else (86.0 if hunter else 72.0)
	force_work = -1
	if state == "fight":
		if foe == null or not is_instance_valid(foe) or foe.dead or foe == pl and not (main_ and main_.wander and main_.wander.after(self)):
			if foe != null and is_instance_valid(foe) and foe.dead:
				kills_n += 1
				# a fallen friend close by: he goes down on one knee for him; otherwise the blade goes up
				win_an = "cheer"
				win_t = 1.6
				for q in get_tree().get_nodes_in_group("fallen"):
					if q != self and q.dead and q.global_position.distance_to(global_position) < 130.0:
						win_an = "kneel"
						win_t = 3.2
						break
				say(["One less.", "Back to the pit with you.", "Anyone hurt?", "The village stands!", "Is that all?"][randi() % 5])
			foe = null
			atk_wind = 0.0
			state = "help" if help_t > 0.0 else "patrol"
		else:
			var d: Vector2 = foe.global_position - global_position
			var dist := d.length()
			fs = 1.0 if d.x >= 0.0 else -1.0
			if atk_wind > 0.0:
				atk_wind -= dt
				force_work = 1
				if atk_wind <= 0.0:
					_strike(d)
			elif detour_t > 0.0:
				detour_t -= dt
				mv = detour * run
			elif dist > 17.0 + float(foe.rad):
				mv = d.normalized() * run
				if dist < best_d - 2.0:
					best_d = dist
					stall_t = 0.0
				else:
					stall_t += dt
					if stall_t > 0.9:
						# blocked (a stall, a wall, a house): step round it
						stall_t = 0.0
						best_d = INF
						detour_t = 0.8
						detour = (d.normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0) + d.normalized() * 0.3).normalized()
			elif atk_cd <= 0.0:
				_wind_up()
				force_work = 1
			if strike_t > 0.0:
				force_work = 2
	elif state == "help":
		help_t -= dt
		var d := help_pos - global_position
		if d.length() > 26.0:
			mv = d.normalized() * run
		elif help_t <= 0.0 or d.length() <= 26.0 and help_t < 10.0:
			state = "patrol"
			target = post
			wait = 2.0
		if help_t <= 0.0:
			state = "patrol"
	else:
		var d := target - global_position
		if d.length() > 3.0 and wait <= 0.0:
			mv = d.normalized() * speed
		else:
			wait -= dt
			if wait <= 0.0 and d.length() <= 3.0:
				wait = 2.5 + randf() * 5.0
				var a := randf() * TAU
				target = post + Vector2(cos(a), sin(a) * 0.7) * randf_range(10.0, 90.0)
			if pl and not greeted and pl.global_position.distance_squared_to(global_position) < 36.0 * 36.0:
				greeted = true
				greet_t = 1.0
				say(["Sir Kael.", "Well met, knight.", "Quiet watch so far.", "Eyes open, Kael. They come at dusk.", title_n + ", at your service."][randi() % 5])
				bubble_t = 3.0
	if rise_t > 0.0 or show_t > 0.0 and show_an == "shout": mv = Vector2.ZERO
	if win_t > 0.0 and state != "fight": mv = Vector2.ZERO
	# don't stack on the other knights
	for o in get_tree().get_nodes_in_group("knight"):
		if o == self or o.dead:
			continue
		var dd: Vector2 = global_position - o.global_position
		if dd.length() < 10.0:
			mv += (dd.normalized() if dd.length() > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)) * (10.0 - dd.length()) * 10.0
	velocity = mv
	var mn = get_tree().get_first_node_in_group("main")
	if mn and mv.length() > 0.5 and mn.water_at(global_position + mv.normalized() * 8.0) > 0:
		velocity = Vector2.ZERO
		target = post
	if mv.length() > 2.0:
		if state != "fight":
			fs = 1.0 if mv.x >= 0.0 else -1.0
		wk += mv.length() * dt * 0.45
	if velocity.length_squared() > 0.25:
		move_and_slide()
	_maybe_redraw()

func _scan() -> void:
	if main_ == null: main_ = get_tree().get_first_node_in_group("main")
	if main_ and main_.wander and main_.wander.stars > 0 and main_.wander.after(self):
		if foe != main_.player:
			best_d = INF
			stall_t = 0.0
			say(["In the King's name, halt!", "There! The murderer!", "You'll hang for this, Kael!", "Take him, dead or alive!", "Lay down your sword!"][randi() % 5])
			bubble_t = 2.0
			foe = main_.player
			state = "fight"
		return
	if state == "fight" and foe != null and is_instance_valid(foe) and not foe.dead and foe.global_position.distance_to(global_position) < 260.0:
		return
	var best := 165.0
	var pick: Node2D = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var dd: float = e.global_position.distance_to(global_position)
		var near_help: bool = state == "help" and e.global_position.distance_to(help_pos) < 150.0
		if (e.aggro or e.raider or dd < 70.0) and (dd < best or near_help and dd < 320.0):
			best = minf(dd, best)
			pick = e
	if pick:
		if state != "fight":
			say(["Have at you!", "For the Kingdom!", "Monster! Face me!", "Steel, then!"][randi() % 4])
			bubble_t = 1.6
			if pick.global_position.distance_to(global_position) > 64.0 and randf() < 0.6: _gesture("shout", 0.85)
		if foe != pick:
			best_d = INF
			stall_t = 0.0
		foe = pick
		state = "fight"

func _strike(d: Vector2) -> void:
	strike_t = 0.22
	atk_cd = 0.75 + randf() * 0.45
	var hit := dmg * float(BLOWS[blow][1])
	Sfx.play("swing")
	if foe == null or not is_instance_valid(foe) or foe.dead:
		return
	if foe.is_in_group("player"):
		if d.length() < 31.0: foe.take_hit(hit * randf_range(0.85, 1.15), global_position, self)
		return
	if d.length() < 26.0 + float(foe.rad):
		foe.npc_kill = true
		foe.take_hit(hit * randf_range(0.85, 1.15), d.normalized(), randf() < 0.1, 1.0)
		if is_instance_valid(foe):
			foe.npc_kill = false

## A mob's blow. Knights take it on the shield when they can.
func take_hit(d: float, from: Vector2, attacker: Node = null, unblockable := false) -> void:
	if dead:
		return
	var mn = get_tree().get_first_node_in_group("main")
	var facing := signf(from.x - global_position.x) == fs
	if not unblockable and atk_wind <= 0.0 and dodge_t <= 0.0 and rise_t <= 0.0 and randf() < (0.32 if cast_n in ["k_high", "k_japan", "k_hollow", "k_lava"] else 0.12):
		dodge_t = 0.36
		position += (global_position - from).normalized() * 7.0
		Sfx.play("swing")
		return
	if not unblockable and facing and atk_wind <= 0.0 and randf() < 0.4:
		d *= 0.15
		block_t = 0.35
		Sfx.play("block")
		if mn:
			mn.sparks(global_position + Vector2(fs * 6.0, -14), 6)
	hp -= d
	flash = 0.1
	if d >= 1.0 and block_t <= 0.0: hurt_t = 0.35
	position += (global_position - from).normalized() * 3.0
	if mn and d >= 1.0:
		mn.blood(global_position + Vector2(0, -10), 3)
		mn.popup(global_position + Vector2(0, -30), str(int(d)), false, Color(0.6, 0.75, 1.0))
	if attacker != null and is_instance_valid(attacker) and attacker.is_in_group("enemy") and (state != "fight" or foe == null):
		foe = attacker
		state = "fight"
	if hp <= 0.0:
		_die(attacker)
		if mn:
			mn.hud.toast("%s has fallen." % title_n)
	queue_redraw()

func _revive() -> void:
	# a new knight rides in to take the fallen one's post
	dead = false
	remove_from_group("fallen")
	die_t = 0.0
	hp = mhp
	flask = 1
	rise_t = 0.85
	velocity = Vector2.ZERO
	state = "patrol"
	foe = null
	global_position = post
	target = post
	add_to_group("npc_t")
	add_to_group("villager")
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", false)
	queue_redraw()

func _anim(mv: bool, work: int) -> Dictionary:
	if dead:
		return {"kneel": 0.4}
	if atk_wind > 0.0:
		return {"arms": 0.8, "lean": -0.08, "sq": 1.03}
	if strike_t > 0.0:
		return {"arms": -0.4, "lean": 0.16, "sq": 0.97}
	if block_t > 0.0:
		return {"arms": 0.3, "lean": -0.1, "shake": 1}
	if mv:
		return {"lean": 0.1 if state != "patrol" else 0.04}
	return super._anim(mv, work)

## Knights are drawn by the townsfolk code; the _draw of villager.gd paints the shadow, bar and speech.
func _bedtime() -> bool:
	return false
