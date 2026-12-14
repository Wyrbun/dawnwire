class_name OutskirtsDecor
extends Node3D
## The camp outside Geldast's Coal Mines (the Outskirts room's "Decor"):
## the mine's timber-framed mouth with rails running out of it, tents, a
## campfire, a plane's fuselage used as barracks, supplies, the parked
## transport, fences, and the Geldarian Kingdom's soldiers: two guarding the mine,
## two on patrol, a few round the fire, a quartermaster by the supplies.
## Solid things get invisible collision boxes (the party walks round them).
##
## arrival: the camp as the transport pulls in (the opening): the
## fuselage still being hauled into place by four soldiers on ropes, the
## transport not parked yet.

static var arrival := false

## Where the fuselage ends up, and where it starts when arriving.
const BARRACKS_AT := Vector3(9.0, 0, -4.0)
const BARRACKS_FROM := Vector3(14.5, 0, 2.5)
const SOLDIER_SPOTS := {
	"guard_w": [Vector3(-2.3, 0, -13.0), PI],
	"guard_e": [Vector3(2.3, 0, -13.0), PI],
	"fire_1": [Vector3(-6.6, 0, 1.2), deg_to_rad(-70)],
	"fire_2": [Vector3(-3.0, 0, 0.9), deg_to_rad(80)],
	"fire_3": [Vector3(-4.6, 0, -0.8), PI],
	# By the plane, nearest to it: hands out (and refills) the field pouches.
	"quartermaster": [Vector3(6.6, 0, -0.9), deg_to_rad(135)],
	# Two chatting by the plane's tail, on the Captain's way.
	"idle_1": [Vector3(12.2, 0, 4.4), deg_to_rad(-132)],
	"idle_2": [Vector3(13.3, 0, 5.4), deg_to_rad(48)],
}
## The plane's door (camp side), the transport's door, the road out.
const BARRACKS_DOOR := Vector3(9.3, 0, -1.6)
const BUS_DOOR := Vector3(8.6, 0, 12.5)
## The door's hinge on the fuselage (its own space), and how far it swings
## open (out, towards the camp).
const DOOR_HINGE := Vector3(-1.5, 0.55, -0.2)
## The door's strips, from the sill (above the step) up round the hull.
const DOOR_SILL := 0.55
const DOOR_STRIP := 0.2
const DOOR_STRIPS := 8


## A point on the hull's camp side at height `y` (its own space), `r` from
## its middle line.
static func hull_side(y: float, r: float) -> Vector3:
	var dy := y - 1.6
	return Vector3(-sqrt(maxf(r * r - dy * dy, 0.0)), y, 0)
const DOOR_OPEN_DEG := -100.0
const ROAD_OUT := Vector3(8.6, 0, 26.0)
## Where the party is stopped on its way to the mine (the guards), and
## where the quartermaster calls them (heading north past him).
const GUARD_LINE := -8.3
const GUARDS_BLOCKING := [Vector3(-0.75, 0, -12.4), Vector3(0.75, 0, -12.4)]
const POUCH_LINE := 0.8

var soldiers := {}
## On the field (not the opening's shot): the field, the parked transport.
var field: FieldScene = null
var bus: Node3D
var bus_solid: CSGBox3D
var captain: Combatant
var driver: Combatant
var wounded: Combatant
var helper: Combatant
## A scene of the camp's is playing.
var busy := false
## How people get about without walking through things (FieldNav).
var nav: FieldNav
const NAV_AREA := Rect2(-19.5, -16.0, 39.0, 46.0)
var barracks: Node3D
var door: Node3D
var pullers: Array[Combatant] = []


func _abandoned() -> bool:
	return FieldState.flag("prologue_over")


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	var abandoned := _abandoned()
	var room := get_parent() as FieldRoom
	var door_fields := get_parent().get_node_or_null("Doors/Door_fields") as Area3D
	var door_mine := get_parent().get_node_or_null("Doors/Door_mine") as Area3D
	if door_fields:
		door_fields.monitoring = abandoned
		door_fields.set_deferred("monitoring", abandoned)
	if abandoned:
		if room:
			room.sub_name = "Abandoned Camp"
			room.music = "geldast_fields"
			room.dungeon = true
			room.open_battle_radius = 9.0
		if door_mine:
			door_mine.monitoring = false
			door_mine.set_deferred("monitoring", false)
	_hillside(rng)
	_mine_mouth()
	_rails()
	_road(rng)
	# Grass on past the camp's edges (and the road on out), so people come
	# and go along it without the edge of the world showing.
	Props.box(self, Vector3(160, 0.1, 95.2), Vector3(0, -0.09, 32.4), Color(0.3, 0.36, 0.25))  # (up to the mine's mouth)
	for i in 7:
		Props.box(self, Vector3(4.4, 0.018, 2.3), Vector3(8.6, 0.009, 21.2 + i * 2.2), Props.DIRT)
	_fences(rng)
	if abandoned:
		_abandoned_tents(rng)
		_cold_campfire()
		_abandoned_supplies()
		_barracks()
		if door:
			door.rotation_degrees.y = -28.0  # hatch left slightly ajar after packing up
		_sealed_mine_mouth()
		_abandoned_landmarks()
		_spawn_abandoned_enemies()
	else:
		_tents()
		_campfire()
		_supplies()
		_barracks()
		if not arrival:
			bus = IntroSets._bus(self)
			bus.position = Vector3(8.6, 0.1, 10.6)
			bus.rotation_degrees.y = 90.0
			bus_solid = _solid(Vector3(10.4, 3.6, 3.0), Vector3(8.6, 1.8, 10.6))
		_people()
	Props.rubble(self, Vector3(-14, 0, -11), 2.0, 14, rng)
	Props.rubble(self, Vector3(14.5, 0, -11.5), 2.2, 16, rng)
	Props.grass(self, Vector3(0, 0, 4), Vector2(36, 24), 320 if abandoned else 260, rng)
	_more_solids()
	_build_nav.call_deferred()


## An invisible box the party bumps into.
func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


## The hill the mine runs into: grassy slopes rising north, past the
## room's edges both ways (no edge in sight), bare earth at their foot.
func _hillside(rng: RandomNumberGenerator) -> void:
	var grass := Color(0.28, 0.32, 0.23)
	var scrub := Color(0.31, 0.33, 0.24)
	var earth := Color(0.37, 0.32, 0.26)
	# Slopes in strips, each tilted a little differently (facets). The
	# middle strip starts higher: it's the earth over the mine's roof.
	var x := -46.0
	while x < 46.0:
		var w := rng.randf_range(5.0, 8.0)
		var mid := x + w / 2.0
		if mid > -3.0 and mid < 3.0:
			w = 2.0 * maxf(2.6, -x)  # centred on the mine, meeting the last strip
			mid = 0.0
		var over_mine := absf(mid) < 2.7
		var tilt := rng.randf_range(28.0, 33.0)
		var length := 24.0
		var foot := Vector3(mid, 0.0, -15.0)
		var c := Vector3(0, length / 2.0 * sin(deg_to_rad(tilt)) - 0.3, -length / 2.0 * cos(deg_to_rad(tilt)))
		var col := grass if rng.randf() < 0.6 else scrub
		if over_mine:
			# Over the mine: part of the earth the passage is cut from.
			tilt = 30.0
			c = Vector3(0, length / 2.0 * sin(deg_to_rad(tilt)) - 0.3, -length / 2.0 * cos(deg_to_rad(tilt)))
			var strip := CSGBox3D.new()
			strip.size = Vector3(w + 1.6, 0.6, length)
			strip.position = foot + c
			strip.rotation_degrees.x = tilt
			strip.material = Figure.material(col)
			_heap().add_child(strip)
		else:
			Props.box(self, Vector3(w + 1.6, 0.6, length), foot + c, col, Vector3(tilt, rng.randf_range(-1.5, 1.5), 0))
		# Its crest, flattening out: the hill's top is rounded, not a ridge.
		var top := foot + Vector3(0, length * sin(deg_to_rad(tilt)) - 0.4, -length * cos(deg_to_rad(tilt)))
		var flat := rng.randf_range(8.0, 13.0)
		Props.box(self, Vector3(w + 1.6, 0.6, 14.0), top + Vector3(0, 7.0 * sin(deg_to_rad(flat)), -7.0 * cos(deg_to_rad(flat))), col.darkened(0.06), Vector3(flat, 0, 0))
		# Along its foot: bare earth near the mine (spoil from the digging),
		# scrub further off.
		if not over_mine and absf(mid) > 5.0:
			var foot_col := earth if absf(mid) < 12.0 else scrub.darkened(0.08)
			Props.box(self, Vector3(w + 0.6, 0.5, 2.6), Vector3(mid, 0.2, -15.5), foot_col, Vector3(tilt - 8.0, 0, 0))
		x = mid + w / 2.0
	# Rocks poking out of the slope.
	for i in 9:
		var at := Vector3(rng.randf_range(-24.0, 24.0), 0, rng.randf_range(-19.0, -16.5))
		if absf(at.x) < 6.0:
			continue
		at.y = (-15.0 - at.z) * 0.6
		var size := Vector3(rng.randf_range(1.2, 2.8), rng.randf_range(0.9, 1.9), rng.randf_range(1.2, 2.2))
		Props.rock(self, size, at, Color(0.4, 0.37, 0.33).darkened(rng.randf_range(0.0, 0.2)), Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 360), rng.randf_range(-10, 10)), "rock")


## The earth around the mine's mouth, one CSG shape (the passage is cut
## out of it).
func _heap() -> CSGCombiner3D:
	var heap := get_node_or_null("MineEarth") as CSGCombiner3D
	if heap == null:
		heap = CSGCombiner3D.new()
		heap.name = "MineEarth"
		add_child(heap)
	return heap


func _mound(parent: Node3D, size: Vector3, at: Vector3, rot: Vector3, col: Color) -> void:
	var m := CSGBox3D.new()
	m.size = size
	m.position = at
	m.rotation_degrees = rot
	m.material = Figure.material(col)
	parent.add_child(m)


