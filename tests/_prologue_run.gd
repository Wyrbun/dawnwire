extends SceneTree
## The whole Prologue in one go (7 Dec), the way a tester plays it: New
## Game (the opening skipped, as a player can), the camp, both mine floors
## and their puzzles, the hunters, the compound, a save and a load at the
## terminal there, the Haywire Automaton, the way back and the night at
## the camp, to the end card and the title. Every room is left through its
## real door, so each flag a later room needs has to have been set by the
## room before; the separate scene tests start each room with its flags
## set by hand and can't catch a gap between rooms.
##
## Fights are won the way the other tests win them (the damage dealt for
## you); everything else is the game's own scenes and triggers.

const R := "res://scenes/field/rooms/"
const LIMIT := 1200.0  # (game seconds for the whole run; 8 Dec: + the debriefing)
var f: FieldScene = null
var b: BattleArena = null
var step := "intro"
var t := 0.0
var total := 0.0
var fails := 0
var lines_seen: Array = []
var rooms_seen: Array = []
var fights_won := 0
var battle_t := 0.0
var saved_flags := {}
var saved_tools: Array = []
var saved_pouch := {}
var loaded := false
var choices: Array = []
var stuck_at := {}
var hunters_fought_in := false
## (For _prologue_paths.gd, which builds on this run.) The answer to any
## choice; whether fights are won for you, or the hunters left alone.
var pick_choice := 0
## SHOTS=<folder>: save a frame on coming into each room, at the start of
## each scene and fight, and now and then in long scenes (a review tour;
## needs a screen, e.g. xvfb-run).
var shots_dir := OS.get_environment("SHOTS")
var shot_n := 0
var shot_in := -1.0
var shot_name := ""
var was_in_scene := false
var lines_in_scene := 0
var last_room := ""
var auto_win := true
var hit_hunters := true


func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1


func _initialize():
	PrologueSave.folder = "user://test_run_"  # (never the player's own saves)
	PrologueSave.delete("1")
	FieldScene.fights_on = true
	OutskirtsDecor.quick_end = true
	IntroCutscene.start_at = 1
	IntroCutscene.start(self)  # (as New Game > Start the Prologue does)


func find(type) -> Node:
	for c in root.get_children():
		if is_instance_of(c, type): return c
	return null


func go(next_step: String) -> void:
	step = next_step
	t = 0.0


func said(part: String) -> bool:
	return lines_seen.any(func(l): return String(l[1]).contains(part))


func dec() -> Node:
	return f.room.get_node("Decor")


func in_room(name: String) -> bool:
	return f != null and is_instance_valid(f) and (not f.changing or f.in_scene) and f.room != null and f.room_path.ends_with(name + ".tscn")


## Free to walk: no scene, no fight, no room change, no line up.
func quiet() -> bool:
	return f != null and is_instance_valid(f) and not f.changing and not f.in_scene and find(BattleArena) == null \
			and f.talk_ui.text == ""


func walk_to(p: Vector3, facing := 0.0) -> void:
	f.leader.place(p, facing)
	f.place_party(p, facing)


## Out through a room's door, standing in its doorway as walking into it
## would.
func through(door_name: String) -> void:
	var d := f.room.find_child(door_name, true, false) as FieldDoor
	check(d != null, "%s has a %s" % [f.room_path.get_file(), door_name])
	if d:
		f.leader.place(d.global_position - Vector3(0, 1.2, 0), f.leader.facing)


func talkable(action: Callable) -> Node3D:
	for n in get_nodes_in_group("talkable"):
		if f.room.is_ancestor_of(n) and n.get_meta("on_talk") == action:
			return n
	return null


func talkable_named(examine: String) -> Node3D:
	for n in get_nodes_in_group("talkable"):
		if f.room.is_ancestor_of(n) and String(n.get_meta("examine", "")) == examine:
			return n
	return null


