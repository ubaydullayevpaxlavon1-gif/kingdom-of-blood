extends CanvasLayer
## Everything that happens at a tavern table, in full resolution over the paused world: the talk with the man behind it,
## the chess board and the game of Durak, laid out as in the user's painting (tools/tavern_art.py).
const Chess = preload("res://scripts/chess_core.gd")
const Durak = preload("res://scripts/durak_core.gd")
const D := "res://assets/tavern/"
const K := 1920.0 / 1159.0                     # one pixel of the painted table on this screen
const INKW := Color("efe3cb")
const GOLD := Color("e9b872")
const DIM := Color("8d8071")
const LEVELS := ["Novice", "Common", "Skilled", "Veteran", "Master"]
const STAKES := {"chess": [15, 30, 50, 120, 300], "cards": [10, 20, 40, 100, 250]}
const FAME := [1, 2, 3, 5, 8]
const RANKS := [[0, "Stranger"], [8, "Regular"], [25, "Known Hand"], [60, "Terror of the Table"], [120, "Legend of the Taverns"]]
const SETS := {"": "Bone and Iron", "_blood": "Blood and Bone", "_jade": "Ivory and Jade", "_frost": "Frostmourne", "_gold": "The King's Own"}
const SET_HOW := {"_blood": "beat a Skilled master", "_jade": "beat a Veteran master", "_frost": "beat a Master", "_gold": "win a tournament"}
const FACES := {"master": "Chess Master", "sharp": "Card Sharp", "keeper": "Innkeeper"}
const GUESTS := [["guest", "Wat the Miller"], ["sharp", "Red Corin"], ["keeper", "Old Perrin"], ["guest", "Hob Quickhand"], ["sharp", "Ser Osbert"], ["keeper", "Brother Anselm"], ["master", "Grandmaster Aldous"]]

var main: Node
var inn := {}                                  # {name, city}
var kind := "chess"                            # chess, cards, keeper
var mode := "talk"                             # talk, rules, chess, cards
var sc := 1.0
var org := Vector2.ZERO
var bg: Node2D                                 # smooth: the painting and the men
var pix: Node2D                                # hard pixels: cards
var fr: Node2D                                 # frames, words, buttons
var f_reg: FontFile
var f_bold: FontFile
var tx := {}
var btn: Array = []                            # [rect, id, label, look, on]
var foc := 0
var ptr := Vector2(-999, -999)
var keys_used := false
var t := 0.0
var fade := 0.0
var level := 2
var note := ""
var note_t := 0.0
var res := {}                                  # the outcome, once there is one
var res_t := 0.0
var tour := {}                                 # {round, foes}
var gid := 0
var hidden: Array = []
var closing := false
var sparks: Array = []
var foe := ["master", "Chess Master"]

# ------------------------------------------------------------------ coming and going
static func book() -> Dictionary:
	if not Game.flags.has("tav"): Game.flags["tav"] = {"fame": 0, "won": 0, "chess": 0, "cards": 0, "lost": 0, "sets": [], "set": "", "cups": 0, "lv": {"chess": 2, "cards": 1}}
	return Game.flags["tav"]

static func rank_name() -> String:
	var r := "Stranger"
	for q in RANKS: if int(book().fame) >= q[0]: r = q[1]
	return r

func open(m: Node, k: String, where: Dictionary) -> void:
	main = m; kind = k; inn = where
	layer = 130
	process_mode = Node.PROCESS_MODE_ALWAYS
	level = clampi(int(book().lv.get(k, 2)), 0, 4) if k != "keeper" else 0
	foe = [{"chess": "master", "cards": "sharp"}.get(k, "keeper"), ""]
	foe[1] = FACES[foe[0]]
	# the world stands still and unseen while the painting has the whole window to itself
	get_tree().paused = true
	main.hud.process_mode = Node.PROCESS_MODE_DISABLED
	for n in main.find_children("*", "CanvasLayer", true, false) + [main]:
		if n.visible: n.visible = false; hidden.append(n)
	var w := get_window()
	add_to_group("own_touch")
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	w.content_scale_size = Vector2i(1920, 1080)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	f_reg = load("res://assets/fonts/libre-baskerville-latin-400-normal.woff")
	f_bold = load("res://assets/fonts/libre-baskerville-latin-700-normal.woff")
	for f in [f_reg, f_bold]: f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	for n in ["table.webp", "cloth.webp", "scene.webp", "pieces.png", "cards.png", "master.webp", "sharp.webp", "keeper.webp", "guest.webp", "hood.webp", "frame.png", "b_on.png", "b_off.png", "b_grey.png", "b_dim.png", "i_turn.png", "i_crown0.png", "i_crown2.png", "i_lv4.png", "i_lv5.png", "i_coin.png", "i_banner.png", "i_laurel.png", "i_glass.png"]:
		tx[n.get_basename()] = load(D + n)
	for s in SETS: tx["pieces" + s] = load(D + "pieces%s.png" % s)
	bg = Node2D.new(); pix = Node2D.new(); fr = Node2D.new()
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; fr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; pix.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for n in [bg, pix, fr]: add_child(n)
	bg.draw.connect(_draw_bg); pix.draw.connect(_draw_pix); fr.draw.connect(_draw_fr)
	_menu()

func close() -> void:
	if closing: return
	closing = true
	gid += 1
	if core: core.stop_at = 1
	var w := get_window()
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_size = Vector2i(480, 270)
	for n in hidden: if is_instance_valid(n): n.visible = true
	visible = false
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	main.hud.process_mode = Node.PROCESS_MODE_ALWAYS
	Game.save_game(main.world_pos())
	main.table = null
	queue_free()

# ------------------------------------------------------------------ the talk
func _menu() -> void:
	mode = "talk"; res = {}; foc = 0
	btn = []

func stake() -> int: return STAKES[kind][level]

func _lines() -> Array:
	if not tour.is_empty(): return ["Round %d of 3. Across the board sits" % (int(tour.round) + 1), "%s, a %s." % [tour.foes[tour.round][1], LEVELS[level].to_lower()], "Beat him and you go on. Lose and you go home."]
	match kind:
		"chess": return ["Fancy a game?", "The stake is %d coins." % stake(), "Winner takes all."]
		"cards": return ["Durak, friend. Thirty-six cards, one fool.", "%d coins on the table." % stake(), "The fool pays."]
	return ["Welcome to %s." % inn.name, "What will it be?", "Fire is warm, ale is cold. Mostly."]

