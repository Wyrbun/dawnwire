class_name Mine2Decor
extends MineDecor
## Dresses a room of Geldast's Coal Mines, Floor 2 (from Thiago's drawing),
## and runs what happens there. Found recently: cut, fitted stone rather
## than dug rock, and the party says so.
##
## kind: "arrival" (in from Floor 1: the corridor north, and the rubble with
## the body and the Bottomless Marble Bag), "hall" (the six-sided hall; its
## west door stays shut until the puzzle's solved), "puzzle" (the marble
## puzzle), "hunters" (the treasure hunters and the Mysterious Door).
##
## Flags: "mine2_entered", "marble_bag", "mine2_puzzle_solved".

const STONE := Color(0.42, 0.41, 0.4)
const STONE_DARK := Color(0.33, 0.32, 0.31)
const MORTAR := Color(0.3, 0.29, 0.28)
const CLOTH := Color(0.4, 0.36, 0.26)
const LEATHER := Color(0.26, 0.19, 0.14)

var _door: Node3D = null  # the hall's west door (shut until the puzzle's solved)
## The marble puzzle: the plates ([position, top mesh, pressed]), where the
## bars stand (x, room space). (Marbles are thrown with the Use Tool
## button: FieldTools.)
var plates: Array = []
var bars_x := 0.0
var _player: AudioStreamPlayer = null
## The treasure hunters (their room): Gritt (Ratkin), Vessa (Kobold) and
## Tamsin (a mole, out cold).
var gritt: Combatant = null
var vessa: Combatant = null
var tamsin: Combatant = null
const GRITT_SCENE := "res://scenes/characters/goblin_fighter.tscn"
const VESSA_SCENE := "res://scenes/characters/kobold_archer.tscn"
## (The puzzle room, relative to its "centre" spot.) The bars across the
## room, the gap in their middle third, the plates behind them.
const BARS_X := 3.0
const GAP := 1.8  # (the stone starts here; posts every 0.5 m inside, a gap dead centre)
## The plates (from the room's centre): one on the party's side to step on,
## one behind a small hole in the bars' wall, one at the end of the groove.
const PLATES := [Vector3(-4.0, 0, -6.0), Vector3(6.5, 0, 5.0), Vector3(10.0, 0, -6.33)]
## The hole: low in the stone on the far side of the bars (z from the centre).
const HOLE_Z := 5.0
const HOLE_W := 0.4
const HOLE_H := 0.3
## The groove: from its funnel by the bars, all the way round the room
## (under the bars' wall), to the third plate.
const GROOVE := [Vector3(1.8, 0, -14.43), Vector3(-10.9, 0, -14.43), Vector3(-13.05, 0, -11.73),
	Vector3(-13.05, 0, 10.97), Vector3(-10.8, 0, 13.72), Vector3(10.4, 0, 13.72),
	Vector3(12.75, 0, 10.87), Vector3(12.75, 0, -6.33), Vector3(10.0, 0, -6.33)]
const GROOVE_SPEED := 8.0
const GROOVE_DARK := Color(0.11, 0.1, 0.09)
const PLATE_R := 0.42

var _door_solid: CSGBox3D = null
## The Mysterious Door (the hunters' room): its halves, the seal, its core.
var mystery_door: Node3D = null
var _door_halves: Array = []
var _seal: Node3D = null
var _core: MeshInstance3D = null
var _mystery_look: Node3D = null
const STAIRS_ROOM := "res://scenes/field/rooms/compound_stairs.tscn"


func _ready() -> void:
	_rng.seed = hash(kind) + 977
	match kind:
		"arrival":
			_arrival()
		"hall":
			_hall()
		"puzzle":
			_puzzle()
		"hunters":
			_hunters()
	_stonework()


# --- The rooms -----------------------------------------------------------------

func _arrival() -> void:
	# The miners' lamps, brought down.
	for k in 2:
		if spot("lamp_%d" % k):
			_post_lamp(_at("lamp_%d" % k), true)
	# The way back up: steps rising into the dark.
	var up := spot("door_up")
	if up:
		var w := float(up.get_meta("width", 3.0))
		var out := up.basis.z
		for k in 5:
			Props.box(self, Vector3(w - 0.3, 0.22 + k * 0.22, 0.5), up.position + out * (0.3 + k * 0.48) + Vector3(0, (0.22 + k * 0.22) / 2.0, 0), STONE_DARK.darkened(k * 0.1), Vector3(0, rad_to_deg(up.rotation.y), 0))
	# The cave-in at the end of the side branch: a heap of rock, a hand
	# showing from under it, and a backpack beside it.
	if spot("rubble"):
		var at := _at("rubble")
		for k in 18:
			var s := _rng.randf_range(0.48, 1.25)
			var off := Vector3(_rng.randf_range(-1.6, 1.6), s * 0.30 + _rng.randf_range(0.0, 0.45), _rng.randf_range(-1.3, 1.3))
			var sc := Vector3(s * _rng.randf_range(0.85, 1.3), s * _rng.randf_range(0.6, 0.95), s * _rng.randf_range(0.85, 1.3))
			Props.rock(self, sc, at + off, ROCK.darkened(_rng.randf_range(0.0, 0.25)),
					Vector3(_rng.randf_range(-25, 25), _rng.randf_range(0, 360), _rng.randf_range(-25, 25)), "rock")
		_solid(Vector3(3.6, 1.6, 3.0), at + Vector3(0, 0.8, 0))
	if spot("hand"):
		# Palm down, limp, out from under the rocks: a sleeve and a glove.
		var h := Props.node(self, _at("hand"), rad_to_deg((_at("hand") - _at("rubble")).normalized().signed_angle_to(Vector3.FORWARD, Vector3.DOWN)))
		Props.box(h, Vector3(0.16, 0.13, 0.42), Vector3(0, 0.08, -0.1), CLOTH.darkened(0.2))
		Props.box(h, Vector3(0.15, 0.06, 0.16), Vector3(0, 0.04, -0.38), LEATHER)
		for f in 3:
			Props.box(h, Vector3(0.035, 0.03, 0.09), Vector3(-0.05 + f * 0.05, 0.02, -0.5), LEATHER, Vector3(-10, 0, 0))
	if spot("backpack"):
		var p := Props.node(self, _at("backpack"), 25.0)
		Props.box(p, Vector3(0.55, 0.6, 0.32), Vector3(0, 0.3, 0), CLOTH, Vector3(0, 0, 8))
		Props.box(p, Vector3(0.56, 0.22, 0.34), Vector3(0.02, 0.56, 0.0), CLOTH.darkened(0.15), Vector3(0, 0, 8))
		Props.box(p, Vector3(0.06, 0.5, 0.36), Vector3(-0.18, 0.32, 0), LEATHER, Vector3(0, 0, 8))
		Props.box(p, Vector3(0.06, 0.5, 0.36), Vector3(0.18, 0.32, 0), LEATHER, Vector3(0, 0, 8))
		if not FieldState.flag("marble_bag"):
			# (Found by walking up to it: a scene. Thiago, 5 Dec.) The bag
			# itself, out of the pack's top: a small drawstring pouch.
			_pack = p
			_bag = Props.node(self, _at("backpack") + Vector3(0.45, 0, 0.2), 0.0)
			Props.cyl(_bag, 0.07, 0.12, 0.2, Vector3(0, 0.1, 0), LEATHER.lightened(0.15), Vector3.ZERO, 6)
			Props.cyl(_bag, 0.05, 0.05, 0.04, Vector3(0, 0.22, 0), LEATHER.darkened(0.2), Vector3.ZERO, 6)


