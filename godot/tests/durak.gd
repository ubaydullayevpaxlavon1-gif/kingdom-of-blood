extends Node
var main
func _ready() -> void:
	var D = preload("res://scripts/durak_core.gd")
	for pr in [[4, 0], [4, 2], [4, 3], [2, 0], [4, 4]]:
		var w := [0, 0, 0]
		for g in 300:
			var d = D.new(); d.deal(); var steps := 0
			while not d.over and steps < 2000:
				steps += 1
				if d.open() >= 0 and not d.taking:
					var c: int = d.ai_answer(pr[1 - d.att])
					if c < 0: d.taking = true
					else: assert(d.beats(d.table[d.open()][0], c)); d.answer(c)
				else:
					var c: int = d.ai_attack(pr[d.att])
					if c < 0 and not d.table.is_empty(): d.finish()
					else: assert(d.can_attack(c)); d.attack(c)
				var n: int = d.deck.size() + d.out.size() + d.hand[0].size() + d.hand[1].size()
				for q in d.table: n += 1 + int(q[1] >= 0)
				assert(n == 36, "cards lost")
				if d.table.is_empty(): d.ended()
			if steps >= 2000: print("ENDLESS")
			w[2 if d.fool < 0 else d.fool] += 1
		print("DURAK ", pr, " fool: first ", w[0], " second ", w[1], " none ", w[2])
	get_tree().quit()
