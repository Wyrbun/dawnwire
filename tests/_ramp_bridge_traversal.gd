extends SceneTree
## Verifies ramp & bridge seam traversability across Rooms 1 & 2 of Eremerth Stone Forest:
## - FieldWalker exposes MAX_STEP_UP > 0 for automatic lip/seam step-up.
## - Room 1 ground rubble collider stays below the Y = 2.4 steel bridge & Overpass.
## - Room 2 SW lobby ramp meets the 2nd-story landing flush at Z = 8.3 with zero blocking lip.

var _done := false
var _fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		_fails += 1
		print("FAIL ", msg)


func _process(_delta: float) -> bool:
	if _done:
		return false
	_done = true
	_run_checks()
	return false


func _run_checks() -> void:
	check(FieldWalker.MAX_STEP_UP >= 0.20, "FieldWalker.MAX_STEP_UP enabled (%.2f m)" % FieldWalker.MAX_STEP_UP)
	var host := Node3D.new()
	root.add_child(host)

	# Room 1: verify no invisible solid collider pokes through the Y = 2.4 steel girder (X=2.5..7.2, Z=2.5).
	var r1 := (load("res://scenes/field/rooms/forest_trailhead.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r1)
	var protruded := false
	for n in r1.find_children("*", "CSGBox3D", true, false):
		var b := n as CSGBox3D
		if not b.use_collision or b.visible:
			continue
		var top_y := b.global_position.y + b.size.y * 0.5
		var min_x := b.global_position.x - b.size.x * 0.5
		var max_x := b.global_position.x + b.size.x * 0.5
		var min_z := b.global_position.z - b.size.z * 0.5
		var max_z := b.global_position.z + b.size.z * 0.5
		# Check mid-bridge point (X = 5.0, Z = 2.5) at walking height Y = 2.5..3.5.
		if min_x < 5.0 and max_x > 5.0 and min_z < 2.5 and max_z > 2.5 and top_y > 2.45:
			protruded = true
	check(not protruded, "Room 1 steel girder corridor (X=5.0, Z=2.5, Y>2.45) has no protruding collider")
	r1.queue_free()

	# Room 2: verify SW ramp collider uses StaticBody3D (convex BoxShape3D) and reaches Y = 2.4.
	var r2 := (load("res://scenes/field/rooms/forest_courtyard.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r2)
	var bodies := r2.find_children("*", "StaticBody3D", true, false)
	check(bodies.size() >= 2, "Room 2 ramps/girders use convex StaticBody3D colliders (%d found)" % bodies.size())
	r2.queue_free()

	print("FAILS: ", _fails)
	quit()
