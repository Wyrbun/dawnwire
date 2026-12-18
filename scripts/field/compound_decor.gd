class_name CompoundDecor
extends MineDecor
## Dresses a room of the Abandoned Subterranean Compound (the characters
## call it the Ancient Ruins), under Geldast's Coal Mines, and runs what
## happens there. Rusted, mostly intact; poured concrete and metal plates.
##
## kind: "stairs" (down from the Mysterious Door: rock gives way to
## concrete, then rusted metal; a dead light flickers on as the party
## passes), "intake" (the intake hall: round automatons rolling a circuit on
## a track round a central pillar; the first time, one comes at the party,
## Wyr knocks it back with a marble, it calls a Defective Sentry out of the
## wall alcove, and the party fights it).
##
## Flags: "compound_stairs_seen", "compound_intake_seen" (the intro ran),
## "won_intake_sentry" (the alcove's sentry beaten), "compound_intake_after"
## (the party's lines after), "compound_alarm_empty" (an alarm with
## nothing left to answer it), "compound_junction_seen",
## "compound_sorting_seen", "sort_plate_0/1/2" (the sorting floor's plates),
## "compound_sort_solved" (all three: the junction's shutter opens).
##
## "storage": the storage hall (sneaking past Defective Sentries), "terminal":
## the terminal room (stage 5), "assembly" / "corridor" (the cutscene: the
## Haywire Automaton breaks in, Albert and Merlowe sent back, the chase, the
## fall; stage 6), "lower" (where Wyr lands; stage 7). Flags
## "compound_storage_seen", "compound_broke_in", "compound_fell".
##
## "junction": the shutter west (three lamps over it, one per plate; wires
## running off to the open way north), "sorting": the sorting floor (the
## puzzle), "storage": the storage hall (stage 4).

const C_CONCRETE := Color(0.37, 0.37, 0.36)
const C_PLATE := Color(0.31, 0.33, 0.35)
const C_RUST := Color(0.42, 0.27, 0.18)
const C_ROCK := Color(0.36, 0.33, 0.3)
const C_PIPE := Color(0.3, 0.31, 0.3)

const SENTRY_SCENE := "res://scenes/characters/defective_sentry.tscn"
const HAYWIRE_SCENE := "res://scenes/characters/haywire_automaton.tscn"
const CORRIDOR_ROOM := "res://scenes/field/rooms/compound_corridor.tscn"
const LOWER_ROOM := "res://scenes/field/rooms/compound_lower.tscn"
## The assembly hall / corridor: the Haywire Automaton (in the scene), the
## corridor's pipes (they come down as it passes), the chase running.
var machine: Combatant = null
var pipes: Array = []
var chasing := false
var _stir_t := 2.0
var _stir_k := 0
const TRACK := [Vector3(4.0, 0, -3.0), Vector3(4.0, 0, 3.0), Vector3(-4.0, 0, 3.0), Vector3(-4.0, 0, -3.0)]
## The intake hall: the sentry in the alcove (null once beaten) and its
## panel; the round automatons.
var sentry: Combatant = null
var alcove_panel: Node3D = null
var automatons: Array = []
## The intro holding the round automatons still.
var intro_frozen := false
var intro_running := false
## The junction: its shutter and the three lamps over it.
var shutter: Node3D = null
var lamps: Array = []
## The sorting floor: per track, the automaton, where its spur leaves the
## track (x), the plate ([position, top mesh]) and whether it's done.
const SPURS := [[-2.0, Vector3(-2.0, 0, -0.9)], [-4.0, Vector3(-4.0, 0, -4.0)], [-1.0, Vector3(-1.0, 0, -7.0)]]
const SORT_PLATE_R := 0.42
const LAMP_OFF := Color(0.5, 0.18, 0.15)
const LAMP_ON := Color(0.4, 0.75, 0.45)
var sorters: Array = []
var sort_plates: Array = []

## The stairs' light (it comes on, flickering, as the party passes).
var light: OmniLight3D = null
var _lamp: MeshInstance3D = null
var _light_on := false


func _ready() -> void:
	_rng.seed = hash(kind) + 1301
	match kind:
		"stairs":
			_stairs()
		"intake":
			_intake()
		"junction":
			_junction()
			_chest("junction_credits", Vector3(-3.2, 0, 3.2), 0.0, {"marks": 60})  # (the id kept: old saves)
		"sorting":
			_sorting()
		"storage":
			_storage()
			# (Thiago, 6 Dec) The Prologue's armour, caged in the north-east
			# corner by the way in; the lever that opens it is on the west
			# wall, past the sentries.
			_chest("storage_plating", Vector3(9.2, 0, -5.4), 180.0, {"item": "salvaged_plating"}, "storage_gate")
			# The cage's west side: bars like the gate's.
			_solid(Vector3(0.2, 2.0, 1.6), Vector3(8.4, 1.0, -5.2))
			for k in 8:
				Props.box(self, Vector3(0.05, 2.0, 0.05), Vector3(8.4, 1.0, -5.98 + k * 0.22), Color(0.33, 0.33, 0.35))
			for y in [0.15, 1.0, 1.9]:
				Props.box(self, Vector3(0.07, 0.06, 1.6), Vector3(8.4, y, -5.2), Color(0.27, 0.27, 0.29))
			_lever_gate("storage_gate", Vector3(9.2, 0, -4.4), 0.0, 1.6, Vector3(-9.95, 0, -3.0), -90.0)
		"terminal":
			_terminal_room()
		"assembly":
			_assembly()
		"corridor":
			_corridor()
		"lower":
			_lower()
		"shaft":
			_shaft()


## Down from the Mysterious Door: rock at the top, the cut giving way to
## poured concrete, then riveted metal plates at the bottom, rust running
## down them. Pipes along the lower walls, a light fixture halfway.
func _stairs() -> void:
	_separate_overlapping_walls()
	for w in get_tree().get_nodes_in_group("wall"):
		if not is_ancestor_of(w) and not get_parent().is_ancestor_of(w):
			continue
		var wall := w as CSGBox3D
		if wall == null or not String(wall.name).begins_with("Wall_") or wall.name in ["Wall_E", "Wall_W"]:
			continue
		var out: Vector3 = wall.get_meta("out")
		var inner := -out * (wall.size.z / 2.0 + 0.03)
		# Rock facing near the top (rough lumps), plates near the bottom.
		for k in 6:
			var x := -0.4 - k * 0.55 + _rng.randf_range(-0.15, 0.15)
			var h := _rng.randf_range(0.8, 2.4)
			_on_wall(wall, Vector3(x, h / 2.0 + 0.1, 0) + Vector3(0, 0, wall.position.z) + inner, Vector3(_rng.randf_range(0.5, 0.8), h, 0.12), C_ROCK.darkened(_rng.randf_range(0.0, 0.15)))
		for k in 5:
			var x := -11.2 - k * 1.05
			_on_wall(wall, Vector3(x, -3.0 + 1.2, 0) + Vector3(0, 0, wall.position.z) + inner, Vector3(1.0, 2.2, 0.05), C_PLATE.darkened(_rng.randf_range(0.0, 0.12)))
			_on_wall(wall, Vector3(x, -3.0 + 2.33, 0) + Vector3(0, 0, wall.position.z) + inner * 1.02, Vector3(1.0, 0.05, 0.06), C_PLATE.darkened(0.35))  # rivet strip
			if _rng.randf() < 0.7:  # rust running down
				var rx := x + _rng.randf_range(-0.3, 0.3)
				_on_wall(wall, Vector3(rx, -3.0 + 1.0, 0) + Vector3(0, 0, wall.position.z) + inner * 1.04, Vector3(0.14, _rng.randf_range(0.8, 1.6), 0.02), C_RUST)
		# A pipe along the lower part, low on the wall.
		_on_wall(wall, Vector3(-13.5, -3.0 + 0.45, 0) + Vector3(0, 0, wall.position.z) + inner * 1.6, Vector3(5.6, 0.14, 0.14), C_PIPE)
	# The light fixture halfway down (dead until the party passes).
	var s := spot("light")
	if s:
		var fixture := Props.node(self, s.position)
		Props.box(fixture, Vector3(0.6, 0.12, 0.12), Vector3(0, 0, 0.06), C_PIPE)
		var lamp := Props.box(fixture, Vector3(0.5, 0.06, 0.08), Vector3(0, -0.07, 0.08), Color(0.25, 0.27, 0.27))
		_lamp = lamp as MeshInstance3D
		light = OmniLight3D.new()
		light.position = s.position + Vector3(0, -0.3, 0.6)
		light.light_color = Color(0.85, 0.9, 0.95)
		light.omni_range = 7.0
		light.light_energy = 0.0
		add_child(light)
	# A worn line painted on the concrete where the rock ends.
	Props.box(self, Vector3(0.12, 0.02, 2.6), Vector3(-3.1, 0.01, 0), Color(0.5, 0.42, 0.22))


## A box stuck to a wall (so it's cut away with it): `at` in room space.
func _on_wall(wall: CSGBox3D, at: Vector3, size: Vector3, color: Color) -> void:
	Props.box(wall, size, wall.to_local(to_global(at)), color)


## The intake hall: the track (a sunk loop round the pillar), an old
## console on the pillar, plates and rust on the walls, the alcove in the
## north wall (a frame, a panel that slides up; the sentry inside until it's
## beaten), the shut way west (stage 3), the round automatons' alarm.
func _intake() -> void:
	for k in TRACK.size():
		_track_strip(TRACK[k], TRACK[(k + 1) % TRACK.size()], (k % 2) * 0.002)
	# The console on the pillar: a slanted screen, dead.
	Props.box(self, Vector3(1.2, 0.5, 0.6), Vector3(0, 2.45, 0.5), C_PLATE.darkened(0.1), Vector3(-25, 0, 0))
	Props.box(self, Vector3(0.9, 0.3, 0.04), Vector3(0, 2.5, 0.82), Color(0.08, 0.1, 0.1), Vector3(-25, 0, 0))
	# Plates and rust on the walls.
	for w in get_parent().get_node("Geometry").get_children():
		var wall := w as CSGBox3D
		if wall == null or not String(wall.name).begins_with("Wall_"):
			continue
		var out: Vector3 = wall.get_meta("out")
		var along := Vector3(absf(out.z), 0, absf(out.x))
		var length := wall.size.x if absf(out.z) > 0.5 else wall.size.z
		var count := int(length / 1.6)
		for k in count:
			var at := Vector3(wall.position.x, 1.3, wall.position.z) - out * (0.28) + along * ((k + 0.5) * 1.6 - length / 2.0)
			if _near_alcove(at):
				continue
			_on_wall(wall, at, Vector3(1.5, 2.2, 0.05) if absf(out.z) > 0.5 else Vector3(0.05, 2.2, 1.5), C_PLATE.darkened(_rng.randf_range(0.0, 0.12)))
			if _rng.randf() < 0.5:
				_on_wall(wall, at + Vector3(0, -0.3, 0) - out * 0.03 + along * _rng.randf_range(-0.5, 0.5), Vector3(0.14, 1.3, 0.02) if absf(out.z) > 0.5 else Vector3(0.02, 1.3, 0.14), C_RUST)
	_alcove()
	var list := get_parent().get_node_or_null("Enemies")  # (none when the room's a fight's arena)
	for e in (list.get_children() if list else []):
		if e is RoundAutomaton:
			automatons.append(e)
			e.alarmed.connect(_on_alarm)


