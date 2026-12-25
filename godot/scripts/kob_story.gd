extends Node2D
## Kingdom of Blood: the story layer of the ideas document.
##  - lore pages: torn diaries and night-only blood writings that tell how the curse began
##  - Mora, the blood-crow: a short-lived companion bound to Kael's blood
##  - biome hazards: thirst in the Scarlet Dunes, cold in Frostfang, losing the way in the Bloodroot fog
##  - the sound of the world: a far bell, whispers in the wind, the forest's heartbeat, one motif per biome
##  - the Blood River, and the endings chosen at the First Heart

var main: Node
var t := 0.0

# ---------------------------------------------------------------- lore pages
const PAGES := {
	"c1": ["GRAVEDIGGER'S NOTE", "Third night the well has bled. The water comes up red and warm, and the dead in the lower vault have turned their faces north. I sealed the gate. God forgive me, someone down there was singing."],
	"c2": ["SCRATCHED ON A COFFIN LID", "WE GAVE IT OUR BLOOD AND IT GAVE US BACK OUR DEAD. THE PRICE WAS THE LIVING."],
	"m1": ["BROTHER ANSELM'S DIARY", "Two men came to the gate soaked to the knee in red water: Kael's father, and the tall one with the sword. The swordsman asked for the Rite of the First Heart. We refused. He did not ask twice."],
	"m2": ["BROTHER ANSELM'S DIARY", "The Abbot says the Heart does not give life. It lends it, and the debt is paid in memory. Brother Ivo cannot remember his own mother's name. He smiles all day now."],
	"m3": ["BROTHER ANSELM'S DIARY", "They took the reliquary at moonrise. The swordsman wept as he did it: 'If I don't, he dies.' He carried Kael's father out on his back. The moon has risen red every third night since."],
	"e1": ["CARVED INTO THE BLOOD-TREE", "Sylvaine took the forest's sickness into her own veins so the trees would live. Now the trees live, and she cannot move. Do not wake her with steel."],
	"d1": ["ARCHIVE TABLET", "Ozymar's priests learned what the Heart wants: a crown to sit in. Give it a king, and it gives the king forever. The empire fell in one night. The king did not."],
	"d2": ["ARCHIVE TABLET", "Beneath the sand the throne is still warm. Whoever wears a crown near the Heart forgets he was ever anything else."],
	"s1": ["LETTER IN A FROZEN GLOVE", "Ser Halvard led three hundred of us north to stop the Blood King. The cold stopped us first. He told us to hold the line. We are holding it still."],
	"s2": ["LETTER IN A FROZEN GLOVE", "The Blood King rode at the head of his host and I saw his face. Halvard knew him. 'Corvin,' he said. 'You taught half this army to fight.'"],
	"w1": ["WRITTEN IN BLOOD", "THE TWELFTH BELL RINGS FOR THE ONE WHO RETURNS."],
	"w2": ["WRITTEN IN BLOOD", "CORVIN CARRIED HIM OUT. ONLY ONE OF THEM CAME BACK."],
	"w3": ["WRITTEN IN BLOOD", "THE REGENT CASTS NO SHADOW. HE WEARS THE OLD KING'S NAME."],
	"r1": ["THE BLOOD RIVER", "Every drop of the curse runs here, to the sea. The river remembers: Kael's father did not die in the well. He became the Heart's last keeper... and he is waiting for his son to choose."]}
const NIGHT_ONLY := ["w1", "w2", "w3"]
var spots: Array = []          # [id, world pos] for outdoor pages
var page_nodes: Array = []

func add_spot(id: String, p: Vector2) -> void:
	spots.append([id, p])

func _ready() -> void:
	add_to_group("story")
	z_index = 3
	_build_audio()

func spawn_pages() -> void:
	for s in spots:
		var pg := Page.new()
		pg.id = s[0]
		pg.story = self
		pg.position = s[1]
		main.ents.add_child(pg)
		page_nodes.append(pg)

