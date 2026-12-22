extends Node
var main: Node
var t := 0.0
func _process(dt):
	t += dt
	if t < 1.0: return
	main.mini_img.save_png("/tmp/mini.png")
	for z in ["town","forest","snow","desert"]:
		pass
	var f := FileAccess.open("/tmp/world_raw.bin", FileAccess.WRITE)
	for a in [main.zmap, main.mat, main.blocked, main.elev, main.face]: f.store_buffer(a)
	f.close()
	var j := []
	for p in main.pois: j.append([p[0].x, p[0].y, p[1], p[2]])
	var g := FileAccess.open("/tmp/pois.json", FileAccess.WRITE); g.store_string(JSON.stringify(j)); g.close()
	var fs := []
	for p in main.fire_spots: fs.append([p[0], p[1], p[2].x, p[2].y, p[3]])
	g = FileAccess.open("/tmp/fires.json", FileAccess.WRITE); g.store_string(JSON.stringify(fs)); g.close()
	var vv := {}
	for z in ["town","forest","snow","desert"]: vv[z] = [main.villages[z].c.x, main.villages[z].c.y]
	g = FileAccess.open("/tmp/vil.json", FileAccess.WRITE); g.store_string(JSON.stringify(vv)); g.close()
	get_tree().quit()
