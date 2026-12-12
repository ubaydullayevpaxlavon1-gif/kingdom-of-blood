extends Node
## Ideas document: bosses, pages, crow, blood rite, impact frame, river, hazards, endings.
var main: Node
var t := 0.0
var step := 0
var shots: Array = []
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
func _snap(lbl: String) -> void:
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	shots.append(im)
	print("snap ", lbl)
func _process(dt: float) -> void:
	t += dt
	var pl = main.player
	match step:
		0:
			if t > 1.0:
				print("bosses ", main.kob_boss)
				print("spots ", main.story.spots)
				print("river ", main.story.river_c, " monastery ", main.monastery_c)
				print("dungeons ", main.dungeon_specs.filter(func(d): return d[4] in ["town", "desert"]).map(func(d): return d[1]))
				Game.flags["crow"] = true
				step = 1; t = 0
		1:
			# Sylvaine: walk into her arena -> manga card
			pl.global_position = main.kob_boss["sylvaine"][0] + Vector2(0, 100)
			Game.tod = 0.45
			if t > 1.5:
				pl.global_position = main.kob_boss["sylvaine"][0] + Vector2(0, 60)
			Game.hp = Game.mhp
			if t > 2.4 and main.hud.card_t > 0.9:
				_snap("card"); step = 2; t = 0
			if t > 8.0: _snap("nocard"); step = 2; t = 0
		2:
			Game.hp = Game.mhp
			if t > 3.0:
				# blood rite on the boss
				Input.action_press("blood")
				step = 3; t = 0
		3:
			Input.action_release("blood")
			if main.mono_t > 0.0 and shots.size() < 3:
				_snap("impact")
			if t > 1.5:
				if shots.size() < 3: _snap("after rite")
				print("hp ", Game.hp, " curse ", Game.curse)
				step = 4; t = 0
		4:
			# a page by night, with the crow guiding
			Game.tod = 0.95
			var p: Vector2 = main.story.spots[0][1]
			pl.global_position = p + Vector2(20, 10)
			if t > 2.5:
				main.story.read_page(main.story.spots[0][0])
				_snap("page")
				step = 5; t = 0
		5:
			Game.tod = 0.5
			if main.story.river_c != Vector2.INF:
				pl.global_position = main.story.river_c + Vector2(0, 60)
			if t > 3.0:
				_snap("river"); step = 6; t = 0
		6:
			pl.global_position = Vector2(main.villages["desert"].c) + Vector2(700, 500)
			Game.exposure = 10.0
			if t > 3.0:
				print("exposure ", Game.exposure, " hz ", main.story.hz_kind)
				Game.curse = 80.0
				main.story.ending_choice()
				step = 7; t = 0
		7:
			if main.hud.talking and t > 1.0: main.hud.advance()
			if t > 2.5:
				_snap("choice"); step = 8; t = 0
		8:
			if t > 0.2:
				var out := Image.create(480 * 3, 270 * 2, false, Image.FORMAT_RGB8)
				for k in mini(6, shots.size()):
					out.blit_rect(shots[k], Rect2i(0, 0, 480, 270), Vector2i(480 * (k % 3), 270 * (k / 3)))
				out.save_png("/tmp/kob7.png")
				get_tree().quit()
