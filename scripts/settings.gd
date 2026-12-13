class_name Settings
## Player options that last between sessions (user://settings.cfg).
## Read the values through the getters: the file loads on first use.

const PATH := "user://settings.cfg"

static var _loaded := false
static var _move_details := true
static var _command_windup := true
static var _party_ai := false
static var _style_chosen := false
static var _screen_filter := "normal"
static var _music_volume := 20
static var _sound_volume := 20
static var _master_volume := 100
static var _camera_speed := 100
static var _mouse_sensitivity := 100
## Which camera directions are mirrored: one of INVERT_MODES.
static var _invert_camera := "off"
const INVERT_MODES := ["off", "x", "y", "both"]
const INVERT_NAMES := {"off": "Off", "x": "X (left / right)", "y": "Y (up / down)", "both": "X and Y"}

## The graphics API on Windows: "vulkan" (default) or "d3d12". It's read
## when the game starts, from user://renderer.cfg (project.godot's
## application/config/project_settings_override), so a change applies after
## a restart. Linux always uses Vulkan, so the row only shows on Windows.
const RENDERERS := ["vulkan", "d3d12"]
const RENDERER_NAMES := {"vulkan": "Vulkan", "d3d12": "Direct3D 12"}
const RENDERER_OVERRIDE := "user://renderer.cfg"
static var _renderer := "vulkan"
const MAP_ORIENTS := ["north", "camera"]
const MAP_ORIENT_NAMES := {"north": "North", "camera": "Camera"}
static var _map_orient := "north"
const MAP_CORNERS := ["top_right", "bottom_right", "bottom_left"]
const MAP_CORNER_NAMES := {"top_right": "Top Right", "bottom_right": "Bottom Right", "bottom_left": "Bottom Left"}
static var _map_corner := "top_right"
## Debug (off by default; Thiago, 7 Dec): shows the New Game page's
## "Jump to a chapter" list, for testing. Hidden from players otherwise.
static var _debug := false
## Whether Options lists the renderer (Windows; tests switch it on).
static var renderer_row := OS.get_name() == "Windows"

## Camera speed steps (percent) the Options rows cycle through.
const CAMERA_STEPS := [100, 125, 150, 200, 50, 75]

## Volume steps (percent) the Options rows cycle through.
const VOLUME_STEPS := [100, 80, 60, 40, 20, 0]

## The screen filter (the PS1 look), from strongest to none.
const SCREEN_FILTERS := ["normal", "light", "off"]
const SCREEN_FILTER_NAMES := {"normal": "Normal", "light": "Light", "off": "Off"}
## What each filter does: lines of the low-resolution screen, colour levels
## per channel, dither strength, smooth (blended) or blocky pixels, and the
## lines of the wobbly vertex grid (0: no wobble).
const SCREEN_FILTER_LOOKS := {
	"normal": {"lines": 360.0, "levels": 48.0, "dither": 0.6, "smooth": false, "snap": 320.0},
	"light": {"lines": 540.0, "levels": 96.0, "dither": 0.3, "smooth": true, "snap": 720.0},
	"off": {"lines": 0.0, "levels": 0.0, "dither": 0.0, "smooth": true, "snap": 0.0},
}


## The screen filter: "normal" (the full PS1 look), "light" (sharper and
## smoother) or "off".
static func screen_filter() -> String:
	_load()
	return _screen_filter


static func set_screen_filter(which: String) -> void:
	_load()
	_screen_filter = which if which in SCREEN_FILTERS else "normal"
	_save()


# --- The Options menu (the title screen's and the pause menu's) -------------

## Its rows, each showing its current value.
## Every setting, by name, in the old flat order (the tests and anything
## by row number still use this order).
const FLAT := ["filter", "move_details", "timing", "party_ai", "master", "music", "sounds",
		"camera_speed", "mouse", "invert", "renderer", "map_orient", "map_corner", "debug"]

## Options' sub-menus (Thiago, 7 Dec): [name, the line under it, its settings].
## Debug sits on the first page; Controls (Change Keys) is each menu's own.
const GROUPS := [
	["Display", "Screen filter, mini-map and renderer", ["filter", "renderer", "map_orient", "map_corner"]],
	["Sound", "Master volume, music and sounds", ["master", "music", "sounds"]],
	["Camera", "Camera speed, mouse sensitivity, invert", ["camera_speed", "mouse", "invert"]],
	["Battle", "Command timing, Party AI, move details", ["timing", "party_ai", "move_details"]],
]


## The settings shown here (the Renderer row only on Windows).
static func shown(ids: Array) -> Array:
	return ids.filter(func(id): return id != "renderer" or renderer_row)


