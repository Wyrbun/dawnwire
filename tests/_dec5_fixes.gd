extends SceneTree
# Thiago's play-test notes (5 Dec):
# - Once a fight in a room is won, its automatons and sentries switch off:
#   they stay where they are, their sight gone, they can't be fought or
#   knocked back (the intake hall).
# - Sentries stopped at the end of their round look out over the room, not
#   at the wall or the shelf end (the storage hall).
# - The treasure hunters' room is dark (they couldn't see who it was).
# - A sword or dagger swing plays only the slash (no blade ring).
# - A double right-click resets the camera, like Reset camera (V / R3).
# - The Prologue's experience and drops (sentries 30, the Automaton 60).
var t := 0.0
var step := 0
var fails := 0
var f: FieldScene
const R := "res://scenes/field/rooms/"
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func _initialize():
	# The easy ones first.
	var hunters := load(R + "mine2_hunters.tscn").instantiate() as FieldRoom
	var cave := load(R + "mine_cave.tscn").instantiate() as FieldRoom
	check(hunters.sun_energy <= 0.25 and hunters.ambient_energy <= 0.3 and cave.sun_energy > hunters.sun_energy * 3.0,
		"the hunters' room is dark (light %.2f, ambient %.2f; the cave %.2f)" % [hunters.sun_energy, hunters.ambient_energy, cave.sun_energy])
	hunters.free()
	cave.free()
	var knight := (load("res://scenes/characters/knight.tscn") as PackedScene).instantiate() as Combatant
	var assassin := (load("res://scenes/characters/assassin.tscn") as PackedScene).instantiate() as Combatant
	Sfx.recent.clear()
	for k in 60:
		BattleSounds.swing(knight, {"name": "Slash"})
		BattleSounds.swing(assassin, {"name": "Stab"})
	check(Sfx.recent.size() == 64 and Sfx.recent.all(func(s): return s == "swing"), "sword and dagger swings: only the slash (%s)" % [Sfx.recent.filter(func(s): return s != "swing")])
	knight.free()
	assassin.free()
	var dbl := InputEventMouseButton.new()
	dbl.button_index = MOUSE_BUTTON_RIGHT
	dbl.pressed = true
	dbl.double_click = true
	var one := dbl.duplicate()
	one.double_click = false
	var left := dbl.duplicate()
	left.button_index = MOUSE_BUTTON_LEFT
	check(FieldCamera._double_right(dbl) and not FieldCamera._double_right(one) and not FieldCamera._double_right(left), "a double right-click resets the camera (a single one, or the left, doesn't)")
	# The Prologue's experience: sentries 30, the Automaton 60; Lv 2 after
	# the intake hall, Lv 4 after the storage hall, Lv 5 after the boss.
	var sentry := FieldRewards.experience("Defective Sentry")
	var boss := FieldRewards.experience("Haywire Automaton")
	check(sentry == 30 and boss == 60 and FieldRewards.experience("Defective Sentry B") == 30, "experience: a sentry 30, the Automaton 60")
	check(PartyLevels.level(sentry) == 2 and PartyLevels.level(sentry * 4) == 4 and PartyLevels.level(sentry * 4 + boss) == 5,
		"Lv 2 after the intake hall, Lv 4 after the storage hall, Lv 5 after the Automaton")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var got := 0
	for k in 20:
		got += 1 if FieldRewards.roll_drops("Haywire Automaton", rng).has("Potion") else 0
	check(got == 20, "the Automaton always drops a Potion")
	# The intake hall, after a fight there was won.
	FieldScene.fights_on = true
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	for n in ["marble_bag", "compound_door_open", "hunters_left", "compound_stairs_seen", "compound_intake_seen", "compound_intake_after", "won_intake"]:
		FieldState.set_flag(n)
	FieldState.add_tool("marble_bag")
	FieldState.set_flag(FieldScene.CONSTRUCTS_OFF + R + "compound_intake.tscn")
	FieldScene.start_room = R + "compound_intake.tscn"
	FieldScene.start_entry = "from_stairs"
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	change_scene_to_file(FieldScene.SCENE)

func find(type) -> Node:
	for c in root.get_children():
		if is_instance_of(c, type): return c
	return null
var spots := {}
var looked_out := false
var walker: FieldEnemy = null
func _process(d) -> bool:
	t += d
	if f and is_instance_valid(f) and f.talk_ui and f.talk_ui.waiting:
		f.talk_ui.advance()
	if t > 40.0:
		check(false, "step %d timed out" % step)
		return _done()
	match step:
		0:
			f = find(FieldScene)
			if f == null or t < 0.8 or f.changing: return false
			var autos := f.enemies.filter(func(e): return e is RoundAutomaton and not e.gone)
			var any_cone: bool = f.room.find_children("*", "RoundAutomaton", true, false).any(func(e): return e._cone != null and e._cone.is_visible_in_tree())
			check(autos.is_empty() and not any_cone, "a won fight here: the automatons are removed and no sight cones show (%d)" % autos.size())
			step = 1
			t = 0.0
		1:
			if t < 1.0: return false
			check(not f.in_scene and find(BattleArena) == null, "the cleared room starts no fight")
			f.go_to(R + "compound_storage.tscn", "from_sorting")
			step = 2
			t = 0.0
		2:
			if t < 1.0 or f.changing: return false
			f.leader.place(Vector3(14, 0, 9), 0.0)  # (out of their sight)
			for e in f.enemies:
				if e.name == "NorthWalker":
					walker = e
			check(walker != null and not walker.off, "the storage hall's sentries are on (no fight won there)")
			# Walls (no popping): the south wall, facing a camera to the south,
			# stays while the party's at the far (north) side, and fades out
			# when they're right by it.
			var area: Rect2 = f.room.battle_area
			var south := f.room.get_node("Geometry/Wall_S0") as CSGBox3D
			var cam_at := f.room.to_global(Vector3(area.get_center().x, 9.0, area.end.y + 9.0))
			var far_side := f.room.to_global(Vector3(area.get_center().x, 0, area.position.y + 1.5))
			var near_side := f.room.to_global(Vector3(area.get_center().x, 0, area.end.y - 1.2))
			for k in 30:
				f.room.cut_away(cam_at, far_side, 0.1)
			var kept: bool = south.visible and south.transparency < 0.01
			for k in 30:
				f.room.cut_away(cam_at, near_side, 0.1)
			var gone: bool = not south.visible
			check(kept and gone, "a wall facing the camera stays while the party's far from it (no popping), and fades out when they're by it")
			step = 3
			t = 0.0
		3:
			# At the end of its round, before it moves on, it looks out over
			# the room.
			if walker._wait > 0.0 and walker._wait < 0.4 and walker.state == FieldEnemy.State.UNAWARE:
				var mid := walker._room_middle()
				var to := mid - walker.global_position
				to.y = 0.0
				var fwd := Vector3(-sin(walker.facing), 0, -cos(walker.facing))
				if fwd.dot(to.normalized()) > 0.85:
					looked_out = true
			if not looked_out and t < 30.0: return false
			check(looked_out, "a sentry stopped at the end of its round looks out over the room, not at the wall")
			return _done()
	return false

func _done() -> bool:
	print("FAILS: %d" % fails)
	quit()
	return true
