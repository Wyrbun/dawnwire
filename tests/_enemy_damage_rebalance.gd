extends SceneTree
## Verifies enemy damage & mitigation rebalance:
## 1. Softened mitigation curve 65 / (65 + guard) raises physical damage taken by high-DEF
##    Wyr more than low-DEF Estar.
## 2. Stone Forest & Late-Act-1 enemies deal meaningful unparried damage (~11-16% of Lv 8 Wyr's HP).
## 3. Stacked percentage reductions (Brace + Defend + _path_guard) floor at 35% of post-mitigation
##    damage on non-parried hits, while single-action Brace (50%) and Defend remain intact.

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
	check(is_equal_approx(Combatant.MITIGATION_DENOM, 65.0), "Combatant.MITIGATION_DENOM == 65.0")

	var wyr := (load("res://scenes/characters/knight.tscn") as PackedScene).instantiate() as Combatant
	var estar := (load("res://scenes/characters/mage.tscn") as PackedScene).instantiate() as Combatant
	root.add_child(wyr)
	root.add_child(estar)
	PartyStats.apply(wyr, 8)
	PartyStats.apply(estar, 8)
	wyr.defence = 29
	estar.defence = 8
	check(wyr.mitigate(40, false) == ceili(40.0 * 65.0 / 94.0),
			"Lv 8 Wyr (29 DEF) takes %d of 40 physical (~69%%)" % wyr.mitigate(40, false))
	check(estar.mitigate(40, false) == ceili(40.0 * 65.0 / 73.0),
			"Lv 8 Estar (8 DEF) takes %d of 40 physical (~89%%)" % estar.mitigate(40, false))

	# Verify Stone Forest enemy damage bumps.
	var brute := (load("res://scenes/characters/concrete_brute.tscn") as PackedScene).instantiate() as Combatant
	var charge: EnemySkill = brute.skills[1]
	check(charge.skill_name == "Pillar Charge" and charge.damage == 54,
			"Concrete Brute Pillar Charge buffed to 54 raw damage")
	brute.free()

	# Verify 35% stacked guard floor in BattleArena._hurt().
	var arena := (load("res://scenes/battle/battle_arena.tscn") as PackedScene).instantiate() as BattleArena
	var enc := Encounter.new()
	enc.party.assign([load("res://scenes/characters/knight.tscn") as PackedScene, load("res://scenes/characters/mage.tscn") as PackedScene])
	enc.enemies.assign([load("res://scenes/characters/training_golem.tscn") as PackedScene])
	arena.encounter = enc
	root.add_child(arena)
	await process_frame

	var bwyr := arena.party[0]
	# BattleArena._ready() swaps in the Boss Rush round's encounter, so add
	# Estar by hand when the round brings only the Knight.
	if arena.party.size() < 2:
		var extra := (load("res://scenes/characters/mage.tscn") as PackedScene).instantiate() as Combatant
		arena.get_node("Party").add_child(extra)
		arena.party.append(extra)
	var bestar := arena.party[1]
	var golem := arena.enemies[0]
	PartyStats.apply(bwyr, 8)
	bwyr.defence = 29
	bwyr.max_hp = 280
	bwyr.hp = 280
	SkillPaths.equip(bwyr, ["sworn_shield"])
	bestar.global_position = bwyr.global_position + Vector3(1.5, 0, 0)
	SkillPaths.equip(bestar, ["sworn_shield"])

	var post_mit := bwyr.mitigate_share(50, 0.0)
	# Single Brace alone -> 50% of post_mit.
	bwyr.add_status("brace", 2, bwyr)
	var taken_brace := arena._hurt(bwyr, 50, false, "test", golem, "Attack", 1.0)
	check(taken_brace == ceili(post_mit * 0.5),
			"Brace alone cuts post-mitigation damage to 50%% (%d == %d)" % [taken_brace, ceili(post_mit * 0.5)])

	# Stacked Brace (0.50) + Defend (0.25) + Sworn Shield (0.85) -> floored at 35% of post_mit!
	var taken_stacked := arena._hurt(bwyr, 50, true, "test", golem, "Attack", 0.25)
	var want_floor := ceili(post_mit * 0.35)
	check(taken_stacked == want_floor,
			"Stacked Brace + Defend + Sworn Shield floors at 35%% of post-mitigation (%d == %d)" % [taken_stacked, want_floor])

	arena.queue_free()
	wyr.queue_free()
	estar.queue_free()
	print("FAILS: ", _fails)
	quit()
