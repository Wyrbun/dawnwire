class_name BanditBunkerDecor
extends MineDecor
## Subterranean 5-floor Bandit Bunker beneath the Hollow Stockade:
##   Floor 1 — Terminal Hall (cracked save terminal, unlocked once Wyr & Estar meet)
##   Floor 2 — Supply Corridor (side-door supply closets + Wyr & Estar reunion)
##   Floor 3 — Mess Hall (patrols + large sideways-turned mess tables for stealth cover)
##   Floor 4 — Dormitories (empty side rooms with connecting doors to bypass hall patrol)
##   Floor 5 — Holding Cells (Estar's PoV start, blue scholars & purple apprentices, cracked wall hole)

@export_range(1, 5) var floor_num: int = 1

const MAGE_PATH := "res://scenes/characters/mage.tscn"
const C_CONCRETE := Color(0.42, 0.43, 0.42)
const C_CONCRETE_DARK := Color(0.28, 0.29, 0.30)
const C_RUST := Color(0.45, 0.30, 0.20)
const C_AMBER := Color(1.0, 0.72, 0.24)
const C_TEAL := Color(0.32, 0.90, 0.56)
const C_APPRENTICE_PURPLE := Color(0.56, 0.28, 0.78)
const C_APPRENTICE_DARK := Color(0.34, 0.16, 0.50)

var _field: FieldScene = null
var _stealth_active := false
var _stealth_busy := false
var _checkpoint := Vector3.ZERO
var _checkpoint_stage := 0
var _spark_cd := 0.0
var _spark_resonators: Array[Dictionary] = []
var _sound_traps: Array[Dictionary] = []
var _f5_sentry_hinted := false

# Floor 1 cracked terminal state
var _term_glass: MeshInstance3D = null
var _term_led: MeshInstance3D = null
var _term_light: OmniLight3D = null
var _term_use: Node3D = null
var _flicker_t := 1.0
var _flicker_on := true
var _flicker_rng := RandomNumberGenerator.new()

# Floor 5 captive NPCs
var _cell_hal: Combatant = null
var _cell_talia: Combatant = null

# Floor 2 south stairs (leading down to Floor 3 — Mess Hall) blocker before boss fight
var _f2_mess_gate: Node3D = null
var _f2_mess_gate_busy := false


func _ready() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).music = "bandit_camp"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4500 + floor_num * 97
	match floor_num:
		1:
			_build_floor_1(rng)
		2:
			_build_floor_2(rng)
		3:
			_build_floor_3(rng)
		4:
			_build_floor_4(rng)
		5:
			_build_floor_5(rng)
	if FieldState.flag("won_bandit_camp_boss") or FieldState.flag("bandit_scholars_rescued"):
		_clear_bunker_patrols()


func _process(delta: float) -> void:
	# Floor 1 terminal random brief flicker (only when unlocked & idle).
	if floor_num == 1 and screen != null and is_instance_valid(screen):
		if FieldState.flag("estar_joined"):
			if _screen_busy:
				if not _flicker_on:
					_set_f1_terminal_lit(true)
			else:
				_flicker_t -= delta
				if _flicker_t <= 0.0:
					_flicker_on = not _flicker_on
					_set_f1_terminal_lit(_flicker_on)
					if _flicker_on:
						_flicker_t = _flicker_rng.randf_range(0.08, 0.22) if _flicker_rng.randf() < 0.28 else _flicker_rng.randf_range(1.2, 3.5)
					else:
						_flicker_t = _flicker_rng.randf_range(0.07, 0.24)
	if _spark_cd > 0.0:
		_spark_cd = maxf(_spark_cd - delta, 0.0)
	if floor_num == 2 and _f2_mess_gate != null and _field != null and not _field.in_scene and not _field.changing and _field.leader != null:
		if FieldState.flag("won_bandit_camp_boss"):
			_remove_f2_mess_blocker()
		elif not _f2_mess_gate_busy and _field.leader.global_position.z > 8.9 and absf(_field.leader.global_position.x) < 2.8:
			_trigger_f2_mess_blocker(_field)
	if not _stealth_active or _stealth_busy or _field == null or _field.in_scene or _field.changing or _field.leader == null:
		return
	var pos := _field.leader.global_position
	_tick_sound_traps(delta, pos)
	match floor_num:
		5:
			if _checkpoint_stage < 1 and pos.x < -9.2 and pos.z < 2.2:
				_checkpoint_stage = 1
				_checkpoint = Vector3(-10.8, 0.0, 1.0)
				_save_checkpoint_ping("Hiding spot saved — outside the cracked cell wall.")
			if _checkpoint_stage < 2 and pos.z < -4.2 and pos.x > 0.5 and pos.x < 3.6:
				_checkpoint_stage = 2
				_checkpoint = Vector3(2.0, 0.0, -5.2)
				_save_checkpoint_ping("Hiding spot saved — east alcove near the stairwell.")
			if not _f5_sentry_hinted and pos.x > 1.2 and pos.z < 1.8:
				_f5_sentry_hinted = true
				_ambient(_field, [
					["Estar", "A sentry's blocking the stairs up! If I fire an Arcane Spark at that copper pipe to the east, he'll step off the doorway.", "estar"],
				])
		4:
			if _checkpoint_stage < 1 and absf(pos.x) > 3.6 and pos.z < 5.0:
				_checkpoint_stage = 1
				_checkpoint = Vector3(-7.8 if pos.x < 0.0 else 7.8, 0.0, 2.4)
				_save_checkpoint_ping("Hiding spot saved — inside the south dormitory.")
			if _checkpoint_stage < 2 and absf(pos.x) > 3.6 and pos.z < -4.2:
				_checkpoint_stage = 2
				_checkpoint = Vector3(-5.0 if pos.x < 0.0 else 5.0, 0.0, -7.2)
				_save_checkpoint_ping("Hiding spot saved — north dormitory cover.")
		3:
			if _checkpoint_stage < 1 and pos.z < 2.2:
				_checkpoint_stage = 1
				if pos.x < -8.6:
					_checkpoint = Vector3(-10.8, 0.0, 2.0)
					_save_checkpoint_ping("Hiding spot saved — inside the kitchen bypass.")
				else:
					_checkpoint = Vector3(0.0, 0.0, 1.3)
					_save_checkpoint_ping("Hiding spot saved — behind the overturned mess tables.")
			if _checkpoint_stage < 2 and pos.z < -4.6:
				_checkpoint_stage = 2
				if pos.x < -8.4:
					_checkpoint = Vector3(-10.6, 0.0, -7.2)
				elif pos.x > 8.0:
					_checkpoint = Vector3(10.2, 0.0, -7.2)
				else:
					_checkpoint = Vector3(-4.2 if pos.x < 0.0 else 4.2, 0.0, -4.2)
				_save_checkpoint_ping("Hiding spot saved — near the north stairs.")


func _save_checkpoint_ping(msg: String) -> void:
	_sound(MineDecor.tone(780.0, 0.09), -16.0)
	if _field:
		_field.show_message(msg, 2.2)


func confirm_verb(f: FieldScene) -> String:
	if not _stealth_active or _stealth_busy or f == null or f._solo_walker == null:
		return ""
	return "Arcane Spark" if _spark_cd <= 0.0 else "Spark (%.0fs)" % ceilf(_spark_cd)


func on_confirm(f: FieldScene) -> void:
	if not _stealth_active or _stealth_busy or f == null or f._solo_walker == null or _spark_cd > 0.0:
		return
	_spark_cd = 2.8
	var origin := f.leader.global_position + Vector3(0.0, 1.25, 0.0)
	var fwd := f.leader.flat_forward()
	var target := origin + fwd * 6.2
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin, target, 1))
	if not hit.is_empty():
		var hp: Vector3 = hit["position"]
		target = hp - fwd * 0.45
	var land := Vector3(target.x, 0.18, target.z)
	# Snap to any Copper Conduit Resonator in Estar's forward aim cone or near impact
	# so acoustic pipe distractions feel snappy, readable, and louder!
	var hit_pipe: Dictionary = {}
	var best_score := 999.0
	for res in _spark_resonators:
		var rpos: Vector3 = to_global(Vector3(res["pos"]))
		var to_res := Vector3(rpos.x - origin.x, 0.0, rpos.z - origin.z)
		var dist := to_res.length()
		if dist < 0.4 or dist > 9.2:
			continue
		var dot := fwd.dot(to_res / dist)
		var near_land := Vector2(rpos.x - land.x, rpos.z - land.z).length() <= 2.8
		if dot >= 0.62 or near_land:
			var score := dist * (1.2 - maxf(dot, 0.0))
			if score < best_score:
				best_score = score
				hit_pipe = res
	var lure_secs := 4.4
	var lure_range := 10.0
	if not hit_pipe.is_empty():
		var p_world: Vector3 = to_global(Vector3(hit_pipe["pos"]))
		var pull_pt: Vector3 = to_global(Vector3(hit_pipe["pull"]))
		land = Vector3(p_world.x, 1.15, p_world.z)
		lure_secs = 5.6
		lure_range = 12.0
		_sound(MineDecor.tone(620.0, 0.16), -8.0)
		_sound(MineDecor.tone(940.0, 0.20), -10.0)
		var pglow: MeshInstance3D = hit_pipe.get("glow")
		if pglow and is_instance_valid(pglow):
			var gtw := pglow.create_tween()
			gtw.tween_property(pglow, "scale", Vector3(2.2, 2.2, 2.2), 0.12)
			gtw.tween_property(pglow, "scale", Vector3.ONE, 0.35)
		_spawn_arcane_spark(origin, land)
		var lured_p := 0
		for e in f.enemies:
			if is_instance_valid(e) and e.investigate(pull_pt, lure_secs, lure_range):
				lured_p += 1
		if lured_p > 0:
			f.show_message("Clang! Copper conduit echoed — guard lured over!", 2.2)
		else:
			f.show_message("Clang! Conduit rang out (no guard in earshot).", 1.8)
		return
	_sound(MineDecor.tone(980.0, 0.12), -14.0)
	_spawn_arcane_spark(origin, land)
	var lured := 0
	for e in f.enemies:
		if is_instance_valid(e) and e.investigate(land, lure_secs, lure_range):
			lured += 1
	if lured > 0:
		f.show_message("Arcane Spark! Guard distracted.", 1.8)


