extends SceneTree
# The Prologue's field menu (Thiago's mock-up, 1 Dec): Esc opens it and
# pauses. The area and the room's own name, Marks (0) and the play time;
# Item, Equipment, Arts, Skills, Status, Save (only at a save terminal),
# Load and Options; a card for each member there is (no empty ones) with
# their model walking, Level, HP, AP per turn and Next Lv; the leader's card
# says LEADER. A Potion heals someone; Status and Arts open a member's page
# and that member cheers. Options holds the settings, Quick Save, Change
# Keys and Quit to title; Load the slots; both come back to the menu.
# Levels: Lv 2 at 30, 3 at 70, 4 at 120, 5 at 180, 6 at 250 (the stats: the
# _party_stats test). Marks and the AP per turn are saved.
var t := 0.0
var step := 0
var fails := 0
var f: FieldScene
var m: FieldMenu
const R := "res://scenes/field/rooms/"
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func _initialize():
	PrologueSave.folder = "user://test_menu_"
	FieldScene.fights_on = false
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldState.experience = 85
	FieldState.hp = [100, -1, 60]
	FieldState.pouch = {"Potion": 2, "Ether": 1, "Revive": 0}
	FieldState.set_flag("compound_fell")
	FieldState.set_flag("helmet_off")
	FieldState.set_flag("aurora")
	ArtsBook.reset_prologue()
	ArtsBook.book = "prologue."
	ArtsBook.discover("knight", "Double Slash")
	ArtsBook.book = ""
	PrologueSave.play_time = 3725.0
	FieldScene.start_room = R + "compound_terminal.tscn"
	FieldScene.start_entry = "from_storage"
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	change_scene_to_file(FieldScene.SCENE)

func find(type) -> Node:
	for c in root.get_children():
		if is_instance_of(c, type): return c
	return null
func next():
	step += 1
	t = 0.0
func press(action: String):
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
## Straight to a node's input (no wait for the next frame).
func send(node: Node, action: String):
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	node._unhandled_input(ev)
func key(code: Key):
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = pressed
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
func terminal() -> Node3D:
	for n in f.room.get_node("Decor").find_children("*", "Node3D", true, false):
		if n.has_meta("save_terminal"):
			return n
	return null

