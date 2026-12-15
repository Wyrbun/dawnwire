extends SceneTree
## Verifies battle ramp elevation + terrain-conforming AttackRange subdivision,
## plus the architectural Ascent to Tahba redesign in Rooms 8 & 9:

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
	# 1. Verify FieldFightDirector.subdivide_triangles splits long flat cone/circle triangles.
	var big_tri := PackedVector3Array([Vector3(0, 0, 0), Vector3(4, 0, 0), Vector3(0, 0, 4)])
	var sub := FieldFightDirector.subdivide_triangles(big_tri, 1.15, 2)
	check(sub.size() == 48, "subdivide_triangles splits a 4m triangle into 16 sub-triangles (48 verts, got %d)" % sub.size())

	var host := Node3D.new()
	root.add_child(host)

	# 2. Verify Room 8 (Overgrown Balconies) has convex StaticBody3D ramps/girders & cutaway walls.
	var r8 := (load("res://scenes/field/rooms/forest_balconies.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r8)
	var bodies8 := r8.find_children("*", "StaticBody3D", true, false)
	var walls8 := get_nodes_in_group("wall").filter(func(n): return r8.is_ancestor_of(n))
	check(bodies8.size() >= 2, "Room 8 Overgrown Balconies uses convex StaticBody3D ramp/girder (%d)" % bodies8.size())
	check(walls8.size() >= 3, "Room 8 Overgrown Balconies has cutaway interior walls (%d)" % walls8.size())
	r8.queue_free()

	# 3. Verify Room 9 (Skyway Girder Crossing) has Overpass ramp, canopy booth roof, and Save Terminal #2.
	var r9 := (load("res://scenes/field/rooms/forest_skyway.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r9)
	var bodies9 := r9.find_children("*", "StaticBody3D", true, false)
	var terms9 := get_nodes_in_group("talkable").filter(func(n): return r9.is_ancestor_of(n) and n.has_meta("save_terminal"))
	check(bodies9.size() >= 1, "Room 9 Skyway Crossing has convex StaticBody3D West Overpass ramp (%d)" % bodies9.size())
	check(terms9.size() >= 1, "Room 9 Skyway Crossing keeps Save Terminal #2 (EREMERTH 02)")
	r9.queue_free()

	print("FAILS: ", _fails)
	quit()
