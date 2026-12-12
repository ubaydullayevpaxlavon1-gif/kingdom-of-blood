extends Node
## What the player actually sees: vsync ON (60 cap), walking around town, then walking through a dungeon.
## Reports average fps, how many frames missed 60, and the worst stutter. Writes res://diag7.txt.
var main: Node
var t := 0.0
var ph := 0
var frames := 0
var slow := 0
var worst := 0.0
var out := PackedStringArray()
func _ready() -> void:
	process_priority = -10
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
func _walk() -> void:
	var dirs := ["right", "down", "left", "up"]
	for d in dirs: Input.action_release(d)
	Input.action_press(dirs[int(t / 1.5) % 4])
func _seg(label: String) -> void:
	out.append("%-22s fps %5.1f   frames over 17ms: %4.1f%%   worst %5.1f ms" % [label, frames / t, 100.0 * slow / maxf(1, frames), worst * 1000.0])
	print(out[-1])
	t = 0; frames = 0; slow = 0; worst = 0
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	if ph in [1, 3]:
		frames += 1
		if dt > 0.0175: slow += 1
		worst = maxf(worst, dt)
		_walk()
	match ph:
		0:
			if t > 10.0: t = 0; frames = 0; ph = 1
		1:
			if t > 25.0:
				_seg("overworld walking")
				for d in ["right", "down", "left", "up"]: Input.action_release(d)
				for d in main.doors:
					if d.spec[2] == "crypt":
						main.enter_dungeon(d.spec); break
				ph = 2
		2:
			if t > 4.0: t = 0; frames = 0; ph = 3
		3:
			if t > 25.0:
				_seg("dungeon walking")
				for d in ["right", "down", "left", "up"]: Input.action_release(d)
				var f := FileAccess.open("res://diag7.txt", FileAccess.WRITE)
				f.store_string("\n".join(out))
				f.close()
				get_tree().quit()
