extends SceneTree
## Verifies Eremerth Stone Forest Phase 2 (First Half, Rooms 1-5 + Hallingbough North Exit):
## - All 5 room scenes load with music = "dark_forest", fog-of-war (not pre-charted),
##   and dungeon_group_of() == "northern_forest".
## - Hallingbough Field (fields_threshold) has Door_forest -> forest_trailhead.tscn & from_forest entry (Village does not).
## - Save Terminal #1 in Collapsed Courtyard, Marble Bag plate in Sunken Mainline,
##   and Winch-Hook anchors in Trailhead, Courtyard, Junction, and Lift Maintenance Room.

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
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	var host := Node3D.new()
	root.add_child(host)

	var ft_scn := load("res://scenes/field/rooms/fields_threshold.tscn") as PackedScene
	check(ft_scn != null, "fields_threshold.tscn loads")
	if ft_scn:
		var ft := ft_scn.instantiate() as FieldRoom
		host.add_child(ft)
		var df_t := ft.get_node_or_null("Doors/Door_forest") as FieldDoor
		check(df_t != null and df_t.to_room.ends_with("forest_trailhead.tscn"), "Hallingbough Field Door_forest -> forest_trailhead.tscn")
		check(ft.get_node_or_null("Entries/from_forest") != null, "Hallingbough Field has from_forest entry")
		ft.queue_free()

	var hb_scn := load("res://scenes/field/rooms/hallingbough_village.tscn") as PackedScene
	check(hb_scn != null, "hallingbough_village.tscn loads")
	if hb_scn:
		var hb := hb_scn.instantiate() as FieldRoom
		host.add_child(hb)
		var df := hb.get_node_or_null("Doors/Door_forest") as FieldDoor
		check(df == null, "Hallingbough Village has no duplicate Door_forest")
		check(hb.get_node_or_null("Entries/from_forest") == null, "Hallingbough Village has no duplicate from_forest entry")
		hb.queue_free()

	var rooms := [
		"res://scenes/field/rooms/forest_trailhead.tscn",
		"res://scenes/field/rooms/forest_courtyard.tscn",
		"res://scenes/field/rooms/forest_pipes.tscn",
		"res://scenes/field/rooms/forest_junction.tscn",
		"res://scenes/field/rooms/forest_lift_room.tscn",
	]
	for path in rooms:
		check(not FieldState.is_map_pre_charted(path), "%s starts under fog of war" % path.get_file())
		check(FieldState.dungeon_group_of(path) == "northern_forest", "%s maps to northern_forest group" % path.get_file())
		var ps := load(path) as PackedScene
		check(ps != null, "%s loads" % path.get_file())
		if ps == null:
			continue
		var r := ps.instantiate() as FieldRoom
		host.add_child(r)
		check(r.music == "dark_forest" and r.dungeon, "%s uses dark_forest music & dungeon=true" % path.get_file())
		if path.ends_with("forest_trailhead.tscn"):
			var r1 := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(r1.size() >= 2, "Trailhead has balcony zip + Overlook Relay #1 (%d)" % r1.size())
		elif path.ends_with("forest_courtyard.tscn"):
			var terms := get_nodes_in_group("talkable").filter(func(n): return r.is_ancestor_of(n) and n.has_meta("save_terminal"))
			check(terms.size() >= 1, "Collapsed Courtyard has Save Terminal #1")
			var r2 := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(r2.size() >= 2, "Collapsed Courtyard has east balcony zip + Overlook Relay #2 (%d)" % r2.size())
		elif path.ends_with("forest_junction.tscn"):
			var r3 := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(r3.size() >= 3, "Flooded Junction has chasm zips + Overlook Relay #3 (%d)" % r3.size())
		elif path.ends_with("forest_pipes.tscn"):
			var plates := get_nodes_in_group("marble_plate").filter(func(n): return r.is_ancestor_of(n))
			check(plates.size() >= 1, "Sunken Mainline has Marble Bag floodgate plate")
		elif path.ends_with("forest_lift_room.tscn"):
			var anchors := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(anchors.size() >= 2, "Lift Maintenance Room has both pull & zip Winch-Hook anchors (%d)" % anchors.size())
		r.queue_free()

	print("FAILS: ", _fails)
	quit()
