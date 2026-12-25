extends Node2D
## The loading screen, in the manner of the great open-world studios: slow painted shots that drift and zoom,
## comic-book panels that slam in on slanted gutters, character cards for the lords of the Twelve Wounds,
## a line of lore under the crest, and a quiet spinner in the corner. Renders at 1920x1080 for crisp paintings;
## the pixel-art viewport is restored right before the world takes over (veil.gd holds the last painting meanwhile).

var W := 1920.0          # the visible page: 1080 high on a wide phone, 1920 wide on a tablet
var H := 1080.0
var veil_r: ColorRect
const SHOT := 4.6
const MIN_TIME := 5.0
const GUT := 24.0

var t := 0.0
var loaded: PackedScene = null
var asked := false
var ready_f := 0          # frames drawn since the world's files arrived
var world: Node = null    # the world, going up out of sight behind this screen
var shown_k := 0.0
var leaving := -1.0
var tex := {}
var sprites: Node2D
var grade: ShaderMaterial
var cards: Array = []     # [sprite tex, rect, alpha] drawn by the nearest-filtered child
var order: Array = []

# kind "full": [kind, image, focus(uv), zoom-from, zoom-to, lore]
# kind "panels": [kind, [[image, focus, card_boss_or_empty, name, epithet], ...], lore]
const SHOTS := [
	["full", "k_land", Vector2(0.62, 0.42), 1.0, 0.82, "The Great Kingdom of Men. Four crowns rule this world - and they hate one another."],
	["panels", [["k_deep", Vector2(0.5, 0.5), "", "", ""], ["k_breach", Vector2(0.5, 0.45), "hollowking", "THE HOLLOW KING", "Herald of the Underworld"], ["u1", Vector2(0.45, 0.5), "", "", ""]],
		"The Underworld broke the ancient wards. Every border became a battlefield."],
	["full", "u2", Vector2(0.5, 0.4), 0.95, 0.8, "King Stefan XV ended the feuds of the noble houses. Now he must save what he built."],
	["panels", [["o_hall", Vector2(0.4, 0.5), "", "", ""], ["o_kael", Vector2(0.7, 0.4), "", "", ""], ["o_hood", Vector2(0.5, 0.4), "", "", ""]],
		"In a tavern at the very edge of the realm sits a man in black. They call him Kael."],
	["full", "o_ride", Vector2(0.66, 0.5), 1.0, 0.8, "Forest, sand and snow: the other kingdoms fear the dark - and despise the kingdom of men."],
	["panels", [["k_cost", Vector2(0.4, 0.6), "butcher", "THE BUTCHER", "Hook and cleaver"], ["k_strife", Vector2(0.6, 0.4), "demon", "THE ASHEN KING", "Crowned in cinders"], ["k_council", Vector2(0.5, 0.4), "regent", "THE BLOOD KING", "The throne remembers"]],
		"Rest at the bonfires. Die, and the dead rise with you."],
	["full", "o_olland", Vector2(0.5, 0.45), 0.95, 0.8, "Ölland, the last town before the wilds. Its lanterns still burn."],
]

class Cards extends Node2D:
	var owner_l: Node
	func _draw() -> void:
		for c in owner_l.cards:
			draw_texture_rect(c[0], c[1], false, Color(1, 1, 1, c[2]))

func _ready() -> void:
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(1920, 1080)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	for k in ["k_land", "k_deep", "k_breach", "u1", "u2", "o_hall", "o_kael", "o_hood", "o_ride", "k_cost", "k_strife", "k_council", "o_olland"]:
		if ResourceLoader.exists("res://assets/cine/%s.jpg" % k):
			tex[k] = load("res://assets/cine/%s.jpg" % k)
		else:
			tex[k] = load("res://assets/cine/u1.jpg")
	tex["menu_bg"] = load("res://assets/art/menu_bg.png")
	tex["crest"] = load("res://assets/art/crest.png")
	for b in ["hollowking", "mirewitch", "butcher", "demon", "regent"]:
		tex[b] = load("res://assets/art/boss_%s.png" % b)
	sprites = Cards.new()
	sprites.owner_l = self
	sprites.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprites.z_index = 1
	add_child(sprites)
	# a fresh order each time, always opening on a full painting
	var fulls: Array = []
	var pans: Array = []
	for i in SHOTS.size():
		(fulls if SHOTS[i][0] == "full" else pans).append(i)
	fulls.shuffle()
	pans.shuffle()
	for i in maxi(fulls.size(), pans.size()):
		if i < fulls.size(): order.append(fulls[i])
		if i < pans.size(): order.append(pans[i])
	var cl := CanvasLayer.new()
	cl.layer = 10
	add_child(cl)
	var cr := ColorRect.new()
	veil_r = cr
	_fit()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade = ShaderMaterial.new()
	grade.shader = preload("res://shaders/loading_grade.gdshader")
	cr.material = grade
	cl.add_child(cr)
	Music.play_theme("title")

