class_name FieldScene
extends Node3D
## Exploring: the party walks through rooms (loading areas). One room is
## loaded at a time; walking into a door fades out, loads the next room,
## puts the party at the door's entry with the camera back at that room's
## set angle, and fades in.
##
## Started from the title screen (New Game) with FieldScene.start().
## Esc: the pause menu (Resume, Options, Change Keys, Quit to title) until
## the field menu is built.
##
## Enemies (FieldEnemy) stand in the rooms. Hold Sneak (or half-push the
## stick) to walk at half speed: unaware enemies slow down with you, and
## sneaking doesn't make noise. Confirm swings Wyr's sword: hitting an
## enemy from behind before it has noticed you is an ambush (the party
## starts with 50 AP), any other hit a normal fight; being touched is
## getting caught (knocked down, the enemies ahead). engage() starts the
## fight right there, in the room (a short battle transition, then the
## battle scene in field mode: FieldFight, FieldFightDirector); every
## enemy in the room joins. Afterwards the field picks up where it was
## (FieldState.returning): beaten enemies stay gone until a save point,
## HP and the item pouch carry over; escaping leaves the party inside the
## door it ran for, the room reset; losing sends the party to the last
## save point (or the dungeon's entrance).

const SCENE := "res://scenes/field/field.tscn"
## The Prologue's first room and entry (the grey-box test rooms for now).
const PROLOGUE_ROOM := "res://scenes/field/rooms/test_hall.tscn"
const PROLOGUE_ENTRY := "start"
## Wyr (the Knight) and the two soldiers (placeholders: the party's Mage
## and Cleric figures until the soldiers get their own).
const PROLOGUE_PARTY := [
	"res://scenes/characters/knight.tscn",
	"res://scenes/characters/mage.tscn",
	"res://scenes/characters/cleric.tscn",
]
## ...who are Wyr, Albert (the Mage, a fox) and Merlowe (the Cleric, a cat):
## the soldiers wear their own looks (Npc.restyle) and fight as their class.
const PROLOGUE_LOOKS := [{}, Cast.ALBERT, Cast.MERLOWE]
const PROLOGUE_NAMES := ["Wyr", "Albert", "Merlowe"]
## Where New Game starts (after the opening): the camp outside the mine.
const OUTSKIRTS := "res://scenes/field/rooms/outskirts.tscn"
## A story stretch's own music, carried across rooms in place of each
## room's ("none": silence; "": the rooms' own). The Compound's ending:
## "panic" from the machine breaking in to the fall, silence in the lower
## chamber until the fight, "relief" after it, "reunion" in the cave, and
## silence at the camp at night (just the fire and the wind).
## (Music files: res://audio/music/<name>.ogg / .mp3; a missing one is
## silence.)
static var music_hold := ""
## How fast Wyr turns while aiming (degrees a second).
const AIM_TURN := 110.0
const OUTSKIRTS_ENTRY := "from_transport"
## Seconds to fade out (and in) between rooms.
const FADE := 0.3
## Metres between party members on the trail.
const SPACING := 1.4
## Holding Sneak: this share of full speed.
## Holding Sneak (Shift): a walk, about 2.3 m/s (the old walking pace).
const SNEAK_SHARE := 0.37
## How close you need to be to talk to someone (metres).
const TALK_REACH := 2.2
## Faster than this share of full speed counts as running (noisy).
const RUN_SHARE := 0.6
## The field swing: how long it lasts, when it lands, how far it reaches
## past the two bodies' edges, and how wide (the dot of the leader's
## facing and the direction to the enemy).
const SWING_SECONDS := 0.38
const SWING_LANDS := 0.13
const SWING_REACH := 1.4
const SWING_ARC_DOT := 0.3
## How a fight starts.
const AMBUSH := "ambush"
const NORMAL := "normal"
const CAUGHT := "caught"

## The battle transition: seconds before the fight loads.
const TRANSITION := 0.9
## Off in tests that only check how fights would start: engage() then
## shows a message and takes the enemy out instead of starting the fight.
static var fights_on := true

## Where start() sends the next field scene.
static var start_room := PROLOGUE_ROOM
static var start_entry := PROLOGUE_ENTRY
static var start_party: Array = PROLOGUE_PARTY
## (Debug chapters) Something to run once the first room's in: "landing"
## (the boss's landing scene), "boss_aurora" (the boss fight, Aurora's part).
static var start_hook := ""

var room: FieldRoom = null
var room_path := ""
var leader: FieldWalker = null
var party: Array[FieldWalker] = []
var camera: FieldCamera = null
var pause_menu: PauseMenu = null
## Esc: the Prologue's menu (its Options and Load pages are pause_menu's).
var field_menu: FieldMenu = null
## True between rooms (no steering, doors ignored).
var changing := false
var _leaving_to_battle := false
## When valid, enemy spotting or touch invokes this callback instead of starting a fight
## (used for Estar's stealth PoV section inside the Bandit Camp).
var stealth_caught_cb: Callable = Callable()
var _saved_leader: FieldWalker = null
var _solo_walker: FieldWalker = null
## Rooms entered so far this visit (tests and, later, the play-test log).
var rooms_entered := 0
## The room's enemies (FieldEnemy).
var enemies: Array[FieldEnemy] = []
## The last fight start: [enemy, AMBUSH / NORMAL / CAUGHT] (tests; Stage 3
## starts the fight from it).
var last_engagement: Array = []
var _message: Label
var _message_left := 0.0
var _swing_pending := -1.0

var _env: Environment
var _sun: DirectionalLight3D
var _fade: ColorRect
var _cam_fade: ColorRect = null
var _cam_fade_tween: Tween = null
var _camp_dim: ColorRect = null
var _aurora_remark_wait := 0.0
var _pending_aurora_remark := ""
var _screen_idle_time := 0.0
var _term_menu_open := false
var _term_menu_panel: CanvasLayer = null
var _term_menu_options: Array = []
var _term_menu_index := 0
var _term_menu_choice := ""
signal _term_menu_decided(choice: String)
var _screen: ColorRect
var _banner: Label
var _banner_left := 0.0
## Doors only work once the leader has stepped clear of them after arriving.
var _doors_armed := false
## Subtitles for talking on the field (the cutscenes' letterbox and lines).
var talk_ui: CutsceneUI
## Small talk: people chatting among themselves (small balloons, no names).
var chatter_ui: CutsceneUI
var _chatter_id := 0
var _chatter_running := false
## Ambient small talk: who said a line last and when they may again.
var _ambient_next := {}
const AMBIENT_RANGE := 4.5
const AMBIENT_COOLDOWN := 20.0
## A scene is playing on the field (the party frozen, the bars in).
var in_scene := false
## The party at a glance (standing still).
var peek: PartyPeek
var minimap: FieldMinimap
## Who can be talked to here, now: the nearest in front of the leader.
var talk_target: Node3D = null
## Tools (the Bottomless Marble Bag...): Use Tool / Switch Tool.
var tools: FieldTools
var _talk_marker: Node3D
var _talk_hint: Label
## Wrong-way remarks: how long Wyr's been pushing at the edge, when the
## last one was, which comes next.
var _edge_push := 0.0
var _remark_left := 0.0
var _remark_wait := 0.0
var _remark_i := 0
const EDGE_PUSH_SECONDS := 0.5
const REMARK_EVERY := 9.0
var _last_entry := ""

signal room_changed(path: String)
## A fight would start here (Stage 3 starts it).
signal engaged(enemy: FieldEnemy, how: String)


## New Game (and tests): opens the field at a room's entry.
static func start(tree: SceneTree, room := PROLOGUE_ROOM, entry := PROLOGUE_ENTRY, members: Array = PROLOGUE_PARTY) -> void:
	start_room = room
	start_entry = entry
	start_party = members
	FieldState.new_game(members, room, entry)
	tree.change_scene_to_file(SCENE)


func _ready() -> void:
	Keybinds.apply_saved()
	Pad.ensure()
	Sfx.stop_music()  # (each room starts its own track)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	_sun.light_energy = 0.8
	_sun.shadow_enabled = true
	add_child(_sun)
	camera = FieldCamera.new()
	add_child(camera)
	tools = FieldTools.new()
	tools.field = self
	add_child(tools)
	camera.make_current()
	if FieldState.party.is_empty():
		FieldState.new_game(start_party, start_room, start_entry)
	for i in FieldState.party.size():
		var walker := FieldWalker.make(load(FieldState.party[i]), i == 0)
		add_child(walker)
		if not FieldState.look(i).is_empty():
			Npc.restyle(walker.figure, FieldState.look(i))
		# A face for scenes on the field (no idle fidgets: you're steering).
		Face.attach(walker.figure, walker.figure.class_id == "knight", false)
		# Idle poses when you've stood still a while; none in scenes.
		walker.idle_ok = func(): return not in_scene and not changing
		if i == 0:
			wyr_gear(walker.figure)
		apply_member_weapon(walker.figure, i)
		party.append(walker)
	leader = party[0]
	for i in range(1, party.size()):
		party[i].leader = leader
		party[i].follow_distance = SPACING * i
		party[i].slot = i - 1
	leader.followers = party.size() - 1
	camera.target = leader
	_build_ui()
	if FieldState.returning != null:
		_resume(FieldState.returning)
		FieldState.returning = null
	else:
		_load_room(start_room, start_entry)
		# A loaded Quick Save: back exactly where the leader stood.
		if not PrologueSave.place.is_empty():
			place_party(PrologueSave.place["at"], PrologueSave.place["face"])
			PrologueSave.place = {}
	_fade.color.a = 1.0
	if not _decor_holds_fade():
		_fade_to(0.0)
	if start_hook != "":
		var hook := start_hook
		start_hook = ""
		_run_start_hook.call_deferred(hook)


func _run_start_hook(hook: String) -> void:
	await get_tree().create_timer(0.3).timeout
	var decor := room.get_node_or_null("Decor")
	match hook:
		"landing":
			if decor is CompoundDecor:
				decor.landing(self)
		"boss_aurora":
			if decor is CompoundDecor:
				start_set_fight(decor.haywire_fight(), CompoundDecor.HAYWIRE_OPTS)


