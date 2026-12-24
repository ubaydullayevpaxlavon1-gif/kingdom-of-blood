extends Node2D
## Hidden places: temples, royal crypts, crystal caves, fallen castles and the vaults of lost cities.
## A level is a set of rooms joined by corridors. Three switches in side rooms open the vault gate;
## a cracked wall somewhere hides a secret room; a named guardian watches the vault's treasure.
## The node duck-types the mine interface (theme, up_pos, near_up, near_down, bounds) so the
## main scene treats it like any other underground level.

const T := 16
const W := 72
const H := 52
const TYPES := ["temple", "crypt", "cave", "castle", "city"]
var dtype := 0
var theme := 0            # ambient light index used by main: 0 warm, 1 cold, 2 red, 3 violet
var depth := 1
var zone := "town"
var lv := 1
var id := ""
var title := ""
var exit_label := "Leave"
var grid := PackedByteArray()   # 0 wall, 1 floor
var kind := PackedByteArray()
var up_pos := Vector2.ZERO      # the stairs back to the surface
var down_pos := Vector2(-99999, -99999)
var rooms: Array = []
var links: Array = []
var entry := 0
var vault := -1
var secret := Rect2i()
var rng := RandomNumberGenerator.new()
var img: Image
var tex: ImageTexture
var switches: Array = []
var gate: Node2D
var cracked: Node
var chests: Array = []
var guardian: Node = null
var t := 0.0
var amb_col := Color(0.2, 0.2, 0.22)
var torches: Array = []
var lights: Array = []
var fx: Node2D
var light_t := 0.0