## the catacombs under Greenvale and the city beneath the sand keep their own pages
func dungeon_pages(d: Node) -> void:
	var ids: Array = []
	if d.zone == "town":
		ids = ["c1", "c2"]
	elif d.zone == "desert":
		ids = ["d1", "d2"]
	if ids.is_empty():
		return
	var n := 0
	for i in range(d.rooms.size() - 1, -1, -1):
		if n >= ids.size():
			break
		if i == d.entry:
			continue
		var fl: Array = d._room_floor(d.rooms[i], 2)
		if fl.is_empty():
			continue
		var c: Vector2i = fl[fl.size() / 2]
		var pg := Page.new()
		pg.id = ids[n]
		pg.story = self
		pg.position = Vector2(c) * 16.0 + Vector2(8, 12)
		d.add_child(pg)
		n += 1

func read_page(id: String) -> void:
	if not PAGES.has(id):
		return
	var first := not Game.pages.has(id)
	Game.pages[id] = true
	if Game.count("journal") == 0:
		Game.add_item("journal")
	main.hud.lore(PAGES[id][0], PAGES[id][1])
	Sfx.play("kindle" if first else "ui")
	if first:
		main.hud.toast("JOURNAL  %d / %d" % [Game.pages.size(), PAGES.size()])
		main.hud.hint("journal", "KAEL'S JOURNAL", "Every page you find is copied into your journal. Press O to read them again.")
		if id == "r1":
			Game.flags["river"] = true

# ---------------------------------------------------------------- journal reader (O)
var jr_open := false
var jr_i := 0
func open_journal() -> void:
	var have: Array = []
	for k in PAGES:
		if Game.pages.has(k):
			have.append(k)
	if have.is_empty():
		main.hud.toast("THE JOURNAL IS EMPTY")
		return
	jr_open = true
	jr_i = clampi(jr_i, 0, have.size() - 1)
	Sfx.play("ui")

# ---------------------------------------------------------------- Mora, the blood-crow
var crow: Crow = null
func _crow_update() -> void:
	var want: bool = Game.flags.get("crow", false) and Game.flags.get("ending", "") == ""
	if want and crow == null and main.player:
		crow = Crow.new()
		crow.story = self
		crow.position = main.player.global_position + Vector2(-30, -60)
		main.ents.add_child(crow)
	elif not want and crow:
		crow.queue_free()
		crow = null

func meet_crow() -> void:
	if Game.flags.get("crow", false):
		return
	Game.flags["crow"] = true
	_crow_update()
	main.hud.dialogue([["Mora", "...Caw. You smell of his blood. The Butcher's. And of your own - that one is sweeter.", "crow"],
		["Kael", "A talking crow. Of course. Why not.", "hero"],
		["Mora", "I was born from the Blood Moon, and I will die with it. Until then, I follow the blood. Yours, it seems.", "crow"]])

# ---------------------------------------------------------------- hazards
var lost := 0.0                 # 0..1: how lost Kael is in the Bloodroot fog (scrambles the minimap)
var hz_kind := ""               # "thirst" | "cold" | ""
var hz_tick := 0.0
func _hazards(dt: float) -> void:
	var pl = main.player
	if pl == null or pl.dead:
		return
	var outside: bool = main.inside == null and main.mine == null
	var z: String = main.zone
	hz_kind = ""
	if outside and z == "desert":
		hz_kind = "thirst"
		var sun := clampf(1.0 - Game.night() * 1.4, 0.0, 1.0)
		var near_w := _near_water(pl.global_position)
		if near_w:
			Game.exposure = minf(100.0, Game.exposure + dt * 30.0)
		else:
			Game.exposure = maxf(0.0, Game.exposure - dt * (0.35 + 0.55 * sun) * (1.6 if main.storm_k > 0.3 else 1.0))
	elif outside and z in ["snow", "high"]:
		hz_kind = "cold"
		var warm := _near_fire(pl.global_position)
		if warm:
			Game.exposure = minf(100.0, Game.exposure + dt * 22.0)
		else:
			var bliz: float = 1.7 if main.wx_state in ["heavy", "storm"] else 1.0
			Game.exposure = maxf(0.0, Game.exposure - dt * (0.45 + 0.5 * Game.night()) * bliz * (1.3 if pl.swimming else 1.0))
	else:
		Game.exposure = minf(100.0, Game.exposure + dt * 12.0)
	if hz_kind != "" and Game.exposure <= 0.0:
		hz_tick -= dt
		Game.st = minf(Game.st, Game.mst * 0.5)
		if hz_tick <= 0.0:
			hz_tick = 1.0
			var floor_hp := Game.mhp * 0.2
			if Game.hp > floor_hp:
				Game.hp = maxf(floor_hp, Game.hp - Game.mhp * 0.02)
				main.hurt_k = maxf(main.hurt_k, 0.35)
				main.hud.toast("YOU ARE PARCHED" if hz_kind == "thirst" else "THE COLD BITES")
	if hz_kind != "" and Game.exposure < 30.0 and not Game.hints.has("hz_" + hz_kind):
		main.hud.hint("hz_" + hz_kind, "THIRST" if hz_kind == "thirst" else "COLD",
			"The sun drinks you dry. Water, wells, oases and shade refill your flask." if hz_kind == "thirst" else "Frostfang kills the careless. Warm yourself at bonfires, campfires, torches and forges.")
	# the Bloodroot fog: far from the roads and villages the way is lost
	var lt := 0.0
	if outside and z in ["forest", "swamp", "hollow"]:
		var vd: float = (main.villages[z].c as Vector2).distance_to(pl.global_position) if main.villages.has(z) else 9999.0
		lt = clampf((main.atm_k.x - 0.2) * 3.0, 0.0, 1.0) * clampf((vd - 380.0) / 300.0, 0.0, 1.0)
		if main.blood_moon:
			lt = maxf(lt, 0.7 * clampf((vd - 380.0) / 300.0, 0.0, 1.0))
	lost = lerpf(lost, lt, minf(1.0, dt * 0.6))
	if lost > 0.55 and not Game.hints.has("hz_lost"):
		main.hud.hint("hz_lost", "LOST IN THE FOG", "The Bloodroot fog swallows the paths and scrambles your map. Find a road, a fire or a village.")

