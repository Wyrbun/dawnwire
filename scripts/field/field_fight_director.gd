class_name FieldFightDirector
extends Node
## Runs a fight that started on the field (BattleArena.field_fight), inside
## the battle scene: builds the arena from the room (its floor, its walls
## cut away as on the field, pillars and crates as obstacles), puts everyone
## where they stood, applies how the fight started, lets the party escape
## towards a door, and afterwards shows the Victory (experience, items
## found) or the defeat, then hands back to the field.
##
## How it started:
## - Ambush (hit from behind, unseen): the party starts with 50 AP.
## - Normal: the party starts with 0 AP.
## - Caught (touched): 0 AP, everyone in the party knocked down, the
##   enemies ahead on the timeline, and the party's AP doesn't recharge
##   until they're all back up.
##
## Escaping (when the fight allows it): in the marked zone in front of a
## door, keep steering out through it for ESCAPE_SECONDS; the room resets
## around the party, standing inside that door. Set fights can't be
## escaped.

const AMBUSH_AP := 50.0
const ESCAPE_SECONDS := 2.0
## The escape zone in front of each door: the doorway's width plus this
## much either side, and this deep into the room from the doorway's
## middle. You have to be in it and steering out (within ESCAPE_ANGLE
## degrees of straight out through the door). Shown on the floor.
const ESCAPE_ZONE_MARGIN := 0.6
const ESCAPE_ZONE_DEPTH := 3.2
const ESCAPE_ANGLE := 50.0
const ZONE_COLOR := Color(0.55, 0.75, 0.8, 0.16)
const ZONE_COLOR_ACTIVE := Color(0.6, 0.85, 0.9, 0.34)
const RING_WIDTH := 0.28
const RING_ESCAPE_MARGIN := 0.85
const RING_COLOR := Color(0.55, 0.82, 0.9, 0.38)
const RING_COLOR_ACTIVE := Color(0.7, 0.95, 1.0, 0.78)
const RING_COLOR_LOCKED := Color(0.75, 0.55, 0.35, 0.32)
## Enemies' timeline start when the party was caught (out of 100).
const CAUGHT_ENEMY_START := Vector2(55.0, 70.0)
## The Prologue's fight music (Thiago, 22 Nov): every encounter Battle
## Theme A (cynicmusic, "battle"), the boss Encounter With The Witches
## (Juhani Junkala, "living_armor").
const MUSIC := "battle"
const BOSS_MUSIC := "living_armor"
const FADE_IN := 0.45
## The treasure hunters' fight (Thiago, 22-23 Nov): any damage and they
## give up (HUNTERS_GRACE later, so a combo counts as one). Without a hit,
## they realise the party isn't what attacked them when Wyr steps into
## their lamp's light, within HUNTERS_LAMP metres of it (Thiago, 5 Dec: it
## used to be after 12 s, which looked like the lamp ending it). "Too
## much": a hit of HUNTERS_BIG of their HP or more.
const HUNTERS_LAMP := 2.6
const HUNTERS_GRACE := 0.7
const HUNTERS_BIG := 0.3

var battle: BattleArena
var fight: FieldFight
var room: FieldRoom
## Seconds of steering towards the current exit, and which one.
var escape_time := 0.0
var escape_exit := -1
var _escape_dir := Vector3.BACK
var _ring: MeshInstance3D = null
var escaped := false
var _stall_ap := false
var _first_frame := true
var _ui: Control
var _escape_bar: ProgressBar
var _escape_label: Label
var _fade: ColorRect
var _panel: FieldResultPanel = null
var _finished := false
var _rng := RandomNumberGenerator.new()
## The hunters' fight: seconds of the timeline running, when the first hit
## landed (-1: none yet), and each one's HP at the start.
var hunters_time := 0.0
var _first_hit_at := -1.0
var _start_hp: Array = []
var _wyr_parries := 0


## Called by the battle instead of loading a Boss Rush round.
func _arena_center() -> Vector3:
	if fight and fight.circular:
		return fight.circle_center
	return Vector3(fight.area.get_center().x, fight.platform_y if fight else 0.0, fight.area.get_center().y)


func build(b: BattleArena, f: FieldFight) -> void:
	battle = b
	fight = f
	name = "FieldFight"
	var center := _arena_center()
	var encounter := Encounter.new()
	encounter.title = "Battle"
	for m in f.party:
		encounter.party.append(load(m["scene"]))
	for e in f.enemies:
		encounter.enemies.append(load(e["scene"]))
	battle.encounter = encounter
	# The arena: the fight's part of the room's floor, centred on the
	# battle's origin (the room moves by -center).
	var arena := Arena.new()
	arena.name = "Arena"
	if f.circular:
		arena.shape = Arena.Shape.CIRCLE
		arena.size = Vector2(f.circle_radius * 2.0, f.circle_radius * 2.0)
	else:
		arena.shape = Arena.Shape.RECTANGLE
		arena.size = f.area.size
		if f.platform_lethal:
			arena.lethal_sides = Arena.SIDE_NORTH | Arena.SIDE_EAST | Arena.SIDE_SOUTH | Arena.SIDE_WEST
	arena.setting = "none"
	for o in f.obstacles:
		var rock := ArenaObstacle.new()
		rock.kind = ArenaObstacle.Kind.ROCK
		rock.radius = float(o[1])
		rock.position = Vector3(o[0]) - center
		rock.position.y = 0.0
		arena.add_child(rock)
	battle.arena = arena
	battle.add_child(arena)
	arena.hide_floor = true
	for rock in arena.obstacles():
		rock.visible = false  # the room's own pillar or crate shows instead
	room = (load(f.room_path) as PackedScene).instantiate() as FieldRoom
	room.position = -center
	var enemies_node := room.get_node_or_null("Enemies")
	if enemies_node:
		room.remove_child(enemies_node)
		enemies_node.free()  # the fighters stand in for them
	battle.add_child(room)
	# Thrown bodies (ragdolls) hit the room's walls, pillars and crates, not
	# just their own floor: put the room's solid shapes on their layer too.
	for node in room.find_children("*", "CSGShape3D", true, false):
		var csg := node as CSGShape3D
		if csg.use_collision:
			csg.collision_layer |= Ragdoll.LAYER
	for node in room.find_children("*", "StaticBody3D", true, false):
		var sb := node as StaticBody3D
		sb.collision_layer |= Ragdoll.LAYER
	var env: Environment = battle.get_node("WorldEnvironment").environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = room.background
	env.ambient_light_color = room.ambient
	env.ambient_light_energy = room.ambient_energy
	var sun := battle.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_energy = room.sun_energy
	# Everyone where they stood (on the flat floor, inside the area).
	battle.party = battle._spawn(encounter.party, battle.get_node("Party"), false)
	battle.enemies = battle._spawn(encounter.enemies, battle.get_node("Enemies"), true)
	for i in battle.party.size():
		_place(battle.party[i], f.party[i], center)
		# Their own looks and names (Albert and Merlowe fight as the Mage and
		# the Cleric).
		var look: Dictionary = f.party[i].get("look", {})
		if not look.is_empty():
			Npc.restyle(battle.party[i], look)
		var who := String(f.party[i].get("name", ""))
		if who != "":
			battle.party[i].display_name = who
			var label := battle.party[i].get_node_or_null("NameLabel") as Label3D
			if label:
				label.text = who
	for i in battle.enemies.size():
		var e: Combatant = battle.enemies[i]
		var data: Dictionary = f.enemies[i]
		_place(e, data, center)
		e.set_meta("field_name", data["name"])
		if data.has("display"):
			e.display_name = String(data["display"])
			var label := e.get_node_or_null("NameLabel") as Label3D
			if label:
				label.text = e.display_name
		if data.get("always_miss", false):
			e.set_meta("always_miss", true)
		if data.has("keep_away"):
			e.set_meta("keep_away", float(data["keep_away"]))
		if data.get("cannot_fall", false):
			e.cannot_fall = true
		if data.get("one_skill", false) and e.skills.size() > 1:
			e.skills = e.skills.slice(0, 1)
		if data.get("boss_flag", false):
			e.boss = true
		if data.has("hp_mult"):
			e.max_hp = roundi(float(e.max_hp) * float(data["hp_mult"]))
			e.hp = e.max_hp
		if data.has("scale"):
			var sc := float(data["scale"])
			e.scale = Vector3(sc, sc, sc)
	battle.add_child(self)
	_build_zones(center)
	Sfx.duck(false)
	Sfx.music(BOSS_MUSIC if fight.boss else MUSIC)


func _place(c: Combatant, data: Dictionary, center: Vector3) -> void:
	var p: Vector3 = Vector3(data["pos"]) - center
	c.global_position = p
	c.rotation = Vector3(0.0, float(data["facing"]), 0.0)
	battle.arena.keep_inside(c, c.body_radius)


static func _has_music(track: String) -> bool:
	for ext in ["ogg", "mp3", "wav"]:
		if ResourceLoader.exists("res://audio/music/%s.%s" % [track, ext]):
			return true
	return false


## After the battle's own set-up: HP, the pouch, AP, the camera.
func after_ready() -> void:
	for i in battle.party.size():
		# The party's level (max HP) and each one's AP per turn.
		var member: Combatant = battle.party[i]
		member.max_hp = FieldState.max_hp(member, i)
		# (Strength, Magic, Defence...; the leader's with the Skill Paths)
		PartyStats.apply(member, PartyLevels.now(), FieldState.stats_of(i, member.class_id))
		if member.class_id == "knight":
			member.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
		if SkillPaths.has_paths(member.class_id):
			SkillPaths.equip(member, FieldState.skills_of(i, member.class_id))
		Equipment.equip_passives(member, FieldState.equipped_of(i, member.class_id))
		FieldScene.apply_member_weapon(member, i)
		member.hp = member.max_hp
		if not member.climbs():
			member.combo_limit = FieldState.ap_per_turn(i, member)
		var start_focus := 0
		if member.focus_max > 0 and SkillPaths.has(member, "sparking_conduit"):
			start_focus += 1
		if member.focus_max > 0 and Equipment.has_passive(member, "focus_keeper"):
			start_focus += 1
		if start_focus > 0:
			member.set_focus(mini(start_focus, member.focus_max))
		if Equipment.has_passive(member, "ward_weave"):
			member.add_shield(ceili(member.max_hp * 0.12), member)
		if Equipment.has_passive(member, "swift_opener"):
			member.timeline_pos = maxf(member.timeline_pos, BattleArena.TIMELINE_LENGTH * 0.15)
		var hp := int(fight.party[i].get("hp", -1))
		if hp >= 0:
			member.hp = clampi(hp, 1, member.max_hp)
	battle.pouch = fight.pouch.duplicate()
	battle.ap = AMBUSH_AP if fight.how == FieldFight.AMBUSH else 0.0
	battle.set_meta("is_ambush", fight.how == FieldFight.AMBUSH)
	battle._cam_yaw = fight.camera_yaw
	battle._cam_pitch = clampf(fight.camera_pitch, battle.camera_min_pitch, battle.camera_max_pitch)
	match fight.how:
		FieldFight.AMBUSH:
			battle._intro_message = "Ambush!  The party starts with %d AP." % int(AMBUSH_AP)
		FieldFight.CAUGHT:
			battle._intro_message = "Caught!  The party is knocked down."
			_stall_ap = true  # from the first frame
			for e in battle.enemies:
				e.timeline_pos = randf_range(CAUGHT_ENEMY_START.x, CAUGHT_ENEMY_START.y)
			for m in battle.party:
				m.timeline_pos = 0.0
		_:
			battle._intro_message = ""
	if fight.can_escape:
		if fight.platform_escape:
			battle._intro_message += ("\n" if battle._intro_message != "" else "") + "To escape, run against the platform edge to jump down."
		elif fight.circular:
			battle._intro_message += ("\n" if battle._intro_message != "" else "") + "To escape, push against the boundary ring."
		elif not fight.exits.is_empty():
			battle._intro_message += ("\n" if battle._intro_message != "" else "") + "To escape, walk out through a door (its marked area)."
	battle._intro_left = 4.0 if battle._intro_message != "" else 0.0
	if not fight.aurora:
		# Before Aurora: a plain Command Bar with only Wyr's turn on it.
		battle.timeline_bar.simple = true
		battle.timeline_bar.only = battle.party[0]
	for e in battle.enemies:
		_start_hp.append(e.hp)
	if not battle.party.is_empty() and battle.party[0].class_id == "knight":
		# Apply Wyr's current story gear (broken shield, helmet off, Aurora arm) in every field battle.
		FieldScene.wyr_gear.call_deferred(battle.party[0])
	if fight.kind == "haywire":
		_haywire_setup()
	if fight.kind == "tahba_duel":
		_tahba_setup()
	if battle.playtest:
		battle.playtest.mode = "Prologue (%s)" % fight.how
	_build_ui()


