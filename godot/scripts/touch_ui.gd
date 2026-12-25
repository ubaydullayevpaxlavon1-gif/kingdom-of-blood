extends CanvasLayer
class_name TouchUI
## Mobile edition: on-screen controls for phones and tablets (Android app, or the web build opened on a phone).
## The same game as on PC - this layer only turns finger presses into the keys and actions the game already uses.
##   left  half: a floating thumbstick (analog movement; up/down/left/right in menus)
##   right side: attack, dodge, parry/block (hold), heavy, weapon art, blood rite, potion, quick item, interact
##   top centre: pause, map, bag, journal, weapon swap
## Inside menus and dialogue only OK / Back stay, and taps elsewhere act as mouse clicks on the menus.

static var active := false
static var me: CanvasLayer = null
static var run := false          # the boot is down: Kael runs, the horse gallops

const GOLD := Color("c8a060")
const GOLD_D := Color("6a5030")
const IRON := Color(0.07, 0.05, 0.06, 0.62)
const RED := Color("a01c22")

# [id, centre, radius, key, kind]  kind: tap · hold
const BTN := [
	["attack", Vector2(436, 220), 23.0, KEY_J, "tap"],
	["dodge", Vector2(388, 241), 14.0, KEY_SPACE, "tap"],
	["block", Vector2(398, 196), 14.0, KEY_K, "hold"],
	["heavy", Vector2(434, 175), 13.0, KEY_L, "tap"],
	["art", Vector2(352, 246), 11.0, KEY_C, "tap"],
	["blood", Vector2(360, 212), 11.0, KEY_V, "tap"],
	["potion", Vector2(380, 166), 11.0, KEY_Q, "tap"],
	["quick", Vector2(412, 146), 11.0, KEY_R, "tap"],
	["lock", Vector2(458, 146), 10.0, KEY_F, "tap"],
	["sneak", Vector2(352, 146), 11.0, KEY_Z, "tap"],
	["interact", Vector2(330, 178), 14.0, KEY_E, "tap"],
	["pause", Vector2(186, 11), 9.0, KEY_ESCAPE, "tap"],
	["map", Vector2(210, 11), 9.0, KEY_M, "tap"],
	["bag", Vector2(234, 11), 9.0, KEY_I, "tap"],
	["journal", Vector2(258, 11), 9.0, KEY_O, "tap"],
	["swap", Vector2(282, 11), 9.0, KEY_1, "tap"],
	["mount", Vector2(26, 152), 13.0, KEY_H, "tap"],
	["run", Vector2(122, 236), 14.0, KEY_NONE, "tap"]]
const WBTN := [["book", Vector2(306, 11), 9.0, KEY_B, "tap"]]
const WMAP := [["travel", Vector2(456, 124), 13.0, KEY_T, "tap"]]
const MENU_BTN := [
	["ok", Vector2(440, 232), 17.0, KEY_E, "tap"],
	["back", Vector2(398, 248), 12.0, KEY_ESCAPE, "tap"]]

const SKIP := [["skip", Vector2(456, 18), 12.0, KEY_ESCAPE, "tap"]]
const CLOSE := [["close", Vector2(456, 18), 13.0, KEY_ESCAPE, "tap"]]
const OURS := 77             # the mark of the mouse events made here out of touches

var root: Node2D
var unit := 1.0             # viewport units in one unit of the 480x270 page
var mode := "off"           # off · game · menu
var stick_id := -1
var stick_c := Vector2(70, 205)
var stick_home := Vector2(70, 205)
var stick_v := Vector2.ZERO
var stick_dir := Vector2i.ZERO
var held := {}              # touch index -> button id
var flash := {}             # button id -> time it was pressed (for the press glow)
var aim_id := -1            # the finger on the attack button: drag it to aim, hold it to keep swinging
var aim_v := Vector2.ZERO
var atk_rep := 0.0
var aim_dragged := false    # this press turned the aim (as opposed to a plain tap)
var last_atk_tap := -9.0
var stick_moved := false
var step_t := 0.0
var glass := Vector2i.ZERO
var glass_t := 0.0
## The phone hides its bars a moment after the game has started, and the page on the screen then keeps the size it was
## first drawn at. So the size of the glass is watched, and the page laid out again whenever the two disagree.
func _glass(dt: float) -> void:
	var r := get_tree().root
	var s := DisplayServer.window_get_size()
	if s.x < 1 or s.y < 1: return
	glass_t += dt
	var due := glass_t > 0.5 and t < 8.0
	if s == glass and r.size == s and not due: return
	glass_t = 0.0
	glass = s
	if r.size != s: r.size = s
	r.content_scale_size = r.content_scale_size          # lays the page out anew
	if OS.has_feature("android") and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

var down_f := 0
# the second stick (right thumb): where Kael looks - he keeps looking there after the thumb lifts
var look_id := -1
var look_c := Vector2.ZERO
var look_v := Vector2.ZERO
var look_moved := false
var last_look_tap := -9.0
const LOOK_HOME := Vector2(306, 128)        # our own mouse events for menus, as opposed to the browser's fake ones
var t := 0.0
const STICK_R := 28.0

func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	me = self

func _ready() -> void:
	active = is_phone() or _url_says_mobile()
	root = Node2D.new()
	root.draw.connect(_draw_ui)
	add_child(root)
	get_tree().set_quit_on_go_back(false)
	if active:
		_go_touch()

