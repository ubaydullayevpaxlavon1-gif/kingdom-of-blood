extends Node
var main: Node
var t := 0.0
var step := 0
var shore := Vector2.ZERO
func _ready() -> void:
	process_priority = -10
func shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("/tmp/sw_%s.png" % n)
	print("SHOT ", n)
func _process(dt: float) -> void:
	t += dt
	Game.tod = 0.42
	var pl = main.player
	match step:
		0:
			if t > 2.0:
				# find a lake tile in Greenvale next to dry land
				var c: Vector2i = main.villages["town"].t
				for r in range(10, 300):
					var found := false
					for a in 32:
						var tp := c + Vector2i(int(cos(a * TAU / 32) * r), int(sin(a * TAU / 32) * r))
						var k: int = tp.y * main.MW + tp.x
						if main.mat[k] == 17 and main.mat[k + 3] < 17 and main.face[k + 3] == 0 and main.blocked[k + 3] <= 1:
							shore = Vector2(tp + Vector2i(3, 0)) * 16 + Vector2(8, 8)
							found = true
							break
					if found: break
				print("shore ", shore)
				pl.global_position = shore
				step = 1; t = 0
		1:
			Input.action_press("left")
			if t > 1.6:
				Input.action_release("left")
				print("swimming ", pl.swimming, " st ", Game.st)
				shot("1_swim"); step = 2; t = 0
		2:
			Input.action_press("up")
			if t > 0.7:
				Input.action_release("up"); shot("2_swim_up"); step = 3; t = 0
		3:
			Game.markers = [[shore.x + 900, shore.y - 300, 0], [shore.x - 2000, shore.y + 1200, 1]]
			Game.waypoint = 0
			main.hud.mini_target = 1500.0
			if t > 1.0:
				shot("3_waypoint"); main.hud.map_open = true; step = 4; t = 0
		4:
			if t > 0.6:
				shot("4_map"); main.hud.wmap.zoom = 14.0; step = 5; t = 0
		5:
			if t > 0.4:
				shot("5_map_zoom"); main.hud.map_open = false; get_tree().quit()