func _spawn_arcane_spark(from: Vector3, to: Vector3) -> void:
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	orb.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.65, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.78, 0.48, 1.0)
	mat.emission_energy_multiplier = 2.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb.material_override = mat
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.82, 0.56, 1.0)
	glow.light_energy = 1.6
	glow.omni_range = 4.2
	orb.add_child(glow)
	add_child(orb)
	orb.global_position = from
	var tw := create_tween()
	tw.tween_method(func(u: float):
		if is_instance_valid(orb):
			var p := from.lerp(to, u)
			p.y += sin(u * PI) * 0.85
			orb.global_position = p, 0.0, 1.0, 0.28).set_trans(Tween.TRANS_SINE)
	tw.tween_property(orb, "scale", Vector3(1.8, 1.8, 1.8), 0.16)
	tw.parallel().tween_property(glow, "light_energy", 2.8, 0.16)
	tw.tween_property(orb, "scale", Vector3(0.05, 0.05, 0.05), 0.75)
	tw.parallel().tween_property(glow, "light_energy", 0.0, 0.75)
	tw.tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free())


func _clear_bunker_patrols() -> void:
	var parent_room := get_parent()
	if parent_room == null:
		return
	var enemies_node := parent_room.get_node_or_null("Enemies")
	if enemies_node == null:
		return
	for ch in enemies_node.get_children():
		enemies_node.remove_child(ch)
		ch.queue_free()


func _setup_stealth_enemies(f: FieldScene) -> void:
	for e in f.enemies:
		if is_instance_valid(e):
			e.suspicion_seconds = 0.62
			e.sweep_at_points = true


func field_enter(f: FieldScene) -> void:
	_field = f
	if FieldState.flag("won_bandit_camp_boss") or FieldState.flag("bandit_scholars_rescued"):
		for e in f.enemies:
			if is_instance_valid(e) and not e.gone:
				e.remove()
		f.enemies.clear()
	var in_stealth := FieldState.flag("bandit_estar_stealth") and not FieldState.flag("estar_joined")
	if floor_num == 5 and in_stealth:
		_checkpoint = Vector3(-6.0, 0.0, 5.4)
		_checkpoint_stage = 0
		_stealth_active = true
		_stealth_busy = false
		if f._solo_walker == null:
			f.begin_solo_pov(MAGE_PATH, _checkpoint, deg_to_rad(90.0), func(e: FieldEnemy): _on_estar_caught(f, e), "Estar")
		else:
			f.stealth_caught_cb = func(e: FieldEnemy): _on_estar_caught(f, e)
		_setup_stealth_enemies(f)
		if not FieldState.flag("bunker_f5_intro_seen"):
			FieldState.set_flag("bunker_f5_intro_seen")
			await f.scene_begin(true)
			await _f5_estar_intro(f)
			await f.scene_end()
			f.show_message(Keybinds.fill("Estar's PoV: Slip through the cracked wall! Press {confirm} for Arcane Spark to distract guards."), 4.4)
	elif floor_num == 4 and in_stealth:
		_checkpoint = Vector3(0.0, 0.0, 8.6)
		_checkpoint_stage = 0
		_stealth_active = true
		_stealth_busy = false
		if f._solo_walker == null:
			f.begin_solo_pov(MAGE_PATH, _checkpoint, 0.0, func(e: FieldEnemy): _on_estar_caught(f, e), "Estar")
		else:
			f.stealth_caught_cb = func(e: FieldEnemy): _on_estar_caught(f, e)
		_setup_stealth_enemies(f)
		if not FieldState.flag("bunker_f4_hint_seen"):
			FieldState.set_flag("bunker_f4_hint_seen")
			_ambient(f, [
				["Estar", "Guards in the hall AND the side dorms. Better use those copper wall pipes with Arcane Spark to pull them off the doors.", "estar"],
			])
	elif floor_num == 3 and in_stealth:
		_checkpoint = Vector3(0.0, 0.0, 8.6)
		_checkpoint_stage = 0
		_stealth_active = true
		_stealth_busy = false
		if f._solo_walker == null:
			f.begin_solo_pov(MAGE_PATH, _checkpoint, 0.0, func(e: FieldEnemy): _on_estar_caught(f, e), "Estar")
		else:
			f.stealth_caught_cb = func(e: FieldEnemy): _on_estar_caught(f, e)
		_setup_stealth_enemies(f)
		if not FieldState.flag("bunker_f3_hint_seen"):
			FieldState.set_flag("bunker_f3_hint_seen")
			_ambient(f, [
				["Estar", "Watch those loose metal trays on the floor—running across them will clatter! The west kitchen counter and east pantry look quieter.", "estar"],
			])
	elif floor_num == 2 and in_stealth:
		_stealth_active = false
		await f.scene_begin(true)
		await _f2_wyr_meets_estar(f)
		await f.scene_end()
	elif floor_num == 1 and FieldState.flag("estar_joined") and not FieldState.flag("bunker_f1_term_hint"):
		FieldState.set_flag("bunker_f1_term_hint")
		_ambient(f, [
			["Aurora", "That terminal on the east wall is an Architect node. Patch in and save before we face Varnak. I'll stay quiet while you work.", "aurora"],
		])


func _on_estar_caught(f: FieldScene, _enemy: FieldEnemy) -> void:
	if not _stealth_active or _stealth_busy:
		return
	_stealth_busy = true
	Sfx.play("parry_fail")
	f.in_scene = true
	f._set_frozen(true)
	await f._fade_to(0.75)
	for e in f.enemies:
		if is_instance_valid(e) and not e.gone:
			e.reset()
			e.calm_left = 1.5
	if f.leader and is_instance_valid(f.leader):
		f.leader.place(_checkpoint, 0.0)
	await get_tree().create_timer(0.25).timeout
	await f._fade_to(0.0)
	f._set_frozen(false)
	f.in_scene = false
	_stealth_busy = false
	_ambient(f, [
		["Estar", "Too close! Back behind cover before he turns.", "estar"],
	])


# =============================================================================
# FLOOR 1 — TERMINAL HALL
# =============================================================================
func _build_floor_1(rng: RandomNumberGenerator) -> void:
	_bunker_shell(20.0, 18.0, true, true)
	_stairwell_frame(Vector3(0, 0, -8.5), true, "TO SURFACE")
	_stairwell_frame(Vector3(0, 0, 8.5), false, "TO FLOOR 2")
	# Ribbed concrete pillars & hanging industrial ceiling lamps.
	for px: float in [-5.8, 5.8]:
		for pz: float in [-4.5, 4.5]:
			Props.tbox(self, Vector3(0.95, 3.6, 0.95), Vector3(px, 1.8, pz), C_CONCRETE, "concrete", Vector3.ZERO, true)
			_solid(Vector3(1.1, 3.6, 1.1), Vector3(px, 1.8, pz))
	Props.light(self, Vector3(0, 3.2, -3.5), Color(0.95, 0.85, 0.65), 1.3, 12.0)
	Props.light(self, Vector3(0, 3.2, 4.0), Color(0.95, 0.85, 0.65), 1.3, 12.0)
	# West Side: Enterable Cutaway Security Booth (canopy roof + tactical notes + supply locker).
	Props.rubble(self, Vector3(-7.4, 0.0, -6.2), 1.4, 4, rng, [C_CONCRETE, Props.RUST_DARK])
	_build_f1_security_booth(Vector3(-7.4, 0.0, 0.0))

	# East Alcove: Cracked & Flickering Architect Bunker Save Terminal.
	# Can ONLY be interacted with once Wyr meets Estar ("estar_joined").
	_build_f1_terminal(Vector3(7.6, 0.0, 0.0))

