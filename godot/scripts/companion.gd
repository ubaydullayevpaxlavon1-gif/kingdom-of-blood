extends "res://scripts/knight.gd"
## Sergeant Doran: the soldier King Stefan lends Kael for Mission I. Walks at Kael's shoulder across
## the world and down into the Underworld, cuts down whatever comes at either of them, and gets back
## up a few seconds after he falls - the King said nobody else gets lost.

var side := 1.0
var slot := 0                  # 0 beside him, then further down the file
var stay := Vector2.INF       # a place to wait at instead of following
var leash := 300.0

func _ready() -> void:
	super._ready()
	add_to_group("companion")
	remove_from_group("villager")      # not part of the town's daily life
	title_n = "Sergeant Doran"
	npc_name = "Sergeant Doran"

func _physics_process(dt: float) -> void:
	var pl = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	if dead:
		die_t += dt
		if die_t > 9.0:
			_revive()
			say("Not yet... I'm still with you.")
			bubble_t = 2.5
		elif die_t < 1.0 and body8:
			if cast_n != "": _cast_pick()
			body8.queue_redraw()
		return
	var pp: Vector2 = pl.global_position
	var back: Vector2 = -pl.face.normalized() if pl.face.length() > 0.1 else Vector2.DOWN
	var want: Vector2 = pp + back * (18.0 + 15.0 * (slot / 2)) + Vector2(-back.y, back.x) * 14.0 * side
	var d := global_position.distance_to(want)
	# Kael went somewhere else (a cave, a house, a long dash): be there with him
	if stay != Vector2.INF: want = stay; d = global_position.distance_to(want)
	elif global_position.distance_to(pp) > leash:
		global_position = pp + back * 16.0
		state = "patrol"
		foe = null
	if state == "fight" and foe != null and is_instance_valid(foe) and foe.global_position.distance_to(pp if stay == Vector2.INF else stay) > 220.0:
		foe = null
		state = "patrol"
	post = want
	if state == "patrol":
		target = want
		wait = 0.0
		speed = 96.0 if d > 40.0 else (56.0 if d > 10.0 else 0.0)
		if pl.get("riding") and d > 30.0:
			speed = 230.0       # he keeps up with the horse (a soldier of the Crown rides too)
	super._physics_process(dt)

func _revive() -> void:
	super._revive()
	var pl = get_tree().get_first_node_in_group("player")
	if pl:
		global_position = pl.global_position + Vector2(-14, 10)
	remove_from_group("villager")