func _near_water(p: Vector2) -> bool:
	var T := 16
	var tx := int(p.x / T)
	var ty := int(p.y / T)
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			var x := tx + dx
			var y := ty + dy
			if x < 0 or y < 0 or x >= main.MW or y >= main.MH:
				continue
			if main.mat[y * main.MW + x] >= 17:
				return true
	for v in main.villages.values():
		if (v.c as Vector2).distance_to(p) < 260.0:
			return true    # shade, wells and water in town
	for q in oases:
		if q.distance_to(p) < 80.0:
			return true
	return false

var oases: Array = []
func _near_fire(p: Vector2) -> bool:
	for f in get_tree().get_nodes_in_group("bonfire"):
		if f.global_position.distance_to(p) < 70.0:
			return true
	for pr in get_tree().get_nodes_in_group("prop"):
		if pr.kind in ["campfire", "torch", "forge", "brazier", "lamppost"] and pr.global_position.distance_to(p) < 55.0:
			return true
	return false

# ---------------------------------------------------------------- sound of the world
var bell: AudioStreamPlayer
var whisp: AudioStreamPlayer2D
var heart: AudioStreamPlayer
var motif: AudioStreamPlayer
var bell_t := 25.0
var whisper_t := 20.0
var heart_t := 15.0
var motif_t := 20.0
var motif_zone := ""
const MOTIF := {"town": "lute", "forest": "ney", "swamp": "ney", "desert": "duduk", "snow": "choir", "high": "choir"}

func _build_audio() -> void:
	bell = AudioStreamPlayer.new(); bell.bus = "Sfx"; add_child(bell)
	heart = AudioStreamPlayer.new(); heart.bus = "Sfx"; add_child(heart)
	whisp = AudioStreamPlayer2D.new(); whisp.bus = "Sfx"; whisp.max_distance = 600.0; add_child(whisp)
	motif = AudioStreamPlayer.new(); motif.bus = "Music"; add_child(motif)

