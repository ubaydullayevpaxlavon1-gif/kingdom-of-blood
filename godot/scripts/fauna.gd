extends Node2D
## The gentle side of the far isles: strange animals that graze, play and take fright, birds that peck about in little
## companies and burst into the air, skeins passing over. Move slowly and most of them will let Kael stroke them.
## Everything met, gentle or not, is written into the bestiary (Inventory > Tips).
static var WHO: Dictionary = {"hrim": [["foxfire", "mammoth"], ["ptarmigan"]], "skarn": [["emberling", "ashtortoise"], ["emberraven"]], "verd": [["capybara", "leaffawn"], ["macaw", "toucan"]],
	"aval": [["cloudsheep", "wolpert"], ["peacock", "goldfinch"]], "coral": [["cococrab", "sealpup"], ["flamingo", "cockatoo"]], "grave": [["lampsnail", "ghostcat"], ["gravecrow", "soulowl"]]}
## speed at a walk, at a run, how near a hurried stranger may come, body height
const HOW := {"foxfire": [34, 150, 74, 20], "mammoth": [20, 70, 40, 26], "emberling": [38, 170, 70, 14], "ashtortoise": [8, 14, 0, 24], "capybara": [18, 90, 34, 20], "leaffawn": [28, 180, 100, 34], "cloudsheep": [18, 96, 52, 22],
	"wolpert": [32, 190, 90, 20], "cococrab": [26, 110, 56, 14], "sealpup": [16, 60, 40, 20], "lampsnail": [5, 6, 0, 22], "ghostcat": [30, 130, 58, 18]}
const FLOCK := {"ptarmigan": 5, "emberraven": 4, "macaw": 3, "toucan": 2, "peacock": 1, "goldfinch": 8, "flamingo": 6, "cockatoo": 4, "gravecrow": 6, "soulowl": 1}
static func _static_init() -> void: WHO.merge(preload("res://scripts/wilds.gd").col("who"))
const TXT := {
	"rimehorn": ["Rimehorn", "Its horns are ice that never melts. It lowers them, and the ground behind it freezes into spikes."], "stalker": ["Glass Stalker", "Hold it to the light and you could read through it. It strikes twice, always twice."], "frostowl": ["Frost Owl", "It loses feathers on purpose. Each one is cold enough to cut."], "yeti": ["The Old Hunger", "The court of Hrimfell fed it once a year. It has been a long time since the last feast."],
	"magmacrab": ["Slag Crab", "It carries a small volcano and is proud of it."], "cinderhound": ["Cinder Hound", "Two heads, one fire. They take turns being angry."], "sootwing": ["Sootwing", "What falls from its wings is still burning."], "kilnwyrm": ["Kiln Wyrm", "The smiths of Skarn did not build their first furnace. They found it asleep."],
	"mantis": ["Thorn Mantis", "It leaps over its prey, so that the last thing seen is the jungle."], "mawblossom": ["Maw Blossom", "Smells of honey from a distance. Only from a distance."], "gulper": ["Gulper", "Its tongue is longer than it is, and faster than you are."], "coil": ["Emerald Coil", "It draws a circle round what it loves. The circle gets smaller."],
	"griffin": ["Gilded Griffin", "When it leaves the ground, do not look up. Look at the shadow, and run."], "sunhart": ["Sunhart", "Dawn hangs in its antlers. It gives a little of it back with every charge."], "scarab": ["Gold Scarab", "The richest thing on Avalorn, and it rolls."], "chimera": ["The Threefold Beast", "The lion wants to burn you, the serpent to poison you. Nobody knows what the goat wants."],
	"boxer": ["Reef Boxer", "Its fists boil the water. On land they only break bone."], "medusa": ["Drift Medusa", "Forgot to stop floating when the tide went out."], "wreckback": ["Wreckback", "It moved into a sunken ship and kept the cannon."], "angler": ["The Lantern Below", "Sailors follow lights. It learned that long ago, and grew legs."],
	"carrion": ["Carrion Stilt", "Three pecks to ask, a fourth to answer."], "bonepede": ["Bonepede", "Made of whoever was nearest. It comes up from below."], "shroudmoth": ["Shroud Moth", "The dust on its wings is not dust."], "gravebeast": ["The Walking Graveyard", "Somebody buried a village on its back while it slept."],
	"foxfire": ["Foxfire", "The northern lights begin at the tip of its tail."], "mammoth": ["Mammoth Calf", "The last herd on Hrimfell never grew any bigger. It throws snow at people it likes."], "emberling": ["Emberling", "Opens its fiery frill when pleased. And when afraid. And when it forgets."], "ashtortoise": ["Ash Tortoise", "Four hundred years old. Erupts a little when stroked."],
	"capybara": ["Garland Capybara", "Friend to everyone, chair to ducklings."], "leaffawn": ["Leaf Fawn", "Its antlers flower in spring and drop their leaves in autumn."], "cloudsheep": ["Cloud Sheep", "Must be shorn before the wind gets up."], "wolpert": ["Wolpertinger", "A hare with wings and antlers. The shepherds swear it is ordinary."],
	"cococrab": ["Coco Crab", "Has carried the same coconut since it was small. Will not explain."], "sealpup": ["Juggler Seal", "A pirate lost a ball. It has never been bored since."], "lampsnail": ["Lantern Snail", "It walks the graves at night and leaves a light at each."], "ghostcat": ["Ghost Cat", "It died nine times and stayed for the company."],
	"ptarmigan": ["Snow Ptarmigan", "You see it only when the snow moves."], "emberraven": ["Ember Raven", "Its tail feathers glow like coals."], "macaw": ["Crimson Macaw", "Knows one word, in the language of the people the jungle ate."], "toucan": ["Night Toucan", "Mostly beak."],
	"peacock": ["Sun Peacock", "The kings of Avalorn were jealous of it."], "goldfinch": ["Goldfinch", "Where they gather there is no danger near."], "flamingo": ["Rose Flamingo", "One hundred eyes, two hundred legs, half of them tucked away."], "cockatoo": ["Pearl Cockatoo", "Lifts its crest at anything shiny."],
	"gravecrow": ["Grave Crow", "They hold a funeral for each of their own."], "soulowl": ["Soul Owl", "It counts the dead, and does not like the sum."]}