func _hall() -> void:
	# A pillar in each corner of the six sides, and a six-sided inlay in the
	# floor.
	var c := _at("centre")
	for k in 6:
		var a := deg_to_rad(k * 60.0)  # the corners (the drawing's six sides have flat tops)
		var p := c + Vector3(cos(a), 0, sin(a)) * 4.85
		Props.box(self, Vector3(0.7, 2.8, 0.7), p + Vector3(0, 1.4, 0), STONE_DARK, Vector3(0, -rad_to_deg(a), 0))
		Props.box(self, Vector3(0.9, 0.2, 0.9), p + Vector3(0, 2.8, 0), STONE, Vector3(0, -rad_to_deg(a), 0))
		_solid(Vector3(0.75, 2.0, 0.75), p + Vector3(0, 1.0, 0), -rad_to_deg(a))
	Props.cyl(self, 2.2, 2.2, 0.02, c + Vector3(0, 0.01, 0), STONE_DARK, Vector3(0, 30, 0), 6)
	Props.cyl(self, 1.7, 1.7, 0.03, c + Vector3(0, 0.015, 0), STONE.darkened(0.05), Vector3(0, 30, 0), 6)
	Props.cyl(self, 0.5, 0.5, 0.04, c + Vector3(0, 0.02, 0), MORTAR, Vector3(0, 30, 0), 6)
	# The west doorway: a stone slab, grooves running from it to the east.
	var west := spot("at_west")
	if west:
		var w := float(west.get_meta("width", 3.0))
		var inward := -west.basis.z
		var at := west.position - inward * 1.0
		_door = Props.node(self, at, rad_to_deg(west.rotation.y))
		Props.box(_door, Vector3(w + 0.4, 2.6, 0.4), Vector3(0, 1.3, 0), STONE_DARK)
		for k in 3:
			Props.box(_door, Vector3(w * 0.8, 0.05, 0.05), Vector3(0, 0.8 + k * 0.5, -0.21), MORTAR)
		Props.box(_door, Vector3(0.5, 0.5, 0.06), Vector3(0, 1.4, -0.22), Color(0.36, 0.33, 0.27))
		# The grooves across the floor to the east doorway.
		var east := spot("at_east")
		if east:
			# Straight out from the door, square to it, as far across as the
			# east doorway (the doorways aren't level with each other: aimed
			# at it, the groove ran crooked, Thiago 5 Dec).
			var a := at + inward * 0.4
			var flat_in := Vector3(inward.x, 0, inward.z).normalized()
			var reach := (east.position - a).dot(flat_in)
			var b := a + flat_in * reach
			Props.box(self, Vector3(0.08, 0.03, reach), (a + b) / 2.0 + Vector3(0, 0.015, 0), MORTAR, Vector3(0, rad_to_deg(atan2(-flat_in.x, -flat_in.z)), 0)).name = "DoorGroove"
		if FieldState.flag("mine2_puzzle_solved"):
			_door.position.y = -2.7  # sunk into the floor: open
		else:
			_door_solid = _solid(Vector3(w + 0.6, 2.6, 0.8), at + Vector3(0, 1.3, 0), rad_to_deg(west.rotation.y))
			var look := Props.node(_door, Vector3(0, 0, -0.6))
			_examine(look, "Look", _door_shut)


## The marble puzzle (reworked with Thiago: it was hard to aim): iron bars
## across the room, stone out to the walls, and three plates. One is on the
## party's side, to step on. One is behind a small hole low in the stone:
## a marble into its mouth goes straight through. The last is at the end
## of a groove: a marble into its funnel, by the bars, runs all the way
## round the room, under the wall, onto it.
func _puzzle() -> void:
	var c := _at("centre")
	bars_x = c.x + BARS_X
	var iron := Color(0.24, 0.24, 0.26)
	# The bars: posts with narrow gaps across the middle third.
	for k in 4:
		for side in [-1.0, 1.0]:
			var z: float = side * (0.25 + k * 0.5)
			Props.box(self, Vector3(0.12, 2.4, 0.12), Vector3(bars_x, 1.2, c.z + z), iron)
			var post := _solid(Vector3(0.12, 2.4, 0.12), Vector3(bars_x, 1.2, c.z + z))
			post.add_to_group("puzzle_bars")
	Props.box(self, Vector3(0.16, 0.12, GAP * 2.0 + 0.2), Vector3(bars_x, 2.4, c.z), iron)
	Props.box(self, Vector3(0.16, 0.08, GAP * 2.0 + 0.2), Vector3(bars_x, 0.04, c.z), iron)
	# (Thiago, 8 Dec) A fine wire mesh just behind the bars: a marble can't
	# go between them (the gaps looked wide enough), so the plates take the
	# hole and the groove. Solid to marbles, seen through.
	var wire := iron.darkened(0.25)
	var mesh_x := bars_x + 0.09
	for k in int(GAP * 2.0 / 0.12) + 1:
		Props.box(self, Vector3(0.012, 2.32, 0.012), Vector3(mesh_x, 1.2, c.z - GAP + k * 0.12), wire)
	for k in int(2.32 / 0.12) + 1:
		Props.box(self, Vector3(0.012, 0.012, GAP * 2.0), Vector3(mesh_x, 0.06 + k * 0.12, c.z), wire)
	var screen := _solid(Vector3(0.03, 2.4, GAP * 2.0), Vector3(mesh_x, 1.2, c.z))
	screen.name = "BarsMesh"
	# Stone either side, out to the walls; the south side has the hole.
	var far := GAP + 12.8
	var pieces := [[-far, -GAP], [GAP, HOLE_Z - HOLE_W / 2.0], [HOLE_Z + HOLE_W / 2.0, far]]
	for piece in pieces:
		var length: float = piece[1] - piece[0]
		var mid: float = c.z + (piece[0] + piece[1]) / 2.0
		Props.box(self, Vector3(0.5, 2.6, length), Vector3(bars_x, 1.3, mid), STONE_DARK)
		_solid(Vector3(0.5, 2.6, length), Vector3(bars_x, 1.3, mid))
	# Over the hole.
	var hole := Vector3(bars_x, 0, c.z + HOLE_Z)
	Props.box(self, Vector3(0.5, 2.6 - HOLE_H, HOLE_W), hole + Vector3(0, HOLE_H + (2.6 - HOLE_H) / 2.0, 0), STONE_DARK)
	_solid(Vector3(0.5, 2.6 - HOLE_H, HOLE_W), hole + Vector3(0, HOLE_H + (2.6 - HOLE_H) / 2.0, 0))
	Props.box(self, Vector3(0.54, 0.06, HOLE_W + 0.16), hole + Vector3(0, HOLE_H + 0.03, 0), STONE)  # a lintel
	for side in [-1.0, 1.0]:
		var mid: float = c.z + side * (GAP + 6.4)
		for h in [0.75, 1.5]:
			Props.box(self, Vector3(0.52, 0.04, 12.6), Vector3(bars_x, h, mid), MORTAR)
	# The hole's mouth: a marble into it goes straight through.
	var mouth := Props.node(self, hole + Vector3(-0.4, 0, 0))
	mouth.add_to_group("marble_chute")
	mouth.add_to_group("marble_target")
	mouth.set_meta("radius", 0.35)
	mouth.set_meta("dir", Vector3(1, 0, 0))
	for k in 2:  # a little stone lip either side of the mouth
		Props.box(self, Vector3(0.3, 0.08, 0.06), hole + Vector3(-0.38, 0.04, (k * 2 - 1) * (HOLE_W / 2.0 + 0.03)), STONE)
	# Straight lines in the floor through it, to its plate.
	_groove_strip(c + Vector3(BARS_X - 3.0, 0, HOLE_Z), hole + Vector3(-0.25, 0, 0))
	_groove_strip(hole + Vector3(0.25, 0, 0), c + PLATES[1] - Vector3(PLATE_R + 0.08, 0, 0))
	# The groove, and its funnel.
	for k in GROOVE.size() - 1:
		var lift := (k % 2) * 0.002
		_groove_strip(c + GROOVE[k], c + GROOVE[k + 1], lift)
		# (Thiago, 8 Dec) A grate over it all the way, the funnel aside: a
		# marble can't be dropped in anywhere else, so it has to go in the
		# hole and round the room.
		var from: Vector3 = c + GROOVE[k]
		if k == 0:
			from += (c + GROOVE[1] - from).normalized() * 0.45
		_groove_grate(from, c + GROOVE[k + 1], lift)
	for k in GROOVE.size():
		Props.cyl(self, 0.13, 0.13, 0.016, c + GROOVE[k] + Vector3(0, 0.008, 0), GROOVE_DARK, Vector3.ZERO, 8)
	var funnel_at: Vector3 = c + GROOVE[0]
	Props.cyl(self, 0.42, 0.42, 0.05, funnel_at + Vector3(0, 0.025, 0), STONE, Vector3.ZERO, 10)
	Props.cyl(self, 0.3, 0.3, 0.052, funnel_at + Vector3(0, 0.027, 0), GROOVE_DARK, Vector3.ZERO, 10)
	var funnel := Props.node(self, funnel_at)
	funnel.add_to_group("marble_groove")
	funnel.add_to_group("marble_target")
	funnel.set_meta("radius", 0.4)
	funnel.set_meta("on_marble_node", func(m: Node3D) -> bool: return _into_groove(m))
	# Where it goes under the bars' wall: a dark little arch each side.
	for k in GROOVE.size() - 1:
		var a: Vector3 = c + GROOVE[k]
		var b: Vector3 = c + GROOVE[k + 1]
		if (a.x - bars_x) * (b.x - bars_x) < 0.0:
			var z := lerpf(a.z, b.z, (bars_x - a.x) / (b.x - a.x))
			for f in [-1.0, 1.0]:
				Props.box(self, Vector3(0.02, 0.16, 0.24), Vector3(bars_x + f * 0.26, 0.08, z), GROOVE_DARK)
	# The near side: the miners' lamps, and pillars (clear of the lines a
	# marble wants).
	for p in [Vector3(-11.0, 0, -6.0), Vector3(-11.0, 0, 6.0), Vector3(0.4, 0, -9.0), Vector3(0.4, 0, 9.0)]:
		_post_lamp(c + p, true)
	for p in [Vector3(-6.0, 0, -11.0), Vector3(-6.0, 0, 11.0), Vector3(-2.0, 0, -11.0), Vector3(-2.0, 0, 11.0)]:
		Props.box(self, Vector3(0.8, 2.8, 0.8), c + p + Vector3(0, 1.4, 0), STONE_DARK)
		Props.box(self, Vector3(1.0, 0.2, 1.0), c + p + Vector3(0, 2.8, 0), STONE)
		_solid(Vector3(0.85, 2.0, 0.85), c + p + Vector3(0, 1.0, 0))
	# The plates.
	for k in PLATES.size():
		var at: Vector3 = c + PLATES[k]
		var pressed := FieldState.flag("mine2_puzzle_solved")
		Props.cyl(self, PLATE_R + 0.08, PLATE_R + 0.08, 0.04, at + Vector3(0, 0.02, 0), MORTAR, Vector3.ZERO, 10)
		var top := Props.cyl(self, PLATE_R, PLATE_R, 0.06, at + Vector3(0, 0.05 if not pressed else 0.02, 0), Color(0.42, 0.4, 0.34), Vector3.ZERO, 10)
		if pressed:
			_light_plate(top)
		var entry := [at, top, pressed]
		plates.append(entry)
		# The hole's plate: a marble rolling onto it presses it (FieldTools
		# asks). The step plate is stood on; the groove's is fed by the
		# groove.
		if k == 1:
			var plate := Props.node(self, at)
			plate.add_to_group("marble_plate")
			plate.set_meta("radius", PLATE_R)
			plate.set_meta("on_marble", func() -> bool: return _press(entry))
	_player = AudioStreamPlayer.new()
	add_child(_player)


