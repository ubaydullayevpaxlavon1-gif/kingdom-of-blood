extends Node
var main: Node
var t := 0.0
var step := 0
var dg: Node
func _ready() -> void:
	process_priority = -10
func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/dg_%s.png" % n)
	print("SHOT ", n)
func ok(n: String, c: bool) -> void:
	print(("PASS " if c else "FAIL ") + n)
func tap() -> void:
	Input.action_press("interact")
	get_tree().create_timer(0.05).timeout.connect(func(): Input.action_release("interact"))
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42
	var pl = main.player
	match step:
		0:
			if t > 2.0:
				print("dungeons ", main.dungeon_specs.size(), " cities ", main.lost_cities.size(), " doors ", main.doors.size())
				var d = main.doors[int(main.doors.size() / 2)]
				for dd in main.doors:
					if dd.spec[2] == "city": d = dd
				pl.global_position = d.global_position + Vector2(0, 14)
				step = 1; t = 0
		1:
			if t > 1.2:
				shot("0_door"); ok("door prompt", main.hud.prompt_txt.begins_with("Enter")); tap(); step = 2; t = 0
		2:
			if t > 1.5:
				dg = main.mine
				ok("inside dungeon", dg != null and dg.has_method("interact"))
				Game.hp = Game.mhp; Game.st = Game.mst
				shot("1_entry"); step = 3; t = 0
		3:
			# light every switch
			for s in dg.switches:
				pl.global_position = s.global_position + Vector2(0, 10)
				dg.interact(pl.global_position)
			ok("gate open", dg.gate.on)
			pl.global_position = dg.switches[0].global_position + Vector2(0, 30)
			step = 4; t = 0
		4:
			if t > 0.8:
				shot("2_switch_room"); step = 5; t = 0
		5:
			for e in dg.get_children():
				if e.is_in_group("enemy"): e.queue_free()
			pl.global_position = dg.chests[0].global_position + Vector2(0, 40)
			if t > 1.5:
				shot("3_vault"); step = 6; t = 0
		6:
			pl.global_position = dg.chests[0].global_position + Vector2(0, 12)
			var g0 := Game.gold
			dg.interact(pl.global_position)
			ok("vault chest", Game.gold > g0)
			if is_instance_valid(dg.cracked):
				pl.global_position = dg.cracked.global_position + Vector2(0, 20)
			step = 7; t = 0
		7:
			if t > 0.8:
				shot("4_crack")
				if is_instance_valid(dg.cracked):
					for i in 3: dg.cracked.take_hit(10, Vector2.UP)
				step = 8; t = 0
		8:
			if t > 1.0:
				ok("secret opened", dg.cracked == null or not is_instance_valid(dg.cracked))
				pl.global_position = Vector2(dg.secret.get_center()) * 16 + dg.global_position + Vector2(8, 30)
				step = 9; t = 0
		9:
			if t > 1.0:
				shot("5_secret"); pl.global_position = dg.global_position + dg.up_pos + Vector2(0, -6); step = 10; t = 0
		10:
			if t > 0.6: tap(); step = 11; t = 0
		11:
			if t > 1.5:
				ok("left dungeon", main.mine == null); shot("6_back"); get_tree().quit()
