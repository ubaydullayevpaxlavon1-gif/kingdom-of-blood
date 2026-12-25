extends CharacterBody2D
## Townsfolk: wander near home, chat, look around; when a fight starts nearby they run
## to their own door and hide inside until it is over. Never pile up on each other.

const FolkArt = preload("res://scripts/folk_art.gd")
var Pd: Dictionary = {}
var kid := false
var wk := 0.0
var sl := 0.0
var pose_key := ""
var group: Array = []
var home := Vector2.ZERO
var door := Vector2.ZERO
var target := Vector2.ZERO
var wait := 0.0
var ph := 0.0
var t := 0.0
var seed_v := 0.0
var fs := 1.0
var fear := 0.0
var hidden_t := 0.0
var npc_name := ""
var lines: Array = []
var bubble := ""
var bubble_t := 0.0
var speed := 16.0
var greet_t := 0.0        # a wave and a little bob of the head
var turn_t := 0.0
var prev_fs := 1.0
var startle_t := 0.0      # jumps when a threat appears
# ---- a life of their own: hit points, a day's routine, talk with the neighbours, calls for the guard
var dead := false
var die_t := 0.0
var hp := 30.0
var mhp := 30.0
var swing := 0.0          # (mobs read this off whoever they fight)
var flash := 0.0
var force_work := -1
var plaza := Vector2.INF  # the village fire: market by day, gathering place at dusk
var talk_t := 0.0
var talk_reply := ""
var talk_face: Node2D = null
var help_cd := 0.0
var owl := false          # stays out by the fire after dark
var stuck_t := 0.0
var abed := false         # asleep indoors for the night

const CHAT := ["The bells rang again last night...", "Lock your doors after dark.", "Have you seen the sky? Red as blood.", "My cousin went to the forest. He never came back.", "Bread costs twice what it did.", "They say the Butcher hunts in the east woods."]

func setup(look: Dictionary, pos: Vector2, door_pos: Vector2) -> void:
	Pd = look
	kid = bool(Pd.get("kid", false))
	position = pos
	home = pos
	target = pos
	door = door_pos
	seed_v = randf() * 100.0
	speed = 30.0 if kid else (10.0 if Pd.get("old", false) else 16.0)
	wait = randf() * 3.0

func _ready() -> void:
	add_to_group("villager")
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 3.0
	cs.shape = sh
	cs.position = Vector2(0, -1)
	add_child(cs)
	collision_layer = 4
	collision_mask = 1
	owl = fmod(seed_v * 7.13, 1.0) < 0.18 and not kid
	if npc_name == "" and not kid and not is_in_group("knight"):
		add_to_group("npc_t")

static var PLT: Dictionary = {}
var pl_tex: Array = []      # PixelLab villager: [south, east, north]
var pl_tint := Color.WHITE

static func _pl(n: String) -> Array:
	if not PLT.has(n):
		var a: Array = []
		for v in ["s", "e", "n"]:
			var path := "res://assets/folk/pl_%s_%s.png" % [n, v]
			a.append(load(path) if ResourceLoader.exists(path) else null)
		PLT[n] = a if a[0] != null else []
	return PLT[n]

# ---- the cast (scripts/cast.gd): a figure of his own people, animated frame by frame like Kael
const Cast = preload("res://scripts/cast.gd")
var cast_n := ""
var cast_tex: ImageTexture
var cast_tab: Dictionary = {}
var cast_view := 0
var an := "idle"
var an_t := 0.0
var an_f := 0
var an_at := 0.0
var hurt_t := 0.0
var door_t := 0.0
var cast_h := 0
var cast_moved := false
var body_key := ""

func _cast_name(z: String) -> String:
	match String(Pd.get("model", "")):
		"": return Cast.pick(Pd, z, cast_h)
		"guard": return Cast.guard(z, cast_h)
	return String(Pd.model) if Cast.has(String(Pd.model)) else Cast.pick(Pd, z, cast_h)

func _cast_zone() -> String:
	var z := String(Pd.get("zone", "town"))
	if is_inside_tree():
		var mn = get_tree().get_first_node_in_group("main")
		if mn and mn.get("inside") == null and mn.has_method("zone_at"):
			var a: String = mn.zone_at(home)
			if a != "sea" and (Cast.DYES.has(a) or Cast.PEOPLE.has(a) or not Pd.has("zone") and not Pd.has("model") and Cast.has(a + "_m1")): z = a
	return z

