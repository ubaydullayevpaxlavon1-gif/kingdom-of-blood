extends Control
## Full-screen kingdom map: zoom (wheel, +/-), pan (drag, WASD/arrows), place up to 12 markers
## (right click / E at the cursor), remove them (X or right click on a marker), track one as
## your waypoint (Space). Shows discovered places, lit bonfires, lairs, quest and the player.

const R := Rect2(10, 24, 460, 214)
const KINDS := ["pin", "star", "skull", "chest"]
const KCOL := [Color("e04848"), Color("f0d050"), Color("d8d8d8"), Color("6ac0f0")]
var zoom := 1.0              # 1 = whole kingdom fits
var center := Vector2.ZERO   # world position at the middle of the view
var t := 0.0
var cursor := Vector2(240, 131)
var by_mouse := false          # the pointer, not the cross in the middle, says where
var dragging := false
var drag_from := Vector2.ZERO
var kind := 0
var main: Node
var open_t := 0.0
var closed_f := -10

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS

func open() -> void:
	main = get_tree().get_first_node_in_group("main")
	if main == null:
		return
	visible = true
	open_t = 0.0
	center = main.world_pos()
	zoom = 4.0
	cursor = R.get_center()
	Sfx.play("ui")

func close() -> void:
	visible = false
	closed_f = Engine.get_process_frames()
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.map_open = false
	Sfx.play("ui")

# world px per screen px
func _scale() -> float:
	var W: Vector2 = main.WORLD
	return maxf(W.x / R.size.x, W.y / R.size.y) / zoom

func to_screen(p: Vector2) -> Vector2:
	return R.get_center() + (p - center) / _scale()

func to_world(q: Vector2) -> Vector2:
	return center + (q - R.get_center()) * _scale()

func _clamp_center() -> void:
	var S: Rect2 = main.ocean.OPEN
	center = center.clamp(S.position, S.end)

func _zoom_at(q: Vector2, f: float) -> void:
	var before := to_world(q)
	zoom = clampf(zoom * f, 0.29, 40.0)
	var after := to_world(q)
	center += before - after
	_clamp_center()

func _marker_at(q: Vector2) -> int:
	for i in Game.markers.size():
		var m: Array = Game.markers[i]
		if to_screen(Vector2(m[0], m[1])).distance_to(q) < 6.0:
			return i
	return -1

func _place(q: Vector2) -> void:
	var hit := _marker_at(q)
	if hit >= 0:
		Game.markers.remove_at(hit)
		if Game.waypoint >= Game.markers.size():
			Game.waypoint = Game.markers.size() - 1
		Sfx.play("unlock")
		return
	if Game.markers.size() >= 12:
		Game.markers.remove_at(0)
	var w := to_world(q)
	Game.markers.append([w.x, w.y, kind])
	Game.waypoint = Game.markers.size() - 1
	Sfx.play("lock")