func _talk_btns() -> Array:
	var x := 700.0; var y := 420.0; var a := []
	var add := func(id: String, s: String, on := true) -> void:
		a.append([Rect2(x, y + a.size() * 74.0, 640, 62), id, s, "list", on])
	if kind == "keeper":
		add.call("ale", "A mug of ale  ·  5", Game.gold >= 5); add.call("stew", "Hot stew and bread  ·  20", Game.gold >= 20); add.call("bed", "A bed until morning  ·  40", Game.gold >= 40); add.call("news", "What do people say?"); add.call("leave", "Leave")
		return a
	if not tour.is_empty():
		add.call("play", "Sit down to round %d" % (int(tour.round) + 1)); add.call("leave", "Give up the tournament")
		return a
	add.call("play", "Play  (%d coins)" % stake(), Game.gold >= stake()); add.call("rules", "The rules")
	if kind == "chess": add.call("tour", "Tournament  (150 coins)" if inn.get("city", false) else "Tournament  ·  in the towns", inn.get("city", false) and Game.gold >= 150)
	add.call("leave", "Leave")
	for i in 5: a.append([Rect2(1432, 196 + i * 66.0, 420, 56), "lv%d" % i, LEVELS[i], "level", true])
	if kind == "chess": a.append([Rect2(1432, 836, 420, 56), "set", SETS[book().set], "set", book().sets.size() > 0])
	return a

func _act(id: String) -> void:
	if id.begins_with("lv"):
		level = int(id.substr(2)); book().lv[kind] = level; Sfx.play("ui"); return
	match id:
		"leave":
			tour = {}; Sfx.play("ui"); close()
		"play":
			Sfx.play("coin")
			if tour.is_empty(): Game.gold -= stake()
			_start_chess() if kind == "chess" else _start_cards()
		"rules": mode = "rules"; foc = 0; Sfx.play("ui")
		"back": Sfx.play("ui"); _menu()
		"tour":
			Game.gold -= 150; Sfx.play("mission")
			var g: Array = GUESTS.slice(0, 6); g.shuffle()
			tour = {"round": 0, "foes": [g[0], g[1], GUESTS[6]], "lv": [1, 2, 3] if not inn.get("capital", false) else [2, 3, 4]}
			_tour_seat()
		"set":
			var own: Array = [""] + book().sets
			book().set = own[(own.find(book().set) + 1) % own.size()]; Sfx.play("chess_put")
		"ale":
			Game.gold -= 5; Sfx.play("potion"); Game.st = Game.mst
			drunk += 1
			_say(["It tastes of smoke and old barrels. Good.", "The second is always better.", "The room leans a little. Or you do.", "The innkeeper is watching you with interest.", "You are fairly sure there are two innkeepers."][mini(drunk - 1, 4)])
			main.tipsy = minf(40.0, float(main.tipsy) + 9.0 * maxi(0, drunk - 1))
		"stew":
			Game.gold -= 20; Sfx.play("potion"); Game.hp = Game.mhp; Game.st = Game.mst; _say("Hot, thick, and nobody asks what is in it. Your wounds close.")
		"bed":
			Game.gold -= 40; Sfx.play("rest"); Game.hp = Game.mhp; Game.st = Game.mst
			if Game.tod > 0.27: Game.day += 1
			Game.tod = 0.27; drunk = 0; main.tipsy = 0.0; _say("You sleep like the dead, and wake up better than they do. It is morning.")
		"news": Sfx.play("ui"); _say(NEWS[randi() % NEWS.size()])
		"undo": _undo()
		"resign":
			if kind == "chess": _end_chess(false, "You laid down your king")
			else: _end_cards(0, "You threw down your cards")
		"menu":
			if sure_t > 0.0:
				if res.is_empty(): _act("resign")
				gid += 1; note_t = 0.0; _act("done")
			else: sure_t = 3.0; _say("Leaving the table loses the stake. Press again to go.")
		"again":
			res = {}
			if not tour.is_empty(): _start_chess(); return
			if Game.gold < stake(): _menu(); _say("Your purse is too light for another."); return
			Game.gold -= stake(); Sfx.play("coin"); _start_chess() if kind == "chess" else _start_cards()
		"next": res = {}; _tour_seat()
		"done": tour = {}; foe = ["master" if kind == "chess" else "sharp", FACES["master" if kind == "chess" else "sharp"]]; _menu(); level = clampi(int(book().lv.get(kind, 2)), 0, 4)
		"take": _take()
		"beat": _beat()
		"q", "r", "b", "n": _promote({"q": 5, "r": 4, "b": 3, "n": 2}[id])

var drunk := 0
var sure_t := 0.0
const NEWS := ["They say a giant mushroom out west has learned to breathe. My cousin sailed there. He writes less and less.", "There is a red canyon beyond the sea where your own voice answers you. Do not agree with it.", "Every town has a chess board, and every autumn the towns send their best to sit at it. The purse is worth the walk.",
	"A man came through who had beaten a Master. He carried his winnings in a velvet box: white as frost, every one of them.", "Nine horses ran at Greenvale yesterday. I had money on the tenth.", "The jungle in the west has no far side. That is what the captain said. He looked like he had checked.",
	"Four crowns, and not one of them will share a table. Here at least they share a bench.", "Never play cards with a man who shuffles that quietly.", "If the star-fields hum at you, hum back. Politeness costs nothing."]

func _say(s: String) -> void: note = s; note_t = 5.0

func _tour_seat() -> void:
	foe = tour.foes[tour.round]; level = tour.lv[tour.round]
	_menu()

func _reward(won: bool, draw := false) -> Array:
	var R: Array = []
	var B := book()
	if not tour.is_empty():
		if draw: return [["i_laurel", "A draw - the round is played again"]]
		if not won: return [["i_laurel", "Out in round %d" % (int(tour.round) + 1)]]
		if int(tour.round) < 2: return [["i_laurel", "Through to round %d" % (int(tour.round) + 2)]]
		Game.gold += 1200 if not inn.get("capital", false) else 3000
		B.cups = int(B.cups) + 1; B.fame = int(B.fame) + 20; B.chess = int(B.chess) + 1
		R = [["i_coin", "+%d coins" % (1200 if not inn.get("capital", false) else 3000)], ["i_banner", "Renown +20"], ["i_laurel", "Champion of %s" % inn.get("town", inn.name)]]
		if "_gold" not in B.sets: B.sets.append("_gold"); R.append(["set_gold", "Unique pieces: The King's Own"])
		return R
	var st := stake()
	if draw: Game.gold += st; return [["i_coin", "The stakes go back"]]
	if not won: B.lost = int(B.lost) + 1; return [["i_coin", "-%d coins" % st]]
	Game.gold += st * 2; B.won = int(B.won) + st; B[kind] = int(B[kind]) + 1
	var was := rank_name()
	B.fame = int(B.fame) + FAME[level]
	R = [["i_coin", "+%d coins" % st], ["i_banner", "Renown +%d%s" % [FAME[level], "  ·  " + rank_name() if rank_name() != was else ""]]]
	if kind == "chess":
		var s: String = {2: "_blood", 3: "_jade", 4: "_frost"}.get(level, "")
		if s != "" and s not in B.sets: B.sets.append(s); R.append(["set" + s, "Unique pieces: " + SETS[s]])
	return R

