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
	if Cast.has("merchant"):
		cast_tex = Cast.tex("merchant")
		trader.material = Cast.mat("merchant", "", absi(int(position.x)))
		trader.draw.connect(_draw_cast)
	else: trader.draw.connect(_draw_trader)
	add_child(trader)

const Cast = preload("res://scripts/cast.gd")
var cast_tex: ImageTexture
func _draw_cast() -> void:
	if not is_open(): return
	# he looks up and down the street, shows his wares, beckons
	var lk := fmod(t, 16.0)
	var a := "talk" if lk < 4.0 else ("look" if lk > 7.0 and lk < 9.5 else ("wave" if lk > 12.0 and lk < 12.9 else "idle"))
	var A: Array = Cast.table("merchant")[a]
	Cast.draw(trader, cast_tex, "merchant", 0, A, Cast.frame(A, fmod(lk, 4.0) if a == "talk" else lk - (7.0 if a == "look" else 12.0) if a != "idle" else t), Transform2D(0.0, Vector2(34, 4)))

func _process(dt: float) -> void:
	t += dt
	if int(t * 8.0) != int((t - dt) * 8.0):
		trader.queue_redraw()

func _draw_trader() -> void:
	if not is_open() or trader_tex == null:
		return
	trader.draw_set_transform(Vector2(34, 4))
	Puppet.draw(trader, trader_tex, {"br": round(sin(t * 1.8) * 0.5), "head": 0.25, "hip": 0.64})
	trader.draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	Puppet.poly(self, PackedVector2Array([Vector2(-28, 2), Vector2(28, 2), Vector2(24, 6), Vector2(-24, 6)]), Color(0, 0, 0, 0.3))
	draw_texture(stall_tex, Vector2(-roundf(stall_tex.get_width() / 2.0), -stall_tex.get_height() + 2))
	trader.queue_redraw()