static func is_phone() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") \
		or OS.has_feature("web_ios") or OS.has_feature("mobile_edition") or "--touch" in OS.get_cmdline_user_args()

func _url_says_mobile() -> bool:
	if not OS.has_feature("web"):
		return false
	var s = JavaScriptBridge.eval("window.location.search + ' ' + navigator.userAgent", true)
	if typeof(s) != TYPE_STRING:
		return false
	return "mobile=1" in s or "Android" in s or "iPhone" in s or "iPad" in s

func _go_touch() -> void:
	active = true
	Engine.max_fps = 60          # a 120 Hz glass shows each picture twice: even motion, a cool phone
	# a finger is not a mouse: this layer decides what each touch means
	Input.emulate_mouse_from_touch = false
	# the left mouse button no longer swings the sword (every tap on a menu would)
	for a in ["attack", "block", "lock"]:
		if InputMap.has_action(a):
			for ev in InputMap.action_get_events(a):
				if ev is InputEventMouseButton:
					InputMap.action_erase_event(a, ev)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button: the same as Escape (pause menu, close a window)
		_key(KEY_ESCAPE, true)
		_key(KEY_ESCAPE, false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and active and OS.has_feature("android"):
		# back from another app: take the whole glass again
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

## What the camera hole and the round corners take, in the game's own measure.
var safe_t := 0.0
func _safe() -> void:
	var ws := Vector2(DisplayServer.window_get_size())
	if ws.x < 1.0: return
	var l := 0.0
	var r := 0.0
	if OS.has_feature("android") or OS.has_feature("ios"):
		var a := DisplayServer.get_display_safe_area()
		if a.size.x > ws.x * 0.5:
			l = float(a.position.x)
			r = ws.x - float(a.end.x)
	elif OS.has_feature("web"):
		var v = JavaScriptBridge.eval("(window.kobSafe?window.kobSafe():'0,0')", true)
		if typeof(v) == TYPE_STRING:
			l = float(v.get_slice(",", 0)) * ws.x
			r = float(v.get_slice(",", 1)) * ws.x
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--safe="): l = float(q.substr(7)) * ws.x          # for the tests: a camera hole on the left
	# long phones have round corners, whatever the system says: nothing sits right in them
	var corner := 9.0 if Game.VW > 540.0 else 0.0
	Game.SL = clampf(l / ws.x * Game.VW, corner, 44.0)
	Game.SR = clampf(r / ws.x * Game.VW, corner, 44.0)

## --------------------------------------------------------------------------- state
func _main() -> Node:
	var m := get_tree().get_first_node_in_group("main")
	return m if m and m.get("built") else null      # still going up behind the loading screen

func _ctx() -> String:
	var m := _main()
	if m == null or m.player == null or m.hud == null:
		return "menu"
	var h = m.hud
	if m.player.dead or h.blocking() or m.get("cine_on"):
		return "menu"
	var ks = m.get("story")
	if ks and (ks.get("choosing") or ks.get("jr_open") or float(ks.get("end_t") if ks.get("end_t") != null else -1.0) >= 0.0):
		return "menu"
	return "game"

func _process(dt: float) -> void:
	t += dt
	if not active:
		if root.visible:
			root.visible = false
		return
	# phones: every page fills the whole screen
	if get_tree().root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_EXPAND:
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	Game.update_view(get_viewport())
	_glass(dt)
	# a stick held over in a list keeps stepping
	if mode == "menu" and stick_dir != Vector2i.ZERO and stick_id >= 0:
		step_t -= dt
		if step_t <= 0.0:
			step_t = 0.17
			press_key(KEY_RIGHT if stick_dir.x > 0 else (KEY_LEFT if stick_dir.x < 0 else (KEY_DOWN if stick_dir.y > 0 else KEY_UP)))
	# some pages are drawn finer (1920x1080): the buttons keep the size a thumb needs
	unit = _unit()
	root.scale = Vector2(unit, unit)
	layer = 140 if get_tree().get_first_node_in_group("own_touch") else 120
	safe_t -= dt
	if safe_t <= 0.0:
		safe_t = 1.0
		_safe()
	var nm := _ctx()
	if nm != mode:
		# leaving play: let go of everything held
		_release_all()
		mode = nm
	root.visible = true
	# keep swinging while the attack button is held
	if aim_id >= 0 and mode == "game":
		atk_rep -= dt
		if atk_rep <= 0.0:
			atk_rep = 0.38
			_press(_btn("attack"))
	root.queue_redraw()

func _set_aim(v: Vector2) -> void:
	var m := _main()
	if m and m.player:
		m.player.touch_aim = v

func _release_all() -> void:
	look_id = -1
	look_v = Vector2.ZERO
	aim_id = -1
	aim_v = Vector2.ZERO
	for a in ["left", "right", "up", "down"]:
		if InputMap.has_action(a): Input.action_release(a)
	stick_id = -1
	stick_v = Vector2.ZERO
	stick_dir = Vector2i.ZERO
	for i in held:
		var b = _btn(held[i])
		if b and b[4] == "hold":
			_key(b[3], false)
	held.clear()

const MAP_BTN := [
	["zin", Vector2(456, 186), 11.0, KEY_EQUAL, "tap"],
	["zout", Vector2(456, 158), 11.0, KEY_MINUS, "tap"]]

## Buttons are laid out for 480x270; on a wider phone screen the right-hand cluster hugs the
## right edge and the top row stays centred.
func _pos(b: Array) -> Vector2:
	var p: Vector2 = b[1]
	if p.x > 430.0 and p.y < 30.0:
		return Vector2(Game.VW - 480.0 + p.x - Game.SR, p.y)
	if p.y < 30.0:
		return p + Vector2(Game.PX, 0)
	if p.x > 300.0:
		return p + Vector2(Game.VW - 480.0 - Game.SR, Game.VH - 270.0)
	return p + Vector2(Game.SL, Game.VH - 270.0)

## The cross in the corner of a page that reads its own touches.
func on_x(p: Vector2) -> bool:
	return active and Game.VW > 525.0 and (p / _unit()).distance_to(_pos(CLOSE[0])) < 20.0

func _unit() -> float:
	var vs := get_viewport().get_visible_rect().size
	return maxf(0.01, minf(vs.x / 480.0, vs.y / 270.0))

func _buttons() -> Array:
	var mr := _main()
	if mode == "menu":
		if get_tree().get_first_node_in_group("own_touch"): return CLOSE if Game.VW > 525.0 else []      # the bag and the card table read the rest themselves
		if get_tree().get_first_node_in_group("cine"): return SKIP
		if get_tree().get_first_node_in_group("finger"): return MENU_BTN
		if mr == null: return []                                          # title, loading: the page itself is touched
	if mode == "game" and mr and mr.mine and mr.mine.has_method("drive"):
		return BTN.filter(func(b): return b[0] in ["attack", "dodge", "pause"])
	if mode == "game":
		return BTN + WBTN if Game.wander else BTN
	var m := _main()
	if m and m.hud and m.hud.wmap and m.hud.wmap.visible:
		return MENU_BTN + MAP_BTN + (WMAP if Game.wander else [])
	return MENU_BTN

func _btn(id: String) -> Variant:
	for b in BTN + SKIP + MENU_BTN + MAP_BTN + WBTN + WMAP:
		if b[0] == id:
			return b
	return null

## --------------------------------------------------------------------------- input
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and not active:
		_go_touch()
	if not active:
		return
	if e is InputEventMouse and e.device != OURS:
		# a phone browser follows every touch with an imitation mouse click: swallow it
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if "--touchdbg" in OS.get_cmdline_user_args():
			print("touch at ", e.position, " vp ", get_viewport().get_visible_rect().size)
		unit = _unit()
		_touch(e.index, e.position / unit, e.pressed)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position / unit)
		get_viewport().set_input_as_handled()

