extends Node
var main
func w(t): await get_tree().create_timer(t).timeout
func shot(s): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/wt_%s.png" % s)
func _ready():
	await w(4.0); await shot("0"); print("fire lit ", main.fires["v_town"].lit)
	main.wander._rise(2); main.wander.open(); await w(0.6); main.wander.tab = 5; await w(0.3); await shot("1"); main.wander._shut()
	main.hud.map_open = true; await w(1.0); await shot("2"); get_tree().quit()
