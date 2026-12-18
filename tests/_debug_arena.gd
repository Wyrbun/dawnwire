extends SceneTree
## Verifies the Debug Combat Sandbox Room:
## - Launches cleanly via PrologueChapters ("[DEBUG] Combat Sandbox Room") at Lv 8 with 2,000 Marks
## - Spawns all 5 stations (Combat Director, Drill Master, Master Trader, Roster Clerk, Terminal)
## - Live party switching via FieldScene.rebuild_party() across 1-, 2-, 3-, and 4-member presets
## - Level-up helper, grant_all_equipment(), and every referenced enemy .tscn path loads cleanly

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
	# 1. Verify Debug Sandbox chapter entry & setup.
	var idx := PrologueChapters.names().find("[DEBUG] Combat Sandbox Room")
	check(idx == 0, "Debug Combat Sandbox Room is first in PrologueChapters")
	FieldScene.fights_on = false
	PrologueChapters.start(self, idx)
	for _k in 20:
		await process_frame

	var f: FieldScene = null
	for c in root.get_children():
		if c is FieldScene:
			f = c
	check(f != null and f.room_path.ends_with("debug_arena.tscn"), "Debug Combat Sandbox scene loaded")
	check(PartyLevels.now() == 8 and FieldState.marks == 2000,
			"Sandbox starts at Lv %d with %d Marks" % [PartyLevels.now(), FieldState.marks])
	check(f.party.size() == 2, "Sandbox starts with Wyr + Estar (size %d)" % f.party.size())

	var decor: DebugArenaDecor = f.room.get_node("Decor")
	for key in ["spawner", "trainer", "trader", "roster", "terminal", "director"]:
		check(decor.people.has(key) and (decor.people[key] as Node).has_meta("on_talk"),
				"Station '%s' spawned and wired" % key)

	# 2. Verify live party presets (Solo -> Quad -> Prologue -> Estar).
	for pid in ["solo", "quad_balanced", "prologue", "estar"]:
		var pre := DebugArenaDecor.party_preset(pid)
		f.rebuild_party(pre["party"], pre["names"], pre["looks"])
		await process_frame
		check(f.party.size() == (pre["party"] as Array).size(),
				"Preset '%s' rebuilt live FieldWalkers cleanly (size %d)" % [pid, f.party.size()])

	# 3. Verify level up & grant_all_equipment().
	DebugArenaDecor.set_party_level(15)
	check(PartyLevels.now() == 15, "Drill Master set_party_level(15) sets Lv 15")
	DebugArenaDecor.grant_all_equipment()
	check(FieldState.owned.has("warden_cleaver") and FieldState.owned.has("vanguards_vambrace")
			and FieldState.owned.has("resonance_scepter"),
			"grant_all_equipment() adds all passive weapons, armours, and accessories")

	# 4. Verify every enemy scene used by Combat Director loads cleanly.
	var enemy_scenes := [
		"training_golem.tscn", "defective_sentry.tscn", "haywire_automaton.tscn",
		"brush_stalker.tscn", "stray_relay_drone.tscn", "ironback_ram.tscn",
		"goblin_fighter.tscn", "bandit_arcanist.tscn", "ogre_warrior.tscn",
		"vine_stalker.tscn", "relay_sentinel.tscn", "concrete_brute.tscn",
		"tahba_monk.tscn", "kobold_archer.tscn", "orc_shaman.tscn",
		"stone_golem.tscn", "living_armor.tscn", "dragon_hatchling.tscn", "gale_maw.tscn",
	]
	var missing: Array[String] = []
	for es in enemy_scenes:
		if load("res://scenes/characters/" + es) == null:
			missing.append(es)
	check(missing.is_empty(), "All %d enemy/boss scenes load cleanly (missing: %s)" % [enemy_scenes.size(), str(missing)])

	# 5. Verify Quick-Warp transitions cleanly via FieldScene.go_to(..., true).
	await f.go_to("res://scenes/field/rooms/hallingbough_village.tscn", "from_threshold", true)
	check(f.room_path.ends_with("hallingbough_village.tscn") and not f.changing and not f.in_scene,
			"Quick-Warp via FieldScene.go_to(..., true) loads destination cleanly and restores control")

	print("FAILS: ", _fails)
	quit()
