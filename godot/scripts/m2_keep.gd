extends "res://scripts/m2_room.gd"
## THE ABANDONED OUTPOST ON HRIMFELL, from the user's own sheet: the dining hall, four rooms above, the frozen cellars below.
## Three things the crown wants, three coffers of gold, two keys, a lever riddle, spikes, arrows, swinging blades, beasts that
## moved in when the garrison died - and behind a cracked wall, in the ice, the sphere.
var k: Dictionary                # what has been done (Game.flags.m2k), kept over deaths and saves
var spots: Array = []            # {id, lv, p, r, label}
var foes := {}                   # floor -> [enemies]
var spike_n: Node2D
var arrows: Array = []
var vol_t := 0.0
var gate_s: Node2D
var gate_b: StaticBody2D
var crack_s: Node2D
var crack_b: StaticBody2D
var hatch: Sprite2D
var hearth_l: PointLight2D
var chest_s := {}
var orb: Sprite2D
var tried: Array = []
var hurt_cd := 0.0
var said := {}
var busy := false
const NEED := ["charts", "horn", "seal"]
const NAME := {"charts": "STAR CHARTS OF THE NORTH", "horn": "THE HORN OF HRIMFELL", "seal": "THE NORTHERN SEAL"}

func done_n() -> int: return NEED.filter(func(x): return k.has(x)).size()
func gold_n() -> int: return range(3).filter(func(i): return k.has("g%d" % i)).size()
func complete() -> bool: return done_n() == 3 and gold_n() == 3 and k.has("orb")

func build() -> void:
	main = get_tree().get_first_node_in_group("main")
	title = "The Abandoned Outpost"
	exit_label = "Go outside"
	if not Game.flags.has("m2k"): Game.flags["m2k"] = {}
	k = Game.flags["m2k"]
	add_level("f1", Vector2.ZERO); add_level("f2", Vector2(0, 900)); add_level("f3", Vector2(0, 1900))
	cur = "f1"
	up_pos = v(lv.f1.d.door)
	# ---- the ground floor
	for x in [96, 165, 345, 405, 615]: lamp(Vector2(x, 84), Color(0.62, 0.76, 1.0), 0.42, 0.7, 0)
	hearth_l = lamp(Vector2(240, 112), Color(1.0, 0.58, 0.26), 1.25 if k.has("hearth") else 0.0, 2.0)
	lamp(Vector2(640, 90), Color(1.0, 0.7, 0.36), 0.7, 0.9)
	hatch = spr("hatch_o" if k.has("cellar") else "hatch"); hatch.position = v(lv.f1.d.hatch) + Vector2(0, 14); hatch.z_index = -5; add_child(hatch)
	_spot("hearth", "f1", Vector2(240, 128), 26, "Light the hearth")
	_spot("roster", "f1", Vector2(98, 116), 24, "Search the shelves")
	_spot("up", "f1", Vector2(464, 100), 22, "Go up")
	_spot("hatch", "f1", Vector2(640, 264), 34, "Open the cellar hatch")
	_spot("sacks", "f1", Vector2(590, 188), 24, "Search the sacks")
	# ---- the upper floor
	for q in [Vector2(108, 86), Vector2(268, 86), Vector2(498, 86), Vector2(658, 86)]: lamp(lv.f2.at + q, Color(0.62, 0.76, 1.0), 0.45, 0.8, 0)
	for q in [Vector2(384, 250), Vector2(110, 262), Vector2(660, 262)]: lamp(lv.f2.at + q, Color(0.7, 0.72, 0.9), 0.4, 1.0, 0)
	lamp(lv.f2.at + Vector2(620, 350), Color(1.0, 0.7, 0.36), 0.6, 0.9)
	_chest("chest_l", "horn_c", "f2", Vector2(200, 408), "horn")
	_spot("down", "f2", Vector2(384, 412), 24, "Go down")
	_spot("log", "f2", Vector2(250, 140), 24, "Read the commander's log")
	_spot("charts", "f2", Vector2(670, 118), 26, "Search the cabinet")
	_spot("horn", "f2", Vector2(200, 414), 24, "Open the chest")
	_spot("bunk", "f2", Vector2(480, 402), 28, "Look under the bunk")
	# ---- the cellars
	for q in [Vector2(104, 130), Vector2(330, 160), Vector2(536, 170), Vector2(740, 170), Vector2(896, 150)]: lamp(lv.f3.at + q, Color(0.56, 0.72, 1.0), 0.40, 1.2, 0)
	_spot("back", "f3", Vector2(104, 112), 26, "Climb back up")
	for i in 3: _spot("lever%d" % i, "f3", v(lv.f3.d.levers[i]), 20, "Pull the lever")
	for i in 3:
		_chest("chest_l" if i == 1 else "chest_s", "g%d_c" % i, "f3", v(lv.f3.d.coffers[i]), "g%d" % i)
		_spot("g%d" % i, "f3", v(lv.f3.d.coffers[i]) + Vector2(0, 8), 22, "Take the gold")
	var ped := put("desk", lv.f3.at + v(lv.f3.d.relic)); ped.name = "Ped"
	_spot("seal", "f3", v(lv.f3.d.relic) + Vector2(0, 8), 24, "Take the Northern Seal")
	_spot("crack", "f3", v(lv.f3.d.crack) + Vector2(0, -30), 26, "Break through the cracked wall")
	_spot("orb", "f3", v(lv.f3.d.sphere) + Vector2(0, 10), 28, "Take the strange sphere")
	lad()
	_ice()
	spike_n = Node2D.new(); spike_n.z_index = -5; spike_n.draw.connect(_draw_traps); add_child(spike_n)
	var um := CanvasItemMaterial.new(); um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	fxl = Node2D.new(); fxl.z_index = 40; fxl.material = um; fxl.draw.connect(_draw_over); add_child(fxl)
	gate_s = Node2D.new(); gate_s.position = lv.f3.at + Vector2(632, 208); gate_s.draw.connect(_draw_gate); add_child(gate_s)
	gate_s.set_meta("k", 1.0 if k.has("gate") else 0.0)
	if not k.has("gate"):
		gate_b = StaticBody2D.new(); add_child(gate_b); _rect(gate_b, Rect2(lv.f3.at + Vector2(626, 156), Vector2(12, 54)))
	if not k.has("crack"):
		crack_s = Node2D.new(); crack_s.position = lv.f3.at + Vector2(536, 320); crack_s.draw.connect(_draw_crack); add_child(crack_s)
		crack_b = StaticBody2D.new(); add_child(crack_b); _rect(crack_b, Rect2(lv.f3.at + Vector2(510, 276), Vector2(52, 44)))
	_beasts("f1")

