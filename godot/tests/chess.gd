extends Node
## Chess: counts of positions against the known ones, then games of the levels against each other for tools to check.
var main
const C := preload("res://scripts/chess_core.gd")
func perft(c, d: int) -> int:
	if d == 0: return 1
	var n := 0
	for m in c.gen():
		if c.make(m): n += perft(c, d - 1); c.unmake()
	return n
func _ready() -> void:
	var c = C.new()
	for q in [[C.START, 3, 8902], ["r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1", 3, 97862], ["8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1", 4, 43238], ["r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1", 3, 9467], ["rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8", 3, 62379]]:
		c.setup(q[0]); var s0: int = c.score; var k0: int = c.key
		var t0 := Time.get_ticks_msec(); var n := perft(c, q[1])
		print("PERFT ", n, " want ", q[2], " ", "ok" if n == q[2] and c.score == s0 and c.key == k0 else "WRONG", " ", Time.get_ticks_msec() - t0, " ms")
	for g in [[3, 2], [2, 3], [3, 1], [2, 1], [1, 0], [4, 2]]:
		c = C.new()
		var S := []; var slow := 0; var nn := 0
		while c.verdict() == "" and c.line.size() < 120:
			var t0 := Time.get_ticks_msec()
			var m: int = await c.think(g[c.side], get_tree())
			slow = maxi(slow, Time.get_ticks_msec() - t0); nn = maxi(nn, c.nodes)
			S.append(c.san(m)); c.play(m)
		print("GAME ", g, " ", c.verdict(), " side ", c.side, " slowest ", slow, " nodes ", nn, " | ", " ".join(S))
	get_tree().quit()
