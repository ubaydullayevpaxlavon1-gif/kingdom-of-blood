extends "res://scripts/companion.gd"
## One of the Captain's men (MISSION II). Fights and follows like Sergeant Doran, or waits where he is told to.
var nm := "Royal Soldier"
func _ready() -> void:
	super._ready()
	remove_from_group("companion")
	add_to_group("crew")
	title_n = nm
	npc_name = nm

func _physics_process(dt: float) -> void:
	super._physics_process(dt)
	if bubble == "Not yet... I'm still with you.": bubble = "Still standing, sir."
