extends Node
## Screenshots around Stormhold: approach, gate, courtyard, keep, burg; plus a walk check through the gate.
var main: Node
var t := 0.0
var i := 0
var shots := []
var P := [Vector2(369, 1080), Vector2(369, 900), Vector2(369, 640), Vector2(369, 500), Vector2(200, 1150), Vector2(369, 1300), Vector2(60, 470), Vector2(680, 1000), Vector2(369, 300)]
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.5
	if t < 2.0: return
	if not main.villages.town.has("castle"):
		print("NO CASTLE"); get_tree().quit(); return
	var tl: Vector2 = main.villages.town.castle
	if i == 0 and t < 2.05:
		print("castle at ", tl, " village ", main.villages.town.c, " royals ", main.royals.size())
		var cs = main.castle
		print("castle node ", cs, " vis ", cs.visible if cs else null, " inside tree ", cs.is_inside_tree() if cs else null, " pm ", cs.process_mode if cs else null)
		if cs:
			for ch in cs.get_children():
				print("  ", ch, " ", ch.get("texture"), " vis ", ch.visible, " gp ", ch.global_position)
	if i < P.size():
		if t < 2.05:
			main.player.global_position = tl + P[i]
		if t > 3.4:
			shots.append(get_viewport().get_texture().get_image())
			i += 1; t = 1.99
	elif i == P.size():
		# walk north through the gate into the yard: must not get stuck
		if t < 2.05:
			main.player.global_position = tl + Vector2(369, 940)
		Input.action_press("up")
		if t > 6.5:
			Input.action_release("up")
			var y: float = main.player.global_position.y - tl.y
			print("walk end y=", y, " (", "PASS" if y < 720 else "FAIL", ")")
			i += 1
	else:
		var out := Image.create(480 * 3, 270 * 3, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
		out.save_png("/tmp/castle.png")
		get_tree().quit()
