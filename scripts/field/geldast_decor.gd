class_name GeldastDecor
extends Node3D
## Geldast Castle Town (Thiago, 9 Dec; the design is claude/geldast-design.md
## in the project): a town built from the Ancients' leftovers, repurposed.
## The main street runs north (the Castle road) to south (the gate to the
## Southern Fields, where the transport stops); the cross street west (the
## Harbor, closed: Warden Osk) to east (the Royal Guard Base). A plaza where
## they meet, with the crane and its platform, and a well in an old tyre.
##
## The shops (built in old things): Hedda's weapons in a city bus, Tobin's
## armour in two stacked shipping containers, Mirelle's charms in a car with
## its boot open, Pell's inn, The Sleeping Engine, in a row of train
## carriages. Houses in a plane's halves and in containers; the town wall of
## car hulls and sheet metal. Beyond the north wall the Castle: the top of a
## half-buried Ancient tower, banners over its broken glass.
##
## First part (9 Dec): the town, its people at their shops, the gates.
## The Castle (the audience), the Guard Base, the Fields: next parts. The
## gates not open yet say so.

const HALF := 30.0
## The transport's stop, inside the south gate (where the arrival leaves
## Wyr), and the gates.
const STOP := Vector3(4.6, 0, 20.0)
const GATE_N := Vector3(0, 0, -HALF + 1.0)
const GATE_S := Vector3(0, 0, HALF - 1.0)
const GATE_E := Vector3(HALF - 1.0, 0, 0)
const GATE_W := Vector3(-HALF + 1.0, 0, 0)
const PLAZA := Vector3.ZERO
## Where each shop's keeper stands, facing the street (yaw 90: towards -X).
const HEDDA_AT := [Vector3(5.4, 0, -10.0), 90.0]
const TOBIN_AT := [Vector3(-5.9, 0, -10.0), -90.0]
const MIRELLE_AT := [Vector3(5.45, 0, 6.2), 90.0]
const PELL_AT := [Vector3(-6.0, 0, 9.4), -90.0]
const OSK_AT := [Vector3(-24.6, 0, 0.0), -90.0]

const EARTH := Color(0.4, 0.35, 0.28)
const SHEET := Color(0.44, 0.45, 0.44)
const BUS_YELLOW := Color(0.5, 0.45, 0.31)
const CONTAINER_RED := Color(0.48, 0.28, 0.22)
const CONTAINER_BLUE := Color(0.27, 0.35, 0.44)
const CONTAINER_GREEN := Color(0.3, 0.38, 0.3)
const TRAIN := Color(0.34, 0.4, 0.36)
const WOOD := Color(0.42, 0.31, 0.19)
const TOWER := Color(0.4, 0.42, 0.44)

var field: FieldScene = null
var nav: FieldNav
var people := {}
var bus: Node3D
var busy := false
var _transport_stop: Dictionary = {}


func _ready() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).music = "geldast_town"
	var rng := RandomNumberGenerator.new()
	rng.seed = 9120
	_ground(rng)
	_town_wall(rng)
	_gates()
	_plaza(rng)
	_weapon_bus()
	_armour_containers()
	_charm_car(rng)
	_inn()
	_houses(rng)
	_castle_beyond()
	_gate_bars()
	_people()
	if FieldState.flag(TransportService.FLAG) and FieldState.flag("geldast_arrival"):
		_transport_stop = TransportService.spawn_stop(self, {
			"town_id": "geldast",
			"bus_pos": STOP,
			"bus_yaw_deg": 0.0,
			"driver_pos": STOP + Vector3(-2.2, 0.0, -0.4),
			"driver_yaw_deg": 90.0,
			"disembark_spot": Vector3(1.6, 0.0, 20.0),
			"disembark_yaw_deg": 0.0,
			"arrive_from": Vector3(0.0, 0.0, GATE_S.z + 10.0),
			"arrive_mid": Vector3(0.0, 0.0, GATE_S.z - 2.4),
			"arrive_yaw_deg": 0.0,
			"depart_mid": Vector3(0.0, 0.0, 23.2),
			"depart_mid_yaw": 150.0,
			"depart_end": Vector3(0.0, 0.0, GATE_S.z + 11.0),
			"depart_yaw_deg": 180.0,
			"cam_board_pos": Vector3(-1.8, 2.7, 16.4),
			"cam_board_look": Vector3(4.0, 1.2, 20.0),
			"cam_exit_pos": Vector3(-4.2, 4.0, 16.5),
			"cam_exit_look": Vector3(1.2, 1.2, 26.5),
			"cam_arrive_pos": Vector3(-4.5, 4.2, 14.5),
			"cam_arrive_look": Vector3(2.2, 1.2, 22.8),
		})
	_build_nav.call_deferred()


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


# --- The ground, the streets, the wall ------------------------------------------

func _ground(rng: RandomNumberGenerator) -> void:
	# Wide green grass horizon skirt outside Geldast's walls so the town sits in
	# the Southern Geldast Fields instead of floating over a dirt void.
	var skirt := Props.tbox(self, Vector3(260.0, 0.2, 260.0), Vector3(0, -0.18, 0), Color(0.30, 0.38, 0.24), "grass")
	skirt.name = "HorizonSkirt"
	# Packed earth inside the town walls (matching the 60x60 perimeter).
	Props.box(self, Vector3(HALF * 2.0 + 0.6, 0.4, HALF * 2.0 + 0.6), Vector3(0, -0.21, 0), EARTH)
	# Cracked asphalt highway & verge cues continuing south out of the South Gate
	# into Southern Geldast Fields (matches fields_causeway's north approach).
	Props.road(self, Vector3(0, 0.0, 80.0), 50.0, 6.2, rng, 0.15, true)
	Props.grass(self, Vector3(-12.0, 0, 42.0), Vector2(14.0, 20.0), 28, rng)
	Props.grass(self, Vector3(12.0, 0, 42.0), Vector2(14.0, 20.0), 28, rng)
	for vz: float in [36.5, 44.0]:
		Props.tbox(self, Vector3(0.65, 0.85, 5.2), Vector3(-4.2, 0.425, vz), Props.CONCRETE, "concrete", Vector3.ZERO, true)
	# The streets: one worn surface each, a few cracks and patches on it.
	var paving := Props.ASPHALT.lerp(EARTH, 0.25)
	Props.box(self, Vector3(6.0, 0.06, HALF * 2.0), Vector3(0, 0.02, 0), paving)
	Props.box(self, Vector3(HALF * 2.0, 0.06, 5.0), Vector3(0, 0.03, 0), paving)
	var patch_idx := 0
	for i in 24:
		var along := rng.randf_range(-HALF + 2, HALF - 2)
		var across := rng.randf_range(-2.0, 2.0)
		var at := Vector3(across, 0.0, along) if i % 2 == 0 else Vector3(along, 0.0, across)
		if at.length() < 9.2:
			continue
		var thick := 0.02
		# Step each patch cleanly above the street slab (top at y=0.05..0.06) and stagger each patch by +0.6mm so patches never Z-fight.
		at.y = 0.05 + thick * 0.5 + patch_idx * 0.0006
		patch_idx += 1
		Props.box(self, Vector3(rng.randf_range(0.6, 1.6), thick, rng.randf_range(0.5, 1.4)), at,
				paving.darkened(0.12) if rng.randf() < 0.6 else paving.lightened(0.08), Vector3(0, rng.randf_range(0, 90), 0))
	Props.cyl(self, 8.5, 8.5, 0.1, Vector3(0, 0.045, 0), Props.CONCRETE.darkened(0.1), Vector3.ZERO, 12)
	for i in 30:
		var p := Vector3(rng.randf_range(-HALF + 3, HALF - 3), 0, rng.randf_range(-HALF + 3, HALF - 3))
		if absf(p.x) < 4.0 or absf(p.z) < 4.0 or p.length() < 9.0:
			continue
		Props.grass(self, p, Vector2(1.6, 1.6), 4, rng)


