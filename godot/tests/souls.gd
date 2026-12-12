extends Node
## Souls-systems test: bonfire, level up, travel, lock-on, parry/riposte, heavy, boss fog + kill, death + bloodstain.
var main: Node
var step := 0
var t := 0.0
var en: Node = null
var log_ok := []

func _ready() -> void:
	process_priority = -10
	process_mode = Node.PROCESS_MODE_ALWAYS

func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/sx_%s.png" % n)
	print("SHOT ", n)

func ok(name: String, cond: bool) -> void:
	print(("PASS " if cond else "FAIL "), name)

func _process(dt: float) -> void:
	t += dt / maxf(0.05, Engine.time_scale)
	var pl = main.player
	var hud = main.hud
	if step < 30: Game.tod = 0.85
	match step:
		0:
			if t > 2.5:
				var b = main.fires["v_town"]
				pl.global_position = b.global_position + Vector2(0, 16)
				step = 1; t = 0
		1:
			if t > 0.8:
				shot("01_unlit"); ok("prompt shown", hud.prompt_txt != "")
				Input.action_press("interact"); step = 2; t = 0
		2:
			Input.action_release("interact")
			if t > 1.2:
				shot("02_lit"); ok("bonfire lit", Game.lit.has("v_town")); step = 3; t = 0
		3:
			if t > 2.5:
				Game.gold = 3000
				Game.hp = 20
				Input.action_press("interact"); step = 4; t = 0
		4:
			Input.action_release("interact")
			if t > 1.0:
				ok("rest heals", Game.hp == Game.mhp); ok("menu open", hud.fire != null)
				shot("03_rest_menu"); step = 5; t = 0
		5:
			Input.action_press("confirm"); step = 6; t = 0
		6:
			Input.action_release("confirm")
			if t > 0.4:
				var lv0 = Game.lv
				Input.action_press("confirm"); step = 7; t = 0
		7:
			Input.action_release("confirm")
			if t > 0.4:
				ok("level bought", Game.lv == 2 and Game.vig == 2)
				shot("04_levelup"); hud.fire_mode = "main"; hud.fire_sel = 0
				Game.lit["l_forest"] = true; main.fires["l_forest"].lit = true; main.fires["l_forest"]._apply()
				hud.fire_sel = 2; Input.action_press("confirm"); step = 8; t = 0
		8:
			Input.action_release("confirm")
			if t > 0.5:
				shot("05_travel"); hud.fire_sel = 1; Input.action_press("confirm"); step = 9; t = 0
		9:
			Input.action_release("confirm")
			if t > 1.5:
				ok("travelled", pl.global_position.distance_to(main.fires["l_forest"].global_position) < 40)
				shot("06_lair_fire")
				# spawn a test enemy in front of kael
				en = preload("res://scripts/enemy.gd").new()
				en.setup("knight", pl.global_position + Vector2(40, 0), "forest", 2)
				main.ents.add_child(en)
				step = 10; t = 0
		10:
			if t > 0.5:
				Input.action_press("lock"); step = 11; t = 0
		11:
			Input.action_release("lock")
			if t > 0.6:
				ok("locked", main.lock == en); shot("07_lock"); step = 12; t = 0
		12:
			# parry: open window, then the knight strikes
			pl.global_position = en.global_position + Vector2(-20, 0)
			pl.parry_t = 0.2
			pl.hurt_t = 0.0
			pl.dodge = 0.0
			pl.face = Vector2.RIGHT
			pl.take_hit(10, en.global_position, en)
			ok("parry staggers", en.riposte > 0.0)
			step = 13; t = 0
		13:
			if t > 0.15:
				shot("08_parry")
				Input.action_press("attack"); step = 14; t = 0
		14:
			Input.action_release("attack")
			if t > 0.5:
				shot("09_riposte"); ok("riposte hurt", en.hp < en.mhp * 0.6 or en.dead); step = 15; t = 0
		15:
			if is_instance_valid(en) and not en.dead:
				en.hp = en.mhp
			Game.st = Game.mst
			Input.action_press("heavy"); step = 16; t = 0
		16:
			Input.action_release("heavy")
			if t > 0.2 and t < 0.25: shot("10_heavy_wind")
			if t > 0.9: step = 17; t = 0
		17:
			# boss: walk into the butcher's lair
			main.lock = null
			pl.global_position = main.lairs["forest"] + Vector2(-120, 0)
			if t > 1.2: step = 18; t = 0
		18:
			var b = main.bosses["butcher"]
			ok("boss aggro", b.aggro)
			ok("fog sealed", main.fog_boss == b)
			shot("11_boss_fog")
			pl.global_position = main.lairs["forest"] + Vector2(-400, 0)
			step = 19; t = 0
		19:
			if t > 0.2:
				ok("fog holds player", pl.global_position.distance_to(main.lairs["forest"]) < 200)
				var b = main.bosses["butcher"]
				b.hp = 5
				pl.global_position = b.global_position + Vector2(-20, 0)
				pl.face = Vector2.RIGHT
				Game.st = Game.mst
				Input.action_press("attack"); step = 20; t = 0
		20:
			Input.action_release("attack")
			if t > 3.0:
				shot("12_felled"); ok("boss dead", main.bosses["butcher"].dead); step = 21; t = 0
		21:
			if t > 6.5:
				# death
				Game.gold = 777
				Game.hp = 1
				pl.hurt_t = 0
				pl.take_hit(50, pl.global_position + Vector2(10, 0), null, true)
				step = 22; t = 0
		22:
			if t > 3.6:
				shot("13_you_died"); ok("dead", pl.dead)
				Input.action_press("interact"); step = 23; t = 0
		23:
			Input.action_release("interact")
			if t > 1.5:
				ok("respawned", not pl.dead and Game.hp == Game.mhp)
				ok("stain made", not Game.stain.is_empty() and int(Game.stain.n) == 777 and Game.gold == 0)
				shot("14_respawn"); step = 24; t = 0
		24:
			pl.global_position = main.stain_node.global_position + Vector2(-30, 0)
			if t > 0.5:
				shot("15_stain"); pl.global_position = main.stain_node.global_position; step = 25; t = 0
		25:
			if t > 0.4:
				ok("souls back", Game.gold == 777 and Game.stain.is_empty())
				shot("16_retrieved")
				print("SOULS TEST DONE"); get_tree().quit()
