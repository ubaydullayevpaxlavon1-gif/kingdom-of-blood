extends RefCounted
## The rules of chess and somebody to play against. Mailbox board of 120 (a8 = 21, h1 = 98); a piece is its kind
## (1 pawn, 2 knight, 3 bishop, 4 rook, 5 queen, 6 king) plus 8 for black; 7 lies beyond the edge.
## A move is one number: from | to << 7 | promotion << 14 | flag << 17 | captured << 20   (flag 1 en passant, 2 castling, 3 double step)
const N8 := [-21, -19, -12, -8, 8, 12, 19, 21]
const K8 := [-11, -10, -9, -1, 1, 9, 10, 11]
const BD := [-11, -9, 9, 11]
const RD := [-10, -1, 1, 10]
const VAL := [0, 100, 320, 332, 500, 910, 0]
const MATE := 30000
const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
## worth of a square for each kind, seen from White's side, a8 first
const PST_S := [[],
	[0, 0, 0, 0, 0, 0, 0, 0, 50, 50, 50, 50, 50, 50, 50, 50, 12, 12, 22, 32, 32, 22, 12, 12, 5, 6, 12, 27, 27, 12, 6, 5, 0, 0, 2, 24, 24, 0, 0, 0, 5, -3, -8, 2, 2, -10, -3, 5, 5, 10, 10, -22, -22, 10, 10, 5, 0, 0, 0, 0, 0, 0, 0, 0],
	[-50, -40, -30, -30, -30, -30, -40, -50, -40, -20, 0, 0, 0, 0, -20, -40, -30, 0, 10, 15, 15, 10, 0, -30, -30, 5, 15, 20, 20, 15, 5, -30, -30, 0, 15, 20, 20, 15, 0, -30, -30, 5, 11, 15, 15, 12, 5, -30, -40, -20, 0, 5, 5, 0, -20, -40, -50, -36, -30, -30, -30, -30, -36, -50],
	[-20, -10, -10, -10, -10, -10, -10, -20, -10, 0, 0, 0, 0, 0, 0, -10, -10, 0, 5, 10, 10, 5, 0, -10, -10, 5, 5, 10, 10, 5, 5, -10, -10, 0, 12, 10, 10, 12, 0, -10, -10, 10, 10, 10, 10, 10, 10, -10, -10, 8, 0, 0, 0, 0, 8, -10, -20, -10, -12, -10, -10, -12, -10, -20],
	[0, 0, 0, 0, 0, 0, 0, 0, 6, 10, 10, 10, 10, 10, 10, 6, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, -5, 0, 0, 0, 0, 0, 0, -5, 0, 0, 3, 7, 7, 4, 0, 0],
	[-20, -10, -10, -5, -5, -10, -10, -20, -10, 0, 0, 0, 0, 0, 0, -10, -10, 0, 5, 5, 5, 5, 0, -10, -5, 0, 5, 5, 5, 5, 0, -5, 0, 0, 5, 5, 5, 5, 0, -5, -10, 5, 5, 5, 5, 5, 0, -10, -10, 0, 5, 0, 0, 0, 0, -10, -20, -10, -10, 0, -5, -10, -10, -20],
	[-30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -30, -40, -40, -50, -50, -40, -40, -30, -20, -30, -30, -40, -40, -30, -30, -20, -10, -20, -20, -20, -20, -20, -20, -10, 18, 18, -4, -8, -8, -4, 18, 18, 18, 30, 12, 0, 0, 10, 34, 20]]
