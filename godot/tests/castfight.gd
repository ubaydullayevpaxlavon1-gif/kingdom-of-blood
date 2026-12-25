extends Node
## knights of several kingdoms against bandits, thugs, wreckers: a strip of moments
var main: Node
var t := 0.0
var n := 0
var st := 0
var P := Vector2.ZERO
func _ready() -> void: process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	main.hud.visible = false
	main.player.hp = 9999.0
	if t < 2.0: return
	if st == 0:
		st = 1
		P = main.villages["town"].c + Vector2(4, 72)
		main.player.global_position = P
	elif st == 1 and t > 4.0:
		st = 2
		for v in get_tree().get_nodes_in_group("npc_t"): if v.get("cast_n") != null: v.visible = v.is_in_group("companion"); v.process_mode = Node.PROCESS_MODE_DISABLED
		var Z := ["town", "forest", "desert", "snow", "japan", "capital"]
		var F := ["bandit", "thug", "rogue", "pirate", "drowned", "bandit"]
		for i in 6:
			var q := P + Vector2(-150 + (i % 3) * 120, -40 + (i / 3) * 80)
			var k = preload("res://scripts/knight.gd").new()
			k.setup_knight(Z[i], 3, q, i); main.ents.add_child(k); k.mhp = 900.0; k.hp = 900.0
			var e = preload("res://scripts/enemy.gd").new()
			e.setup(F[i], q + Vector2(44, 4), "town", 3); main.ents.add_child(e); e.hp = 400.0; e.aggro = true
			k.foe = e; k.state = "fight"
	elif st == 2 and t > 5.0:
		if n < 12 and t > 5.0 + n * 0.16:
			get_viewport().get_texture().get_image().get_region(Rect2i(40, 40, 400, 190)).save_png("/tmp/cf_%d.png" % n)
			n += 1
		if n >= 12: get_tree().quit()
