extends SceneTree
## Verifies Eremerth Stone Forest Phase 4 (High Overlook Plaza, Tahba Ring-Out Duel,
## ArchitectCircuit puzzle, Frontier Crawler Eremerth stop, and Journal report):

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

	# 1. Skyway connects north to High Overlook Plaza.
	var sky_ps := load("res://scenes/field/rooms/forest_skyway.tscn") as PackedScene
	check(sky_ps != null, "forest_skyway.tscn loads")
	if sky_ps:
		var sky := sky_ps.instantiate() as FieldRoom
		host.add_child(sky)
		var door := sky.get_node_or_null("Doors/Door_overlook") as FieldDoor
		check(door != null and door.to_room.ends_with("forest_overlook.tscn"), "Skyway Door_overlook -> forest_overlook.tscn")
		sky.queue_free()

	# 2. High Overlook Plaza scene loads under fog-of-war with dark_forest music.
	var ov_path := "res://scenes/field/rooms/forest_overlook.tscn"
	check(not FieldState.is_map_pre_charted(ov_path), "forest_overlook starts under fog of war")
	check(FieldState.dungeon_group_of(ov_path) == "northern_forest_upper", "forest_overlook maps to northern_forest_upper")
	var ov_ps := load(ov_path) as PackedScene
	check(ov_ps != null, "forest_overlook.tscn loads")
	if ov_ps:
		var ov := ov_ps.instantiate() as FieldRoom
		host.add_child(ov)
		check(ov.music == "dark_forest" and ov.dungeon, "High Overlook uses dark_forest & dungeon=true")
		check(ov.get_node_or_null("Entries/from_skyway") != null and ov.get_node_or_null("Entries/from_border_gate") != null,
				"High Overlook has from_skyway & from_border_gate entries")
		var d_bg := ov.get_node_or_null("Doors/Door_border_gate") as FieldDoor
		check(d_bg != null and d_bg.to_room.ends_with("forest_border_gate.tscn"), "High Overlook Door_border_gate -> forest_border_gate.tscn")
		ov.queue_free()

	# 2b. Northern Border Road (enemy-free descent room + ground-level Crawler stop).
	var bg_path := "res://scenes/field/rooms/forest_border_gate.tscn"
	var bg_ps := load(bg_path) as PackedScene
	check(bg_ps != null, "forest_border_gate.tscn loads")
	if bg_ps:
		var bg := bg_ps.instantiate() as FieldRoom
		host.add_child(bg)
		check(bg.enemies().is_empty(), "Northern Border Road has 0 enemies")
		check(bg.get_node_or_null("Entries/from_overlook") != null and bg.get_node_or_null("Entries/from_transport") != null,
				"Northern Border Road has from_overlook & from_transport entries")
		var d_ov := bg.get_node_or_null("Doors/Door_overlook") as FieldDoor
		check(d_ov != null and d_ov.to_room.ends_with("forest_overlook.tscn"), "Northern Border Road Door_overlook -> forest_overlook.tscn")
		bg.queue_free()

	# 3. ArchitectCircuit puzzle: wall hit resets cleanly, timer expiry resets cleanly, reaching goal emits solved.
	var circ := ArchitectCircuit.new()
	host.add_child(circ)
	circ.load_map(0)
	check(circ.pulse == Vector2i(0, 2) and circ.goal == Vector2i(9, 2), "ArchitectCircuit map 0 start & goal parsed")
	# Steer up into wall at (0, 2) -> (0, 1) -> (0, 0) -> (0, -1) out-of-bounds resets cleanly.
	circ.steer(Vector2i(0, -1))
	circ.step_pulse()
	circ.step_pulse()
	var res_wall := circ.step_pulse()
	check(res_wall == "reset" and circ.pulse == Vector2i(0, 2), "ArchitectCircuit resets cleanly on boundary hit")
	# Simulate timer expiry -> restarts cleanly.
	circ.time_left = 0.05
	circ._process(0.1)
	check(circ.time_left >= ArchitectCircuit.TIME_LIMIT - 0.1 and circ.pulse == Vector2i(0, 2), "ArchitectCircuit restarts cleanly on timer expiry")
	# Direct step onto goal emits solved.
	var got_solved := [false]
	circ.solved.connect(func(): got_solved[0] = true)
	circ.pulse = Vector2i(8, 2)
	circ.dir = Vector2i(1, 0)
	circ.queued_dir = Vector2i(1, 0)
	var res_goal := circ.step_pulse()
	check(res_goal == "goal" and got_solved[0], "ArchitectCircuit emits solved on reaching Platform Node")
	circ.queue_free()

	# 4. Frontier Crawler Eremerth stop & Journal report unlock on won_forest_tahba.
	var before_ids := TransportService.unlocked_towns().map(func(t): return String(t["id"]))
	check(not before_ids.has("eremerth"), "Eremerth Crawler stop locked before Tahba")
	FieldState.set_flag("geldast_audience")
	FieldState.set_flag("won_forest_tahba")
	var after_ids := TransportService.unlocked_towns().map(func(t): return String(t["id"]))
	check(after_ids.has("eremerth"), "Eremerth Crawler stop unlocked after won_forest_tahba")
	var goals := Journal.goals()
	check(not goals.is_empty() and String(goals[0][0]) == "Beyond the Northern Border", "Journal updates goal after Tahba")
	var has_report := Journal.REPORTS.any(func(r): return String(r[0]) == "won_forest_tahba")
	check(has_report, "Journal has Eremerth Stone Forest report for won_forest_tahba")

	print("FAILS: ", _fails)
	quit()