func lad() -> void:
	var l := spr("ladder"); l.position = lv.f3.at + Vector2(104, 98); l.z_index = -5; add_child(l)

func _chest(n: String, id: String, f: String, p: Vector2, key: String) -> void:
	var s := put(n + ("_o" if k.has(key) else ""), lv[f].at + p)
	chest_s[key] = [s, n]

func _spot(id: String, f: String, p: Vector2, r: float, label: String) -> void:
	spots.append({"id": id, "lv": f, "p": lv[f].at + p, "r": r, "label": label})

func _ice() -> void:
	var c: Vector2 = lv.f3.at + v(lv.f3.d.sphere)
	for q in [Vector2(-84, -10), Vector2(90, -4), Vector2(-60, 44), Vector2(66, 50), Vector2(-112, 40), Vector2(116, 44)]:
		var s := Sprite2D.new(); s.texture = load("res://assets/sea/icespike.png"); s.centered = false; s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height()); s.position = c + q; s.scale = Vector2(0.8, 0.8); add_child(s)
		var sb := StaticBody2D.new(); add_child(sb); _rect(sb, Rect2(c + q + Vector2(-10, -8), Vector2(20, 8)))
	var p := put("cairn", c + Vector2(0, 2)); p.scale = Vector2(0.7, 0.6)
	lamp(c + Vector2(0, -30), Color(0.4, 0.9, 1.0), 0.0 if k.has("orb") else 1.0, 1.5, 2)
	if not k.has("orb"):
		orb = spr("sphere"); orb.position = c + Vector2(0, 3); orb.offset.y -= 32; add_child(orb)

