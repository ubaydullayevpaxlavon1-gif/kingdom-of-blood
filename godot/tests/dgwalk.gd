extends Node
## Every dungeon in the world, every key: the hero walks up to it with real movement and must pick it up.
var main: Node
var t := 0.0
var di := 0
var si := 0
var dg: Node
var phase := 0
var fails: Array = []
var total := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	var pl = main.player
	if main.dungeon_specs.is_empty(): return
	if phase == 0:
		if di >= main.dungeon_specs.size():
			print("walked %d keys, failed %d" % [total, fails.size()])
			for f in fails: print("FAIL ", f)
			if fails.is_empty(): print("PASS all keys reachable on foot")
			get_tree().quit(); return
		if dg: dg.queue_free()
		dg = preload("res://scripts/dungeon.gd").new()
		dg.position = Vector2(-60000, -60000 - di * 2000)
		main.ents.add_child(dg)
		dg.build(main.dungeon_specs[di])
		main.mine = dg
		for e in dg.get_children():
			if e.is_in_group("enemy"): e.free()
		si = 0; phase = 1; t = 0
	elif phase == 1:
		if si >= dg.switches.size():
			di += 1; phase = 0; return
		var s = dg.switches[si]
		pl.global_position = s.global_position + Vector2(0, 44)
		pl.velocity = Vector2.ZERO
		phase = 2; t = 0
	elif phase == 2:
		Input.action_press("up")
		var s = dg.switches[si]
		if s.on or t > 1.0:
			Input.action_release("up")
			total += 1
			if not s.on:
				var what := ""
				for c in dg.get_children():
					if c is Node2D and c != s and absf(c.position.x - s.position.x) < 20 and c.position.y > s.position.y - 10 and c.position.y < s.position.y + 50:
						what += " %s%s@%s" % [c.get_class(), ("/" + str(c.get("k"))) if c.get("k") != null else "", c.position]
				var tp := Vector2i((s.position / 16.0).floor())
				var col := ""
				for yy in range(tp.y - 1, tp.y + 4): col += str(dg.kind[yy * 72 + tp.x])
				fails.append("%s key %d at %s (stopped %.0f px short) column %s |%s" % [main.dungeon_specs[di][0], si, s.position, pl.global_position.distance_to(s.global_position), col, what])
			si += 1; phase = 1; t = 0