## The mine's mouth (after a real drift entrance; not a copy): a heavy
## lintel with a dark roof strip, the earth heaped on it, rounded earth
## shoulders curving down either side, plank walls flaring out a little,
## and inside, the way going down into the dark with the rails.
func _mine_mouth() -> void:
	var timber := Color(0.47, 0.42, 0.35)
	var post := Color(0.4, 0.33, 0.25)
	var earth := Color(0.37, 0.32, 0.26)
	var dark := Color(0.05, 0.05, 0.05)
	# The earth heaped over the entrance, leaning back into the hill, its
	# sides sloping down to the ground either side (a low hip roof of
	# earth); the passage is cut out of it.
	var heap := _heap()
	_mound(heap, Vector3(4.8, 6.0, 14.0), Vector3(0, 2.271, -22.621), Vector3(12, 0, 0), earth.lerp(Color(0.31, 0.33, 0.24), 0.3))
	for side in [-1.0, 1.0]:
		_mound(heap, Vector3(6.0, 6.0, 14.0), Vector3(side * 2.937, 1.118, -22.866), Vector3(12, 0, side * -35.0), earth)
	var cut := CSGBox3D.new()
	cut.operation = CSGShape3D.OPERATION_SUBTRACTION
	cut.size = Vector3(4.0, 6.2, 16.0)
	cut.position = Vector3(0, 0.05, -22.5)
	# The faces the cut leaves (the passage's walls and floor) take its
	# material: without one they were plain white under the doorway
	# (Thiago, 5 Dec). Dark earth, like the way down.
	cut.material = Figure.material(Color(0.16, 0.14, 0.12))
	heap.add_child(cut)
	# Plank walls: inside the mouth, and a short wing either side flaring
	# out towards the camp, lower as the ground comes up to meet them.
	for side in [-1.0, 1.0]:
		for i in 7:
			var z := -15.2 - i * 0.55
			Props.box(self, Vector3(0.16, 3.2, 0.52), Vector3(side * 1.95, 1.4 - i * 0.25, z), timber.darkened(0.04 * (i % 2)))
		for i in 4:
			var k := float(i + 1) / 4.0
			var h := lerpf(2.6, 1.1, k)
			Props.box(self, Vector3(0.18, h, 0.34), Vector3(side * (1.98 + k * 0.42), h / 2.0, -15.05 + k * 0.95), timber.darkened(0.05 * (i % 2)), Vector3(0, side * -24.0, 0))
		Props.box(self, Vector3(0.4, 3.2, 0.4), Vector3(side * 2.05, 1.6, -15.05), post)
	# The lintel: one heavy beam with iron tie-plates, corner braces, and a dark weathered cap strip.
	Props.box(self, Vector3(4.9, 0.5, 0.55), Vector3(0, 3.4, -15.1), timber)
	Props.box(self, Vector3(5.1, 0.08, 0.75), Vector3(0, 3.69, -15.15), Color(0.3, 0.31, 0.32), Vector3(-4, 0, 0))
	for side: float in [-1.0, 1.0]:
		Props.box(self, Vector3(0.46, 0.56, 0.62), Vector3(side * 2.05, 3.38, -15.1), Props.STEEL_DARK)
		Props.box(self, Vector3(0.18, 0.95, 0.18), Vector3(side * 1.65, 2.85, -15.05), post, Vector3(0, 0, side * 42.0))
	# Inside: roof planks and the dark, going down.
	for i in 5:
		Props.box(self, Vector3(3.9, 0.14, 0.5), Vector3(0, 3.1 - i * 0.33, -15.6 - i * 0.62), timber.darkened(0.25))
	var ramp := CSGBox3D.new()
	ramp.size = Vector3(3.8, 0.4, 7.0)
	ramp.position = Vector3(0, -1.0 - 0.2, -18.5)
	ramp.rotation_degrees.x = -16.0
	ramp.use_collision = true
	ramp.material = Figure.material(Color(0.2, 0.18, 0.16))
	ramp.add_to_group("ramp")
	add_child(ramp)
	# The ramp is in the "ramp" group, so the room hides it at start-up (it's
	# only there to walk on): the floor you see going down is its own box,
	# the same slope, no collision. Without it the doorway's floor showed
	# the bare cut, white (Thiago, 5 Dec).
	var way_down := Props.box(self, Vector3(3.9, 0.4, 7.2), ramp.position, Color(0.2, 0.18, 0.16), Vector3(-16, 0, 0))
	way_down.name = "MineFloor"
	Props.box(self, Vector3(3.8, 6.0, 0.4), Vector3(0, 0.6, -20.8), dark)
	Props.box(self, Vector3(3.8, 0.3, 4.0), Vector3(0, 1.2, -19.6), dark, Vector3(-16, 0, 0))
	# Ties and rails running down into it.
	for i in 5:
		var z := -15.6 - i * 0.75
		var y := 0.0 - (-15.2 - z) * tan(deg_to_rad(16.0))
		Props.box(self, Vector3(1.5, 0.08, 0.22), Vector3(0, y + 0.04, z), Color(0.33, 0.25, 0.18).darkened(0.1 * i), Vector3(-16, 0, 0))
	for rx in [-0.5, 0.5]:
		Props.box(self, Vector3(0.08, 0.1, 3.8), Vector3(rx, -0.42, -17.0), Props.RUST_DARK, Vector3(-16, 0, 0))
	# A lamp hung from the lintel.
	Props.glow(self, Vector3(0.22, 0.28, 0.22), Vector3(0, 2.8, -14.9), Props.LAMP)
	Props.box(self, Vector3(0.03, 0.35, 0.03), Vector3(0, 3.1, -14.9), Props.STEEL_DARK)
	Props.light(self, Vector3(0, 2.7, -14.5), Props.LAMP, 1.4, 7.0)
	# A sign on a post: the mine's name, in no letters anyone reads now.
	var wood := Color(0.36, 0.26, 0.17)
	Props.box(self, Vector3(0.12, 1.6, 0.12), Vector3(3.4, 0.8, -14.2), wood)
	Props.box(self, Vector3(1.3, 0.6, 0.08), Vector3(3.4, 1.55, -14.2), wood.lightened(0.1), Vector3(0, -8, 3))


func _rails() -> void:
	for i in 15:
		var z := -15.2 + i * 0.75
		Props.box(self, Vector3(1.5, 0.08, 0.22), Vector3(0, 0.04, z), Color(0.33, 0.25, 0.18))
	for x in [-0.5, 0.5]:
		Props.box(self, Vector3(0.08, 0.1, 11.2), Vector3(x, 0.1, -9.8), Props.RUST_DARK)
	# An old coal cart left by the rails.
	Props.minecart(self, Vector3(1.9, 0, -9.0), 10.0, true)
	_solid(Vector3(1.1, 1.2, 1.5), Vector3(1.9, 0.6, -9.0), 10)


func _road(rng: RandomNumberGenerator) -> void:
	# A dirt track up from the south to the camp.
	for i in 9:
		var z := 19.0 - i * 2.2
		Props.box(self, Vector3(4.4 + rng.randf_range(-0.4, 0.4), 0.04, 2.3), Vector3(8.6 + rng.randf_range(-0.3, 0.3), 0.02 + (i % 2) * 0.004, z), Props.DIRT)


func _fences(rng: RandomNumberGenerator) -> void:
	var wood := Color(0.38, 0.28, 0.18)
	for side in [-1.0, 1.0]:
		for i in 13:
			var z := 17.0 - i * 2.6
			if z < -12.0:
				continue
			Props.box(self, Vector3(0.18, 1.2, 0.18), Vector3(side * 18.6, 0.6, z), wood, Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
			if z - 2.6 >= -12.0:
				Props.box(self, Vector3(0.08, 0.12, 2.6), Vector3(side * 18.6, 0.85, z - 1.3), wood)
	for i in 15:
		var x := -17.5 + i * 2.6
		if x > 5.5 and x < 11.5:
			continue  # the road comes in here
		Props.box(self, Vector3(0.18, 1.2, 0.18), Vector3(x, 0.6, 18.6), wood, Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-6, 6)))
		var nx := x + 2.6
		if i < 14 and not (nx > 5.5 and nx < 11.5):
			Props.box(self, Vector3(2.6, 0.12, 0.08), Vector3(x + 1.3, 0.85, 18.6), wood)


func _tent(at: Vector3, yaw: float, color: Color) -> void:
	var t := Props.node(self, at, yaw)
	Props.box(t, Vector3(0.08, 2.0, 0.08), Vector3(0, 1.0, -1.6), Color(0.35, 0.26, 0.17))
	Props.box(t, Vector3(0.08, 2.0, 0.08), Vector3(0, 1.0, 1.6), Color(0.35, 0.26, 0.17))
	# Two panels meeting at the ridge pole (2 m up), seated cleanly into the ground with sills and stakes.
	Props.tbox(t, Vector3(2.62, 0.06, 3.4), Vector3(-0.84, 1.0, 0), color, "cloth", Vector3(0, 0, 50), false, true)
	Props.tbox(t, Vector3(2.62, 0.06, 3.4), Vector3(0.84, 1.0, 0), color.darkened(0.12), "cloth", Vector3(0, 0, -50), false, true)
	Props.box(t, Vector3(0.1, 0.1, 3.55), Vector3(0, 2.0, 0), Color(0.35, 0.26, 0.17))
	for sx: float in [-1.62, 1.62]:
		Props.box(t, Vector3(0.08, 0.08, 3.45), Vector3(sx, 0.04, 0), Color(0.32, 0.23, 0.15))
		for sz: float in [-1.55, 1.55]:
			Props.box(t, Vector3(0.06, 0.28, 0.06), Vector3(sx * 1.12, 0.12, sz), Color(0.3, 0.22, 0.14), Vector3(0, 0, sx * -12.0))
	Props.box(t, Vector3(1.5, 1.15, 0.04), Vector3(0, 0.58, 1.6), color.darkened(0.22))
	Props.box(t, Vector3(0.9, 1.2, 0.04), Vector3(0, 0.6, -1.62), Color(0.12, 0.1, 0.09))
	_solid(Vector3(2.4, 2.0, 3.4), at + Vector3(0, 1.0, 0), yaw)


func _tents() -> void:
	_tent(Vector3(-11.0, 0, -2.5), 90, Color(0.56, 0.5, 0.4))
	_tent(Vector3(-11.5, 0, 3.5), 90, Npc.KINGDOM_RED)  # the officers' tent
	_tent(Vector3(-7.0, 0, 7.5), 0, Color(0.56, 0.5, 0.4))
	# The Kingdom's banner on a pole.
	Props.box(self, Vector3(0.1, 4.0, 0.1), Vector3(-2.0, 2.0, 5.5), Color(0.3, 0.3, 0.32))
	Props.box(self, Vector3(0.05, 1.4, 0.9), Vector3(-2.0, 3.2, 5.05), Npc.KINGDOM_BLUE)
	Props.box(self, Vector3(0.06, 0.3, 0.3), Vector3(-2.0, 3.3, 5.0), Npc.GOLD, Vector3(45, 0, 0))


## The campfire's flame and light (out by morning: the debriefing).
var fire_flame: MeshInstance3D = null
var fire_light: OmniLight3D = null


