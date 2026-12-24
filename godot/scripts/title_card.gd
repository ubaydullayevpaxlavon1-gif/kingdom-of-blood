extends Node2D
## A chapter title card over the game ("PROLOGUE" with its two swords): black bars slide in,
## the title rises out of the dark with a glint running along it, a gold line and a subtitle
## beneath, then it all fades away. Drawn on the HUD layer (480x270, centred on wide phones).

var tex: Texture2D
var head := ""            # text mode (no picture): a small line above the big title
var big := ""
var sub := ""
var sub2 := ""
var dur := 5.0
var t := 0.0

func _ready() -> void:
	z_index = 50
	add_to_group("title_card")
	var bell := AudioStreamPlayer.new()
	bell.stream = load("res://assets/audio/sfx/bell_far_1.ogg")
	bell.volume_db = -6.0
	add_child(bell)
	bell.play()

func _process(dt: float) -> void:
	t += dt
	if t > dur:
		get_parent().queue_free() if get_parent() is CanvasLayer else queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var fin := clampf(t / 0.8, 0.0, 1.0)
	var fout := clampf((dur - t) / 0.9, 0.0, 1.0)
	var a := fin * fout
	# cinematic bars + a dark veil so the title reads over any scene
	var bar := 30.0 * a
	draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, Game.VH), Color(0.02, 0.0, 0.01, 0.72 * a))
	draw_rect(Rect2(-Game.PX, -Game.PY, Game.VW, bar + Game.PY), Color(0, 0, 0, 0.95 * fout))
	draw_rect(Rect2(-Game.PX, 270.0 - bar, Game.VW, bar + Game.PY), Color(0, 0, 0, 0.95 * fout))
	var k := clampf((t - 0.3) / 1.0, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	if tex == null:
		_draw_words(e, fout)
		return
	var sz := tex.get_size()
	var pos := Vector2(240.0 - sz.x / 2.0, 92.0 - sz.y / 2.0 + (1.0 - e) * 8.0).round()
	draw_texture(tex, pos, Color(1, 1, 1, e * fout))
	# a glint sliding along the letters and blades
	var g := clampf((t - 1.2) / 0.9, 0.0, 1.0)
	if g > 0.0 and g < 1.0:
		var gx := pos.x - 20.0 + (sz.x + 40.0) * g
		for i in 6:
			var x := gx - i * 2.0
			draw_line(Vector2(x + 10.0, pos.y + 6.0), Vector2(x - 6.0, pos.y + sz.y - 6.0), Color(1, 1, 1, (0.35 - i * 0.05) * fout), 1.0)
	_rule_and_subs(pos.y + sz.y + 10.0, fout)

func _draw_words(e: float, fout: float) -> void:
	var fh: Font = Game.font_serif
	var y0 := 96.0 + (1.0 - e) * 8.0
	if head != "":
		var hw := fh.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(fh, Vector2(240.0 - hw / 2.0, y0 - 30.0), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.86, 0.3, 0.26, e * fout))
		for sx in [-1.0, 1.0]:
			var x0: float = 240.0 + sx * (hw / 2.0 + 8.0)
			draw_line(Vector2(x0, y0 - 34.0), Vector2(x0 + sx * 40.0 * e, y0 - 34.0), Color(0.6, 0.18, 0.16, e * fout), 1.0)
	var sz := 30
	var w := fh.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if w > 420.0:
		sz = int(sz * 420.0 / w)
		w = fh.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var bp := Vector2(240.0 - w / 2.0, y0)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 2)]:
		draw_string(fh, bp + o, big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.02, 0.0, 0.0, e * fout))
	draw_string(fh, bp, big, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.86, 0.86, 0.9, e * fout))
	# a glint across the letters
	var g := clampf((t - 1.2) / 0.9, 0.0, 1.0)
	if g > 0.0 and g < 1.0:
		var gx := bp.x - 20.0 + (w + 40.0) * g
		for i in 6:
			draw_line(Vector2(gx - i * 2.0 + 8.0, y0 - sz * 0.8), Vector2(gx - i * 2.0 - 4.0, y0 + 2.0), Color(1, 1, 1, (0.3 - i * 0.045) * fout), 1.0)
	_rule_and_subs(y0 + 12.0, fout)

func _rule_and_subs(y: float, fout: float) -> void:
	var s := clampf((t - 1.0) / 0.8, 0.0, 1.0) * fout
	var lw := 150.0 * s
	draw_line(Vector2(240.0 - lw / 2.0, y), Vector2(240.0 + lw / 2.0, y), Color(0.78, 0.62, 0.35, s), 1.0)
	draw_rect(Rect2(237, y - 2, 5, 5), Color(0.63, 0.11, 0.13, s))
	var f: Font = Game.font_serif
	if sub != "":
		var w := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(f, Vector2(240.0 - w / 2.0 + 1.0, y + 17.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0, 0, 0, s))
		draw_string(f, Vector2(240.0 - w / 2.0, y + 16.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.85, 0.6, s))
	if sub2 != "":
		var fs: Font = Game.font_s
		var w2 := fs.get_string_size(sub2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(fs, Vector2(240.0 - w2 / 2.0, y + 30.0), sub2, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.68, 0.58, s * 0.9))
