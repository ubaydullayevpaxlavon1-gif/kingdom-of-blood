extends Node
## Book I prologue: play as the king, escort follows, border lock, Ölland tavern scene, then Kael + oath.
var main: Node
var t := 0.0
var st := 0
var shots := []
var cine: Node = null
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
			Game.flags["prologue"] = 1
			main._prologue_setup()
			main._prologue_start()
			print("olland ", main.villages.town.get("olland", {}).get("door"), " castle ", main.villages.town.castle, " zone@door ", main.zone_at(main.villages.town.olland.door))
			print("dist castle->olland tiles ", (main.villages.town.olland.door - main.villages.town.castle).length() / 16.0)
			st = 1; t = 2.0
		1:
			Input.action_press("down")
			if t > 4.0:
				Input.action_release("down")
				_shot()       # the king and his guard leaving Stormhold
				st = 2; t = 2.0
		2:
			# the border: step into another zone and get pushed back
			var p: Vector2 = main.player.global_position
			var found := Vector2.ZERO
			for r in range(200, 6000, 200):
				for a in 16:
					var q := p + Vector2.from_angle(TAU * a / 16.0) * r
					if main.zone_at(q) != "town" and found == Vector2.ZERO:
						found = q
				if found != Vector2.ZERO: break
			main.player.global_position = found
			st = 3; t = 2.0
		3:
			if t > 2.4:
				print("border: zone now ", main.zone_at(main.player.global_position), " (", "PASS" if main.zone_at(main.player.global_position) == "town" else "FAIL", ")")
				main.player.global_position = main.tavern.position + Vector2(0, 70)
				st = 4; t = 2.0
		4:
			if t > 3.5:
				_shot()     # Ölland: the tavern door
				main.player.global_position = main.tavern.position + Vector2(0, 10)
				st = 5; t = 2.0
		5:
			if main.cine_on:
				for c in main.get_children():
					if c is CanvasLayer and c.layer == 60:
						cine = c.get_child(0)
				st = 6; t = 2.0
			elif t > 4.0:
				print("FAIL: no tavern scene"); get_tree().quit()
		6:
			if t > 3.6:
				_shot()
				if cine.step in [4, 5, 6]:
					pass
				if is_instance_valid(cine) and cine.step < cine.steps.size() - 1:
					cine._next()
					t = 2.0
				else:
					if is_instance_valid(cine): cine._leave()
					st = 7; t = 2.0
		7:
			if t > 6.0:
				print("prologue now ", Game.flags.get("prologue"), " (", "PASS" if Game.flags.get("prologue") == 2 else "FAIL", ")")
				_shot()     # Kael outside the tavern, the king beside him
				main.hud.talking = false
				main._oath()
				st = 8; t = 2.0
		8:
			if t > 3.0:
				_shot()
				main.hud.dialogue_skip() if main.hud.has_method("dialogue_skip") else null
				var out := Image.create(480 * 4, 270 * int(ceil(shots.size() / 4.0)), false, shots[0].get_format())
				for k in shots.size():
					out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 4), 270 * (k / 4)))
				out.save_png("/tmp/prologue.png")
				print("shots ", shots.size())
				get_tree().quit()