# ------------------------------------------------------------------ what lives here now
func _foe(kd: String, f: String, p: Vector2, boss := "") -> void:
	var e := preload("res://scripts/enemy.gd").new()
	var L := clampi(Game.lv, 2, 9)
	e.setup(kd, global_position + lv[f].at + p, "snow", L if boss == "" else L + 1)
	add_child(e)
	e.global_position = global_position + lv[f].at + p
	if boss != "":
		e.elite = boss; e.title = boss; e.hp *= 1.9; e.mhp = e.hp; e.xp *= 4
	foes[f].append(e)

func _beasts(f: String) -> void:
	if foes.has(f) or k.has("clear_" + f): return
	foes[f] = []
	match f:
		"f1": for q in [Vector2(380, 260), Vector2(200, 250), Vector2(640, 220)]: _foe("wolf", f, q)
		"f2":
			for q in [Vector2(120, 262), Vector2(640, 262)]: _foe("wolf", f, q)
			_foe("bear", f, Vector2(170, 384))
			_foe("spider", f, Vector2(600, 390))
		"f3":
			for q in [Vector2(520, 220), Vector2(590, 230), Vector2(850, 200)]: _foe("spider", f, q)
			_foe("polarbear", f, Vector2(544, 452), "Old White-Eye")

func go(f: String, p: Vector2) -> void:
	if busy: return
	busy = true
	Sfx.play("step_wood"); Sfx.play("door")
	main.fade_mode = "dither"
	main._fade(func():
		cur = f
		_beasts(f)
		main.player.global_position = global_position + lv[f].at + p
		main.m2.gather()
		frame_cam()
		busy = false
		main.hud.zone_banner({"f1": "THE DINING HALL", "f2": "THE UPPER ROOMS", "f3": "THE FROZEN CELLARS"}[f], "The abandoned outpost"))

# ------------------------------------------------------------------ E
func _open(s: Dictionary) -> bool:
	match s.id:
		"crack": return not k.has("crack")
		"lever0", "lever1", "lever2": return not k.has("gate")
		"orb": return k.has("crack") and not k.has("orb")
		"up", "down", "back", "hatch", "log", "roster": return true
	return not k.has(s.id)

func _spot_at(p: Vector2) -> Dictionary:
	var lp := p - global_position
	var best := {}
	var bd := 1e9
	for s in spots:
		if s.lv != cur or not _open(s): continue
		var d: float = lp.distance_to(s.p)
		if d < s.r and d < bd: bd = d; best = s
	return best

func near_up(p: Vector2) -> bool: return cur == "f1" and p.y > global_position.y + 366.0

func prompt(p: Vector2) -> Array:
	var s := _spot_at(p)
	if s.is_empty(): return []
	var l: String = s.label
	if s.id == "hatch": l = "Climb down to the cellars" if k.has("cellar") else ("Unlock the hatch" if k.has("key") else "Locked · the key must be somewhere above")
	return [l, global_position + s.p + Vector2(0, -46)]

