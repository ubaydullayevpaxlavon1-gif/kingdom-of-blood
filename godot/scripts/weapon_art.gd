class_name WeaponArt
## Old door to the armoury (scripts/arms.gd): the HUD's 20x20 icon, and a weapon in the hand of a node already turned to face.
const Arms = preload("res://scripts/arms.gd")

static func icon(c: CanvasItem, w: String, o: Vector2) -> void:
	Arms.mini_(c, w, o)

static func draw(c: CanvasItem, w: String, _pr: float) -> void:
	Arms.hold(c, w, Vector2.ZERO, 0.0)