class Critter extends Node2D:
	var F: Node2D
	var k := ""
	var S: Dictionary
	var bird := false
	var st := "idle"            # idle, act, walk, flee, fly, pass, follow
	var tt := 0.0
	var t := randf() * 9.0
	var fa := randf() * TAU
	var to := Vector2.ZERO
	var z := 0.0
	var a := 0.0
	var wk := 0.0
	var pet_cd := 0.0
	var fol := 0.0
	var glow: Node2D
	var B
	func _ready() -> void:
		B = load("res://scripts/beast.gd")
		S = B.info(k)
		if int(S.g) == 1:
			if B.glow_mat == null:
				B.glow_mat = CanvasItemMaterial.new()
				B.glow_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			glow = Node2D.new()
			glow.material = B.glow_mat
			glow.draw.connect(func(): _put(glow, B.art(k, true)))
			add_child(glow)
		if k in ["lampsnail", "emberling", "ashtortoise"]:
			var l := Game.light(Color(1.0, 0.8, 0.45) if k == "lampsnail" else Color(1.0, 0.5, 0.2), 0.7, 0.5)
			l.position = Vector2(0, -10)
			add_child(l)
	func _process(dt: float) -> void:
		t += dt; tt -= dt
		pet_cd = maxf(0.0, pet_cd - dt); fol = maxf(0.0, fol - dt)
		a = minf(1.0, a + dt * 2.0)
		var pl: Node2D = F.main.player
		var d: Vector2 = global_position - pl.global_position
		var v := Vector2.ZERO
		if bird: v = _bird(dt, pl, d)
		else: v = _beast(dt, pl, d)
		if v.length() > 1.0:
			var np := global_position + v * dt
			if st in ["fly", "pass"] or F.dry(np): global_position = np
			else: to = Vector2.ZERO; tt = 0.0; fa += PI * 0.6
			fa = lerp_angle(fa, v.angle(), minf(1.0, dt * 8.0))
			wk += v.length() * dt
		queue_redraw()
		if glow: glow.queue_redraw()
	func _beast(dt: float, pl: Node2D, d: Vector2) -> Vector2:
		var H: Array = HOW[k]
		var fast: float = pl.velocity.length()
		if st != "flee" and float(H[2]) > 0.0 and fol <= 0.0 and d.length() < float(H[2]) and fast > 62.0:
			st = "flee"; tt = randf_range(1.4, 2.6)
			if k in ["foxfire", "ghostcat", "sealpup", "wolpert"]: Sfx.play("purr")
		match st:
			"flee":
				if tt <= 0.0: st = "idle"; tt = randf_range(0.5, 1.5)
				return d.normalized().rotated(sin(t * 2.0) * 0.4) * float(H[1])
			"act":
				if tt <= 0.0: st = "idle"; tt = randf_range(1.0, 3.0)
			"walk":
				if tt <= 0.0 or global_position.distance_to(to) < 6.0: st = "idle"; tt = randf_range(1.0, 4.0)
				return (to - global_position).normalized() * float(H[0])
			_:
				if fol > 0.0:
					if d.length() > 40.0: return -d.normalized() * minf(float(H[1]), 20.0 + d.length())
					fa = lerp_angle(fa, (-d).angle(), dt * 3.0)
				if tt <= 0.0:
					if randf() < 0.45: st = "act"; tt = 1.05 * (1 + randi() % 2)
					else: st = "walk"; tt = 5.0; to = global_position + Vector2.from_angle(randf() * TAU) * randf_range(30.0, 110.0)
		return Vector2.ZERO
	func _bird(dt: float, pl: Node2D, d: Vector2) -> Vector2:
		if st == "pass":
			return Vector2.from_angle(fa) * 125.0
		if st == "fly":
			z = minf(130.0, z + dt * (70.0 if tt > 0.0 else 40.0))
			fa += sin(t * 0.7) * dt * 0.5
			return Vector2.from_angle(fa) * 175.0
		var scare := 58.0 if pl.velocity.length() < 62.0 else 96.0
		if d.length() < scare:
			F.scatter(self, d)
			return Vector2.ZERO
		match st:
			"walk":
				if tt <= 0.0: st = "idle"; tt = randf_range(0.4, 2.0)
				return (to - global_position).limit_length(16.0) if global_position.distance_to(to) > 3.0 else Vector2.ZERO
			"act":
				if tt <= 0.0: st = "idle"; tt = randf_range(0.5, 2.5)
			_:
				if tt <= 0.0:
					if randf() < 0.6: st = "act"; tt = 0.95 if k != "peacock" else 1.6
					else: st = "walk"; tt = 1.6; to = global_position + Vector2.from_angle(randf() * TAU) * randf_range(8.0, 26.0)
		return Vector2.ZERO
	func _frame() -> Array:
		if st in ["fly", "pass"]: return ["fly", int(t * (13.0 if k in ["goldfinch", "ptarmigan"] else 10.0)) % 8]
		if st == "act": return ["act", int(fmod(t, 1.05 if k != "peacock" else 1.6) / (0.131 if k != "peacock" else 0.2)) % 8]
		if st == "flee" or st == "walk" or (fol > 0.0 and wk != 0.0 and st == "idle" and global_position.distance_to(F.main.player.global_position) > 42.0): return ["move", int(wk * 0.32 if k != "lampsnail" else t * 4.0) % 8]
		return ["idle", int(t * 6.0) % 6]
	func _put(n: Node2D, tx: Texture2D) -> void:
		var f := _frame()
		var c: Array = B.cell(S, f[0], f[1], fa)
		var w := float(S.fw)
		var x := -float(S.ox) if not c[1] else -(w - float(S.ox))
		var r := Rect2(x, -float(S.oy) - roundf(z), -w if c[1] else w, float(S.fh))
		n.draw_texture_rect_region(tx, r, c[0], Color(1, 1, 1, a * (1.0 - clampf((z - 90.0) / 40.0, 0.0, 1.0) * float(st == "fly"))))
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.42))
		Puppet.disc(self, Vector2.ZERO, float(S.fw) * (0.17 if not bird else 0.11) + 1.5, Color(0, 0, 0, 0.26 * a * (1.0 - clampf(z / 200.0, 0.0, 0.7))))
		draw_set_transform(Vector2.ZERO)
		_put(self, B.art(k))