func _sound(dt: float) -> void:
	var pl = main.player
	if pl == null:
		return
	var outside: bool = main.inside == null and main.mine == null
	var z: String = main.zone
	# a bell, tolling somewhere far off: Greenvale's chapel, more often at night and on the Blood Moon
	bell_t -= dt
	if bell_t <= 0.0:
		bell_t = randf_range(50.0, 110.0) * (0.5 if main.blood_moon else 1.0)
		if outside and z in ["town", "forest", "swamp", "capital", "hollow"]:
			bell.stream = load("res://assets/audio/sfx/bell_far_%d.ogg" % (1 + randi() % 2))
			bell.volume_db = -16.0 if z == "town" else -22.0
			bell.play()
	# whispers hidden in the wind: night, fog, the Blood Moon
	whisper_t -= dt
	if whisper_t <= 0.0:
		whisper_t = randf_range(22.0, 55.0)
		var k: float = maxf(Game.night(), main.atm_k.x * 1.5) + (0.6 if main.blood_moon else 0.0)
		if outside and randf() < k:
			whisp.stream = load("res://assets/audio/sfx/whisper_%d.ogg" % (1 + randi() % 4))
			whisp.global_position = pl.global_position + Vector2.from_angle(randf() * TAU) * 160.0
			whisp.volume_db = -14.0
			whisp.play()
	# the forest's heartbeat
	heart_t -= dt
	if heart_t <= 0.0:
		heart_t = randf_range(25.0, 50.0) * (0.5 if main.blood_moon else 1.0)
		if outside and z in ["forest", "swamp"]:
			heart.stream = load("res://assets/audio/sfx/heartbeat_%d.ogg" % (1 + randi() % 2))
			heart.volume_db = -9.0 if main.blood_moon else -14.0
			heart.play()
	# each biome's own melody, now and then, over its music
	motif_t -= dt
	if z != motif_zone:
		motif_zone = z
		motif_t = minf(motif_t, 12.0)
	if motif_t <= 0.0:
		motif_t = randf_range(150.0, 260.0)
		if outside and MOTIF.has(z) and main.fog_boss == null and not main.blood_moon and not motif.playing:
			motif.stream = load("res://assets/audio/music/motif_%s.ogg" % MOTIF[z])
			motif.volume_db = -11.0
			motif.play()

# ---------------------------------------------------------------- the Blood River (5th, hidden wound)
var river_c := Vector2.INF
var river_found := false
func _river(_dt: float) -> void:
	if river_c == Vector2.INF or main.player == null:
		return
	if not river_found and main.player.global_position.distance_to(river_c) < 260.0:
		river_found = true
		if not Game.flags.get("river_seen", false):
			Game.flags["river_seen"] = true
			main.hud.big_text("THE BLOOD RIVER", "A fifth wound, hidden between the lands", Color("d02030"), 4.0, "lit")
			Sfx.play("fog")

# ---------------------------------------------------------------- endings
var choosing := false
var ch_sel := 0
var ending := ""
var end_t := -1.0
const ENDINGS := {
	"save": ["THE KINGDOM SAVED", ["Kael drove his blade through the First Heart, and it broke like old glass.", "Colour came back to Valdoria slowly: first the red of the roofs, then the green of the Bloodroot, then the gold of the dunes.", "Mora fell from the sky as the moon turned white. Born of the Blood Moon, she died with it. Kael buried her under the twelfth bell."]],
	"take": ["THE CURSE TAKEN", ["Kael pressed the Heart to his own chest and let the curse run into him.", "The kingdom woke whole. Its people would never know who carried the debt, or what he forgot to pay it: his mother's face, his father's voice, his own name.", "Mora stayed. Someone had to remember for him."]],
	"king": ["THE NEW BLOOD KING", ["Kael picked up the crown that Corvin had worn, and it fitted as if it had been waiting.", "The world bled grey. Only red remained - on the banners, on the moon, on the throne.", "Mora settled on his shoulder, his herald now, and the bells of twelve lands rang for the new king."]],
	"river": ["THE RIVER'S END", ["Kael carried the First Heart to the Blood River and laid it in the current.", "His father rose from the water, no longer its keeper, and for one moment they were only a man and his son.", "The river ran clear to the sea. The moon never turned red again. Mora flew east with the dawn, free of the blood that made her."]]}

func ending_choice() -> void:
	choosing = true
	ch_sel = 0
	Music.play_theme("title")
	main.hud.dialogue([["Kael", "The First Heart. Still beating, under his throne. It is warm in my hand.", "hero"]], func(): pass)

func _choices() -> Array:
	var c := [["save", "Break the Heart  ·  save the kingdom"], ["take", "Take the curse into yourself"]]
	if Game.curse >= 70.0:
		c.append(["king", "Wear the crown  ·  become the Blood King"])
	if Game.flags.get("river", false) and Game.pages.size() >= 10:
		c.append(["river", "Carry the Heart to the Blood River"])
	return c

