extends Node
var main: Node
var t := 0.0
var es: Array = []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	if t < 2.0: return
	if es.is_empty():
		var ks: Array = (OS.get_environment("KS").split(",") as Array) if OS.get_environment("KS") != "" else ["wolf", "boar", "bear", "polarbear", "spider", "wraith", "banshee", "fiend", "inquisitor"]
		for i in ks.size():
			var e := preload("res://scripts/enemy.gd").new()
			var p: Vector2 = main.player.global_position + Vector2(-128 + i * (256.0 / ks.size()), -20 + (i % 2) * 48)
			e.setup(ks[i], p, "forest", 1)
			main.ents.add_child(e)
			e.global_position = p
			e.aggro = false
			e.aggro_r = 0.0
			es.append(e)
	if t > 3.5:
		get_viewport().get_texture().get_image().save_png("/tmp/foes8.png")
		get_tree().quit()
