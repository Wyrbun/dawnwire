extends SceneTree
# The Compound, stage 2: the intake hall. Two round automatons roll their
# circuit on the track (on their own, whatever the party does); they never
# fight. The first time in: the scene (Merlowe and Albert remark on them,
# one comes at the party), Wyr throws a marble that knocks it back and
# stuns it (its sight goes out), it sounds the alarm, the alcove's panel
# slides up and the Defective Sentry steps out: a set fight (one weak
# swipe, low HP, no Defend; before Aurora). Beaten: Victory, back in the
# hall, the party's lines, the alcove open and empty. Later: a marble on a
# round automaton stuns it; a swing at one knocks it back (no fight); one
# that sees the party beeps, but nothing's left to answer.
var t := 0.0
var cone_err := INF
var step := 0
var fails := 0
var f: FieldScene
var b: BattleArena
var lines_seen: Array = []
var start_pos: Array = []
var stunned_seen := false
var knocked := 0.0
var round_at := Vector3.ZERO
const R := "res://scenes/field/rooms/"
var held_from: Array = []
var drift := 0.0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func _initialize():
	FieldScene.fights_on = true
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	for n in ["marble_bag", "compound_door_open", "hunters_left", "compound_stairs_seen"]:
		FieldState.set_flag(n)
	FieldState.add_tool("marble_bag")
	FieldScene.start_room = R + "compound_intake.tscn"
	FieldScene.start_entry = "from_stairs"
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	change_scene_to_file(FieldScene.SCENE)
func find(type) -> Node:
	for c in root.get_children():
		if is_instance_of(c, type): return c
	return null
func next():
	step += 1
	t = 0.0
func said(part: String) -> bool:
	return lines_seen.any(func(l): return String(l[1]).contains(part))
func decor():
	return f.room.get_node("Decor")
func _process(d) -> bool:
	t += d
	if f and is_instance_valid(f) and f.talk_ui.waiting:
		lines_seen.append([f.talk_ui.speaker, f.talk_ui.text])
		f.talk_ui.advance()
	if t > 40.0:
		check(false, "step %d timed out" % step)
		print("FAILS: ", fails)
		quit()
		return true
	match step:
		0:
			f = find(FieldScene)
			if f == null or t < 0.3 or f.changing: return false
			var dec = decor()
			check(dec.automatons.size() == 2 and dec.automatons.all(func(a): return a.alarm_only and a.fighter_scene == null), "two round automatons, which never fight")
			check(dec.sentry != null and not dec.sentry.visible, "a sentry waits behind the alcove's panel")
			start_pos = dec.automatons.map(func(a): return a.global_position)
			next()
		1:
			if t < 1.0 or not f.camera.shot_on:
				if t < 4.0: return false
			var dec = decor()
			check(FieldState.flag("compound_intake_seen") and f.in_scene, "coming in: the scene, straight away (Wyr can't walk off)")
			# (Thiago, 5 Dec) It opens on them rolling their circuit, cones
			# sweeping: the scene shows how they work.
			var rolled: bool = dec.automatons.any(func(a): return a.global_position.distance_to(start_pos[dec.automatons.find(a)]) > 0.5)
			check(rolled and f.camera.shot_on, "the scene opens on them rolling their circuit, the camera on them")
			next()
		2:
			if not f.in_scene and t < 2.0: return false
			check(FieldState.flag("compound_intake_seen"), "the scene")
			next()
		3:
			var dec = decor() if is_instance_valid(f) and f.room else null
			if dec:
				cone_err = minf(cone_err, dec.intro_cone_error)
			# (6 Dec) Held still on their track from Merlowe's first line.
			if dec and said("moving. On their own"):
				if held_from.is_empty():
					for a in dec.automatons:
						held_from.append(a.global_position)
				for i in dec.automatons.size():
					drift = maxf(drift, dec.automatons[i].global_position.distance_to(held_from[i]))
			for a in (dec.automatons if dec else []):
				if a.is_stunned():
					if not stunned_seen:
						round_at = a.global_position
					stunned_seen = true
					knocked = maxf(knocked, a.global_position.distance_to(round_at))
			b = find(BattleArena)
			if b == null: return false
			check(said("moving. On their own") and said("still on duty") and said("looking right at us"), "Merlowe and Albert see them; one stops and looks at them")
			check(cone_err < 10.0, "it turns its head and its sight cone swings round with it onto the party (%.1f° off)" % cone_err)
			check(not held_from.is_empty() and drift < 0.1, "from the first line on they hold still on their track (moved %.2f)" % drift)
			check(stunned_seen and knocked < 0.1, "Wyr's marble stuns it, and it stays on its track (moved %.2f)" % knocked)
			check(said("You hit it") and said("more than plates"), "the party sees the marble can do that")
			check(said("coming out of it") and said("called for help"), "it calls a sentry out of the wall")
			next()
		4:
			if t < 1.0: return false
			check(b.enemies.size() == 1 and b.enemies[0].display_name == "Defective Sentry", "the fight: the Defective Sentry")
			var e: Combatant = b.enemies[0]
			check(e.max_hp <= 120 and e.skills.all(func(k): return k.damage <= 14), "it goes down fast, hits softly (HP %d, %d moves, none over 14)" % [e.max_hp, e.skills.size()])
			check(not e.skills.any(func(k): return k.kind == 2 or k.kind == 3), "no Defend or Parry")
			check(not b.field_director.fight.can_escape and b.timeline_bar.simple, "no escaping; before Aurora (the plain bar)")
			for x in b.enemies:
				x.take_damage(x.max_hp * 3, false)
			b._check_party()
			b._check_enemies()
			next()
		5:
			if b.field_director._panel == null and t < 10.0: return false
			check(b.field_director._panel != null and b.field_director._panel.won, "Victory")
			if b.field_director._panel:
				b.field_director._panel.close()
			next()
		6:
			f = find(FieldScene)
			if f == null or f.changing or t < 1.0: return false
			check(FieldState.flag("won_intake_sentry"), "beaten")
			var dec = decor()
			check(dec.sentry == null and dec.alcove_panel.position.y < -2.0, "back in the hall: the alcove's open and empty")
			next()
		7:
			if not FieldState.flag("compound_intake_after") or t < 9.0:
				if t < 12.0: return false
			check(FieldState.flag("compound_intake_after"), "the party's few words after")
			# The fight's won: the round automatons are removed and their sight cones are gone.
			var live_autos := f.enemies.filter(func(e): return e is RoundAutomaton and not e.gone)
			var any_cone: bool = decor().automatons.any(func(a): return is_instance_valid(a) and a._cone != null and a._cone.is_visible_in_tree())
			check(live_autos.is_empty() and not any_cone, "the fight won, the round automatons are removed and no sight cones show")
			next()
		8:
			if t < 0.8: return false
			check(find(BattleArena) == null and not f.in_scene, "the cleared hall starts no fight")
			print("FAILS: ", fails)
			quit()
			return true
	return false