func _end(k: String) -> void:
	choosing = false
	ending = k
	Game.flags["ending"] = k
	end_t = 0.0
	Music.play_theme("death" if k == "king" else "title")
	_crow_update()

# ---------------------------------------------------------------- loop & UI
var ui: CanvasLayer
var uic: Control
func _enter_tree() -> void:
	ui = CanvasLayer.new()
	ui.layer = 11
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	uic = Control.new()
	uic.set_anchors_preset(Control.PRESET_FULL_RECT)
	uic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uic.draw.connect(_ui_draw)
	ui.add_child(uic)
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(dt: float) -> void:
	t += dt
	if main == null or main.player == null:
		return
	uic.queue_redraw()
	if end_t >= 0.0:
		end_t += dt
		return
	if get_tree().paused:
		return
	_crow_update()
	_hazards(dt)
	_sound(dt)
	_river(dt)

func _input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	var k: int = e.physical_keycode
	if end_t >= 0.0:
		if end_t > 6.0 and k in [KEY_ENTER, KEY_E, KEY_SPACE, KEY_ESCAPE]:
			Game.save_game(main.player.global_position)
			get_tree().paused = false
			get_tree().change_scene_to_file("res://title.tscn")
		get_viewport().set_input_as_handled()
		return
	if choosing and not main.hud.talking:
		var c := _choices()
		if k in [KEY_W, KEY_UP]: ch_sel = (ch_sel - 1 + c.size()) % c.size(); Sfx.play("ui")
		elif k in [KEY_S, KEY_DOWN]: ch_sel = (ch_sel + 1) % c.size(); Sfx.play("ui")
		elif k in [KEY_E, KEY_ENTER, KEY_SPACE]: Sfx.play("confirm"); _end(c[ch_sel][0])
		get_viewport().set_input_as_handled()
		return
	if jr_open:
		var have: Array = PAGES.keys().filter(func(p): return Game.pages.has(p))
		if k in [KEY_A, KEY_LEFT]: jr_i = maxi(0, jr_i - 1); Sfx.play("ui")
		elif k in [KEY_D, KEY_RIGHT]: jr_i = mini(have.size() - 1, jr_i + 1); Sfx.play("ui")
		elif k in [KEY_O, KEY_ESCAPE, KEY_E]: jr_open = false
		get_viewport().set_input_as_handled()
		return
	if k == KEY_O and not main.hud.blocking():
		open_journal()
		get_viewport().set_input_as_handled()

## A finger on the page: choose a line, turn a leaf, go on.
func tap(p: Vector2) -> bool:
	if end_t >= 0.0:
		TouchUI.me.press_key(KEY_ENTER)
		return true
	if choosing and not main.hud.talking:
		for i in _choices().size():
			if Rect2(120, 113 + i * 16, 300, 16).has_point(p):
				if ch_sel == i: TouchUI.me.press_key(KEY_E)
				else:
					ch_sel = i
					Sfx.play("ui")
		return true
	if jr_open:
		TouchUI.me.press_key(KEY_O if not Rect2(90, 40, 300, 190).has_point(p) else (KEY_A if p.x < 240.0 else KEY_D))
		return true
	return false