func _build_ui() -> void:
	_ui = Control.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle.get_node("UI").add_child(_ui)
	_escape_label = Label.new()
	_escape_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_escape_label.position.y += 140.0
	_escape_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_escape_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_escape_label.add_theme_font_size_override("font_size", 22)
	_escape_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_escape_label.add_theme_constant_override("outline_size", 6)
	_escape_label.text = "Escaping..."
	_escape_label.visible = false
	_ui.add_child(_escape_label)
	_escape_bar = ProgressBar.new()
	_escape_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_escape_bar.custom_minimum_size = Vector2(260, 14)
	_escape_bar.position += Vector2(-130, 175)
	_escape_bar.show_percentage = false
	_escape_bar.max_value = ESCAPE_SECONDS
	_escape_bar.visible = false
	_ui.add_child(_escape_bar)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_fade = ColorRect.new()
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0, 0, 0, 1)
	layer.add_child(_fade)
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 0.0, FADE_IN)


func _process(delta: float) -> void:
	if room and battle.camera:
		var who: Vector3 = battle.controlled.global_position if battle.controlled else Vector3.INF
		room.cut_away(battle.camera.global_position, who, delta)
	if not fight.aurora:
		_hide_areas()
	if fight.kind == "hunters":
		_tick_hunters(delta)
	if fight.kind == "haywire":
		_tick_haywire(delta)
	if fight.kind == "tahba_duel":
		_tick_tahba(delta)
	if room != null and not _tahba_event_busy and not haywire_turning and fight.kind != "tahba_duel":
		_sync_battle_elevation(delta)
		_conform_attack_ranges()
	if _first_frame:
		_first_frame = false
		if fight.how == FieldFight.CAUGHT:
			var catcher: Combatant = battle.enemies[fight.catcher] if fight.catcher >= 0 and fight.catcher < battle.enemies.size() else null
			for m in battle.party:
				battle._knock_down(m, catcher)
	if _stall_ap:
		var any_down := false
		for m in battle.party:
			if m.has_meta("knocked"):
				any_down = true
		_stall_ap = any_down
	if escape_time > 0.0 and not _is_heading_out():
		escape_time = maxf(escape_time - delta * 2.0, 0.0)
	_escape_bar.visible = escape_time > 0.0 and not escaped
	_escape_label.visible = _escape_bar.visible
	_escape_bar.value = escape_time
	if _ring:
		var ring_col := Color(0.95, 0.18, 0.16, 0.78) if fight.platform_lethal else (RING_COLOR_LOCKED if not fight.can_escape else (RING_COLOR_ACTIVE if escape_time > 0.0 else RING_COLOR))
		(_ring.material_override as StandardMaterial3D).albedo_color = ring_col
	for i in _zones.size():
		var lit := escape_time > 0.0 and i == escape_exit
		(_zones[i].material_override as StandardMaterial3D).albedo_color = ZONE_COLOR_ACTIVE if lit else ZONE_COLOR
	if fight.platform_escape:
		_escape_label.text = "Escaping (jump down)..."
	elif fight.circular:
		_escape_label.text = "Escaping..."
	elif escape_exit >= 0 and escape_exit < fight.exits.size():
		_escape_label.text = "Escaping %s..." % String(fight.exits[escape_exit].get("label", "through the door"))


var _heading := false


func _is_heading_out() -> bool:
	return _heading


## Before Aurora nobody sees the enemies' areas on the ground: every area
## and marker an enemy puts down stays hidden.
func _hide_areas() -> void:
	for e in battle.enemies:
		if e.attack_range:
			e.attack_range.visible = false
		for a in e.extra_areas:
			if is_instance_valid(a):
				a.visible = false
		for t in e.get_meta("telegraphs", []):
			if is_instance_valid(t):
				t.visible = false


## With Aurora: the enemies' areas on the ground again (hidden before her).
func _show_areas() -> void:
	for e in battle.enemies:
		if e.attack_range and not e.is_down:
			e.attack_range.visible = true
		for a in e.extra_areas:
			if is_instance_valid(a):
				a.visible = true
		for t in e.get_meta("telegraphs", []):
			if is_instance_valid(t):
				t.visible = true


## Albert and Merlowe told to hold back (they only wait).
func allies_hold() -> bool:
	return fight.allies_hold


## The treasure hunters' fight: ends on the first hit (after a moment), or
## when Wyr steps into the hunters' lamplight. No
## Victory screen: straight back to the field, where they talk.
func _tick_hunters(delta: float) -> void:
	if _finished or fight.hunters_result != "" or _start_hp.is_empty():
		return
	var running := battle.active == null or battle.active.team == Combatant.Team.ENEMY
	if running:
		hunters_time += delta
	var lost := 0
	var most := 0.0
	for i in battle.enemies.size():
		var e: Combatant = battle.enemies[i]
		var l: int = int(_start_hp[i]) - e.hp
		lost += l
		most = maxf(most, float(l) / maxf(float(e.max_hp), 1.0))
	if lost > 0 and _first_hit_at < 0.0:
		_first_hit_at = hunters_time
		_hunters_grace = 0.0
	if _first_hit_at >= 0.0:
		_hunters_grace += delta
		if _hunters_grace >= HUNTERS_GRACE:
			_end_hunters("big" if most >= HUNTERS_BIG else "small")
	elif in_lamplight():
		_end_hunters("none")


## Wyr (whoever the party's first is) in the hunters' lamplight.
func in_lamplight() -> bool:
	var dec := battle.find_child("Decor", true, false)
	if dec == null or not dec.has_method("hunters_lamp") or battle.party.is_empty():
		return false
	var lamp: Vector3 = dec.call("hunters_lamp")
	var at: Vector3 = battle.party[0].global_position
	return Vector2(at.x - lamp.x, at.z - lamp.z).length() <= HUNTERS_LAMP


var _hunters_grace := 0.0


## They realise mid-fight that the party isn't "it" (Thiago, 23 Nov): the
## fight stops, they say so (as dialogue, in the fight), then back to the
## field.
const HUNTERS_LINES := {
	"none": [["Vessa", "...Hold on. In the light... you're not it.", "vessa"], ["Gritt", "Not it? No... it'd never walk into a lamp like that. It'd have had us by now.", "gritt"]],
	"small": [["Gritt", "Ow! Alright, alright, we give up!", "gritt"], ["Vessa", "Gritt. Look at them. That thing never held back like that.", "vessa"]],
	"big": [["Gritt", "Hey! We were giving up! Was that really necessary?", "gritt"], ["Vessa", "...They're not it, Gritt. Just jumpy, like us.", "vessa"]],
}
## (Tests) The lines said in the fight.
var hunters_said: Array = []
var hunters_ui: CutsceneUI = null


func _end_hunters(result: String) -> void:
	fight.hunters_result = result
	fight.outcome = "victory"
	_finished = true
	battle.tutorial_pause = true  # everything stops where it is
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	hunters_ui = CutsceneUI.new()
	hunters_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hunters_ui)
	hunters_ui.fade = 0.0
	hunters_ui.skippable = false
	var who := {}
	for e in battle.enemies:
		who[e.display_name] = e
	await get_tree().create_timer(0.6).timeout
	for line in HUNTERS_LINES.get(result, HUNTERS_LINES["none"]):
		hunters_said.append(line[1])
		var c: Combatant = who.get(line[0])
		if c:
			hunters_ui.camera = battle.camera
			hunters_ui.anchor = c
		await hunters_ui.say(line[1], line[2], line[0])
	hunters_ui.clear()
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.5)
	await tween.finished
	_finished = false
	_finish_and_return()


## The party may not switch to the soldiers yet.
## Whether a mid-fight cutscene or post-fight sequence is playing (no pause menu).
func in_cutscene() -> bool:
	return haywire_turning or _tahba_event_busy or _finished or vision != null or hunters_ui != null or lost_ui != null


func steering_locked() -> bool:
	return fight.lock_steering


## False while a caught party is still getting up.
func ap_regen_allowed() -> bool:
	return not _stall_ap


## From the battle's free roam: the steered fighter heading for a door.
func tick_escape(input: Vector2, delta: float) -> void:
	_heading = false
	if escaped or not fight.can_escape or battle._game_over:
		return
	if not fight.circular and fight.exits.is_empty():
		return
	var who := battle.controlled
	if who == null or who.is_down or who.has_meta("knocked") or input.length() < 0.3:
		return
	var dir := battle._camera_relative(input)
	dir.y = 0.0
	if dir.length() < 0.01:
		return
	dir = dir.normalized()
	if fight.circular:
		var flat := Vector3(who.global_position.x, 0.0, who.global_position.z)
		var rim := fight.circle_radius - who.body_radius
		if flat.length() >= maxf(rim - RING_ESCAPE_MARGIN, 0.5) and flat.length() > 0.01:
			var out := flat.normalized()
			if dir.dot(out) >= cos(deg_to_rad(ESCAPE_ANGLE)):
				_heading = true
				_escape_dir = out
				escape_time += delta
				if escape_time >= ESCAPE_SECONDS:
					_escape()
		return
	if fight.platform_escape:
		var hx := fight.area.size.x * 0.5 - who.body_radius
		var hz := fight.area.size.y * 0.5 - who.body_radius
		var px := who.global_position.x
		var pz := who.global_position.z
		var out := Vector3.ZERO
		if px >= hx - RING_ESCAPE_MARGIN and dir.x > 0.35:
			out = Vector3.RIGHT
		elif px <= -hx + RING_ESCAPE_MARGIN and dir.x < -0.35:
			out = Vector3.LEFT
		elif pz >= hz - RING_ESCAPE_MARGIN and dir.z > 0.35:
			out = Vector3.BACK
		elif pz <= -hz + RING_ESCAPE_MARGIN and dir.z < -0.35:
			out = Vector3.FORWARD
		if out != Vector3.ZERO and dir.dot(out) >= cos(deg_to_rad(ESCAPE_ANGLE)):
			_heading = true
			_escape_dir = out
			escape_time += delta
			if escape_time >= ESCAPE_SECONDS:
				_escape()
		return
	var center := _arena_center()
	var at := who.global_position + center  # room coordinates
	var best := -1
	for i in fight.exits.size():
		if in_zone(i, at) and dir.dot(-_inward(i)) >= cos(deg_to_rad(ESCAPE_ANGLE)):
			best = i
			break
	if best < 0:
		return
	_heading = true
	if best != escape_exit:
		escape_exit = best
		escape_time = 0.0
	escape_time += delta
	if escape_time >= ESCAPE_SECONDS:
		_escape()


func _inward(i: int) -> Vector3:
	return Vector3(fight.exits[i].get("inward", Vector3.FORWARD))


func _along(i: int) -> Vector3:
	var inward := _inward(i)
	return Vector3(-inward.z, 0.0, inward.x)


## Whether a point (room coordinates) is in exit i's escape zone.
func in_zone(i: int, point: Vector3) -> bool:
	var rel: Vector3 = point - Vector3(fight.exits[i]["pos"])
	rel.y = 0.0
	var depth := rel.dot(_inward(i))
	var side := absf(rel.dot(_along(i)))
	var half := float(fight.exits[i].get("width", 2.4)) * 0.5 + ESCAPE_ZONE_MARGIN
	return depth >= -1.0 and depth <= ESCAPE_ZONE_DEPTH and side <= half


## The zones on the floor (lit up while escaping through them).
var _zones: Array[MeshInstance3D] = []


func _build_zones(center: Vector3) -> void:
	if fight.circular:
		_build_ring()
		return
	if fight.platform_escape:
		_build_rect_border()
		return
	if fight.platform_lethal:
		_populate_lethal_safe_spans(center)
		_build_rect_border()
		# Lethal decks escape through room doors and lowered bridges: fall through to draw the zones.
	if not fight.can_escape:
		return
	for i in fight.exits.size():
		var w := float(fight.exits[i].get("width", 2.4)) + ESCAPE_ZONE_MARGIN * 2.0
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(w, ESCAPE_ZONE_DEPTH)
		var zone := MeshInstance3D.new()
		zone.mesh = mesh
		zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = ZONE_COLOR
		zone.material_override = mat
		var inward := _inward(i)
		var mid: Vector3 = Vector3(fight.exits[i]["pos"]) + inward * (ESCAPE_ZONE_DEPTH * 0.5) - center
		mid.y = 0.052
		zone.position = mid
		zone.rotation.y = atan2(inward.x, inward.z)
		battle.add_child(zone)
		_zones.append(zone)


func _build_ring() -> void:
	var r := fight.circle_radius
	var r_in := maxf(r - RING_WIDTH, 0.5)
	var segs := 64
	var verts := PackedVector3Array()
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var y := Vector3(0.0, 0.056, 0.0)
		verts.append_array([d0 * r_in + y, d0 * r + y, d1 * r + y,
				d0 * r_in + y, d1 * r + y, d1 * r_in + y])
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ring = MeshInstance3D.new()
	_ring.name = "OpenArenaRing"
	_ring.mesh = mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = RING_COLOR if fight.can_escape else RING_COLOR_LOCKED
	_ring.material_override = mat
	battle.add_child(_ring)


