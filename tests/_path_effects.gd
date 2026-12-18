extends SceneTree
# The rest of the Skill Path effects (Thiago, 7 Dec): every node now works
# in fights. Each one checked directly against the fight's own functions.
var a: BattleArena
var t := 0.0
var fails := 0
var wyr: Combatant
var al: Combatant
var me: Combatant
var s: Combatant
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func give(c: Combatant, ids: Array) -> void:
	var fx := {}
	for i in ids:
		fx[i] = true
	c.set_meta("skill_effects", fx)
func skill(list: Array, nm: String) -> Dictionary:
	for k in list:
		if k["name"] == nm: return k
	return {}
func move_named(list: Array, nm: String) -> Dictionary:
	for m in list:
		if m["name"] == nm: return m
	return {}
func _initialize():
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	var f := FieldFight.new()
	f.room_path = "res://scenes/field/rooms/compound_junction.tscn"
	f.area = Rect2(-8, -6, 16, 12)
	f.can_escape = false
	for i in 3:
		f.party.append({"scene": FieldState.party[i], "pos": Vector3(-1 + i * 1.2, 0, 3), "facing": 0.0,
				"hp": -1, "look": FieldState.look(i), "name": FieldState.member_name(i)})
	f.enemies.append({"scene": "res://scenes/characters/defective_sentry.tscn", "pos": Vector3(0, 0, -3), "facing": PI, "name": "Sentry1"})
	BattleArena.field_fight = f
	a = load("res://scenes/battle/battle_arena.tscn").instantiate()
	root.add_child(a)
func place(c: Combatant, p: Vector3) -> void:
	c.global_position = Vector3(p.x, c.global_position.y, p.z)