func _ui_draw() -> void:
	var f: Font = Game.font_m
	var fs: Font = Game.font_s
	# curse and exposure: two slim bars beside the souls counter
	if main.hud == null: return
	if end_t < 0.0 and not main.hud.blocking():
		if Game.curse > 0.5:
			var cx := 128.0
			var cy := 41.0
			Puppet.poly(uic, PackedVector2Array([Vector2(cx - 6, cy - 3), Vector2(cx - 4, cy - 5), Vector2(cx - 2, cy - 3), Vector2(cx - 4, cy + 1)]), Color(0.8, 0.08, 0.12))
			uic.draw_rect(Rect2(cx - 1, cy - 2, 46, 4), Color(0, 0, 0, 0.7))
			uic.draw_rect(Rect2(cx, cy - 1, 44.0 * Game.curse / 100.0, 2), Color(0.72, 0.06, 0.1) if Game.curse < 75.0 else Color(0.9 + 0.1 * sin(t * 4.0), 0.1, 0.12))
		if hz_kind != "":
			var x := 186.0
			var y := 41.0
			var col := Color(0.35, 0.65, 0.95) if hz_kind == "thirst" else Color(0.8, 0.92, 1.0)
			if hz_kind == "thirst":
				Puppet.poly(uic, PackedVector2Array([Vector2(x - 4, y - 5), Vector2(x - 2, y - 1), Vector2(x - 4, y + 1), Vector2(x - 6, y - 1)]), col)
			else:
				uic.draw_line(Vector2(x - 7, y - 2), Vector2(x - 1, y - 2), col, 1.0); uic.draw_line(Vector2(x - 4, y - 5), Vector2(x - 4, y + 1), col, 1.0)
			uic.draw_rect(Rect2(x + 1, y - 2, 46, 4), Color(0, 0, 0, 0.7))
			var low := Game.exposure < 25.0 and fmod(t, 0.6) < 0.3
			uic.draw_rect(Rect2(x + 2, y - 1, 44.0 * Game.exposure / 100.0, 2), Color(0.9, 0.2, 0.2) if low else col)
		if lost > 0.35:
			# the fog eats the minimap
			var mm := Rect2(Vector2(404, 8) + main.hud.mini_off(), Vector2(66, 66))
			var rr := RandomNumberGenerator.new()
			rr.seed = int(t * 12.0)
			for i in int(160 * lost):
				var q := mm.position + Vector2(rr.randf() * 66.0, rr.randf() * 66.0)
				if q.distance_to(mm.get_center()) < 32.0:
					uic.draw_rect(Rect2(q, Vector2(2, 2)), Color(0.55, 0.6, 0.58, 0.8 * lost))
			if lost > 0.6:
				uic.draw_string(fs, Vector2(428, 44), "LOST", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.8, 0.75, 0.6))
	if jr_open:
		var have: Array = PAGES.keys().filter(func(p): return Game.pages.has(p))
		uic.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, 0.75))
		var r := Rect2(90, 40, 300, 190)
		uic.draw_rect(r, Color("d8c8a0"))
		uic.draw_rect(r.grow(-3), Color("e6d8b4"))
		uic.draw_rect(Rect2(r.position.x, r.position.y, 6, r.size.y), Color("8a1a1e"))
		var id: String = have[jr_i]
		uic.draw_string(fs, Vector2(r.position.x + 16, r.position.y + 22), PAGES[id][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("5a0a10"))
		var yy := r.position.y + 44
		for ln in main.hud._wrap(PAGES[id][1], 262.0):
			uic.draw_string(fs, Vector2(r.position.x + 16, yy), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("2a1a12"))
			yy += 12
		uic.draw_string(fs, Vector2(r.position.x + 16, r.end.y - 10), "PAGE %d / %d   ·   A / D turn   ·   O close" % [jr_i + 1, have.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("6a5a4a"))
	if choosing and not main.hud.talking:
		uic.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.05, 0.0, 0.0, 0.8))
		uic.draw_string(Game.font_big, Vector2(120, 80), "THE FIRST HEART", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.15, 0.18))
		uic.draw_string(fs, Vector2(122, 96), "It beats in your hand. Choose." + ("" if TouchUI.active else "   W/S · E"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.75, 0.7))
		var c := _choices()
		for i in c.size():
			var sel := i == ch_sel
			uic.draw_string(fs, Vector2(130, 124 + i * 16), ("> " if sel else "  ") + c[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.85, 0.7) if sel else Color(0.6, 0.55, 0.5))
	if end_t >= 0.0:
		var E: Array = ENDINGS[ending]
		var a := clampf(end_t / 1.5, 0.0, 1.0)
		uic.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0, 0, 0, a))
		uic.draw_string(Game.font_big, Vector2(60, 70), E[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.85, 0.15, 0.18, clampf(end_t - 1.0, 0, 1)))
		var yy := 100.0
		for pi in (E[1] as Array).size():
			var pa := clampf(end_t - 2.0 - pi * 2.0, 0.0, 1.0)
			for ln in main.hud._wrap(E[1][pi], 360.0):
				uic.draw_string(fs, Vector2(60, yy), ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.85, 0.8, 0.72, pa))
				yy += 12
			yy += 8
		if end_t > 8.0:
			uic.draw_string(fs, Vector2(60, 250), ("THE END   ·   press Enter" if not TouchUI.active else "THE END"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.6, 0.55, 0.5, 0.5 + 0.5 * sin(t * 3.0)))