func _campfire() -> void:
	var at := Vector3(-4.6, 0, 1.6)
	for i in 8:
		var a := TAU * i / 8.0
		Props.box(self, Vector3(0.3, 0.2, 0.25), at + Vector3(cos(a) * 0.65, 0.1, sin(a) * 0.65), Props.CONCRETE_DARK, Vector3(0, rad_to_deg(-a), 0))
	for i in 3:
		Props.box(self, Vector3(0.12, 0.12, 0.8), at + Vector3(0, 0.12, 0), Color(0.3, 0.2, 0.12), Vector3(0, i * 60.0, 12))
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.28
	cone.height = 0.56
	cone.radial_segments = 5
	flame.mesh = cone
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.62, 0.3)
	flame.material_override = mat
	flame.position = at + Vector3(0, 0.34, 0)
	add_child(flame)
	fire_flame = flame
	var flicker := flame.create_tween().set_loops()
	flicker.tween_property(flame, "scale", Vector3(0.9, 1.15, 0.9), 0.18)
	flicker.tween_property(flame, "scale", Vector3(1.05, 0.9, 1.05), 0.22)
	fire_light = Props.light(self, at + Vector3(0, 1.28, 0), Color(1.0, 0.65, 0.35), 2.0, 7.0)
	# Ash bed and an iron cooking tripod with a small pot.
	Props.cyl(self, 0.58, 0.62, 0.05, at + Vector3(0, 0.025, 0), Color(0.16, 0.14, 0.13), Vector3.ZERO, 8)
	for k in 3:
		var ang := TAU * float(k) / 3.0 + 0.3
		Props.box(self, Vector3(0.05, 1.45, 0.05), at + Vector3(cos(ang) * 0.35, 0.68, sin(ang) * 0.35), Props.STEEL_DARK, Vector3(sin(ang) * 24.0, 0, -cos(ang) * 24.0))
	Props.cyl(self, 0.18, 0.2, 0.24, at + Vector3(0, 0.84, 0), Color(0.14, 0.14, 0.15), Vector3.ZERO, 8)
	# Logs to sit on.
	Props.box(self, Vector3(1.6, 0.3, 0.35), at + Vector3(0, 0.15, 1.6), Color(0.34, 0.24, 0.15), Vector3(0, 8, 0))
	Props.box(self, Vector3(1.6, 0.3, 0.35), at + Vector3(-1.7, 0.15, 0), Color(0.34, 0.24, 0.15), Vector3(0, 80, 0))
	_solid(Vector3(1.6, 0.8, 1.6), at + Vector3(0, 0.4, 0))


func _supplies() -> void:
	var at := Vector3(3.2, 0, -7.0)
	var wood := Color(0.44, 0.33, 0.2)
	for i in 5:
		var p := at + Vector3((i % 3) * 0.9, 0.4, (i / 3) * 0.9)
		Props.box(self, Vector3(0.8, 0.8, 0.8), p, wood.darkened(0.05 * i), Vector3(0, i * 13.0, 0))
	Props.box(self, Vector3(0.7, 0.7, 0.7), at + Vector3(0.45, 1.15, 0.0), wood.lightened(0.05), Vector3(0, 20, 0))
	for i in 3:
		var b_at := at + Vector3(-1.0, 0.45, 0.8 * i - 0.4)
		Props.cyl(self, 0.32, 0.32, 0.9, b_at, Color(0.4, 0.3, 0.2), Vector3.ZERO, 8)
		for by: float in [-0.26, 0.26]:
			Props.cyl(self, 0.335, 0.335, 0.06, b_at + Vector3(0, by, 0), Props.STEEL_DARK, Vector3.ZERO, 8)
	# A trestle table with packs on it.
	Props.box(self, Vector3(2.0, 0.08, 0.8), at + Vector3(0.9, 0.85, 2.0), wood)
	for x in [-0.8, 0.8]:
		Props.box(self, Vector3(0.08, 0.85, 0.7), at + Vector3(0.9 + x, 0.42, 2.0), wood.darkened(0.2))
	Props.box(self, Vector3(0.4, 0.3, 0.3), at + Vector3(0.5, 1.04, 2.0), Npc.LEATHER)
	Props.box(self, Vector3(0.35, 0.25, 0.3), at + Vector3(1.3, 1.02, 2.0), Npc.KINGDOM_BLUE)
	_solid(Vector3(3.6, 1.6, 2.0), at + Vector3(0.6, 0.8, 0.4))
	_solid(Vector3(2.0, 1.0, 0.8), at + Vector3(0.9, 0.5, 2.0))


func _barracks() -> void:
	barracks = Props.node(self, BARRACKS_FROM if arrival else BARRACKS_AT, 90)
	barracks.name = "Barracks"
	var hull := Color(0.6, 0.6, 0.58)
	Props.tcyl(barracks, 1.6, 1.6, 7.5, Vector3(0, 1.6, 0), hull, "hull", Vector3(90, 0, 0), 10, true)
	for r_k in 4:
		Props.cyl(barracks, 1.64, 1.64, 0.10, Vector3(0, 1.6, -2.7 + float(r_k) * 1.8), hull.darkened(0.2), Vector3(90, 0, 0), 10)
	Props.cyl(barracks, 1.62, 1.62, 0.12, Vector3(0, 1.6, -3.78), Color(0.25, 0.24, 0.24), Vector3(90, 0, 0), 10)
	Props.cyl(barracks, 1.62, 1.62, 0.12, Vector3(0, 1.6, 3.78), Color(0.25, 0.24, 0.24), Vector3(90, 0, 0), 10)
	for k in 5:
		Props.box(barracks, Vector3(0.08, 0.36, 0.4), Vector3(1.52, 2.1, -2.6 + k * 1.3), Props.WINDOW, Vector3(0, 0, 18))
		# (None over the door, on the camp's side: Thiago, 6 Dec.)
		if absf(-2.6 + k * 1.3 - DOOR_HINGE.z - 0.5) > 0.75:
			var w := Props.box(barracks, Vector3(0.08, 0.36, 0.4), Vector3(-1.52, 2.1, -2.6 + k * 1.3), Props.WINDOW, Vector3(0, 0, -18))
			w.name = "WindowCamp%d" % k
	# The doorway in the midsection, on the camp's side (dark inside), and
	# its door: a metal panel hinged at one side, shut unless someone's
	# going through (Thiago, 6 Dec).
	# Both follow the curve of the hull (Thiago, 6 Dec: a flat door hung off
	# it), in strips from the sill up.
	door = Node3D.new()
	door.name = "BarracksDoor"
	barracks.add_child(door)
	door.position = DOOR_HINGE
	for k in DOOR_STRIPS:
		var y := DOOR_SILL + (k + 0.5) * DOOR_STRIP
		var on := hull_side(y, 1.55)
		var tilt := -rad_to_deg(asin((y - 1.6) / 1.55))
		Props.box(barracks, Vector3(0.06, DOOR_STRIP + 0.05, 1.04), Vector3(on.x, y, 0.3), Color(0.15, 0.12, 0.1), Vector3(0, 0, tilt))
		var out := hull_side(y, 1.61) - DOOR_HINGE
		var edge := k == 0 or k == DOOR_STRIPS - 1
		Props.box(door, Vector3(0.05, DOOR_STRIP + 0.045, 0.98), Vector3(out.x, out.y, 0.49), hull.darkened(0.22 if edge else 0.14), Vector3(0, 0, tilt))
		if k == DOOR_STRIPS / 2:
			var grip := hull_side(y, 1.66) - DOOR_HINGE
			Props.box(door, Vector3(0.05, 0.05, 0.16), Vector3(grip.x, grip.y, 0.86), Color(0.25, 0.24, 0.24), Vector3(0, 0, tilt))
	# A tarp strapped over the broken round end, timber cradle blocks, stovepipe, and a wooden step.
	Props.cyl(barracks, 1.65, 1.65, 0.08, Vector3(0, 1.6, 3.86), Npc.KINGDOM_BLUE.darkened(0.3), Vector3(90, 0, 0), 10)
	for cz: float in [-2.6, 2.6]:
		Props.box(barracks, Vector3(2.8, 0.36, 0.42), Vector3(0, 0.18, cz), Color(0.34, 0.25, 0.16))
	Props.cyl(barracks, 0.12, 0.12, 1.2, Vector3(0.45, 3.55, -2.0), Props.STEEL_DARK, Vector3.ZERO, 6)
	Props.box(barracks, Vector3(0.75, 0.32, 1.0), Vector3(-1.52, 0.16, 0.3), Color(0.38, 0.28, 0.18))
	if not arrival:
		# Along the fuselage (it lies east-west).
		_solid(Vector3(7.8, 3.2, 3.3), BARRACKS_AT + Vector3(0, 1.6, 0))