const KEND := [-50, -40, -30, -20, -20, -30, -40, -50, -30, -20, -10, 0, 0, -10, -20, -30, -30, -10, 20, 30, 30, 20, -10, -30, -30, -10, 30, 40, 40, 30, -10, -30, -30, -10, 30, 40, 40, 30, -10, -30, -30, -10, 20, 30, 30, 20, -10, -30, -30, -30, 0, 0, 0, 0, -30, -30, -50, -30, -30, -30, -30, -30, -30, -50]
## what every master knows by heart
const BOOK := ["e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1 f8e7", "e2e4 e7e5 g1f3 b8c6 f1c4 f8c5 c2c3 g8f6 d2d3 d7d6", "e2e4 c7c5 g1f3 d7d6 d2d4 c5d4 f3d4 g8f6 b1c3 a7a6", "e2e4 e7e6 d2d4 d7d5 b1c3 g8f6 c1g5 f8e7", "e2e4 c7c6 d2d4 d7d5 b1c3 d5e4 c3e4 c8f5",
	"d2d4 d7d5 c2c4 e7e6 b1c3 g8f6 c1g5 f8e7 e2e3 e8g8", "d2d4 g8f6 c2c4 e7e6 b1c3 f8b4 e2e3 e8g8", "d2d4 g8f6 c2c4 g7g6 b1c3 f8g7 e2e4 d7d6 g1f3 e8g8", "d2d4 d7d5 g1f3 g8f6 c2c4 c7c6 b1c3 d5c4", "c2c4 e7e5 b1c3 g8f6 g1f3 b8c6", "g1f3 d7d5 d2d4 g8f6 c2c4 e7e6"]

static var pst := []            # piece code -> square of 120 -> centipawns, White positive
static var zob := []
var b := PackedInt32Array()
var side := 0
var castle := 0
var ep := 0
var half := 0
var ks := [0, 0]                # where the kings stand
var score := 0
var key := 0
var big := 0                    # queens and rooks and lighter men left, for telling when the end begins
var undo := []
var keys := []                  # positions so far, for the threefold rule
var line: Array = []            # every move played, as numbers
var nodes := 0
var killer := []
var hist := PackedInt32Array()
var tt := {}
var stop_at := 0
var aborted := false
var rnd := RandomNumberGenerator.new()

static func sq(f: int, r: int) -> int: return 21 + r * 10 + f      # r 0 = the eighth rank
static func file(s: int) -> int: return s % 10 - 1
static func rank(s: int) -> int: return s / 10 - 2
static func nm(s: int) -> String: return "abcdefgh"[file(s)] + str(8 - rank(s))
static func from_sq(m: int) -> int: return m & 127
static func to_sq(m: int) -> int: return (m >> 7) & 127
static func promo(m: int) -> int: return (m >> 14) & 7
static func flag(m: int) -> int: return (m >> 17) & 7
static func taken(m: int) -> int: return (m >> 20) & 15
static func uci(m: int) -> String: return nm(m & 127) + nm((m >> 7) & 127) + ["", "", "n", "b", "r", "q"][(m >> 14) & 7]

func _init() -> void:
	if pst.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 90210
		for p in 15:
			var a := PackedInt32Array(); a.resize(120)
			var z := PackedInt64Array(); z.resize(120)
			var k := p & 7
			if k >= 1 and k <= 6 and p != 8:
				for i in 64:
					var s := 21 + (i / 8) * 10 + i % 8
					var v: int = VAL[k] + PST_S[k][i if p < 8 else (7 - i / 8) * 8 + i % 8]
					a[s] = v if p < 8 else -v
					z[s] = (r.randi() << 31) ^ r.randi()
			pst.append(a); zob.append(z)
		var q := PackedInt64Array()
		for i in 140: q.append((r.randi() << 31) ^ r.randi())
		zob.append(q)
	rnd.randomize()
	setup(START)

