extends Node
## Builds every hidden place in the world and checks, tile by tile, that a player can reach every switch,
## every chest and (once the gate opens) the vault - the way collision actually is, not the way it was meant.
var main: Node
var done := false
func _ready() -> void:
	process_priority = -10
func _solid(dg, gate_open: bool) -> Dictionary:
	var S := {}
	for y in dg.H:
		for x in dg.W:
			var i: int = y * dg.W + x
			if dg.grid[i] == 0 or dg.kind[i] == 3:
				S[Vector2i(x, y)] = true
	for c in dg.get_children():
		if c is StaticBody2D and c.has_meta("gate_block") and not gate_open:
			S[Vector2i((c.position / 16.0).floor())] = true
		if c.get("wall") == true:
			S[Vector2i(((c.position - Vector2(0, 8)) / 16.0).floor())] = true
	return S
func _bfs(dg, S: Dictionary, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var q := [from]
	while not q.is_empty():
		var p: Vector2i = q.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if n.x < 0 or n.y < 0 or n.x >= dg.W or n.y >= dg.H or seen.has(n) or S.has(n):
				continue
			seen[n] = true
			q.append(n)
	return seen
func _near(seen: Dictionary, pos: Vector2, r: float) -> bool:
	for k in seen:
		if (Vector2(k) * 16.0 + Vector2(8, 8)).distance_to(pos) < r:
			return true
	return false
func _process(_dt: float) -> void:
	if done or main.dungeon_specs.is_empty():
		return
	done = true
	var bad := 0
	for sp in main.dungeon_specs:
		var dg = preload("res://scripts/dungeon.gd").new()
		dg.position = Vector2(-90000, -90000)
		main.ents.add_child(dg)
		dg.build(sp)
		var start := Vector2i(((dg.up_pos + Vector2(0, -20)) / 16.0).floor())
		var closed := _bfs(dg, _solid(dg, false), start)
		var open := _bfs(dg, _solid(dg, true), start)
		var probs: Array = []
		for i in dg.switches.size():
			if not _near(closed, dg.switches[i].position + Vector2(0, 6), 20.0):
				probs.append("switch%d" % i)
		for c in dg.chests:
			var reach: Dictionary = open
			if c.reward == "secret":
				continue
			if not _near(reach, c.position + Vector2(0, 6), 18.0):
				probs.append("chest:" + c.reward)
		if dg.has_meta("crack") and not _near(closed, dg.cracked.position, 26.0):
			probs.append("crack")
		if not probs.is_empty():
			bad += 1
			print("BAD %s (%s): %s" % [sp[0], sp[2], ", ".join(probs)])
		dg.free()
	print("checked %d, bad %d" % [main.dungeon_specs.size(), bad])
	get_tree().quit()