func interact(p: Vector2) -> bool:
	var s := _spot_at(p)
	if s.is_empty(): return false
	var hud = main.hud
	var at: Vector2 = global_position + s.p
	match s.id:
		"hearth":
			k["hearth"] = true
			hearth_l.set_meta("on", true)
			for l in lights: if l[0] == hearth_l: l[1] = 1.25
			Sfx.play("kindle"); main.sparks(at + Vector2(0, -20), 16)
			Game.hp = Game.mhp; Game.potions = Game.estus_max; Game.exposure = 100.0
			main.popup(at + Vector2(0, -50), "THE FIRE TAKES", true, Color("ffb050"))
			main.m2.crew_say("Fire... I had forgotten what warm hands feel like.")
		"roster":
			hud.lore("Duty roster, last page", "To whoever minds the cellar gate: MIDDLE lever first, then the LEFT, the RIGHT one last. Get it wrong and the walls will shoot at you. Ask Jorgen. You cannot ask Jorgen.")
			k["roster"] = true; Sfx.play("ui")
		"sacks":
			k["sacks"] = true; Sfx.play("chest"); Game.add_item("bread", 2); Game.add_item("herb", 2)
			main.popup(at + Vector2(0, -36), "BREAD x2 · HERB x2", false, Color("d8f0c0"))
		"up": go("f2", Vector2(384, 384))
		"down": go("f1", Vector2(464, 122))
		"back": go("f1", Vector2(640, 286))
		"hatch":
			if k.has("cellar"): go("f3", Vector2(104, 132))
			elif k.has("key"):
				k["cellar"] = true; Sfx.play("unlock"); hatch.texture = load("res://assets/m2/props/hatch_o.png")
				main.popup(at + Vector2(0, -30), "UNLOCKED", true, Color("ffe08a"))
			else:
				Sfx.play("deny"); hud.toast("LOCKED - SEARCH THE ROOMS UPSTAIRS")
		"log":
			hud.lore("The commander's log", "Forty days of snow. Jorgen dug through the south wall of the cellar and came back without his voice. He says there is a ball in the ice, and that it listens. I have had the hole walled up again. The key is with me, under the bunk. Nobody goes down.")
			Sfx.play("ui")
		"bunk":
			k["bunk"] = true; k["key"] = true; Sfx.play("unlock"); Sfx.play("coin")
			main.popup(at + Vector2(0, -44), "THE CELLAR KEY", true, Color("ffe08a"))
			main.m2.crew_say("That will be the cellar. Of course it is the cellar.")
		"charts", "horn", "seal":
			k[s.id] = true
			Sfx.play("chest"); Sfx.play("equip")
			_lid(s.id)
			hud.big_text(NAME[s.id], "For the crown  ·  %d of 3" % done_n(), Color("ffd98a"), 3.0, "lit")
		"g0", "g1", "g2":
			k[s.id] = true; _lid(s.id)
			Sfx.play("chest"); Sfx.play("coin"); Sfx.play("buy")
			for i in 14: main._part(at + Vector2(randf_range(-10, 10), -14), Vector2(randf_range(-50, 50), randf_range(-120, -50)), randf_range(0.4, 0.8), Color("ffd060"), 2, 320.0)
			main.popup(at + Vector2(0, -44), "THE OUTPOST'S GOLD  %d / 3" % gold_n(), true, Color("ffd060"))
		"lever0", "lever1", "lever2": _lever(int(s.id.right(1)), at)
		"crack":
			k["crack"] = true
			Sfx.play("slam"); Sfx.play("rumble"); main.shake(6.0); main.dust(at + Vector2(0, 26), 26)
			crack_b.queue_free(); crack_s.queue_free()
			main.m2.crew_say("There is light down there. Cold light.")
		"orb":
			var alive: bool = foes.has("f3") and foes.f3.any(func(e): return is_instance_valid(e) and not e.dead and e.kind == "polarbear")
			if alive: Sfx.play("deny"); hud.toast("NOT WITH THE BEAST AT YOUR BACK"); return true
			k["orb"] = true
			Sfx.play("moonstone")
			Game.add_item("sphere")
			main.m2.cine([["m2s1", "ice"], ["m2s2", "ice_kael"], ["m2s3", "ice_cap"]], func():
				if is_instance_valid(orb): orb.queue_free()
				for l in lights: if l[0].position.distance_to(lv.f3.at + v(lv.f3.d.sphere) + Vector2(0, -30)) < 2.0: l[1] = 0.0
				hud.big_text("THE EIGHT-SIDED SPHERE", "It answers to nothing. Yet.", Color(0.6, 0.95, 1.0), 3.6, "lit")
				main.m2.check())
			return true
	main.m2.check()
	return true

func _lid(id: String) -> void:
	if not chest_s.has(id): return
	var s: Sprite2D = chest_s[id][0]
	s.texture = load("res://assets/m2/props/%s_o.png" % chest_s[id][1])
	s.offset.y = -s.texture.get_height()

func _lever(i: int, at: Vector2) -> void:
	if i in tried: return
	tried.append(i)
	Sfx.play("unlock")
	main.sparks(at + Vector2(0, -8), 6)
	var want := [1, 0, 2]
	if tried == want.slice(0, tried.size()):
		if tried.size() == 3:
			k["gate"] = true
			Sfx.play("arena_gate"); main.shake(3.0)
			if gate_b: gate_b.queue_free(); gate_b = null
			main.hud.toast("THE GATE GRINDS OPEN")
		return
	tried.clear()
	vol_t = 2.2
	Sfx.play("deny"); Sfx.play("bow")
	main.hud.toast("WRONG ORDER - THE WALLS WAKE")
	if not k.has("roster"): main.m2.crew_say("Somebody must have written the order down. Shelves, desks... soldiers write everything down.")