func _process(d) -> bool:
	t += d
	if combo_step == 1:
		if t > 40.0:
			check(false, "the combo timed out")
			print("FAILS: %d" % fails)
			quit()
			return true
		return _combo_tick()
	if t < 1.2 or a.enemies.is_empty():
		return false
	for c in a.combatants:
		c.hold = true
	wyr = a.party[0]
	al = a.party[1]
	me = a.party[2]
	s = a.enemies[0]
	place(wyr, Vector3(0, 0, 2))
	place(al, Vector3(1.2, 0, 2))
	place(me, Vector3(-5, 0, 2))
	# --- Abilities the paths change or give.
	give(wyr, ["guardians_poise", "warm_hands", "watchful"])
	wyr.set_meta("extra_skills", ["Blade Oath", "Rally"])
	var list := Moves.skills_of(wyr)
	check(int(skill(list, "Brace")["cost"]) == 10, "Guardian's Poise: Brace costs 10 AP")
	check(is_equal_approx(float(skill(list, "Light Heal")["heal"]), 0.25), "Warm Hands: Light Heal heals 25%")
	check(int(skill(list, "Taunt")["turns"]) == 4, "Watchful: Taunt lasts a turn longer")
	check(not skill(list, "Blade Oath").is_empty() and not skill(list, "Rally").is_empty(), "Blade Oath and Rally are Abilities now")
	# --- Damage taken.
	give(wyr, ["sworn_shield"])
	check(a._path_guard(al, 100) == 85, "Sworn Shield: an ally within 3 m takes 15% less")
	check(a._path_guard(me, 100) == 100, "and one further off doesn't")
	give(wyr, ["unyielding"])
	wyr.hp = int(wyr.max_hp * 0.5)
	var left := a._path_last_stands(wyr, 9999)
	check(left == wyr.hp + wyr.shield - 1, "Unyielding: a hit that would down Wyr leaves them at 1 HP")
	check(a._path_last_stands(wyr, 9999) == 9999, "once a fight")
	wyr.hp = wyr.max_hp
	give(wyr, ["last_bastion"])
	al.hp = 10
	var wyr_before := wyr.hp
	var al_takes := a._path_last_stands(al, 60)
	check(al_takes == 0 and wyr_before - wyr.hp == 30, "Last Bastion: Wyr steps in and takes the hit at half (%d)" % (wyr_before - wyr.hp))
	check(a._path_last_stands(al, 60) == 60, "once a fight")
	al.hp = al.max_hp
	wyr.hp = wyr.max_hp
	give(wyr, ["martyrs_call"])
	wyr.add_status("guarding", 3, wyr)
	wyr.set_meta("martyrs_call_gain", 0.0)
	var max_before := a.current_max_ap
	for i in 15:
		a._hurt(wyr, 1, true, "test", s, "Swipe")
	check(is_equal_approx(a.current_max_ap - max_before, 30.0), "Martyr's Call: each strike while Taunt's up raises max AP 3, +30 at most (%d)" % roundi(a.current_max_ap - max_before))
	wyr.statuses.erase("guarding")
	wyr.hp = wyr.max_hp
	give(wyr, ["bedrock"])
	wyr.add_status("brace", 2, wyr)
	var at := wyr.global_position
	a._knock_away(wyr, wyr.global_position + Vector3(0, 0, -1), 4.0)
	check(wyr.global_position.distance_to(at) < 0.01, "Bedrock: Braced, Wyr isn't knocked back")
	wyr.statuses.erase("brace")
	# --- Parries.
	give(wyr, ["retaliate", "battle_rhythm"])
	a._path_parry(wyr)
	check(not wyr.has_meta("retaliate_ready") and wyr.has_meta("rhythm_ready"), "a Parry: Battle Rhythm ready; Retaliate only when Braced")
	wyr.add_status("brace", 2, wyr)
	a._path_parry(wyr)
	check(wyr.has_meta("retaliate_ready"), "Braced, a Parry readies Retaliate")
	a.controlled = wyr
	var slash := move_named(Moves.attacks("knight"), "Slash")
	var groups := [{"start": 0, "length": 1, "move": slash.duplicate(true)}, {"start": 1, "length": 1, "move": slash.duplicate(true)}]
	a._apply_path_discounts(groups)
	check(int(groups[0]["move"]["cost"]) == 0 and int(groups[1]["move"]["cost"]) == int(slash["cost"]), "Retaliate: the first Slash on the bar is free, only the first")
	wyr.remove_meta("retaliate_ready")
	wyr.set_meta("blade_oath", true)
	var art := move_named(Moves.arts("knight"), "Double Slash").duplicate(true)
	art["cost"] = 20
	var g2 := [{"start": 0, "length": 2, "move": art}]
	a._apply_path_discounts(g2)
	check(int(g2[0]["move"]["cost"]) == 10 and g2[0]["move"].get("_blade_oath", false), "Blade Oath: the next Art costs 10 less and can't be Countered")
	wyr.remove_meta("blade_oath")
	# --- Moves as they land.
	give(wyr, ["heavy_hand", "holdfast", "shield_wall_plus"])
	var smash := a._path_move(wyr, move_named(Moves.arts("knight"), "Smash"))
	check(is_equal_approx(float(smash["knockback"]), 6.0) and not smash.get("knockback_unguarded", false), "Heavy Hand: Smash always knocks back, 6 m")
	var gs := a._path_move(wyr, move_named(Moves.attacks("knight"), "Guard Strike"))
	check(is_equal_approx(float(gs["freeze"]), 0.8), "Holdfast: Guard Strike halts 0.8 s")
	var wall := a._path_move(wyr, move_named(Moves.arts("knight"), "Shield Wall"))
	check(is_equal_approx(float(wall["barrier"]), 0.2), "Shield Wall+: the barrier is 20% of max HP")
	give(wyr, ["clean_cuts"])
	var ds := move_named(Moves.arts("knight"), "Double Slash").duplicate(true)
	ds["cost"] = 20
	var entry := a._plan_slot(ds)
	check((entry["hits"] as Array).size() == 3 and is_equal_approx(float(entry["hits"][2]), 0.7), "Clean Cuts: Double Slash becomes 3 lighter hits (0.85, 0.85, 0.7)")
	# Executioner.
	give(wyr, ["executioner"])
	s.hp = s.max_hp
	var hp0 := s.hp
	a._resolve_combo_hit(wyr, s, move_named(Moves.attacks("knight"), "Slash"), 1.0)
	var normal := hp0 - s.hp
	s.hp = int(s.max_hp * 0.2)
	hp0 = s.hp
	a._resolve_combo_hit(wyr, s, move_named(Moves.attacks("knight"), "Slash"), 1.0)
	var low := hp0 - s.hp
	check(low > normal, "Executioner: more damage to an enemy under 30%% HP (%d vs %d)" % [low, normal])
	s.hp = s.max_hp
	# Sunder.
	give(wyr, ["sunder"])
	var def := EnemySkill.new()
	def.stagger_bar = 100
	s.loaded_def = def
	s.stagger_fill = 0.0
	a._sunder(s)
	check(absf(s.stagger_fill - s.stagger_need(def) * 0.25) < 0.01, "Sunder: a quarter of a Stagger bar")
	s.loaded_def = null
	s.stagger_fill = 0.0
	# Provoking Blow.
	give(wyr, ["provoking_blow"])
	s.statuses.erase("taunt")
	s.control_used = false
	a._resolve_combo_hit(wyr, s, move_named(Moves.attacks("knight"), "Guard Strike"), 1.0)
	check(int(s.statuses.get("taunt", {}).get("turns", 0)) == 2, "Provoking Blow: Guard Strike draws aggro for 2 turns")
	s.hp = s.max_hp
	# --- Support.
	give(wyr, ["lasting_wall", "mending_wall"])
	al.burn_turns = 2
	var w2 := move_named(Moves.arts("knight"), "Shield Wall").duplicate()
	a._give_barrier(wyr, w2)
	check(al.burn_turns == 0, "Mending Wall: the barrier clears an ailment (burning)")
	check(not al.shield_stacks.is_empty() and int(al.shield_stacks[-1]["turns"]) >= 999, "Lasting Wall: the barrier stays until it's broken")
	give(wyr, ["shared_brace"])
	a.controlled = wyr
	a.ap = 100.0
	a._use_skill(skill(Moves.skills_of(wyr), "Brace"), null, wyr.global_position)
	check(wyr.statuses.has("brace") and al.statuses.has("brace") and not me.statuses.has("brace"), "Shared Brace: the nearest ally is Braced too")
	give(wyr, ["vigil"])
	al.take_damage(99999, false)
	check(al.is_down, "(Albert down beside Wyr)")
	a.ap = 100.0
	a._skill_used = false
	a._use_skill(skill(Moves.skills_of(wyr), "Light Heal"), wyr, wyr.global_position)
	check(not al.is_down and al.hp == ceili(al.max_hp * 0.1), "Vigil: Light Heal lifts a downed ally within 3 m at 10%% HP (%d)" % al.hp)
	wyr.set_meta("extra_skills", ["Rally"])
	give(wyr, [])
	a.ap = 100.0
	a._skill_used = false
	a._use_skill(skill(Moves.skills_of(wyr), "Rally"), null, wyr.global_position)
	check(al.has_meta("rallied") and not me.has_meta("rallied"), "Rally: allies within 6 m")
	a.ap = 0.0
	a._party_turn_gains(al)
	check(is_equal_approx(a.ap, minf(a._turn_start_ap_now() + 10.0, a.current_max_ap)), "get 10 more AP when their turn starts (%.0f)" % a.ap)
	give(wyr, ["second_oath"])
	wyr.hp = wyr.max_hp - 40
	al.hp = 10
	var w_before := wyr.hp
	a._use_item(Items.info(Items.POTION), wyr, al)
	var al_healed := al.hp - 10
	check(wyr.hp - w_before == ceili(al_healed * 0.5), "Second Oath: a Potion for an ally heals Wyr by half as much")
	give(wyr, ["banner"])
	check(is_equal_approx(a._banner_extra(), 2.0), "Banner: Perfects raise max AP by 2 more while Wyr stands")
	give(wyr, [])
	check(is_equal_approx(a._banner_extra(), 0.0), "(not without it)")
	# Every node marked as working.
	var all_built := true
	for path in SkillPaths.PATHS:
		for n in SkillPaths.path_nodes("knight", path):
			all_built = all_built and n.get("built", true)
	check(all_built, "every node on every path works in fights")
	_start_combo()
	return false


