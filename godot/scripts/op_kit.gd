extends RefCounted
## The outposts' picture books: one atlas per people and where every piece lies in it.
const DIR := "res://assets/outpost/"
static var K: Dictionary = {}
static var tx := {}
static var glow: CanvasItemMaterial

static func ready_up() -> void:
	if K.is_empty():
		K = JSON.parse_string(FileAccess.get_file_as_string(DIR + "kit.json"))
		glow = CanvasItemMaterial.new()
		glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

static func tex(k: String) -> Texture2D:
	if not tx.has(k): tx[k] = load(DIR + k + ".png")
	return tx[k]
