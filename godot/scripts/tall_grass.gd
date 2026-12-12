class_name TallGrass
extends Node2D
## Interactive tall grass (the SpriteCook recipe):
##  1. every tuft is its own sprite, y-sorted with the player and the monsters in `ents`;
##  2. the player's feet are cut off a little by a strip of grass in front of him (the "skirt");
##  3. tufts next to anyone walking lean away on a damped spring (Node2D.skew, root stays put);
##  4. tufts stepped on are flattened and grow back over a few seconds.
## Tufts live in 8x8-tile chunks that are built around the camera and freed behind it.
## The wind sway is a vertex shader, so a tuft draws once and only its transform changes.

const CH := 8                     # chunk size in tiles
const R_PUSH := 15.0              # px: how far a walker bends grass
const R_FLAT := 5.5               # px: grass this close to the feet gets trampled
const REGROW := 3.2               # s to stand back up
const CW := 16
const CHT := 20

static var tex: Texture2D
static var mat: ShaderMaterial

var main: Node
var noise := FastNoiseLite.new()
var chunks := {}                  # Vector2i -> Node2D (y-sorted, inside ents)
var tufts := {}                   # Vector2i -> Array[Tuft]
var live: Array = []              # tufts currently bending / regrowing
var skirt: Skirt
var bits: Array = []              # rustle particles [pos, vel, life, color]
var rustle_cd := 0.0

const ZROW := {"town": 0, "capital": 0, "japan": 0, "forest": 1, "hollow": 1, "high": 2, "swamp": 3}


class Tuft extends Node2D:
	var src: Rect2
	var a := 0.0        # lean (skew, radians)
	var v := 0.0
	var flat := 0.0
	var hot := false
	func _draw() -> void:
		draw_texture_rect_region(TallGrass.tex, Rect2(-8, -19, 16, 20), src)


class Skirt extends Node2D:
	## A low strip of blades drawn just in front of the player's feet, so he stands *in* the grass.
	var row := 0
	var on := 0.0
	var t := 0.0
	func _draw() -> void:
		if on <= 0.02:
			return
		var c := Color(1, 1, 1, on)
		for i in 3:
			var x := -7.0 + i * 5.0
			var src := Rect2(((i * 2 + int(t * 0.0)) % 6) * 16, row * 20 + 12, 16, 8)
			draw_texture_rect_region(TallGrass.tex, Rect2(x - 8, -6, 16, 8), src, c)


static func ensure() -> void:
	if tex == null:
		tex = load("res://assets/env/tufts.png")
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/tuft.gdshader")


func _ready() -> void:
	ensure()
	noise.seed = 913
	noise.frequency = 0.05
	noise.fractal_octaves = 2
	z_index = 6
	skirt = Skirt.new()
	skirt.material = mat
	main.ents.add_child(skirt)


func _tile_ok(tx: int, ty: int) -> int:
	## -1 if no grass may grow here, else the palette row.
	if tx < 2 or ty < 2 or tx >= main.MW - 2:
		return -1
	var k: int = ty * main.MW + tx
	if k >= main.mat.size():
		return -1
	if main.blocked[k] != 0:
		return -1
	if "face" in main and main.face.size() > k and main.face[k] != 0:
		return -1
	var m: int = main.mat[k]
	if m >= 12 or m == 2 or m == 6 or m == 8:
		return -1
	var z: String = main.ZN[main.zmap[k]]
	return ZROW.get(z, -1)


func _build(c: Vector2i) -> void:
	var node := Node2D.new()
	node.y_sort_enabled = true
	var list: Array = []
	var T: int = main.T
	for ty in range(c.y * CH, c.y * CH + CH):
		for tx in range(c.x * CH, c.x * CH + CH):
			var n := noise.get_noise_2d(tx, ty)
			if n < 0.22:
				continue
			var row := _tile_ok(tx, ty)
			if row < 0:
				continue
			var cnt := clampi(int((n - 0.22) / 0.07) + 1, 1, 3)
			for j in cnt:
				var h: int = hash(Vector3i(tx, ty, j)) & 0x7fffffff
				var p := Vector2(tx * T + 2 + (h & 15) * 0.8, ty * T + 3 + ((h >> 4) & 15) * 0.75).round()
				var tf := Tuft.new()
				tf.position = p
				tf.src = Rect2(((h >> 8) % 6) * CW, row * CHT, CW, CHT)
				if (h >> 12) & 1:
					tf.scale.x = -1.0
				tf.material = mat
				node.add_child(tf)
				list.append(tf)
	main.ents.add_child(node)
	chunks[c] = node
	tufts[c] = list


func _free(c: Vector2i) -> void:
	for tf in tufts[c]:
		live.erase(tf)
	chunks[c].queue_free()
	chunks.erase(c)
	tufts.erase(c)


