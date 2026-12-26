extends Node2D
## The way to the next objective. The moment a mission starts (or its goal changes) the place is marked by itself:
## an announcement, a golden marker that flies to where it belongs, a route along the roads on the minimap and the
## map, and a trail of light on the ground just ahead of Kael. A marker the player sets by hand takes the route over.

const T := 16.0
const B := 8                 # tiles to one cell of the big grid
const GOLD := Color("ffd35a")
const BLUE := Color("7cc8ff")
var main: Node
var pl: Node2D
var t := 0.0
# --- what the goal is
var key := ""                # the objective last announced
var wait := 1.2              # a breath of calm before the announcement
var ann := {}                # {head, title, obj, t} while it is on the screen
var flash := 0.0             # the quest panel glows
var dest := Vector2.INF
var hand := false            # the route leads to the player's own marker
# --- the big road: from here to there
var gw := 0
var gh := 0
var cost := PackedByteArray()       # per cell, 0 = not looked at yet
var snap := {}                      # cell -> a road tile in it, so that the line keeps to the road
var astar: AStarGrid2D
var reg := Rect2i()
var fill := -1                      # how far the region has been read
var route := PackedVector2Array()
var ri := 0
var again := 0.0
# --- the few steps right ahead
var near := PackedVector2Array()
var near_t := 0.0
var trail_a := 0.0

func _ready() -> void:
	z_index = -3
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	gw = int(ceil(main.MW / float(B)))
	gh = int(ceil(main.MH / float(B)))
	cost.resize(gw * gh)

## Where the mission wants him now (INF = nowhere in particular).
func goal() -> Vector2:
	if main.mine:
		if main.mine.has_method("objective"):
			var ob: Array = main.mine.objective()
			if ob.size() > 1 and ob[1] != null: return ob[1]
		return Vector2.INF
	if main.inside or Game.wander: return Vector2.INF
	if Game.quest >= 7 and not int(Game.flags.get("prologue", 0)) in [1, 2] and not int(Game.flags.get("m1", 0)) in [1, 2, 3, 4] and not int(Game.flags.get("m2", 0)) in range(1, 13):
		return Vector2.INF
	return main.quest_target()

func is_hunt() -> bool:
	return not int(Game.flags.get("prologue", 0)) in [1, 2] and not int(Game.flags.get("m1", 0)) in [1, 2, 3, 4] and not int(Game.flags.get("m2", 0)) in range(1, 13) and Game.quest < Game.CHAIN.size() and Game.CHAIN[maxi(0, Game.quest)] != ""

func _hand_marker() -> Vector2:
	if Game.waypoint >= 0 and Game.waypoint < Game.markers.size():
		return Vector2(Game.markers[Game.waypoint][0], Game.markers[Game.waypoint][1])
	return Vector2.INF

func _calm(h: Node) -> bool:
	return not h.blocking() and h.visible and not main.cine_on and h.banner_t <= 0.0 and h.big == "" and get_tree().get_nodes_in_group("title_card").is_empty()

func _strip(s: String) -> String:
	for c in "0123456789/": s = s.replace(c, "")
	return s.strip_edges()