func _mk_cast() -> bool:
	if not Cast.open(): return false
	cast_h = absi(hash(Vector2i(home) + Vector2i(int(seed_v * 0.0), 0)) ^ hash(npc_name + String(Pd.get("role", ""))))
	if String(Pd.get("model", "")) == "" and not is_in_group("knight"): cast_h = absi(cast_h ^ hash(str(Pd.get("skin", "")) + str(Pd.get("top", "")) + str(Pd.get("hair", ""))))
	var z := _cast_zone()
	if npc_name == "Elder Maren": Pd.fem = true
	if npc_name.begins_with("Old "): Pd.old = true
	cast_n = _cast_name(z)
	if not Cast.has(cast_n): return false
	cast_tex = Cast.tex(cast_n)
	cast_tab = Cast.table(cast_n)
	body8 = Node2D.new()
	body8.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body8.material = Cast.mat(cast_n, z, cast_h, {2: "5a4a6a", 4: "7a2a2a", 3: "4a3a5a"} if npc_name == "Elder Maren" else _cast_dye())
	body8.draw.connect(_draw_cast)
	add_child(body8)
	_cast_pick()
	return true

func _cast_dye() -> Dictionary:
	return {}

func _set_an(a: String) -> void:
	if a != an:
		an = a
		an_t = 0.0

## Which animation, which frame, which side is seen. Walking is tied to the ground covered, so feet never slide.
func _cast_pick() -> void:
	var dtm := maxf(0.0, t - an_at)
	an_at = t
	an_t += minf(dtm, 0.2)
	var v := velocity
	var mv := v.length() > 2.0 and not dead
	if mv:
		cast_view = 1 if absf(v.x) > absf(v.y) * 0.9 else (0 if v.y > 0.0 else 2)
	_cast_state(mv, v.length())
	if not cast_tab.has(an): an = "idle"
	var A: Array = cast_tab[an]
	if an == "walk" or an == "run" or an == "limp":
		var cyc := (22.0 if an == "run" else (8.0 if Pd.get("old", false) or an == "limp" else 14.0)) * (0.7 if kid else 1.0)
		an_f = int(wk / 0.45 / cyc * 8.0) % 8
	else:
		an_f = Cast.frame(A, an_t)

func _cast_state(mv: bool, sp: float) -> void:
	if dead: _set_an("die")
	elif startle_t > 0.0: _set_an("startle")
	elif hurt_t > 0.0: _set_an("hurt")
	elif door_t > 0.0: _set_an("open")
	elif mv: _set_an("run" if fear > 0.0 or sp > 34.0 or (kid and sp > 24.0) else ("limp" if hp < mhp * 0.5 else "walk"))
	elif fear > 0.0: _set_an("cower")
	elif greet_t > 0.0 or an in ["wave", "salute", "bow"] and an_t < 0.95:
		_set_an(("bow" if int(Game.flags.get("prologue", 0)) == 1 else "salute") if cast_tab.has("salute") else ("bow" if Pd.get("old", false) or cast_h % 3 == 1 else "wave"))
	elif bubble_t > 0.0 and talk_t <= 0.0: _set_an(_speech())
	else: _cast_leisure()

## How it is said shows in the hands: an outcry, a joke, a finger at the tree line.
func _speech() -> String:
	if cast_tab.has("argue") and (bubble.contains("!") or bubble.contains("Robbery") or bubble.contains("rot")): return "argue"
	if bubble.contains("tree line") or bubble.contains("over there") or bubble.contains("the sky") or bubble.contains("east") : return "point" if an != "point" or an_t < 1.4 else "talk"
	if bubble.contains("Warmer than") or bubble.contains("bake my own") or bubble.contains("Probably"): return "laugh"
	return "talk"

## Hand on the latch first, then in.
func _latch(dt: float) -> bool:
	if cast_n == "" or stuck_t > 4.0: return true
	if door_t <= 0.0:
		door_t = 0.42
		velocity = Vector2.ZERO
		cast_view = 2
		_maybe_redraw()
		return false
	door_t -= dt
	_maybe_redraw()
	return door_t <= 0.0