static func group_names() -> Array:
	return GROUPS.map(func(g): return g[0])


static func group_note(g: int) -> String:
	if g == 0 and not renderer_row:
		return "Screen filter"
	return String(GROUPS[g][1])


static func group_ids(g: int) -> Array:
	return shown(GROUPS[g][2])


## A setting's row ("Music: 20%").
static func row_text(id: String) -> String:
	match id:
		"filter": return "Screen filter: %s" % SCREEN_FILTER_NAMES[screen_filter()]
		"move_details": return "Move details: %s" % ("On" if move_details() else "Off")
		"timing": return "Command timing: %s" % ("Windup" if command_windup() else "Classic")
		"party_ai": return "Party AI: %s" % ("On" if party_ai() else "Off")
		"master": return "Master volume: %s" % _volume_name(master_volume())
		"music": return "Music: %s" % _volume_name(music_volume())
		"sounds": return "Sounds: %s" % _volume_name(sound_volume())
		"camera_speed": return "Camera speed: %d%%" % camera_speed()
		"mouse": return "Mouse sensitivity: %d%%" % mouse_sensitivity()
		"invert": return "Invert camera: %s" % INVERT_NAMES[invert_mode()]
		"renderer": return _renderer_row()
		"map_orient": return "Mini-map orientation: %s" % MAP_ORIENT_NAMES[map_orient()]
		"map_corner": return "Mini-map position: %s" % MAP_CORNER_NAMES[map_corner()]
		"debug": return "Debug: %s" % ("On" if debug() else "Off")
	return ""


## The line under a setting's row.
static func note_text(id: String) -> String:
	match id:
		"filter":
			match screen_filter():
				"normal":
					return "The full PS1 look: fat pixels, few colours, wobbly edges"
				"light":
					return "A softer PS1 look: finer, smoother pixels, a gentle wobble"
			return "No filter: a clean, sharp picture"
		"move_details": return "The box explaining the highlighted move or Ability"
		"timing": return "Windup (default): choose at COM, act at ACT. From the next fight on"
		"party_ai": return "Allies you aren't steering act on their own; Tab takes one over"
		"master": return "Everything at once: music and sounds"
		"music": return "How loud the music plays"
		"sounds": return "How loud hits, spells and menu sounds play"
		"camera_speed": return "How fast the right stick (or the camera keys) turns the camera"
		"mouse": return "How far the camera turns when you drag with the right mouse button"
		"invert": return "Mirror the camera: left / right (X), up / down (Y), or both"
		"renderer": return "If the game crashes, try the other one (after a restart)"
		"map_orient": return "North-up (fixed) or Camera-up (rotates with camera)"
		"map_corner": return "Corner where the mini-map sits on screen"
		"debug": return "For testing: New Game can jump to any chapter of the Prologue"
	return ""


## Changes a setting to its next value.
static func change(id: String) -> void:
	match id:
		"filter":
			set_screen_filter(SCREEN_FILTERS[(SCREEN_FILTERS.find(screen_filter()) + 1) % SCREEN_FILTERS.size()])
		"move_details": set_move_details(not move_details())
		"timing": set_command_windup(not command_windup())
		"party_ai": set_party_ai(not party_ai())
		"master": set_master_volume(_next_volume(master_volume()))
		"music": set_music_volume(_next_volume(music_volume()))
		"sounds": set_sound_volume(_next_volume(sound_volume()))
		"camera_speed": set_camera_speed(_next_camera_step(camera_speed()))
		"mouse": set_mouse_sensitivity(_next_camera_step(mouse_sensitivity()))
		"invert": set_invert_mode(INVERT_MODES[(INVERT_MODES.find(invert_mode()) + 1) % INVERT_MODES.size()])
		"renderer": set_renderer(RENDERERS[(RENDERERS.find(renderer()) + 1) % RENDERERS.size()])
		"map_orient": set_map_orient(MAP_ORIENTS[(MAP_ORIENTS.find(map_orient()) + 1) % MAP_ORIENTS.size()])
		"map_corner": set_map_corner(MAP_CORNERS[(MAP_CORNERS.find(map_corner()) + 1) % MAP_CORNERS.size()])
		"debug": set_debug(not debug())


## Every setting as one flat list (old order; Debug last).
static func option_rows() -> Array[String]:
	var rows: Array[String] = []
	for id in shown(FLAT):
		rows.append(row_text(id))
	return rows


static func debug_row() -> int:
	return shown(FLAT).find("debug")


static func _renderer_row() -> String:
	var row := "Renderer: %s" % RENDERER_NAMES[renderer()]
	if renderer() != running_renderer():
		row += "  (after a restart)"
	return row