func _build_f1_security_booth(center: Vector3) -> void:
	# Interior steel floor plate & warm desk lamp.
	Props.tbox(self, Vector3(4.2, 0.04, 6.2), center + Vector3(0, 0.02, 0), C_CONCRETE_DARK.darkened(0.12), "concrete")
	Props.light(self, center + Vector3(0.2, 2.2, 0.0), Color(1.0, 0.78, 0.45), 1.2, 6.5)
	# North wall (solid concrete) & cutaway South wall.
	_wall(Vector3(4.4, 2.5, 0.30), center + Vector3(0, 1.25, -3.1))
	_cutaway_wall(center + Vector3(0, 1.25, 3.1), Vector3(4.4, 2.5, 0.30), Vector3(0, 0, 1))
	# East booth face split into low barred observation counter (north) + open doorway (south, Z = +0.6..+2.8).
	_cutaway_wall(center + Vector3(2.05, 0.55, -1.2), Vector3(0.32, 1.10, 3.6), Vector3(1, 0, 0))
	for bz: float in [-2.4, -1.6, -0.8, 0.0]:
		Props.box(self, Vector3(0.06, 1.4, 0.06), center + Vector3(2.05, 1.80, bz), Props.STEEL_DARK)
	# Dissolving corrugated steel canopy roof.
	var roof := Props.tbox(self, Vector3(4.5, 0.14, 6.4), center + Vector3(0, 2.56, 0), Props.RUST_DARK, "corrugated")
	roof.name = "BunkerF1BoothRoof"
	roof.add_to_group("canopy")
	roof.set_meta("canopy_min_y", 2.45)
	# Lieutenant's tactical desk & clipboard hinting at Varnak's attacks before the boss!
	Props.tbox(self, Vector3(1.3, 0.78, 1.8), center + Vector3(-1.1, 0.39, -1.4), WOOD_DARK, "wood")
	Props.box(self, Vector3(0.45, 0.03, 0.62), center + Vector3(-0.95, 0.80, -1.3), Color(0.86, 0.82, 0.70))
	_solid(Vector3(1.4, 0.9, 1.9), center + Vector3(-1.1, 0.45, -1.4))
	var note_look := Props.node(self, center + Vector3(0.0, 0.0, -1.2))
	note_look.name = "VarnakTacticalNotes"
	_examine(note_look, "Read Notes", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Guard log... 'Varnak's Crushing Cleave floors anyone who doesn't Defend or Parry—and his Shout knocks targets straight into Sword Spin.'", "wyr"],
			["Aurora", "Good intel. Watch his Lieutenant's fire and wind arcs too—keep your guard up before we clear the ravine.", "aurora"],
		]))
	# Emergency supply locker chest tucked in the SW booth corner.
	_chest("bunker_f1_supply_chest", center + Vector3(-1.0, 0.0, 1.8), 90.0, {"marks": 40, "pouch": {"Potion": 1, "Ether": 1}})



func _build_f1_terminal(at: Vector3) -> void:
	terminal_entry = "from_terminal"
	_flicker_rng.seed = 4511
	var unlocked := FieldState.flag("estar_joined")
	_flicker_on = unlocked
	_flicker_t = 1.4
	# Recessed concrete terminal plinth & overhead power conduit.
	Props.tbox(self, Vector3(2.4, 0.08, 3.6), at + Vector3(-0.3, 0.04, 0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(0.35, 2.8, 0.35), at + Vector3(0.65, 1.4, -1.2), Props.STEEL_DARK, "metal")
	Props.tbox(self, Vector3(0.35, 2.8, 0.35), at + Vector3(0.65, 1.4, 1.2), Props.STEEL_DARK, "metal")
	var t := Props.node(self, at, -90.0)
	t.name = "BunkerF1Terminal"
	Props.tbox(t, Vector3(1.35, 2.1, 0.58), Vector3(0, 1.05, 0), Props.STEEL_DARK.lerp(Props.RUST_DARK, 0.22), "metal")
	_term_glass = Props.box(t, Vector3(0.86, 0.64, 0.06), Vector3(0, 1.54, 0.295),
			Color(0.06, 0.13, 0.09) if unlocked else Color(0.03, 0.035, 0.04))
	# Hairline glass cracks across the terminal monitor.
	Props.box(t, Vector3(0.44, 0.018, 0.014), Vector3(0.15, 1.66, 0.33), Color(0.02, 0.03, 0.03), Vector3(0, 0, -36))
	Props.box(t, Vector3(0.26, 0.015, 0.014), Vector3(-0.05, 1.48, 0.33), Color(0.02, 0.03, 0.03), Vector3(0, 0, 24))
	_term_led = Props.glow(t, Vector3(0.12, 0.12, 0.07), Vector3(0.42, 0.98, 0.295),
			C_TEAL if unlocked else Color(0.28, 0.12, 0.08))
	screen = Label3D.new()
	screen.text = "> BUNKER 01\n> _" if unlocked else ""
	screen.font_size = 24
	screen.pixel_size = SCREEN_PIXEL
	screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.width = SCREEN_W / SCREEN_PIXEL
	screen.modulate = Color(0.55, 0.95, 0.62)
	screen.outline_size = 0
	screen.shaded = false
	screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	screen.position = Vector3(-0.21, 1.78, 0.34)
	t.add_child(screen)
	_term_light = Props.light(t, Vector3(0, 1.58, 0.72), Color(0.5, 0.95, 0.6), 0.42 if unlocked else 0.0, 3.0)
	_solid(Vector3(0.85, 2.1, 1.5), at + Vector3(0, 1.05, 0))
	_term_use = Props.node(t, Vector3(0, 0, 0.95))
	_term_use.name = "TerminalUse"
	_examine(_term_use, "Use" if unlocked else "Inspect", func(f: FieldScene):
		if not FieldState.flag("estar_joined"):
			_ambient(f, [
				["Aurora", "An Architect terminal, locked in standby. Leave it for now and find the prisoners below.", "aurora"],
			])
			return
		_set_f1_terminal_lit(true)
		if not FieldState.flag("bunker_f1_term_seen"):
			FieldState.set_flag("bunker_f1_term_seen")
			var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
			await f.say("Estar", "A live bunker node! The glass is cracked, and your bracer's pulsing right in sync with it. Hold still while I balance the draw.", "estar", est_fig, "surprised")
			await f.say("Aurora", "She's quick on her feet for a first-year. Use it to recover and log our progress before Varnak's crew.", "aurora", null)
		await _use_terminal(f))
	_term_use.set_meta("save_terminal", true)


func _terminal_first_words(_f: FieldScene) -> void:
	pass


func _terminal_after_words(_f: FieldScene) -> void:
	pass


func _set_f1_terminal_lit(on: bool) -> void:
	_flicker_on = on
	if _term_glass and is_instance_valid(_term_glass):
		var gmat := _term_glass.material_override as StandardMaterial3D
		if gmat:
			gmat.albedo_color = Color(0.06, 0.13, 0.09) if on else Color(0.025, 0.03, 0.035)
	if _term_led and is_instance_valid(_term_led):
		var lmat := _term_led.material_override as StandardMaterial3D
		if lmat:
			var c := C_TEAL if on else Color(0.18, 0.10, 0.06)
			lmat.albedo_color = c
			lmat.emission = c
	if _term_light and is_instance_valid(_term_light):
		_term_light.light_energy = 0.42 if on else 0.0
	if screen and is_instance_valid(screen) and not _screen_busy:
		screen.text = ("> BUNKER 01\n> _" if _flicker_rng.randf() > 0.14 else "> BUNK// 01\n> _") if on else ""


# =============================================================================
# FLOOR 2 — CONNECTION HALLWAY WITH SIDE-DOOR SUPPLY ROOMS (WYR & ESTAR MEET)
# =============================================================================
func _build_floor_2(rng: RandomNumberGenerator) -> void:
	_bunker_shell(28.0, 22.0, true, true)
	_stairwell_frame(Vector3(0, 0, -10.5), true, "TO FLOOR 1")
	_stairwell_frame(Vector3(0, 0, 10.5), false, "TO FLOOR 3")
	if FieldState.flag("estar_joined") and not FieldState.flag("won_bandit_camp_boss"):
		_build_f2_mess_blocker()
	Props.light(self, Vector3(0, 3.2, -5.0), Color(0.95, 0.86, 0.68), 1.3, 13.0)
	Props.light(self, Vector3(0, 3.2, 5.0), Color(0.95, 0.86, 0.68), 1.3, 13.0)

	# Partition walls along X = -3.8 and X = +3.8 creating 4 side-door supply rooms (NW, SW, NE, SE).
	# Doorways centered at Z = -5.2 and Z = +5.2 (2.8m wide each).
	for sx: float in [-3.8, 3.8]:
		_wall(Vector3(0.55, 3.4, 3.9), Vector3(sx, 1.7, -8.55))
		_wall(Vector3(0.55, 3.4, 7.6), Vector3(sx, 1.7, 0.0))
		_wall(Vector3(0.55, 3.4, 3.9), Vector3(sx, 1.7, 8.55))
		# Steel door lintels over both side doorways.
		for dz: float in [-5.2, 5.2]:
			Props.tbox(self, Vector3(0.68, 0.55, 3.0), Vector3(sx, 3.12, dz), Props.STEEL_DARK, "metal")
	# Cutaway cross walls at Z = 0 separating north & south supply closets (fade when exploring north rooms).
	_cutaway_wall(Vector3(-8.8, 1.7, 0.0), Vector3(9.6, 3.4, 0.55), Vector3(0, 0, 1))
	_cutaway_wall(Vector3(8.8, 1.7, 0.0), Vector3(9.6, 3.4, 0.55), Vector3(0, 0, 1))

	# NW Supply Room: stacked boxes, rusted drums & loot chest (120 Marks + Potion).
	_supply_cluster(Vector3(-11.4, 0.0, -7.8), rng)
	Props.tbox(self, Vector3(1.1, 0.9, 1.0), Vector3(-11.5, 0.45, -2.4), WOOD, "wood", Vector3(0, 12, 0))
	_solid(Vector3(1.3, 1.0, 1.2), Vector3(-11.5, 0.5, -2.4))
	_chest("bunker_f2_nw_chest", Vector3(-9.2, 0.0, -8.4), 0.0, {"marks": 120, "pouch": {"Potion": 1}})

	# SW Supply Room: salvaged concrete blocks, stolen Geldast academy supply crates.
	_supply_cluster(Vector3(-11.2, 0.0, 7.6), rng)
	Props.tbox(self, Vector3(1.8, 0.85, 1.2), Vector3(-8.0, 0.425, 2.6), Color(0.24, 0.34, 0.52), "wood", Vector3(0, -8, 0))
	_solid(Vector3(2.0, 1.0, 1.4), Vector3(-8.0, 0.5, 2.6))
	var sw_look := Props.node(self, Vector3(-8.0, 0.0, 4.2))
	_examine(sw_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Stolen Academy kits, mortar, and timber. They've been fortifying this place for weeks.", "wyr"],
		]))

	# NE Supply Room: crates, barrels & loot chest (Ether + Revive).
	_supply_cluster(Vector3(11.4, 0.0, -7.8), rng)
	_chest("bunker_f2_ne_chest", Vector3(9.2, 0.0, -8.4), 0.0, {"marks": 80, "pouch": {"Ether": 1, "Revive": 1}})

	# SE Supply Room: corrugated scrap stacks, draped Geldast tarp & guard shift clipboard.
	_supply_cluster(Vector3(11.2, 0.0, 7.6), rng)
	Props.tbox(self, Vector3(2.2, 0.35, 1.4), Vector3(8.2, 0.175, 2.8), Color(0.40, 0.41, 0.42).lerp(Props.RUST, 0.4), "corrugated", Vector3(0, 10, 0))
	Props.tbox(self, Vector3(1.5, 0.06, 1.1), Vector3(8.2, 0.38, 2.8), Color(0.22, 0.34, 0.54), "cloth", Vector3(0, 14, 0))
	_solid(Vector3(2.4, 0.6, 1.6), Vector3(8.2, 0.3, 2.8))
	var se_look := Props.node(self, Vector3(8.0, 0.0, 4.3))
	_examine(se_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Torn Kingdom wagon tarp and a shift tally—Varnak rotated his heaviest crew up to the ravine exit.", "wyr"],
		]))