## The town's wall: car hulls on end and sheet metal, round all four sides,
## with a gap for each gate.
func _town_wall(rng: RandomNumberGenerator) -> void:
	for side in 4:
		var yaw := side * 90.0
		var w := Props.node(self, Vector3.ZERO, yaw)
		var x := -HALF
		while x < HALF:
			var piece := rng.randf_range(2.0, 3.4)
			var mid := x + piece / 2.0
			if absf(mid) > 3.4:
				var h := rng.randf_range(3.0, 4.2)
				var col := SHEET.lerp(Props.RUST, rng.randf() * 0.6).darkened(rng.randf() * 0.15)
				Props.tbox(w, Vector3(piece, h, 0.3), Vector3(mid, h / 2.0, -HALF), col, "corrugated", Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-2, 2)), true)
				if rng.randf() < 0.3:
					# A car on end, bonnet up, as part of the wall.
					var c_col := Props.RUST.lerp(Props.OLIVE, rng.randf())
					Props.tbox(w, Vector3(1.7, 3.6, 0.6), Vector3(mid, 1.8, -HALF + 0.5), c_col, "rust", Vector3.ZERO, true)
					Props.box(w, Vector3(1.3, 0.65, 0.12), Vector3(mid, 2.35, -HALF + 0.82), Props.WINDOW)
			x += piece
		# Posts every so often.
		for k in 9:
			var px := -HALF + 3.5 + k * 6.6
			if absf(px) > 3.4:
				Props.box(w, Vector3(0.25, 4.6, 0.25), Vector3(px, 2.3, -HALF + 0.25), Props.STEEL_DARK)
	# The wall's collision (the party's told off for pushing at it).
	for s in [-1.0, 1.0]:
		for half in [-1.0, 1.0]:
			_solid(Vector3(HALF - 3.4, 4.0, 1.0), Vector3(half * (HALF + 3.4) / 2.0, 2.0, s * HALF)).add_to_group("bounds")
			_solid(Vector3(1.0, 4.0, HALF - 3.4), Vector3(s * HALF, 2.0, half * (HALF + 3.4) / 2.0)).add_to_group("bounds")


## The four gates: an arch of scaffold and sheet over each gap. North and
## east have the Kingdom's banners; west is barricaded (the Harbor); south
## opens on the road.
func _gates() -> void:
	for g in [[GATE_N, 0.0], [GATE_S, 180.0], [GATE_E, -90.0], [GATE_W, 90.0]]:
		var at: Vector3 = g[0]
		var gate := Props.node(self, at, g[1])
		for sx in [-3.3, 3.3]:
			Props.box(gate, Vector3(0.5, 5.4, 0.5), Vector3(sx, 2.7, 0), Props.STEEL_DARK)
		Props.box(gate, Vector3(7.2, 0.6, 0.6), Vector3(0, 5.3, 0), Props.STEEL_DARK)
		Props.box(gate, Vector3(6.4, 0.9, 0.12), Vector3(0, 4.6, 0.1), SHEET.darkened(0.1))
		if g[1] == 0.0 or g[1] == -90.0:
			for sx in [-2.4, 2.4]:
				Props.box(gate, Vector3(0.9, 2.4, 0.04), Vector3(sx, 3.6, 0.3), Npc.KINGDOM_BLUE.darkened(0.35))
				Props.box(gate, Vector3(0.3, 0.3, 0.05), Vector3(sx, 3.8, 0.33), Npc.GOLD)
	# The Harbor's barricade: crates and a pole across, by order of the Guard.
	var w := GATE_W + Vector3(1.2, 0, 0)
	for k in 4:
		Props.box(self, Vector3(0.9, 0.9, 1.1), w + Vector3(0, 0.45, -2.4 + k * 1.6), WOOD.darkened(0.1 * (k % 2)), Vector3(0, k * 9, 0))
	Props.box(self, Vector3(0.18, 0.18, 6.4), w + Vector3(-0.2, 1.2, 0), Color(0.6, 0.55, 0.42))
	for z in [-1.6, 1.6]:
		Props.box(self, Vector3(0.1, 0.1, 1.0), w + Vector3(-0.2, 1.21, z), Color(0.55, 0.2, 0.18))
	_solid(Vector3(1.4, 2.0, 7.0), w + Vector3(0, 1.0, 0))


# --- The plaza --------------------------------------------------------------------

func _plaza(rng: RandomNumberGenerator) -> void:
	# The well: a huge old tyre laid flat, a bucket on a frame over it.
	var well := PLAZA + Vector3(0, 0, 0)
	Props.cyl(self, 1.5, 1.5, 0.7, well + Vector3(0, 0.35, 0), Color(0.12, 0.12, 0.13), Vector3.ZERO, 12)
	Props.cyl(self, 0.95, 0.95, 0.72, well + Vector3(0, 0.36, 0), Color(0.1, 0.16, 0.2), Vector3.ZERO, 12)
	for sx in [-1.2, 1.2]:
		Props.box(self, Vector3(0.14, 2.4, 0.14), well + Vector3(sx, 1.2, 0), WOOD)
	Props.box(self, Vector3(2.6, 0.14, 0.14), well + Vector3(0, 2.4, 0), WOOD)
	Props.cyl(self, 0.18, 0.15, 0.3, well + Vector3(0, 1.6, 0), Props.STEEL, Vector3.ZERO, 8)
	Props.box(self, Vector3(0.02, 0.7, 0.02), well + Vector3(0, 2.0, 0), Props.STEEL_DARK)
	_solid(Vector3(3.2, 1.0, 3.2), well + Vector3(0, 0.5, 0))
	# The crane, as in the opening's city: a lattice tower, its arm, a
	# platform hanging over the plaza's corner with someone working on it.
	var cr := Props.node(self, PLAZA + Vector3(-7.5, 0, -6.0), 35)
	var crane_col := Color(0.5, 0.44, 0.3)
	for corner in [Vector3(-0.7, 0, -0.7), Vector3(0.7, 0, -0.7), Vector3(-0.7, 0, 0.7), Vector3(0.7, 0, 0.7)]:
		Props.box(cr, Vector3(0.18, 14, 0.18), corner + Vector3(0, 7, 0), crane_col)
	for k in 7:
		Props.box(cr, Vector3(1.6, 0.12, 0.12), Vector3(0, 1 + k * 2.0, 0.7), crane_col, Vector3(0, 0, 40 if k % 2 == 0 else -40))
		Props.box(cr, Vector3(0.12, 0.12, 1.6), Vector3(0.7, 2 + k * 2.0, 0), crane_col, Vector3(40 if k % 2 == 0 else -40, 0, 0))
	Props.box(cr, Vector3(11, 0.45, 0.8), Vector3(4.0, 14.2, 0), crane_col)
	Props.box(cr, Vector3(1.5, 1.3, 1.5), Vector3(0, 14.9, 0), crane_col.darkened(0.2))
	Props.box(cr, Vector3(2.2, 1.0, 1.0), Vector3(-2.2, 13.7, 0), Props.CONCRETE_DARK)
	Props.box(cr, Vector3(0.05, 7.0, 0.05), Vector3(8.5, 10.6, 0), Props.STEEL_DARK)
	var plat := Props.node(cr, Vector3(8.5, 7.0, 0))
	Props.box(plat, Vector3(2.4, 0.2, 2.0), Vector3.ZERO, WOOD.darkened(0.1))
	Props.box(plat, Vector3(0.8, 0.6, 0.6), Vector3(-0.5, 0.4, 0.3), WOOD)
	Npc.make(plat, {"species": "squirrel", "outfit": "overalls", "hat": "goggles", "cloth": Color(0.38, 0.34, 0.3), "child": false},
			Vector3(0.5, 0.1, 0), deg_to_rad(60))
	_solid(Vector3(1.8, 4.0, 1.8), cr.position + Vector3(0, 2.0, 0))
	# Benches (planks on tyres), lamps round the plaza.
	for a in [45.0, 135.0, 315.0]:
		var at := PLAZA + Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * 6.4
		var b := Props.node(self, at, -a + 90.0)
		Props.box(b, Vector3(2.2, 0.1, 0.5), Vector3(0, 0.48, 0), WOOD)
		for sx in [-0.8, 0.8]:
			Props.cyl(b, 0.28, 0.28, 0.42, Vector3(sx, 0.21, 0), Color(0.13, 0.13, 0.14), Vector3.ZERO, 8)
		_solid(Vector3(2.2, 0.6, 0.6), at + Vector3(0, 0.3, 0), -a + 90.0)
	for at in [Vector3(4.5, 0, -4.5), Vector3(-4.5, 0, 4.5), Vector3(4.5, 0, 4.5), Vector3(-3.6, 0, 16.5), Vector3(-3.6, 0, -16.5)]:
		Props.lantern(self, at, 2.6)
		_solid(Vector3(0.3, 2.6, 0.3), at + Vector3(0, 1.3, 0))