## Nothing presses: work, warm the hands at the evening fire, sit, look about, stretch, pray, play.
func _cast_leisure() -> void:
	var tt := t + seed_v
	var spot := cast_h % 7
	if npc_name == "" and Game.tod >= 0.66 and plaza != Vector2.INF and plaza != Vector2.ZERO and global_position.distance_to(plaza) < 90.0:
		if fmod(tt, 40.0) < 6.0 and not Pd.get("old", false): _set_an("clap" if spot in [1, 4] else ("cheer" if spot == 0 else "play"))      # a turn about the fire, the rest clap time
		elif not kid and fmod(tt, 13.0) < 1.6: _set_an("drink")
		elif spot == 5 and fmod(tt, 17.0) < 2.5: _set_an("laugh")
		elif spot < 3 or Pd.get("old", false): _set_an("sit")
		else: _set_an("warm")
		if absf(plaza.x - global_position.x) > 20.0:
			cast_view = 1
			fs = 1.0 if plaza.x > global_position.x else -1.0
		else: cast_view = 0 if plaza.y > global_position.y else 2
		return
	if talk_t > 0.0:
		_set_an("listen")
		return
	if cast_tab.has("rest"):              # men of the watch: at ease, leaning on the weapon, eyes on the road
		var g := fmod(tt, 23.0)
		_set_an("look" if g > 4.0 and g < 6.5 else ("rest" if g > 11.0 and g < 20.0 or npc_name.contains("King") else "idle"))
		return
	if kid and fmod(tt, 9.0) > 5.5:
		_set_an("play")
		return
	if Pd.get("work", false) and fmod(tt, 14.0) < 9.0 and Pd.has("role"):
		if an not in ["work", "gather", "drink"]: cast_view = 1 if spot < 5 else 0
		var wt := fmod(tt, 14.0)
		# three strokes of work, then bend for what is lying there; now and then a draught of water
		_set_an("drink" if wt > 7.4 and spot % 2 == 0 else ("gather" if wt > 4.6 and wt < 7.3 and String(Pd.get("role", "")) not in ["smith", "miner"] else "work"))
		return
	var lk := fmod(tt, 17.0)
	if lk > 3.0 and lk < 5.5: _set_an("look")
	elif lk > 7.0 and lk < 8.3 and String(Pd.get("role", "")) in ["forager", "child", "shepherd", "porter"]: _set_an("gather")
	elif lk > 13.0 and lk < 14.6 and not kid and spot == 2: _set_an("drink")
	elif lk > 10.0 and lk < 11.35 and not npc_name.contains("King"): _set_an("stretch")
	elif String(Pd.get("role", "")) in ["monk", "mourner"] and lk > 11.5: _set_an("pray")
	else: _set_an("idle")

func _cast_xf() -> Transform2D:
	var gp := global_position
	var rs := 1.18 if get("champion") == true else 1.0
	return Transform2D(0.0, Vector2((fs if cast_view == 1 or dead else 1.0) * rs, rs), 0.0, Vector2(0, 2) + (gp.round() - gp))

func _draw_cast() -> void:
	var mod := pl_tint
	if flash > 0.0: mod = Color(2.2, 1.5, 1.5)
	if dead: mod.a = 1.0 - clampf((die_t - 16.0) / 3.0, 0.0, 1.0)
	Cast.draw(body8, cast_tex, cast_n, cast_view, cast_tab[an], an_f, _cast_xf(), mod)

func _mk8() -> void:
	if _mk_cast(): return
	# PixelLab townsfolk (slim, properly proportioned) when their art is present; the indexed 8-bit sheets otherwise
	var own := String(Pd.get("model", ""))   # a named PixelLab character (king, general...): drawn untinted
	var model := own if own != "" else ("woman" if Pd.get("fem", false) else "man")
	pl_tex = _pl(model)
	if pl_tex.is_empty():
		own = ""
		pl_tex = _pl("man")
	if not pl_tex.is_empty():
		var top := FolkArt._c(Pd.get("robe", Pd.get("top", "8a7a6a")))
		pl_tint = Color.WHITE.lerp(Color(top.r * 1.6, top.g * 1.6, top.b * 1.6), 0.22)
		if Pd.get("old", false): pl_tint = pl_tint.lerp(Color(0.9, 0.9, 0.92), 0.4)
		if own != "": pl_tint = Color.WHITE
		body8 = Node2D.new()
		body8.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		body8.draw.connect(_draw_pl)
		add_child(body8)
		return
	f8 = FolkArt.tex_for(Pd)
	body8 = Node2D.new()
	body8.material = FolkArt.material_for(Pd)
	body8.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body8.draw.connect(_draw8)
	add_child(body8)

var f8: Texture2D = null
var body8: Node2D = null
var view8 := 0
var vel8 := Vector2.ZERO