func _populate_lethal_safe_spans(center: Vector3) -> void:
	if battle == null or battle.arena == null:
		return
	battle.arena.safe_spans.clear()
	if not fight.can_escape:
		return
	var hx := fight.area.size.x * 0.5
	var hz := fight.area.size.y * 0.5
	for i in fight.exits.size():
		var ex: Dictionary = fight.exits[i]
		var loc := Vector3(ex["pos"]) - center
		var half_w := (float(ex.get("width", 2.4)) + ESCAPE_ZONE_MARGIN * 2.0) * 0.5
		var dn := absf(loc.z - (-hz))
		var ds := absf(loc.z - hz)
		var dw := absf(loc.x - (-hx))
		var de := absf(loc.x - hx)
		var best := minf(minf(dn, ds), minf(dw, de))
		if best > 2.2:
			continue
		if best == dn:
			battle.arena.safe_spans.append({"side": Arena.SIDE_NORTH, "min": clampf(loc.x - half_w, -hx, hx), "max": clampf(loc.x + half_w, -hx, hx)})
		elif best == ds:
			battle.arena.safe_spans.append({"side": Arena.SIDE_SOUTH, "min": clampf(loc.x - half_w, -hx, hx), "max": clampf(loc.x + half_w, -hx, hx)})
		elif best == dw:
			battle.arena.safe_spans.append({"side": Arena.SIDE_WEST, "min": clampf(loc.z - half_w, -hz, hz), "max": clampf(loc.z + half_w, -hz, hz)})
		else:
			battle.arena.safe_spans.append({"side": Arena.SIDE_EAST, "min": clampf(loc.z - half_w, -hz, hz), "max": clampf(loc.z + half_w, -hz, hz)})


func _subtract_safe_spans(side: int, lo: float, hi: float) -> Array[Vector2]:
	var segs: Array[Vector2] = [Vector2(lo, hi)]
	if battle == null or battle.arena == null:
		return segs
	for sp in battle.arena.safe_spans:
		if int(sp.get("side", 0)) != side:
			continue
		var g0 := float(sp.get("min", 0.0))
		var g1 := float(sp.get("max", 0.0))
		var next_segs: Array[Vector2] = []
		for seg in segs:
			if g1 <= seg.x or g0 >= seg.y:
				next_segs.append(seg)
			else:
				if g0 > seg.x + 0.05:
					next_segs.append(Vector2(seg.x, g0))
				if g1 < seg.y - 0.05:
					next_segs.append(Vector2(g1, seg.y))
		segs = next_segs
	return segs


func _build_rect_border() -> void:
	var hx := fight.area.size.x * 0.5
	var hz := fight.area.size.y * 0.5
	var w := RING_WIDTH
	var y := 0.056
	var verts := PackedVector3Array()
	# Four edge ribbons hugging the rectangular platform perimeter, breaking cleanly at escape-zone safe spans.
	var strips: Array = []
	for seg in _subtract_safe_spans(Arena.SIDE_NORTH, -hx, hx):
		strips.append([Vector3(seg.x, y, -hz), Vector3(seg.y, y, -hz), Vector3(seg.y, y, -hz + w), Vector3(seg.x, y, -hz + w)])
	for seg in _subtract_safe_spans(Arena.SIDE_SOUTH, -hx, hx):
		strips.append([Vector3(seg.x, y, hz - w), Vector3(seg.y, y, hz - w), Vector3(seg.y, y, hz), Vector3(seg.x, y, hz)])
	for seg in _subtract_safe_spans(Arena.SIDE_WEST, -hz + w, hz - w):
		strips.append([Vector3(-hx, y, seg.x), Vector3(-hx + w, y, seg.x), Vector3(-hx + w, y, seg.y), Vector3(-hx, y, seg.y)])
	for seg in _subtract_safe_spans(Arena.SIDE_EAST, -hz + w, hz - w):
		strips.append([Vector3(hx - w, y, seg.x), Vector3(hx, y, seg.x), Vector3(hx, y, seg.y), Vector3(hx - w, y, seg.y)])
	for s: Array in strips:
		verts.append_array([s[0], s[1], s[2], s[0], s[2], s[3]])
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ring = MeshInstance3D.new()
	_ring.name = "PlatformArenaBorder"
	_ring.mesh = mesh
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.95, 0.18, 0.16, 0.78) if fight.platform_lethal else (RING_COLOR if fight.can_escape else RING_COLOR_LOCKED)
	_ring.material_override = mat
	battle.add_child(_ring)


func _escape() -> void:
	escaped = true
	Sfx.play("teleport")
	fight.outcome = "escaped"
	fight.exit_index = escape_exit
	if fight.circular:
		var out := _escape_dir if _escape_dir.length() > 0.01 else Vector3.BACK
		fight.escape_pos = _arena_center() + out * (fight.circle_radius + 1.2)
		fight.escape_facing = atan2(-out.x, -out.z)
		fight.has_escape_pos = true
	elif fight.platform_escape:
		var out := _escape_dir if _escape_dir.length() > 0.01 else Vector3.BACK
		var c := _arena_center()
		var safe := _find_safe_platform_drop(out, c)
		if bool(safe.get("ok", false)):
			var chosen_dir: Vector3 = safe["dir"]
			fight.escape_pos = Vector3(safe["pos"])
			fight.escape_facing = atan2(-chosen_dir.x, -chosen_dir.z)
			fight.has_escape_pos = true
		else:
			# No safe lower floor on any side: keep the party on the deck where they stood.
			var lead: Combatant = battle.party[0]
			var stay := lead.global_position + c
			stay.y = c.y
			fight.escape_pos = stay
			fight.escape_facing = lead.rotation.y
			fight.has_escape_pos = true
	_finish_and_return()


## Raycasts down from well above each candidate side of a non-lethal battle deck
## (preferred direction first, then the other 3 cardinal sides) to find an open
## street/lower floor in room space, rejecting voids, pits (room Y < -0.6), and
## spots inside solid CSGBox3D blocks (e.g. dead-space rubble lockdowns).
func _find_safe_platform_drop(preferred: Vector3, center: Vector3) -> Dictionary:
	var world := battle.get_world_3d() if battle != null and battle.is_inside_tree() else null
	if world == null:
		return {"ok": false}
	return FieldFightDirector.find_safe_platform_drop_in_space(world.direct_space_state, fight.area, center, preferred, true, room)


## True if standing at `floor_pt` (in `room_node`'s world space) would place a
## character inside any solid CSGBox3D collider at 0.3, 0.9, or 1.5 m up.
static func is_spot_inside_solid(room_node: Node3D, floor_pt: Vector3) -> bool:
	if room_node == null or not is_instance_valid(room_node):
		return false
	var boxes := room_node.find_children("*", "CSGBox3D", true, false)
	for node in boxes:
		var box := node as CSGBox3D
		if box == null or not box.use_collision or box.get_parent() is CSGShape3D:
			continue
		var half := box.size * 0.5
		for dy: float in [0.3, 0.9, 1.5]:
			var lp := box.to_local(Vector3(floor_pt.x, floor_pt.y + dy, floor_pt.z))
			if absf(lp.x) < half.x + 0.15 and absf(lp.y) < half.y and absf(lp.z) < half.z + 0.15:
				return true
	return false


static func find_safe_platform_drop_in_space(space: PhysicsDirectSpaceState3D, area: Rect2, center: Vector3, preferred: Vector3, in_battle_space := true, room_node: Node3D = null) -> Dictionary:
	if space == null:
		return {"ok": false}
	var dirs: Array[Vector3] = []
	var pref := Vector3(preferred.x, 0.0, preferred.z)
	if pref.length() > 0.01:
		dirs.append(pref.normalized())
	for d in [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT]:
		var dup := false
		for ex in dirs:
			if ex.dot(d) > 0.95:
				dup = true
				break
		if not dup:
			dirs.append(d)
	for d in dirs:
		var reach := (area.size.x * 0.5 if absf(d.x) > 0.5 else area.size.y * 0.5) + 1.6
		var rx := center.x + d.x * reach
		var rz := center.z + d.z * reach
		var qx := (d.x * reach) if in_battle_space else rx
		var qz := (d.z * reach) if in_battle_space else rz
		# Start well above any surrounding lockdown block (3.8–4.4 m) so the first
		# hit is only accepted when it's an open lower floor, not the top of a block.
		var top_y := 6.0 if in_battle_space else (center.y + 6.0)
		var bot_y := (-center.y - 1.0) if in_battle_space else -1.0
		var q := PhysicsRayQueryParameters3D.create(Vector3(qx, top_y, qz), Vector3(qx, bot_y, qz))
		q.collision_mask = 1
		q.hit_from_inside = false
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var nrm := Vector3(hit["normal"])
		if nrm.y < 0.64:
			continue
		var hit_y := float(Vector3(hit["position"]).y)
		var room_y := (hit_y + center.y) if in_battle_space else hit_y
		if room_y < -0.6 or room_y > center.y - 0.5:
			continue
		if room_node != null and is_spot_inside_solid(room_node, Vector3(qx, hit_y, qz)):
			continue
		return {"ok": true, "pos": Vector3(rx, room_y, rz), "dir": d}
	return {"ok": false}


## The battle's end wait is over: the Victory or the defeat panel.
func show_result() -> void:
	if _finished or _panel != null:
		return
	var won := battle._won()
	if not won and fight.defeat == "retry" and (fight.kind != "haywire" or haywire_part == 2):
		_lost_retry()
		return
	fight.outcome = "victory" if won else "defeat"
	if won:
		_rng.randomize()
		for e in battle.enemies:
			fight.experience += FieldRewards.experience(e.display_name)
			fight.drops.append_array(FieldRewards.roll_drops(e.display_name, _rng))
	_panel = FieldResultPanel.new()
	_panel.won = won
	_panel.experience = fight.experience
	_panel.total_experience = FieldState.experience + fight.experience
	_panel.level_before = PartyLevels.level(FieldState.experience)
	_panel.level_after = PartyLevels.level(FieldState.experience + fight.experience)
	# What went up, for each member (Thiago, 5 Dec).
	for m in battle.party:
		var g := PartyStats.gains(m.class_id, _panel.level_before, _panel.level_after)
		if not g.is_empty():
			_panel.gains.append([m.display_name, g])
	_panel.drops = fight.drops
	_panel.respawn_note = "Back to the last save point." if FieldState.respawn_room != "" else ""
	battle.get_node("UI").add_child(_panel)
	_panel.closed.connect(_finish_and_return)
	if won:
		Sfx.stop_music()
		Sfx.play("victory")
	else:
		Sfx.stop_music()
		Sfx.play("defeat")


## Writes how it went into the fight and goes back to the field.
func _finish_and_return() -> void:
	if _finished:
		return
	_finished = true
	var center := _arena_center()
	fight.party_hp = []
	for m in battle.party:
		fight.party_hp.append(m.hp)
	fight.pouch = battle.pouch.duplicate()
	fight.beaten = []
	for e in battle.enemies:
		if e.is_down or e.hp <= 0:
			fight.beaten.append(String(e.get_meta("field_name", e.name)))
	fight.party_pos = []
	for m in battle.party:
		var p: Vector3 = m.global_position + center
		p.y = center.y
		fight.party_pos.append(p)
	var lead: Combatant = battle.party[0]
	fight.leader_pos = lead.global_position + center
	fight.leader_pos.y = center.y
	fight.leader_facing = lead.rotation.y
	fight.wyr_parries = _wyr_parries
	FieldState.returning = fight
	BattleArena.field_fight = null
	battle.get_tree().paused = false
	battle.get_tree().change_scene_to_file.call_deferred(FieldScene.SCENE)


# --- The Haywire Automaton (the Prologue's last fight) -----------------------
## First part (before Aurora): Wyr's mind shaken by the fall. The HUD
## glitches, the Command Bar is gone, Wyr gets no turns (can't attack), can't
## guard (no shield), moves very slowly and loses HP every second; the
## machine only uses Crush. At a tenth of Wyr's HP: it throws Wyr near the
## wall, Wyr's hand lands on an old panel, and Aurora speaks to them
## (AuroraVision). Second part: everything back, Aurora on Wyr's arm, a
## short, fair fight. (Thiago, 23 Nov.)

const HAYWIRE_SLOW := 0.3
const HAYWIRE_DRAIN := 0.015  # of max HP per second
const HAYWIRE_FLOOR := 0.1
const CRUSH := "Crush"

var haywire_part := 0  # 1: before Aurora, 2: with her
var haywire_turning := false
var _drain := 0.0
var _speed := 0.0
var _skills: Array = []
var _glitch: CanvasLayer = null
var _glitch_t := 0.0
var vision: AuroraVision = null


func _haywire_setup() -> void:
	var wyr: Combatant = battle.party[0]
	FieldScene.wyr_gear.call_deferred(wyr)  # (the broken gear, the helmet off)
	var boss: Combatant = battle.enemies[0]
	_skills = boss.skills.duplicate()
	_speed = wyr.move_speed
	if fight.aurora:
		_part_two(false)
		return
	haywire_part = 1
	battle.timeline_bar.visible = false
	wyr.move_speed = _speed * HAYWIRE_SLOW
	wyr.hp_floor = maxi(int(ceil(wyr.max_hp * HAYWIRE_FLOOR)), 1)
	boss.skills = _skills.filter(func(k): return k.skill_name == CRUSH)
	boss.cannot_fall = true
	Sfx.stop_music()  # (silence; the boss music comes in with Aurora)
	_glitch_on()


