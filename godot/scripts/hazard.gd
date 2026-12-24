extends Node2D
## Ground hazards left by the foes' signature moves - every one is shown on the ground before it bites:
##   circle  a marked spot that erupts once the mark fills (meteors, smites, bombs, landings)
##   spike   one link of a line of spikes / thorns erupting toward the target, one after another
##   pool    a puddle that lingers and poisons or chills whoever stands in it
##   ring    a wave rolling out from the caster - unblockable, roll through it
## Hits Kael and the townsfolk / knights alike.

var kind := "circle"
var r := 22.0
var delay := 0.8
var dmg := 10.0
var eff := ""            # slow · frost · root · burn · poison
var eff_t := 2.0
var col := Color(1.0, 0.2, 0.1)
var fx := ""
var fx_o := {}
var src: Node2D = null
var unblock := true
var life := 3.0          # pool: how long it lingers
var rmax := 90.0         # ring: how far it rolls
var spd := 130.0
var t := 0.0
var done := false
var hit := {}
var tick := 0.0
var main: Node

func _ready() -> void:
	z_as_relative = false
	z_index = -2
	main = get_tree().get_first_node_in_group("main")

func _targets() -> Array:
	var out: Array = []
	var pl = get_tree().get_first_node_in_group("player")
	if pl and not pl.dead:
		out.append(pl)
	for n in get_tree().get_nodes_in_group("npc_t"):
		if not n.dead and n.visible and n.global_position.distance_squared_to(global_position) < (rmax + r + 40.0) * (rmax + r + 40.0):
			out.append(n)
	return out

func _dist(p: Vector2) -> float:
	# ground ellipse: the top-down view squashes height to ~0.55
	var d := p - global_position
	return Vector2(d.x, d.y / 0.55).length()

func _hurt(tg: Node, k := 1.0) -> void:
	var s: Node2D = src if is_instance_valid(src) else null
	if tg.is_in_group("player"):
		tg.take_hit(dmg * k, global_position, s, unblock)
	else:
		tg.take_hit(dmg * k, global_position, s)
	if eff != "" and tg.has_method("afflict"):
		tg.afflict(eff, eff_t, s)

func _process(dt: float) -> void:
	t += dt
	match kind:
		"circle", "spike", "bolt":
			if not done and t >= delay:
				done = true
				if fx != "" and main:
					main.pfx(fx, global_position, fx_o)
				if kind == "bolt" and main:
					main.flash_k = maxf(main.flash_k, 0.16)
					main.sparks(global_position, 6)
					Sfx.play("crit")
				if kind == "circle" and r >= 26.0 and main:
					main.shake(3.0 if r < 40.0 else 5.0)
					main.dust(global_position, 8)
				for tg in _targets():
					if _dist(tg.global_position) < r + 4.0:
						_hurt(tg)
			if t > delay + 0.35:
				queue_free()
		"pool":
			if t >= delay:
				if not done:
					done = true
					if fx != "" and main:
						main.pfx(fx, global_position, fx_o)
				tick -= dt
				if tick <= 0.0:
					tick = 0.5
					for tg in _targets():
						if _dist(tg.global_position) < r:
							if tg.has_method("afflict"):
								tg.afflict(eff if eff != "" else "poison", eff_t, src if is_instance_valid(src) else null)
							elif tg.has_method("take_hit"):
								tg.take_hit(dmg * 0.4, global_position, null)
			if t > delay + life:
				queue_free()
		"ring":
			if t >= delay:
				if not done:
					done = true
					if fx != "" and main:
						main.pfx(fx, global_position, fx_o)
				var rad := (t - delay) * spd
				for tg in _targets():
					if hit.has(tg):
						continue
					var dd := _dist(tg.global_position)
					if dd > rad - 7.0 and dd < rad + 4.0:
						hit[tg] = true
						_hurt(tg)
				if rad > rmax + 6.0:
					queue_free()
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.55))
	match kind:
		"circle", "spike", "bolt":
			if kind == "bolt" and done:
				# forked lightning out of the air
				draw_set_transform(Vector2.ZERO)
				var pr := Vector2.ZERO
				var fk := 1.0 - (t - delay) / 0.35
				for i in 9:
					var q := Vector2(randf_range(-7, 7), -14.0 * (i + 1))
					draw_line(pr, q, Color(col.r, col.g, col.b, 0.5 * fk), 4.0)
					draw_line(pr, q, Color(1, 1, 1, fk), 1.5)
					pr = q
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.55))
			if not done:
				var k := clampf(t / maxf(0.05, delay), 0.0, 1.0)
				Puppet.disc(self, Vector2.ZERO, r, Color(col.r, col.g, col.b, 0.1 + 0.08 * k))
				Puppet.disc(self, Vector2.ZERO, r * k, Color(col.r, col.g, col.b, 0.18 + 0.2 * k))
				draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(col.r, col.g, col.b, 0.45 + 0.4 * k), 1.5)
				if k > 0.85 and int(t * 30.0) % 2 == 0:
					draw_arc(Vector2.ZERO, r * 0.6, 0, TAU, 20, Color(1, 0.95, 0.8, 0.6), 1.0)
			else:
				var f := 1.0 - (t - delay) / 0.35
				Puppet.disc(self, Vector2.ZERO, r * (1.0 + 0.2 * (1.0 - f)), Color(col.r, col.g, col.b, 0.35 * f))
		"pool":
			var k := clampf(t / maxf(0.05, delay), 0.0, 1.0)
			var fade := clampf((delay + life - t) / 0.5, 0.0, 1.0)
			if not done:
				draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(col.r, col.g, col.b, 0.5 * k), 1.5)
				Puppet.disc(self, Vector2.ZERO, r * k, Color(col.r, col.g, col.b, 0.15 * k))
			else:
				Puppet.disc(self, Vector2.ZERO, r, Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, 0.45 * fade))
				Puppet.disc(self, Vector2.ZERO, r * 0.7, Color(col.r, col.g, col.b, 0.35 * fade))
				for i in 7:
					var a := i * 2.4 + t * 0.6
					var bp := Vector2.from_angle(a) * r * (0.25 + 0.6 * fmod(i * 0.37, 1.0))
					var bk := fmod(t * 1.3 + i * 0.29, 1.0)
					Puppet.disc(self, bp, 1.0 + bk * 2.0, Color(col.r * 1.3, col.g * 1.3, col.b * 1.3, (1.0 - bk) * 0.8 * fade))
		"ring":
			if t < delay:
				var k := t / maxf(0.05, delay)
				draw_arc(Vector2.ZERO, 10.0 + 6.0 * k, 0, TAU, 24, Color(col.r, col.g, col.b, 0.6 * k), 2.0)
			else:
				var rad := (t - delay) * spd
				var a := clampf(1.0 - rad / (rmax + 6.0), 0.0, 1.0)
				draw_arc(Vector2.ZERO, rad, 0, TAU, 48, Color(col.r, col.g, col.b, 0.85 * a), 4.0)
				draw_arc(Vector2.ZERO, rad - 4.0, 0, TAU, 48, Color(col.r, col.g, col.b, 0.3 * a), 3.0)
				draw_arc(Vector2.ZERO, rad + 2.0, 0, TAU, 48, Color(1, 1, 1, 0.35 * a), 1.0)
	draw_set_transform(Vector2.ZERO)