func _build_ui() -> void:
	var filter_layer := CanvasLayer.new()
	filter_layer.layer = 0
	add_child(filter_layer)
	_screen = ColorRect.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ps1_screen.gdshader")
	_screen.material = mat
	filter_layer.add_child(_screen)
	apply_screen_filter()
	var ui := CanvasLayer.new()
	ui.layer = 5
	add_child(ui)
	_banner = Label.new()
	_banner.position = Vector2(40, 36)
	_banner.add_theme_font_size_override("font_size", 26)
	_banner.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
	_banner.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.07))
	_banner.add_theme_constant_override("outline_size", 8)
	_banner.modulate.a = 0.0
	ui.add_child(_banner)
	_message = Label.new()
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_message.position.y = 120.0
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message.add_theme_font_size_override("font_size", 28)
	_message.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	_message.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.07))
	_message.add_theme_constant_override("outline_size", 8)
	_message.modulate.a = 0.0
	ui.add_child(_message)
	# "J: Talk" (or the pad's button) while someone's in reach.
	_talk_hint = Label.new()
	_talk_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_talk_hint.position.y -= 70.0
	_talk_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_talk_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_talk_hint.add_theme_font_size_override("font_size", 20)
	_talk_hint.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	_talk_hint.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.07))
	_talk_hint.add_theme_constant_override("outline_size", 7)
	_talk_hint.visible = false
	ui.add_child(_talk_hint)
	# The party at a glance when standing still (Thiago, 6 Dec).
	peek = PartyPeek.new()
	peek.field = self
	ui.add_child(peek)
	minimap = FieldMinimap.new()
	minimap.field = self
	ui.add_child(minimap)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 8
	add_child(fade_layer)
	_cam_fade = ColorRect.new()
	_cam_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cam_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cam_fade.color = Color(0, 0, 0, 0)
	fade_layer.add_child(_cam_fade)
	_camp_dim = ColorRect.new()
	_camp_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_camp_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camp_dim.color = Color(0.02, 0.04, 0.08, 0.0)
	fade_layer.add_child(_camp_dim)
	_fade = ColorRect.new()
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0, 0, 0, 0)
	fade_layer.add_child(_fade)
	camera.is_screen_black = func() -> bool:
		return (_fade != null and _fade.color.a >= 0.90) or (_cam_fade != null and _cam_fade.color.a >= 0.90)
	camera.cut_fade = _camera_cut_fade
	var talk_layer := CanvasLayer.new()
	talk_layer.layer = 6
	add_child(talk_layer)
	talk_ui = CutsceneUI.new()
	talk_ui.fade = 0.0
	talk_ui.bars = 0.0
	talk_ui.skippable = false
	chatter_ui = CutsceneUI.new()
	chatter_ui.fade = 0.0
	chatter_ui.bars = 0.0
	chatter_ui.skippable = false
	chatter_ui.remark = true
	chatter_ui.small = true
	talk_layer.add_child(chatter_ui)
	talk_layer.add_child(talk_ui)
	var menu_layer := CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)
	pause_menu = PauseMenu.new()
	pause_menu.field_mode = true
	pause_menu.field = self
	menu_layer.add_child(pause_menu)
	pause_menu.options_changed.connect(apply_screen_filter)
	pause_menu.options_changed.connect(func() -> void:
		if minimap != null:
			minimap.queue_redraw())
	pause_menu.quit_requested.connect(func():
		get_tree().change_scene_to_file("res://scenes/ui/title_menu.tscn"))
	field_menu = FieldMenu.new()
	field_menu.field = self
	menu_layer.add_child(field_menu)
	menu_layer.move_child(field_menu, pause_menu.get_index())  # (under the pause menu's pages)
	pause_menu.backed_out.connect(field_menu.back_from_pause)


## The PS1 screen filter (Options), as in a fight.
func apply_screen_filter() -> void:
	var look: Dictionary = Settings.SCREEN_FILTER_LOOKS[Settings.screen_filter()]
	Figure.set_snap_lines(float(look["snap"]))
	_screen.visible = Settings.screen_filter() != "off"
	var mat := _screen.material as ShaderMaterial
	mat.set_shader_parameter("lines", float(look["lines"]))
	mat.set_shader_parameter("levels", float(look["levels"]))
	mat.set_shader_parameter("dither_strength", float(look["dither"]))
	mat.set_shader_parameter("smooth_pixels", bool(look["smooth"]))


## Below this height, a walker has fallen out of the room: it's put back
## by the leader (the leader: on its last entry).
const FALL_LIMIT := -10.0


func _physics_process(delta: float) -> void:
	if room == null:
		return
	if _settle_frames > 0:
		_settle_frames -= 1
		if _settle_frames == 0:
			_settle_followers()
	for walker in party:
		if walker.global_position.y < FALL_LIMIT:
			if walker == leader:
				var spot := room.entry(_last_entry)
				walker.place(spot.global_position if spot else Vector3.ZERO, walker.facing)
			else:
				walker.place(leader.global_position + Vector3(0, 0.05, 0), leader.facing)
	var input := Vector2.ZERO
	if not changing and not in_scene and not get_tree().paused:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if InputMap.has_action("sneak") and Input.is_action_pressed("sneak"):
			input *= SNEAK_SHARE
	leader.steer = camera.relative(input)
	if tools and tools.aiming:
		# Aiming the marble bag: Wyr stands still (Thiago, 23 Nov); the
		# stick / keys only turn them, steadily, for a smoother aim.
		var turn := leader.steer
		leader.steer = Vector3.ZERO
		if turn.length() > 0.1:
			leader.facing = rotate_toward(leader.facing, atan2(-turn.x, -turn.z), deg_to_rad(AIM_TURN) * delta)
	var running := leader.pace > RUN_SHARE
	for enemy in enemies:
		enemy.leader = leader
		enemy.pace = leader.pace
		enemy.leader_running = running
	if _swing_pending >= 0.0:
		_swing_pending -= delta
		if _swing_pending < 0.0:
			_swing_lands()
	if not _doors_armed and not changing:
		_doors_armed = true
		for door in room.doors():
			if door.overlaps_body(leader):
				_doors_armed = false