## A sunk line in the floor from a to b: a dark channel with a stone lip
## each side.
func _groove_strip(a: Vector3, b: Vector3, lift := 0.0) -> void:
	var d := b - a
	d.y = 0.0
	var yaw := rad_to_deg(atan2(-d.x, -d.z))
	var mid := (a + b) / 2.0
	mid.y = 0.0
	Props.box(self, Vector3(0.24, 0.014, d.length()), mid + Vector3(0, 0.007 + lift, 0), GROOVE_DARK, Vector3(0, yaw, 0))
	var side := Vector3(-d.z, 0, d.x).normalized()
	for f in [-1.0, 1.0]:
		Props.box(self, Vector3(0.07, 0.03, d.length() + 0.14), mid + side * f * 0.155 + Vector3(0, 0.015 + lift, 0), STONE.lightened(0.12), Vector3(0, yaw, 0))


## An iron grate over a stretch of groove (fine bars across it, two along
## its edges), seen through, level with its rims.
func _groove_grate(a: Vector3, b: Vector3, lift := 0.0) -> void:
	var d := b - a
	d.y = 0.0
	if d.length() < 0.05:
		return
	var grate := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.3, d.length() + 0.14)
	quad.orientation = PlaneMesh.FACE_Y
	grate.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _grate_texture()
	mat.albedo_color = Color(0.3, 0.3, 0.32)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = Vector3(1.0, (d.length() + 0.14) / 0.3, 1.0)
	grate.material_override = mat
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grate)
	grate.position = (a + b) / 2.0
	grate.position.y = 0.032 + lift
	grate.rotation.y = atan2(-d.x, -d.z)
	grate.name = "GrooveGrate"


static var _grate_tex: ImageTexture = null
## The grate's pattern: bars across every few pixels, a frame along the sides.
static func _grate_texture() -> ImageTexture:
	if _grate_tex:
		return _grate_tex
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 16:
		for x in 16:
			if x <= 1 or x >= 14 or y % 4 == 0:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
	_grate_tex = ImageTexture.create_from_image(img)
	return _grate_tex


## A marble in the funnel: it runs the groove all the way round the room
## and onto the third plate (or, with that plate already down, it just
## rolls round and drops away at the end).
func _into_groove(m: Node3D) -> bool:
	var c := _at("centre")
	_sound(MineDecor.tone(330.0, 0.08), -20.0)
	var tween := m.create_tween()
	var last := m.global_position
	for p in GROOVE:
		var to := to_global(c + p)
		to.y = m.global_position.y
		tween.tween_property(m, "global_position", to, last.distance_to(to) / GROOVE_SPEED)
		last = to
	tween.tween_callback(func():
		_press(plates[2])
		m.queue_free())
	return true


## A plate pressed, unless it already was (a marble on one is taken by it).
## All three: the hall's door opens.
func _press(p: Array) -> bool:
	if p[2]:
		return false
	p[2] = true
	var top: MeshInstance3D = p[1]
	top.create_tween().tween_property(top, "position:y", 0.02, 0.15)
	_light_plate(top)
	_sound(MineDecor.tone(880.0, 0.12), -16.0)
	if plates.all(func(q): return q[2]):
		_solved()
	return true


func _light_plate(top: MeshInstance3D) -> void:
	top.material_override = Figure.material(Color(0.5, 0.8, 0.95))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 0.8, 0.95)
	glow.light_energy = 0.6
	glow.omni_range = 1.8
	glow.position = Vector3(0, 0.3, 0)
	top.add_child(glow)


func _solved() -> void:
	FieldState.set_flag("mine2_puzzle_solved")
	await get_tree().create_timer(0.4).timeout
	_sound(MineDecor.tone(55.0, 1.4), -10.0)
	if field == null:
		return
	await get_tree().create_timer(0.8).timeout
	# (Out of the room already, in that second: no scene. One started as the
	# room swapped was cut off with it, leaving the party frozen in the
	# next room; found by the whole-Prologue run, 7 Dec.)
	if not is_instance_valid(field) or not is_inside_tree() or field.changing or field.in_scene:
		return
	await field.scene_begin(false)
	await field.say("Merlowe", "That's all three.", "merlowe", field.party[2].figure)
	await field.say("Albert", "Did you hear that? Something moved, back in the hall.", "albert", field.party[1].figure, "surprised")
	await field.scene_end()