# ------------------------------------------------------------------ the old traps
func up_k(i: int) -> float:      # 0 sunk, 1 out: each spike plate in its own turn
	var u := fposmod(t * 0.42 + i * 0.37, 1.0)
	return clampf((u - 0.62) * 14.0, 0.0, 1.0) * clampf((1.0 - u) * 14.0, 0.0, 1.0)

func blade_p(i: int) -> Vector2:
	var a := sin(t * 2.1 + i * 1.3)
	var b := v(lv.f3.d.blades[i])
	return lv.f3.at + Vector2(b.x, 184.0 + a * 27.0)

func tick(dt: float, lp: Vector2) -> void:
	hurt_cd = maxf(0.0, hurt_cd - dt)
	var pl = main.player
	for f in foes:
		if not k.has("clear_" + f) and foes[f].all(func(e): return not is_instance_valid(e) or e.dead): k["clear_" + f] = true
	if k.has("gate"): gate_s.set_meta("k", minf(1.0, gate_s.get_meta("k") + dt * 0.8)); gate_s.queue_redraw()
	if orb and is_instance_valid(orb): orb.offset.y = -orb.texture.get_height() - 32 + roundf(sin(t * 1.6) * 2.0)
	if cur == "f3":
		var S: Array = lv.f3.d.spikes
		for i in S.size():
			if up_k(i) > 0.6 and lp.distance_to(lv.f3.at + v(S[i]) + Vector2(8, 8)) < 13.0: _bite(11.0, global_position + lv.f3.at + v(S[i]) + Vector2(8, 8))
		for i in 3:
			if lp.distance_to(blade_p(i)) < 14.0: _bite(15.0, global_position + blade_p(i))
		# the slits: a volley when a lever is pulled wrong, a lone arrow now and then until the gate is open
		if not k.has("gate") and lp.x > 448.0 and lp.x < 624.0 and lp.y - lv.f3.at.y < 272.0:
			vol_t -= dt * (1.0 if vol_t > 0.0 else 0.0)
			var rate := 5.0 if vol_t > 0.0 else 0.45
			if randf() < dt * rate:
				var q: Vector2 = lv.f3.at + v(lv.f3.d.slits[randi() % 3])
				arrows.append({"p": q, "v": Vector2(randf_range(-26, 26), 210.0), "l": 0.95})
				Sfx.play("bow", -6.0)
		for a in arrows:
			a.p += a.v * dt; a.l -= dt
			if lp.distance_to(a.p + Vector2(0, 6)) < 9.0: a.l = -1.0; _bite(9.0, global_position + a.p)
		arrows = arrows.filter(func(a): return a.l > 0.0)
		spike_n.queue_redraw()
		if not said.has("spk") and lp.x > 180.0 and not k.has("gate"):
			said["spk"] = true; main.m2.crew_say("Old traps. Watch the floor, not the walls. Then watch the walls.")
		if not said.has("crk") and not k.has("crack") and lp.distance_to(lv.f3.at + Vector2(536, 240)) < 60.0:
			said["crk"] = true; main.m2.crew_say("Do you feel it? Cold air, from behind those stones.")
	fxl.queue_redraw()

func _bite(d: float, from: Vector2) -> void:
	var pl = main.player
	if hurt_cd > 0.0 or pl.dead or main.hud.talking: return
	hurt_cd = 0.8
	pl.take_hit(d * (1.0 + 0.06 * Game.lv), from, null, true)