func _process(delta: float) -> void:
	PrologueSave.play_time += delta  # (not while paused: the field stops)
	_update_talk_marker(delta)
	_ambient_chatter()
	if chatter_ui and talk_ui:
		chatter_ui.visible = (talk_ui.text == "")
	_wrong_way(delta)
	if _aurora_remark_wait > 0.0:
		_aurora_remark_wait = maxf(_aurora_remark_wait - delta, 0.0)
	if _pending_aurora_remark != "" and not in_scene and not changing:
		var key := _pending_aurora_remark
		_pending_aurora_remark = ""
		aurora_remark(key)
	if not in_scene and not changing and leader != null and FieldState.flag("portable_aurora_screen") and not FieldState.flag("remark_post_screen_idle") and not FieldState.flag("act2_aurora_lost"):
		if leader.velocity.length() < 0.05:
			_screen_idle_time += delta
			if _screen_idle_time >= 5.0:
				FieldState.set_flag("remark_post_screen_idle")
				aurora_remark("post_screen_idle", true)
		else:
			_screen_idle_time = 0.0
	# The sword goes away a few seconds after Wyr's last swing.
	if _drawn_left > 0.0 and not in_scene and not changing:
		_drawn_left -= delta
		if _drawn_left <= 0.0 and leader and leader.figure and not Actor.is_sheathed(leader.figure):
			Actor.draw_weapon(leader.figure, false, 0.5)
	if room:
		room.cut_away(camera.global_position, leader.global_position if leader else Vector3.INF, delta)
	if _message_left > 0.0:
		_message_left -= delta
		_message.modulate.a = clampf(_message_left / 0.5, 0.0, 1.0)
	if _banner_left > 0.0:
		_banner_left -= delta
		_banner.modulate.a = clampf(_banner_left / 0.6, 0.0, 1.0) if _banner_left < 0.6 else minf(_banner.modulate.a + delta * 3.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if _term_menu_open:
		if (event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up")) and not event.is_echo():
			_term_menu_index = posmod(_term_menu_index - 1, _term_menu_options.size())
			Sfx.play("menu_move")
			_refresh_terminal_menu()
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("move_back") or event.is_action_pressed("ui_down")) and not event.is_echo():
			_term_menu_index = posmod(_term_menu_index + 1, _term_menu_options.size())
			Sfx.play("menu_move")
			_refresh_terminal_menu()
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")) and not event.is_echo():
			Sfx.play("menu_confirm")
			var picked := String(_term_menu_options[_term_menu_index]["id"])
			_close_terminal_menu(picked)
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu")) and not event.is_echo():
			Sfx.play("menu_back")
			_close_terminal_menu("leave")
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_M:
		if minimap != null and not changing and not in_scene and not get_tree().paused:
			minimap.cycle_mode()
			get_viewport().set_input_as_handled()
			return
	if tools != null and tools.ring_open:
		if event.is_action_released("switch_tool"):
			tools.release_switch()
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")) and not event.is_echo():
			tools.ring_step(-1)
			get_viewport().set_input_as_handled()
		elif (event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")) and not event.is_echo():
			tools.ring_step(1)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept"):
			tools.release_switch()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("menu") and not changing and not in_scene and not get_tree().paused and _solo_walker == null:
		field_menu.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("use_tool") and not changing and not in_scene and not get_tree().paused and stealth_caught_cb.is_valid() and _room_confirm_verb() != "":
		room.get_node("Decor").call("on_confirm", self)
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed("use_tool") or event.is_action_pressed("switch_tool")) and not changing and not in_scene and not get_tree().paused and not stealth_caught_cb.is_valid():
		# Tools have their own buttons (Confirm stays for talking and the sword).
		if event.is_action_pressed("use_tool"):
			tools.press_use()  # the bag aims while it's held
		else:
			tools.press_switch()  # quick tap cycles; hold opens 3D Tool Ring
		get_viewport().set_input_as_handled()
	elif event.is_action_released("switch_tool"):
		tools.release_switch()
	elif event.is_action_released("use_tool"):
		tools.release_use()
	elif event.is_action_pressed("confirm") and not changing and not in_scene and not get_tree().paused:
		if talk_target:
			_talk_to(talk_target)
		elif _room_confirm_verb() != "":
			room.get_node("Decor").call("on_confirm", self)  # the room's own use (a marble throw)
		else:
			swing()
		get_viewport().set_input_as_handled()


## Seconds the sword stays out after Wyr's last swing, then it's put away.
const KEEP_DRAWN := 3.0
## How long drawing takes before a swing.
const DRAW_SECONDS := 0.18
var _drawn_left := 0.0


## Wyr swings: the blow lands a moment later (see _swing_lands). With the
## sword away, Wyr draws it first (quickly), and puts it away again a few
## seconds after the last swing.
func swing() -> void:
	if leader.swing_left > 0.0 or changing or not room.dungeon or stealth_caught_cb.is_valid():
		return  # no swinging a sheathed sword at the camp or during solo stealth
	if Actor.is_sheathed(leader.figure):
		leader.swing_left = SWING_SECONDS + DRAW_SECONDS
		await Actor.draw_weapon(leader.figure, true, DRAW_SECONDS)
		if changing or in_scene or not is_instance_valid(leader):
			return
	_drawn_left = KEEP_DRAWN
	leader.swing_left = SWING_SECONDS
	leader.figure.animate("attack")
	Sfx.play("swing")
	_swing_pending = SWING_LANDS


## The nearest enemy in front, in reach, is hit: an ambush if it hadn't
## noticed the party and the blow came from behind it.
func _swing_lands() -> void:
	var best: FieldEnemy = null
	var best_d := INF
	for enemy in enemies:
		if enemy.gone or enemy.off:
			continue
		var to := enemy.global_position - leader.global_position
		to.y = 0.0
		var d := to.length()
		if d > enemy.body_radius + 0.35 + SWING_REACH or absf(enemy.global_position.y - leader.global_position.y) > 1.2:
			continue
		if d > 0.01 and leader.flat_forward().dot(to / d) < SWING_ARC_DOT:
			continue
		if d < best_d:
			best = enemy
			best_d = d
	if best == null:
		return
	Sfx.play("hit_blade")
	if best.alarm_only:
		best.marble_hit(best.global_position - leader.global_position)  # (no fight: knocked back)
		return
	var how := AMBUSH if not best.is_aware() and best.is_behind(leader.global_position) else NORMAL
	engage(best, how)


## A fight starts with this enemy (and every other one in the room). With
## fights_on false (tests): a message, and the enemy leaves the room.
func engage(enemy: FieldEnemy, how: String) -> void:
	if enemy.gone or changing or enemy.alarm_only:
		return
	if stealth_caught_cb.is_valid():
		stealth_caught_cb.call(enemy)
		return
	last_engagement = [enemy, how]
	engaged.emit(enemy, how)
	if fights_on:
		_start_fight(enemy, how)
		return
	enemy.remove()
	var who := enemy.figure.display_name if enemy.figure else "an enemy"
	match how:
		AMBUSH:
			show_message("Ambush on %s!  The party would start with 50 AP." % who)
		CAUGHT:
			Sfx.play("parry_fail")
			show_message("Caught by %s!  The party would start knocked down." % who)
		_:
			show_message("A fight with %s would start." % who)


## Something found or got (Thiago, 6 Dec): the jingle, and a line in the
## text box at the bottom that waits for a press. Just what it is, with
## its name picked out (*...*): what it does is for the player to find in
## the menu.
func announce(text: String) -> void:
	Sfx.play("item_get", -3.0)
	await say("", text, "default", null)


func show_message(text: String, seconds := 2.5) -> void:
	_message.text = text
	_message_left = seconds
	_message.modulate.a = 1.0


## Walks through a door (or transitions from a scene/interaction when `from_scene` is true):
## fade out, swap rooms, fade in.
func go_to(path: String, entry_name: String, from_scene := false) -> void:
	if changing and not from_scene:
		return
	changing = true
	_set_frozen(true)
	if from_scene:
		talk_ui.clear()
		talk_ui.anchor = null
		talk_ui.bars = 0.0
		in_scene = false
	await _fade_to(1.0)
	if from_scene:
		camera.release_shot(true)
	_load_room(path, entry_name)
	if not _decor_holds_fade():
		await _fade_to(0.0)
		if not in_scene:
			_set_frozen(false)


func _load_room(path: String, entry_name: String) -> void:
	if room:
		remove_child(room)
		room.queue_free()
	room = (load(path) as PackedScene).instantiate() as FieldRoom
	room_path = path
	add_child(room)
	if tools:
		tools.clear()
	# The room's music (the same track carries on through doors) and ground.
	Sfx.music(room.music if music_hold == "" else ("" if music_hold == "none" else music_hold))
	Footsteps.ground = room.ground
	_env.background_color = room.background
	_env.ambient_light_color = room.ambient
	_env.ambient_light_energy = room.ambient_energy
	_sun.light_energy = room.sun_energy
	# Classic PS1 distance fog for outdoor rooms so extended terrain & vistas
	# dissolve smoothly into the sky instead of cutting off into a void.
	var outdoor := room.background.v > 0.25 and room.sun_energy > 0.2
	_env.fog_enabled = outdoor
	if outdoor:
		_env.fog_mode = Environment.FOG_MODE_DEPTH
		_env.fog_light_color = room.background
		_env.fog_light_energy = 1.0
		_env.fog_sun_scatter = 0.0
		_env.fog_aerial_perspective = 0.0
		_env.fog_density = 1.0
		_env.fog_depth_curve = 1.15
		_env.fog_depth_begin = 28.0
		_env.fog_depth_end = 92.0
	for door in room.doors():
		door.entered_by_leader.connect(_on_door)
	enemies = []
	for enemy in room.enemies():
		if FieldState.is_beaten(path, enemy.name):
			enemy.remove()  # beaten: gone until a save point
		else:
			enemies.append(enemy)
	for enemy in enemies:
		enemy.leader = leader
		enemy.touched.connect(func(e: FieldEnemy): engage(e, CAUGHT))
		enemy.spotted.connect(func(e: FieldEnemy):
			if stealth_caught_cb.is_valid():
				stealth_caught_cb.call(e)
			else:
				Sfx.play("counter_ready"))
	# A fight here was won: clear the room's constructs instead of leaving
	# static, uninteractable models standing in the field.
	if FieldState.flag(CONSTRUCTS_OFF + path):
		var kept: Array[FieldEnemy] = []
		for enemy in enemies:
			if enemy.is_construct():
				enemy.remove()
			else:
				kept.append(enemy)
		enemies = kept
	_last_entry = entry_name
	_ambient_next = {}
	if chatter_ui:
		stop_chatter()
	var spot := room.entry(entry_name)
	var at := spot.global_position if spot else Vector3.ZERO
	var face := spot.global_rotation.y if spot else 0.0
	if _solo_walker != null and is_instance_valid(_solo_walker):
		_solo_walker.place(at, face)
		leader = _solo_walker
		camera.target = _solo_walker
		for w in party:
			w.visible = false
			w.frozen = true
			w.collision_layer = 0
			w.collision_mask = 0
	else:
		place_party(at, face)
	# The room's own goings-on (the camp's scenes and people).
	var decor := room.get_node_or_null("Decor")
	if decor and decor.has_method("field_enter"):
		decor.call_deferred("field_enter", self)
	# Weapons away while exploring, everywhere (Thiago, 5 Dec): drawn for a
	# fight or a swing, put away after. (In a scene, as the scene left them.)
	if not in_scene:
		for walker in party:
			if walker.figure:
				Actor.sheathe(walker.figure, true)
		_drawn_left = 0.0
	camera.set_home(room.camera_yaw, room.camera_pitch, room.camera_distance)
	_doors_armed = false
	rooms_entered += 1
	if room.room_name != "":
		_banner.text = room.room_name
		_banner_left = 2.5
	if minimap != null:
		minimap.set_room(room, path)
	var is_harsh := room.has_meta("harsh_room") or (decor != null and decor.has_meta("harsh_room"))
	if is_harsh and not FieldState.flag("harsh_seen_" + path):
		FieldState.set_flag("harsh_seen_" + path)
		aurora_remark("harsh_room")
	room_changed.emit(path)


## The leader here, the followers lined up behind. (A follower that lands
## behind a wall or off the floor is moved to the leader: _settle_followers.)
## Some of the party leave (the walkers after the first `keep` go, and the
## state forgets them): Albert and Merlowe, sent back to the camp.
func part_ways(keep: int) -> void:
	while party.size() > keep:
		var w: FieldWalker = party.pop_back()
		w.queue_free()
	FieldState.keep_party(keep)

## Replaces the live follower FieldWalkers on the field to match a new party
## lineup (used by the Debug Combat Sandbox Roster Clerk), preserving Wyr on spot.
func rebuild_party(members: Array, member_names: Array, member_looks: Array) -> void:
	var at := leader.global_position if leader != null else Vector3.ZERO
	var face := leader.facing if leader != null else 0.0
	while party.size() > 1:
		var old_w: FieldWalker = party.pop_back()
		old_w.queue_free()
	FieldState.party = members.duplicate()
	FieldState.names = member_names.duplicate()
	FieldState.looks = member_looks.duplicate()
	FieldState.hp = []
	FieldState.ap = []
	for _m in FieldState.party:
		FieldState.hp.append(-1)
		FieldState.ap.append(-1)
	if leader != null and leader.figure != null:
		apply_member_weapon(leader.figure, 0)
	for i in range(1, FieldState.party.size()):
		var walker := FieldWalker.make(load(FieldState.party[i]), false)
		add_child(walker)
		if walker.figure and i < FieldState.names.size() and String(FieldState.names[i]) != "":
			walker.figure.display_name = String(FieldState.names[i])
		if not FieldState.look(i).is_empty():
			Npc.restyle(walker.figure, FieldState.look(i))
		Face.attach(walker.figure, walker.figure.class_id == "knight", false)
		walker.idle_ok = func(): return not in_scene and not changing
		walker.leader = leader
		walker.follow_distance = SPACING * i
		walker.slot = i - 1
		if walker.figure:
			apply_member_weapon(walker.figure, i)
			if room != null:
				Actor.sheathe(walker.figure, not room.dungeon)
		party.append(walker)
	if leader != null:
		leader.followers = party.size() - 1
		place_party(at, face)



## The entry the party last came in by (a Quick Save loads the room by it,
## then puts the party back on their spot).
func last_entry() -> String:
	return _last_entry


## Whether the game can be saved right now (the pause menu's Quick Save):
## not in a scene, between rooms, or with a fight starting.
func can_save() -> bool:
	return room != null and not changing and not in_scene and leader != null


func place_party(at: Vector3, face: float) -> void:
	leader.place(at, face)
	leader.lay_trail_behind(SPACING * party.size() + 1.0)
	for i in range(1, party.size()):
		var behind := FieldWalker.trail_point(leader, SPACING * i)
		party[i].place(behind + Vector3(0, 0.05, 0), face)
		party[i].hold_till_leader_moves = true
	_settle_frames = SETTLE_FRAMES


## Everyone where they were (after a fight): the leader on the first spot,
## the followers on theirs, the trail running through them.
## Temporarily swaps control to a solo character (e.g. Estar's stealth PoV in the Bandit Camp)
## while hiding and freezing the regular party. Any enemy detection triggers `on_caught`.
func begin_solo_pov(scene_path: String, at: Vector3, face: float, on_caught: Callable, solo_name := "") -> FieldWalker:
	if _solo_walker != null:
		end_solo_pov()
	_saved_leader = leader
	for w in party:
		w.frozen = true
		w.visible = false
		w.collision_layer = 0
		w.collision_mask = 0
	_solo_walker = FieldWalker.make(load(scene_path), true)
	add_child(_solo_walker)
	Face.attach(_solo_walker.figure, false, false)
	_solo_walker.idle_ok = func(): return not in_scene and not changing
	_solo_walker.place(at, face)
	_solo_walker.frozen = in_scene or changing
	if _solo_walker.figure:
		if solo_name != "":
			_solo_walker.figure.display_name = solo_name
			var s_idx := FieldState.names.find(solo_name)
			if s_idx >= 0:
				apply_member_weapon(_solo_walker.figure, s_idx)
		Actor.sheathe(_solo_walker.figure, true)
	leader = _solo_walker
	camera.target = _solo_walker
	if not camera.shot_on:
		camera.snap_to_target()
	stealth_caught_cb = on_caught
	for e in enemies:
		if is_instance_valid(e):
			e.leader = _solo_walker
			e.suspicion_seconds = 0.62
	return _solo_walker


## Restores control to the regular party after a solo PoV section.
func end_solo_pov() -> void:
	stealth_caught_cb = Callable()
	if _solo_walker != null and is_instance_valid(_solo_walker):
		_solo_walker.queue_free()
	_solo_walker = null
	if _saved_leader != null and is_instance_valid(_saved_leader):
		leader = _saved_leader
	_saved_leader = null
	for w in party:
		if is_instance_valid(w):
			w.visible = true
			w.collision_layer = 2
			w.collision_mask = 1
			w.frozen = in_scene or changing
	camera.target = leader
	if not camera.shot_on:
		camera.snap_to_target()
	for e in enemies:
		if is_instance_valid(e):
			e.leader = leader
			e.suspicion_seconds = 0.0


## Permanently adds a new party member to FieldState (if not already present) and spawns
## their live follower FieldWalker behind the leader.
func add_party_member(scene_path: String, member_name: String, look := {}) -> FieldWalker:
	if FieldState.names.has(member_name):
		var idx := FieldState.names.find(member_name)
		return party[idx] if idx < party.size() else null
	FieldState.party.append(scene_path)
	FieldState.looks.append(look)
	FieldState.names.append(member_name)
	FieldState.hp.append(-1)
	FieldState.ap.append(-1)
	var i := party.size()
	var walker := FieldWalker.make(load(scene_path), false)
	add_child(walker)
	if walker.figure:
		walker.figure.display_name = member_name
	if not look.is_empty():
		Npc.restyle(walker.figure, look)
	Face.attach(walker.figure, walker.figure.class_id == "knight", false)
	walker.idle_ok = func(): return not in_scene and not changing
	walker.leader = leader
	walker.follow_distance = SPACING * i
	walker.slot = i - 1
	walker.frozen = in_scene or changing
	if walker.figure:
		apply_member_weapon(walker.figure, i)
		Actor.sheathe(walker.figure, true)
	party.append(walker)
	leader.followers = party.size() - 1
	var behind := leader.global_position - leader.flat_forward() * (SPACING * i)
	walker.place(behind + Vector3(0, 0.05, 0), leader.facing)
	walker.hold_till_leader_moves = true
	return walker


func place_party_at(spots: Array, face: float) -> void:
	leader.place(spots[0], face)
	var back: Array = []
	for i in range(spots.size() - 1, 0, -1):
		back.append(spots[i])
	leader.lay_trail_through(back)
	for i in range(1, mini(party.size(), spots.size())):
		party[i].place(Vector3(spots[i]) + Vector3(0, 0.05, 0), face)
		party[i].hold_till_leader_moves = true
	_settle_frames = SETTLE_FRAMES


## Physics frames after placing the party before checking the followers
## (the room's collision shapes are only in place after a frame or two).
const SETTLE_FRAMES := 2
var _settle_frames := 0


## A follower behind a wall from the leader, or with no floor under it,
## joins the leader instead.
func _settle_followers() -> void:
	var space := get_world_3d().direct_space_state
	var chest := Vector3(0, 1.0, 0)
	for i in range(1, party.size()):
		var w := party[i]
		var blocked := not space.intersect_ray(PhysicsRayQueryParameters3D.create(leader.global_position + chest, w.global_position + chest, 1)).is_empty()
		var no_floor := space.intersect_ray(PhysicsRayQueryParameters3D.create(w.global_position + chest, w.global_position + Vector3(0, -2.0, 0), 1)).is_empty()
		if blocked or no_floor:
			w.place(leader.global_position + Vector3(0, 0.05, 0), leader.facing)
			settled.append(i)


func _leader_in(door: FieldDoor) -> bool:
	for shape in door.get_children():
		if shape is CollisionShape3D and (shape as CollisionShape3D).shape is BoxShape3D:
			var half: Vector3 = ((shape as CollisionShape3D).shape as BoxShape3D).size / 2.0 + Vector3(0.6, 2.0, 0.6)
			var p: Vector3 = (shape as Node3D).global_transform.affine_inverse() * leader.global_position
			return absf(p.x) <= half.x and absf(p.z) <= half.z
	return true


func _on_door(door: FieldDoor) -> void:
	if changing or not _doors_armed or door.to_room == "":
		return
	# (Only if the leader's really in it now: a body placed at a room's
	# entry can register a stale overlap from where it was a frame before.)
	if not _leader_in(door):
		return
	go_to(door.to_room, door.to_entry)


## What Confirm does in this room instead of swinging ("Throw" in the
## marble puzzle), or "" (the room's Decor: confirm_verb / on_confirm).
func _room_confirm_verb() -> String:
	if room == null or in_scene or changing:
		return ""
	var decor := room.get_node_or_null("Decor")
	return String(decor.call("confirm_verb", self)) if decor and decor.has_method("confirm_verb") else ""


## A small marker over whoever Confirm would talk to.
func _update_talk_marker(delta: float) -> void:
	talk_target = _find_talk_target() if leader else null
	if _talk_marker == null:
		_talk_marker = Props.node(self)
		_talk_marker.name = "TalkMarker"
		Props.box(_talk_marker, Vector3(0.16, 0.16, 0.16), Vector3.ZERO, Color(0.95, 0.8, 0.45), Vector3(45, 0, 45))
	_talk_marker.visible = talk_target != null
	if _talk_hint:
		var room_verb := _room_confirm_verb() if talk_target == null else ""
		_talk_hint.visible = talk_target != null or room_verb != ""
		if talk_target:
			# (Things say what you'd do with them: "Read", "Push"...)
			var verb = talk_target.get_meta("examine", "Talk")
			_talk_hint.text = Keybinds.fill("{confirm}: " + ("Look" if typeof(verb) == TYPE_BOOL else String(verb)))
		elif room_verb != "":
			_talk_hint.text = Keybinds.fill("{confirm}: " + room_verb)
	if talk_target:
		var top := 2.35 * talk_target.scale.y
		_talk_marker.global_position = talk_target.global_position + Vector3(0, top + 0.08 * sin(Time.get_ticks_msec() / 250.0), 0)
		_talk_marker.rotate_y(delta * 2.0)


## Pushing at the edge of the area (its "bounds"): a follower calls Wyr
## back, in a passing balloon (the game goes on).
func _wrong_way(delta: float) -> void:
	_remark_wait = maxf(_remark_wait - delta, 0.0)
	if _remark_left > 0.0:
		_remark_left -= delta
		if _remark_left <= 0.0 and talk_ui.remark:
			talk_ui.clear()
			talk_ui.remark = false
			talk_ui.anchor = null
			_look_ahead_all()
	if leader == null or in_scene or changing or party.size() < 2:
		_edge_push = 0.0
		return
	var pushing := leader.steer.length() > 0.5 and Vector2(leader.velocity.x, leader.velocity.z).length() < leader.walk_speed * 0.35 \
			and _near_bounds(leader.global_position)
	_edge_push = _edge_push + delta if pushing else 0.0
	if _edge_push >= EDGE_PUSH_SECONDS and _remark_wait <= 0.0:
		_edge_push = 0.0
		_remark_wait = REMARK_EVERY
		remark_wrong_way()


func _near_bounds(p: Vector3) -> bool:
	for n in get_tree().get_nodes_in_group("bounds"):
		var box := n as CSGBox3D
		if box == null or not room.is_ancestor_of(box):
			continue
		var local := box.global_transform.affine_inverse() * p
		var half := box.size / 2.0
		if absf(local.x) <= half.x + 1.0 and absf(local.z) <= half.z + 1.0:
			return true
	return false


## One of the others calls out (Albert or Merlowe, in turn).
func remark_wrong_way() -> void:
	var decor := room.get_node_or_null("Decor")
	var l: Array = decor.wrong_way_line(_remark_i) if decor and decor.has_method("wrong_way_line") \
			else [["", "That's not the way.", "default"], ["", "Wrong way, I think.", "default"]][_remark_i % 2]
	_remark_i += 1
	var who := party[1] if party.size() < 3 or _remark_i % 2 == 1 else party[2]
	for walker in party:
		if FieldState.member_name(party.find(walker)) == String(l[0]):
			who = walker
	remark(who.figure, String(l[0]), String(l[1]), String(l[2]))


## A passing remark in a balloon over someone: no stopping, no Confirm.
func remark(who: Combatant, speaker: String, line: String, voice := "default", seconds := 2.4, expression := "worried") -> void:
	if in_scene:
		return
	var body := who.get_node_or_null("Body") as Node3D
	var head := body.find_child("Head", true, false) as Node3D if body else null
	talk_ui.camera = camera
	talk_ui.anchor = head if head else who
	talk_ui.anchor_lift = 0.62 * (body.scale.y if body else 1.0) if head else 2.2
	talk_ui.remark = true
	talk_ui.say(line, voice, speaker)
	_remark_left = line.length() / CutsceneUI.TYPE_SPEED + seconds
	if Face.of(who):
		Face.of(who).show_expression(expression)
		Face.of(who).look_at_point(leader.global_position + Vector3(0, 1.4, 0))


# --- Small talk ---------------------------------------------------------------

## People chatting among themselves: each [who, line] in turn, in small
## balloons (no names), each staying a moment after it's typed. The game
## goes on; `chatting` people can't be talked to until it's over. Returns
## when it's done (or stopped by a scene or a conversation).
func chatter(lines: Array, chatting: Array = []) -> void:
	_chatter_id += 1
	var id := _chatter_id
	_chatter_running = true
	for c in chatting:
		if is_instance_valid(c):
			(c as Node).set_meta("chatting", true)
	for l in lines:
		while id == _chatter_id and talk_ui and talk_ui.text != "":
			await get_tree().process_frame
		if id != _chatter_id:
			break
		var who: Combatant = null
		var line_text := ""
		var voice := "default"
		var speaker := ""
		var expr := ""
		var allow_unanchored := false
		if l is Dictionary:
			who = l.get("who", null) as Combatant
			line_text = String(l.get("line", ""))
			voice = String(l.get("voice", "default"))
			speaker = String(l.get("speaker", ""))
			expr = String(l.get("expression", ""))
			allow_unanchored = true
		else:
			who = l[0] as Combatant
			line_text = String(l[1])
			if l.size() > 2:
				expr = String(l[2])
		if not allow_unanchored and not is_instance_valid(who):
			continue
		chatter_ui.camera = camera
		if is_instance_valid(who):
			var body := who.get_node_or_null("Body") as Node3D
			var head := body.find_child("Head", true, false) as Node3D if body else null
			chatter_ui.anchor = head if head else who
			chatter_ui.anchor_lift = 0.62 * (body.scale.y if body else 1.0) if head else 2.2
			if Face.of(who) and expr != "":
				Face.of(who).show_expression(expr)
		else:
			chatter_ui.anchor = null
		chatter_ui.say(line_text, voice, speaker)
		await get_tree().create_timer(line_text.length() / CutsceneUI.TYPE_SPEED + 1.8, false).timeout
		if id == _chatter_id:
			chatter_ui.clear()
			await get_tree().create_timer(0.35, false).timeout
	for c in chatting:
		if is_instance_valid(c):
			(c as Node).remove_meta("chatting")
	if id == _chatter_id:
		chatter_ui.clear()
		chatter_ui.anchor = null
		_chatter_running = false


func stop_chatter() -> void:
	_chatter_id += 1
	_chatter_running = false
	chatter_ui.clear()
	chatter_ui.anchor = null


## Small talk going on (between its lines too).
func chattering() -> bool:
	return _chatter_running or chatter_ui.text != ""


## Ambient small talk: the nearest person with lines ("ambient", a pool
## that rotates) says one when you come close, now and then.
func _ambient_chatter() -> void:
	if leader == null or in_scene or changing or chattering():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var best: Node3D = null
	var best_d := AMBIENT_RANGE
	for n in get_tree().get_nodes_in_group("talkable"):
		var c := n as Node3D
		if not c.visible or not c.has_meta("ambient") or c.has_meta("chatting"):
			continue
		if now < float(_ambient_next.get(c.get_instance_id(), 0.0)):
			continue
		var d := c.global_position.distance_to(leader.global_position)
		if d < best_d:
			best = c
			best_d = d
	if best == null:
		return
	var pool: Array = best.get_meta("ambient")
	if pool.is_empty():
		return
	var i := int(best.get_meta("ambient_i", 0))
	best.set_meta("ambient_i", i + 1)
	_ambient_next[best.get_instance_id()] = now + AMBIENT_COOLDOWN
	chatter([[best, pool[i % pool.size()]]])


# --- Scenes and talking on the field -----------------------------------------

## A scene starts on the field: the party stops, the letterbox comes in.
## (A room's decor runs its own scenes with these: say, the camera's
## hold_shot, Actor walks and gestures.)
## How fast the others walk over to Wyr for a scene (m/s).
const GATHER_PACE := 2.0


## gather: the others step up beside Wyr first (false when the scene places
## them itself, face_group: one walk, not two).
## (Thiago, 8 Dec) In a cutscene, whoever speaks stands still: no idle
## fidgets (they broke the scenes). A chat with someone on the field (no
## letterbox) keeps them. The ones stilled, freed at scene_end.
var scene_is_chat := false
var _stilled: Array = []


func scene_begin(letterbox := true, gather_party := true) -> void:
	in_scene = true
	scene_is_chat = not letterbox
	if letterbox:
		stop_chatter()
	talk_ui.remark = false
	_remark_left = 0.0
	var already_black := _fade != null and _fade.color.a >= 0.95
	var gather := 0.0
	if letterbox and gather_party and not already_black:
		gather = _gather_party()
	_set_frozen(true)
	for walker in party:
		walker.steer = Vector3.ZERO
	talk_ui.clear()
	talk_ui.camera = camera
	if letterbox:
		if already_black:
			# Screen is already black (post-battle / transition cutscene): snap bars ready.
			talk_ui.bars = 1.0
		else:
			var tween := create_tween()
			tween.tween_property(talk_ui, "bars", 1.0, 0.35)
			await tween.finished
			if gather > 0.35:
				await get_tree().create_timer(gather - 0.35 + 0.15).timeout


## For a story scene the others step up beside Wyr (Albert on the left,
## Merlowe on the right, a little behind), so they're in the shot when they
## speak. Where that spot's blocked, they stay where they are.
func _gather_party() -> float:
	var fwd := leader.flat_forward()
	var right := Vector3(-fwd.z, 0, fwd.x)
	var decor := room.get_node_or_null("Decor")
	var nav: FieldNav = decor.get("nav") if decor and "nav" in decor else null
	var nodes: Array = []
	var movers: Array = []
	for i in range(1, party.size()):
		var side := -1.0 if i == 1 else 1.0
		var spot := leader.global_position + right * side * 0.95 - fwd * 0.35
		if nav and nav.inside_obstacle(spot, 0.3):
			continue
		var walker := party[i]
		walker.velocity = Vector3.ZERO
		spot.y = walker.global_position.y
		var d := spot - walker.global_position
		d.y = 0.0
		if d.length() < 0.1:
			walker.facing = leader.facing
			continue
		# They walk over at a walking pace (their legs going: FieldWalker
		# measures tweened moves), turn to the front, and only then does
		# the talking start (they used to be dragged across in a blink.
		# Thiago, 23 Nov). Round anyone in the way (ScenePaths).
		var secs := clampf(d.length() / GATHER_PACE, 0.3, 2.5)
		nodes.append(walker)
		movers.append({"from": walker.global_position, "points": [spot], "speed": d.length() / secs, "delay": 0.0})
	if nodes.is_empty():
		return 0.0
	var longest := start_clear(nodes, movers)
	var face := leader.facing
	get_tree().create_timer(longest).timeout.connect(func():
		for w in nodes:
			if is_instance_valid(w):
				w.facing = face)
	return longest


## Distance / detour thresholds past which walk_party_to() briefly fades to
## black and places the party cleanly instead of slow-walking or snagging.
const WALK_FADE_DIST := 7.0
const WALK_FADE_FOLLOWER_DIST := 9.5
const WALK_FADE_DETOUR := 1.85


func _decor_holds_fade() -> bool:
	if room == null:
		return false
	var decor := room.get_node_or_null("Decor")
	return decor != null and decor.has_method("holds_fade_on_enter") and bool(decor.call("holds_fade_on_enter"))


## In a scene: the party walks over to `spot` (the leader along the room's
## walking grid if it has one, round things; the others falling in either
## side) and turns to face `face_at`. When `allow_fade` is true and the party
## is too far away or blocked by a long detour (or already on a black curtain),
## briefly fades and places everyone cleanly in formation.
func walk_party_to(spot: Vector3, face_at: Vector3, speed := 2.6, stagger := 0.25, allow_fade := false) -> void:
	var decor := room.get_node_or_null("Decor")
	var nav: FieldNav = decor.get("nav") if decor and "nav" in decor else null
	# Make sure the target spot itself isn't inside crates, walls, or a fuselage.
	if nav and nav.inside_obstacle(spot, 0.35):
		var off := spot - face_at
		off.y = 0.0
		var dist_ref := maxf(off.length(), 1.6)
		var base_dir := off.normalized() if off.length() > 0.05 else Vector3(0.0, 0.0, 1.0)
		for k in range(1, 13):
			var ang := deg_to_rad(25.0 * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0))
			var cand := face_at + base_dir.rotated(Vector3.UP, ang) * dist_ref
			cand.y = spot.y
			if not nav.inside_obstacle(cand, 0.35):
				spot = cand
				break
	var path: Array = [spot]
	if nav:
		path = nav.route(leader.global_position, spot)
	var fwd := face_at - spot
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else leader.flat_forward()
	var right := Vector3(-fwd.z, 0, fwd.x)
	var direct_dist := Vector2(spot.x - leader.global_position.x, spot.z - leader.global_position.z).length()
	var path_len := 0.0
	var prev := leader.global_position
	for p in path:
		path_len += Vector2(Vector3(p).x - prev.x, Vector3(p).z - prev.z).length()
		prev = Vector3(p)
	var follower_spots: Array[Vector3] = []
	var max_follower_d := 0.0
	for i in range(1, party.size()):
		var side := -1.0 if i == 1 else 1.0
		var place := spot + right * side * 0.95 - fwd * 0.4
		if nav and nav.inside_obstacle(place, 0.3):
			place = spot + right * side * 0.45 - fwd * 1.1  # (no room beside: just behind)
		if nav and nav.inside_obstacle(place, 0.3):
			place = spot - fwd * (0.75 * float(i))
		place.y = party[i].global_position.y
		follower_spots.append(place)
		max_follower_d = maxf(max_follower_d, Vector2(place.x - party[i].global_position.x, place.z - party[i].global_position.z).length())

	var already_black := _fade != null and _fade.color.a >= 0.95
	var too_far := path_len > WALK_FADE_DIST or max_follower_d > WALK_FADE_FOLLOWER_DIST \
			or (direct_dist > 2.2 and path_len > direct_dist * WALK_FADE_DETOUR)
	if already_black or (allow_fade and too_far):
		if not already_black:
			await _fade_to(1.0, 0.22)
		var face := atan2(-fwd.x, -fwd.z)
		leader.place(Vector3(spot.x, leader.global_position.y, spot.z), face)
		leader._heading = leader.flat_forward()
		leader.lay_trail_behind(SPACING * party.size() + 1.0)
		if leader.figure and leader.figure.anim:
			leader.figure.anim.speed_override = -1.0
		for i in range(1, party.size()):
			var w := party[i]
			w.place(follower_spots[i - 1], face)
			w.hold_till_leader_moves = true
			if w.figure and w.figure.anim:
				w.figure.anim.speed_override = -1.0
		if not camera.shot_on:
			camera.snap_to_target()
		await get_tree().process_frame
		if not already_black:
			await _fade_to(0.0, 0.22)
		return

	var walkers: Array = []
	for walker in party:
		walker.velocity = Vector3.ZERO
		if walker.figure and walker.figure.anim:
			walker.figure.anim.speed_override = speed
		walkers.append(walker)
	# The leader, corner by corner; the others to their places beside the
	# leader's spot, a moment after. Nobody walks through anybody
	# (ScenePaths: round them, or wait, or someone standing steps aside).
	var total := path_len / maxf(speed, 0.1)
	var min_follower_spd := maxf(speed * 0.85, 2.2)
	var movers: Array = [{"from": leader.global_position, "points": path.map(func(p): return Vector3(p.x, leader.global_position.y, p.z)), "speed": speed, "delay": 0.0}]
	for i in range(1, party.size()):
		var place: Vector3 = follower_spots[i - 1]
		var route: Array = nav.route(party[i].global_position, place) if nav else [place]
		route = route.map(func(p): return Vector3(p.x, place.y, p.z))
		var f_len := 0.0
		var f_prev := party[i].global_position
		for rp in route:
			f_len += Vector2(Vector3(rp).x - f_prev.x, Vector3(rp).z - f_prev.z).length()
			f_prev = Vector3(rp)
		var f_spd := clampf(f_len / maxf(total, 0.35), min_follower_spd, 4.8)
		if party[i].figure and party[i].figure.anim:
			party[i].figure.anim.speed_override = f_spd
		movers.append({"from": party[i].global_position, "points": route, "speed": f_spd, "delay": stagger * i})
	await walk_clear(party.map(func(w): return w as Node3D), movers)
	var turning := 0.0
	for walker in walkers:
		if walker.figure and walker.figure.anim:
			walker.figure.anim.speed_override = -1.0
		turning = maxf(turning, face_toward(walker.figure, face_at))
	if turning > 0.0:
		await get_tree().create_timer(turning).timeout
	# Keep followers settled in their new formation until the player moves again
	# (prevents sliding back onto a stale pre-scene trail when scene_end() runs).
	leader._heading = leader.flat_forward()
	leader.lay_trail_behind(SPACING * party.size() + 1.0)
	for i in range(1, party.size()):
		party[i].hold_till_leader_moves = true