func _process(dt: float) -> void:
	var pl: Node2D = main.player
	if pl == null:
		return
	var away: bool = main.inside != null or main.mine != null
	visible = not away
	skirt.visible = not away
	for c in chunks:
		chunks[c].visible = not away
	if away:
		return
	var pp := pl.global_position
	# keep the chunks around the camera, free the rest (a couple per frame, no hitches)
	var span: float = main.T * CH
	var c0 := Vector2i(floori((pp.x - 300.0) / span), floori((pp.y - 200.0) / span))
	var c1 := Vector2i(floori((pp.x + 300.0) / span), floori((pp.y + 220.0) / span))
	var built := 0
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var c := Vector2i(cx, cy)
			if not chunks.has(c) and built < 2:
				_build(c)
				built += 1
	for c in chunks.keys():
		if c.x < c0.x - 1 or c.x > c1.x + 1 or c.y < c0.y - 1 or c.y > c1.y + 1:
			_free(c)
	# walkers: the player plus whatever moves nearby
	var walkers: Array = [[pp, pl.velocity, true]]
	for g in ["enemy", "villager"]:
		for e in get_tree().get_nodes_in_group(g):
			if e is Node2D and e.visible and e.global_position.distance_squared_to(pp) < 200.0 * 200.0:
				walkers.append([e.global_position, e.get("velocity") if e.get("velocity") != null else Vector2.ZERO, false])
				if walkers.size() > 10:
					break
	# wake up tufts near walkers
	for w in walkers:
		var wp: Vector2 = w[0]
		var wc := Vector2i(floori(wp.x / span), floori(wp.y / span))
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				var cc := wc + Vector2i(ox, oy)
				if not tufts.has(cc):
					continue
				for tf in tufts[cc]:
					if not tf.hot and absf(tf.position.x - wp.x) < R_PUSH + 2.0 and absf(tf.position.y - wp.y) < R_PUSH:
						tf.hot = true
						live.append(tf)
	# spring + trample + regrow
	var in_grass := 0.0
	var skirt_row := 0
	var moving: bool = pl.velocity.length() > 20.0
	for i in range(live.size() - 1, -1, -1):
		var tf: Tuft = live[i]
		var target := 0.0
		var near := false
		for w in walkers:
			var d: Vector2 = tf.position - w[0]
			var dd := Vector2(d.x, d.y * 1.7).length()
			if dd < R_PUSH:
				near = true
				var s := signf(d.x) if absf(d.x) > 0.5 else (signf((w[1] as Vector2).x) if absf((w[1] as Vector2).x) > 1.0 else 1.0)
				target += s * (1.0 - dd / R_PUSH) * 0.85
				if dd < R_FLAT and (w[1] as Vector2).length() > 12.0:
					if tf.flat < 0.5 and w[2]:
						_rustle(tf.position, tf.src.position.y / CHT)
					tf.flat = 1.0
				if w[2] and dd < 9.0:
					in_grass = maxf(in_grass, 1.0 - dd / 9.0 + 0.4)
					skirt_row = int(tf.src.position.y / CHT)
		target = clampf(target, -0.95, 0.95)
		tf.v += ((target - tf.a) * 150.0 - tf.v * 10.0) * dt
		tf.a += tf.v * dt
		if not near:
			tf.flat = maxf(0.0, tf.flat - dt / REGROW)
		var fl := tf.flat * tf.flat * (3.0 - 2.0 * tf.flat)   # smoothstep: stays down, then springs up
		tf.skew = tf.a * (1.0 - fl * 0.6)
		tf.scale.y = 1.0 - 0.62 * fl
		var dark := 1.0 - 0.4 * fl
		tf.modulate = Color(dark, dark * 1.02, dark, 1.0)
		if not near and tf.flat <= 0.0 and absf(tf.a) < 0.004 and absf(tf.v) < 0.01:
			tf.skew = 0.0
			tf.a = 0.0
			tf.v = 0.0
			tf.hot = false
			live.remove_at(i)
	# the skirt: feet sink into the grass while walking through a patch
	skirt.on = move_toward(skirt.on, clampf(in_grass, 0.0, 1.0), dt * 6.0)
	skirt.row = skirt_row
	skirt.t += dt
	skirt.global_position = pp + Vector2(0, 0.5)
	skirt.queue_redraw()
	if moving and in_grass > 0.3:
		rustle_cd -= dt
		if rustle_cd <= 0.0:
			rustle_cd = 0.28
			_rustle(pp + Vector2(randf_range(-5, 5), 0), skirt_row)
	# rustle bits
	for i in range(bits.size() - 1, -1, -1):
		var b: Array = bits[i]
		b[2] -= dt
		b[1].y += 140.0 * dt
		b[0] += b[1] * dt
		if b[2] <= 0.0:
			bits.remove_at(i)
	if not bits.is_empty() or _had_bits:
		queue_redraw()
	_had_bits = not bits.is_empty()

var _had_bits := false

func _rustle(p: Vector2, row: float) -> void:
	var cols := [Color(0.5, 0.72, 0.36), Color(0.34, 0.58, 0.46), Color(0.82, 0.72, 0.42), Color(0.56, 0.62, 0.32)]
	var col: Color = cols[clampi(int(row), 0, 3)]
	for k in 3:
		bits.append([p + Vector2(randf_range(-4, 4), -randf_range(4, 10)), Vector2(randf_range(-30, 30), -randf_range(30, 70)), randf_range(0.25, 0.5), col])
	if randf() < 0.5:
		Sfx.play("step_grass")


func _draw() -> void:
	for b in bits:
		var c: Color = b[3]
		c.a = clampf(b[2] * 3.0, 0.0, 1.0)
		draw_rect(Rect2((b[0] as Vector2).round(), Vector2(1, 2) if int(b[0].x) % 2 == 0 else Vector2(2, 1)), c)