func _f2_wyr_meets_estar(f: FieldScene) -> void:
	# Estar just stepped up from Floor 3 into the Floor 2 Supply Corridor; Wyr comes down from Floor 1!
	# Keep Estar as a standalone figure until the end of the scene so walk_party_to() only moves Wyr.
	var est_start := f._solo_walker.global_position if (f._solo_walker != null and is_instance_valid(f._solo_walker)) else Vector3(0.0, 0.0, 8.2)
	est_start.y = 0.0
	var est_pos := Vector3(0.0, 0.0, 3.8)
	f.end_solo_pov()
	FieldState.flags.erase("bandit_estar_stealth")
	f.place_party(Vector3(0.0, 0.0, -2.0), deg_to_rad(180.0))
	var est_fig := (load(MAGE_PATH) as PackedScene).instantiate() as Combatant
	est_fig.display_name = "Estar"
	est_fig.hide_reach = true
	add_child(est_fig)
	est_fig.position = est_start
	est_fig.rotation_degrees.y = 0.0
	Actor._when_ready(est_fig, func():
		Actor._tidy(est_fig)
		Actor.sheathe(est_fig, true))
	Face.attach(est_fig, false, false)
	# Camera stays cleanly inside the open central corridor (X = -3.5..+3.5) with zero wall obstruction.
	f.camera.hold_shot(Vector3(2.5, 2.45, 7.6), Vector3(0.0, 1.05, 2.6), 0.9)
	var est_dist := est_start.distance_to(est_pos)
	var est_tw: Tween = null
	if est_dist > 0.05:
		var est_speed := 2.4
		if est_fig.anim:
			est_fig.anim.speed_override = est_speed
		est_tw = create_tween()
		est_tw.tween_property(est_fig, "position", est_pos, est_dist / est_speed)
		est_tw.tween_callback(func():
			if is_instance_valid(est_fig) and est_fig.anim:
				est_fig.anim.speed_override = -1.0)
	await f.walk_party_to(Vector3(0.0, 0.0, 1.6), est_pos, 2.4)
	if est_tw != null and est_tw.is_running():
		await est_tw.finished
	if is_instance_valid(est_fig) and est_fig.anim:
		est_fig.anim.speed_override = -1.0
	await f.say("Estar", "Whoa! Hold on—that blue crest. You're Geldast Royal Guard?!", "estar", est_fig, "surprised")
	await f.say("Wyr", "Easy. Wyr, Royal Guard. Hallingbough Village told us bandits dragged a Geldast convoy into this hollow.", "wyr", f.leader.figure)
	await f.say("Aurora", "Purple robes. An Academy apprentice. Careful, Wyr, she's staring right at your bracer.", "aurora", null)
	await f.say("Wyr", "Not now, Aurora. We're still inside their bunker.", "wyr", f.leader.figure)
	await f.say("Estar", "Who are you talking to? Your bracer just pulsed with your voice... hold everything. Is that a live Pensé?! You're bonded to an Old Mind?!", "estar", est_fig, "surprised")
	await f.say("Wyr", "Her name's Aurora. And yeah—nobody else can hear her.", "wyr", f.leader.figure)
	await f.say("Estar", "Nobody else?! I've spent years reading Academy archives on Pensés and never seen a bond like that! Sorry, I'm Estar, first-year apprentice. Was that your racket up top that cleared the cellblock?", "estar", est_fig, "happy")
	await f.say("Estar", "Scholar Hal, Scholar Lin, and two other apprentices are still locked in the bottom cells. Their leader, Varnak, has the ravine exit watched. If we don't clear them out first, we'll never get everyone free.", "estar", est_fig)
	await f.say("Wyr", "Makes sense. Stick close to me—and let's check the supply rooms here if we need gear.", "wyr", f.leader.figure)
	await f.say("Aurora", "There's a cracked terminal on the top floor above us too. Handy to have an apprentice who knows Old Mind hardware along if we need to patch in and save.", "aurora", null)
	# Swap the standalone Estar figure seamlessly into the live party follower right where she stands.
	if is_instance_valid(est_fig):
		est_fig.queue_free()
	var estar_w := f.add_party_member(MAGE_PATH, "Estar")
	if estar_w:
		estar_w.place(est_pos, 0.0)
	FieldState.set_flag("estar_joined")
	FieldState.steer_unlocked = true
	if not FieldState.flag("won_bandit_camp_boss"):
		_build_f2_mess_blocker()
	await f.announce("*Estar* joined the party!")
	await PartyControlPopup.ask(f)
	f.show_message("Loot the side supply rooms or head north to Floor 1's Save Terminal!", 3.6)