func _fit() -> void:
	var v := get_viewport().get_visible_rect().size
	W = v.x
	H = v.y
	veil_r.size = v

func _process(dt: float) -> void:
	t += dt
	_fit()
	if Game.have(2): ready_f += 1
	if loaded == null and not asked and ready_f > 3 and t > 0.9:
		asked = true
		ResourceLoader.load_threaded_request("res://main.tscn")
	elif loaded == null and asked:
		var st := ResourceLoader.load_threaded_get_status("res://main.tscn")
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			loaded = ResourceLoader.load_threaded_get("res://main.tscn")
		elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			loaded = load("res://main.tscn")
	if loaded != null and world == null:
		world = loaded.instantiate()
		world.staged = true
		world.visible = false
		world.process_mode = Node.PROCESS_MODE_DISABLED
		get_tree().root.add_child(world)
	var up: bool = world != null and world.built
	if leaving < 0.0 and up and warm_i >= WARM.size() and t >= MIN_TIME:
		leaving = 0.0
	if leaving >= 0.0:
		leaving += dt
		if leaving > 0.25:
			_enter()
			return
	else:
		grade.set_shader_parameter("fade", clampf(1.0 - t / 0.8, 0.0, 1.0))
	_warm()
	queue_redraw()

## Into the world: this very picture stays up as a veil until the world is being drawn.
func _enter() -> void:
	set_process(false)
	var img := get_viewport().get_texture().get_image()
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_size = Vector2i(480, 270)
	var v = preload("res://scripts/veil.gd").new()
	v.world = world
	v.pic = TextureRect.new()
	if img:
		if img.get_width() > 1280: img.resize(1280, 1280 * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
		v.pic.texture = ImageTexture.create_from_image(img)
	v.pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	v.pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child(v)
	get_tree().current_scene = world
	queue_free()

## Graphics drivers build each shader the first time it is drawn, and the big ones take seconds on some machines.
## They are drawn here once, two pixels wide and under the painting, instead of all together on the first frame of the world.
const WARM := ["ground:l", "post:d", "atmos:d", "mist:d", "transition:d", "sway:l", "sway:d", "details:l", "tuft:l", "water:l", "folk:l", "folk:d", "pfx_tint:l", "circle:d", "dungeon_fog:d"]
var warm_i := 0
func _warm() -> void:
	if t < 1.0 or warm_i >= WARM.size() or not Game.have(2) or Engine.get_process_frames() % 2 == 0: return
	if warm_i == 0:
		var li := PointLight2D.new()
		var im := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		li.texture = ImageTexture.create_from_image(im)
		li.position = Vector2(60, 60)
		li.energy = 0.05
		li.z_index = -20
		li.range_z_max = -10
		add_child(li)
	var a: PackedStringArray = WARM[warm_i].split(":")
	warm_i += 1
	var p := "res://shaders/%s.gdshader" % a[0]
	if not ResourceLoader.exists(p): return
	var c := ColorRect.new()
	c.size = Vector2(2, 2)
	c.position = Vector2(60, 60) if a[1] == "l" else Vector2(400, 60)
	c.z_index = -15
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(p)
	c.material = m
	add_child(c)

func _unhandled_input(e: InputEvent) -> void:
	# once the world is ready, any key goes straight in
	if world != null and world.built and warm_i >= WARM.size() and leaving < 0.0 and t > 1.5 and (e is InputEventKey or e is InputEventMouseButton) and e.is_pressed():
		leaving = 0.0

# ---------------------------------------------------------------- drawing
func _uv_poly(pts: PackedVector2Array, img: Texture2D, focus: Vector2, zoom: float, col := Color.WHITE) -> void:
	var lo := pts[0]
	var hi := pts[0]
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var bs := hi - lo
	var ta := float(img.get_width()) / img.get_height()
	var rh := zoom
	var rw := rh * (bs.x / bs.y) / ta
	if rw > 1.0:
		rh /= rw
		rw = 1.0
	var rx := clampf(focus.x - rw / 2.0, 0.0, 1.0 - rw)
	var ry := clampf(focus.y - rh / 2.0, 0.0, 1.0 - rh)
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(Vector2(rx, ry) + (p - lo) / bs * Vector2(rw, rh))
	draw_colored_polygon(pts, col, uvs, img)

func _draw_shot(idx: int, lt: float, alpha: float) -> void:
	var S: Array = SHOTS[idx]
	var k := lt / SHOT
	if S[0] == "full":
		var z: float = lerpf(S[3], S[4], k)
		var f: Vector2 = S[2] + Vector2(0.03, -0.015) * k
		_uv_poly(PackedVector2Array([Vector2(0, 0), Vector2(W, 0), Vector2(W, H), Vector2(0, H)]), tex[S[1]], f, z, Color(1, 1, 1, alpha))
		return
	var P: Array = S[1]
	var n := P.size()
	var sk := 110.0
	for i in n:
		var x0 := W * i / n
		var x1 := W * (i + 1) / n
		var tl := Vector2(x0 + (sk if i > 0 else 0.0) + (GUT / 2.0 if i > 0 else 0.0), 0)
		var tr := Vector2(x1 + (sk if i < n - 1 else 0.0) - (GUT / 2.0 if i < n - 1 else 0.0), 0)
		var br := Vector2(x1 - (sk if i < n - 1 else 0.0) - (GUT / 2.0 if i < n - 1 else 0.0), H)
		var bl := Vector2(x0 - (sk if i > 0 else 0.0) + (GUT / 2.0 if i > 0 else 0.0), H)
		# each panel slams in from its own side, a beat after the last
		var a := clampf((lt - 0.12 * i) / 0.55, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - a, 3.0)
		var off := Vector2(0, (H if i % 2 == 0 else -H) * (1.0 - e))
		if i == 1 and n == 3:
			off = Vector2((W * 0.6) * (1.0 - e), 0)
		var pts := PackedVector2Array([tl + off, tr + off, br + off, bl + off])
		var pv: Array = P[i]
		var dim := Color(1, 1, 1, alpha) if pv[2] == "" else Color(0.45, 0.28, 0.26, alpha)
		_uv_poly(pts, tex[pv[0]], pv[1] + Vector2(0.02 * (i - 1), 0.01) * k, 0.62 - 0.08 * k, dim)
		# black gutter rim
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0, 0, 0, alpha), 6.0)
		if pv[2] != "":
			var c := (tl + tr + br + bl) / 4.0 + off
			# a crimson glow behind the lord of this wound
			for r in 6:
				draw_circle(c + Vector2(0, -90), 330.0 - r * 45.0, Color(0.7, 0.08, 0.06, 0.06 * alpha))
			var st: Texture2D = tex[pv[2]]
			var sc := floorf(620.0 / st.get_height())
			var sz := Vector2(st.get_width(), st.get_height()) * sc
			cards.append([st, Rect2(c + Vector2(-sz.x / 2.0 + 30.0 * (1.0 - k), -sz.y / 2.0 - 110.0), sz), alpha * e])
			var fb: Font = Game.font_serif_b
			var fsr: Font = Game.font_serif
			var nm: String = pv[3]
			var ny := H - 238.0
			var nx := c.x - fb.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x / 2.0 - 40.0
			draw_rect(Rect2(nx - 24, ny - 52, fb.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 48, 92), Color(0, 0, 0, 0.55 * alpha * e))
			draw_string(fb, Vector2(nx, ny), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.95, 0.82, 0.55, alpha * e))
			draw_string(fsr, Vector2(nx + 2, ny + 30), pv[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.75, 0.65, 0.85 * alpha * e))

