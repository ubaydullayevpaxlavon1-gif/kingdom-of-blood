extends Node
## Tool: finds level, empty ground for every outpost and writes world/outposts.json. Run once after a rebake.
var main: Node
const SZ := [Vector2i(36, 26), Vector2i(50, 36), Vector2i(70, 50)]
func _ready() -> void:
	var MW: int = main.MW; var MH: int = main.MH
	# summed-area table of forbidden tiles
	var bad := PackedInt32Array(); bad.resize((MW + 1) * (MH + 1))
	for y in MH:
		var row := 0
		for x in MW:
			var k := y * MW + x
			var b: int = main.blocked[k]
			var bog: bool = main.ZN[main.zmap[k]] in ["swamp", "sunken"] and main.mat[k] >= 17 and x > 90 and y > 90 and x < MW - 90 and y < MH - 90      # there an outpost is an island in the mire
			row += 1 if main.face[k] != 0 or (not bog and ((b != 0 and b != 3) or main.mat[k] >= 17)) else 0
			bad[(y + 1) * (MW + 1) + x + 1] = bad[y * (MW + 1) + x + 1] + row
	var sumr := func(x0: int, y0: int, x1: int, y1: int) -> int:
		return bad[y1 * (MW + 1) + x1] - bad[y0 * (MW + 1) + x1] - bad[y1 * (MW + 1) + x0] + bad[y0 * (MW + 1) + x0]
	var keep: Array = []
	for p in main.pois: keep.append([p[0], 700.0 if p[2] in ["town", "village", "arena", "port"] else 420.0])
	for c in main.chest_specs: keep.append([c[1], 30.0])
	for f in main.fire_spots: keep.append([f[2], 360.0])
	for s in main.elite_specs: keep.append([s[1], 120.0])
	for d in main.dungeon_specs: keep.append([d[3], 380.0])
	for z in main.lairs: keep.append([main.lairs[z], 700.0])
	for hs in main.homesteads: keep.append([Vector2(hs[0]) * 16.0, 260.0])
	if main.castle: keep.append([main._castle_rect().get_center(), main._castle_rect().size.length() * 0.5 + 300.0])
	var r := RandomNumberGenerator.new(); r.seed = 4417
	var out: Array = []
	for zi in main.ZN.size():
		var z: String = main.ZN[zi]
		var vc := Vector2(main.villages[z].t)
		# order: a small camp near the village, then the great fortress far away, then the rest between
		for job in [[0, 45.0, 115.0], [2, 200.0, 1200.0], [1, 90.0, 330.0], [1, 200.0, 1200.0], [0, 130.0, 1200.0], [0, 130.0, 1200.0], [1, 200.0, 1200.0]]:
			var s: Vector2i = SZ[job[0]]
			var best := Vector2i(-1, -1); var bs := -1.0
			for tries in 26000:
				var tp: Vector2i
				if job[2] < 400.0:
					var a := r.randf() * TAU; var q := r.randf_range(job[1], job[2]); tp = Vector2i(vc + Vector2(cos(a), sin(a) * 0.8) * q)
				else:
					var c: Vector2i = main.zone_center(z); tp = c + Vector2i(r.randi_range(-680, 680), r.randi_range(-520, 520))
				var h := s / 2 + Vector2i(3, 4)
				if tp.x - h.x < 70 or tp.y - h.y < 70 or tp.x + h.x > MW - 70 or tp.y + h.y > MH - 70: continue
				if main.zmap[tp.y * MW + tp.x] != zi: continue
				if sumr.call(tp.x - h.x, tp.y - h.y, tp.x + h.x, tp.y + h.y) > 0: continue
				var e0: int = main.elev[tp.y * MW + tp.x]; var okk := true
				for yy in range(-h.y, h.y + 1, 3):
					for xx in range(-h.x, h.x + 1, 3):
						var k2 := (tp.y + yy) * MW + tp.x + xx
						if main.elev[k2] != e0 or main.zmap[k2] != zi: okk = false; break
					if not okk: break
				if not okk: continue
				var px := Vector2(tp) * 16.0; var half := Vector2(s) * 8.0
				for kp in keep:
					var d: Vector2 = (kp[0] - px).abs() - half
					if Vector2(maxf(d.x, 0), maxf(d.y, 0)).length() < kp[1]: okk = false; break
				if not okk: continue
				var near := 1e9
				for o in out: near = minf(near, Vector2(o[3], o[4]).distance_to(px))
				if near < 1500.0: continue
				if job[2] < 400.0: best = tp; break
				if near > bs: bs = near; best = tp
				if tries > 9000 and best.x >= 0: break
			if best.x < 0: print("NO SITE ", z, " ", job); continue
			out.append(["%s_%d" % [z, out.filter(func(o): return o[1] == z).size()], z, job[0], best.x * 16, best.y * 16])
	var f := FileAccess.open("/tmp/outposts.json", FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close()
	print("sites ", out.size()); get_tree().quit()