func setup(fen: String) -> void:
	b.resize(120); b.fill(7)
	score = 0; key = 0; big = 0
	undo = []; keys = []; line = []
	var F := fen.split(" ")
	var r := 0
	for row in F[0].split("/"):
		var f := 0
		for ch in row:
			if ch.is_valid_int():
				for i in int(ch): b[sq(f, r)] = 0; f += 1
			else:
				var k := " PNBRQK".find(ch.to_upper())
				var p := k if ch == ch.to_upper() else k + 8
				var s := sq(f, r)
				b[s] = p
				if k == 6: ks[p >> 3] = s
				score += pst[p][s]; key ^= zob[p][s]
				if k > 1 and k < 6: big += VAL[k]
				f += 1
		r += 1
	side = 0 if F[1] == "w" else 1
	castle = 0
	for i in 4: if F[2].contains("KQkq"[i]): castle |= 1 << i
	ep = 0 if F[3] == "-" else sq("abcdefgh".find(F[3][0]), 8 - int(F[3][1]))
	half = int(F[4]) if F.size() > 4 else 0
	keys.append(full_key())

func full_key() -> int:
	return key ^ (zob[15][0] if side else 0) ^ zob[15][1 + castle] ^ (zob[15][20 + ep % 100] if ep else 0)

func attacked(s: int, by: int) -> bool:
	var o := by << 3
	# pawns stand one row further from the side they walk to
	if by == 0:
		if b[s + 9] == 1 or b[s + 11] == 1: return true
	elif b[s - 9] == 9 or b[s - 11] == 9: return true
	var kn := 2 + o
	for d: int in N8: if b[s + d] == kn: return true
	var q := 5 + o
	var bi := 3 + o
	for d: int in BD:
		var t := s + d
		while b[t] == 0: t += d
		if b[t] == bi or b[t] == q: return true
	var ro := 4 + o
	for d: int in RD:
		var t := s + d
		while b[t] == 0: t += d
		if b[t] == ro or b[t] == q: return true
	var kg := 6 + o
	for d: int in K8: if b[s + d] == kg: return true
	return false

func in_check() -> bool: return attacked(ks[side], 1 - side)

func _pawn(L: PackedInt32Array, s: int, t: int, cap: int) -> void:
	if t < 29 or t > 90:
		for p in [5, 2, 4, 3]: L.append(s | t << 7 | p << 14 | cap << 20)
	else: L.append(s | t << 7 | cap << 20)

## Every move the pieces allow; whether the king is left hanging is asked in make().
func gen(caps := false) -> PackedInt32Array:
	var L := PackedInt32Array()
	var o := side << 3
	for r in range(20, 100, 10):
		for s in range(r + 1, r + 9):
			var p := b[s]
			if p == 0 or (p >> 3) != side: continue
			var k := p & 7
			if k == 1:
				var d := 10 if side else -10
				var t := s + d
				if b[t] == 0:
					if not caps or t < 29 or t > 90: _pawn(L, s, t, 0)
					if not caps and (r == 80 if side == 0 else r == 30) and b[t + d] == 0: L.append(s | (t + d) << 7 | 3 << 17)
				for e: int in [t - 1, t + 1]:
					var c := b[e]
					if c != 0 and c != 7 and (c >> 3) != side: _pawn(L, s, e, c)
					elif e == ep and ep != 0 and c == 0: L.append(s | e << 7 | 1 << 17 | (9 - o) << 20)
			elif k == 2 or k == 6:
				for d: int in (N8 if k == 2 else K8):
					var c := b[s + d]
					if c == 0:
						if not caps: L.append(s | (s + d) << 7)
					elif c != 7 and (c >> 3) != side: L.append(s | (s + d) << 7 | c << 20)
				if k == 6 and not caps and castle:
					var bit := 4 if side else 1
					if castle & bit and b[s + 1] == 0 and b[s + 2] == 0 and not attacked(s, 1 - side) and not attacked(s + 1, 1 - side): L.append(s | (s + 2) << 7 | 2 << 17)
					if castle & (bit << 1) and b[s - 1] == 0 and b[s - 2] == 0 and b[s - 3] == 0 and not attacked(s, 1 - side) and not attacked(s - 1, 1 - side): L.append(s | (s - 2) << 7 | 2 << 17)
			else:
				for d: int in (BD if k == 3 else (RD if k == 4 else K8)):
					var t := s + d
					while b[t] == 0:
						if not caps: L.append(s | t << 7)
						t += d
					var c := b[t]
					if c != 7 and (c >> 3) != side: L.append(s | t << 7 | c << 20)
	return L

