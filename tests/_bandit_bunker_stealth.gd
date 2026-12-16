extends SceneTree
## Verifies the tightened Bandit Bunker (F5-F1) stealth & cutaway overhaul:
## 1. F5 spawns CellGuard + StairSentry blocking the stairwell, plus tutorial Copper Conduit Resonator
## 2. F4 spawns DormHallPatrol + WestDormGuard + DormLookout, cutaway partitions & 2 Copper Conduits
## 3. F3 spawns MessPatrolSouth + MessPatrolNorth + MessStairGuard, 3 Sound Traps & 3 Copper Conduits
## 4. F1 spawns cutaway Security Booth ("canopy" roof), VarnakTacticalNotes & emergency supply chest
## 5. FieldEnemy.investigate() reliably accepts a 5.6s conduit lure from 11.5m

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
	FieldState.keep_party(1)
	FieldState.set_flag("hallingbough_bandit_quest")
	FieldState.set_flag("fields_bandit_hatch_open")
	FieldState.set_flag("bandit_wyr_entered_bunker")
	FieldState.set_flag("bandit_estar_stealth")

	# Floor 5: Holding Cells
	var f5 := (load("res://scenes/field/rooms/bandit_bunker_f5.tscn") as PackedScene).instantiate() as FieldRoom
	root.add_child(f5)
	await process_frame
	var d5: BanditBunkerDecor = f5.get_node("Decor")
	var e5 := f5.enemies()
	check(e5.any(func(e): return e.name == "CellGuard") and e5.any(func(e): return e.name == "StairSentry"),
			"F5 spawns both CellGuard and stairwell-blocking StairSentry")
	check(d5._spark_resonators.size() >= 1, "F5 spawns tutorial Copper Conduit Resonator (%d)" % d5._spark_resonators.size())
	var sentry: FieldEnemy = e5.filter(func(e): return e.name == "StairSentry")[0]
	var pull_pt: Vector3 = d5.to_global(Vector3(d5._spark_resonators[0]["pull"]))
	check(sentry.investigate(pull_pt, 5.6, 12.0), "F5 StairSentry hears the Copper Conduit Resonator lure cleanly")
	f5.queue_free()

	# Floor 4: Dormitories
	var f4 := (load("res://scenes/field/rooms/bandit_bunker_f4.tscn") as PackedScene).instantiate() as FieldRoom
	root.add_child(f4)
	await process_frame
	var d4: BanditBunkerDecor = f4.get_node("Decor")
	var e4 := f4.enemies()
	check(e4.size() == 3 and e4.any(func(e): return e.name == "WestDormGuard"),
			"F4 spawns DormHallPatrol, WestDormGuard & DormLookout (%d guards)" % e4.size())
	check(d4._spark_resonators.size() == 2, "F4 spawns West & East Copper Conduit Resonators (%d)" % d4._spark_resonators.size())
	f4.queue_free()

	# Floor 3: Mess Hall
	var f3 := (load("res://scenes/field/rooms/bandit_bunker_f3.tscn") as PackedScene).instantiate() as FieldRoom
	root.add_child(f3)
	await process_frame
	var d3: BanditBunkerDecor = f3.get_node("Decor")
	var e3 := f3.enemies()
	check(e3.size() == 3 and e3.any(func(e): return e.name == "MessStairGuard"),
			"F3 spawns MessPatrolSouth, MessPatrolNorth & MessStairGuard (%d guards)" % e3.size())
	check(d3._sound_traps.size() == 3 and d3._spark_resonators.size() == 3,
			"F3 spawns 3 metal-tray Sound Traps & 3 Copper Conduit Resonators")
	f3.queue_free()

	# Floor 1: Terminal Hall cutaway booth & tactical intel
	var f1 := (load("res://scenes/field/rooms/bandit_bunker_f1.tscn") as PackedScene).instantiate() as FieldRoom
	root.add_child(f1)
	await process_frame
	var d1: BanditBunkerDecor = f1.get_node("Decor")
	var roof := d1.find_child("BunkerF1BoothRoof", true, false)
	var notes := d1.find_child("VarnakTacticalNotes", true, false)
	var chest := d1.find_child("Chest_bunker_f1_supply_chest", true, false)
	check(roof != null and roof.is_in_group("canopy") and notes != null and chest != null,
			"F1 spawns cutaway Security Booth ('canopy' roof), Varnak tactical notes & supply locker chest")
	f1.queue_free()

	print("FAILS: ", _fails)
	quit()