func _touch(i: int, p: Vector2, down: bool) -> void:
	# the title page takes the finger itself, except on its stick and its two buttons
	var fg = get_tree().get_first_node_in_group("finger")
	if fg == null: page_id = -1
	elif down:
		var on_b := false
		for b in _buttons():
			if p.distance_to(_pos(b)) < float(b[2]) + 8.0: on_b = true
		if not on_b:
			if stick_id < 0 and fg.has_stick() and p.distance_to(_home()) < 48.0:
				stick_id = i
				stick_c = _home()
				stick_v = Vector2.ZERO
				_drag(i, p)
			elif page_id < 0:
				page_id = i
				fg.finger(p * unit, "down")
			return
	elif i == page_id:
		page_id = -1
		fg.finger(p * unit, "up")
		return
	if down:
		for b in _buttons():
			if p.distance_to(_pos(b)) < float(b[2]) + 6.0:
				held[i] = b[0]
				flash[b[0]] = t
				if b[0] == "attack":
					aim_id = i
					aim_v = Vector2.ZERO
					aim_dragged = false
					atk_rep = 0.45
				_press(b)
				return
		if mode == "game" and p.distance_to(Vector2(Game.VW - 43.0 - Game.SR, 41)) < 36.0:
			press_key(KEY_N)                # the round map: near, wider, widest
			return
		if mode == "game" and p.x >= Game.VW * 0.5 and p.y > 100.0 and look_id < 0:
			look_id = i
			look_c = p
			look_v = Vector2.ZERO
			look_moved = false
			return
		if mode == "game" and stick_id < 0 and p.distance_to(_home()) < 64.0:
			# the walking stick stays where it is: the thumb comes to it
			stick_id = i
			stick_c = _home()
			stick_v = Vector2.ZERO
			_drag(i, p)
			return
		if mode == "menu":
			var mm := _main()
			if mm and not get_tree().get_first_node_in_group("cine"):
				var q: Vector2 = p - Vector2(Game.PX, Game.PY)
				var ks = mm.get("story")
				if (ks and ks.has_method("tap") and ks.tap(q)) or (mm.hud and mm.hud.tap(q)): return
			if p.x < Game.VW * 0.4 and p.y > 120.0 and stick_id < 0 and _main() != null:
				# a stick in menus too: up / down through the lists
				stick_id = i
				stick_c = p
				stick_v = Vector2.ZERO
				stick_moved = false
				return
			_mouse(p, true)
			held[i] = "_mouse"
	else:
		if i == stick_id:
			stick_id = -1
			stick_v = Vector2.ZERO
			_stick_apply()
			if mode == "menu" and not stick_moved and fg == null:
				# it was a tap after all: on a line of the page under the thumb
				_mouse(p, true)
				_mouse(p, false)
			return
		if i == look_id:
			look_id = -1
			look_v = Vector2.ZERO
			if not look_moved:
				# a quick double tap on the look stick: face where you walk again
				if t - last_look_tap < 0.35:
					_set_aim(Vector2.ZERO)
				last_look_tap = t
			return
		if i == aim_id:
			# the aim stays where it was put, after the thumb is lifted and while walking;
			# a quick double tap on the sword lets Kael face where he walks again
			aim_id = -1
			aim_v = Vector2.ZERO
			if not aim_dragged:
				if t - last_atk_tap < 0.35:
					_set_aim(Vector2.ZERO)
				last_atk_tap = t
		if held.has(i):
			var id: String = held[i]
			held.erase(i)
			if id == "_mouse":
				_mouse(p, false)
				return
			var b = _btn(id)
			if b and b[4] == "hold":
				_key(b[3], false)

