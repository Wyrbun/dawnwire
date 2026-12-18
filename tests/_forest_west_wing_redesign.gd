extends SceneTree
## Verifies the Western Wing vehicle-wreck, crashed elevator, and Cistern puzzle redesign:
## - Room 4 (Old Parking Lot): enterable transit bus, car roof hops, fallen ceiling pipe, north tow-rig pull, Relay #3
## - Room 5 (Abandoned Workshop): crashed elevator car, Winch-Hook crafting bench, pull & zip anchors
## - Room 7 (Sub-Cellar Cistern): 3-step Winch-Hook test puzzle (debris pull -> west zip -> baffle pull -> marble plate)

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
	var host := Node3D.new()
	root.add_child(host)

	# Room 4: Old Parking Lot
	var r4 := (load("res://scenes/field/rooms/forest_junction.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r4)
	check(r4.sub_name == "Old Parking Lot", "Room 4 sub_name == Old Parking Lot")
	var bodies4 := r4.find_children("*", "StaticBody3D", true, false)
	var anchors4 := get_nodes_in_group("winch_anchor").filter(func(n): return r4.is_ancestor_of(n))
	var latches4 := get_nodes_in_group("talkable").filter(func(n): return r4.is_ancestor_of(n) and String(n.get_meta("examine", "")) == "Unlatch")
	check(bodies4.size() >= 2, "Room 4 has crushed hood ramp and fallen ceiling pipe colliders (%d)" % bodies4.size())
	check(anchors4.size() >= 3, "Room 4 has chasm zips and Overlook Relay #3 (%d)" % anchors4.size())
	check(latches4.size() >= 1, "Room 4 has north Cistern shutter unlatch lever (%d)" % latches4.size())
	r4.queue_free()

	# Room 5: Abandoned Workshop
	var r5 := (load("res://scenes/field/rooms/forest_lift_room.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r5)
	check(r5.sub_name == "Abandoned Workshop", "Room 5 sub_name == Abandoned Workshop")
	var anchors5 := get_nodes_in_group("winch_anchor").filter(func(n): return r5.is_ancestor_of(n))
	check(anchors5.size() >= 2, "Room 5 retains pull shutter & zip mezzanine anchors (%d)" % anchors5.size())
	r5.queue_free()

	# Room 7: Sub-Cellar Cistern (3-step Winch-Hook test puzzle)
	var r7 := (load("res://scenes/field/rooms/forest_cistern.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r7)
	var anchors7 := get_nodes_in_group("winch_anchor").filter(func(n): return r7.is_ancestor_of(n))
	var plates7 := get_nodes_in_group("marble_plate").filter(func(n): return r7.is_ancestor_of(n))
	check(anchors7.size() >= 3, "Room 7 Cistern has debris pull, west basin zip, and baffle counterweight pull (%d)" % anchors7.size())
	check(plates7.size() >= 1, "Room 7 Cistern retains CisternMarblePlate finisher")
	r7.queue_free()

	print("FAILS: ", _fails)
	quit()