func _draw_traps() -> void:
	var c := spike_n
	var S: Array = lv.f3.d.spikes
	for i in S.size():
		var p: Vector2 = lv.f3.at + v(S[i])
		var q := up_k(i)
		c.draw_rect(Rect2(p, Vector2(16, 16)), Color("23242e")); c.draw_rect(Rect2(p + Vector2(1, 1), Vector2(14, 14)), Color("3c3e4c"))
		var warn := fposmod(t * 0.42 + i * 0.37, 1.0)
		for y in 3:
			for x in 3:
				var o := p + Vector2(3 + x * 5, 4 + y * 5)
				c.draw_rect(Rect2(o - Vector2(1, 0), Vector2(2, 2)), Color("0c0c12") if warn < 0.5 else Color("7a2c24"))
				if q > 0.0:
					var h := roundf(q * 8.0)
					c.draw_rect(Rect2(o + Vector2(-1, 1 - h), Vector2(2, h)), Color("aab4c4")); c.draw_rect(Rect2(o + Vector2(0, 0 - h), Vector2(1, h)), Color("eef4fb"))
	for i in 3:
		var p2: Vector2 = lv.f3.at + v(lv.f3.d.slits[i])
		c.draw_rect(Rect2(p2 - Vector2(4, 22), Vector2(8, 18)), Color("33353f")); c.draw_rect(Rect2(p2 - Vector2(2, 20), Vector2(4, 14)), Color("08080c"))
		var L: Vector2 = lv.f3.at + v(lv.f3.d.levers[i])
		c.draw_rect(Rect2(L - Vector2(7, 24), Vector2(14, 15)), Color("1c1714")); c.draw_rect(Rect2(L - Vector2(6, 23), Vector2(12, 13)), Color("5a4634"))
		var dn: bool = i in tried or k.has("gate")
		c.draw_line(L - Vector2(0, 17), L - Vector2(0, 17) + Vector2(5, 8 if dn else -8), Color("b8bec8"), 2.0)
		c.draw_rect(Rect2(L + Vector2(3, -11 if dn else -28), Vector2(4, 4)), Color("c8402c") if not dn else Color("6ac86a"))
	# the blades' slots, and their shadows
	for i in 3:
		var b := v(lv.f3.d.blades[i])
		c.draw_rect(Rect2(lv.f3.at + Vector2(b.x - 1, 160), Vector2(2, 48)), Color(0, 0, 0, 0.45))
		var s := blade_p(i)
		c.draw_rect(Rect2(s - Vector2(9, 2), Vector2(18, 5)), Color(0, 0, 0, 0.35))

func _draw_over() -> void:
	if cur == "f1" and k.has("hearth"):
		for i in 16:
			var u := fposmod(t * (0.9 + (i % 4) * 0.2) + i * 0.21, 1.0)
			var z := 3.0 * (1.0 - u) + 1.0
			fxl.draw_rect(Rect2((Vector2(229 + (i * 7) % 22 + sin(u * 7.0 + i) * 2.0, 112 - u * 16.0)).round(), Vector2(z, z)), Color(1.0, 0.86 - u * 0.6, 0.3 - u * 0.2, 1.0 - u * 0.5))
	if cur != "f3": return
	for i in 3:
		var p := blade_p(i) + Vector2(0, -12)
		var top := Vector2(p.x, lv.f3.at.y + 92.0)
		fxl.draw_line(top, p, Color("4a3a30"), 3.0); fxl.draw_line(top, p, Color("7a5c44"), 1.0)
		fxl.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, -8), p + Vector2(4, -8), p + Vector2(13, 6), p + Vector2(0, 13), p + Vector2(-13, 6)]), Color("20242c"))
		fxl.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -7), p + Vector2(3, -7), p + Vector2(11, 5), p + Vector2(0, 11), p + Vector2(-11, 5)]), Color("8d98a8"))
		fxl.draw_polyline(PackedVector2Array([p + Vector2(-11, 5), p + Vector2(0, 11), p + Vector2(11, 5)]), Color("f0f6ff"), 1.0)
	for a in arrows:
		var d: Vector2 = a.v.normalized()
		fxl.draw_line(a.p - d * 12.0, a.p, Color("b89468"), 1.0); fxl.draw_rect(Rect2(a.p - Vector2(1, 1), Vector2(3, 3)), Color("dfe6ee"))

