extends Node
var main: Node
func _ready():
	await get_tree().create_timer(2.0).timeout
	main.mini_img.save_png("/tmp/m2/mini.png")
	var b := Image.create_from_data(main.MW, main.MH, false, Image.FORMAT_L8, main.blocked); b.save_png("/tmp/m2/blk.png")
	var m := Image.create_from_data(main.MW, main.MH, false, Image.FORMAT_L8, main.mat); m.save_png("/tmp/m2/mat.png")
	var f := Image.create_from_data(main.MW, main.MH, false, Image.FORMAT_L8, main.face); f.save_png("/tmp/m2/face.png")
	print("POIS ", main.pois.size(), " MW ", main.MW, " ", main.MH)
	var c := {}
	for p in main.pois: c[p[2]] = c.get(p[2], 0) + 1
	print(c)
	print("fires ", main.fire_spots.size(), " kindof disc ", Game.discovered.size(), " lv ", main.ZLV)
	var J = main.ocean.far.L.hrim
	main.ocean.use(J)
	Image.create_from_data(J.w, J.h, false, Image.FORMAT_L8, J.mat).save_png("/tmp/m2/hmat.png")
	Image.create_from_data(J.w, J.h, false, Image.FORMAT_L8, J.blk).save_png("/tmp/m2/hblk.png")
	print("vill ", main.villages.keys(), " castle ", main.villages.town.castle, " town ", main.villages.town.c, " forest ", main.villages.forest.c)
	Game.flags["prologue"] = 3
	main.hud.visible = false
	var P := {"town": Vector2(9480, 1050), "forest": Vector2(31432, 900), "fw": Vector2(30300, 700), "fe": Vector2(32700, 700), "hrim": Vector2(26136, -9100), "keep": main.villages.town.castle + Vector2(369, 470)}
	for k in P:
		main.player.global_position = P[k]
		for i in 100:
			var cam: Camera2D = main.player.get_node("Cam"); cam.zoom = Vector2(0.5, 0.5)
			Game.tod = 0.45; main.wx_state = "clear"; Game.hp = 9999; main.cull_t = 0.0
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/m2/v_%s.png" % k)
	get_tree().quit()
