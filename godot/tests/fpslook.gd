extends Node
var main
var t := 0.0
var n := 0
func _process(d):
	t += d
	Game.tod = 0.5 if n < 2 else 0.9
	if n == 0: Game.fury = 60; Game.exec_g = 45; Game.hp = 72
	if n == 1: main.player.crouch = true
	if t > [5.0, 1.5, 3.0][n]:
		get_viewport().get_texture().get_image().save_png("/tmp/%s_%d.png" % [OS.get_environment("OUT"), n]); t = 0; n += 1
		if n == 3: get_tree().quit()