static func _rights(s: int) -> int:
	match s:
		95: return 3
		98: return 1
		91: return 2
		25: return 12
		28: return 4
		21: return 8
	return 0

## Plays it on the board; false (and nothing changed) if it would leave the own king attacked.
func make(m: int) -> bool:
	var s := m & 127
	var t := (m >> 7) & 127
	var fl := (m >> 17) & 7
	var cap := (m >> 20) & 15
	var p := b[s]
	undo.append([m, castle, ep, half, score, key, big])
	b[s] = 0
	score -= pst[p][s]; key ^= zob[p][s]
	if cap:
		var cs := t if fl != 1 else t + (-10 if side else 10)
		b[cs] = 0
		score -= pst[cap][cs]; key ^= zob[cap][cs]
		if (cap & 7) > 1: big -= VAL[cap & 7]
	var pr := (m >> 14) & 7
	if pr:
		p = pr + (side << 3)
		big += VAL[pr]
	b[t] = p
	score += pst[p][t]; key ^= zob[p][t]
	if fl == 2:
		var rk := 4 + (side << 3)
		var a := t + 1 if t > s else t - 2
		var z := t - 1 if t > s else t + 1
		b[a] = 0; b[z] = rk
		score += pst[rk][z] - pst[rk][a]; key ^= zob[rk][z] ^ zob[rk][a]
	if (p & 7) == 6: ks[side] = t
	half = 0 if cap or (p & 7) == 1 or pr else half + 1
	ep = (s + t) / 2 if fl == 3 else 0
	if castle: castle &= ~(_rights(s) | _rights(t))
	side = 1 - side
	if attacked(ks[1 - side], side):
		unmake()
		return false
	return true

func unmake() -> void:
	var u: Array = undo.pop_back()
	var m: int = u[0]
	side = 1 - side
	var s := m & 127
	var t := (m >> 7) & 127
	var fl := (m >> 17) & 7
	var cap := (m >> 20) & 15
	var p := b[t]
	if (m >> 14) & 7: p = 1 + (side << 3)
	b[t] = 0
	b[s] = p
	if cap: b[t if fl != 1 else t + (-10 if side else 10)] = cap
	if fl == 2:
		b[t - 1 if t > s else t + 1] = 0
		b[t + 1 if t > s else t - 2] = 4 + (side << 3)
	if (p & 7) == 6: ks[side] = s
	castle = u[1]; ep = u[2]; half = u[3]; score = u[4]; key = u[5]; big = u[6]

func legal() -> Array:
	var o := []
	for m in gen():
		if make(m): unmake(); o.append(m)
	return o

## A move in the game itself, remembered for the record.
func play(m: int) -> void:
	make(m)
	line.append(m)
	keys.append(full_key())

func take_back() -> void:
	if line.is_empty(): return
	unmake(); line.pop_back(); keys.pop_back()

## "" while the game goes on
func verdict() -> String:
	if legal().is_empty(): return "mate" if in_check() else "stalemate"
	if half >= 100: return "fifty"
	if keys.count(keys[-1]) >= 3: return "threefold"
	var few := []
	for r in range(20, 100, 10):
		for s in range(r + 1, r + 9):
			var k := b[s] & 7
			if k and k != 6: few.append([k, (r / 10 + s) & 1])
	if few.is_empty() or (few.size() == 1 and few[0][0] in [2, 3]): return "bare"
	if few.all(func(q): return q[0] == 3 and q[1] == few[0][1]): return "bare"
	return ""

