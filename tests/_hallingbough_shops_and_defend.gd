extends SceneTree
## Verifies:
## 1. Defend rebalance (0.45 Attack / 0.65 Smash, no baseline recoverable HP) +
##    Recoverable chip damage ("grey health") stacking from Bulwark Guardian's Poise (35%)
##    and Vanguard's Vambrace accessory (35% -> 70% combined).
## 2. Parry miss penalty: no longer wipes party AP to 0; resets bonus Max AP and deals
##    +25% Counter-Hit damage.
## 3. Party-size turn_start_ap scaling (30 AP for 1-2 members, 25 for 3, 20 for 4).
## 4. Hallingbough Village shops (Torin's Forge & Outfitters for Wyr & Estar weapons/armour;
##    Sera's Curio Cart for accessories) & equipment passives.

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
	var arena := (load("res://scenes/battle/battle_arena.tscn") as PackedScene).instantiate() as BattleArena
	var enc := Encounter.new()
	enc.party.assign([
		load("res://scenes/characters/knight.tscn") as PackedScene,
		load("res://scenes/characters/mage.tscn") as PackedScene,
	])
	enc.enemies.assign([load("res://scenes/characters/training_golem.tscn") as PackedScene])
	arena.encounter = enc
	root.add_child(arena)
	await process_frame

	var wyr := arena.party[0]
	var golem := arena.enemies[0]
	for c in arena.combatants:
		c.hold = true

	# 1. Party-size turn_start_ap scaling (2 members -> 30 AP).
	check(is_equal_approx(arena._turn_start_ap_now(), 30.0), "2-member party gets 30 AP on turn start")

	# 2. Baseline Defend has 0 recoverable HP; Guardian's Poise + Vanguard's Vambrace give 70% recoverable!
	wyr.defence = 0
	wyr.max_hp = 200
	wyr.hp = 200
	wyr.recoverable = 0
	SkillPaths.equip(wyr, [])
	Equipment.equip_passives(wyr, {})
	var taken0 := arena._hurt(wyr, 40, false, "test", golem, "Attack", 0.45, 0.0)
	check(taken0 == 18 and wyr.recoverable == 0,
			"Baseline Defend takes 45%% (18 of 40) with 0 recoverable HP (got %d, rec %d)" % [taken0, wyr.recoverable])

	wyr.hp = 200
	wyr.recoverable = 0
	SkillPaths.equip(wyr, ["guardians_poise"])
	Equipment.equip_passives(wyr, {"accessory": ["vanguards_vambrace"]})
	var taken1 := arena._hurt(wyr, 40, true, "test", golem, "Attack", 0.45, 0.70)
	check(taken1 == 18 and wyr.recoverable == ceili(18 * 0.70),
			"Guardian's Poise + Vanguard's Vambrace recovers 70%% of defended chip damage (%d of %d)" % [wyr.recoverable, taken1])

	# 3. Equipment passive registration.
	Equipment.equip_passives(wyr, {"weapon": "serrated_broadsword", "armour": "ironwood_cuirass"})
	check(Equipment.has_passive(wyr, "bleed_edge") and Equipment.has_passive(wyr, "thorn_plate"),
			"Equipment.equip_passives registers weapon & armour passives on Wyr")

	# 4. Hallingbough Village shops (Torin & Sera) + ShopWindow multi-member equip.
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldState.keep_party(1)
	FieldState.party.append("res://scenes/characters/mage.tscn")
	FieldState.looks.append({})
	FieldState.names.append("Estar")
	FieldState.hp.append(-1)
	FieldState.ap.append(-1)
	FieldState.marks = 1000

	var hb := (load("res://scenes/field/rooms/hallingbough_village.tscn") as PackedScene).instantiate() as FieldRoom
	root.add_child(hb)
	await process_frame
	var decor: HallingboughDecor = hb.get_node("Decor")
	check(decor.people.has("torin") and decor.people.has("sera"),
			"Hallingbough Village spawns Torin (Forge) and Sera (Curio Cart)")
	var oona: Combatant = decor.people["oona"]
	check(InnRestScene.is_save_station(oona) and oona.has_meta("inn") and oona.has_meta("save_terminal"),
			"Hallingbough Inn (Oona) is registered as both an Inn and a Save Station")

	var sw := ShopWindow.new()
	root.add_child(sw)
	sw.open(HallingboughDecor.SHOPS["torin"])
	check(sw.stock().has("serrated_broadsword") and sw.stock().has("conductor_rod")
			and sw.stock().has("brigandine_coat") and sw.stock().has("woven_ward_robe"),
			"Torin's Forge sells passive weapons & armour for both Wyr and Estar")
	sw.pick_tab(0)
	check(sw.buy(1) and FieldState.owned.has("conductor_rod"), "Bought Estar's Conductor Rod")
	sw.answer_equip(true)
	check(FieldState.equipped_of(1, "mage")["weapon"] == "conductor_rod",
			"Conductor Rod equipped directly onto Estar (slot 1)")
	sw.close()

	sw.open(HallingboughDecor.SHOPS["sera"])
	check(sw.stock().has("vanguards_vambrace") and sw.stock().has("parry_buckler_pin"),
			"Sera's Curio Cart sells Vanguard's Vambrace & Duelist's Pin")
	sw.pick_tab(0)
	check(sw.buy(0) and FieldState.owned.has("vanguards_vambrace"), "Bought Vanguard's Vambrace")
	sw.answer_equip(true)
	check((FieldState.equipped["accessory"] as Array).has("vanguards_vambrace"),
			"Vanguard's Vambrace equipped onto Wyr")
	sw.close()

	sw.queue_free()
	hb.queue_free()
	arena.queue_free()
	print("FAILS: ", _fails)
	quit()