# =============================================================================
# FLOOR 3 — MESS HALL (PATROLS & BIG TABLES TURNED SIDEWAYS FOR COVER)
# =============================================================================
func _build_floor_3(rng: RandomNumberGenerator) -> void:
	_bunker_shell(28.0, 22.0, true, true)
	_stairwell_frame(Vector3(0, 0, -10.5), true, "TO FLOOR 2")
	_stairwell_frame(Vector3(0, 0, 10.5), false, "TO FLOOR 4")
	Props.light(self, Vector3(-4.0, 3.4, 0.0), Color(0.98, 0.84, 0.62), 1.35, 14.0)
	Props.light(self, Vector3(4.5, 3.4, 0.0), Color(0.98, 0.84, 0.62), 1.35, 14.0)
	Props.light(self, Vector3(-11.0, 3.0, 0.0), Color(0.95, 0.82, 0.60), 0.95, 9.5)
	Props.light(self, Vector3(10.6, 3.0, -6.0), Color(0.90, 0.80, 0.62), 0.90, 9.0)

	# --- West Cutaway Kitchen Serving Counter & Walkable Bypass Corridor (X = -13.2..-8.4) ---
	# Entry doorways at Z = +6.4 (gap +5.2..+7.6) and Z = -7.2 (gap -8.4..-6.0, opening cleanly north of the choke!).
	_cutaway_wall(Vector3(-8.2, 1.65, -9.55), Vector3(0.55, 3.3, 2.3), Vector3(1, 0, 0))
	_cutaway_wall(Vector3(-8.2, 1.65, 9.1), Vector3(0.55, 3.3, 3.0), Vector3(1, 0, 0))
	# Serving wall along X = -8.2 (Z = -6.0..+5.0): solid ends blocking sightlines + low 1.08m serving counter
	# in the center (Z = -2.2..+2.2) so Estar can fire Arcane Spark straight through the serving window!
	_cutaway_wall(Vector3(-8.2, 1.65, -4.1), Vector3(0.55, 3.3, 3.8), Vector3(1, 0, 0))
	_cutaway_wall(Vector3(-8.2, 1.65, 3.6), Vector3(0.55, 3.3, 2.8), Vector3(1, 0, 0))
	Props.tbox(self, Vector3(0.95, 1.08, 4.5), Vector3(-8.2, 0.54, 0.0), C_CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(1.12, 0.14, 4.6), Vector3(-8.2, 1.12, 0.0), Props.STEEL_DARK, "metal")
	Props.tbox(self, Vector3(0.65, 0.55, 4.6), Vector3(-8.2, 3.05, 0.0), Props.STEEL_DARK, "metal")
	_solid(Vector3(1.1, 1.12, 4.5), Vector3(-8.2, 0.56, 0.0))
	# Kitchen stove & prep rack tucked against the west wall (leaves clean 2.2m bypass lane).
	Props.tbox(self, Vector3(1.4, 1.15, 2.8), Vector3(-12.8, 0.575, 0.0), Props.STEEL_DARK, "metal")
	Props.tcyl(self, 0.24, 0.26, 2.2, Vector3(-12.9, 2.2, -0.6), Props.RUST, "rust", Vector3.ZERO, 8)
	_solid(Vector3(1.5, 1.5, 3.0), Vector3(-12.8, 0.75, 0.0))

	# --- East Pantry Partition (X = +8.0) sealing off the free eastern sprint lane! ---
	# Two pantry doorways at Z = +5.2 (gap +4.0..+6.4) and Z = -7.2 (gap -8.4..-6.0, north of the choke),
	# with a mid-pantry supply cage at Z = 0.0 so you must thread through the hall or kitchen.
	_cutaway_wall(Vector3(8.0, 1.65, -9.55), Vector3(0.55, 3.3, 2.3), Vector3(-1, 0, 0))
	_cutaway_wall(Vector3(8.0, 1.65, -1.0), Vector3(0.55, 3.3, 10.0), Vector3(-1, 0, 0))
	_cutaway_wall(Vector3(8.0, 1.65, 8.55), Vector3(0.55, 3.3, 4.3), Vector3(-1, 0, 0))
	_wall(Vector3(5.2, 2.6, 1.6), Vector3(10.8, 1.3, 0.0))
	Props.tbox(self, Vector3(1.6, 0.95, 2.2), Vector3(12.2, 0.475, 4.8), WOOD_DARK, "wood", Vector3(0, -6, 0))
	_solid(Vector3(1.8, 1.1, 2.4), Vector3(12.2, 0.55, 4.8))

	# --- North Stairwell Choke Partition (Z = -5.4) leaving a 4.4 m center throat guarded by MessStairGuard! ---
	_cutaway_wall(Vector3(-5.1, 1.65, -5.4), Vector3(5.8, 3.3, 0.55), Vector3(0, 0, 1))
	_cutaway_wall(Vector3(5.0, 1.65, -5.4), Vector3(5.6, 3.3, 0.55), Vector3(0, 0, 1))
	Props.tbox(self, Vector3(4.4, 0.55, 0.68), Vector3(0.0, 3.05, -5.4), Props.STEEL_DARK, "metal")

	# --- Overturned Mess Tables (1.58m tall colliders blocking sight cones cleanly) ---
	for tb: Array in [
		# South cover row (shielding from MessPatrolSouth at Z = +3.4)
		[Vector3(-4.0, 0.0, 5.8), 3.2, 5.0],
		[Vector3(4.0, 0.0, 5.8), 3.2, -4.0],
		# Mid-hall cover row (dividing South & North patrols at Z = +0.2)
		[Vector3(-4.8, 0.0, 0.2), 3.0, -3.0],
		[Vector3(0.0, 0.0, 0.1), 3.2, 3.0],
		[Vector3(4.8, 0.0, 0.2), 3.0, -4.0],
	]:
		_turned_mess_table(tb[0], tb[1], tb[2])

	# --- Floor Sound Traps: scattered metal trays & glass bottles in tempting central gaps ---
	# Running across triggers CLATTER! & pulls nearby guards; hold Shift (Sneak) or flank to stay quiet.
	_sound_trap(Vector3(0.0, 0.0, 5.4), rng)
	_sound_trap(Vector3(-2.4, 0.0, -1.6), rng)
	_sound_trap(Vector3(2.4, 0.0, -1.6), rng)

	# --- Copper Conduit Resonators for Arcane Spark lures ---
	# East & West north-wing conduits draw MessStairGuard cleanly off the stairwell mouth!
	_spark_pipe(Vector3(-5.8, 0.0, -8.4), Vector3(-4.2, 0.0, -7.8), 90.0)
	_spark_pipe(Vector3(5.8, 0.0, -8.4), Vector3(4.2, 0.0, -7.8), -90.0)
	_spark_pipe(Vector3(-6.2, 0.0, 2.0), Vector3(-5.2, 0.0, 2.2), 90.0)


func _turned_mess_table(at: Vector3, length: float, yaw_deg: float) -> void:
	var t := Props.node(self, at, yaw_deg)
	# Thick heavy tabletop standing vertically on its long edge (height 1.48m, thickness 0.22m).
	Props.tbox(t, Vector3(length, 1.48, 0.20), Vector3(0, 0.74, 0), WOOD_DARK.lightened(0.06), "wood", Vector3.ZERO, true)
	Props.tbox(t, Vector3(length + 0.08, 0.14, 0.24), Vector3(0, 1.42, 0), Props.STEEL_DARK, "metal")
	Props.tbox(t, Vector3(length + 0.08, 0.14, 0.24), Vector3(0, 0.08, 0), Props.STEEL_DARK, "metal")
	# Steel table legs jutting horizontally off the back side so it reads unmistakably as a flipped table!
	for lx: float in [-length * 0.38, length * 0.38]:
		for ly: float in [0.24, 1.24]:
			Props.tbox(t, Vector3(0.12, 0.12, 0.82), Vector3(lx, ly, -0.46), Props.RUST_DARK, "rust")
		Props.tbox(t, Vector3(0.10, 1.05, 0.10), Vector3(lx, 0.74, -0.82), Props.STEEL_DARK, "metal")
	# Solid collider tall enough (1.58m) to block both enemy vision cones (Y=0.5) and eye raycasts (Y=1.2).
	_solid(Vector3(length + 0.1, 1.58, 0.52), at + Vector3(0, 0.79, 0), yaw_deg)


