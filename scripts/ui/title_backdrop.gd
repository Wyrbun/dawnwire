class_name TitleBackdrop
extends Node3D
## The title screen's background: the last map the player saved in (with its
## NPCs and enemies, minus patrol sight cones), slowly orbited by the camera
## through the PS1 screen filter. Falls back to a random battle arena when no
## save exists yet.

const ARENAS := [
	"res://scenes/arenas/arena_square.tscn",
	"res://scenes/arenas/arena_rock_circle.tscn",
	"res://scenes/arenas/arena_long.tscn",
	"res://scenes/arenas/arena_pit.tscn",
	"res://scenes/arenas/arena_platform.tscn",
	"res://scenes/arenas/arena_grand.tscn",
	"res://scenes/arenas/arena_cliff.tscn",
	"res://scenes/arenas/arena_rock_field.tscn",
]
## Radians per second: a full circle takes about two and a half minutes.
const TURN_SPEED := 0.042
## Default arena camera height and margin beyond the arena's edge.
const HEIGHT := 6.5
const MARGIN := 7.0

static var _pick := ""

var arena: Arena = null
var room: FieldRoom = null
var _camera: Camera3D
var _angle := 0.0
var _radius := 18.0
var _height := HEIGHT
var _focus := Vector3(0, 0.5, 0)
var _screen: ColorRect


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.12, 0.17)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	sun.position = Vector3(0, 10, 0)
	sun.shadow_enabled = true
	add_child(sun)

	var snap := PrologueSave.latest_room_snapshot()
	if not snap.is_empty():
		_load_saved_room(snap, env, sun)
	else:
		_load_random_arena(env, sun)

	_camera = Camera3D.new()
	_camera.fov = 55.0
	add_child(_camera)
	_camera.make_current()
	_place_camera()
	_add_screen_filter()


func _load_saved_room(snap: Dictionary, env: Environment, sun: DirectionalLight3D) -> void:
	var room_path := String(snap["room"])
	# Temporarily apply the saved flags & beaten list so room Decor._ready()
	# matches the player's actual progress without polluting live FieldState.
	var prev_flags := FieldState.flags.duplicate(true)
	var prev_beaten := FieldState.beaten.duplicate(true)
	FieldState.flags = Dictionary(snap["flags"]).duplicate(true)
	FieldState.beaten = Dictionary(snap["beaten"]).duplicate(true)

	room = (load(room_path) as PackedScene).instantiate() as FieldRoom
	add_child(room)

	# Remove enemies that were already beaten in that save; keep remaining
	# enemies patrolling peacefully with their sight cones hidden.
	var beaten_map: Dictionary = snap["beaten"]
	for enemy in room.enemies():
		if beaten_map.has(FieldState.enemy_id(room_path, enemy.name)):
			enemy.remove()
		else:
			enemy.blind = true
			enemy._update_cone()
			enemy.collision_layer = 0

	FieldState.flags = prev_flags
	FieldState.beaten = prev_beaten

	# Keep room-local 3D hums/ambience muted so the title music stays clean.
	_mute_audio_under(room)

	# Apply the room's lighting and classic PS1 outdoor depth fog.
	env.background_color = room.background
	env.ambient_light_color = room.ambient
	env.ambient_light_energy = room.ambient_energy
	sun.light_energy = room.sun_energy
	var outdoor := room.background.v > 0.25 and room.sun_energy > 0.2
	env.fog_enabled = outdoor
	if outdoor:
		env.fog_mode = Environment.FOG_MODE_DEPTH
		env.fog_light_color = room.background
		env.fog_light_energy = 1.0
		env.fog_sun_scatter = 0.0
		env.fog_aerial_perspective = 0.0
		env.fog_density = 1.0
		env.fog_depth_curve = 1.15
		env.fog_depth_begin = 28.0
		env.fog_depth_end = 92.0

	# Frame the slow orbit to fit the room (staying inside perimeter walls for
	# indoor/underground maps like the Bunker, Mines, or Compound), and offset
	# by the room's entry elevation so raised decks (e.g. Skyway at Y = 5.4) frame cleanly.
	var base_y := 0.0
	var entry_name: String = String(snap.get("entry", ""))
	var entry_node := room.entry(entry_name) if entry_name != "" else null
	if entry_node != null:
		base_y = entry_node.global_position.y
	else:
		var entries_root := room.get_node_or_null("Entries")
		if entries_root != null and entries_root.get_child_count() > 0:
			var first_entry := entries_root.get_child(0) as Node3D
			if first_entry != null:
				base_y = first_entry.global_position.y
	var area := room.battle_area
	var c := area.get_center()
	var max_span := maxf(area.size.x, area.size.y)
	var min_span := minf(area.size.x, area.size.y)
	_angle = randf() * TAU
	if outdoor:
		_radius = clampf(max_span * 0.42, 11.0, 21.0)
		_height = base_y + clampf(_radius * 0.44, 5.5, 9.0)
		_focus = Vector3(c.x, base_y + 1.0, c.y)
	else:
		_radius = clampf(min_span * 0.34, 3.8, 7.2)
		_height = base_y + clampf(min_span * 0.24, 2.5, 3.2)
		_focus = Vector3(c.x, base_y + 0.9, c.y)


func _load_random_arena(env: Environment, sun: DirectionalLight3D) -> void:
	sun.rotation_degrees = Vector3(-45.0, 30.0, 0.0)
	if _pick == "":
		_pick = ARENAS[randi() % ARENAS.size()]
		_angle = randf() * TAU
	arena = load(_pick).instantiate() as Arena
	add_child(arena)
	if arena.scenery:
		arena.scenery.apply_environment(env, sun)
	_radius = arena.extent() + MARGIN
	_height = HEIGHT
	_focus = Vector3(0, 0.5, 0)


func _mute_audio_under(node: Node) -> void:
	if node is AudioStreamPlayer:
		(node as AudioStreamPlayer).stop()
		(node as AudioStreamPlayer).stream_paused = true
	elif node is AudioStreamPlayer3D:
		(node as AudioStreamPlayer3D).stop()
		(node as AudioStreamPlayer3D).stream_paused = true
	for child in node.get_children():
		_mute_audio_under(child)


func _process(delta: float) -> void:
	_angle = fmod(_angle + delta * TURN_SPEED, TAU)
	_place_camera()


func _place_camera() -> void:
	if _camera == null:
		return
	_camera.position = Vector3(_focus.x + sin(_angle) * _radius, _height, _focus.z + cos(_angle) * _radius)
	_camera.look_at(_focus, Vector3.UP)


## The PS1 screen filter (Options), under the menu so the text stays sharp.
func _add_screen_filter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	_screen = ColorRect.new()
	_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ps1_screen.gdshader")
	_screen.material = mat
	layer.add_child(_screen)
	apply_screen_filter()


## Options changed: the filter's look (and the vertex wobble).
func apply_screen_filter() -> void:
	var look: Dictionary = Settings.SCREEN_FILTER_LOOKS[Settings.screen_filter()]
	Figure.set_snap_lines(float(look["snap"]))
	_screen.visible = Settings.screen_filter() != "off"
	var mat := _screen.material as ShaderMaterial
	mat.set_shader_parameter("lines", float(look["lines"]))
	mat.set_shader_parameter("levels", float(look["levels"]))
	mat.set_shader_parameter("dither_strength", float(look["dither"]))
	mat.set_shader_parameter("smooth_pixels", bool(look["smooth"]))