func _finish(won: bool, draw: bool, why: String) -> void:
	gid += 1
	res = {"won": won, "draw": draw, "why": why, "gain": _reward(won, draw)}
	res_t = 0.0; foc = 0
	Sfx.play("coin" if draw else ("mission" if won else "deny"))
	if won:
		if not tour.is_empty() and int(tour.round) == 2: Sfx.play("level_up")
		for i in 70: sparks.append([Vector2(960, 420), Vector2.from_angle(randf() * TAU) * randf_range(120, 620) + Vector2(0, -160), randf_range(0.7, 1.7), [GOLD, Color("c9302c"), INKW][i % 3]])
	if not tour.is_empty() and won: tour.round = int(tour.round) + 1
	Game.save_game(main.world_pos())

func _res_btns() -> Array:
	var a := []
	var add := func(id: String, s: String) -> void: a.append([Rect2(660 + a.size() * 310.0, 742, 290, 62), id, s, "list", true])
	if not tour.is_empty():
		if res.draw: add.call("again", "Play it again")
		elif res.won and int(tour.round) < 3: add.call("next", "Next opponent")
		else: add.call("done", "To the table")
	else: add.call("again", "Again  (%d)" % stake()); add.call("done", "Enough")
	return a

# ------------------------------------------------------------------ chess
var core
var bd := PackedInt32Array()
var sel := 0
var moves: Array = []
var last_m := 0
var san: Array = []
var clock := [900.0, 900.0]
var busy := false
var undos := 0
var prom: Array = []
var slide := {}                # square -> [from, 0..1]
var drag := false
var drag_from := 0
var hot := 0                   # the square under the keys
var gone := [[], []]
var chk := 0

func _start_chess() -> void:
	mode = "chess"; gid += 1
	core = Chess.new()
	clock = [900.0, 900.0]; san = []; last_m = 0; sel = 0; busy = false; undos = 3; prom = []; slide = {}; gone = [[], []]; hot = Chess.sq(4, 6); drag = false; res = {}
	_snap()

func _snap() -> void:
	bd = core.b.duplicate()
	moves = core.legal() if core.side == 0 else []
	chk = core.ks[core.side] if core.in_check() else 0

func _sq_rect(s: int) -> Rect2:
	return Rect2((215.3 - 8 + 64.3 * Chess.file(s)) * K, (407.3 - 354 + 62.55 * Chess.rank(s)) * K, 64.3 * K, 62.55 * K)

func _sq_at(p: Vector2) -> int:
	var f := floori((p.x / K - 207.3) / 64.3)
	var r := floori((p.y / K - 53.3) / 62.55)
	return Chess.sq(f, r) if f >= 0 and f < 8 and r >= 0 and r < 8 else 0

func _pick(s: int, dragging := false) -> void:
	if busy or not res.is_empty() or not prom.is_empty() or core.side != 0 or s == 0: return
	var c: Array = moves.filter(func(m): return (m & 127) == sel and ((m >> 7) & 127) == s) if sel else []
	if not c.is_empty():
		if c.size() > 1: prom = c; foc = 0; return
		_do(c[0], not dragging)
		return
	if bd[s] != 0 and bd[s] < 7 and s != sel:
		sel = s; Sfx.play("ui", -6.0)
	elif not dragging: sel = 0

func _promote(k: int) -> void:
	for m in prom: if ((m >> 14) & 7) == k: prom = []; _do(m); return

func _do(m: int, glide := true) -> void:
	san.append(core.san(m))
	var cap := (m >> 20) & 15
	if cap: gone[core.side].append(cap)
	core.play(m)
	last_m = m; sel = 0
	if glide: slide[(m >> 7) & 127] = [m & 127, 0.0]
	if ((m >> 17) & 7) == 2:
		var a := m & 127; var z := (m >> 7) & 127
		slide[z - 1 if z > a else z + 1] = [z + 1 if z > a else z - 2, 0.0]
	Sfx.play("chess_take" if cap else "chess_put")
	_snap()
	if chk: Sfx.play("lock")
	var v: String = core.verdict()
	if v != "":
		busy = true
		var g := gid
		await get_tree().create_timer(0.9, true).timeout
		if g != gid: return
		busy = false
		match v:
			"mate": _end_chess(core.side == 1, "Checkmate")
			"stalemate": _draw_chess("Stalemate - no move is left")
			"threefold": _draw_chess("The same position, three times")
			"fifty": _draw_chess("Fifty moves, and nothing taken")
			"bare": _draw_chess("Too few men left to win")
		return
	if core.side == 1: _foe_moves()

func _foe_moves() -> void:
	busy = true
	var g := gid
	var t0 := Time.get_ticks_msec()
	var m: int = await core.think(level, get_tree())
	var want := 550 + randi() % 700
	while Time.get_ticks_msec() - t0 < want and g == gid: await get_tree().process_frame
	if g != gid or closing: return
	busy = false
	_do(m)

func _undo() -> void:
	if busy or core == null or core.line.size() < 2 or undos <= 0 or not tour.is_empty() or not res.is_empty(): return
	undos -= 1
	for i in 2:
		var m: int = core.line[-1]
		if (m >> 20) & 15: gone[1 - core.side].pop_back()
		core.take_back(); san.pop_back()
	last_m = core.line[-1] if not core.line.is_empty() else 0
	sel = 0; prom = []; _snap(); Sfx.play("chess_put")

func _end_chess(won: bool, why: String) -> void:
	core.stop_at = 1
	_finish(won, false, why)
func _draw_chess(why: String) -> void: _finish(false, true, why)

# ------------------------------------------------------------------ Durak
var dk
var cpos := {}                 # card -> [place now, scale now, 0..1 face up]
var csel := -1
var log_l: Array = []
var wait := 0.0
var play_i := 0

func _start_cards() -> void:
	mode = "cards"; gid += 1; res = {}
	dk = Durak.new(); dk.deal()
	cpos = {}; log_l = []; csel = -1; play_i = 0
	for c in 36: cpos[c] = [Vector2(372, 470), 1.9, 0.0]
	Sfx.play("card_shuffle")
	_log("Trumps are %s." % ["hearts", "diamonds", "spades", "clubs"][dk.trump])
	_log("You lead." if dk.att == 0 else "%s leads." % foe[1])
	wait = 1.3

