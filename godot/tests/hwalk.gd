extends Node
## Kael walks up to houses from outside the gate, goes in with E, climbs the stairs, walks out again.
var main
var t := 0.0
var st := 0
var i := 0
var hs := []
var base := {}
func _key(d: bool) -> void:
	var e := InputEventKey.new(); e.physical_keycode = KEY_E; e.keycode = KEY_E; e.pressed = d; Input.parse_input_event(e)
func _hold(a): 
	for k in ["up", "down", "left", "right"]:
		if k == a: Input.action_press(k)
		else: Input.action_release(k)
func _process(dt):
	t += dt
	main.wx_state = "clear"; main.wx_t = 999.0
	Game.hp = Game.mhp
	var pl = main.player
	if st == 0:
		if t < 2: return
		Game.flags["prologue"] = 3; Game.tod = 0.9
		base = JSON.parse_string(FileAccess.get_file_as_string("/tmp/hx/base.json"))
		var mv := 0
		var names := {}
		for p in main.pois: names[p[1] + str(Vector2i(p[0]))] = 1
		for p in base.pois:
			if not names.has(p[0] + str(Vector2i(p[1], p[2]))): mv += 1; if mv < 9: print("MOVED ", p)
		print("pois ", main.pois.size(), " moved ", mv)
		var bad := 0
		for f in main.fire_spots:
			for sp in main.specs:
				if sp[0] == "p" and sp[1] == "house" and absf(sp[2].x - f[2].x) < 70 and f[2].y < sp[2].y + 4 and f[2].y > sp[2].y - 90: bad += 1
		print("fires under a roof ", bad)
		for k in ["brick", "wood", "chapel", "farm"]:
			for sp in main.specs:
				if sp[0] == "p" and sp[1] == "house" and sp[5].get("hk", "") == k and sp[5].has("yard"): hs.append(sp); break
		for k in ["thatch", "slate", "redroof", "brick_s", "wood_s", "chapel_s"]:
			for sp in main.specs:
				if sp[0] == "p" and sp[1] == "house" and sp[5].get("hk", "") == k: hs.append(sp); break
		st = 1; return
	if i >= hs.size(): get_tree().quit(); return
	var sp = hs[i]
	var d: Dictionary = preload("res://scripts/props.gd").house_db()[sp[5].hk]
	var dx: float = sp[2].x + float(d.d) - int(d.w) / 2
	match st:
		1:
			for e in get_tree().get_nodes_in_group("enemy"): e.queue_free()
			pl.global_position = Vector2(dx, sp[2].y + (130 if sp[5].has("yard") else 60)); st = 2; t = 0
		2:
			if t > 1.5: _hold("up")
			if main.hud.prompt_txt == "Enter" or t > 7:
				_hold(""); print(sp[5].hk, " prompt '", main.hud.prompt_txt, "' at dy ", pl.global_position.y - sp[2].y, " dx ", pl.global_position.x - dx, " nodes ", get_tree().get_node_count())
				if i < 4: get_viewport().get_texture().get_image().save_png("/tmp/hw_%d.png" % i)
				_key(true); st = 3; t = 0
		3:
			if t > 0.1: _key(false)
			if main.inside and t > 2.0:
				st = 4; t = 0; _hold("down")
			elif t > 6: print("NOT IN"); st = 5; t = 0
		4:
			if main.inside == null: _hold(""); print("  out ", t); st = 5; t = 0
			elif t > 6: print("  STUCK in ", sp[5].hk, pl.global_position - main.inside.global_position); main._leave_house(); st = 5; t = 0
		5:
			_hold("")
			if t > 2.0: i += 1; st = 1; t = 0