func _draw_pl() -> void:
	var v := velocity
	var mv := v.length() > 2.0
	if mv:
		view8 = 1 if absf(v.x) > absf(v.y) * 0.8 else (0 if v.y > 0.0 else 2)
	elif sl > 0.0:
		view8 = 1
	var tex: Texture2D = pl_tex[view8] if pl_tex[view8] != null else pl_tex[0]
	var sc := 0.72 if kid else 1.0
	var gp := global_position
	var base := Vector2(0, 2).round() + (gp.round() - gp)
	var sx := fs if view8 == 1 else 1.0
	var work := 0
	if sl > 0.0: work = 1 if int((t + seed_v) * 3.0) % 2 == 0 else 2
	if force_work >= 0: work = force_work
	var rot := 0.0
	if dead:
		rot = -PI * 0.5 * fs * minf(1.0, die_t * 3.0)     # falls to the ground
		mv = false
	var xf := Transform2D(rot, Vector2(sc * sx, sc), 0.0, base)
	body8.draw_set_transform_matrix(xf)
	var mod := pl_tint
	if flash > 0.0: mod = Color(2.0, 1.4, 1.4)
	if dead: mod.a = 1.0 - clampf((die_t - 16.0) / 3.0, 0.0, 1.0)
	if fear > 0.0 and not mv: mod = mod.lerp(Color(1.2, 1.2, 1.2), 0.3 * float(int(t * 8.0) % 2))
	var A := _anim(mv, work)
	if A.has("dy"):
		body8.draw_set_transform_matrix(Transform2D(rot, Vector2(sc * sx, sc), 0.0, base + Vector2(0, roundf(A["dy"]))))
	A.merge({"ph": wk * 2.0, "mv": mv, "stride": 1.4 if fear <= 0.0 else 2.2, "lift": 1.2 if fear <= 0.0 else 2.0, "hip": 0.64, "bob": 0.8,
		"br": round(sin((t + seed_v) * 2.0) * 0.5) if not mv else 0.0, "mod": mod, "head": 0.25})
	Puppet.draw(body8, tex, A)
	body8.draw_set_transform(Vector2.ZERO)
	if not dead:
		FolkArt.tool(body8, String(Pd.get("wpn", "none")), view8, work, Transform2D(0.0, Vector2(sc * sx, sc), 0.0, base + Vector2(0, -2)))

## Townsfolk body language: breathing, glancing about, stretching, talking with their hands, waving at
## Kael, starting at danger, cowering, fleeing bent double, turning round.
func _anim(mv: bool, work: int) -> Dictionary:
	var A := {"lean": 0.08 if work == 2 else 0.0}
	var tt := t + seed_v
	if turn_t > 0.0:
		A["sxk"] = 0.7 * sin(turn_t / 0.12 * PI)
	if startle_t > 0.0:
		var sk := sin(startle_t / 0.35 * PI)
		A["dy"] = -3.0 * sk
		A["arms"] = sk
		A["sq"] = 1.0 + 0.08 * sk
		return A
	if fear > 0.0:
		if mv:
			A["lean"] = 0.2                        # running bent double, head down
			A["arms"] = -0.6
			A["hy"] = 1
		else:
			A["kneel"] = 0.35                      # cowering, arms over the head, shaking
			A["arms"] = 0.9
			A["hy"] = 1
			A["shake"] = 1 if int(t * 24.0) % 2 == 0 else 0
		return A
	if mv:
		A["lean"] = 0.05
		if kid:
			A["dy"] = -absf(sin(wk * 1.2)) * 1.5
		return A
	if greet_t > 0.0:
		# a wave: arm up and down, a nod, a little bob
		A["arms"] = 0.5 + 0.5 * sin(greet_t * 18.0)
		A["hy"] = 1 if greet_t > 0.6 and greet_t < 0.8 else 0
		A["sq"] = 1.0 + 0.03 * sin(greet_t * 9.0)
		return A
	if bubble_t > 0.0:
		# talking: hands moving with the words, the head bobbing
		A["arms"] = 0.35 * maxf(0.0, sin(tt * 7.0))
		A["hy"] = int(round(maxf(0.0, sin(tt * 5.0))))
		A["lean"] = 0.04 * sin(tt * 2.0)
		return A
	A["sq"] = 1.0 + 0.02 * sin(tt * 1.9)
	var lk := fmod(tt, 9.0)
	if lk < 1.3: A["hx"] = 1                          # glance one way...
	elif lk > 3.0 and lk < 4.2: A["hx"] = -1          # ...and the other
	elif lk > 6.0 and lk < 7.0:
		A["arms"] = 0.7                               # a stretch, back arched
		A["lean"] = -0.06
		A["sq"] = 1.04
	elif kid and lk > 7.5:
		A["dy"] = -absf(sin(tt * 9.0)) * 2.0          # children hop on the spot
	if Pd.get("old", false):
		A["lean"] = A.get("lean", 0.0) + 0.08         # the old stoop
	return A

