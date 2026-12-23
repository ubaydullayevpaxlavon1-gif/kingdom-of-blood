extends Node2D
## Stealth: how well Kael can be seen and heard, what every foe makes of it (scripts/enemy.gd asks here), the gauges
## over their heads, the sight cones while he crouches, the hidden blade [F] and the executions [F].
## Seen = in front of them, in the light, in the open. Hidden = behind them, in tall grass, behind a wall, in the dark.

var main: Node
var pl: Node2D
var t := 0.0
var vis := 1.0              # 1 = plain as day · 0.06 = nothing but grass moving
var noise := 0.0            # how far his steps carry, px
var bang := 0.0             # a sudden noise (a swing, a dash) dying away
var dark := 0.0
var grass := false
var lit := 0.0
var lit_t := 0.0
var blade = null            # the foe the hidden blade can reach now
var prey = null             # the foe marked for an execution
var zoom := 1.0
var cine := 0.0             # letterbox and dimmed edges while the blade works
var hunted := 0             # how many are after him
var cones: Array = []
var cone_t := 0.0
var under: Node2D
var last_state := ""
const F_KILL := 27.0
const F_EXEC := 40.0

func _ready() -> void:
	z_index = 21
	under = Node2D.new()
	under.z_index = -4
	under.draw.connect(_draw_cones)
	add_child(under)

func on() -> bool:
	return pl != null and not pl.dead and pl.sailing == null and not pl.riding and main.inside == null and not (main.mine and main.mine.has_method("ko_player"))

## Can a and b see each other? Walls, houses, tree trunks and crates are in the way; people are not.
func los(a: Vector2, b: Vector2) -> bool:
	return ray(a, b) >= 0.999

func ray(a: Vector2, b: Vector2) -> float:
	var sp := get_world_2d().direct_space_state
	var ex: Array[RID] = []
	for i in 5:
		var q := PhysicsRayQueryParameters2D.create(a + Vector2(0, -3), b + Vector2(0, -3), 1, ex)
		var h := sp.intersect_ray(q)
		if h.is_empty(): return 1.0
		if h.collider is StaticBody2D:
			return clampf((h.position - a - Vector2(0, -3)).length() / maxf(1.0, a.distance_to(b)), 0.0, 0.998)
		ex.append(h.rid)
	return 1.0

func make_noise(r: float) -> void:
	bang = maxf(bang, r)

## One foe has him: those close enough to hear the shout come looking.
func shout(e: Node2D) -> void:
	for o in get_tree().get_nodes_in_group("enemy"):
		if o == e or o.dead or o.aggro or o.get("seen") == null: continue
		if o.global_position.distance_to(e.global_position) < 105.0:
			o.seen = maxf(o.seen, 0.62)
			o.last_pos = pl.global_position
			o.invest_t = maxf(o.invest_t, 5.0)