func _sound(stream: AudioStream, db: float) -> void:
	if _player == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	p.volume_db = db + linear_to_db(maxf(percent, 0.01) / 100.0)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _hunters() -> void:
	# The Mysterious Door: tall, set into the west wall, a round seal in its
	# middle and lines cut in rings round it.
	var s := spot("mystery_door")
	if s:
		var wall := _nearest_wall(s.position)
		var out: Vector3 = wall.get_meta("out") if wall else Vector3(-1, 0, 0)
		var face := wall.position - out * (wall.size.z / 2.0) if wall else s.position
		var along := wall.basis.x.normalized() if wall else Vector3(0, 0, 1)
		var at := face + along * (s.position - face).dot(along)
		at.y = 0.0
		var d := Props.node(self, at, rad_to_deg(atan2(-out.x, -out.z)))
		mystery_door = d
		var metal := Color(0.36, 0.37, 0.39)
		# The frame: two posts and a lintel round the way through (it was one
		# solid slab, so the open door still looked shut. Thiago, 23 Nov).
		for side in [-1.0, 1.0]:
			Props.box(d, Vector3(0.35, 3.4, 0.3), Vector3(side * 1.625, 1.7, 0.05), STONE_DARK)
		Props.box(d, Vector3(2.9, 0.4, 0.3), Vector3(0, 3.2, 0.05), STONE_DARK)
		Props.box(d, Vector3(2.9, 2.95, 0.04), Vector3(0, 1.5, 0.12), Color(0.02, 0.02, 0.025))  # dark behind
		# Two halves (they slide apart into the frame when it opens), the
		# round seal over the seam.
		_door_halves.clear()
		for side in [-1.0, 1.0]:
			var half := Props.node(d, Vector3(side * 0.75, 0, 0.2))
			Props.box(half, Vector3(1.5, 3.0, 0.2), Vector3(0, 1.5, 0), metal)
			Props.box(half, Vector3(0.03, 3.0, 0.22), Vector3(-side * 0.735, 1.5, 0.01), metal.darkened(0.35))  # the seam
			for k in 2:
				Props.box(half, Vector3(1.2, 0.03, 0.03), Vector3(0, 0.7 + k * 1.75, 0.11), metal.darkened(0.25))
			_door_halves.append(half)
		_seal = Props.node(d, Vector3(0, 1.6, 0.32))
		Props.cyl(_seal, 0.75, 0.75, 0.1, Vector3.ZERO, metal.lightened(0.08), Vector3(90, 0, 0), 12)
		Props.cyl(_seal, 0.5, 0.5, 0.12, Vector3(0, 0, 0.02), metal.darkened(0.2), Vector3(90, 0, 0), 12)
		_core = Props.cyl(_seal, 0.12, 0.12, 0.14, Vector3(0, 0, 0.04), Color(0.45, 0.62, 0.72), Vector3(90, 0, 0), 8)
		for k in 2:
			Props.cyl(_seal, 1.05 + k * 0.25, 1.05 + k * 0.25, 0.02, Vector3(0, 0, -0.008 - k * 0.012), metal.darkened(0.25 + k * 0.06), Vector3(90, 0, 0), 16)
		_door_out = out
		_door_at = at
		_door_slide = Props.node(d, Vector3.ZERO)
		for n in _door_halves + [_seal]:
			n.reparent(_door_slide, false)
		var look := Props.node(self, at + _into_room(out) * 0.6)
		_mystery_look = look
		_mystery_solid = _solid(Vector3(3.6, 3.0, 0.6), at - out * 0.3 + Vector3(0, 1.5, 0), rad_to_deg(wall.rotation.y) if wall else 0.0)
		if FieldState.flag("compound_door_open"):
			_door_open_pose()
		else:
			_examine(look, "Look", _use_mystery_door)
	_the_hunters()


## Where the hunters' lamp stands, from Tamsin's spot.
const HUNTERS_LAMP_AT := Vector3(-1.4, 0, 0.4)


## The foot of the hunters' lamp (global): in their fight, stepping into
## its light shows them Wyr isn't the thing that attacked them.
func hunters_lamp() -> Vector3:
	return to_global(_at("tamsin") + HUNTERS_LAMP_AT)


## Their little camp by Tamsin: she lies on a bedroll, out cold; Gritt and
## Vessa watch over her (until the party comes in), then face the room.
func _the_hunters() -> void:
	if not spot("tamsin"):
		return
	var t := _at("tamsin")
	Props.box(self, Vector3(0.8, 0.06, 1.8), t + Vector3(0, 0.03, 0.55), Color(0.3, 0.33, 0.26))
	Props.box(self, Vector3(0.5, 0.4, 0.35), t + Vector3(-0.9, 0.2, -0.6), Color(0.36, 0.28, 0.2))  # packs
	Props.box(self, Vector3(0.45, 0.35, 0.3), t + Vector3(-0.95, 0.18, 1.5), Color(0.3, 0.27, 0.22))
	_post_lamp(t + HUNTERS_LAMP_AT, true)
	if FieldState.flag("hunters_left"):
		return  # (gone: only their bedroll and a pack or two left behind)
	tamsin = Npc.make(self, {"species": "mole", "outfit": "overalls", "hat": "goggles", "height": 0.85,
			"build": "stout", "cloth": Color(0.42, 0.36, 0.28), "cloth2": Color(0.3, 0.32, 0.3)}, t, 0.0)
	# On her back, head toward the wall.
	tamsin.rotation = Vector3(PI / 2.0, 0.0, 0.0)
	tamsin.position = t + Vector3(0, 0.16, -0.25)
	_still(tamsin)
	Actor.lie(tamsin)
	tamsin.set_meta("no_turn", true)  # (Thiago, 5 Dec: watching the door turned her off her bedroll)
	if _in_field():
		_examine(tamsin, "Look", _look_at_tamsin)
		# Something solid: nobody walks over her (Thiago, 23 Nov).
		_tamsin_solid = _solid(Vector3(0.9, 1.0, 1.9), t + Vector3(0, 0.5, 0.5))
	if not _in_field():
		return  # (in the fight, Gritt and Vessa are the fighters themselves)
	var met := FieldState.flag("hunters_met")
	var east := -PI / 2.0  # facing the way in
	gritt = Actor.make(self, GRITT_SCENE, _at("gritt"), east if met else PI)
	vessa = Actor.make(self, VESSA_SCENE, _at("vessa"), east if met else 0.0)
	for c in [gritt, vessa]:
		c.add_to_group("hunter")
	if FieldState.flag("hunters_talked"):
		for c in [gritt, vessa]:
			Actor.sheathe(c)  # (no fight left in them: weapons away; Thiago, 8 Dec)
		_hunters_chat()