# ------------------------------------------------------------------ objects
class DObj extends Node2D:
	var k := "torch"
	var s := 0
	var on := false
	var tt := 0.0
	var dt_ := 0
	var light: PointLight2D
	var open_k := 0.0
	var body: StaticBody2D
	var glow: Node2D
	var kglow: Node2D
	func _ready() -> void:
		if k in ["statue", "pillar", "sarcophagus", "crystal", "stalag", "brazier", "lever"]:
			material = preload("res://scripts/props.gd").lean_mat()   # free-standing: leans with the camera like the surface world
		if k in ["brazier", "rune", "lever"]:
			# a vault key floats over every switch until it is taken: visible from across the dark room
			kglow = Glow.new()
			kglow.col = Color(1.0, 0.82, 0.35)
			kglow.rad = 14.0
			kglow.amp = 0.55
			kglow.flick = 0.3
			kglow.position = Vector2(0, -30)
			add_child(kglow)
		if k in ["torch", "brazier", "candles"]:
			light = Game.light(Color(1.0, 0.66, 0.34) if dt_ != 1 else Color(0.72, 0.52, 1.0), 1.0 if k == "torch" else (0.0 if k == "brazier" and not on else 0.8), 1.7 if k == "torch" else 1.3)
			light.position = Vector2(0, -18 if k == "torch" else -10)
			add_child(light)
			glow = Glow.new()
			glow.col = light.color
			glow.rad = 16.0 if k == "torch" else 12.0
			glow.s = s
			glow.position = Vector2(0, -16 if k == "torch" else -9)
			glow.visible = not (k == "brazier" and not on)
			add_child(glow)
		elif k in ["crystal", "rune", "pool"]:
			var lc: Color = Color(0.5, 0.85, 1.0) if k != "crystal" else [Color("6ad0ff"), Color("c88aff"), Color("7affc0")][s % 3]
			light = Game.light(lc, 0.0 if k == "rune" and not on else 0.6, 0.9)
			light.position = Vector2(0, -8)
			add_child(light)
			glow = Glow.new()
			glow.col = lc
			glow.rad = 10.0
			glow.amp = 0.3
			glow.flick = 0.2
			glow.s = s
			glow.position = Vector2(0, -8)
			glow.visible = not (k == "rune" and not on)
			add_child(glow)
		elif k == "altar":
			glow = Glow.new()
			glow.col = Color(1.0, 0.8, 0.4)
			glow.rad = 12.0
			glow.flick = 0.3
			glow.position = Vector2(0, -20)
			add_child(glow)
		if k in ["pillar", "statue", "sarcophagus", "gate", "altar"]:
			body = StaticBody2D.new()
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = {"pillar": Vector2(12, 8), "statue": Vector2(14, 8), "sarcophagus": Vector2(30, 12), "gate": Vector2(34, 10), "altar": Vector2(26, 10)}[k]
			cs.shape = sh
			cs.position = Vector2(0, -sh.size.y / 2.0)
			body.add_child(cs)
			add_child(body)
	func set_on(v: bool) -> void:
		on = v
		if light and k in ["brazier", "rune"]:
			light.energy = 0.9 if on else 0.0
		if glow:
			glow.visible = on or not (k in ["brazier", "rune"])
		if kglow:
			kglow.visible = not on
		queue_redraw()
	const STATIC := ["pillar", "statue", "bones", "sarcophagus", "banner", "web", "rubble", "skulls", "stalag", "roots"]
	var rd := 0.0
	func _process(dt: float) -> void:
		tt += dt
		if k in STATIC:
			set_process(false)
			return
		if k == "gate" and on and open_k < 1.0:
			open_k = minf(1.0, open_k + dt * 0.8)
			if open_k >= 1.0 and body:
				body.queue_free()
				body = null
		var cam := get_viewport().get_camera_2d()
		if cam and absf(global_position.x - cam.get_screen_center_position().x) > 270.0 or cam and absf(global_position.y - cam.get_screen_center_position().y) > 170.0:
			return
		if light and light.visible and (k == "torch" or (k == "brazier" and on)):
			light.energy = 0.95 + 0.14 * sin(tt * 9.0 + s) * sin(tt * 5.3)
		rd -= dt
		if rd <= 0.0:
			rd = 1.0 / 30.0
			queue_redraw()
	func _flame(p: Vector2, sc := 1.0) -> void:
		var f := sin(tt * 12.0 + s) * 0.8
		Puppet.poly(self, PackedVector2Array([p + Vector2(-3, 0) * sc, p + Vector2(f, -8) * sc, p + Vector2(3, 0) * sc]), Color(1.0, 0.45, 0.1, 0.9))
		Puppet.poly(self, PackedVector2Array([p + Vector2(-1.5, 0) * sc, p + Vector2(f * 0.5, -5) * sc, p + Vector2(1.5, 0) * sc]), Color(1.0, 0.9, 0.45))
	func _draw() -> void:
		var stone: Color = [Color("b89a64"), Color("54525c"), Color("5a4a78"), Color("6a6866"), Color("4a6a66")][dt_]
		var dark: Color = stone.darkened(0.45)
		match k:
			"torch":
				# iron sconce on the wall face, a soot stain above it
				Puppet.poly(self, PackedVector2Array([Vector2(-4, -18), Vector2(4, -18), Vector2(2, -30), Vector2(-2, -30)]), Color(0, 0, 0, 0.22))
				draw_rect(Rect2(-1, -12, 2, 4), Color("2a2a2a"))
				draw_rect(Rect2(-2, -9, 4, 1), Color("1e1e1e"))
				Puppet.poly(self, PackedVector2Array([Vector2(-3, -16), Vector2(3, -16), Vector2(2, -12), Vector2(-2, -12)]), Color("4a3a2a"))
				draw_rect(Rect2(-3, -16, 6, 1), Color("6a5a42"))
				_flame(Vector2(0, -15), 1.25)
				if int(tt * 7.0 + s) % 5 == 0:
					draw_rect(Rect2(sin(tt * 13.0 + s) * 2.0, -24 - fmod(tt * 20.0, 6.0), 1, 1), Color(1.0, 0.75, 0.3))
			"web":
				var wc := Color(0.85, 0.85, 0.9, 0.35)
				var o := Vector2.ZERO
				var dx := 1.0 if s % 2 == 0 else -1.0
				for i in 4:
					var a := deg_to_rad(10.0 + i * 25.0)
					draw_line(o, o + Vector2(cos(a) * dx, sin(a)) * 16.0, wc, 1.0)
				for r in [5.0, 9.0, 13.0]:
					var pts := PackedVector2Array()
					for i in 4:
						var a := deg_to_rad(10.0 + i * 25.0)
						pts.append(o + Vector2(cos(a) * dx, sin(a)) * (r + (i % 2) * 1.0))
					draw_polyline(pts, Color(wc, 0.25), 1.0)
			"chains":
				for c2 in 2:
					var x := -4 + c2 * 8
					var ln := 10 + (s + c2 * 3) % 8
					var sw := sin(tt * 1.2 + s + c2) * 0.8
					for j in ln / 2:
						draw_rect(Rect2(x + sw * j / ln * 2.0, -30 + j * 2, 1, 2), Color("5a5a62") if j % 2 == 0 else Color("3a3a42"))
					if c2 == 0:
						draw_rect(Rect2(x - 1 + sw, -30 + ln, 3, 2), Color("4a4a52"))
			"rubble":
				for i in 5:
					var q := Vector2((i * 7 + s * 3) % 13 - 6, -((i * 5 + s) % 4))
					var rr := 1.5 + (i + s) % 3
					Puppet.disc(self, q + Vector2(0, 1), rr, Color(0, 0, 0, 0.3))
					Puppet.disc(self, q, rr, stone.darkened(0.1 + 0.1 * (i % 2)))
					draw_rect(Rect2(q - Vector2(rr * 0.5, rr * 0.7), Vector2(1, 1)), stone.lightened(0.2))
			"skulls":
				for i in 4:
					var q := Vector2([-4, 3, -1, 6][i], [0, 0, -4, -1][i])
					Puppet.disc(self, q, 2.6, Color("cfc6b0"))
					draw_rect(Rect2(q + Vector2(-1.5, -0.5), Vector2(1, 1)), Color("1a1612"))
					draw_rect(Rect2(q + Vector2(0.5, -0.5), Vector2(1, 1)), Color("1a1612"))
					draw_rect(Rect2(q + Vector2(-1, 1.5), Vector2(2, 1)), Color("8a8270"))
			"stalag":
				var h := 10 + s % 9
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
				Puppet.disc(self, Vector2.ZERO, 6.0, Color(0, 0, 0, 0.3))
				draw_set_transform(Vector2.ZERO)
				Puppet.poly(self, PackedVector2Array([Vector2(-5, 0), Vector2(-1, -h), Vector2(1, -h), Vector2(5, 0)]), stone)
				Puppet.poly(self, PackedVector2Array([Vector2(-5, 0), Vector2(-1, -h), Vector2(0, -h), Vector2(-2, 0)]), stone.lightened(0.18))
				Puppet.poly(self, PackedVector2Array([Vector2(4, 0), Vector2(7, -h * 0.5), Vector2(9, 0)]), stone.darkened(0.15))
			"roots":
				for i in 4:
					var x := -6 + i * 4
					var ln := 8 + (s * 3 + i * 5) % 14
					var pts := PackedVector2Array()
					for j in 6:
						pts.append(Vector2(x + sin(j * 1.3 + i + s) * 1.5, -30 + ln * j / 5.0))
					draw_polyline(pts, Color("3a2e1e") if i % 2 == 0 else Color("4a3e26"), 1.0)
				draw_rect(Rect2(-3, -30 + 6, 2, 2), Color("3a6a2a"))
			"pillar":
				draw_rect(Rect2(-6, -2, 12, 3), dark)
				draw_rect(Rect2(-5, -34, 10, 32), stone)
				draw_rect(Rect2(-5, -34, 3, 32), stone.lightened(0.2))
				draw_rect(Rect2(2, -34, 3, 32), stone.darkened(0.2))
				draw_rect(Rect2(-7, -38, 14, 4), stone.lightened(0.1))
				draw_rect(Rect2(-7, -35, 14, 1), dark)
			"statue":
				draw_rect(Rect2(-8, -6, 16, 6), dark)
				draw_rect(Rect2(-7, -8, 14, 2), stone)
				Puppet.poly(self, PackedVector2Array([Vector2(-5, -8), Vector2(5, -8), Vector2(4, -26), Vector2(-4, -26)]), stone)
				Puppet.disc(self, Vector2(0, -30), 4.0, stone.lightened(0.1))
				draw_line(Vector2(5, -24), Vector2(9, -34), stone.darkened(0.1), 2.0)
				draw_rect(Rect2(-4, -26, 2, 18), Color(1, 1, 1, 0.12))
			"bones":
				draw_line(Vector2(-5, -2), Vector2(4, -4), Color("d8d0bc"), 2.0)
				Puppet.disc(self, Vector2(5, -5), 2.5, Color("e0d8c4"))
				draw_rect(Rect2(4, -6, 1, 1), Color.BLACK)
			"sarcophagus":
				draw_rect(Rect2(-15, -12, 30, 12), dark)
				draw_rect(Rect2(-14, -14, 28, 9), stone)
				draw_rect(Rect2(-14, -14, 28, 2), stone.lightened(0.2))
				draw_rect(Rect2(-2, -13, 4, 7), Color("c8a050"))
				draw_rect(Rect2(-5, -11, 10, 2), Color("c8a050"))
			"crystal":
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
				Puppet.disc(self, Vector2.ZERO, 7.0, Color(0, 0, 0, 0.3))
				draw_set_transform(Vector2.ZERO)
				var cc: Color = [Color("6ad0ff"), Color("c88aff"), Color("7affc0")][s % 3]
				Puppet.poly(self, PackedVector2Array([Vector2(-4, 0), Vector2(-2, -14), Vector2(1, -18), Vector2(3, -10), Vector2(4, 0)]), cc.darkened(0.3))
				Puppet.poly(self, PackedVector2Array([Vector2(-2, 0), Vector2(0, -14), Vector2(2, -8), Vector2(2, 0)]), cc)
				Puppet.poly(self, PackedVector2Array([Vector2(4, 0), Vector2(7, -9), Vector2(8, 0)]), cc.darkened(0.15))
			"banner":
				var bc: Color = [Color("c8a050"), Color("5a2a6a"), Color("3a5a8a"), Color("8a1a1a"), Color("2a6a6a")][dt_]
				draw_rect(Rect2(-6, -30, 12, 1), Color("3a2a1a"))
				Puppet.poly(self, PackedVector2Array([Vector2(-5, -29), Vector2(5, -29), Vector2(5, -14), Vector2(0, -17), Vector2(-5, -14)]), bc)
				draw_rect(Rect2(-1, -26, 2, 6), Color(1, 0.9, 0.6, 0.7))
			"candles":
				for i in 3:
					var x := -5 + i * 5
					draw_rect(Rect2(x - 1, -5 - i % 2 * 2, 2, 5 + i % 2 * 2), Color("e8e0c8"))
					_flame(Vector2(x, -5 - i % 2 * 2), 0.5)
			"pool":
				draw_set_transform(Vector2(0, -4), 0.0, Vector2(1, 0.45))
				Puppet.disc(self, Vector2.ZERO, 20.0, Color("3a3a40"))
				Puppet.disc(self, Vector2.ZERO, 17.0, Color(0.15, 0.4, 0.5, 0.95))
				draw_arc(Vector2.ZERO, 8.0 + sin(tt * 2.0) * 3.0, 0, TAU, 20, Color(0.7, 0.95, 1.0, 0.4), 1.0)
				draw_set_transform(Vector2.ZERO)
			"altar":
				draw_rect(Rect2(-13, -10, 26, 10), dark)
				draw_rect(Rect2(-12, -12, 24, 4), stone.lightened(0.15))
				draw_rect(Rect2(-3, -18, 6, 6), Color("c8a050"))
				Puppet.disc(self, Vector2(0, -20), 2.0 + sin(tt * 3.0) * 0.5, Color(1.0, 0.85, 0.4, 0.8))
			"lever":
				draw_rect(Rect2(-5, -4, 10, 4), Color("3a3a40"))
				var ang := -0.7 if not on else 0.7
				draw_line(Vector2(0, -3), Vector2(0, -3) + Vector2.from_angle(-PI / 2.0 + ang) * 12.0, Color("8a6a3a"), 2.0)
				Puppet.disc(self, Vector2(0, -3) + Vector2.from_angle(-PI / 2.0 + ang) * 12.0, 2.0, Color("c83a2a") if not on else Color("4ac86a"))
			"brazier":
				Puppet.poly(self, PackedVector2Array([Vector2(-6, -10), Vector2(6, -10), Vector2(3, -4), Vector2(-3, -4)]), Color("6a5a3a"))
				draw_rect(Rect2(-1, -4, 2, 4), Color("4a3a2a"))
				draw_rect(Rect2(-4, -1, 8, 1), Color("4a3a2a"))
				if on:
					_flame(Vector2(0, -10), 1.3)
				else:
					draw_rect(Rect2(-4, -11, 8, 1), Color("2a2a2a"))
			"rune":
				Puppet.poly(self, PackedVector2Array([Vector2(-6, 0), Vector2(-7, -20), Vector2(0, -24), Vector2(7, -20), Vector2(6, 0)]), stone.darkened(0.2))
				var rc := Color(0.5, 0.9, 1.0, 0.7 + 0.3 * sin(tt * 3.0)) if on else Color(0.25, 0.25, 0.3)
				draw_line(Vector2(0, -19), Vector2(0, -6), rc, 1.0)
				draw_line(Vector2(-3, -15), Vector2(3, -10), rc, 1.0)
				draw_line(Vector2(3, -15), Vector2(-3, -10), rc, 1.0)
			"gate":
				# a portcullis that rises into the wall
				var up := open_k * 30.0
				draw_rect(Rect2(-17, -36, 34, 4), Color("2a2a30"))
				for i in 7:
					var x := -15 + i * 5
					draw_rect(Rect2(x, -32, 2, maxf(0.0, 30 - up)), Color("5a5a62"))
				for j in 4:
					var y := -28 + j * 8
					if y < -up + 2:
						continue
					draw_rect(Rect2(-16, y - up * 0.0, 32, 2), Color("4a4a52"))
				for i in 7:
					var x := -15 + i * 5
					if 30 - up > 0:
						Puppet.poly(self, PackedVector2Array([Vector2(x - 1, -2 - up), Vector2(x + 3, -2 - up), Vector2(x + 1, 1 - up)]), Color("6a6a72"))
			"stairs":
				for i in 4:
					draw_rect(Rect2(-12 + i, -20 + i * 5, 24 - i * 2, 5), stone.lightened(0.1 - i * 0.08))
					draw_rect(Rect2(-12 + i, -20 + i * 5, 24 - i * 2, 1), stone.lightened(0.3))
				draw_rect(Rect2(-13, -24, 26, 4), Color(0.9, 0.85, 0.6, 0.15 + 0.1 * sin(tt * 2.0)))
		if k in ["brazier", "rune", "lever"] and not on:
			var by := -31.0 + sin(tt * 2.6 + s) * 2.0
			var kc := Color("f2cc62")
			var kd := Color("8a6420")
			draw_arc(Vector2(-3, by), 2.8, 0, TAU, 12, kd, 2.5)
			draw_arc(Vector2(-3, by), 2.8, 0, TAU, 12, kc, 1.2)
			draw_rect(Rect2(-0.5, by - 1.0, 7, 2), kd)
			draw_rect(Rect2(-0.5, by - 0.5, 7, 1), kc)
			draw_rect(Rect2(4.5, by, 1.5, 3), kc)
			draw_rect(Rect2(2.0, by, 1.5, 2), kc)
			if int(tt * 3.0 + s) % 4 == 0:
				draw_rect(Rect2(-4 + fmod(tt * 7.0, 9.0), by - 4, 1, 1), Color(1, 1, 0.85))