func _process(dt: float) -> void:
	t += dt
	pl = main.player
	var h: Node = main.hud
	if pl == null or h == null: return
	flash = maxf(0.0, flash - dt)
	# ---- a new objective?
	var q: Array = Game.quest_text()
	var k: String = str(q[0]) + "|" + _strip(str(q[1]))
	if Game.wander: key = k
	if k != key and ann.is_empty():
		wait = wait - dt if _calm(h) else 0.7
		if wait <= 0.0:
			var fresh: bool = key == "" or key.get_slice("|", 0) != str(q[0])
			ann = {"head": ("CURRENT MISSION" if key == "" else "NEW MISSION") if fresh else "OBJECTIVE UPDATED", "title": str(q[0]), "obj": str(q[1]), "t": 0.0, "big": fresh}
			key = k
			wait = 0.7
			flash = 5.0
			again = 0.0
			Sfx.play("mission" if fresh else "objective", -2.0)
	if not ann.is_empty():
		if not h.blocking(): ann.t += dt
		if k != key: ann.t = maxf(ann.t, (4.2 if ann.big else 3.2) - 0.5)      # already out of date
		if ann.t > (4.2 if ann.big else 3.2): ann = {}
	# ---- the route
	var out: bool = main.mine == null and main.inside == null
	var hm := _hand_marker()
	var d := (hm if hm != Vector2.INF else goal()) if out else Vector2.INF
	hand = out and hm != Vector2.INF
	if d == Vector2.INF or not _on_land(d) or not _on_land(pl.global_position):
		_drop()
	else:
		# people walk about: only a real change of place asks for a new road
		if dest == Vector2.INF or d.distance_to(dest) > 260.0:
			_drop()
			dest = d
			_begin()
		if fill >= 0: _read(900)
		elif astar:
			again -= dt
			_follow()
			if again <= 0.0 and route.size() > 1 and pl.global_position.distance_to(route[ri]) > 640.0:
				again = 3.0
				_begin()
	# ---- the trail at his feet
	var show: bool = Game.cfg.get("trail", true) and out and route.size() > 1 and pl.sailing == null and not pl.swimming and not pl.dead and pl.exec.is_empty() and not pl.crouch and main.stealth.hunted == 0 and not h.blocking() and pl.global_position.distance_to(d) > 46.0
	trail_a = move_toward(trail_a, 1.0 if show else 0.0, dt * 2.2)
	near_t -= dt
	if show and near_t <= 0.0:
		near_t = 0.4
		_near(d)
	queue_redraw()

func _on_land(p: Vector2) -> bool:
	return p.x > 0.0 and p.y > 0.0 and p.x < main.WORLD.x and p.y < main.WORLD.y

func _drop() -> void:
	dest = Vector2.INF
	route = PackedVector2Array()
	near = PackedVector2Array()
	astar = null
	fill = -1

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / (B * T)), 0, gw - 1), clampi(int(p.y / (B * T)), 0, gh - 1))

func _begin() -> void:
	var a := _cell(pl.global_position)
	var b := _cell(dest)
	reg = Rect2i(a, Vector2i.ONE).merge(Rect2i(b, Vector2i.ONE)).grow(26).intersection(Rect2i(0, 0, gw, gh))
	astar = AStarGrid2D.new()
	astar.region = reg
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	fill = 0

## Reads the land a little every frame, so that nothing stutters; what was read once is kept.
func _read(n: int) -> void:
	var all: int = reg.size.x * reg.size.y
	var W: int = main.MW
	var bl: PackedByteArray = main.blocked
	var mt: PackedByteArray = main.mat
	var left := n
	while fill < all and left > 0:
		var c := reg.position + Vector2i(fill % reg.size.x, fill / reg.size.x)
		fill += 1
		var i := c.y * gw + c.x
		if cost[i] == 0:
			left -= 1
			var x0 := c.x * B
			var y0 := c.y * B
			var road := -1
			var rd := 99
			var wet := 0
			var cliff := 0
			for y in range(y0, mini(y0 + B, main.MH), 2):
				for x in range(x0, mini(x0 + B, W)):
					var kk := y * W + x
					var v := bl[kk]
					if v == 1:
						var dd := absi(x - x0 - 4) + absi(y - y0 - 4)
						if dd < rd: rd = dd; road = kk
					elif v == 4: cliff += 1
					if mt[kk] >= 17 and v != 1: wet += 1
			if road >= 0:
				cost[i] = 10
				snap[i] = Vector2(road % W, road / W) * T + Vector2(8, 8)
			else: cost[i] = mini(250, 26 + wet * 5 + cliff * 8)
		else: left -= 0
		astar.set_point_weight_scale(c, cost[i] / 10.0)
	if fill >= all:
		fill = -1
		_solve()

func _solve() -> void:
	var P := astar.get_id_path(_cell(pl.global_position), _cell(dest))
	var R := PackedVector2Array([pl.global_position])
	for j in range(1, P.size() - 1):
		var i: int = P[j].y * gw + P[j].x
		R.append(snap.get(i, (Vector2(P[j]) + Vector2(0.5, 0.5)) * B * T))
	R.append(dest)
	route = _smooth(R)
	ri = 0
	near_t = 0.0

