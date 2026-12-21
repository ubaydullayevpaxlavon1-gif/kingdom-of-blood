extends Node
## Gives a barrel or a crate a body: a blow shoves it across the ground (a barrel rolls on, a crate
## skids and stops), it rocks on its base, bumps off walls and other things, and after enough hits it
## bursts into staves and splinters - sometimes with a few coins or a forgotten herb inside.

var vel := Vector2.ZERO
var wob := 0.0
var wt := 0.0
var p: Node2D

func _ready() -> void:
	p = get_parent()
	set_physics_process(false)

func kick(v: Vector2) -> void:
	vel += v
	wob = minf(0.5, wob + 0.32)
	set_physics_process(true)

func _physics_process(dt: float) -> void:
	wt += dt
	var barrel: bool = p.kind == "barrel"
	if vel.length() > 2.0:
		var step := vel * dt
		var space := p.get_world_2d().direct_space_state
		var q := PhysicsShapeQueryParameters2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 5.0
		q.shape = sh
		q.transform = Transform2D(0.0, p.global_position + step + Vector2(0, -3))
		q.exclude = [p.get_rid()]
		q.collision_mask = 1
		var hit := space.intersect_shape(q, 1)
		var mn := p.get_tree().get_first_node_in_group("main")
		var wet: bool = mn != null and mn.has_method("water_at") and mn.water_at(p.global_position + step) > 0
		if hit.is_empty() and not wet:
			p.global_position += step
		else:
			vel = -vel * 0.35          # thud off the wall
			wob = minf(0.5, wob + 0.15)
		vel = vel.move_toward(Vector2.ZERO, (70.0 if barrel else 260.0) * dt)
	else:
		vel = Vector2.ZERO
	wob = move_toward(wob, 0.0, dt * 0.9)
	p.rotation = sin(wt * (22.0 if barrel else 30.0)) * wob * (0.5 if barrel else 0.35)
	if vel == Vector2.ZERO and wob <= 0.0:
		p.rotation = 0.0
		set_physics_process(false)
