extends Node
## every weapon strikes, does its art and an execution frame; every boss leaves his arms
var main: Node
var t := 0.0
var i := -1
var e: Node
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp; Game.fury = 100.0
	if t < 2.5: return
	if t > 2.5 + (i + 1) * 0.45:
		i += 1
		if i >= Game.WORDER.size():
			for b in ["butcher", "mirewitch", "hollowking", "demon", "regent", "sylvaine", "ozymar", "halvard", "colossus", "champion"]: print(b, " -> ", Game.spoils(b))
			print("BITE OK ", Game.WORDER.size()); get_tree().quit(); return
		var id: String = Game.WORDER[i]
		if not Game.WEAPONS[id].has("boss") and not id in Game.weapons: Game.weapons.append(id)
		Game.weapon = id
		if e == null or not is_instance_valid(e) or e.dead:
			e = preload("res://scripts/enemy.gd").new(); e.setup("thug", main.player.global_position + Vector2(20, 0), "town", 9); main.ents.add_child(e); e.hp = 90000.0; e.mhp = 90000.0
		e.global_position = main.player.global_position + Vector2(20, 0)
		main.player.face = Vector2.RIGHT
		main.player.heavy = i % 2 == 0; main.player.swing_len = 0.4; main.player.swing = 0.4; main.player.combo = i % 3
		for r in 4: main.player._strike()
		if i % 3 == 0: main.player.swing = 0.0; main.player._try_art(main.hud)
