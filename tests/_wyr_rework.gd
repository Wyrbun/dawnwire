extends SceneTree
## Verifies Wyr's 4+3 attack & 17-Art story rework:
## - Boss Rush Knight stays untouched (3 attacks, 6 Arts).
## - Story Wyr starts with 4 attacks (Slash, Sweep, Thrust, Guard Strike) and 11 starter Arts;
##   unlearned attacks (Cleave, Feint, Aurora Pulse) and their Arts remain completely invisible.
## - Unlocking learned_cleave / learned_feint / learned_aurora_pulse progressively reveals
##   the learned attacks (with "learned": true) and expands Wyr's Arts to 13 -> 15 -> 17.
## - Counter-Cleaver (starter Art) and Feint shatter enemy Counter stances without punishment.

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
	# 1. Boss Rush Knight stays unchanged (3 attacks, 6 Arts).
	check(Moves.attacks("knight").map(func(m): return m["name"]) == ["Slash", "Thrust", "Guard Strike"],
			"Boss Rush Knight keeps original 3 attacks")
	check(Moves.arts("knight").size() == 6, "Boss Rush Knight keeps original 6 Arts")

	# 2. Story Wyr starts with 4 base attacks (Sweep right below Slash) and 11 starter Arts;
	#    unlearned attacks and their Arts are completely invisible.
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	var wyr := (load("res://scenes/characters/knight.tscn") as PackedScene).instantiate() as Combatant
	root.add_child(wyr)
	wyr.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
	var base_names := Moves.attacks_of(wyr).map(func(m): return m["name"])
	check(base_names == ["Slash", "Sweep", "Thrust", "Guard Strike"],
			"Story Wyr starts with 4 base attacks in order (%s)" % [base_names])
	check(not base_names.has("Cleave") and not base_names.has("Feint") and not base_names.has("Aurora Pulse"),
			"Unlearned attacks are completely invisible")
	var starter_arts := Moves.arts_of(wyr)
	check(starter_arts.size() == 11, "Story Wyr starts with 11 visible/discoverable Arts (got %d)" % starter_arts.size())
	check(starter_arts.any(func(a): return a["name"] == "Counter-Cleaver" and a.get("breaks_counter", false)),
			"Starter pool includes Counter-Cleaver for early Counter-stance answers")
	check(not starter_arts.any(func(a): return a["name"] in ["Sundering Cleave", "Gale Disengage", "Oathblade"]),
			"Arts requiring unlearned attacks are invisible until unlocked")

	# 3. Progressive Act unlocks: Cleave -> Feint -> Aurora Pulse.
	FieldState.set_flag("learned_cleave")
	wyr.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
	check(Moves.attacks_of(wyr).map(func(m): return m["name"]) == ["Slash", "Sweep", "Thrust", "Guard Strike", "Cleave"],
			"Act 1 learned_cleave adds Cleave at the end")
	check(Moves.arts_of(wyr).size() == 13, "Cleave expands Wyr's Arts to 13")

	FieldState.set_flag("learned_feint")
	wyr.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
	check(Moves.attacks_of(wyr).size() == 6 and Moves.arts_of(wyr).size() == 15,
			"Act 2 learned_feint expands Wyr to 6 attacks and 15 Arts")

	FieldState.set_flag("learned_aurora_pulse")
	wyr.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
	check(Moves.attacks_of(wyr).size() == 7 and Moves.arts_of(wyr).size() == 17,
			"Act 3 learned_aurora_pulse expands Wyr to 7 attacks and 17 Arts")

	# 4. In-battle verification: Counter-Cleaver shatters Counter stance without punishment.
	var arena := (load("res://scenes/battle/battle_arena.tscn") as PackedScene).instantiate() as BattleArena
	var enc := Encounter.new()
	enc.party.assign([load("res://scenes/characters/knight.tscn") as PackedScene])
	enc.enemies.assign([load("res://scenes/characters/training_golem.tscn") as PackedScene])
	arena.encounter = enc
	root.add_child(arena)
	await process_frame
	var bwyr := arena.party[0]
	# The story kit comes with the fighter (a plain Boss Rush arena has none).
	bwyr.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
	var golem := arena.enemies[0]
	golem.stance = Skills.Kind.COUNTER
	var hp0 := bwyr.hp
	var cc_art: Dictionary = Moves.arts_of(bwyr).filter(func(a): return a["name"] == "Counter-Cleaver")[0]
	var ok_hit := arena._resolve_combo_hit(bwyr, golem, cc_art, 1.0)
	check(ok_hit and golem.stance == Skills.NONE and bwyr.hp == hp0,
			"Counter-Cleaver shatters enemy Counter stance cleanly with 0 counter damage")

	# 5. Verify repeat-Art fatigue (-15% on duplicate Art) and single-hit Art finisher bonus (+15% when preceded).
	ArtsBook.discover("knight", "Double Slash")
	ArtsBook.discover("knight", "Lunge")
	bwyr.combo_limit = 60.0
	# In reach and with AP to spend (Wyr starts 9 m away), like the other combo tests.
	bwyr.global_position = golem.global_position + Vector3(0, 0, golem.body_radius + 1.0)
	arena.ap = 200
	arena.current_max_ap = 200
	arena._open_combo_bar(golem)
	var s_idx := arena._moves.map(func(m): return m["name"]).find("Slash")
	var t_idx := arena._moves.map(func(m): return m["name"]).find("Thrust")
	arena._add_to_combo(s_idx)
	arena._add_to_combo(s_idx)
	arena._add_to_combo(s_idx)
	arena._add_to_combo(s_idx)
	check(arena._plan.size() == 2 and not arena._plan[0]["move"].get("_repeat_art", false)
			and arena._plan[1]["move"].get("_repeat_art", false),
			"Second Double Slash in the same bar is flagged for -15% repeat-Art fatigue")
	arena._open_combo_bar(golem)
	arena._add_to_combo(s_idx)
	arena._add_to_combo(s_idx)
	arena._add_to_combo(s_idx)
	arena._add_to_combo(t_idx)
	check(arena._plan.size() == 2 and arena._plan[1]["move"]["name"] == "Lunge"
			and arena._plan[1]["move"].get("_combo_finisher_bonus", false),
			"Single-hit Lunge after Double Slash gets +15% combo finisher bonus")

	# 6. Verify Sweep, Vanguard Cross, Bulwark Slam & Shield Wall are SELF_CIRCLE centered on Wyr.
	var sweep_m: Dictionary = Moves.attacks_of(bwyr).filter(func(m): return m["name"] == "Sweep")[0]
	var vc_m: Dictionary = Moves.arts_of(bwyr).filter(func(a): return a["name"] == "Vanguard Cross")[0]
	var bs_m: Dictionary = Moves.arts_of(bwyr).filter(func(a): return a["name"] == "Bulwark Slam")[0]
	var sw_m: Dictionary = Moves.arts_of(bwyr).filter(func(a): return a["name"] == "Shield Wall")[0]
	check(int(sweep_m["area"]) == Moves.Area.SELF_CIRCLE and int(vc_m["area"]) == Moves.Area.SELF_CIRCLE
			and int(bs_m["area"]) == Moves.Area.SELF_CIRCLE and int(sw_m["area"]) == Moves.Area.SELF_CIRCLE,
			"Sweep, Vanguard Cross, Bulwark Slam & Shield Wall all use SELF_CIRCLE centered on Wyr")
	# Sweep pulls an enemy within radius inward toward Wyr (attacker).
	var before_gap := bwyr.global_position.distance_to(golem.global_position)
	var pull_pos := bwyr.global_position + Vector3(0, 0, -(bwyr.body_radius + golem.body_radius + 1.8))
	golem.global_position = pull_pos
	var d0 := bwyr.global_position.distance_to(golem.global_position)
	arena._combo_target = golem
	arena._resolve_combo_hit(bwyr, golem, sweep_m, 1.0)
	var d1 := bwyr.global_position.distance_to(golem.global_position)
	check(d1 < d0 - 0.1, "Sweep pulls hit foe inward toward Wyr (%.2f -> %.2f m)" % [d0, d1])
	var _unused_gap := before_gap

	arena.queue_free()
	wyr.queue_free()
	print("FAILS: ", _fails)
	quit()
