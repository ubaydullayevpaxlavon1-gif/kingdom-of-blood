extends Node
## Sails each ship in a straight line at the real camera zoom and saves what the player sees (for tracking Kael against the hull).
var main: Node
var t := 0.0
var k := -1
var n := 0
var T0 := 0.0
const RUNS := [["carrack", 0.0], ["carrack", PI * 0.75], ["sloop", 0.0], ["sloop", PI * 0.75], ["carrack", PI / 2], ["carrack", -PI / 2]]
func _process(dt: float) -> void:
	t += dt
	if t < 1.0: return
	Game.flags["prologue"] = 3; Game.tod = 0.42; main.wx_state = "clear"; main.wx_t = 999.0
	var S = main.ocean; var pl = main.player
	S.life.ev_t = 999.0; S.life.school_t = 99.0
	main.hud.visible = false
	if k < 0 or n >= 24:
		k += 1; n = 0; T0 = t
		if k >= RUNS.size(): get_tree().quit(); return
		if pl.sailing: pl.sailing.take_helm(false); pl.sailing.global_position += Vector2(5000, 0); pl.sailing = null
		var s = S.ships.filter(func(q): return q.kind == RUNS[k][0])[0]
		s.global_position = Vector2(41000, 47600); s.head = RUNS[k][1]; S.board(s, true)
	var f := Vector2.from_angle(RUNS[k][1])
	for a in [["right", f.x], ["left", -f.x], ["down", f.y], ["up", -f.y]]:
		if a[1] > 0.1: Input.action_press(a[0], a[1])
		else: Input.action_release(a[0])
	if k >= 4: pl.sailing.wind = 1.0; Input.action_press("dodge")
	if t - T0 > (2.0 if k < 4 else 5.0):
		get_viewport().get_texture().get_image().save_png("/tmp/mv_%d_%02d.png" % [k, n]); n += 1
