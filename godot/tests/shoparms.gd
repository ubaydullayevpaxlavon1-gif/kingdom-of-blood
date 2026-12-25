extends Node
var main: Node
var t := 0.0
var st := 0
func _process(dt: float) -> void:
	t += dt
	if st == 0 and t > 2.5: st = 1; main.player.global_position = main.villages["snow"].c + Vector2(4, 72); Game.gold = 9000; Game.spoils("halvard"); Game.weapon = "b_halvard"
	elif st == 1 and t > 4.5: st = 2; main.hud.open_shop(); main.hud.menu_sel = 1
	elif st == 2 and t > 6.0: get_viewport().get_texture().get_image().save_png("/tmp/shop.png"); get_tree().quit()
