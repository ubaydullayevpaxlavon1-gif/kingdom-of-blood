extends Node
## Writes world/flora.dat (where the extra trees stand). Run after the world or anything placed before the flora changes.
var main
func _ready() -> void:
	print("HASH ", hash(main.scatter_pos), " ", hash(main.scatter_kind), " ", hash(main.scatter_seed), " ", hash(main.blocked), " n ", main.scatter_pos.size())
	if main.flora_k.size() > 0:
		var f := FileAccess.open_compressed("res://world/flora.dat", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		f.store_var({"key": main.flora_key, "k": main.flora_k, "b": main.flora_b})
		f.close()
		print("BAKED ", main.flora_k.size())
	else: print("flora.dat was right already")
	get_tree().quit()