# --- The shops ----------------------------------------------------------------------

## Hedda's weapons: an old city bus along the street, its street side cut
## open as the counter, the forge glowing at the back.
func _weapon_bus() -> void:
	var at := Vector3(8.4, 0, -10.0)
	var b := Props.node(self, at, 0)
	b.name = "WeaponShop"
	Props.tbox(b, Vector3(2.6, 2.4, 9.6), Vector3(0.2, 1.6, 0), BUS_YELLOW.darkened(0.08), "hull", Vector3.ZERO, false, true)
	Props.tbox(b, Vector3(2.74, 0.18, 9.75), Vector3(0.2, 2.86, 0), BUS_YELLOW.darkened(0.25), "corrugated", Vector3.ZERO, false, true)
	Props.tbox(b, Vector3(2.65, 0.4, 9.7), Vector3(0.2, 0.5, 0), Color(0.22, 0.22, 0.22), "rust", Vector3.ZERO, false, true)
	Props.tbox(b, Vector3(0.08, 0.72, 1.8), Vector3(-1.12, 0.9, 2.2), Props.RUST, "corrugated", Vector3.ZERO, false, true)
	# The cut-open side: a dark opening with a counter.
	Props.box(b, Vector3(0.1, 1.3, 6.6), Vector3(-1.12, 1.9, 0), Color(0.12, 0.1, 0.09))
	Props.box(b, Vector3(0.6, 0.12, 6.6), Vector3(-1.35, 1.2, 0), WOOD)
	for z in [-2.6, -0.6, 1.4]:
		# Blades on the counter.
		Props.box(b, Vector3(0.12, 0.03, 0.9), Vector3(-1.4, 1.28, z), Props.STEEL, Vector3(0, 20, 0))
	# Windows along the top, the destination sign.
	for k in 6:
		Props.box(b, Vector3(2.66, 0.5, 1.1), Vector3(0.2, 2.5, -3.9 + k * 1.55), Props.WINDOW)
	Props.box(b, Vector3(2.2, 0.35, 0.05), Vector3(0.2, 2.6, -4.82), Color(0.15, 0.15, 0.15))
	Props.glow(b, Vector3(1.8, 0.2, 0.06), Vector3(0.2, 2.6, -4.86), Color(0.85, 0.55, 0.3))
	# Wheels (flat), the forge at the back end: a glow and a chimney pipe.
	for z in [-3.4, 3.2]:
		for sx in [-1.1, 1.5]:
			Props.cyl(b, 0.45, 0.45, 0.3, Vector3(sx, 0.4, z), Color(0.12, 0.12, 0.13), Vector3(0, 0, 90), 8)
	Props.glow(b, Vector3(0.9, 0.6, 0.6), Vector3(-0.6, 1.3, 4.0), Color(1.0, 0.5, 0.2))
	Props.light(b, Vector3(-1.4, 1.6, 3.6), Color(1.0, 0.55, 0.25), 1.4, 5.0)
	Props.cyl(b, 0.18, 0.18, 2.4, Vector3(0.6, 3.6, 4.2), Props.RUST_DARK, Vector3.ZERO, 8)
	# A sign: crossed blades, bolted to the bus roof.
	for sz in [-2.6, -1.4]:
		Props.box(b, Vector3(0.08, 0.8, 0.08), Vector3(-1.1, 3.0, sz), Props.STEEL_DARK)
		Props.box(b, Vector3(0.5, 0.08, 0.08), Vector3(-1.3, 3.35, sz), Props.STEEL_DARK)
	Props.box(b, Vector3(0.1, 0.8, 1.6), Vector3(-1.5, 3.4, -2.0), WOOD)
	Props.box(b, Vector3(0.12, 0.06, 1.2), Vector3(-1.56, 3.4, -2.0), Props.STEEL, Vector3(35, 0, 0))
	Props.box(b, Vector3(0.12, 0.06, 1.2), Vector3(-1.56, 3.4, -2.0), Props.STEEL, Vector3(-35, 0, 0))
	_solid(Vector3(3.2, 3.0, 9.8), at + Vector3(0.2, 1.5, 0))


## Tobin's armour: two shipping containers, one on the other, the lower
## open on the street, a hand-cranked lift between the floors.
func _armour_containers() -> void:
	var at := Vector3(-8.6, 0, -10.0)
	var c := Props.node(self, at, 0)
	c.name = "ArmourShop"
	Props.tbox(c, Vector3(2.5, 2.6, 6.2), Vector3(0, 1.3, 0), CONTAINER_BLUE, "corrugated", Vector3.ZERO, true, true)
	Props.box(c, Vector3(2.62, 0.14, 6.32), Vector3(0, 2.62, 0), CONTAINER_BLUE.darkened(0.28))
	var top_c := Props.node(c, Vector3(0.1, 3.9, 0.2), 3.0)
	Props.tbox(top_c, Vector3(2.5, 2.6, 6.2), Vector3.ZERO, CONTAINER_RED, "corrugated", Vector3.ZERO, false, true)
	Props.box(top_c, Vector3(2.62, 0.14, 6.32), Vector3(0, 1.32, 0), CONTAINER_RED.darkened(0.28))
	# Ribs on their sides.
	for k in 9:
		Props.box(c, Vector3(2.56, 2.5, 0.06), Vector3(0, 1.3, -2.8 + k * 0.7), CONTAINER_BLUE.darkened(0.15))
		Props.box(top_c, Vector3(2.56, 2.5, 0.06), Vector3(0, 0, -2.8 + k * 0.7), CONTAINER_RED.darkened(0.15))
	# The lower one open on the street side: the shop, plate on stands.
	Props.box(c, Vector3(0.1, 2.2, 4.4), Vector3(1.22, 1.2, 0), Color(0.12, 0.11, 0.1))
	Props.box(c, Vector3(0.7, 0.12, 4.4), Vector3(1.5, 1.0, 0), WOOD)
	for z in [-1.4, 0.0, 1.4]:
		Props.box(c, Vector3(0.1, 0.7, 0.5), Vector3(1.45, 1.5, z), Props.STEEL.darkened(0.1))
		Props.box(c, Vector3(0.12, 0.3, 0.55), Vector3(1.45, 1.95, z), SHEET.lightened(0.05))
	# A road sign hammered into a breastplate, bracketed to the container.
	Props.cyl(c, 0.5, 0.5, 0.06, Vector3(1.5, 3.4, -2.2), Color(0.6, 0.32, 0.25), Vector3(0, 0, 90), 8)
	Props.box(c, Vector3(0.08, 1.0, 0.08), Vector3(1.5, 2.8, -2.2), Props.STEEL_DARK)
	Props.box(c, Vector3(0.4, 0.08, 0.08), Vector3(1.35, 2.5, -2.2), Props.STEEL_DARK)
	# The lift: a frame up the side, a cage, a crank.
	for z in [3.3, 4.3]:
		Props.box(c, Vector3(0.12, 5.4, 0.12), Vector3(0.9, 2.7, z), Props.STEEL_DARK)
	Props.box(c, Vector3(0.9, 0.1, 0.9), Vector3(0.9, 1.4, 3.8), WOOD)
	Props.box(c, Vector3(0.9, 0.9, 0.04), Vector3(0.9, 1.85, 4.25), Props.STEEL)
	Props.cyl(c, 0.2, 0.2, 0.1, Vector3(1.4, 1.2, 3.0), Props.STEEL_DARK, Vector3(0, 0, 90), 8)
	_solid(Vector3(3.0, 3.0, 7.6), at + Vector3(0, 1.5, 0.6))