## No shield (before Aurora): no Parry, no Defend.
func no_guard() -> bool:
	return haywire_part == 1


## Aurora's plates fan out as Wyr guards, folding back after.
func guard_flash() -> void:
	if haywire_part != 2 or battle.party.is_empty():
		return
	var wyr: Combatant = battle.party[0]
	WyrGear.fan(wyr, true)
	get_tree().create_timer(0.6).timeout.connect(func():
		if is_instance_valid(wyr):
			WyrGear.fan(wyr, false))


func _tick_haywire(delta: float) -> void:
	if haywire_part != 1 or haywire_turning or battle.party.is_empty():
		_tick_glitch(delta)
		return
	_tick_glitch(delta)
	var wyr: Combatant = battle.party[0]
	wyr.timeline_pos = 0.0  # no turns: Wyr can't attack
	_tick_hurt(wyr, delta)
	if battle.tutorial_pause or battle._game_over:
		return
	if battle.active == null and battle._strike == null:
		_drain += wyr.max_hp * HAYWIRE_DRAIN * delta
		if _drain >= 1.0:
			var lose := int(_drain)
			_drain -= lose
			wyr.hp = maxi(wyr.hp - lose, wyr.hp_floor)
	if wyr.hp <= wyr.hp_floor and battle.active == null and battle._strike == null:
		_the_turn()