func _physics_process(dt: float) -> void:
	t += dt
	pl = main.player
	if pl == null: return
	bang = maxf(0.0, bang - dt * 260.0)
	if not on():
		vis = 1.0; noise = 0.0; blade = null; prey = null
		if pl.crouch: pl.crouch = false
		cine = move_toward(cine, 0.0, dt * 4.0); zoom = move_toward(zoom, 1.0, dt * 1.5)
		return
	# --- the light he stands in
	lit_t -= dt
	if lit_t <= 0.0:
		lit_t = 0.2
		var best := 0.0
		for l in get_tree().get_nodes_in_group("lamp_l"):
			if not l.is_visible_in_tree() or l.energy < 0.25 or l == pl.lantern: continue
			var r: float = 58.0 * l.texture_scale
			var d: float = l.global_position.distance_to(pl.global_position)
			if d < r: best = maxf(best, (1.0 - d / r) * minf(1.0, l.energy) * 1.6)
		lit = clampf(best, 0.0, 1.0)
	var night: float = Game.night() if main.mine == null else 0.45
	if not pl.crouch: lit = maxf(lit, 0.55)          # his own lantern; crouching, he covers it
	dark = night * (1.0 - lit)
	var tg = main.tgrass
	grass = tg != null and tg.skirt != null and tg.skirt.on > 0.35 and main.mine == null
	var sp: float = pl.velocity.length()
	var v := 1.0
	if pl.crouch: v = 0.52 if sp > 8.0 else 0.4
	elif sp > 100.0: v = 1.35
	v *= lerpf(1.0, 0.42, dark)
	if pl.crouch and grass: v = 0.06
	if bang > 60.0: v = maxf(v, 0.7)
	vis = lerpf(vis, v, minf(1.0, dt * 7.0))
	noise = 0.0
	if pl.exec.is_empty() and sp > 12.0:
		noise = 14.0 if pl.crouch else (128.0 if sp > 100.0 else 52.0)
		if main.ground_wet > 0.4: noise *= 0.7         # rain covers his steps
	noise = maxf(noise, bang)
	# --- who is after him, who can be taken
	hunted = 0
	blade = null
	prey = null
	var bd := 1e9
	var pd := 1e9
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead: continue
		var d: Vector2 = pl.global_position - e.global_position
		if e.aggro and d.length() < 420.0: hunted += 1
		if e.get("seen") == null: continue
		if _can_blade(e) and d.length() < bd:
			bd = d.length(); blade = e
		if Game.exec_g >= 100.0 and _can_exec(e) and d.length() < pd:
			pd = d.length(); prey = e
	if not pl.exec.is_empty() or pl.swing > 0.0 or pl.dodge > 0.0 or pl.knock_t > 0.0 or pl.art_t > 0.0 or pl.swimming:
		blade = null; prey = null
	var act: bool = not pl.exec.is_empty()
	cine = move_toward(cine, 1.0 if act else 0.0, dt * 6.0)
	zoom = lerpf(zoom, 1.42 if act else 1.0, minf(1.0, dt * (9.0 if act else 5.0)))
	if absf(zoom - 1.0) < 0.004: zoom = 1.0
	if pl.crouch: main.hud.hint("stealth", "STEALTH", "Crouched, Kael is slow, quiet and hard to see. Stay out of their sight cones: tall grass, walls and darkness hide you. The gauge over a foe fills while he sees you - full, and the fight is on. Slip up behind one who has not noticed you and press F. A whistle (G) while crouched lures a guard to you.")
	cone_t -= dt
	if cone_t <= 0.0:
		cone_t = 0.09
		_cones()
	under.queue_redraw()
	queue_redraw()

func _foot(e: Node2D) -> Vector2:
	return e.foot if e.get("foot") != null else e.global_position

func _can_blade(e: Node2D) -> bool:
	if e.aggro and not is_instance_valid(e.get("npc_t")) or e.is_boss or e.aggro and e.get("foot") != null or e.get("bones_t") != null and e.bones_t > 0.0: return false
	var d: Vector2 = pl.global_position - _foot(e)
	if e.get("foot") != null: return d.length() < 36.0      # up in his tower: a knife thrown from below
	if d.length() > F_KILL + e.rad: return false
	return Vector2.from_angle(e.look_a).dot(d.normalized()) < 0.25 and los(pl.global_position, e.global_position)

## Not everyone earns it: only the wounded, only when the gauge is full; the great ones only while they reel.
func _can_exec(e: Node2D) -> bool:
	if not e.aggro and not e.is_boss or e.get("foot") != null or e.get("bones_t") != null and e.bones_t > 0.0: return false
	var d: float = pl.global_position.distance_to(e.global_position)
	if d > F_EXEC + e.rad: return false
	if e.is_boss: return e.riposte > 0.0
	if not los(pl.global_position, e.global_position): return false
	return e.hp <= e.mhp * (0.35 if e.elite != "" else 0.55)

## [F]. True if it was meant for steel and not for the lock-on.
func press() -> bool:
	if not on(): return false
	if prey != null and is_instance_valid(prey):
		pl.start_exec(prey, "finish")
		return true
	if blade != null and is_instance_valid(blade):
		pl.start_exec(blade, "stealth")
		return true
	return false