func _smooth(P: PackedVector2Array) -> PackedVector2Array:
	if P.size() < 3: return P
	var Q := PackedVector2Array([P[0]])
	for i in P.size() - 1:
		Q.append(P[i].lerp(P[i + 1], 0.25))
		Q.append(P[i].lerp(P[i + 1], 0.75))
	Q.append(P[P.size() - 1])
	return Q

func _follow() -> void:
	if route.size() < 2: return
	var p: Vector2 = pl.global_position
	var bd := p.distance_squared_to(route[ri])
	for i in range(maxi(0, ri - 12), mini(route.size(), ri + 40)):
		var dd := p.distance_squared_to(route[i])
		if dd < bd: bd = dd; ri = i

## The way round houses, fences and ponds for the next few steps, tile by tile.
func _near(d: Vector2) -> void:
	var p: Vector2 = pl.global_position
	var j := ri
	while j < route.size() - 1 and route[j].distance_to(p) < 330.0: j += 1
	var to: Vector2 = route[j]
	if p.distance_to(d) < 400.0: to = d
	if p.distance_to(to) > 520.0: to = p + (to - p).limit_length(520.0)
	var W: int = main.MW
	var a := Vector2i(p / T)
	var b := Vector2i(to / T)
	var g := AStarGrid2D.new()
	g.region = Rect2i(a, Vector2i.ONE).merge(Rect2i(b, Vector2i.ONE)).grow(12).intersection(Rect2i(0, 0, W, main.MH))
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	for y in range(g.region.position.y, g.region.end.y):
		for x in range(g.region.position.x, g.region.end.x):
			var kk := y * W + x
			var v: int = main.blocked[kk]
			if v >= 3: g.set_point_solid(Vector2i(x, y))
			elif v != 1: g.set_point_weight_scale(Vector2i(x, y), 7.0 if main.mat[kk] >= 17 else 1.5)
	g.set_point_solid(a, false)
	g.set_point_solid(b, false)
	var P := g.get_id_path(a, b, true)
	var R := PackedVector2Array([p])
	for i in range(1, P.size()):
		if i % 2 == 0 or i == P.size() - 1: R.append(Vector2(P[i]) * T + Vector2(8, 8))
	near = _smooth(_smooth(R))

# ------------------------------------------------------------------ on the ground
func _draw() -> void:
	if pl == null: return
	var c := BLUE if hand else GOLD
	if trail_a > 0.01 and near.size() > 1:
		var s := 0.0
		var step := 15.0
		var next := 26.0 + fmod(t * 20.0, step)
		var reach := 270.0 if pl.riding else 205.0
		var glow := clampf(flash, 0.0, 1.0)
		for i in near.size() - 1:
			var a := near[i]
			var b := near[i + 1]
			var L := a.distance_to(b)
			while next <= s + L and next < reach:
				var q := a.lerp(b, (next - s) / maxf(0.01, L))
				var k := smoothstep(24.0, 60.0, next) * (1.0 - smoothstep(reach - 95.0, reach, next)) * trail_a
				var wave := 0.78 + 0.22 * sin(next * 0.055 - t * 5.0)
				_chevron(q, (b - a).normalized(), Color(c, k * (wave + glow * 0.4)))
				next += step
			s += L
			if s > reach: break
	# rings where it all leads
	var g := goal()
	if main.mine == null and g != Vector2.INF and pl.global_position.distance_to(g) < 420.0:
		_rings(g, GOLD)

func _chevron(q: Vector2, d: Vector2, c: Color) -> void:
	var n := d.orthogonal()
	var sq := Vector2(1, 0.72)
	var tip := q + d * 4.4 * sq
	var l := q + (n * 4.4 - d * 2.4) * sq
	var r := q + (-n * 4.4 - d * 2.4) * sq
	draw_polyline(PackedVector2Array([l + Vector2(0, 1), tip + Vector2(0, 1), r + Vector2(0, 1)]), Color(0.1, 0.05, 0.0, c.a * 0.7), 3.0)
	draw_polyline(PackedVector2Array([l, tip, r]), c, 2.0)

