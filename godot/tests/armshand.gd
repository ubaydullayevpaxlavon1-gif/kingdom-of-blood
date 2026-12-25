extends Node
## Kael with one of each kind (and the lords' arms): standing, walking, every blow
var main: Node
var t := 0.0
var L := ["sword", "k_japan", "k_snow", "b_demon", "k_town2", "o_sickle", "bow", "crossbow", "b_butcher", "k_desert"]
var w := 0
var s := 0
var acc: Image
var P := Vector2.ZERO
func _ready() -> void: process_priority = 10; Engine.time_scale = 1.0
func _process(dt: float) -> void:
	t += dt
	main.hud.visible = false; Game.tod = 0.5
	var p = main.player
	if s == 0:
		if t < 2.5: return
		P = main.villages["town"].c + Vector2(4, 72); acc = Image.create(64 * 12, 60 * L.size(), false, Image.FORMAT_RGBA8); s = 1
		for q in get_tree().get_nodes_in_group("npc_t"): q.visible = false
	if w >= L.size(): acc.save_png("/tmp/ah.png"); get_tree().quit(); return
	Game.weapon = L[w]; if not L[w] in Game.weapons: Game.weapons.append(L[w])
	p.global_position = P; p.velocity = Vector2.ZERO; p.set_physics_process(false); p.idle_t = 0.0
	var c := s - 1
	# [face, moving, ph, combo, heavy, pr]
	var C := [[Vector2.RIGHT, false, 0, 0, false, -1], [Vector2.DOWN, false, 0, 0, false, -1], [Vector2.UP, true, 1, 0, false, -1], [Vector2.RIGHT, true, 2.4, 0, false, -1], [Vector2.RIGHT, false, 0, 0, false, .15], [Vector2.RIGHT, false, 0, 0, false, .55], [Vector2.RIGHT, false, 0, 1, false, .6], [Vector2.RIGHT, false, 0, 2, false, .15], [Vector2.RIGHT, false, 0, 2, false, .5], [Vector2.DOWN, false, 0, 0, false, .5], [Vector2.LEFT, false, 0, 2, true, .4], [Vector2.LEFT, false, 0, 2, true, .75]]
	var q: Array = C[c]
	p.face = q[0]; p.moving = q[1]; p.ph = q[2]; p.combo = q[3]; p.heavy = q[4]; p.swing_len = 1.0; p.swing = 1.0 - q[5] if q[5] >= 0 else 0.0
	p.queue_redraw()
	s += 1
	await RenderingServer.frame_post_draw
	var at: Vector2 = p.get_global_transform_with_canvas().origin
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGBA8)
	acc.blit_rect(im, Rect2i(int(at.x) - 32, int(at.y) - 42, 64, 60), Vector2i(c * 64, w * 60))
	if s > 12: s = 1; w += 1