var main: Node
var isles: Node2D
var all: Array = []
var tick := 0.0
var pass_t := 9.0

static func total() -> int:
	return TXT.size()

## First meeting: a page in the bestiary, and something for the explorer.
static func met(k: String, m: Node) -> void:
	var q: Dictionary = Game.flags.get("fauna", {})
	if q.has(k) or not TXT.has(k):
		return
	q[k] = 1
	Game.flags["fauna"] = q
	m.hud.hint("fauna_" + k, TXT[k][0].to_upper(), TXT[k][1])
	m.hud.toast("NEW CREATURE · %s   %d OF %d" % [TXT[k][0].to_upper(), q.size(), TXT.size()])
	Game.gold += 150
	if q.size() == TXT.size():
		m.hud.big_text("THE BESTIARY IS COMPLETE", "Every creature of the far isles, by name", Color("f0d890"), 4.5, "felled")
		Game.gold += 10000
		Game.add_item("crystal", 3)

func dry(p: Vector2) -> bool:
	return isles.sea.dry(p)

func _put_in(k: String, p: Vector2, bird: bool) -> Critter:
	var c := Critter.new()
	c.F = self; c.k = k; c.bird = bird
	c.position = p
	c.tt = randf_range(0.3, 3.0)
	main.ents.add_child(c)
	all.append(c)
	return c