## A low whistle out of the dark: whoever hears it comes to look.
func lure() -> void:
	for o in get_tree().get_nodes_in_group("enemy"):
		if o.dead or o.aggro or o.get("seen") == null or not o.sneaky() or o.get("foot") != null: continue
		if o.global_position.distance_to(pl.global_position) < 165.0:
			o.seen = maxf(o.seen, 0.46)
			o.seen_hold = 1.2
			o.last_pos = pl.global_position
			o.invest_t = 6.0

## Somebody saw a man die.
func witness(e: Node2D) -> void:
	for o in get_tree().get_nodes_in_group("enemy"):
		if o == e or o.dead or o.aggro or o.get("seen") == null: continue
		var d: Vector2 = e.global_position - o.global_position
		if d.length() < 130.0 and absf(angle_difference(o.look_a, d.angle())) < 1.05 and los(o.global_position, e.global_position):
			o.seen = maxf(o.seen, 0.8)
			o.last_pos = e.global_position
			o.invest_t = 7.0

# ------------------------------------------------------------------ what he sees of it
func _cones() -> void:
	cones.clear()
	if not pl.crouch or pl.dead: return
	var L: Array = []
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e.aggro or e.is_boss or e.get("seen") == null or not e.visible: continue
		var d: float = e.global_position.distance_to(pl.global_position)
		if d < 270.0: L.append([d, e])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for q in L.slice(0, 7):
		var e = q[1]
		var o: Vector2 = _foot(e)
		var R: float = e.sight() * clampf(0.45 + vis, 0.5, 1.0)
		var pts := PackedVector2Array([o])
		for i in 13:
			var a: float = e.look_a + (i / 6.0 - 1.0) * 1.05
			var to := o + Vector2.from_angle(a) * R * Vector2(1, 0.8)
			var k := 1.0 if e.get("foot") != null else ray(o, to)
			pts.append(o.lerp(to, k))
		cones.append([pts, e])

func _draw_cones() -> void:
	for c in cones:
		if not is_instance_valid(c[1]): continue
		var s: float = c[1].seen
		var col := Color(0.85, 0.9, 1.0).lerp(Color(1.0, 0.82, 0.25), clampf(s * 2.2, 0.0, 1.0)).lerp(Color(1.0, 0.18, 0.1), clampf((s - 0.45) * 2.0, 0.0, 1.0))
		var pts: PackedVector2Array = c[0]
		for i in range(1, pts.size() - 1):
			under.draw_primitive(PackedVector2Array([pts[0], pts[i], pts[i + 1]]), PackedColorArray([Color(col, 0.26 + s * 0.12), Color(col, 0.05), Color(col, 0.05)]), PackedVector2Array())
		under.draw_polyline(pts.slice(1), Color(col, 0.30), 1.0)

func _draw() -> void:
	if pl == null or pl.dead: return
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.dead or e.get("seen") == null or not e.visible: continue
		var near: bool = e.global_position.distance_to(pl.global_position) < 230.0
		if e.is_boss or not near or not pl.exec.is_empty() and pl.exec.e == e: continue
		var top: Vector2 = (e.global_position + Vector2(0, -e.height() - 12.0)).round()
		if not e.aggro and (e.seen > 0.01 or pl.crouch): _gauge(e, top)
		elif e.aggro and e.alert > 0.0: _bang(top + Vector2(0, -3))
	if pl.exec.is_empty():
		if prey != null and is_instance_valid(prey): _mark(prey, "Finish", true)
		elif blade != null and is_instance_valid(blade): _mark(blade, "Silent kill" if blade.get("foot") == null else "Throw a knife", false)