## Out cold: her head stays still (no glancing about, no turning to talk).
func _still(c: Combatant) -> void:
	var face := Face.of(c)
	if face:
		face.idle = false
		face.still_head = true
	else:
		c.ready.connect(func(): _still(c), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


func _hunters_chat() -> void:
	for c in [gritt, vessa]:
		c.add_to_group("talkable")
	gritt.set_meta("on_talk", func(f: FieldScene):
		await f.say("Gritt", "If that thing comes back, I'm not sticking around to say hello.", "gritt", gritt, "worried"))
	vessa.set_meta("on_talk", func(f: FieldScene):
		await f.say("Vessa", "Her breathing's steady. She'll wake. She has to.", "vessa", vessa, "worried"))


func _look_at_tamsin(f: FieldScene) -> void:
	await f.say("Merlowe", "She's breathing, slow and even. No wound I can find... she just won't wake.", "merlowe", f.party[2].figure, "worried")
	if FieldState.flag("hunters_talked"):
		await f.say("Vessa", "Tamsin's our digger. Best nose for old stone there is.", "vessa", vessa, "sad")


## The party comes in: Gritt and Vessa take them for whatever attacked them.
## A short scene, then the fight (no escaping; Albert and Merlowe hold
## back, so hitting them or waiting is up to Wyr).
func _hunters_meet() -> void:
	FieldState.set_flag("hunters_met")
	var f := field
	await f.scene_begin(true, false)
	# Everyone in view of everyone (Thiago, 6 Dec): the party faces the three.
	await f.face_group([gritt, vessa, tamsin])
	f.frame([gritt.global_position, vessa.global_position, tamsin.global_position] + f.party_points())
	await f.say("Gritt", "{fear}It's back! Vessa, it's back!{/fear}", "gritt", gritt, "stressed")
	await f.say("Vessa", "Behind me, Gritt. Keep it away from Tamsin.", "vessa", vessa, "stern")
	await f.say("Albert", "Wait, wait! We're not...", "albert", f.party[1].figure, "surprised")
	await f.say("Merlowe", "They're frightened, not dangerous. Albert, stay back.", "merlowe", f.party[2].figure, "stern")
	await f.scene_end()
	f.start_set_fight(hunters_fight(), {"kind": "hunters", "allies_hold": true, "can_escape": false})


## Into the room from a wall whose outward direction is `out`.
func _into_room(out: Vector3) -> Vector3:
	out.y = 0.0
	return -out.normalized()


## The Mysterious Door: shut, it opens for the party (Thiago, 23 Nov: a
## faded speaker says "Access granted", too broken to make out: someone,
## or something, is letting them in). Open, the party goes in.
func _use_mystery_door(f: FieldScene) -> void:
	if FieldState.flag("compound_door_open"):
		_go_in_after(f)  # (once this little scene's closed)
		return
	await f.say("Albert", "No handle. No hinges. Not even a keyhole.", "albert", f.party[1].figure, "worried")
	await f.say("Merlowe", "The middle's glowing. Faintly... it wasn't, before.", "merlowe", f.party[2].figure, "surprised")
	# The core brightens; a speaker somewhere crackles.
	_core_glow()
	_sound(_crackle(), -14.0)
	await get_tree().create_timer(0.9).timeout
	await f.say("", "\"Acc...ss... gr... nt...d.\"", "none")
	_sound(MineDecor.tone(90.0, 0.6), -14.0)
	# Everyone watches it (Thiago, 23 Nov), and keeps watching.
	f.hold_gaze(to_global(_door_at + Vector3(0, 1.6, 0)))
	# The whole door slides aside into the wall, grinding, and the way in
	# stands open.
	_sound(MineDecor.tone(48.0, 2.2), -10.0)
	var tween := create_tween()
	tween.tween_property(_door_slide, "position:x", SLIDE, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	FieldState.set_flag("compound_door_open")
	_door_way_open()
	if gritt and vessa:
		await f.say("Gritt", "It... opened. Just like that. For you.", "gritt", gritt, "surprised")
		await f.say("Vessa", "A week we tried that door. A week.", "vessa", vessa, "worried")
	await f.say("Merlowe", "That voice... did it say 'access granted'?", "merlowe", f.party[2].figure, "worried")
	await f.say("Albert", "Someone's letting us in.", "albert", f.party[1].figure, "worried")
	await f.say("Merlowe", "Or something.", "merlowe", f.party[2].figure, "stern")
	if gritt and vessa:
		await _what_about_the_hunters(f)
	_mystery_look.remove_from_group("talkable")


## Wyr decides what happens to the treasure hunters (Thiago, 23 Nov):
## sent up to the camp (Albert vouches for them: witnesses, not thieves;
## the camp's medic sees to Tamsin), or let go (out by the old air shaft).
## Either way they leave now. Flags "hunters_to_camp" / "hunters_let_go",
## and "hunters_left". (Later, a few lines differ: nothing else.)
func _what_about_the_hunters(f: FieldScene) -> void:
	await f.say("Merlowe", "Wyr... what do we do with them?", "merlowe", f.party[2].figure)
	var pick: int = await f.talk_ui.choose(PackedStringArray(["Send them to the camp", "Let them go"]))
	if pick == 0:
		FieldState.set_flag("hunters_to_camp")
		await f.say("Merlowe", "Tamsin needs a medic. There's one at our camp, just outside the mine.", "merlowe", f.party[2].figure)
		await f.say("Gritt", "The Kingdom's camp? They'll lock us up the moment we show our faces!", "gritt", gritt, "stressed")
		await f.say("Albert", "Not if you tell the guards Albert sent you. You're witnesses, not thieves.", "albert", f.party[1].figure)
		await f.say("Vessa", "...Witnesses. Fine. For Tamsin.", "vessa", vessa)
	else:
		FieldState.set_flag("hunters_let_go")
		await f.say("Albert", "Just... let them go? We were sent down here for people like them.", "albert", f.party[1].figure, "surprised")
		await f.say("Merlowe", "And they've been through enough. Get her somewhere safe.", "merlowe", f.party[2].figure)
		await f.say("Vessa", "We know a way out. The old air shaft.", "vessa", vessa)
	await f.say("Gritt", "Thanks. Really. And... watch yourselves down there.", "gritt", gritt, "worried")
	FieldState.set_flag("hunters_left")
	# Gritt and Vessa carry Tamsin out between them, slowly (Thiago, 23
	# Nov); they're gone once out of sight.
	_carry_out()


## The seal's core lights up (pale blue, a little light round it).
func _core_glow() -> void:
	if _core == null:
		return
	_core.material_override = Figure.material(Color(0.62, 0.86, 1.0))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 0.78, 1.0)
	glow.omni_range = 3.5
	glow.light_energy = 0.8
	glow.position = Vector3(0, 0, 0.4)
	_seal.add_child(glow)


## Through the open door, as soon as the chat that asked is over.
func _go_in_after(f: FieldScene) -> void:
	while is_instance_valid(f) and (f.in_scene or f.changing):
		await get_tree().process_frame
	if is_instance_valid(f) and is_inside_tree():
		f.go_to(STAIRS_ROOM, "from_door")


## Opened already (coming back to the room): slid aside, the way open.
func _door_open_pose() -> void:
	_core_glow()
	_door_slide.position.x = SLIDE
	_door_way_open()


## How far the door slides aside (into the wall, to its left).
const SLIDE := -3.3
var _door_slide: Node3D = null
var _door_out := Vector3(-1, 0, 0)
var _door_at := Vector3.ZERO
var _mystery_solid: CSGBox3D = null


## The doorway open: nothing in the way, and walking into it goes on down
## (no "Go in": you just walk through).
func _door_way_open() -> void:
	if _mystery_solid:
		_mystery_solid.queue_free()
		_mystery_solid = null
	if not _in_field():
		return
	var door := FieldDoor.new()
	door.name = "Door_mystery"
	door.to_room = STAIRS_ROOM
	door.to_entry = "from_door"
	door.label = "through the Mysterious Door"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.8, 3.0, 0.8)
	shape.shape = box
	door.add_child(shape)
	var doors := get_parent().get_node_or_null("Doors")
	(doors if doors else self).add_child(door)
	# (Reaching out into the room: the wall behind is solid, so a trigger
	# inside it couldn't be walked into. Thiago, 23 Nov: stuck at the door.)
	box.size = Vector3(2.8, 3.0, 0.5)
	door.global_position = to_global(_door_at - _door_out * 0.05 + Vector3(0, 1.5, 0))
	door.rotation.y = atan2(-_door_out.x, -_door_out.z)
	if field:
		door.entered_by_leader.connect(field._on_door)
	# (A floor under the way through.)
	var floor_box := CSGBox3D.new()
	floor_box.size = Vector3(3.0, 0.4, 2.0)
	floor_box.use_collision = true
	floor_box.visible = false
	add_child(floor_box)
	floor_box.global_position = to_global(_door_at + _door_out * 0.9 + Vector3(0, -0.2, 0))
	floor_box.rotation.y = door.rotation.y