## The barracks door: opens (swinging out, towards the camp) or shuts.
## Returns the tween (await it, or not).
func door_open(open := true) -> Tween:
	if door == null or not is_instance_valid(door):
		return null
	var want := DOOR_OPEN_DEG if open else 0.0
	if is_equal_approx(door.rotation_degrees.y, want):
		return null
	Sfx.play("door_open" if open else "door_close", -10.0)
	var t := door.create_tween()
	t.tween_property(door, "rotation_degrees:y", want, 0.45 if open else 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	return t


## Someone going in through the barracks door: it opens as they reach it,
## they step inside (fading in the dark), and it shuts behind them.
func _go_in(c: Combatant, speed: float) -> void:
	if not is_instance_valid(c):
		return
	await door_open(true)
	if not is_instance_valid(c) or not is_inside_tree():
		return
	c.rotation.y = 0.0
	c.set_meta("through_door", true)  # (into the fuselage, on purpose)
	Actor.walk(c, BARRACKS_DOOR + Vector3(0, 0, -0.9), 0.9 / speed)
	await Actor.fade(c, 0.0, 0.8).finished
	if is_instance_valid(c):
		c.visible = false
	if is_inside_tree():
		await door_open(false)


## Someone coming out of the barracks: the door opens, they step out of
## the dark, and it shuts behind them.
func _come_out(c: Combatant) -> void:
	await door_open(true)
	if is_instance_valid(c):
		Actor.fade(c, 1.0, 0.5)
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree():
		door_open(false)


func _soldier(key: String, seed: int, keep := {}) -> Combatant:
	var spot: Array = SOLDIER_SPOTS.get(key, [Vector3.ZERO, 0.0])
	var c := Npc.make(self, Npc.soldier_look(seed, keep), spot[0], spot[1])
	c.name = key.capitalize().replace(" ", "")
	soldiers[key] = c
	if not key.begins_with("patrol"):
		# Something solid to bump into (moves with them).
		var post := CSGCylinder3D.new()
		post.radius = 0.4
		post.height = 1.8
		post.position = Vector3(0, 0.9, 0)
		post.use_collision = true
		post.visible = false
		c.add_child(post)
	return c


func _people() -> void:
	# On guard duty: spears in hand. Everyone else's sword is sheathed.
	_soldier("guard_w", 11, {"hat": "helmet", "tool": "spear"})
	_soldier("guard_e", 12, {"hat": "helmet", "tool": "spear"})
	# Until the briefing they stand in front of the mine's mouth; after it,
	# to either side of it.
	if not FieldState.flag("mine_briefing"):
		soldiers["guard_w"].position = GUARDS_BLOCKING[0]
		soldiers["guard_e"].position = GUARDS_BLOCKING[1]
	_soldier("fire_1", 13)
	_soldier("fire_2", 14)
	_soldier("fire_3", 15, {"hat": "none"})
	_soldier("idle_1", 19)
	_soldier("idle_2", 20, {"hat": "none"})
	_soldier("quartermaster", 16, {"outfit": "apron", "cloth": Npc.KINGDOM_BLUE, "cloth2": Color(0.55, 0.5, 0.42), "hat": "cap"})
	# Two on patrol, walking their rounds.
	var a := Npc.make(self, Npc.soldier_look(17, {"hat": "helmet", "tool": "spear"}), Vector3(-14, 0, -8), 0.0)
	var b := Npc.make(self, Npc.soldier_look(18, {"hat": "helmet", "tool": "spear"}), Vector3(14, 0, 14), 0.0)
	a.name = "PatrolW"
	b.name = "PatrolE"
	soldiers["patrol_w"] = a
	soldiers["patrol_e"] = b
	_patrol(a, [Vector3(-14, 0, -8), Vector3(-14, 0, 12), Vector3(-6, 0, 14), Vector3(-6, 0, -9)], 1.4)
	_patrol(b, [Vector3(15, 0, 14), Vector3(15, 0, -10), Vector3(5, 0, -11), Vector3(5, 0, 14)], 1.3)
	if arrival:
		# Four hauling the fuselage into place on ropes.
		for i in 4:
			var at := BARRACKS_FROM + Vector3(-4.6 - (i % 2) * 1.1, 0, -1.2 + (i / 2) * 2.4 - (i % 2) * 0.4)
			var p := Npc.make(self, Npc.soldier_look(30 + i, {"hat": "none"}), at, deg_to_rad(90))
			pullers.append(p)
			Actor.loop_sequence(p, Actor.HAUL, 1.4, {}, i * 0.17)
			var rope := Props.box(self, Vector3(0.05, 0.05, 1.0), Vector3.ZERO, Color(0.55, 0.48, 0.34))
			rope.set_meta("from", p)
			p.set_meta("rope", rope)


## Walks a soldier round and round its points.
func _patrol(c: Combatant, points: Array, speed: float) -> void:
	c.set_meta("patrol_i", 0)
	await get_tree().process_frame
	await get_tree().process_frame  # the walking grid's built
	while is_instance_valid(c) and c.is_inside_tree():
		var i: int = c.get_meta("patrol_i")
		c.set_meta("patrol_i", i + 1)
		await _walk_path(c, [points[i % points.size()]], speed)
		if not is_inside_tree():
			return
		await get_tree().create_timer(0.6).timeout


## Arriving: the fuselage creeps towards its place; the ropes run from the
## haulers' hands to its nose.
func _process(delta: float) -> void:
	_process_field()
	if not arrival or barracks == null:
		return
	var to := BARRACKS_AT
	if barracks.position.distance_to(to) > 0.05:
		var step := (to - barracks.position).normalized() * minf(0.35 * delta, barracks.position.distance_to(to))
		barracks.position += step
		for p in pullers:
			p.position += step
	var nose := barracks.position + Vector3(-3.8, 1.2, 0)
	for p in pullers:
		var rope: MeshInstance3D = p.get_meta("rope")
		var hand := p.position + Vector3(0, 1.35, 0)
		rope.position = (hand + nose) / 2.0
		rope.look_at(nose, Vector3.UP)
		(rope.mesh as BoxMesh).size.z = hand.distance_to(nose)


# --- On the field: the camp's goings-on ---------------------------------------
# (Thiago, 22 Nov; the camp's people's lines are Claude's, for him to check.)
#
# Arriving (once): someone walks from the plane's door to the transport's
# cab, the Captain gets off and walks slowly to the plane (soldiers near
# him stop and salute; not those on guard duty), and the transport turns
# round and leaves down the road. Heading north the first time, the
# quartermaster calls the party over and explains the field pouch (talk to
# him again to refill it). At the mine, the guards stop the party and
# explain; two soldiers come in from the road, one wounded, attacked
# outside; everyone not on duty runs to help, two go out to look.

## The field opened this room (FieldScene calls it).
func field_enter(f: FieldScene) -> void:
	field = f
	if _abandoned():
		if not FieldState.flag("fields_outskirts_return"):
			FieldState.set_flag("fields_outskirts_return")
			await f.scene_begin(true)
			await _abandoned_return_intro(f)
			await f.scene_end()
		return
	for key in soldiers:
		var c: Combatant = soldiers[key]
		if not key.begins_with("patrol"):
			c.add_to_group("talkable")
	_set_lines()
	if FieldState.flag("prologue_morning") and not FieldState.flag("prologue_over"):
		# The next morning: the Captain's debriefing, then the transport.
		_settled()
		var d := Debriefing.new()
		d.name = "Debriefing"
		add_child(d)
		d.morning.call_deferred(self)
		return
	if FieldState.flag("prologue_night") and not FieldState.flag("prologue_over"):
		_settled()
		_night_ending.call_deferred()
		return
	if not FieldState.flag("camp_arrival"):
		FieldState.set_flag("camp_arrival")
		_arrival()
	else:
		_settled()


func _process_field() -> void:
	if _abandoned() or field == null or busy or field.in_scene or field.changing or field.leader == null:
		return
	var at := field.leader.global_position
	if not FieldState.flag("pouch_given") and at.z < POUCH_LINE:
		_pouch_scene()
	elif FieldState.flag("pouch_given") and not FieldState.flag("mine_briefing") and at.z < GUARD_LINE and absf(at.x) < 5.0:
		_briefing_scene()


## Coming back (or after a load): the transport long gone, the Captain in
## the plane; after the attack, the wounded resting by the road.
func _settled() -> void:
	if bus:
		bus.queue_free()
		bus_solid.queue_free()
		bus = null
	if FieldState.flag("mine_briefing"):
		_after_attack_positions()


# --- Arriving ---------------------------------------------------------------

func _arrival() -> void:
	busy = false
	driver = Npc.make(self, Npc.soldier_look(40, {"hat": "cap"}), BARRACKS_DOOR + Vector3(0, 0, 0.5), PI)
	driver.name = "Driver"
	captain = Npc.make(self, Cast.CAPTAIN, BUS_DOOR, PI)
	captain.name = "Captain"
	captain.visible = false
	# The driver comes out of the plane and goes to the cab.
	driver.visible = false  # (in the dark, until the door opens)
	await _come_out(driver)
	if not is_inside_tree():
		return
	_driver_walk()
	# The Captain gets off and walks slowly to the plane.
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	Actor.fade(captain, 1.0, 0.5)
	_captain_walk()


func _driver_walk() -> void:
	await _walk_path(driver, [Vector3(8.4, 0, 2.0), Vector3(4.4, 0, 6.2), Vector3(3.0, 0, 9.0)], 1.2)
	if not is_instance_valid(driver):
		return
	driver.rotation.y = 0.0
	await Actor.fade(driver, 0.0, 0.7).finished
	if is_instance_valid(driver):
		driver.queue_free()
	await _bus_leaves()
	_build_nav()  # the transport's spot is open ground now


func _captain_walk() -> void:
	var saluted := {}
	var path := [Vector3(10.2, 0, 12.6), Vector3(14.8, 0, 12.6), Vector3(14.8, 0, 8.4), Vector3(11.4, 0, 1.6), BARRACKS_DOOR + Vector3(0, 0, 0.4)]
	await _walk_path(captain, path, 1.0, func(): _salutes(saluted))
	if not is_instance_valid(captain):
		return
	await _go_in(captain, 1.0)


## Soldiers near the passing Captain stop and salute (once); not those on
## guard duty or on patrol.
func _salutes(done: Dictionary) -> void:
	for key in soldiers:
		if done.has(key) or key.begins_with("guard") or key.begins_with("patrol"):
			continue
		var c: Combatant = soldiers[key]
		if not is_instance_valid(c) or c.position.distance_to(captain.position) > 3.8:
			continue
		done[key] = true
		var d := captain.position - c.position
		c.rotation.y = atan2(-d.x, -d.z)
		Actor.gesture(c, Actor.SALUTE)
		if Face.of(c):
			Face.of(c).look_at_point(captain.global_position + Vector3(0, 1.8, 0))
		# Then back to how they stood (the two chatting face each other again).
		var back: float = (SOLDIER_SPOTS.get(key, [Vector3.ZERO, c.rotation.y]) as Array)[1]
		get_tree().create_timer(2.2).timeout.connect(func():
			if is_instance_valid(c) and not c.has_meta("gone"):
				var t := c.create_tween()
				t.tween_property(c, "rotation:y", c.rotation.y + wrapf(back - c.rotation.y, -PI, PI), 0.5)
				if Face.of(c):
					Face.of(c).look_ahead())


## The transport turns round in the open ground and leaves down the road,
## fading out past the fence.
func _bus_leaves() -> void:
	if bus == null:
		return
	bus_solid.queue_free()
	var route := [[Vector3(8.6, 0.1, 10.6), 90.0], [Vector3(3.6, 0.1, 10.6), 90.0], [Vector3(1.6, 0.1, 11.4), 120.0],
			[Vector3(0.8, 0.1, 13.2), 160.0], [Vector3(1.4, 0.1, 15.0), 210.0], [Vector3(3.2, 0.1, 15.9), 250.0],
			[Vector3(6.0, 0.1, 16.2), 262.0], [Vector3(7.8, 0.1, 17.0), 215.0], [Vector3(8.6, 0.1, 18.8), 180.0],
			[Vector3(8.6, 0.1, 32.0), 180.0]]
	var faded := false
	for i in range(1, route.size()):
		var from: Array = route[i - 1]
		var to: Array = route[i]
		var seconds := Vector3(from[0]).distance_to(to[0]) / 3.2
		var t := create_tween()
		t.tween_method(func(k: float):
			if is_instance_valid(bus):
				bus.position = Vector3(from[0]).lerp(to[0], k)
				bus.rotation_degrees.y = lerpf(from[1], to[1], k), 0.0, 1.0, seconds)
		await t.finished
		if bus == null or not is_instance_valid(bus):
			return
		if not faded and bus.position.z > 18.0:
			faded = true
			Actor.fade(bus, 0.0, 2.5)
	bus.queue_free()
	bus = null


# --- The quartermaster and the pouch -------------------------------------------

func _pouch_scene() -> void:
	busy = true
	FieldState.set_flag("pouch_given")
	var qm: Combatant = soldiers["quartermaster"]
	await field.scene_begin()
	field.face_toward(qm, field.leader.global_position)
	await field.say("Quartermaster", "Hold on, you three! You're heading into the mine?", "quartermaster", qm)
	# The party goes over to him (he stays by his crates). Pick a clear open
	# floor spot facing him; if the party is far across camp, walk_party_to()
	# briefly fades and places everyone cleanly instead of slow-walking or snagging.
	var to_party := field.leader.global_position - qm.global_position
	to_party.y = 0.0
	var dir := to_party.normalized() if to_party.length() > 0.1 else Vector3(-0.7, 0.0, 0.7).normalized()
	var meet := qm.global_position + dir * 1.85
	if nav and nav.inside_obstacle(meet, 0.45):
		meet = qm.global_position + Vector3(-0.75, 0.0, 0.66).normalized() * 1.95
	await field.walk_party_to(meet, qm.global_position, 3.0, 0.25, true)
	field.face_toward(qm, field.leader.global_position)
	field.frame([qm.global_position] + field.party_points())
	await field.say("Quartermaster", "Then you'll want one of these. A field pouch: potions for cuts and burns, ethers for when a caster's running on fumes, and a revive draught. Pray you don't need that last one.", "quartermaster", qm)
	await field.say("Quartermaster", "Use what you must down there. When it runs low, come back up and find me. I'll fill it again.", "quartermaster", qm, "happy")
	await field.say("Merlowe", "That's generous of you.", "merlowe", field.party[2].figure, "happy")
	await field.say("Quartermaster", "Nothin' to it! Bring yourselves back in one piece and we'll call it even.", "quartermaster", qm, "happy")
	await field.scene_end()
	# Back to his crates.
	if is_instance_valid(qm):
		var tween := qm.create_tween()
		tween.tween_property(qm, "rotation:y", qm.rotation.y + wrapf(SOLDIER_SPOTS["quartermaster"][1] - qm.rotation.y, -PI, PI), 0.5)
	busy = false


# --- The guards, and the attack on the road -----------------------------------

func _briefing_scene() -> void:
	busy = true
	FieldState.set_flag("mine_briefing")
	var gw: Combatant = soldiers["guard_w"]
	var ge: Combatant = soldiers["guard_e"]
	await field.scene_begin(true, false)
	# They're already in front of the mouth: they just turn to the party
	# (Thiago, 23 Nov: no stepping out and back in), who line up facing them
	# (6 Dec).
	await field.face_group([gw, ge], 2.4)
	_guards_face_party(gw, ge)
	var mid := Vector3(0, 0, -12.4)
	var group := [gw.global_position, ge.global_position] + field.party_points()
	field.frame(group)
	await field.say("Senior Guard", "Hold it. Nobody goes into the mine without the Captain's say-so.", "soldier", gw, "stern")
	await field.say("Guard", "Easy. Look at them. These are the three he told us about. The escort.", "soldier2", ge)
	await field.say("Senior Guard", "...Right. Then you'd better know what you're walking into.", "soldier", gw)
	await field.say("Senior Guard", "Two weeks back the diggers broke through into the old ruins underneath. Since then, the night shift keeps coming up short.", "soldier", gw, "worried")
	await field.say("Guard", "Five gone, last count. And someone's been slipping in through the old air shafts. Lamps gone, ropes cut, the works.", "soldier2", ge, "worried")
	await field.say("Senior Guard", "Treasure hunters, most likely. They can smell old ruins from a mile off.", "soldier", gw, "stern")
	# A shout from the road.
	_wounded_arrive()
	await field.say("???", "Help! Somebody, help us!", "soldier2")
	for c in [gw, ge] + field.party.map(func(w): return w.figure):
		if Face.of(c):
			Face.of(c).show_expression("surprised")
			Face.of(c).look_at_point(Vector3(8.6, 1.2, 20.0))
	# Down the camp, towards the road they're coming up.
	field.camera.hold_shot(Vector3(5.6, 3.3, 5.0), Vector3(8.4, 1.2, 16.5), 1.6)
	while is_instance_valid(wounded) and wounded.position.z > 17.5:
		await get_tree().process_frame
	await field.say("Soldier", "We were jumped on the road! Came out of the brush on both sides, never saw their faces!", "soldier2", helper, "stressed")
	_rush_to_help()
	while is_instance_valid(wounded) and wounded.position.z > 13.6:
		await get_tree().process_frame
	await field.say("Wounded Soldier", "...It's not deep. I'm fine. I'm fine.", "wounded", wounded, "stressed")
	await field.say("Soldier", "Get him a medic! And someone tell the Captain!", "soldier2", helper, "stressed")
	await get_tree().create_timer(1.5).timeout
	# Back to the mine.
	for c in [gw, ge] + field.party.map(func(w): return w.figure):
		if Face.of(c):
			Face.of(c).show_expression("neutral")
	field.frame(group, 1.2)
	_guards_face_party(gw, ge)
	await get_tree().create_timer(1.2).timeout
	await field.say("Guard", "On the road you just came in on...", "soldier2", ge, "worried")
	await field.say("Albert", "Should we... help them?", "albert", field.party[1].figure, "worried")
	await field.say("Merlowe", "Their medics have him. We'd only be in the way, and we have our own orders.", "merlowe", field.party[2].figure)
	await field.say("Senior Guard", "She's right. We'll keep this post. Go on in, and watch yourselves down there.", "soldier", gw, "stern")
	await field.scene_end()
	await _walk_together([[gw, SOLDIER_SPOTS["guard_w"][0]], [ge, SOLDIER_SPOTS["guard_e"][0]]], 2.0)
	gw.rotation.y = SOLDIER_SPOTS["guard_w"][1]
	ge.rotation.y = SOLDIER_SPOTS["guard_e"][1]
	_build_nav()  # people have moved
	_set_lines()
	busy = false
	_to_the_fire()


## Several people walk to their spots at once: returns when all are there.
func _walk_together(walks: Array, speed: float) -> void:
	var left := [walks.size()]
	for w in walks:
		var go := func():
			await _walk_path(w[0], [w[1]], speed)
			left[0] -= 1
		go.call()
	while left[0] > 0:
		await get_tree().process_frame


## The guards turn to face the party (the middle of it).
func _guards_face_party(gw: Combatant, ge: Combatant) -> void:
	var middle := Vector3.ZERO
	for p in field.party_points():
		middle += Vector3(p)
	middle /= maxf(field.party_points().size(), 1)
	for g in [gw, ge]:
		if is_instance_valid(g):
			field.face_toward(g, middle)


## Two soldiers come up the road from outside, one holding the other up.
func _wounded_arrive() -> void:
	helper = Npc.make(self, Npc.soldier_look(44), Vector3(9.3, 0, 24.0), PI)
	helper.name = "Helper"
	wounded = Npc.make(self, Npc.soldier_look(45, {"hat": "none", "wounded": true}), Vector3(8.4, 0, 24.2), PI)
	wounded.name = "Wounded"
	_hurt(wounded)
	for c in [helper, wounded]:
		Actor.fade(c, 1.0, 1.2)
	# A limp: leaning on the helper (on his right), an arm over the helper's
	# shoulders; the helper's arm round his back (Thiago, 29 Nov: the arms
	# bend round each other now).
	Actor._when_ready(wounded, func(): _limping(wounded, true))
	Actor._when_ready(helper, func(): _propping(helper, true))
	_walk_path(helper, [Vector3(8.5, 0, 13.0)], 0.95)
	await _walk_path(wounded, [Vector3(7.7, 0, 13.2)], 0.95)
	if not is_instance_valid(wounded):
		return
	_propping(helper, false)
	_limping(wounded, false)
	Actor.sit(wounded, true, 0.28)  # down on the ground
	wounded.add_to_group("talkable")
	helper.add_to_group("talkable")
	_set_lines()


## Hurt: he doesn't turn round to talk, only his head, and not far (Thiago,
## 5 Dec).
const HURT_TURN := 35.0


func _hurt(c: Combatant) -> void:
	c.set_meta("no_turn", true)
	var face := Face.of(c)
	if face:
		face.max_turn = HURT_TURN
	else:
		c.ready.connect(func(): _hurt(c), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


## The wounded one limping (the helper's on his right as they walk in):
## leaning right onto the helper, his right arm over the helper's
## shoulders, the left hand pressed to his side, favouring the left leg;
## or not.
func _limping(c: Combatant, on: bool) -> void:
	if not (is_instance_valid(c) and c.anim):
		return
	var pose := {"lean": Vector3(6, 0, -8), "Head": Vector3(14, 0, 0), "Chest": Vector3(6, 0, -4),
			"ArmR": Vector3(-35, 0, 70), "ForearmR": Vector3(-45, 0, 0), "ArmL": Vector3(-22, 0, 14), "ForearmL": Vector3(-65, 0, 0),
			"ShinL": Vector3(16, 0, 0), "LegL": Vector3(-6, 0, 0)}
	for key in pose:
		if on:
			c.anim.extra[key] = pose[key]
		else:
			c.anim.extra.erase(key)


## The helper propping him up: his left arm round the wounded one's back
## (who's on his left), the elbow bent round; or not.
func _propping(c: Combatant, on: bool) -> void:
	if not (is_instance_valid(c) and c.anim):
		return
	var pose := {"ArmL": Vector3(-25, 0, -68), "ForearmL": Vector3(-65, 0, 0), "Chest": Vector3(0, 0, -4)}
	for key in pose:
		if on:
			c.anim.extra[key] = pose[key]
		else:
			c.anim.extra.erase(key)


## Everyone not on duty (or busy) runs to the two; two of them go on out
## to see what happened, fading out down the road.
func _rush_to_help() -> void:
	var around := {"fire_2": Vector3(6.6, 0, 12.4), "fire_3": Vector3(7.0, 0, 14.4), "idle_1": Vector3(9.4, 0, 12.2)}
	for key in around:
		var c: Combatant = soldiers.get(key)
		if c:
			var to: Vector3 = around[key]
			_walk_path(c, [to], 3.4)
	for key in ["fire_1", "idle_2"]:
		var c: Combatant = soldiers.get(key)
		if c:
			_go_out(c)


func _go_out(c: Combatant) -> void:
	var out := ROAD_OUT + Vector3(randf_range(-1.0, 1.0), 0, 0)
	await _walk_path(c, [Vector3(8.2 + randf_range(-0.6, 0.6), 0, 17.5), out], 3.4, func():
		if c.position.z > 19.5 and not c.has_meta("fading"):
			c.set_meta("fading", true)
			Actor.fade(c, 0.0, 1.2))
	if is_instance_valid(c):
		c.visible = false
		c.remove_from_group("talkable")
		c.set_meta("gone", true)


## By the fire, after the attack: the wounded on the south log (facing the
## fire), the other on the west one, two tending them.
const FIRE := Vector3(-4.6, 0, 1.6)
const FIRE_SEATS := {
	"wounded": [Vector3(-4.6, 0, 3.15), 0.0],
	"helper": [Vector3(-6.25, 0, 1.6), deg_to_rad(-90)],
	"fire_2": [Vector3(-3.55, 0, 3.45), deg_to_rad(-55)],
	"fire_3": [Vector3(-5.6, 0, 3.7), deg_to_rad(-140)],
}


## The two attacked are helped over to the fire to have their wounds seen
## to, talking it over as they go (small talk); nobody in it can be talked
## to till they're done.
func _to_the_fire() -> void:
	var f2: Combatant = soldiers.get("fire_2")
	var f3: Combatant = soldiers.get("fire_3")
	var group := [wounded, helper, f2, f3]
	for c in group:
		if is_instance_valid(c):
			c.set_meta("chatting", true)
	for c in [wounded, helper]:
		c.set_meta("to_seat", true)  # sitting on the logs (they're solid)
	# The wounded gets up, leaning on the other again, who walks him to his
	# log and helps him sit before taking his own (Thiago, 5 Dec: he used to
	# limp over alone, leaning on nobody).
	Actor.sit(wounded, false)
	_help_to_seat()
	var walks := []
	for pair in [[f2, "fire_2", 0.9], [f3, "fire_3", 1.0]]:
		if is_instance_valid(pair[0]):
			walks.append(pair)
			_walk_path(pair[0], [FIRE_SEATS[pair[1]][0]], pair[2])
	# Each settles once there.
	for pair in walks:
		_settle_at_fire(pair[0], pair[1])
	# They talk it over where you can see them (you may be up by the mine,
	# looking the other way): the talk starts once they're on screen.
	while is_inside_tree() and is_instance_valid(wounded) and not _on_screen(wounded):
		await get_tree().create_timer(0.2).timeout
	if not is_inside_tree():
		return
	await field.chatter([
		[f2, "Easy, easy. Let's get you by the fire.", "worried"],
		[wounded, "I can walk... mostly.", "stressed"],
		[f3, "What happened out there?", "worried"],
		[helper, "They came out of the brush on both sides. Didn't say a word.", "stressed"],
		[f3, "How many?", "worried"],
		[helper, "Six, maybe more. Masks and cloaks. They took nothing.", "worried"],
		[f2, "Then what did they want?", "worried"],
		[helper, "Us, off that road. That's all I know.", "stern"],
		[wounded, "Ow! Careful with that!", "stressed"],
		[f2, "Hold still. You'll live, you big baby.", "happy"],
	], group)
	_build_nav()
	_set_lines()


## The helper at the wounded one's right, propping him up, all the way to
## the south log; he turns him to the fire and lowers him onto it, then
## goes round to the west log and sits.
const HELPER_SIDE := 0.55


func _help_to_seat() -> void:
	if not (is_instance_valid(wounded) and is_instance_valid(helper)):
		return
	_limping(wounded, true)
	_propping(helper, true)
	_walk_path(wounded, [FIRE_SEATS["wounded"][0]], 0.8)
	var seat: Vector3 = FIRE_SEATS["wounded"][0]
	while is_inside_tree() and is_instance_valid(wounded) and is_instance_valid(helper) and wounded.position.distance_to(seat) > 0.1:
		_beside(helper, wounded)
		await get_tree().process_frame
	if not (is_inside_tree() and is_instance_valid(wounded) and is_instance_valid(helper)):
		return
	# Round to face the fire together, then down onto the log.
	var face_fire: float = FIRE_SEATS["wounded"][1]
	var turn := create_tween()
	turn.tween_property(wounded, "rotation:y", wounded.rotation.y + wrapf(face_fire - wounded.rotation.y, -PI, PI), 0.5)
	while turn.is_running():
		_beside(helper, wounded)
		await get_tree().process_frame
	_beside(helper, wounded)
	Actor.crouch(helper)
	await get_tree().create_timer(0.35).timeout
	if not (is_instance_valid(wounded) and is_instance_valid(helper)):
		return
	_limping(wounded, false)
	Actor.sit(wounded, true, 0.32)  # on the log
	await get_tree().create_timer(0.5).timeout
	if not is_instance_valid(helper):
		return
	Actor.crouch(helper, false)
	_propping(helper, false)
	# (Round behind the log, not through the fire.)
	var own: Vector3 = FIRE_SEATS["helper"][0]
	await _walk_path(helper, [Vector3(own.x, 0, seat.z + 0.9), own], 0.9)
	_settle_at_fire(helper, "helper")


## Someone at another's right side, facing the same way (walking with him).
func _beside(c: Combatant, other: Combatant) -> void:
	var y := other.rotation.y
	c.position = other.position + Vector3(cos(y), 0, -sin(y)) * HELPER_SIDE
	c.rotation.y = y


func _settle_at_fire(c: Combatant, key: String) -> void:
	var seat: Vector3 = FIRE_SEATS[key][0]
	while is_instance_valid(c) and c.position.distance_to(seat) > 0.1:
		await get_tree().process_frame
	if not is_instance_valid(c):
		return
	c.rotation.y = FIRE_SEATS[key][1]
	_limping(c, false)
	if key == "wounded" or key == "helper":
		Actor.sit(c, true, 0.32)  # on the log


## After the attack (coming back to the camp): the two by the fire, two
## tending them, two still out.
func _after_attack_positions() -> void:
	if wounded == null:
		helper = Npc.make(self, Npc.soldier_look(44), FIRE_SEATS["helper"][0], FIRE_SEATS["helper"][1])
		wounded = Npc.make(self, Npc.soldier_look(45, {"hat": "none", "wounded": true}), FIRE_SEATS["wounded"][0], FIRE_SEATS["wounded"][1])
		_hurt(wounded)
		Actor.sit(wounded, true, 0.32)
		Actor.sit(helper, true, 0.32)
		for c in [helper, wounded]:
			c.add_to_group("talkable")
	for key in ["fire_2", "fire_3"]:
		if soldiers.has(key):
			(soldiers[key] as Node3D).position = FIRE_SEATS[key][0]
			(soldiers[key] as Node3D).rotation.y = FIRE_SEATS[key][1]
	for key in ["fire_1", "idle_2"]:
		if soldiers.has(key):
			(soldiers[key] as Node3D).visible = false
			(soldiers[key] as Node3D).set_meta("gone", true)
			(soldiers[key] as Node3D).remove_from_group("talkable")
	_set_lines()


# --- What people say when talked to --------------------------------------------

func _set_lines() -> void:
	var attacked := FieldState.flag("mine_briefing")
	var lines := {
		"guard_w": [["Senior Guard", "Go on in. We'll keep the way out clear for you.", "soldier", "neutral"]],
		"guard_e": [["Guard", "If you hear the bell up here, don't come running out. Come out careful.", "soldier2", "worried"]],
		"fire_1": [["Soldier", "First hot meal in three days. Don't tell the quartermaster I said it was good, he'll start rationing it.", "soldier", "happy"]],
		"fire_2": [["Soldier", "They say the ruins hum at night. I say it's the wind in the shafts. Probably.", "soldier2", "worried"]],
		"fire_3": [["Soldier", "The Captain's been in that fuselage all morning... and now he's back in it again. Whatever this is, it's bigger than a few missing diggers.", "soldier", "neutral"]],
		"idle_1": [["Soldier", "The Captain? Fair, but hard. Do your job and he'll have your back.", "soldier", "neutral"]],
		"idle_2": [["Soldier", "Don't wander past the fence. The road's not as quiet as it looks.", "soldier2", "neutral"]],
	}
	if not FieldState.flag("pouch_given"):
		lines["guard_w"] = [["Senior Guard", "The quartermaster's looking for you. By the plane.", "soldier", "neutral"]]
	if attacked:
		lines["fire_2"] = [["Soldier", "He'll live. Lost some blood, that's all. Whoever did this wasn't trying to kill him.", "soldier2", "worried"]]
		lines["fire_3"] = [["Soldier", "Two of ours went out to look. If they're not back by dark, we go after them.", "soldier", "stern"]]
		lines["idle_1"] = [["Soldier", "Whoever it was knew that road. They hit them right where it bends out of sight.", "soldier", "stern"]]
	for key in lines:
		if soldiers.has(key):
			_lines_for(soldiers[key], lines[key])
	# Small talk when you come close (a few each, taking turns).
	var ambient := {
		"guard_w": ["Quiet morning. Too quiet.", "Eyes front...", "Another hour till relief."],
		"guard_e": ["Smells like rain.", "Wonder what they'll dig up next.", "Feet are killing me."],
		"fire_1": ["Pass the bread, would you?", "This stew's mostly water.", "I could sleep for a week."],
		"fire_2": ["Who's on watch tonight?", "Mind the sparks.", "That humming kept me up again."],
		"fire_3": ["The Captain's in a mood.", "Two weeks of this...", "Better than the front, I suppose."],
		"idle_1": ["...so I told him, not my shovel.", "Heard the cook's leaving.", "You still owe me a drink."],
		"idle_2": ["Ha! You didn't.", "Who'd cook, then? You?", "I owe you nothing."],
		"quartermaster": ["Forty crates of rope and not one nail.", "Count's off again...", "Who keeps taking the lamp oil?"],
		"patrol_w": ["Fence is holding.", "Nothing to report.", "Rounds, rounds, rounds."],
		"patrol_e": ["All clear this side.", "Keep it moving.", "Long day."],
	}
	if attacked:
		ambient["fire_2"] = ["Hold still.", "Almost done. Almost.", "Who's got the clean cloth?"]
		ambient["fire_3"] = ["They'd better be back by dark.", "Masks... who wears masks?", "I'll keep the fire up."]
		ambient["idle_1"] = ["Road's closed till we know more.", "Saw the blood on that one...", "Keep your blade close tonight."]
	for key in ambient:
		if soldiers.has(key):
			(soldiers[key] as Node).set_meta("ambient", ambient[key])
	for key in ["patrol_w", "patrol_e"]:
		if soldiers.has(key):
			(soldiers[key] as Node).add_to_group("talkable")
	if soldiers.has("quartermaster"):
		var qm: Combatant = soldiers["quartermaster"]
		qm.set_meta("on_talk", func(f: FieldScene):
			if not FieldState.flag("pouch_given"):
				return
			if FieldState.restock():
				Sfx.play("menu_confirm")
				await f.say("Quartermaster", "There. Topped up. Try not to use it all in one go.", "quartermaster", qm, "happy")
			else:
				await f.say("Quartermaster", "You're still fully stocked. Off you go, and come back in one piece.", "quartermaster", qm))
	if wounded:
		_lines_for(wounded, [["Wounded Soldier", "Just a scratch. A big scratch. Go on, don't stand there staring.", "wounded", "neutral"]])
		wounded.set_meta("ambient", ["It's fine. It's fine.", "Ow.", "Could use a drink."])
	if helper:
		_lines_for(helper, [["Soldier", "Six of them, maybe more. Masks, cloaks... they took nothing. They just wanted us off the road.", "soldier2", "worried"]])
		helper.set_meta("ambient", ["Six of them...", "We should've seen them coming.", "Never saw their faces."])


func _lines_for(c: Combatant, lines: Array) -> void:
	c.set_meta("on_talk", func(f: FieldScene):
		for l in lines:
			await f.say(l[0], l[1], l[2], c, l[3]))


# --- Helpers ------------------------------------------------------------------

## Albert or Merlowe, when Wyr heads off out of the camp (FieldScene asks):
## [speaker, line, voice].
func wrong_way_line(i: int) -> Array:
	var lines := [
		["Albert", "Wyr? The mine's the other way.", "albert"],
		["Merlowe", "Our orders are in the mine, not out there.", "merlowe"],
		["Albert", "I don't think the Captain meant *that* way.", "albert"],
		["Merlowe", "Lost already? Follow the rails north.", "merlowe"],
		["Albert", "Er... are we going somewhere?", "albert"],
		["Merlowe", "Wyr. The mine. It's behind us.", "merlowe"],
	]
	return lines[i % lines.size()]


## The walking grid from the camp's solids and everyone standing about (not
## the patrols: they're walking themselves).
func _build_nav() -> void:
	if not is_inside_tree():
		return
	var people: Array = []
	for key in soldiers:
		var c: Combatant = soldiers[key]
		if is_instance_valid(c) and c.visible and not key.begins_with("patrol"):
			people.append(c.global_position)
	nav = FieldNav.build(get_parent() if get_parent() is Node3D else self, NAV_AREA, people)


## Solid things that had no collision yet: the fences, the logs by the
## fire, the banner's pole, the mine's frame, the sign (the party bumps into
## them; people walk round them).
func _more_solids() -> void:
	# The fences are the camp's edge ("bounds": the party's told off for
	# pushing at them).
	for side in [-1.0, 1.0]:
		_solid(Vector3(0.3, 1.2, 29.0), Vector3(side * 18.6, 0.6, 2.5)).add_to_group("bounds")
	_solid(Vector3(23.0, 1.2, 0.3), Vector3(-6.0, 0.6, 18.6)).add_to_group("bounds")
	_solid(Vector3(7.6, 1.2, 0.3), Vector3(15.3, 0.6, 18.6)).add_to_group("bounds")
	var fire := Vector3(-4.6, 0, 1.6)
	_solid(Vector3(1.6, 0.6, 0.4), fire + Vector3(0, 0.3, 1.6), 8)
	_solid(Vector3(1.6, 0.6, 0.4), fire + Vector3(-1.7, 0.3, 0), 80)
	_solid(Vector3(0.3, 2.0, 0.3), Vector3(-2.0, 1.0, 5.5))
	for side in [-1.0, 1.0]:
		# The mouth's posts and its flared plank wings.
		_solid(Vector3(0.45, 2.0, 0.45), Vector3(side * 2.05, 1.0, -15.05))
		_solid(Vector3(0.25, 2.0, 1.1), Vector3(side * 2.2, 1.0, -14.6), side * -24.0)
	_solid(Vector3(0.3, 2.0, 0.3), Vector3(3.4, 1.0, -14.2))

## Walks someone through points at a speed (an optional check each frame),
## going round anything in the way (the walking grid).
func _walk_path(c: Combatant, points: Array, speed: float, each_frame := Callable()) -> void:
	var legs: Array = []
	var from := c.position if is_instance_valid(c) else Vector3.ZERO
	for p in points:
		var target: Vector3 = p
		if nav:
			var corners := nav.route(from, target)
			legs.append_array(corners)
			if Vector3(corners.back()).distance_to(target) > 0.05 and Vector3(corners.back()).distance_to(target) < 1.2:
				legs.append(target)  # their own spot (where they stood)
		else:
			legs.append(target)
		from = target
	for p in legs:
		if not is_instance_valid(c) or not is_inside_tree():
			return
		var to: Vector3 = p
		var t := Actor.walk(c, to, maxf(c.position.distance_to(to) / speed, 0.05))
		while t.is_valid() and t.is_running():
			if not is_inside_tree():
				return  # (the camp's gone: the title screen, another room)
			if each_frame.is_valid():
				each_frame.call()
			await get_tree().process_frame


## Whether someone's in the field camera's view.
func _on_screen(c: Node3D) -> bool:
	if field == null or field.camera == null:
		return false
	var p := c.global_position + Vector3(0, 1.4, 0)
	if field.camera.is_position_behind(p):
		return false
	var s := field.camera.unproject_position(p)
	var vp := field.get_viewport().get_visible_rect().size
	return s.x > 0 and s.x < vp.x and s.y > 0 and s.y < vp.y


## A camera spot for two people talking: off to the side of the line
## between them, a little above, far enough to frame both.
func _two_shot(a: Vector3, b: Vector3) -> Vector3:
	var mid := (a + b) / 2.0
	var across := (b - a)
	across.y = 0.0
	var side := Vector3(-across.z, 0, across.x).normalized()
	if side.z < 0.0:
		side = -side  # from the camp's side (the south), like the field camera
	return mid + side * maxf(across.length() * 1.1, 4.5) + Vector3(0, 2.6, 0)


# --- The Prologue's end (Thiago, 23 Nov) ----------------------------------------
## Back at the camp, at night: the fire, Albert and Merlowe sitting by it, the
## treasure hunters too if Wyr sent them here (under a guard's eye; Tamsin
## awake, bandaged). The Captain comes out of the plane and has a word with
## Wyr. Aurora, quietly. Then "End of the Prologue" and back to the title.
## Lines by Claude (Thiago to review).
const NIGHT_SKY := Color(0.03, 0.04, 0.08)
const WYR_AT := Vector3(-3.0, 0, -0.9)
## (Tests) Skip the end card's wait.
static var quick_end := false


var fire_sound: AudioStreamPlayer = null


func _night() -> void:
	if field == null:
		return
	# No music: the fire and the wind (Thiago, 23 Nov).
	FieldScene.music_hold = "none"
	Sfx.stop_music()
	fire_sound = AudioStreamPlayer.new()
	fire_sound.stream = Ambience.campfire_loop()
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	fire_sound.volume_db = -10.0 + linear_to_db(maxf(percent, 0.01) / 100.0)
	add_child(fire_sound)
	fire_sound.play()
	field._env.background_color = NIGHT_SKY
	field._env.ambient_light_color = Color(0.35, 0.42, 0.6)
	field._env.ambient_light_energy = 0.22
	field._sun.light_energy = 0.12
	field._sun.light_color = Color(0.6, 0.7, 1.0)
	for key in ["idle_1", "quartermaster"]:
		if soldiers.has(key):
			(soldiers[key] as Node3D).visible = false
	# A lantern by the plane's door.
	Props.light(self, BARRACKS_DOOR + Vector3(-0.6, 1.8, 0), Color(1.0, 0.75, 0.45), 1.0, 5.0)


func _night_ending() -> void:
	var f := field
	if f == null or not is_inside_tree():
		return
	_night()
	var was_in := f.in_scene
	if not was_in:
		await f.scene_begin()
	f.place_party(WYR_AT, deg_to_rad(-160))
	var wyr := f.leader.figure
	Actor.sheathe(wyr)
	var albert := Npc.make(self, Cast.ALBERT, Vector3(-5.3, 0, 0.15), PI)
	var merlowe := Npc.make(self, Cast.MERLOWE, Vector3(-4.1, 0, 0.05), PI)
	Actor.sit(albert, true, 0.32)
	Actor.sit(merlowe, true, 0.32)
	var hunters := FieldState.flag("hunters_to_camp")
	var gritt: Combatant = null
	var vessa: Combatant = null
	var tamsin: Combatant = null
	if hunters:
		gritt = Actor.make(self, Mine2Decor.GRITT_SCENE, Vector3(-2.3, 0, 0.7), PI / 2.0)
		vessa = Actor.make(self, Mine2Decor.VESSA_SCENE, Vector3(-2.2, 0, 2.5), PI / 2.0)
		tamsin = Npc.make(self, {"species": "mole", "outfit": "overalls", "hat": "goggles", "height": 0.85, "bandage": true,
				"build": "stout", "cloth": Color(0.42, 0.36, 0.28), "cloth2": Color(0.3, 0.32, 0.3)}, Vector3(-2.0, 0, 1.6), PI / 2.0)
		Actor.sit(tamsin, true, 0.32)
		Actor.sheathe(gritt)
		Actor.sheathe(vessa)
		var guard := Npc.make(self, Npc.soldier_look(33, {"hat": "helmet", "tool": "spear"}), Vector3(-0.9, 0, 1.6), PI / 2.0)
		guard.name = "HuntersGuard"
	f.camera.hold_shot(Vector3(-2.4, 3.2, -5.6), Vector3(-3.9, 0.8, 1.0), 0.0)
	await f._fade_to(0.0)
	await get_tree().create_timer(0.8).timeout
	await f.say("Merlowe", "Sit down, Wyr. You're swaying.", "merlowe", merlowe)
	if hunters:
		await f.say("Gritt", "Well, look who crawled back out. Told you that place was trouble.", "gritt", gritt)
		await f.say("Vessa", "Glad you made it.", "vessa", vessa)
		await f.say("Tamsin", "You're the one who sent us here? ...Thank you. Their medic says I'll be fine.", "tamsin", tamsin)
	# The Captain, from the plane.
	var captain_npc := Npc.make(self, Cast.CAPTAIN, BARRACKS_DOOR, PI / 2.0)
	captain_npc.visible = false  # (in the dark, until the door opens)
	_come_out(captain_npc)
	await get_tree().create_timer(0.5).timeout
	f.face_toward(wyr, captain_npc.global_position)
	await Actor.walk(captain_npc, WYR_AT + Vector3(1.6, 0, -0.6), 4.0).finished
	f.face_toward(captain_npc, wyr.global_position)
	f.face_toward(wyr, captain_npc.global_position)
	f.frame([wyr.global_position, captain_npc.global_position], 0.8, Vector3(0.2, 0, 1))
	await f.say("Captain", "Soldier.", "captain", captain_npc, "stern")
	await f.say("Wyr", "Captain.", "wyr", wyr)
	await f.say("Captain", "Those two told me what you did down there. You got them out, and you came back. Excellent work.", "captain", captain_npc)
	await f.say("Captain", "They also told me about a voice in your head.", "captain", captain_npc, "stern")
	await f.say("Wyr", "...It's the truth, sir.", "wyr", wyr)
	await f.say("Captain", "I didn't say it wasn't. Whatever's under that mine isn't finished with us. And we aren't finished with it.", "captain", captain_npc)
	await f.say("Captain", "Rest. Tomorrow you'll tell me everything again, from the start. Slowly.", "captain", captain_npc)
	await Actor.walk(captain_npc, BARRACKS_DOOR + Vector3(0, 0, 0.4), 4.0).finished
	await _go_in(captain_npc, 1.2)
	f.camera.hold_shot(Vector3(-1.4, 2.0, 2.6), Vector3(-3.4, 1.1, -0.2), 1.5)
	f.face_toward(wyr, Vector3(-4.6, 0, 1.6))
	await get_tree().create_timer(1.6).timeout
	# (Thiago, 8 Dec) Wyr turns in: the soldiers' tent nearest the fire.
	# (Aurora's "Rest, Wyr. Tomorrow awaits us." dropped: she has the
	# tent's last word now.) Inside, Wyr asks her about the Mysterious
	# Door; then the morning (the debriefing).
	f.camera.hold_shot(Vector3(-2.2, 3.4, 11.2), Vector3(-6.4, 0.8, 5.2), 1.4)
	await f.walk_party_to(Debriefing.TENT_DOOR, Debriefing.TENT_DOOR + Vector3(0, 0, 2.0), 1.5)
	await get_tree().create_timer(0.3).timeout
	await f._fade_to(1.0)
	f.talk_ui.clear()
	if fire_sound:
		fire_sound.volume_db -= 9.0  # (through the canvas)
	await Debriefing.in_the_tent(self, f)
	if fire_sound:
		fire_sound.stop()
	FieldState.set_flag("prologue_morning")
	await get_tree().create_timer(0.1 if quick_end else 1.2).timeout
	f._load_room(FieldScene.OUTSKIRTS, "from_mine")  # (the morning: this decor goes with the room)


## "End of the Prologue", then the title screen.
static func end_card(f: FieldScene) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	f.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(box)
	var title := Label.new()
	title.name = "EndTitle"
	title.text = "End of the Prologue"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.9, 0.88, 0.82))
	box.add_child(title)
	var thanks := Label.new()
	thanks.text = "Thank you for playing."
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thanks.add_theme_font_size_override("font_size", 22)
	thanks.add_theme_color_override("font_color", Color(0.6, 0.62, 0.66))
	box.add_child(thanks)
	box.modulate.a = 0.0
	Sfx.stop_music()
	FieldScene.music_hold = ""
	var t := box.create_tween()
	t.tween_property(box, "modulate:a", 1.0, 2.0)
	await t.finished
	await f.get_tree().create_timer(0.2 if quick_end else 4.0).timeout
	var out := box.create_tween()
	out.tween_property(box, "modulate:a", 0.0, 1.5)
	await out.finished
	f.get_tree().change_scene_to_file("res://scenes/ui/title_menu.tscn")