func _draw8() -> void:
	var v := velocity
	var mv := v.length() > 2.0
	if mv:
		vel8 = v
		view8 = 1 if absf(v.x) > absf(v.y) * 0.8 else (0 if v.y > 0.0 else 2)
	elif sl > 0.0:
		view8 = 1
	var fi := 0
	var work := 0
	if fear > 0.0 and not mv:
		fi = 6
	elif mv:
		fi = int(floor(wk / (PI * 0.5))) % 4
	elif sl > 0.0:
		work = 1 if int((t + seed_v) * 3.0) % 2 == 0 else 2
		fi = 3 + work
	else:
		fi = 7 if fmod(t + seed_v, 1.6) > 0.8 else 0
	var sc := 0.75 if kid else 1.0
	var hop := 0.0
	if kid and mv:
		hop = absf(sin(wk * 1.2)) * 1.5
	var gp := global_position
	var base := Vector2(0, 2 - hop).round() + (gp.round() - gp)
	var xf := Transform2D(0.0, Vector2(sc * (fs if view8 == 1 else 1.0), sc), 0.0, base)
	if view8 == 2:
		FolkArt.tool(body8, String(Pd.get("wpn", "none")), view8, work, xf)
	FolkArt.draw(body8, f8, view8, fi, xf)
	if view8 != 2:
		FolkArt.tool(body8, String(Pd.get("wpn", "none")), view8, work, xf)

