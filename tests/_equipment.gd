extends SceneTree
# Equipment (Thiago, 6 Dec): a Weapon, Armour and Accessories for Wyr
# (Albert and Merlowe greyed out). One accessory slot to start; each Skill
# Path has an Accessory Slot node on its main line, two of them count at
# most (three slots). The Prologue's gear is stats only: one armour and one
# accessory, both from chests. Chests (opened once, saved) also hold
# Marks; the armour's in a cage in the storage hall, opened by a lever on
# the far wall past the sentries.
var f: FieldScene
var m: FieldMenu
var t := 0.0
var step := 0
var fails := 0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func next():
	step += 1
	t = 0.0

func _initialize():
	FieldScene.fights_on = false
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	check(FieldState.equipped["weapon"] == "imperial_sword" and FieldState.equipped["armour"] == "imperial_plate" and (FieldState.equipped["accessory"] as Array).is_empty(),
		"a new game: Wyr's Guard's Sword and Plate, no accessory")
	check(Equipment.ITEMS["imperial_sword"]["name"] == "Guard's Sword" and Equipment.ITEMS["imperial_plate"]["name"] == "Guard's Plate", "named the Guard's Sword and Plate (9 Dec; were Imperial)")
	check(FieldState.owned == ["imperial_sword", "imperial_plate"], "owned: just those")
	var before := FieldState.stats_of(0, "knight")
	check(before == FieldState.stats_of(0, "knight") and Equipment.bonuses(FieldState.equipped)["def"] == 0, "the starting gear adds nothing (the class's own stats)")
	# Slots from the Skill Paths.
	check(FieldState.accessory_slots() == 1, "one accessory slot to start")
	var slot_nodes := (SkillPaths.NODES["knight"] as Array).filter(func(n): return n.get("accessory_slot", false))
	check(slot_nodes.size() == 3 and slot_nodes.all(func(n): return not n.has("options")), "an Accessory Slot node on each path's main line (never a fork)")
	var costs := {}
	for path in SkillPaths.PATHS:
		var c := 0
		var before_slot := 0
		for n in SkillPaths.path_nodes("knight", path):
			if n.get("accessory_slot", false):
				before_slot = c
			c += int(n["cost"])
		costs[path] = [c, before_slot]
	check(costs.values().all(func(v): return v[0] == 23 and v[1] >= 9 and v[1] <= 11), "each path 23 points; the slot about 10 points in (%s)" % [costs])
	var all_taken: Array = []
	for n in SkillPaths.NODES["knight"]:
		all_taken.append(n["options"][0]["id"] if n.has("options") else n["id"])
	check(Equipment.accessory_slots("knight", all_taken) == 3, "every path taken: still three slots (two extra at most)")
	var one: Array = ["steadfast"]
	for n in SkillPaths.path_nodes("knight", "damage"):
		one.append(n["options"][0]["id"] if n.has("options") else n["id"])
		if n.get("accessory_slot", false):
			break
	check(Equipment.accessory_slots("knight", one) == 2, "down one path to its slot: two")
	# Equipping.
	check(not FieldState.equip("salvaged_plating"), "not owned: can't be worn")
	FieldState.gain_item("salvaged_plating")
	FieldState.gain_item("miners_token")
	check(FieldState.equip("salvaged_plating") and not FieldState.equip("miners_token", 1) and FieldState.equip("miners_token", 0), "the plating on; the token in slot 1 (slot 2's locked)")
	var after := FieldState.stats_of(0, "knight")
	check(int(after["def"]) == int(before["def"]) + 4 and int(after["res"]) == int(before["res"]) + 3 and int(after["hp"]) == int(before["hp"]) + 12
		and int(after["luck"]) == int(before["luck"]) + 3 and is_equal_approx(float(after["spd"]), snappedf(float(before["spd"]) + 0.4, 0.1)),
		"Salvaged Plating: Def +4, Res +3, HP +12; Miner's Token: Luck +3, Spd +0.4 (stats only, no passives)")
	var prologue_ids := ["imperial_sword", "imperial_plate", "salvaged_plating", "miners_token"]
	check(prologue_ids.all(func(id): return String((Equipment.ITEMS[id] as Dictionary).get("passive", "")) == ""), "the Prologue's gear has no passives")
	# A slot node refunded: what was in the extra slot comes off.
	FieldState.skills = one.duplicate()
	FieldState.equip("miners_token", 1)
	check((FieldState.equipped["accessory"] as Array)[1] == "miners_token", "(the token moved to slot 2, now open)")
	FieldState.skills = ["steadfast"]
	FieldState.fit_accessories()
	check((FieldState.equipped["accessory"] as Array).size() == 1, "the slot refunded: its accessory comes off")
	var src := FileAccess.get_file_as_string("res://scripts/prologue_save.gd")
	check(src.contains("\"equipped\", FieldState.equipped") and src.contains("\"owned\", FieldState.owned"), "the save keeps what's worn and owned")
	# Back to a fresh game, into the cave.
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldScene.start_room = "res://scenes/field/rooms/mine_cave.tscn"
	FieldScene.start_entry = "from_tunnel"
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	f = load(FieldScene.SCENE).instantiate()
	root.add_child(f)

