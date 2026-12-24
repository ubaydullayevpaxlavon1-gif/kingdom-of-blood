extends Node
## Web edition only: the game arrives in parts. The menu comes first; the opening, the world, then sound and effects
## are fetched by the page (web shell, window.KOB) while the player is already looking at something.
## 1 = opening and loading paintings · 2 = the world · 3 = sounds and music · 4 = effects and voices

signal arrived(n: int)
const LAST := 4
var n := 0
var kob

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	kob = JavaScriptBridge.get_interface("KOB")
	if kob == null: n = LAST          # an all-in-one build

func _process(_dt: float) -> void:
	if n >= LAST:
		set_process(false)
		return
	if int(kob.ready) <= n: return
	var buf: PackedByteArray = JavaScriptBridge.js_buffer_to_packed_byte_array(kob.take(n + 1))
	var path := "/tmp/kob_%d.pck" % (n + 1)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		path = "user://kob_%d.pck" % (n + 1)
		f = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(buf)
	f.close()
	if not ProjectSettings.load_resource_pack(path): push_error("pack %d will not open" % (n + 1))
	n += 1
	print("part ", n, " in after ", Time.get_ticks_msec(), " ms")
	arrived.emit(n)

## How much of everything up to part k is here, 0..1.
func progress(k: int) -> float:
	if n >= k or kob == null: return 1.0
	return clampf(float(kob.progress(k)), 0.0, 1.0)