## In a scene with a group (Thiago, 6 Dec): the party walks over to stand
## in a row facing them, a conversation's distance away, so everyone's in
## view of everyone; those standing in the group turn to the party. From
## the side the party's on (or the nearest open floor to it).
func face_group(people: Array, distance := 2.6, speed := 3.6) -> void:
	var centre := Vector3.ZERO
	for c in people:
		centre += (c as Node3D).global_position
	centre /= maxf(people.size(), 1)
	var away := leader.global_position - centre
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -leader.flat_forward()
	var decor := room.get_node_or_null("Decor")
	var nav: FieldNav = decor.get("nav") if decor and "nav" in decor else null
	var spot := centre + away * distance
	if nav and nav.inside_obstacle(spot, 0.4):
		# Round the group a little at a time to open floor.
		for k in range(1, 9):
			var turned := away.rotated(Vector3.UP, deg_to_rad(20.0 * ((k + 1) / 2) * (1 if k % 2 == 1 else -1)))
			if not nav.inside_obstacle(centre + turned * distance, 0.4):
				spot = centre + turned * distance
				break
	spot.y = leader.global_position.y
	# (Thiago, 6 Dec: it took a while.) A brisk walk, everyone at once.
	await walk_party_to(spot, Vector3(centre.x, spot.y, centre.z), speed, 0.08, true)
	var party_mid := Vector3.ZERO
	for w in party:
		party_mid += w.global_position
	party_mid /= party.size()
	for c in people:
		if not (c as Node3D).has_meta("lying"):
			face_toward(c, party_mid)


