extends Node
## every state asks for its own animation: force each one and look at what is chosen
var main: Node
var t := 0.0
var ok := {}
var P := Vector2.ZERO
func _ready() -> void: process_priority = -10
func chk(v, want: String, vals: Dictionary) -> void:
	for q in ["startle_t", "hurt_t", "greet_t", "bubble_t", "talk_t", "fear", "door_t", "par_t", "win_t", "show_t", "rise_t", "dodge_t", "block_t"]:
		if v.get(q) != null: v.set(q, 0.0)
	v.hp = v.mhp; v.dead = false; v.velocity = Vector2.ZERO; v.t += 5.0; v.an = "idle"; v.an_t = 5.0
	if v.get("blow_t") != null: v.blow_t = 9.0; v.state = "patrol"
	for q in vals: v.set(q, vals[q])
	v._cast_pick()
	ok[want] = v.an == want
	if v.an != want: print("WRONG ", v.cast_n, " wanted ", want, " got ", v.an)
	v.dead = false
func _process(dt: float) -> void:
	t += dt
	if t < 2.0: return
	Game.tod = 0.45
	P = main.villages["town"].c
	var f = preload("res://scripts/villager.gd").new(); f.setup({"role": "idler", "zone": "town"}, P, P); main.ents.add_child(f); f._mk_cast()
	var o = preload("res://scripts/villager.gd").new(); o.setup({"role": "idler", "zone": "snow", "old": true}, P, P); main.ents.add_child(o); o._mk_cast()
	var m = preload("res://scripts/villager.gd").new(); m.setup({"role": "monk", "zone": "snow"}, P, P); main.ents.add_child(m); m._mk_cast()
	chk(f, "limp", {"hp": 5.0, "velocity": Vector2(16, 0)}); chk(f, "argue", {"bubble": "Help!", "bubble_t": 1.0}); chk(f, "listen", {"talk_t": 1.0})
	chk(f, "hurt", {"hurt_t": 0.2}); chk(f, "point", {"bubble": "Watch the tree line - something moved.", "bubble_t": 1.0}); chk(f, "open", {"door_t": 0.3}); chk(f, "die", {"dead": true})
	chk(o, "bow", {"greet_t": 0.5})
	chk(f, "laugh", {"bubble": "Warmer than the King's purse.", "bubble_t": 1.0})
	m.seed_v = 0.0; chk(m, "pray", {"t": 13.0})
	Game.tod = 0.75; f.plaza = f.global_position + Vector2(30, 0); f.seed_v = 0.0
	f.cast_h = 0; chk(f, "cheer", {"t": 42.0}); f.cast_h = 1; chk(f, "clap", {"t": 42.0}); f.cast_h = 2; chk(f, "play", {"t": 42.0}); chk(f, "sit", {"t": 50.0}); f.cast_h = 3; chk(f, "warm", {"t": 50.0}); chk(f, "drink", {"t": 53.0})
	var k = preload("res://scripts/knight.gd").new(); k.setup_knight("snow", 2, P, 1); main.ents.add_child(k); k._mk_cast(); k.seed_v = 0.0
	chk(k, "rise", {"rise_t": 0.5}); chk(k, "dodge", {"dodge_t": 0.3}); chk(k, "parry", {"par_t": 0.5}); chk(k, "kneel", {"win_t": 1.0, "win_an": "kneel"}); chk(k, "point", {"show_t": 0.5, "show_an": "point"}); chk(k, "drink", {"show_t": 0.5, "show_an": "drink"})
	chk(k, "limp", {"hp": 10.0, "velocity": Vector2(20, 0)}); chk(k, "salute", {"greet_t": 0.5}); chk(k, "die", {"dead": true}); Game.tod = 0.95; k.cast_h = 4; chk(k, "sit", {"t": 14.0}); chk(k, "warm", {"t": 21.0})
	print("FORCED ", ok.size(), " wrong ", ok.values().count(false))
	get_tree().quit()
