extends Node
## every animation that really plays, counted over a day in the village and a long fight
var main: Node
var t := 0.0
var seen := {}
var st := 0
var P := Vector2.ZERO
var ks: Array = []
func _ready() -> void: process_priority = -10
func _process(dt: float) -> void:
	t += dt
	main.hud.visible = false
	main.player.hp = 9999.0
	if t < 2.0: return
	if st == 0:
		st = 1; P = main.villages["town"].c + Vector2(4, 72); main.player.global_position = P
		Engine.time_scale = 4.0
		var dead = preload("res://scripts/villager.gd").new()
		dead.setup({"role": "idler", "zone": "town"}, P + Vector2(60, 30), P); main.ents.add_child(dead); dead._die(null)
	Game.tod = 0.4 if t < 60.0 else (0.75 if t < 110.0 else 0.88)
	if st == 1 and t > 62.0:
		st = 2
		for i in 5:
			var k = preload("res://scripts/knight.gd").new()
			k.setup_knight(["town", "japan", "high", "snow", "desert"][i], 2, P + Vector2(-120 + i * 60, 40), i); main.ents.add_child(k); ks.append(k)
	if st == 2 and int(t * 0.2) != int((t - dt) * 0.2):
		var e = preload("res://scripts/enemy.gd").new()
		e.setup(["bandit", "thug", "rogue"][randi() % 3], P + Vector2(randf_range(-150, 150), 120), "town", 3); main.ents.add_child(e); e.aggro = true
	for v in main.ents.get_children():
		if v.get("cast_n") and v.cast_n != "" and v.visible: seen[("k " if v.cast_tab.has("cut1") else "f ") + v.an] = int(seen.get(("k " if v.cast_tab.has("cut1") else "f ") + v.an, 0)) + 1
	if t > 190.0 or Time.get_ticks_msec() > 100000:
		for ty in ["f", "k"]:
			var miss := []
			for a in preload("res://scripts/cast.gd").table("town_m1" if ty == "f" else "k_town"): if not seen.has(ty + " " + a): miss.append(a)
			print(ty, " missing: ", miss)
		print(t, seen)
		get_tree().quit()