# ================================================================ nodes
## A torn page on the ground (or, for the night writings, words in blood on a standing stone).
class Page extends Node2D:
	var id := ""
	var story: Node
	var t := 0.0
	func _ready() -> void:
		z_index = 0
	func _process(dt: float) -> void:
		t += dt
		var night_only: bool = id in story.NIGHT_ONLY
		visible = not night_only or Game.night() > 0.45 or story.main.mine != null
		queue_redraw()
		if not visible:
			return
		var pl = story.main.player
		if pl and pl.global_position.distance_to(global_position) < 22.0 and not story.main.hud.blocking():
			story.main.hud.prompt("E  Read" if not Game.pages.has(id) else "E  Read again", global_position + Vector2(0, -18))
			if Input.is_action_just_pressed("interact"):
				story.read_page(id)
	func _draw() -> void:
		var read: bool = Game.pages.has(id)
		if id in story.NIGHT_ONLY:
			# a standing stone with words of blood that only show under the moon
			draw_rect(Rect2(-7, -20, 14, 20), Color("2a2830"))
			draw_rect(Rect2(-7, -20, 3, 20), Color("3e3a44"))
			draw_rect(Rect2(-8, -1, 16, 2), Color(0, 0, 0, 0.4))
			var k := 0.6 + 0.4 * sin(t * 2.0)
			for i in 5:
				draw_rect(Rect2(-4 + (i % 2), -17 + i * 3, 6 - (i % 3), 1), Color(0.8, 0.05, 0.08, k))
			return
		var bob := 0.0 if read else roundf(sin(t * 2.0))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.4))
		Puppet.disc(self, Vector2.ZERO, 6.0, Color(0, 0, 0, 0.3))
		draw_set_transform(Vector2.ZERO)
		var p := Vector2(0, -3 + bob)
		Puppet.poly(self, PackedVector2Array([p + Vector2(-5, -3), p + Vector2(4, -4), p + Vector2(5, 3), p + Vector2(-1, 2), p + Vector2(-4, 4)]), Color("d8c8a0"))
		draw_line(p + Vector2(-3, -1), p + Vector2(3, -2), Color("6a5a4a"), 1.0)
		draw_line(p + Vector2(-3, 1), p + Vector2(2, 0), Color("6a5a4a"), 1.0)
		draw_rect(Rect2(p + Vector2(2, 1), Vector2(2, 2)), Color("a8101c"))
		if not read:
			var g := 0.4 + 0.3 * sin(t * 3.0)
			Puppet.disc(self, p, 8.0, Color(1.0, 0.85, 0.5, 0.08 * g))

