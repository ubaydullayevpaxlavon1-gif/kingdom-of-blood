extends Node
## Walk-up pickup of the vault keys, with the HUD compass, in a real dungeon.
var main: Node
var t := 0.0
var step := 0
var dg: Node
var si := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	var pl = main.player
	match step:
		0:
			if t > 2.0:
				for d in main.doors:
					if d.spec[2] == "crypt":
						main.enter_dungeon(d.spec); break
				step = 1; t = 0
		1:
			if t > 1.6:
				dg = main.mine
				for e in get_tree().get_nodes_in_group("enemy"): e.queue_free()
				get_viewport().get_texture().get_image().save_png("/tmp/dk_compass.png")
				step = 2; t = 0
		2:
			if si >= dg.switches.size():
				print("PASS keys %d/%d gate %s" % [dg.switches_on(), dg.switches.size(), dg.gate.on])
				get_tree().quit(); return
			var s = dg.switches[si]
			pl.global_position = s.global_position + Vector2(0, 50)
			step = 3; t = 0
		3:
			if t < 0.2 and si == 0:
				pass
			Input.action_press("up")
			if t > 0.9 or dg.switches[si].on:
				Input.action_release("up")
				var sw = dg.switches[si]
				print("key %d taken by walking: %s  player %s  switch %s  dist %.1f" % [si, sw.on, pl.global_position - dg.global_position, sw.position, pl.global_position.distance_to(sw.global_position + Vector2(0, 6))])
				var tp := Vector2i(((pl.global_position - dg.global_position) / 16.0).floor())
				var rows := ""
				for yy in range(tp.y - 4, tp.y + 2):
					for xx in range(tp.x - 3, tp.x + 4):
						rows += str(dg.kind[yy * 72 + xx]) if Vector2i(xx, yy) != tp else "P"
					rows += "\n"
				print(rows)
				for c in dg.get_children():
					if c is Node2D and c.position.distance_to(sw.position) < 30 and c != sw:
						print("   near: ", c.get_class(), " ", c.get("k"), " ", c.position, " meta ", c.get_meta_list())
				get_viewport().get_texture().get_image().save_png("/tmp/dk_%d.png" % si)
				si += 1; step = 2; t = 0