func _log(s: String) -> void:
	log_l.append(s)
	if log_l.size() > 5: log_l.pop_front()

const RN := ["6", "7", "8", "9", "10", "Jack", "Queen", "King", "Ace"]
func _cn(c: int) -> String: return "%s of %s" % [RN[c % 9], ["hearts", "diamonds", "spades", "clubs"][c / 9]]

func my_turn() -> bool:
	if dk.over or wait > 0.0 or not res.is_empty(): return false
	if dk.att == 0: return dk.open() < 0 or dk.taking
	return dk.open() >= 0 and not dk.taking

func fits(c: int) -> bool:
	return dk.can_attack(c) if dk.att == 0 else dk.open() >= 0 and dk.beats(dk.table[dk.open()][0], c)

func _card(c: int) -> void:
	if not my_turn(): return
	if not fits(c):
		Sfx.play("deny", -8.0); _say("That card does not beat it." if dk.att == 1 else "Only ranks already on the table may be added."); return
	Sfx.play("card")
	if dk.att == 0: dk.attack(c)
	else: dk.answer(c)
	wait = 0.75

func _take() -> void:
	if my_turn() and dk.att == 1: dk.taking = true; _log("You take the cards."); Sfx.play("card"); wait = 0.7

func _beat() -> void:
	if my_turn() and dk.att == 0 and not dk.table.is_empty(): _sweep()

func _sweep() -> void:
	if dk.taking: _log(("%s takes %d." % [foe[1], dk.table.size() + dk.table.filter(func(q): return q[1] >= 0).size()]) if dk.att == 0 else "The cards are yours.")
	else: _log("Beaten. " + ("You lead now." if dk.att == 1 else "%s leads now." % foe[1]))
	dk.finish(); Sfx.play("card_shuffle", -6.0); wait = 1.0
	if dk.over: _over_cards()

func _over_cards() -> void:
	var g := gid
	wait = 9.0
	await get_tree().create_timer(1.1, true).timeout
	if g != gid: return
	if dk.fool < 0: _finish(false, true, "Both hands are empty. Nobody is the fool")
	else: _end_cards(dk.fool, "%s is the fool" % foe[1] if dk.fool == 1 else "You are the fool tonight")

func _end_cards(fool: int, why: String) -> void: _finish(fool == 1, false, why)

func _cards_step(dt: float) -> void:
	wait = maxf(0.0, wait - dt)
	if wait > 0.0 or dk.over or not res.is_empty(): return
	if dk.att == 1:            # the sharp attacks
		if dk.open() >= 0 and not dk.taking: return
		var c: int = dk.ai_attack(level)
		if c < 0: _sweep()
		else: dk.attack(c); Sfx.play("card"); wait = 0.7
	elif dk.open() >= 0 and not dk.taking:
		var c: int = dk.ai_answer(level)
		if c < 0: dk.taking = true; _log("%s will take. Add more?" % foe[1]); wait = 0.5; Sfx.play("ui")
		else: dk.answer(c); Sfx.play("card"); wait = 0.55
	elif not dk.table.is_empty() and dk.hand[0].filter(func(c): return dk.can_attack(c)).is_empty(): wait = 0.5; _sweep()

func _hand_rect(i: int) -> Rect2:
	var n: int = dk.hand[0].size()
	var w := 130.0
	var st := minf(108.0, 700.0 / maxf(1.0, n - 1)) if n > 1 else 0.0
	return Rect2(771.0 - (st * (n - 1) + w) / 2.0 + st * i, 706, w, 185)

func _aim() -> Dictionary:     # where every card wants to be: [place, scale, face up, order]
	var o := {}
	for i in dk.deck.size(): o[dk.deck[i]] = [Vector2(372 - i * 0.5, 410 - i * 0.7) if i or dk.deck.size() == 0 else Vector2(400, 438), 1.9, 1.0 if i == 0 else 0.0, i]
	for i in dk.out.size(): o[dk.out[i]] = [Vector2(1072 + (dk.out[i] * 7) % 26, 398 + (dk.out[i] * 13) % 40), 1.5, 0.0, 40 + i]
	for i in dk.hand[1].size():
		var n: int = dk.hand[1].size(); var st := minf(62.0, 560.0 / maxf(1.0, n - 1))
		o[dk.hand[1][i]] = [Vector2(771 - (st * (n - 1) + 88) / 2.0 + st * i, 112), 1.7, 1.0 if dk.over else 0.0, 80 + i]
	for i in dk.table.size():
		var p := Vector2(520 + (i % 3) * 176, 262 + (i / 3) * 212) if dk.table.size() > 3 else Vector2(771 - dk.table.size() * 92 + i * 184 + 10, 366)
		o[dk.table[i][0]] = [p, 2.1, 1.0, 120 + i * 2]
		if dk.table[i][1] >= 0: o[dk.table[i][1]] = [p + Vector2(34, 40), 2.1, 1.0, 121 + i * 2]
	for i in dk.hand[0].size():
		var r := _hand_rect(i); var c: int = dk.hand[0][i]
		o[c] = [r.position + Vector2(0, -34 if c == csel and my_turn() else 0), 2.5, 1.0, 200 + i]
	return o

# ------------------------------------------------------------------ every frame
func _process(dt: float) -> void:
	if closing: return
	t += dt; fade = minf(1.0, fade + dt * 3.5)
	note_t = maxf(0.0, note_t - dt); sure_t = maxf(0.0, sure_t - dt)
	var vs := get_viewport().get_visible_rect().size
	sc = minf(vs.x / 1920.0, vs.y / 1080.0); org = ((vs - Vector2(1920, 1080) * sc) / 2.0).round()
	for n in [bg, pix, fr]: n.position = org; n.scale = Vector2(sc, sc)
	if not res.is_empty(): res_t += dt
	if mode == "chess" and res.is_empty():
		clock[core.side if not busy else 1] -= dt
		if clock[0] <= 0.0: _end_chess(false, "Your sand has run out")
		elif clock[1] <= 0.0: _end_chess(true, "His sand has run out")
	for s in slide.keys():
		slide[s][1] += dt * 5.0
		if slide[s][1] >= 1.0: slide.erase(s)
	if mode == "cards":
		_cards_step(dt)
		var aim := _aim()
		for c in aim:
			var a: Array = cpos[c]; var k := 1.0 - exp(-dt * 11.0)
			a[0] = a[0].lerp(aim[c][0], k); a[1] = lerpf(a[1], aim[c][1], k); a[2] = move_toward(a[2], aim[c][2], dt * 5.0)
		if not keys_used:
			csel = -1
			for i in dk.hand[0].size(): if _hand_rect(i).grow_individual(0, 30, 0, 0).has_point(ptr): csel = dk.hand[0][i]
		elif csel not in dk.hand[0]: csel = dk.hand[0][clampi(play_i, 0, dk.hand[0].size() - 1)] if not dk.hand[0].is_empty() else -1
	for q in sparks: q[0] += q[1] * dt; q[1] += Vector2(0, 620) * dt; q[2] -= dt
	sparks = sparks.filter(func(q): return q[2] > 0.0)
	_buttons()
	for n in [bg, pix, fr]: n.queue_redraw()

