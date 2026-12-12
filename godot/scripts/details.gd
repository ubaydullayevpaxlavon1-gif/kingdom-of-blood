class_name DetailChunk
extends Node2D
## One chunk of hand-placed-looking ground detail (grass tufts, flowers, ferns, mushrooms,
## pebbles, litter...). Drawn once from the details atlas; the wind lives in the shader.

static var atlas: Texture2D
static var cells: Dictionary = {}
static var mat: ShaderMaterial
var items: Array = [] # [cell, pos, flip]

static func ensure() -> void:
	if atlas == null:
		atlas = load("res://assets/env/details.png")
		cells = JSON.parse_string(FileAccess.get_file_as_string("res://assets/env/details.json"))
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/details.gdshader")

func _ready() -> void:
	material = mat
	z_index = -7

func add(name: String, p: Vector2, fl := false) -> void:
	if cells.has(name):
		items.append([int(cells[name]), p, fl])

func _draw() -> void:
	for it in items:
		var c: int = it[0]
		var src := Rect2((c % 16) * 16, (c / 16) * 16, 16, 16)
		var p: Vector2 = it[1] - position
		if it[2]:
			draw_texture_rect_region(atlas, Rect2(p.x + 8, p.y - 16, -16, 16), src)
		else:
			draw_texture_rect_region(atlas, Rect2(p.x - 8, p.y - 16, 16, 16), src)
