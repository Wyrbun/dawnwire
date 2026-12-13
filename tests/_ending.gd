extends SceneTree
# The Prologue's ending: after the Haywire Automaton, Aurora wakes the lower
# chamber's old service door; the service way up (Aurora and Wyr's lines);
# out through a slab in the mine cave's wall by the cart; Albert, Merlowe
# and two soldiers with lanterns find Wyr; Wyr tells them about Aurora; the
# camp at night (the hunters there, sent by Wyr), the Captain's word;
# Wyr turns in (the morning after is _debriefing). (_shotending: pictures, SHOT=prefix.)
var t := 0.0
var step := 0
var fails := 0
var f: FieldScene
var lines_seen: Array = []
var way_checked := false
var walked_through := false
var cart_checked := false
const R := "res://scenes/field/rooms/"
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func _initialize():
	FieldScene.fights_on = false
	OutskirtsDecor.quick_end = true
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldState.keep_party(1)
	for n in ["marble_bag", "compound_broke_in", "compound_fell", "compound_landed", "helmet_off", "aurora", "won_haywire",
			"camp_arrival", "pouch_given", "mine_briefing", "hunters_met", "hunters_to_camp", "hunters_left"]:
		FieldState.set_flag(n)
	FieldScene.start_room = R + "compound_lower.tscn"
	FieldScene.start_entry = "from_fall"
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
func door(name: String) -> FieldDoor:
	return f.room.get_node("Doors/" + name) as FieldDoor