func _near_alcove(at: Vector3) -> bool:
	var a := _at("alcove")
	return absf(at.x - a.x) < 1.6 and absf(at.z - a.z) < 1.0


## A sunk line of track in the floor from a to b (where the round ones roll).
func _track_strip(a: Vector3, b: Vector3, lift := 0.0) -> void:
	var d := b - a
	var mid := (a + b) / 2.0
	var yaw := rad_to_deg(atan2(-d.x, -d.z))
	Props.box(self, Vector3(0.5, 0.012, d.length() + 0.5), mid + Vector3(0, 0.006 + lift, 0), Color(0.18, 0.18, 0.19), Vector3(0, yaw, 0))
	var side := Vector3(-d.z, 0, d.x).normalized()
	for f in [-1.0, 1.0]:
		Props.box(self, Vector3(0.05, 0.02, d.length() + 0.5), mid + side * f * 0.27 + Vector3(0, 0.01 + lift, 0), C_PLATE.lightened(0.1), Vector3(0, yaw, 0))


## The alcove: a metal frame against the north wall, a panel across its
## front (sinks into the floor when a sentry is called), the sentry inside.
func _alcove() -> void:
	var a := _at("alcove")
	var frame := C_PLATE.darkened(0.2)
	for f in [-1.0, 1.0]:
		Props.box(self, Vector3(0.2, 2.5, 1.0), a + Vector3(f * 0.95, 1.25, 0.5), frame)
		_solid(Vector3(0.2, 2.5, 1.0), a + Vector3(f * 0.95, 1.25, 0.5))
	Props.box(self, Vector3(2.1, 0.25, 1.0), a + Vector3(0, 2.62, 0.5), frame)
	Props.box(self, Vector3(1.7, 2.4, 0.04), a + Vector3(0, 1.2, 0.02), Color(0.05, 0.05, 0.06))  # dark inside
	alcove_panel = Props.node(self, a + Vector3(0, 0, 1.0))
	Props.box(alcove_panel, Vector3(1.7, 2.4, 0.08), Vector3(0, 1.2, 0), C_PLATE)
	for k in 3:
		Props.box(alcove_panel, Vector3(1.5, 0.04, 0.1), Vector3(0, 0.5 + k * 0.7, 0.02), C_PLATE.darkened(0.3))
	Props.box(alcove_panel, Vector3(0.12, 0.12, 0.1), Vector3(0.6, 2.1, 0.03), Color(0.55, 0.2, 0.17))  # a dead red lamp
	var shut := _solid(Vector3(1.7, 2.4, 0.2), a + Vector3(0, 1.2, 1.0))
	alcove_panel.set_meta("solid", shut)
	if FieldState.flag("won_intake_sentry"):
		_open_alcove_pose()
		return
	sentry = Actor.make(self, SENTRY_SCENE, a + Vector3(0, 0, 0.45), PI)
	sentry.visible = false  # (behind the panel)


func _open_alcove_pose() -> void:
	alcove_panel.position.y = -2.45
	var shut: Node = alcove_panel.get_meta("solid", null)
	if shut:
		shut.queue_free()
		alcove_panel.remove_meta("solid")


## The panel sinks into the floor; the sentry steps out toward `to`.
func _open_alcove(to: Vector3) -> void:
	_sound(MineDecor.tone(70.0, 0.7), -12.0)
	var tween := create_tween()
	tween.tween_property(alcove_panel, "position:y", -2.45, 1.0).set_trans(Tween.TRANS_SINE)  # (down into the floor)
	await tween.finished
	_open_alcove_pose()
	if sentry:
		sentry.visible = true
		var from := sentry.position
		var step := (to - from)
		step.y = 0.0
		var goal := from + step.normalized() * minf(step.length() - 2.0, 3.2)
		sentry.rotation.y = atan2(-step.x, -step.z)
		if sentry.anim:
			sentry.anim.speed_override = 1.4
		var walk := create_tween()
		walk.tween_property(sentry, "position", goal, 1.3)
		await walk.finished
		if sentry.anim:
			sentry.anim.speed_override = 0.0


## Riveted plates (and rust running down some) on every wall of the room.
func _plates_on_walls(skip := Callable()) -> void:
	for w in get_parent().get_node("Geometry").get_children():
		var wall := w as CSGBox3D
		if wall == null or not String(wall.name).begins_with("Wall_"):
			continue
		var out: Vector3 = wall.get_meta("out")
		var along := Vector3(absf(out.z), 0, absf(out.x))
		var length := wall.size.x if absf(out.z) > 0.5 else wall.size.z
		var count := int(length / 1.6)
		for k in count:
			var at := Vector3(wall.position.x, 1.3, wall.position.z) - out * 0.28 + along * ((k + 0.5) * (length / count) - length / 2.0)
			if skip.is_valid() and skip.call(at):
				continue
			_on_wall(wall, at, Vector3(1.5, 2.2, 0.05) if absf(out.z) > 0.5 else Vector3(0.05, 2.2, 1.5), C_PLATE.darkened(_rng.randf_range(0.0, 0.12)))
			if _rng.randf() < 0.5:
				_on_wall(wall, at + Vector3(0, -0.3, 0) - out * 0.03 + along * _rng.randf_range(-0.5, 0.5), Vector3(0.14, 1.3, 0.02) if absf(out.z) > 0.5 else Vector3(0.02, 1.3, 0.14), C_RUST)


## The terminal room: a save terminal set into the north wall (the same
## kind as the mine's: green screen, blinking cursor, a hum you can follow),
## a cracked window west onto the dark assembly hall, and now and then a
## heavy thud somewhere in the walls.
func _terminal_room() -> void:
	_plates_on_walls(func(at: Vector3): return (absf(at.x) < 1.2 and at.z < -3.0) or (at.x < -3.0 and at.z < -1.6))
	terminal_entry = "from_storage"
	_wall_terminal(_at("terminal"))
	_window(_at("window"))
	_thud_t = 4.0


var _thud_t := 0.0
var thuds := 0


## The save terminal, set into a wall panel: a deep metal housing, the
## green screen, a keypad on a little shelf, cables running up the wall.
func _wall_terminal(at: Vector3) -> void:
	var t := Props.node(self, at, 0.0)  # +Z into the room (it's on the north wall)
	var housing := C_PLATE.darkened(0.15)
	var beige := Color(0.62, 0.6, 0.53)
	Props.box(t, Vector3(1.4, 1.6, 0.2), Vector3(0, 1.45, 0.1), housing)
	Props.box(t, Vector3(0.7, 0.56, 0.24), Vector3(0, 1.62, 0.2), beige)
	Props.box(t, Vector3(0.5, 0.38, 0.02), Vector3(0, 1.64, 0.33), Color(0.05, 0.11, 0.07))
	Props.box(t, Vector3(0.9, 0.05, 0.36), Vector3(0, 1.06, 0.36), housing.darkened(0.1))  # the shelf
	Props.box(t, Vector3(0.56, 0.05, 0.2), Vector3(0, 1.11, 0.38), beige.darkened(0.05), Vector3(8, 0, 0))
	for row in 3:
		Props.box(t, Vector3(0.48, 0.012, 0.035), Vector3(0, 1.145 + row * 0.006, 0.32 + row * 0.05), beige.darkened(0.25), Vector3(8, 0, 0))
	for k in 3:
		Props.box(t, Vector3(0.04, 1.2, 0.04), Vector3(0.5 + k * 0.08, 2.7, 0.12), Color(0.12, 0.12, 0.12))
	screen = Label3D.new()
	screen.text = "> _"
	screen.font_size = 24
	screen.pixel_size = SCREEN_PIXEL
	screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.width = SCREEN_W / SCREEN_PIXEL
	screen.modulate = Color(0.55, 0.95, 0.62)
	screen.outline_size = 0
	screen.shaded = false
	screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	screen.position = Vector3(-0.21, 1.79, 0.345)
	t.add_child(screen)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 0.95, 0.6)
	glow.light_energy = 0.3
	glow.omni_range = 2.2
	glow.position = Vector3(0, 1.6, 0.7)
	t.add_child(glow)
	hum = AudioStreamPlayer3D.new()
	hum.stream = MineDecor.hum_loop()
	hum.unit_size = 2.5
	hum.max_distance = 18.0
	hum.position = Vector3(0, 1.6, 0.3)
	t.add_child(hum)
	hum.play()
	_solid(Vector3(1.4, 2.0, 0.5), at + Vector3(0, 1.0, 0.25))
	var use_at := Props.node(t, Vector3(0, 0, 0.8))
	_examine(use_at, "Use", _use_terminal)
	use_at.set_meta("save_terminal", true)  # (the field menu's Save uses it)


func _terminal_first_words(f: FieldScene) -> void:
	if not FieldState.flag("compound_terminal_seen"):
		await f.say("Albert", "Another one of those humming machines. Like the one in the mine.", "albert", f.party[1].figure, "surprised")
		await f.say("Merlowe", "Down here it doesn't look out of place at all.", "merlowe", f.party[2].figure)


func _terminal_after_words(f: FieldScene) -> void:
	if not FieldState.flag("compound_terminal_seen"):
		FieldState.set_flag("compound_terminal_seen")
		await f.say("Merlowe", "Rested again. I won't pretend I understand it.", "merlowe", f.party[2].figure, "happy")


## A cracked window onto the assembly hall: dark glass, a crack across it,
## and beyond it, barely, the shapes of gantries.
func _window(at: Vector3) -> void:
	var w := Props.node(self, at, 90.0)  # facing east, into the room
	var frame := C_PLATE.darkened(0.25)
	Props.box(w, Vector3(1.6, 0.9, 0.12), Vector3(0, 1.7, -0.02), Color(0.04, 0.05, 0.06))  # the glass, dark
	for y in [1.23, 2.17]:
		Props.box(w, Vector3(1.7, 0.08, 0.16), Vector3(0, y, 0.02), frame)
	for x in [-0.82, 0.82]:
		Props.box(w, Vector3(0.08, 1.0, 0.16), Vector3(x, 1.7, 0.02), frame)
	# The crack: a few pale lines.
	for c in [[Vector3(-0.2, 1.8, 0.05), 35.0, 0.5], [Vector3(0.12, 1.62, 0.05), -20.0, 0.42], [Vector3(-0.05, 1.95, 0.05), 80.0, 0.3]]:
		Props.box(w, Vector3(c[2], 0.012, 0.01), c[0], Color(0.45, 0.5, 0.52), Vector3(0, 0, c[1]))
	# Beyond: a gantry's dim outline in the dark.
	Props.box(w, Vector3(0.06, 0.6, 0.06), Vector3(-0.4, 1.6, -0.9), Color(0.13, 0.14, 0.15))
	Props.box(w, Vector3(1.1, 0.06, 0.06), Vector3(0.1, 1.85, -1.1), Color(0.13, 0.14, 0.15))
	var look := Props.node(self, at + Vector3(0.8, 0, 0))
	_examine(look, "Look", _look_out_window)


func _look_out_window(f: FieldScene) -> void:
	await f.say("Merlowe", "A big hall on the other side. Too dark to make out much.", "merlowe", f.party[2].figure)
	await f.say("Albert", "Cranes, up in the rafters? Whatever they built here, they built it big.", "albert", f.party[1].figure, "worried")


