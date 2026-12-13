class_name MemoryPanel
extends Control
## A live 3D comic-style panel for the Captain's debriefing (Thiago, 8 Dec):
## a real room of the game, re-staged and seen through its own camera,
## framed like a comic panel (paper border, ink line, a drop shadow), sliding
## in over the scene. Everything in it keeps moving: the figures breathe,
## lamps flicker, the camera drifts slowly.
##
## The room is built in its own world (SubViewport.own_world_3d), so it
## never shows in the main scene and the main scene never shows in it.

const PAPER := Color(0.86, 0.83, 0.75)
const INK := Color(0.08, 0.07, 0.07)
const SHADOW := Color(0, 0, 0, 0.4)
const BORDER := 10.0
const LINE := 3.0
## The panel's picture size, in pixels (low: the PS1 look; scaled up).
const PICTURE := Vector2i(560, 330)

var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var env: Environment
var sun: DirectionalLight3D
## The room in the panel (null for a bare stage).
var room: Node3D
## What the camera looks at (walls between it and the camera are cut away,
## as on the field).
var focus := Vector3.INF
## Where it settles on screen (its top-left) and its tilt there.
var rest_at := Vector2.ZERO
var rest_tilt := 0.0


## A panel showing `room_path` (a field room scene; "" for an empty stage),
## sized `width` pixels across on screen. Add it under a CanvasLayer, set
## it up (room, figures, camera), then call slide_in().
##
## `flags_off`: flags taken as unset while the room builds itself (rooms
## build as things stand now: to show them as they were, e.g. the sorting
## floor before it was sorted). `keep_enemies`: the room's own enemies stay,
## frozen (the panel moves them itself); otherwise they go.
static func make(parent: Node, room_path: String, width: float, flags_off := [], keep_enemies := false) -> MemoryPanel:
	var p := MemoryPanel.new()
	p.name = "MemoryPanel"
	p.visible = false
	parent.add_child(p)  # (first: the room builds itself as it's added)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := width * PICTURE.y / PICTURE.x
	p.size = Vector2(width, h) + Vector2.ONE * BORDER * 2.0
	p.pivot_offset = p.size / 2.0
	var shadow := ColorRect.new()
	shadow.color = SHADOW
	shadow.position = Vector2(9, 11)
	shadow.size = p.size
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(shadow)
	var paper := ColorRect.new()
	paper.color = PAPER
	paper.size = p.size
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(paper)
	var ink := ColorRect.new()
	ink.color = INK
	ink.position = Vector2.ONE * (BORDER - LINE)
	ink.size = Vector2(width, h) + Vector2.ONE * LINE * 2.0
	ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(ink)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.position = Vector2.ONE * BORDER
	box.size = Vector2(width, h)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.add_child(box)
	p.viewport = SubViewport.new()
	p.viewport.own_world_3d = true
	p.viewport.size = PICTURE
	p.viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	box.add_child(p.viewport)
	box.stretch_shrink = maxi(1, int(round(width / PICTURE.x)))
	p.stage = Node3D.new()
	p.stage.name = "Stage"
	p.viewport.add_child(p.stage)
	var world := WorldEnvironment.new()
	p.env = Environment.new()
	p.env.background_mode = Environment.BG_COLOR
	p.env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	p.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment = p.env
	p.stage.add_child(world)
	p.sun = DirectionalLight3D.new()
	p.sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	p.sun.shadow_enabled = true
	p.stage.add_child(p.sun)
	p.camera = Camera3D.new()
	p.camera.fov = 55.0
	p.camera.current = true
	p.stage.add_child(p.camera)
	if room_path != "":
		p.room = (load(room_path) as PackedScene).instantiate()
		var saved := FieldState.flags.duplicate()
		for f in flags_off:
			FieldState.flags.erase(f)
		p.stage.add_child(p.room)
		FieldState.flags = saved
		# The room's own light, as the field would set it.
		if p.room is FieldRoom:
			var r := p.room as FieldRoom
			p.env.background_color = r.background
			p.env.ambient_light_color = r.ambient
			p.env.ambient_light_energy = r.ambient_energy
			# Seen from the side rather than from above, the walls catch the
			# overhead light full on: underground, halve it so the lamps read.
			p.sun.light_energy = r.sun_energy * (0.45 if r.dungeon else 1.0)
		# Nothing in a memory fights or wanders: the room's own enemies go
		# (the panel stages what it needs itself).
		var enemies := p.room.get_node_or_null("Enemies")
		if enemies and keep_enemies:
			for e in enemies.get_children():
				e.process_mode = Node.PROCESS_MODE_DISABLED
		elif enemies:
			enemies.queue_free()
	return p


## Points the panel's camera from `from` at `look` (stage space), drifting
## by `drift` over `seconds` (a slow push, so the picture's never still).
func frame(from: Vector3, look: Vector3, drift := Vector3.ZERO, seconds := 9.0) -> void:
	focus = look
	camera.position = from
	camera.look_at(look)
	if drift != Vector3.ZERO:
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			if is_instance_valid(camera):
				camera.position = from + drift * k
				camera.look_at(look), 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _process(_delta: float) -> void:
	# The room's walls in the way go, as on the field (at once: a panel's
	# a still moment, nothing should fade in it).
	if room is FieldRoom and room.is_inside_tree() and camera:
		(room as FieldRoom).cut_away(camera.global_position, focus, 1.0)


## Slides in from the right edge of the screen to `at` (top-left, screen
## pixels), tilted `tilt` degrees.
func slide_in(at: Vector2, tilt := -2.0, seconds := 0.55) -> Tween:
	var screen := get_viewport_rect().size
	# Keep photo cards strictly clear of the cutscene letterbox bars (plus tilt headroom).
	var bar_h := screen.y * CutsceneUI.BAR_SHARE
	var tilt_pad := absf(sin(deg_to_rad(tilt))) * size.x * 0.5 + 14.0
	var min_y := bar_h + tilt_pad
	var max_y := maxf(min_y, screen.y - bar_h - size.y - tilt_pad)
	at = Vector2(at.x, clampf(at.y, min_y, max_y))
	rest_at = at
	rest_tilt = tilt
	position = Vector2(screen.x + 40.0, at.y + 30.0)
	rotation_degrees = tilt + 7.0
	visible = true
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", at, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "rotation_degrees", tilt, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	return t


## Steps back as the next panel arrives: smaller, dimmer, nudged aside.
func step_back(to: Vector2, seconds := 0.45) -> Tween:
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector2.ONE * 0.72, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate", Color(0.62, 0.62, 0.62), seconds)
	return t


## Slides off to the left and frees itself.
func slide_out(seconds := 0.45) -> Tween:
	var t := create_tween().set_parallel()
	t.tween_property(self, "position:x", -size.x - 60.0, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(self, "rotation_degrees", rest_tilt - 6.0, seconds)
	t.chain().tween_callback(queue_free)
	return t