## A dry crackle of static (an old speaker waking up).
static func _crackle() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 0.8)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		var t := float(i) / rate
		var env := clampf(t * 8.0, 0.0, 1.0) * clampf((0.8 - t) * 4.0, 0.0, 1.0)
		var burst := 1.0 if fmod(t * 23.0, 1.0) < 0.55 else 0.25
		var v := int(rng.randf_range(-1.0, 1.0) * 9000.0 * env * burst)
		data.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


## The two who fight, for FieldScene.start_set_fight: one attack each,
## always missing, keeping their distance, never falling.
func hunters_fight() -> Array:
	return [
		{"scene": GRITT_SCENE, "pos": gritt.global_position, "facing": gritt.rotation.y, "name": "Gritt",
			"display": "Gritt", "always_miss": true, "keep_away": 4.5, "cannot_fall": true, "one_skill": true},
		{"scene": VESSA_SCENE, "pos": vessa.global_position, "facing": vessa.rotation.y, "name": "Vessa",
			"display": "Vessa", "always_miss": true, "keep_away": 6.0, "cannot_fall": true, "one_skill": true},
	]


## Back from the fight: they've worked out the party isn't it (how depends
## on what Wyr did), then they tell them about the door.
func _hunters_after() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if field == null or not is_inside_tree():
		if field != null and is_instance_valid(field):
			field._fade_to(0.0, 0.25)
		return
	FieldState.set_flag("hunters_talked")
	# (Thiago, 8 Dec) The fight's over: Gritt's sword and shield and
	# Vessa's bow go away (as the picture comes back from the fight).
	for c in [gritt, vessa]:
		if is_instance_valid(c):
			Actor.sheathe(c)
	var f := field
	await f.scene_begin(true, false)
	await f.face_group([gritt, vessa, tamsin])
	f.frame([gritt.global_position, vessa.global_position, tamsin.global_position] + f.party_points(), 0.0)
	await get_tree().process_frame
	await f._fade_to(0.0, 0.35)
	# (Their first words, "you're not it", are said in the fight itself:
	# FieldFightDirector.HUNTERS_LINES.)
	await f.say("Albert", "We're with the Kingdom. We came down because the night shift keeps going missing.", "albert", f.party[1].figure)
	await f.say("Gritt", "Missing? Then it's not just us.", "gritt", gritt, "worried")
	await f.say("Merlowe", "What attacked you?", "merlowe", f.party[2].figure, "worried")
	await f.say("Vessa", "We don't know. It was dark, and it was fast. We only saw it for a moment.", "vessa", vessa, "worried")
	await f.say("Gritt", "It came at us right by that door. Tamsin got the worst of it. She hasn't woken up since.", "gritt", gritt, "sad")
	await f.say("Albert", "That door... where does it go?", "albert", f.party[1].figure, "worried")
	await f.say("Vessa", "We don't know that either. No handle, no lock. Nothing we have will open it.", "vessa", vessa)
	await f.say("Gritt", "The rumours said there were ruins under the mine. Nobody said anything about... whatever that was.", "gritt", gritt, "worried")
	await f.say("Merlowe", "Stay with your friend. We'll see what we can find.", "merlowe", f.party[2].figure)
	await f.say("Vessa", "Be careful. If it comes back, we're carrying her out, ruins or not.", "vessa", vessa, "stern")
	await f.scene_end()
	_hunters_chat()


## Cut stone: mortar lines along the walls and a stone kerb at their foot.
func _stonework() -> void:
	var walls := get_parent().get_node_or_null("Geometry")
	if walls == null:
		return
	for w in walls.get_children():
		if not (w is CSGBox3D and String(w.name).begins_with("Wall_")):
			continue
		var box := w as CSGBox3D
		if box.size.x < 1.2:
			continue
		# On the wall itself (its own space), so they're cut away with it.
		var out: Vector3 = box.get_meta("out", Vector3.ZERO)
		var local_out: Vector3 = box.basis.inverse() * out
		var face := -local_out * (box.size.z / 2.0)
		var base := -box.size.y / 2.0
		var length := box.size.x - 1.2
		for h in [0.75, 1.5, 2.25]:
			Props.box(box, Vector3(length, 0.04, 0.04), face - local_out * 0.01 + Vector3(0, base + h, 0), MORTAR)
		Props.box(box, Vector3(length, 0.18, 0.2), face - local_out * 0.08 + Vector3(0, base + 0.09, 0), STONE_DARK)


# --- What happens -------------------------------------------------------------

func holds_fade_on_enter() -> bool:
	return kind == "hunters" and FieldState.flag("hunters_fought") and not FieldState.flag("hunters_talked")


func field_enter(f: FieldScene) -> void:
	super.field_enter(f)
	if kind == "hunters" and FieldState.flag("hunters_fought") and not FieldState.flag("hunters_talked"):
		_hunters_after()


func _process(delta: float) -> void:
	super._process(delta)
	if field == null or field.in_scene or field.changing or field.leader == null:
		return
	if kind == "hunters" and gritt and not FieldState.flag("hunters_met") \
			and field.leader.global_position.x < to_global(_at("centre")).x + 8.0:
		_hunters_meet()
		return
	if kind == "hunters" and FieldState.flag("compound_door_open") and field.party.size() > 2 \
			and field.leader.global_position.distance_to(to_global(_at("at_west"))) < 2.5:
		_stopped_at_exit()
		return
	# The step plate: anyone standing on it.
	if kind == "puzzle" and not plates.is_empty() and not plates[0][2]:
		for w in field.party:
			var d: Vector3 = w.global_position - to_global(plates[0][0])
			d.y = 0.0
			if d.length() < PLATE_R + 0.2:
				_press(plates[0])
				break
	var at := field.leader.global_position
	match kind:
		"arrival":
			if _pack and not FieldState.flag("marble_bag") and at.distance_to(_pack.global_position) < BAG_REACH:
				_find_the_bag()
				return
			if not FieldState.flag("mine2_entered") and spot("at_up") and at.distance_to(global_position + _at("at_up")) > 3.0:
				FieldState.set_flag("mine2_entered")
				_banter([
					[1, "Albert", "These walls... someone cut these. Miners don't dig like this.", "albert", "surprised"],
					[2, "Merlowe", "Fitted stone, and hardly any dust. This was opened up recently.", "merlowe", "worried"],
					[1, "Albert", "The ruins the guards talked about?", "albert", "worried"],
					[2, "Merlowe", "Or the way into them.", "merlowe", "neutral"],
				])
		"puzzle":
			if not FieldState.flag("mine2_puzzle_seen") and at.x > global_position.x + _at("centre").x - 12.0:
				FieldState.set_flag("mine2_puzzle_seen")
				if FieldState.flag("marble_bag"):
					_marbles_idea()
				else:
					_banter([
						[1, "Albert", "Three plates. One's on our side... the other two are behind the bars.", "albert", "worried"],
						[2, "Merlowe", "Then we need something that can go where we can't. Let's look around.", "merlowe", "neutral"],
					])
		"hall":
			if not FieldState.flag("mine2_hall_seen") and spot("at_south") and at.distance_to(global_position + _at("at_south")) > 2.5:
				FieldState.set_flag("mine2_hall_seen")
				_banter([[1, "Albert", "Six walls, six corners... somebody liked things neat.", "albert", "neutral"]])


## The dead hunter's pack, and the marble bag beside it (till it's taken).
var _pack: Node3D = null
var _bag: Node3D = null
## Who picked the bag up ("albert": he hands it to Wyr, Thiago 5 Dec).
var bag_picked_by := ""
## Whether it was in Albert's hand when he said his line.
var bag_held_for_line := false
## How close walking up to the pack starts the scene.
const BAG_REACH := 2.6