## Walks people (FieldWalkers or figures) along their planned paths
## (ScenePaths movers, one each, in the same order) so nobody goes through
## anybody, anyone else standing about included (they step aside if they
## must). Returns when everyone's there.
func walk_clear(nodes: Array, movers: Array) -> void:
	await get_tree().create_timer(start_clear(nodes, movers) + 0.05).timeout


## walk_clear, without waiting: returns how long it takes.
func start_clear(nodes: Array, movers: Array) -> float:
	var standing: Array = []
	var still: Array = []
	for c in standing_figures(nodes):
		standing.append(c)
		still.append(c.global_position)
	var decor := room.get_node_or_null("Decor") if room else null
	var nav: FieldNav = decor.get("nav") if decor and "nav" in decor else null
	var free := (func(p: Vector3) -> bool: return not nav.inside_obstacle(p, 0.3)) if nav else Callable()
	for a in ScenePaths.plan(movers, still, free):
		var c: Node3D = standing[a[0]]
		if c is Combatant:
			Actor.walk(c as Combatant, a[1], 0.6)
		else:
			c.create_tween().tween_property(c, "global_position", a[1], 0.6)
	var longest := 0.0
	for i in nodes.size():
		ScenePaths.run(nodes[i], movers[i])
		longest = maxf(longest, ScenePaths.duration(movers[i]))
	return longest


