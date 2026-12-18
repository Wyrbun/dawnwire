extends SceneTree
## Verifies platform battle arena invariants (Claude review & re-check, 18 Dec):
## 1. Raised decks (Room 1) inherit 0 under-deck obstacles (on-deck props still count).
## 2. Platform fights only pull enemies on the same deck via FieldScene.joins_fight() (Room 8).
## 3. Safe platform escape drops never land in voids, pits, or inside solid CSGBox3D blocks (Rooms 1–8).
## 4. Lethal decks (Room 9) draw both the crimson danger border and door escape zones.

var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		fails += 1
		print("FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	var host := Node3D.new()
	root.add_child(host)

	# 1. Room 1 (Outer Concrete Jungle): raised battle_platform decks inherit 0 under-deck obstacles.
	var r1 := (load("res://scenes/field/rooms/forest_trailhead.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r1)
	await process_frame
	var r1_decks := get_nodes_in_group("battle_platform").filter(func(n): return r1.is_ancestor_of(n) and n is Node3D)
	check(r1_decks.size() >= 3, "Room 1 has raised battle decks (%d)" % r1_decks.size())
	var leaked_under := 0
	var all_boxes := r1.find_children("*", "CSGBox3D", true, false)
	for dn in r1_decks:
		var py := float(dn.get_meta("platform_y", 0.0))
		var prect: Rect2 = dn.get_meta("platform_rect", Rect2()).grow(-0.25)
		var obs := r1.battle_obstacles(prect, Vector3.ZERO, 0.0, py)
		# Every returned obstacle must match a collider overlapping [py + 0.05, py + 2.2] (not strictly under the deck).
		for ob in obs:
			var opos: Vector3 = (ob as Array)[0]
			var matched_on_deck := false
			for bn in all_boxes:
				var box := bn as CSGBox3D
				if box == null or not box.use_collision or box.get_parent() is CSGShape3D:
					continue
				var tall := (box.global_basis.y * box.size.y).length()
				var btop := box.global_position.y + tall * 0.5
				var bbot := box.global_position.y - tall * 0.5
				if btop <= py + 0.05 or bbot >= py + 2.2:
					continue
				var lp := box.to_local(Vector3(opos.x, box.global_position.y, opos.z))
				if absf(lp.x) <= box.size.x * 0.5 + 0.35 and absf(lp.z) <= box.size.z * 0.5 + 0.35:
					matched_on_deck = true
					break
			if not matched_on_deck:
				leaked_under += 1
	check(leaked_under == 0, "Room 1 raised decks inherit 0 under-deck obstacles (leaked %d)" % leaked_under)
	r1.queue_free()
	await process_frame

	# 2. Room 8 (Overgrown Balconies): FieldScene.joins_fight() pulls only Stalker A on its deck.
	FieldScene.fights_on = false
	FieldScene.start_room = "res://scenes/field/rooms/forest_balconies.tscn"
	FieldScene.start_entry = "from_courtyard"
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	var f := (load(FieldScene.SCENE) as PackedScene).instantiate() as FieldScene
	root.add_child(f)
	for _i in 4:
		await process_frame
	var r8_enemies := f.enemies.filter(func(e): return not e.gone)
	check(r8_enemies.size() >= 2, "Room 8 spawns at least 2 Balcony Stalkers (%d)" % r8_enemies.size())
	if r8_enemies.size() >= 2:
		var target_e: FieldEnemy = r8_enemies[0]
		f.place_party(target_e.global_position + Vector3(0.0, 0.0, 1.2), 0.0)
		var ff := f._new_fight(FieldFight.NORMAL, target_e.global_position)
		check(ff.platform_escape and not ff.circular, "Room 8 fight on Stalker A's deck uses a platform arena")
		var pulled := 0
		for e in f.enemies:
			if FieldScene.joins_fight(ff, e, target_e):
				pulled += 1
		check(pulled == 1, "Room 8 platform fight pulls only Stalker A via joins_fight() (pulled %d)" % pulled)
	f.queue_free()
	await process_frame

	# 3. Every accepted platform escape drop across Rooms 1–8 avoids voids, pits, and solid CSGBox3D blocks.
	var forest_rooms := [
		"res://scenes/field/rooms/forest_trailhead.tscn",
		"res://scenes/field/rooms/forest_courtyard.tscn",
		"res://scenes/field/rooms/forest_pipes.tscn",
		"res://scenes/field/rooms/forest_junction.tscn",
		"res://scenes/field/rooms/forest_lift_room.tscn",
		"res://scenes/field/rooms/forest_shaft.tscn",
		"res://scenes/field/rooms/forest_cistern.tscn",
		"res://scenes/field/rooms/forest_balconies.tscn",
	]
	var inside_solid := 0
	var checked_drops := 0
	for rp in forest_rooms:
		var rm := (load(rp) as PackedScene).instantiate() as FieldRoom
		host.add_child(rm)
		await physics_frame
		await physics_frame
		var space := rm.get_world_3d().direct_space_state
		var decks := get_nodes_in_group("battle_platform").filter(func(n): return rm.is_ancestor_of(n) and not bool(n.get_meta("lethal_edges", false)))
		for dn in decks:
			var py := float(dn.get_meta("platform_y", 0.0))
			var prect: Rect2 = dn.get_meta("platform_rect", Rect2()).grow(-0.25)
			var center := Vector3(prect.get_center().x, py, prect.get_center().y)
			for pref in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
				var res := FieldFightDirector.find_safe_platform_drop_in_space(space, prect, center, pref, false, rm)
				if bool(res.get("ok", false)):
					checked_drops += 1
					var drop_pos: Vector3 = res["pos"]
					if FieldFightDirector.is_spot_inside_solid(rm, drop_pos):
						inside_solid += 1
		rm.queue_free()
		await process_frame
	check(checked_drops > 0 and inside_solid == 0,
			"All %d accepted platform escape drops across Rooms 1–8 are clear of solid CSGBox3Ds (inside=%d)" % [checked_drops, inside_solid])

	# 4. Lethal decks (Room 9 Skyway) draw both the crimson border AND door escape zones.
	var r9 := (load("res://scenes/field/rooms/forest_skyway.tscn") as PackedScene).instantiate() as FieldRoom
	host.add_child(r9)
	await process_frame
	var lethal_decks := get_nodes_in_group("battle_platform").filter(func(n): return r9.is_ancestor_of(n) and bool(n.get_meta("lethal_edges", false)))
	check(lethal_decks.size() >= 1, "Room 9 Skyway has lethal battle decks (%d)" % lethal_decks.size())
	if not lethal_decks.is_empty():
		var dn9: Node3D = lethal_decks[0] as Node3D
		var py9 := float(dn9.get_meta("platform_y", 0.0))
		var prect9: Rect2 = dn9.get_meta("platform_rect", Rect2()).grow(-0.25)
		var ff9 := FieldFight.new()
		ff9.area = prect9
		ff9.platform_y = py9
		ff9.platform_lethal = true
		ff9.platform_escape = false
		ff9.can_escape = true
		ff9.exits = r9.exits()
		var dir9 := FieldFightDirector.new()
		var dummy_battle := BattleArena.new()
		dir9.battle = dummy_battle
		dir9.fight = ff9
		dir9._build_zones(Vector3(prect9.get_center().x, py9, prect9.get_center().y))
		var border := dummy_battle.get_node_or_null("PlatformArenaBorder") as MeshInstance3D
		var bmat := border.material_override as StandardMaterial3D if border != null else null
		check(border != null and bmat != null and bmat.albedo_color.r > 0.8,
				"Room 9 lethal deck draws crimson PlatformArenaBorder")
		check(dir9._zones.size() == ff9.exits.size() and dir9._zones.size() > 0,
				"Room 9 lethal deck also draws %d door escape zones" % dir9._zones.size())
		dummy_battle.free()
		dir9.free()
	r9.queue_free()
	await process_frame

	host.queue_free()
	print("FAILS: ", fails)
	quit(fails)