# =============================================================================
# FLOOR 4 — DORMITORIES (EMPTY SIDE ROOMS TO BYPASS THE HALLWAY PATROL)
# =============================================================================
func _build_floor_4(rng: RandomNumberGenerator) -> void:
	_bunker_shell(28.0, 22.0, true, true)
	_stairwell_frame(Vector3(0, 0, -10.5), true, "TO FLOOR 3")
	_stairwell_frame(Vector3(0, 0, 10.5), false, "TO FLOOR 5")
	Props.light(self, Vector3(0, 3.2, 0.0), Color(0.92, 0.84, 0.70), 1.25, 13.0)
	Props.light(self, Vector3(-8.2, 3.0, 0.0), Color(0.84, 0.78, 0.68), 0.95, 11.0)
	Props.light(self, Vector3(8.2, 3.0, 0.0), Color(0.84, 0.78, 0.68), 0.95, 11.0)

	# Tightened Main Hallway walls (X = -2.2 and X = +2.2 -> 4.4 m lane swept 100% by DormHallPatrol).
	# Side-room doorways at Z = +5.8 and Z = -5.8 (2.6 m wide each).
	for sx: float in [-2.2, 2.2]:
		var out_v := Vector3(1, 0, 0) if sx < 0.0 else Vector3(-1, 0, 0)
		_cutaway_wall(Vector3(sx, 1.7, -8.8), Vector3(0.55, 3.4, 3.4), out_v)
		_cutaway_wall(Vector3(sx, 1.7, 0.0), Vector3(0.55, 3.4, 9.0), out_v)
		_cutaway_wall(Vector3(sx, 1.7, 8.8), Vector3(0.55, 3.4, 3.4), out_v)
		for dz: float in [-5.8, 5.8]:
			Props.tbox(self, Vector3(0.68, 0.55, 2.8), Vector3(sx, 3.12, dz), Props.STEEL_DARK, "metal")

	# Cutaway dividing walls at Z = 0.0 between South & North side dormitories,
	# with tight 2.6 m connecting doorways at X = ±7.8!
	# West divider (X = -13.6..-2.2, gap at X = -9.1..-6.5):
	_cutaway_wall(Vector3(-11.35, 1.7, 0.0), Vector3(4.5, 3.4, 0.55), Vector3(0, 0, 1))
	_cutaway_wall(Vector3(-4.35, 1.7, 0.0), Vector3(4.3, 3.4, 0.55), Vector3(0, 0, 1))
	Props.tbox(self, Vector3(2.8, 0.55, 0.68), Vector3(-7.8, 3.12, 0.0), Props.STEEL_DARK, "metal")
	# East divider (X = +2.2..+13.6, gap at X = +6.5..+9.1):
	_cutaway_wall(Vector3(4.35, 1.7, 0.0), Vector3(4.3, 3.4, 0.55), Vector3(0, 0, 1))
	_cutaway_wall(Vector3(11.35, 1.7, 0.0), Vector3(4.5, 3.4, 0.55), Vector3(0, 0, 1))
	Props.tbox(self, Vector3(2.8, 0.55, 0.68), Vector3(7.8, 3.12, 0.0), Props.STEEL_DARK, "metal")

	# Rusted bunk beds & tactical cover cubbies creating real stealth hiding alcoves!
	for bx: float in [-11.8, 11.8]:
		var yaw := 90.0 if bx < 0.0 else -90.0
		_bunk_bed(Vector3(bx, 0.0, 5.8), yaw)
		_bunk_bed(Vector3(bx, 0.0, -6.2), yaw)
	# Inner bunk-cover screens shielding doorway peeks from WestDormGuard & DormLookout.
	_bunk_bed(Vector3(-5.2, 0.0, -4.4), 0.0)
	_bunk_bed(Vector3(5.2, 0.0, 3.0), 0.0)
	# Footlockers tucked into room corners.
	for lx: float in [-4.4, 4.4]:
		for lz: float in [-8.9, 8.9]:
			Props.tbox(self, Vector3(1.2, 0.62, 0.72), Vector3(lx, 0.31, lz), Props.STEEL_DARK.lerp(Props.RUST_DARK, 0.35), "metal", Vector3(0, rng.randf_range(-6, 6), 0))
			_solid(Vector3(1.3, 0.7, 0.85), Vector3(lx, 0.35, lz))

	# Copper Conduit Resonators for Arcane Spark lures:
	# West dorm pipe draws WestDormGuard away from the doorway; East pipe pulls DormLookout off the Staff chest!
	_spark_pipe(Vector3(-12.9, 0.0, -3.4), Vector3(-11.4, 0.0, -2.6), 90.0)
	_spark_pipe(Vector3(12.9, 0.0, -1.8), Vector3(11.4, 0.0, -2.2), -90.0)

	# Optional risky detour reward in the North-East dormitory: Estar's Copper-Coiled Staff!
	_chest("bunker_f4_estar_staff", Vector3(9.6, 0.0, -8.6), 0.0, {"item": "copper_coil_staff"})


func _bunk_bed(at: Vector3, yaw_deg: float) -> void:
	var b := Props.node(self, at, yaw_deg)
	for px: float in [-1.05, 1.05]:
		for pz: float in [-0.52, 0.52]:
			Props.tbox(b, Vector3(0.09, 2.05, 0.09), Vector3(px, 1.025, pz), Props.RUST_DARK, "rust")
	for by: float in [0.46, 1.48]:
		Props.tbox(b, Vector3(2.15, 0.12, 1.08), Vector3(0, by, 0), Props.STEEL_DARK, "metal")
		Props.tbox(b, Vector3(1.96, 0.16, 0.94), Vector3(0, by + 0.14, 0), Color(0.58, 0.54, 0.46), "cloth")
	_solid(Vector3(2.3, 2.1, 1.25), at + Vector3(0, 1.05, 0), yaw_deg)


# =============================================================================
# FLOOR 5 — HOLDING CELLS (ESTAR START, SCHOLARS, APPRENTICES & CRACKED WALL)
# =============================================================================
func _build_floor_5(rng: RandomNumberGenerator) -> void:
	_bunker_shell(26.0, 20.0, true, false, 7.5)
	# North-East stairwell up to Floor 4 (X = +7.5, Z = -9.5).
	_stairwell_frame(Vector3(7.5, 0, -9.5), true, "TO FLOOR 4")
	Props.light(self, Vector3(-6.0, 3.0, 5.0), Color(0.88, 0.80, 0.65), 1.15, 11.0)
	Props.light(self, Vector3(2.0, 3.0, 1.0), Color(0.90, 0.82, 0.66), 1.25, 13.0)
	Props.light(self, Vector3(7.5, 3.0, -6.5), Color(0.86, 0.82, 0.72), 1.15, 11.0)

	# --- Three Holding Cells along the South Side (Z = +2.4..+9.4) ---
	# Cell 1 (West — Estar's Cell): X = -8.6..-3.0
	# Cell 2 (Center — Blue-Robed Full Scholars): X = -2.8..+3.0
	# Cell 3 (East — Purple-Robed Apprentices): X = +3.2..+9.2
	# Solid interior concrete dividers between the cells:
	_wall(Vector3(0.45, 3.2, 7.0), Vector3(-2.9, 1.6, 5.9))
	_wall(Vector3(0.45, 3.2, 7.0), Vector3(3.1, 1.6, 5.9))
	_wall(Vector3(0.45, 3.2, 7.0), Vector3(9.3, 1.6, 5.9))

	# Estar's West Cell Wall (X = -8.7) — CRACKED OPEN with a jagged walkable hole at Z = +4.2..+6.0!
	_wall(Vector3(0.55, 3.2, 1.8), Vector3(-8.7, 1.6, 3.3))
	_wall(Vector3(0.55, 3.2, 3.4), Vector3(-8.7, 1.6, 7.7))
	# Jagged concrete lintel & crumbled rubble framing the escape hole so it stands out immediately!
	Props.tbox(self, Vector3(0.62, 0.95, 2.0), Vector3(-8.7, 2.72, 5.1), C_CONCRETE, "concrete", Vector3(6, 0, -4))
	Props.rubble(self, Vector3(-8.7, 0.0, 4.1), 0.75, 4, rng, [C_CONCRETE, Props.RUST_DARK])
	Props.rubble(self, Vector3(-8.7, 0.0, 6.1), 0.75, 4, rng, [C_CONCRETE, Props.RUST_DARK])
	Props.box(self, Vector3(0.06, 0.55, 0.06), Vector3(-8.7, 2.15, 4.5), C_RUST, Vector3(18, 0, 12))
	Props.box(self, Vector3(0.06, 0.45, 0.06), Vector3(-8.7, 2.20, 5.6), C_RUST, Vector3(-16, 0, -10))

	# Iron-barred cell fronts along Z = +2.4 (solid bars across all 3 cells).
	Props.tbox(self, Vector3(18.4, 0.24, 0.30), Vector3(0.3, 3.1, 2.4), Props.STEEL_DARK, "metal")
	for bi in 28:
		var bx := -8.4 + float(bi) * 0.64
		Props.box(self, Vector3(0.08, 3.1, 0.08), Vector3(bx, 1.55, 2.4), Props.STEEL_DARK)
	_solid(Vector3(18.4, 3.2, 0.55), Vector3(0.3, 1.6, 2.4))

	# Wooden benches inside each cell.
	for cx: float in [-5.8, 0.1, 6.2]:
		Props.tbox(self, Vector3(2.4, 0.42, 0.65), Vector3(cx, 0.21, 8.2), WOOD_DARK, "wood")
		_solid(Vector3(2.5, 0.5, 0.8), Vector3(cx, 0.25, 8.2))

	# Captive Academy Scholars (KINGDOM_BLUE) in Cell 2 & Apprentices (PURPLE) in Cell 3.
	_cell_hal = null
	_cell_talia = null
	if not FieldState.flag("bandit_scholars_rescued"):
		_cell_hal = Npc.make(self, {
			"species": "owl", "outfit": "robe", "build": "slim", "height": 1.0, "hat": "none",
			"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
			"fur": Color(0.58, 0.50, 0.40), "light": Color(0.84, 0.80, 0.72),
		}, Vector3(-1.1, 0.0, 5.0), deg_to_rad(180.0))
		_cell_hal.display_name = "Scholar Hal"
		var lin := Npc.make(self, {
			"species": "deer", "outfit": "robe", "build": "slim", "height": 0.96, "hat": "none",
			"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
			"fur": Color(0.68, 0.54, 0.38), "light": Color(0.88, 0.82, 0.74),
		}, Vector3(1.1, 0.0, 5.6), deg_to_rad(165.0))
		lin.display_name = "Scholar Lin"
		_cell_talia = Npc.make(self, {
			"species": "cat", "outfit": "robe", "build": "slim", "height": 0.92, "hat": "none",
			"cloth": C_APPRENTICE_PURPLE, "cloth2": C_APPRENTICE_DARK,
			"fur": Color(0.76, 0.68, 0.58), "light": Color(0.92, 0.88, 0.82),
		}, Vector3(4.9, 0.0, 5.0), deg_to_rad(180.0))
		_cell_talia.display_name = "Apprentice Talia"
		var pip := Npc.make(self, {
			"species": "mouse", "outfit": "robe", "build": "slim", "height": 0.86, "hat": "none",
			"cloth": C_APPRENTICE_PURPLE, "cloth2": C_APPRENTICE_DARK,
			"fur": Color(0.64, 0.58, 0.54), "light": Color(0.86, 0.82, 0.78),
		}, Vector3(7.1, 0.0, 5.8), deg_to_rad(195.0))
		pip.display_name = "Apprentice Pip"

	# --- Tightened Cellblock Corridor (Z = -3.8..+2.4) with 2 Recessed Hiding Alcoves ---
	# Seals the old wide-open north room so CellGuard's cone sweeps the corridor wall-to-wall,
	# while StairSentry blocks the single stairwell throat (X = +5.4..+9.6) until lured by Arcane Spark!
	# North partition wall segments along Z = -4.0 leaving Alcove A (-5.6..-2.6) & Alcove B (+0.6..+3.4):
	_cutaway_wall(Vector3(-9.1, 1.7, -4.0), Vector3(7.0, 3.4, 0.55), Vector3(0, 0, 1))
	_cutaway_wall(Vector3(-1.0, 1.7, -4.0), Vector3(3.2, 3.4, 0.55), Vector3(0, 0, 1))
	_cutaway_wall(Vector3(4.4, 1.7, -4.0), Vector3(2.0, 3.4, 0.55), Vector3(0, 0, 1))
	# Alcove A recessed pocket (X = -5.6..-2.6, Z = -6.8..-4.0)
	_wall(Vector3(3.6, 3.4, 0.55), Vector3(-4.1, 1.7, -6.8))
	_wall(Vector3(0.55, 3.4, 2.8), Vector3(-5.6, 1.7, -5.4))
	_wall(Vector3(0.55, 3.4, 2.8), Vector3(-2.6, 1.7, -5.4))
	# Alcove B recessed pocket (X = +0.6..+3.4, Z = -6.8..-4.0) — hiding spot right before StairSentry!
	_wall(Vector3(3.4, 3.4, 0.55), Vector3(2.0, 1.7, -6.8))
	_wall(Vector3(0.55, 3.4, 2.8), Vector3(0.6, 1.7, -5.4))
	_wall(Vector3(0.55, 3.4, 2.8), Vector3(3.4, 1.7, -5.4))
	# Stairwell foyer west divider (separating Alcove B from Door_f4 approach) & east storage cage:
	_wall(Vector3(0.55, 3.4, 5.6), Vector3(5.3, 1.7, -6.9))
	_wall(Vector3(3.0, 3.2, 5.6), Vector3(11.2, 1.6, -6.9))
	# West entry peek cover stack right outside the cracked cell wall so Estar can watch CellGuard safely.
	Props.tbox(self, Vector3(1.1, 1.50, 1.6), Vector3(-8.8, 0.75, 0.6), WOOD_DARK, "wood", Vector3(0, 6, 0))
	_solid(Vector3(1.25, 1.6, 1.75), Vector3(-8.8, 0.8, 0.6), 6.0)
	# Tutorial Copper Conduit Resonator on the East Corridor Wall (12.1, 0, -0.6):
	# Firing Arcane Spark from the East Alcove mouth pulls StairSentry straight out of the stairwell choke!
	_spark_pipe(Vector3(12.1, 0.0, -0.6), Vector3(10.6, 0.0, -0.8), -90.0)