# --- A real combo: Crusader's Edge with every hit Perfect (the opening hit
# by Battle Rhythm alone), for Momentum, Unbroken Line and Relentless.
var combo_step := 0
var pressed := {}
var head_start_seen := 0.0
func key(down):
	var ev := InputEventAction.new()
	ev.action = "confirm"
	ev.pressed = down
	a._menu_input(ev)
func _start_combo() -> void:
	ArtsBook.discover("knight", "Crusader's Edge")
	give(wyr, ["momentum", "unbroken_line", "relentless", "battle_rhythm"])
	wyr.set_meta("rhythm_ready", true)
	wyr.remove_meta("unbroken_used")
	s.hp = s.max_hp * 20
	s.max_hp = s.hp
	wyr.global_position = s.global_position + Vector3(0, 0, s.body_radius + 1.0)
	a._set_controlled(wyr)
	a.active = wyr
	a.ap = 200
	a.current_max_ap = 200
	a._command_phase = false
	a._open_combo_bar(s)
	wyr.combo_limit = 200.0
	# Crusader's Edge, picked by name: story Wyr lists Sweep second.
	var names: Array = a._moves.map(func(m: Dictionary) -> String: return String(m["name"]))
	for move_name in ["Slash", "Slash", "Thrust", "Guard Strike"]:
		a._add_to_combo(names.find(move_name))
	a._execute_combo()
	combo_step = 1
func _physics_process(_d) -> bool:
	return false
func _combo_tick() -> bool:
	if a._menu_mode != BattleMenu.Mode.EXECUTING:
		var st: Dictionary = a.stats
		check(int(st.get("battle_rhythm", 0)) == 1, "Battle Rhythm: the opening hit was Perfect without a press")
		check(a._combo_perfects >= 3, "every hit Perfect (%d)" % a._combo_perfects)
		check(int(st.get("unbroken_line", 0)) == 1, "Unbroken Line: Crusader's Edge all Perfect gives 20 AP back")
		check(int(st.get("relentless", 0)) == 1 and head_start_seen >= 25.0, "Relentless: the next turn comes 25%% sooner (%.0f)" % head_start_seen)
		print("FAILS: %d" % fails)
		quit()
		return true
	head_start_seen = maxf(head_start_seen, a._turn_head_start)
	if a._exec_lead_in > 0 or a._exec_reveal_left > 0 or a._exec_outro >= 0.0:
		return false
	var e = a._plan[a._exec_slot]
	var dur: float = e["duration"]
	var win: float = float(e["window"]) * dur
	var times: Array = e["times"]
	for i in times.size():
		if a._exec_slot == 0 and i == 0:
			continue  # (Battle Rhythm does this one)
		var ht: float = dur * float(times[i])
		var k := "%d:%d" % [a._exec_slot, i]
		if not pressed.has(k) and a._exec_time >= ht - win * 0.5:
			pressed[k] = true
			key(true)
			key(false)
	return false