## Everyone standing about in the room who isn't one of `moving`: the
## party's figures and the room's people (visible, not lying down).
func standing_figures(moving: Array) -> Array:
	var out: Array = []
	var skip: Array = []
	for n in moving:
		skip.append(n)
		if n is FieldWalker:
			skip.append((n as FieldWalker).figure)
	for w in party:
		if not w in skip:
			out.append(w)
	if room:
		for c in room.find_children("*", "Combatant", true, false):
			var fig := c as Combatant
			if fig in skip or not fig.is_visible_in_tree() or fig.has_meta("lying") or c.get_parent() is FieldWalker:
				continue
			if fig.get_parent() is FieldEnemy:
				continue
			out.append(fig)
	return out


## A shot framing everyone in a conversation (points: who's in it), from
## the open side (`from` a rough direction: the camp's south by default).
func frame(points: Array, seconds := 0.8, from := Vector3(0, 0, 1)) -> void:
	var center := Vector3.ZERO
	for p in points:
		center += Vector3(p)
	center /= maxf(points.size(), 1)
	var spread := 0.0
	for p in points:
		spread = maxf(spread, Vector2(Vector3(p).x - center.x, Vector3(p).z - center.z).length())
	# Look across the group's long side.
	var a: Vector3 = points[0]
	var b: Vector3 = points[points.size() - 1]
	var across := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := Vector3(-across.z, 0, across.x).normalized() if across.length() > 0.3 else from.normalized()
	if side.dot(from) < 0.0:
		side = -side
	side = (side + from.normalized() * 0.6).normalized()
	var dist := spread * 1.7 + 3.4
	var look := center + Vector3(0, 1.0, 0)
	var pos := center + side * dist + Vector3(0, spread * 0.5 + 2.3, 0)
	# Check the shot: pull back until everyone (head and feet) is in it.
	var keep := camera.global_transform
	var vp := get_viewport().get_visible_rect().size
	for k in 8:
		pos = center + side * dist + Vector3(0, spread * 0.5 + 2.3 + k * 0.3, 0)
		camera.global_transform = Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
		var all_in := true
		for p in points:
			for h in [0.1, 2.2]:
				var q := Vector3(p) + Vector3(0, h, 0)
				var s := camera.unproject_position(q)
				if camera.is_position_behind(q) or s.x < vp.x * 0.06 or s.x > vp.x * 0.94 or s.y < vp.y * 0.2 or s.y > vp.y * 0.86:
					all_in = false
		if all_in:
			break
		dist *= 1.25
	camera.global_transform = keep
	camera.hold_shot(pos, look, seconds)


## Where everyone in the party stands (for framing).
func party_points() -> Array:
	var out: Array = []
	for walker in party:
		out.append(walker.global_position)
	return out


## The scene's over: the bars go, the camera follows the party again.
func scene_end() -> void:
	if not is_inside_tree() or _leaving_to_battle:
		return
	gaze_hold = null
	for c in _stilled:
		if is_instance_valid(c):
			(c as Node).remove_meta(IdlePoses.STILL)
	_stilled.clear()
	talk_ui.clear()
	talk_ui.anchor = null
	var already_black := _fade != null and _fade.color.a >= 0.90
	if camera.shot_on and not already_black and camera.needs_fade_on_release():
		# Far cutscene camera exit: fade cleanly to black while lowering the bars,
		# snap back to Wyr behind the curtain, then fade back in.
		var out_tw := create_tween().set_parallel(true)
		out_tw.tween_property(_fade, "color:a", 1.0, 0.18).set_trans(Tween.TRANS_SINE)
		if talk_ui.bars > 0.0:
			out_tw.tween_property(talk_ui, "bars", 0.0, 0.18)
		await out_tw.finished
		camera.release_shot(true)
		await get_tree().process_frame
		await _fade_to(0.0, 0.22)
	else:
		if talk_ui.bars > 0.0:
			var tween := create_tween()
			tween.tween_property(talk_ui, "bars", 0.0, 0.35)
			await tween.finished
		camera.release_shot(already_black)
	_set_frozen(false)
	in_scene = false
	_look_ahead_all()
	_put_away_after_scene()


## A scene over and no fight straight after: weapons a scene drew go away
## (Thiago, 6 Dec: Albert and Merlowe kept theirs out after the chase).
func _put_away_after_scene() -> void:
	if not is_inside_tree() or _leaving_to_battle:
		return
	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(self) or not is_inside_tree() or _leaving_to_battle or in_scene or changing or keep_drawn or leader == null or leader.frozen:
		return
	for i in party.size():
		var fig: Combatant = party[i].figure
		if fig and not Actor.is_sheathed(fig):
			Actor.draw_weapon(fig, false, 0.5)
			await get_tree().create_timer(0.12).timeout
			if not is_instance_valid(self) or in_scene or changing:
				return


## Everyone stops looking at whoever was talking: heads straight again,
## faces back to neutral (the party and the people around).
func _look_ahead_all() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var people: Array = []
	for walker in party:
		people.append(walker.figure)
	people += get_tree().get_nodes_in_group("talkable")
	for c in people:
		if is_instance_valid(c) and (c as Node).is_inside_tree() and Face.of(c):
			Face.of(c).look_ahead()
			Face.of(c).show_expression("neutral")


## A line on the field: `who` (a figure, if on screen) shows the expression
## and gestures; everyone near turns to look at them.
## While set (a point), everyone in a scene keeps looking there, the one
## talking too (something they can't take their eyes off: the Mysterious
## Door opening). Cleared at the scene's end.
var gaze_hold: Variant = null


## Everyone near (the party, people about) looks at a point and keeps
## looking (gaze_hold), turning to face it.
func hold_gaze(at: Vector3) -> void:
	gaze_hold = at
	var watchers: Array = []
	for walker in party:
		watchers.append(walker.figure)
	for n in get_tree().get_nodes_in_group("talkable") + get_tree().get_nodes_in_group("hunter"):
		watchers.append(n)
	for c in watchers:
		if is_instance_valid(c) and c is Combatant and (c as Node3D).global_position.distance_to(at) < 25.0:
			if not c.has_meta("no_turn"):  # (lying down, or hurt: the head only)
				face_toward(c, at)
			if Face.of(c):
				Face.of(c).look_at_point(at)


func say(speaker: String, line: String, voice := "default", who: Combatant = null, expression := "neutral") -> void:
	if who and in_scene and not scene_is_chat and not who.has_meta(IdlePoses.STILL):
		who.set_meta(IdlePoses.STILL, true)
		_stilled.append(who)
	if who:
		var face := Face.of(who)
		if face:
			face.show_expression(expression)
			if gaze_hold != null:
				face.look_at_point(gaze_hold)
			else:
				face.look_ahead()
		if who.class_id != "knight" and not who.has_meta("holding"):
			Actor.gesture(who, Actor.TALK)  # (not with a lantern or a tool in hand)
		if gaze_hold == null:
			look_at_speaker(who)
	# A balloon over their head (off screen, or nobody: the bottom bar).
	talk_ui.anchor = null
	if who:
		var body := who.get_node_or_null("Body") as Node3D
		var head := body.find_child("Head", true, false) as Node3D if body else null
		talk_ui.anchor = head if head else who
		talk_ui.anchor_lift = 0.62 * (body.scale.y if body else 1.0) if head else 2.2
	await talk_ui.say(line, voice, speaker)
	talk_ui.clear()


## The party (and anyone else with a face nearby) turns to look at someone.
func look_at_speaker(who: Node3D) -> void:
	var at := who.global_position + Vector3(0, 1.5 * who.scale.y, 0)
	var watchers: Array = []
	for walker in party:
		watchers.append(walker.figure)
	for n in get_tree().get_nodes_in_group("talkable"):
		watchers.append(n)
	for c in watchers:
		if c != who and is_instance_valid(c) and (c as Node3D).global_position.distance_to(who.global_position) < 9.0:
			var face := Face.of(c)
			if face:
				face.look_at_point(at)


