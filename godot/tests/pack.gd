extends Node
var main: Node
var t := 0.0
var st := 0
func shot(n): get_viewport().get_texture().get_image().save_png("/tmp/pk_%s.png" % n)
func _ready() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func _process(dt: float) -> void:
	t += dt
	if st == 0 and t > 3.0:
		st = 1; t = 0.0
		for k in ["greatsword", "axe", "spear", "bow", "crossbow", "k_snow", "k_japan", "k_forest", "morningstar"]: Game.weapons.append(k)
		for b in ["butcher", "demon", "halvard", "mirewitch"]: Game.spoils(b)
		Game.weapon = "sword"; Game.gold = 241310; Game.lv = 43; Game.wlv["sword"] = 3
		for k in ["fish", "ember", "stoneskin", "soul_s", "soul_l", "blood_crystal", "bone", "cloth", "iron", "silver", "crystal", "ashen", "bell", "journal", "ring_life", "ring_fury", "ring_viper", "ring_wind"]: Game.add_item(k, 3)
		Game.rings = ["ring_fury", "ring_viper"]
		main.hud.inv_ui.open()
	var p = main.hud.inv_ui.pack
	if st == 1 and t > 1.0: shot("a"); st = 2; t = 0.0; p.sel = p.list.find("b_demon"); p.use("b_demon"); p._scroll()
	elif st == 2 and t > 1.0: shot("b"); st = 3; t = 0.0; p.sel = p.list.find("k_town2"); p._scroll(); Game.weapon = "b_mirewitch"
	elif st == 3 and t > 3.0: shot("c"); st = 4; t = 0.0; p.turn(2); Game.weapon = "bow"
	elif st == 4 and t > 0.6: shot("d"); st = 5; t = 0.0; p.turn(5)
	elif st == 5 and t > 0.6: shot("e"); st = 6; t = 0.0; p.turn(1); p.over = "eq_mail"
	elif st == 6 and t > 0.6: shot("f"); st = 7; t = 0.0; p.close()
	elif st == 7 and t > 1.0: shot("g"); get_tree().quit()
