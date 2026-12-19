extends Node2D
## A painted board on an iron bracket beside the door, telling who works inside: the smith's anvil,
## the merchant's purse, the hunter's antlers, the woodcutter's axe, the fisher's fish, the miner's pick,
## the tavern's foaming mug. It swings a little in the wind and creaks now and then.

var trade := "smith"
var t := 0.0
var side := 1.0

const COL := {"smith": Color("2a2a30"), "merchant": Color("3a2a14"), "hunter": Color("2e2418"), "woodcut": Color("2a2014"),
	"fisher": Color("1a2a34"), "miner": Color("26262a"), "tavern": Color("3a1a12")}

func _ready() -> void:
	t = randf() * 10.0
	z_index = 1

func _process(dt: float) -> void:
	t += dt
	if visible and int(t * 12.0) != int((t - dt) * 12.0):
		queue_redraw()

func _draw() -> void:
	var O := Color(0.05, 0.03, 0.03)
	var iron := Color("3a3638")
	# bracket out from the wall
	draw_rect(Rect2(-1, -1, 3, 3), O)
	draw_line(Vector2(0, 0), Vector2(side * 13, 0), iron, 2.0)
	draw_line(Vector2(side * 2, 0), Vector2(side * 6, -4), iron, 1.0)
	draw_line(Vector2(side * 6, -4), Vector2(side * 11, 0), iron, 1.0)
	var sw := sin(t * 1.7) * 0.09 + sin(t * 4.3) * 0.02
	draw_set_transform(Vector2(side * 9, 1), sw, Vector2.ONE)
	# chains and board
	draw_line(Vector2(-4, 0), Vector2(-4, 3), iron, 1.0)
	draw_line(Vector2(4, 0), Vector2(4, 3), iron, 1.0)
	var bc: Color = COL.get(trade, Color("2a2014"))
	draw_rect(Rect2(-7, 3, 14, 12), O)
	draw_rect(Rect2(-6, 4, 12, 10), Color("6a4a2c"))
	draw_rect(Rect2(-5, 5, 10, 8), bc)
	draw_line(Vector2(-6, 4), Vector2(5, 4), Color("8a6a40"), 1.0)
	var g := Color("d8c088")
	match trade:
		"smith":
			draw_rect(Rect2(-3, 7, 7, 2), g); draw_rect(Rect2(-1, 9, 3, 2), g); draw_rect(Rect2(-2, 11, 5, 1), g); draw_rect(Rect2(-4, 7, 1, 1), g)
		"merchant":
			draw_circle(Vector2(0, 9.5), 2.6, g); draw_rect(Rect2(-1, 6, 2, 1), g); draw_rect(Rect2(-1, 9, 2, 1), bc)
		"hunter":
			for s in [-1.0, 1.0]:
				draw_line(Vector2(s, 11), Vector2(s * 4, 6), g, 1.0); draw_line(Vector2(s * 2.5, 8.5), Vector2(s * 4.5, 8), g, 1.0)
		"woodcut":
			draw_line(Vector2(-3, 12), Vector2(3, 6), Color("a07a48"), 1.0); draw_rect(Rect2(1, 5, 3, 3), g)
		"fisher":
			draw_rect(Rect2(-4, 8, 6, 3), g); draw_colored_polygon(PackedVector2Array([Vector2(2, 9.5), Vector2(5, 7), Vector2(5, 12)]), g)
			draw_rect(Rect2(-3, 9, 1, 1), bc)
		"miner":
			draw_line(Vector2(-3, 12), Vector2(2, 6), Color("a07a48"), 1.0); draw_line(Vector2(-1, 6), Vector2(4, 8), g, 1.0)
		"tavern":
			draw_rect(Rect2(-3, 7, 5, 6), Color("c89040")); draw_rect(Rect2(-3, 6, 5, 2), Color("f0e8d0")); draw_line(Vector2(3, 8), Vector2(3, 11), Color("c89040"), 1.0)
	draw_set_transform(Vector2.ZERO)