func _process(dt: float) -> void:
	var z: String = main.zone
	var on: bool = WHO.has(z) and main.mine == null and main.inside == null
	var P: Vector2 = main.player.global_position
	for c in all:
		var gone: bool = not is_instance_valid(c) or not on or c.global_position.distance_to(P) > 900.0 or (c.st == "fly" and c.z >= 129.0)
		if gone and is_instance_valid(c): c.queue_free()
		if is_instance_valid(c) and not gone and c.a > 0.9 and c.global_position.distance_to(P) < 150.0: met(c.k, main)
	all = all.filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion())
	if not on:
		return
	tick -= dt
	pass_t -= dt
	if tick <= 0.0:
		tick = 0.8
		var beasts := all.filter(func(c): return not c.bird).size()
		var birds := all.filter(func(c): return c.bird and c.st != "pass").size()
		var q := P + Vector2.from_angle(randf() * TAU) * Vector2(randf_range(330.0, 560.0), randf_range(260.0, 480.0))
		if dry(q) and _calm(q):
			if beasts < 6 and randf() < 0.75:
				var k: String = WHO[z][0][randi() % WHO[z][0].size()]
				for i in {"cloudsheep": 4, "mammoth": 2, "capybara": 3, "wolpert": 2, "cococrab": 2}.get(k, 1):
					var w := q + Vector2(randf_range(-46, 46), randf_range(-34, 34)) * float(i > 0)
					if dry(w): _put_in(k, w, false)
			elif birds < 9:
				var k: String = WHO[z][1][randi() % WHO[z][1].size()]
				for i in FLOCK[k]:
					var w := q + Vector2(randf_range(-50, 50), randf_range(-34, 34)) * float(i > 0)
					if dry(w): _put_in(k, w, true)
	if pass_t <= 0.0:
		pass_t = randf_range(16.0, 34.0)
		var k: String = WHO[z][1][randi() % WHO[z][1].size()]
		if k in ["peacock", "toucan"]: k = {"peacock": "goldfinch", "toucan": "macaw"}[k]
		var h := randf() * TAU
		var o := P - Vector2.from_angle(h) * 640.0 + Vector2.from_angle(h).orthogonal() * randf_range(-140.0, 140.0)
		for i in 5 + randi() % 4:
			var c := _put_in(k, o - Vector2.from_angle(h) * absf(i - 3) * 26.0 + Vector2.from_angle(h).orthogonal() * (i - 3) * 24.0, true)
			c.st = "pass"; c.fa = h; c.z = 60.0 + randf() * 8.0; c.z_index = 20
		if randf() < 0.7: Sfx.play("chirp" if z != "grave" else "beast_screech")

## Nothing gentle grazes beside a camp of killers.
func _calm(p: Vector2) -> bool:
	for e in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p) < 130.0: return false
	return true

## One takes fright, the whole company is up.
func scatter(who: Critter, d: Vector2) -> void:
	Sfx.play("flutter")
	for c in all:
		if c.bird and c.k == who.k and c.st != "fly" and c.st != "pass" and c.global_position.distance_to(who.global_position) < 150.0:
			c.st = "fly"; c.tt = 0.9; c.z = -14.0; c.z_index = 20
			c.fa = d.angle() + randf_range(-0.7, 0.7)
	if randf() < 0.6: Sfx.play("chirp")

func near() -> Critter:
	var best: Critter = null
	var bd := 28.0
	for c in all:
		if is_instance_valid(c) and not c.bird and c.st != "flee" and c.pet_cd <= 0.0:
			var d: float = c.global_position.distance_to(main.player.global_position)
			if d < bd: bd = d; best = c
	return best

func prompt() -> void:
	var c := near()
	if c: main.hud.prompt("Stroke the " + TXT[c.k][0], c.global_position + Vector2(0, -float(HOW[c.k][3]) - 12.0))

func interact() -> bool:
	var c := near()
	if c == null or main.player.riding:
		return false
	c.st = "act"; c.tt = 2.1; c.t = 0.0; c.pet_cd = 40.0; c.fol = 26.0
	Sfx.play("purr")
	for i in 7:
		main._part(c.global_position + Vector2(randf_range(-9, 9), -randf_range(10, 22)), Vector2(randf_range(-9, 9), randf_range(-34, -16)), randf_range(0.7, 1.3), Color(1.0, 0.45, 0.55, 0.95), 2, -4.0)
	Game.hp = minf(Game.mhp, Game.hp + Game.mhp * 0.15)
	var q: Dictionary = Game.flags.get("petted", {})
	if not q.has(c.k):
		q[c.k] = 1
		Game.flags["petted"] = q
		Game.gold += 250
		main.popup(c.global_position + Vector2(0, -34), "A FRIEND · +250", false, Color(1.0, 0.8, 0.85))
	else:
		main.popup(c.global_position + Vector2(0, -34), "+15% HP", false, Color(0.7, 1.0, 0.75))
	return true
