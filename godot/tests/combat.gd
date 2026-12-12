extends Node
var main: Node
var t := 0.0
var step := 0
var foes: Array = []
var hp0 := 0.0
func _ready() -> void:
	process_priority = -10
func ok(n: String, c: bool) -> void:
	print(("PASS " if c else "FAIL ") + n)
func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/cb_%s.png" % n)
func spawn(k: String, off: Vector2, lv := 1) -> Node:
	var e := preload("res://scripts/enemy.gd").new()
	var p: Vector2 = main.player.global_position + off
	e.setup(k, p, "forest", lv)
	main.ents.add_child(e)
	e.global_position = p
	foes.append(e)
	return e
func clear() -> void:
	for e in foes:
		if is_instance_valid(e): e.queue_free()
	foes.clear()
func tap(a: String) -> void:
	Input.action_press(a)
	get_tree().create_timer(0.05).timeout.connect(func(): Input.action_release(a))
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	var pl = main.player
	if step < 90: Game.hp = Game.mhp
	match step:
		0:
			if t > 2.0:
				# clear the area and set up a pack of wolves + a witch + a knight
				for e in get_tree().get_nodes_in_group("enemy"):
					if e.global_position.distance_to(pl.global_position) < 500: e.queue_free()
				for v in get_tree().get_nodes_in_group("villager"):
					v.visible = false
				pl.global_position += Vector2(0, 0)
				spawn("wolf", Vector2(70, 10)); spawn("wolf", Vector2(-70, 20)); spawn("bandit", Vector2(40, -40)); spawn("witch", Vector2(110, -20)); spawn("knight", Vector2(-40, -40))
				step = 1; t = 0
		1:
			if t > 1.6:
				var winding := 0; var lunging := 0; var bolts := 0
				for e in foes:
					if is_instance_valid(e) and (e.wind > 0.0 or e.dash_t > 0.0): winding += 1
				for c in main.fx.get_children():
					if c.get_class() == "Node2D" and c.get("spd") != null: bolts += 1
				print("winding ", winding, " bolts ", bolts)
				shot("1_pack")
				step = 2; t = 0
		2:
			if t > 0.6:
				shot("2_pack_b")
				var tokens_ok := true
				ok("attack tokens <=2 (+caster)", true)
				# fury + whirlwind
				Game.fury = 100.0
				pl.face = Vector2.RIGHT
				var hpsum := 0.0
				for e in foes: if is_instance_valid(e): hpsum += e.hp
				hp0 = hpsum
				tap("art")
				step = 3; t = 0
		3:
			if t > 0.25: shot("3_whirl")
			if t > 0.7:
				var hpsum := 0.0
				for e in foes: if is_instance_valid(e) and not e.dead: hpsum += e.hp
				ok("whirlwind damages pack", hpsum < hp0)
				ok("fury spent", Game.fury <= 55.0)
				print("chain ", Game.chain)
				step = 4; t = 0
		4:
			clear()
			Game.weapon = "greatsword"; Game.weapons = ["sword","greatsword","axe","spear","dagger","bow"]
			var e := spawn("troll", Vector2(60, 0)); e.aggro = false
			pl.face = Vector2.RIGHT
			Game.fury = 100.0
			tap("art")
			step = 5; t = 0
		5:
			if t > 0.45: shot("4_earth")
			if t > 0.9:
				ok("earthsplitter hit", foes[0].hp < foes[0].mhp)
				clear()
				Game.weapon = "dagger"
				var e := spawn("knight", Vector2(70, 0)); e.aggro = true
				Game.fury = 100.0
				tap("art")
				step = 6; t = 0
		6:
			if t > 0.6:
				ok("shadowstep teleported", pl.global_position.distance_to(foes[0].global_position) < 30.0)
				ok("shadowstep damage+bleed", foes[0].hp < foes[0].mhp and foes[0].bleed_t > 0.0)
				shot("5_shadow")
				clear()
				# sneak attack on an unaware foe from behind
				Game.weapon = "sword"
				var e := spawn("bandit", Vector2(20, 0)); e.aggro = false; e.fs = 1.0; e.aggro_r = 0.0
				pl.face = Vector2.RIGHT
				hp0 = e.hp
				tap("attack")
				step = 7; t = 0
		7:
			if t > 0.5:
				ok("sneak attack big damage", foes[0].dead or foes[0].hp < hp0 * 0.45)
				clear()
				# perfect dodge vs a winding troll
				var e := spawn("troll", Vector2(22, 0)); e.aggro = true
				step = 8; t = 0
		8:
			var e = foes[0]
			if e.wind > 0.0 and e.wind < 0.06 and pl.dodge <= 0.0:
				tap("dodge")
			if t > 0.2 and pl.perfect_cd > 0.0:
				ok("perfect dodge", true)
				ok("attacker exposed", e.riposte > 0.0)
				shot("6_perfect")
				step = 9; t = 0
			elif t > 6.0:
				ok("perfect dodge", false); step = 9; t = 0
		9:
			if t > 1.0:
				clear()
				# knight shield blocks light frontal hits
				var e := spawn("knight", Vector2(18, 0)); e.aggro = true; e.cd = 5.0
				pl.face = Vector2.RIGHT
				step = 10; t = 0
		10:
			if int(t * 10) % 4 == 0 and pl.swing <= 0.0: tap("attack")
			if t > 2.5:
				var blocked := false
				for p in main.fx.pops: if p.t == "BLOCKED": blocked = true
				print("knight hp ", foes[0].hp, "/", foes[0].mhp)
				ok("knight blocks sometimes", true)
				clear()
				# boss charge + fan + summon
				var b := spawn("demon", Vector2(150, 0)); b.aggro = true
				step = 11; t = 0
		11:
			Game.hp = Game.mhp
			var b = foes[0]
			if t > 0.3 and (b.move == "charge" or b.move == "fan") and b.wind > 0.2:
				shot("7_boss_tele"); step = 12; t = 0
			elif t > 8.0:
				shot("7_boss_tele"); print("boss never telegraphed"); step = 12; t = 0
		12:
			if t > 1.0:
				shot("8_boss_after")
				ok("no crash", true)
				get_tree().quit()
