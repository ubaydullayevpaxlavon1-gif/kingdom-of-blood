extends Node
## Automated tour used for testing: every biome, the elder, a boss fight, the world map.
var main: Node
var step := 0
var t := 0.0
var zi := 0

func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS

func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/gd_%s.png" % n)
	print("SHOT ", n, " fps=", Engine.get_frames_per_second())

func _process(dt: float) -> void:
	t += dt / maxf(0.05, Engine.time_scale)
	var pl = main.player
	Game.hp = Game.mhp
	if step < 6: Game.tod = 0.5
	match step:
		0:
			if t > 3.0:
				shot("village"); step = 1; t = 0
		1:
			pl.global_position = main.elder.global_position + Vector2(-18, 6)
			if t > 0.6:
				Input.action_press("interact"); step = 2; t = 0
		2:
			Input.action_release("interact")
			if t > 1.6:
				shot("dialog")
				for i in 10: main.hud.advance()
				step = 3; t = 0
		3:
			if zi >= main.ZN.size():
				step = 4; t = 0
			else:
				var z: String = main.ZN[zi]
				pl.global_position = main.villages[z].c + Vector2(40, 70)
				if t > 2.2:
					shot("z_" + z); zi += 1; t = 0
		4:
			pl.global_position = main.lairs["forest"] + Vector2(-110, 0)
			if t > 0.5: step = 5; t = 0
		5:
			var b = main.bosses["butcher"]
			pl.face = (b.global_position - pl.global_position).normalized()
			if pl.global_position.distance_to(b.global_position) > 24: pl.global_position = pl.global_position.move_toward(b.global_position, 2)
			if fmod(t, 0.28) < 0.03: Input.action_press("attack")
			else: Input.action_release("attack")
			if t > 2.0 and t < 2.1: shot("boss")
			if b.dead or t > 60:
				print("butcher dead=", b.dead, " hp=", b.hp, "/", b.mhp, " kills=", Game.kills); step = 6; t = 0
		6:
			Game.tod = 0.92
			pl.global_position = main.villages["japan"].c + Vector2(0, 60)
			if t > 2.0: shot("night_japan"); step = 7; t = 0
		7:
			main.hud.map_open = true
			if t > 0.4: shot("map"); main.hud.map_open = false; step = 8
		8:
			print("quest=", Game.quest, " lv=", Game.lv, " ents=", main.ents.get_child_count())
			print("AUTOTEST DONE"); get_tree().quit()