func decor() -> MineDecor:
	return f.room.get_node("Decor") as MineDecor

## The chest stands clear: nothing solid under its "Open" spot, and the
## party can walk there.
func reachable(c: Node3D) -> bool:
	var nav := FieldNav.build(f.room, Rect2(-30, -30, 60, 60))
	var open_at: Vector3 = c.get_node("Open").global_position if c.has_node("Open") else c.global_position
	var path: Array = nav.route(f.leader.global_position, open_at)
	return not path.is_empty() and Vector3(path[-1]).distance_to(open_at) < 0.8

var announced: Array = []
func _process(d):
	t += d
	# Found things are told in the text box, waiting for a press.
	if f and is_instance_valid(f) and f.talk_ui.waiting:
		announced.append(String(f.talk_ui.text))
		f.talk_ui.advance()
	match step:
		0:
			if t < 0.8: return false
			var tok: Node3D = decor().chests.get("cave_token")
			var cr: Node3D = decor().chests.get("cave_credits")
			check(tok != null and cr != null, "the cave: the token's chest and a Marks chest")
			check(reachable(tok) and reachable(cr), "both stand clear and can be walked to")
			check(tok.get_node("Open").is_in_group("talkable") and String(tok.get_node("Open").get_meta("examine")) == "Open", "Confirm by one: Open")
			decor()._open_chest(f, tok)
			step = 9
			t = 0.0
		9:
			if t < 1.5: return false
			decor()._open_chest(f, decor().chests.get("cave_credits"))
			step = 10
			t = 0.0
		10:
			if t < 1.5: return false
			var tok: Node3D = decor().chests.get("cave_token")
			check(FieldState.owned.has("miners_token") and FieldState.flag("chest:cave_token") and FieldState.marks == 40, "the Miner's Token, and 40 Marks")
			check(announced.has("Found the Miner's Token.") and announced.has("Found 40 Marks."), "each told in the text box, just what it is (%s)" % [announced])
			check(not announced.any(func(l): return l.contains("menu") or l.contains("Equipment")), "(no explaining: that's for the menu)")
			check((tok.get_node("Lid") as Node3D).position.is_equal_approx(MineDecor.LID_OFF[0]) and not tok.get_node("Open").is_in_group("talkable"), "opened: the lid off, leaning on its side; nothing more to open")
			f._load_room("res://scenes/field/rooms/mine_cave.tscn", "from_tunnel")
			step = 1
			t = 0.0
		1:
			if t < 0.5: return false
			var tok: Node3D = decor().chests.get("cave_token")
			check((tok.get_node("Lid") as Node3D).position.is_equal_approx(MineDecor.LID_OFF[0]) and not tok.has_node("Open"), "back in the room: still open (the lid off) and empty")
			f._load_room("res://scenes/field/rooms/compound_storage.tscn", "from_junction")
			next()
		2:
			if t < 0.8: return false
			var c: Node3D = decor().chests.get("storage_plating")
			var gate := decor().get_node("Gate") as Node3D
			var lever := decor().get_node("Lever") as Node3D
			var block: CSGBox3D = gate.get_meta("block")
			check(c != null and block.use_collision, "the storage hall: the armour's chest behind a closed gate")
			check(lever.global_position.x < -9.0 and lever.get_node("Pull").is_in_group("talkable"), "the lever's on the far (west) wall: Pull")
			var shut_look: Node3D = c.get_node("Open")
			check(not shut_look.is_in_group("talkable"), "the caged chest can't be opened through the bars")
			var lamp := lever.get_node("Lamp") as MeshInstance3D
			check(lever.get_node_or_null("LampGlow") != null and (lamp.material_override as StandardMaterial3D).albedo_color == MineDecor.LAMP_SHUT, "easy to spot: a striped frame and a red lamp glowing over it (6 Dec)")
			# (8 Dec) In a fight here the shelves and the gate's bars are solid:
			# rows of small obstacles along them.
			var obs: Array = f.room.battle_obstacles()
			set_meta("obs", obs.size())
			var shelf: CSGBox3D = f.room.find_child("Shelf_0_0", true, false)
			var on_shelf := obs.filter(func(o): return Vector2(o[0].x - shelf.global_position.x, o[0].z - shelf.global_position.z).length() < 2.7 and absf(o[0].z - shelf.global_position.z) < 0.1)
			check(on_shelf.size() >= 6, "fights: a shelf is a row of %d obstacles end to end" % on_shelf.size())
			check(obs.any(func(o): return Vector2(o[0].x - gate.global_position.x, o[0].z - gate.global_position.z).length() < 1.0), "and the gate's bars are one too")
			var sentries: Array = f.room.get_node("Enemies").get_children().filter(func(e): return e is FieldEnemy)
			set_meta("sentries", sentries)
			decor()._pull_lever(f, "storage_gate", gate, lever)
			# (8 Dec) The sentries stop, sight and all, while it's pulled.
			check(not sentries.is_empty() and sentries.all(func(e): return e.process_mode == Node.PROCESS_MODE_DISABLED), "the lever pulled: the room's %d sentries stop where they are" % sentries.size())
			step = 20
			t = 0.0
		20:
			if t < 2.5: return false
			check((get_meta("sentries") as Array).all(func(e): return e.process_mode == Node.PROCESS_MODE_INHERIT), "the gate down: they carry on")
			var gate2 := decor().get_node("Gate") as Node3D
			check(not f.room.battle_obstacles().any(func(o): return Vector2(o[0].x - gate2.global_position.x, o[0].z - gate2.global_position.z).length() < 0.5), "the gate sunk: no longer in a fight's way")
			var c: Node3D = decor().chests.get("storage_plating")
			var gate := decor().get_node("Gate") as Node3D
			var block: CSGBox3D = gate.get_meta("block")
			check(FieldState.flag("storage_gate") and gate.position.y < -2.0 and not block.use_collision, "pulled: the gate sinks into the floor")
			check(reachable(c), "and the chest can be walked to")
			check(c.get_node("Open").is_in_group("talkable"), "and opened now")
			var lamp2 := decor().find_child("Lever", true, false).get_node("Lamp") as MeshInstance3D
			check((lamp2.material_override as StandardMaterial3D).albedo_color == MineDecor.LAMP_OPEN, "the lamp turns green")
			decor()._open_chest(f, c)
			step = 21
			t = 0.0
		21:
			if t < 1.5: return false
			check(FieldState.owned.has("salvaged_plating"), "Salvaged Plating")
			step = 3
			t = 0.0
		3:
			# The Equipment window.
			if t < 0.3: return false
			m = f.find_children("*", "FieldMenu", true, false)[0]
			m.open()
			check(m.usable("Equipment"), "Equipment can be opened now")
			m.choose("Equipment")
			var w: EquipmentWindow = m.equip_window
			check(w != null and w.visible and not m.visible, "Equipment opens its window")
			check(w.names.size() == 3, "(Wyr's tab, Albert and Merlowe greyed)")
			var rows := w.slot_rows()
			check(rows.size() == 5 and rows[0][0] == "weapon" and rows[1][0] == "armour" and rows[2][2] and not rows[3][2] and not rows[4][2],
				"slots: Weapon, Armour, Accessory 1 open, 2 and 3 locked")
			check(not w.pick_slot(3) and w.message_bad and w.message.contains("Skill Paths"), "a locked slot: says the Skill Paths open it, in red")
			w.slot_index = 1
			check(w.pick_slot(1) and w.mode == "items", "Armour: what Wyr owns for it")
			var list := w.choices(rows[1])
			check(list.has("salvaged_plating") and list.has("imperial_plate"), "the Guard's Plate and the Salvaged Plating")
			var k := list.find("salvaged_plating")
			var preview := w.stats_with(rows[1], "salvaged_plating")
			check(int(preview["def"]) == int(FieldState.stats_of(0, "knight")["def"]) + 4 and FieldState.equipped["armour"] == "imperial_plate",
				"the highlighted item shows the stats it would give, without putting it on")
			w.put_on(k)
			check(FieldState.equipped["armour"] == "salvaged_plating" and w.mode == "slots", "put on")
			w.slot_index = 2
			w.pick_slot(2)
			w.put_on(w.choices(rows[2]).find("miners_token"))
			check((FieldState.equipped["accessory"] as Array)[0] == "miners_token", "the Miner's Token in Accessory 1")
			w.close()
			check(m.visible and m.mode == "list", "back to the menu")
			m.close()
			print("FAILS: %d" % fails)
			quit()
	return false