var tap_at := Vector2.ZERO
var kind_x := 999.0
func _input(e: InputEvent) -> void:
	if not visible or main == null:
		return
	if e is InputEventMouse: by_mouse = true
	if e is InputEventMouseButton:
		var q: Vector2 = TouchUI.at(self)
		cursor = q
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(q, 1.25)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(q, 0.8)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			dragging = e.pressed
			drag_from = q
			if TouchUI.active:
				# a finger that did not travel marks the place (or takes the mark away)
				if e.pressed: tap_at = q
				elif q.distance_to(tap_at) < 5.0 and open_t > 0.3:
					if R.has_point(q):
						if not main.wander: _place(q)
					elif q.y > R.end.y and q.x > kind_x - 6.0 and q.x < kind_x + 90.0:
						kind = (kind + 1) % KINDS.size()
						Sfx.play("ui")
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and R.has_point(q):
			_place(q)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		var q: Vector2 = TouchUI.at(self)
		if dragging:
			center -= (q - drag_from) * _scale()
			drag_from = q
			_clamp_center()
		cursor = q
		get_viewport().set_input_as_handled()
		return
	if not (e is InputEventKey and e.pressed):
		return
	match e.physical_keycode:
		KEY_M, KEY_TAB, KEY_ESCAPE:
			if not e.echo and open_t > 0.15:
				close()
		KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP:
			_zoom_at(R.get_center(), 1.3)
		KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN:
			_zoom_at(R.get_center(), 1.0 / 1.3)
		KEY_E, KEY_ENTER:
			if not e.echo: _place(R.get_center())
		KEY_X, KEY_DELETE:
			var hit := _marker_at(R.get_center())
			if hit < 0 and not Game.markers.is_empty():
				hit = Game.markers.size() - 1
			if hit >= 0:
				Game.markers.remove_at(hit)
				Game.waypoint = Game.markers.size() - 1
				Sfx.play("unlock")
		KEY_Q:
			kind = (kind + 1) % KINDS.size(); Sfx.play("ui")
		KEY_T:
			if main.wander and not e.echo:
				var w := to_world(cursor if by_mouse and R.has_point(cursor) else R.get_center())
				close()
				main.wander.go(w)
		KEY_C:
			center = main.world_pos()
		KEY_F:
			var g: Vector2 = main.guide.goal()
			if g != Vector2.INF:
				center = g
				_clamp_center()
				Sfx.play("lock")
		KEY_SPACE:
			var hit := _marker_at(R.get_center())
			if hit >= 0:
				Game.waypoint = hit if Game.waypoint != hit else -1
				Sfx.play("lock")
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not visible:
		return
	t += dt
	open_t += dt
	# keyboard panning
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1
	if v != Vector2.ZERO:
		by_mouse = false
		center += v.normalized() * 220.0 * dt * _scale()
		_clamp_center()
	queue_redraw()