## Turns someone (a field walker's figure or an NPC) to face a point.
func face_toward(c: Node3D, at: Vector3) -> float:
	var d := at - c.global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return 0.0
	var yaw := atan2(-d.x, -d.z)
	# A turn in place, at a turning pace (Thiago, 6 Dec: slowly, on the
	# spot, feet shuffling round), not a snap.
	var fig: Combatant = c as Combatant
	var walker_of: FieldWalker = null
	for walker in party:
		if walker.figure == c or walker == c:
			walker_of = walker
			fig = walker.figure
	var from: float = walker_of.facing if walker_of else c.rotation.y
	var turn := wrapf(yaw - from, -PI, PI)
	if absf(turn) < 0.02:
		return 0.0
	var secs := turn_seconds(turn)
	var tween := c.create_tween()
	if walker_of:
		tween.tween_method(func(a: float):
			walker_of.facing = a
			if walker_of.figure:
				walker_of.figure.rotation.y = a, from, from + turn, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		tween.tween_property(c, "rotation:y", from + turn, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Little steps round, for a real turn (not lying or sitting).
	if fig and fig.anim and absf(turn) > 0.6 and not fig.anim.still and not fig.has_meta("seated") and not fig.has_meta("lying"):
		fig.anim.speed_override = 0.9
		tween.tween_callback(func():
			if is_instance_valid(fig) and fig.anim and is_equal_approx(fig.anim.speed_override, 0.9):
				fig.anim.speed_override = -1.0)
	return secs


## How long a turn in place takes: about a quarter second for a glance
## round, up to 0.8 s for turning right about.
static func turn_seconds(turn: float) -> float:
	return clampf(absf(turn) / (PI * 1.25), 0.2, 0.8)


## Talking to someone (Confirm, outside dungeons), or looking at something
## (a sign, a cart: "examine" meta, in dungeons too): their "on_talk" plays
## (a Callable that awaits its lines), framed like a scene.
func _talk_to(who: Node3D) -> void:
	if not who.has_meta("examine"):
		stop_chatter()
	var talk: Callable = who.get_meta("on_talk")
	await scene_begin(false)  # a chat: no letterbox
	var was_facing := who.rotation.y
	# (Things don't turn round; nor does someone lying down or hurt, who
	# only turns their head: "no_turn".)
	var thing := not (who is Combatant) or who.has_meta("examine") or who.has_meta("no_turn")
	# Traversal helpers (FieldLadder / FieldLedge) control the leader's exact facing;
	# don't launch a competing face_toward tween that spins Wyr away from the rungs.
	if not who.has_meta("traverse"):
		face_toward(leader, who.global_position)
	if not thing:
		face_toward(who, leader.global_position)
	var prev_room := room
	if who.has_meta("save_terminal") and not who.has_meta("inn") and not (who is Combatant) and not CampTalks.next_ready("terminal").is_empty():
		await _run_terminal_menu(talk)
	else:
		await talk.call(self)
	if not is_inside_tree() or _leaving_to_battle or room != prev_room:
		return
	await scene_end()
	# Back to what they were doing, facing the way they were (unless the
	# talk sent them somewhere: then they face where they went).
	if is_instance_valid(who) and not thing and not who.has_meta("to_seat"):
		var tween := who.create_tween()
		tween.tween_property(who, "rotation:y", who.rotation.y + wrapf(was_facing - who.rotation.y, -PI, PI), 0.45)


## The nearest talkable person in front of the leader, close enough (in a
## dungeon only things to look at: Confirm swings otherwise).
func _find_talk_target() -> Node3D:
	if room == null or in_scene or changing:
		return null
	var best: Node3D = null
	var best_d := TALK_REACH
	var ahead := leader.flat_forward()
	for n in get_tree().get_nodes_in_group("talkable"):
		var c := n as Node3D
		if not c.visible or not c.has_meta("on_talk") or c.has_meta("chatting"):
			continue  # (busy talking among themselves: not yet)
		if room.dungeon and not c.has_meta("examine"):
			continue
		var d := c.global_position - leader.global_position
		if absf(d.y) > 1.25:
			continue
		d.y = 0.0
		if d.length() < best_d and (d.length() < 0.8 or ahead.dot(d.normalized()) > 0.35):
			best = c
			best_d = d.length()
	return best


func _set_frozen(on: bool) -> void:
	changing = on
	camera.locked = on
	if _solo_walker != null and is_instance_valid(_solo_walker):
		_solo_walker.frozen = on
		for walker in party:
			walker.frozen = true
	else:
		for walker in party:
			walker.frozen = on
	# Only scenes (cutscenes, talks, Save Terminal menus: in_scene) hold the
	# enemies and reset their alerts. The Tool Ring and the Winch-Hook's moves
	# freeze the party too, but must not end a chase (Claude, 18 Dec).
	for enemy in enemies:
		if is_instance_valid(enemy):
			if on and (not in_scene or enemy.calm_left >= 100.0):
				continue
			enemy.set_scene_frozen(on)


## Brief non-blocking black blink for jarring cutscene camera cuts/whips.
## Uses its own `_cam_fade` overlay so it never fights room or scene `_fade_to()`.
func _camera_cut_fade(on_black: Callable, fade_out := 0.16, fade_in := 0.22) -> void:
	if _cam_fade == null or not is_inside_tree():
		if on_black.is_valid():
			on_black.call()
		return
	if _cam_fade_tween != null and _cam_fade_tween.is_valid():
		_cam_fade_tween.kill()
	_cam_fade_tween = create_tween()
	_cam_fade_tween.tween_property(_cam_fade, "color:a", 1.0, maxf(fade_out, 0.01)).set_trans(Tween.TRANS_SINE)
	_cam_fade_tween.tween_callback(func() -> void:
		if on_black.is_valid():
			on_black.call())
	_cam_fade_tween.tween_interval(0.03)
	_cam_fade_tween.tween_property(_cam_fade, "color:a", 0.0, maxf(fade_in, 0.01)).set_trans(Tween.TRANS_SINE)


func _fade_to(alpha: float, seconds := FADE) -> void:
	if is_equal_approx(_fade.color.a, alpha):
		return
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", alpha, maxf(seconds, 0.01))
	await tween.finished


# --- Fights ----------------------------------------------------------------

## Whether field enemy `e` should join fight `f` initiated by touching `touched`.
static func joins_fight(f: FieldFight, e: FieldEnemy, touched: FieldEnemy) -> bool:
	if e == null or e.gone or e.fighter_scene == null:
		return false
	if e == touched:
		return true
	if f.circular:
		var flat_d := Vector2(e.global_position.x - f.circle_center.x, e.global_position.z - f.circle_center.z).length()
		return flat_d <= f.circle_radius + 3.0 and absf(e.global_position.y - f.circle_center.y) <= 2.0
	if f.platform_escape or f.platform_lethal:
		var deck_rect: Rect2 = f.area.grow(1.0)
		return deck_rect.has_point(Vector2(e.global_position.x, e.global_position.z)) and absf(e.global_position.y - f.platform_y) < 1.0
	return true


## Everything the battle needs, a short transition, then the battle scene.
func _start_fight(enemy: FieldEnemy, how: String) -> void:
	var f := _new_fight(how, enemy.global_position if enemy else leader.global_position)
	for e in enemies:
		if not joins_fight(f, e, enemy):
			continue
		if e == enemy and how == CAUGHT:
			f.catcher = f.enemies.size()
		f.enemies.append({"scene": e.fighter_scene.resource_path, "pos": e.global_position, "facing": e.facing, "name": String(e.name)})
	await _to_battle(f)


## A set fight a scene starts (no field enemy touched): `list` is the
## enemies ([{scene, pos, facing, name, ...}], see FieldFight), `opts` the
## fight's settings: kind, allies_hold, can_escape (default false).
func start_set_fight(list: Array, opts := {}) -> void:
	var enemy_anchor := leader.global_position
	if not list.is_empty():
		var sum := Vector3.ZERO
		for e in list:
			sum += Vector3(e.get("pos", leader.global_position))
		enemy_anchor = sum / float(list.size())
	var f := _new_fight(String(opts.get("how", NORMAL)), enemy_anchor)
	if bool(opts.get("solo_leader", false)) and f.party.size() > 1:
		f.party = [f.party[0]]
	for e in list:
		f.enemies.append(e)
	f.can_escape = bool(opts.get("can_escape", false))
	f.kind = String(opts.get("kind", ""))
	f.allies_hold = bool(opts.get("allies_hold", false))
	f.boss = bool(opts.get("boss", false))
	f.defeat = String(opts.get("defeat", ""))
	f.defeat_lines = Array(opts.get("defeat_lines", []))
	f.defeat_voice = String(opts.get("defeat_voice", "default"))
	await _to_battle(f)


func _new_fight(how: String, enemy_anchor := Vector3.INF) -> FieldFight:
	_set_frozen(true)
	for e in enemies:
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var f := FieldFight.new()
	f.room_path = room_path
	var plat_node: Node3D = null
	var lp_check := leader.global_position
	for pn in get_tree().get_nodes_in_group("battle_platform"):
		if not room.is_ancestor_of(pn) or not (pn is Node3D):
			continue
		var py := float(pn.get_meta("platform_y", 0.0))
		var prect: Rect2 = pn.get_meta("platform_rect", Rect2())
		if absf(lp_check.y - py) < 0.85 and prect.grow(0.4).has_point(Vector2(lp_check.x, lp_check.z)):
			plat_node = pn as Node3D
			break
	if plat_node != null:
		var prect: Rect2 = plat_node.get_meta("platform_rect", Rect2())
		f.circular = false
		f.area = prect.grow(-0.25)
		f.platform_y = float(plat_node.get_meta("platform_y", 0.0))
		f.platform_lethal = bool(plat_node.get_meta("lethal_edges", false))
		f.platform_escape = not f.platform_lethal
		f.obstacles = room.battle_obstacles(f.area, Vector3.ZERO, 0.0, f.platform_y)
	elif room.open_battle_radius > 0.0:
		var r := room.open_battle_radius_for(party.size())
		var lp := leader.global_position
		var ep := enemy_anchor if enemy_anchor != Vector3.INF else lp
		var anchor := (lp + ep) * 0.5
		anchor.y = lp.y
		var resolved := room.resolve_open_arena(anchor, r, [lp, ep])
		f.circular = true
		f.circle_center = Vector3(resolved["center"])
		f.circle_radius = float(resolved["radius"])
		f.area = Rect2(f.circle_center.x - f.circle_radius, f.circle_center.z - f.circle_radius, f.circle_radius * 2.0, f.circle_radius * 2.0)
		f.obstacles = room.battle_obstacles(f.area, f.circle_center, f.circle_radius)
	else:
		f.area = room.battle_area
		f.obstacles = room.battle_obstacles()
	f.how = how
	for i in party.size():
		f.party.append({"scene": FieldState.party[i], "pos": party[i].global_position, "facing": party[i].facing,
				"hp": int(FieldState.hp[i]) if i < FieldState.hp.size() else -1,
				"look": FieldState.look(i), "name": FieldState.member_name(i)})
	f.pouch = FieldState.pouch.duplicate()
	f.exits = room.exits()
	var decor_n := room.get_node_or_null("Decor")
	if decor_n != null and decor_n.has_method("extra_battle_exits"):
		var extra: Array = decor_n.call("extra_battle_exits", f.area, f.platform_y)
		for ex in extra:
			f.exits.append(ex)
	if plat_node != null and f.platform_lethal:
		var deck_exits: Array = []
		for ex in f.exits:
			var ep: Vector3 = Vector3(ex["pos"])
			if absf(ep.y - f.platform_y) < 2.4 and f.area.grow(1.5).has_point(Vector2(ep.x, ep.z)):
				deck_exits.append(ex)
		if not deck_exits.is_empty():
			f.exits = deck_exits
	f.lock_steering = not FieldState.steer_unlocked
	f.aurora = FieldState.flag("aurora")
	f.camera_yaw = camera.yaw
	f.camera_pitch = camera.pitch
	return f


func _to_battle(f: FieldFight) -> void:
	_leaving_to_battle = true
	Sfx.stop_music()
	Sfx.play("draw_blade")
	# Weapons out as the fight starts (Thiago, 5 Dec).
	_drawn_left = 0.0
	var drawing := false
	for walker in party:
		if walker.figure and Actor.is_sheathed(walker.figure):
			Actor.draw_weapon(walker.figure, true, 0.4)
			drawing = true
	if drawing:
		await get_tree().create_timer(0.3).timeout
	var transition := FieldTransition.new()
	transition.seconds = TRANSITION
	_fade.get_parent().add_child(transition)
	await transition.finished
	BattleArena.field_fight = f
	BattleArena.tutorial_mode = false
	BattleArena.boss_rush_mode = false
	get_tree().change_scene_to_file("res://scenes/battle/battle_arena.tscn")


## Wyr's gear as the story stands: the helmet and shield broken by the fall
## (the Compound), then Aurora on their arm.
static func wyr_gear(fig: Combatant) -> void:
	if FieldState.flag("compound_fell"):
		WyrGear.break_gear(fig)
	if FieldState.flag("helmet_off"):
		WyrGear.remove_helmet(fig)
	if FieldState.flag("aurora"):
		WyrGear.aurora_arm(fig)


## Applies party slot `i`'s equipped 3D weapon model (guests without custom
## equipment stay on their own restyled weapon, e.g. Albert's spellbook).
static func apply_member_weapon(fig: Combatant, i: int) -> void:
	if fig == null:
		return
	var eq := FieldState.equipped_of(i, fig.class_id)
	var weapon_id := String(eq.get("weapon", ""))
	if weapon_id != "":
		Figure.apply_weapon(fig, weapon_id)


## Refreshes live 3D weapon models on every field walker and menu card after
## equipping gear in EquipmentWindow or a town ShopWindow.
func refresh_party_weapons() -> void:
	for i in party.size():
		if party[i] != null and is_instance_valid(party[i]):
			apply_member_weapon(party[i].figure, i)
	if field_menu != null and is_instance_valid(field_menu):
		field_menu.refresh_card_weapons()


## Back from a fight: the party's HP and pouch, the beaten enemies, and
## where the party stands now.
## Flag (+ the room's path): a fight in that room was won, so its
## automatons and sentries are switched off (Thiago, 5 Dec).
const CONSTRUCTS_OFF := "constructs_off:"


func _resume(f: FieldFight) -> void:
	for n in f.beaten:
		FieldState.beaten[FieldState.enemy_id(f.room_path, n)] = true
	FieldState.pouch = f.pouch.duplicate()
	FieldState.experience += f.experience
	if f.kind != "" and f.outcome == "victory":
		FieldState.set_flag("won_" + f.kind)  # (set fights: the room knows it's done)
	if f.outcome == "victory":
		# The room's constructs switch off once a fight there is won.
		FieldState.set_flag(CONSTRUCTS_OFF + f.room_path)
	if f.kind == "hunters" and f.hunters_result != "":
		# (The room's decor plays what comes after.)
		FieldState.set_flag("hunters_fought")
		FieldState.set_flag("hunters_" + f.hunters_result)
	for i in mini(f.party_hp.size(), FieldState.hp.size()):
		var hp := int(f.party_hp[i])
		FieldState.hp[i] = maxi(hp, 1)  # a downed member comes round after the fight
	if f.outcome == "victory":
		for drop_item in f.drops:
			FieldState.add_pouch_item(String(drop_item), 1)
	match f.outcome:
		"defeat":
			for i in FieldState.hp.size():
				FieldState.hp[i] = -1
			_load_room(FieldState.respawn_room, FieldState.respawn_entry)
			show_message("The party comes to, back at the entrance." if FieldState.respawn_room == start_room else "The party comes to at the save point.")
		"escaped":
			_load_room(f.room_path, "")
			if f.has_escape_pos:
				place_party(f.escape_pos, f.escape_facing)
			else:
				var exit: Dictionary = f.exits[clampi(f.exit_index, 0, f.exits.size() - 1)] if not f.exits.is_empty() else {}
				if not exit.is_empty():
					place_party(Vector3(exit["inside"]), float(exit["facing"]))
			for e in enemies:
				e.calm_left = ESCAPE_CALM
			show_message("Escaped!")
		_:
			_load_room(f.room_path, "")
			if f.party_pos.size() == party.size():
				place_party_at(f.party_pos, f.leader_facing)
			else:
				place_party(f.leader_pos, f.leader_facing)
	last_fight = f
	if f.outcome != "defeat":
		_put_away_after_fight()
		if f.wyr_parries >= 2:
			aurora_remark("parry_chain")


## Back from a fight won or escaped: weapons still out, put away after a
## breath (Thiago, 5 Dec), also when a scene follows straight on (6 Dec:
## they kept them out through it), unless the scene says there's still
## danger (`keep_drawn`).
var keep_drawn := false
func _put_away_after_fight() -> void:
	for walker in party:
		if walker.figure:
			Actor.sheathe(walker.figure, false)
	await get_tree().create_timer(0.9).timeout
	for i in party.size():
		if not is_instance_valid(self) or changing or keep_drawn:
			return
		var fig: Combatant = party[i].figure
		if fig and not Actor.is_sheathed(fig):
			Actor.draw_weapon(fig, false, 0.5)
		await get_tree().create_timer(0.15).timeout


## After escaping: seconds the room's enemies can't notice the party.
const ESCAPE_CALM := 4.0
## The fight that just ended (tests).
var last_fight: FieldFight = null
## Followers moved to the leader by _settle_followers (tests).
var settled: Array = []


# --- Camp Talks, Save Terminal Failsafe & Aurora Field Remarks ----------------

## Fires one of Aurora's non-blocking bracer remarks (gated by 45s cooldown and Act 2 lockout).
func aurora_remark(key: String, force := false) -> void:
	if FieldState.flag("act2_aurora_lost") or not FieldState.flag("aurora"):
		return
	if not CampTalks.FIELD_REMARKS.has(key):
		return
	if in_scene or changing:
		_pending_aurora_remark = key
		return
	if not force and _aurora_remark_wait > 0.0:
		return
	if leader == null or leader.figure == null:
		return
	_aurora_remark_wait = 45.0
	remark(leader.figure, "Aurora", String(CampTalks.FIELD_REMARKS[key]), "aurora", 2.6, "default")


## Free Inn hook: call after the heal/rest fade-out to play the next queued talk (if any).
func try_play_camp_talk(venue: String = "inn") -> bool:
	var scene := CampTalks.next_ready(venue)
	if scene.is_empty():
		return false
	await play_camp_talk(scene)
	CampTalks.mark_seen(scene)
	return true


## Plays a CampTalks scene dictionary with staging ("private_bracer", "private_warm_bracer", "group_camp").
func play_camp_talk(scene: Dictionary) -> void:
	if scene.is_empty():
		return
	var staging := String(scene.get("staging", "group_camp"))
	var is_private := staging == "private_bracer" or staging == "private_warm_bracer"
	var was_in_scene := in_scene
	if not was_in_scene:
		await scene_begin(true, not is_private)
	var bracer_light: OmniLight3D = null
	if is_private:
		if _camp_dim != null:
			var dtw := create_tween()
			dtw.tween_property(_camp_dim, "color:a", 0.34, 0.35).set_trans(Tween.TRANS_SINE)
		if leader != null:
			var fwd := leader.flat_forward()
			var left_dir := Vector3(fwd.z, 0.0, -fwd.x)
			frame([leader.global_position + Vector3(0.0, 1.05, 0.0)], 0.45, fwd)
			bracer_light = OmniLight3D.new()
			bracer_light.light_color = Color(0.25, 0.85, 0.85)
			bracer_light.light_energy = 0.0
			bracer_light.omni_range = 2.4
			var left_off := left_dir * 0.32 + fwd * 0.14 + Vector3(0.0, 0.92, 0.0)
			bracer_light.position = leader.global_position + left_off
			room.add_child(bracer_light)
	var lines: Array = scene.get("lines", [])
	var scene_id := String(scene.get("id", ""))
	for idx in lines.size():
		var entry: Array = lines[idx]
		var spk := String(entry[0])
		var txt := String(entry[1])
		var vox := String(entry[2]) if entry.size() > 2 else "default"
		var expr := String(entry[3]) if entry.size() > 3 else "default"
		if scene_id == "pre_geldast_oath" and idx == lines.size() - 1:
			await get_tree().create_timer(0.5).timeout
		if staging == "private_warm_bracer" and idx == 2 and bracer_light != null:
			Sfx.play("menu_move")
			var wtw := bracer_light.create_tween()
			bracer_light.light_color = Color(1.0, 0.72, 0.32)
			bracer_light.light_energy = 1.45
			wtw.tween_property(bracer_light, "light_color", Color(0.25, 0.85, 0.85), 0.85).set_trans(Tween.TRANS_SINE)
			wtw.parallel().tween_property(bracer_light, "light_energy", 0.75, 0.85).set_trans(Tween.TRANS_SINE)
		elif bracer_light != null:
			var ptw := bracer_light.create_tween()
			ptw.tween_property(bracer_light, "light_energy", 0.85 if spk == "Aurora" else 0.15, 0.22)
		var who := _camp_speaker_figure(spk)
		await say(spk, txt, vox, who, expr)
	if bracer_light != null and is_instance_valid(bracer_light):
		bracer_light.queue_free()
	if is_private and _camp_dim != null:
		var utw := create_tween()
		utw.tween_property(_camp_dim, "color:a", 0.0, 0.30).set_trans(Tween.TRANS_SINE)
	if was_in_scene:
		if camera.shot_on:
			camera.release_shot()
	else:
		await scene_end()


func _camp_speaker_figure(speaker: String) -> Combatant:
	if speaker == "Aurora":
		return null
	if speaker == "Wyr":
		return leader.figure if leader != null else null
	var target := speaker.to_lower()
	for i in party.size():
		var w := party[i]
		if w == null or w.figure == null:
			continue
		if FieldState.member_name(i).to_lower() == target or w.figure.display_name.to_lower() == target:
			return w.figure
	return null


func _run_terminal_menu(save_talk: Callable) -> void:
	while is_inside_tree():
		var next_talk := CampTalks.next_ready("terminal")
		var opts: Array = [{"id": "save", "label": "Save", "teal_dot": false}]
		if not next_talk.is_empty():
			opts.append({"id": "talk", "label": "Talk", "teal_dot": bool(next_talk.get("aurora_only", false))})
		opts.append({"id": "leave", "label": "Leave", "teal_dot": false})
		var choice := await _prompt_terminal_menu(opts)
		match choice:
			"save":
				await save_talk.call(self)
				return
			"talk":
				if not next_talk.is_empty():
					await play_camp_talk(next_talk)
					CampTalks.mark_seen(next_talk)
			_:
				return


func _prompt_terminal_menu(opts: Array) -> String:
	_term_menu_options = opts
	_term_menu_index = 0
	_term_menu_choice = ""
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.66
	panel.anchor_bottom = 0.66
	panel.offset_left = -120.0
	panel.offset_right = 120.0
	panel.offset_top = -10.0
	panel.offset_bottom = 118.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	sb.border_color = Color(0.76, 0.66, 0.42, 0.92)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	var vbox := VBoxContainer.new()
	vbox.name = "List"
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)
	layer.add_child(panel)
	_term_menu_panel = layer
	_term_menu_open = true
	_refresh_terminal_menu()
	var picked: String = await _term_menu_decided
	if is_instance_valid(layer):
		layer.queue_free()
	_term_menu_panel = null
	return picked


func _refresh_terminal_menu() -> void:
	if _term_menu_panel == null or not is_instance_valid(_term_menu_panel):
		return
	var vbox := _term_menu_panel.find_child("List", true, false) as VBoxContainer
	if vbox == null:
		return
	for ch in vbox.get_children():
		ch.queue_free()
	for i in _term_menu_options.size():
		var opt: Dictionary = _term_menu_options[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lbl := Label.new()
		var sel := (i == _term_menu_index)
		lbl.text = ("> " if sel else "  ") + String(opt["label"])
		lbl.add_theme_font_size_override("font_size", 18)
		lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.56) if sel else Color(0.88, 0.90, 0.94))
		row.add_child(lbl)
		if bool(opt.get("teal_dot", false)):
			var dot := ColorRect.new()
			dot.custom_minimum_size = Vector2(9.0, 9.0)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.color = Color(0.25, 0.85, 0.85)
			row.add_child(dot)
		vbox.add_child(row)


func _close_terminal_menu(choice: String) -> void:
	_term_menu_open = false
	_term_menu_choice = choice
	_term_menu_decided.emit(choice)