static func _volume_name(percent: int) -> String:
	return "Off" if percent <= 0 else "%d%%" % percent


static func option_note(row: int) -> String:
	var ids := shown(FLAT)
	return note_text(ids[row]) if row >= 0 and row < ids.size() else ""


## A font size for a line that has to fit a width (an option's
## description): `size`, or smaller (not below 10) if it's too long.
static func fit_size(font: Font, text: String, width: float, size := 14) -> int:
	while size > 10 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size


static func change_option(row: int) -> void:
	var ids := shown(FLAT)
	if row >= 0 and row < ids.size():
		change(ids[row])


## The renderer chosen in Options ("vulkan" / "d3d12"; it takes effect at the
## next start).
static func map_orient() -> String:
	_load()
	return _map_orient


static func set_map_orient(which: String) -> void:
	_load()
	_map_orient = which if which in MAP_ORIENTS else "north"
	_save()


static func map_corner() -> String:
	_load()
	return _map_corner


static func set_map_corner(which: String) -> void:
	_load()
	_map_corner = which if which in MAP_CORNERS else "top_right"
	_save()


static func renderer() -> String:
	_load()
	return _renderer


## The renderer the game is running on now ("vulkan" / "d3d12"; anything
## else, such as OpenGL on a PC without either, counts as Vulkan's place).
static func running_renderer() -> String:
	var name := RenderingServer.get_current_rendering_driver_name()
	return "d3d12" if name == "d3d12" else "vulkan"


## Saves the choice, and the override file the engine reads at start-up:
## Direct3D 12 writes it, Vulkan (the project's default) removes it.
static func set_renderer(which: String) -> void:
	_load()
	_renderer = which if which in RENDERERS else "vulkan"
	_save()
	var path := ProjectSettings.globalize_path(RENDERER_OVERRIDE)
	if _renderer == "vulkan":
		if FileAccess.file_exists(RENDERER_OVERRIDE):
			DirAccess.remove_absolute(path)
		return
	var file := FileAccess.open(RENDERER_OVERRIDE, FileAccess.WRITE)
	if file != null:
		file.store_string("; Written by the game's Options (Renderer). Delete this file to go back to Vulkan.\n\n[rendering]\n\nrendering_device/driver=\"%s\"\n" % _renderer)


static func _next_camera_step(percent: int) -> int:
	var at := CAMERA_STEPS.find(percent)
	return CAMERA_STEPS[(at + 1) % CAMERA_STEPS.size()] if at >= 0 else 100


## Camera speed with the stick or keys, and with the mouse (percent), and
## whether turning is mirrored. The fight reads them as the camera turns.
static func camera_speed() -> int:
	_load()
	return _camera_speed


static func set_camera_speed(percent: int) -> void:
	_load()
	_camera_speed = clampi(percent, 10, 400)
	_save()


static func mouse_sensitivity() -> int:
	_load()
	return _mouse_sensitivity


static func set_mouse_sensitivity(percent: int) -> void:
	_load()
	_mouse_sensitivity = clampi(percent, 10, 400)
	_save()


## "off", "x" (turning left / right mirrored), "y" (tilting up / down
## mirrored) or "both".
static func invert_mode() -> String:
	_load()
	return _invert_camera


static func set_invert_mode(mode: String) -> void:
	_load()
	_invert_camera = mode if mode in INVERT_MODES else "off"
	_save()


static func invert_x() -> bool:
	return invert_mode() in ["x", "both"]


static func invert_y() -> bool:
	return invert_mode() in ["y", "both"]


static func _next_volume(percent: int) -> int:
	var at := VOLUME_STEPS.find(percent)
	return VOLUME_STEPS[(at + 1) % VOLUME_STEPS.size()] if at >= 0 else VOLUME_STEPS[0]


## The master volume, in percent (0 = off): it scales music and sounds.
static func master_volume() -> int:
	_load()
	return _master_volume


static func set_master_volume(percent: int) -> void:
	_load()
	_master_volume = clampi(percent, 0, 100)
	_save()
	Sfx.apply_volumes()


## Music and sound volume, in percent (0 = off). Sfx applies them, times the
## master volume.
static func music_volume() -> int:
	_load()
	return _music_volume


static func set_music_volume(percent: int) -> void:
	_load()
	_music_volume = clampi(percent, 0, 100)
	_save()
	Sfx.apply_volumes()


static func sound_volume() -> int:
	_load()
	return _sound_volume


static func set_sound_volume(percent: int) -> void:
	_load()
	_sound_volume = clampi(percent, 0, 100)
	_save()
	Sfx.apply_volumes()