## Walking up to the pack: the party sees the body, finds the bag, and Wyr
## picks it up (the jingle plays as it's taken).
func _find_the_bag() -> void:
	var f := field
	await f.scene_begin()
	var pack := _pack.global_position
	f.face_toward(f.leader, pack)
	# (Thiago, 5 Dec) From behind the party, over their shoulders, the
	# cave-in beyond them.
	var heap := to_global(_at("rubble"))
	var mid := Vector3.ZERO
	for p in f.party_points():
		mid += Vector3(p)
	mid /= maxf(f.party_points().size(), 1)
	var back := mid - heap
	back.y = 0.0
	back = back.normalized()
	f.camera.hold_shot(mid + back * 2.8 + Vector3(0, 2.9, 0), heap.lerp(mid, 0.4) + Vector3(0, 0.6, 0), 0.8)
	await _the_body(f)
	await f.scene_end()


func _the_body(f: FieldScene) -> void:
	await f.say("Albert", "Wyr... there's someone under the rocks.", "albert", f.party[1].figure, "worried")
	await f.say("Merlowe", "Gone. A while now. The ceiling came down on them.", "merlowe", f.party[2].figure, "worried")
	await f.say("Albert", "One of the treasure hunters?", "albert", f.party[1].figure, "worried")
	await f.say("Merlowe", "Maybe. You can't tell much from a hand.", "merlowe", f.party[2].figure)
	await f.say("Merlowe", "Their pack's here. Rope, an empty lamp... and a bag of marbles?", "merlowe", f.party[2].figure)
	# Albert goes and picks it up first (Thiago, 5 Dec: his next line is
	# about taking a marble out), then hands it to Wyr: the jingle then.
	var al: FieldWalker = f.party[1]
	var held: Node3D = null
	if _bag and is_instance_valid(_bag):
		var to := _bag.global_position
		var from := al.global_position - to
		from.y = 0.0
		await al.run_to(to + from.normalized() * 0.55, 2.0)
		f.face_toward(al, to)
		Actor.crouch(al.figure)
		await get_tree().create_timer(0.45).timeout
		_bag.visible = false
		held = _hold_bag(al.figure)
		bag_picked_by = "albert"
		await get_tree().create_timer(0.3).timeout
		Actor.crouch(al.figure, false)
		f.face_toward(al, f.leader.global_position)
		await get_tree().create_timer(0.3).timeout
	bag_held_for_line = held != null and is_instance_valid(held) and held.is_visible_in_tree()
	await f.say("Albert", "Marbles? Wait. I took one out, and the bag's still full.", "albert", al.figure, "surprised")
	await f.say("Merlowe", "Take it. We'll tell the camp about them when we're back up.", "merlowe", f.party[2].figure)
	# Albert takes it over to Wyr and hands it across.
	var wyr_at := f.leader.global_position
	var gap := al.global_position - wyr_at
	gap.y = 0.0
	if gap.length() > 1.0:
		await al.run_to(wyr_at + gap.normalized() * 0.85, 2.0)
	f.face_toward(al, wyr_at)
	f.face_toward(f.leader, al.global_position)
	for c in [al.figure, f.leader.figure]:
		if c.anim:
			c.anim.extra["ArmR"] = Vector3(-70, 0, -10)
			c.anim.extra["ForearmR"] = Vector3(-15, 0, 0)
	await get_tree().create_timer(0.5).timeout
	if held and is_instance_valid(held):
		held.queue_free()
	await get_tree().create_timer(0.3).timeout
	for c in [al.figure, f.leader.figure]:
		if c.anim:
			c.anim.extra.erase("ArmR")
			c.anim.extra.erase("ForearmR")
	# (Thiago, 6 Dec) In the text box, waiting for a press.
	await f.announce("Got the *Bottomless Marble Bag*.")
	FieldState.set_flag("marble_bag")
	# (Not of use yet: it's brought up in the puzzle room, and only then
	# does Use Tool throw a marble. Thiago, 23 Nov.)
	for n in get_tree().get_nodes_in_group("talkable"):
		if is_ancestor_of(n) and n.get_meta("on_talk") == _the_body:
			n.remove_from_group("talkable")


## The marble bag in someone's right hand (a small pouch on the forearm).
func _hold_bag(c: Combatant) -> Node3D:
	var fore := c.find_child("ForearmR", true, false) as Node3D
	if fore == null:
		return null
	var bag := Props.node(fore, Vector3.ZERO, 0.0)
	bag.position = fore.to_local(c.anim.hand_point("R")) if c.anim else Vector3(0, -0.3, 0)
	Props.cyl(bag, 0.06, 0.1, 0.16, Vector3(0, -0.06, 0), LEATHER.lightened(0.15), Vector3.ZERO, 6)
	return bag


func _door_shut(f: FieldScene) -> void:
	await f.say("Merlowe", "It won't move. No handle, no keyhole... just these grooves, running off to the east.", "merlowe", f.party[2].figure)
	await f.say("Albert", "Then something over there opens it.", "albert", f.party[1].figure)


## The puzzle's solved: the hall's west door sinks into the floor.
func open_door() -> void:
	FieldState.set_flag("mine2_puzzle_solved")
	if _door_solid:
		_door_solid.queue_free()
		_door_solid = null
	if _door:
		var tween := _door.create_tween()
		tween.tween_property(_door, "position:y", -2.7, 2.0).set_trans(Tween.TRANS_SINE)
		for n in _door.find_children("*", "Node3D", true, false):
			n.remove_from_group("talkable")


# --- Tamsin carried out ------------------------------------------------------
var _carrying := false
var _tamsin_solid: CSGBox3D = null


func _carry_out() -> void:
	if not (is_instance_valid(gritt) and is_instance_valid(vessa) and is_instance_valid(tamsin)):
		return
	_carrying = true
	for c in [gritt, vessa, tamsin]:
		c.remove_from_group("talkable")
	if _tamsin_solid:
		_tamsin_solid.queue_free()
		_tamsin_solid = null
	for c in [gritt, vessa]:
		Actor.sheathe(c)
	# Gritt walks round to her head, Vessa to her feet (Tamsin lies along
	# +z from her feet, head toward the wall); they turn to her, bend, and
	# lift her together; then out at a slow walk, Gritt leading, turning
	# the three of them as one (Thiago, 23 Nov: they used to slide and
	# snap about).
	var feet := Vector3(tamsin.position.x, 0, tamsin.position.z)
	var head := feet + Vector3(0, 0, TAMSIN_LONG)
	var mid := (feet + head) / 2.0
	var head_spot := head + Vector3(0, 0, CARRY_GAP)
	var feet_spot := feet + Vector3(0, 0, -CARRY_GAP)
	# (Each round her side, not over her: a corner out to the east first.)
	var left := [2]
	for w in [[gritt, head_spot], [vessa, feet_spot]]:
		var c: Combatant = w[0]
		var spot: Vector3 = w[1]
		var go := func():
			await _walk_via(c, [Vector3(mid.x + 0.75, 0, c.position.z), Vector3(mid.x + 0.75, 0, spot.z), spot], 1.1)
			left[0] -= 1
		go.call()
	while left[0] > 0 and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	# Facing each other across her; reach down, a beat, then up together.
	# (Thiago, 29 Nov: they crouch to her, bending at the knees, and stand
	# with her; then Gritt, in front, holds her behind him, Vessa in front.)
	for c in [gritt, vessa]:
		var look: Vector3 = mid - c.position
		c.rotation.y = atan2(-look.x, -look.z)
		Actor.crouch(c)
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	for c in [gritt, vessa]:
		_carry_hold(c, false)
	if tamsin.anim:
		tamsin.anim.speed_override = 0.0
	var up := create_tween().set_parallel()
	up.tween_property(tamsin, "position:y", CARRY_Y, 0.9).set_trans(Tween.TRANS_SINE)
	await up.finished
	await get_tree().create_timer(0.3).timeout
	_carry_hold(gritt, true)
	_carry_hold(vessa, false)
	await get_tree().create_timer(0.4).timeout
	# Out the way the party came in. The carry: a middle point that walks
	# the path, a heading that turns toward each leg (no faster than they
	# could swing her round), Gritt ahead at her head, Vessa behind.
	var exit := _at("door_west") + Vector3(3.0, 0, 0)
	var path := [_at("centre") + Vector3(4.0, 0, 0.6), _at("at_west"), exit]
	var heading := atan2(-(head - feet).x, -(head - feet).z)  # toward her head
	var at := mid
	for p in path:
		var goal := Vector3(p.x, 0, p.z)
		while is_inside_tree():
			var d := get_process_delta_time()
			var to := goal - at
			to.y = 0.0
			if to.length() < 0.05:
				break
			var want := atan2(-to.x, -to.z)
			heading = rotate_toward(heading, want, deg_to_rad(CARRY_TURN) * d)
			var off := absf(wrapf(want - heading, -PI, PI))
			# (Mostly round first, then on: no walking sideways.)
			var pace := CARRY_PACE * clampf(1.0 - off / deg_to_rad(50.0), 0.0, 1.0)
			at += to.normalized() * minf(pace * d, to.length())
			_place_carry(at, heading, maxf(pace, 0.5 if off > 0.05 else 0.0))
			await get_tree().process_frame
		if not is_inside_tree():
			return
	for c in [gritt, vessa, tamsin]:
		if is_instance_valid(c):
			c.queue_free()
	_carrying = false


