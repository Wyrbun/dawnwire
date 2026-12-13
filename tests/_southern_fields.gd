extends SceneTree
## Integration test for the Southern Geldast Fields:
## - Geldast south gate opens after geldast_audience and connects to fields_causeway
## - fields_causeway: first-entry flag, wall ledge hop, cache chest, enemies, Door_relay
## - fields_relay: pulse flag, steel ladder to catwalk, gap ledge hop, Marble Bag latch, save terminal
## - fields_threshold: ridge ladder + overlook flag, one-way drop-down shortcut, pass archway trigger

const TOWN := "res://scenes/field/rooms/geldast_town.tscn"
const CAUSEWAY := "res://scenes/field/rooms/fields_causeway.tscn"
const RELAY := "res://scenes/field/rooms/fields_relay.tscn"
const THRESHOLD := "res://scenes/field/rooms/fields_threshold.tscn"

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
	FieldState.new_game([FieldScene.PROLOGUE_PARTY[0]], TOWN, "from_castle")
	FieldState.set_flag("geldast_arrival")
	FieldState.set_flag("geldast_audience")
	FieldState.set_flag("geldast_goodbye")
	FieldState.add_tool("marble_bag")
	FieldScene.start_room = TOWN
	FieldScene.start_entry = "from_castle"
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


func _advance_dialog(f: FieldScene, max_frames := 480) -> void:
	await process_frame
	await process_frame
	for _i in max_frames:
		await process_frame
		if not f.in_scene:
			return
		if f.talk_ui and f.talk_ui.has_method("advance"):
			f.talk_ui.advance()


func _interact(f: FieldScene, target: Node3D) -> void:
	f._talk_to(target)
	await _advance_dialog(f)


func _run_checks(f: FieldScene) -> void:
	# 1. Geldast south gate wiring
	var door_fields := f.room.get_node_or_null("Doors/Door_fields") as FieldDoor
	check(door_fields != null, "geldast_town has Door_fields")
	check(door_fields != null and door_fields.monitoring, "Door_fields enabled after geldast_audience")
	check(door_fields != null and door_fields.to_room == CAUSEWAY, "Door_fields points to fields_causeway")
	check(f.room.entry("from_fields") != null, "geldast_town has from_fields entry")

	# 2. fields_causeway
	await f.go_to(CAUSEWAY, "from_town")
	await _advance_dialog(f)
	check(FieldState.flag("fields_causeway_entered"), "fields_causeway first-entry beat flagged")
	check(f.room.enemies().size() == 3, "fields_causeway spawns 3 field enemies (%d)" % f.room.enemies().size())
	var decor1 := f.room.get_node("Decor")
	var wall_ledge := decor1.get_node_or_null("CausewayWallLedge")
	check(wall_ledge != null, "fields_causeway has CausewayWallLedge")
	if wall_ledge:
		var trig_a: Node3D = wall_ledge.get_meta("trigger_a")
		f.leader.place(Vector3(4.3, 0, -4.0), atan2(-1.0, 0.0))
		await _interact(f, trig_a)
		check(f.leader.global_position.x > 6.5, "hopped over retaining wall into cache pocket (x=%.2f)" % f.leader.global_position.x)
		check(FieldState.flag("fields_causeway_pack_seen"), "first ledge-hop pack line flagged")

	# 3. fields_relay
	await f.go_to(RELAY, "from_causeway")
	await _advance_dialog(f)
	check(FieldState.flag("fields_relay_pulse"), "fields_relay pulse beat flagged")
	check(f.room.enemies().size() == 3, "fields_relay spawns 3 field enemies (%d)" % f.room.enemies().size())
	var decor2 := f.room.get_node("Decor")
	var catwalk_lad := decor2.get_node_or_null("RelayCatwalkLadder")
	check(catwalk_lad != null, "fields_relay has RelayCatwalkLadder")
	if catwalk_lad:
		var bot_t: Node3D = catwalk_lad.get_meta("trigger_bottom")
		f.leader.place(Vector3(-6.2, 0.0, -3.0), PI * 0.5)
		await _interact(f, bot_t)
		check(absf(f.leader.global_position.y - 2.6) < 0.25, "climbed to relay catwalk (y=%.2f)" % f.leader.global_position.y)
		check(FieldState.flag("fields_relay_keeper"), "Keeper beat triggered on catwalk")

	var gap_ledge := decor2.get_node_or_null("RelayCatwalkGap")
	check(gap_ledge != null, "fields_relay has RelayCatwalkGap")
	if gap_ledge:
		var trig_a: Node3D = gap_ledge.get_meta("trigger_a")
		f.leader.place(Vector3(-7.1, 2.6, -12.5), atan2(-1.0, 0.0))
		await _interact(f, trig_a)
		check(f.leader.global_position.x > -3.6 and absf(f.leader.global_position.y - 2.6) < 0.25,
				"hopped catwalk gap to side alcove (%s)" % [f.leader.global_position])

	var latch := decor2.get_node_or_null("RelayLatch")
	check(latch != null and latch.is_in_group("marble_plate"), "fields_relay has Marble Bag RelayLatch")
	if latch:
		var cb: Callable = latch.get_meta("on_marble")
		check(bool(cb.call()), "Marble Bag latch trips and returns true")
		await _advance_dialog(f)
		check(FieldState.flag("fields_relay_latch"), "fields_relay_latch flagged")

	var term_use := decor2.get_node_or_null("RelayTerminal/TerminalUse")
	check(term_use != null and term_use.has_meta("save_terminal"), "fields_relay has save terminal")

	# 4. fields_threshold
	await f.go_to(THRESHOLD, "from_relay")
	await _advance_dialog(f)
	check(f.room.enemies().size() == 3, "fields_threshold has 3 field enemies (%d)" % f.room.enemies().size())
	var decor3 := f.room.get_node("Decor")
	var ridge_lad := decor3.get_node_or_null("RidgeLadder")
	check(ridge_lad != null, "fields_threshold has RidgeLadder")
	if ridge_lad:
		var bot_t: Node3D = ridge_lad.get_meta("trigger_bottom")
		f.leader.place(Vector3(12.2, 0.0, -9.8), 0.0)
		await _interact(f, bot_t)
		check(absf(f.leader.global_position.y - 2.6) < 0.25, "climbed to Southern Ridge overlook (y=%.2f)" % f.leader.global_position.y)
		check(FieldState.flag("fields_threshold_overlook"), "overlook beat flagged after ridge climb")

	var drop := decor3.get_node_or_null("RidgeDropShortcut")
	check(drop != null and not drop.has_meta("trigger_b"), "fields_threshold has one-way RidgeDropShortcut")
	if drop:
		await _interact(f, drop.get_meta("trigger_a"))
		check(absf(f.leader.global_position.y - 0.0) < 0.25, "one-way drop-down returned to lower approach (y=%.2f)" % f.leader.global_position.y)

	var pass_trig := decor3.get_node_or_null("PassArchTrigger")
	check(pass_trig != null, "fields_threshold has PassArchTrigger")

	print("FAILS: ", _fails)
	quit()