# --- Post-Prologue: Abandoned Coal Mines Camp ---------------------------------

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


func _examine_at(at: Vector3, verb: String, action: Callable) -> Node3D:
	var n := Props.node(self, at)
	n.add_to_group("talkable")
	n.set_meta("examine", verb)
	n.set_meta("on_talk", action)
	return n


## Flattened tent footprints, leftover wooden stakes, rolled tarp, and bare flagpole.
func _abandoned_tents(rng: RandomNumberGenerator) -> void:
	var dirt := Color(0.32, 0.27, 0.21)
	var stake_col := Color(0.32, 0.23, 0.15)
	for pad: Array in [
		[Vector3(-11.0, 0.0, -2.5), 90.0],
		[Vector3(-11.5, 0.0, 3.5), 90.0],
		[Vector3(-7.0, 0.0, 7.5), 0.0],
	]:
		var p := Props.node(self, pad[0], pad[1])
		Props.tbox(p, Vector3(2.8, 0.018, 3.6), Vector3(0, 0.008, 0), dirt, "dirt")
		for sx: float in [-1.55, 1.55]:
			for sz: float in [-1.55, 1.55]:
				Props.box(p, Vector3(0.07, 0.28, 0.07), Vector3(sx, 0.12, sz), stake_col,
						Vector3(rng.randf_range(-10, 10), 0, sx * -12.0))
	# One rolled-up canvas tarp left behind by the old officers' tent footprint.
	Props.tcyl(self, 0.24, 0.24, 1.8, Vector3(-10.8, 0.24, 4.3), Color(0.50, 0.44, 0.36), "cloth", Vector3(90, 24, 0), 8, true)
	# Bare flagpole — the Kingdom's blue banner was taken down when the company left.
	Props.box(self, Vector3(0.1, 4.0, 0.1), Vector3(-2.0, 2.0, 5.5), Color(0.3, 0.3, 0.32))