func _process(d) -> bool:
	t += d
	if t > 20.0:
		check(false, "step %d timed out" % step)
		return _done()
	match step:
		0:
			f = find(FieldScene)
			if f == null or t < 0.8 or f.changing: return false
			# Levels first.
			check([PartyLevels.needed(2), PartyLevels.needed(3), PartyLevels.needed(4), PartyLevels.needed(5), PartyLevels.needed(6)] == [30, 70, 120, 180, 250],
				"levels: Lv 2 at 30, 3 at 70, 4 at 120, 5 at 180, 6 at 250")
			check(PartyLevels.level(0) == 1 and PartyLevels.level(29) == 1 and PartyLevels.level(30) == 2 and PartyLevels.level(85) == 3 and PartyLevels.to_next(85) == 35,
				"85 experience: Lv 3, 35 to the next")
			check(PartyLevels.max_hp(200, 1) == 200 and PartyLevels.max_hp(200, 2) == 216 and PartyLevels.max_hp(200, 5) == 264, "each level adds 8% of the base max HP (Knight: 200, 216, 264)")
			m = f.field_menu
			press("menu")
			next()
		1:
			if t < 0.3: return false
			check(m.visible and paused, "Esc opens the field menu and pauses")
			check(m.area_name() == "Abandoned Subterranean Compound" and m.sub_name() == "Terminal Room", "the area and the room's own name (%s / %s)" % [m.area_name(), m.sub_name()])
			check(FieldState.marks == 0 and FieldMenu.clock(PrologueSave.play_time) == "1:02:05", "Marks 0 and the play time (1:02:05)")
			check(m.cards.size() == 3, "a card for each member, no empty ones (%d)" % m.cards.size())
			check(m.member_label(0) == "Wyr" and m.member_label(1) == "Albert" and m.member_label(2) == "Merlowe", "Wyr, Albert and Merlowe")
			check(m.member_max_hp(0) == 170 and m.member_hp(0) == 100 and m.member_hp(1) == m.member_max_hp(1), "HP at Lv 3: Wyr 100 / 170 (162 + 5%% from Steadfast), Albert full")
			check(m.member_ap(0) == 30 and m.member_ap(1) == 25 and m.member_ap(2) == 30, "AP per turn: 30, 25, 30 (the Prologue's)")
			check(m.member_stats(0)["str"] == 12 and m.member_stats(0)["def"] == 18, "the Status page's stats: Wyr's Strength 12, Defence 18 at Lv 3 (16 + 2 from Steadfast)")
			var walking := true
			for c in m.cards:
				walking = walking and c["box"].visible and c["fighter"].anim.speed_override > 1.0
			check(walking, "every card's model is there, walking")
			check(m.usable("Equipment") and not m.usable("Save") and m.usable("Item") and m.usable("Load"), "Equipment open (6 Dec); Save greyed away from a terminal")
			var yaw0: float = m.cards[0]["fighter"].rotation.y
			var yaw1: float = m.cards[1]["fighter"].rotation.y
			check(absf(yaw0 - yaw1) > 0.5, "each turned its own way")
			# A Potion on Wyr.
			m.choose("Item")
			m.pick_item(1)
			check(m.mode == "items" and m.message.contains("fight"), "an Ether is only for fights")
			check(m.message_bad and m.message_color() != FieldMenu.OK_GREEN and Sfx.has("menu_error"), "a refusal: red (not green), with the error sound")
			m.pick_item(0)
			check(m.mode == "members", "a Potion asks who")
			m.pick_member(1)
			check(m.message.contains("full") and int(FieldState.pouch["Potion"]) == 2, "not on someone at full HP")
			m.pick_member(0)
			check(not m.message_bad and m.message_color() == FieldMenu.OK_GREEN, "a Potion used: green")
			check(int(FieldState.hp[0]) == 100 + 60 and int(FieldState.pouch["Potion"]) == 1, "it heals Wyr 35%% of 170 (60) and is used up (%s)" % FieldState.hp[0])
			# Greyed rows say no in red, flashing.
			m.mode = "list"
			m.choose("Save")
			check(m.message_bad and m.message.contains("terminal") and m.message_color().r > 0.9 and m.message_color().g < 0.75 and m._flash > 0.0,
				"Save (away from a terminal) says no, in red, flashing")
			# Picking someone: up / down between the rows of cards, left /
			# right along a row (real key presses: the arrows and W / S).
			m.mode = "members"
			m.purpose = "Status"
			m.member = 0
			key(KEY_DOWN)
			var down_ok: bool = m.member == 2
			key(KEY_UP)
			var up_ok: bool = m.member == 0
			key(KEY_RIGHT)
			var right_ok: bool = m.member == 1
			key(KEY_DOWN)
			var stays: bool = m.member == 1
			m.member = 0
			key(KEY_S)
			check(down_ok and up_ok and right_ok and stays and m.member == 2, "picking someone: up / down between rows, left / right along one (Albert alone in his column stays)")
			check(m.row_member(2, 1) == 0 and m.step_member(2, 1) == 0, "both wrap round")
			m.mode = "list"
			# Status: Albert's page, and he cheers.
			m.mode = "list"
			m.choose("Status")
			m.pick_member(1)
			next()
		2:
			if t < 0.5: return false
			check(m.mode == "status" and m.member == 1 and m.cards[1]["cheering"] and not m.cards[0]["cheering"], "Status: Albert's page, and Albert cheers")
			check(m.cards[1]["box"].visible and not m.cards[0]["box"].visible, "his model on his page, the others hidden")
			check(m.attacks_of(1).size() >= 3, "his attacks (%s)" % [m.attacks_of(1)])
			# Wyr's model as they are now (Thiago, 5 Dec): Aurora on the arm,
			# no shield, the helmet off.
			var wyr: Node = m.cards[0]["fighter"]
			check(wyr.has_meta("aurora_arm") and wyr.find_child("AuroraBracer", true, false) != null and wyr.has_meta("helmet_off"),
				"Wyr's card: Aurora on their arm and the helmet off, as in the story")
			var rows := m.stat_rows(1)
			var names: Array = rows.map(func(r): return r[0])
			check(names == ["HP", "AP per turn", "Strength", "Magic", "Defence", "Resistance", "Speed", "Luck"] and rows.all(func(r): return String(r[2]).length() > 10),
				"the Status page lists every stat with what it does (%s)" % [names])
			# Each stat can be picked: what it does, its formula, examples
			# with the member's own numbers (Thiago, 5 Dec).
			check(m.stat_index == 0, "the first stat (HP) picked")
			send(m, "move_back")
			send(m, "move_back")
			check(m.stat_index == 2 and m.member == 1, "down picks the next stat, staying on Albert (%d)" % m.stat_index)
			send(m, "move_right")
			check(m.member == 2 and m.stat_index == 2, "right: the next member, same stat")
			m.member = 0
			var all_ok := true
			for key in FieldMenu.STAT_KEYS:
				var sd := m.stat_detail(0, key)
				if String(sd["what"]) == "" or String(sd["formula"]) == "" or (sd["examples"] as Array).is_empty():
					all_ok = false
					print("  missing: ", key, sd)
			check(all_ok, "every stat has what it does, a formula and examples")
			var dd := m.stat_detail(0, "def")
			var wyr_def := int(m.member_stats(0)["def"])
			check(String(dd["examples"][0]).ends_with("= %d." % ceili(20 * 65.0 / (65.0 + wyr_def))), "Defence's example uses the fight's maths (%s)" % dd["examples"][0])
			var heal: Array = m.stat_detail(2, "mag")["examples"]
			var cleric_mag := int(m.member_stats(2)["mag"])
			check(String(heal[0]).begins_with("Healing on") and String(heal[0]).ends_with("= %d." % ceili(m.member_max_hp(0) * 0.25 + cleric_mag)), "Merlowe's Magic: her Healing worked out (%s)" % heal[0])
			check(BattleArena.timeline_rate(10.0) > 0.0 and String(m.stat_detail(0, "spd")["examples"][0]).contains(" s."), "Speed: seconds to a turn")
			m.mode = "list"
			# Arts: the Boss Rush's Command List, on Wyr (Thiago, 5 Dec).
			m.choose("Arts")
			var cl := m.command_list
			check(cl != null and cl.visible and not m.visible and paused, "Arts opens the Command List (still paused)")
			var moves_seen: Array = []
			for r in cl.rows:
				if r.has("move"):
					moves_seen.append(r["move"]["name"])
			check(moves_seen.has("Double Slash") and moves_seen.has("Slash") and not moves_seen.has("Lunge") and moves_seen.has("Potion"),
				"Wyr's attacks, the Arts found in the Prologue only (Double Slash), abilities and items (%s)" % [moves_seen])
			check(cl.rows.any(func(r): return r.has("header") and String(r["header"]).begins_with("ARTS  (1 of")), "the Arts header counts the found ones")
			check(not cl._entry.is_empty(), "the move picked plays in the preview, with its timing")
			# Only Wyr is played in the Prologue: Albert and Merlowe greyed,
			# and left / right stays on Wyr (Thiago, 5 Dec).
			check(cl.locked == [1, 2], "Albert and Merlowe greyed out (not played here)")
			send(cl, "move_right")
			check(cl.member_index == 0, "right: still Wyr's list")
			# The real models: Wyr as they look now, and a training dummy.
			check(cl._caster_model != null and cl._caster_model.has_meta("aurora_arm") and cl._caster.mesh == null, "the preview shows Wyr's own model (Aurora on the arm), not a capsule")
			check(cl._dummy != null and cl._dummy.name == "TrainingDummy" and cl._target.mesh == null, "the target is a training dummy, not a cube")
			send(cl, "cancel")
			check(m.visible and m.mode == "list" and not m.command_list.visible, "back from the Command List: the menu again")
			next()
		3:
			if t < 0.2: return false
			check(m.mode == "list" and not m.cards[0]["cheering"], "back to the list (nobody cheering)")
			# Skills: Wyr's Skill Paths (Thiago, 5 Dec).
			check(FieldMenu.ITEMS.find("Skills") == FieldMenu.ITEMS.find("Arts") + 1, "a Skills row, under Arts")
			check(not FieldState.skills_seen, "(the Skill Paths not opened yet)")
			m.choose("Skills")
			var w: SkillPathsWindow = m.skill_window
			check(w != null and w.visible and not m.visible and paused, "Skills opens the Skill Paths (still paused)")
			check(w._open_len == SkillPathsWindow.FIRST_OPEN and w.opening() < 1.0, "the first time: the long opening")
			check(w.names.size() == 3, "Wyr's tab, with Albert and Merlowe greyed")
			var left := FieldState.skill_points_left()
			check(left == 2, "Lv 3 (85 experience): 2 points to spend (%d)" % left)
			send(w, "confirm")
			check(w.opening() >= 1.0, "a key skips the opening")
			w.row = SkillPathsWindow.ROWS.find("defense")
			w.col = 2
			check(not w.take_selected() and w.message_bad and w.message.begins_with("Take Hold the Line"), "out of order: refused, in red (%s)" % w.message)
			w.col = 1
			var ap0 := m.member_ap(0)
			check(w.take_selected() and FieldState.skills.has("hold_the_line") and m.member_ap(0) == ap0 + 5, "Hold the Line taken: AP per turn %d -> %d" % [ap0, m.member_ap(0)])
			w.col = 2
			check(w.take_selected() and FieldState.skill_points_left() == 0, "Thick Hide: no points left")
			w.col = 3
			w.side = 1
			check(not w.take_selected() and w.message == "Needs 1 point", "the fork: not enough points")
			w.col = 1
			check(w.refund_selected() and FieldState.skills == ["steadfast"] and FieldState.skill_points_left() == 2, "refunding Hold the Line gives both points back (Thick Hide after it too)")
			w.col = 0
			check(not w.refund_selected() and w.message_bad, "Steadfast (the start) can't be refunded")
			send(w, "cancel")
			check(not w.visible and m.visible and m.mode == "list", "back: the menu again")
			m.choose("Skills")
			check(w._open_len == SkillPathsWindow.QUICK_OPEN, "after that: the quick opening")
			send(w, "cancel")
			# Options: the sub-menus, Change Keys, Debug (Quick Save and Quit
			# to title are on the menu itself since 7 Dec).
			check(FieldMenu.ITEMS == ["Item", "Equipment", "Arts", "Skills", "Status", "Journal", "Save", "Quick Save", "Load", "Options", "Quit to title"], "the menu's rows")
			check(not m.rows().has("Journal") or Journal.owned(), "the Journal row only once Wyr has it")
			m.choose("Options")
			check(not m.visible and f.pause_menu.visible and paused, "Options opens its page (still paused)")
			var rows: Array = f.pause_menu.items()
			check(rows == ["Display", "Sound", "Camera", "Battle", "Change Keys", "Debug: Off", "Back"], "Options: the sub-menus, Change Keys, Debug, Back (%s)" % [rows])
			f.pause_menu.index = 2
			f.pause_menu._select()
			check(f.pause_menu.group == 2 and f.pause_menu.items()[0].begins_with("Camera speed"), "Camera opens")
			f.pause_menu._leave_options()
			check(f.pause_menu.visible and f.pause_menu.group == -1 and f.pause_menu.index == 2, "back: Options, on Camera")
			press("cancel")
			next()
		4:
			if t < 0.2: return false
			check(m.visible and not f.pause_menu.visible and paused, "backing out of Options: the menu again")
			m.choose("Load")
			check(f.pause_menu.visible and f.pause_menu.in_load and f.pause_menu.items().size() == 5, "Load lists the slots")
			press("cancel")
			next()
		5:
			if t < 0.2: return false
			check(m.visible and not f.pause_menu.visible, "backing out of Load: the menu again")
			press("menu")
			next()
		6:
			if t < 0.2: return false
			check(not m.visible and not paused, "Esc closes it and unpauses")
			# At the terminal, Save works: it's the terminal's own (rest, slots).
			var term := terminal()
			check(term != null, "the terminal is marked for Save")
			f.leader.place(term.global_position + Vector3(0, 0, 0.3), 0.0)
			next()
		7:
			if t < 0.3: return false
			m.open()
			check(m.usable("Save"), "at the terminal, Save can be used (%s)" % f.talk_target)
			m.close()
			# Marks and the AP per turn go in the save.
			FieldState.marks = 12
			FieldState.ap = [70, -1, -1]
			check(PrologueSave.save("1", f, false), "saved")
			FieldState.marks = 0
			FieldState.ap = []
			PrologueSave.restore("1")
			check(FieldState.marks == 12 and FieldState.ap == [70, -1, -1], "Marks and AP per turn come back from the save")
			# (9 Dec) A save from before Marks: its "credits" still count.
			var old := ConfigFile.new()
			old.load(PrologueSave.path("1"))
			old.erase_section_key("state", "marks")
			old.set_value("state", "credits", 33)
			old.save(PrologueSave.path("1"))
			FieldState.marks = 0
			PrologueSave.restore("1")
			check(FieldState.marks == 33, "an older save's Credits come back as Marks")
			FieldState.ap = [-1, -1, -1]
			# Quit to title asks first (Thiago, 7 Dec).
			m.open()
			m.index = m.rows().find("Quit to title")
			m.choose("Quit to title")
			check(m.visible and m.quit_armed and m.message == FieldMenu.QUIT_ASK and m.message_bad, "Quit to title, once: it asks (%s)" % m.message)
			send(m, "move_forward")
			check(not m.quit_armed and m.message == "", "moving off the row takes it back")
			m.choose("Quit to title")
			m.choose("Load")
			check(not m.quit_armed, "so does choosing something else")
			f.pause_menu.visible = false
			m.visible = true
			m.choose("Quit to title")
			m.choose("Quit to title")
			next()
		8:
			if t < 0.5: return false
			var title := root.get_children().any(func(n): return n.scene_file_path.ends_with("title_menu.tscn"))
			check(title and not paused, "twice: off to the title, unpaused")
			return _done()
	return false

func _done() -> bool:
	for slot in PrologueSave.SLOTS + [PrologueSave.QUICK]:
		PrologueSave.delete(slot)
	print("FAILS: %d" % fails)
	quit()
	return true
