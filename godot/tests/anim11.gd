extends Node
## Action layer: every new hero animation in one contact sheet.
var main: Node
var t := 0.0
var n := 0
var shots := []
var states := []
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	for c in main.hud.get_children(): if c is CanvasItem: c.visible = false
	var p = main.player
	if t < 2.5: return
	var R := Vector2.RIGHT
	var D := Vector2.DOWN
	var U := Vector2.UP
	var L := Vector2.LEFT
	if states.is_empty():
		p.global_position = Vector2(main.villages["town"].c) + Vector2(150, 160)
		states = [
			[R, {"combo": 1, "swing_len": 0.2, "pr": 0.5}],
			[R, {"combo": 2, "swing_len": 0.3, "pr": 0.18}],
			[R, {"combo": 2, "swing_len": 0.3, "pr": 0.45}],
			[D, {"combo": 2, "swing_len": 0.3, "pr": 0.18}],
			[D, {"combo": 2, "swing_len": 0.3, "pr": 0.5}],
			[R, {"heavy": true, "combo": 2, "swing_len": 0.52, "pr": 0.4}],
			[R, {"heavy": true, "combo": 2, "swing_len": 0.52, "pr": 0.62}],
			[R, {"heavy": true, "combo": 2, "swing_len": 0.52, "pr": 0.72}],
			[R, {"heavy": true, "combo": 2, "swing_len": 0.52, "pr": 0.82}],
			[R, {"dash_atk": true, "combo": 1, "swing_len": 0.2, "pr": 0.5}],
			[R, {"parry_anim": 0.2}],
			[R, {"parry_ok": 0.12}],
			[R, {"block": true}],
			[D, {"block": true}],
			[R, {"twirl_t": 0.25}],
			[R, {"switch_t": 0.12}],
			[D, {"vict_t": 1.0}],
			[R, {"crouch_t": 0.2}],
			[R, {"idle_t": 7.0}],
			[D, {"idle_t": 14.0}],
			[D, {"idle_t": 20.5}],
			[R, {"dodge": 0.15}],
			[R, {"knock_t": 0.75}],
			[R, {"knock_t": 0.2}],
			[R, {"blood_strike": true, "heavy": true, "combo": 2, "swing_len": 0.46, "pr": 0.3}],
			[L, {"weapon": "axe"}],
			[D, {"drink": 0.5}],
			[L, {"riposte_fx": 0.45}],
		]
		t = 2.5
		return
	if n < states.size():
		var s: Array = states[n]
		var d: Dictionary = s[1]
		p.face = s[0]; p.swing = 0.0; p.hurt_t = 0.0; p.drink = 0.0; p.heavy = false; p.dash_atk = false; p.blood_strike = false
		p.hit_done = true
		for k in ["parry_anim", "parry_ok", "twirl_t", "switch_t", "vict_t", "crouch_t", "knock_t", "riposte_fx", "dodge"]:
			p.set(k, 0.0)
		Game.weapon = "sword"
		Input.action_release("block")
		Game.hp = Game.mhp
		for k in d:
			match k:
				"pr": p.swing = p.swing_len * (1.0 - float(d.pr))
				"block": Input.action_press("block")
				"weapon": Game.weapon = d.weapon
				_: p.set(k, d[k])
		if d.has("pr"):
			p.swing = p.swing_len * (1.0 - float(d.pr))
		if d.has("idle_t"):
			p.idle_t = d.idle_t
		p.velocity = Vector2.ZERO
		p.queue_redraw()
		if t > 2.62:
			var sp: Vector2 = p.get_global_transform_with_canvas().origin
			shots.append(get_viewport().get_texture().get_image().get_region(Rect2i(int(sp.x) - 35, int(sp.y) - 45, 70, 55)))
			n += 1; t = 2.5
	else:
		var out := Image.create(70 * 7, 55 * 4, false, shots[0].get_format())
		for k in shots.size():
			out.blit_rect(shots[k], Rect2i(0, 0, 70, 55), Vector2i(70 * (k % 7), 55 * (k / 7)))
		out.resize(out.get_width() * 3, out.get_height() * 3, Image.INTERPOLATE_NEAREST)
		out.save_png("/tmp/anim11.png")
		get_tree().quit()