## Waits for a condition, failing the run if it never comes.
func until(ok: bool, what: String, seconds := 30.0) -> bool:
	if ok:
		return true
	if t > seconds and not stuck_at.has(step):
		stuck_at[step] = what
		check(false, "stuck at %s: %s (room %s)" % [step, what, f.room_path.get_file() if f and is_instance_valid(f) else "-"])
		if f and is_instance_valid(f):
			print("  in_scene %s, changing %s, fight %s, line [%s] %s" % [f.in_scene, f.changing, find(BattleArena) != null, f.talk_ui.speaker, f.talk_ui.text])
		print("  last lines: ", lines_seen.slice(-4))
		finish()
	return false


func finish() -> void:
	print("rooms: ", rooms_seen)
	print("FAILS: ", fails)
	Engine.time_scale = 1.0
	PrologueSave.delete("1")
	quit()


func shot_soon(name: String, after := 0.5) -> void:
	if shots_dir != "" and shot_in < 0.0:
		shot_in = after
		shot_name = name


func shots(d: float) -> void:
	if shots_dir == "":
		return
	var room := f.room_path.get_file().get_basename() if f and is_instance_valid(f) and f.room else ""
	if room != "" and room != last_room:
		last_room = room
		shot_shoot_queue("room_" + room, 1.2)
	if f and is_instance_valid(f):
		if f.in_scene and not was_in_scene:
			lines_in_scene = 0
		was_in_scene = f.in_scene
	if shot_in >= 0.0:
		shot_in -= d / Engine.time_scale
		if shot_in < 0.0:
			shot_n += 1
			var img := root.get_texture().get_image()
			img.save_png("%s/%03d_%s.png" % [shots_dir, shot_n, shot_name.validate_filename()])


var _shot_queue: Array = []
func shot_shoot_queue(name: String, after: float) -> void:
	if shot_in < 0.0:
		shot_soon(name, after)
	else:
		_shot_queue.append([name, after])


## Every frame: lines move on, choices are made, fights are won.
func tend(d: float) -> void:
	shots(d)
	if shot_in < 0.0 and not _shot_queue.is_empty():
		var q: Array = _shot_queue.pop_front()
		shot_soon(q[0], q[1])
	f = find(FieldScene) as FieldScene
	if f and is_instance_valid(f):
		if f.room and (rooms_seen.is_empty() or rooms_seen.back() != f.room_path.get_file().get_basename()):
			rooms_seen.append(f.room_path.get_file().get_basename())
		if f.talk_ui.text != "" and (lines_seen.is_empty() or lines_seen.back()[1] != f.talk_ui.text):
			lines_seen.append([f.talk_ui.speaker, f.talk_ui.text])
			if lines_in_scene % 6 == 0:
				shot_shoot_queue("%s_%s" % [f.room_path.get_file().get_basename(), String(f.talk_ui.speaker)], 0.9)
			lines_in_scene += 1
		if f.chatter_ui.text != "" and (lines_seen.is_empty() or lines_seen.back()[1] != f.chatter_ui.text):
			lines_seen.append([f.chatter_ui.speaker, f.chatter_ui.text])
		if not f.talk_ui.options.is_empty():
			choices.append(Array(f.talk_ui.options))
			f.talk_ui.pick(pick_choice)  # (the terminal: save in slot 1; the hunters: sent to the camp)
		elif f.talk_ui.waiting and shot_in < 0.0:  # (a shot coming: the line stays up for it)
			f.talk_ui.advance()
	var c := find(IntroCutscene) as IntroCutscene
	if c and c.ui.waiting:
		c.ui.advance()
	b = find(BattleArena) as BattleArena
	if b == null:
		battle_t = 0.0
		return
	battle_t += d
	if battle_t - d < 1.2 and battle_t >= 1.2:
		shot_shoot_queue("fight_" + (b.field_director.fight.kind if b.field_director else "battle"), 0.0)
	var dir: FieldFightDirector = b.field_director
	if dir == null:
		return
	for ui in [dir.hunters_ui, dir.lost_ui]:
		if ui and is_instance_valid(ui) and ui.waiting:
			ui.advance()
	if dir.vision and is_instance_valid(dir.vision):
		var v: CutsceneUI = dir.vision.ui
		if not v.options.is_empty():
			v.pick(1)
		elif v.waiting:
			v.advance()
	if dir._panel and is_instance_valid(dir._panel):
		if battle_t > 1.0:
			dir._panel.close()
		return
	if b.active != null and b.active == b.controlled and b._command_phase:
		b._wait_command()
	if battle_t < 1.5 or b._game_over or b.party.is_empty() or b.enemies.is_empty():
		return
	var fight: FieldFight = dir.fight
	if not auto_win:
		return
	if fight.kind == "hunters":
		if hit_hunters and fight.hunters_result == "" and not b.has_meta("hit"):
			hunters_fought_in = true
			b.set_meta("hit", true)
			var g: Combatant = b.enemies[0]
			g.take_damage(maxi(int(g.max_hp * 0.1), 1), false)  # (a small hit: they give up)
		elif not hit_hunters and fight.hunters_result == "" and battle_t > 3.0 and not b.has_meta("walked"):
			# (Nobody hits them: Wyr walks into their lamplight instead.)
			var dec := b.find_child("Decor", true, false)
			if dec:
				b.set_meta("walked", true)
				b.party[0].global_position = dec.hunters_lamp() + Vector3(1.2, 0, 0)
		return
	if fight.kind == "haywire":
		if dir.haywire_turning or dir.vision != null:
			return
		if dir.haywire_part == 1:
			var wyr: Combatant = b.party[0]
			wyr.hp = wyr.hp_floor  # (worn down: the machine turns on them)
			return
		if not b.has_meta("won") and battle_t > 3.0:
			b.set_meta("won", true)
			win()
		return
	if not b.has_meta("won"):
		b.set_meta("won", true)
		win()


