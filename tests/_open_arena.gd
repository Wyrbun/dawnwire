extends SceneTree
## Verifies open-area circular battle arenas:
## - Party-size radius scaling (9.5m solo, +1.5m per ally)
## - Wall-aware center shifting away from room bounds/walls into open space
## - Circular Arena + OpenArenaRing construction in FieldFightDirector
## - Rim escape places party outside the ring with enemies calmed (ESCAPE_CALM)

const CAUSEWAY := "res://scenes/field/rooms/fields_causeway.tscn"

var _phase := 0
var _t := 0.0
var _fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		_fails += 1
		print("FAIL ", msg)


func _initialize() -> void:
	Keybinds.apply_saved()
	FieldState.new_game([FieldScene.PROLOGUE_PARTY[0]], CAUSEWAY, "from_town")
	FieldState.set_flag("fields_causeway_entered")
	FieldScene.start_room = CAUSEWAY
	FieldScene.start_entry = "from_town"
	change_scene_to_file(FieldScene.SCENE)


func _process(delta: float) -> bool:
	_t += delta
	var f := current_scene as FieldScene
	if f == null or f.room == null or f.changing:
		return false
	if _phase == 0 and _t >= 0.25:
		_phase = -1
		_run_checks(f)
	return false


func _run_checks(f: FieldScene) -> void:
	var room := f.room
	# 1. Party-size radius scaling
	check(absf(room.open_battle_radius_for(1) - 9.5) < 0.01, "solo radius is 9.5m")
	check(absf(room.open_battle_radius_for(2) - 11.0) < 0.01, "2-member radius scales to 11.0m")
	check(absf(room.open_battle_radius_for(4) - 14.0) < 0.01, "4-member radius scales to 14.0m")

	# 2. Wall-aware center shifting (BoundW is at x=-28.5)
	await physics_frame
	var near_wall := Vector3(-26.0, 0.0, 2.0)
	var res := room.resolve_open_arena(near_wall, 9.5, [near_wall])
	var c := Vector3(res["center"])
	check(c.x > near_wall.x + 3.0, "arena center shifted east away from west boundary (x=%.2f -> %.2f)" % [near_wall.x, c.x])

	# 3. Open-center stays put
	var open_spot := Vector3(0.0, 0.0, 0.0)
	var res2 := room.resolve_open_arena(open_spot, 6.0, [open_spot])
	var c2 := Vector3(res2["center"])
	check(c2.distance_to(open_spot) < 1.5, "open-space center stays near anchor (d=%.2f)" % c2.distance_to(open_spot))

	# 4. FieldFight creation sets circular mode and filters distant enemies
	f.leader.place(Vector3(-9.0, 0.0, -5.0), 0.0)
	var fight := f._new_fight(FieldFight.NORMAL, Vector3(-9.5, 0.0, -5.0))
	check(fight.circular, "FieldFight marked circular in open-area room")
	check(absf(fight.circle_radius - 9.5) < 0.01, "FieldFight circle_radius matches solo radius (%.2f)" % fight.circle_radius)

	# 5. FieldFightDirector builds CIRCLE Arena + OpenArenaRing and handles rim escape
	fight.enemies.append({
		"scene": "res://scenes/characters/brush_stalker.tscn",
		"pos": Vector3(-9.5, 0.0, -5.0),
		"facing": 0.0,
		"name": "VergeStalker",
	})
	BattleArena.field_fight = fight
	BattleArena.tutorial_mode = false
	BattleArena.boss_rush_mode = false
	change_scene_to_file("res://scenes/battle/battle_arena.tscn")
	for _i in 20:
		await process_frame
	var ba := current_scene as BattleArena
	check(ba != null, "BattleArena loaded for circular field fight")
	if ba:
		check(ba.arena.shape == Arena.Shape.CIRCLE, "Arena shape is CIRCLE")
		check(absf(ba.arena.size.x - 19.0) < 0.05, "Arena diameter is 19.0m (%.2f)" % ba.arena.size.x)
		check(ba.get_node_or_null("OpenArenaRing") != null, "OpenArenaRing boundary visual created")
		# Position Wyr at the east rim and steer outward (+X)
		var wyr: Combatant = ba.controlled
		wyr.global_position = Vector3(fight.circle_radius - wyr.body_radius, 0.0, 0.0)
		var dir_node: FieldFightDirector = ba.field_director
		dir_node._escape_dir = Vector3.RIGHT
		var steps := 0
		while not dir_node.escaped and steps < 200:
			dir_node.tick_escape(Vector2(1.0, 0.0), 0.05)
			steps += 1
		check(dir_node.escaped, "rim escape triggered by pushing outward")
		check(fight.has_escape_pos, "escape_pos recorded on FieldFight")
		var esc_dist := Vector2(fight.escape_pos.x - fight.circle_center.x, fight.escape_pos.z - fight.circle_center.z).length()
		check(esc_dist > fight.circle_radius + 0.5, "escape_pos is outside the ring (d=%.2f > r=%.2f)" % [esc_dist, fight.circle_radius])

	# Wait for deferred return to FieldScene
	for _i in 30:
		await process_frame
		if current_scene is FieldScene:
			break
	var f2 := current_scene as FieldScene
	check(f2 != null, "returned to FieldScene after rim escape")
	if f2:
		check(f2.leader.global_position.distance_to(fight.escape_pos) < 0.5,
				"Wyr placed outside the ring on return (%s)" % [f2.leader.global_position])
		var all_calm := true
		for e in f2.enemies:
			if e.calm_left < 3.5:
				all_calm = false
		check(all_calm, "all field enemies have calm grace period (>= 3.5s) after escape")

	print("FAILS: ", _fails)
	quit()