func _buttons() -> void:
	if not res.is_empty(): btn = _res_btns()
	elif not prom.is_empty():
		btn = []
		for i in 4: btn.append([Rect2(560 + i * 206, 430, 190, 200), ["q", "r", "b", "n"][i], "", "man%d" % [5, 4, 3, 2][i], true])
	elif mode == "talk": btn = _talk_btns()
	elif mode == "rules": btn = [[Rect2(810, 930, 300, 62), "back", "Back", "list", true]]
	else:
		var a := []
		var r := func(i: int) -> Rect2: return Rect2((832 - 8) * K, ([799, 850, 901][i] - 354) * K, 295 * K, 39 * K)
		if mode == "chess":
			a.append([r.call(0), "undo", "Take back a move" + ("  (%d)" % undos if undos < 3 else ""), "grey", undos > 0 and not busy and core.line.size() > 1 and tour.is_empty()])
		else:
			var m := my_turn()
			if dk.att == 0: a.append([r.call(0), "beat", "Let him take them" if dk.taking else "Enough", "grey", m and not dk.table.is_empty()])
			else: a.append([r.call(0), "take", "Take the cards", "grey", m])
		a.append([r.call(1), "resign", "Resign", "grey", true]); a.append([r.call(2), "menu", "Menu", "grey", true])
		btn = a
	if not keys_used:
		for i in btn.size(): if btn[i][0].has_point(ptr): foc = i
	foc = clampi(foc, 0, maxi(0, btn.size() - 1))

# ------------------------------------------------------------------ hands
func _unhandled_input(_e: InputEvent) -> void: get_viewport().set_input_as_handled()

func _input(e: InputEvent) -> void:
	if closing: return
	get_viewport().set_input_as_handled()
	if fade < 0.35: return
	if e is InputEventScreenTouch and TouchUI.me.on_x(e.position):
		if e.pressed: _key(KEY_ESCAPE, false)
		return
	if e is InputEventScreenTouch:
		ptr = (e.position - org) / sc; keys_used = false
		_press() if e.pressed else _release()
	elif e is InputEventScreenDrag: ptr = (e.position - org) / sc
	elif e is InputEventMouse:
		if DisplayServer.is_touchscreen_available() and e.device == InputEvent.DEVICE_ID_EMULATION: return
		ptr = (e.position - org) / sc
		if e is InputEventMouseMotion: keys_used = false
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			keys_used = false
			_press() if e.pressed else _release()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: sel = 0
	elif e is InputEventKey and e.pressed: _key(e.physical_keycode, e.echo)

func _press() -> void:
	for b in btn:
		if b[0].has_point(ptr):
			if b[4]: _act(b[1])
			else: Sfx.play("deny", -8.0)
			return
	if not res.is_empty() or not prom.is_empty(): 
		if not prom.is_empty(): prom = []; sel = 0
		return
	if mode == "chess":
		var s := _sq_at(ptr)
		_pick(s)
		if sel == s and s: drag = true; drag_from = s
	elif mode == "cards":
		for i in range(dk.hand[0].size() - 1, -1, -1):
			if _hand_rect(i).grow_individual(0, 30, 0, 0).has_point(ptr): _card(dk.hand[0][i]); return

func _release() -> void:
	if drag:
		drag = false
		var s := _sq_at(ptr)
		if mode == "chess" and s != drag_from: _pick(s, true)

func _key(k: int, echo: bool) -> void:
	var dx := int(k in [KEY_RIGHT, KEY_D]) - int(k in [KEY_LEFT, KEY_A])
	var dy := int(k in [KEY_DOWN, KEY_S]) - int(k in [KEY_UP, KEY_W])
	var ok := k in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE] and not echo
	if dx or dy or ok: keys_used = true
	if k == KEY_ESCAPE and not echo:
		if not prom.is_empty(): prom = []; sel = 0
		elif not res.is_empty(): _act("done")
		elif mode == "talk": _act("leave")
		elif mode == "rules": _act("back")
		else: _act("menu")
		return
	if k in [KEY_BACKSPACE, KEY_Z] and mode == "chess" and not echo: _act("undo"); return
	var board := res.is_empty() and prom.is_empty()
	if mode == "chess" and board:
		if dx or dy: hot = Chess.sq(clampi(Chess.file(hot) + dx, 0, 7), clampi(Chess.rank(hot) + dy, 0, 7))
		elif ok: _pick(hot)
		return
	if mode == "cards" and board:
		if dx and not dk.hand[0].is_empty(): play_i = posmod(dk.hand[0].find(csel) + dx, dk.hand[0].size()); csel = dk.hand[0][play_i]
		elif ok and csel >= 0: _card(csel)
		elif k in [KEY_Q, KEY_R, KEY_DOWN, KEY_S] and not echo: _act("beat" if dk.att == 0 else "take")
		return
	if (dx or dy) and not btn.is_empty(): foc = posmod(foc + (dy if dy else dx), btn.size()); Sfx.play("ui", -8.0)
	elif ok and foc < btn.size():
		if btn[foc][4]: _act(btn[foc][1])
		else: Sfx.play("deny", -8.0)

# ------------------------------------------------------------------ paint
func W(s: String, p: Vector2, sz: int, c := INKW, bold := false, al := 0) -> void:      # al 0 left, 1 middle, 2 right
	var f := f_bold if bold else f_reg
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var q := p - Vector2(w * al * 0.5, 0)
	fr.draw_string(f, q + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0, 0, 0, 0.7 * c.a))
	fr.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)

func nine(n: CanvasItem, tex: Texture2D, r: Rect2, c: float, k: float, col := Color.WHITE) -> void:
	var s := tex.get_size(); var cy := minf(c, s.y / 2.0 - 1.0)
	var xs := [0.0, c, s.x - c, s.x]; var ys := [0.0, cy, s.y - cy, s.y]
	var X := [r.position.x, r.position.x + c * k, r.end.x - c * k, r.end.x]; var Y := [r.position.y, r.position.y + cy * k, r.end.y - cy * k, r.end.y]
	for j in 3:
		for i in 3: n.draw_texture_rect_region(tex, Rect2(X[i], Y[j], X[i + 1] - X[i], Y[j + 1] - Y[j]), Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j]), col)

