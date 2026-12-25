extends Control
## The door to Kael's pack (scripts/pack.gd): the HUD opens this, the pack itself takes the whole window.
var closed_f := -10
var pack: CanvasLayer

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func open() -> void:
	if pack: return
	visible = true
	Sfx.play("ui")
	pack = preload("res://scripts/pack.gd").new()
	pack.owner_ = self
	get_tree().root.add_child(pack)
	pack.open(get_tree().get_first_node_in_group("main"))

func close() -> void:
	if pack: pack.close()

func gone() -> void:
	pack = null
	visible = false
	closed_f = Engine.get_process_frames()