## Mirelle's charms: an old car with its boot open towards the street,
## trays of trinkets inside and on a table, strings of them hung from a
## pole, a cloth awning.
func _charm_car(rng: RandomNumberGenerator) -> void:
	var at := Vector3(8.85, 0, 6.6)
	var car := Props.car(self, at, -90, Color(0.42, 0.36, 0.3), rng, false)
	car.name = "CharmShop"
	# The boot lid up, the trays.
	Props.box(car, Vector3(1.6, 0.06, 1.0), Vector3(0, 1.25, -2.3), Color(0.42, 0.36, 0.3).darkened(0.05), Vector3(-60, 0, 0))
	for k in 3:
		Props.box(car, Vector3(0.5, 0.08, 0.4), Vector3(-0.55 + k * 0.55, 0.92, -1.9), WOOD)
		for j in 4:
			Props.ball(car, 0.04, Vector3(-0.7 + k * 0.55 + j * 0.1, 0.99, -1.9), [Color(0.7, 0.6, 0.35), Color(0.45, 0.6, 0.6), Color(0.6, 0.4, 0.4), Props.STEEL][(k + j) % 4], 4)
	var table := at + Vector3(-2.35, 0, 0)
	Props.box(self, Vector3(0.9, 0.08, 2.0), table + Vector3(0, 0.85, 0), WOOD)
	for z in [-0.85, 0.85]:
		Props.box(self, Vector3(0.7, 0.85, 0.08), table + Vector3(0, 0.42, z), WOOD.darkened(0.2))
	for k in 8:
		Props.ball(self, 0.05, table + Vector3(rng.randf_range(-0.3, 0.3), 0.93, rng.randf_range(-0.8, 0.8)), Color(0.55 + rng.randf() * 0.2, 0.5, 0.4), 4)
	# The awning on two poles, charms hung along its edge.
	for z in [-1.6, 1.6]:
		Props.box(self, Vector3(0.1, 2.5, 0.1), table + Vector3(-0.6, 1.25, z), WOOD)
	Props.box(self, Vector3(2.6, 0.06, 3.6), table + Vector3(0.6, 2.5, 0), Color(0.42, 0.33, 0.32), Vector3(0, 0, 10))
	for k in 7:
		var p := table + Vector3(-0.65, 2.1, -1.5 + k * 0.5)
		Props.box(self, Vector3(0.01, 0.4, 0.01), p + Vector3(0, 0.2, 0), Props.STEEL_DARK)
		Props.ball(self, 0.06, p, [Color(0.75, 0.65, 0.35), Color(0.5, 0.65, 0.65), Color(0.65, 0.45, 0.45)][k % 3], 4)
	_solid(Vector3(2.0, 1.5, 4.2), at + Vector3(0, 0.75, 0))
	_solid(Vector3(1.0, 1.0, 2.1), table + Vector3(0, 0.5, 0))


## Pell's inn, The Sleeping Engine: three train carriages in a row, steps
## up to each door, lamps in the windows; the sign on the front one.
func _inn() -> void:
	var at := Vector3(-9.6, 0, 9.4)
	var inn := Props.node(self, at, 0)
	inn.name = "Inn"
	for k in 3:
		var z := -6.2 + k * 6.2
		var col := TRAIN.lerp(Props.RUST, 0.15 * k)
		Props.tbox(inn, Vector3(2.8, 2.6, 5.6), Vector3(0, 1.8, z), col, "hull", Vector3.ZERO, true, true)
		Props.tbox(inn, Vector3(3.02, 0.26, 5.82), Vector3(0, 3.2, z), col.darkened(0.25), "corrugated", Vector3.ZERO, false, true)
		Props.tbox(inn, Vector3(1.4, 0.24, 4.4), Vector3(0, 3.44, z), col.darkened(0.32), "metal", Vector3.ZERO, false, true)
		Props.tbox(inn, Vector3(2.9, 0.4, 5.7), Vector3(0, 0.35, z), Color(0.18, 0.18, 0.19), "metal", Vector3.ZERO, false, true)
		for w in 3:
			var wz := z - 1.8 + float(w) * 1.8
			Props.box(inn, Vector3(0.08, 0.84, 1.04), Vector3(1.40, 2.1, wz), Props.STEEL_DARK)
			Props.glow(inn, Vector3(0.06, 0.68, 0.88), Vector3(1.43, 2.1, wz), Props.LAMP.darkened(0.25))
		# A door and steps (the middle carriage's is the way in).
		Props.box(inn, Vector3(0.08, 1.9, 0.9), Vector3(1.43, 1.5, z + 2.3), WOOD.darkened(0.2))
		Props.box(inn, Vector3(0.6, 0.25, 1.0), Vector3(1.75, 0.12, z + 2.3), WOOD)
		Props.box(inn, Vector3(0.4, 0.25, 1.0), Vector3(1.65, 0.37, z + 2.3), WOOD)
		# Couplings between them.
		if k < 2:
			Props.box(inn, Vector3(1.0, 1.8, 0.7), Vector3(0, 1.6, z + 3.1), Color(0.2, 0.2, 0.2))
	# The sign: a board on the front carriage, lit.
	for sz in [-1.3, 0.9]:
		Props.box(inn, Vector3(0.08, 0.5, 0.08), Vector3(1.42, 3.4, sz), Props.STEEL_DARK)
	Props.box(inn, Vector3(0.1, 0.8, 3.2), Vector3(1.5, 3.7, -0.2), WOOD)
	Props.glow(inn, Vector3(0.06, 0.4, 2.6), Vector3(1.56, 3.7, -0.2), Color(0.85, 0.7, 0.45))
	Props.light(inn, Vector3(2.4, 3.0, 0.0), Props.LAMP, 1.0, 6.0)
	_solid(Vector3(3.4, 3.2, 18.4), at + Vector3(0, 1.6, 0))


# --- Houses ----------------------------------------------------------------------

