extends Node
## Every foe's signature moves, one after another, next to Kael: telegraph + the move itself.
var main: Node
var t := 0.0
var q: Array = []
var e: Node2D = null
var cur := []
var st := 0
var shots: Array = []
var labels: Array = []
var n_sh := 0
const KINDS := ["bandit", "thug", "rogue", "witch", "orc", "goblin", "knight", "troll", "ghoul", "pirate", "drowned", "imp", "fiend", "inquisitor",
	"wolf", "boar", "bear", "polarbear", "spider", "broodmother", "wraith", "banshee", "cultist", "zealot",
	"butcher", "mirewitch", "hollowking", "demon", "regent", "sylvaine", "ozymar", "halvard"]
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	Game.hp = Game.mhp
	Game.tod = 0.45
	main.wx_state = "clear"; main.wx_t = 999.0
	if st == 0 and t < 2.0: return
	if q.is_empty() and st == 0:
		Game.flags["prologue"] = 3
		Game.bosses["colossus"] = true
		main.raid_cd = 9999.0
		main.hud.hide()
		# an open meadow in the forest, away from any town
		main.player.global_position = main.rift_pos + Vector2(-90, 60)
		for k in (KINDS if OS.get_environment("MV") == "" else OS.get_environment("MV").split(",")):
			for m in preload("res://scripts/enemy.gd").SIG[k]:
				q.append([k, m[0]])
		st = 1
		t = 0.0
		return
	match st:
		1:
			if q.is_empty():
				_sheet()
				get_tree().quit()
				return
			cur = q.pop_front()
			if e == null or not is_instance_valid(e) or e.kind != cur[0]:
				for x in get_tree().get_nodes_in_group("enemy"): x.queue_free()
				e = preload("res://scripts/enemy.gd").new()
				e.setup(cur[0], main.player.global_position + Vector2(70, -10), "forest", 4)
				main.ents.add_child(e)
			e.global_position = main.player.global_position + Vector2(70 if cur[1] not in ["spin", "stomp", "maul", "frenzy", "breath", "frostroar", "scream"] else 26, -10)
			e.hp = e.mhp
			e.aggro = true
			e.cd = 99.0
			e.act = ""
			e.stun = 0.0
			e._start_sig(cur[1], main.player, (main.player.global_position - e.global_position).normalized())
			t = 0.0
			n_sh = 0
			st = 2
		2:
			# let the knight and player stay put
			main.player.velocity = Vector2.ZERO
			if t > e.wind0 * 0.75 and n_sh == 0:
				_shot(); n_sh = 1
				print("  shot1 t=", snappedf(t, 0.01), " wind ", snappedf(e.wind, 0.01), " ts ", Engine.time_scale, " frame ", Engine.get_process_frames())
			if t > e.wind0 + 0.3 and n_sh == 1:
				_shot(); n_sh = 2
				print("  shot2 t=", snappedf(t, 0.01), " act ", e.act, " ts ", Engine.time_scale, " frame ", Engine.get_process_frames())
				labels.append("%s · %s" % cur)
			if t > e.wind0 + 1.4:
				print("move ", cur, " ok")
				for h in main.fx.get_children():
					if h.get_script() in [preload("res://scripts/hazard.gd"), preload("res://scripts/missile.gd")]: h.queue_free()
				st = 1
func _shot() -> void:
	var im := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("/tmp/mvs")
	im.save_png("/tmp/mvs/%s_%s_%d.png" % [cur[0], cur[1], n_sh])
	im = im.get_region(Rect2i(120 + 20, 67 - 20, 240, 135))
	shots.append(im)
func _sheet() -> void:
	var per := 24
	var pages := int(ceil(shots.size() / float(per)))
	for pg in pages:
		var out := Image.create(240 * 6, 135 * 4, false, shots[0].get_format())
		for i in per:
			var k := pg * per + i
			if k >= shots.size(): break
			out.blit_rect(shots[k], Rect2i(0, 0, 240, 135), Vector2i(240 * (i % 6), 135 * (i / 6)))
		out.save_png("/tmp/moves_%d.png" % pg)
	var f := FileAccess.open("/tmp/moves_labels.txt", FileAccess.WRITE)
	f.store_string("\n".join(labels))