var page_id := -1
func _drag(i: int, p: Vector2) -> void:
	var fg = get_tree().get_first_node_in_group("finger")
	if fg and i == page_id:
		fg.finger(p * unit, "move")
		return
	if i == stick_id:
		var v := p - stick_c
		if v.length() > STICK_R:
			if mode != "game" and fg == null: stick_c += v - v.normalized() * STICK_R
			v = v.normalized() * STICK_R
		stick_v = v / STICK_R
		if v.length() > 6.0: stick_moved = true
		_stick_apply()
	elif i == look_id:
		var v3 := p - look_c
		if v3.length() > STICK_R:
			look_c += v3 - v3.normalized() * STICK_R
			v3 = v3.normalized() * STICK_R
		look_v = v3 / STICK_R
		if v3.length() > 6.0:
			look_moved = true
			_set_aim(v3.normalized())
	elif i == aim_id:
		var v2 := p - _pos(_btn("attack"))
		aim_v = v2.limit_length(22.0) / 22.0
		if v2.length() > 7.0:
			aim_dragged = true
			_set_aim(v2.normalized())
	elif held.get(i, "") == "_mouse":
		_motion(p, MOUSE_BUTTON_MASK_LEFT)

func _home() -> Vector2:
	# on the title the menu is on the left: the stick stands beside it
	var h := stick_home if get_tree().get_first_node_in_group("finger") == null else Vector2(206, 216)
	return h + Vector2(Game.SL, Game.VH - 270.0)

func _stick_apply() -> void:
	var v := stick_v
	var dead := 0.22
	if mode == "game":
		var m := v.length()
		var k := clampf((m - dead) / (1.0 - dead), 0.0, 1.0)
		var d := v.normalized() * k if m > 0.0 else Vector2.ZERO
		for a in [["right", d.x], ["left", -d.x], ["down", d.y], ["up", -d.y]]:
			if a[1] > 0.01:
				Input.action_press(a[0], minf(1.0, a[1] * 1.15))
			else:
				Input.action_release(a[0])
	# menus (and lists anywhere) step one entry per push
	var nd := Vector2i.ZERO
	if v.length() > 0.55:
		if absf(v.x) > absf(v.y): nd.x = signi(int(signf(v.x)))
		else: nd.y = signi(int(signf(v.y)))
	if nd != stick_dir:
		stick_dir = nd
		step_t = 0.45
		if mode == "menu" and nd != Vector2i.ZERO:
			var k2 := KEY_RIGHT if nd.x > 0 else (KEY_LEFT if nd.x < 0 else (KEY_DOWN if nd.y > 0 else KEY_UP))
			_key(k2, true)
			_key(k2, false)

func _press(b: Array) -> void:
	var id: String = b[0]
	if id == "run":
		run = not run
		Sfx.play("ui")
		return
	if id == "mount":
		# one button for the horse: call her, ride her, climb down
		var kp2 = get_tree().get_first_node_in_group("player")
		var ho = kp2.horse() if kp2 else null
		if kp2 and not kp2.riding and (kp2.crouch or ho == null or not ho.visible or ho.global_position.distance_to(kp2.global_position) >= kp2.REACH_R):
			press_key(KEY_G)
			return
	if id == "swap":
		# next weapon in the bag
		var ws: Array = []
		for w in Game.WORDER:
			if w in Game.weapons: ws.append(w)
		if ws.size() > 1:
			var nx: String = ws[(ws.find(Game.weapon) + 1) % ws.size()]
			var kp = get_tree().get_first_node_in_group("player")
			if kp: kp.take_arm(nx)
		return
	_key(b[3], true)
	if b[4] == "tap":
		var k3: int = b[3]
		# held for a couple of frames so is_action_just_pressed / is_key_pressed see it
		get_tree().create_timer(0.06, true).timeout.connect(func(): _key(k3, false))

func _key(k: int, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)

## A key pressed and let go, long enough for the game to see it.
func press_key(k: int) -> void:
	_key(k, true)
	get_tree().create_timer(0.06, true).timeout.connect(func(): _key(k, false))

## Where the pointer is, in the own measure of a page: the finger on a phone (the system's mouse never moves there).
static var finger := Vector2.ZERO           # viewport units
static func at(c: CanvasItem) -> Vector2:
	return c.get_global_transform_with_canvas().affine_inverse() * finger if active else c.get_local_mouse_position()