## The rest of the town: a plane in two halves made into houses (as in the
## opening's city), stacks of containers with windows cut in, cars as shop
## fronts along the cross street, washing lines.
func _houses(rng: RandomNumberGenerator) -> void:
	# The plane halves, north-west and south-east.
	for h in [[Vector3(-19.0, 0, -18.0), 20.0], [Vector3(19.0, 0, 18.0), 200.0]]:
		var p := Props.node(self, h[0], h[1])
		Props.tcyl(p, 1.8, 1.8, 9.0, Vector3(0, 1.9, 0), Color(0.6, 0.6, 0.58), "hull", Vector3(90, 0, 0), 10, true)
		for r_k in 4:
			Props.cyl(p, 1.84, 1.84, 0.12, Vector3(0, 1.9, -3.2 + float(r_k) * 2.1), Color(0.42, 0.43, 0.42), Vector3(90, 0, 0), 10)
		for k in 5:
			Props.box(p, Vector3(0.08, 0.48, 0.54), Vector3(1.75, 2.3, -3.2 + k * 1.5), Props.STEEL_DARK)
			Props.glow(p, Vector3(0.1, 0.38, 0.42), Vector3(1.79, 2.3, -3.2 + k * 1.5), Props.LAMP.darkened(0.25))
		Props.tbox(p, Vector3(0.12, 1.6, 0.9), Vector3(1.8, 1.4, 1.5), WOOD.darkened(0.2), "wood", Vector3.ZERO, false, true)
		Props.tbox(p, Vector3(4.2, 0.12, 2.0), Vector3(2.6, 3.0, 0), Props.CLOTH, "cloth", Vector3(0, 0, -18), false, true)
		_solid(Vector3(3.8, 3.8, 9.2), (h[0] as Vector3) + Vector3(0, 1.9, 0), h[1])
	# Container stacks: north-east and south-west corners, west side.
	for c in [[Vector3(19.0, 0, -18.0), 0.0, 2], [Vector3(-19.5, 0, 18.5), 90.0, 3], [Vector3(-19.0, 0, -6.5), 90.0, 2], [Vector3(19.5, 0, 6.0), 0.0, 1]]:
		var n := Props.node(self, c[0], c[1])
		for k in int(c[2]):
			var col: Color = [CONTAINER_RED, CONTAINER_BLUE, CONTAINER_GREEN][(k + int(c[1])) % 3]
			Props.tbox(n, Vector3(2.5, 2.6, 6.2), Vector3(0.15 * (k % 2), 1.3 + k * 2.6, 0.2 * k), col, "corrugated", Vector3(0, k * 4.0, 0), k == 0, true)
			for w in 2:
				Props.glow(n, Vector3(0.06, 0.6, 0.8), Vector3(1.26 + 0.15 * (k % 2), 1.5 + k * 2.6, -1.4 + w * 2.8), Props.LAMP.darkened(0.3))
		Props.box(n, Vector3(0.1, 2.0, 0.9), Vector3(1.26, 1.0, 2.2), WOOD.darkened(0.2))
		_solid(Vector3(3.0, 2.6 * int(c[2]), 7.0), (c[0] as Vector3) + Vector3(0, 1.3 * int(c[2]), 0), c[1])
	# Cars as shop fronts along the cross street's east arm (closed for the
	# day: shutters of sheet down), awnings.
	for i in 3:
		var x := 13.0 + i * 4.6
		var shop := Props.car(self, Vector3(x, 0, -5.2), 0, Props.RUST.lerp(Props.OLIVE, rng.randf()), rng, false)
		shop.name = "Front%d" % i
		Props.box(self, Vector3(4.0, 0.08, 2.2), Vector3(x, 2.3, -4.2), [Props.CLOTH, Color(0.45, 0.32, 0.3), Color(0.35, 0.4, 0.35)][i % 3], Vector3(12, 0, 0))
		Props.box(self, Vector3(0.1, 2.3, 0.1), Vector3(x - 1.9, 1.15, -3.2), WOOD)
		Props.box(self, Vector3(0.1, 2.3, 0.1), Vector3(x + 1.9, 1.15, -3.2), WOOD)
		_solid(Vector3(2.0, 1.6, 4.2), Vector3(x, 0.8, -5.2))
	# A ruined Ancient wall used as a house's back, south-east of the plaza.
	Props.ruined_wall(self, Vector3(15.0, 0, 12.0), 8.0, 4.4, 0, Props.CONCRETE, rng)
	Props.box(self, Vector3(8.0, 0.1, 3.6), Vector3(15.0, 3.0, 13.6), SHEET, Vector3(12, 0, 0))
	_solid(Vector3(8.0, 4.4, 1.0), Vector3(15.0, 2.2, 12.0))
	# Washing lines between the houses.
	for line in [[Vector3(-19.0, 3.4, -13.0), Vector3(-19.0, 3.4, -9.6)], [Vector3(17.0, 3.0, 14.0), Vector3(14.0, 3.0, 13.6)]]:
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		Props.box(self, Vector3(0.02, 0.02, a.distance_to(b)), (a + b) / 2.0, Props.STEEL_DARK, Vector3(0, rad_to_deg(atan2(b.x - a.x, b.z - a.z)), 0))
		for k in 4:
			var p := a.lerp(b, 0.15 + k * 0.22)
			Props.box(self, Vector3(0.05, 0.5, 0.45), p + Vector3(0, -0.28, 0), [Props.CLOTH, Color(0.5, 0.52, 0.6), Color(0.6, 0.55, 0.45)][k % 3])


## Beyond the north wall: the Castle, the top of a half-buried Ancient
## tower, its glass broken, the Kingdom's banners hung over it.
func _castle_beyond() -> void:
	var t := Props.node(self, Vector3(0, 0, -62.0))
	t.name = "CastleTower"
	# Sunk in the earth to its middle floors: a mound round its foot, the
	# top broken off unevenly, patched with scrap sheet and timber scaffolds.
	Props.tbox(t, Vector3(26, 40, 18), Vector3(0, 20, 0), TOWER, "concrete", Vector3.ZERO, true)
	Props.tbox(t, Vector3(14, 8, 18), Vector3(-6, 44, 0), TOWER.lightened(0.04), "concrete")
	Props.tbox(t, Vector3(8, 4, 18), Vector3(5, 42, 0), TOWER.lightened(0.02), "concrete")
	# Stepped concrete chunks along the broken roofline so the break reads jagged.
	Props.box(t, Vector3(4.5, 2.4, 16.5), Vector3(-10.5, 48.6, 0.2), TOWER.darkened(0.06), Vector3(0, 0, 5))
	Props.box(t, Vector3(3.8, 2.6, 17.0), Vector3(1.6, 45.0, 0.1), TOWER.darkened(0.08), Vector3(0, 0, -8))
	Props.box(t, Vector3(3.4, 2.2, 16.0), Vector3(10.8, 40.8, 0.3), TOWER.darkened(0.05), Vector3(0, 0, 6))
	# Steel rebar anchored directly into the actual roof height at each x.
	for k in 8:
		var rx := -11.5 + k * 3.3
		var roof_y := 48.0 if rx < 1.0 else (44.0 if rx < 9.0 else 40.0)
		var h := 2.6 + rng_tower(k) * 3.2
		Props.box(t, Vector3(0.32, h, 0.32), Vector3(rx, roof_y + h * 0.5 - 0.8, 8.2 - (k % 2) * 1.4),
				Props.RUST_DARK, Vector3((k % 3 - 1) * 8.0, 0, -14.0 + k * 4.0))
	# Salvaged rooftop relay mast anchored on the right break.
	Props.box(t, Vector3(0.45, 9.5, 0.45), Vector3(6.2, 48.0, 2.0), Props.STEEL_DARK)
	Props.box(t, Vector3(3.2, 0.25, 0.25), Vector3(6.2, 50.8, 2.0), Props.RUST_DARK)
	Props.box(t, Vector3(2.0, 0.22, 0.22), Vector3(6.2, 52.0, 2.0), Props.RUST_DARK)
	Props.cyl(t, 24, 30, 8, Vector3(0, 0, 4), EARTH.darkened(0.08), Vector3.ZERO, 10)
	# Windows: some intact, some blown-out dark, a few boarded over with planks.
	var boarded := [Vector2i(2, 0), Vector2i(4, 1), Vector2i(3, 5), Vector2i(6, 2), Vector2i(5, 6), Vector2i(1, 5)]
	for row in 9:
		for col in 7:
			var wx := -9.0 + col * 3.0
			var wy := 6.0 + row * 4.6
			if row >= 8 and col > 3:
				continue
			var broken := (row * 7 + col) % 5 == 2 or (row * 3 + col) % 7 == 0
			Props.box(t, Vector3(2.4, 3.2, 0.1), Vector3(wx, wy, 9.05),
					Props.WINDOW.lightened(0.05) if not broken else Color(0.14, 0.16, 0.18))
			if Vector2i(row, col) in boarded:
				Props.box(t, Vector3(2.7, 0.34, 0.14), Vector3(wx, wy, 9.16), WOOD, Vector3(0, 0, 26))
				Props.box(t, Vector3(2.7, 0.34, 0.14), Vector3(wx, wy, 9.19), WOOD.darkened(0.12), Vector3(0, 0, -24))
	# Scrap sheet-metal repair patches riveted across the weathered concrete facade.
	var patches := [
		[Vector3(-10.2, 22.0, 9.14), Vector3(4.2, 5.0, 0.16), Props.RUST, 2.0],
		[Vector3(9.8, 33.5, 9.14), Vector3(5.0, 4.4, 0.16), SHEET.darkened(0.12), -2.5],
		[Vector3(3.2, 13.0, 9.14), Vector3(5.4, 3.8, 0.16), Props.RUST.lerp(SHEET, 0.45), 1.5],
		[Vector3(-4.0, 39.5, 9.14), Vector3(6.2, 3.2, 0.16), SHEET.darkened(0.18), -1.5],
		[Vector3(10.6, 18.0, 9.14), Vector3(3.8, 5.2, 0.16), Props.RUST_DARK, 3.0],
		[Vector3(-10.4, 34.0, 9.14), Vector3(3.6, 4.2, 0.16), SHEET.darkened(0.08), -2.0],
	]
	for p in patches:
		Props.box(t, p[1], p[0], p[2], Vector3(0, 0, p[3]))
	# Low-poly timber repair scaffolding on the lower-left and mid-right facade.
	for sc in [[Vector3(-9.2, 8.0, 9.9), 7.0, 12.0], [Vector3(8.5, 22.0, 9.9), 8.0, 8.0]]:
		var c_at: Vector3 = sc[0]
		var sw: float = sc[1]
		var sh: float = sc[2]
		for sx in [-sw * 0.5, 0.0, sw * 0.5]:
			Props.box(t, Vector3(0.28, sh, 0.28), c_at + Vector3(sx, sh * 0.5, 0), WOOD.darkened(0.15))
		for lvl in [0.35, 0.72, 1.0]:
			Props.box(t, Vector3(sw + 0.8, 0.26, 1.3), c_at + Vector3(0, sh * lvl, -0.35), WOOD)
		Props.box(t, Vector3(sw, 0.18, 0.18), c_at + Vector3(0, sh * 0.52, 0.1), WOOD.darkened(0.22), Vector3(0, 0, 32))
		Props.box(t, Vector3(sw, 0.18, 0.18), c_at + Vector3(0, sh * 0.52, 0.1), WOOD.darkened(0.22), Vector3(0, 0, -32))
	# The Kingdom's three banners, lightly mended with cloth patches.
	for sx in [-6.0, 0.0, 6.0]:
		Props.box(t, Vector3(3.2, 16.0, 0.1), Vector3(sx, 30.0, 9.25), Npc.KINGDOM_BLUE.darkened(0.3))
		Props.box(t, Vector3(1.2, 1.2, 0.12), Vector3(sx, 34.0, 9.31), Npc.GOLD)
	Props.box(t, Vector3(1.4, 1.8, 0.12), Vector3(-6.4, 25.5, 9.32), Props.CLOTH.darkened(0.18), Vector3(0, 0, 4))
	Props.box(t, Vector3(1.3, 1.5, 0.12), Vector3(0.5, 28.2, 9.32), Props.CLOTH.darkened(0.22), Vector3(0, 0, -5))
	# The road up to it, past the north gate.
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	Props.road(self, Vector3(0, 0.02, -HALF), 30.0, 6.0, rng, 0.05)