func _rings(g: Vector2, c: Color) -> void:
	draw_set_transform(g, 0.0, Vector2(1, 0.5))
	for i in 2:
		var k := fmod(t * 0.55 + i * 0.5, 1.0)
		draw_arc(Vector2.ZERO, 6.0 + 18.0 * k, 0, TAU, 32, Color(c, (1.0 - k) * 0.7), 1.5)
	draw_set_transform(Vector2.ZERO)

# ------------------------------------------------------------------ on the HUD
static func badge(ci: CanvasItem, p: Vector2, k: float, hunt: bool, a := 1.0) -> void:
	for q in [[8.0, Color(0.05, 0.02, 0.0, 0.9 * a)], [6.6, Color(1.0, 0.83, 0.35, a)], [5.0, Color(0.16, 0.07, 0.03, a)]]:
		var r: float = q[0] * k
		Puppet.poly(ci, PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), q[1])
	var c := Color(1.0, 0.9, 0.55, a)
	if hunt:
		# a skull: somebody has to die there
		ci.draw_rect(Rect2(p + Vector2(-2, -3) * k, Vector2(4, 4) * k), c)
		ci.draw_rect(Rect2(p + Vector2(-1, 1) * k, Vector2(2, 1) * k), c)
		for x in [-1.5, 0.5]: ci.draw_rect(Rect2(p + Vector2(x, -1.5) * k, Vector2(1, 1) * k), Color(0.3, 0.02, 0.02, a))
	else:
		ci.draw_rect(Rect2(p + Vector2(-0.5, -3) * k, Vector2(1, 4) * k), c)
		ci.draw_rect(Rect2(p + Vector2(-0.5, 2) * k, Vector2(1, 1) * k), c)

func _screen(w: Vector2) -> Vector2:
	return get_viewport().canvas_transform * w - Vector2(Game.PX, Game.PY)

func draw_hud(h: Node) -> void:
	if pl == null or h.blocking() or not main.inside == null: return
	var ci: Control = h.bars
	var g := goal()
	if g != Vector2.INF:
		var up := 30.0 if main.mine == null else 22.0
		var sp := _screen(g) + Vector2(0, -up)
		var at := sp
		var c := Vector2(240, 124)
		var dist: float = pl.global_position.distance_to(g)
		var on := Rect2(20, 22, 440, 205).has_point(sp)
		var dir := (sp - c).normalized()
		if not on:
			# out of sight: on an oval between the panels
			var rx := (112.0 if TouchUI.active else 140.0) + Game.PX * 0.8
			var ry := 76.0 + Game.PY * 0.8
			at = c + dir * (rx * ry / sqrt(pow(ry * dir.x, 2.0) + pow(rx * dir.y, 2.0)))
		var a := 1.0
		if main.stealth.hunted > 0: a = 0.45
		if on: a *= clampf((dist - 20.0) / 34.0, 0.0, 1.0)
		var k := 1.0 + 0.06 * sin(t * 4.0)
		# the flight: born in the announcement, off to its place
		if not ann.is_empty():
			var f: float = clampf((ann.t - (1.5 if ann.big else 0.9)) / 0.75, 0.0, 1.0)
			if f <= 0.0: a = 0.0
			elif f < 1.0:
				var e := f * f * (3.0 - 2.0 * f)
				var from := Vector2(240, 52)
				for j in 6:
					var e2 := maxf(0.0, e - j * 0.045)
					Puppet.disc(ci, _arc(from, at, e2), 3.0 - j * 0.45, Color(GOLD, 0.5 - j * 0.08))
				at = _arc(from, at, e)
				k = lerpf(1.9, 1.0, e)
				a = 1.0
				on = false
				dir = Vector2.ZERO
			elif f >= 1.0 and ann.t < (2.7 if ann.big else 2.1):
				var z: float = (ann.t - (2.25 if ann.big else 1.65)) / 0.45
				if z > 0.0 and z < 1.0: ci.draw_arc(at, 8.0 + 20.0 * z, 0, TAU, 28, Color(GOLD, 1.0 - z), 2.0)
		if a > 0.01:
			if on:
				var foot := sp + Vector2(0, up)
				var bob := roundf(sin(t * 3.0) * 1.5)
				# a shaft of light over the place itself
				var bh := 74.0
				for w in [[9.0, 0.10], [5.0, 0.16], [2.0, 0.30]]:
					ci.draw_primitive(PackedVector2Array([foot + Vector2(-w[0], 0), foot + Vector2(w[0], 0), foot + Vector2(w[0] * 0.6, -bh), foot + Vector2(-w[0] * 0.6, -bh)]),
						PackedColorArray([Color(GOLD, w[1] * a), Color(GOLD, w[1] * a), Color(GOLD, 0.0), Color(GOLD, 0.0)]), PackedVector2Array())
				at.y += bob
			elif dir != Vector2.ZERO:
				var tip := at + dir * 15.0
				Puppet.poly(ci, PackedVector2Array([tip + dir * 2.0, at + dir * 8.0 + dir.orthogonal() * 6.0, at + dir * 8.0 - dir.orthogonal() * 6.0]), Color(0.05, 0.02, 0.0, 0.9 * a))
				Puppet.poly(ci, PackedVector2Array([tip, at + dir * 9.0 + dir.orthogonal() * 4.0, at + dir * 9.0 - dir.orthogonal() * 4.0]), Color(GOLD, a))
			badge(ci, at.round(), k, is_hunt() and main.mine == null, a)
			if ann.is_empty() or ann.t > 2.6:
				var ds := dist_txt(dist)
				var q := at + (Vector2(0, -12) if on else Vector2(0, 18))
				if not on and dir.y > 0.5: q = at + Vector2(0, -12)
				h._ctxt(ds, q.x, q.y, Color(1.0, 0.94, 0.75, a))
	if not ann.is_empty(): _announce(h)