func san(m: int) -> String:
	var s := m & 127
	var t := (m >> 7) & 127
	var k := b[s] & 7
	var o := ""
	if (m >> 17) & 7 == 2: o = "O-O" if t > s else "O-O-O"
	else:
		if k == 1:
			if (m >> 20) & 15: o = nm(s)[0] + "x"
			o += nm(t)
			if promo(m): o += "=" + " PNBRQK"[promo(m)]
		else:
			o = " PNBRQK"[k]
			var twin := false; var sf := false; var sr := false
			for q in legal():
				if q != m and ((q >> 7) & 127) == t and (q & 127) != s and b[q & 127] == b[s]:
					twin = true
					if file(q & 127) == file(s): sf = true
					if rank(q & 127) == rank(s): sr = true
			if twin: o += nm(s)[0] if not sf else (nm(s)[1] if not sr else nm(s))
			if (m >> 20) & 15: o += "x"
			o += nm(t)
	make(m)
	if in_check(): o += "#" if legal().is_empty() else "+"
	unmake()
	return o

# ------------------------------------------------------------------ the other mind
func eval() -> int:
	var v := score
	if big < 2600:          # few pieces left: the kings come out
		v += KEND[rank(ks[0]) * 8 + file(ks[0])] - PST_S[6][rank(ks[0]) * 8 + file(ks[0])]
		v -= KEND[(7 - rank(ks[1])) * 8 + file(ks[1])] - PST_S[6][(7 - rank(ks[1])) * 8 + file(ks[1])]
		if absi(score) > 300:      # and the losing one is driven to the edge
			var w := 0 if score > 0 else 1
			var l: int = ks[1 - w]
			var far := maxi(absi(file(l) * 2 - 7), absi(rank(l) * 2 - 7)) * 6 - (absi(file(l) - file(ks[w])) + absi(rank(l) - rank(ks[w]))) * 4
			v += far if w == 0 else -far
	return -v if side else v

func _order(L: PackedInt32Array, ply: int, best := 0) -> Array:
	var a := []
	for m in L:
		var c := (m >> 20) & 15
		var w := hist[b[m & 127] * 120 + ((m >> 7) & 127)]
		if m == best: w = 1 << 30
		elif c: w = (1 << 24) + VAL[c & 7] * 16 - VAL[b[m & 127] & 7] + (0 if (c & 7) != 6 else 9999)
		elif (m >> 14) & 7: w = 1 << 23
		elif ply < 24 and (killer[ply * 2] == m or killer[ply * 2 + 1] == m): w = 1 << 22
		a.append((mini(w, 1 << 30) << 28) | m)
	a.sort()
	a.reverse()
	return a

func _quiet(al: int, be: int, deep: int) -> int:
	nodes += 1
	var st := eval()
	if st >= be: return be
	if st > al: al = st
	if deep <= 0: return al
	for w in _order(gen(true), 99):
		var m: int = w & 0xFFFFFFF
		if st + VAL[(m >> 20) & 7] + 180 < al and not (m >> 14) & 7: continue
		if not make(m): continue
		var v := -_quiet(-be, -al, deep - 1)
		unmake()
		if v >= be: return be
		if v > al: al = v
	return al

func _seek(al: int, be: int, dep: int, ply: int) -> int:
	nodes += 1
	if nodes & 255 == 0 and stop_at and Time.get_ticks_msec() > stop_at: aborted = true
	if aborted: return 0
	var fk := full_key()
	if half >= 100 or fk in keys: return 0
	var chk := in_check()
	if chk: dep += 1
	if dep <= 0: return _quiet(al, be, 6)
	var best := 0
	if tt.has(fk):
		var e: Array = tt[fk]
		best = e[2]
		if e[0] >= dep:
			var v: int = e[1]
			if e[3] == 0 or (e[3] == 1 and v >= be) or (e[3] == 2 and v <= al): return clampi(v, al, be)
	var a0 := al
	var any := false
	var bm := 0
	for w in _order(gen(), ply, best):
		var m: int = w & 0xFFFFFFF
		if not make(m): continue
		any = true
		var v := -_seek(-be, -al, dep - 1, ply + 1)
		unmake()
		if aborted: return 0
		if v > al:
			al = v; bm = m
			if v >= be:
				if not (m >> 20) & 15 and ply < 24:
					if killer[ply * 2] != m: killer[ply * 2 + 1] = killer[ply * 2]; killer[ply * 2] = m
					hist[b[m & 127] * 120 + ((m >> 7) & 127)] += dep * dep
				tt[fk] = [dep, be, m, 1]
				return be
	if not any: return -MATE + ply if chk else 0
	tt[fk] = [dep, al, bm, 0 if al > a0 else 2]
	return al