func rng_tower(k: int) -> float:
	return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)


# --- People ------------------------------------------------------------------------

func _people() -> void:
	# The shopkeepers (Thiago, 9 Dec).
	people["hedda"] = _person(HEDDA_AT, {"species": "badger", "outfit": "apron", "build": "stout", "height": 0.98, "hat": "none",
			"cloth": Color(0.36, 0.3, 0.26), "cloth2": Color(0.28, 0.25, 0.22), "tool": "none", "child": false})
	people["tobin"] = _person(TOBIN_AT, {"species": "armadillo", "outfit": "apron", "build": "slim", "height": 0.92, "hat": "none",
			"cloth": Color(0.4, 0.38, 0.34), "cloth2": Color(0.34, 0.34, 0.36), "tool": "none", "child": false})
	people["mirelle"] = _person(MIRELLE_AT, {"species": "fennec", "outfit": "tunic", "build": "slim", "height": 0.9, "hat": "headscarf",
			"cloth": Color(0.5, 0.4, 0.3), "cloth2": Color(0.42, 0.5, 0.48), "tool": "none", "child": false,
			"fur": Color(0.86, 0.74, 0.55), "light": Color(0.95, 0.9, 0.82)})
	people["pell"] = _person(PELL_AT, {"species": "bear", "outfit": "apron", "build": "stout", "height": 1.12, "hat": "none",
			"cloth": Color(0.45, 0.38, 0.34), "cloth2": Color(0.6, 0.56, 0.5), "tool": "none", "child": false,
			"fur": Color(0.45, 0.33, 0.24)})
	people["osk"] = _person(OSK_AT, {"species": "otter", "outfit": "armor", "rank": "warden", "build": "average", "height": 1.05, "hat": "none",
			"cloth": Npc.KINGDOM_RED, "cloth2": Npc.KINGDOM_RED.darkened(0.28), "tool": "spear", "child": false})
	# A guard with him at the barricade, and two at the north gate.
	people["harbor_guard"] = _person([GATE_W + Vector3(4.2, 0, 2.6), -90.0], Npc.soldier_look(91, {"tool": "spear"}))
	people["gate_n_w"] = _person([GATE_N + Vector3(-2.2, 0, 1.4), 180.0], Npc.soldier_look(92, {"tool": "spear"}))
	people["gate_n_e"] = _person([GATE_N + Vector3(2.2, 0, 1.4), 180.0], Npc.soldier_look(93, {"tool": "spear"}))
	people["gate_s"] = _person([GATE_S + Vector3(-2.6, 0, -1.6), 0.0], Npc.soldier_look(95, {"tool": "spear"}))
	people["gate_e"] = _person([GATE_E + Vector3(-1.4, 0, -2.2), -90.0], Npc.soldier_look(94, {"tool": "spear"}))
	people["hedda"].name = "Hedda"
	people["tobin"].name = "Tobin"
	people["mirelle"].name = "Mirelle"
	people["pell"].name = "Pell"
	people["osk"].name = "Osk"


func _person(spot: Array, look: Dictionary) -> Combatant:
	var c := Npc.make(self, look, spot[0], deg_to_rad(spot[1]))
	var post := CSGCylinder3D.new()
	post.radius = 0.4
	post.height = 1.8
	post.position = Vector3(0, 0.9, 0)
	post.use_collision = true
	post.visible = false
	c.add_child(post)
	return c


func _build_nav() -> void:
	var spots: Array = []
	for k in people:
		if is_instance_valid(people[k]):
			spots.append((people[k] as Node3D).global_position)
	nav = FieldNav.build(get_parent() if get_parent() is Node3D else self, Rect2(-HALF, -HALF, HALF * 2.0, HALF * 2.0), spots)


# --- On the field ------------------------------------------------------------------

## The field opened this room (FieldScene calls it).
func field_enter(f: FieldScene) -> void:
	field = f
	_set_lines()
	var before := not FieldState.flag("geldast_audience")
	for k in people:
		# Before the audience (Thiago, 9 Dec): only the street to the Castle;
		# the shops and the Harbor are out of reach, their keepers quiet.
		if before and k in ["hedda", "tobin", "mirelle", "pell", "osk", "harbor_guard"]:
			continue
		(people[k] as Node).add_to_group("talkable")
	if before:
		_to_the_castle_only()
	if not FieldState.flag("geldast_arrival"):
		FieldState.set_flag("geldast_arrival")
		_arrival.call_deferred()
	elif before:
		_party_at_the_gate()
	else:
		TransportService.play_arrival_if_pending(f, _transport_stop)


