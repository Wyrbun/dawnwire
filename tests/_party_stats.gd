extends SceneTree
# The Prologue party's stats (Thiago, 5 Dec): Lv 1 bases, what each level
# adds (everything but AP per turn), Strength for weapon hits and Magic
# for spells, Defence and Resistance cutting damage taken (x 50 / (50 + it)),
# heals adding the healer's Magic, Luck on Perfect hits (not drops), the
# level-up list,
# and the Haywire Automaton's HP for the Prologue (200).
var fails := 0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func _initialize():
	var w1 := PartyStats.at("knight", 1)
	check(w1["hp"] == 140 and w1["str"] == 11 and w1["mag"] == 4 and w1["def"] == 14 and w1["res"] == 6 and w1["spd"] == 10.0 and w1["luck"] == 5 and w1["ap"] == 30.0,
		"Wyr at Lv 1: 140 HP, Str 11, Mag 4, Def 14, Res 6, Spd 10, Luck 5, 30 AP")
	var a1 := PartyStats.at("mage", 1)
	var m1 := PartyStats.at("cleric", 1)
	check(a1["hp"] == 70 and a1["mag"] == 12 and a1["ap"] == 25.0 and m1["hp"] == 90 and m1["mag"] == 10 and m1["ap"] == 30.0, "Albert 70 HP / Mag 12 / 25 AP; Merlowe 90 HP / Mag 10 / 30 AP")
	var w5 := PartyStats.at("knight", 5)
	check(w5["hp"] == 185 and w5["str"] == 14 and w5["def"] == 17 and w5["ap"] == 30.0, "Wyr at Lv 5: 185 HP, Str 14, Def 17; AP per turn doesn't grow (%s)" % [w5])
	var g := PartyStats.gains("knight", 1, 2)
	check(g.size() > 0 and g[0] == ["HP", 140, 151], "a level up lists what went up (%s)" % [g])
	# Damage: Strength or Magic; Defence or Resistance.
	var wyr := (load("res://scenes/characters/knight.tscn") as PackedScene).instantiate() as Combatant
	var albert := (load("res://scenes/characters/mage.tscn") as PackedScene).instantiate() as Combatant
	var merlowe := (load("res://scenes/characters/cleric.tscn") as PackedScene).instantiate() as Combatant
	var sentry := (load("res://scenes/characters/defective_sentry.tscn") as PackedScene).instantiate() as Combatant
	check(wyr.power(false) == wyr.attack_power and wyr.mitigate(20, false) == 20, "outside the Prologue: attack power for both, no Defence (the Boss Rush unchanged)")
	PartyStats.apply(wyr, 1)
	PartyStats.apply(albert, 1)
	PartyStats.apply(merlowe, 1)
	check(wyr.power(false) == 11 and wyr.power(true) == 4 and albert.power(true) == 12, "weapon hits use Strength, spells Magic")
	check(BattleArena.spell_move(albert, {"name": "Strike"}) and BattleArena.spell_move(wyr, {"element": "fire"}) and not BattleArena.spell_move(wyr, {"name": "Slash"}),
		"a spell: the Mage's attacks and anything with an element")
	check(wyr.mitigate(20, false) == ceili(20 * 65.0 / 79.0) and wyr.mitigate(20, true) == ceili(20 * 65.0 / 71.0) and wyr.mitigate(1, false) == 1,
		"Defence and Resistance: x 65 / (65 + it) (Wyr takes 17 of 20 from a weapon, 19 from a spell)")
	check(sentry.mitigate(20, false) == 20 and sentry.power(false) == sentry.attack_power, "enemies: no Defence, their attack power")
	# Heals: the share of max HP plus the healer's Magic x share x 4.
	check(BattleArena.heal_amount(merlowe, wyr, 0.25) == ceili(140 * 0.25 + 10 * 0.25 * 4.0), "Merlowe's Healing (25%%) on Wyr: 35 + 10 = %d" % BattleArena.heal_amount(merlowe, wyr, 0.25))
	var plain := (load("res://scenes/characters/cleric.tscn") as PackedScene).instantiate() as Combatant
	check(BattleArena.heal_amount(plain, wyr, 0.25) == ceili(140 * 0.25), "the Boss Rush's Cleric heals as before")
	# Luck doesn't change drops (cut, Thiago 5 Dec): the same rolls either way.
	check(FieldRewards.roll_drops.get_argument_count() == 2, "Luck has no say in drops")
	# Luck: a little more damage on Perfect hits; it grows the least.
	check(is_equal_approx(BattleArena.luck_perfect_bonus(wyr), 0.05) and BattleArena.luck_perfect_bonus(sentry) == 0.0, "Luck 5: Perfect hits do 5% more (enemies: nothing)")
	var least := true
	for key in PartyStats.GROWTH:
		if key != "luck" and float(PartyStats.GROWTH[key]) <= float(PartyStats.GROWTH["luck"]):
			least = false
	check(least and PartyStats.at("knight", 20)["luck"] <= 6, "Luck grows the least of all the stats (Wyr's: 5, %d at Lv 20)" % PartyStats.at("knight", 20)["luck"])
	# The boss, for the Prologue.
	var boss := (load("res://scenes/characters/haywire_automaton.tscn") as PackedScene).instantiate() as Combatant
	check(boss.max_hp == 200, "the Haywire Automaton: 200 HP for the Prologue (90 was too little)")
	for c in [wyr, albert, merlowe, sentry, plain, boss]:
		c.free()
	# Estar gets 50 base AP; Albert (guest NPC) keeps 25.
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	var albert_st := FieldState.stats_of(1, "mage")
	FieldState.keep_party(1)
	FieldState.party.append("res://scenes/characters/mage.tscn")
	FieldState.looks.append({})
	FieldState.names.append("Estar")
	FieldState.hp.append(-1)
	FieldState.ap.append(-1)
	var estar_st := FieldState.stats_of(1, "mage")
	check(is_equal_approx(float(albert_st["ap"]), 25.0) and is_equal_approx(float(estar_st["ap"]), 50.0),
		"base AP override: Albert keeps 25 AP, Estar starts at 50 AP (%.0f / %.0f)" % [float(albert_st["ap"]), float(estar_st["ap"])])
	print("FAILS: %d" % fails)
	quit()