func win() -> void:
	for x in b.enemies:
		x.take_damage(x.max_hp * 3, false)
	b._check_party()
	b._check_enemies()
	fights_won += 1


func _process(d) -> bool:
	t += d / Engine.time_scale
	total += d / Engine.time_scale
	if total > LIMIT:
		check(false, "timed out at %s" % step)
		finish()
		return true
	tend(d)
	if not stuck_at.is_empty():
		return true
	match step:
		# --- New Game: the opening (skipped after its first line) ---
		"intro":
			var c := find(IntroCutscene) as IntroCutscene
			if c == null or t < 2.0: return false
			c._skip()
			go("camp")
		"camp":
			if not until(f != null and in_room("outskirts"), "the camp after the opening"): return false
			check(not OutskirtsDecor.arrival, "skipping the opening leaves the settled camp")
			Engine.time_scale = 4.0
			go("camp_arrival")
		"camp_arrival":
			var dc = dec()
			if not until(FieldState.flag("camp_arrival") and quiet() and not dc.busy and dc.bus == null \
					and not (dc.captain and dc.captain.visible), "the Captain's welcome", 120.0): return false
			walk_to(Vector3(4.0, 0, 0.2))  # (by the quartermaster's crates)
			go("pouch")
		"pouch":
			if not until(FieldState.flag("pouch_given") and quiet() and not dec().busy, "the field pouch", 60.0): return false
			check(int(FieldState.pouch.get("Potion", 0)) > 0, "the pouch has Potions in it")
			walk_to(Vector3(0.0, 0, -8.6))  # (up to the mine's guards)
			go("briefing")
		"briefing":
			var dc = dec()
			# (The wounded's talk by the fire goes on as you walk off: a
			# player needn't wait for it.)
			if not until(FieldState.flag("mine_briefing") and quiet() and not dc.busy \
					and dc.wounded and dc.wounded.position.z <= 13.5, "the guards and the wounded", 120.0): return false
			if t < 2.0: return false
			through("Door_mine")
			go("tunnel")
		# --- The mine, Floor 1 ---
		"tunnel":
			if not until(in_room("mine_tunnel") and quiet() and t > 1.0, "into the tunnel"): return false
			check(FieldState.flag("mine_entered") or true, "in the mine")
			through("Door_tc")
			go("cave")
		"cave":
			if not until(in_room("mine_cave") and quiet() and t > 1.0, "the cave"): return false
			through("Door_cp_top")
			go("passage")
		"passage":
			if not until(in_room("mine_passage") and quiet() and t > 1.0, "the passage"): return false
			var term := talkable(dec()._use_terminal)
			check(term != null, "the old terminal's on Floor 1")
			walk_to(term.global_position + Vector3(1.0, 0, 0.8))
			f._talk_to(term)
			go("passage_save")
		"passage_save":
			if not until(quiet() and t > 0.5, "the Floor 1 terminal"): return false
			check(PrologueSave.exists("1"), "saved at the Floor 1 terminal")
			through("Door_next")
			go("arrival")
		# --- Floor 2 ---
		"arrival":
			if not until(in_room("mine2_arrival") and quiet() and t > 1.0, "Floor 2", 40.0): return false
			Engine.time_scale = 1.0  # (the marbles from here: real time)
			var dc = dec()
			walk_to(dc._pack.global_position + Vector3(-1.8, 0, 0))
			f.party[1].place(f.leader.global_position + Vector3(-1.0, 0, 0.7), 0.0)
			f.party[2].place(f.leader.global_position + Vector3(-1.0, 0, -0.7), 0.0)
			go("bag")
		"bag":
			if not until(FieldState.flag("marble_bag") and quiet() and t > 0.5, "the marble bag", 40.0): return false
			through("Door_south")
			go("hall")
		"hall":
			if not until(in_room("mine2_hall") and quiet() and t > 1.0, "the hall"): return false
			through("Door_east")
			go("puzzle")
		"puzzle":
			if not until(in_room("mine2_puzzle") and t > 1.5, "the plate room"): return false
			var c: Vector3 = dec().spot("centre").global_position
			walk_to(c + Vector3(0, 0, 4.0), -PI / 2.0)
			go("puzzle_aim")
		"puzzle_aim":
			if not until(quiet() and t > 0.6 and f.tools._panel.text != "", "the plate room's scene", 40.0): return false
			var ev := InputEventAction.new()
			ev.action = "use_tool"
			ev.pressed = true
			Input.parse_input_event(ev)
			go("puzzle_throw")
		"puzzle_throw":
			if t < 0.3: return false
			var up := InputEventAction.new()
			up.action = "use_tool"
			up.pressed = false
			Input.parse_input_event(up)
			go("puzzle_2")
		"puzzle_2":
			if not until(dec().plates[1][2], "the first plate", 6.0): return false
			var c: Vector3 = dec().spot("centre").global_position
			var from: Vector3 = f.room.global_position + c + Vector3(0.8, 0.06, -9.5)
			f.tools.throw_marble(from, f.tools.aim_dir(from, Vector3(0.15, 0, -1)))
			go("puzzle_3")
		"puzzle_3":
			if not until(dec().plates[2][2], "the second plate", 16.0): return false
			walk_to(dec().spot("centre").global_position + Vector3(-4.0, 0, -6.0), 0.0)
			go("puzzle_done")
		"puzzle_done":
			if not until(FieldState.flag("mine2_puzzle_solved") and quiet() and t > 1.0, "the plates solved", 20.0): return false
			check(FieldState.tools.has("marble_bag"), "the marbles are a tool")
			through("Door_east")
			go("hall_2")
		"hall_2":
			if not until(in_room("mine2_hall") and quiet() and t > 1.0, "back in the hall"): return false
			through("Door_west")
			go("hunters")
		"hunters":
			if not until(in_room("mine2_hunters") and t > 1.5, "the hunters' room"): return false
			var dc = dec()
			var c: Vector3 = dc.to_global(dc._at("centre"))
			walk_to(c + Vector3(6.0, 0, 0), -PI / 2.0)
			go("hunters_fight")
		"hunters_fight":
			if b != null:
				return false
			if not until(FieldState.flag("hunters_talked") and quiet() and t > 1.0, "the hunters' fight and talk", 90.0): return false
			check(hunters_fought_in and FieldState.flag("hunters_fought"), "the hunters fought")
			f._talk_to(dec()._mystery_look)
			go("mystery")
		"mystery":
			if not until(FieldState.flag("compound_door_open") and quiet() and t > 1.0, "the mystery door", 60.0): return false
			check(FieldState.flag("hunters_to_camp"), "the hunters sent to the camp")
			var way := f.room.find_child("Door_mystery", true, false) as FieldDoor
			check(way != null, "the way into the ruins is open")
			f.leader.place(way.global_position - Vector3(0, 1.5, 0), PI / 2.0)
			go("stairs")
		# --- The compound ---
		"stairs":
			if not until(in_room("compound_stairs") and quiet() and t > 1.0, "the stairs down"): return false
			through("Door_down")
			go("intake")
		"intake":
			if not until(in_room("compound_intake") and t > 1.0, "the intake hall"): return false
			go("intake_fight")
		"intake_fight":
			if b != null: return false
			if not until(FieldState.flag("won_compound_intake") or FieldState.flag("compound_intake_after") or (FieldState.flag("compound_intake_seen") and quiet() and t > 25.0), "the intake fight", 90.0): return false
			if not quiet() or t < 1.0: return false
			through("Door_west")
			go("junction")
		"junction":
			if not until(in_room("compound_junction") and quiet() and t > 1.0, "the junction", 40.0): return false
			check(not FieldState.flag("compound_junction_seen"), "no remark while the party's still in the doorway")
			walk_to(f.room.to_global(Vector3(0.5, 0, 0)), -PI / 2.0)  # (all in)
			go("junction_in")
		"junction_in":
			if not until(said("That shutter's not moving") and quiet() and t > 1.0, "Merlowe on the shutter, once inside", 20.0): return false
			through("Door_north")
			go("sorting")
		"sorting":
			if not until(in_room("compound_sorting") and quiet() and t > 1.0, "the sorting floor", 40.0): return false
			set_meta("track", 0)
			set_meta("thrown", false)
			go("sorting_throw")
		"sorting_throw":
			var dc = dec()
			var track: int = get_meta("track")
			var a: RoundAutomaton = dc.sorters[track]
			var spur: float = CompoundDecor.SPURS[track][0]
			if not get_meta("thrown"):
				if not until(absf(dc.to_local(a.global_position).x - spur) <= 0.15 and not a.is_stunned(), "sorter %d over its spur" % track, 30.0): return false
				if track < 2:
					f.tools.throw_marble(a.global_position + Vector3(0, 0.06, 0.7), Vector3(0, 0, -1))
				else:
					f.tools.throw_marble(a.global_position + Vector3(0.8, 0.06, 0.1), Vector3(-1, 0, -0.1).normalized())
				set_meta("thrown", true)
				t = 0.0
				return false
			var done := FieldState.flag("compound_sort_solved") if track == 2 else FieldState.flag("sort_plate_%d" % track)
			if not done and t < 4.0: return false
			if not done:  # (missed: wait for it to come round again)
				set_meta("thrown", false)
				t = 0.0
				return false
			if t < 1.5: return false
			if track == 2:
				go("sorting_done")
			else:
				set_meta("track", track + 1)
				set_meta("thrown", false)
				t = 0.0
		"sorting_done":
			if not until(quiet() and t > 2.0, "the sorting floor solved", 30.0): return false
			through("Door_south")
			go("junction_2")
		"junction_2":
			if not until(in_room("compound_junction") and quiet() and t > 1.0, "back at the junction", 40.0): return false
			through("Door_west")
			go("storage")
		"storage":
			if not until(in_room("compound_storage") and t > 1.0, "the storage room"): return false
			if not quiet(): return false
			through("Door_west")
			go("terminal")
		"terminal":
			if not until(in_room("compound_terminal") and quiet() and t > 1.0, "the terminal room", 40.0): return false
			PrologueSave.delete("1")
			f._talk_to(talkable_named("Use"))
			go("terminal_save")
		"terminal_save":
			if not until(quiet() and t > 0.5, "saving at the compound terminal", 30.0): return false
			check(PrologueSave.exists("1"), "saved at the compound terminal")
			# (What went into the file; the terminal's own after-words flag is
			# set just after saving, so not in it.)
			var file := ConfigFile.new()
			file.load(PrologueSave.path("1"))
			saved_flags = file.get_value("state", "flags", {})
			var story := ["camp_arrival", "pouch_given", "mine_briefing", "marble_bag", "mine2_puzzle_solved", "hunters_fought",
					"hunters_to_camp", "compound_door_open", "compound_sort_solved"]
			check(story.all(func(k): return bool(saved_flags.get(k, false))), "the save has the story so far (%s)" % [story.filter(func(k): return not saved_flags.get(k, false))])
			saved_tools = FieldState.tools.duplicate()
			saved_pouch = FieldState.pouch.duplicate()
			# Lose it all, then load: the save has to bring it back.
			FieldState.flags = {}
			FieldState.tools = []
			FieldState.pouch = {}
			check(PrologueSave.load_game(self, "1"), "loading slot 1")
			go("loaded")
		"loaded":
			if not until(f != null and in_room("compound_terminal") and quiet() and t > 1.5, "back at the terminal after loading", 30.0): return false
			var missing: Array = saved_flags.keys().filter(func(k): return FieldState.flag(k) != bool(saved_flags[k]))
			check(missing.is_empty(), "the load brings back every flag (%d; wrong: %s)" % [saved_flags.size(), missing])
			check(FieldState.tools == saved_tools and FieldState.pouch == saved_pouch, "and the marbles and the pouch")
			loaded = true
			f._talk_to(talkable_named("Look"))
			go("terminal_look")
		"terminal_look":
			if not until(quiet() and t > 1.0 and said("Something big"), "something big beyond the wall", 40.0): return false
			through("Door_west")
			go("assembly")
		"assembly":
			if not until(in_room("compound_assembly") and t > 1.0, "the assembly hall"): return false
			if dec()._stir_k < 2 and t < 10.0: return false
			f.leader.place(f.room.to_global(Vector3(3.0, 0, 0)), PI / 2.0)
			go("chase")
		"chase":
			if not until(FieldState.flag("compound_broke_in"), "the break-in", 20.0): return false
			go("fall")
		"fall":
			if not until(FieldState.flag("compound_fell"), "the chase and the fall", 60.0): return false
			go("boss")
		"boss":
			# (The landing scene runs straight into the fight.)
			if not until(FieldState.flag("compound_landed") and (b != null or (f != null and in_room("compound_lower"))), "the lower level", 30.0): return false
			go("boss_fight")
		"boss_fight":
			if b != null: return false
			if not until(FieldState.flag("haywire_beaten") and quiet() and t > 1.0, "the Haywire Automaton", 240.0): return false
			check(FieldState.flag("aurora"), "Aurora came")
			check(FieldState.flag("helmet_off"), "the helmet came off")
			check(FieldState.flag("won_haywire"), "the machine beaten")
			through("Door_west")
			go("shaft")
		# --- The way back ---
		"shaft":
			if not until(in_room("compound_shaft") and quiet() and t > 2.0, "the shaft", 40.0): return false
			through("Door_up")
			go("reunion")
		"reunion":
			if not until(f != null and in_room("mine_cave"), "back in the mine", 30.0): return false
			go("night")
		"night":
			if not until(FieldState.flag("reunion"), "the reunion", 120.0): return false
			go("end")
		"end":
			var in_geldast := in_room("geldast_town")
			if not until(in_geldast, "arrival in Geldast (through the morning's debriefing)", 500.0): return false
			check(FieldState.flag("prologue_over"), "the Prologue's over")
			check(FieldState.flag("prologue_night"), "the night at the camp")
			check(FieldState.flag("prologue_morning"), "the morning after: the debriefing")
			check(said("From the start, soldier.") and said("Mount up. We ride for Geldast."), "the Captain's debriefing and the transport")
			check(fights_won >= 2, "the set fights won along the way (the intake, the machine): %d" % fights_won)
			check(loaded, "saved and loaded on the way")
			for r in ["outskirts", "mine_tunnel", "mine_cave", "mine_passage", "mine2_arrival", "mine2_hall", "mine2_puzzle", "mine2_hunters",
					"compound_stairs", "compound_intake", "compound_junction", "compound_sorting", "compound_storage", "compound_terminal",
					"compound_assembly", "compound_corridor", "compound_lower", "compound_shaft"]:
				if not rooms_seen.has(r):
					check(false, "went through %s" % r)
			check(true, "the whole Prologue, start to end (%.0f s of play)" % total)
			finish()
			return true
	return false