func _draw() -> void:
	cards.clear()
	draw_rect(Rect2(0, 0, W, H), Color.BLACK)
	var si := int(t / SHOT)
	var lt := fmod(t, SHOT)
	var cur: int = order[si % order.size()]
	if si > 0:
		var prv: int = order[(si - 1) % order.size()]
		# the last shot lingers under the new one while it arrives
		if SHOTS[cur][0] == "full" and lt < 0.9:
			_draw_shot(prv, SHOT + lt, 1.0)
		elif SHOTS[cur][0] == "panels" and lt < 0.9:
			_draw_shot(prv, SHOT + lt, 1.0)
	var a := 1.0
	if SHOTS[cur][0] == "full" and si > 0:
		a = clampf(lt / 0.9, 0.0, 1.0)
	_draw_shot(cur, lt, a)
	sprites.queue_redraw()
	# a shadow at the foot of the frame for the lettering
	draw_polygon(PackedVector2Array([Vector2(0, H - 330), Vector2(W, H - 330), Vector2(W, H), Vector2(0, H)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.85), Color(0, 0, 0, 0.85)]))
	var L0 := Game.SL * 4.0
	# crest, title and a line of lore
	var crest: Texture2D = tex["crest"]
	draw_texture_rect(crest, Rect2(66 + L0, H - 200, 96, 98), false)
	var fb: Font = Game.font_serif_b
	var fsr: Font = Game.font_serif
	draw_string(fb, Vector2(176 + L0, H - 136), "KINGDOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.93, 0.88, 0.8))
	var kw := fb.get_string_size("KINGDOM ", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(fb, Vector2(176 + L0 + kw, H - 136), "OF", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.78, 0.1, 0.1))
	var ow := fb.get_string_size("OF ", HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(fb, Vector2(176 + L0 + kw + ow, H - 136), "BLOOD", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(0.93, 0.88, 0.8))
	draw_rect(Rect2(178 + L0, H - 120, 500, 2), Color(0.75, 0.55, 0.3, 0.6))
	var lore: String = SHOTS[cur][5] if SHOTS[cur][0] == "full" else SHOTS[cur][2]
	var la := clampf(lt / 0.8, 0.0, 1.0) * clampf((SHOT - lt) / 0.5, 0.0, 1.0)
	draw_string(fsr, Vector2(178 + L0, H - 86), lore, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color(0.86, 0.8, 0.7, la))
	# the spinner: a ring of embers turning around a drop of blood
	var sc := Vector2(W - 96 - Game.SR * 4.0, H - 96)
	var ang := t * 3.4
	draw_arc(sc, 28.0, 0, TAU, 48, Color(1, 1, 1, 0.12), 3.0)
	draw_arc(sc, 28.0, ang, ang + 1.6, 24, Color(0.95, 0.85, 0.7, 0.9), 3.0)
	draw_arc(sc, 28.0, ang + PI, ang + PI + 0.5, 12, Color(0.8, 0.12, 0.1, 0.9), 3.0)
	var pulse := 1.0 + 0.08 * sin(t * 4.0)
	draw_colored_polygon(PackedVector2Array([sc + Vector2(0, -12) * pulse, sc + Vector2(7, 2) * pulse, sc + Vector2(0, 9) * pulse, sc + Vector2(-7, 2) * pulse]), Color(0.72, 0.06, 0.06))
	draw_circle(sc + Vector2(0, 3) * pulse, 7.0 * pulse, Color(0.72, 0.06, 0.06))
	draw_circle(sc + Vector2(-2, 1), 1.8, Color(1, 0.6, 0.55, 0.8))
	# how far along: the files coming down the line (web), then the world going up
	var web: bool = Game.packs != null
	var goal := 0.0
	var what := "Gathering the realm"
	if not Game.have(2):
		goal = Game.packs.progress(2) * 0.5
	else:
		goal = 0.5 if web else 0.05
		what = "Opening the gates"
		if world != null:
			goal = lerpf(0.6 if web else 0.15, 0.96, world.built_k) + 0.04 * warm_i / WARM.size()
			what = "Ready" if world.built else ("Waking the graphics card - only the first time takes this long" if warm_i < 2 and web else "Raising the kingdom")
	if leaving >= 0.0: what = "Entering the realm - one moment, the first time takes a little longer"
	shown_k = maxf(shown_k, goal)
	draw_rect(Rect2(178 + L0, H - 62, 500, 8), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(178 + L0, H - 62, 500.0 * shown_k, 8), Color(0.9, 0.68, 0.36, 0.95))
	draw_string(fsr, Vector2(694 + L0, H - 51), "%d%%  ·  %s" % [int(shown_k * 100.0), what], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.9, 0.82, 0.68, 0.95))
	if world != null and world.built and warm_i >= WARM.size() and leaving < 0.0:
		var hint := "Press any key" if not TouchUI.active else "Tap to enter"
		var ha := 0.45 + 0.35 * sin(t * 3.0)
		draw_string(fsr, Vector2(W - 150 - Game.SR * 4.0 - fsr.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x, H - 88), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.9, 0.85, 0.75, ha))