## A carrier's arms holding Tamsin up at CARRY_Y: in front of them (facing
## her), or behind them (`behind`: Gritt, leading the way out, has her at
## his back), the elbows bent; standing straight again.
func _carry_hold(c: Combatant, behind: bool) -> void:
	Actor.crouch(c, false)
	if not c.anim:
		return
	if behind:
		c.anim.extra["ArmL"] = Vector3(28, 0, -8)
		c.anim.extra["ForearmL"] = Vector3(-40, 0, 0)
		c.anim.extra["ArmR"] = Vector3(28, 0, 8)
		c.anim.extra["ForearmR"] = Vector3(-40, 0, 0)
		c.anim.extra["Chest"] = Vector3(6, 0, 0)
	else:
		c.anim.extra["ArmL"] = Vector3(-48, 0, 10)
		c.anim.extra["ForearmL"] = Vector3(-38, 0, 0)
		c.anim.extra["ArmR"] = Vector3(-48, 0, -10)
		c.anim.extra["ForearmR"] = Vector3(-38, 0, 0)
		c.anim.extra["Chest"] = Vector3(-4, 0, 0)


## How long Tamsin is lying down, the gap to each carrier, how high she's
## carried, and their pace (m/s) and turning (°/s) while carrying her.
const TAMSIN_LONG := 0.85
const CARRY_GAP := 0.35
const CARRY_Y := 0.8
const CARRY_PACE := 0.8
const CARRY_TURN := 50.0


## The three of them, carrying: Tamsin's middle at `at`, facing `heading`.
func _place_carry(at: Vector3, heading: float, pace: float) -> void:
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	var half := TAMSIN_LONG / 2.0
	gritt.position = at + fwd * (half + CARRY_GAP)
	vessa.position = at - fwd * (half + CARRY_GAP)
	gritt.rotation.y = heading
	vessa.rotation.y = heading
	# Her feet are her pivot: they trail behind, her head goes first.
	tamsin.position = Vector3(at.x, CARRY_Y, at.z) - fwd * half
	tamsin.rotation = Vector3(PI / 2.0, 0.0, 0.0)
	tamsin.rotate_y(heading - PI)
	# (Carried, limp: her legs don't walk; Thiago, 5 Dec.)
	if tamsin.anim:
		tamsin.anim.speed_override = 0.0
	for c in [gritt, vessa]:
		if c.anim:
			c.anim.speed_override = pace


## Walks someone through points at a pace (legs going); awaitable.
func _walk_via(c: Combatant, points: Array, pace: float) -> void:
	for p in points:
		if not is_instance_valid(c) or not is_inside_tree():
			return
		var to := Vector3(p.x, c.position.y, p.z)
		var dist := Vector2(to.x - c.position.x, to.z - c.position.z).length()
		if dist < 0.05:
			continue
		var t := Actor.walk(c, to, dist / pace)
		await t.finished


## The camera along the groove: from the hole round the floor (each bend
## from inside the room, looking out at it) to the plate at its end.
func _groove_tour(c: Vector3) -> void:
	groove_tour_done = false
	var cam := field.camera
	await get_tree().create_timer(1.6).timeout
	var stops := [0, 2, 3, 5, 6, 8]
	for k in stops:
		var p: Vector3 = c + GROOVE[k]
		var from := c.lerp(p, 0.55) + Vector3(0, 5.5, 0)
		cam.hold_shot(to_global(from), to_global(p), 1.1)
		await get_tree().create_timer(1.1).timeout
	await get_tree().create_timer(0.5).timeout
	groove_tour_done = true


## After the door's open, the party won't leave by the way they came in:
## whatever's down there could come up and catch the camp (Thiago, 23 Nov).
func _stopped_at_exit() -> void:
	var f := field
	await f.scene_begin()
	await f.say("Albert", "Wyr, wait. That door's open now.", "albert", f.party[1].figure, "worried")
	await f.say("Merlowe", "Whatever's down there could come up this way and catch the whole camp asleep. We look inside first.", "merlowe", f.party[2].figure, "stern")
	f.leader.run_to(to_global(_at("at_west") + Vector3(-3.5, 0, 0)), 3.0)
	await f.leader.arrived
	await f.scene_end()


## The puzzle room: the bag of marbles comes to mind, and from now on Use
## Tool throws one.
## A small scene (Thiago, 5 Dec): the plates and the bars from above; on
## Merlowe's line the camera goes low to the hole, then follows the groove
## round the floor to its plate, and back to the party.
var groove_tour_done := false


func _marbles_idea() -> void:
	var f := field
	if f == null:
		return
	await f.scene_begin()
	var c := _at("centre")
	var cam := f.camera
	f.face_toward(f.party[1], to_global(c + Vector3(BARS_X, 0, 0)))
	f.face_toward(f.party[2], to_global(c + Vector3(BARS_X, 0, 0)))
	# The bars and the three plates, from high over the party's side.
	cam.hold_shot(to_global(c + Vector3(-7.0, 7.5, 0.0)), to_global(c + Vector3(3.5, 0, 0)), 0.9)
	await f.say("Albert", "Three plates. One's on our side... the other two are behind the bars.", "albert", f.party[1].figure, "worried")
	# Low on the hole in the wall...
	var hole := c + Vector3(BARS_X, 0, HOLE_Z)
	cam.hold_shot(to_global(hole + Vector3(-3.2, 0.9, -1.2)), to_global(hole + Vector3(0, 0.15, 0)), 0.9)
	_groove_tour(c)
	await f.say("Merlowe", "There's a hole low in that wall, and a groove running round the floor. A marble might manage both.", "merlowe", f.party[2].figure, "happy")
	while not groove_tour_done:
		await get_tree().process_frame
	# ...and back to the party.
	var mid := (f.party[0].global_position + f.party[1].global_position + f.party[2].global_position) / 3.0
	cam.hold_shot(mid + Vector3(2.8, 2.2, 3.4), mid + Vector3(0, 1.0, 0), 0.9)
	await f.say("Albert", "And we've got a bag of them that never runs out. Go on, Wyr.", "albert", f.party[1].figure, "happy")
	await f.scene_end()
	FieldState.add_tool("marble_bag")
	if field and is_instance_valid(field):
		field.show_message(Keybinds.fill("The Marble Bag's in hand: {tool} throws a marble (hold to aim)."))