## Their lines (Thiago approved, 9 Dec). The shops themselves come next;
## till then each keeper says their piece.
func _set_lines() -> void:
	# The shops (part 4, 9 Dec): the keeper's line, then the shop.
	for k in SHOPS:
		var keeper: Combatant = people[k]
		var shop: Dictionary = SHOPS[k]
		keeper.set_meta("on_talk", func(f: FieldScene):
			await f.say(String(shop["keeper"]), String(shop["line"]), k, keeper, String(shop["mood"]))
			await open_shop(f, shop))
	# Pell's inn: a night (30 Marks) or signing the book (saving). Standing
	# at her, the menu's Save works too (she's the save point).
	var pell: Combatant = people["pell"]
	pell.set_meta("save_terminal", true)
	pell.set_meta("on_talk", func(f: FieldScene):
		await at_the_inn(f, pell))
	var osk: Combatant = people["osk"]
	osk.set_meta("on_talk", func(f: FieldScene):
		await _osk(f, osk))
	for k in ["harbor_guard", "gate_n_w", "gate_n_e", "gate_e", "gate_s"]:
		(people[k] as Node).set_meta("ambient", ["...", "Move along.", "By order of the Guard."])
	# The gates that don't open yet (the next parts).
	for k in ["gate_n_w", "gate_n_e"]:
		if FieldState.flag("geldast_audience"):
			_lines_for(people[k], [["Guard", "The Castle, keeper. Their Majesties' door is open to you.", "soldier", "neutral"]])
		else:
			_lines_for(people[k], [["Guard", "Their Majesties are expecting you, soldier. Straight on up.", "soldier", "neutral"]])
	if FieldState.flag("geldast_audience"):
		_lines_for(people["gate_s"], [["Guard", "South gate's open, keeper. Watch the tall grass—stalkers have been creeping closer to the road.", "soldier2", "neutral"]])
	else:
		_lines_for(people["gate_s"], [["Guard", "The Captain went north, soldier. The Fields can wait.", "soldier2", "neutral"]])
	var south_door := get_parent().get_node_or_null("Doors/Door_fields") as Area3D
	if south_door:
		south_door.monitoring = FieldState.flag("geldast_audience")
	_lines_for(people["gate_e"], [["Guard", "The Royal Guard Base. The pair from the road are in the barracks, keeper.", "soldier", "neutral"]])


var _osk_talks := 0
## The shops (Thiago, 9 Dec: stock and prices in claude/geldast-design.md).
const SHOPS := {
	"hedda": {"name": "Hedda's Weapons", "keeper": "Hedda", "slot": "weapon", "mood": "neutral",
		"line": "That grip's Guard-taught. Fine. Don't swing it like a shovel.",
		"stock": ["rebar_blade", "springsteel_sword"]},
	"tobin": {"name": "Tobin's Armour", "keeper": "Tobin", "slot": "armour", "mood": "neutral",
		"line": "Yes, I've heard it. No, I can't sell you mine.",
		"stock": ["signplate_mail", "door_panel_plate"]},
	"mirelle": {"name": "Mirelle's Charms", "keeper": "Mirelle", "slot": "accessory", "mood": "happy",
		"line": "This one's a key to something. Nobody knows what. That's the charm.",
		"stock": ["bottle_cap_charm", "glass_bead_bracelet", "watch_face_pendant", "somebodys_key"]},
}
## A night at The Sleeping Engine (Thiago, 9 Dec): heals HP, refills the
## pouch, AP untouched; signing the book (saving) is free.
const INN_PRICE := 30
const INN_ENTRY := "from_inn"
var shop_window: ShopWindow = null
## Tests: the last night's stay.
var stayed := false


## Opens a shop's window and waits till it's closed.
func open_shop(f: FieldScene, shop: Dictionary) -> void:
	if shop_window == null:
		shop_window = ShopWindow.new()
		f.talk_ui.get_parent().add_child(shop_window)
	shop_window.open(shop)
	await shop_window.closed
	f.refresh_party_weapons()


## Pell: her line, then a night, the book, or nothing.
func at_the_inn(f: FieldScene, pell: Combatant) -> void:
	await f.say("Pell", "Name in the book, boots off the bed. Breakfast's when I say it is.", "pell", pell)
	while true:
		var has_voucher := FieldState.flag("pouch_voucher") and not FieldState.flag("pouch_voucher_used")
		var opts := PackedStringArray(["Stay the night (%d Marks)" % INN_PRICE, "Sign the book (save)"])
		if has_voucher:
			opts.append("Redeem Item Shop Voucher (upgrade pouch)")
		opts.append("Nothing, thanks")
		var pick: int = await f.talk_ui.choose(opts)
		if pick == 0:
			if FieldState.marks < INN_PRICE:
				await f.say("Pell", "Thirty Marks, keeper. I don't run a charity.", "pell", pell, "stern")
				continue
			await stay_the_night(f)
			await f.say("Pell", "Up you get. You look less like a ghost.", "pell", pell, "happy")
			return
		elif pick == 1:
			await sign_the_book(f)
			return
		elif has_voucher and pick == 2:
			await _redeem_pouch_voucher(f, pell)
			continue
		else:
			return


func _redeem_pouch_voucher(f: FieldScene, pell: Combatant) -> void:
	await f.say("Pell", "Merlowe's voucher? Hand me your pouch. I can stitch room for one more Potion or one more Ether—your pick.", "pell", pell)
	var choice: int = await f.talk_ui.choose(PackedStringArray([
			"+1 Max Potion capacity", "+1 Max Ether capacity", "Decide later"]))
	if choice == 0:
		FieldState.set_flag("pouch_cap_" + Items.POTION)
		FieldState.set_flag("pouch_voucher_used")
		FieldState.pouch[Items.POTION] = int(FieldState.pouch.get(Items.POTION, 0)) + 1
		await f.announce("Pouch upgraded: can now carry *+1 Potion*.")
		await f.say("Pell", "There. Extra pocket for a Potion, and I topped it off for you.", "pell", pell, "happy")
	elif choice == 1:
		FieldState.set_flag("pouch_cap_" + Items.ETHER)
		FieldState.set_flag("pouch_voucher_used")
		FieldState.pouch[Items.ETHER] = int(FieldState.pouch.get(Items.ETHER, 0)) + 1
		await f.announce("Pouch upgraded: can now carry *+1 Ether*.")
		await f.say("Pell", "There. Extra pocket for an Ether, and I topped it off for you.", "pell", pell, "happy")


## A night: Marks paid, the screen dark a moment, HP healed and the pouch
## refilled (AP untouched); the inn's where a lost fight comes back to.
func stay_the_night(f: FieldScene) -> void:
	FieldState.marks -= INN_PRICE
	await f._fade_to(1.0)
	for i in FieldState.hp.size():
		FieldState.hp[i] = -1
	FieldState.restock()
	FieldState.respawn_room = (get_parent() as Node).scene_file_path
	FieldState.respawn_entry = INN_ENTRY
	stayed = true
	await InnRestScene.play_note_writing(f, self)
	await f._fade_to(0.0)
	f.show_message("HP restored. Your Potions, Ethers and Revives are topped up.")


## Signing the book: the three save slots (as at a terminal).
func sign_the_book(f: FieldScene) -> void:
	while true:
		var rows := PackedStringArray()
		for slot in PrologueSave.SLOTS:
			rows.append(PrologueSave.label(slot))
		rows.append("Don't sign")
		var pick: int = await f.talk_ui.choose(rows)
		if pick >= PrologueSave.SLOTS.size():
			return
		var slot: String = PrologueSave.SLOTS[pick]
		if PrologueSave.exists(slot):
			var sure: int = await f.talk_ui.choose(PackedStringArray(["Sign over slot %s" % slot, "Pick another"]))
			if sure != 0:
				continue
		if PrologueSave.save(slot, f, true):
			f.show_message("Saved in slot %s." % slot)
		else:
			f.show_message("Couldn't save.")
		return
## The street walls while the town's closed to Wyr (gone after the audience).
var corridor: Array[Node] = []
var captain: Combatant = null
var albert: Combatant = null
var merlowe: Combatant = null
## Where the three wait for Wyr: inside the north gate.
## Where Wyr stands once down the steps.
const WYR_DOWN := Vector3(0.6, 0, 20.0)
const AT_THE_GATE := [Vector3(-1.4, 0, -25.2), Vector3(1.4, 0, -25.2), Vector3(0.0, 0, -25.8)]