## The game's menus ask the mouse where it is, so the finger moves the real one (in window pixels).
func _motion(p: Vector2, mask := 0) -> void:
	finger = p * unit
	var w: Vector2 = get_viewport().get_screen_transform() * (p * unit)
	var mm := InputEventMouseMotion.new()
	mm.device = OURS
	mm.position = w
	mm.global_position = w
	mm.button_mask = mask
	Input.parse_input_event(mm)

func _mouse(p: Vector2, down: bool) -> void:
	if not down and Engine.get_process_frames() - down_f < 3:
		# a very quick tap: some menus look at the button only once a frame
		get_tree().create_timer(0.05, true).timeout.connect(func():
			down_f = -9
			_mouse(p, false))
		return
	_motion(p, 0 if down else MOUSE_BUTTON_MASK_LEFT)
	if down: down_f = Engine.get_process_frames()
	var w: Vector2 = get_viewport().get_screen_transform() * (p * unit)
	var mb := InputEventMouseButton.new()
	mb.device = OURS
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = down
	mb.position = w
	mb.global_position = w
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(mb)

## --------------------------------------------------------------------------- drawing
func _draw_ui() -> void:
	var c := root
	var ws := DisplayServer.window_get_size()
	if ws.y > ws.x:
		# held upright: ask for landscape
		c.draw_rect(Rect2(0, 0, Game.VW, Game.VH), Color(0.02, 0.01, 0.015, 0.92))
		var f: Font = Game.font_m
		var s := "Telefonni yotqizing  /  Rotate your phone"
		c.draw_string(f, Vector2(Game.VW / 2.0 - f.get_string_size(s, 0, -1, 8).x / 2.0, Game.VH / 2.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, GOLD)
		return
	if get_tree().get_first_node_in_group("title_card"): return        # the name of a chapter stands alone
	var ti = get_tree().get_first_node_in_group("finger")
	if mode == "game" or (mode == "menu" and stick_id >= 0) or (ti and ti.has_stick()):
		_draw_stick(c)
	if mode == "game":
		_draw_look(c)
	var m := _main()
	for b in _buttons():
		var id: String = b[0]
		if id == "interact" and not (m and m.hud and m.hud.prompt_txt != ""):
			continue
		_draw_btn(c, b)

func _draw_stick(c: Node2D) -> void:
	var cc := stick_c if stick_id >= 0 else _home()
	var a := 0.9 if stick_id >= 0 else 0.62
	Puppet.disc(c, cc, STICK_R + 3.0, Color(0, 0, 0, 0.25 * a))
	Puppet.disc(c, cc, STICK_R, Color(0.06, 0.04, 0.05, 0.45 * a))
	c.draw_arc(cc, STICK_R, 0, TAU, 40, Color(GOLD.r, GOLD.g, GOLD.b, 0.7 * a), 1.0)
	c.draw_arc(cc, STICK_R - 3.0, 0, TAU, 40, Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.6 * a), 1.0)
	# four little rune ticks for the directions
	for i in 4:
		var d := Vector2.from_angle(i * PI / 2.0)
		var lit := stick_id >= 0 and stick_v.dot(d) > 0.5
		c.draw_line(cc + d * (STICK_R - 7.0), cc + d * (STICK_R - 2.0), (RED.lightened(0.3) if lit else GOLD) * Color(1, 1, 1, a), 2.0)
	var kp := cc + stick_v * STICK_R
	Puppet.disc(c, kp, 11.0, Color(0.1, 0.06, 0.07, 0.85 * a))
	Puppet.disc(c, kp, 9.0, Color(0.22, 0.12, 0.1, 0.9 * a))
	c.draw_arc(kp, 11.0, 0, TAU, 24, Color(GOLD.r, GOLD.g, GOLD.b, a), 1.0)
	Puppet.disc(c, kp + Vector2(-2, -3), 3.0, Color(1, 0.9, 0.7, 0.12 * a))

## The look stick: a crimson ring with an eye; the arrow shows where Kael is looking.
func _draw_look(c: Node2D) -> void:
	var home := LOOK_HOME + Vector2(Game.VW - 480.0 - Game.SR, Game.VH - 270.0)
	var cc := look_c if look_id >= 0 else home
	var a := 0.9 if look_id >= 0 else 0.45
	var R := STICK_R if look_id >= 0 else 20.0
	var crim := Color(0.85, 0.2, 0.2)
	Puppet.disc(c, cc, R + 3.0, Color(0, 0, 0, 0.22 * a))
	Puppet.disc(c, cc, R, Color(0.08, 0.03, 0.04, 0.45 * a))
	c.draw_arc(cc, R, 0, TAU, 40, Color(crim.r, crim.g, crim.b, 0.75 * a), 1.0)
	c.draw_arc(cc, R - 3.0, 0, TAU, 40, Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.6 * a), 1.0)
	var m := _main()
	var ta: Vector2 = m.player.touch_aim if (m and m.player) else Vector2.ZERO
	var dir := look_v.normalized() if look_v.length() > 0.2 else ta
	if dir != Vector2.ZERO:
		var tip := cc + dir * (R + 6.0)
		Puppet.poly(c, PackedVector2Array([tip, cc + dir * (R - 1.0) + dir.orthogonal() * 4.0, cc + dir * (R - 1.0) - dir.orthogonal() * 4.0]), Color(1.0, 0.35, 0.25, 0.9 * a + 0.1))
	var kp := cc + look_v * R
	Puppet.disc(c, kp, 9.0 if look_id >= 0 else 7.0, Color(0.14, 0.05, 0.06, 0.9 * a))
	c.draw_arc(kp, 9.0 if look_id >= 0 else 7.0, 0, TAU, 20, Color(crim.r, crim.g, crim.b, a), 1.0)
	# the eye
	var e := kp
	c.draw_arc(e + Vector2(0, 2), 4.5, PI + 0.5, TAU - 0.5, 8, Color(0.95, 0.88, 0.72, a), 1.0)
	c.draw_arc(e - Vector2(0, 2), 4.5, 0.5, PI - 0.5, 8, Color(0.95, 0.88, 0.72, a), 1.0)
	Puppet.disc(c, e + dir * 1.2, 1.5, Color(0.9, 0.25, 0.2, a))

