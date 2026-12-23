extends Node
var main: Node
var t := 0.0
var i := -1
var T0 := 0.0
var K := ["carrack", "sloop"]
func _ready(): process_priority = 1000
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	Game.flags["prologue"] = 3; Game.tod = 0.42; main.wx_state = "clear"; main.wx_t = 999.0
	var S = main.ocean; var pl = main.player
	S.life.ev_t = 999.0; S.life.school_t = 99.0
	main.hud.visible = false
	if i < 0 or t - T0 > 0.4:
		if i >= 0: get_viewport().get_texture().get_image().get_region(Rect2i(110, 0, 260, 250)).save_png("/tmp/hm_%02d.png" % i)
		i += 1; T0 = t
		if i >= 16: get_tree().quit(); return
		if i % 8 == 0:
			if pl.sailing: pl.sailing.take_helm(false); pl.sailing.global_position += Vector2(3000, 0); pl.sailing = null
			var s = S.ships.filter(func(s): return s.kind == K[i / 8])[0]
			s.global_position = Vector2(41000, 47600); S.board(s, true)
	var s = pl.sailing
	s.head = (i % 8) * PI / 4.0; s.spd = 0.0; s.global_position = Vector2(41000, 47600); pl.global_position = s.global_position
	var c: Camera2D = pl.get_node("Cam"); c.zoom = Vector2(1, 1); c.offset = Vector2.ZERO; c.reset_smoothing(); main.look = Vector2.ZERO
