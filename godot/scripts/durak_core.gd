extends RefCounted
## Durak for two: thirty-six cards, a trump, and whoever is left holding cards is the fool.
## A card is suit * 9 + rank (0 = six ... 8 = ace); suits 0 hearts, 1 diamonds, 2 spades, 3 clubs.
var deck: Array = []
var hand := [[], []]
var trump := 0
var tcard := 0
var table: Array = []          # [attack, answer or -1]
var att := 0                   # who attacks
var taking := false            # the defender has given up and will take it all
var cap := 6                   # how many cards this attack may count
var out: Array = []
var over := false
var fool := -1                 # who lost; -1 with over = nobody
var rnd := RandomNumberGenerator.new()
const LV := [[0.42, 0.5], [0.24, 0.3], [0.12, 0.15], [0.04, 0.05], [0.0, 0.0]]      # how often: a careless card, giving in too soon

static func suit(c: int) -> int: return c / 9
static func rk(c: int) -> int: return c % 9

func deal() -> void:
	rnd.randomize()
	deck = range(36)
	for i in range(35, 0, -1):
		var j := rnd.randi_range(0, i)
		var q: int = deck[i]; deck[i] = deck[j]; deck[j] = q
	hand = [[], []]; table = []; out = []; over = false; fool = -1; taking = false
	for i in 6:
		for p in 2: hand[p].append(deck.pop_back())
	tcard = deck[0]                # lies face up under the deck and is drawn last
	trump = suit(tcard)
	var low := [99, 99]
	for p in 2:
		for c: int in hand[p]: if suit(c) == trump: low[p] = mini(low[p], rk(c))
	att = 0 if low[0] < low[1] else (1 if low[1] < low[0] else rnd.randi() % 2)
	cap = 6
	for p in 2: tidy(p)

func tidy(p: int) -> void:
	hand[p].sort_custom(func(a, b): return worth(a) * 4 + suit(a) < worth(b) * 4 + suit(b))

func worth(c: int) -> int: return rk(c) + (20 if suit(c) == trump else 0)
func beats(a: int, d: int) -> bool: return rk(d) > rk(a) if suit(a) == suit(d) else suit(d) == trump
func open() -> int:            # the first attack not yet answered
	for i in table.size(): if table[i][1] < 0: return i
	return -1

func can_attack(c: int) -> bool:
	if table.is_empty(): return true
	if table.size() >= cap: return false
	var un := 0
	var ok := false
	for q in table:
		if q[1] < 0: un += 1
		if rk(q[0]) == rk(c) or (q[1] >= 0 and rk(q[1]) == rk(c)): ok = true
	return ok and un < hand[1 - att].size()

func attack(c: int) -> void:
	if table.is_empty(): cap = mini(6, hand[1 - att].size())
	hand[att].erase(c); table.append([c, -1])

func answer(c: int) -> void:
	table[open()][1] = c; hand[1 - att].erase(c)

## The attack is over: to the heap or into the defender's hand, then both draw up to six.
func finish() -> void:
	for q in table:
		for c: int in q:
			if c >= 0: (hand[1 - att] if taking else out).append(c)
	table = []
	for p in [att, 1 - att]:
		while hand[p].size() < 6 and not deck.is_empty(): hand[p].append(deck.pop_back())
	if not taking: att = 1 - att
	taking = false
	for p in 2: tidy(p)
	ended()

func ended() -> bool:
	if deck.is_empty() and table.is_empty() and (hand[0].is_empty() or hand[1].is_empty()):
		over = true
		fool = -1 if hand[0].is_empty() and hand[1].is_empty() else (0 if hand[1].is_empty() else 1)
	return over

# ------------------------------------------------------------------ the sharp's own play
## A card to attack with, or -1 for "enough".
func ai_attack(lv: int) -> int:
	var me := att
	var L: Array = hand[me].filter(func(c): return can_attack(c))
	if L.is_empty(): return -1
	if rnd.randf() < LV[lv][0]: return L[rnd.randi() % L.size()]
	var pairs := {}
	for c: int in hand[me]: pairs[rk(c)] = pairs.get(rk(c), 0) + 1
	var cost := func(c: int) -> float: return worth(c) - 1.6 * (int(pairs[rk(c)]) - 1)
	L.sort_custom(func(a, b): return cost.call(a) < cost.call(b))
	var c: int = L[0]
	if table.is_empty(): return c
	if taking: return c if suit(c) != trump and (rk(c) < 6 or deck.is_empty()) else -1      # throw him the rubbish, keep the good ones
	if deck.is_empty(): return c if suit(c) != trump or hand[me].size() <= 2 else -1
	return c if worth(c) <= (4 if deck.size() > 12 else 6) else -1

## A card to beat the open attack with, or -1 to take.
func ai_answer(lv: int) -> int:
	var me := 1 - att
	var a: int = table[open()][0]
	var L: Array = hand[me].filter(func(c): return beats(a, c))
	if L.is_empty(): return -1
	if rnd.randf() < LV[lv][0]: return L[rnd.randi() % L.size()]
	L.sort_custom(func(x, y): return worth(x) < worth(y))
	var c: int = L[0]
	if lv >= 2:      # rather a card whose rank already lies there: nothing new to be thrown in on
		for q: int in L:
			if worth(q) <= worth(c) + 2 and table.any(func(z): return rk(z[0]) == rk(q) or (z[1] >= 0 and rk(z[1]) == rk(q))): c = q; break
	if suit(c) == trump and suit(a) != trump and deck.size() > 8 and rk(c) >= 5 and table.size() <= 2 and hand[me].size() <= 7: return -1
	if rnd.randf() < LV[lv][1] and deck.size() > 6: return -1
	return c