## The grab: the machine turns on Wyr and lurches in; the claw closes and
## lifts them off their feet; a shake; then it swings round and throws them
## to `to` (by a wall), where they hit it.
func _grab_and_throw(wyr: Combatant, boss: Combatant, to: Vector3) -> void:
	var at := wyr.global_position
	# Close in on it (Thiago, 24 Nov): a camera of its own, low and to the
	# side, following Wyr; no warnings over it.
	for label in [battle.warning_label, battle.turn_label]:
		if label:
			label.visible = false
	var cam := Camera3D.new()
	cam.name = "GrabCamera"
	cam.fov = 50.0
	battle.add_child(cam)
	var line := at - boss.global_position
	line.y = 0.0
	var across := Vector3(-line.z, 0, line.x).normalized() if line.length() > 0.01 else Vector3.RIGHT
	if across.z < 0.0:
		across = -across  # (from the open, south side)
	# (Off to Wyr's side, a little back from the machine: it looms at the
	# edge of the frame without hiding Wyr.)
	var base := at + line.normalized() * 1.0 if line.length() > 0.01 else at
	cam.global_position = base + across * GRAB_CAM.x + Vector3(0, GRAB_CAM.y, 0)
	cam.look_at(Vector3(at.x, 1.2, at.z))
	cam.make_current()
	var follow := func(_d: float):
		if is_instance_valid(cam) and is_instance_valid(wyr):
			var want := wyr.global_position + Vector3(0, 0.8, 0)
			var look := -cam.global_basis.z
			var now := cam.global_position + look * cam.global_position.distance_to(want)
			cam.look_at(now.lerp(want, 0.12))
			# (and drifts after Wyr, so the throw stays in frame)
			var keep := want + across * GRAB_CAM.x * 0.9 + Vector3(0, GRAB_CAM.y - 0.6, 0)
			cam.global_position = cam.global_position.lerp(keep, 0.04)
	_grab_follow = func(): follow.call(0.0)
	get_tree().process_frame.connect(_grab_follow)
	_grab_cam = cam
	var flat := at - boss.global_position
	flat.y = 0.0
	var dir := flat.normalized() if flat.length() > 0.01 else Vector3(0, 0, 1)
	var yaw := atan2(-dir.x, -dir.z)
	# Turn and lurch in, to arm's reach.
	var reach := boss.body_radius + GRAB_REACH
	var close := Vector3(at.x, boss.global_position.y, at.z) - dir * reach
	var lurch := create_tween().set_parallel()
	lurch.tween_method(func(y: float): boss.basis = Basis(Vector3.UP, y), boss_yaw(boss), boss_yaw(boss) + wrapf(yaw - boss_yaw(boss), -PI, PI), 0.35)
	if flat.length() > reach:
		lurch.tween_property(boss, "global_position", close, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if boss.anim:
		boss.anim.play("attack")
	await lurch.finished
	# Its claw shoots out, opens round Wyr and closes (Thiago, 24 Nov).
	var claw := _make_claw(boss)
	var chest := at + Vector3(0, 1.0, 0)
	claw.look_at(chest)
	var length := claw.global_position.distance_to(chest)
	var reach_node: Node3D = claw.get_node("Reach")
	var hand: Node3D = claw.get_node("Hand")
	var out_t := create_tween().set_parallel()
	out_t.tween_property(reach_node, "scale:z", length, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	out_t.tween_property(hand, "position:z", -length, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await out_t.finished
	Sfx.play("hit_heavy", -3.0, 0.8)
	_claw_fingers(claw, CLAW_SHUT, 0.12)
	if wyr.anim:
		wyr.anim.play("hit_heavy")
		# Pinned in its grip: arms pressed in, elbows bent; legs dangling,
		# knees loose (CLAW_KEYS: all let go after the throw).
		wyr.anim.extra["ArmL"] = Vector3(-20, 0, 25)
		wyr.anim.extra["ForearmL"] = Vector3(-45, 0, 0)
		wyr.anim.extra["ArmR"] = Vector3(-20, 0, -25)
		wyr.anim.extra["ForearmR"] = Vector3(-45, 0, 0)
		wyr.anim.extra["LegL"] = Vector3(15, 0, 0)
		wyr.anim.extra["ShinL"] = Vector3(28, 0, 0)
		wyr.anim.extra["LegR"] = Vector3(-10, 0, 0)
		wyr.anim.extra["ShinR"] = Vector3(18, 0, 0)
		wyr.anim.extra["Head"] = Vector3(-10, 0, 0)
	await get_tree().create_timer(0.12).timeout
	# Held in the claw from here: Wyr goes where the hand goes.
	_grab_hold = func():
		if is_instance_valid(wyr) and is_instance_valid(hand):
			wyr.global_position = hand.global_position - Vector3(0, 1.0, 0)
	get_tree().process_frame.connect(_grab_hold)
	# Lifted: the arm swings up, pulling in a little.
	var up := create_tween().set_parallel()
	up.tween_property(claw, "rotation:x", claw.rotation.x + CLAW_LIFT, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(reach_node, "scale:z", length * 0.85, 0.35)
	up.tween_property(hand, "position:z", -length * 0.85, 0.35)
	await up.finished
	# Shaken.
	var shake := create_tween()
	var rest := claw.rotation
	for k in 6:
		shake.tween_property(claw, "rotation", rest + Vector3(randf_range(-0.06, 0.06), randf_range(-0.08, 0.08), randf_range(-0.05, 0.05)), 0.08)
	shake.tween_property(claw, "rotation", rest, 0.08)
	await shake.finished
	# Wound back, then thrown: the machine swings round toward the wall
	# (the claw and Wyr with it), and lets go.
	var swing_to := atan2(-(to - boss.global_position).x, -(to - boss.global_position).z)
	var wind := create_tween()
	wind.tween_method(func(y: float): boss.basis = Basis(Vector3.UP, y), boss_yaw(boss), boss_yaw(boss) - wrapf(swing_to - boss_yaw(boss), -PI, PI) * 0.25, 0.25)
	await wind.finished
	Sfx.play("swing", 0.0, 0.7)
	var turn := create_tween()
	turn.tween_method(func(y: float): boss.basis = Basis(Vector3.UP, y), boss_yaw(boss), boss_yaw(boss) + wrapf(swing_to - boss_yaw(boss), -PI, PI), 0.3)
	await get_tree().create_timer(0.1).timeout
	if _grab_hold.is_valid() and get_tree().process_frame.is_connected(_grab_hold):
		get_tree().process_frame.disconnect(_grab_hold)
	_grab_hold = Callable()
	_claw_fingers(claw, CLAW_OPEN, 0.1)
	var from := wyr.global_position
	var hit := Vector3(to.x, 0.0, to.z)
	var swing := create_tween()
	swing.tween_method(func(k: float):
		if is_instance_valid(wyr):
			var p := from.lerp(hit + Vector3(0, 0.9, 0), k)
			p.y += sin(k * PI) * 0.7
			wyr.global_position = p, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# The arm draws back in.
	var back := create_tween().set_parallel()
	back.tween_property(reach_node, "scale:z", 0.05, 0.5).set_delay(0.2)
	back.tween_property(hand, "position:z", -0.05, 0.5).set_delay(0.2)
	back.finished.connect(claw.queue_free)
	await swing.finished
	# Against the wall, and down.
	Sfx.play("hit_blunt")
	Sfx.play("land_thrown")
	if wyr.anim:
		for part in CLAW_KEYS:
			wyr.anim.extra.erase(part)
	var drop := create_tween()
	drop.tween_property(wyr, "global_position", hit, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await drop.finished
	await get_tree().create_timer(0.6).timeout
	_end_grab_cam()


var _grab_cam: Camera3D = null
var _grab_follow := Callable()
var _grab_hold := Callable()


func _exit_tree() -> void:
	_end_grab_cam()


func _end_grab_cam() -> void:
	if _grab_follow.is_valid() and get_tree().process_frame.is_connected(_grab_follow):
		get_tree().process_frame.disconnect(_grab_follow)
	_grab_follow = Callable()
	if _grab_hold.is_valid() and get_tree().process_frame.is_connected(_grab_hold):
		get_tree().process_frame.disconnect(_grab_hold)
	_grab_hold = Callable()
	if is_instance_valid(_grab_cam):
		battle.camera.make_current()
		_grab_cam.queue_free()
	_grab_cam = null


static func boss_yaw(c: Node3D) -> float:
	var f := -c.global_basis.z
	return atan2(-f.x, -f.z)


## The machine's grabbing arm: from its shoulder, a long arm (scaled out
## to reach) and a three-fingered claw at the end.
func _make_claw(boss: Combatant) -> Node3D:
	var claw := Node3D.new()
	claw.name = "GrabClaw"
	boss.add_child(claw)
	claw.position = Vector3(0.55, CLAW_Y, -boss.body_radius * 0.6)
	var reach_node := Node3D.new()
	reach_node.name = "Reach"
	reach_node.scale = Vector3(1, 1, 0.05)
	claw.add_child(reach_node)
	Props.box(reach_node, Vector3(0.3, 0.3, 1.0), Vector3(0, 0, -0.5), Color(0.36, 0.34, 0.31))
	var hand := Node3D.new()
	hand.name = "Hand"
	claw.add_child(hand)
	Props.box(hand, Vector3(0.5, 0.42, 0.32), Vector3.ZERO, Color(0.3, 0.28, 0.26))
	for k in 3:
		var finger := Node3D.new()
		finger.name = "Finger%d" % k
		finger.rotation.z = TAU * k / 3.0
		hand.add_child(finger)
		var bend := Node3D.new()
		bend.name = "Bend"
		bend.position = Vector3(0, 0.2, -0.12)
		bend.rotation.x = deg_to_rad(CLAW_OPEN)
		finger.add_child(bend)
		Props.box(bend, Vector3(0.1, 0.1, 0.55), Vector3(0, 0, -0.27), Color(0.62, 0.5, 0.2))
	return claw


func _claw_fingers(claw: Node3D, degrees: float, seconds: float) -> void:
	if not is_instance_valid(claw):
		return
	var t := create_tween().set_parallel()
	for k in 3:
		var bend := claw.get_node_or_null("Hand/Finger%d/Bend" % k)
		if bend:
			t.tween_property(bend, "rotation:x", deg_to_rad(degrees), seconds)


## The claw: its shoulder's height, the fingers open and shut (degrees),
## and how far it swings up lifting Wyr (radians).
const CLAW_Y := 2.2
const CLAW_OPEN := 40.0
const CLAW_SHUT := -18.0
const CLAW_LIFT := 0.45


## The grab's camera: how far out to the side and how high.
const GRAB_CAM := Vector2(4.6, 1.5)
## How far beyond its body the claw reaches.
const GRAB_REACH := 1.1


## Grabbed and thrown at the wall; a hand on an old panel; Aurora.
func _the_turn() -> void:
	haywire_turning = true
	battle.tutorial_pause = true
	var wyr: Combatant = battle.party[0]
	var boss: Combatant = battle.enemies[0]
	# The last hit is a grab (Thiago, 23 Nov: Wyr used to snap across to
	# the wall): the machine lurches over, its claw closes on Wyr and lifts
	# them, shakes them, and hurls them against the nearer side wall (east
	# or west: the camera looks north, so the south wall is cut away).
	if wyr.has_meta("knocked") or wyr.get_node_or_null("Limp"):
		# (Up off the floor first, if a Crush had them down.)
		wyr.remove_meta("knocked")
		wyr.unlimp()
		await get_tree().create_timer(0.15).timeout
	var half: Vector2 = fight.area.size / 2.0
	var side := 1.0 if wyr.global_position.x >= 0.0 else -1.0
	var to := Vector3(side * (half.x - 0.9), 0.0, clampf(wyr.global_position.z, -half.y + 2.0, half.y - 2.0))
	await _grab_and_throw(wyr, boss, to)
	battle._knock_down(wyr, null)
	# Down and staying down until Aurora's space and after (Thiago, 6 Dec:
	# Wyr got up, then lay down again for the vision); the helmet scene
	# stands them up.
	wyr.set_meta("knocked", KEPT_DOWN)
	# The old panel on the wall by Wyr's hand wakes: a soft blue light.
	var panel := Props.box(battle, Vector3(0.06, 0.55, 0.7), Vector3(side * (half.x - 0.12), 0.55, to.z), Color(0.2, 0.22, 0.24))
	var screen := Props.box(panel, Vector3(0.02, 0.3, 0.45), Vector3(-side * 0.03, 0.05, 0), Color(0.08, 0.1, 0.12))
	var light := OmniLight3D.new()
	light.light_color = AuroraVision.LIGHT
	light.light_energy = 0.0
	light.omni_range = 3.0
	panel.add_child(light)
	light.position = Vector3(-side * 0.4, 0, 0)
	await get_tree().create_timer(1.2).timeout
	var glow := create_tween()
	glow.tween_property(light, "light_energy", 2.0, 0.8)
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = AuroraVision.LIGHT.darkened(0.2)
	screen.material_override = lit
	await glow.finished
	# Into the dark, Wyr still down (Thiago, 5 Dec: no flash over the
	# screen; the light comes in Aurora's space itself).
	var dark := create_tween()
	_fade.color = Color(0, 0, 0, 0.0)
	dark.tween_property(_fade, "color:a", 1.0, 0.9)
	await dark.finished
	# Aurora's space.
	_glitch_off()
	var hidden := []
	for n in battle.get_children():
		if n is CanvasLayer and n.name != "RetroScreen" and n.visible:
			hidden.append(n)
			n.visible = false
	Sfx.music("aurora")  # (ethereal; Thiago, 23 Nov)
	vision = AuroraVision.new()
	battle.add_child(vision)
	_fade.color = Color(0, 0, 0, 1)
	var out := create_tween()
	out.tween_property(_fade, "color:a", 0.0, 0.8)
	await vision.play()
	var back := create_tween()
	_fade.color = Color(0, 0, 0, 0.0)
	back.tween_property(_fade, "color:a", 1.0, 0.5)
	await back.finished
	vision.queue_free()
	vision = null
	panel.queue_free()
	# Back by the wall, Aurora on their arm: the helmet off, the sword out
	# (Thiago, 30 Nov: right before the fight proper, silent), then
	# everything back and the boss music.
	await _helmet_scene(wyr, boss)
	for n in hidden:
		n.visible = true
	battle.camera.make_current()
	for label in [battle.warning_label, battle.turn_label]:
		if label:
			label.visible = true
	_part_two(true)
	var clear := create_tween()
	clear.tween_property(_fade, "color:a", 0.0, 0.9)
	await clear.finished
	_fade.color = Color(0, 0, 0, 0)
	haywire_turning = false
	battle.tutorial_pause = false


## After Aurora's vision, before the second part (Thiago, 30 Nov): Wyr's
## back on their feet by the wall, turned to the machine, Aurora's bracer on
## the arm and the eyes blue; up out of the white on their face, the
## cracked helmet comes off and is tossed away, the sword drawn (HelmetOff).
## Silent. A camera of its own; the caller hands back to the fight's.
## The second part: enraged below this share of its HP.
const HAYWIRE_ENRAGE := 0.5
## Seconds "knocked" that never run out in time: Wyr held down after the
## throw until the helmet scene stands them up.
const KEPT_DOWN := 9999.0
func _helmet_scene(wyr: Combatant, boss: Combatant) -> void:
	if wyr.has_meta("knocked"):
		wyr.remove_meta("knocked")
	_was_knocked = false  # (stood up here: no struggling up again after)
	wyr.unlimp()
	if wyr.anim:
		for key in HURT_KEYS + CLAW_KEYS:
			wyr.anim.extra.erase(key)
		wyr.anim.snap_extra()
	# The sword away before the scene opens (Thiago, 6 Dec: it was still in
	# hand as the shot came up).
	Actor.sheathe(wyr)
	var to_boss := boss.global_position - wyr.global_position
	to_boss.y = 0.0
	if to_boss.length() > 0.01:
		wyr.rotation.y = atan2(-to_boss.x, -to_boss.z)
	WyrGear.aurora_arm(wyr)
	if FieldState.flag("helmet_off"):
		return  # (already off: nothing to show)
	var cam := Camera3D.new()
	cam.name = "HelmetCamera"
	cam.fov = 50.0
	battle.add_child(cam)
	var shot := HelmetOff.face_shot(wyr)
	cam.look_at_from_position(shot[0], shot[1])
	cam.make_current()
	# (No ring at their feet; names only show while choosing a target.)
	wyr.in_cutscene = true
	wyr.update_reach_ring(false, false)
	var up := create_tween()
	up.tween_property(_fade, "color:a", 0.0, 0.9)
	await up.finished
	_fade.color = Color(0, 0, 0, 0)
	# Tossed to Wyr's right, a little ahead, kept off the walls.
	var land := HelmetOff.toss_spot(wyr)
	var half: Vector2 = fight.area.size / 2.0 - Vector2(0.5, 0.5)
	land.x = clampf(land.x, -half.x, half.x)
	land.z = clampf(land.z, -half.y, half.y)
	await HelmetOff.play(wyr, land, battle)
	# Then the camera turns round from Wyr to the machine, which rears up
	# into an attack, roaring; the fight's on (Thiago, 30 Nov).
	await _turn_to_boss(cam, wyr, boss)
	await get_tree().create_timer(0.3).timeout
	wyr.in_cutscene = false
	cam.queue_free()


## The camera, where it is, turns round (a pan, over a second) from Wyr's
## face to the machine, the boss music coming in as it turns; a step back
## and up as it goes so the machine fits; then it rears into an attack pose
## with a roar, held a moment.
func _turn_to_boss(cam: Camera3D, wyr: Combatant, boss: Combatant) -> void:
	if not (is_instance_valid(cam) and is_instance_valid(boss)):
		return
	var from_look := -cam.global_basis.z
	var to_boss := boss.global_position + Vector3(0, BOSS_LOOK_H, 0) - cam.global_position
	var yaw0 := atan2(-from_look.x, -from_look.z)
	var yaw1 := atan2(-to_boss.x, -to_boss.z)
	var pitch0 := asin(clampf(from_look.normalized().y, -1.0, 1.0))
	var pitch1 := asin(clampf(to_boss.normalized().y, -1.0, 1.0))
	# (Turning the way that keeps Wyr's side of the frame: the shorter way.)
	var turn := wrapf(yaw1 - yaw0, -PI, PI)
	var start := cam.global_position
	var flat := Vector3(to_boss.x, 0, to_boss.z).normalized()
	var end := start - flat * 0.6 + Vector3(0, 0.5, 0)
	Sfx.music(BOSS_MUSIC)  # (as the camera turns to it: Thiago, 30 Nov)
	var pan := create_tween()
	pan.tween_method(func(k: float):
		if not is_instance_valid(cam):
			return
		var yaw := yaw0 + turn * k
		var pitch := lerpf(pitch0, pitch1, k)
		var dir := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
		var pos := start.lerp(end, k)
		cam.look_at_from_position(pos, pos + dir), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await pan.finished
	# Facing Wyr, it rears up and swings back into an attack, roaring.
	var to_wyr := wyr.global_position - boss.global_position
	to_wyr.y = 0.0
	if to_wyr.length() > 0.01:
		boss.basis = Basis(Vector3.UP, atan2(-to_wyr.x, -to_wyr.z))
	if boss.anim:
		boss.anim.play_sequence(BOSS_REAR)
	for tone in [[55.0, 0.9, -2.0], [83.0, 0.7, -8.0]]:
		var p := AudioStreamPlayer.new()
		p.stream = MineDecor.tone(tone[0], tone[1])
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
		p.volume_db = float(tone[2]) + linear_to_db(maxf(percent, 0.01) / 100.0)
		battle.add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	await get_tree().create_timer(float(BOSS_REAR["impact"])).timeout
	Sfx.play("hit_heavy", -3.0, 0.7)  # (down into the crouch)
	await get_tree().create_timer(0.9).timeout


## How high on the machine the turned camera looks (m).
const BOSS_LOOK_H := 1.8
## The machine squaring up: rearing back with its arms flung up and wide,
## then dropping forward into a crouch, arms out to strike, held.
const BOSS_REAR := {"len": 2.0, "impact": 0.8, "keys": [
	[0.45, {"ArmR": Vector3(-150, 0, 35), "ArmL": Vector3(-150, 0, -35), "lean": Vector3(-9, 0, 0), "Head": Vector3(-18, 0, 0),
			"step": Vector3(0, 0.12, 0.1), "LegL": Vector3(-8, 0, 0), "LegR": Vector3(6, 0, 0)}],
	[0.8, {"ArmR": Vector3(-70, 0, 18), "ArmL": Vector3(-70, 0, -18), "lean": Vector3(13, 0, 0), "Head": Vector3(10, 0, 0),
			"step": Vector3(0, -0.16, -0.3), "LegL": Vector3(-26, 0, 0), "LegR": Vector3(16, 0, 0)}],
	[1.6, {"ArmR": Vector3(-68, 0, 18), "ArmL": Vector3(-68, 0, -18), "lean": Vector3(12, 0, 0), "Head": Vector3(8, 0, 0),
			"step": Vector3(0, -0.15, -0.3), "LegL": Vector3(-25, 0, 0), "LegR": Vector3(15, 0, 0)}],
]}


## With Aurora: everything back (the full Command Bar, the areas on the
## ground, Wyr's turns, guarding), Wyr's HP full and their eyes blue; the
## machine's own moves (no more Crush).
func _part_two(from_turn: bool) -> void:
	haywire_part = 2
	FieldState.set_flag("aurora")
	fight.aurora = true
	_show_areas()  # (hidden before Aurora: back for good)
	var wyr: Combatant = battle.party[0]
	wyr.hp_floor = 0
	wyr.move_speed = _speed
	_struggle = 0.0
	if wyr.anim:
		for key in HURT_KEYS:
			wyr.anim.extra.erase(key)
	wyr.hp = wyr.max_hp
	if wyr.has_meta("knocked"):
		wyr.remove_meta("knocked")
	WyrGear.aurora_arm.call_deferred(wyr)
	battle.timeline_bar.visible = true
	battle.timeline_bar.simple = false
	battle.timeline_bar.only = null
	var boss: Combatant = battle.enemies[0]
	var moves := _skills.filter(func(k): return k.skill_name != CRUSH)
	if not moves.is_empty():
		boss.skills = moves
	boss.cannot_fall = false
	boss.hp = boss.max_hp
	# Enraged below half its HP in this part (Thiago, 6 Dec): quicker
	# wind-ups, and moves back to back.
	boss.enrage_below = HAYWIRE_ENRAGE
	if from_turn:
		Sfx.music(BOSS_MUSIC)
	if from_turn:
		wyr.timeline_pos = 40.0  # Wyr's turn comes first
		boss.timeline_pos = 0.0
		battle._intro_message = "Aurora is with you."
		battle._intro_left = 3.0


## Wyr's shaken mind: the HUD jitters and flickers, faint scan lines.
func _glitch_on() -> void:
	_glitch = CanvasLayer.new()
	_glitch.layer = 15
	add_child(_glitch)
	var lines := ColorRect.new()
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float t;
void fragment() {
	float band = step(0.5, fract(SCREEN_UV.y * 140.0));
	float roll = smoothstep(0.0, 0.04, abs(fract(SCREEN_UV.y - t * 0.15) - 0.5) - 0.46);
	COLOR = vec4(0.05, 0.08, 0.1, band * 0.07 + (1.0 - roll) * 0.05);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	lines.material = mat
	_glitch.add_child(lines)
	# And the sound of it: a drone and static under the fight, a burst of
	# static when the HUD jolts (Thiago, 23 Nov).
	glitch_sound = _glitch_player(Ambience.glitch_loop(), GLITCH_DB)
	glitch_sound.play()
	_burst_sound = _glitch_player(Ambience.static_burst(), GLITCH_DB + 2.0)


## The glitch's sounds (tests): the drone and static under it.
var glitch_sound: AudioStreamPlayer = null
var _burst_sound: AudioStreamPlayer = null
const GLITCH_DB := -14.0


func _glitch_player(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	p.volume_db = db + linear_to_db(maxf(percent, 0.01) / 100.0)
	_glitch.add_child(p)
	return p


func _glitch_off() -> void:
	if _glitch:
		_glitch.queue_free()
		_glitch = null
	glitch_sound = null
	_burst_sound = null
	var ui := battle.get_node_or_null("UI") as CanvasLayer
	if ui:
		ui.offset = Vector2.ZERO
		ui.visible = true


func _tick_glitch(delta: float) -> void:
	if _glitch == null:
		return
	_glitch_t += delta
	var lines := _glitch.get_child(0) as ColorRect
	(lines.material as ShaderMaterial).set_shader_parameter("t", _glitch_t)
	var ui := battle.get_node_or_null("UI") as CanvasLayer
	if ui == null:
		return
	# Now and then a jolt sideways, a frame or two blanked out.
	var r := _rng.randf()
	if r < 0.04:
		ui.offset = Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-3, 3))
		if _burst_sound and not _burst_sound.playing:
			_burst_sound.pitch_scale = _rng.randf_range(0.8, 1.3)
			_burst_sound.play()
	elif r < 0.10:
		ui.offset = Vector2.ZERO
	ui.visible = r > 0.015 or haywire_turning


## A lost fight that isn't the end ("retry"): the screen goes black, the
## fight's defeat lines are said, and the same fight starts over (no defeat
## panel, no trip back to the field; the pouch as it was). The Haywire
## Automaton (with Aurora): "..." / "No." / "This is a mistake." / "Try
## again.", and it starts again from the end of the cutscene.
## (Tests) The lines said.
var lost_lines: Array = []
var lost_ui: CutsceneUI = null


func _lost_retry() -> void:
	_finished = true
	Sfx.stop_music()
	_fade.color = Color(0, 0, 0, 0)
	var dark := create_tween()
	dark.tween_property(_fade, "color:a", 1.0, 1.2)
	await dark.finished
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	lost_ui = CutsceneUI.new()
	lost_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(lost_ui)
	lost_ui.fade = 0.0
	lost_ui.bars = 1.0
	lost_ui.skippable = false
	await get_tree().create_timer(1.0).timeout
	for line in fight.defeat_lines:
		lost_lines.append(line)
		await lost_ui.say(String(line), fight.defeat_voice, "")
		await get_tree().create_timer(0.4).timeout
	lost_ui.clear()
	await get_tree().create_timer(0.6).timeout
	fight.outcome = ""
	BattleArena.field_fight = fight
	get_tree().change_scene_to_file("res://scenes/battle/battle_arena.tscn")


# --- Wyr, hurt (the first part; Thiago, 23 Nov) ---
## A limp: the right leg stiff and dragged, the body dipping each time it
## takes the weight, Wyr slowing on it; the broken left arm hanging. Knocked
## down, Wyr struggles back up: on one knee, swaying, a push up that sags,
## then up; no moving meanwhile.
const HURT_KEYS := ["step", "LegR", "LegL", "ArmL", "ArmR"]
## Wyr's pose held in the claw (_grab_and_throw).
const CLAW_KEYS := ["ArmL", "ForearmL", "ArmR", "ForearmR", "LegL", "ShinL", "LegR", "ShinR", "Head"]
const STRUGGLE := 2.4
var _struggle := 0.0
var _was_knocked := false


func _tick_hurt(wyr: Combatant, delta: float) -> void:
	if wyr.anim == null or wyr.is_down:
		return
	var ex: Dictionary = wyr.anim.extra
	var knocked := wyr.has_meta("knocked")
	if _was_knocked and not knocked:
		_struggle = STRUGGLE
	_was_knocked = knocked
	if knocked:
		for key in HURT_KEYS:
			ex.erase(key)
		return
	if _struggle > 0.0:
		_struggle -= delta
		var done := 1.0 - _struggle / STRUGGLE  # 0..1
		wyr.move_speed = 0.0
		var sway := sin(done * 18.0) * 0.03
		# On one knee, then a push up that sags back, then up.
		var low := 1.0
		if done > 0.45:
			low = 1.0 - smoothstep(0.45, 0.62, done) * 0.6
		if done > 0.62:
			low = 0.4 + smoothstep(0.62, 0.72, done) * 0.35  # it sags
		if done > 0.75:
			low = 0.75 * (1.0 - smoothstep(0.75, 1.0, done))
		ex["step"] = Vector3(sway, -0.26 * low, 0)
		ex["LegL"] = Vector3(-42, 0, -4) * low
		ex["LegR"] = Vector3(58, 0, 4) * low
		ex["ArmL"] = Vector3(10, 0, 10)
		ex["ArmR"] = Vector3(-30, 0, -10) * low + Vector3(0, 0, -18) * (1.0 - low)
		if _struggle <= 0.0:
			for key in HURT_KEYS:
				ex.erase(key)
		return
	# The limp.
	var phase: float = wyr.anim._walk_phase
	var walking: float = wyr.anim._walk
	var load := maxf(sin(phase), 0.0)  # the bad leg taking the weight
	wyr.move_speed = _speed * HAYWIRE_SLOW * (0.35 + 0.65 * (1.0 - load))
	ex["step"] = Vector3(0.02 * load, -0.07 * load, 0) * walking
	ex["LegR"] = Vector3(-10, 0, 6) * walking
	ex["ArmL"] = Vector3(10, 0, 10)  # the broken arm hanging
	ex["ArmR"] = Vector3(-14, 0, -12) * walking


# =============================================================================
# TAHBA RING-OUT DUEL & ESTAR UNDER-ARENA CONSOLE RESCUE
# =============================================================================
var _tahba_event_busy := false
var _tahba_estar_active := false
const TAHBA_HALF := 8.0
const TAHBA_EDGE_TRIGGER := 7.65
const TAHBA_BAY_Y := -24.0

var _tahba_rescue_count := 0
var _tahba_intro_seen := false
var _tahba_bay: Node3D = null
var _tahba_estar: Combatant = null
var _tahba_bay_wyr: Combatant = null
var _tahba_consoles: Array[Vector3] = []
var _tahba_bay_cam: Camera3D = null
var _tahba_cut_cam: Camera3D = null
var _tahba_fade: ColorRect = null
var _tahba_cut_ui: CutsceneUI = null
var _tahba_hud_vis: Dictionary = {}
var _tahba_cable: MeshInstance3D = null
var _tahba_claw: MeshInstance3D = null
var _tahba_prompt: Label = null
var _tahba_circuit: ArchitectCircuit = null
var _tahba_hang_pos := Vector3.ZERO
var _tahba_edge_pos := Vector3.ZERO
var _tahba_edge_normal := Vector3.BACK
var _tahba_spectator_estar: Combatant = null
var _tahba_wyr_prev_hp := -1
var _tahba_wyr_hits := 0
var _tahba_forced_rescue_done := false


func _tahba_setup() -> void:
	if battle.enemies.is_empty():
		return
	# Center the 16 x 16 m square duel arena directly on the sky-high rooftop stage (0, 1.6, -1.0)
	# with crimson lethal edges along all four open drop-offs.
	var stage_center := Vector3(0.0, 1.6, -1.0)
	fight.circular = false
	fight.area = Rect2(-TAHBA_HALF, -1.0 - TAHBA_HALF, TAHBA_HALF * 2.0, TAHBA_HALF * 2.0)
	fight.platform_y = 1.6
	fight.platform_lethal = true
	fight.platform_escape = false
	if room != null and is_instance_valid(room):
		room.position = -stage_center
	battle.arena.shape = Arena.Shape.RECTANGLE
	battle.arena.size = Vector2(TAHBA_HALF * 2.0, TAHBA_HALF * 2.0)
	battle.arena.lethal_rim = false
	battle.arena.lethal_sides = Arena.SIDE_NORTH | Arena.SIDE_EAST | Arena.SIDE_SOUTH | Arena.SIDE_WEST
	battle.arena.safe_spans.clear()
	battle.arena.hide_floor = true
	if _ring != null and is_instance_valid(_ring):
		_ring.queue_free()
		_ring = null
	_build_rect_border()
	if not battle.party.is_empty():
		var wyr: Combatant = battle.party[0]
		wyr.global_position = Vector3(0.0, 0.0, 3.2)
		wyr.rotation.y = 0.0
		_tahba_wyr_prev_hp = wyr.hp
		_tahba_wyr_hits = 0
		_tahba_forced_rescue_done = false
	var tahba: Combatant = battle.enemies[0]
	tahba.global_position = Vector3(0.0, 0.0, -3.2)
	tahba.rotation.y = PI
	tahba.display_name = "Tahba"
	var t_lbl := tahba.get_node_or_null("NameLabel") as Label3D
	if t_lbl:
		t_lbl.text = "Tahba"
	# Tahba is heavy: light hits barely budge him; Smash, Guard Strike & timed Parries shove him!
	tahba.knockback_taken = 0.35
	battle._intro_message = "RING-OUT DUEL! Shove Tahba off the rooftop brink!"
	battle._intro_left = 4.2
	# Spawn Estar watching from the narrow South Approach Bridge outside the arena.
	var mage_scn := load("res://scenes/characters/mage.tscn") as PackedScene
	if mage_scn != null:
		_tahba_spectator_estar = mage_scn.instantiate() as Combatant
		_tahba_spectator_estar.display_name = "Estar"
		_tahba_spectator_estar.team = Combatant.Team.PARTY
		_tahba_spectator_estar.set_meta("look", FieldState.look(1) if FieldState.party.size() > 1 else {})
		battle.add_child(_tahba_spectator_estar)
		_tahba_spectator_estar.global_position = Vector3(0.0, 0.0, 9.8)
		_tahba_spectator_estar.rotation.y = 0.0
		var slbl := _tahba_spectator_estar.get_node_or_null("NameLabel") as Label3D
		if slbl:
			slbl.visible = false


func _square_edge_info(pos: Vector3) -> Dictionary:
	var ax := absf(pos.x)
	var az := absf(pos.z)
	var normal := Vector3.BACK
	var edge_pos := Vector3.ZERO
	if ax >= az:
		var sx := 1.0 if pos.x >= 0.0 else -1.0
		normal = Vector3(sx, 0.0, 0.0)
		edge_pos = Vector3(sx * (TAHBA_HALF - 0.05), 0.0, clampf(pos.z, -6.4, 6.4))
	else:
		var sz := 1.0 if pos.z >= 0.0 else -1.0
		normal = Vector3(0.0, 0.0, sz)
		edge_pos = Vector3(clampf(pos.x, -6.4, 6.4), 0.0, sz * (TAHBA_HALF - 0.05))
	return {"normal": normal, "edge": edge_pos}


func _set_battle_hud_visible(show_hud: bool) -> void:
	var ui_root := battle.get_node_or_null("UI")
	if ui_root == null:
		return
	var hud_names: Array[String] = [
		"TimelineBar", "TurnLabel", "WarningLabel", "APBar",
		"ControlsLabel", "PartyStatus", "EnemyStatus", "BattleMenu",
	]
	if not show_hud:
		_tahba_hud_vis.clear()
		for hname in hud_names:
			var n := ui_root.get_node_or_null(hname) as CanvasItem
			if n != null:
				_tahba_hud_vis[hname] = n.visible
				n.visible = false
	else:
		for hname in hud_names:
			var n := ui_root.get_node_or_null(hname) as CanvasItem
			if n != null and _tahba_hud_vis.has(hname):
				n.visible = bool(_tahba_hud_vis[hname])
		_tahba_hud_vis.clear()


func _tahba_fade_to(alpha: float, dur: float) -> void:
	if _tahba_fade == null or not is_instance_valid(_tahba_fade):
		var ui_root := battle.get_node_or_null("UI")
		if ui_root == null:
			return
		_tahba_fade = ColorRect.new()
		_tahba_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tahba_fade.color = Color(0.0, 0.0, 0.0, 0.0)
		_tahba_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui_root.add_child(_tahba_fade)
	var tw := create_tween()
	tw.tween_property(_tahba_fade, "color:a", alpha, maxf(dur, 0.01)).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _tahba_say(speaker: String, line: String, voice_id: String) -> void:
	if _tahba_cut_ui == null or not is_instance_valid(_tahba_cut_ui):
		var ui_root := battle.get_node_or_null("UI")
		if ui_root == null:
			return
		_tahba_cut_ui = CutsceneUI.new()
		_tahba_cut_ui.skippable = false
		ui_root.add_child(_tahba_cut_ui)
	_tahba_cut_ui.say(line, voice_id, speaker)
	await _tahba_cut_ui.line_done
	_tahba_cut_ui.clear()


func on_parry(target: Combatant, enemy: Combatant) -> void:
	if target != null and target.team == Combatant.Team.PARTY and target.class_id == "knight":
		_wyr_parries += 1
	if fight.kind != "tahba_duel" or _tahba_event_busy:
		return
	if target == null or enemy == null or target.team != Combatant.Team.PARTY:
		return
	battle._popup(enemy, "SHOVE!", Color(0.98, 0.82, 0.30))
	# Timed Parry shoves Tahba back 1.85 m regardless of his heavy knockback_taken.
	var raw := 1.85 / maxf(enemy.knockback_taken, 0.1)
	battle._knock_away(enemy, target.global_position, raw)


func check_ring_out(fighter: Combatant) -> bool:
	if fight.kind != "tahba_duel" or _tahba_event_busy or battle._game_over:
		return false
	if fighter == null or fighter.is_down:
		return false
	var p := fighter.global_position
	if absf(p.x) < TAHBA_EDGE_TRIGGER and absf(p.z) < TAHBA_EDGE_TRIGGER:
		return false
	if fighter.team == Combatant.Team.ENEMY:
		_tahba_ring_out_win(fighter)
		return true
	else:
		_wyr_ring_out_rescue(fighter)
		return true


func _tahba_ring_out_win(tahba: Combatant) -> void:
	if _tahba_event_busy:
		return
	_tahba_event_busy = true
	battle.tutorial_pause = true
	var info := _square_edge_info(tahba.global_position)
	var normal: Vector3 = info["normal"] as Vector3
	var edge_pos: Vector3 = info["edge"] as Vector3
	var edge_spot := edge_pos - normal * 0.55
	var drop_spot := edge_pos + normal * 1.35
	battle._popup(tahba, "RING-OUT!", Color(1.0, 0.88, 0.30))
	Sfx.play("victory")
	# Beat 1: Tahba goes over the straight brink; Wyr rushes to the edge and catches him with the Winch-Hook!
	var wyr: Combatant = battle.party[0] if not battle.party.is_empty() else null
	var fall_tw := create_tween().set_parallel(true)
	fall_tw.tween_property(tahba, "global_position", Vector3(drop_spot.x, -1.55, drop_spot.z), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if wyr != null and is_instance_valid(wyr):
		wyr.rotation.y = atan2(-normal.x, -normal.z)
		fall_tw.tween_property(wyr, "global_position", Vector3(edge_spot.x, 0.0, edge_spot.z), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await fall_tw.finished
	if wyr != null and is_instance_valid(wyr):
		battle._popup(wyr, "GOT HIM!", Color(0.55, 0.92, 1.0))
		_show_winch_hang_cable(wyr.global_position + Vector3(0.0, 1.15, 0.0), Vector3(drop_spot.x, -0.65, drop_spot.z))
	_show_tahba_banner("RING-OUT! Wyr holds Tahba with the Winch-Hook while Estar moves a lift platform underneath!")
	# Beat 2: Estar bolts down the east service way and slides an Architect lift platform under Tahba!
	if _tahba_spectator_estar != null and is_instance_valid(_tahba_spectator_estar):
		_tahba_spectator_estar.visible = true
		_tahba_spectator_estar.rotation.y = deg_to_rad(-90.0)
		var est_tw := create_tween()
		est_tw.tween_property(_tahba_spectator_estar, "global_position", Vector3(4.9, 0.0, 10.8), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		est_tw.tween_property(_tahba_spectator_estar, "global_position", Vector3(4.9, -3.5, 5.2), 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var plat_start := Vector3(edge_pos.x - normal.x * 0.8, -3.8, edge_pos.z - normal.z * 0.8)
	var plat := Props.node(battle, plat_start)
	Props.tbox(plat, Vector3(2.8, 0.35, 2.8), Vector3.ZERO, Color(0.32, 0.38, 0.42), "metal")
	Props.glow(plat, Vector3(2.5, 0.08, 2.5), Vector3(0.0, 0.20, 0.0), Color(0.28, 0.86, 0.74))
	var lift_tw := create_tween().set_parallel(true)
	lift_tw.tween_property(plat, "global_position", Vector3(drop_spot.x, -1.75, drop_spot.z), 0.85).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await lift_tw.finished
	# Beat 3: Safe catch — Wyr releases the Winch-Hook and Tahba yields!
	_hide_winch_hang_cable()
	_show_tahba_banner("Estar catches Tahba on the Architect lift — Tahba yields!")
	await get_tree().create_timer(1.5).timeout
	_hide_tahba_banner()
	if is_instance_valid(plat):
		plat.queue_free()
	tahba.hp = 0
	tahba.is_down = true
	battle.tutorial_pause = false
	battle._game_over = true
	battle._result_text = "Victory!"
	battle._start_victory_slowmo()
	_tahba_event_busy = false


func _wyr_ring_out_rescue(wyr: Combatant) -> void:
	if _tahba_event_busy:
		return
	_tahba_event_busy = true
	battle.tutorial_pause = true
	var info := _square_edge_info(wyr.global_position)
	_tahba_edge_normal = info["normal"] as Vector3
	_tahba_edge_pos = info["edge"] as Vector3
	_tahba_hang_pos = _tahba_edge_pos + _tahba_edge_normal * 0.95 + Vector3(0.0, -1.75, 0.0)
	# Wyr catches the straight rooftop edge with the Winch-Hook cable and dangles visibly outside!
	wyr.rotation.y = atan2(_tahba_edge_normal.x, _tahba_edge_normal.z)
	var tw := create_tween()
	tw.tween_property(wyr, "global_position", _tahba_hang_pos, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_show_winch_hang_cable(_tahba_edge_pos + Vector3(0.0, 0.05, 0.0), _tahba_hang_pos + Vector3(0.0, 1.15, 0.0))
	_set_battle_hud_visible(false)
	await tw.finished

	if not _tahba_intro_seen:
		_tahba_intro_seen = true
		# Cut to Estar on the south bridge spotting the east-side service stairs & hatch.
		if _tahba_cut_cam == null or not is_instance_valid(_tahba_cut_cam):
			_tahba_cut_cam = Camera3D.new()
			_tahba_cut_cam.fov = 52.0
			battle.add_child(_tahba_cut_cam)
		_tahba_cut_cam.global_position = Vector3(-2.6, 2.8, 13.8)
		_tahba_cut_cam.look_at(Vector3(1.8, 0.9, 10.2), Vector3.UP)
		_tahba_cut_cam.current = true
		if _tahba_spectator_estar != null and is_instance_valid(_tahba_spectator_estar):
			_tahba_spectator_estar.visible = true
			_tahba_spectator_estar.global_position = Vector3(0.0, 0.0, 9.8)
			var look_tw := create_tween()
			look_tw.tween_property(_tahba_spectator_estar, "rotation:y", deg_to_rad(55.0), 0.25)
			look_tw.tween_property(_tahba_spectator_estar, "rotation:y", deg_to_rad(-85.0), 0.32)
			await look_tw.finished
		await _tahba_say("Estar", "Wyr! Hold on—there's a service way down on the side!", "estar")
		if _tahba_spectator_estar != null and is_instance_valid(_tahba_spectator_estar):
			var run_tw := create_tween()
			_tahba_spectator_estar.rotation.y = deg_to_rad(-90.0)
			run_tw.tween_property(_tahba_spectator_estar, "global_position", Vector3(4.9, 0.0, 10.8), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			run_tw.tween_property(_tahba_spectator_estar, "rotation:y", 0.0, 0.12)
			run_tw.tween_property(_tahba_spectator_estar, "global_position", Vector3(4.9, -3.5, 5.2), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await run_tw.finished
			_tahba_spectator_estar.visible = false
		await _tahba_fade_to(1.0, 0.22)
		_ensure_estar_bay()
		_tahba_estar.global_position = Vector3(0.0, TAHBA_BAY_Y, 2.4)
		_tahba_estar.rotation.y = 0.0
		_tahba_bay_cam.current = true
		await _tahba_fade_to(0.0, 0.22)
		await _tahba_say("Estar", "Architect lift consoles! If I route a signal through one of these, I can raise a platform right under Wyr—I just need to keep the pulse off the dead walls.", "estar")
		_tahba_estar_active = true
		_show_tahba_banner("ESTAR: Activate an Architect Lift Console!")
	else:
		# Subsequent rim-hangs: skip intro cutscene and fade straight to Estar on the open-air catwalk.
		await _tahba_fade_to(1.0, 0.20)
		if _tahba_spectator_estar != null and is_instance_valid(_tahba_spectator_estar):
			_tahba_spectator_estar.visible = false
		_ensure_estar_bay()
		_tahba_estar.global_position = Vector3(0.0, TAHBA_BAY_Y, 2.4)
		_tahba_estar.rotation.y = 0.0
		_tahba_bay_cam.current = true
		await _tahba_fade_to(0.0, 0.20)
		_tahba_estar_active = true
		_show_tahba_banner("ESTAR: Activate an Architect Lift Console!")


func _ensure_estar_bay() -> void:
	if _tahba_bay != null and is_instance_valid(_tahba_bay):
		_tahba_bay.visible = true
		return
	# Clean, open-air Under-Deck Service Catwalk positioned well below the arena (no ceiling slab
	# blocking the camera!), with Wyr visibly hanging on the Winch-Hook cable outside the open railing.
	_tahba_bay = Props.node(battle, Vector3(0.0, TAHBA_BAY_Y, 0.0))
	_tahba_bay.name = "UnderArenaServiceBay"
	Props.tbox(_tahba_bay, Vector3(14.0, 0.35, 8.4), Vector3(0.0, -0.175, 0.4), Color(0.24, 0.27, 0.30), "metal")
	Props.light(_tahba_bay, Vector3(0.0, 4.2, 1.5), Color(0.70, 0.94, 0.90), 1.8, 22.0)
	# Low open safety railing along the far drop-off edge (Z = -3.7) leaving a crystal-clear view of hanging Wyr.
	Props.tbox(_tahba_bay, Vector3(14.0, 0.08, 0.08), Vector3(0.0, 0.95, -3.7), Color(0.55, 0.42, 0.22), "metal")
	for rx: float in [-6.6, -3.3, 0.0, 3.3, 6.6]:
		Props.tbox(_tahba_bay, Vector3(0.10, 1.0, 0.10), Vector3(rx, 0.50, -3.7), Color(0.32, 0.35, 0.38), "metal")
	# Three glowing teal Architect Lift Consoles facing Estar along the catwalk.
	_tahba_consoles = [Vector3(-4.2, TAHBA_BAY_Y, -2.0), Vector3(0.0, TAHBA_BAY_Y, -2.0), Vector3(4.2, TAHBA_BAY_Y, -2.0)]
	for cp: Vector3 in _tahba_consoles:
		var lc := cp - Vector3(0.0, TAHBA_BAY_Y, 0.0)
		Props.tbox(_tahba_bay, Vector3(1.05, 1.25, 0.68), lc + Vector3(0.0, 0.625, 0.0), Color(0.26, 0.31, 0.36), "metal")
		Props.glow(_tahba_bay, Vector3(0.70, 0.44, 0.10), lc + Vector3(0.0, 1.48, 0.24), Color(0.28, 0.88, 0.78))
	# Background hanging Wyr on the taut Winch-Hook cable just outside the open railing!
	var knight_scn := load("res://scenes/characters/knight.tscn") as PackedScene
	if knight_scn != null:
		_tahba_bay_wyr = knight_scn.instantiate() as Combatant
		_tahba_bay_wyr.display_name = "Wyr"
		_tahba_bay_wyr.team = Combatant.Team.PARTY
		_tahba_bay_wyr.set_meta("look", FieldState.look(0) if not FieldState.party.is_empty() else {})
		_tahba_bay.add_child(_tahba_bay_wyr)
		_tahba_bay_wyr.position = Vector3(0.0, 0.35, -5.8)
		_tahba_bay_wyr.rotation.y = PI
		var wlbl := _tahba_bay_wyr.get_node_or_null("NameLabel") as Label3D
		if wlbl:
			wlbl.visible = false
		Props.cyl(_tahba_bay, 0.035, 0.035, 6.5, Vector3(0.0, 4.8, -5.8), Color(0.72, 0.74, 0.78), Vector3.ZERO, 6)
	# Spawn Estar's controllable figure on the open-air catwalk.
	var mage_scn := load("res://scenes/characters/mage.tscn") as PackedScene
	_tahba_estar = mage_scn.instantiate() as Combatant
	_tahba_estar.display_name = "Estar"
	_tahba_estar.team = Combatant.Team.PARTY
	_tahba_estar.set_meta("look", FieldState.look(1) if FieldState.party.size() > 1 else {})
	_tahba_bay.add_child(_tahba_estar)
	_tahba_estar.global_position = Vector3(0.0, TAHBA_BAY_Y, 2.4)
	var elbl := _tahba_estar.get_node_or_null("NameLabel") as Label3D
	if elbl:
		elbl.visible = false
	_tahba_bay_cam = Camera3D.new()
	_tahba_bay_cam.fov = 54.0
	_tahba_bay_cam.position = Vector3(0.0, 4.6, 7.6)
	_tahba_bay.add_child(_tahba_bay_cam)
	_tahba_bay_cam.look_at(Vector3(0.0, TAHBA_BAY_Y + 1.1, -2.8), Vector3.UP)


func _tick_tahba(delta: float) -> void:
	# Once per duel, after Tahba lands 2 hits on Wyr without a rim rescue yet, shove Wyr to the nearest
	# straight brink so the player experiences the Winch-Hook hang & Estar's under-deck rescue cutscene.
	if not _tahba_event_busy and not battle._game_over and not battle.party.is_empty():
		var wyr: Combatant = battle.party[0]
		if wyr != null and is_instance_valid(wyr):
			if _tahba_wyr_prev_hp > 0 and wyr.hp < _tahba_wyr_prev_hp and not wyr.is_down:
				_tahba_wyr_hits += 1
				if _tahba_wyr_hits >= 2 and not _tahba_forced_rescue_done and _tahba_rescue_count == 0:
					_tahba_forced_rescue_done = true
					_tahba_wyr_prev_hp = wyr.hp
					var info := _square_edge_info(wyr.global_position)
					var edge_pos: Vector3 = info["edge"] as Vector3
					battle._popup(wyr, "SENT FLYING!", Color(1.0, 0.45, 0.25))
					wyr.global_position = edge_pos
					_wyr_ring_out_rescue(wyr)
					return
			_tahba_wyr_prev_hp = wyr.hp
	if not _tahba_estar_active or _tahba_circuit != null:
		return
	if _tahba_estar == null or not is_instance_valid(_tahba_estar):
		return
	var mv := Vector2.ZERO
	if Input.is_action_pressed("move_left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_action_pressed("move_right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	if Input.is_action_pressed("move_up") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		mv.y -= 1.0
	if Input.is_action_pressed("move_down") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		mv.y += 1.0
	if mv.length_squared() > 0.01:
		mv = mv.normalized()
		var p := _tahba_estar.global_position + Vector3(mv.x, 0.0, mv.y) * 4.8 * delta
		p.x = clampf(p.x, -5.8, 5.8)
		p.z = clampf(p.z, -1.2, 3.6)
		p.y = TAHBA_BAY_Y
		_tahba_estar.global_position = p
		_tahba_estar.rotation.y = atan2(-mv.x, -mv.y)
	# Check proximity to any of the 3 Lift Consoles.
	var near_console := false
	for cp: Vector3 in _tahba_consoles:
		if _tahba_estar.global_position.distance_to(cp) < 1.95:
			near_console = true
			break
	if near_console:
		_show_tahba_banner("J: Activate")
		if Input.is_action_just_pressed("confirm") or Input.is_action_just_pressed("ui_accept"):
			_open_tahba_circuit()
	else:
		_show_tahba_banner("ESTAR: Activate an Architect Lift Console!")


func _open_tahba_circuit() -> void:
	if _tahba_circuit != null:
		return
	_tahba_circuit = ArchitectCircuit.new()
	_tahba_circuit.map_index = _tahba_rescue_count
	_tahba_rescue_count += 1
	battle.get_node("UI").add_child(_tahba_circuit)
	_tahba_circuit.solved.connect(_on_tahba_circuit_solved)


func _on_tahba_circuit_solved() -> void:
	_tahba_estar_active = false
	if _tahba_circuit != null and is_instance_valid(_tahba_circuit):
		_tahba_circuit.queue_free()
	_tahba_circuit = null
	# Brief fade back up to the square rooftop duel and raise the square lift flush along the edge!
	await _tahba_fade_to(1.0, 0.18)
	if battle.camera:
		battle.camera.current = true
	if _tahba_bay and is_instance_valid(_tahba_bay):
		_tahba_bay.visible = false
	await _tahba_fade_to(0.0, 0.18)
	var wyr: Combatant = battle.party[0]
	var plat := Props.node(battle, Vector3(_tahba_hang_pos.x, -4.8, _tahba_hang_pos.z))
	Props.tbox(plat, Vector3(2.4, 0.30, 2.4), Vector3.ZERO, Color(0.32, 0.38, 0.42), "metal")
	Props.glow(plat, Vector3(2.1, 0.08, 2.1), Vector3(0.0, 0.18, 0.0), Color(0.28, 0.86, 0.74))
	_show_tahba_banner("Lift platform deployed under Wyr's feet!")
	var rise_tw := create_tween().set_parallel(true)
	rise_tw.tween_property(plat, "global_position", Vector3(_tahba_hang_pos.x, -0.18, _tahba_hang_pos.z), 0.70).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	rise_tw.tween_property(wyr, "global_position", Vector3(_tahba_hang_pos.x, 0.0, _tahba_hang_pos.z), 0.70).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await rise_tw.finished
	_hide_winch_hang_cable()
	var safe_spot := _tahba_edge_pos - _tahba_edge_normal * 2.2
	safe_spot.y = 0.0
	var step_tw := create_tween()
	step_tw.tween_property(wyr, "global_position", safe_spot, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await step_tw.finished
	if is_instance_valid(plat):
		plat.queue_free()
	if _tahba_spectator_estar != null and is_instance_valid(_tahba_spectator_estar):
		_tahba_spectator_estar.visible = true
		_tahba_spectator_estar.global_position = Vector3(0.0, 0.0, 9.8)
		_tahba_spectator_estar.rotation.y = 0.0
	_hide_tahba_banner()
	_set_battle_hud_visible(true)
	battle.tutorial_pause = false
	_tahba_event_busy = false


func _show_winch_hang_cable(a: Vector3, b: Vector3) -> void:
	if _tahba_cable == null or not is_instance_valid(_tahba_cable):
		_tahba_cable = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.03
		cyl.bottom_radius = 0.03
		cyl.height = 1.0
		cyl.radial_segments = 6
		_tahba_cable.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.68, 0.70, 0.74)
		_tahba_cable.material_override = mat
		battle.add_child(_tahba_cable)
	var span := b - a
	var length := maxf(span.length(), 0.1)
	_tahba_cable.visible = true
	_tahba_cable.global_position = (a + b) * 0.5
	var up := span / length
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var x_axis := ref.cross(up).normalized()
	var z_axis := up.cross(x_axis).normalized()
	_tahba_cable.global_basis = Basis(x_axis, up, z_axis).scaled(Vector3(1.0, length, 1.0))
	if _tahba_claw == null or not is_instance_valid(_tahba_claw):
		_tahba_claw = Props.box(battle, Vector3(0.22, 0.16, 0.26), a, Color(0.92, 0.74, 0.26))
	else:
		_tahba_claw.visible = true
		_tahba_claw.global_position = a


func _hide_winch_hang_cable() -> void:
	if _tahba_cable and is_instance_valid(_tahba_cable):
		_tahba_cable.visible = false
	if _tahba_claw and is_instance_valid(_tahba_claw):
		_tahba_claw.visible = false


func _show_tahba_banner(msg: String) -> void:
	if _tahba_prompt == null or not is_instance_valid(_tahba_prompt):
		_tahba_prompt = Label.new()
		_tahba_prompt.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_tahba_prompt.offset_top = 26.0
		_tahba_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tahba_prompt.add_theme_font_size_override("font_size", 20)
		_tahba_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
		_tahba_prompt.add_theme_constant_override("outline_size", 6)
		battle.get_node("UI").add_child(_tahba_prompt)
	_tahba_prompt.text = msg
	_tahba_prompt.visible = true


func _hide_tahba_banner() -> void:
	if _tahba_prompt and is_instance_valid(_tahba_prompt):
		_tahba_prompt.visible = false


# =============================================================================
# BATTLE RAMP ELEVATION & TERRAIN-CONFORMING ATTACK TELEGRAPHS
# =============================================================================
## Samples the walkable room surface height directly under `world_pos` (on
## collision layer 1, ignoring overhead roofs more than `max_up` above `ref_y`).
func terrain_y_at(world_pos: Vector3, ref_y: float, max_up := 1.25) -> float:
	if battle == null or not battle.is_inside_tree():
		return ref_y
	var world := battle.get_world_3d()
	if world == null:
		return ref_y
	var space := world.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(
			Vector3(world_pos.x, ref_y + max_up, world_pos.z),
			Vector3(world_pos.x, ref_y - 3.6, world_pos.z))
	q.collision_mask = 1
	q.hit_from_inside = false
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return ref_y
	var nrm := Vector3(hit["normal"])
	if nrm.y < 0.64:
		return ref_y
	var hy := float(Vector3(hit["position"]).y)
	if hy > ref_y + max_up:
		return ref_y
	return hy


## Keeps standing fighters (and the ground target reticle) riding smoothly up
## and down ramps, tilted slabs, and elevated platforms during field battles.
func _sync_battle_elevation(delta: float) -> void:
	if battle == null:
		return
	for c in battle.combatants:
		if not is_instance_valid(c) or c.is_down or c.anchored:
			continue
		if c.has_meta("launching") or c.has_meta("knocked"):
			continue
		var cur_y := c.global_position.y
		var want_y := terrain_y_at(c.global_position, cur_y, 1.05)
		if want_y > cur_y + 0.85:
			continue
		var rate := 16.0 if want_y >= cur_y else 12.0
		c.global_position.y = move_toward(cur_y, want_y, rate * delta)
	# Keep area-target marker resting cleanly on top of ramps and platforms.
	if battle._target_marker != null and is_instance_valid(battle._target_marker) and battle._target_marker.visible:
		var mp := battle._target_marker.global_position
		var ref_y := battle.controlled.global_position.y if battle.controlled != null else 0.0
		battle._target_marker.global_position.y = terrain_y_at(mp, ref_y, 1.8) + 0.088


## Subdivides any triangle with an edge longer than `max_edge` so flat cones
## and circles drape cleanly over sloped ramps instead of clipping through them.
static func subdivide_triangles(verts: PackedVector3Array, max_edge := 1.15, max_passes := 2) -> PackedVector3Array:
	var cur := verts
	for _pass in max_passes:
		var next := PackedVector3Array()
		var split_any := false
		var i := 0
		while i + 2 < cur.size():
			var a := cur[i]
			var b := cur[i + 1]
			var c := cur[i + 2]
			i += 3
			if a.distance_to(b) > max_edge or b.distance_to(c) > max_edge or c.distance_to(a) > max_edge:
				split_any = true
				var ab := (a + b) * 0.5
				var bc := (b + c) * 0.5
				var ca := (c + a) * 0.5
				next.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
			else:
				next.append_array([a, b, c])
		cur = next
		if not split_any or cur.size() >= 1800:
			break
	return cur


## Drapes every active AttackRange cone, circle, donut, band, hazard, and move
## preview onto the room's ramps and elevated floors so telegraphs stay visible.
func _conform_attack_ranges() -> void:
	if battle == null or not battle.is_inside_tree():
		return
	var areas: Array[AttackRange] = []
	for ch in battle.get_children():
		if ch is AttackRange:
			areas.append(ch as AttackRange)
	for e in battle.enemies:
		if not is_instance_valid(e):
			continue
		if e.attack_range != null and is_instance_valid(e.attack_range) and not areas.has(e.attack_range):
			areas.append(e.attack_range)
		for ch in e.get_children():
			if ch is AttackRange and not areas.has(ch):
				areas.append(ch as AttackRange)
	for area in areas:
		if not area.visible or not (area.mesh is ArrayMesh):
			continue
		var amesh := area.mesh as ArrayMesh
		if amesh.get_surface_count() == 0:
			continue
		var cur_id := amesh.get_instance_id()
		var conformed_id := int(area.get_meta("_conformed_mesh_id", -1))
		var raw_verts: PackedVector3Array
		if cur_id != conformed_id:
			# Fresh mesh built by AttackRange._build_mesh(): capture & subdivide its flat triangles.
			var arrays := amesh.surface_get_arrays(0)
			if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
				continue
			var src: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx_arr = arrays[Mesh.ARRAY_INDEX]
			var flat_tris := PackedVector3Array()
			if idx_arr is PackedInt32Array and (idx_arr as PackedInt32Array).size() > 0:
				for k in (idx_arr as PackedInt32Array):
					flat_tris.append(src[k])
			else:
				flat_tris = src
			raw_verts = subdivide_triangles(flat_tris, 1.15, 2)
			area.set_meta("_raw_verts", raw_verts)
			area.remove_meta("_terrain_key")
		else:
			raw_verts = area.get_meta("_raw_verts", PackedVector3Array())
		if raw_verts.is_empty():
			continue
		var gp := area.global_position
		var key := [cur_id, snappedf(gp.x, 0.05), snappedf(gp.y, 0.05), snappedf(gp.z, 0.05), snappedf(area.global_rotation.y, 0.03)]
		if area.get_meta("_terrain_key", []) == key:
			continue
		# Conform each subdivided vertex onto the walkable terrain surface beneath it.
		var xf := area.global_transform
		var inv_xf := xf.affine_inverse()
		var base_y := gp.y
		var out_verts := PackedVector3Array()
		out_verts.resize(raw_verts.size())
		var out_norms := PackedVector3Array()
		out_norms.resize(raw_verts.size())
		for vi in raw_verts.size():
			var wp := xf * raw_verts[vi]
			var ty := terrain_y_at(wp, base_y, 1.55)
			if fight.platform_escape or fight.platform_lethal:
				ty = maxf(ty, base_y - 0.12)
			wp.y = ty + 0.065
			out_verts[vi] = inv_xf * wp
			out_norms[vi] = Vector3.UP
		var new_mesh := ArrayMesh.new()
		var surf := []
		surf.resize(Mesh.ARRAY_MAX)
		surf[Mesh.ARRAY_VERTEX] = out_verts
		surf[Mesh.ARRAY_NORMAL] = out_norms
		new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surf)
		area.mesh = new_mesh
		var new_id := new_mesh.get_instance_id()
		area.set_meta("_conformed_mesh_id", new_id)
		key[0] = new_id
		area.set_meta("_terrain_key", key)