func _draw_btn(c: Node2D, b: Array) -> void:
	var id: String = b[0]
	var p: Vector2 = _pos(b)
	var r: float = b[2]
	var pressed := held.values().has(id)
	var glow := clampf(1.0 - (t - float(flash.get(id, -9.0))) / 0.25, 0.0, 1.0)
	var ready := true
	var m := _main()
	var pl = m.player if m else null
	var cd := 0.0
	match id:
		"dodge":
			if pl: cd = clampf(pl.dodge_cd / 0.5, 0.0, 1.0)
		"art":
			ready = Game.fury >= 50.0
		"blood":
			ready = Game.hp > Game.mhp * 0.2
		"potion":
			ready = Game.potions > 0
		"quick":
			ready = Game.count(Game.quick) > 0
	var rim := RED.lightened(0.25) if (id == "attack" or id == "ok") else GOLD
	var steel: bool = id == "lock" and m != null and m.stealth != null and (m.stealth.prey != null or m.stealth.blade != null)
	if steel:
		rim = Color(1.0, 0.3, 0.2)
		r += 3.0 + sin(t * 8.0)
		Puppet.disc(c, p, r + 4.0, Color(1.0, 0.2, 0.1, 0.25))
	if id == "sneak" and pl and pl.crouch: rim = Color("8fd0a0")
	if id == "run" and run: rim = Color("ffd060")
	if id == "interact":
		rim = Color(1.0, 0.85, 0.45)
		r += sin(t * 5.0) * 1.0
	var pr := r * (0.92 if pressed else 1.0)
	Puppet.disc(c, p + Vector2(0, 2), pr + 1.0, Color(0, 0, 0, 0.3))
	Puppet.disc(c, p, pr, IRON if not pressed else Color(0.25, 0.08, 0.08, 0.8))
	c.draw_arc(p, pr, 0, TAU, 32, Color(rim.r, rim.g, rim.b, 0.9 if ready else 0.4), 1.5 if r > 12.0 else 1.0)
	c.draw_arc(p, pr - 2.5, 0, TAU, 32, Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.55), 1.0)
	if glow > 0.0:
		Puppet.disc(c, p, pr + 4.0 * (1.0 - glow), Color(1.0, 0.7, 0.4, 0.25 * glow))
	if cd > 0.0:
		c.draw_arc(p, pr - 1.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - cd), 24, Color(0.6, 0.8, 1.0, 0.8), 2.0)
	var ic := Color(0.95, 0.88, 0.72) if ready else Color(0.5, 0.45, 0.4)
	var ta: Vector2 = pl.touch_aim if pl else Vector2.ZERO
	if id == "attack" and ((aim_id >= 0 and aim_v.length() > 0.3) or ta != Vector2.ZERO):
		# the aim: a red arrow around the button pointing where Kael will strike (it stays put)
		var av := aim_v.normalized() if (aim_id >= 0 and aim_v.length() > 0.3) else ta
		var tip := p + av * (r + 9.0)
		Puppet.poly(c, PackedVector2Array([tip, p + av * (r + 2.0) + av.orthogonal() * 4.0, p + av * (r + 2.0) - av.orthogonal() * 4.0]), Color(1.0, 0.35, 0.25, 0.9))
		c.draw_arc(p, r + 3.0, av.angle() - 0.5, av.angle() + 0.5, 8, Color(1.0, 0.5, 0.3, 0.8), 2.0)
		p += av * 3.0
	if steel and m.stealth.prey != null: m.stealth.skull(c, p, 1.0, Color("ffd0b0"))
	else: _icon(c, "blade" if steel else id, p, r, ic)
	if id == "potion" and Game.potions > 0:
		_num(c, str(Game.potions), p + Vector2(r * 0.55, r * 0.35))
	if id == "quick" and Game.count(Game.quick) > 0:
		_num(c, str(Game.count(Game.quick)), p + Vector2(r * 0.55, r * 0.35))
	if id == "art":
		c.draw_arc(p, pr + 2.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(Game.fury / 100.0, 0.0, 1.0), 24, Color(1.0, 0.5, 0.15, 0.9), 1.5)

func _num(c: Node2D, s: String, p: Vector2) -> void:
	var f: Font = Game.font_s
	c.draw_string(f, p.round() + Vector2(-1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0))
	c.draw_string(f, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("f0d890"))

