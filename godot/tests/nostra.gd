extends Node
## Lamplighter at dusk, the Night Broodmother, and the three phases of the Rift Colossus.
var main: Node
var t := 0.0
var st := 0
var shots := []
func _ready() -> void:
	process_priority = -10
func _shot() -> void:
	shots.append(get_viewport().get_texture().get_image())
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	main.wx_state = "clear"; main.wx_t = 999.0
	if t < 2.0: return
	match st:
		0:
			print("tobin route ", main.tobin_route.size(), " rift ", main.rift_pos)
			Game.tod = 0.8
			main.player.global_position = main.tobin.global_position + Vector2(20, 30)
			st = 1; t = 2.0
		1:
			Game.tod = 0.8
			if t > 9.0:
				print("lamps lit ", preload("res://scripts/props.gd").lamp_lit.size(), " / ", main.tobin_route.size())
				main.player.global_position = main.tobin.global_position + Vector2(10, 20)
				st = 2; t = 2.0
		2:
			Game.tod = 0.8
			if t > 3.0:
				_shot()
				Game.tod = 0.95
				main.player.global_position = main.rift_pos + Vector2(500, 0)
				st = 3; t = 2.0
		3:
			Game.tod = 0.95
			if t > 3.0 and main.zone == "forest":
				main.brood_cd = 0.0
				main._brood_tick(0.1)
				if is_instance_valid(main.brood):
					main.player.global_position = main.brood.global_position + Vector2(-50, 10)
					main.brood.aggro = false
				st = 4; t = 2.0
		4:
			Game.tod = 0.95
			if t > 3.5:
				print("brood ", is_instance_valid(main.brood))
				_shot()
				if is_instance_valid(main.brood): main.brood.queue_free()
				Game.tod = 0.45
				main.player.global_position = main.rift_pos + Vector2(0, 95)
				st = 5; t = 2.0
		5:
			Game.tod = 0.45
			var c = main.colossus
			if is_instance_valid(c) and c.started and c.mode == "charge_wind" and c.mt > 0.6:
				_shot(); st = 6; t = 2.0
			elif t > 14.0:
				print("no charge seen; mode ", c.mode if is_instance_valid(c) else "none"); _shot(); st = 6; t = 2.0
		6:
			var c = main.colossus
			c.hp = c.mhp * 0.6
			main.player.global_position = c.global_position + Vector2(0, 75)
			st = 7; t = 2.0
		7:
			if t > 3.5:
				_shot()
				print("orbs ", main.colossus.orbs.size())
				for o in main.colossus.orbs: o.take_hit(999, Vector2.RIGHT)
				main.colossus.hp = main.colossus.mhp * 0.3
				main.player.global_position = main.colossus.global_position + Vector2(0, 70)
				st = 8; t = 2.0
		8:
			var c = main.colossus
			if c.rings.size() > 0 and c.rings[0][0] > 50.0:
				_shot(); st = 9; t = 2.0
			elif t > 12.0:
				_shot(); st = 9; t = 2.0
		9:
			main.colossus.take_hit(99999, Vector2.RIGHT)
			st = 10; t = 2.0
		10:
			if t > 3.0:
				print("colossus felled ", Game.bosses.has("colossus"), " (", "PASS" if Game.bosses.has("colossus") else "FAIL", ")")
				_shot()
				var out := Image.create(480 * 3, 270 * 2, false, shots[0].get_format())
				for k in mini(shots.size(), 6):
					out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
				out.save_png("/tmp/nostra.png")
				get_tree().quit()
