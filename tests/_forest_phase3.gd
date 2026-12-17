extends SceneTree
## Verifies Eremerth Stone Forest Phase 3 (Rooms 6-9, Courtyard 3-Relay Seal Gate,
## Save Terminal #2 in Skyway, Winch-Hook "lighter thing moves" enemy weight check):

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

	# 1. All 4 new Phase 3 rooms load cleanly under fog of war with dark_forest music.
	var rooms := [
		"res://scenes/field/rooms/forest_shaft.tscn",
		"res://scenes/field/rooms/forest_cistern.tscn",
		"res://scenes/field/rooms/forest_balconies.tscn",
		"res://scenes/field/rooms/forest_skyway.tscn",
	]
	for path in rooms:
		check(not FieldState.is_map_pre_charted(path), "%s starts under fog of war" % path.get_file())
		check(FieldState.dungeon_group_of(path).begins_with("northern_forest"), "%s maps to northern_forest zone" % path.get_file())
		var ps := load(path) as PackedScene
		check(ps != null, "%s loads" % path.get_file())
		if ps == null:
			continue
		var r := ps.instantiate() as FieldRoom
		host.add_child(r)
		check(r.music == "dark_forest" and r.dungeon, "%s uses dark_forest & dungeon=true" % path.get_file())
		if path.ends_with("forest_shaft.tscn"):
			var anchors := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			var has_pull := anchors.any(func(n: Node) -> bool: return String(n.get_meta("kind", "")) == "pull")
			check(anchors.size() >= 2 and has_pull, "Counterweight Shaft has climb zips and light (pull) counterweight cart")
		elif path.ends_with("forest_cistern.tscn"):
			var plates := get_nodes_in_group("marble_plate").filter(func(n): return r.is_ancestor_of(n))
			var anchors := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(plates.size() >= 1 and anchors.size() >= 1, "Sub-Cellar Cistern has debris-plug pull + marble switch")
		elif path.ends_with("forest_balconies.tscn"):
			var anchors := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(anchors.size() >= 6, "Overgrown Balconies has chained rooftop zip anchors (%d)" % anchors.size())
		elif path.ends_with("forest_skyway.tscn"):
			var terms := get_nodes_in_group("talkable").filter(func(n): return r.is_ancestor_of(n) and n.has_meta("save_terminal"))
			var plates := get_nodes_in_group("marble_plate").filter(func(n): return r.is_ancestor_of(n))
			var anchors := get_nodes_in_group("winch_anchor").filter(func(n): return r.is_ancestor_of(n))
			check(terms.size() >= 1, "Skyway Crossing has Save Terminal #2 (EREMERTH 02)")
			check(plates.size() >= 1 and anchors.size() >= 1, "Skyway Crossing has girder pull + marble bridge latch")
		r.queue_free()

	# 2. Verify Courtyard north seal gate opens automatically when all 3 relays are set.
	FieldState.set_flag("forest_relay_1")
	FieldState.set_flag("forest_relay_2")
	FieldState.set_flag("forest_relay_3")
	var fc_ps := load("res://scenes/field/rooms/forest_courtyard.tscn") as PackedScene
	var fc := fc_ps.instantiate() as FieldRoom
	host.add_child(fc)
	var dec := fc.get_node("Decor") as ForestDecor
	check(dec._north_seal_gate_solid != null and not dec._north_seal_gate_solid.use_collision, "Courtyard north bulkhead opens when 3/3 relays are set")
	check(fc.get_node_or_null("Doors/Door_balconies") != null, "Courtyard has Door_balconies")
	check(fc.get_node_or_null("Doors/Door_shaft") == null, "Courtyard no longer has non-Euclidean east Door_shaft")
	check(fc.get_node_or_null("Doors/Door_cistern") != null, "Courtyard has Door_cistern")
	fc.queue_free()

	# 3. Verify Winch-Hook enemy weight rule (heavy pulls Wyr; light yanks enemy).
	var brute_e := FieldEnemy.new()
	brute_e.fighter_scene = load("res://scenes/characters/concrete_brute.tscn")
	var stalk_e := FieldEnemy.new()
	stalk_e.fighter_scene = load("res://scenes/characters/vine_stalker.tscn")
	check(FieldTools.is_heavy_enemy(brute_e), "Concrete Brute classified as heavy (pulls Wyr in)")
	check(not FieldTools.is_heavy_enemy(stalk_e), "Vine Stalker classified as light (yanked toward Wyr)")
	brute_e.free()
	stalk_e.free()

	print("FAILS: ", _fails)
	quit()