## The campfire ring, charred logs, tripod (pot gone), and sitting logs — cold and dead.
func _cold_campfire() -> void:
	var at := Vector3(-4.6, 0, 1.6)
	for i in 8:
		var a := TAU * i / 8.0
		Props.box(self, Vector3(0.3, 0.2, 0.25), at + Vector3(cos(a) * 0.65, 0.1, sin(a) * 0.65),
				Props.CONCRETE_DARK, Vector3(0, rad_to_deg(-a), 0))
	for i in 3:
		Props.box(self, Vector3(0.11, 0.11, 0.78), at + Vector3(0, 0.09, 0), Color(0.14, 0.13, 0.12), Vector3(0, i * 60.0, 8))
	Props.cyl(self, 0.60, 0.64, 0.05, at + Vector3(0, 0.025, 0), Color(0.22, 0.21, 0.20), Vector3.ZERO, 8)
	for k in 3:
		var ang := TAU * float(k) / 3.0 + 0.3
		Props.box(self, Vector3(0.05, 1.45, 0.05), at + Vector3(cos(ang) * 0.35, 0.68, sin(ang) * 0.35),
				Props.STEEL_DARK, Vector3(sin(ang) * 24.0, 0, -cos(ang) * 24.0))
	Props.box(self, Vector3(1.6, 0.3, 0.35), at + Vector3(0, 0.15, 1.6), Color(0.34, 0.24, 0.15), Vector3(0, 8, 0))
	Props.box(self, Vector3(1.6, 0.3, 0.35), at + Vector3(-1.7, 0.15, 0), Color(0.34, 0.24, 0.15), Vector3(0, 80, 0))
	_solid(Vector3(1.6, 0.8, 1.6), at + Vector3(0, 0.4, 0))


