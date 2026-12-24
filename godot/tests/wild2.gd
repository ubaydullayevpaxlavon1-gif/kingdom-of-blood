extends Node
## Walks the wild lands' machinery: chart, seals, gates, dungeons, the wanderer's list.
var main
var t := 0.0
var st := 0
var n := 0
var ks := []
func _process(dt):
	t += dt
	Game.hp = Game.mhp
	match st:
		0:
			if t < 2.0: return
			Game.flags["prologue"] = 3
			for I in main.ocean.all: Game.flags["seen_" + I.k] = true
			main.player.global_position = main.villages.town.c; st = 1; t = 0
		1:
			if t < 3.0: return
			main.hud.map_open = true; main.hud.wmap.open(); main.hud.wmap.zoom = 0.3; main.hud.wmap.center = main.ocean.OPEN.get_center(); st = 2; t = 0
		2:
			if t < 1.5: return
			get_viewport().get_texture().get_image().save_png("/tmp/hx/map.png"); main.hud.wmap.close()
			ks = main.Wild.D.keys(); st = 3; t = 0
		3:
			if n >= ks.size(): print("DONE"); get_tree().quit(); return
			var k: String = ks[n]; var far = main.ocean.far
			main.player.global_position = far.seals[k][0].position + Vector2(0, 18)
			if t < 1.2: return
			var a: Array = far._near()
			for i in far.seals[k].size(): far._touch(k, i)
			main.player.global_position = far.gates[k].position + far.gate_off(k) + Vector2(0, 14); st = 4; t = 0
			print(k, " near ", a, " open ", far.opened(k), " piers ", main.ocean.piers.filter(func(P): return P.isle == k).size())
		4:
			if t < 1.0: return
			var far = main.ocean.far
			print("   gate ", far._near(), " prompt pos ok ", main.ocean.dry(main.player.global_position))
			if n % 5 == 0: far.interact(); st = 5; t = 0
			else: n += 1; st = 3; t = 0
		5:
			if t < 4.0: return
			print("   in dungeon ", main.mine != null)
			if main.mine: get_viewport().get_texture().get_image().save_png("/tmp/hx/d%d.png" % n); main.leave_mine() if main.has_method("leave_mine") else print("no leave")
			n += 1; st = 6; t = 0
		6:
			if t > 3.0: st = 3; t = 0