func _f5_estar_intro(f: FieldScene) -> void:
	var est_fig: Combatant = f.leader.figure if f.leader else null
	f.camera.hold_shot(Vector3(-3.0, 4.6, -1.6), Vector3(-4.5, 1.1, 5.2), 1.0)
	await f.say("Estar", "Did you hear that boom up on the surface?! Half the guards just sprinted up the stairs!", "estar", est_fig, "surprised")
	await f.say("Scholar Hal", "Someone's causing a distraction outside... but we're five floors underground, Estar.", "albert", _cell_hal, "worried")
	await f.say("Apprentice Talia", "And there's still a guard pacing the cellblock corridor!", "merlowe", _cell_talia, "worried")
	f.camera.hold_shot(Vector3(-5.0, 3.2, 1.6), Vector3(-8.7, 1.1, 5.1), 1.4)
	await f.say("Estar", "I've been chipping at this cracked west concrete wall all morning—the gap's finally wide enough for me to squeeze through!", "estar", est_fig, "happy")
	await f.say("Scholar Hal", "Stay out of the patrols' sight cones, apprentice. Don't pick a fight alone—get up to the surface and bring help!", "albert", _cell_hal)
	await f.say("Estar", "Count on me! Hold tight, everyone!", "estar", est_fig)


# =============================================================================
# SHARED BUNKER ARCHITECTURE HELPERS
# =============================================================================
func _bunker_shell(w: float, d: float, north_door: bool, south_door: bool, north_door_x := 0.0) -> void:
	# Weathered concrete perimeter walls (leaving 4.4m stair openings where doors sit).
	var hw := w * 0.5
	var hd := d * 0.5
	# West & East solid bunker walls.
	Props.tbox(self, Vector3(0.7, 3.8, d), Vector3(-hw, 1.9, 0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(0.7, 3.8, d), Vector3(hw, 1.9, 0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	# North wall (split around north_door_x if north_door).
	if north_door:
		var door_l := north_door_x - 2.2
		var door_r := north_door_x + 2.2
		var left_w := door_l - (-hw)
		var right_w := hw - door_r
		if left_w > 0.1:
			Props.tbox(self, Vector3(left_w, 3.8, 0.7), Vector3(-hw + left_w * 0.5, 1.9, -hd), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		if right_w > 0.1:
			Props.tbox(self, Vector3(right_w, 3.8, 0.7), Vector3(door_r + right_w * 0.5, 1.9, -hd), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	else:
		Props.tbox(self, Vector3(w, 3.8, 0.7), Vector3(0, 1.9, -hd), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	# South wall (low cut-away lip so the camera never clips into the south wall!).
	if south_door:
		var seg := (w - 4.4) * 0.5
		Props.tbox(self, Vector3(seg, 1.0, 0.7), Vector3(-hw + seg * 0.5, 0.5, hd), C_CONCRETE_DARK, "concrete")
		Props.tbox(self, Vector3(seg, 1.0, 0.7), Vector3(hw - seg * 0.5, 0.5, hd), C_CONCRETE_DARK, "concrete")
	else:
		Props.tbox(self, Vector3(w, 1.0, 0.7), Vector3(0, 0.5, hd), C_CONCRETE_DARK, "concrete")


func _stairwell_frame(at: Vector3, going_up: bool, _tag: String) -> void:
	var s := Props.node(self, at)
	var out_z := -1.0 if at.z < 0.0 else 1.0  # outward away from the room interior
	# Steel frame fitted cleanly inside the 4.4m wall opening (no post/lintel or wall overlap).
	Props.tbox(s, Vector3(4.36, 0.44, 0.82), Vector3(0, 3.34, 0), Props.STEEL_DARK, "metal")
	for sx: float in [-2.06, 2.06]:
		Props.tbox(s, Vector3(0.28, 3.12, 0.80), Vector3(sx, 1.56, 0), Props.STEEL_DARK, "metal")
	# Concrete stairwell shaft & steps extending outward into the doorway:
	#   going_up   (North, to shallower floor / surface): steps climb away from the room.
	#   going_down (South, to deeper floor toward F5):    steps descend past the floor edge.
	if going_up:
		# 10 steps climbing cleanly out of sight into shadow (no blocking back wall).
		for i in 10:
			var top_y := 0.18 + float(i) * 0.22
			var z_pos := out_z * (0.20 + float(i) * 0.36)
			Props.tbox(s, Vector3(3.80, top_y, 0.36), Vector3(0, top_y * 0.5, z_pos),
					C_CONCRETE.darkened(minf(0.08 * float(i), 0.72)), "concrete")
		# Side stairwell walls framing the ascending flight, open at the top.
		for sx: float in [-2.06, 2.06]:
			Props.tbox(s, Vector3(0.28, 3.56, 3.60), Vector3(sx, 1.78, out_z * 2.15), C_CONCRETE_DARK.darkened(0.18), "concrete")
	else:
		# Flush threshold sill just before the drop, then 7 steps descending cleanly into shadow (open at the bottom).
		Props.tbox(s, Vector3(3.80, 0.04, 0.28), Vector3(0, 0.02, out_z * 0.34), Props.STEEL_DARK.lightened(0.08), "metal")
		for i in 7:
			var top_y := -0.18 - float(i) * 0.20
			var z_pos := out_z * (0.68 + float(i) * 0.36)
			Props.tbox(s, Vector3(3.80, 0.20, 0.36), Vector3(0, top_y - 0.10, z_pos),
					C_CONCRETE.darkened(0.10 + 0.11 * float(i)), "concrete")
		# Deep shadowed lower landing fading into the dark bunker shaft (no blocking wall across the stairs).
		Props.box(s, Vector3(3.80, 0.12, 1.20), Vector3(0, -1.64, out_z * 3.45), Color(0.06, 0.06, 0.08))
		# Low side curbs (matching the south cutaway wall height) framing the open descending shaft.
		for sx: float in [-2.06, 2.06]:
			Props.tbox(s, Vector3(0.28, 2.65, 2.75), Vector3(sx, -0.38, out_z * 1.88), C_CONCRETE_DARK.darkened(0.20), "concrete")
	var lamp_col := C_TEAL if going_up else C_AMBER
	Props.glow(s, Vector3(0.9, 0.14, 0.14), Vector3(0, 3.05, -out_z * 0.44), lamp_col)


func _build_f2_mess_blocker() -> void:
	if _f2_mess_gate != null and is_instance_valid(_f2_mess_gate):
		return
	# Invisible logic blocker only (no physical barricade) so the stairwell stays
	# visually open while preventing backtracking to the Mess Hall/cells before the boss.
	var col := CSGBox3D.new()
	col.name = "MessHallStairLogicBlocker"
	col.size = Vector3(4.4, 2.6, 0.5)
	col.position = Vector3(0.0, 1.3, 9.75)
	col.use_collision = true
	col.visible = false
	add_child(col)
	_f2_mess_gate = col


func _remove_f2_mess_blocker() -> void:
	if _f2_mess_gate == null:
		return
	if is_instance_valid(_f2_mess_gate):
		_f2_mess_gate.queue_free()
	_f2_mess_gate = null


func _trigger_f2_mess_blocker(f: FieldScene) -> void:
	_f2_mess_gate_busy = true
	await f.scene_begin(false)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	await f.say("Estar", "Not back down yet. We need to clear the ravine exit up top first.", "estar", est_fig)
	await f.walk_party_to(Vector3(0.0, 0.0, 7.2), Vector3(0.0, 0.0, -9.0), 2.5, 0.0)
	await f.scene_end()
	_f2_mess_gate_busy = false


func _wall(size: Vector3, at: Vector3) -> void:
	Props.tbox(self, size, at, C_CONCRETE, "concrete", Vector3.ZERO, true)
	_solid(size, at)

func _cutaway_wall(at: Vector3, size: Vector3, out_dir: Vector3,
		col := C_CONCRETE, tex := "concrete") -> MeshInstance3D:
	var m := Props.tbox(self, size, at, col, tex, Vector3.ZERO, true)
	m.add_to_group("wall")
	m.set_meta("out", out_dir)
	_solid(size, at)
	return m


## Wall-mounted copper acoustic conduit: Arcane Spark snaps onto it when aimed
## nearby, ringing loudly and pulling guards right over to `pull_to` for 5.6 s!
func _spark_pipe(at: Vector3, pull_to: Vector3, yaw_deg: float) -> void:
	var n := Props.node(self, at, yaw_deg)
	n.name = "CopperConduitResonator"
	Props.tbox(n, Vector3(0.72, 1.15, 0.16), Vector3(0, 1.25, 0), Props.STEEL_DARK, "metal")
	Props.tcyl(n, 0.11, 0.11, 2.4, Vector3(-0.18, 1.20, 0.12), Color(0.76, 0.44, 0.24), "rust", Vector3.ZERO, 8)
	Props.tcyl(n, 0.09, 0.09, 2.4, Vector3(0.18, 1.20, 0.12), Color(0.72, 0.40, 0.22), "rust", Vector3.ZERO, 8)
	Props.tcyl(n, 0.18, 0.18, 0.14, Vector3(0.0, 1.32, 0.16), C_AMBER.darkened(0.25), "metal", Vector3(90, 0, 0), 8)
	var glow := Props.glow(n, Vector3(0.32, 0.32, 0.16), Vector3(0.0, 1.32, 0.22), Color(0.84, 0.58, 1.0))
	_spark_resonators.append({"pos": at, "pull": pull_to, "glow": glow})


## Floor sound trap (scattered tin mess trays & bottles): running over them
## triggers a loud CLATTER! that draws nearby guards; holding Shift (Sneak) stays silent.
func _sound_trap(at: Vector3, rng: RandomNumberGenerator) -> void:
	var n := Props.node(self, at)
	n.name = "MessSoundTrap"
	for i in 3:
		var off := Vector3(rng.randf_range(-0.48, 0.48), 0.025 + float(i) * 0.008, rng.randf_range(-0.42, 0.42))
		Props.tbox(n, Vector3(0.52, 0.025, 0.36), off, Color(0.62, 0.65, 0.68), "metal", Vector3(0, rng.randf_range(-40, 40), 0))
	for i in 2:
		var boff := Vector3(rng.randf_range(-0.52, 0.52), 0.09, rng.randf_range(-0.46, 0.46))
		Props.tcyl(n, 0.055, 0.06, 0.22, boff, Color(0.45, 0.62, 0.36), "metal", Vector3(84, rng.randf_range(0, 180), 0), 6)
	var ring := Props.glow(n, Vector3(1.55, 0.014, 1.55), Vector3(0, 0.015, 0), Color(0.95, 0.72, 0.32, 0.22))
	_sound_traps.append({"pos": at, "cd": 0.0, "ring": ring})


func _tick_sound_traps(delta: float, leader_pos: Vector3) -> void:
	if _sound_traps.is_empty() or _field == null or _field.leader == null:
		return
	var running := _field.leader.pace > 0.55
	for trap in _sound_traps:
		if float(trap["cd"]) > 0.0:
			trap["cd"] = maxf(float(trap["cd"]) - delta, 0.0)
			continue
		if not running:
			continue
		var world_p: Vector3 = to_global(Vector3(trap["pos"]))
		if Vector2(leader_pos.x - world_p.x, leader_pos.z - world_p.z).length() <= 1.15:
			trap["cd"] = 2.6
			_sound(MineDecor.tone(1260.0, 0.14), -6.0)
			_sound(MineDecor.tone(840.0, 0.18), -8.0)
			var rg: MeshInstance3D = trap.get("ring")
			if rg and is_instance_valid(rg):
				var tw := rg.create_tween()
				tw.tween_property(rg, "scale", Vector3(1.75, 1.0, 1.75), 0.14)
				tw.tween_property(rg, "scale", Vector3.ONE, 0.35)
			var alerted := 0
			for e in _field.enemies:
				if is_instance_valid(e) and e.investigate(world_p, 4.4, 10.5):
					alerted += 1
			_field.show_message("CLATTER! Metal trays alerted a nearby guard!" if alerted > 0 else "CLATTER! Careful — hold Shift to sneak over loose trays.", 2.4)



func _supply_cluster(at: Vector3, rng: RandomNumberGenerator) -> void:
	Props.tbox(self, Vector3(1.4, 1.0, 1.2), at + Vector3(0, 0.5, 0), WOOD_DARK, "wood", Vector3(0, rng.randf_range(-10, 10), 0))
	Props.tbox(self, Vector3(0.9, 0.75, 0.9), at + Vector3(0.1, 1.38, -0.1), WOOD, "wood", Vector3(0, rng.randf_range(-16, 16), 0))
	Props.tcyl(self, 0.36, 0.38, 1.0, at + Vector3(1.45 if at.x < 0.0 else -1.45, 0.5, 0.4), Props.RUST, "rust", Vector3.ZERO, 8, true)
	_solid(Vector3(2.8, 1.6, 1.8), at + Vector3(0.5 if at.x < 0.0 else -0.5, 0.8, 0.1))


func _ambient(f: FieldScene, lines: Array) -> void:
	if f == null:
		return
	var formatted: Array = []
	for entry in lines:
		var speaker := String(entry[0])
		var text := String(entry[1])
		var voice := String(entry[2]) if entry.size() > 2 else ("aurora" if speaker == "Aurora" else "wyr")
		var who: Combatant = f.leader.figure if speaker == "Wyr" and f.leader else null
		formatted.append({"who": who, "speaker": speaker, "line": text, "voice": voice})
	f.chatter.call_deferred(formatted)