## The gauge: an eye that opens, and under it a bar that fills. Full = he has seen Kael.
func _gauge(e: Node2D, p: Vector2) -> void:
	var s: float = clampf(e.seen, 0.0, 1.0)
	var c := Color("dfe6ee")
	if s > 0.02: c = Color("ffd84a")
	if s >= 0.45: c = Color("ff9a2e")
	if s >= 0.8: c = Color("ff3a22")
	var blink := s >= 0.8 and fmod(t, 0.2) < 0.1
	# bar
	draw_rect(Rect2(p + Vector2(-11, -1), Vector2(22, 5)), Color(0.04, 0.02, 0.03, 0.92))
	draw_rect(Rect2(p + Vector2(-10, 0), Vector2(20, 3)), Color(0.22, 0.18, 0.2, 0.95))
	draw_rect(Rect2(p + Vector2(-10, 0), Vector2(roundf(20.0 * s), 3)), Color.WHITE if blink else c)
	if s > 0.03: draw_rect(Rect2(p + Vector2(-10, 0), Vector2(roundf(20.0 * s), 1)), c.lightened(0.45))
	draw_rect(Rect2(p + Vector2(-1, 0), Vector2(1, 3)), Color(0, 0, 0, 0.45))      # half way: he comes to look
	# eye
	var q := p + Vector2(0, -7)
	var o := 1 if s < 0.02 else (2 if s < 0.45 else 3)
	for x in range(-6, 7):
		var h := roundf(o * (1.0 - pow(absf(x) / 6.5, 2.0)))
		draw_rect(Rect2(q + Vector2(x, -h - 1), Vector2(1, h * 2 + 3)), Color(0.04, 0.02, 0.03, 0.9))
	for x in range(-5, 6):
		var h2 := roundf(o * (1.0 - pow(absf(x) / 5.6, 2.0)))
		if h2 > 0: draw_rect(Rect2(q + Vector2(x, -h2), Vector2(1, h2 * 2 + 1)), c)
		else: draw_rect(Rect2(q + Vector2(x, 0), Vector2(1, 1)), c)
	if o > 1:
		var lk := roundf(cos(e.look_a) * 1.6)
		draw_rect(Rect2(q + Vector2(lk - 1, -1), Vector2(3, 3)), Color(0.08, 0.03, 0.04))
	if s >= 0.45 or e.invest_t > 0.0 and s > 0.05:
		# the question he is asking himself
		var w := q + Vector2(10, -6 + roundf(sin(t * 6.0)))
		for r in [Rect2(0, 0, 4, 2), Rect2(3, 1, 2, 3), Rect2(1, 4, 3, 2), Rect2(1, 7, 2, 2)]:
			draw_rect(Rect2(w + r.position - Vector2(1, 1), r.size + Vector2(2, 2)), Color(0.04, 0.02, 0.03, 0.9))
		for r in [Rect2(0, 0, 4, 2), Rect2(3, 1, 2, 3), Rect2(1, 4, 3, 2), Rect2(1, 7, 2, 2)]:
			draw_rect(Rect2(w + r.position, r.size), c)

func _bang(p: Vector2) -> void:
	draw_rect(Rect2(p + Vector2(-3, -13), Vector2(6, 15)), Color(0.05, 0.01, 0.02, 0.95))
	draw_rect(Rect2(p + Vector2(-2, -12), Vector2(4, 8)), Color("ff3a22"))
	draw_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 3)), Color("ff3a22"))
	draw_rect(Rect2(p + Vector2(-2, -12), Vector2(1, 8)), Color("ffb0a0"))