func _draw_gate() -> void:
	var q: float = gate_s.get_meta("k")
	var h := roundf(52.0 * (1.0 - q * 0.86))
	gate_s.draw_rect(Rect2(-8, -h - 42 + 40, 16, 4), Color("14141a"))
	for i in 5:
		var y := -float(i) * 11.0
		if -y > h: continue
	gate_s.draw_rect(Rect2(-6, -h - 34, 12, h + 34 if q < 0.02 else 40.0), Color(0.05, 0.05, 0.07, 0.55))
	for x in [-5, -1, 3]:
		gate_s.draw_rect(Rect2(x, -86, 3, 86 - 70 * q), Color("2a2c36")); gate_s.draw_rect(Rect2(x, -86, 1, 86 - 70 * q), Color("6e7484"))
		gate_s.draw_colored_polygon(PackedVector2Array([Vector2(x, -70 * q), Vector2(x + 3, -70 * q), Vector2(x + 1.5, -70 * q + 5)]), Color("8890a0"))
	for y in range(-80, -8, 16):
		if y < -70 * q - 4 + 0: gate_s.draw_rect(Rect2(-7, y, 14, 3), Color("3c404c"))

func _draw_crack() -> void:
	var c := crack_s
	c.draw_rect(Rect2(-26, -48, 52, 48), Color("4a4e62"))
	for r in 5:
		for x in 4:
			var o := Vector2(-26 + x * 14 - (7 if r % 2 else 0), -48 + r * 10)
			var rc := Rect2(o + Vector2(1, 1), Vector2(12, 8)).intersection(Rect2(-26, -48, 52, 48))
			if rc.size.x > 1: c.draw_rect(rc, Color("5e6480").lerp(Color("48506a"), fposmod(x * 0.37 + r * 0.61, 1.0)))
	var g := 0.6 + 0.4 * sin(t * 2.0)
	c.draw_polyline(PackedVector2Array([Vector2(-6, -46), Vector2(-2, -36), Vector2(-9, -28), Vector2(1, -18), Vector2(-3, -9), Vector2(4, 0)]), Color(0.05, 0.06, 0.1), 3.0)
	c.draw_polyline(PackedVector2Array([Vector2(-6, -46), Vector2(-2, -36), Vector2(-9, -28), Vector2(1, -18), Vector2(-3, -9), Vector2(4, 0)]), Color(0.4, 0.9, 1.0, 0.7 * g), 1.0)
	c.draw_polyline(PackedVector2Array([Vector2(1, -18), Vector2(10, -26), Vector2(16, -24)]), Color(0.05, 0.06, 0.1), 2.0)
	c.draw_polyline(PackedVector2Array([Vector2(-9, -28), Vector2(-18, -22)]), Color(0.05, 0.06, 0.1), 2.0)

## For the quest line and the compass: what is still wanted, and where the way there begins.
func objective() -> Array:
	var need := "%d/6" % (done_n() + gold_n())
	var g := func(f: String, p) -> Vector2:
		if cur == f: return global_position + lv[f].at + (p if p is Vector2 else v(p))
		if cur == "f1": return global_position + (Vector2(464, 100) if f == "f2" else Vector2(640, 264))
		return global_position + lv[cur].at + (Vector2(384, 412) if cur == "f2" else Vector2(104, 112))
	if complete(): return ["Take it all back to the ship", g.call("f1", Vector2(296, 400))]
	if not k.has("key"): return ["Find the cellar key · " + need, g.call("f2", Vector2(480, 402))]
	if not k.has("charts"): return ["Search the upper rooms · " + need, g.call("f2", Vector2(670, 118))]
	if not k.has("horn"): return ["Search the upper rooms · " + need, g.call("f2", Vector2(200, 414))]
	if not k.has("cellar"): return ["Open the cellar hatch · " + need, g.call("f1", Vector2(640, 264))]
	if not k.has("gate"): return ["Find a way through the cellars · " + need, g.call("f3", Vector2(536, 150))]
	for i in 3: if not k.has("g%d" % i): return ["Empty the vault · " + need, g.call("f3", lv.f3.d.coffers[i])]
	if not k.has("seal"): return ["Empty the vault · " + need, g.call("f3", lv.f3.d.relic)]
	if not k.has("crack"): return ["Cold air blows from a cracked wall", g.call("f3", Vector2(536, 254))]
	return ["Find out what lies in the ice", g.call("f3", lv.f3.d.sphere)]