# ---------------------------------------------------------------- drawing
func _txt(s: String, p: Vector2, c: Color, f: Font = null, sz := 8) -> void:
	if f == null:
		f = Game.font_s
	draw_string(f, p + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.85 * c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func _w(s: String, f: Font = null, sz := 8) -> float:
	return (f if f else Game.font_s).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

static func marker_icon(ci: CanvasItem, q: Vector2, k: int, big := false) -> void:
	var c: Color = KCOL[k]
	var s := 1.4 if big else 1.0
	match k:
		0:
			Puppet.poly(ci, PackedVector2Array([q, q + Vector2(-3, -5) * s, q + Vector2(0, -8) * s, q + Vector2(3, -5) * s]), Color(0, 0, 0, 0.6))
			Puppet.disc(ci, q + Vector2(0, -6) * s, 2.6 * s, c)
			Puppet.poly(ci, PackedVector2Array([q, q + Vector2(-2, -5) * s, q + Vector2(2, -5) * s]), c)
			Puppet.disc(ci, q + Vector2(0, -6) * s, 1.0 * s, Color.WHITE)
		1:
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI / 2.0 + TAU * i / 10.0
				pts.append(q + Vector2(0, -5) * s + Vector2.from_angle(a) * (4.0 if i % 2 == 0 else 1.8) * s)
			Puppet.poly(ci, pts, c)
		2:
			Puppet.disc(ci, q + Vector2(0, -5) * s, 3.0 * s, c)
			ci.draw_rect(Rect2(q + Vector2(-2, -3) * s, Vector2(4, 2) * s), c)
			ci.draw_rect(Rect2(q + Vector2(-1.5, -6) * s, Vector2(1, 1.2) * s), Color.BLACK)
			ci.draw_rect(Rect2(q + Vector2(0.5, -6) * s, Vector2(1, 1.2) * s), Color.BLACK)
		_:
			ci.draw_rect(Rect2(q + Vector2(-3, -7) * s, Vector2(6, 5) * s), Color("6a4424"))
			ci.draw_rect(Rect2(q + Vector2(-3, -7) * s, Vector2(6, 1.5) * s), c)
			ci.draw_rect(Rect2(q + Vector2(-0.5, -5) * s, Vector2(1, 1) * s), Color("f0d050"))

## The sea chart: the lost isle (a smudge in the mist until someone has stood on it) and Kael's ships.
func _draw_sea() -> void:
	var S: Node2D = main.ocean
	for I in S.all:
		_draw_isle(S, I)
	for s in S.ships:
		var q := to_screen(s.global_position)
		if R.grow(-4).has_point(q) and (zoom >= 3.0 or s.kind == "carrack"):
			Puppet.poly(self, PackedVector2Array([q + Vector2(-4, 0), q + Vector2(4, 0), q + Vector2(2, 2.5), q + Vector2(-2, 2.5)]), Color("e8d8b0"))
			Puppet.poly(self, PackedVector2Array([q + Vector2(0, -5), q + Vector2(3, -1), q + Vector2(0, -1)]), Color("d84040"))

func _draw_isle(S: Node2D, I) -> void:
	var a := to_screen(I.rect.position)
	var b := to_screen(I.rect.end)
	var box := Rect2(a, b - a)
	if not box.intersects(R):
		return
	var known: bool = S.known(I)
	var cut := box.intersection(R)
	var tex: Texture2D = I.tmap()
	var tk: Vector2 = tex.get_size() / box.size
	draw_texture_rect_region(tex, cut, Rect2((cut.position - a) * tk, cut.size * tk), Color.WHITE if known else (Color(0.62, 0.68, 0.74, 0.80) if I.J.has("wild") else Color(0.24, 0.36, 0.48, 0.32)))
	var c := box.get_center()
	if not known:
		for i in 9:
			var q := c + Vector2(cos(i * 2.4 + t * 0.07) * box.size.x * 0.36, sin(i * 1.7 + t * 0.05) * box.size.y * 0.3)
			var rr := minf(box.size.x * 0.17, 60.0)
			if R.grow(-rr).has_point(q):
				Puppet.disc(self, q, rr, Color(0.62, 0.74, 0.82, 0.10))
	if R.grow(-20).has_point(c) and (zoom < 9.0 or not known):
		var nm: String = main.ZTITLE[I.k] if known else "UNCHARTED WATERS"
		if known or zoom > 0.9:
			_txt(nm, Vector2(c.x - _w(nm) / 2.0, c.y + (2 if known else 8)), Color(1.0, 0.95, 0.8, 0.95) if known else Color(0.75, 0.85, 0.95, 0.75))
		if not known:
			_txt("?", Vector2(c.x - _w("?", Game.font_h, 14) / 2.0, c.y - 3), Color(0.85, 0.95, 1.0, 0.8), Game.font_h, 14)

func _draw() -> void:
	if main == null:
		return
	var W: Vector2 = main.WORLD
	draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.015, 0.02, 0.92))
	# parchment frame
	draw_rect(R.grow(4), Color("2a2018"))
	Puppet.box(self, R.grow(3), Color("8a6a3a"))
	Puppet.box(self, R.grow(1), Color("4a3622"))
	draw_rect(R, Color("1e4a6a"))
	# the land, cut to the visible window
	var tl := to_world(R.position)
	var br := to_world(R.end)
	var vis := Rect2(tl, br - tl).intersection(Rect2(Vector2.ZERO, W))
	if vis.size.x > 0 and vis.size.y > 0:
		var tk: float = main.minimap.get_width() / W.x
		var a := to_screen(vis.position)
		var b := to_screen(vis.end)
		draw_texture_rect_region(main.minimap, Rect2(a, b - a).intersection(R), Rect2(vis.position * tk, vis.size * tk))
	_draw_sea()
	draw_rect(R, Color(0.25, 0.15, 0.05, 0.12))
	# faint grid
	var step := 4000.0 if zoom < 6.0 else 1000.0
	var gx := floorf(tl.x / step) * step
	while gx < br.x:
		var q := to_screen(Vector2(gx, 0)).x
		if q > R.position.x and q < R.end.x:
			draw_line(Vector2(q, R.position.y), Vector2(q, R.end.y), Color(1, 1, 1, 0.05), 1.0)
		gx += step
	var gy := floorf(tl.y / step) * step
	while gy < br.y:
		var q := to_screen(Vector2(0, gy)).y
		if q > R.position.y and q < R.end.y:
			draw_line(Vector2(R.position.x, q), Vector2(R.end.x, q), Color(1, 1, 1, 0.05), 1.0)
		gy += step
	# region names when zoomed out, place names when zoomed in
	if zoom < 5.0 and zoom >= 0.85:
		for z in main.ZN:
			var c := to_screen(main.villages[z].c)
			if R.has_point(c):
				var nm: String = main.ZTITLE[z]
				_txt(nm, Vector2(c.x - _w(nm) / 2.0, c.y - 6), Color(0.95, 0.88, 0.7, 0.9))
	var kc := {"town": Color("f0d890"), "tavern": Color("ff9a3c"), "hamlet": Color("c8b08a"), "shrine": Color("8ac8ff"), "mine": Color("a89080"), "village": Color("ffffff"), "lair": Color("ff4040"), "dungeon": Color("c88aff"), "city": Color("6af0d0"), "mission": Color("ff4a2a"), "arena": Color("ffb040"), "race": Color("f0d070"), "port": Color("bfe6ff"), "gate": Color("8fc8e8")}
	for p in main.pois:
		var key: String = "%s@%d,%d" % [p[1], int(p[0].x), int(p[0].y)]
		if not Game.discovered.has(key):
			continue
		var q := to_screen(p[0])
		if not R.grow(-2).has_point(q):
			continue
		var col: Color = kc.get(p[2], Color.WHITE)
		match p[2]:
			"town", "village": draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), col); Puppet.box(self, Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color.BLACK)
			"shrine": Puppet.disc(self, q, 2.0, col)
			"mine": draw_rect(Rect2(q - Vector2(2, 1), Vector2(4, 2)), col)
			"dungeon", "city":
				Puppet.poly(self, PackedVector2Array([q + Vector2(0, -3), q + Vector2(3, 0), q + Vector2(0, 3), q + Vector2(-3, 0)]), col)
				draw_rect(Rect2(q - Vector2(0.5, 0.5), Vector2(1, 1)), Color.BLACK)
			"port":
				# an anchor
				Puppet.disc(self, q, 5.0, Color(0, 0, 0, 0.6))
				draw_line(q + Vector2(0, -3), q + Vector2(0, 3), col, 1.0)
				draw_line(q + Vector2(-2, -1), q + Vector2(2, -1), col, 1.0)
				draw_arc(q + Vector2(0, 0.5), 3.0, 0.2, PI - 0.2, 8, col, 1.0)
			"race":
				# a horseshoe
				Puppet.disc(self, q, 5.0, Color(0, 0, 0, 0.7))
				draw_arc(q, 3.0, PI * 0.7, PI * 2.3, 12, col, 2.0)
			"arena":
				# crossed swords
				Puppet.disc(self, q, 4.0, Color(0, 0, 0, 0.7))
				draw_line(q + Vector2(-3, -3), q + Vector2(3, 3), col, 1.0)
				draw_line(q + Vector2(3, -3), q + Vector2(-3, 3), col, 1.0)
			"mission":
				var pu := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 250.0)
				Puppet.disc(self, q, 4.0, Color(col.r, col.g, col.b, 0.35 * pu))
				Puppet.disc(self, q, 2.5, col)
				draw_arc(q, 4.0, 0, TAU, 12, Color(0, 0, 0, 0.8), 1.0)
			"outpost": continue
			_: draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), col)
		if zoom >= 8.0 or (zoom >= 4.0 and p[2] in ["town", "village", "shrine", "dungeon", "city", "mission", "arena", "race", "port"]):
			_txt(p[1], Vector2(q.x + 4, q.y + 3), Color(col.r, col.g, col.b, 0.9))
	if zoom >= 1.6:
		for m in main.ops.marks():
			var q := to_screen(m[0])
			if R.grow(-3).has_point(q):
				main.ops.icon(self, q, m, 1.0 if zoom < 8.0 else 1.3)
				if zoom >= 6.0 and m[3]:
					_txt(m[4], Vector2(q.x - _w(m[4]) / 2.0, q.y + 8), Color("8fb8ff") if m[2] else Color("f0907a"))
	for id in main.fires:
		if id.begins_with("op_"): continue
		if Game.lit.has(id):
			var q := to_screen(main.fires[id].global_position)
			if R.has_point(q):
				Puppet.poly(self, PackedVector2Array([q + Vector2(0, -4), q + Vector2(2, 0), q + Vector2(-2, 0)]), Color("ff9a3a"))
	for z in main.lairs:
		var q := to_screen(main.lairs[z])
		if R.has_point(q):
			var dead: bool = Game.bosses.get(main.LAIRS[z], false)
			Puppet.disc(self, q, 3, Color("3a3a3a") if dead else Color("c0202a"))
			draw_line(q - Vector2(2, 2), q + Vector2(2, 2), Color.BLACK, 1.0)
			draw_line(q + Vector2(-2, 2), q + Vector2(2, -2), Color.BLACK, 1.0)
	# markers
	for i in Game.markers.size():
		var m: Array = Game.markers[i]
		var q := to_screen(Vector2(m[0], m[1]))
		if R.has_point(q):
			marker_icon(self, q, int(m[2]), i == Game.waypoint)
			if i == Game.waypoint:
				draw_arc(q + Vector2(0, -5), 7.0 + sin(t * 4.0), 0, TAU, 16, Color(1, 1, 1, 0.6), 1.0)
	# quest & player
	if main.guide: main.guide.draw_map(self)
	var pp := to_screen(main.world_pos())
	if R.has_point(pp):
		var f: Vector2 = main.player.face
		Puppet.poly(self, PackedVector2Array([pp + f * 5.0, pp + f.rotated(2.4) * 4.0, pp + f.rotated(-2.4) * 4.0]), Color.WHITE)
		draw_arc(pp, 6.0 + sin(t * 5.0), 0, TAU, 16, Color(1, 1, 1, 0.4), 1.0)
	# crosshair at the centre
	var cc := R.get_center()
	draw_line(cc + Vector2(-5, 0), cc + Vector2(-2, 0), Color(1, 1, 1, 0.5), 1.0)
	draw_line(cc + Vector2(2, 0), cc + Vector2(5, 0), Color(1, 1, 1, 0.5), 1.0)
	draw_line(cc + Vector2(0, -5), cc + Vector2(0, -2), Color(1, 1, 1, 0.5), 1.0)
	draw_line(cc + Vector2(0, 2), cc + Vector2(0, 5), Color(1, 1, 1, 0.5), 1.0)
	# header
	_txt("VALDORIA", Vector2(240 - _w("VALDORIA", Game.font_h, 14) / 2.0, 17), Color("f0c070"), Game.font_h, 14)
	var zl := "ZOOM x%.1f" % zoom
	_txt(zl, Vector2(R.end.x - _w(zl), 16), Color(0.75, 0.68, 0.55))
	var nd := 0
	for p in main.pois:
		if Game.discovered.has("%s@%d,%d" % [p[1], int(p[0].x), int(p[0].y)]):
			nd += 1
	_txt("DISCOVERED %d / %d  ·  OUTPOSTS %d / %d" % [nd, main.pois.size(), main.ops.held_n(), main.ops.all.size()], Vector2(R.position.x, 16), Color(0.75, 0.68, 0.55))
	# legend + marker type
	var ly := 250.0
	var lx := 12.0
	for item in [["Town", Color("f0d890")], ["Hamlet", Color("c8b08a")], ["Shrine", Color("8ac8ff")], ["Bonfire", Color("ff9a3a")], ["Lair", Color("c0202a")], ["Dungeon", Color("c88aff")], ["Outpost", Color("e0402e")], ["Yours", Color("5a9aff")]]:
		draw_rect(Rect2(lx, ly - 5, 4, 4), item[1])
		_txt(item[0], Vector2(lx + 6, ly), Color(0.7, 0.62, 0.5))
		lx += _w(item[0]) + 14
	kind_x = lx + 4
	_txt("NEW MARKER", Vector2(lx + 4, ly), Color(0.7, 0.62, 0.5))
	marker_icon(self, Vector2(lx + _w("NEW MARKER") + 12, ly + 1), kind)
	if not TouchUI.active: _txt("[Q]", Vector2(lx + _w("NEW MARKER") + 18, ly), Color(0.55, 0.47, 0.38))
	var help := "WHEEL zoom · DRAG pan · RMB/E mark · X remove · SPACE track · C me · F mission · M close"
	if TouchUI.active: help = "Drag to move · tap to mark a place · tap a mark to remove it"
	if main.wander:
		help = "WHEEL zoom · DRAG pan · RMB/E mark · T TRAVEL THERE · C me · M close" if not TouchUI.active else "Drag to pan · tap a place, then tap the boot to travel there"
		var tq := cursor if by_mouse and R.has_point(cursor) else cc
		draw_arc(tq, 6.0 + sin(t * 5.0), 0, TAU, 18, Color(1.0, 0.82, 0.4, 0.9), 1.0)
	_txt(help, Vector2(240 - _w(help) / 2.0, 263), Color(0.5, 0.42, 0.34))