## A heavy thud somewhere in the walls (low, a little dust from the ceiling).
func _thud() -> void:
	thuds += 1
	_sound(MineDecor.tone(42.0, 0.5), -6.0)
	for k in 4:
		var dust := Props.box(self, Vector3(0.05, 0.05, 0.05), Vector3(_rng.randf_range(-3.5, 3.5), 2.9, _rng.randf_range(-3.5, 3.5)), Color(0.5, 0.48, 0.44))
		var tween := dust.create_tween()
		tween.tween_property(dust, "position:y", 0.05, 1.4)
		tween.tween_callback(dust.queue_free)
	if thuds == 1 and field and not field.in_scene:
		_banter([
			[1, "Albert", "...Did you hear that? Inside the walls.", "albert", "worried"],
			[2, "Merlowe", "Something big. And it's moving.", "merlowe", "worried"],
		])


## The assembly hall: big and tall, plated walls, gantries across the top,
## a half-built frame of something in one corner, crates. Something stirs
## in the walls (dust, thuds moving closer); a few steps in, it breaks
## through the north wall (the cutscene, Thiago 23 Nov).
func _assembly() -> void:
	_plates_on_walls(func(at: Vector3): return absf(at.x) < 2.6 and at.z < -9.0)
	for z in [-5.0, 3.0]:
		Props.box(self, Vector3(23.5, 0.35, 0.5), Vector3(0, 5.2, z), C_PIPE)
		Props.box(self, Vector3(23.5, 0.08, 0.7), Vector3(0, 5.0, z), C_PLATE.darkened(0.3))
	Props.box(self, Vector3(0.5, 0.35, 8.0), Vector3(-4.0, 5.55, -1.0), C_PIPE.darkened(0.1))
	Props.box(self, Vector3(0.05, 2.2, 0.05), Vector3(-4.0, 4.3, -1.0), Color(0.15, 0.15, 0.15))  # a hook's chain
	Props.box(self, Vector3(0.3, 0.3, 0.1), Vector3(-4.0, 3.1, -1.0), C_RUST)
	# The half-built frame (north-east corner): a skeleton of beams.
	var fr := Vector3(7.5, 0, -6.0)
	for c in [Vector3(-1.2, 0, -1.0), Vector3(1.2, 0, -1.0), Vector3(-1.2, 0, 1.0), Vector3(1.2, 0, 1.0)]:
		Props.box(self, Vector3(0.2, 3.0, 0.2), fr + c + Vector3(0, 1.5, 0), C_PLATE.darkened(0.2))
	Props.box(self, Vector3(2.6, 0.2, 2.2), fr + Vector3(0, 3.0, 0), C_PLATE.darkened(0.2))
	Props.box(self, Vector3(2.0, 1.0, 1.6), fr + Vector3(0, 0.5, 0), C_PLATE.darkened(0.05))
	Props.box(self, Vector3(2.8, 0.1, 0.1), fr + Vector3(0, 1.9, -1.0), C_RUST, Vector3(0, 0, 36))
	Props.box(self, Vector3(2.8, 0.1, 0.1), fr + Vector3(0, 1.9, -1.0), C_RUST, Vector3(0, 0, -36))
	_solid(Vector3(2.8, 3.2, 2.4), fr + Vector3(0, 1.6, 0))
	for c in [Vector3(-9.5, 0, 7.5), Vector3(-8.4, 0, 8.0), Vector3(9.0, 0, 7.6)]:
		Props.box(self, Vector3(1.0, 0.9, 1.0), c + Vector3(0, 0.45, 0), Color(0.3, 0.29, 0.27))
		_solid(Vector3(1.0, 0.9, 1.0), c + Vector3(0, 0.45, 0))
	if FieldState.flag("compound_broke_in"):
		_breach_open()


func _breach_open() -> void:
	var b := get_parent().get_node_or_null("Geometry/Breach") as CSGBox3D
	if b:
		# (Out of the walls the camera hides and shows, or it'd come back:
		# Thiago, 5 Dec, saw no hole.)
		b.remove_from_group("wall")
		b.visible = false
		b.use_collision = false
		# The hole: dark behind, torn plating round its edges, the wall
		# still above it.
		var at := b.position
		var w := b.size.x
		Props.box(self, Vector3(w + 0.2, 1.6, b.size.z), Vector3(at.x, 5.2, at.z), C_PLATE.darkened(0.15))
		Props.box(self, Vector3(w - 0.3, 4.4, 2.4), Vector3(at.x, 2.2, at.z - 1.4), Color(0.03, 0.03, 0.035))
		for k in 7:
			var side := -1.0 if k % 2 == 0 else 1.0
			var y := 0.6 + k * 0.6
			Props.box(self, Vector3(_rng.randf_range(0.25, 0.6), _rng.randf_range(0.2, 0.45), 0.12),
					Vector3(at.x + side * (w * 0.5 - _rng.randf_range(0.0, 0.25)), y, at.z + 0.2), C_PLATE.darkened(0.25),
					Vector3(_rng.randf_range(-20, 20), _rng.randf_range(-30, 30), _rng.randf_range(-35, 35)))
		Props.box(self, Vector3(0.05, 1.2, 0.05), Vector3(at.x - 1.1, 3.6, at.z + 0.1), Color(0.55, 0.42, 0.22), Vector3(0, 0, 25))  # a torn wire
	for k in 8:
		Props.box(self, Vector3(_rng.randf_range(0.4, 0.9), _rng.randf_range(0.3, 0.6), _rng.randf_range(0.4, 0.8)),
				_at("breach") + Vector3(_rng.randf_range(-2.5, 2.5), 0.2, _rng.randf_range(0.6, 2.5)), C_PLATE.darkened(0.2),
				Vector3(_rng.randf_range(0, 40), _rng.randf_range(0, 90), 0))


## A thud at a point (dust shaken loose there).
func _thud_at(at: Vector3, db := -4.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = MineDecor.tone(40.0, 0.5)
	p.unit_size = 8.0
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	p.volume_db = db + linear_to_db(maxf(percent, 0.01) / 100.0)
	add_child(p)
	p.global_position = at
	p.finished.connect(p.queue_free)
	p.play()
	for k in 3:
		var dust := Props.box(self, Vector3(0.06, 0.06, 0.06), to_local(at) + Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(0.1, 0.5)), Color(0.5, 0.48, 0.44))
		var tween := dust.create_tween()
		tween.tween_property(dust, "position:y", 0.05, 1.2)
		tween.tween_callback(dust.queue_free)


## Rubble bursting out of the breach.
## The rocks lying about (the heap, what flew when the machine burst out):
## people stand clear of them.
var rubble: Array = []


## How far a floor point (global) is from the nearest rock lying about.
func clear_of_rubble(at: Vector3) -> float:
	var best := INF
	for r in rubble:
		if not is_instance_valid(r):
			continue
		var m := r as MeshInstance3D
		var half := (m.mesh as BoxMesh).size * 0.5 if m.mesh is BoxMesh else Vector3(0.4, 0.4, 0.4)
		var reach := maxf(half.x, half.z) * 1.1
		best = minf(best, Vector2(at.x - m.global_position.x, at.z - m.global_position.z).length() - reach)
	return best


