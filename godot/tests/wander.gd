extends Node
var main
var W
var n := 0
func shot(s := ""):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/wd_%02d%s.png" % [n, s]); n += 1
func w(t): await get_tree().create_timer(t).timeout
func _ready():
	await w(3.0)
	W = main.wander
	print("fires lit ", Game.lit.size(), " lv ", Game.lv, " hp ", Game.mhp, " quest ", Game.quest_text())
	await shot("start")
	W.open()
	for i in 6:
		W.tab = i; W.sel = 1; W.top = 0
		await w(0.5); await shot("tab%d" % i)
	# every row runs once (not the travels)
	for tab in [1, 3, 4]:
		W.tab = tab
		for r in W.rows(): r[2].call(); if r.size() > 3: r[3].call()
	for k in ["god", "ghost", "swift", "wrath", "stop", "breath", "rage"]: Game.flags["w"][k] = false
	Game.set_level(20); Game.tod = 0.4; W._sky("clear")
	W._shut()
	# travel everywhere
	W.tab = 0
	var i := 0
	for r in W._places().slice(-2):
		r[2].call()
		await w(1.4)
		var p: Vector2 = main.player.global_position
		var ok: bool = main.ocean.dry(p) or main.player.sailing != null
		if not ok or i in [3, 12, 16, 19, 22]:
			print(r[0], " -> ", p, " dry ", main.ocean.dry(p), " sailing ", main.player.sailing != null, " zone ", main.zone)
			if i in [3, 12, 16, 19, 22]: await w(0.8); await shot("place")
		i += 1
	print("places ", i)
	W.go(main.villages["town"].c + Vector2(0, 60)); await w(1.5)
	W._pal(); W._pal(); W._pal(); W._pal()
	W._foes(["wolf"], 5); await w(2.0); await shot("wolves")
	W._foes(["butcher"], 1); await w(1.5); await shot("boss")
	W._clear(); await w(0.5)
	W._pals_home()
	W.go(main.villages["town"].c + Vector2(0, 60)); await w(1.5)
	# the law
	var P = main.player
	for f in get_tree().get_nodes_in_group("npc_t"):
		if not f.kid and f.npc_name == "" and not f.is_in_group("knight") and f.global_position.distance_to(P.global_position) < 200.0:
			P.global_position = f.global_position + Vector2(10, 4); print("victim ", f.global_position); break
	for k in 3: print("hit ", W.hit_folk(P.global_position, 30.0, Vector2.ZERO, 0.0, 16.0), " stars ", W.stars); await w(0.4)
	await shot("crime")
	W._rise(4)
	for k in 10:
		await w(1.0)
		if k < 9: Game.hp = maxf(Game.hp, 120)
		print("stars ", W.stars, " hunters ", W.hunters.size(), " hunting ", W.hunters.filter(func(h): return is_instance_valid(h) and h.foe == P).size(), " hp ", int(Game.hp))
		if k in [4, 8]: await shot("hunt")
	W.lost_t = 0
	W.go(Vector2(30000, 9000)); await w(2.0)
	print("after travel stars ", W.stars)
	W._rise(2); Game.hp = 1; Game.gold = 1000
	await w(12.0); print("dead ", P.dead, " hp ", Game.hp, " hunters ", W.hunters.size())
	if not P.dead: Game.hp = 1; P.take_hit(50, P.global_position + Vector2(5, 0), null, true)
	await w(1.0); await shot("dead")
	await w(3.0); main.respawn(); await w(2.0)
	print("alive ", not P.dead, " gold ", Game.gold, " stars ", W.stars, " at ", P.global_position)
	W._ship_here("carrack"); await w(1.0)
	main.hud.map_open = true; await w(0.8); await shot("map")
	print("DONE save ", FileAccess.file_exists(Game.SAVE_W))
	get_tree().quit()