func man(n: CanvasItem, p: int, at: Vector2, s: float, col := Color.WHITE) -> void:
	n.draw_texture_rect_region(tx["pieces" + book().set], Rect2(at, Vector2(72, 72) * s), Rect2(((p & 7) - 1) * 72, 72 if p > 8 else 0, 72, 72), col)

func _glow(p: Vector2, r: float, a: float) -> void:
	var f := 0.86 + 0.09 * sin(t * 9.0 + p.x) + 0.05 * sin(t * 23.0 + p.y)
	for i in 5: bg.draw_circle(p, r * (0.3 + i * 0.18) * f, Color(1.0, 0.56, 0.18, a * 0.2 * f))

func _draw_bg() -> void:
	bg.draw_rect(Rect2(-2000, -2000, 6000, 6000), Color("0b0807"))
	if mode in ["talk", "rules"]:
		var z := 1.0 + 0.012 * sin(t * 0.25)
		var s := Vector2(1920, 724) * 1.66 * z
		bg.draw_texture_rect(tx.scene, Rect2(Vector2(960, 470) - s * Vector2(0.45, 0.5), s), false, Color(0.52, 0.48, 0.46))
		_glow(Vector2(960, 470) - s * Vector2(0.45 - 0.34, 0.5 - 0.31), 280.0, 0.30)
		bg.draw_rect(Rect2(-2000, -2000, 6000, 6000), Color(0.02, 0.01, 0.01, 0.42))
		return
	bg.draw_texture_rect(tx.table if mode == "chess" else tx.cloth, Rect2(0, 0, 1920, 1080), false)
	_glow(Vector2(74, 142) * K, 150.0, 0.34)
	if foe[0] != "master": bg.draw_texture_rect(tx[foe[0]], Rect2(808 * K, 90 * K, 56 * K, 56 * K), false)
	if mode != "chess": return
	# the board: what was moved, what may be moved, whose king is in danger
	for s in ([last_m & 127, (last_m >> 7) & 127] if last_m else []): bg.draw_rect(_sq_rect(s), Color(0.95, 0.68, 0.2, 0.30))
	if chk: bg.draw_rect(_sq_rect(chk), Color(0.85, 0.08, 0.06, 0.45 + 0.15 * sin(t * 6.0)))
	if sel: bg.draw_rect(_sq_rect(sel), Color(0.98, 0.78, 0.3, 0.42))
	var hv := _sq_at(ptr) if not keys_used else hot
	for m in moves:
		if (m & 127) != sel: continue
		var r := _sq_rect((m >> 7) & 127); var c := r.get_center()
		if (m >> 20) & 15: bg.draw_arc(c, 45, 0, TAU, 40, Color(0.80, 0.16, 0.10, 0.75), 6.0)
		else: bg.draw_circle(c, 15, Color(0.24, 0.13, 0.06, 0.65)); bg.draw_circle(c, 11, Color(0.93, 0.70, 0.32, 0.85))
	if hv and res.is_empty(): bg.draw_rect(_sq_rect(hv).grow(-3), Color(1.0, 0.86, 0.5, 0.75 if keys_used else 0.35), false, 4.0)
	var lift := []
	for r in 8:
		for f in 8:
			var s := Chess.sq(f, r); var p := bd[s]
			if p == 0: continue
			if drag and s == drag_from and bd[s] < 7: lift.append([p, ptr - Vector2(60, 72), 1.75]); continue
			var at := _sq_rect(s).position + Vector2(-5.5, -6)
			if slide.has(s):
				var k: float = smoothstep(0.0, 1.0, slide[s][1])
				lift.append([p, (_sq_rect(slide[s][0]).position + Vector2(-5.5, -6)).lerp(at, k) - Vector2(0, sin(k * PI) * 16.0), K]); continue
			man(bg, p, at, K)
	for q in lift: bg.draw_circle(q[1] + Vector2(60, 108), 30, Color(0, 0, 0, 0.25)); man(bg, q[0], q[1], q[2])
	for w in 2:
		var G: Array = gone[w].duplicate(); G.sort_custom(func(a, b): return (a & 7) > (b & 7))
		var y := (585.0 - 354.0 if w == 0 else 503.0 - 354.0) * K
		for i in G.size(): man(bg, G[i], Vector2(880 * K - 14 + i * minf(24.0, 380.0 / G.size()), y - 6), 0.5)

func _face(c: int, p: Vector2, s: float, up: float, lit := Color.WHITE) -> void:
	var q := absf(up * 2.0 - 1.0)
	var src := Rect2((c % 9) * 52, (c / 9) * 74, 52, 74) if up > 0.5 else Rect2(0, 296, 52, 74)
	var w := 52.0 * s * maxf(q, 0.04)
	pix.draw_rect(Rect2(p + Vector2(5 + (52.0 * s - w) / 2.0, 7), Vector2(w, 74 * s)), Color(0, 0, 0, 0.28))
	pix.draw_texture_rect_region(tx.cards, Rect2(p + Vector2((52.0 * s - w) / 2.0, 0), Vector2(w, 74.0 * s)), src, lit)

func _draw_pix() -> void:
	if mode != "cards" or dk == null: return
	var aim := _aim()
	var L: Array = aim.keys()
	L.sort_custom(func(a, b): return aim[a][3] < aim[b][3])
	var mt := my_turn()
	for c in L:
		var a: Array = cpos[c]
		var mine: bool = c in dk.hand[0]
		var ok: bool = mine and mt and fits(c)
		if c == dk.tcard and not dk.deck.is_empty():      # the trump lies crosswise under the pile
			pix.draw_set_transform(a[0] + Vector2(150, 20), PI / 2.0); _face(c, Vector2.ZERO, 1.9, 1.0); pix.draw_set_transform(Vector2.ZERO); continue
		_face(c, a[0], a[1], a[2], Color.WHITE if not mine or ok or not mt else Color(0.62, 0.58, 0.55))
		if ok: pix.draw_rect(Rect2(a[0] - Vector2(2, 2), Vector2(52, 74) * a[1] + Vector2(4, 4)), Color(1.0, 0.78, 0.36, 0.55 + 0.3 * sin(t * 4.0)) if c != csel else Color(1.0, 0.9, 0.6), false, 4.0)
	if dk.deck.is_empty(): pix.draw_texture_rect_region(tx.cards, Rect2(386, 420, 63, 63), Rect2(52 + dk.trump * 30 + 3, 303, 23, 23), Color(1, 1, 1, 0.75))

