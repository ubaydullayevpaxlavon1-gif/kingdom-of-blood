extends "res://scripts/enemy.gd"
## A shooter up on a watchtower: never comes down, looses at Kael while he is in sight. Bows reach him;
## so does cutting at the foot of his tower.
var foot := Vector2.ZERO
var shot := "knife"
var shot_cd := 1.5
var draw_k := 0.0
var saw := false

func sight() -> float:
	return 200.0
func sneaky() -> bool:
	return true

func _ready() -> void:
	super._ready()
	spawn_t = 0.0
	col.disabled = true
	z_index = 1

func _physics_process(dt: float) -> void:
	t += dt
	for k in ["flash", "hit_t", "alert", "riposte", "stun"]:
		set(k, maxf(0.0, get(k) - dt))
	velocity = Vector2.ZERO
	kb = Vector2.ZERO
	if dead:
		die_t += dt
		if die_t > 1.6: queue_free()
		queue_redraw()
		return
	if bleed_t > 0.0:
		bleed_t -= dt
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null or pl.dead:
		return
	var d: Vector2 = pl.global_position - foot
	var was := aggro
	if aggro:
		look_a = d.angle()
		_lose(dt, pl, d.length())
		if d.length() > 260.0: aggro = false
	else:
		look_to += dt * 0.55 * strafe           # the watchman's eyes sweep the yard
		if invest_t > 0.0:
			invest_t -= dt
			look_to = (last_pos - foot).angle()
		look_a = lerp_angle(look_a, look_to, minf(1.0, dt * 4.0))
		aggro = _sense(dt, pl, d, d.length())
	if aggro and not was:
		alert = 0.8
		_spotted()
	fs = 1.0 if cos(look_a) >= 0.0 else -1.0
	# chopping at the foot of the tower shakes him loose
	var hit: bool = pl.swing > 0.0 and pl.hit_done
	if hit and not saw and d.length() < 44.0 and Game.weapon != "bow":
		get_tree().get_first_node_in_group("main").dust(foot, 8)
		Sfx.play("block")
		take_hit(randf_range(12, 17) * Game.dmg_mult() * float(Game.W().dmg) * (2.0 if pl.heavy else 1.0), -d.normalized(), pl.heavy, 1.0)
	saw = hit
	if dead:
		return
	shot_cd -= dt
	if aggro and shot_cd < 0.55 and shot_cd > 0.0:
		draw_k = 1.0 - shot_cd / 0.55
		wind = 0.2
		move = "melee"
	else:
		wind = 0.0
		draw_k = 0.0
	if shot_cd <= 0.0:
		if aggro:
			shot_cd = randf_range(2.1, 3.2)
			var to: Vector2 = pl.global_position + pl.velocity * 0.25 - global_position
			_missile(shot, to.normalized(), 185.0, dmg * 0.8, "", 2.0, to.length() / 185.0 + 0.25)
			Sfx.play("bow")
		else:
			shot_cd = 0.8
	if int(t * 12.0) != int((t - dt) * 12.0):
		queue_redraw()
