extends "res://tests/_prologue_run.gd"
## The Prologue's other ways through (7 Dec), the ones the start-to-end run
## (`_prologue_run.gd`) doesn't take. Each starts from a chapter, the way
## the Chapters page does, then plays on with the game's own scenes:
## - the hunters: leave them be till they give up, then let them go;
## - the intake sentry: lose to it, come to at the Floor 1 save point, walk
##   back, set the alarm off and win this time;
## - a Quick Save from the menu, out to the title, and Load Game from there;
## - the night at the camp with the hunters let go, to the title.

const RUN := "res://scenes/field/rooms/"
var paths_done: Array = []
var quick_pos := Vector3.ZERO


func _initialize():
	PrologueSave.folder = "user://test_paths_"
	for slot in PrologueSave.SLOTS + [PrologueSave.QUICK]:
		PrologueSave.delete(slot)
	FieldScene.fights_on = true
	OutskirtsDecor.quick_end = true
	step = "a_start"


func chapter(name: String) -> void:
	var i := PrologueChapters.names().find(name)
	check(i >= 0, "there's a chapter \"%s\"" % name)
	PrologueChapters.start(self, i)


func finish() -> void:
	print("paths: ", paths_done)
	for slot in PrologueSave.SLOTS + [PrologueSave.QUICK]:
		PrologueSave.delete(slot)
	super.finish()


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
		# --- The hunters, left alone, then let go ---
		"a_start":
			pick_choice = 1
			hit_hunters = false
			chapter("The treasure hunters")
			go("a_room")
		"a_room":
			if not until(f != null and in_room("mine2_hunters") and t > 1.5, "the hunters' room"): return false
			var dc = dec()
			walk_to(dc.to_global(dc._at("centre")) + Vector3(6.0, 0, 0), -PI / 2.0)
			go("a_fight")
		"a_fight":
			if b != null:
				return false
			if not until(FieldState.flag("hunters_talked") and quiet() and t > 1.0, "the hunters giving up and talking", 90.0): return false
			check(FieldState.flag("hunters_none"), "nobody hit: the hunters gave up on their own (%s)" \
					% [FieldState.flags.keys().filter(func(k): return String(k).begins_with("hunters_"))])
			f._talk_to(dec()._mystery_look)
			go("a_choice")
		"a_choice":
			if not until(FieldState.flag("hunters_left") and quiet() and t > 1.0, "the hunters' choice", 60.0): return false
			check(FieldState.flag("hunters_let_go") and not FieldState.flag("hunters_to_camp"), "let go: they go by the air shaft")
			check(said("The old air shaft"), "Vessa says they know a way out")
			var way := f.room.find_child("Door_mystery", true, false) as FieldDoor
			f.leader.place(way.global_position - Vector3(0, 1.5, 0), PI / 2.0)
			go("a_stairs")
		"a_stairs":
			if not until(in_room("compound_stairs") and quiet() and t > 1.0, "into the ruins after letting them go"): return false
			paths_done.append("hunters let go")
			go("b_start")
		# --- Losing to the intake sentry ---
		"b_start":
			pick_choice = 0
			auto_win = false
			chapter("Compound: the intake hall")
			# (As if the last save point was Floor 1's terminal, as it is in a
			# real game at this point.)
			FieldState.respawn_room = RUN + "mine_passage.tscn"
			FieldState.respawn_entry = "from_below"
			go("b_fight")
		"b_fight":
			if b == null:
				until(false, "the intake fight", 90.0)
				return false
			if battle_t < 2.0 or b.has_meta("lost"): return false
			b.set_meta("lost", true)
			for m in b.party:
				m.take_damage(m.max_hp * 5, false)
			b._check_party()
			go("b_respawn")
		"b_respawn":
			if not until(b == null and f != null and in_room("mine_passage") and t > 1.0, "back at the Floor 1 save point", 40.0): return false
			check(FieldState.flag("compound_intake_seen") and not FieldState.flag("won_intake_sentry"), "lost: the sentry's still to beat")
			check(FieldState.hp.all(func(h): return int(h) == -1), "and everyone's back on full HP")
			f.go_to(RUN + "compound_intake.tscn", "from_stairs")  # (the walk back is the same as the first time)
			go("b_back")
		"b_back":
			if not until(in_room("compound_intake") and t > 2.0, "back in the intake hall", 30.0): return false
			if not until(quiet(), "the intake hall, quiet", 30.0): return false
			check(not FieldState.flag("compound_intake_after"), "the intro doesn't play again")
			var dc = dec()
			check(dc.sentry != null and not dc.sentry.visible, "the sentry's back behind its panel")
			auto_win = true
			dc._on_alarm(null)  # (a round automaton sees the party)
			go("b_win")
		"b_win":
			if b != null: return false
			if not until(FieldState.flag("won_intake_sentry") and FieldState.flag("compound_intake_after") and quiet() and t > 1.0,
					"the sentry beaten the second time", 90.0): return false
			paths_done.append("lost to the sentry, came back and won")
			go("c_save")
		# --- Quick Save, the title, Load Game ---
		"c_save":
			check(f.can_save(), "free to save in the intake hall")
			f.in_scene = true
			check(not f.can_save(), "no saving in the middle of a scene")
			f.in_scene = false
			var fm: FieldMenu = f.field_menu
			fm.open()
			fm.choose("Quick Save")
			check(PrologueSave.exists(PrologueSave.QUICK) and fm.message.begins_with("Saved"), "Quick Save from the menu (%s)" % fm.message)
			fm.close()
			quick_pos = f.leader.global_position
			saved_flags = FieldState.flags.duplicate()
			FieldState.flags = {}
			change_scene_to_file("res://scenes/ui/title_menu.tscn")
			go("c_title")
		"c_title":
			var menu: Node = null
			for n in root.get_children():
				if n.scene_file_path.ends_with("title_menu.tscn"): menu = n
			if not until(menu != null and t > 1.0, "the title", 20.0): return false
			check(menu._main_items().has("Load Game"), "the title has Load Game")
			menu.index = menu._main_items().find("Load Game")
			menu._select()
			check(menu.page == menu.Page.LOAD, "Load Game opens the slots")
			menu.index = menu._load_slots().find(PrologueSave.QUICK)
			menu._select()
			go("c_loaded")
		"c_loaded":
			if not until(f != null and in_room("compound_intake") and quiet() and t > 1.5, "back in the intake hall from the title", 30.0): return false
			check(f.leader.global_position.distance_to(quick_pos) < 1.0, "standing where the Quick Save was made (%.2f m)" % f.leader.global_position.distance_to(quick_pos))
			var wrong: Array = saved_flags.keys().filter(func(k): return FieldState.flag(k) != bool(saved_flags[k]))
			check(wrong.is_empty(), "every flag back (%s)" % [wrong])
			paths_done.append("quick save, title, load")
			go("d_start")
		# --- The night with the hunters let go ---
		"d_start":
			chapter("The camp at night (the end)")
			FieldState.flags.erase("hunters_to_camp")  # (the chapter list assumes the camp)
			FieldState.set_flag("hunters_let_go")
			go("d_night")
		"d_night":
			if f != null and in_room("outskirts") and f.room.find_child("HuntersGuard", true, false) != null:
				check(false, "no hunters at the camp when they were let go")
				finish()
				return true
			var in_geldast := f != null and is_instance_valid(f) and f.room != null and f.room_path.ends_with("geldast_town.tscn")
			if not until(in_geldast, "arrival in Geldast (through the morning)", 500.0): return false
			check(FieldState.flag("prologue_over"), "the Prologue's over, the hunters let go")
			check(said("you let them walk") and not said("Your treasure hunters."), "the Captain on the hunters let go")
			paths_done.append("the night, hunters let go")
			check(paths_done.size() == 4, "every path played (%d)" % paths_done.size())
			finish()
			return true
	return false