func _mark(e: Node2D, txt: String, fin: bool) -> void:
	var c := Color("ff4030") if fin else Color("e8e2d2")
	var g: Vector2 = e.global_position
	var pu := 0.5 + 0.5 * sin(t * 7.0)
	draw_set_transform(_foot(e), 0.0, Vector2(1, 0.5))
	draw_arc(Vector2.ZERO, 13.0 + e.rad * 0.4 + pu * 2.0, 0, TAU, 28, Color(c, 0.9), 1.5)
	draw_set_transform(Vector2.ZERO)
	var p: Vector2 = (g + Vector2(0, -e.height() - (30.0 if not fin else 20.0))).round()
	if fin:
		skull(self, p + Vector2(0, -12), 1.0, Color("ff5a40").lerp(Color("ffe0c0"), pu))
	var f: Font = Game.font_s
	var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 18.0
	draw_rect(Rect2(p + Vector2(-w / 2.0, -4), Vector2(w, 13)), Color(0.03, 0.02, 0.02, 0.9))
	draw_rect(Rect2(p + Vector2(-w / 2.0, -4), Vector2(w, 13)), Color(c, 0.75), false, 1.0)
	draw_rect(Rect2(p + Vector2(-w / 2.0 + 2, -2), Vector2(9, 9)), c)
	draw_string(f, p + Vector2(-w / 2.0 + 4, 5), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.08, 0.03, 0.03))
	draw_string(f, p + Vector2(-w / 2.0 + 14, 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("f3e6c0"))

static func skull(ci: CanvasItem, p: Vector2, k: float, c: Color) -> void:
	var rows := ["..#####..", ".#######.", "#########", "##..#..##", "##..#..##", "####.####", ".#######.", "..#.#.#..", "..#.#.#.."]
	for pass_ in 2:
		for y in rows.size():
			for x in 9:
				if rows[y][x] != "#": continue
				if pass_ == 0: ci.draw_rect(Rect2(p + Vector2(x - 5.5, y - 5.5) * k, Vector2(3, 3) * k), Color(0.05, 0.01, 0.02, 0.9))
				else: ci.draw_rect(Rect2(p + Vector2(x - 4.5, y - 4.5) * k, Vector2(1, 1) * k), c)

# ------------------------------------------------------------------ on the HUD
func draw_hud(h: Node) -> void:
	if pl == null: return
	# the execution gauge: a skull that fills with blood
	var p := Vector2(152, 28)
	var g: float = clampf(Game.exec_g / 100.0, 0.0, 1.0)
	var full := g >= 1.0
	h.bars.draw_circle(p, 9.0, Color(0.04, 0.02, 0.03, 0.9))
	h.bars.draw_arc(p, 8.5, 0, TAU, 28, Color("6a5030"), 1.0)
	if g > 0.0: h.bars.draw_arc(p, 8.5, -PI / 2.0, -PI / 2.0 + TAU * g, 28, Color("ff3a22") if not full else Color(1.0, 0.6 + 0.3 * sin(t * 8.0), 0.3), 2.0)
	var sc := Color("5a4a48").lerp(Color("d8d0c0"), g * 0.6)
	if full: sc = Color("ff5a40").lerp(Color("ffe8c8"), 0.5 + 0.5 * sin(t * 6.0))
	skull(h.bars, p, 1.0, sc)
	if full: h._txt("F", p + Vector2(11, 3), Color("ff9a70"))
	# how hidden he is
	if on() and pl.crouch:
		var st := "HIDDEN"
		var c := Color("8fd0a0")
		var worst := 0.0
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.get("seen") != null and not e.dead and not e.aggro and e.global_position.distance_to(pl.global_position) < 260.0: worst = maxf(worst, e.seen)
		if hunted > 0: st = "HUNTED"; c = Color("ff4a30")
		elif worst > 0.45: st = "SUSPECTED"; c = Color("ff9a2e")
		elif vis > 0.6: st = "EXPOSED"; c = Color("ffd84a")
		var w: float = h._w(st) + 34.0
		var r := Rect2(roundf(240.0 - w / 2.0), 216, w, 12)
		h._orn(r, 0.92)
		h._txt(st, r.position + Vector2(8, 9), c)
		for i in 5:
			var on_ := vis * 5.0 > i + 0.2
			h.bars.draw_rect(Rect2(r.end - Vector2(20 - i * 3, 9), Vector2(2, 6)), c if on_ else Color(0.25, 0.2, 0.2))

## Two dark bands while the blade works; the rest of the HUD lies on top of them.
func draw_bands(h: Node) -> void:
	if cine > 0.01:
		var hh := 20.0 * cine
		h.bars.draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, hh + Game.PY), Color(0, 0, 0, 0.95))
		h.bars.draw_rect(Rect2(-Game.PX, 270.0 - hh, Game.VW, hh + Game.PY), Color(0, 0, 0, 0.95))