func _draw_fr() -> void:
	match mode:
		"talk": _paint_talk()
		"rules": _paint_rules()
		"chess", "cards": _paint_side()
	if not prom.is_empty():
		fr.draw_rect(Rect2(-2000, -2000, 6000, 6000), Color(0, 0, 0, 0.55)); nine(fr, tx.frame, Rect2(530, 330, 868, 330), 24, 1.6); W("Your pawn becomes...", Vector2(964, 400), 32, GOLD, true, 1)
	if not res.is_empty(): _paint_res()
	for i in btn.size(): _paint_btn(btn[i], i == foc)
	if note_t > 0.0 and mode != "talk":
		var a := minf(1.0, note_t); var w := f_reg.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		fr.draw_rect(Rect2(771 - w / 2.0 - 22, 28, w + 44, 46), Color(0.04, 0.03, 0.03, 0.9 * a)); W(note, Vector2(771, 60), 24, Color(INKW, a), false, 1)
	for q in sparks: fr.draw_rect(Rect2(q[0].round(), Vector2(8, 8)), Color(q[3], minf(1.0, q[2] * 2.0)))
	if fade < 1.0: fr.draw_rect(Rect2(-2000, -2000, 6000, 6000), Color(0, 0, 0, 1.0 - fade))

func _paint_btn(b: Array, on: bool) -> void:
	var r: Rect2 = b[0]
	var c := INKW if b[4] else Color("6c6158")
	match b[3]:
		"list":
			nine(fr, tx.b_on if on and b[4] else tx.b_off, r, 12, 1.5)
			fr.draw_colored_polygon(PackedVector2Array([r.position + Vector2(28, 21), r.position + Vector2(44, 31), r.position + Vector2(28, 41)]), GOLD if on and b[4] else Color("6c6158"))
			W(b[2], r.position + Vector2(66, 41), 27, c)
		"level":
			var i := int(b[1].substr(2)); var cur := i == level
			nine(fr, tx.b_on if cur else tx.b_off, r, 12, 1.4, Color.WHITE if cur or not on else Color(1.7, 1.5, 1.3))
			var ic: Texture2D = tx[["i_crown0", "i_crown0", "i_crown2", "i_lv4", "i_lv5"][i]]
			fr.draw_texture_rect(ic, Rect2(r.position + Vector2(20, 28) - ic.get_size() * Vector2(0, 0.62), ic.get_size() * 1.24), false)
			W(b[2], r.position + Vector2(78, 38), 26, c); W(str(STAKES[kind][i]), r.position + Vector2(r.size.x - 56, 37), 22, GOLD if cur else DIM, false, 2); fr.draw_texture_rect(tx.i_coin, Rect2(r.end.x - 48, r.position.y + 15, 27, 26), false)
		"set":
			nine(fr, tx.b_on if on and b[4] else tx.b_off, r, 12, 1.4); man(fr, 6, r.position + Vector2(8, 2), 0.72); man(fr, 14, r.position + Vector2(48, 2), 0.72); W(b[2], r.position + Vector2(104, 37), 23, c)
		"grey":
			nine(fr, tx.b_on if on and b[4] else (tx.b_grey if b[4] else tx.b_dim), r, 12, 1.6); W(b[2], r.position + Vector2(r.size.x / 2.0, 42), 27, c, false, 1)
		_:
			nine(fr, tx.b_on if on else tx.b_grey, r, 12, 1.6); man(fr, int(b[3].substr(3)), r.position + Vector2(28, 30), 1.86)

func _paint_talk() -> void:
	var solo := kind == "keeper" or not tour.is_empty()
	var P := Rect2(420, 130, 960, 760) if solo else Rect2(420, 130, 960, 650)
	nine(fr, tx.frame, P, 24, 1.8)
	nine(fr, tx.frame, Rect2(452, 164, 222, 222), 24, 0.8)
	fr.draw_texture_rect(tx[foe[0]], Rect2(462, 174, 202, 202), false)
	W(foe[1], Vector2(700, 212), 34, GOLD, true)
	var L := _lines()
	for i in 3: W(L[i], Vector2(700, 268 + i * 44.0), 27)
	fr.draw_texture_rect(tx.i_coin, Rect2(474, 412, 42, 40), false); W(str(Game.gold), Vector2(528, 443), 30, GOLD, true)
	fr.draw_texture_rect(tx.i_banner, Rect2(476, 470, 36, 42), false); W(str(int(book().fame)), Vector2(528, 501), 30, INKW, true)
	W(rank_name(), Vector2(474, 546), 20, DIM)
	W(inn.name, Vector2(960, 92), 40, GOLD, true, 1)
	if note_t > 0.0 or kind == "keeper" and note != "":
		var y := P.end.y + 18; var ls := _wrap(note, 1040, 25); nine(fr, tx.frame, Rect2(360, y, 1080, 44 + ls.size() * 36), 24, 1.1)
		for i in ls.size(): W(ls[i], Vector2(900, y + 46 + i * 36), 25, INKW, false, 1)
	if solo: return
	nine(fr, tx.frame, Rect2(1404, 100, 476, 450), 24, 1.6); W("Your opponent", Vector2(1642, 162), 32, GOLD, false, 1); fr.draw_line(Vector2(1440, 184), Vector2(1844, 184), Color("5a3820"), 2.0)
	nine(fr, tx.frame, Rect2(1404, 574, 476, 420), 24, 1.6); W("Rewards", Vector2(1642, 636), 32, GOLD, false, 1); fr.draw_line(Vector2(1440, 658), Vector2(1844, 658), Color("5a3820"), 2.0)
	fr.draw_texture_rect(tx.i_coin, Rect2(1442, 678, 42, 40), false); W("Coins won", Vector2(1506, 708), 26); W(str(int(book().won)), Vector2(1840, 708), 26, GOLD, false, 2)
	fr.draw_texture_rect(tx.i_banner, Rect2(1444, 728, 38, 44), false); W("Renown", Vector2(1506, 760), 26); W("+%d a win" % FAME[level], Vector2(1840, 760), 26, GOLD, false, 2)
	if kind == "chess":
		man(fr, 1, Vector2(1436, 768), 0.78); W("Unique pieces", Vector2(1506, 812), 26); W("%d / 4" % book().sets.size(), Vector2(1840, 812), 26, GOLD, false, 2)
		fr.draw_texture_rect(tx.i_laurel, Rect2(1438, 914, 56, 45), false); W("Tournaments won", Vector2(1506, 946), 26); W(str(int(book().cups)), Vector2(1840, 946), 26, GOLD, false, 2)
		var nx: String = {2: "_blood", 3: "_jade", 4: "_frost"}.get(level, "")
		if nx != "" and nx not in book().sets: W("To win here: %s" % SETS[nx], Vector2(1642, 1030), 23, GOLD, false, 1)
	else:
		fr.draw_texture_rect_region(tx.cards, Rect2(1446, 786, 34, 48), Rect2(8 * 52, 2 * 74, 52, 74)); W("Games won", Vector2(1506, 820), 26); W(str(int(book().cards)), Vector2(1840, 820), 26, GOLD, false, 2)

