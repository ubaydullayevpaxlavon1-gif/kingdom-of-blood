extends Node2D
## Wandering merchant: a covered weapon stall (PixelLab art) with a hooded trader behind the counter.
## Open from dawn to dusk.
const FolkArt = preload("res://scripts/folk_art.gd")
var t := 0.0
var cloth := Color("7a2a2a")
var stall_tex: Texture2D
var trader: Node2D
var trader_tex: Texture2D

func is_open() -> bool:
	return Game.night() < 0.55

func _ready() -> void:
	stall_tex = load("res://assets/env/stall_arms.png")
	var pl: Array = preload("res://scripts/villager.gd")._pl("merchant")
	if pl.is_empty(): pl = preload("res://scripts/villager.gd")._pl("man")
	trader_tex = pl[0] if not pl.is_empty() else null
	trader = Node2D.new()
	trader.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	trader.draw.connect(_draw_trader)
	add_child(trader)

func _process(dt: float) -> void:
	t += dt
	if int(t * 2.0) != int((t - dt) * 2.0):
		trader.queue_redraw()

func _draw_trader() -> void:
	if not is_open() or trader_tex == null:
		return
	trader.draw_set_transform(Vector2(34, 4))
	Puppet.draw(trader, trader_tex, {"br": round(sin(t * 1.8) * 0.5), "head": 0.25, "hip": 0.64})
	trader.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-28, 2), Vector2(28, 2), Vector2(24, 6), Vector2(-24, 6)]), Color(0, 0, 0, 0.3))
	draw_texture(stall_tex, Vector2(-roundf(stall_tex.get_width() / 2.0), -stall_tex.get_height() + 2))
	trader.queue_redraw()