## Mora: a crow with red eyes, born of the Blood Moon. She follows Kael, dives at his foes,
## and at night tugs him toward pages he has not found (and, at the last, toward the river).
class Crow extends Node2D:
	var story: Node
	var t := 0.0
	var vel := Vector2.ZERO
	var perched := false
	var dive: Node = null
	var dive_t := 0.0
	var cd := 4.0
	var flap := 0.0
	var caw_t := 10.0
	var face := 1.0
	var hint_dir := Vector2.ZERO
	func _ready() -> void:
		z_index = 24
	func _process(dt: float) -> void:
		t += dt
		var main = story.main
		var pl = main.player
		if pl == null:
			return
		if main.inside != null or main.mine != null:
			visible = false
			global_position = pl.global_position + Vector2(-20, -40)
			return
		visible = true
		cd -= dt
		# strike at a foe that is fighting Kael
		if dive == null and cd <= 0.0:
			var best = null
			var bd := 140.0
			for e in get_tree().get_nodes_in_group("enemy"):
				if not e.dead and e.aggro:
					var d: float = e.global_position.distance_to(pl.global_position)
					if d < bd:
						bd = d
						best = e
			if best:
				dive = best
				dive_t = 0.0
				perched = false
		var target: Vector2 = pl.global_position + Vector2(-16 * signf(pl.face.x if absf(pl.face.x) > 0.1 else 1.0), -34 + sin(t * 2.2) * 3.0)
		# guide: at night, lean toward the nearest unread page within reach
		hint_dir = Vector2.ZERO
		if Game.night() > 0.5 and dive == null:
			var bestp: Vector2 = Vector2.INF
			var bdp := 900.0
			for pg in story.page_nodes:
				if is_instance_valid(pg) and pg.visible and not Game.pages.has(pg.id):
					var d2: float = pg.global_position.distance_to(pl.global_position)
					if d2 < bdp and d2 > 60.0:
						bdp = d2
						bestp = pg.global_position
			if bestp == Vector2.INF and Game.pages.size() >= 10 and not Game.flags.get("river", false) and story.river_c != Vector2.INF:
				bestp = story.river_c
			if bestp != Vector2.INF:
				hint_dir = (bestp - pl.global_position).normalized()
				target = pl.global_position + hint_dir * 46.0 + Vector2(0, -30)
		if dive and is_instance_valid(dive) and not dive.dead:
			dive_t += dt
			target = dive.global_position + Vector2(0, -dive.height() * 0.6)
			if global_position.distance_to(target) < 8.0:
				dive.take_hit(4.0 + Game.lv * 1.2, (dive.global_position - pl.global_position).normalized(), false, 0.3)
				if dive.has_method("bleed"):
					dive.bleed(1.5)
				main.blood(dive.global_position + Vector2(0, -12), 6)
				Sfx.play("hit")
				dive = null
				cd = 5.0
			elif dive_t > 2.5:
				dive = null
				cd = 3.0
		else:
			dive = null
		var speed: float = 260.0 if dive else 160.0
		var to := target - global_position
		var idle: bool = pl.velocity.length() < 5.0 and dive == null and hint_dir == Vector2.ZERO
		if idle and to.length() < 30.0:
			perched = true
		elif to.length() > 30.0:
			perched = false
		if perched:
			target = pl.global_position + Vector2(-14, 0)
			to = target - global_position
		vel = vel.lerp(to.limit_length(speed), minf(1.0, dt * 4.0))
		global_position += vel * dt
		if absf(vel.x) > 4.0:
			face = signf(vel.x)
		flap += dt * (18.0 if not perched else 0.0)
		caw_t -= dt
		if caw_t <= 0.0:
			caw_t = randf_range(18.0, 40.0)
			if hint_dir != Vector2.ZERO:
				main.hud.subtitle("Mora", ["Caw. Something written, that way.", "Paper. Old blood on it. Follow me.", "This way, little lord."][randi() % 3], 2.5)
		queue_redraw()
	func _draw() -> void:
		var ink := Color("0e0a10")
		var hi := Color("2a2230")
		var gy := 0.0
		if not perched:
			# shadow on the ground far below
			draw_set_transform(Vector2(0, 30), 0.0, Vector2(1, 0.35))
			Puppet.disc(self, Vector2.ZERO, 4.0, Color(0, 0, 0, 0.25))
			draw_set_transform(Vector2.ZERO)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(face, 1))
		Puppet.poly(self, PackedVector2Array([Vector2(-6, -3 + gy), Vector2(3, -5 + gy), Vector2(6, -3 + gy), Vector2(2, 1 + gy), Vector2(-5, 0 + gy)]), ink)
		Puppet.poly(self, PackedVector2Array([Vector2(-6, -3), Vector2(-10, -4), Vector2(-9, -1), Vector2(-5, 0)]), ink)
		Puppet.poly(self, PackedVector2Array([Vector2(4, -6), Vector2(7, -6), Vector2(8, -4), Vector2(5, -3)]), ink)
		draw_line(Vector2(8, -4), Vector2(10, -4), Color("3a3238"), 1.0)
		draw_rect(Rect2(6, -6, 1, 1), Color(1.0, 0.12, 0.12))
		if perched:
			Puppet.poly(self, PackedVector2Array([Vector2(-4, -4), Vector2(2, -5), Vector2(1, -1), Vector2(-4, -1)]), hi)
			draw_line(Vector2(0, 1), Vector2(-1, 4), Color("3a3238"), 1.0)
			draw_line(Vector2(2, 1), Vector2(2, 4), Color("3a3238"), 1.0)
		else:
			var w := sin(flap) * 7.0
			if absf(w) > 1.2:
				Puppet.poly(self, PackedVector2Array([Vector2(-2, -4), Vector2(2, -4), Vector2(-1, -4 - w), Vector2(-6, -3 - w * 0.8)]), hi)
			else:
				draw_line(Vector2(-6, -4), Vector2(2, -4), hi, 1.0)
		draw_set_transform(Vector2.ZERO)