func _rubble_burst(at: Vector3) -> void:
	for k in 12:
		var chunk := Props.box(self, Vector3(_rng.randf_range(0.3, 0.8), _rng.randf_range(0.2, 0.5), _rng.randf_range(0.3, 0.7)),
				at + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(0.5, 4.5), 0.2), C_PLATE.darkened(_rng.randf_range(0.1, 0.3)))
		var land := at + Vector3(_rng.randf_range(-3.0, 3.0), 0.2, _rng.randf_range(1.0, 4.0))
		rubble.append(chunk)
		var tween := chunk.create_tween().set_parallel()
		tween.tween_property(chunk, "position", land, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(chunk, "rotation", Vector3(_rng.randf_range(-2, 2), _rng.randf_range(-2, 2), 0), 0.6)


func _roar() -> void:
	_sound(MineDecor.tone(55.0, 0.9), -2.0)
	_sound(MineDecor.tone(83.0, 0.7), -8.0)


## The machine walks (tweened, its legs going) to a point over `seconds`.
## While the machine is out (its scenes), nobody stands inside it: anyone
## closer than its body and MACHINE_CLEAR is eased back out (a safety net;
## the staging keeps them apart anyway).
func _keep_clear_of_machine() -> void:
	if machine == null or not is_instance_valid(machine) or not machine.is_inside_tree() or not field.in_scene:
		return
	var reach := machine.body_radius + MACHINE_CLEAR
	for w in field.party:
		var walker := w as Node3D
		if walker == null or not is_instance_valid(walker):
			continue
		var d := walker.global_position - machine.global_position
		d.y = 0.0
		var gap := d.length() - machine.body_radius
		machine_gap = minf(machine_gap, gap)
		if d.length() < reach:
			machine_nudges += 1
			var out := d.normalized() if d.length() > 0.01 else Vector3.BACK
			walker.global_position += out * (reach - d.length())


func _machine_walk(to: Vector3, seconds: float) -> Tween:
	var d := to - machine.position
	d.y = 0.0
	if d.length() > 0.05:
		machine.rotation.y = atan2(-d.x, -d.z)
	if machine.anim:
		machine.anim.speed_override = d.length() / maxf(seconds, 0.01)
	var tween := create_tween()
	tween.tween_property(machine, "position", to, seconds)
	tween.tween_callback(func():
		if machine and machine.anim:
			machine.anim.speed_override = 0.0)
	return tween


func _machine_face(point: Vector3, seconds := 0.5) -> void:
	var d := to_local(point) - machine.position
	var yaw := atan2(-d.x, -d.z)
	var tween := create_tween()
	tween.tween_property(machine, "rotation:y", machine.rotation.y + wrapf(yaw - machine.rotation.y, -PI, PI), seconds)
	await tween.finished


## The cutscene (Thiago, 23 Nov; restaged 5 Dec): the Haywire Automaton
## breaks through the north wall (a hole left in it); the party runs for the
## way they came in and it cuts them off, then goes for Albert and Merlowe;
## a marble from Wyr, off-screen (the camera on the machine and the two),
## draws it off; Wyr tells them to run back to the camp (they hesitate;
## Wyr insists); Wyr runs west with the machine after them while Albert and
## Merlowe get out east. On into the service corridor (the chase).
## Camera: low shots on the wall, a low wide shot as it breaks through,
## alongside the run, close on the two when it turns on them.
## Where the party stands as the assembly hall's scene starts (Wyr's
## spot; the others beside them).
const ASSEMBLY_MARK := Vector3(3.0, 0, 1.4)
func _the_machine() -> void:
	FieldState.set_flag("compound_broke_in")
	var f := field
	await f.scene_begin()
	var wyr: FieldWalker = f.party[0]
	var al: FieldWalker = f.party[1]
	var me: FieldWalker = f.party[2]
	var breach := _at("breach")
	var cam := f.camera
	# (Thiago, 6 Dec) Onto their marks first, facing the north wall,
	# however they came in: the shots are staged from here.
	await f.walk_party_to(to_global(ASSEMBLY_MARK), to_global(Vector3(breach.x, 0, breach.z)))
	# Low, from beside the party, up at the north wall.
	var party_mid := to_local((al.global_position + me.global_position + wyr.global_position) / 3.0)
	cam.hold_shot(to_global(party_mid + Vector3(2.2, 0.7, 2.6)), to_global(breach + Vector3(0, 2.6, 0)), 0.9)
	await f.say("Merlowe", "It's louder in here. Closer.", "merlowe", me.figure, "worried")
	# The thuds come along the wall; the camera on the wall, low.
	cam.hold_shot(to_global(breach + Vector3(5.5, 0.8, 7.5)), to_global(breach + Vector3(-1.0, 2.4, 0)), 1.6)
	for k in 3:
		_thud_at(to_global(breach + Vector3(-6.0 + k * 3.0, 2.5, 0.4)), -2.0)
		await get_tree().create_timer(0.7).timeout
	# Close on the two.
	cam.hold_shot(to_global(to_local((al.global_position + me.global_position) / 2.0) + Vector3(0.6, 1.3, -2.6)),
			(al.global_position + me.global_position) / 2.0 + Vector3(0, 1.1, 0), 0.5)
	await f.say("Albert", "It's right behind the wall...", "albert", al.figure, "stressed")
	# It breaks through: a low wide shot of the wall.
	cam.hold_shot(to_global(breach + Vector3(-3.0, 0.5, 9.0)), to_global(breach + Vector3(0, 2.4, 0)), 0.0)
	_thud_at(to_global(breach + Vector3(0, 2.5, 0.4)), 2.0)
	_breach_open()
	_rubble_burst(breach)
	# Panic music (Thiago, 23 Nov), on through the chase till the fall.
	FieldScene.music_hold = "panic"
	Sfx.music("panic", false)
	machine = Actor.make(self, HAYWIRE_SCENE, breach + Vector3(0, 0, -1.5), PI)
	# Weapons out (Thiago, 5 Dec).
	for w in f.party:
		Actor.draw_weapon(w.figure, true, 0.45)
	await _machine_walk(breach + Vector3(0, 0, 3.0), 1.6).finished
	_roar()
	await get_tree().create_timer(0.5).timeout
	# Back the way they came! The camera alongside; the machine, quicker,
	# cuts across in front of the east door.
	var cut_off := Vector3(8.6, 0, 0.4)
	cam.hold_shot(to_global(Vector3(5.0, 2.2, 8.5)), to_global(Vector3(5.8, 1.0, -1.0)), 0.6)
	# (Albert the nearer the south-east corner, so neither runs through
	# the other on the way there: 6 Dec.)
	al.run_to(to_global(Vector3(5.3, 0, 0.8)), 4.5)
	me.run_to(to_global(Vector3(5.7, 0, -0.5)), 4.5)
	wyr.run_to(to_global(Vector3(1.6, 0, 2.4)), 4.0)  # (Wyr, behind them)
	# Along the north wall first, then down across the door: round them,
	# not through them (Thiago, 5 Dec).
	await _machine_walk(Vector3(cut_off.x, 0, -3.0), 0.95).finished
	await _machine_walk(cut_off + Vector3(0.3, 0, -0.2), 0.45).finished
	_thud_at(machine.global_position, 0.0)
	f.face_toward(al.figure, machine.global_position)
	f.face_toward(me.figure, machine.global_position)
	f.face_toward(wyr.figure, machine.global_position)
	# It turns on Albert and Merlowe and charges; they run, and end up
	# backed into the south-east corner, the machine over them (Thiago,
	# 5 Dec). The camera low in the south-west, Wyr out of the shot.
	var corner := Vector3(6.2, 0, 8.4)
	var pair := (al.global_position + me.global_position) / 2.0
	await _machine_face(pair, 0.35)
	_roar()
	al.run_to(to_global(corner + Vector3(-0.5, 0, 0.1)), 4.6)
	me.run_to(to_global(corner + Vector3(0.5, 0, -0.2)), 4.6)
	cam.hold_shot(to_global(Vector3(0.6, 3.0, 9.3)), to_global(corner + Vector3(0, 1.2, -1.4)), 0.8)
	# (A beat later and a little slower than them, stopping well short: it
	# never runs through them, Thiago 5 Dec.)
	await get_tree().create_timer(0.35).timeout
	await _machine_walk(corner + Vector3(0, 0, -3.3), 1.9).finished
	_thud_at(machine.global_position, 0.0)
	f.face_toward(al.figure, machine.global_position)
	f.face_toward(me.figure, machine.global_position)
	await f.say("Albert", "{fear}It's going for us!{/fear}", "albert", al.figure, "stressed")
	# A marble from off-screen pings off its plates.
	f.face_toward(wyr, machine.global_position)
	var dir := machine.global_position - wyr.global_position
	dir.y = 0.0
	Actor.gesture(wyr.figure, Actor.TOSS)
	f.tools.throw_marble(f.tools.throw_from(), dir.normalized())
	await get_tree().create_timer(0.45).timeout
	_sound(MineDecor.tone(1500.0, 0.05), -6.0)
	await _machine_face(wyr.global_position)
	# And there's Wyr.
	cam.hold_shot(to_global(to_local(wyr.global_position) + Vector3(-1.2, 1.4, 2.4)), wyr.global_position + Vector3(0, 1.0, 0), 0.4)
	await f.say("Wyr", "{shout}Over here!{/shout}", "wyr", wyr.figure, "stern")
	# All four, from the south-west corner (under the pipes): Wyr to the
	# left, the machine in the middle, the two cornered to the right.
	var mid4 := (machine.global_position + wyr.global_position + al.global_position + me.global_position) / 4.0
	cam.hold_shot(to_global(Vector3(-3.0, 3.8, 9.4)), mid4 + Vector3(-1.2, 0.9, -0.8), 0.7)
	await f.say("Wyr", "Albert, Merlowe, {shout}go!{/shout} Back to the camp!", "wyr", wyr.figure, "stressed")
	await f.say("Merlowe", "And leave you with that thing? {em}No!{/em}", "merlowe", me.figure, "stern")
	await f.say("Albert", "We can fight it together, Wyr!", "albert", al.figure, "stressed")
	await f.say("Wyr", "I'll be fine. Getting you two out safe comes first. Go!", "wyr", wyr.figure, "stern")
	await f.say("Merlowe", "...You'd better come back to us, Wyr.", "merlowe", me.figure, "sad")
	await f.say("Albert", "We'll bring help. Hold on!", "albert", al.figure, "worried")
	# Wyr runs west, the machine after them; once it's turned away, the two
	# run round it and out east. A high wide shot of them parting.
	cam.hold_shot(to_global(Vector3(2.0, 4.4, 9.5)), to_global(Vector3(1.0, 0.5, 0.5)), 0.8)
	var west := to_global(_at("door_west"))
	_machine_walk(to_local(west) + Vector3(5.0, 0, 0), machine.position.distance_to(to_local(west)) / 3.2)
	var east := to_global(_at("door_east"))
	var round_it := to_global(Vector3(9.5, 0, 3.0))
	(func():
		await get_tree().create_timer(0.6).timeout
		await al.run_to(round_it, 4.5)
		al.run_to(east, 4.5)).call()
	(func():
		await get_tree().create_timer(0.75).timeout
		await me.run_to(round_it + Vector3(0.6, 0, 0.6), 4.5)
		me.run_to(east + Vector3(0, 0, 0.7), 4.5)).call()
	await wyr.run_to(west, 4.6)
	await f._fade_to(1.0)
	f.part_ways(1)
	f._load_room(CORRIDOR_ROOM, "from_assembly")
	var next: CompoundDecor = f.room.get_node("Decor")
	next.field = f
	await next.chase(f)


## The service corridor: pipes along the north wall (they come down as the
## machine passes), a dead end west where the floor's weak.
func _corridor() -> void:
	_plates_on_walls()
	pipes.clear()
	for k in 6:
		var x := 11.0 - k * 4.0
		var pipe := Props.node(self, Vector3(x, 2.3, -1.2))
		Props.cyl(pipe, 0.1, 0.1, 3.6, Vector3.ZERO, C_PIPE, Vector3(0, 0, 90), 6)
		Props.box(pipe, Vector3(0.06, 0.4, 0.06), Vector3(-1.2, 0.25, -0.1), C_PLATE.darkened(0.3))
		Props.box(pipe, Vector3(0.06, 0.4, 0.06), Vector3(1.2, 0.25, -0.1), C_PLATE.darkened(0.3))
		pipes.append(pipe)
	# Collapsed beams and plates stacked from the floor at the dead end.
	var d := _at("dead_end")
	for k in 5:
		var h := _rng.randf_range(0.35, 0.65)
		var y := h * 0.5 + (0.35 if k >= 3 else 0.0)
		Props.box(self, Vector3(_rng.randf_range(0.7, 1.4), h, _rng.randf_range(0.5, 1.0)),
				d + Vector3(-0.85 + (k % 2) * 0.2, y, -0.9 + k * 0.45), C_PLATE.darkened(_rng.randf_range(0.1, 0.3)),
				Vector3(_rng.randf_range(-12, 12), _rng.randf_range(0, 90), _rng.randf_range(-12, 12)))
	Props.box(self, Vector3(0.18, 2.1, 0.18), d + Vector3(-0.65, 0.95, 0.25), C_PIPE, Vector3(16, 0, -28))
	# Hairline cracks in the weak floor (they spread when it gives).
	var weak := get_parent().get_node_or_null("Geometry/WeakFloor") as CSGBox3D
	if weak:
		for k in 3:
			Props.box(self, Vector3(_rng.randf_range(0.8, 1.6), 0.012, 0.03), Vector3(weak.position.x + _rng.randf_range(-2.5, 2.5), 0.006, _rng.randf_range(-1.2, 1.2)),
					Color(0.12, 0.12, 0.12), Vector3(0, _rng.randf_range(0, 180), 0))


## The chase (still the cutscene): Wyr runs for it down the corridor, the
## camera alongside; the machine comes after, pipes coming down; the dead
## end; cornered; the floor gives way and both fall. Wyr comes to in the
## lower chamber (stage 7 goes on from there).
func chase(f: FieldScene) -> void:
	var wyr: FieldWalker = f.leader
	var dead := _at("dead_end")
	machine = Actor.make(self, HAYWIRE_SCENE, Vector3(16.0, 0, 0), PI / 2.0)
	chasing = true
	await f._fade_to(0.0)
	_roar()
	_machine_walk(dead + Vector3(4.6, 0, 0), (16.0 - dead.x - 4.6) / 3.9)
	await wyr.run_to(to_global(dead), 4.8)
	f.face_toward(wyr, machine.global_position)
	while machine.position.x > dead.x + 4.7:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	chasing = false
	# Cornered.
	f.camera.hold_shot(to_global(dead + Vector3(3.2, 3.6, 11.0)), to_global(dead + Vector3(2.8, 2.2, 0)), 0.6)
	_roar()
	var arm := machine.find_child("ArmL", true, false) as Node3D
	if arm:
		var lift := create_tween()
		lift.tween_property(arm, "rotation:x", -1.9, 0.8)
	await get_tree().create_timer(1.0).timeout
	# The floor gives; the music cuts out.
	FieldScene.music_hold = "none"
	Sfx.stop_music()
	_sound(MineDecor.tone(35.0, 1.2), 0.0)
	var weak := get_parent().get_node_or_null("Geometry/WeakFloor") as CSGBox3D
	for k in 6:
		Props.box(self, Vector3(_rng.randf_range(1.0, 2.2), 0.014, 0.04), Vector3(weak.position.x + _rng.randf_range(-3.0, 3.0), 0.008, _rng.randf_range(-1.4, 1.4)),
				Color(0.08, 0.08, 0.08), Vector3(0, _rng.randf_range(0, 180), 0))
	await get_tree().create_timer(0.7).timeout
	if weak:
		weak.visible = false
		weak.use_collision = false
	wyr.set_physics_process(false)
	var fall := create_tween().set_parallel()
	fall.tween_property(wyr, "global_position:y", wyr.global_position.y - 12.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(machine, "position:y", machine.position.y - 12.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.6).timeout
	await f._fade_to(1.0)
	FieldState.set_flag("compound_fell")
	_land(f, wyr)


## (After the corridor's gone: the rest runs on the field, not on this
## room's decor, which is freed with the room.)
static func _land(f: FieldScene, wyr: FieldWalker) -> void:
	f._load_room(LOWER_ROOM, "from_fall")
	wyr.set_physics_process(true)
	f.camera.release_shot()
	var decor := f.room.get_node_or_null("Decor") as CompoundDecor
	if decor:
		await decor.landing(f)
	else:
		await f._fade_to(0.0)
		await f.scene_end()


## The storage hall: shelving dressed with boxes and old canisters, crates
## about; the sentries are the room's own field enemies (sight cones on the
## floor; shelves block their view; a marble stuns one, or makes it look
## where it clacked).
func _storage() -> void:
	_plates_on_walls()
	for n in get_parent().get_node("Geometry").get_children():
		var shelf := n as CSGBox3D
		if shelf == null or not String(shelf.name).begins_with("Shelf_"):
			continue
		var length := shelf.size.x
		var count := int(length / 0.9)
		for level in 3:
			var y := 0.35 + level * 0.7
			Props.box(self, Vector3(length, 0.04, 0.74), shelf.position + Vector3(0, y - 1.1 + 0.3, 0), C_PLATE.darkened(0.3))
			for k in count:
				if _rng.randf() < 0.35:
					continue
				var x := shelf.position.x - length / 2.0 + (k + 0.5) * (length / count)
				var at := Vector3(x, y - 1.1 + 0.32, shelf.position.z) + shelf.position * Vector3(0, 1, 0)
				if _rng.randf() < 0.5:
					var sz := Vector3(_rng.randf_range(0.4, 0.7), _rng.randf_range(0.25, 0.45), 0.5)
					Props.box(self, sz, at + Vector3(0, sz.y / 2.0, 0), Color(0.36, 0.3, 0.22).darkened(_rng.randf_range(0, 0.2)))
				else:
					for c in 2:
						Props.cyl(self, 0.12, 0.12, 0.38, at + Vector3(-0.15 + c * 0.3, 0.19, 0), C_RUST.lerp(C_PLATE, _rng.randf()), Vector3.ZERO, 6)


## The junction: the shutter west (to the storage hall) with three lamps
## over it, one per plate on the sorting floor (red, green when done);
## wires from it along the wall to the open way north.
func _junction() -> void:
	_plates_on_walls(func(at: Vector3): return absf(at.z) < 2.0 and at.x < -3.0)
	var d := _at("shutter")
	shutter = Props.node(self, d)
	Props.box(shutter, Vector3(0.12, 2.9, 3.2), Vector3(0.1, 1.45, 0), C_PLATE.darkened(0.15))
	for k in 6:
		Props.box(shutter, Vector3(0.14, 0.04, 3.1), Vector3(0.1, 0.3 + k * 0.45, 0), C_PLATE.darkened(0.35))
	var shut := _solid(Vector3(0.3, 3.0, 3.3), d + Vector3(0.1, 1.5, 0))
	shutter.set_meta("solid", shut)
	Props.box(self, Vector3(0.12, 0.3, 1.3), d + Vector3(0.22, 2.75, 0), C_PIPE)
	lamps.clear()
	for k in 3:
		var lamp := Props.box(self, Vector3(0.1, 0.16, 0.28), d + Vector3(0.3, 2.75, -0.4 + k * 0.4), LAMP_ON if FieldState.flag("sort_plate_%d" % k) else LAMP_OFF)
		lamps.append(lamp)
	# Wires: along the wall from the lamps, round the corner, to the way north.
	Props.box(self, Vector3(0.05, 0.05, 2.4), d + Vector3(0.25, 2.6, -1.9), Color(0.2, 0.2, 0.2))
	Props.box(self, Vector3(3.6, 0.05, 0.05), Vector3(-2.0, 2.6, -3.95), Color(0.2, 0.2, 0.2))
	# The worn floor plan on the south wall (a few words still readable).
	var sign := Props.node(self, Vector3(1.5, 1.6, 3.95))
	Props.box(sign, Vector3(1.4, 0.9, 0.04), Vector3.ZERO, Color(0.33, 0.33, 0.3))
	Props.box(sign, Vector3(1.1, 0.04, 0.05), Vector3(0, 0.15, -0.01), Color(0.2, 0.22, 0.2))
	Props.box(sign, Vector3(0.04, 0.5, 0.05), Vector3(-0.2, -0.05, -0.01), Color(0.2, 0.22, 0.2))
	_examine(sign, "Read", _read_plan)
	if FieldState.flag("compound_sort_solved"):
		_open_shutter_pose()


func _read_plan(f: FieldScene) -> void:
	await f.say("", "A floor plan, faded almost white. Most of it's gone.", "none")
	await f.say("", "\"...INTAKE...   ...SORTING...   ...STORAGE...   ...ASSEMBLY...\"", "none")
	await f.say("Albert", "Assembly... of what, I wonder.", "albert", f.party[1].figure, "worried")


func _open_shutter_pose() -> void:
	shutter.position.y = 2.7
	var shut: Node = shutter.get_meta("solid", null)
	if shut:
		shut.queue_free()
		shutter.remove_meta("solid")


## The sorting floor: three tracks across the room, a short spur off each
## to a plate; an automaton rolls back and forth on each. Knock one off
## (a marble) as it passes its spur and it rolls down onto the plate and
## stays. The far track sits behind a short low wall: a straight shot past its end, or bank a marble off the east
## wall to reach it. All three: the junction's shutter opens.
func _sorting() -> void:
	_plates_on_walls()
	var list := get_parent().get_node_or_null("Enemies")
	sorters.clear()
	for e in (list.get_children() if list else []):
		if e is RoundAutomaton:
			sorters.append(e)
	# The tracks, the spurs, the plates.
	sort_plates.clear()
	for i in SPURS.size():
		var spur_x: float = SPURS[i][0]
		var plate_at: Vector3 = SPURS[i][1]
		var lane_z := 0.0
		if i < sorters.size():
			lane_z = (sorters[i] as Node3D).position.z
		_track_strip(Vector3(-8.0, 0, lane_z), Vector3(8.0, 0, lane_z), 0.0)
		_track_strip(Vector3(spur_x, 0, lane_z), plate_at, 0.002)
		Props.cyl(self, SORT_PLATE_R + 0.08, SORT_PLATE_R + 0.08, 0.04, plate_at + Vector3(0, 0.02, 0), C_PLATE.darkened(0.3), Vector3.ZERO, 10)
		var done := FieldState.flag("sort_plate_%d" % i)
		var top := Props.cyl(self, SORT_PLATE_R, SORT_PLATE_R, 0.06, plate_at + Vector3(0, 0.02 if done else 0.05, 0), C_PLATE.lightened(0.1), Vector3.ZERO, 10)
		sort_plates.append([plate_at, top, done])
		if i < sorters.size():
			var a: RoundAutomaton = sorters[i]
			a.set_meta("track", i)
			if done:
				# Already sorted: it sits on its plate.
				a.process_mode = Node.PROCESS_MODE_DISABLED
				a.global_position = to_global(plate_at)
			else:
				a.knock_along_track = true
				a.stunned.connect(_on_sorter_knocked)
	# Railing along the walkway's edge (marbles roll under the rail).
	for k in 10:
		Props.box(self, Vector3(0.1, 1.1, 0.1), Vector3(-8.5 + k * (17.0 / 9.0), 0.55, 2.5), C_PIPE)
	Props.box(self, Vector3(17.1, 0.08, 0.08), Vector3(0.0, 1.06, 2.5), C_PIPE)
	Props.box(self, Vector3(17.1, 0.06, 0.06), Vector3(0.0, 0.62, 2.5), C_PIPE.darkened(0.12))


## A sorting automaton knocked: near its spur (and not pushed back the
## way it came), it rolls down the spur onto its plate and stays there.
func _on_sorter_knocked(e: FieldEnemy) -> void:
	var i: int = e.get_meta("track", -1)
	if i < 0 or sort_plates[i][2]:
		return
	var spur_x: float = SPURS[i][0]
	var plate_at: Vector3 = SPURS[i][1]
	var at := to_local(e.global_position)
	var spur_dir := (plate_at - Vector3(spur_x, 0, at.z)).normalized()
	# (The marble's own way: the knock itself only runs along the groove.)
	var hit: Vector3 = e.get_meta("hit_dir", e._knock.normalized())
	if absf(at.x - spur_x) > 0.8 or hit.dot(spur_dir) < -0.2:
		return  # (just stunned: it'll carry on)
	sort_plates[i][2] = true
	FieldState.set_flag("sort_plate_%d" % i)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	var tween := create_tween()
	tween.tween_property(e, "global_position", to_global(Vector3(spur_x, 0, at.z)), 0.25)
	tween.tween_property(e, "global_position", to_global(plate_at), 0.7).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_sound(MineDecor.tone(520.0 + i * 130.0, 0.18), -12.0)
	var top: MeshInstance3D = sort_plates[i][1]
	top.position.y = plate_at.y + 0.02
	if sort_plates.all(func(p): return p[2]):
		FieldState.set_flag("compound_sort_solved")
		await get_tree().create_timer(0.6).timeout
		_sound(MineDecor.tone(70.0, 0.9), -10.0)
		if field and not field.in_scene:
			_banter([
				[2, "Merlowe", "That's all three.", "merlowe", "happy"],
				[1, "Albert", "Something opened, back in the junction. Hear it?", "albert", "surprised"],
			])


## (Tests) The intro: how far the stopped automaton's cone ended up off Wyr
## (degrees).
var intro_cone_error := INF


## A round automaton's alarm: a sentry comes out of the alcove and the
## party has to fight it; once it's beaten, nothing's left to answer.
func _on_alarm(_who: FieldEnemy) -> void:
	if intro_running or field == null or field.in_scene or field.changing:
		return
	if sentry and not FieldState.flag("won_intake_sentry"):
		_sentry_attacks(false)
	elif not FieldState.flag("compound_alarm_empty"):
		FieldState.set_flag("compound_alarm_empty")
		_banter([[1, "Albert", "It's calling for help... and there's nothing left to answer.", "albert", "worried"]])


## The round automatons roll on again after the intro.
func _unfreeze_automatons() -> void:
	if not intro_frozen:
		return
	intro_frozen = false
	for b in automatons:
		if is_instance_valid(b):
			b.hold = false
			b.process_mode = Node.PROCESS_MODE_INHERIT


## The sentry comes out and the fight starts (from the intro, or a later
## alarm while it's still in there).
func _sentry_attacks(in_scene: bool) -> void:
	var f := field
	if not in_scene:
		await f.scene_begin()
	await _open_alcove(f.leader.global_position)
	f.frame([sentry.global_position] + f.party_points())
	await f.say("Albert", "The wall... something's coming out of it!", "albert", f.party[1].figure, "surprised")
	# Weapons out (Thiago, 5 Dec).
	for w in f.party:
		Actor.draw_weapon(w.figure, true, 0.45)
	await f.say("Merlowe", "It called for help. Get ready!", "merlowe", f.party[2].figure, "stern")
	await f.scene_end()
	_unfreeze_automatons()
	f.start_set_fight([{"scene": SENTRY_SCENE, "pos": sentry.global_position, "facing": sentry.rotation.y,
			"name": "IntakeSentry"}], {"kind": "intake_sentry", "can_escape": false})


## The first time in: the round automatons on their circuit; one comes at
## the party; Wyr knocks it back with a marble (tools work on enemies);
## it beeps; the alcove opens; the sentry attacks.
func _intake_intro() -> void:
	FieldState.set_flag("compound_intake_seen")
	intro_running = true
	var f := field
	for a in automatons:
		a.calm_left = 9999.0  # (only the scene decides who notices)
	await f.scene_begin()
	f.talk_ui.skippable = false  # (Thiago, 23 Nov: it has to play out as staged)
	# (Thiago, 5 Dec) The whole room is a scene up to the fight, to show how
	# they work: first a look at them rolling their circuit, each sight cone
	# sweeping the floor ahead of it.
	var nearest_a: RoundAutomaton = automatons[0]
	for b in automatons:
		if b.global_position.distance_to(f.leader.global_position) < nearest_a.global_position.distance_to(f.leader.global_position):
			nearest_a = b
	var watch_at := nearest_a.global_position
	f.camera.hold_shot(watch_at + Vector3(0, 5.5, 4.5), watch_at, 0.8)
	await get_tree().create_timer(0.8).timeout
	var watched := 0.8
	while watched < 2.6:
		await get_tree().process_frame
		watched += get_process_delta_time()
		if is_instance_valid(nearest_a):
			f.camera.hold_shot(nearest_a.global_position + Vector3(0, 5.5, 4.5), nearest_a.global_position, 0.0, false)
	# (Thiago, 6 Dec) From the first line on they hold still on their track
	# (one rolling past mid-talk broke the scene); only the one that spots
	# the party moves. They roll on once the scene's over.
	for b in automatons:
		b.process_mode = Node.PROCESS_MODE_DISABLED
	intro_frozen = true
	f.frame(automatons.map(func(a): return a.global_position) + f.party_points())
	await f.say("Merlowe", "They're moving. On their own... after all this time.", "merlowe", f.party[2].figure, "surprised")
	await f.say("Albert", "Round ones, keeping to that track. Like they're still on duty.", "albert", f.party[1].figure, "worried")
	# The nearest stops on its track and turns its eye on the party (it
	# stays on the track: Thiago, 23 Nov).
	var a: RoundAutomaton = automatons[0]
	for b in automatons:
		if b.global_position.distance_to(f.leader.global_position) < a.global_position.distance_to(f.leader.global_position):
			a = b
	a.process_mode = Node.PROCESS_MODE_DISABLED
	# The head turns, and its sight cone swings round with it onto them.
	var turn := create_tween()
	var from_yaw := a.facing
	turn.tween_method(func(k: float):
		# (Aimed at where Wyr is now: they may still be stepping in.)
		var now := f.leader.global_position - a.global_position
		a.look_toward(lerp_angle(from_yaw, atan2(-now.x, -now.z), k)), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	f.frame([a.global_position] + f.party_points())
	await f.say("Albert", "It's stopped... it's looking right at us!", "albert", f.party[1].figure, "stressed")
	if turn.is_running():
		await turn.finished
	# (Tests) How far its cone points off Wyr once it's turned.
	var at_wyr := f.leader.global_position - a.global_position
	intro_cone_error = rad_to_deg(Vector3(-sin(a.facing), 0, -cos(a.facing)).angle_to(Vector3(at_wyr.x, 0, at_wyr.z).normalized()))
	if a._cone:
		intro_cone_error = maxf(intro_cone_error, rad_to_deg(absf(wrapf(a._cone.rotation.y - a.facing, -PI, PI))))
	# Wyr throws, without thinking: it's only stunned (no knock off the
	# track).
	f.face_toward(f.leader, a.global_position)
	a.hold = true  # (only stunned and turned: it doesn't roll off mid-scene)
	a.process_mode = Node.PROCESS_MODE_INHERIT
	a.calm_left = 9999.0
	a.state = FieldEnemy.State.UNAWARE
	a.no_knock = true
	await get_tree().create_timer(0.25).timeout
	var from := f.tools.throw_from()
	var dir := a.global_position - from
	dir.y = 0.0
	f.tools.throw_marble(from, dir.normalized())
	var waited := 0.0
	while not a.is_stunned() and waited < 2.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if not a.is_stunned():
		a.marble_hit(dir)  # (in case the throw went wide: the scene says it hit)
	await f.say("Merlowe", "You hit it! It's... stopped?", "merlowe", f.party[2].figure, "surprised")
	await f.say("Albert", "Those marbles are good for more than plates, then.", "albert", f.party[1].figure, "happy")
	while a.is_stunned():
		await get_tree().process_frame
	a.no_knock = false
	# It comes round, sees them, and calls.
	a.process_mode = Node.PROCESS_MODE_INHERIT
	a.face_toward_point(f.leader.global_position)
	a._sound_alarm()
	await get_tree().create_timer(0.7).timeout
	intro_running = false
	f.talk_ui.skippable = true
	for b in automatons:
		b.calm_left = 3.0  # (still held: they roll on after the scene)
	await _sentry_attacks(true)


## Back from the fight: a few words, once.
func _intake_after() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if field == null or not is_inside_tree():
		return
	FieldState.set_flag("compound_intake_after")
	_banter([
		[2, "Merlowe", "It fell apart the moment you hit it.", "merlowe", "neutral"],
		[1, "Albert", "Rusted through. And that little round one called it, didn't it?", "albert", "worried"],
		[2, "Merlowe", "Then we'd better stay out of their sight.", "merlowe", "stern"],
	])


func holds_fade_on_enter() -> bool:
	return kind == "lower" and FieldState.flag("won_haywire") and not FieldState.flag("haywire_beaten")


func field_enter(f: FieldScene) -> void:
	super.field_enter(f)
	if kind == "lower":
		_lower_enter(f)
	if kind == "shaft":
		_shaft_enter(f)
	if kind == "intake" and FieldState.flag("won_intake_sentry") and not FieldState.flag("compound_intake_after"):
		_intake_after()


var _intake_wait := 0.0


## (Tests) The closest anyone came to the machine in its scenes (edge to
## edge), and how often the guard below had to step in.
var machine_gap := INF
var machine_nudges := 0
## Room left between the machine's body and a person (Thiago, 5 Dec: it
## mustn't walk into them).
const MACHINE_CLEAR := 0.45


func _process(delta: float) -> void:
	super._process(delta)
	if field == null or field.leader == null:
		return
	_keep_clear_of_machine()
	if kind == "intake" and not FieldState.flag("compound_intake_seen") and not field.in_scene and not field.changing:
		_intake_wait += delta
		if _intake_wait > 0.3:
			_intake_intro()  # (straight away on coming in: nobody moves till it's played)
	if kind == "corridor" and chasing and field.leader:
		# The camera runs alongside Wyr.
		var x := field.leader.global_position.x
		field.camera.hold_shot(Vector3(x - 0.5, 4.2, 12.5), Vector3(x - 3.0, 1.9, 0), 0.0)
		for p in pipes:
			if is_instance_valid(p) and not p.has_meta("down") and machine and machine.position.x < p.position.x + 1.5:
				p.set_meta("down", true)
				_sound(MineDecor.tone(180.0, 0.25), -8.0)
				var t := create_tween().set_parallel()
				t.tween_property(p, "position:y", 0.15, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_property(p, "rotation:z", _rng.randf_range(-0.5, 0.5), 0.45)
	if field.in_scene or field.changing:
		return
	# (Once the party's in, not still in the doorway: there the balloon
	# covered them; Thiago's screenshot tour, 7 Dec.)
	if kind == "junction" and not FieldState.flag("compound_junction_seen") and to_local(field.leader.global_position).x < 1.0 \
			and field.party.all(func(p): return to_local(p.global_position).x < 3.4):
		FieldState.set_flag("compound_junction_seen")
		_banter([
			[2, "Merlowe", "That shutter's not moving. Three little lamps over it, all red.", "merlowe", "worried"],
			[1, "Albert", "And wires running off that way... toward the open door.", "albert", "neutral"],
		])
	if kind == "assembly" and not FieldState.flag("compound_broke_in") and not field.in_scene and not field.changing:
		# Something stirs in the walls: thuds and dust, closer each time.
		_stir_t -= delta
		if _stir_t <= 0.0:
			_stir_t = _rng.randf_range(1.8, 3.0)
			_stir_k += 1
			var along := clampf(10.0 - _stir_k * 2.0, 0.0, 10.0) * (1.0 if _stir_k % 2 == 0 else -1.0)
			_thud_at(to_global(_at("breach") + Vector3(along, 2.5, 0.4)), -10.0 + minf(_stir_k * 1.5, 8.0))
		if to_local(field.leader.global_position).x < 4.0:
			_the_machine()
			return
	if kind == "terminal" and not field.in_scene:
		_thud_t -= delta
		if _thud_t <= 0.0:
			_thud_t = _rng.randf_range(8.0, 14.0)
			_thud()
	if kind == "storage" and not FieldState.flag("compound_storage_seen") and to_local(field.leader.global_position).x < 7.0:
		FieldState.set_flag("compound_storage_seen")
		_banter([
			[2, "Merlowe", "More sentries. These ones are awake... watch where they're looking.", "merlowe", "worried"],
			[1, "Albert", "We can slip past behind the shelves. Or fight them, if it comes to that.", "albert", "neutral"],
			[2, "Merlowe", "And if one turns our way, a marble should blind it for a moment.", "merlowe", "neutral"],
		])
	if kind == "sorting" and not FieldState.flag("compound_sorting_seen") and to_local(field.leader.global_position).z < 5.5:
		FieldState.set_flag("compound_sorting_seen")
		_banter([
			[1, "Albert", "More of the round ones. They're not even looking at us.", "albert", "surprised"],
			[2, "Merlowe", "Back and forth on their tracks... and those branches lead to plates.", "merlowe", "neutral"],
			[1, "Albert", "Knock one off its track at just the right moment, and...", "albert", "happy"],
		])
	if kind == "stairs":
		var x := to_local(field.leader.global_position).x
		var half := spot("halfway")
		if half and not _light_on and x < half.position.x + 2.5:
			_flicker_on()
		if half and not field.in_scene and not FieldState.flag("compound_stairs_seen") and x < half.position.x:
			FieldState.set_flag("compound_stairs_seen")
			_banter([
				[1, "Albert", "Concrete... and metal under that. This has been under the mine all this time?", "albert", "surprised"],
				[2, "Merlowe", "Longer than the mine, I'd say. Look at the rust on it.", "merlowe", "worried"],
			])


## The dead light coming on: a few stuttering flashes, a buzz, then on.
func _flicker_on() -> void:
	_light_on = true
	if light == null:
		return
	_sound(MineDecor.tone(120.0, 0.25), -24.0)
	for e in [0.6, 0.0, 0.9, 0.1, 0.0, 1.1]:
		if not is_inside_tree():
			return
		light.light_energy = e
		if _lamp:
			_lamp.material_override = Figure.material(Color(0.85, 0.9, 0.92) if e > 0.3 else Color(0.25, 0.27, 0.27))
		await get_tree().create_timer(_rng.randf_range(0.06, 0.16)).timeout
	light.light_energy = 1.1
	if _lamp:
		_lamp.material_override = Figure.material(Color(0.85, 0.9, 0.92))



# --- The lower chamber (stage 7: the Haywire Automaton) ----------------------
## Where Wyr lands: a heap of the corridor's floor in the middle, the shield
## in pieces and the helmet's plume on the floor by it. The fight is a set
## fight ("haywire", the boss's music, no escape); the respawn point moves
## here. A loss in the second part never comes back here: the fight starts
## over (FieldFight.defeat "retry").
## Flags: "compound_landed", "won_haywire", "haywire_beaten".
## Lines by Claude (Thiago to review).

const HEAP := Vector3(0, 0, -2.0)
## Where the helmet lies after the fight (tossed in it: HelmetOff), and
## how (on its side).
const HELMET_AT := Vector3(2.75, 0, 2.3)
const HELMET_LIES := HelmetOff.LIES
const MACHINE_AT := Vector3(0, 0, -5.0)


func _lower() -> void:
	_plates_on_walls()
	_service_door()
	# The heap of floor that came down with them; the hole far above.
	for k in 16:
		rubble.append(Props.box(self, Vector3(_rng.randf_range(0.5, 1.4), _rng.randf_range(0.25, 0.6), _rng.randf_range(0.5, 1.2)),
				HEAP + Vector3(_rng.randf_range(-3.0, 3.0), _rng.randf_range(0.1, 0.4), _rng.randf_range(-2.0, 2.0)),
				C_CONCRETE.darkened(_rng.randf_range(0.0, 0.3)), Vector3(_rng.randf_range(-25, 25), _rng.randf_range(0, 180), _rng.randf_range(-25, 25))))
	var hole := OmniLight3D.new()
	hole.light_color = Color(0.7, 0.75, 0.8)
	hole.light_energy = 0.5
	hole.omni_range = 9.0
	hole.position = HEAP + Vector3(0, 6.0, 0)
	add_child(hole)
	# Wyr's shield in pieces, the plume.
	var by := _at("from_fall") + Vector3(0.9, 0, 0.6)
	Props.box(self, Vector3(0.44, 0.07, 0.34), by + Vector3(0, 0.04, 0), C_SHIELD, Vector3(0, 30, 6))
	Props.box(self, Vector3(0.3, 0.07, 0.22), by + Vector3(0.5, 0.04, 0.3), C_SHIELD, Vector3(0, -50, -4))
	Props.box(self, Vector3(0.07, 0.08, 0.34), by + Vector3(0.1, 0.05, 0.05), C_GOLD, Vector3(0, 30, 0))
	Props.box(self, Vector3(0.18, 0.07, 0.14), by + Vector3(-0.6, 0.04, -0.3), C_SHIELD.darkened(0.2), Vector3(0, 10, 0))
	var helm: Node3D = null
	if FieldState.flag("helmet_off"):
		helm = WyrGear.helmet_prop(self)
		helm.position = HELMET_AT + Vector3(0, 0.12, 0)
		helm.rotation_degrees = HELMET_LIES
	if FieldState.flag("won_haywire"):
		_machine_down()
		# Things to look at, after the fight (Thiago, 23 Nov).
		if _in_field():
			_examine(Props.node(self, by), "Look", _look_shield)
			if helm:
				_examine(helm, "Look", _look_helmet)
			_examine(machine, "Look", _look_machine)


## (Wyr's shield: the knight's own colours.)
const C_SHIELD := Color(0.25, 0.42, 0.8)
const C_GOLD := Color(0.92, 0.74, 0.3)


## Beaten: slumped forward, face to the ground, not moving (Thiago, 23
## Nov): its lens dark.
func _machine_down() -> void:
	machine = Actor.make(self, HAYWIRE_SCENE, MACHINE_AT + Vector3(0, 0, -1.0), 0.0)
	machine.rotation = Vector3(deg_to_rad(-42), deg_to_rad(20), deg_to_rad(6))
	machine.position.y = -1.1
	get_tree().process_frame.connect(_machine_still, CONNECT_ONE_SHOT)


func _machine_still() -> void:
	if not is_instance_valid(machine):
		return
	if machine.anim:
		machine.anim.process_mode = Node.PROCESS_MODE_DISABLED
	for mi in machine.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh is CylinderMesh and is_equal_approx((m.mesh as CylinderMesh).top_radius, 0.11) \
				and is_equal_approx((m.mesh as CylinderMesh).height, 0.07):
			m.material_override = Figure.material(Color(0.12, 0.1, 0.08))  # (the lens, dark)


func _lower_enter(f: FieldScene) -> void:
	field = f
	if FieldState.flag("won_haywire") and not FieldState.flag("haywire_beaten"):
		_haywire_after()


## Losing the second part (with Aurora): black, these lines, the fight
## again (Thiago, 23 Nov).
const HAYWIRE_LOST := ["...", "No.", "This is a mistake.", "Try again."]
const HAYWIRE_OPTS := {"kind": "haywire", "can_escape": false, "boss": true,
	"defeat": "retry", "defeat_lines": HAYWIRE_LOST, "defeat_voice": "aurora"}


## The haywire fight from where the machine stands.
func haywire_fight() -> Array:
	return [{"scene": HAYWIRE_SCENE, "pos": machine.global_position if machine else to_global(MACHINE_AT),
		"facing": machine.rotation.y if machine else 0.0, "name": "haywire", "display": "Haywire Automaton"}]


## Lying after the fall: tipped onto their back (radians), lifted so they
## don't sink into the floor (m).
const LIE_TILT := PI / 2.0
const LIE_LIFT := 0.14


## Wyr comes to; the machine climbs out of the heap; nervous, Wyr dares it.
func landing(f: FieldScene) -> void:
	field = f
	FieldState.set_flag("compound_landed")
	FieldState.respawn_room = LOWER_ROOM
	FieldState.respawn_entry = "from_fall"
	var wyr := f.leader.figure
	# A scene from here to the fight: no swinging, no tools, no walking off
	# (Thiago, 24 Nov: J swung Wyr's arm as they got up).
	f.in_scene = true
	f._set_frozen(true)
	WyrGear.break_gear(wyr)
	f.face_toward(wyr, to_global(HEAP))
	# Flat on their back where they fell; then, slowly, up: propped on the
	# good arm, onto a knee, a sway, standing. Only then the arm (Thiago,
	# 23 Nov: they were kneeling from the first frame).
	var base_y := wyr.position.y
	wyr.rotation.x = LIE_TILT
	wyr.position.y = base_y + LIE_LIFT
	# Limbs slack where they lie (not a plank; Thiago, 29 Nov). The sword's
	# away (the hand that would hold it holds the broken arm; drawn when the
	# machine climbs out).
	Actor.sheathe(wyr)
	Actor.lie(wyr)
	if wyr.anim:
		wyr.anim.snap_extra()
	f.frame([wyr.global_position, to_global(HEAP)], 0.0, Vector3(0.6, 0, 1))
	await get_tree().create_timer(1.2).timeout
	await f._fade_to(0.0)
	await get_tree().create_timer(1.0).timeout
	# (Thiago, 5 Dec: they used to rise diagonally, stiff, pivoting at the
	# feet.) Knees drawn up where they lie, then they sit up, a beat sitting
	# on the floor holding the arm, then they get up onto their feet.
	await _sit_up_from_lying(wyr, base_y)
	await get_tree().create_timer(0.7).timeout
	_stand_from_floor(wyr)
	await get_tree().create_timer(0.9).timeout
	Actor.hold_arm(wyr)  # (still holding the arm)
	await get_tree().create_timer(0.6).timeout
	await f.say("Wyr", "...Ow.", "wyr", wyr, "stressed")
	await f.say("Wyr", "{fear}My arm... I can't lift it.{/fear}", "wyr", wyr, "worried")
	f.face_toward(wyr, to_global(_at("from_fall") + Vector3(0.9, 0, 0.6)))
	await get_tree().create_timer(0.4).timeout
	await f.say("Wyr", "And the shield's in pieces. Great.", "wyr", wyr, "sad")
	Actor.hold_arm(wyr, false)
	# The heap shifts; the machine climbs out.
	_thud_at(to_global(HEAP))
	await get_tree().create_timer(0.5).timeout
	machine = Actor.make(self, HAYWIRE_SCENE, HEAP + Vector3(0, -3.2, 0), 0.0)
	f.face_toward(wyr, to_global(HEAP))
	_rubble_burst(HEAP)
	f.frame([wyr.global_position, to_global(HEAP) + Vector3(0, 2.5, 0)], 0.6, Vector3(0.6, 0, 1))
	var rise := create_tween()
	rise.tween_property(machine, "position", HEAP + Vector3(0, 0, 0), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await rise.finished
	_machine_face(f.leader.global_position)
	_roar()
	await _machine_walk(MACHINE_AT + Vector3(0, 0, 3.0), 1.2).finished
	await f.say("Wyr", "{fear}No, no, no...{/fear} you too?", "wyr", wyr, "surprised")
	await f.say("Wyr", "...Okay. Okay.", "wyr", wyr, "stressed")
	# The sword out, the cracked helmet still on (it comes off after Aurora,
	# right before the fight's second part: HelmetOff; Thiago, 30 Nov).
	Actor.draw_weapon(wyr, true, 0.55)  # (a draw you see: Thiago, 5 Dec)
	f.frame([wyr.global_position, machine.global_position + Vector3(0, 2.5, 0)], 1.2, Vector3(0.6, 0, 1))
	await get_tree().create_timer(1.3).timeout
	await f.say("Wyr", "{fear}C-come on, then!{/fear} {shout}Come at me!{/shout}", "wyr", wyr, "stern")
	f.in_scene = false  # (the fight takes it from here)
	f._set_frozen(false)
	await f.start_set_fight(haywire_fight(), HAYWIRE_OPTS)


## How far from the fallen machine Wyr stands after the fight (m).
const AFTER_GAP := 3.2


## The machine's down for good. Aurora, from Wyr's arm.
func _haywire_after() -> void:
	var f := field
	await get_tree().process_frame
	await get_tree().process_frame
	if f == null or not is_inside_tree():
		return
	FieldState.set_flag("haywire_beaten")
	# Calm after the fight (Thiago, 23 Nov), on up the service way.
	FieldScene.music_hold = "relief"
	Sfx.music("relief")
	# The sword away before the scene (Thiago, 6 Dec): the machine's down.
	Actor.sheathe(f.leader.figure)
	await f.scene_begin()
	var wyr := f.leader.figure
	# Wyr stands a few steps from the fallen machine, on the open side
	# (toward the room's middle), facing it, wherever the fight ended
	# (Thiago, 24 Nov).
	var out := to_global(Vector3.ZERO) - machine.global_position
	out.y = 0.0
	out = out.normalized() if out.length() > 0.5 else Vector3(0, 0, 1)
	# (Thiago, 5 Dec: not in among the rocks.) Of the spots around the
	# machine at that distance, the open side first, the one clearest of
	# the rubble, still in the room.
	var stand := machine.global_position + out * AFTER_GAP
	var best_clear := -INF
	for k in 24:
		var a := deg_to_rad(k * 15.0) * (1 if k % 2 == 0 else -1) * 0.5
		for gap in [AFTER_GAP, AFTER_GAP + 0.6, AFTER_GAP + 1.2]:
			var p: Vector3 = machine.global_position + out.rotated(Vector3.UP, a) * gap
			var local := to_local(p)
			if not f.room.battle_area.has_point(Vector2(local.x, local.z)):
				continue
			var c := minf(clear_of_rubble(p), 0.6) - absf(a) * 0.05
			if c > best_clear + 0.01:
				best_clear = c
				stand = p
		if best_clear >= 0.55:
			break
	out = stand - machine.global_position
	out.y = 0.0
	out = out.normalized()
	stand.y = f.leader.global_position.y
	f.leader.place(stand, atan2(out.x, out.z))
	f.face_toward(wyr, machine.global_position)
	f.frame([wyr.global_position, machine.global_position + Vector3(0, 1.5, 0)], 0.0, Vector3(0.6, 0, 1))
	await get_tree().process_frame
	await f._fade_to(0.0, 0.35)
	_sound(MineDecor.tone(48.0, 1.4), -10.0)
	await get_tree().create_timer(1.0).timeout
	await f.say("Wyr", "Is it... done?", "wyr", wyr, "worried")
	await f.say("Aurora", "It is. Whatever was driving it has gone quiet.", "aurora", null)
	await f.say("Wyr", "Thank you, Goddess. I wouldn't have stood up without you.", "wyr", wyr, "neutral")
	await f.say("Aurora", "You stood up on your own. I only lent you a little light.", "aurora", null)
	await f.say("Aurora", "Now, let's find you a way back up to your friends.", "aurora", null)
	# The way up (the ending): an old service door in the west wall.
	await f.say("Aurora", "There. In the west wall: an old service door. Let me wake it.", "aurora", null)
	var door_at := to_global(_at("service_door"))
	f.face_toward(wyr, door_at)
	f.frame([wyr.global_position, door_at + Vector3(0, 1.2, 0)], 0.8, Vector3(0.3, 0, 1))
	await get_tree().create_timer(0.9).timeout
	await open_service_door()
	await f.say("Wyr", "...You can open doors, too?", "wyr", wyr, "surprised")
	await f.say("Aurora", "Old ones. It climbs a long way. Come.", "aurora", null)
	await f.scene_end()


## Wyr propped up after the fall: the right arm back, the hand on the floor
## behind, the elbow nearly straight taking the weight; the broken left arm
## across the belly; the left knee drawn up, the right leg out.
## How high Wyr sits on the floor (the hips), after the fall.
const FLOOR_SEAT := 0.12


## From flat on their back to sitting on the floor: the knees come up (the
## hips staying where they are), then the body rises round the hips.
func _sit_up_from_lying(wyr: Combatant, base_y: float) -> void:
	if not wyr.anim:
		wyr.rotation.x = 0.0
		wyr.position.y = base_y
		return
	var chest := wyr.anim.joints.get("Chest") as Node3D
	var hips_before: Vector3 = chest.global_position if chest else wyr.global_position
	Actor.lie(wyr, false)
	for key in ["ArmR", "ForearmR", "ArmL", "ForearmL", "Head"]:
		wyr.anim.extra.erase(key)
	Actor.sit(wyr, true, FLOOR_SEAT)
	wyr.anim._seq = {}  # (no settling lean: they're lying down)
	wyr.anim.snap_extra()
	wyr.anim._process(0.0)  # (the new pose now, to measure where the hips went)
	if chest:
		wyr.global_position += hips_before - chest.global_position  # (the hips stay put)
	await get_tree().create_timer(0.5).timeout
	# Up round the hips: the root (under the hips now) is the pivot.
	var up := create_tween().set_parallel()
	up.tween_property(wyr, "rotation:x", 0.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	up.tween_property(wyr, "position:y", base_y, 1.3).set_trans(Tween.TRANS_SINE)
	await up.finished
	Actor.hold_arm(wyr)


## From sitting on the floor up onto their feet (a lean forward, then up).
func _stand_from_floor(wyr: Combatant) -> void:
	Actor.hold_arm(wyr, false)
	Actor.sit(wyr, false)
	Actor.hold_arm(wyr)


func _propped(wyr: Combatant) -> void:
	if not wyr.anim:
		return
	wyr.anim.extra["ArmR"] = Vector3(48, 0, 22)
	wyr.anim.extra["ForearmR"] = Vector3(-8, 0, 0)
	wyr.anim.extra["ArmL"] = Vector3(-30, 0, 24)
	wyr.anim.extra["ForearmL"] = Vector3(-85, 0, 0)
	wyr.anim.extra["LegL"] = Vector3(-45, 0, -4)
	wyr.anim.extra["ShinL"] = Vector3(70, 0, 0)
	wyr.anim.extra["LegR"] = Vector3(-8, 0, 4)
	wyr.anim.extra["ShinR"] = Vector3(10, 0, 0)
	wyr.anim.extra["Chest"] = Vector3(12, 0, 0)
	wyr.anim.extra["Head"] = Vector3(14, 0, 0)


# --- The way out (the ending) ------------------------------------------------
## The lower chamber's old service door (west wall): a heavy plate in a
## frame, a dead lamp over it. Sealed until Aurora wakes it (after the
## win): the lamp turns blue, the plate grinds up into the wall.
## Flag "secret_path_open".
var service_plate: Node3D = null
var service_lamp: MeshInstance3D = null
var _service_solid: CSGBox3D = null


func _service_door() -> void:
	var at := _at("service_door")
	var door := Props.node(self, at, 90.0)
	door.name = "ServiceDoor"
	for x in [-1.75, 1.75]:
		Props.box(door, Vector3(0.3, 3.2, 0.6), Vector3(x, 1.6, 0), C_CONCRETE.darkened(0.25))
	Props.box(door, Vector3(3.8, 0.35, 0.6), Vector3(0, 3.3, 0), C_CONCRETE.darkened(0.25))
	service_lamp = Props.box(door, Vector3(0.3, 0.14, 0.12), Vector3(0, 3.65, 0.32), Color(0.15, 0.16, 0.17))
	service_plate = Props.node(door, Vector3.ZERO, 0.0)
	Props.box(service_plate, Vector3(3.2, 3.0, 0.25), Vector3(0, 1.5, 0), Color(0.3, 0.31, 0.33))
	for k in 4:
		Props.box(service_plate, Vector3(3.0, 0.06, 0.28), Vector3(0, 0.5 + k * 0.7, 0), Color(0.22, 0.23, 0.25))
	if FieldState.flag("secret_path_open"):
		service_plate.position.y = 2.9
		_lamp_on()
	else:
		_service_solid = _solid(Vector3(0.6, 3.0, 3.4), at + Vector3(0, 1.5, 0))


func _lamp_on() -> void:
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = AuroraVision.LIGHT
	service_lamp.material_override = lit
	var light := OmniLight3D.new()
	light.light_color = AuroraVision.LIGHT
	light.light_energy = 0.8
	light.omni_range = 4.0
	light.position = Vector3(0, -0.3, 0.5)
	service_lamp.add_child(light)


func open_service_door() -> void:
	FieldState.set_flag("secret_path_open")
	_lamp_on()
	_sound(MineDecor.tone(55.0, 1.6), -10.0)
	var up := create_tween()
	up.tween_property(service_plate, "position:y", 2.9, 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await up.finished
	if _service_solid:
		_service_solid.queue_free()
		_service_solid = null


## Nudges coplanar overlapping CSGBox3D wall/floor segments apart by a few
## millimetres so material transitions (e.g. metal shaft meeting mine rock)
## never Z-fight.
func _separate_overlapping_walls() -> void:
	var geom := get_parent().get_node_or_null("Geometry")
	if geom == null:
		return
	var boxes: Array[CSGBox3D] = []
	for child in geom.get_children():
		if child is CSGBox3D and not child.is_in_group("ramp"):
			boxes.append(child as CSGBox3D)
	var nudged: Dictionary = {}
	for i in boxes.size():
		var a: CSGBox3D = boxes[i]
		var a_min := a.position - a.size * 0.5
		var a_max := a.position + a.size * 0.5
		var a_wall := a.is_in_group("wall")
		for j in range(i + 1, boxes.size()):
			var b: CSGBox3D = boxes[j]
			if nudged.has(j):
				continue
			var b_wall := b.is_in_group("wall")
			if a_wall != b_wall:
				continue
			var b_min := b.position - b.size * 0.5
			var b_max := b.position + b.size * 0.5
			var ox := minf(a_max.x, b_max.x) - maxf(a_min.x, b_min.x)
			var oy := minf(a_max.y, b_max.y) - maxf(a_min.y, b_min.y)
			var oz := minf(a_max.z, b_max.z) - maxf(a_min.z, b_min.z)
			if ox <= 0.005 or oy <= 0.005 or oz <= 0.005:
				continue
			if a_wall:
				var out_a: Vector3 = a.get_meta("out", Vector3.ZERO)
				var out_b: Vector3 = b.get_meta("out", Vector3.ZERO)
				var dir := out_b.normalized() if out_b.length() > 0.01 else (out_a.normalized() if out_a.length() > 0.01 else Vector3(0, 0, -1))
				if out_a.length() > 0.01 and out_b.length() > 0.01 and out_a.normalized().dot(out_b.normalized()) < 0.7:
					continue
				# Push the overlapping wall slightly outward along its normal so inner faces don't fight.
				b.position += dir * 0.018
				nudged[j] = true
			else:
				if absf(a_max.y - b_max.y) < 0.008:
					b.position.y -= 0.006
					nudged[j] = true

## The service way: plain metal, then the old rock of the mine above; a few
## dim lamps, pipes along the low part. Aurora and Wyr on the way up (once).
func _shaft() -> void:
	_separate_overlapping_walls()
	var halfway := _at("halfway")
	for k in 4:
		var x := -2.0 - k * 4.5
		var y := clampf((-x - 3.0) / 12.0, 0.0, 1.0) * 4.0
		var col := Color(0.6, 0.68, 0.75) if k < 2 else Color(0.9, 0.7, 0.45)
		Props.box(self, Vector3(0.45, 0.08, 0.18), Vector3(x, y + 2.65, -1.0), C_PIPE)
		Props.glow(self, Vector3(0.32, 0.06, 0.12), Vector3(x, y + 2.58, -0.96), col)
		Props.light(self, Vector3(x, y + 2.4, 0), col, 0.6, 4.0)
	for z in [-1.0, 1.0]:
		Props.box(self, Vector3(9.0, 0.12, 0.12), Vector3(-7.0, halfway.y + 0.2, z * 1.05), Color(0.32, 0.3, 0.27), Vector3(0, 0, -18.4))


func _shaft_enter(f: FieldScene) -> void:
	if FieldState.flag("shaft_seen"):
		return
	FieldState.set_flag("shaft_seen")
	await get_tree().create_timer(0.6).timeout
	if f == null or not is_inside_tree() or f.in_scene or f.changing:
		return
	await f.scene_begin()
	await f.say("Aurora", "Up, then. Take it slowly.", "aurora", null)
	await f.say("Wyr", "...The walls turn to rock up there. And I can smell coal.", "wyr", f.leader.figure)
	await f.say("Aurora", "Then your mine is just above us.", "aurora", null)
	await f.scene_end()


func _look_shield(f: FieldScene) -> void:
	await f.say("Wyr", "My shield... in pieces. It took the whole fall for me.", "wyr", f.leader.figure, "sad")
	await f.say("Aurora", "Then it did its job. Let me carry that one from now on.", "aurora", null)


func _look_helmet(f: FieldScene) -> void:
	await f.say("Wyr", "Cracked right through. Better that than my head.", "wyr", f.leader.figure)
	await f.say("Aurora", "Leave it. You see more without it.", "aurora", null)


func _look_machine(f: FieldScene) -> void:
	await f.say("Wyr", "...It's not moving. Not even a twitch.", "wyr", f.leader.figure, "worried")
	await f.say("Aurora", "Its core's gone dark. Whatever woke it has let go of it.", "aurora", null)
	await f.say("Wyr", "What were you guarding down here?", "wyr", f.leader.figure)