func _wrap(s: String, w: float, sz: int) -> Array:
	var o := []; var l := ""
	for q in s.split(" "):
		if f_reg.get_string_size(l + " " + q, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w and l != "": o.append(l); l = q
		else: l = q if l == "" else l + " " + q
	o.append(l)
	return o

const RULES := {"chess": ["Chess", ["You always play the pale men and move first. Click a man and then a square, or drag him there.", "Checkmate wins. Your king may never stay under attack.", "Castling: move the king two squares towards a rook that has not moved, if the way is clear and safe.", "A pawn that has just gone two squares can be taken as if it had gone one - but only at once.", "A pawn that reaches the far edge becomes a queen, a rook, a bishop or a knight.", "Nobody wins: no move left without check, the same position three times, fifty moves with nothing taken.", "Each side has fifteen minutes of sand. Three moves may be taken back, except in a tournament.", "Keys: arrows and E, Backspace takes back, Esc for the menu."]],
	"cards": ["Durak", ["Six cards each from a pack of thirty-six, sixes to aces. The card under the pile names the trumps.", "The attacker lays a card. The defender beats it with a higher one of the same suit, or with any trump.", "The attacker may add cards of any rank already lying on the table - six in all at the most.", "Everything beaten? The cards go to the heap and the defender attacks next.", "Cannot, or will not? He takes them all, and is attacked again.", "After each attack both draw back up to six, the attacker first.", "When the pile is gone, whoever is left with cards in his hand is the durak: the fool. The fool pays.", "Keys: left and right and E to play, Q for 'enough' or 'take', Esc for the menu."]]}
func _paint_rules() -> void:
	nine(fr, tx.frame, Rect2(300, 70, 1320, 950), 24, 1.9)
	var R: Array = RULES[kind]
	W(R[0], Vector2(960, 150), 42, GOLD, true, 1)
	var y := 218.0
	for p in R[1]:
		fr.draw_colored_polygon(PackedVector2Array([Vector2(372, y - 16), Vector2(384, y - 8), Vector2(372, y)]), GOLD)
		for l in _wrap(p, 1120, 25): W(l, Vector2(404, y), 25); y += 36
		y += 16

func _side(x: float, y: float) -> Vector2: return Vector2((x - 8) * K, (y - 354) * K)
func _paint_side() -> void:
	W("The Game" if tour.is_empty() else "Tournament  ·  round %d" % mini(3, int(tour.round) + 1), _side(979, 414), 32, GOLD, false, 1)
	var hz := 23 if foe[1].length() < 16 else 20
	W(foe[1], _side(886, 467), hz); W("(%s)" % LEVELS[level], _side(886, 489), 21, DIM)
	W("You", _side(886, 566), 25)
	var mine: bool = (core.side == 0 and not busy) if mode == "chess" else my_turn()
	fr.draw_texture_rect(tx.i_turn, Rect2(_side(828, 506), Vector2(53, 43)), false)
	fr.draw_rect(Rect2(_side(814, 542 if mine else 442), Vector2(59, 59) * K), Color(1.0, 0.76, 0.34, 0.6 + 0.3 * sin(t * 4.0)), false, 4.0)
	if mode == "chess":
		for i in 2:
			var c: float = clock[1 - i]
			W("%d:%02d" % [int(c) / 60, int(c) % 60], _side(1134, [482, 568][i]), 32, GOLD if c > 60.0 or int(t * 2.0) % 2 else Color("e0402c"), false, 2)
		var n := ceili(san.size() / 2.0); var from := maxi(0, n - 5)
		for i in range(from, n):
			var y := 652.0 + (i - from) * 27.0
			W("%d." % (i + 1), _side(835, y), 24, DIM); W(san[i * 2], _side(872, y), 24)
			if i * 2 + 1 < san.size(): W(san[i * 2 + 1], _side(968, y), 24)
		if busy and res.is_empty(): W("thinking" + ".".repeat(1 + int(t * 3.0) % 3), _side(1040, 652), 20, DIM)
	else:
		for i in 2: W(str(dk.hand[1 - i].size()), _side(1134, [482, 568][i]), 32, GOLD, false, 2); fr.draw_texture_rect_region(tx.cards, Rect2(_side(1078, [458, 544][i]), Vector2(37, 52)), Rect2(0, 296, 52, 74))
		for i in log_l.size(): 
			var L := _wrap(log_l[i], 480, 21); W(L[0], _side(833, 652 + i * 27.0), 21, INKW if i == log_l.size() - 1 else DIM)
		if not dk.deck.is_empty(): W(str(dk.deck.size()), Vector2(424, 640), 26, INKW, true, 1)
		var hint := ""
		if my_turn(): hint = ("Your attack" if dk.table.is_empty() else ("Add cards, or let him have them" if dk.taking else "Add a card of the same rank, or say enough")) if dk.att == 0 else "Beat it, or take"
		if hint != "": W(hint, Vector2(771, 684), 24, Color(GOLD, 0.7 + 0.3 * sin(t * 3.0)), false, 1)

func _paint_res() -> void:
	var a := minf(1.0, res_t * 3.0)
	fr.draw_rect(Rect2(-2000, -2000, 6000, 6000), Color(0, 0, 0, 0.6 * a))
	nine(fr, tx.frame, Rect2(560, 240, 800, 620), 24, 1.9)
	W("Draw" if res.draw else ("Victory" if res.won else "Defeat"), Vector2(960, 344), 66, GOLD if res.won else (INKW if res.draw else Color("c94a38")), true, 1)
	W(res.why, Vector2(960, 404), 27, INKW, false, 1)
	fr.draw_line(Vector2(680, 436), Vector2(1240, 436), Color("5a3820"), 2.0)
	var y := 500.0
	for g in res.gain:
		if String(g[0]).begins_with("set"):
			var s := String(g[0]).substr(3)
			for i in 2: fr.draw_texture_rect_region(tx["pieces" + s], Rect2(700 + i * 34, y - 44, 62, 62), Rect2(360, i * 72, 72, 72))
			W(g[1], Vector2(810, y), 27, GOLD)
		else: fr.draw_texture_rect(tx[g[0]], Rect2(724, y - 34, 46, 44), false); W(g[1], Vector2(810, y), 27)
		y += 60
