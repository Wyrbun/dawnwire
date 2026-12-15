extends SceneTree
# Physical and magic damage (Thiago, 6 Dec): every damaging move and enemy
# skill has a magic share, 0 (physical: Strength, cut by Defence) to 1
# (magic: Magic, cut by Resistance), in between mixed: each part works out
# on its own and they're added. What makes contact decides it: Slash, an
# arrow, the Monk's blows, the Cleric's Bash are physical; the Mage's spells,
# Holy Light, a laser, wind and fire are magic; an Art is the average of its
# moves (Smite: Bash + Holy Light, half and half). Enchant makes 30% of a
# physical hit magic, powered by the enchanter's Magic. Moves and revealed
# enemy skills say which they are. The Boss Rush (no stats) hits as before.
var a: BattleArena
var t := 0.0
var fails := 0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func move(class_id: String, name: String) -> Dictionary:
	for m in Moves.attacks(class_id) + Moves.arts(class_id):
		if m["name"] == name:
			return m
	return {}

func fighter(path: String) -> Combatant:
	return (load(path) as PackedScene).instantiate() as Combatant

func _initialize():
	# --- The shares ---
	var cases := [["knight", "Slash", 0.0], ["knight", "Lunge", 0.0], ["knight", "Crusader's Edge", 0.0],
		["archer", Moves.attacks("archer")[0]["name"], 0.0], ["monk", "Punch", 0.0], ["monk", "Triple Rush", 0.0],
		["assassin", "Stab", 0.0], ["cleric", "Bash", 0.0], ["cleric", "Holy Light", 1.0], ["cleric", "Judgment", 1.0],
		["cleric", "Smite", 0.5], ["cleric", "Divine Judgment", 0.5], ["mage", "Fire", 1.0]]
	var wrong: Array = []
	for c in cases:
		var m := move(c[0], c[1])
		if m.is_empty() or not is_equal_approx(Moves.magic_share(c[0], m), c[2]):
			wrong.append("%s %s: %s" % [c[0], c[1], Moves.magic_share(c[0], m) if not m.is_empty() else "missing"])
	check(wrong.is_empty(), "physical: Slash, arrows, the Monk, the Assassin, Bash; magic: spells, Holy Light; Arts average their moves (Smite half and half) %s" % [wrong])
	check(Moves.damage_type(0.0) == "Physical" and Moves.damage_type(1.0) == "Magical" and Moves.damage_type(0.3) == "Mixed: 70% physical, 30% magic", "how they're named")
	var slash_lines := MoveInfo.lines(move("knight", "Slash"))
	var smite_lines := MoveInfo.lines(move("cleric", "Smite"))
	check(Array(slash_lines).any(func(l): return l.begins_with("Physical (")) and Array(smite_lines).any(func(l): return l.begins_with("Mixed: 50% physical, 50% magic")),
		"move details say which (Slash: Physical; Smite: Mixed)")
	# Enemy skills.
	var hay := fighter("res://scenes/characters/haywire_automaton.tscn")
	var armor := fighter("res://scenes/characters/living_armor.tscn")
	var by := func(c: Combatant, n: String) -> EnemySkill:
		for k in c.skills:
			if k.skill_name == n:
				return k
		return null
	check(by.call(hay, "Crush").share() == 0.0 and by.call(hay, "Steam Burst").share() == 0.5 and by.call(armor, "Dark Bolt").share() == 1.0 and by.call(armor, "Combo").share() == 0.0,
		"enemies: the machine's blows physical, its steam mixed; Dark Bolt magic")
	var old := EnemySkill.new()
	old.magical = true
	check(old.share() == 1.0 and EnemySkill.new().share() == 0.0, "(an old skill marked magical still counts as magic)")
	# --- The maths ---
	var wyr := fighter("res://scenes/characters/knight.tscn")
	var albert := fighter("res://scenes/characters/mage.tscn")
	var merlowe := fighter("res://scenes/characters/cleric.tscn")
	var foe := fighter("res://scenes/characters/defective_sentry.tscn")
	PartyStats.apply(wyr, 1)
	PartyStats.apply(albert, 1)
	PartyStats.apply(merlowe, 1)
	foe.defence = 10
	foe.resistance = 30
	var slash := move("knight", "Slash")
	check(BattleArena.hit_damage(wyr, foe, slash, 1.0) == foe.mitigate(ceili(wyr.strength * 1.0), false), "a physical hit: Strength, cut by Defence (as before)")
	var fire := move("mage", "Fire")
	check(BattleArena.hit_damage(albert, foe, fire, 1.5) == foe.mitigate(ceili(albert.magic * 1.5), true), "a spell: Magic, cut by Resistance (as before)")
	var smite := move("cleric", "Smite")
	var want := maxi(ceili(merlowe.strength * 2.0 * 0.5 * 65.0 / 75.0 + merlowe.magic * 2.0 * 0.5 * 65.0 / 95.0), 1)
	check(BattleArena.hit_damage(merlowe, foe, smite, 2.0) == want, "Smite: half Strength cut by Defence, half Magic cut by Resistance (%d)" % want)
	var enchanted := slash.duplicate()
	enchanted["_enchanter"] = albert
	enchanted["_enchant_share"] = BattleArena.ENCHANT_SHARE
	var ench_want := maxi(ceili(wyr.strength * 0.7 * 65.0 / 75.0 + albert.magic * 0.3 * 65.0 / 95.0), 1)
	check(BattleArena.ENCHANT_SHARE == 0.3 and BattleArena.hit_damage(wyr, foe, enchanted, 1.0) == ench_want,
		"Enchant: 30%% of Wyr's Slash turns magic, with Albert's Magic (%d: %d x 0.7 vs Defence + %d x 0.3 vs Resistance)" % [ench_want, wyr.strength, albert.magic])
	var ench_fire := fire.duplicate()
	ench_fire["_enchanter"] = albert
	ench_fire["_enchant_share"] = 0.3
	check(BattleArena.hit_damage(albert, foe, ench_fire, 1.0) == BattleArena.hit_damage(albert, foe, fire, 1.0), "a spell is already all magic: Enchant adds nothing to it")
	# Enemy to party.
	check(wyr.mitigate_share(40, 0.0) == wyr.mitigate(40, false) and wyr.mitigate_share(40, 1.0) == wyr.mitigate(40, true)
		and wyr.mitigate_share(40, 0.5) == ceili(20.0 * 65.0 / (65.0 + wyr.defence) + 20.0 * 65.0 / (65.0 + wyr.resistance)),
		"an enemy's mixed hit: each half cut by its own guard (Steam Burst on Wyr: %d of 40)" % wyr.mitigate_share(40, 0.5))
	# The Boss Rush: no stats, the same damage as before.
	var bw := fighter("res://scenes/characters/knight.tscn")
	var bm := fighter("res://scenes/characters/mage.tscn")
	var bf := fighter("res://scenes/characters/defective_sentry.tscn")
	var b_ench := slash.duplicate()
	b_ench["_enchanter"] = bm
	b_ench["_enchant_share"] = 0.3
	check(BattleArena.hit_damage(bw, bf, b_ench, 1.25) == ceili(bw.attack_power * 1.25) and BattleArena.hit_damage(bw, bf, slash, 1.25) == ceili(bw.attack_power * 1.25),
		"the Boss Rush (no stats): an enchanted Slash does what it did")
	for c in [hay, armor, wyr, albert, merlowe, foe, bw, bm, bf]:
		c.free()
	# --- Enchant in a fight ---
	BattleArena._round_index = 8
	BattleArena.chosen_for_round = 8
	BattleArena.party_ai_override = 0
	BattleArena.chosen_party.assign(["res://scenes/characters/knight.tscn", "res://scenes/characters/mage.tscn"])
	a = load("res://scenes/battle/battle_arena.tscn").instantiate()
	root.add_child(a)

func _process(d):
	t += d
	if t < 0.6: return false
	for c in a.combatants: c.hold = true
	var k: Combatant = a.party.filter(func(p): return p.class_id == "knight")[0]
	var m: Combatant = a.party.filter(func(p): return p.class_id == "mage")[0]
	a._enchant(m, "fire", 2)
	var hit: Dictionary = a._enchanted(k, move("knight", "Slash"))
	check(hit.get("_enchanter") == m and is_equal_approx(float(hit.get("_enchant_share", 0.0)), 0.3), "under her Fire Enchant, Wyr's hits carry her Magic for 30%")
	print("FAILS: %d" % fails)
	quit()
	return true
