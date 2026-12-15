extends SceneTree
# Wyr's Skill Paths (Thiago, 5 Dec): three paths (Edge, Bulwark, Oath) of
# about 22 points each (66 in all) against 51 in a whole game (the start,
# 33 from levels, 10 from bosses, 7 from Hard dungeons), so nobody gets
# everything. Points from levels: every level to 10, every 2 to 30, every
# 3 to 60, then 70, 80, 90, 99. A fork: one side only (switching is free);
# respec any time, free. Wyr starts with Steadfast (Bulwark). The Prologue
# gives about 6, and only one new Ability (Rampart) is in reach. Stats and
# AP per turn go on Wyr in fights and on the Status page; the nodes the
# Prologue can reach work in fights (Iron Brace, Unshaken, Rampart, Keen
# Edge, Follow Through, Rending Thrust, Guarding Light, Wide Guard, Cover).
# Saved with the game.
var a: BattleArena
var t := 0.0
var fails := 0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func _initialize():
	# --- The numbers ---
	var levels := SkillPaths.level_point_levels()
	check(levels.size() == 33 and levels.slice(0, 9) == [2, 3, 4, 5, 6, 7, 8, 9, 10] and levels.has(12) and levels.has(30) and not levels.has(31) and levels.has(33) and levels.has(60) and levels.slice(-4) == [70, 80, 90, 99],
		"33 points from levels: every level to 10, every 2 to 30, every 3 to 60, then 70/80/90/99")
	var by_30 := levels.filter(func(lv): return lv <= 30).size()
	check(by_30 == 19, "most come early: 19 by Lv 30 (%d)" % by_30)
	var totals := {}
	for path in SkillPaths.PATHS:
		var cost := 0
		for n in SkillPaths.path_nodes("knight", path):
			cost += int(n["cost"])
		totals[path] = cost
	check(totals.values().all(func(c): return c >= 21 and c <= 23), "each path costs about 22 points (%s)" % [totals])
	var all_cost: int = totals.values().reduce(func(x, y): return x + y, 0)
	var game_points := 1 + 33 + 10 + 7
	check(all_cost > game_points + 10, "all three paths (%d) cost well over a whole game's points (%d): nobody gets everything" % [all_cost, game_points])
	var every_flag := {"won_haywire": true}
	check(SkillPaths.earned(1, {}) == 1 and SkillPaths.earned(5, {}) == 5 and SkillPaths.earned(5, every_flag) == 6 and SkillPaths.earned(99, {}) == 34,
		"earned: 1 at the start, +1 a level to 5, +1 for the Haywire Automaton; 34 from levels by Lv 99")
	# AP: each path holds +20 (30 -> 90 with all three).
	var ap_per := {}
	for path in SkillPaths.PATHS:
		ap_per[path] = SkillPaths.path_nodes("knight", path).reduce(func(x, n): return x + int(n.get("ap", 0)), 0)
	check(ap_per.values().all(func(v): return v == 20), "each path holds +20 AP per turn (%s): 90 with all three" % [ap_per])
	# Forks have two sides; abilities.
	var forks := (SkillPaths.NODES["knight"] as Array).filter(func(n): return n.has("options"))
	check(forks.size() == 9 and forks.all(func(n): return (n["options"] as Array).size() == 2), "three forks on each path, two sides each")
	# --- The Prologue: one new Ability in reach, and every reachable node works ---
	var free := SkillPaths.earned(5, every_flag) - 1  # the start is spent
	var reach := []
	for path in SkillPaths.PATHS:
		var spent := 0
		for n in SkillPaths.path_nodes("knight", path):
			if n.get("start", false):
				reach.append(n)
				continue
			spent += int(n["cost"])
			if spent > free:
				break
			reach.append(n)
	var abilities := reach.filter(func(n): return n.has("ability")).map(func(n): return n["ability"])
	check(abilities == ["Rampart"], "with the Prologue's 6 points only one new Ability is in reach: Rampart, all-in on Bulwark (%s)" % [abilities])
	check(reach.all(func(n): return n.get("built", true)), "every node the Prologue can reach works in fights")
	check(not Moves.path_skill("Rampart").is_empty() and int(Moves.path_skill("Rampart")["cost"]) == 35, "Rampart: 35 AP")
	# --- Taking, forks, refunds ---
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	check(FieldState.skills == ["steadfast"] and FieldState.skill_points_left() == 0, "a new game: Steadfast taken, no points yet")
	check(not FieldMenu.new_mark("Skills"), "no points: no \"New\" by Skills in the menu")
	FieldState.experience = 180  # Lv 5
	FieldState.set_flag("won_haywire")
	check(FieldState.skill_points_left() == 5, "Lv 5 and the boss: 5 to spend (%d)" % FieldState.skill_points_left())
	check(FieldMenu.new_mark("Skills") and not FieldMenu.new_mark("Status") and not FieldMenu.new_mark("Item"), "points to spend: a yellow \"New\" by Skills (6 Dec), nowhere else")
	var tk: Array = FieldState.skills
	check(SkillPaths.blocked("knight", "thick_hide", "", tk, 5) == "Take Hold the Line first", "in order along a path")
	check(SkillPaths.blocked("knight", "honed", "", tk, 5) == "", "another path's first step can be taken")
	tk = SkillPaths.take("knight", "hold_the_line", "", tk)
	tk = SkillPaths.take("knight", "thick_hide", "", tk)
	check(SkillPaths.blocked("knight", "defense_fork_1", "", tk, 3) == "Pick a side", "a fork: pick a side")
	tk = SkillPaths.take("knight", "defense_fork_1", "iron_brace", tk)
	check(tk.has("iron_brace") and not tk.has("unshaken"), "one side taken")
	tk = SkillPaths.take("knight", "defense_fork_1", "unshaken", tk)
	check(tk.has("unshaken") and not tk.has("iron_brace") and SkillPaths.spent("knight", tk) == 4, "switching sides is free: the other one goes, the cost stays the same")
	check(SkillPaths.blocked("knight", "rampart", "", tk, 1) == "Needs 2 points", "Rampart needs 2 points")
	tk = SkillPaths.take("knight", "rampart", "", tk)
	check(SkillPaths.abilities("knight", tk) == ["Rampart"], "Rampart taken: a new Ability")
	var back := SkillPaths.refund("knight", "thick_hide", tk)
	check(back == ["steadfast", "hold_the_line"], "a refund takes that node and the ones after it on its path (%s)" % [back])
	check(SkillPaths.refund("knight", "steadfast", tk).has("steadfast"), "Steadfast (the start) stays")
	# Stats and AP on Wyr.
	FieldState.skills = ["steadfast", "hold_the_line", "thick_hide"]
	var wyr_scene := (load(FieldState.party[0]) as PackedScene).instantiate() as Combatant
	var plain := PartyStats.at("knight", 5)
	var st := FieldState.stats_of(0, "knight")
	check(int(st["def"]) == int(plain["def"]) + 4 and int(st["res"]) == int(plain["res"]) + 2 and int(st["hp"]) == roundi(plain["hp"] * 1.05),
		"Wyr's stats: Defence +4, Resistance +2, max HP +5%% (%s)" % [st])
	check(FieldState.ap_per_turn(0, wyr_scene) == 35 and FieldState.max_hp(wyr_scene, 0) == int(st["hp"]), "AP per turn 30 -> 35; max HP with the bonus")
	var albert := FieldState.stats_of(1, "mage")
	check(albert == PartyStats.at("mage", 5), "Albert has no paths: his stats as they were")
	wyr_scene.free()
	# Saved with the game.
	var cfg := ConfigFile.new()
	cfg.set_value("state", "skills", FieldState.skills)
	check(cfg.get_value("state", "skills", []) == FieldState.skills, "(the save holds the list)")
	var src := FileAccess.get_file_as_string("res://scripts/prologue_save.gd")
	check(src.contains("\"skills\", FieldState.skills") and src.contains("FieldState.skills = file.get_value(\"state\", \"skills\""), "the Prologue save writes and reads the taken nodes")
	# --- In a fight ---
	BattleArena._round_index = 8
	BattleArena.chosen_for_round = 8
	BattleArena.party_ai_override = 0
	BattleArena.chosen_party.assign(["res://scenes/characters/knight.tscn", "res://scenes/characters/mage.tscn", "res://scenes/characters/cleric.tscn"])
	a = load("res://scenes/battle/battle_arena.tscn").instantiate()
	root.add_child(a)

