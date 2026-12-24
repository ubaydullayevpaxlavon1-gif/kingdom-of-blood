extends Node2D
## The bloodstain: Kael's lost souls, pulsing on the ground where he fell.

var amount := 0
var t := 0.0
var light: PointLight2D
var taking := false
var take_t := 0.0
var target: Node2D

func _ready() -> void:
	light = Game.light(Color(0.55, 0.9, 1.0), 0.8, 0.9)
	light.position = Vector2(0, -4)
	add_child(light)

func absorb(p: Node2D) -> void:
	taking = true
	target = p

func _process(dt: float) -> void:
	t += dt
	if taking:
		take_t += dt
		light.energy = maxf(0.0, 1.4 - take_t * 2.0)
		if take_t > 0.8:
			queue_free()
	else:
		light.energy = 0.55 + 0.35 * sin(t * 3.0)
	queue_redraw()

func _draw() -> void:
	if taking:
		var k := take_t / 0.8
		for i in 10:
			var a := TAU * i / 10.0 + t * 3.0
			var from := Vector2(cos(a) * 10.0, sin(a) * 4.0)
			var to := target.global_position - global_position + Vector2(0, -12) if is_instance_valid(target) else Vector2.ZERO
			var p := from.lerp(to, ease(k, 0.6))
			draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color(0.75, 0.95, 1.0, 1.0 - k))
		return
	# dried blood pool
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.45))
	Puppet.disc(self, Vector2.ZERO, 9.0, Color(0.35, 0.02, 0.04, 0.75))
	Puppet.disc(self, Vector2(3, 1), 5.0, Color(0.45, 0.03, 0.05, 0.8))
	Puppet.disc(self, Vector2(-4, -1), 3.0, Color(0.3, 0.01, 0.03, 0.8))
	# the glowing soul at its heart
	var pk := 0.5 + 0.5 * sin(t * 3.0)
	Puppet.disc(self, Vector2.ZERO, 6.0 + pk * 2.0, Color(0.4, 0.85, 1.0, 0.18))
	draw_set_transform(Vector2.ZERO)
	Puppet.disc(self, Vector2(0, -2), 2.5, Color(0.7, 0.95, 1.0, 0.55 + 0.3 * pk))
	draw_rect(Rect2(-1, -3, 2, 2), Color(1, 1, 1, 0.9))
	# rising motes
	for i in 4:
		var ph := fmod(t * 0.6 + i * 0.25, 1.0)
		var x := sin(t * 2.0 + i * 1.7) * 4.0
		draw_rect(Rect2(x, -2.0 - ph * 16.0, 1, 1), Color(0.75, 0.95, 1.0, 1.0 - ph))