## How each level plays: [how deep, how blurred its judgement is, how often it simply blunders, seconds it may take]
const LEVELS := [[1, 160, 0.34, 1.0], [1, 70, 0.10, 1.0], [2, 26, 0.03, 2.0], [3, 6, 0.0, 4.0], [5, 0, 0.0, 6.5]]

## Thinks a little on every frame, so that the candle goes on burning. tree: whoever can wait for a frame.
func think(level: int, tree: SceneTree) -> int:
	var L := legal()
	if L.is_empty(): return 0
	if L.size() == 1: return L[0]
	if level >= 2 and line.size() < 10:
		var so := " ".join(line.map(func(m): return uci(m)))
		var know := []
		for q: String in BOOK:
			if q.begins_with(so) and q.length() > so.length() and (so == "" or q[so.length()] == " "):
				know.append(q.substr(so.length()).strip_edges().split(" ")[0])
		if not know.is_empty():
			var u: String = know[rnd.randi() % know.size()]
			for m in L: if uci(m) == u: return m
	var C: Array = LEVELS[level]
	if rnd.randf() < C[2]: return L[rnd.randi() % L.size()]
	tt = {}
	killer = []; killer.resize(64); killer.fill(0)
	hist.resize(15 * 120); hist.fill(0)
	nodes = 0; aborted = false
	var t0 := Time.get_ticks_msec()
	stop_at = t0 + int(C[3] * 1000.0)
	var best: int = L[0]
	var last := Time.get_ticks_msec()
	var row := L.duplicate()
	for dep in range(1, int(C[0]) + 1):
		var al := -MATE * 2
		var got := []
		for m in row:
			make(m)
			var v := 0
			var dk := verdict_quick()
			if dk != 99999: v = dk
			elif dep <= 2: v = -_seek(-MATE * 2, -al, dep - 1, 1)
			else:
				# one step further down the frame may end between two answers
				var be2 := -al
				var a2 := -MATE * 2
				var any := false
				for w in _order(gen(), 1):
					var m2: int = w & 0xFFFFFFF
					if not make(m2): continue
					any = true
					var v2 := -_seek(-be2, -a2, dep - 2, 2)
					unmake()
					if v2 > a2: a2 = v2
					if aborted or a2 >= be2: break
					if Time.get_ticks_msec() - last > 14:
						await tree.process_frame
						last = Time.get_ticks_msec()
				v = -a2 if any else (MATE - 1 if in_check() else 0)
			unmake()
			if aborted: break
			if C[1]: v += rnd.randi_range(-C[1], C[1])
			elif v <= al and not got.is_empty(): v = al - 1      # only known to be no better than the best: never a tie
			got.append([v, m])
			if v > al and C[1] == 0: al = v
			elif C[1]: al = maxi(al, v - C[1] * 2 - 1)
			if Time.get_ticks_msec() - last > 14:
				await tree.process_frame
				last = Time.get_ticks_msec()
		if got.size() == row.size() or (aborted and not got.is_empty() and dep > 1 and got[0][1] == best):
			got.sort_custom(func(x, y): return x[0] > y[0])
			best = got[0][1]
			row = got.map(func(q): return q[1])
			for m in L: if m not in row: row.append(m)
			if got[0][0] > MATE - 100: break
		if aborted: break
	return best

## A repetition or a dead end right after the move: its value, or 99999 for "play on".
func verdict_quick() -> int:
	if half >= 100 or full_key() in keys: return 0
	return 99999
