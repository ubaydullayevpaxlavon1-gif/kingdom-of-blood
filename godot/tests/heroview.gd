extends Node
var main: Node
var t := 0.0
var d: Node2D
func _ready() -> void:
	process_priority = -10
func _process(dt: float) -> void:
	t += dt
	if d == null and t > 1.5:
		var cl := CanvasLayer.new(); cl.layer = 50; add_child(cl)
		var bg := ColorRect.new(); bg.color = Color("5a6248"); bg.size = Vector2(480, 270); cl.add_child(bg)
		d = Node2D.new(); cl.add_child(d)
		d.draw.connect(func():
			var faces := [Vector2.DOWN, Vector2.RIGHT, Vector2.UP]
			for i in 3:
				HeroArt.draw(d, Vector2(60 + i * 80, 100), 3.0, {"face": faces[i], "t": 0.0})
				HeroArt.draw(d, Vector2(60 + i * 80, 210), 3.0, {"face": faces[i], "walk": true, "ph": 1.2, "t": 0.3})
			HeroArt.draw(d, Vector2(320, 230), 1.0, {"face": Vector2.DOWN, "t": 0.0})
			HeroArt.draw(d, Vector2(340, 230), 1.0, {"face": Vector2.RIGHT, "t": 0.0}))
		d.queue_redraw()
	if t > 2.5:
		get_viewport().get_texture().get_image().save_png("/tmp/heroview.png")
		get_tree().quit()