func _process(d) -> bool:
	t += d
	if Sfx.current_music() == "reunion": seen_reunion = true
	if f and is_instance_valid(f) and f.talk_ui.waiting:
		lines_seen.append([f.talk_ui.speaker, f.talk_ui.text])
		f.talk_ui.advance()
	if t > 60.0:
		check(false, "step %d timed out" % step)
		print("FAILS: ", fails)
		quit()
		return true
	match step:
		0:
			f = find(FieldScene)
			if f == null or t < 0.5 or f.changing: return false
			check(f.room.get_node("Decor")._service_solid != null or FieldState.flag("secret_path_open"), "the service door starts sealed")
			next()
		1:
			if not FieldState.flag("haywire_beaten") or f.in_scene:
				if t < 30.0: return false
			check(said("old service door") and said("open doors, too"), "Aurora wakes the old service door")
			check(FieldState.flag("secret_path_open") and f.room.get_node("Decor")._service_solid == null, "it's open (the way's clear)")
			check(Sfx.current_music() == "relief" and FieldScene.music_hold == "relief", "calm music after the fight")
			f.leader.place(door("Door_west").global_position - Vector3(0, 1.2, 0), 0.0)
			next()
		2:
			if not f.room_path.ends_with("compound_shaft.tscn") or f.changing or f.in_scene or t < 2.0:
				if t < 20.0: return false
			check(f.room_path.ends_with("compound_shaft.tscn"), "up the service way")
			check(said("Take it slowly") and said("smell coal"), "Aurora and Wyr on the way up")
			f.leader.place(door("Door_up").global_position - Vector3(0, 1.2, 0), 0.0)
			next()
		3:
			if not f.room_path.ends_with("mine_cave.tscn"):
				return false
			check(true, "out into the mine's cave")
			var dec = f.room.get_node("Decor")
			check(dec.get_node_or_null("SecretWay") != null and f.room.get_node_or_null("Geometry/Wall_2") == null, "the slab's opening in the cave wall")
			next()
		4:
			if f.room_path.ends_with("mine_cave.tscn") and f.room.get_node("Decor")._nav != null:
				var dn: FieldNav = f.room.get_node("Decor")._nav
				for c in f.room.get_node("Decor").get_children():
					if c is Combatant and dn.inside_obstacle((c as Node3D).global_position, 0.15):
						walked_through = true
				# (Wyr, once out of the way through: it runs inside the old corridor wall.)
				if said("back in the mine") and dn.inside_obstacle(f.leader.global_position, 0.15):
					walked_through = true
				if f.talk_ui.text.contains("You're alive") and not cart_checked:
					var cart: Node3D = f.room.get_node("Decor")._cart
					cart_checked = true
					check(cart == null or f.leader.global_position.distance_to(cart.global_position) > 1.6, "Wyr's out in the open, clear of the cart")
			if f.room_path.ends_with("mine_cave.tscn") and not way_checked and f.talk_ui.text.contains("back in the mine"):
				var dec = f.room.get_node("Decor")
				# (Thiago, 5 Dec) Out of the opening in straight lines, down its
				# middle: no grazing the wall.
				var wp: Array = dec.reunion_path
				var frame: Node3D = dec.get_node("SecretWay")
				var mid_ok := wp.size() >= 2 and absf(frame.to_local(wp[0]).x) < 0.1 and absf(frame.to_local(wp[1]).x) < 0.1
				check(mid_ok and wp.size() <= 3, "Wyr walks out of the way in straight lines, down the middle of the opening (%d legs)" % (wp.size() - 1))
				var lintel_ok := true
				for n in dec.get_node("SecretWay").get_children():
					if n is CSGBox3D and (n as CSGBox3D).position.y > 2.0 and (n as CSGBox3D).size.z > 0.5:
						lintel_ok = false
				check(dec._secret_light.light_energy > 1.0 and lintel_ok and absf(dec._slab.position.x) > 1.5, "the slab's aside, the way behind lit and not hidden under a deep lintel")
				way_checked = true
			if not f.room_path.ends_with("outskirts.tscn"):
				if t < 40.0: return false
			check(way_checked, "(the way was checked)")
			check(cart_checked and not walked_through, "nobody walks through the carts or crates at the reunion")
			check(seen_reunion, "happy music when they find Wyr")
			check(said("I'm back in the mine") and said("Wyr! You're alive!") and said("She's called Aurora") and said("bracer's glowing"), "the reunion: Wyr tells them about Aurora")
			next()
		5:
			var title := root.get_children().any(func(c): return c.scene_file_path.ends_with("title_menu.tscn"))
			if f and is_instance_valid(f) and f.room_path.ends_with("outskirts.tscn") and not _seen_night:
				_seen_night = true
				check(f._env.background_color.v < 0.1, "the camp, at night")
				var dec = f.room.get_node("Decor")
				check(Sfx.current_music() == "" and dec.fire_sound != null and dec.fire_sound.playing, "no music at the camp: the fire and the wind")
			if f and is_instance_valid(f) and f.room_path.ends_with("outskirts.tscn"):
				var dd = f.room.get_node("Decor").door
				if dd and dd.rotation_degrees.y < -60.0:
					door_opened_night = true
				if door_opened_night and dd and absf(dd.rotation_degrees.y) < 1.0 and said("tell me everything again"):
					door_shut_night = true
			# (8 Dec) The night now ends with Wyr turning in; the morning's
			# debriefing and the end card are _debriefing's.
			if not FieldState.flag("prologue_morning") and not title: return false
			check(said("Glad you made it") and said("Their medic says I'll be fine"), "the hunters at the camp (sent there)")
			check(said("Soldier.") and said("voice in your head") and said("tell me everything again"), "the Captain's word")
			check(door_opened_night and door_shut_night, "the barracks door opens for the Captain and shuts behind him")
			check(said("Was that you?") and said("I heard every attempt") and said("I could only watch") and said("I'm sorry, Wyr.") and said("I'll keep watch"), "in the tent: Wyr asks Aurora about the door")
			check(not said("Tomorrow awaits us"), "Aurora's old last line at the fire is gone")
			check(FieldState.flag("prologue_morning"), "Wyr turns in: the morning next")
			print("FAILS: ", fails)
			quit()
			return true
	return false
var _seen_night := false
var door_opened_night := false
var door_shut_night := false
var seen_reunion := false
