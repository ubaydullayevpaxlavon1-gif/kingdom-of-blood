class_name PFX
extends Node2D
## Sprite-sheet effects from pixelfx (MIT, github.com/patch-gg/pixelfx - see assets/fx/pixelfx/LICENSE.txt).
## Sheets are baked by the pixelfx exporter; assets/fx/pixelfx/index.json holds frame size, pivot, fps.
##   PFX.play(parent, "impacts/hit-spark", pos, {"flip": true, "follow": node, "life": 3.0, "skip_wind": true})
## Options: flip, rot, scale, z, tint, follow (Node2D to stick to; freed with it), off (offset from follow),
##          life (loops keep playing this long), skip_wind (act effects start at their hit frame), speed.

static var IDX := {}
static var TEX := {}

var id := ""
var d: Dictionary
var tex: Texture2D
var t := 0.0
var life := -1.0
var follow: Node2D = null
var off := Vector2.ZERO
var speed := 1.0
var fi := -1


static func ensure() -> void:
	if IDX.is_empty() and FileAccess.file_exists("res://assets/fx/pixelfx/index.json"):
		IDX = JSON.parse_string(FileAccess.get_file_as_string("res://assets/fx/pixelfx/index.json"))


static func has(fx_id: String) -> bool:
	ensure()
	return IDX.has(fx_id)


static func play(parent: Node, fx_id: String, pos: Vector2, o := {}) -> Node2D:
	ensure()
	if parent == null or not IDX.has(fx_id):
		return null
	var e: Dictionary = IDX[fx_id]
	if not TEX.has(fx_id):
		TEX[fx_id] = load("res://assets/fx/pixelfx/%s.png" % e.f)
	var n = (load("res://scripts/pfx.gd") as GDScript).new()
	n.id = fx_id
	n.d = e
	n.tex = TEX[fx_id]
	n.position = pos.round()
	n.z_index = int(o.get("z", 21))
	n.speed = float(o.get("speed", 1.0))
	var sc := float(o.get("scale", 1.0))
	n.scale = Vector2(-sc if o.get("flip", false) else sc, sc)
	n.rotation = float(o.get("rot", 0.0))
	if o.has("tint"):
		# recolour into the dark palette (keeps the light, swaps the hue)
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://shaders/pfx_tint.gdshader")
		var tc: Color = o.tint
		sm.set_shader_parameter("tint", Vector3(tc.r, tc.g, tc.b))
		n.material = sm
	if o.has("follow") and is_instance_valid(o.follow):
		n.follow = o.follow
		n.off = o.get("off", Vector2.ZERO)
		n.position = (n.follow.global_position + n.off).round()
	n.life = float(o.get("life", -1.0))
	if o.get("skip_wind", false):
		n.t = float(e.get("wind", 0.0))
	parent.add_child(n)
	return n


func _process(dt: float) -> void:
	t += dt * speed
	if follow != null:
		if not is_instance_valid(follow) or follow.get("dead") == true or not follow.is_inside_tree():
			queue_free()
			return
		global_position = (follow.global_position + off).round()
	if life >= 0.0:
		life -= dt
		if life <= 0.0:
			queue_free()
			return
	var n: int = int(d.n)
	var f := int(t * float(d.fps))
	if f >= n:
		if life > 0.0 or (bool(d.loop) and life < 0.0 and follow != null):
			f = f % n
		else:
			queue_free()
			return
	if f != fi:
		fi = f
		queue_redraw()


func _draw() -> void:
	if fi < 0:
		return
	var w := float(d.w)
	var h := float(d.h)
	var c: int = int(d.c)
	var src := Rect2((fi % c) * w, (fi / c) * h, w, h)
	draw_texture_rect_region(tex, Rect2(-float(d.px), -float(d.py), w, h), src)