## Stripped supply dump: an empty crate, tipped barrel, bare trestle table, and a forgotten supply chest.
func _abandoned_supplies() -> void:
	var at := Vector3(3.2, 0, -7.0)
	var wood := Color(0.42, 0.32, 0.20)
	Props.tbox(self, Vector3(0.8, 0.8, 0.8), at + Vector3(0.1, 0.4, 0.2), wood, "wood", Vector3(0, 18, 0), false, true)
	Props.tcyl(self, 0.32, 0.32, 0.9, at + Vector3(-1.1, 0.32, 0.3), Color(0.38, 0.28, 0.19), "wood", Vector3(90, 32, 0), 8, true)
	# Bare trestle table (all packs packed out).
	Props.box(self, Vector3(2.0, 0.08, 0.8), at + Vector3(0.9, 0.85, 2.0), wood)
	for x in [-0.8, 0.8]:
		Props.box(self, Vector3(0.08, 0.85, 0.7), at + Vector3(0.9 + x, 0.42, 2.0), wood.darkened(0.2))
	_solid(Vector3(1.8, 1.0, 1.2), at + Vector3(-0.3, 0.5, 0.2))
	_solid(Vector3(2.0, 1.0, 0.8), at + Vector3(0.9, 0.5, 2.0))

	# Left-behind Kingdom supply chest tucked behind the empty barracks plane (100 Marks + 1 Potion).
	var chest_at := Vector3(11.4, 0.0, -7.6)
	var opened := FieldState.flag("chest_fields_outskirts_cache")
	var chest := Props.node(self, chest_at, 180.0)
	chest.name = "AbandonedSupplyChest"
	Props.tbox(chest, Vector3(0.95, 0.52, 0.62), Vector3(0, 0.26, 0), Color(0.42, 0.30, 0.17), "wood")
	var lid := Props.node(chest, Vector3(0, 0.52, -0.31))
	Props.tbox(lid, Vector3(0.98, 0.14, 0.64), Vector3(0, 0.07, 0.31), Color(0.48, 0.35, 0.20), "wood")
	Props.box(lid, Vector3(0.18, 0.16, 0.06), Vector3(0, 0.04, 0.63), Npc.GOLD)
	if opened:
		lid.rotation_degrees.x = -85.0
	_solid(Vector3(1.05, 0.8, 0.75), chest_at + Vector3(0, 0.4, 0))
	if not opened:
		var open_node := Props.node(self, chest_at + Vector3(0, 0, -0.75))
		open_node.add_to_group("talkable")
		open_node.set_meta("examine", "Open")
		open_node.set_meta("on_talk", func(f: FieldScene):
			if FieldState.flag("chest_fields_outskirts_cache"):
				return
			FieldState.set_flag("chest_fields_outskirts_cache")
			var tw := lid.create_tween()
			tw.tween_property(lid, "rotation_degrees:x", -85.0, 0.25)
			await tw.finished
			FieldState.marks += 100
			var res := FieldState.add_pouch_item("Potion", 1)
			await f.announce("Found *100 Marks* and %s." % FieldState.describe_pouch_gain("Potion", 1, res))
			open_node.remove_from_group("talkable"))


