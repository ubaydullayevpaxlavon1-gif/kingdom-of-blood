extends Node
## Gear test: merchant shop, world chest, weapon switching, bow arrows, footsteps, night hunters.
var main: Node
var step := 0
var t := 0.0

func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS

func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/gx_%s.png" % n)
	print("SHOT ", n)

func ok(name: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL "), name)

func tap(a: String) -> void:
	Input.action_press(a)
	get_tree().create_timer(0.05).timeout.connect(func(): Input.action_release(a))

func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	var hud = main.hud
	match step:
		0:
			Game.tod = 0.45
			if t > 2.5:
				print("merchants ", main.merchants.size(), " chests ", main.wchests.size())
				ok("merchants placed", main.merchants.size() >= 4)
				ok("chests placed", main.wchests.size() >= 30)
				pl.global_position = main.merchants[0].global_position + Vector2(0, 16)
				step = 1; t = 0
		1:
			if t > 0.8:
				shot("01_merchant"); ok("trade prompt", hud.prompt_txt == "Trade")
				Game.gold = 5000
				tap("interact"); step = 2; t = 0
		2:
			if t > 0.6:
				ok("shop open", hud.menu == "shop")
				hud.menu_sel = hud.shop_items.find("axe")
				tap("confirm"); step = 3; t = 0
		3:
			if t > 0.5:
				ok("axe bought", "axe" in Game.weapons and Game.weapon == "axe" and Game.gold == 4300)
				shot("02_shop"); tap("pause"); step = 4; t = 0
		4:
			if t > 0.5:
				ok("shop closed", hud.menu == "")
				var c: Node = null
				for w in main.wchests:
					if w.reward == "bow": c = w
				pl.global_position = c.global_position + Vector2(0, 14)
				step = 5; t = 0
		5:
			if t > 1.0:
				shot("03_chest"); ok("chest prompt", hud.prompt_txt == "Open chest")
				tap("interact"); step = 6; t = 0
		6:
			if t > 1.5:
				ok("bow found", "bow" in Game.weapons); shot("04_chest_open")
				hud.open_inv(); step = 7; t = 0
		7:
			if t > 0.5:
				hud.inv_ui.sel = hud.inv_ui.entries().find("bow")
				hud.inv_ui._activate("bow"); step = 8; t = 0
		8:
			if t > 0.4:
				ok("bow equipped", Game.weapon == "bow"); shot("05_inventory")
				Game.add_item("ring_fury"); Game.add_item("iron", 3); Game.add_item("ember")
				hud.inv_ui._switch(1); hud.inv_ui._activate("ring_fury")
				step = 81; t = 0
		81:
			if t > 0.4:
				ok("ring worn", "ring_fury" in Game.rings); shot("05b_rings")
				hud.inv_ui._switch(2); step = 82; t = 0
		82:
			if t > 0.4:
				shot("05c_items"); hud.inv_ui._switch(3); step = 83; t = 0
		83:
			if t > 0.4:
				shot("05d_mats"); hud.inv_ui.close(); step = 9; t = 0
		9:
			if t > 0.4:
				pl.face = Vector2.RIGHT
				tap("attack"); step = 10; t = 0
		10:
			if t > 0.17:
				shot("06_arrow")
				var n := 0
				for c in main.fx.get_children():
					if c.get("pierce") != null: n += 1
				ok("arrow flying", n > 0)
				step = 11; t = 0
		11:
			if t > 1.0:
				Game.weapon = "axe"
				tap("attack"); step = 12; t = 0
		12:
			if t > 0.2:
				shot("07_axe"); step = 13; t = 0
				ok("step kind", pl._step_kind() != "")
				print("step at chest: ", pl._step_kind())
		13:
			Game.tod = 0.02
			if t > 1.0:
				pl.global_position = main.zone_center("forest") * 16 + Vector2i(0, 0)
				step = 14; t = 0
		14:
			Game.tod = 0.02
			if t > 9.0:
				var n: int = get_tree().get_nodes_in_group("night").size()
				print("night hunters ", n); ok("night hunters spawn", n > 0)
				shot("08_night"); step = 15; t = 0
		15:
			Game.tod = 0.4
			if t > 1.0:
				ok("hunters gone at dawn", get_tree().get_nodes_in_group("night").size() == 0)
				print("DONE"); get_tree().quit()