## Additive, unlit halo: makes flames, crystals and runes read as light sources in the dark.
class Glow extends Node2D:
	var col := Color(1.0, 0.6, 0.3)
	var rad := 18.0
	var amp := 0.35
	var flick := 1.0
	var tt := 0.0
	var s := 0.0
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		z_index = 2
	var rd := 0.0
	func _process(dt: float) -> void:
		tt += dt
		rd -= dt
		if rd > 0.0 or flick < 0.05:
			return
		rd = 1.0 / 30.0
		var cam := get_viewport().get_camera_2d()
		if cam and (absf(global_position.x - cam.get_screen_center_position().x) > 280.0 or absf(global_position.y - cam.get_screen_center_position().y) > 180.0):
			return
		queue_redraw()
	func _draw() -> void:
		var f := 1.0 + flick * 0.12 * sin(tt * 9.0 + s) * sin(tt * 5.7 + s * 2.0)
		for i in 5:
			var k := 1.0 - i / 5.0
			Puppet.disc(self, Vector2.ZERO, rad * f * (0.25 + 0.75 * (i + 1) / 5.0), Color(col.r, col.g, col.b, amp * 0.22 * k))

## Ambient life of a dungeon: dust or spores drifting through the air, shafts of light from cracks
## in the ceiling, water dripping from the vaults, smoke curling off the torches.
class DFx extends Node2D:
	var dg: Node
	var motes: Array = []
	var shafts: Array = []     # [top, bottom, width, phase]
	var drips: Array = []      # {p, y, st}
	var smoke: Array = []      # {p, t}
	var drip_t := 1.0
	var tt := 0.0
	var mcol := Color.WHITE
	var rise := 0.0
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		z_index = 60
		mcol = [Color(1.0, 0.85, 0.55), Color(0.75, 0.65, 1.0), Color(0.5, 0.9, 1.0), Color(0.95, 0.85, 0.75), Color(0.5, 1.0, 0.85)][dg.dtype]
		rise = [3.0, -1.0, 6.0, 2.0, 5.0][dg.dtype]
		for i in 70:
			motes.append({"p": Vector2(randf_range(-260, 260), randf_range(-160, 160)), "ph": randf() * TAU, "v": Vector2(randf_range(-4, 4), randf_range(-3, 2) - rise), "big": randf() < 0.12})
	func _cam() -> Vector2:
		var c := get_viewport().get_camera_2d()
		return c.get_screen_center_position() if c else Vector2.ZERO
	func _process(dt: float) -> void:
		tt += dt
		var cc := _cam() - global_position
		for m in motes:
			m.p += m.v * dt + Vector2(sin(tt * 0.7 + m.ph) * 3.0, cos(tt * 0.5 + m.ph) * 1.5) * dt
			var r: Vector2 = m.p - cc
			if r.x < -260: m.p.x += 520
			elif r.x > 260: m.p.x -= 520
			if r.y < -160: m.p.y += 320
			elif r.y > 160: m.p.y -= 320
		# water finds its way down
		drip_t -= dt
		if drip_t <= 0.0 and dg.dtype != 0:
			drip_t = randf_range(0.5, 1.6)
			var p := cc + Vector2(randf_range(-220, 220), randf_range(-120, 120))
			var tp := Vector2i(p / 16.0)
			if tp.x > 0 and tp.y > 0 and tp.x < 72 and tp.y < 52 and dg.kind[tp.y * 72 + tp.x] == 1:
				drips.append({"p": p, "y": -60.0, "st": 0.0})
		for d in drips:
			if d.y < 0.0:
				d.y = minf(0.0, d.y + dt * 140.0)
				if d.y >= 0.0 and d.p.distance_to(cc) < 140.0:
					Sfx.play("drip")
			else:
				d.st += dt
		for i in range(drips.size() - 1, -1, -1):
			if drips[i].st >= 0.7:
				drips.remove_at(i)
		# smoke from every torch in view
		if randf() < dt * 6.0:
			for o in dg.torches:
				if o.position.distance_to(cc) < 220.0 and randf() < 0.3:
					smoke.append({"p": o.position + Vector2(randf_range(-1, 1), -24), "t": 0.0})
		for s in smoke:
			s.t += dt
			s.p += Vector2(sin(s.t * 3.0) * 6.0, -10.0) * dt
		for i in range(smoke.size() - 1, -1, -1):
			if smoke[i].t >= 1.6:
				smoke.remove_at(i)
		queue_redraw()
	func _draw() -> void:
		var cc := _cam() - global_position
		# shafts of pale light falling from cracks in the vault
		for sh in shafts:
			if absf(sh[0].x - cc.x) > 300 or absf(sh[1].y - cc.y) > 220:
				continue
			var a: float = 0.10 + 0.04 * sin(tt * 0.6 + sh[3])
			var w: float = sh[2]
			var top: Vector2 = sh[0]
			var bot: Vector2 = sh[1]
			var sk := Vector2(14, 0)
			draw_polygon(PackedVector2Array([top + Vector2(-w * 0.4, 0), top + Vector2(w * 0.4, 0), bot + sk + Vector2(w * 0.6, 0), bot + sk + Vector2(-w * 0.6, 0)]),
				PackedColorArray([Color(mcol, a * 1.6), Color(mcol, a * 1.6), Color(mcol, 0.0), Color(mcol, 0.0)]))
			draw_polygon(PackedVector2Array([top + Vector2(-w * 0.15, 0), top + Vector2(w * 0.15, 0), bot + sk + Vector2(w * 0.25, 0), bot + sk + Vector2(-w * 0.25, 0)]),
				PackedColorArray([Color(mcol, a), Color(mcol, a), Color(mcol, a * 0.3), Color(mcol, a * 0.3)]))
			draw_set_transform(bot + sk, 0.0, Vector2(1, 0.4))
			Puppet.disc(self, Vector2.ZERO, w * 0.75, Color(mcol, a * 0.55))
			Puppet.disc(self, Vector2.ZERO, w * 0.45, Color(mcol, a * 0.6))
			draw_set_transform(Vector2.ZERO)
			# dust turning in the beam
			for i in 7:
				var f := fmod(tt * 0.05 + i * 0.143 + sh[3], 1.0)
				var q := top.lerp(bot + sk, f) + Vector2(sin(tt + i * 2.0) * w * 0.3, 0)
				draw_rect(Rect2(q.round(), Vector2(1, 1)), Color(1, 1, 0.9, 0.5 * sin(f * PI)))
		for m in motes:
			var tw := 0.5 + 0.5 * sin(tt * 2.2 + m.ph * 3.0)
			var q: Vector2 = (m.p as Vector2).round()
			if m.big:
				draw_rect(Rect2(q - Vector2(1, 0), Vector2(3, 1)), Color(mcol, 0.10 * tw))
				draw_rect(Rect2(q - Vector2(0, 1), Vector2(1, 3)), Color(mcol, 0.10 * tw))
			draw_rect(Rect2(q, Vector2(1, 1)), Color(mcol, (0.38 if m.big else 0.22) * tw))
		for d in drips:
			if d.y < 0.0:
				draw_rect(Rect2((d.p + Vector2(0, d.y)).round(), Vector2(1, 2)), Color(0.6, 0.75, 0.9, 0.6))
			else:
				var r: float = 1.0 + d.st * 12.0
				draw_set_transform(d.p, 0.0, Vector2(1, 0.45))
				draw_arc(Vector2.ZERO, r, 0, TAU, 14, Color(0.6, 0.8, 0.95, 0.35 * (1.0 - d.st / 0.7)), 1.0)
				draw_set_transform(Vector2.ZERO)
		for s in smoke:
			var k: float = s.t / 1.6
			Puppet.disc(self, s.p, 1.5 + k * 4.0, Color(0.5, 0.45, 0.4, 0.07 * (1.0 - k)))