func dist_txt(px: float) -> String:
	var m := int(px / 8.0)
	return "%dm" % m if m < 1000 else "%.1fkm" % (m / 1000.0)

func _arc(a: Vector2, b: Vector2, k: float) -> Vector2:
	var m := (a + b) / 2.0 + Vector2(0, -34)
	return a.lerp(m, k).lerp(m.lerp(b, k), k)

func _announce(h: Node) -> void:
	var ci: Control = h.bars
	var x: float = ann.t
	var L := 4.2 if ann.big else 3.2
	var a := clampf(x / 0.25, 0.0, 1.0) * clampf((L - x) / 0.5, 0.0, 1.0)
	var o := 1.0 - pow(1.0 - clampf(x / 0.45, 0.0, 1.0), 3.0)
	var y := 52.0
	var lines: Array = h._wrap(ann.obj, 250.0)
	var hw := 132.0 * o
	var bh := (46.0 if ann.big else 31.0) + lines.size() * 10.0
	# a dark ribbon that thins out to the sides
	for s in [-1.0, 1.0]:
		ci.draw_polygon(PackedVector2Array([Vector2(240, y - 6), Vector2(240 + s * hw * 1.25, y - 6), Vector2(240 + s * hw * 1.25, y - 6 + bh), Vector2(240, y - 6 + bh)]),
			PackedColorArray([Color(0.03, 0.02, 0.02, 0.86 * a), Color(0.03, 0.02, 0.02, 0.0), Color(0.03, 0.02, 0.02, 0.0), Color(0.03, 0.02, 0.02, 0.86 * a)]))
		for yy in [y - 6.0, y - 6.0 + bh]:
			ci.draw_polygon(PackedVector2Array([Vector2(240, yy), Vector2(240 + s * hw, yy), Vector2(240 + s * hw, yy + 1), Vector2(240, yy + 1)]),
				PackedColorArray([Color(GOLD, a), Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, a)]))
	if x < (1.5 if ann.big else 0.9):
		var pop := 1.9 + 1.2 * (1.0 - clampf(x / 0.2, 0.0, 1.0))
		badge(ci, Vector2(240, y - 6), pop, is_hunt() and main.mine == null, a)
	var ty := y + 17.0
	h._ctxt(ann.head, 240, ty, Color(GOLD, a))
	if ann.big:
		ty += 17.0
		var f: Font = Game.font_h
		h._ctxt(ann.title, 240, ty, Color(1.0, 0.96, 0.86, a), f, 14)
	ty += 13.0
	for l in lines:
		h._ctxt(l, 240, ty, Color(0.86, 0.8, 0.68, a))
		ty += 10.0