## Small hand-drawn glyphs in the HUD's gothic style.
func _icon(c: Node2D, id: String, p: Vector2, r: float, col: Color) -> void:
	var s := r / 14.0
	match id:
		"blade":
			c.draw_line(p + Vector2(0, 7) * s, p + Vector2(0, 3) * s, Color("8a5a38"), 3.0)
			c.draw_line(p + Vector2(-4, 2) * s, p + Vector2(4, 2) * s, GOLD, 2.0)
			Puppet.poly(c, PackedVector2Array([p + Vector2(-2, 1) * s, p + Vector2(2, 1) * s, p + Vector2(0, -10) * s]), Color("f4ece0"))
		"sneak":
			# a hood, and two eyes in the dark of it
			Puppet.poly(c, PackedVector2Array([p + Vector2(0, -9) * s, p + Vector2(7, -2) * s, p + Vector2(8, 8) * s, p + Vector2(-8, 8) * s, p + Vector2(-7, -2) * s]), col)
			Puppet.poly(c, PackedVector2Array([p + Vector2(0, -4) * s, p + Vector2(4, 0) * s, p + Vector2(4, 6) * s, p + Vector2(-4, 6) * s, p + Vector2(-4, 0) * s]), Color(0.08, 0.04, 0.05))
			Puppet.disc(c, p + Vector2(-2, 1) * s, 1.0, Color("ff5a40"))
			Puppet.disc(c, p + Vector2(2, 1) * s, 1.0, Color("ff5a40"))
		"attack":
			# a sword, point up and to the right
			var a := Vector2(-7, 7) * s
			var b := Vector2(8, -8) * s
			c.draw_line(p + a, p + b, col, 3.0)
			c.draw_line(p + b, p + b + Vector2(-2, 0) * s, Color.WHITE, 2.0)
			c.draw_line(p + Vector2(-9, 3) * s, p + Vector2(-3, 9) * s, GOLD, 3.0)
			c.draw_line(p + Vector2(-7, 7) * s, p + Vector2(-10, 10) * s, Color("6a3a20"), 3.0)
		"dodge", "skip":
			for j in 3:
				var x := (-6.0 + j * 5.0) * s
				c.draw_polyline(PackedVector2Array([p + Vector2(x, -5 * s), p + Vector2(x + 4 * s, 0), p + Vector2(x, 5 * s)]), col, 1.5)
		"block":
			var pts := PackedVector2Array([p + Vector2(-7, -7) * s, p + Vector2(7, -7) * s, p + Vector2(7, 1) * s, p + Vector2(0, 8) * s, p + Vector2(-7, 1) * s, p + Vector2(-7, -7) * s])
			c.draw_polyline(pts, col, 1.5)
			c.draw_line(p + Vector2(0, -6) * s, p + Vector2(0, 6) * s, RED.lightened(0.2), 1.5)
		"heavy":
			# a heavy downward cleave: a thick blade and impact marks
			c.draw_line(p + Vector2(-6, -7) * s, p + Vector2(4, 5) * s, col, 3.5)
			c.draw_line(p + Vector2(3, 8) * s, p + Vector2(9, 8) * s, Color(1, 0.6, 0.3), 1.0)
			c.draw_line(p + Vector2(7, 3) * s, p + Vector2(10, 1) * s, Color(1, 0.6, 0.3), 1.0)
		"art":
			for j in 8:
				var aa := j * TAU / 8.0 + t * 0.8
				c.draw_line(p + Vector2.from_angle(aa) * 2.0 * s, p + Vector2.from_angle(aa) * (8.0 if j % 2 == 0 else 5.0) * s, Color(1.0, 0.45, 0.2) if col.r > 0.8 else col, 1.0)
		"blood":
			Puppet.disc(c, p + Vector2(0, 2) * s, 5.0 * s, Color("c0202a") if col.r > 0.8 else col.darkened(0.3))
			Puppet.poly(c, PackedVector2Array([p + Vector2(-4.5, 1) * s, p + Vector2(0, -8) * s, p + Vector2(4.5, 1) * s]), Color("c0202a") if col.r > 0.8 else col.darkened(0.3))
		"potion":
			c.draw_rect(Rect2(p + Vector2(-2, -8) * s, Vector2(4, 3) * s), Color("8a6a3a"))
			Puppet.disc(c, p + Vector2(0, 2) * s, 6.0 * s, Color("e8a030") if col.r > 0.8 else Color("3a3028"))
			Puppet.disc(c, p + Vector2(-2, 0) * s, 1.5 * s, Color(1, 1, 1, 0.5))
		"quick":
			var it: String = Game.quick
			if Game.count(it) > 0:
				ItemArt.draw(c, it, p - Vector2(8, 8) * s, 16.0 * s)
			else:
				c.draw_arc(p, 5.0 * s, 0, TAU, 12, col, 1.0)
		"lock":
			c.draw_arc(p, 5.0 * s, 0, TAU, 16, col, 1.0)
			for j in 4:
				var d := Vector2.from_angle(j * PI / 2.0)
				c.draw_line(p + d * 3.0 * s, p + d * 8.0 * s, col, 1.0)
		"interact":
			# an open hand
			c.draw_rect(Rect2(p + Vector2(-5, -1) * s, Vector2(10, 8) * s), col)
			for j in 4:
				c.draw_rect(Rect2(p + Vector2(-5 + j * 2.6, -8 + absf(j - 1.5)) * s, Vector2(1.8, 7) * s), col)
			c.draw_rect(Rect2(p + Vector2(5, -2) * s, Vector2(3, 2) * s), col)
		"whistle":
			# a call: sound waves from a point
			var q5 := 1.4 * s
			Puppet.disc(c, p + Vector2(-3, 0) * q5, 1.6 * q5, col)
			for j in 2:
				c.draw_arc(p + Vector2(-3, 0) * q5, (3.5 + j * 3.0) * q5, -0.8, 0.8, 6, col, 1.0)
		"run":
			# a boot at speed
			Puppet.poly(c, PackedVector2Array([p + Vector2(-3, -8) * s, p + Vector2(3, -8) * s, p + Vector2(3, 1) * s, p + Vector2(9, 4) * s, p + Vector2(9, 7) * s, p + Vector2(-3, 7) * s]), Color("ffd060") if run else col)
			for j in 3: c.draw_line(p + Vector2(-9, -5 + j * 5) * s, p + Vector2(-5, -5 + j * 5) * s, Color("ffd060") if run else col, 1.0)
		"mount":
			# a horseshoe
			var q4 := 1.4 * s
			c.draw_arc(p + Vector2(0, -1) * q4, 4.5 * q4, PI * 0.95, TAU + PI * 0.05, 10, col, 2.0)
			c.draw_rect(Rect2(p + Vector2(-5.5, -1) * q4, Vector2(2, 6) * q4), col)
			c.draw_rect(Rect2(p + Vector2(3.5, -1) * q4, Vector2(2, 6) * q4), col)
		"pause":
			c.draw_rect(Rect2(p + Vector2(-4, -4) * s * 1.4, Vector2(2.5, 8) * s * 1.4), col)
			c.draw_rect(Rect2(p + Vector2(1.5, -4) * s * 1.4, Vector2(2.5, 8) * s * 1.4), col)
		"map":
			var q := 1.4 * s
			c.draw_polyline(PackedVector2Array([p + Vector2(-6, -4) * q, p + Vector2(-2, -6) * q, p + Vector2(2, -4) * q, p + Vector2(6, -6) * q, p + Vector2(6, 4) * q,
				p + Vector2(2, 6) * q, p + Vector2(-2, 4) * q, p + Vector2(-6, 6) * q, p + Vector2(-6, -4) * q]), col, 1.0)
			c.draw_rect(Rect2(p + Vector2(1, -1) * q, Vector2(2, 2) * q), RED.lightened(0.3))
		"bag":
			var q2 := 1.4 * s
			c.draw_rect(Rect2(p + Vector2(-5, -2) * q2, Vector2(10, 8) * q2), col)
			c.draw_arc(p + Vector2(0, -2) * q2, 3.0 * q2, PI, TAU, 8, col, 1.0)
		"book":
			var pts := PackedVector2Array()
			for i in 10: pts.append(p + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (6.5 if i % 2 == 0 else 2.8) * s)
			c.draw_colored_polygon(pts, Color("ffce4a"))
		"travel":
			c.draw_rect(Rect2(p + Vector2(-4, -7) * s, Vector2(5, 10) * s), col)
			c.draw_rect(Rect2(p + Vector2(-4, 2) * s, Vector2(10, 4) * s), col)
			c.draw_rect(Rect2(p + Vector2(-4, 6) * s, Vector2(10, 1) * s), RED.lightened(0.3))
		"journal":
			var q3 := 1.4 * s
			c.draw_rect(Rect2(p + Vector2(-5, -6) * q3, Vector2(10, 12) * q3), Color("6a2a20"))
			Puppet.box(c, Rect2(p + Vector2(-5, -6) * q3, Vector2(10, 12) * q3), col)
			c.draw_line(p + Vector2(-2, -3) * q3, p + Vector2(3, -3) * q3, col, 1.0)
			c.draw_line(p + Vector2(-2, 0) * q3, p + Vector2(3, 0) * q3, col, 1.0)
		"swap":
			c.draw_set_transform((p - Vector2(10, 10)).round(), 0.0, Vector2.ONE)
			WeaponArt.icon(c, Game.weapon, Vector2.ZERO)
			c.draw_set_transform(Vector2.ZERO)
		"ok":
			c.draw_polyline(PackedVector2Array([p + Vector2(-7, 0) * s, p + Vector2(-2, 6) * s, p + Vector2(8, -6) * s]), col, 2.5)
		"close":
			c.draw_line(p + Vector2(-5, -5) * s, p + Vector2(5, 5) * s, col, 2.5)
			c.draw_line(p + Vector2(5, -5) * s, p + Vector2(-5, 5) * s, col, 2.5)
		"zin", "zout":
			c.draw_line(p + Vector2(-5, 0) * s * 1.3, p + Vector2(5, 0) * s * 1.3, col, 2.0)
			if id == "zin":
				c.draw_line(p + Vector2(0, -5) * s * 1.3, p + Vector2(0, 5) * s * 1.3, col, 2.0)
		"back":
			c.draw_polyline(PackedVector2Array([p + Vector2(4, -6) * s, p + Vector2(-4, 0) * s, p + Vector2(4, 6) * s]), col, 2.0)