## The details box beside the move and Ability lists (what a move does,
## beyond its one-line description). On by default.
static func move_details() -> bool:
	_load()
	return _move_details


static func set_move_details(on: bool) -> void:
	_load()
	_move_details = on
	_save()


## Command timing (Windup is the default): off = classic (choose at the end of the
## timeline); on = windup (choose at the command point, then get in reach
## before your icon reaches the end).
static func command_windup() -> bool:
	_load()
	return _command_windup


static func set_command_windup(on: bool) -> void:
	_load()
	_command_windup = on
	_save()


## Party AI (off by default): party members you aren't steering choose and
## play their own turns, instantly. Tab (or hold Tab) takes one over.
static func party_ai() -> bool:
	_load()
	return _party_ai


static func set_party_ai(on: bool) -> void:
	_load()
	_party_ai = on
	_save()


static func debug() -> bool:
	_load()
	return _debug


static func set_debug(on: bool) -> void:
	_load()
	_debug = on
	_save()


## The first Boss Rush / Round Select asks for a play style (Command timing
## and Party AI) once; after that, only the pause menu changes them.
static func style_chosen() -> bool:
	_load()
	return _style_chosen


static func set_style_chosen(on: bool) -> void:
	_load()
	_style_chosen = on
	_save()


## Best end-screen rank per round title ("S" / "A" / "B" / "C"; "" = none).
static func best_rank(round_title: String) -> String:
	var file := ConfigFile.new()
	file.load(PATH)
	return String(file.get_value("ranks", round_title, ""))


## Stores a rank if it beats the best so far. Returns the best after it.
static func record_rank(round_title: String, rank: String) -> String:
	var order := "SABC"
	var best := best_rank(round_title)
	if best == "" or order.find(rank) < order.find(best):
		var file := ConfigFile.new()
		file.load(PATH)
		file.set_value("ranks", round_title, rank)
		file.save(PATH)
		best = rank
	return best


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		_move_details = bool(file.get_value("ui", "move_details", true))
		_command_windup = bool(file.get_value("battle", "command_windup", true))
		_party_ai = bool(file.get_value("battle", "party_ai", false))
		_style_chosen = bool(file.get_value("battle", "style_chosen", false))
		_screen_filter = String(file.get_value("video", "screen_filter", "normal"))
		if not _screen_filter in SCREEN_FILTERS:
			_screen_filter = "normal"
		_music_volume = clampi(int(file.get_value("audio", "music_volume", 20)), 0, 100)
		_sound_volume = clampi(int(file.get_value("audio", "sound_volume", 20)), 0, 100)
		_master_volume = clampi(int(file.get_value("audio", "master_volume", 100)), 0, 100)
		_camera_speed = clampi(int(file.get_value("camera", "speed", 100)), 10, 400)
		_mouse_sensitivity = clampi(int(file.get_value("camera", "mouse", 100)), 10, 400)
		var invert = file.get_value("camera", "invert", "off")
		if invert is bool:
			invert = "x" if invert else "off"  # saved before X / Y: it mirrored turning
		_invert_camera = String(invert) if String(invert) in INVERT_MODES else "off"
		_debug = bool(file.get_value("debug", "on", false))
		_renderer = String(file.get_value("video", "renderer", "vulkan"))
		if not _renderer in RENDERERS:
			_renderer = "vulkan"
		_map_orient = String(file.get_value("ui", "map_orient", "north"))
		if not _map_orient in MAP_ORIENTS:
			_map_orient = "north"
		_map_corner = String(file.get_value("ui", "map_corner", "top_right"))
		if not _map_corner in MAP_CORNERS:
			_map_corner = "top_right"


static func _save() -> void:
	var file := ConfigFile.new()
	file.load(PATH)  # keep anything else stored there
	file.set_value("ui", "move_details", _move_details)
	file.set_value("battle", "command_windup", _command_windup)
	file.set_value("battle", "party_ai", _party_ai)
	file.set_value("debug", "on", _debug)
	file.set_value("battle", "style_chosen", _style_chosen)
	file.set_value("video", "screen_filter", _screen_filter)
	file.set_value("audio", "music_volume", _music_volume)
	file.set_value("audio", "sound_volume", _sound_volume)
	file.set_value("audio", "master_volume", _master_volume)
	file.set_value("camera", "speed", _camera_speed)
	file.set_value("camera", "mouse", _mouse_sensitivity)
	file.set_value("camera", "invert", _invert_camera)
	file.set_value("video", "renderer", _renderer)
	file.set_value("ui", "map_orient", _map_orient)
	file.set_value("ui", "map_corner", _map_corner)
	file.save(PATH)
