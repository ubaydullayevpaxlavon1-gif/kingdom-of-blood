extends Node
var main: Node
var t := 0.0
var spots := []
var i := 0
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.45
	if spots.is_empty():
		var W: int = main.MW
		for z in ["town", "forest", "high"]:
			var c: Vector2i = main.zone_center(z)
			var found := 0
			for ty in range(c.y - 40, c.y + 40):
				for tx in range(c.x - 50, c.x + 50):
					var k := ty * W + tx
					if found < 2 and main.elev[k] > main.elev[k - W] and main.face[k] == 0 and main.face[k - W] == 0 and main.elev[k] == main.elev[k - 3] and main.elev[k] == main.elev[k + 3] and main.elev[k-W] == main.elev[k-W-3]:
						var ok := true
						for s in spots:
							if s.distance_to(Vector2(tx, ty) * 16) < 400: ok = false
						if ok:
							spots.append(Vector2(tx * 16 + 8, ty * 16 + 30)); found += 1
		print("spots ", spots.size())
		t = 0
	if t > 1.5:
		if i > 0:
			get_viewport().get_texture().get_image().save_png("/tmp/rim_%d.png" % (i - 1))
		if i >= spots.size():
			get_tree().quit(); return
		main.player.global_position = spots[i]
		i += 1; t = 0