# ------------------------------------------------------------------ on the minimap and the great map
func draw_mini(mini: CanvasItem, to: Callable, size: Vector2) -> void:
	var cen := size / 2.0
	var R := size.x / 2.0 - 3.0
	if route.size() > 1:
		var c := BLUE if hand else GOLD
		var a: Vector2 = to.call(pl.global_position)
		for i in range(ri + 1, route.size()):
			var b: Vector2 = to.call(route[i])
			if a.distance_to(cen) > R + 24.0 and i > ri + 1: break
			if a.distance_to(b) > 0.7:
				mini.draw_line(a, b, Color(0.08, 0.04, 0.0, 0.8), 3.0)
				mini.draw_line(a, b, c, 1.4)
				a = b
	var g := goal()
	if g == Vector2.INF: return
	if main.mine: return
	var q: Vector2 = to.call(g)
	if q.distance_to(cen) > R - 3.0: q = cen + (q - cen).normalized() * (R - 3.0)
	badge(mini, q, 0.62 + 0.08 * sin(t * 5.0), is_hunt())

func draw_map(wm: Control) -> void:
	if route.size() > 1:
		var c := BLUE if hand else GOLD
		var a: Vector2 = wm.to_screen(main.world_pos())
		var pts := PackedVector2Array([a])
		for i in range(ri + 1, route.size()):
			var b: Vector2 = wm.to_screen(route[i])
			if a.distance_to(b) > 1.5: pts.append(b); a = b
		for pass_ in 2:
			for i in pts.size() - 1:
				if wm.R.has_point(pts[i]) and wm.R.has_point(pts[i + 1]):
					wm.draw_line(pts[i], pts[i + 1], Color(0.08, 0.04, 0.0, 0.9) if pass_ == 0 else c, 3.5 if pass_ == 0 else 1.6)
		# sparks run along it, toward the goal
		var run := -fmod(wm.t * 26.0, 34.0)
		for i in pts.size() - 1:
			run += pts[i].distance_to(pts[i + 1])
			if run > 0.0:
				run -= 34.0
				if wm.R.has_point(pts[i + 1]): Puppet.disc(wm, pts[i + 1], 1.7, Color(1, 1, 0.9))
	var g := goal()
	if g == Vector2.INF or main.mine: return
	var gp: Vector2 = wm.to_screen(g)
	var inn: Rect2 = wm.R.grow(-10)
	var off := not inn.has_point(gp)
	gp = gp.clamp(inn.position, inn.end)
	if not off:
		var k := fmod(wm.t * 0.8, 1.0)
		wm.draw_arc(gp, 7.0 + 12.0 * k, 0, TAU, 28, Color(GOLD, 1.0 - k), 1.5)
	badge(wm, gp, 1.1 + 0.08 * sin(wm.t * 5.0), is_hunt())
	var s: String = str(Game.quest_text()[0]) + "  " + dist_txt(main.world_pos().distance_to(g))
	var w: float = wm._w(s)
	var tx := clampf(gp.x - w / 2.0, wm.R.position.x + 3, wm.R.end.x - w - 3)
	var ty := gp.y - 13.0 if gp.y > wm.R.position.y + 24 else gp.y + 20.0
	wm.draw_rect(Rect2(tx - 3, ty - 8, w + 6, 11), Color(0.04, 0.02, 0.02, 0.85))
	Puppet.box(wm, Rect2(tx - 3, ty - 8, w + 6, 11), Color(GOLD, 0.7))
	wm._txt(s, Vector2(tx, ty), Color("ffe9b0"))
