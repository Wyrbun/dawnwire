extends SceneTree

var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		fails += 1
	else:
		print("OK   " + msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	check(CampTalks.SCENES.size() == 9, "CampTalks has all 9 Act 1 scenes")
	check(CampTalks.next_ready().is_empty(), "No talk ready before milestone flags")

	# Pass 1 milestones: Hallingbough night -> Forest relay -> Overlook post-Tahba
	FieldState.set_flag("hallingbough_inn_recap")
	check(CampTalks.next_ready("terminal").is_empty(), "hallingbough_night (Inn-only) never bleeds into Save Terminals")
	var s1 := CampTalks.next_ready("inn")
	check(String(s1.get("id", "")) == "hallingbough_night", "hallingbough_night unlocks at Inns on hallingbough_inn_recap")
	check(bool(s1.get("aurora_only", false)) == true, "hallingbough_night is aurora_only (teal dot)")
	CampTalks.mark_seen(s1)
	check(CampTalks.next_ready().is_empty(), "hallingbough_night drains after mark_seen")

	FieldState.set_flag("forest_relay_1")
	check(String(CampTalks.next_ready("terminal").get("id", "")) == "forest_relay_talk", "forest_relay_talk is eligible at Save Terminals")
	CampTalks.mark_seen(CampTalks.next_ready("terminal"))

	# Shared milestone drains one at a time (cairnwell_group -> cairnwell_night)
	FieldState.set_flag("cairnwell_ruins_done")
	var c1 := CampTalks.next_ready()
	check(String(c1.get("id", "")) == "cairnwell_group", "cairnwell_group fires first on cairnwell_ruins_done")
	CampTalks.mark_seen(c1)
	var c2 := CampTalks.next_ready()
	check(String(c2.get("id", "")) == "cairnwell_night", "cairnwell_night fires second (one per trigger)")
	CampTalks.mark_seen(c2)

	# Act 2 lockout hides aurora_only scenes (no teal dot) while allowing group scenes
	FieldState.set_flag("tahba_conduit_done")
	FieldState.set_flag("act2_aurora_lost")
	var t1 := CampTalks.next_ready()
	check(String(t1.get("id", "")) == "tahba_group", "Group scene still eligible under act2_aurora_lost")
	CampTalks.mark_seen(t1)
	check(CampTalks.next_ready().is_empty(), "tahba_cold_night (aurora_only) locked out by act2_aurora_lost")

	print("FAILS: ", fails)
	quit(fails)