func _physics_process(dt: float) -> void:
	t += dt
	if dead:
		die_t += dt
		if die_t > 19.5:
			group.erase(self)
			queue_free()
		elif int(die_t * 12.0) != int((die_t - dt) * 12.0) and die_t < 1.0:
			queue_redraw()
		if body8:
			if cast_n != "": _cast_pick()
			body8.queue_redraw()
		return
	var pl = get_tree().get_first_node_in_group("player")
	if pl and pl.global_position.distance_squared_to(global_position) > 450.0 * 450.0:
		return
	flash = maxf(0.0, flash - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	help_cd = maxf(0.0, help_cd - dt)
	if hp < mhp and fear <= 0.0:
		hp = minf(mhp, hp + dt * 0.5)
	if talk_t > 0.0:
		talk_t -= dt
		if talk_t <= 0.0 and talk_reply != "":
			say(talk_reply)
			bubble_t = 3.2
			talk_reply = ""
	if is_instance_valid(talk_face) and velocity.length() < 2.0 and bubble_t > 0.0:
		fs = 1.0 if talk_face.global_position.x >= global_position.x else -1.0
		view8 = 1
		cast_view = 1
	bubble_t = maxf(0.0, bubble_t - dt)
	greet_t = maxf(0.0, greet_t - dt)
	turn_t = maxf(0.0, turn_t - dt)
	startle_t = maxf(0.0, startle_t - dt)
	if fs != prev_fs:
		turn_t = 0.12
		prev_fs = fs
	if hidden_t > 0.0:
		hidden_t -= dt
		if hidden_t <= 0.0:
			if _threat():
				hidden_t = 4.0
			elif npc_name == "" and _bedtime():
				hidden_t = 5.0          # still night: asleep behind the shutters
			elif abed:
				abed = false
				visible = true
				position = door
				target = home
				wait = 0.0
				say(["Another day...", "Morning.", "Up with the sun.", "*yawn*"][randi() % 4])
			else:
				visible = true
				fear = 0.0
				position = door
				target = home
				say("Is it over?")
				greeted = false
		return
	threat_t -= dt
	if threat_t <= 0.0:
		threat_t = 0.3
		threat_c = _threat()
	if threat_c and npc_name == "":
		if fear <= 0.0 and help_cd <= 0.0:
			help_cd = 6.0
			var mh = get_tree().get_first_node_in_group("main")
			if mh and mh.has_method("call_help") and mh.call_help(global_position, self):
				say(["Guards! Guards!", "Knights! Help us!", "To arms! Monsters!", "Sir knight, over here!"][randi() % 4])
				bubble_t = 2.4
				startle_t = 0.35
				fear = 3.0
		if fear <= 0.0:
			var mb = get_tree().get_first_node_in_group("main")
			if mb and mb.blood_moon:
				say(["Bar the doors!", "The moon is red...", "Inside, now!", "Seal the door!"][randi() % 4])
			elif Game.curse >= 60.0:
				say(["Stay back!", "Your eyes... they're red!", "Cursed one!", "Don't touch me!"][randi() % 4])
			else:
				say(["Help!", "Run!", "Monsters!", "Guards!"][randi() % 4])
		if fear <= 0.0:
			startle_t = 0.35
		fear = 3.0
	var mv := Vector2.ZERO
	if fear <= 0.0 and npc_name == "" and _bedtime() and not abed:
		# evening is over: home to bed
		var dh := door - global_position
		if dh.length() < 6.0 or (dh.length() < 48.0 and stuck_t > 0.8) or stuck_t > 4.0:
			if not _latch(dt): return
			door_t = 0.0
			abed = true
			visible = false
			hidden_t = 5.0
			return
		mv = dh.normalized() * speed * 1.3
		target = door
		wait = 0.0
	elif fear > 0.0:
		fear -= dt
		var d := door - global_position
		if d.length() < 6.0 or (d.length() < 48.0 and stuck_t > 0.8) or stuck_t > 4.0:
			if not _latch(dt): return
			door_t = 0.0
			visible = false
			hidden_t = 6.0 + randf() * 4.0
			return
		mv = d.normalized() * 44.0
	else:
		var d := target - global_position
		if d.length() > 3.0 and wait <= 0.0:
			mv = d.normalized() * speed
		else:
			wait -= dt
			if wait <= 0.0 and d.length() <= 3.0:
				wait = 2.0 + randf() * 4.0
				target = _next_spot()
			if pl and not greeted and npc_name == "" and pl.global_position.distance_squared_to(global_position) < 34.0 * 34.0:
				greeted = true
				_greet()
			elif randf() < dt * 0.04 and bubble_t <= 0.0 and npc_name == "":
				say(CHAT[randi() % CHAT.size()])
	# separation from other people
	for o in group:
		if o == self or not o.visible:
			continue
		var dd: Vector2 = global_position - o.global_position
		var m := 6.0 if (kid or o.kid) else 9.0
		if dd.length() < m:
			mv += (dd.normalized() if dd.length() > 0.01 else Vector2.RIGHT.rotated(randf() * TAU)) * (m - dd.length()) * 12.0
	velocity = mv
	var mn := get_tree().get_first_node_in_group("main")
	if mn and mv.length() > 0.5 and mn.water_at(global_position + mv.normalized() * 8.0) > 0:
		velocity = Vector2.ZERO
		target = home
	if mv.length() > 2.0:
		fs = 1.0 if mv.x >= 0.0 else -1.0
		wk += mv.length() * dt * 0.45
	sl = 0.2 if Pd.get("work", false) and mv.length() < 2.0 and sin(t * 3.4 + seed_v) > 0.6 else 0.0
	# standing still needs no collision solve
	if velocity.length_squared() > 0.25:
		var p0 := global_position
		move_and_slide()
		# walking into a wall (the door is round the side of the house): count it, slip in once close
		if global_position.distance_to(p0) < mv.length() * dt * 0.35:
			stuck_t += dt
		else:
			stuck_t = maxf(0.0, stuck_t - dt)
	else:
		stuck_t = 0.0
	_maybe_redraw()

## The day of a townsman: out of the house at dawn, at work or about the square by day, round the
## village fire at dusk, then home to bed - only the night owls linger by the flames.
func _bedtime() -> bool:
	var tod := Game.tod
	var mn = get_tree().get_first_node_in_group("main")
	if mn and (mn.inside != null or mn.get("cine_on")):
		return false
	if kid:
		return tod > 0.8 or tod < 0.25
	if owl:
		return tod > 0.97 or tod < 0.24
	return tod > 0.86 or tod < 0.23

func _next_spot() -> Vector2:
	if npc_name != "":
		return home + Vector2(randf_range(-40, 40), randf_range(-14, 20))
	if plaza == Vector2.INF:
		var mn = get_tree().get_first_node_in_group("main")
		plaza = mn.plaza_near(home) if mn and mn.has_method("plaza_near") else Vector2.ZERO
	var tod := Game.tod
	var go_plaza := 0.0
	if tod > 0.3 and tod < 0.68:
		go_plaza = 0.15 if Pd.get("work", false) else 0.4     # errands, market, the well
	elif tod >= 0.68:
		go_plaza = 0.75                                       # supper's done: everyone to the fire
	if plaza != Vector2.ZERO and randf() < go_plaza:
		var a := randf() * TAU
		return plaza + Vector2(cos(a), sin(a) * 0.6) * randf_range(40.0, 72.0)
	return home + Vector2(randf_range(-40, 40), randf_range(-14, 20))

const CONVO := [
	["Did you hear the bells last night?", "Aye. Three times. Never a good sign."],
	["The forest folk turned our traders back again.", "Let them rot behind their trees."],
	["They say the desert king hoards water like gold.", "And the snow lords hoard everything else."],
	["Is it true the King knighted a farm boy?", "Kael of Ölland. No farm boy - he fought at the border."],
	["My boy wants to join the knights.", "Better a live farmer than a dead knight."],
	["The knights chased off three of those things yesterday.", "Three. And how many more in the dark?"],
	["Fresh bread at the baker's!", "At that price? I'll bake my own."],
	["The east well tastes of iron.", "Iron, or blood?"],
	["Japan's gone dark, the sailors say. Overrun.", "Hush. Don't speak of it after dusk."],
	["Will the four kingdoms ever stand together?", "When the sun rises in the west."],
	["Lovely evening.", "Enjoy it. They don't last."],
	["Did the Marshal raise the levy again?", "Two sacks of grain a house. Robbery."],
	["The fire's warm tonight.", "Warmer than the King's purse."],
	["Watch the tree line - something moved.", "Probably a deer. Probably."]]

## Strike up a word with a neighbour standing close by; otherwise mutter something to the street.
func _chat() -> void:
	for o in group:
		if o == self or not is_instance_valid(o) or not o.visible or o.dead or o.fear > 0.0 or o.talk_t > 0.0 or o.bubble_t > 0.0:
			continue
		if o.velocity.length() > 2.0 or o.global_position.distance_to(global_position) > 44.0:
			continue
		var c: Array = CONVO[randi() % CONVO.size()]
		say(c[0])
		bubble_t = 3.0
		talk_face = o
		o.talk_face = self
		o.talk_reply = c[1]
		o.talk_t = 2.6
		o.wait = maxf(o.wait, 6.0)
		wait = maxf(wait, 6.0)
		return
	if randf() < 0.35:
		say(CHAT[randi() % CHAT.size()])

## A mob's blow. Folk have little to stand on: they shriek, run and call the guard.
func take_hit(d: float, from: Vector2, attacker: Node = null, _unblockable := false) -> void:
	if dead or not visible:
		return
	hp -= d
	flash = 0.12
	hurt_t = 0.3
	var mn = get_tree().get_first_node_in_group("main")
	var dir := (global_position - from).normalized()
	position += dir * 6.0
	if mn:
		mn.blood(global_position + Vector2(0, -10), 4)
		mn.popup(global_position + Vector2(0, -28), str(int(d)), false, Color(0.95, 0.5, 0.4))
	Sfx.play("hurt")
	fear = 3.0
	startle_t = 0.2
	if mn and mn.has_method("call_help"):
		mn.call_help(global_position, self)
	if hp <= 0.0:
		_die(attacker)
	else:
		say(["Aaagh!", "Help me!", "Mercy!", "It's got me!"][randi() % 4])
	queue_redraw()

func _die(_attacker: Node) -> void:
	dead = true
	hp = 0.0
	die_t = 0.0
	bubble_t = 0.0
	velocity = Vector2.ZERO
	remove_from_group("npc_t")
	remove_from_group("villager")
	add_to_group("fallen")
	for c in get_children():
		if c is CollisionShape2D:
			c.set_deferred("disabled", true)
	var mn = get_tree().get_first_node_in_group("main")
	if mn:
		mn.blood(global_position, 10)
		mn.popup(global_position + Vector2(0, -34), "SLAIN", true, Color(0.85, 0.2, 0.2))
	Sfx.play("die")
	for o in group:
		if is_instance_valid(o) and o != self and not o.dead and o.global_position.distance_to(global_position) < 120.0:
			o.say(["No! NO!", "They killed him!", "Murderers!", "Gods, no..."][randi() % 4])
	queue_redraw()

func _maybe_redraw() -> void:
	# redraw only on screen and only when the pose actually changes (~12 fps animation)
	var vr := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not vr.grow(40).has_point(global_position):
		return
	if cast_n != "" and body8:
		_cast_pick()
		var bk := "%s%d|%d|%d|%d|%d" % [an, an_f, cast_view, int(fs), int(flash > 0.0), int(startle_t > 0.0)]
		if bk != body_key or velocity.length_squared() > 0.25 or cast_moved:
			body_key = bk
			body8.queue_redraw()
		cast_moved = velocity.length_squared() > 0.25
		var ck := "%s|%d|%d" % [bubble, int(bubble_t * 8.0) if bubble_t < 0.6 else 99, int(hp)]
		if ck != pose_key:
			pose_key = ck
			queue_redraw()
		return
	var fast := greet_t > 0.0 or turn_t > 0.0 or startle_t > 0.0 or (fear > 0.0 and velocity.length() < 2.0)
	var k := "%d|%d|%d|%d|%d|%d|%d|%d" % [int((t + seed_v) * (24.0 if fast else 8.0)), int(wk * 4.0), int(fs), int(sl * 10), int(bubble_t > 0.0), int(fear > 0.0), force_work, int(flash > 0.0) + int(hp)]
	if k != pose_key:
		pose_key = k
		queue_redraw()

func _threat() -> bool:
	# Blood Moon nights: every door in the village is barred and sealed, the streets stand empty
	var mn = get_tree().get_first_node_in_group("main")
	if mn and mn.blood_moon and npc_name == "" and mn.inside == null:
		return true
	if mn and mn.get("wander") and npc_name == "" and mn.wander.feared(global_position):
		return true
	# a deeply cursed Kael frightens ordinary folk: they shrink away and bolt for their doors
	if Game.curse >= 60.0 and npc_name == "" and mn and mn.player and mn.player.global_position.distance_to(global_position) < 70.0:
		return true
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.aggro and e.global_position.distance_squared_to(global_position) < 14400.0:
			return true
	return false

const VXV := {"m": ["m1", "m2", "m3", "m4", "m5", "m6"], "f": ["f1", "f2", "f3", "f4"], "e": ["e1", "e2", "e3", "e4"], "c": ["c1", "c2", "c3", "c4"], "g": ["g1", "g2", "g3", "g4"]}
const VXRL := {"farmer": ["m7"], "woodcut": ["m8"], "hunter": ["m9"], "fisher": ["m10"], "miner": ["m11"], "merchant": ["m12"], "sweeper": ["f5"], "mourner": ["f6", "f7"], "monk": ["f14"]}
var greeted := false
var threat_t := randf() * 0.3
var threat_c := false

## Speak a recorded greeting that fits who this person is.
func _greet() -> void:
	greet_t = 1.0
	var role: String = Pd.get("role", "")
	var g := "c" if kid else ("e" if Pd.get("old", false) else ("f" if Pd.get("fem", false) else "m"))
	if Game.night() > 0.5 and not kid and randf() < 0.5:
		g = "g" if not Pd.get("fem", false) else g
	var pool: Array = VXRL[role] if VXRL.has(role) and randf() < 0.6 else VXV[g]
	var id: String = pool[randi() % pool.size()]
	var txt := Voice.say_at(id, global_position, "vill", 2.5)
	if txt != "":
		say(txt)
		bubble_t = 4.0

func say(s: String) -> void:
	bubble = s
	bubble_t = 2.8

func _draw() -> void:
	var sc: float = Pd.get("s", 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.33))
	Puppet.disc(self, Vector2(0, 2), 6.0 * sc, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)
	var hop := 0.0
	if kid and velocity.length() > 2.0:
		hop = absf(sin(wk * 1.2)) * 1.5
	if body8 == null and Game.hero8 and not Pd.is_empty():
		_mk8()
	if body8:
		body8.queue_redraw()
	else:
		VillArt.draw(self, {"t": t + seed_v, "wk": wk, "mv": velocity.length() > 2.0, "sl": sl, "stun": fear > 0.0 and velocity.length() < 2.0}, Pd, fs, false, Transform2D(0.0, Vector2(0, 3 - hop)))
	draw_set_transform(Vector2.ZERO)
	if hp < mhp and not dead and hp > 0.0:
		var bw := 14.0
		var hy := -30.0 * float(Pd.get("s", 1.0)) if cast_n == "" else (-30.0 if kid else -40.0)
		draw_rect(Rect2(-bw / 2.0 - 1.0, hy - 1.0, bw + 2.0, 3.0), Color(0.05, 0.03, 0.03, 0.8))
		draw_rect(Rect2(-bw / 2.0, hy, bw * hp / mhp, 1.0), Color(0.85, 0.2, 0.18) if not is_in_group("knight") else Color(0.45, 0.7, 1.0))
	if bubble_t > 0.0 and bubble != "":
		var f: Font = Game.font_s
		var sz := 8
		var lines: Array = []
		var line := ""
		for word in bubble.split(" "):
			var tst := word if line == "" else line + " " + word
			if f.get_string_size(tst, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 110.0 and line != "":
				lines.append(line)
				line = word
			else:
				line = tst
		if line != "":
			lines.append(line)
		var w := 0.0
		for l in lines:
			w = maxf(w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x)
		var y := (-26.0 * float(Pd.get("s", 1.0)) if cast_n == "" else (-26.0 if kid else -36.0)) - 4.0 - (lines.size() - 1) * 9.0
		var a := minf(1.0, bubble_t * 2.0)
		draw_rect(Rect2(-w / 2.0 - 3.0, y - 9.0, w + 6.0, 9.0 * lines.size() + 3.0), Color(0.06, 0.04, 0.05, 0.85 * a))
		Puppet.poly(self, PackedVector2Array([Vector2(-2, y - 6 + 9.0 * lines.size()), Vector2(3, y - 6 + 9.0 * lines.size()), Vector2(0, y - 2 + 9.0 * lines.size())]), Color(0.06, 0.04, 0.05, 0.85 * a))
		for i in lines.size():
			var lw := f.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
			draw_string(f, Vector2(-lw / 2.0, y + i * 9.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.94, 0.89, 0.75, a))
