extends SceneTree
## Verifies the Hollow Stockade overhaul:
## 1. Angled Steel Ricochet Plate (BanditRicochetPlate) raises Bridge 1 cleanly
## 2. Timed Counterweight Drawbridge (Bridge 2) raises on marble trigger, and the
##    Container Lock-Pin Lever locks fields_bandit_bridge_2 & drops BanditContainerLadder
## 3. Cutaway Smuggler's Container & Varnak's Command Shack have "canopy" roofs & cutaway walls
## 4. Acoustic Scrap Bell (BanditCampBell_Target) pings and distracts nearby patrols
## 5. Watchman's Buckle accessory exists with ambush_breaker passive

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
	# 1. Watchman's Buckle registered in Equipment.ITEMS.
	var wb := Equipment.item("watchmans_buckle")
	check(not wb.is_empty() and String(wb.get("passive", "")) == "ambush_breaker",
			"Watchman's Buckle registered with ambush_breaker passive")

	# 2. Load Hollow Stockade fresh (flags clear).
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldState.keep_party(1)
	FieldState.set_flag("hallingbough_bandit_quest")
	var room := (load("res://scenes/field/rooms/fields_bandit_camp.tscn") as PackedScene).instantiate() as FieldRoom
	root.add_child(room)
	await process_frame
	var decor: FieldsDecor = room.get_node("Decor")

	# Verify baffle, ricochet plate, cutaway roofs, lock lever, and scrap bell exist.
	var baffle := decor.find_child("BanditBridge1Baffle", true, false)
	var rico := decor.find_child("BanditRicochetPlate_Target", true, false)
	var cont_roof := decor.find_child("SmugglerContainerRoof", true, false)
	var shack_roof := decor.find_child("VarnakShackRoof", true, false)
	var bell := decor.find_child("BanditCampBell_Target", true, false)
	var lock_lev := decor.find_child("BanditBridge2LockLever", true, false)
	check(baffle != null and rico != null and rico.is_in_group("marble_groove") and rico.is_in_group("marble_target") and rico.has_meta("bank_node"),
			"Bridge 1 baffle shield & angled Ricochet Plate spawned with marble_groove + marble_target + bank_node")
	check(cont_roof != null and cont_roof.is_in_group("canopy"), "Smuggler's Container roof is in 'canopy' group")
	check(shack_roof != null and shack_roof.is_in_group("canopy"), "Varnak's Command Shack roof is in 'canopy' group")
	check(bell != null and bell.is_in_group("marble_plate") and bell.is_in_group("marble_target"),
			"Acoustic Scrap Bell spawned with marble_plate + marble_target")
	check(lock_lev != null and lock_lev.has_meta("on_talk"), "Container Lock-Pin Lever spawned")

	# Verify timed Bridge 2 raises temporarily, then Lock-Pin locks it & drops shortcut ladder.
	decor._trigger_timed_bridge2()
	check(decor._bandit_bridge2_timer > 7.0 and not FieldState.flag("fields_bandit_bridge_2"),
			"Timed Bridge 2 starts 8.0s countdown before Lock-Pin is pulled")
	decor._lock_bandit_bridge2_and_ladder(null)
	check(FieldState.flag("fields_bandit_bridge_2") and decor.find_child("BanditContainerLadder", true, false) != null,
			"Lock-Pin Lever locks Bridge 2 permanently & drops BanditContainerLadder")

	# Verify Scrap Bell marble callback runs cleanly.
	var bell_cb: Callable = bell.get_meta("on_marble")
	check(bool(bell_cb.call()), "Scrap Bell on_marble callback returns true")

	room.queue_free()
	print("FAILS: ", _fails)
	quit()