class Urn extends StaticBody2D:
	var hp := 1.0
	var dead := false
	var is_boss := false
	var riposte := 0.0
	var rad := 5.0
	var s := 0
	var col := Color("8a5a3a")
	var wall := false
	var dg: Node
	func height() -> float:
		return 10.0
	func _ready() -> void:
		add_to_group("breakable")
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(16, 16) if wall else Vector2(8, 6)
		cs.shape = sh
		cs.position = Vector2(0, -8) if wall else Vector2(0, -3)
		add_child(cs)
	func take_hit(_d: float, _dir: Vector2, _crit := false, _pz := 1.0) -> void:
		if dead:
			return
		hp -= 1.0
		var mn := get_tree().get_first_node_in_group("main")
		mn.sparks(global_position + Vector2(0, -6), 4)
		Sfx.play("block")
		if hp > 0.0:
			mn.shake(1.0)
			return
		dead = true
		mn.dust(global_position, 10)
		mn.shake(3.0 if wall else 1.0)
		if wall:
			Sfx.play("slam")
			dg.open_secret()
		else:
			Sfx.play("hit")
			if randf() < 0.6:
				for i in 2 + randi() % 3:
					mn.loot.append({"k": "gold", "n": 4 + randi() % 8, "p": global_position + Vector2(randf_range(-8, 8), randf_range(-3, 6)), "t": 0.0})
			if randf() < 0.18:
				mn.loot.append({"k": "item", "id": ["herb", "bread", "bone", "iron"][randi() % 4], "p": global_position, "t": 0.0})
		queue_free()
	func _draw() -> void:
		if wall:
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
		Puppet.disc(self, Vector2.ZERO, 6.0, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		Puppet.poly(self, PackedVector2Array([Vector2(-3, 0), Vector2(-5, -5), Vector2(-3, -10), Vector2(3, -10), Vector2(5, -5), Vector2(3, 0)]), col)
		draw_rect(Rect2(-2, -12, 4, 2), col.darkened(0.3))
		draw_rect(Rect2(-4, -7, 8, 1), col.lightened(0.2))

# ------------------------------------------------------------------ build
func build(spec: Array) -> void:
	# spec: [id, title, type, pos, zone, lv]
	id = spec[0]
	title = spec[1]
	dtype = TYPES.find(spec[2])
	zone = spec[4]
	lv = spec[5]
	theme = [0, 3, 1, 0, 1][dtype]
	exit_label = "Leave " + title
	rng.seed = hash(id)
	y_sort_enabled = true
	_layout()
	_kinds()
	_floor_node()
	_collision()
	_populate()
	_atmosphere()

func _carve(r: Rect2i, v := 1) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x > 0 and y > 2 and x < W - 1 and y < H - 1:
				grid[y * W + x] = v

func _layout() -> void:
	grid.resize(W * H)
	grid.fill(0)
	for tries in 600:
		if rooms.size() >= 12:
			break
		var w := rng.randi_range(8, 14)
		var h := rng.randi_range(6, 10)
		var r := Rect2i(rng.randi_range(3, W - w - 3), rng.randi_range(5, H - h - 3), w, h)
		var ok := true
		for o in rooms:
			if r.grow(3).intersects(o):
				ok = false
				break
		if ok:
			rooms.append(r)
	# entrance: the southernmost room
	for i in rooms.size():
		if rooms[i].end.y > rooms[entry].end.y:
			entry = i
	# minimum spanning tree over the room centres
	var inside := [entry]
	while inside.size() < rooms.size():
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for a in inside:
			for b in rooms.size():
				if b in inside:
					continue
				var d := Vector2(rooms[a].get_center()).distance_to(Vector2(rooms[b].get_center()))
				if d < bd:
					bd = d
					best = Vector2i(a, b)
		links.append(best)
		inside.append(best.y)
	# the vault: the leaf room farthest from the entrance
	var deg := {}
	for l in links:
		deg[l.x] = deg.get(l.x, 0) + 1
		deg[l.y] = deg.get(l.y, 0) + 1
	var far := -1.0
	for i in rooms.size():
		if i != entry and deg.get(i, 0) == 1:
			var d := Vector2(rooms[i].get_center()).distance_to(Vector2(rooms[entry].get_center()))
			if d > far:
				far = d
				vault = i
	# a couple of loops make it a place to explore, not a corridor (never into the vault)
	for n in 2:
		var a := rng.randi() % rooms.size()
		var b := rng.randi() % rooms.size()
		if a != b and a != vault and b != vault:
			links.append(Vector2i(a, b))
	for r in rooms:
		_carve(r)
	for l in links:
		var a: Vector2i = rooms[l.x].get_center()
		var b: Vector2i = rooms[l.y].get_center()
		var corner := Vector2i(b.x, a.y) if rng.randf() < 0.5 else Vector2i(a.x, b.y)
		_corridor(a, corner)
		_corridor(corner, b)
	# a secret room hidden behind a cracked wall, off one of the side rooms
	for tries in 200:
		var ri := rng.randi() % rooms.size()
		if ri == entry or ri == vault:
			continue
		var r: Rect2i = rooms[ri]
		var left := rng.randf() < 0.5
		var sr := Rect2i(r.position.x - 9 if left else r.end.x + 3, r.position.y + 1, 6, 5)
		if sr.position.x < 2 or sr.end.x > W - 2 or sr.end.y > H - 2:
			continue
		var clear := true
		for y in range(sr.position.y - 2, sr.end.y + 2):
			for x in range(sr.position.x - 1, sr.end.x + 1):
				if x < 0 or y < 0 or x >= W or y >= H or grid[y * W + x] == 1:
					clear = false
		if not clear:
			continue
		secret = sr
		_carve(sr)
		var cy := sr.position.y + 2
		var x0 := sr.end.x if left else r.end.x
		var x1 := r.position.x if left else sr.position.x
		for x in range(x0, x1):
			grid[cy * W + x] = 1
		var crack := Vector2i(r.position.x - 1 if left else r.end.x, cy)
		set_meta("crack", crack)
		break

func _corridor(a: Vector2i, b: Vector2i) -> void:
	var x0 := mini(a.x, b.x)
	var x1 := maxi(a.x, b.x)
	var y0 := mini(a.y, b.y)
	var y1 := maxi(a.y, b.y)
	_carve(Rect2i(x0, y0, x1 - x0 + 2, y1 - y0 + 2))

func _kinds() -> void:
	kind.resize(W * H)
	for y in H:
		for x in W:
			var i := y * W + x
			if grid[i] == 1:
				kind[i] = 1
			else:
				var b1 := y + 1 < H and grid[i + W] == 1
				var b2 := y + 2 < H and grid[i + 2 * W] == 1 and grid[i + W] == 0
				kind[i] = 5 if b1 else (4 if b2 else 6)
	# ritual runners in the entrance hall and the vault
	for ri in [entry, vault]:
		if ri < 0:
			continue
		var r: Rect2i = rooms[ri]
		var cx := r.get_center().x
		for y in range(r.position.y + 1, r.end.y - 1):
			for x in range(cx - 1, cx + 1):
				kind[y * W + x] = 2
	# a still pool in the heart of a lost city or a cave
	if dtype in [2, 4] and rooms.size() > 3:
		var r: Rect2i = rooms[(entry + 2) % rooms.size()]
		if (entry + 2) % rooms.size() != vault:
			var c := r.get_center()
			for y in range(c.y - 1, c.y + 2):
				for x in range(c.x - 2, c.x + 3):
					kind[y * W + x] = 3
	if has_meta("crack"):
		var cr: Vector2i = get_meta("crack")
		kind[cr.y * W + cr.x] = 8

func _floor_node() -> void:
	img = Image.create(W, H, false, Image.FORMAT_R8)
	for y in H:
		for x in W:
			img.set_pixel(x, y, Color(kind[y * W + x] / 255.0, 0, 0))
	tex = ImageTexture.create_from_image(img)
	var fl := ColorRect.new()
	fl.size = Vector2(W * T, H * T)
	fl.z_index = -5
	fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/dungeon.gdshader")
	sm.set_shader_parameter("map", tex)
	sm.set_shader_parameter("size", Vector2(W * T, H * T))
	sm.set_shader_parameter("tiles", Vector2(W, H))
	sm.set_shader_parameter("dtype", dtype)
	fl.material = sm
	add_child(fl)

func _collision() -> void:
	var sb := StaticBody2D.new()
	add_child(sb)
	for y in H:
		var run := -1
		for x in W + 1:
			var solid := x < W and (grid[y * W + x] == 0 or kind[y * W + x] == 3)
			if solid and run < 0:
				run = x
			elif not solid and run >= 0:
				var cs := CollisionShape2D.new()
				var sh := RectangleShape2D.new()
				sh.size = Vector2((x - run) * T, T)
				cs.shape = sh
				cs.position = Vector2((run + x) * T / 2.0, y * T + T / 2.0)
				sb.add_child(cs)
				run = -1

func _obj(k: String, p: Vector2, s := 0) -> DObj:
	var d := DObj.new()
	d.k = k
	d.s = s
	d.dt_ = dtype
	d.position = p
	add_child(d)
	if d.light:
		lights.append(d.light)
	if k == "torch":
		torches.append(d)
	return d

func _atmosphere() -> void:
	# darker than the mines: the torches, the crystals and Kael's lantern have to carry the light
	amb_col = [Color(0.25, 0.20, 0.16), Color(0.15, 0.14, 0.21), Color(0.13, 0.15, 0.23), Color(0.21, 0.17, 0.15), Color(0.12, 0.20, 0.20)][dtype]
	var fog := ColorRect.new()
	fog.size = Vector2(W * T, H * T)
	fog.z_index = 55
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/dungeon_fog.gdshader")
	fm.set_shader_parameter("size", Vector2(W * T, H * T))
	fm.set_shader_parameter("tint", [Color(0.85, 0.72, 0.55), Color(0.55, 0.5, 0.75), Color(0.5, 0.65, 0.85), Color(0.6, 0.58, 0.56), Color(0.45, 0.8, 0.72)][dtype])
	fm.set_shader_parameter("strength", [0.14, 0.24, 0.2, 0.14, 0.22][dtype])
	fog.material = fm
	add_child(fog)
	fx = DFx.new()
	fx.dg = self
	add_child(fx)
	# shafts of daylight through the broken vault in two or three rooms
	var cand: Array = []
	for i in rooms.size():
		if i != vault and rooms[i].size.y >= 6:
			cand.append(i)
	cand.shuffle()
	for n in mini(3 if dtype != 1 else 1, cand.size()):
		var r: Rect2i = rooms[cand[n]]
		var x := (r.position.x + rng.randi_range(2, maxi(2, r.size.x - 3))) * T + 8
		fx.shafts.append([Vector2(x, r.position.y * T - 20), Vector2(x, (r.end.y - 2) * T), 22.0 + rng.randf() * 14.0, rng.randf() * TAU])

func _room_floor(r: Rect2i, margin := 1) -> Array:
	var out: Array = []
	for y in range(r.position.y + margin, r.end.y - margin):
		for x in range(r.position.x + margin, r.end.x - margin):
			if kind[y * W + x] == 1:
				out.append(Vector2i(x, y))
	return out

func _populate() -> void:
	var er: Rect2i = rooms[entry]
	up_pos = Vector2(er.get_center().x * T + 8, (er.end.y - 1) * T + 12)
	_obj("stairs", up_pos)
	var pool_e: Array = [["skel", "ghoul", "wraith"], ["skel", "wraith", "banshee", "ghoul"], ["spider", "skel", "wraith"], ["knight", "skel", "ghoul"], ["drowned", "skel", "wraith"]][dtype]
	var sw_kind: String = ["brazier", "candles", "rune", "lever", "rune"][dtype]
	if sw_kind == "candles":
		sw_kind = "brazier"
	var side: Array = []
	var wet: Array = []
	for i in rooms.size():
		if i != entry and i != vault:
			# rooms with a pool get keys only if nothing else is left
			var r0: Rect2i = rooms[i]
			var has_pool := false
			for y in range(r0.position.y, r0.end.y):
				for x in range(r0.position.x, r0.end.x):
					if kind[y * W + x] == 3:
						has_pool = true
			(wet if has_pool else side).append(i)
	for i in range(side.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp = side[i]
		side[i] = side[j]
		side[j] = tmp
	side.append_array(wet)
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		# torches on the north wall, banners between them
		for x in range(r.position.x + 2, r.end.x - 1, 4):
			if grid[(r.position.y - 1) * W + x] == 0:
				if (x - r.position.x) % 8 == 2:
					_obj("torch", Vector2(x * T + 8, r.position.y * T + 2), x)
				elif dtype != 2:
					_obj("banner", Vector2(x * T + 8, r.position.y * T + 2), x)
		# cobwebs in the upper corners, chains and roots on the walls, rubble and bones on the floor
		if dtype != 4 or i % 2 == 0:
			_obj("web", Vector2(r.position.x * T, r.position.y * T - 8), 0)
			_obj("web", Vector2(r.end.x * T, r.position.y * T - 8), 1)
		for x in range(r.position.x + 4, r.end.x - 1, 4):
			if grid[(r.position.y - 1) * W + x] == 0 and (x - r.position.x) % 8 == 4:
				if dtype in [1, 3]:
					_obj("chains", Vector2(x * T + 8, r.position.y * T + 2), x + i)
				elif dtype in [2, 4]:
					_obj("roots", Vector2(x * T + 8, r.position.y * T + 2), x + i)
		var deb := _room_floor(r, 1)
		deb.shuffle()
		for n in mini(2 + rng.randi() % 3, deb.size()):
			var c: Vector2i = deb[n]
			if kind[c.y * W + c.x] != 1:
				continue
			var dk: String = ["rubble", "rubble", "skulls"][n % 3] if dtype != 2 else ["stalag", "stalag", "rubble"][n % 3]
			if dtype == 0 and dk == "skulls":
				dk = "rubble"
			_obj(dk, Vector2(c) * T + Vector2(rng.randi_range(3, 13), rng.randi_range(8, 14)), n * 13 + i)
		# pillars in big halls
		if r.size.x >= 11 and r.size.y >= 8 and dtype != 2:
			for px in [r.position.x + 2, r.end.x - 3]:
				for py in [r.position.y + 2, r.end.y - 2]:
					_obj("pillar", Vector2(px * T + 8, py * T + 12), px + py)
		var fl := _room_floor(r, 2)
		fl.shuffle()
		var dec := ["statue", "bones", "bones", "candles"] if dtype < 2 else (["crystal", "crystal", "bones"] if dtype == 2 else ["statue", "bones", "candles"])
		for n in mini(3, fl.size()):
			var c: Vector2i = fl[n]
			if kind[c.y * W + c.x] != 1:
				continue
			var kk: String = dec[(n + i) % dec.size()]
			if dtype == 1 and n == 0 and i % 2 == 0:
				kk = "sarcophagus"
			_obj(kk, Vector2(c) * T + Vector2(8, 13), n + i * 7)
		# breakable urns along the walls
		for n in 2 + rng.randi() % 3:
			var ux := rng.randi_range(r.position.x + 1, r.end.x - 2)
			var u := Urn.new()
			u.position = Vector2(ux * T + 8, (r.position.y + 1) * T + 6)
			u.col = [Color("a87a4a"), Color("5a5a66"), Color("6a5a8a"), Color("7a6a5a"), Color("4a7a72")][dtype]
			u.dg = self
			add_child(u)
		# the restless dead
		if i != entry:
			var spots := _room_floor(r, 2)
			spots.shuffle()
			var n_e := 1 + rng.randi() % 3 if i != vault else 0
			for n in mini(n_e, spots.size()):
				_enemy(pool_e[(n + i) % pool_e.size()], Vector2(spots[n]) * T + Vector2(8, 12), lv)
	# three switches in three side rooms open the vault
	for n in mini(3, side.size()):
		var r: Rect2i = rooms[side[n]]
		var p := Vector2(r.get_center().x * T + 8, (r.position.y + 1) * T + 12)
		_clear_around(p, 34.0)
		var sw := _obj(sw_kind, p, n)
		switches.append(sw)
	# the vault: gate, guardian, treasure
	if vault >= 0:
		var vr: Rect2i = rooms[vault]
		var gp := _gate_spot(vr)
		gate = _obj("gate", gp, 0)
		var cp := Vector2(vr.get_center().x * T + 8, (vr.position.y + 2) * T + 12)
		_obj("altar", cp + Vector2(0, -10), 0)
		_chest("vault", cp + Vector2(0, 14))
		var gn: String = ["Temple", "Tomb", "Hollow", "Keep", "Vault"][dtype]
		guardian = _enemy(pool_e[0] if dtype != 3 else "knight", Vector2(vr.get_center()) * T + Vector2(8, 40), lv + 2)
		guardian.elite = "Guardian of the " + gn
		guardian.title = guardian.elite
		guardian.hp *= 3.6
		guardian.mhp = guardian.hp
		guardian.dmg *= 1.4
		guardian.xp *= 6
	# the secret room
	if has_meta("crack"):
		var cr: Vector2i = get_meta("crack")
		cracked = Urn.new()
		cracked.wall = true
		cracked.hp = 3.0
		cracked.dg = self
		cracked.position = Vector2(cr) * T + Vector2(8, 16)
		add_child(cracked)
		_chest("secret", Vector2(secret.get_center()) * T + Vector2(8, 12))
		_obj("candles", Vector2(secret.position.x + 1, secret.position.y + 1) * T + Vector2(8, 12), 3)
		_obj("bones", Vector2(secret.end.x - 2, secret.end.y - 1) * T + Vector2(8, 8), 4)
	# a scatter of ordinary chests
	var sr: Array = side.duplicate()
	for n in mini(2, sr.size()):
		var r: Rect2i = rooms[sr[sr.size() - 1 - n]]
		_chest("c%d" % n, Vector2(r.end.x - 2, r.end.y - 2) * T + Vector2(8, 12))

## Nothing may stand in front of a key or a chest: urns, statues, candles and rubble placed earlier are cleared away.
	# Kingdom of Blood: red crystal veins and a beast in the ice (Frostfang), rune stones and a ritual circle (Scarlet Dunes)
	var kd: Array = []
	if zone in ["snow", "high"]:
		kd = ["bloodcrystal", "crystal_small", "frozenbeast", "crystal_small", "bloodcrystal", "crystal_small"]
	elif zone == "desert":
		kd = ["runecircle", "obelisk_broken", "obelisk", "obelisk_broken"]
	var nk := 0
	for i in rooms.size():
		if nk >= kd.size():
			break
		if i == entry or i == vault:
			continue
		var r: Rect2i = rooms[i]
		var fl := _room_floor(r, 2)
		fl.shuffle()
		for c in fl:
			if kind[c.y * W + c.x] != 1:
				continue
			preload("res://scripts/kob_deco.gd").make(self, kd[nk], Vector2(c) * T + Vector2(8, 14))
			nk += 1
			break
	var story = get_tree().get_first_node_in_group("story") if is_inside_tree() else null
	if story:
		story.dungeon_pages(self)

func _clear_around(p: Vector2, r: float) -> void:
	# a generous box: the approach from the room below matters most
	for c in get_children():
		var d: Vector2 = c.position - p if c is Node2D else Vector2(9999, 9999)
		var inside := absf(d.x) < r + 8.0 and d.y > -r and d.y < r * 1.8
		if c is Urn and not c.wall and inside:
			c.free()
		elif c is DObj and c.k in ["statue", "bones", "candles", "pillar", "rubble", "skulls", "stalag", "sarcophagus", "crystal"] and inside:
			c.free()
	lights = lights.filter(func(l): return is_instance_valid(l))

func _gate_spot(vr: Rect2i) -> Vector2:
	# the corridor tiles touching the vault's walls
	var cand: Array = []
	for x in range(vr.position.x, vr.end.x):
		for y in [vr.position.y - 1, vr.end.y]:
			if y >= 0 and y < H and grid[y * W + x] == 1:
				cand.append(Vector2i(x, y))
	for y in range(vr.position.y, vr.end.y):
		for x in [vr.position.x - 1, vr.end.x]:
			if x >= 0 and x < W and grid[y * W + x] == 1:
				cand.append(Vector2i(x, y))
	if cand.is_empty():
		return Vector2(vr.get_center()) * T
	var a: Vector2 = Vector2(cand[0])
	var sum := Vector2.ZERO
	for c in cand:
		sum += Vector2(c)
	sum /= cand.size()
	# block the whole opening with collision tiles; the gate node draws over it
	for c in cand:
		var b := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(T, T)
		cs.shape = sh
		b.add_child(cs)
		b.position = Vector2(c) * T + Vector2(8, 8)
		b.set_meta("gate_block", true)
		add_child(b)
	return sum * T + Vector2(8, 16)

func _enemy(k: String, p: Vector2, l: int) -> Node:
	# under the gates of the far isles live the creatures of that isle
	if id.begins_with("gate_") and randf() < 0.6:
		var own: Array = {"hrim": ["stalker", "rimehorn", "frostowl"], "skarn": ["magmacrab", "cinderhound", "sootwing"], "verd": ["mantis", "gulper", "mawblossom"], "aval": ["scarab", "sunhart", "griffin"], "coral": ["boxer", "medusa", "wreckback"], "grave": ["bonepede", "carrion", "shroudmoth"]}.get(id.trim_prefix("gate_"), preload("res://scripts/wilds.gd").D.get(id.trim_prefix("gate_"), {}).get("own", [k]))
		if not preload("res://scripts/enemy.gd").BOSS.has(k): k = own[randi() % own.size()]
	var e = preload("res://scripts/enemy.gd").make(k)
	e.setup(k, global_position + p, zone, l)
	add_child(e)
	e.global_position = global_position + p
	return e

func _chest(tag: String, p: Vector2) -> void:
	_clear_around(p, 26.0)
	var ch := preload("res://scripts/world_chest.gd").new()
	ch.id = "d_%s_%s" % [id, tag]
	ch.position = p
	ch.reward = tag
	add_child(ch)
	chests.append(ch)

# ------------------------------------------------------------------ play
func _process(dt: float) -> void:
	t += dt
	# keys are taken simply by walking up to them
	var plk := get_tree().get_first_node_in_group("player") as Node2D
	if plk and not plk.dead:
		for s in switches:
			if not s.on and plk.global_position.distance_to(s.global_position + Vector2(0, 6)) < 20.0:
				_take_key(s)
	# only the nearest lights burn: the laptop GPU pays per light per lit sprite
	light_t -= dt
	if light_t <= 0.0:
		light_t = 0.25
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		if pl:
			var pp := pl.global_position
			# the dead in far rooms sleep until Kael comes near
			for e in get_children():
				if e.is_in_group("enemy"):
					var far: bool = e.global_position.distance_to(pp) > 420.0 and not e.aggro
					var pm := Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
					if e.process_mode != pm:
						e.process_mode = pm
			var ls := lights.filter(func(l): return is_instance_valid(l))
			ls.sort_custom(func(a, b): return a.global_position.distance_squared_to(pp) < b.global_position.distance_squared_to(pp))
			for i in ls.size():
				ls[i].visible = i < 6 and ls[i].global_position.distance_to(pp) < 360.0

func switches_on() -> int:
	var n := 0
	for s in switches:
		if s.on:
			n += 1
	return n

func prompt(p: Vector2) -> Array:
	for s in switches:
		if not s.on and p.distance_to(s.global_position + Vector2(0, 6)) < 30.0:
			return ["Take the vault key", s.global_position + Vector2(0, -42)]
	for c in chests:
		if is_instance_valid(c) and not c.opened and p.distance_to(c.global_position + Vector2(0, 6)) < 20.0:
			return ["Open chest", c.global_position + Vector2(0, -26)]
	if gate and not gate.on and p.distance_to(gate.global_position) < 36.0:
		return ["Sealed · %d / %d" % [switches_on(), switches.size()], gate.global_position + Vector2(0, -44)]
	if is_instance_valid(cracked) and p.distance_to(cracked.global_position) < 30.0 and not Game.hints.has("crack"):
		return ["The wall sounds hollow...", cracked.global_position + Vector2(0, -24)]
	return []

func _take_key(s: Node) -> void:
	var mn := get_tree().get_first_node_in_group("main")
	s.set_on(true)
	Sfx.play("kindle" if s.k != "lever" else "unlock")
	Sfx.play("coin")
	mn.sparks(s.global_position + Vector2(0, -28), 14)
	var n := switches_on()
	mn.popup(s.global_position + Vector2(0, -40), "VAULT KEY %d / %d" % [n, switches.size()], true, Color(1.0, 0.85, 0.4))
	mn.hud.toast("VAULT KEY %d OF %d" % [n, switches.size()])
	if n == switches.size():
		_open_gate()

## The nearest key still waiting, for the HUD compass.
func next_key(p: Vector2) -> Node:
	var best: Node = null
	var bd := 1e9
	for s in switches:
		if not s.on and s.global_position.distance_to(p) < bd:
			bd = s.global_position.distance_to(p)
			best = s
	return best

func interact(p: Vector2) -> bool:
	for s in switches:
		if not s.on and p.distance_to(s.global_position + Vector2(0, 6)) < 30.0:
			_take_key(s)
			return true
	for c in chests:
		if is_instance_valid(c) and not c.opened and p.distance_to(c.global_position + Vector2(0, 6)) < 20.0:
			_open_chest(c)
			return true
	return false

func _open_gate() -> void:
	var mn := get_tree().get_first_node_in_group("main")
	gate.on = true
	for c in get_children():
		if c.has_meta("gate_block"):
			c.queue_free()
	Sfx.play("slam")
	Sfx.play("fog")
	mn.shake(6.0)
	mn.hud.big_text("THE VAULT OPENS", "Somewhere a gate grinds upward", Color("f0c070"), 3.0, "lit")

func open_secret() -> void:
	Game.hints["crack"] = true
	var cr: Vector2i = get_meta("crack")
	kind[cr.y * W + cr.x] = 1
	img.set_pixel(cr.x, cr.y, Color(1.0 / 255.0, 0, 0))
	tex.update(img)
	get_tree().get_first_node_in_group("main").hud.big_text("A SECRET PASSAGE", "The wall crumbles away", Color("9ad0ff"), 2.5, "lit")

func _open_chest(c: Node) -> void:
	var mn := get_tree().get_first_node_in_group("main")
	c.opened = true
	Game.chests[c.id] = true
	Sfx.play("chest")
	mn.shake(1.5)
	var at: Vector2 = c.global_position + Vector2(0, -30)
	var souls := 0
	var items: Array = []
	match c.reward:
		"vault":
			souls = 600 + lv * 180
			var rare := ["ring_life", "ring_fury", "ring_guard", "ring_viper", "ring_wind", "ring_greed"]
			var r: String = rare[absi(hash(id)) % rare.size()]
			if Game.count(r) > 0 or r in Game.rings:
				r = "soul_l"
			items = [r, "crystal", "soul_l"]
		"secret":
			souls = 300 + lv * 90
			items = [["ember", "stoneskin", "silver", "ashen"][absi(hash(id + "s")) % 4], "soul_s"]
		_:
			souls = 120 + lv * 40
			items = [["herb", "iron", "bone", "bread", "soul_s"][absi(hash(c.id)) % 5]]
	Game.gold += souls
	for it in items:
		Game.add_item(it)
	var delay := 0.4
	get_tree().create_timer(delay).timeout.connect(func(): Sfx.play("souls"); mn.popup(at, "+%d SOULS" % souls, false, Color("d8eef8")))
	for i in items.size():
		var it: String = items[i]
		get_tree().create_timer(delay + 0.5 * (i + 1)).timeout.connect(func(): mn.popup(at + Vector2(0, -12 * (i + 1)), Game.ITEMS[it].name.to_upper(), Game.ITEMS[it].rar >= 2, Game.RAR_COL[Game.ITEMS[it].rar]))
	if c.reward == "vault":
		Game.dungeons_cleared[id] = true
		get_tree().create_timer(1.6).timeout.connect(func(): mn.hud.big_text(title.to_upper(), "Treasure claimed", Color("f0d890"), 3.0, "felled"))

# ------------------------------------------------------------------ mine interface
func near_down(_p: Vector2) -> bool:
	return false

func near_up(p: Vector2) -> bool:
	return p.distance_to(global_position + up_pos + Vector2(0, -6)) < 20.0

func bounds() -> Rect2:
	return Rect2(global_position, Vector2(W * T, H * T))