func _process(d):
	t += d
	if t < 0.6: return false
	for c in a.combatants: c.hold = true
	var wyr: Combatant = a.party.filter(func(p): return p.class_id == "knight")[0]
	var albert: Combatant = a.party.filter(func(p): return p.class_id == "mage")[0]
	var merlowe: Combatant = a.party.filter(func(p): return p.class_id == "cleric")[0]
	var enemy: Combatant = a.enemies[0]
	enemy.global_position = Vector3(0, 0, -8)
	wyr.global_position = Vector3(0, 0, 0)
	wyr.look_at(Vector3(0, 0, -5), Vector3.UP)
	albert.global_position = Vector3(0, 0, 2)  # behind Wyr, 2 m
	merlowe.global_position = Vector3(6, 0, 0)
	# Nothing taken: nothing changes.
	SkillPaths.equip(wyr, [])
	check(a._path_guard(albert, 100) == 100 and a.defend_share(wyr, true) == a.defend_share_vs_smash and is_equal_approx(BattleArena.luck_perfect_bonus(wyr), wyr.luck * 0.01),
		"no nodes: hits, Defend and Perfects as before")
	# Iron Brace.
	SkillPaths.equip(wyr, ["iron_brace"])
	check(a._path_guard(albert, 100) == 100, "Iron Brace does nothing until Wyr Braces")
	wyr.add_status("brace", 2, wyr)
	check(a._path_guard(albert, 100) == 75 and a._path_guard(merlowe, 100) == 100, "Iron Brace: Braced, allies within 3 m take 25% less (Albert at 2 m: 75; Merlowe at 6 m: 100)")
	wyr.statuses.erase("brace")
	# Unshaken.
	SkillPaths.equip(wyr, ["unshaken"])
	check(a.defend_share(wyr, true) == 0.45 and a.defend_share(wyr, false) == a.defend_share_vs_attack and a.defend_share(albert, true) == a.defend_share_vs_smash,
		"Unshaken: Wyr's Defend lets 45% of a Smash through (65% before); Attacks and others unchanged")
	# Keen Edge.
	SkillPaths.equip(wyr, ["keen_edge"])
	check(is_equal_approx(BattleArena.luck_perfect_bonus(wyr), wyr.luck * 0.01 + 0.10), "Keen Edge: Perfects +10% on top of Luck")
	# Rampart: the Ability, and allies behind the shield.
	SkillPaths.equip(wyr, ["rampart"])
	var names: Array = Moves.skills_of(wyr).map(func(s): return s["name"])
	check(names.has("Rampart") and not Moves.skills(wyr.class_id).any(func(s): return s["name"] == "Rampart"), "Rampart joins Wyr's Abilities only once taken")
	a.controlled = wyr
	a.ap = 100.0
	wyr.combo_limit = 60.0
	var rampart := Moves.path_skill("Rampart")
	a._use_skill(rampart, null, Vector3.ZERO)
	check(wyr.statuses.has("rampart") and int(wyr.statuses["rampart"]["turns"]) == 2, "Rampart: planted for 2 of Wyr's turns")
	wyr.look_at(Vector3(5, 0, 0), Vector3.UP)  # turning afterwards doesn't move the shield
	check(a._path_guard(albert, 100) == 70 and a._path_guard(merlowe, 100) == 100, "allies behind the shield take 30% less (Albert behind: 70; Merlowe to the side: 100)")
	wyr.statuses.erase("rampart")
	wyr.look_at(Vector3(0, 0, -5), Vector3.UP)
	# Wide Guard and Cover (Merlowe, a Cleric, can't Parry on her own).
	SkillPaths.equip(wyr, [])
	check(not merlowe.can_parry, "(Merlowe can't Parry by herself)")
	merlowe.global_position = Vector3(2.5, 0, 0)
	check(not a._covered(merlowe, "parry"), "no Taunt: not covered")
	wyr.add_status("guarding", 3, wyr)
	check(a._covered(merlowe, "parry"), "Taunt's guard: 3 m (Merlowe at 2.5 m covered)")
	merlowe.global_position = Vector3(4, 0, 0)
	check(not a._covered(merlowe, "parry"), "at 4 m: out of the guard")
	SkillPaths.equip(wyr, ["wide_guard"])
	check(a._covered(merlowe, "parry"), "Wide Guard: 4.5 m (Merlowe at 4 m covered)")
	wyr.statuses.erase("guarding")
	check(not a._covered(merlowe, "parry"), "Wide Guard without Taunt: nothing")
	SkillPaths.equip(wyr, ["cover"])
	merlowe.global_position = Vector3(1.5, 0, 0)
	check(a._covered(merlowe, "parry"), "Cover: an ally within 2 m is covered even without Taunt")
	merlowe.global_position = Vector3(3, 0, 0)
	check(not a._covered(merlowe, "parry"), "Cover: not at 3 m")
	merlowe.global_position = Vector3(6, 0, 0)
	# Guarding Light.
	SkillPaths.equip(wyr, ["guarding_light"])
	albert.hp = 20
	merlowe.hp = merlowe.max_hp - 5
	wyr.hp = wyr.max_hp - 60
	var al0 := albert.hp
	var heal: Dictionary = Moves.skills(wyr.class_id).filter(func(s): return s["name"] == "Light Heal")[0]
	var wyr0 := wyr.hp
	a.ap = 100.0
	a._use_skill(heal, null, Vector3.ZERO)
	var to_wyr := BattleArena.heal_amount(wyr, wyr, 0.2)
	check(wyr.hp > wyr0 and albert.hp == al0 + ceili(to_wyr * 0.5), "Guarding Light: the lowest ally (Albert) gets half of Light Heal (+%d)" % (albert.hp - al0))
	# Follow Through (the Command Bar).
	SkillPaths.equip(wyr, ["follow_through"])
	a._moves = Moves.attacks("knight")
	var slash := a._moves.map(func(m): return m["name"]).find("Slash")
	var thrust := a._moves.map(func(m): return m["name"]).find("Thrust")
	a.battle_menu.combo = [slash]
	check(a._next_cost(thrust) == 10.0, "Follow Through: a Thrust after a Slash costs 10 (%s)" % a._next_cost(thrust))
	a.battle_menu.combo = [thrust]
	check(a._next_cost(thrust) == 15.0, "not after a Slash: 15")
	a.battle_menu.combo = [slash, thrust, thrust]
	var groups: Array = a._parse_combo(false)
	var costs: Array = groups.map(func(g): return int(g["move"]["cost"]))
	check(costs == [10, 10, 15], "on the bar: Slash 10, Thrust 10, Thrust 15 (%s)" % [costs])
	SkillPaths.equip(wyr, [])
	check(a._parse_combo(false).map(func(g): return int(g["move"]["cost"])) == [10, 15, 15], "without it: 10, 15, 15")
	# Rending Thrust.
	SkillPaths.equip(wyr, ["rending_thrust"])
	enemy.global_position = Vector3(0, 0, -1.5)
	var thrust_move: Dictionary = a._moves[thrust]
	a._resolve_combo_hit(wyr, enemy, thrust_move, 1.0)
	a._resolve_combo_hit(wyr, enemy, thrust_move, 1.0)
	check(enemy.statuses.has("rent") and int(enemy.get_meta("rent_stacks", 0)) == 2, "Rending Thrust: each Thrust adds a Rent (2)")
	for k in 3:
		a._resolve_combo_hit(wyr, enemy, thrust_move, 1.0)
	check(int(enemy.get_meta("rent_stacks", 0)) == 3, "at most 3")
	var hp0 := enemy.hp
	var slash_move: Dictionary = a._moves[slash]
	a._resolve_combo_hit(wyr, enemy, slash_move, 1.0)
	var rent_hit := hp0 - enemy.hp
	enemy.statuses.erase("rent")
	hp0 = enemy.hp
	a._resolve_combo_hit(wyr, enemy, slash_move, 1.0)
	var plain_hit := hp0 - enemy.hp
	check(rent_hit == ceili(wyr.power(false) * 1.0 * 1.15) and plain_hit == wyr.power(false), "Rent x3: the party's hits do 15%% more (%d vs %d)" % [rent_hit, plain_hit])
	print("FAILS: %d" % fails)
	quit()
	return true