## Heavy crossed quarantine timbers + Royal Guard notice sealing the mine mouth.
func _sealed_mine_mouth() -> void:
	var wood := Color(0.40, 0.29, 0.18)
	Props.tbox(self, Vector3(3.8, 0.34, 0.18), Vector3(0.0, 1.55, -14.75), wood, "wood", Vector3(0, 0, 14))
	Props.tbox(self, Vector3(3.8, 0.34, 0.18), Vector3(0.0, 1.45, -14.55), wood.darkened(0.08), "wood", Vector3(0, 0, -14))
	Props.tbox(self, Vector3(3.6, 0.30, 0.16), Vector3(0.0, 0.65, -14.65), wood.darkened(0.12), "wood")
	# Painted Kingdom seal notice nailed to the crossing planks.
	Props.box(self, Vector3(0.75, 0.52, 0.05), Vector3(0.0, 1.50, -14.42), Color(0.82, 0.78, 0.68))
	Props.box(self, Vector3(0.24, 0.24, 0.06), Vector3(0.0, 1.52, -14.41), Npc.KINGDOM_RED, Vector3(0, 0, 45))
	_solid(Vector3(3.8, 2.8, 1.0), Vector3(0.0, 1.4, -14.8))
	_examine_at(Vector3(0.0, 0.0, -13.6), "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Boarded up tight—Royal Guard quarantine seal. Nobody's going back down into the mines.", "wyr"],
			["Aurora", "After what woke up in the Compound, I can't say I blame them. Whatever's still humming is further east anyway.", "aurora"],
		]))


## Ambient inspectables for the cold firepit and the empty fuselage barracks.
func _abandoned_landmarks() -> void:
	_examine_at(Vector3(-4.6, 0.0, 0.3), "Look", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Cold ash. Feels like weeks ago we were sitting round this fire with Albert and Merlowe.", "wyr"],
			["Aurora", "You'd just climbed out of the dark. You've come a long way since that night, Wyr.", "aurora"],
		]))
	_examine_at(BARRACKS_DOOR + Vector3(0.0, 0.0, 0.4), "Look", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Too heavy to haul back to Geldast, so the Captain left the hull behind. Completely stripped out inside.", "wyr"],
			["Aurora", "Good. I never liked how closely the Captain watched us in there.", "aurora"],
		]))


## Reclaimed by the wilds: a prowling Brush Stalker and a drifting Relay Drone.
func _spawn_abandoned_enemies() -> void:
	var holder := get_parent().get_node_or_null("Enemies")
	if holder == null:
		return
	var stalker := FieldEnemy.new()
	stalker.name = "CampStalker"
	stalker.position = Vector3(-7.2, 0.0, -4.5)
	stalker.fighter_scene = load("res://scenes/characters/brush_stalker.tscn")
	stalker.sight_range = 6.5
	stalker.sight_angle = 70.0
	stalker.patrol_loop = false
	stalker.pause_at_points = 1.6
	var sp := Node3D.new()
	sp.name = "Patrol"
	stalker.add_child(sp)
	for idx_p in [Vector3(0, 0, 0), Vector3(1.5, 0, 8.5)]:
		var m := Marker3D.new()
		m.position = idx_p
		sp.add_child(m)
	holder.add_child(stalker)

	var drone := FieldEnemy.new()
	drone.name = "MineGateDrone"
	drone.position = Vector3(-3.0, 0.0, -10.2)
	drone.fighter_scene = load("res://scenes/characters/stray_relay_drone.tscn")
	drone.sight_range = 6.2
	drone.sight_angle = 70.0
	drone.patrol_loop = false
	drone.pause_at_points = 1.8
	var dp := Node3D.new()
	dp.name = "Patrol"
	drone.add_child(dp)
	for idx_p in [Vector3(0, 0, 0), Vector3(6.8, 0, 1.5)]:
		var m := Marker3D.new()
		m.position = idx_p
		dp.add_child(m)
	holder.add_child(drone)


func _abandoned_return_intro(f: FieldScene) -> void:
	# Wide shot from the south road looking across the packed-up camp clearing.
	f.camera.hold_shot(Vector3(12.2, 5.2, 19.5), Vector3(-2.5, 1.0, 1.5), 1.8)
	await f.say("Wyr", "The old mining camp... the whole company packed up and cleared out.", "wyr", f.leader.figure)
	# Pan across the cold campfire and bare tent footprints toward the boarded-up mine mouth.
	f.camera.hold_shot(Vector3(-8.5, 4.8, 7.5), Vector3(0.0, 1.5, -14.5), 2.4)
	await f.say("Aurora", "They sealed the mine entrance behind them. Only the weeds and scavengers left now.", "aurora", null)
	await f.say("Wyr", "Let's take a quick look around—see if the quartermaster left anything useful behind.", "wyr", f.leader.figure)