## Until the audience: invisible walls down both sides of the main street,
## so the only way is north (the plaza's crossing shut off too).
func _to_the_castle_only() -> void:
	for sx in [-3.7, 3.7]:
		var w := _solid(Vector3(0.4, 4.0, HALF * 2.0), Vector3(sx, 2.0, 0))
		w.name = "StreetWall"
		corridor.append(w)


## The gates that don't open in this part: the Fields (south) and the Guard
## Base (east) behind closed bars; the Harbor has its barricade. The north
## gate shut till the Castle's built.
func _gate_bars() -> void:
	for g in [[GATE_S, 0.0], [GATE_E, 90.0], [GATE_N, 0.0]]:
		_solid(Vector3(7.0, 4.0, 0.6), g[0], g[1]).name = "GateBar"


func _companions() -> void:
	if captain != null:
		return
	captain = Npc.make(self, Cast.CAPTAIN, AT_THE_GATE[2], PI)
	albert = Npc.make(self, Cast.ALBERT, AT_THE_GATE[0], PI)
	merlowe = Npc.make(self, Cast.MERLOWE, AT_THE_GATE[1], PI)
	captain.name = "Captain"
	albert.name = "Albert"
	merlowe.name = "Merlowe"
	for c in [captain, albert, merlowe]:
		c.add_to_group("talkable")
	captain.set_meta("on_talk", func(f: FieldScene):
		await f.say("Captain", "Their Majesties are waiting, soldier. Through the gate.", "captain", captain, "stern"))
	albert.set_meta("on_talk", func(f: FieldScene):
		await f.say("Albert", "Straighten your collar. No, the other way. ...Never mind.", "albert", albert))
	merlowe.set_meta("on_talk", func(f: FieldScene):
		await f.say("Merlowe", "Breathe. They're only the King and Queen.", "merlowe", merlowe, "happy"))


## Coming back to the town before the audience (a load): the three are
## already at the gate.
func _party_at_the_gate() -> void:
	_companions()


## Warden Osk: a flat no, a little more, then the slip, once; and Aurora.
func _osk(f: FieldScene, osk: Combatant) -> void:
	_osk_talks = mini(_osk_talks + 1, 3)
	match _osk_talks:
		1:
			await f.say("Warden Osk", "Harbor's closed, by order of the Guard. Nothing to see. Move along, please.", "osk", osk)
		2:
			await f.say("Warden Osk", "It's still closed. ...A boat came in this morning with nobody on it. That's all I can say.", "osk", osk, "worried")
		_:
			if not FieldState.flag("osk_slipped"):
				FieldState.set_flag("osk_slipped")
				await f.say("Warden Osk", "She went out after those lights the fishers keep on about. Came back on her own. Hold full of Ancient metal she never carried out. ...You didn't hear that from me.", "osk", osk, "worried")
				await f.say("Aurora", "Lights under the sea. ...I'd like to know what's down there.", "aurora", null)
			else:
				await f.say("Warden Osk", "Still closed. I'd tell you if it wasn't. Probably.", "osk", osk)


func _lines_for(c: Combatant, lines: Array) -> void:
	c.set_meta("on_talk", func(f: FieldScene):
		for l in lines:
			await f.say(l[0], l[1], l[2], c if l[0] != "" else null, l[3]))


## Arriving (lines drafted 9 Dec, in docs/lines-to-review-geldast.md): the
## transport rolls in through the south gate and stops; the four step down;
## Aurora sees what the town's made of; the tower; the Captain sends them
## north, and the three walk on ahead to wait at the north gate.
func _arrival() -> void:
	if field == null:
		return
	busy = true
	await field.scene_begin()
	var fig := field.leader.figure
	bus = IntroSets._bus(self)
	bus.name = "Transport"
	bus.position = Vector3(0.0, 0.1, GATE_S.z + 14.0)
	field.leader.visible = false
	field.camera.hold_shot(Vector3(-5.0, 4.5, 14.0), Vector3(2.0, 1.2, 23.0), 0.0)
	await field._fade_to(0.0)
	var through_gate := Vector3(0.0, 0.1, GATE_S.z - 2.2)
	var t := create_tween()
	t.tween_property(bus, "position", through_gate, 2.6).set_trans(Tween.TRANS_LINEAR)
	t.tween_property(bus, "rotation_degrees:y", -14.0, 0.6).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(bus, "position", STOP + Vector3(0, 0.1, 0), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(bus, "rotation_degrees:y", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	await t.finished
	# Down the steps: Albert, Merlowe, the Captain, Wyr.
	_companions()
	var door := STOP + Vector3(-1.6, 0, 0)
	var down := [[albert, Vector3(2.0, 0, 18.7)], [merlowe, Vector3(2.3, 0, 20.5)], [captain, Vector3(1.5, 0, 21.8)]]
	for d in down:
		var c: Combatant = d[0]
		c.position = door
		Actor.fade(c, 1.0, 0.3)
		Actor.walk(c, d[1], 0.9)
		await get_tree().create_timer(0.55).timeout
	field.leader.global_position = door
	field.leader.visible = true
	await field.walk_party_to(WYR_DOWN, PLAZA, 2.0)
	for c in [albert, merlowe, captain]:
		field.face_toward(c, fig.global_position)
	field.camera.hold_shot(Vector3(-3.2, 1.8, 19.4), Vector3(1.6, 1.2, 20.3), 1.2)
	await field.say("Albert", "Home. Mind the step, nobody's ever fixed it.", "albert", albert, "happy")
	# What the town's made of: the crane, the cars, the carriages.
	field.face_toward(fig, Vector3(-6.0, 0, 6.0))
	field.camera.hold_shot(Vector3(2.4, 2.4, 22.6), Vector3(-6.0, 3.0, 2.0), 2.0)
	await field.say("Aurora", "Wyr... it's built from our things. The cars, that crane, the carriages...", "aurora", null)
	await field.say("Aurora", "You took what we left behind and made a town of it.", "aurora", null)
	field.camera.hold_shot(Vector3(-1.6, 1.6, 18.6), Vector3(0.8, 1.3, 20.2), 1.2)
	await field.say("Wyr", "Every kingdom did. They all grew up around something the Architects left.", "wyr", fig)
	await field.say("Aurora", "...I think I like that.", "aurora", null)
	# The tower.
	field.face_toward(merlowe, Vector3(0, 0, -62.0))
	await field.say("Merlowe", "Look up.", "merlowe", merlowe)
	field.face_toward(fig, Vector3(0, 0, -62.0))
	field.camera.hold_shot(Vector3(-1.6, 1.3, 19.2), Vector3(0.0, 34.0, -62.0), 2.6)
	await get_tree().create_timer(2.8).timeout
	await field.say("Aurora", "I knew buildings like that. They weren't meant to be half in the ground.", "aurora", null)
	field.face_toward(fig, captain.global_position)
	field.face_toward(captain, fig.global_position)
	field.camera.hold_shot(Vector3(-2.8, 1.8, 20.6), Vector3(1.4, 1.2, 20.6), 1.2)
	await field.say("Captain", "The Castle. Their Majesties are expecting us. Soldier, with me.", "captain", captain, "stern")
	await field.say("Albert", "We're coming too. Someone has to explain the parts the Captain leaves out.", "albert", albert)
	await field.say("Captain", "North gate, up the main street. Don't wander.", "captain", captain, "stern")
	busy = false
	await field.scene_end()
	# The three walk on ahead (round the well) and wait at the gate.
	for k in 3:
		_walk_ahead([albert, merlowe, captain][k], AT_THE_GATE[k], k * 0.4)


func _walk_ahead(c: Combatant, to: Vector3, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	var path := [Vector3(2.2, 0, 10.0), Vector3(2.2, 0, -6.0), to]
	for p in path:
		if not is_instance_valid(c):
			return
		field.face_toward(c, p)
		await Actor.walk(c, p, c.position.distance_to(p) / 2.4).finished
	c.rotation.y = PI
