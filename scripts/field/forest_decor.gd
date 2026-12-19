class_name ForestDecor
extends MineDecor
## Eremerth Stone Forest — First Half (Rooms 1-5):
##   1. "trailhead"  : Outer Concrete Jungle (entry from Hallingbough, teased west balcony Winch-Hook chest)
##   2. "courtyard"  : Collapsed Courtyard (central hub, Save Terminal #1, rare pine tree, locked upper shortcuts)
##   3. "pipes"      : Sunken Mainline (underground concrete storm pipes, Marble Bag barred-grate floodgate puzzle)
##   4. "junction"   : Flooded Junction (multi-level cistern, FieldLedge hops, FieldLadder catwalk, teased Winch-Hook gap)
##   5. "lift_room"  : Lift Maintenance Room (salvage the Winch-Hook + immediate pull-shutter & zip-gantry micro-tests)
##
## Showcases Dawnwire's "dilapidated world, reshaped to a different purpose" philosophy:
## collapsed residential apartment towers forming a concrete-and-steel jungle, sunken
## storm-pipe tunnels below, elevated ruined balconies above, sparse trees and creeping vines.

# Inherits `@export var kind` and `var field` from MineDecor.

const C_CONCRETE := Color(0.46, 0.47, 0.45)
const C_CONCRETE_DARK := Color(0.32, 0.33, 0.32)
const C_CONCRETE_PALE := Color(0.56, 0.56, 0.52)
const C_MOSS := Color(0.22, 0.34, 0.20)
const C_VINE := Color(0.18, 0.36, 0.19)
const C_RUST := Color(0.44, 0.25, 0.17)
const C_STEEL := Color(0.30, 0.33, 0.36)
const C_WATER := Color(0.14, 0.26, 0.30)
const C_DIRT := Color(0.36, 0.32, 0.26)
const C_BARK := Color(0.32, 0.24, 0.17)
const C_PINE := Color(0.16, 0.30, 0.18)
const C_GOLD := Color(0.88, 0.72, 0.28)
const C_TEAL := Color(0.28, 0.86, 0.74)
const C_SEAL_LOCKED := Color(0.82, 0.24, 0.20)
const OVERLOOK_RELAYS := ["forest_relay_1", "forest_relay_2", "forest_relay_3"]

var _trail_gate: Node3D = null
var _trail_gate_solid: CSGBox3D = null
var _trail_util_gate: Node3D = null
var _trail_util_gate_solid: CSGBox3D = null
var _court_grate: Node3D = null
var _court_grate_solid: CSGBox3D = null
var _pipes_gate: Node3D = null
var _pipes_gate_solid: CSGBox3D = null
var _lift_shutter: Node3D = null
var _lift_shutter_solid: CSGBox3D = null
var _north_seal_gate: Node3D = null
var _north_seal_gate_solid: CSGBox3D = null
var _court_cistern_gate: Node3D = null
var _court_cistern_gate_solid: CSGBox3D = null
var _junc_north_truck: Node3D = null
var _junc_north_truck_solid: CSGBox3D = null
var _cistern_plug: Node3D = null
var _cistern_plug_solid: CSGBox3D = null
var _cistern_baffle: Node3D = null
var _cistern_baffle_solid: CSGBox3D = null
var _cistern_gate: Node3D = null
var _cistern_gate_solid: CSGBox3D = null
var _sky_girder: Node3D = null
var _sky_bridge: Node3D = null
var _sky_bridge_solid: CSGBox3D = null
var _sky_gap_blocker: StaticBody3D = null
const TAHBA_SCENE := "res://scenes/characters/tahba_monk.tscn"

var _winch_bench_prop: Node3D = null
var _seal_lamps: Array[MeshInstance3D] = []
var _tahba_busy := false
var _transport_stop: Dictionary = {}
var _term_glass: MeshInstance3D = null
var _term_led: MeshInstance3D = null
var _term_light: OmniLight3D = null


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7100 + kind.hash()
	match kind:
		"trailhead":
			_build_trailhead(rng)
		"courtyard":
			_build_courtyard(rng)
		"pipes":
			_build_pipes()
		"junction":
			_build_junction(rng)
		"lift_room":
			_build_lift_room()
		"shaft":
			_build_shaft(rng)
		"cistern":
			_build_cistern()
		"balconies":
			_build_balconies(rng)
		"skyway":
			_build_skyway(rng)
		"overlook":
			_build_overlook(rng)
		"border_gate":
			_build_border_gate(rng)


func field_enter(f: FieldScene) -> void:
	field = f
	match kind:
		"trailhead":
			if not FieldState.flag("forest_entered"):
				FieldState.set_flag("forest_entered")
				await f.scene_begin(true)
				var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
				f.camera.hold_shot(Vector3(6.5, 4.8, 17.5), Vector3(-1.5, 2.2, 2.0), 0.95)
				await f.say("Estar", "Whoa... Elder Rowan called this a forest. It's a whole collapsed city block!", "estar", est_fig, "surprised")
				await f.say("Aurora", "Residential towers, six or seven stories tall before they fell. Rebar, concrete slabs, storm drains, all folded into each other.", "aurora", null)
				await f.say("Wyr", "Hardly a tree in sight, just vines over concrete. Keep close and watch the upper ledges.", "wyr", f.leader.figure)
				await f.scene_end()
		"courtyard":
			if not FieldState.flag("forest_courtyard_seen"):
				FieldState.set_flag("forest_courtyard_seen")
				FieldState.set_flag("forest_aurora_beat1")
				await f.scene_begin(true)
				var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
				f.camera.hold_shot(Vector3(7.5, 4.4, 15.5), Vector3(-2.0, 3.2, -6.0), 0.9)
				await f.say("Aurora", "...Apartments. That's what these were. Homes, dozens of them stacked floor over floor.", "aurora", null)
				await f.say("Estar", "People actually lived forty floors up in concrete towers? Tell me everything! How did they get water up there? Where did they put their stoves?", "estar", est_fig, "surprised")
				await f.say("Wyr", "Whole families stacked in stone boxes... Hard to picture when half the frontier sleeps under corrugated tin and truck frames.", "wyr", f.leader.figure)
				await f.say("Aurora", "I remember the floor plans. That Save Terminal by the dry fountain should still hold the building schematics. Three control relays seal the north highway gate, so let's start through the west storm drain.", "aurora", null)
				await f.scene_end()
		"balconies":
			if not FieldState.flag("forest_balconies_seen"):
				FieldState.set_flag("forest_balconies_seen")
				f.chatter([
					[f.party[1].figure if f.party.size() > 1 else f.leader.figure, "The north bulkhead led straight onto the old apartment terraces! Keep your Winch-Hook ready."],
				])
		"skyway":
			if not FieldState.flag("forest_skyway_seen"):
				FieldState.set_flag("forest_skyway_seen")
				f.chatter([
					[f.leader.figure, "The old elevated highway... If we can swing that girder across, we might reach the far overlook."],
				])
		"overlook":
			if FieldState.flag("won_tahba_duel") and not FieldState.flag("won_forest_tahba"):
				await _play_tahba_aftermath(f)
			elif not FieldState.flag("won_forest_tahba") and not _tahba_busy:
				await _play_tahba_intro_and_duel(f)
		"border_gate":
			if not _transport_stop.is_empty() and await TransportService.play_arrival_if_pending(f, _transport_stop):
				return
		"pipes":
			if not FieldState.flag("forest_pipes_seen"):
				FieldState.set_flag("forest_pipes_seen")
				f.chatter([
					[f.leader.figure, "An apartment block punched straight down into the storm mains."],
				])
		"junction":
			if not FieldState.flag("forest_junction_seen"):
				FieldState.set_flag("forest_junction_seen")
				await f.scene_begin(true)
				var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
				f.camera.hold_shot(Vector3(6.5, 4.5, 16.5), Vector3(4.0, 1.4, 2.0), 0.9)
				await f.say("Estar", "A whole buried parking lot... look at all these cars and that old bus! You could strip parts out of here for years.", "estar", est_fig, "surprised")
				await f.say("Wyr", "If anything inside them still turns. Finding a working vehicle out on the frontier is rare enough, and even after the workshops patch them up with salvaged parts, they never last long.", "wyr", f.leader.figure)
				await f.say("Aurora", "Nobody can manufacture the original alloys or refine the old fuel anymore. Every crawler on the road is running on whatever people can pull from places like this.", "aurora", null)
				await f.say("Wyr", "Looks like the far side is cut off by the wrecks. Let's cut through that gutted bus and see if we can cross over the roofs.", "wyr", f.leader.figure)
				await f.scene_end()
		"lift_room":
			if not FieldState.flag("forest_lift_seen"):
				FieldState.set_flag("forest_lift_seen")
				f.chatter([
					[f.party[1].figure if f.party.size() > 1 else f.leader.figure, "Whoa, an elevator crashed straight through the workshop roof! Let's check that lathe bench beside it."],
				])


# =============================================================================
# SHARED ARCHITECTURAL & INTERACTIVE HELPERS
# =============================================================================

func _solid_box(size: Vector3, pos: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = pos
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


## Invisible chasm edge curb: blocks walking off bottomless-pit islands while
## staying transparent to Winch-Hook line-of-sight raycasts.
func _pit_curb(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("pit_curb")
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	return body


## Ruined precast concrete apartment block shell with window cutouts, rebar, and creeping vines.
func _ruined_tower(pos: Vector3, size: Vector3, yaw := 0.0, rng: RandomNumberGenerator = null, vines := true) -> void:
	var n := Props.node(self, pos, yaw)
	Props.tbox(n, size, Vector3(0.0, size.y * 0.5, 0.0), C_CONCRETE, "concrete", Vector3.ZERO, true)
	var cols := maxi(1, int(size.x / 2.2))
	var floors := maxi(1, int(size.y / 2.4))
	for fy in floors:
		var wy := 1.4 + float(fy) * 2.35
		if wy + 0.6 > size.y:
			break
		for cx in cols:
			var wx := -size.x * 0.5 + (float(cx) + 0.5) * (size.x / float(cols))
			Props.box(n, Vector3(1.15, 1.15, 0.14), Vector3(wx, wy, size.z * 0.5 + 0.02), Color(0.11, 0.12, 0.13))
			Props.box(n, Vector3(1.15, 1.15, 0.14), Vector3(wx, wy, -size.z * 0.5 - 0.02), Color(0.11, 0.12, 0.13))
	Props.tbox(n, Vector3(size.x * 0.85, 0.35, size.z * 0.85), Vector3(0.0, size.y + 0.12, 0.0), C_CONCRETE_DARK, "concrete")
	for ri in 4:
		var rx := -size.x * 0.35 + float(ri) * (size.x * 0.23)
		var rz := (0.28 if ri % 2 == 0 else -0.28) * size.z
		var tilt := (rng.randf_range(-18.0, 18.0) if rng else 10.0)
		Props.cyl(n, 0.035, 0.035, 0.95, Vector3(rx, size.y + 0.52, rz), C_RUST, Vector3(tilt, 0.0, -tilt * 0.6), 5)
	if vines:
		Props.tbox(n, Vector3(size.x * 0.38, size.y * 0.68, 0.08), Vector3(-size.x * 0.22, size.y * 0.56, size.z * 0.5 + 0.06), C_VINE, "moss")
		Props.tbox(n, Vector3(size.x * 0.26, size.y * 0.52, 0.08), Vector3(size.x * 0.26, size.y * 0.42, -size.z * 0.5 - 0.06), C_MOSS, "moss")
	_solid_box(Vector3(size.x + 0.15, size.y, size.z + 0.15), pos + Vector3(0.0, size.y * 0.5, 0.0), yaw)


## Sparse gnarled tree growing out of cracked concrete (rare sight in Eremerth Stone Forest).
func _sparse_tree(pos: Vector3, height := 4.4) -> void:
	var t := Props.node(self, pos)
	Props.tcyl(t, 0.16, 0.28, height * 0.55, Vector3(0.0, height * 0.275, 0.0), C_BARK, "wood", Vector3(4.0, 0.0, -3.0), 7)
	Props.tcyl(t, 0.0, 1.45, height * 0.46, Vector3(0.0, height * 0.62, 0.0), C_PINE, "moss", Vector3.ZERO, 7)
	Props.tcyl(t, 0.0, 1.05, height * 0.38, Vector3(0.0, height * 0.84, 0.0), C_PINE.lightened(0.06), "moss", Vector3.ZERO, 7)
	_solid_box(Vector3(0.75, 2.4, 0.75), pos + Vector3(0.0, 1.2, 0.0))


## Walkable elevated concrete balcony / slab platform with solid collision and concrete columns.
func _platform(pos: Vector3, size: Vector3, color := C_CONCRETE_PALE, lethal_edges := false) -> void:
	var top_y := pos.y + size.y * 0.5
	var deck := Props.tbox(self, size, pos, color, "concrete")
	if top_y >= 1.5:
		deck.add_to_group("canopy")
		deck.set_meta("canopy_min_y", top_y)
	var b := CSGBox3D.new()
	b.size = size
	b.position = pos
	b.use_collision = true
	b.visible = false
	if top_y >= 1.5 and size.x >= 5.0 and size.z >= 5.0:
		b.add_to_group("battle_platform")
		b.set_meta("platform_rect", Rect2(pos.x - size.x * 0.5, pos.z - size.z * 0.5, size.x, size.z))
		b.set_meta("platform_y", top_y)
		b.set_meta("lethal_edges", lethal_edges)
	add_child(b)
	if top_y > 0.6:
		var col_h := maxf(pos.y - size.y * 0.5, 0.2)
		for sx: float in [-size.x * 0.40, size.x * 0.40]:
			for sz: float in [-size.z * 0.40, size.z * 0.40]:
				Props.tbox(self, Vector3(0.38, col_h, 0.38), Vector3(pos.x + sx, col_h * 0.5, pos.z + sz), C_CONCRETE_DARK, "concrete")




## Builds a walkable inclined concrete slab, collapsed stairwell ramp, or steel I-beam
## girder connecting bottom surface `a` to top surface `b`. The top walking surface
## passes cleanly through `a` and `b` with real sloped collision (walkable up to 50 deg).
func _slope_slab(a: Vector3, b: Vector3, width: float, thickness := 0.34,
		style := "concrete", col := C_CONCRETE_PALE) -> Node3D:
	var span := b - a
	var flat_len := Vector2(span.x, span.z).length()
	var total_len := span.length()
	if total_len < 0.1 or flat_len < 0.05:
		return null
	# Flat bridges sit 2 cm proud of adjoining concrete slabs to eliminate coplanar Z-fighting.
	var lift := 0.02 if absf(span.y) < 0.05 else 0.0
	var mid := (a + b) * 0.5 + Vector3(0.0, lift, 0.0)
	var yaw := atan2(-span.x, -span.z)
	var pitch := atan2(span.y, flat_len)
	var holder := Node3D.new()
	holder.position = mid
	holder.rotation = Vector3(pitch, yaw, 0.0)
	add_child(holder)
	# Visual walking deck (local -Y by thickness/2 so top surface is at local Y = 0).
	var tex := "metal" if style == "girder" else "concrete"
	Props.tbox(holder, Vector3(width, thickness, total_len), Vector3(0.0, -thickness * 0.5, 0.0), col, tex)
	if style == "girder":
		# Raised steel I-beam edge flanges & flush-above cross-ribs (no coplanar overlap).
		for sx: float in [-width * 0.46, width * 0.46]:
			Props.box(holder, Vector3(0.14, 0.22, total_len), Vector3(sx, 0.09, 0.0), C_RUST)
		var ribs := maxi(2, int(total_len / 1.8))
		for ri in ribs:
			var rz := -total_len * 0.45 + float(ri) * (total_len * 0.90 / float(maxi(ribs - 1, 1)))
			Props.box(holder, Vector3(width * 0.86, 0.024, 0.12), Vector3(0.0, 0.015, rz), C_STEEL)
	# Elevated girders/bridges (both ends above ground) dither when walking underneath.
	var low_y := minf(a.y, b.y)
	if low_y >= 1.5:
		holder.add_to_group("canopy")
		holder.set_meta("canopy_min_y", low_y)
	# Convex StaticBody3D BoxShape3D collider (never snags on CSG concave triangle seams).
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, thickness, total_len)
	cshape.shape = box
	cshape.position = Vector3(0.0, -thickness * 0.5, 0.0)
	body.add_child(cshape)
	holder.add_child(body)
	return holder


## Builds a textured building wall that smoothly fades transparent (`cut_away`)
## whenever the camera looks through it at the party walking inside, while keeping
## full solid collision.
func _cutaway_wall(pos: Vector3, size: Vector3, out_dir: Vector3,
		col := C_CONCRETE, tex := "concrete") -> MeshInstance3D:
	var m := Props.tbox(self, size, pos, col, tex, Vector3.ZERO, true)
	m.add_to_group("wall")
	m.set_meta("out", out_dir)
	_solid_box(size, pos)
	return m


## Quiet environmental storytelling inside enterable apartment ruins (toppled desks,
## cracked floor tile patches, rusted radiators) with solid collision on all debris.
func _apartment_interior(origin: Vector3, yaw := 0.0) -> void:
	var n := Props.node(self, origin, yaw)
	var rad := deg_to_rad(yaw)
	var xform := func(local: Vector3) -> Vector3:
		return origin + local.rotated(Vector3.UP, rad)
	# Cracked faded tile rug patch on the concrete floor.
	Props.box(n, Vector3(3.2, 0.02, 2.6), Vector3(0.0, 0.015, 0.0), Color(0.40, 0.42, 0.39))
	# Overturned wooden table / desk & scattered drawer.
	Props.tbox(n, Vector3(1.4, 0.14, 0.85), Vector3(-0.9, 0.44, -0.7), C_BARK, "wood", Vector3(24.0, 12.0, -68.0))
	_solid_box(Vector3(0.85, 0.90, 0.95), xform.call(Vector3(-0.9, 0.45, -0.7)), yaw + 12.0)
	Props.tbox(n, Vector3(0.55, 0.32, 0.45), Vector3(0.9, 0.16, -0.5), C_BARK.darkened(0.15), "wood", Vector3(0.0, 28.0, 0.0))
	_solid_box(Vector3(0.62, 0.40, 0.52), xform.call(Vector3(0.9, 0.20, -0.5)), yaw + 28.0)
	# Rusted wall radiator & fallen concrete chunk.
	Props.box(n, Vector3(0.95, 0.58, 0.18), Vector3(0.2, 0.36, -1.35), C_RUST)
	_solid_box(Vector3(1.0, 0.65, 0.28), xform.call(Vector3(0.2, 0.325, -1.35)), yaw)
	Props.tbox(n, Vector3(0.65, 0.42, 0.58), Vector3(-1.3, 0.21, 0.8), C_CONCRETE_DARK, "concrete", Vector3(8.0, 35.0, -12.0))
	_solid_box(Vector3(0.74, 0.50, 0.66), xform.call(Vector3(-1.3, 0.25, 0.8)), yaw + 35.0)




## Procedural pre-collapse rusted car husk for the sunken Old Parking Lot.
func _rusted_car(pos: Vector3, yaw_deg := 0.0, body_col := Color(0.42, 0.34, 0.28), add_col := true) -> void:
	var c := Props.node(self, pos, yaw_deg)
	# Lower chassis & hood/trunk.
	Props.tbox(c, Vector3(1.75, 0.62, 3.55), Vector3(0.0, 0.46, 0.0), body_col, "metal")
	# Passenger cabin & dark recessed windshield band.
	Props.tbox(c, Vector3(1.56, 0.52, 1.85), Vector3(0.0, 1.00, 0.12), body_col.darkened(0.12), "metal")
	Props.box(c, Vector3(1.60, 0.34, 1.50), Vector3(0.0, 1.00, 0.12), Color(0.10, 0.13, 0.15))
	# Four weathered rubber tires.
	for wx: float in [-0.84, 0.84]:
		for wz: float in [-1.12, 1.12]:
			Props.cyl(c, 0.30, 0.30, 0.22, Vector3(wx, 0.30, wz), Color(0.13, 0.13, 0.14), Vector3(0.0, 0.0, 90.0), 8)
	# Creeping moss/rust patch across the hood.
	Props.box(c, Vector3(0.95, 0.05, 0.85), Vector3(0.15, 0.79, -1.05), C_MOSS)
	if add_col:
		_solid_box(Vector3(1.9, 1.35, 3.7), pos + Vector3(0.0, 0.675, 0.0), yaw_deg)


## Industrial workshop steel shelving rack with parts crates & rusted canisters.
func _workshop_rack(pos: Vector3, yaw_deg := 0.0) -> void:
	var r := Props.node(self, pos, yaw_deg)
	for sx: float in [-1.05, 1.05]:
		for sz: float in [-0.32, 0.32]:
			Props.box(r, Vector3(0.08, 2.2, 0.08), Vector3(sx, 1.1, sz), C_STEEL)
	for sy: float in [0.55, 1.25, 1.95]:
		Props.tbox(r, Vector3(2.2, 0.07, 0.72), Vector3(0.0, sy, 0.0), C_RUST, "metal")
	Props.tbox(r, Vector3(0.65, 0.45, 0.55), Vector3(-0.55, 0.82, 0.0), C_BARK, "wood")
	Props.tbox(r, Vector3(0.55, 0.38, 0.50), Vector3(0.45, 1.48, 0.0), C_CONCRETE_DARK, "metal")
	Props.cyl(r, 0.16, 0.16, 0.38, Vector3(-0.35, 1.48, 0.0), C_GOLD.darkened(0.25), Vector3.ZERO, 8)
	_solid_box(Vector3(2.3, 2.2, 0.8), pos + Vector3(0.0, 1.1, 0.0), yaw_deg)




## Enterable gutted transit bus wreck: open rear/front doorway pass-through,
## cutaway west wall & canopy roof so the party stays clearly visible walking
## down the center aisle between crooked seat frames.
func _walkable_bus(center: Vector3, length := 8.6, width := 3.4, body_col := Color(0.32, 0.42, 0.44)) -> void:
	var half_l := length * 0.5
	var half_w := width * 0.5
	# Interior bus floor deck.
	Props.tbox(self, Vector3(width, 0.08, length), center + Vector3(0.0, 0.04, 0.0), C_CONCRETE_DARK, "metal")
	# East solid side wall & cutaway west side wall.
	Props.tbox(self, Vector3(0.24, 2.5, length), center + Vector3(half_w, 1.25, 0.0), body_col, "metal", Vector3.ZERO, true)
	_solid_box(Vector3(0.32, 2.5, length), center + Vector3(half_w, 1.25, 0.0))
	_cutaway_wall(center + Vector3(-half_w, 1.25, 0.0), Vector3(0.24, 2.5, length), Vector3(-1.0, 0.0, 0.0), body_col, "metal")
	# Canopy roof that dithers away while walking inside the bus.
	var roof := Props.tbox(self, Vector3(width + 0.35, 0.24, length + 0.2), center + Vector3(0.0, 2.58, 0.0), body_col.darkened(0.14), "metal")
	roof.add_to_group("canopy")
	roof.set_meta("canopy_min_y", center.y + 2.2)
	# Rusted passenger seat frames along both sides (leaves a clean 1.8m walking aisle).
	for sz_i in 4:
		var sz := -half_l + 1.4 + float(sz_i) * 1.9
		for sx: float in [-half_w + 0.55, half_w - 0.55]:
			Props.tbox(self, Vector3(0.62, 0.52, 0.52), center + Vector3(sx, 0.30, sz), C_RUST, "metal")
	# Four flat rubber tires outside the hull.
	for wx: float in [-half_w - 0.14, half_w + 0.14]:
		for wz: float in [-half_l + 1.5, half_l - 1.5]:
			Props.cyl(self, 0.42, 0.42, 0.26, center + Vector3(wx, 0.42, wz), Color(0.13, 0.13, 0.14), Vector3(0.0, 0.0, 90.0), 8)
	Props.light(self, center + Vector3(0.0, 2.0, 0.0), Color(0.84, 0.90, 0.86), 0.75, 8.5)


## Walkable fallen ceiling concrete/steel pipe spanning from `a` to `b` with a
## flat convex StaticBody3D walking strip along its top crown and flange rings.
func _walkable_pipe(a: Vector3, b: Vector3, radius := 0.82, walk_w := 1.70) -> Node3D:
	var span := b - a
	var flat_len := Vector2(span.x, span.z).length()
	var total_len := span.length()
	if total_len < 0.2 or flat_len < 0.1:
		return null
	var mid := (a + b) * 0.5
	var yaw := atan2(-span.x, -span.z)
	var pitch := atan2(span.y, flat_len)
	var holder := Node3D.new()
	holder.position = mid
	holder.rotation = Vector3(pitch, yaw, 0.0)
	add_child(holder)
	# Main cylindrical concrete/steel pipe barrel (crown sits at local Y = 0).
	Props.tcyl(holder, radius, radius, total_len, Vector3(0.0, -radius, 0.0), C_CONCRETE, "concrete", Vector3(90.0, 0.0, 0.0), 12)
	# Rusted steel pipe flange rings along its length.
	var rings := maxi(2, int(total_len / 2.6))
	for ri in rings:
		var rz := -total_len * 0.40 + float(ri) * (total_len * 0.80 / float(maxi(rings - 1, 1)))
		Props.cyl(holder, radius + 0.08, radius + 0.08, 0.18, Vector3(0.0, -radius, rz), C_RUST, Vector3(90.0, 0.0, 0.0), 12)
	# Subtle weathered top tread along the crown so players read it immediately as walkable.
	Props.tbox(holder, Vector3(walk_w * 0.72, 0.04, total_len), Vector3(0.0, 0.01, 0.0), C_CONCRETE_PALE, "concrete")
	if minf(a.y, b.y) >= 1.5:
		holder.add_to_group("canopy")
		holder.set_meta("canopy_min_y", minf(a.y, b.y))
	# Convex StaticBody3D walking deck matching the crown.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cshape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(walk_w, 0.36, total_len)
	cshape.shape = box
	cshape.position = Vector3(0.0, -0.18, 0.0)
	body.add_child(cshape)
	holder.add_child(body)
	return holder




## Seals non-path dead space with a weathered collapsed-building facade & rubble cap
## so players are guided along intentional S-curves, loops, and rewarding side pockets.
func _rubble_lockdown(pos: Vector3, size: Vector3, col := C_CONCRETE_DARK) -> void:
	Props.tbox(self, size, pos, col, "concrete", Vector3.ZERO, true)
	_solid_box(size, pos)
	# Subtle broken parapet / vine strip along the top edge so it reads as collapsed architecture.
	Props.tbox(self, Vector3(size.x * 0.85, 0.32, size.z * 0.85),
			pos + Vector3(0.0, size.y * 0.5 + 0.14, 0.0), C_CONCRETE, "concrete")


## Concrete storm-pipe arch rib framing underground tunnel corridors.
func _pipe_rib(pos: Vector3, span_x: float, height: float, yaw := 0.0) -> void:
	var r := Props.node(self, pos, yaw)
	Props.tbox(r, Vector3(0.65, height, 0.72), Vector3(-span_x * 0.5, height * 0.5, 0.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.tbox(r, Vector3(0.65, height, 0.72), Vector3(span_x * 0.5, height * 0.5, 0.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	var lintel := Props.tbox(r, Vector3(span_x + 0.65, 0.68, 0.78), Vector3(0.0, height + 0.2, 0.0), C_CONCRETE, "concrete")
	lintel.add_to_group("canopy")
	lintel.set_meta("canopy_min_y", pos.y + height - 0.2)
	Props.tbox(r, Vector3(0.55, 0.55, 0.70), Vector3(-span_x * 0.5 + 0.45, height - 0.35, 0.0), C_CONCRETE_DARK, "concrete", Vector3(0.0, 0.0, 45.0))
	Props.tbox(r, Vector3(0.55, 0.55, 0.70), Vector3(span_x * 0.5 - 0.45, height - 0.35, 0.0), C_CONCRETE_DARK, "concrete", Vector3(0.0, 0.0, -45.0))


## Builds a visible brass-ringed Winch-Hook anchor node in the "winch_anchor" group.
func _winch_anchor(anchor_pos: Vector3, anchor_kind: String, zip_to := Vector3.ZERO, on_winch := Callable(), reach := 10.5, max_dy := 3.4) -> Node3D:
	var a := Props.node(self, anchor_pos)
	a.name = "WinchAnchor"
	Props.tbox(a, Vector3(0.32, 0.52, 0.32), Vector3(0.0, -0.18, 0.0), C_STEEL, "metal")
	Props.cyl(a, 0.24, 0.24, 0.12, Vector3(0.0, 0.10, 0.0), C_GOLD, Vector3(90.0, 0.0, 0.0), 8)
	Props.glow(a, Vector3(0.18, 0.18, 0.18), Vector3(0.0, 0.10, 0.0), C_GOLD)
	a.add_to_group("winch_anchor")
	a.set_meta("kind", anchor_kind)
	a.set_meta("reach", reach)
	a.set_meta("max_dy", max_dy)
	if anchor_kind == "zip":
		a.set_meta("zip_to", zip_to)
	if on_winch.is_valid():
		a.set_meta("on_winch", on_winch)
	return a


static func overlook_relays_done() -> int:
	var n := 0
	for flag_name: String in OVERLOOK_RELAYS:
		if FieldState.flag(flag_name):
			n += 1
	return n


## Builds one of the 3 Winch-Hook Overlook Relays that unseal the final rooftop
## plaza. Requires close, same-level proximity so relays cannot be sniped from
## below or across rooms before reaching their balcony.
func _overlook_relay(base_pos: Vector3, flag_name: String, label: String, reach := 5.2) -> Node3D:
	var done := FieldState.flag(flag_name)
	var tower := Props.node(self, base_pos)
	tower.name = "OverlookRelay_" + flag_name
	Props.tbox(tower, Vector3(0.75, 1.35, 0.75), Vector3(0.0, 0.675, 0.0), C_STEEL, "metal")
	Props.cyl(tower, 0.16, 0.22, 0.95, Vector3(0.0, 1.75, 0.0), C_CONCRETE_DARK, Vector3.ZERO, 8)
	var lamp := Props.glow(tower, Vector3(0.38, 0.38, 0.38), Vector3(0.0, 2.35, 0.0), C_TEAL if done else C_SEAL_LOCKED)
	_solid_box(Vector3(0.85, 1.24, 0.85), base_pos + Vector3(0.0, 0.62, 0.0))
	var anchor := _winch_anchor(base_pos + Vector3(0.0, 1.35, 0.0), "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag(flag_name):
			return
		FieldState.set_flag(flag_name)
		Sfx.play("menu_confirm")
		if lamp and is_instance_valid(lamp):
			var lmat := lamp.material_override as StandardMaterial3D
			if lmat:
				lmat.albedo_color = C_TEAL
				lmat.emission = C_TEAL
		_refresh_seal_lamps()
		var count := overlook_relays_done()
		if count >= OVERLOOK_RELAYS.size():
			_open_north_seal_gate(true)
			f.show_message("%s released! All 3/3 Highway Relays restored—the Courtyard's north gate is open!" % label, 4.5)
		else:
			f.show_message("%s released! Overlook Seals: %d / 3." % [label, count], 4.0), reach, 1.35)
	if done:
		anchor.set_meta("disabled", true)
	return anchor


func _refresh_seal_lamps() -> void:
	for i in _seal_lamps.size():
		var lamp := _seal_lamps[i]
		if lamp == null or not is_instance_valid(lamp):
			continue
		var lit := i < OVERLOOK_RELAYS.size() and FieldState.flag(OVERLOOK_RELAYS[i])
		var lmat := lamp.material_override as StandardMaterial3D
		if lmat:
			var col := C_TEAL if lit else C_SEAL_LOCKED
			lmat.albedo_color = col
			lmat.emission = col


## Builds a live Architect Save Terminal (downloads full northern_forest layout to Surveyor's Slate).
func _forest_terminal(at: Vector3, yaw := 0.0, label_tag := "FOREST 01", entry := "from_terminal") -> void:
	terminal_entry = entry
	var t := Props.node(self, at, yaw)
	t.name = "ForestTerminal"
	Props.tbox(t, Vector3(0.95, 1.25, 0.72), Vector3(0.0, 0.625, 0.0), C_STEEL, "metal")
	Props.tbox(t, Vector3(0.84, 0.74, 0.56), Vector3(0.0, 1.62, -0.06), C_CONCRETE_DARK, "metal")
	_term_glass = Props.box(t, Vector3(0.62, 0.44, 0.06), Vector3(0.0, 1.66, 0.22), Color(0.05, 0.15, 0.11))
	_term_led = Props.glow(t, Vector3(0.10, 0.10, 0.06), Vector3(0.28, 1.38, 0.26), C_TEAL)
	screen = Label3D.new()
	screen.text = "> %s\n> ONLINE" % label_tag
	screen.font_size = 22
	screen.pixel_size = SCREEN_PIXEL
	screen.modulate = C_TEAL
	screen.outline_size = 0
	screen.shaded = false
	screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	screen.position = Vector3(-0.21, 1.80, 0.26)
	t.add_child(screen)
	_term_light = Props.light(t, Vector3(0.0, 1.65, 0.65), C_TEAL, 0.75, 4.5)
	_solid_box(Vector3(1.05, 2.0, 0.9), at + Vector3(0.0, 1.0, 0.0), yaw)
	var use_at := Props.node(t, Vector3(0.0, 0.0, 0.95))
	use_at.name = "TerminalUse"
	_examine(use_at, "Use", func(f: FieldScene):
		await _use_terminal(f))
	use_at.set_meta("save_terminal", true)


func _terminal_first_words(_f: FieldScene) -> void:
	pass


func _terminal_after_words(_f: FieldScene) -> void:
	pass


# =============================================================================
# ROOM 1 — FOREST TRAILHEAD (Cut Through a Collapsed Apartment Block)
# =============================================================================
func _build_trailhead(rng: RandomNumberGenerator) -> void:
	# Approach road turning from frontier dirt to shattered city avenue concrete.
	Props.tbox(self, Vector3(6.0, 0.02, 16.0), Vector3(0.0, 0.01, 13.0), C_DIRT, "dirt")
	Props.tbox(self, Vector3(8.4, 0.02, 26.0), Vector3(0.0, 0.014, -7.0), C_CONCRETE_DARK, "concrete")
	# Background ruined perimeter towers framing the skyline canyon.
	_ruined_tower(Vector3(-16.5, 0.0, 12.5), Vector3(7.5, 6.8, 7.0), 6.0, rng)
	_ruined_tower(Vector3(-16.5, 0.0, -13.5), Vector3(8.0, 7.6, 8.0), -5.0, rng)
	_ruined_tower(Vector3(16.5, 0.0, -13.5), Vector3(8.0, 7.2, 8.0), 7.0, rng)
	_sparse_tree(Vector3(-7.6, 0.0, 13.0), 4.8)
	_sparse_tree(Vector3(9.8, 0.0, -14.8), 4.3)

	# --- Massive Collapsed Facade Choking the Main Avenue (Z = +3.6, capped at Y = 2.00) ---
	# Impassable from ground level while staying cleanly underneath the Y = 2.4 Overpass & steel girder!
	# Once Tahba is defeated and the Frontier Crawler route opens, the right-hand section under the steel
	# footbridge is visibly breached so the Crawler can drive through without disrupting the upper bridge.
	if FieldState.flag("won_forest_tahba"):
		Props.tbox(self, Vector3(8.6, 1.95, 2.6), Vector3(-3.2, 0.975, 3.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		Props.tbox(self, Vector3(5.2, 1.55, 2.0), Vector3(-4.6, 0.85, 3.5), C_CONCRETE, "concrete", Vector3(-5.0, 8.0, 4.0), true)
		_solid_box(Vector3(8.8, 2.0, 2.8), Vector3(-3.2, 1.0, 3.6))
		# Pushed-aside rubble & bent rebar framing the Crawler's breach under the steel girder.
		Props.tbox(self, Vector3(1.4, 0.65, 1.6), Vector3(1.5, 0.32, 4.6), C_CONCRETE_PALE, "concrete", Vector3(8.0, -16.0, -12.0))
		Props.tbox(self, Vector3(1.3, 0.72, 1.5), Vector3(6.6, 0.36, 2.8), C_CONCRETE, "concrete", Vector3(-10.0, 22.0, 14.0))
		for rx: float in [-6.2, -4.6, 1.1, 6.5]:
			Props.cyl(self, 0.04, 0.04, 1.0, Vector3(rx, 1.35 if rx > 0.0 else 1.75, 4.4), C_RUST, Vector3(32.0, 0.0, -18.0), 5)
	else:
		Props.tbox(self, Vector3(14.2, 1.95, 2.6), Vector3(-0.4, 0.975, 3.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		Props.tbox(self, Vector3(5.2, 1.55, 2.0), Vector3(-4.6, 0.85, 3.5), C_CONCRETE, "concrete", Vector3(-5.0, 8.0, 4.0), true)
		Props.tbox(self, Vector3(4.6, 1.55, 1.9), Vector3(4.4, 0.85, 3.8), C_CONCRETE_PALE, "concrete", Vector3(6.0, -7.0, -4.0), true)
		for rx: float in [-6.2, -4.6, 4.8, 6.2]:
			Props.cyl(self, 0.04, 0.04, 1.1, Vector3(rx, 1.75, 4.5), C_RUST, Vector3(24.0, 0.0, -10.0), 5)
		_solid_box(Vector3(14.8, 2.0, 2.8), Vector3(-0.2, 1.0, 3.6))

	# --- Enterable East Apartment Block ("Block 4B", X = +7.5..+18.5, Z = -6.0..+10.5) ---
	# Ground-floor lobby floor & interior storytelling props.
	Props.tbox(self, Vector3(11.0, 0.03, 16.5), Vector3(13.0, 0.015, 2.25), C_CONCRETE, "concrete")
	_apartment_interior(Vector3(11.2, 0.0, 5.8), 15.0)
	# Outer east & north structural walls (solid).
	Props.tbox(self, Vector3(0.65, 5.2, 16.8), Vector3(18.5, 2.6, 2.25), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.75, 5.2, 16.8), Vector3(18.5, 2.6, 2.25))
	Props.tbox(self, Vector3(11.4, 5.2, 0.65), Vector3(13.0, 2.6, -6.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(11.4, 5.2, 0.75), Vector3(13.0, 2.6, -6.0))
	# Cutaway south lobby facade (leaves a wide busted doorway at X = +8.5..+12.2, Z = +10.5).
	_cutaway_wall(Vector3(15.6, 2.6, 10.5), Vector3(5.8, 5.2, 0.6), Vector3(0.0, 0.0, 1.0), C_CONCRETE)
	# West wall separating Block 4B from the avenue (leaves ground floor closed, 2nd floor blown open at Z = +1.0..+4.2!).
	_cutaway_wall(Vector3(7.5, 2.6, 7.4), Vector3(0.6, 5.2, 6.2), Vector3(-1.0, 0.0, 0.0), C_CONCRETE)
	_cutaway_wall(Vector3(7.5, 1.0, 2.5), Vector3(0.6, 2.0, 3.8), Vector3(-1.0, 0.0, 0.0), C_CONCRETE_DARK)
	_cutaway_wall(Vector3(7.5, 2.6, -2.6), Vector3(0.6, 5.2, 6.8), Vector3(-1.0, 0.0, 0.0), C_CONCRETE)
	# Hanging vines & broken doorway lintel over the south entrance.
	Props.tbox(self, Vector3(4.2, 0.65, 0.75), Vector3(10.3, 3.6, 10.5), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(1.6, 2.4, 0.12), Vector3(12.2, 2.8, 10.85), C_VINE, "moss")
	Props.light(self, Vector3(12.5, 3.6, 5.5), Color(0.86, 0.90, 0.84), 1.0, 11.0)

	# Collapsed concrete stairwell ramp rising smoothly inside Block 4B (Y = 0.0 -> 2.4).
	_slope_slab(Vector3(15.2, 0.0, 7.6), Vector3(15.2, 2.4, -0.4), 3.4, 0.36, "concrete", C_CONCRETE_PALE)
	# Block 4B 2nd-Floor Gutted Apartment Landing (Y = 2.4, X = +7.5..+18.0, Z = -5.6..+4.5).
	_platform(Vector3(12.8, 2.22, -3.0), Vector3(10.4, 0.36, 5.2), C_CONCRETE_PALE)
	_platform(Vector3(10.2, 2.22, 2.0), Vector3(5.4, 0.36, 5.2), C_CONCRETE_PALE)
	_apartment_interior(Vector3(10.8, 2.4, -3.2), -20.0)

	# --- Walkable Steel I-Beam Girder Bridging Out the Blown-Out 2nd-Floor Window! ---
	_slope_slab(Vector3(7.6, 2.4, 2.5), Vector3(2.2, 2.4, 2.5), 2.3, 0.30, "girder", C_STEEL)
	# Central Collapsed Overpass Slab perched atop the choked avenue (Y = 2.4).
	_platform(Vector3(-0.4, 2.22, 2.5), Vector3(5.6, 0.36, 5.4), C_CONCRETE)
	# Manual Roadblock Crank on the Overpass (lifts the north bulkhead gate).
	var crank_pos := Vector3(-1.8, 2.4, 3.6)
	Props.tbox(self, Vector3(0.55, 0.95, 0.55), crank_pos + Vector3(0.0, 0.475, 0.0), C_STEEL, "metal")
	var crank_led := Props.glow(self, Vector3(0.22, 0.22, 0.22), crank_pos + Vector3(0.0, 1.05, 0.0),
			C_TEAL if FieldState.flag("forest_trailhead_gate_open") else C_GOLD)
	_solid_box(Vector3(0.65, 1.1, 0.65), crank_pos + Vector3(0.0, 0.55, 0.0))
	var crank_use := Props.node(self, crank_pos + Vector3(0.85, 0.0, 0.0))
	_examine(crank_use, "Pull" if not FieldState.flag("forest_trailhead_gate_open") else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_trailhead_gate_open"):
			f.show_message("The roadblock counterweight is already raised.", 2.5)
			return
		FieldState.set_flag("forest_trailhead_gate_open")
		Sfx.play("menu_confirm")
		_open_trail_gate(true)
		if crank_led and is_instance_valid(crank_led):
			var lmat := crank_led.material_override as StandardMaterial3D
			if lmat:
				lmat.albedo_color = C_TEAL
				lmat.emission = C_TEAL
		f.show_message("Counterweight released! The northern roadblock lifted.", 3.5))
	# Walkable sheared-off concrete facade ramp descending onto the NORTH side of the choked avenue!
	_slope_slab(Vector3(-0.5, 0.0, -6.4), Vector3(-0.5, 2.4, -0.2), 3.2, 0.34, "concrete", C_CONCRETE_PALE)

	# --- Enterable West Building & High Balcony (Winch-Hook Backtracking + Floor-Hole Drop!) ---
	# Ground-floor barred utility room (X = -15.0..-7.6, Z = -5.5..+2.0): visible through iron bars!
	Props.tbox(self, Vector3(7.6, 0.03, 7.6), Vector3(-11.3, 0.015, -1.75), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(0.65, 5.2, 7.8), Vector3(-15.1, 2.6, -1.75), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.75, 5.2, 7.8), Vector3(-15.1, 2.6, -1.75))
	Props.tbox(self, Vector3(7.8, 5.2, 0.65), Vector3(-11.3, 2.6, -5.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(7.8, 5.2, 0.75), Vector3(-11.3, 2.6, -5.6))
	_cutaway_wall(Vector3(-11.3, 2.6, 2.1), Vector3(7.8, 5.2, 0.55), Vector3(0.0, 0.0, 1.0), C_CONCRETE_DARK)
	# Barred east gate on the ground floor — unbolted from INSIDE after dropping through the balcony floor!
	_trail_util_gate = Props.node(self, Vector3(-7.6, 0.0, -1.75))
	for bi in 6:
		var bz := -3.0 + float(bi) * 1.2
		Props.cyl(_trail_util_gate, 0.06, 0.06, 2.4, Vector3(0.0, 1.2, bz), C_RUST, Vector3.ZERO, 6)
	_trail_util_gate_solid = _solid_box(Vector3(0.55, 2.4, 7.2), Vector3(-7.6, 1.2, -1.75))
	if FieldState.flag("forest_trailhead_util_open"):
		_open_trail_util_gate(false)
	var unbolt_use := Props.node(self, Vector3(-8.6, 0.0, -1.75))
	_examine(unbolt_use, "Unbolt" if not FieldState.flag("forest_trailhead_util_open") else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_trailhead_util_open"):
			f.show_message("The utility room bars are already lowered.", 2.2)
			return
		if f.leader == null or f.leader.global_position.x > -7.85 or f.leader.global_position.y > 1.2:
			f.show_message("The latch bolt is on the inside of the bars.", 2.4)
			return
		FieldState.set_flag("forest_trailhead_util_open")
		Sfx.play("menu_confirm")
		_open_trail_util_gate(true)
		f.show_message("Unbolted the rusted bars from the inside!", 3.2))
	_chest("forest_trailhead_util_chest", Vector3(-13.4, 0.0, -3.6), 90.0, {"marks": 110, "pouch": {"Ether": 1}})

	# West 2nd-Floor Balcony (Y = 2.4): Zip across from the Overpass with Winch-Hook!
	_platform(Vector3(-11.2, 2.22, -1.6), Vector3(7.2, 0.36, 7.2), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-7.6, 2.85, 0.4), "zip", Vector3(-9.4, 2.4, 0.4), Callable(), 8.8, 1.4)
	# One-way drop through an open broken steel service grate into the barred utility room below!
	var grate_at := Vector3(-10.2, 2.41, -3.4)
	Props.box(self, Vector3(1.56, 0.04, 1.56), grate_at, Color(0.05, 0.06, 0.07))
	# Heavy rusted iron grate frame & snapped/bent bars jutting inward so it clearly reads as a drop-in shaft.
	Props.tbox(self, Vector3(1.76, 0.09, 0.12), grate_at + Vector3(0.0, 0.03, -0.78), C_RUST, "metal")
	Props.tbox(self, Vector3(1.76, 0.09, 0.12), grate_at + Vector3(0.0, 0.03, 0.78), C_RUST, "metal")
	Props.tbox(self, Vector3(0.12, 0.09, 1.76), grate_at + Vector3(-0.78, 0.03, 0.0), C_RUST, "metal")
	Props.tbox(self, Vector3(0.12, 0.09, 1.76), grate_at + Vector3(0.78, 0.03, 0.0), C_RUST, "metal")
	Props.cyl(self, 0.035, 0.035, 0.65, grate_at + Vector3(-0.46, 0.14, -0.45), C_STEEL, Vector3(48.0, 12.0, 22.0), 5)
	Props.cyl(self, 0.035, 0.035, 0.58, grate_at + Vector3(0.48, 0.12, -0.22), C_STEEL, Vector3(-35.0, -18.0, -40.0), 5)
	Props.cyl(self, 0.035, 0.035, 0.62, grate_at + Vector3(-0.36, 0.10, 0.48), C_RUST, Vector3(-52.0, 8.0, 16.0), 5)
	FieldLedge.make(self, Vector3(-10.2, 2.4, -2.6), Vector3(-10.2, 0.0, -3.4), false)
	FieldLedge.make(self, Vector3(-8.2, 2.4, 1.2), Vector3(-5.8, 0.0, 1.2), false)
	_chest("forest_trailhead_balcony_chest", Vector3(-12.6, 2.4, -2.6), 90.0, {"item": "crawler_compass", "marks": 80})
	_overlook_relay(Vector3(-12.8, 2.4, 0.8), "forest_relay_1", "Trailhead Relay (1/3)", 5.2)

	# --- Path Lock-Down: Seal Dead Perimeter Corners to Enforce Tight S-Curve Pacing ---
	# SW dead corner (extends flush to Z = 2.3 against the West Building & collapsed facade so no pocket forms).
	_rubble_lockdown(Vector3(-13.8, 2.2, 12.15), Vector3(16.4, 4.4, 19.7), C_CONCRETE_DARK)
	# SE dead corner behind Block 4B's south-east facade (cannot squeeze around outside of Block 4B).
	_rubble_lockdown(Vector3(17.8, 2.2, 16.4), Vector3(8.4, 4.4, 11.2), C_CONCRETE_DARK)
	_rubble_lockdown(Vector3(20.4, 2.2, 2.2), Vector3(3.6, 4.4, 17.6), C_CONCRETE_DARK)
	# NE dead corner behind Block 4B's north wall (frames north roadblock corridor cleanly at X=-4.8..+4.8).
	_rubble_lockdown(Vector3(13.6, 2.2, -14.2), Vector3(16.8, 4.4, 15.6), C_CONCRETE_DARK)
	# NW dead corner behind West Building's north wall (keeps barred utility room & balcony intact).
	_rubble_lockdown(Vector3(-13.8, 2.2, -14.0), Vector3(16.4, 4.4, 16.0), C_CONCRETE_DARK)
	_rubble_lockdown(Vector3(-18.8, 2.2, -1.6), Vector3(6.6, 4.4, 11.2), C_CONCRETE_DARK)

	# --- North Roadblock Gate framing Door_courtyard ---
	for gx: float in [-4.4, 4.4]:
		Props.tbox(self, Vector3(1.1, 3.8, 1.1), Vector3(gx, 1.9, -19.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.1, 3.8, 1.1), Vector3(gx, 1.9, -19.0))
	_trail_gate = Props.node(self, Vector3(0.0, 0.0, -19.0))
	Props.tbox(_trail_gate, Vector3(7.8, 3.4, 0.65), Vector3(0.0, 1.7, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_trail_gate_solid = _solid_box(Vector3(7.8, 3.4, 0.75), Vector3(0.0, 1.7, -19.0))
	if FieldState.flag("forest_trailhead_gate_open"):
		_open_trail_gate(false)
	Props.lantern(self, Vector3(-3.6, 0.0, -17.5), 2.2)
	Props.lantern(self, Vector3(3.6, 0.0, 17.5), 2.2)


func _open_trail_gate(animate: bool) -> void:
	if _trail_gate_solid and is_instance_valid(_trail_gate_solid):
		_trail_gate_solid.use_collision = false
	if _trail_gate and is_instance_valid(_trail_gate):
		if animate:
			var tw := _trail_gate.create_tween()
			tw.tween_property(_trail_gate, "position:y", 3.3, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_trail_gate.position.y = 3.3


func _open_trail_util_gate(animate: bool) -> void:
	if _trail_util_gate_solid and is_instance_valid(_trail_util_gate_solid):
		_trail_util_gate_solid.use_collision = false
	if _trail_util_gate and is_instance_valid(_trail_util_gate):
		# Retract downward into the slab so bars never poke up through the 2nd-floor balcony!
		if animate:
			var tw := _trail_util_gate.create_tween()
			tw.tween_property(_trail_util_gate, "position:y", -2.35, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_trail_util_gate.position.y = -2.35


# =============================================================================
# ROOM 2 — COLLAPSED COURTYARD (Multi-Layered Ruined Atrium & Overhead Girder)
# =============================================================================
func _build_courtyard(rng: RandomNumberGenerator) -> void:
	# Plaza concrete slabs & cracked dry fountain basin in the center.
	Props.tbox(self, Vector3(26.0, 0.02, 26.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(8.0, 0.02, 16.0), Vector3(0.0, 0.014, 16.0), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(16.0, 0.02, 7.0), Vector3(-16.0, 0.014, 0.0), C_CONCRETE, "concrete")
	Props.tcyl(self, 3.2, 3.4, 0.55, Vector3(0.0, 0.275, 0.0), C_CONCRETE_PALE, "concrete", Vector3.ZERO, 10)
	_solid_box(Vector3(5.6, 1.0, 5.6), Vector3(0.0, 0.5, 0.0))
	_sparse_tree(Vector3(0.0, 0.45, 0.0), 5.2)
	# Cracked courtyard concrete benches & leaning streetlamp posts.
	for bx: float in [-5.4, 5.4]:
		Props.tbox(self, Vector3(0.85, 0.48, 2.4), Vector3(bx, 0.24, 6.2), C_CONCRETE_PALE, "concrete", Vector3(0.0, 6.0 if bx > 0 else -8.0, 0.0))
		_solid_box(Vector3(0.9, 0.6, 2.5), Vector3(bx, 0.3, 6.2))
	_forest_terminal(Vector3(4.6, 0.0, 2.2), -25.0, "EREMERTH 01")

	# Framing background towers on NE, NW & SE corners.
	_ruined_tower(Vector3(-18.5, 0.0, -18.0), Vector3(8.0, 8.0, 8.0), 4.0, rng)
	_ruined_tower(Vector3(18.0, 0.0, -17.0), Vector3(9.0, 8.2, 8.5), -5.0, rng)
	_ruined_tower(Vector3(18.5, 0.0, 16.5), Vector3(8.5, 6.8, 8.0), 6.0, rng)

	# --- West Storm-Drain Tunnel Arch & Flood Grate (opened from NW Control Overlook) ---
	_pipe_rib(Vector3(-20.0, 0.0, 0.0), 6.2, 4.2, 90.0)
	_court_grate = Props.node(self, Vector3(-20.0, 0.0, 0.0))
	Props.tbox(_court_grate, Vector3(0.55, 3.8, 5.8), Vector3(0.0, 1.9, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_court_grate_solid = _solid_box(Vector3(0.65, 3.8, 6.0), Vector3(-20.0, 1.9, 0.0))
	if FieldState.flag("forest_courtyard_pipes_open"):
		_open_courtyard_grate(false)
	Props.lantern(self, Vector3(-18.2, 0.0, -3.4), 2.1)

	# --- First-Pass Multi-Layer Traversal: Enter SW Corner Café -> Ramp Up -> Overhead Girder Over the Tunnel -> NW Control Booth ---
	# Enterable SW Corner Apartment Lobby (X = -19.0..-11.0, Z = +7.5..+17.5).
	Props.tbox(self, Vector3(8.0, 0.03, 10.0), Vector3(-15.0, 0.015, 12.5), C_CONCRETE, "concrete")
	_apartment_interior(Vector3(-13.2, 0.0, 13.8), -12.0)
	Props.tbox(self, Vector3(0.65, 5.2, 10.2), Vector3(-19.0, 2.6, 12.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.75, 5.2, 10.2), Vector3(-19.0, 2.6, 12.5))
	_cutaway_wall(Vector3(-15.0, 2.6, 17.5), Vector3(8.2, 5.2, 0.6), Vector3(0.0, 0.0, 1.0), C_CONCRETE)
	# East lobby wall leaves a wide blown-out entrance at Z = +11.2..+15.4 facing the courtyard.
	_cutaway_wall(Vector3(-11.0, 2.6, 9.2), Vector3(0.6, 5.2, 3.6), Vector3(1.0, 0.0, 0.0), C_CONCRETE)
	Props.tbox(self, Vector3(0.75, 0.65, 4.4), Vector3(-11.0, 3.6, 13.3), C_CONCRETE_DARK, "concrete")
	Props.light(self, Vector3(-14.5, 3.6, 13.0), Color(0.86, 0.90, 0.84), 0.95, 10.0)

	# Tilted concrete slab ramp rising inside the SW building flush to the 2nd-story landing edge (Z = 8.3, Y = 2.4).
	_slope_slab(Vector3(-15.8, 0.0, 15.5), Vector3(-15.8, 2.4, 8.3), 3.4, 0.36, "concrete", C_CONCRETE_PALE)
	_platform(Vector3(-15.5, 2.22, 6.2), Vector3(6.6, 0.36, 4.2), C_CONCRETE_PALE)

	# Overhead Steel I-Beam Girder spanning RIGHT ABOVE the locked western storm-drain arch!
	# You walk over the tunnel roof at Y = 2.4 looking down at the plaza and CourtyardBrute below.
	_slope_slab(Vector3(-15.5, 2.4, 4.25), Vector3(-15.5, 2.4, -4.65), 2.5, 0.28, "girder", C_STEEL)
	# West-North Ruined Terrace (Y = 2.4, X = -17.6..-11.6, Z = -9.0..-4.6; leaves ground Z=-10.5 clear for Cistern door).
	_platform(Vector3(-14.6, 2.22, -6.8), Vector3(6.0, 0.36, 4.6), C_CONCRETE_PALE)
	# Sheared-off apartment gap hop (`FieldLedge`) to the NW Control Overlook Slab!
	_platform(Vector3(-7.6, 2.22, -14.5), Vector3(6.6, 0.36, 5.4), C_CONCRETE)
	_apartment_interior(Vector3(-6.2, 2.4, -14.8), 25.0)
	FieldLedge.make(self, Vector3(-12.4, 2.4, -8.6), Vector3(-10.0, 2.4, -12.4), true)
	# Quick one-way drop-down back to the north courtyard floor.
	FieldLedge.make(self, Vector3(-4.6, 2.4, -14.5), Vector3(-2.4, 0.0, -14.5), false)
	var valve_pos := Vector3(-8.4, 2.4, -15.6)
	Props.tbox(self, Vector3(0.60, 0.95, 0.60), valve_pos + Vector3(0.0, 0.475, 0.0), C_STEEL, "metal")
	Props.cyl(self, 0.34, 0.34, 0.08, valve_pos + Vector3(0.0, 1.05, 0.0), C_RUST, Vector3.ZERO, 8)
	var valve_led := Props.glow(self, Vector3(0.22, 0.22, 0.22), valve_pos + Vector3(0.0, 1.18, 0.0),
			C_TEAL if FieldState.flag("forest_courtyard_pipes_open") else C_GOLD)
	_solid_box(Vector3(0.7, 1.1, 0.7), valve_pos + Vector3(0.0, 0.55, 0.0))
	var valve_use := Props.node(self, valve_pos + Vector3(0.0, 0.0, 0.95))
	_examine(valve_use, "Turn" if not FieldState.flag("forest_courtyard_pipes_open") else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_courtyard_pipes_open"):
			f.show_message("The storm-drain grate is already open.", 2.5)
			return
		FieldState.set_flag("forest_courtyard_pipes_open")
		Sfx.play("menu_confirm")
		_open_courtyard_grate(true)
		if valve_led and is_instance_valid(valve_led):
			var lmat := valve_led.material_override as StandardMaterial3D
			if lmat:
				lmat.albedo_color = C_TEAL
				lmat.emission = C_TEAL
		f.show_message("Storm-drain valve turned! The western pipe tunnel grate lifted.", 3.5))

	# Seal the concrete retaining wall between the Storm Drain arch (Z=0) and Cistern arch (Z=-10.5)
	# so no green exterior void peeks between the two portals.
	Props.tbox(self, Vector3(1.1, 4.4, 4.8), Vector3(-20.0, 2.2, -5.25), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(1.2, 4.4, 4.8), Vector3(-20.0, 2.2, -5.25))

	# --- West-North Cistern Shortcut Arch (unlocked from Sub-Cellar Cistern) ---
	_pipe_rib(Vector3(-20.0, 0.0, -10.5), 5.6, 4.0, 90.0)
	_court_cistern_gate = Props.node(self, Vector3(-20.0, 0.0, -10.5))
	Props.tbox(_court_cistern_gate, Vector3(0.55, 3.6, 5.2), Vector3(0.0, 1.8, 0.0), C_STEEL, "corrugated", Vector3.ZERO, true)
	_court_cistern_gate_solid = _solid_box(Vector3(0.65, 3.6, 5.4), Vector3(-20.0, 1.8, -10.5))
	if FieldState.flag("forest_cistern_shortcut_open"):
		_court_cistern_gate_solid.use_collision = false
		_court_cistern_gate.position.y = 3.5

	# --- Path Lock-Down: Seal Dead Perimeter Margins Outside Active Routes & Side Alcoves ---
	# Far SW dead strip behind the enterable SW Corner Lobby (cannot walk behind its west/south walls).
	_rubble_lockdown(Vector3(-21.8, 2.2, 14.0), Vector3(4.8, 4.4, 20.0), C_CONCRETE_DARK)
	_rubble_lockdown(Vector3(-14.5, 2.2, 21.0), Vector3(18.0, 4.4, 6.0), C_CONCRETE_DARK)
	# Far SE dead corner behind the SE supply alcove (keeps chest at (11.6, 0, 12.4) in a tight pocket).
	_rubble_lockdown(Vector3(19.6, 2.2, 15.2), Vector3(8.8, 4.4, 17.6), C_CONCRETE_DARK)
	_rubble_lockdown(Vector3(10.6, 2.2, 19.6), Vector3(10.4, 4.4, 8.8), C_CONCRETE_DARK)
	# Far NW dead corner behind the NW Control Overlook & north of the Cistern shortcut arch.
	_rubble_lockdown(Vector3(-17.8, 2.2, -19.2), Vector3(12.4, 4.4, 9.6), C_CONCRETE_DARK)
	# Far NE outer perimeter behind the traversable NE Annex Building.
	_rubble_lockdown(Vector3(15.2, 2.2, -20.6), Vector3(19.2, 4.4, 6.8), C_CONCRETE_DARK)

	# --- North Highway Seal Bulkhead + 3-Lamp Control Relay Panel ---
	for gx: float in [-4.5, 4.5]:
		Props.tbox(self, Vector3(1.1, 4.2, 1.2), Vector3(gx, 2.1, -21.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.1, 4.2, 1.2), Vector3(gx, 2.1, -21.2))
	Props.tbox(self, Vector3(10.2, 0.65, 1.3), Vector3(0.0, 4.15, -21.2), C_CONCRETE, "concrete")
	_north_seal_gate = Props.node(self, Vector3(0.0, 0.0, -21.2))
	Props.tbox(_north_seal_gate, Vector3(7.8, 3.7, 0.75), Vector3(0.0, 1.85, 0.0), C_STEEL, "corrugated", Vector3.ZERO, true)
	_north_seal_gate_solid = _solid_box(Vector3(7.8, 3.7, 0.85), Vector3(0.0, 1.85, -21.2))
	_seal_lamps.clear()
	for li in 3:
		var lx := -1.8 + float(li) * 1.8
		var lit := FieldState.flag(OVERLOOK_RELAYS[li])
		var lamp := Props.glow(self, Vector3(0.38, 0.38, 0.18), Vector3(lx, 4.15, -20.52), C_TEAL if lit else C_SEAL_LOCKED)
		_seal_lamps.append(lamp)
	if overlook_relays_done() >= 3:
		_open_north_seal_gate(false)
	else:
		var north_note := Props.node(self, Vector3(0.0, 0.0, -19.6))
		_examine(north_note, "Inspect", func(f: FieldScene):
			var done := overlook_relays_done()
			if done >= 3:
				_open_north_seal_gate(true)
				await f.say("Aurora", "All three highway control relays are online! The north road to the upper terraces is open.", "aurora", null)
			else:
				await f.say("Aurora", "The old northern highway gate: %d of 3 control relays lit. Pull all three relays with the Winch-Hook to restore power and open the road north." % done, "aurora", null))

	# --- Traversable NE Collapsed Building Roof (Y = 2.6) -> Ledge Hop -> East Apartment Wing ---
	# Zip onto the NE building's south roof lip from the plaza, walk round its penthouse core,
	# and hop across to the East Balcony for Relay #2 and the Ironwood Cuirass!
	_platform(Vector3(12.4, 2.42, -12.2), Vector3(13.6, 0.36, 9.6), C_CONCRETE)
	# Central stairwell penthouse block on the NE roof (creates a perimeter walk-around).
	Props.tbox(self, Vector3(6.2, 2.4, 4.4), Vector3(13.2, 3.8, -12.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(6.4, 2.4, 4.6), Vector3(13.2, 3.8, -12.8))
	Props.tbox(self, Vector3(1.8, 2.0, 0.12), Vector3(11.6, 3.7, -10.52), C_VINE, "moss")
	# Brass Winch-Hook zip anchor mounted on the SW corner of the NE building roof.
	_winch_anchor(Vector3(8.6, 3.05, -7.7), "zip", Vector3(9.4, 2.6, -9.2), Callable(), 10.5, 3.2)
	# Two-way gap hop (`FieldLedge`) from NE building south deck across to the East Apartment Wing!
	FieldLedge.make(self, Vector3(16.8, 2.6, -8.2), Vector3(16.8, 2.6, -4.6), true)

	# --- Elevated East Apartment Wing & Balcony (Y = 2.6: Relay #2) ---
	_platform(Vector3(17.5, 2.42, 0.0), Vector3(7.2, 0.36, 10.2), C_CONCRETE_PALE)
	_apartment_interior(Vector3(17.2, 2.6, 2.6), 90.0)
	# Broken balcony guardrail segments along the west lip of the East Wing.
	for rz: float in [-3.4, 3.2]:
		Props.box(self, Vector3(0.14, 0.85, 2.6), Vector3(14.0, 3.02, rz), C_RUST)
	FieldLedge.make(self, Vector3(14.6, 2.6, 4.2), Vector3(12.2, 0.0, 4.2), false)
	_overlook_relay(Vector3(19.0, 2.6, -2.4), "forest_relay_2", "Courtyard Relay (2/3)", 5.2)
	_chest("forest_courtyard_east_balcony_chest", Vector3(18.6, 2.6, 3.2), -90.0, {"item": "ironwood_cuirass"})
	# Ground-floor ruined SE supply alcove beneath the leaning tower.
	Props.tbox(self, Vector3(4.2, 2.8, 0.45), Vector3(11.6, 1.4, 14.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(4.2, 2.8, 0.55), Vector3(11.6, 1.4, 14.2))
	_chest("forest_courtyard_se_chest", Vector3(11.6, 0.0, 12.4), -45.0, {"marks": 140, "pouch": {"Ether": 1}})


func _open_north_seal_gate(animate: bool) -> void:
	if _north_seal_gate_solid and is_instance_valid(_north_seal_gate_solid):
		_north_seal_gate_solid.use_collision = false
	if _north_seal_gate and is_instance_valid(_north_seal_gate):
		if animate:
			var tw := _north_seal_gate.create_tween()
			tw.tween_property(_north_seal_gate, "position:y", 3.6, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_north_seal_gate.position.y = 3.6


func _open_courtyard_grate(animate: bool) -> void:
	if _court_grate_solid and is_instance_valid(_court_grate_solid):
		_court_grate_solid.use_collision = false
	if _court_grate and is_instance_valid(_court_grate):
		if animate:
			var tw := _court_grate.create_tween()
			tw.tween_property(_court_grate, "position:y", 3.6, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_court_grate.position.y = 3.6


# =============================================================================
# ROOM 3 — DESTROYED STORM DRAIN (Enclosed Concrete Culvert, Daylight Breach & Catwalk)
# =============================================================================
func _build_pipes() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).sub_name = "Destroyed Storm Drain"

	# --- Enclosed Concrete Culvert Floor & Sunken Runoff Troughs ---
	# Main E-W storm channel (Z = -2.4..+6.6) and N-S northern outfall branch (X = -6.4..+2.4).
	Props.tbox(self, Vector3(44.0, 0.02, 9.2), Vector3(0.0, 0.01, 2.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(9.0, 0.02, 22.0), Vector3(-2.0, 0.014, -7.0), C_CONCRETE_DARK, "concrete")
	# Dry raised concrete side curbs flanking a central runoff water channel.
	Props.tbox(self, Vector3(42.0, 0.016, 2.2), Vector3(0.0, 0.018, 2.0), C_WATER, "metal")
	Props.tbox(self, Vector3(2.2, 0.016, 18.0), Vector3(-2.0, 0.020, -8.0), C_WATER, "metal")

	# --- Solid Underground Retaining Walls Enclosing the Subterranean Chamber ---
	# North-East & North-West earthen concrete bulkheads framing the T-junction.
	_solid_box(Vector3(16.0, 4.4, 16.0), Vector3(13.5, 2.2, -10.5))
	Props.tbox(self, Vector3(16.0, 4.4, 16.0), Vector3(13.5, 2.2, -10.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	# --- Enterable NW Culvert Hole & Hidden Overflow Chamber (carved inside X=-22.5..-8.5, Z=-18.5..-2.5) ---
	# Walk straight into the open concrete outfall at X = -12.5, Z = -2.5 to discover a hidden maintenance vault!
	Props.tbox(self, Vector3(2.6, 0.02, 6.4), Vector3(-12.5, 0.014, -5.5), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(8.4, 0.02, 7.4), Vector3(-14.5, 0.014, -12.0), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(1.4, 0.018, 12.0), Vector3(-12.5, 0.020, -4.8), C_WATER, "metal")
	Props.tbox(self, Vector3(4.6, 0.018, 2.4), Vector3(-15.5, 0.020, -13.2), C_WATER, "metal")
	# Solid outer perimeter walls of the NW bulkhead (west, east, north).
	_solid_box(Vector3(4.0, 4.4, 16.0), Vector3(-20.5, 2.2, -10.5))
	Props.tbox(self, Vector3(4.0, 4.4, 16.0), Vector3(-20.5, 2.2, -10.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(2.0, 4.4, 16.0), Vector3(-9.5, 2.2, -10.5))
	Props.tbox(self, Vector3(2.0, 4.4, 16.0), Vector3(-9.5, 2.2, -10.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(8.0, 4.4, 3.0), Vector3(-14.5, 2.2, -17.0))
	Props.tbox(self, Vector3(8.0, 4.4, 3.0), Vector3(-14.5, 2.2, -17.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	# Cutaway south bulkhead walls flanking the open hole (solid from outside; fade cleanly once you step inside!).
	_cutaway_wall(Vector3(-16.1, 2.2, -3.1), Vector3(4.8, 4.4, 1.2), Vector3(0.0, 0.0, 1.0), C_CONCRETE_DARK)
	_cutaway_wall(Vector3(-16.1, 2.2, -7.9), Vector3(4.8, 4.4, 1.2), Vector3(0.0, 0.0, 1.0), C_CONCRETE_DARK)
	_solid_box(Vector3(4.8, 4.4, 3.6), Vector3(-16.1, 2.2, -5.5))
	var nw_mid_left := Props.tbox(self, Vector3(4.8, 4.4, 3.6), Vector3(-16.1, 2.2, -5.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	nw_mid_left.add_to_group("wall")
	nw_mid_left.set_meta("out", Vector3(0.0, 0.0, 1.0))
	_cutaway_wall(Vector3(-10.9, 2.2, -5.5), Vector3(0.8, 4.4, 6.0), Vector3(0.0, 0.0, 1.0), C_CONCRETE_DARK)
	# Canopy roof slab covering the tunnel & hidden chamber (looks solid from outside, PS1-dithers away inside!).
	var nw_roof := Props.node(self, Vector3.ZERO)
	Props.tbox(nw_roof, Vector3(2.8, 1.6, 6.2), Vector3(-12.5, 3.6, -5.5), C_CONCRETE_DARK, "concrete")
	Props.tbox(nw_roof, Vector3(8.4, 1.6, 7.2), Vector3(-14.5, 3.6, -12.0), C_CONCRETE_DARK, "concrete")
	nw_roof.add_to_group("canopy")
	nw_roof.set_meta("canopy_min_y", 2.4)
	# Subtler broken-grate storm outfall at X = -12.5, Z = -2.5: weathered concrete rim with
	# snapped/bent iron bars (unlike the intact barred outfall to the east) rewarding curiosity!
	var hole_lintel := Props.tbox(self, Vector3(2.8, 0.48, 0.55), Vector3(-12.5, 2.72, -2.5), C_CONCRETE_DARK, "concrete")
	hole_lintel.add_to_group("canopy")
	hole_lintel.set_meta("canopy_min_y", 2.3)
	# Snapped top & bent outer iron stubs framing a wide passable gap.
	Props.cyl(self, 0.05, 0.05, 2.2, Vector3(-13.55, 1.1, -2.35), C_RUST, Vector3(0.0, 0.0, -7.0), 6)
	Props.cyl(self, 0.05, 0.05, 0.72, Vector3(-12.95, 2.25, -2.35), C_RUST, Vector3(12.0, 0.0, 14.0), 6)
	Props.cyl(self, 0.05, 0.05, 0.58, Vector3(-12.05, 2.32, -2.35), C_RUST, Vector3(-10.0, 0.0, -16.0), 6)
	Props.cyl(self, 0.05, 0.05, 2.2, Vector3(-11.45, 1.1, -2.35), C_RUST, Vector3(0.0, 0.0, 6.0), 6)
	Props.tbox(self, Vector3(1.1, 0.85, 0.10), Vector3(-13.6, 3.35, -2.20), C_MOSS, "moss")
	# Inside the hidden NW Overflow Chamber: warm emergency lamp, maintenance crate, lore note & secret stash!
	Props.light(self, Vector3(-14.5, 2.4, -11.8), Color(0.96, 0.80, 0.52), 1.2, 9.5)
	Props.tbox(self, Vector3(1.1, 0.72, 0.9), Vector3(-17.4, 0.36, -10.0), C_BARK, "wood")
	_solid_box(Vector3(1.2, 0.8, 1.0), Vector3(-17.4, 0.4, -10.0))
	var log_use := Props.node(self, Vector3(-16.2, 0.0, -10.0))
	_examine(log_use, "Inspect", func(f: FieldScene):
		await f.say("Estar", "An old water-works maintenance locker! Someone hid spare seals and a lantern down here before the towers came down.", "estar", f.party[1].figure if f.party.size() > 1 else null, "happy"))
	_chest("forest_pipes_secret_culvert_chest", Vector3(-16.8, 0.0, -14.2), 45.0, {"item": "resonance_scepter"})

	# West & South-West retaining walls so no bare dark test-grid margin shows around the drain.
	_solid_box(Vector3(1.2, 4.4, 24.0), Vector3(-21.2, 2.2, 6.0))
	Props.tbox(self, Vector3(1.2, 4.4, 24.0), Vector3(-21.2, 2.2, 6.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(10.0, 4.4, 11.0), Vector3(-16.2, 2.2, 12.2))
	Props.tbox(self, Vector3(10.0, 4.4, 11.0), Vector3(-16.2, 2.2, 12.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	# Cutaway south perimeter retaining wall (fades out cleanly when camera looks into the south bay).
	_cutaway_wall(Vector3(3.0, 2.2, 17.2), Vector3(31.0, 4.4, 0.7), Vector3(0.0, 0.0, 1.0), C_CONCRETE_DARK)
	_solid_box(Vector3(1.0, 4.4, 11.2), Vector3(17.6, 2.2, 11.8))
	Props.tbox(self, Vector3(1.0, 4.4, 11.2), Vector3(17.6, 2.2, 11.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	# Cap the far-east south void behind the maintenance bay wall so nothing leaks off the east entry.
	_rubble_lockdown(Vector3(20.4, 2.2, 12.2), Vector3(4.4, 4.4, 11.2), C_CONCRETE_DARK)

	# --- East Sealed Pipe Outfall (clearly barred with rusted iron grates so it reads as non-enterable) ---
	Props.tbox(self, Vector3(2.8, 2.8, 0.5), Vector3(10.0, 1.6, -2.5), C_CONCRETE, "concrete")
	Props.box(self, Vector3(1.9, 1.9, 0.25), Vector3(10.0, 1.5, -2.28), Color(0.05, 0.07, 0.08))
	for gx_i in 4:
		Props.cyl(self, 0.05, 0.05, 2.0, Vector3(9.25 + float(gx_i) * 0.5, 1.5, -2.18), C_RUST, Vector3.ZERO, 6)
	Props.tbox(self, Vector3(1.4, 0.018, 4.2), Vector3(10.0, 0.020, -0.2), C_WATER, "metal")
	Props.tbox(self, Vector3(1.3, 0.9, 0.10), Vector3(10.6, 3.25, -2.20), C_MOSS, "moss")

	# --- Culvert Arch Ribs & Collapsed Daylight Shaft Over the Central T-Junction ---
	for px: float in [-13.0, 6.2, 18.8]:
		_pipe_rib(Vector3(px, 0.0, 2.0), 9.0, 4.2, 90.0)
		Props.light(self, Vector3(px, 3.4, 2.0), Color(0.72, 0.86, 0.86), 0.95, 11.0)
	for pz: float in [-6.5, -13.0]:
		_pipe_rib(Vector3(-2.0, 0.0, pz), 8.4, 4.2, 0.0)
		Props.light(self, Vector3(-2.0, 3.4, pz), Color(0.72, 0.86, 0.86), 0.95, 10.5)
	# Cool daylight pouring down through a collapsed street manhole over the T-junction.
	Props.light(self, Vector3(-2.0, 6.2, 2.0), Color(0.84, 0.92, 0.98), 1.65, 16.0)
	# Organic creeping moss clusters seated flush against the north culvert walls.
	Props.tbox(self, Vector3(1.5, 1.1, 0.10), Vector3(-6.4, 0.65, -2.42), C_MOSS, "moss")
	Props.tbox(self, Vector3(1.2, 0.95, 0.10), Vector3(2.8, 0.55, -2.42), C_VINE, "moss")

	# --- South Barred Sluice Switch Chamber (Marble Bag Puzzle) ---
	# Side & back walls rise above the Y = 2.4 overhead catwalk so players cannot step off
	# the catwalk into the locked chamber and softlock!
	Props.tbox(self, Vector3(7.4, 0.02, 6.2), Vector3(1.0, 0.012, 9.8), C_CONCRETE, "concrete")
	for bx in range(-2, 5):
		Props.cyl(self, 0.06, 0.06, 2.15, Vector3(float(bx), 1.075, 6.8), C_RUST, Vector3.ZERO, 6)
	Props.tbox(self, Vector3(7.6, 0.32, 0.45), Vector3(1.0, 2.25, 6.8), C_CONCRETE_DARK, "concrete")
	_solid_box(Vector3(7.4, 2.4, 0.50), Vector3(1.0, 1.2, 6.8))
	Props.tbox(self, Vector3(0.55, 3.6, 6.2), Vector3(-2.8, 1.8, 9.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.65, 3.6, 6.2), Vector3(-2.8, 1.8, 9.8))
	Props.tbox(self, Vector3(0.55, 3.6, 6.2), Vector3(4.8, 1.8, 9.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.65, 3.6, 6.2), Vector3(4.8, 1.8, 9.8))
	Props.tbox(self, Vector3(8.2, 3.6, 0.55), Vector3(1.0, 1.8, 12.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(8.2, 3.6, 0.65), Vector3(1.0, 1.8, 12.8))
	Props.light(self, Vector3(1.0, 2.2, 10.4), C_TEAL, 1.1, 7.5)

	var plate_pos := Vector3(1.0, 0.02, 10.6)
	Props.cyl(self, 0.58, 0.62, 0.08, plate_pos, C_STEEL, Vector3.ZERO, 10)
	var plate_glow := Props.glow(self, Vector3(0.55, 0.05, 0.55), plate_pos + Vector3(0.0, 0.05, 0.0),
			C_GOLD if FieldState.flag("forest_pipes_gate_open") else C_TEAL)
	var plate_node := Props.node(self, plate_pos)
	plate_node.name = "PipesMarblePlate"
	plate_node.add_to_group("marble_plate")
	plate_node.add_to_group("marble_target")
	plate_node.set_meta("radius", 0.72)
	plate_node.set_meta("reach", 13.0)
	plate_node.set_meta("on_marble", func() -> bool:
		if FieldState.flag("forest_pipes_gate_open"):
			return false
		FieldState.set_flag("forest_pipes_gate_open")
		Sfx.play("menu_confirm")
		_open_pipes_gate(true)
		if plate_glow and is_instance_valid(plate_glow):
			var gmat := plate_glow.material_override as StandardMaterial3D
			if gmat:
				gmat.albedo_color = C_GOLD
				gmat.emission = C_GOLD
		if field != null:
			field.show_message("Floodgate latch released! The northern pipe tunnel is open.", 3.5)
		return true)

	# --- SE Maintenance Bay -> Flush Ramp -> Unobstructed Overhead Steel Catwalk (Y = 2.4) ---
	Props.tbox(self, Vector3(12.4, 0.03, 10.2), Vector3(11.2, 0.015, 11.8), C_CONCRETE, "concrete")
	Props.tcyl(self, 0.55, 0.55, 1.25, Vector3(8.4, 0.625, 9.6), C_RUST, "rust", Vector3.ZERO, 8)
	_solid_box(Vector3(1.2, 1.35, 1.2), Vector3(8.4, 0.675, 9.6))
	Props.light(self, Vector3(11.6, 3.2, 11.2), Color(0.92, 0.84, 0.66), 0.95, 10.0)
	# Flush Concrete Maintenance Ramp rising cleanly to the East Valve Landing (Z = 6.4 -> 13.4, Y = 0 -> 2.4).
	_slope_slab(Vector3(14.5, 0.0, 6.4), Vector3(14.5, 2.4, 13.4), 3.2, 0.36, "concrete", C_CONCRETE_PALE)
	_platform(Vector3(11.8, 2.22, 15.0), Vector3(9.6, 0.36, 3.2), C_CONCRETE_PALE)
	# Completely unobstructed Overhead Steel Catwalk spanning Z = 14.8 (0.9 m behind & above the sluice walls!).
	_slope_slab(Vector3(7.1, 2.4, 14.8), Vector3(-5.1, 2.4, 14.8), 2.2, 0.28, "girder", C_STEEL)
	# West Sluice Lookout Deck (Y = 2.4, X = -11.0..-5.0, Z = 8.8..16.4) + bonus cache + drop back to drain.
	_platform(Vector3(-8.0, 2.22, 12.6), Vector3(6.0, 0.36, 7.6), C_CONCRETE_PALE)
	FieldLedge.make(self, Vector3(-8.0, 2.4, 9.2), Vector3(-8.0, 0.0, 5.8), false)
	_chest("forest_pipes_catwalk_chest", Vector3(-8.4, 2.4, 13.2), 90.0, {"marks": 120, "pouch": {"Potion": 1}})

	# --- North Floodgate & West Culvert Alcove Chest ---
	_pipes_gate = Props.node(self, Vector3(-2.0, 0.0, -15.4))
	Props.tbox(_pipes_gate, Vector3(7.6, 3.8, 0.55), Vector3(0.0, 1.9, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_pipes_gate_solid = _solid_box(Vector3(7.6, 3.8, 0.65), Vector3(-2.0, 1.9, -15.4))
	if FieldState.flag("forest_pipes_gate_open"):
		_open_pipes_gate(false)
	_chest("forest_pipes_west_chest", Vector3(-19.2, 0.0, 2.0), -90.0, {"marks": 180})


func _open_pipes_gate(animate: bool) -> void:
	if _pipes_gate_solid and is_instance_valid(_pipes_gate_solid):
		_pipes_gate_solid.use_collision = false
	if _pipes_gate and is_instance_valid(_pipes_gate):
		if animate:
			var tw := _pipes_gate.create_tween()
			tw.tween_property(_pipes_gate, "position:y", 3.6, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_pipes_gate.position.y = 3.6


# =============================================================================
# ROOM 4 — OLD PARKING LOT (Walk Through Bus/Car Wrecks, Roof Hops & Fallen Ceiling Pipe)
# =============================================================================
func _build_junction(rng: RandomNumberGenerator) -> void:
	# Cracked underground parking garage asphalt deck & central rainwater basin.
	Props.tbox(self, Vector3(44.0, 0.02, 40.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(7.0, 0.016, 18.0), Vector3(-2.0, 0.018, -7.5), C_WATER, "metal")
	Props.light(self, Vector3(0.0, 8.0, 0.0), Color(0.86, 0.90, 0.96), 1.9, 22.0)
	_ruined_tower(Vector3(-18.5, 0.0, 15.5), Vector3(7.5, 6.8, 7.5), 6.0, rng)
	_ruined_tower(Vector3(18.5, 0.0, 15.5), Vector3(7.5, 7.2, 7.5), -8.0, rng)
	_ruined_tower(Vector3(18.5, 0.0, -15.5), Vector3(7.5, 7.4, 7.5), 4.0, rng)

	# Faded yellow-ochre parking stall divider stripes across the floor.
	var stripe_col := Color(0.66, 0.56, 0.24)
	for sz: float in [-4.0, 1.0, 6.0, 11.0]:
		Props.box(self, Vector3(4.6, 0.02, 0.16), Vector3(11.2, 0.022, sz), stripe_col)
	for sx: float in [-10.0, -5.2, 4.8]:
		Props.box(self, Vector3(0.16, 0.02, 4.4), Vector3(sx, 0.022, 11.6), stripe_col)

	# Ground-level car husks framing the parking aisles (kept clear of enemy patrols).
	_rusted_car(Vector3(-7.6, 0.0, 11.6), 18.0, Color(0.48, 0.24, 0.22))
	_rusted_car(Vector3(4.8, 0.0, 11.6), -14.0, Color(0.36, 0.40, 0.34))
	# Inspectable stripped sedan with extra frontier-salvage detail.
	var wreck_note := Props.node(self, Vector3(3.2, 0.0, 13.6))
	_examine(wreck_note, "Inspect", func(f: FieldScene):
		await f.say("Wyr", "Hood's already pried open and the engine block is gone. Anything that still holds compression gets pulled first.", "wyr", f.leader.figure)
		f.aurora_remark("inspect_dead_tech"))

	# --- VEHICLE TRAVERSAL COURSE: Enterable Bus -> Hood Ramp -> Van Roof -> Box-Truck Roof -> Fallen Ceiling Pipe ---
	# 1. Enterable Gutted Transit Bus (walk in rear at Z = 12.2, through seats, out front at Z = 3.6).
	_walkable_bus(Vector3(11.2, 0.0, 7.9), 8.6, 3.4, Color(0.30, 0.42, 0.44))

	# 2. Crushed Sedan Hood Ramp rising from bus front (Z = 3.6, Y = 0) onto the Delivery Van Roof (Z = -0.6, Y = 1.5).
	_slope_slab(Vector3(11.2, 0.0, 3.6), Vector3(11.2, 1.5, -0.6), 2.8, 0.30, "concrete", Color(0.52, 0.34, 0.24))
	# Delivery Van body + walkable roof deck (Y = 1.5, X = 9.3..13.1, Z = -5.0..-0.6).
	Props.tbox(self, Vector3(3.6, 1.25, 4.2), Vector3(11.2, 0.625, -2.8), Color(0.44, 0.46, 0.42), "metal")
	_solid_box(Vector3(3.6, 1.25, 4.2), Vector3(11.2, 0.625, -2.8))
	_platform(Vector3(11.2, 1.32, -2.8), Vector3(3.8, 0.36, 4.4), Color(0.56, 0.56, 0.52))

	# 3. Two-way Roof Hop (`FieldLedge`) from Van Roof onto the Tilted Box-Truck Roof (Y = 2.0, X = 1.9..6.5, Z = -7.4..-2.6).
	Props.tbox(self, Vector3(4.4, 1.75, 4.6), Vector3(4.2, 0.875, -5.0), Color(0.36, 0.38, 0.44), "metal")
	_solid_box(Vector3(4.4, 1.75, 4.6), Vector3(4.2, 0.875, -5.0))
	_platform(Vector3(4.2, 1.82, -5.0), Vector3(4.6, 0.36, 4.8), Color(0.48, 0.50, 0.54))
	FieldLedge.make(self, Vector3(9.9, 1.5, -2.8), Vector3(5.8, 2.0, -4.6), true)
	# One-way drop off the south side of the Box-Truck back to the garage floor.
	FieldLedge.make(self, Vector3(4.2, 2.0, -3.0), Vector3(4.2, 0.0, -1.0), false)

	# 4. Massive Fallen Ceiling Pipe spanning across the flooded bay from Box-Truck Roof -> West Upper Parking Deck!
	_walkable_pipe(Vector3(2.05, 2.02, -5.8), Vector3(-7.15, 2.42, -8.8), 0.82, 1.70)
	# Snapped ceiling pipe hanger brackets dangling overhead to tell the story of where it fell from.
	for hx: float in [-1.2, -4.6]:
		Props.cyl(self, 0.05, 0.05, 2.4, Vector3(hx, 5.2, -7.2), C_RUST, Vector3(0.0, 0.0, 14.0), 6)

	# 5. West Upper Parking Deck (Y = 2.4): spans flush all the way to the West Workshop Door (-23.4)!
	# No ground bypass ramp here — players must traverse the Bus -> Van -> Truck -> Pipe course.
	_platform(Vector3(-15.2, 2.22, -9.4), Vector3(16.4, 0.36, 10.4), C_CONCRETE_PALE)
	_rusted_car(Vector3(-12.6, 2.4, -12.6), -12.0, Color(0.38, 0.42, 0.36))
	for bz: float in [-6.8, -11.4]:
		Props.cyl(self, 0.14, 0.16, 0.72, Vector3(-7.4, 2.76, bz), C_GOLD.darkened(0.2), Vector3.ZERO, 6)
	# One-way drop off the south lip of the West Deck back to the garage floor.
	FieldLedge.make(self, Vector3(-10.4, 2.4, -4.6), Vector3(-10.4, 0.0, -2.4), false)

	# --- Pack Dead Parking Lot Margins with Collapsed Slabs, Jersey Barriers & Car Wrecks ---
	# West perimeter dead bay south of the elevated West Deck (fills open asphalt behind JunctionSentinel).
	_rubble_lockdown(Vector3(-18.2, 1.9, 4.2), Vector3(7.6, 3.8, 15.6), C_CONCRETE_DARK)
	_rusted_car(Vector3(-12.8, 0.0, 7.6), 82.0, Color(0.34, 0.36, 0.38))
	_rusted_car(Vector3(-12.4, 0.0, 11.4), 96.0, Color(0.46, 0.30, 0.24))
	# East perimeter margin behind the transit bus & south-east corner.
	_rubble_lockdown(Vector3(18.6, 2.0, 3.5), Vector3(6.8, 4.0, 18.0), C_CONCRETE_DARK)
	_rusted_car(Vector3(15.2, 0.0, 13.8), -84.0, Color(0.36, 0.34, 0.30))
	# Concrete jersey barriers framing the south entry lane into the bus & central aisles.
	Props.tbox(self, Vector3(0.65, 0.95, 5.4), Vector3(-3.8, 0.475, 16.2), C_CONCRETE_PALE, "concrete")
	_solid_box(Vector3(0.75, 1.1, 5.5), Vector3(-3.8, 0.55, 16.2))
	Props.tbox(self, Vector3(0.65, 0.95, 4.8), Vector3(3.8, 0.475, 16.4), C_CONCRETE_PALE, "concrete")
	_solid_box(Vector3(0.75, 1.1, 4.9), Vector3(3.8, 0.55, 16.4))

	# --- East Sheared-Off Upper Parking Deck (Y = 2.4): Winch-Hook Zip + Overlook Relay #3 ---
	_platform(Vector3(8.5, 2.22, -12.2), Vector3(7.4, 0.36, 7.2), C_CONCRETE_PALE)
	Props.box(self, Vector3(4.2, 0.02, 0.16), Vector3(8.5, 2.41, -12.0), stripe_col)
	_winch_anchor(Vector3(5.1, 2.85, -11.8), "zip", Vector3(6.8, 2.4, -11.8), Callable(), 14.0)
	_winch_anchor(Vector3(-7.2, 2.85, -11.8), "zip", Vector3(-8.8, 2.4, -11.8), Callable(), 14.0)
	FieldLedge.make(self, Vector3(8.5, 2.4, -8.8), Vector3(8.5, 0.0, -6.6), false)
	_chest("forest_junction_ne_chest", Vector3(9.8, 2.4, -13.6), -45.0, {"item": "rust_forged_ring", "marks": 100})
	_overlook_relay(Vector3(10.4, 2.4, -10.2), "forest_relay_3", "Parking Deck Relay (3/3)", 10.5)

	# --- North Cistern Back-Door Shutter (One-Way Shortcut Unlatched From the Cistern Side) ---
	for sx: float in [-4.2, 4.2]:
		Props.tbox(self, Vector3(1.1, 3.8, 4.4), Vector3(sx, 1.9, -16.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.1, 3.8, 4.4), Vector3(sx, 1.9, -16.8))
	_junc_north_truck = Props.node(self, Vector3(0.0, 0.0, -15.2))
	Props.tbox(_junc_north_truck, Vector3(7.3, 3.6, 0.48), Vector3(0.0, 1.8, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	Props.box(_junc_north_truck, Vector3(7.35, 0.24, 0.56), Vector3(0.0, 0.14, 0.0), C_STEEL)
	_junc_north_truck_solid = _solid_box(Vector3(7.4, 3.6, 0.62), Vector3(0.0, 1.8, -15.2))
	# Manual release lever mounted on the north (Cistern) side of the shutter.
	var latch_box := Props.node(self, Vector3(2.8, 0.0, -16.0))
	Props.tbox(latch_box, Vector3(0.55, 1.15, 0.45), Vector3(0.0, 0.575, 0.0), C_STEEL, "metal")
	var latch_lamp := Props.glow(latch_box, Vector3(0.24, 0.24, 0.12), Vector3(0.0, 1.05, 0.24),
			C_TEAL if FieldState.flag("forest_junction_north_open") else C_GOLD)
	var north_open := FieldState.flag("forest_junction_north_open")
	var latch_use := Props.node(self, Vector3(2.4, 0.0, -16.2))
	_examine(latch_use, "Unlatch" if not north_open else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_junction_north_open"):
			f.show_message("The cistern shutter is already raised.", 2.2)
			return
		if f.leader == null or f.leader.global_position.z > -15.4:
			f.show_message("The release lever is on the other side of the shutter.", 2.6)
			return
		FieldState.set_flag("forest_junction_north_open")
		Sfx.play("menu_confirm")
		_open_junction_north(true)
		if latch_lamp and is_instance_valid(latch_lamp):
			var lmat := latch_lamp.material_override as StandardMaterial3D
			if lmat:
				lmat.albedo_color = C_TEAL
				lmat.emission = C_TEAL
		f.show_message("Unlatched the cistern shutter! Shortcut to the Old Parking Lot opened.", 3.5))
	# South-side inspect point so players approaching from the Parking Lot see why it's closed.
	var south_look := Props.node(self, Vector3(0.0, 0.0, -14.2))
	_examine(south_look, "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_junction_north_open"):
			f.show_message("The culvert shutter is raised—clear path into the Sub-Cellar Cistern.", 2.4)
		else:
			f.show_message("A heavy corrugated shutter, bolted from the far side.", 2.8))
	if north_open:
		_open_junction_north(false)

	# Concrete portal ribs framing the 3 tunnel exits (South Storm Drain, North Cistern, Elevated West Workshop).
	_pipe_rib(Vector3(0.0, 0.0, 17.5), 7.2, 4.2, 0.0)
	_pipe_rib(Vector3(0.0, 0.0, -18.2), 7.2, 4.2, 0.0)
	_pipe_rib(Vector3(-19.8, 2.4, -8.5), 6.2, 3.8, 90.0)
	Props.lantern(self, Vector3(-18.2, 2.4, -11.2), 2.1)


func _open_junction_north(animate: bool) -> void:
	if _junc_north_truck_solid and is_instance_valid(_junc_north_truck_solid):
		_junc_north_truck_solid.use_collision = false
	if _junc_north_truck and is_instance_valid(_junc_north_truck):
		if animate:
			var tw := _junc_north_truck.create_tween()
			tw.tween_property(_junc_north_truck, "position:y", 3.5, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_junc_north_truck.position.y = 3.5


# =============================================================================
# ROOM 5 — ABANDONED WORKSHOP (Crashed Elevator Car + Estar & Aurora Build the Winch-Hook!)
# =============================================================================
func _build_lift_room() -> void:
	# Oil-stained industrial workshop concrete & steel plate floor.
	Props.tbox(self, Vector3(32.0, 0.02, 30.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "metal")
	Props.tbox(self, Vector3(13.0, 0.024, 11.0), Vector3(-4.0, 0.014, -1.5), Color(0.24, 0.25, 0.26), "concrete")
	Props.light(self, Vector3(0.0, 4.6, 0.0), Color(0.95, 0.84, 0.62), 1.35, 16.0)
	Props.light(self, Vector3(-4.0, 3.4, -2.0), C_GOLD, 1.15, 9.0)

	# --- Overhead Steel Gantry Crane Spanning the Workshop Ceiling (tagged "canopy") ---
	var crane := Props.node(self, Vector3(0.0, 4.9, 1.5))
	Props.tbox(crane, Vector3(26.0, 0.45, 0.65), Vector3(0.0, 0.0, 0.0), Color(0.68, 0.52, 0.18), "metal")
	Props.tbox(crane, Vector3(1.6, 0.55, 1.2), Vector3(-4.0, -0.35, 0.0), C_STEEL, "metal")
	Props.cyl(crane, 0.04, 0.04, 1.2, Vector3(-4.0, -1.1, 0.0), C_RUST, Vector3.ZERO, 6)
	crane.add_to_group("canopy")
	crane.set_meta("canopy_min_y", 3.6)

	# --- Crashed Elevator Car Smashed Into the Workshop Floor (X = -5.2, Z = -4.2) ---
	var elev := Props.node(self, Vector3(-5.2, 0.0, -4.2), 16.0)
	Props.tcyl(elev, 2.7, 2.9, 0.14, Vector3(0.0, 0.07, 0.0), C_CONCRETE, "concrete", Vector3.ZERO, 10)
	Props.tbox(elev, Vector3(3.1, 2.6, 2.8), Vector3(0.0, 1.25, 0.0), C_STEEL, "metal", Vector3(10.0, 0.0, -14.0))
	Props.box(elev, Vector3(1.3, 1.9, 0.16), Vector3(0.0, 1.1, 1.38), Color(0.07, 0.09, 0.10), Vector3(10.0, 0.0, -14.0))
	# Snapped elevator hoist cables hanging down from the busted ceiling shaft above!
	for cx: float in [-0.6, 0.2, 0.9]:
		Props.cyl(elev, 0.04, 0.04, 3.8, Vector3(cx, 4.2, -0.2), C_RUST, Vector3(8.0, 0.0, -12.0 + cx * 8.0), 6)
	_solid_box(Vector3(3.4, 2.8, 3.2), Vector3(-5.2, 1.4, -4.2), 16.0)

	# --- West Tool Crib, Shelving Racks & Oil Drums ---
	for dz: float in [-4.5, 4.5]:
		Props.tbox(self, Vector3(3.2, 0.8, 3.6), Vector3(-11.8, 0.4, dz), C_CONCRETE, "concrete")
		Props.tcyl(self, 1.25, 1.25, 2.6, Vector3(-11.8, 1.95, dz), C_RUST, "rust", Vector3(0.0, 0.0, 90.0), 10)
		_solid_box(Vector3(3.4, 3.2, 3.8), Vector3(-11.8, 1.6, dz))
	_workshop_rack(Vector3(-15.2, 0.0, -8.5), 90.0)
	_workshop_rack(Vector3(-15.2, 0.0, 0.0), 90.0)
	_workshop_rack(Vector3(-15.2, 0.0, 8.5), 90.0)
	_cutaway_wall(Vector3(-8.5, 1.8, -8.2), Vector3(0.45, 3.6, 5.2), Vector3(1.0, 0.0, 0.0), C_CONCRETE)
	for dp: Vector3 in [Vector3(-11.8, 0.0, 0.0), Vector3(-10.8, 0.0, 0.5), Vector3(-8.5, 0.0, -11.5)]:
		Props.tcyl(self, 0.36, 0.36, 0.96, dp + Vector3(0.0, 0.48, 0.0), C_RUST, "rust", Vector3.ZERO, 8)
		_solid_box(Vector3(0.8, 1.0, 0.8), dp + Vector3(0.0, 0.5, 0.0))

	# --- Workshop Lathe & Assembly Bench Right Beside the Crashed Elevator ---
	var bench_pos := Vector3(-3.8, 0.0, 0.8)
	Props.tbox(self, Vector3(3.2, 0.92, 1.35), bench_pos + Vector3(0.0, 0.46, 0.0), C_STEEL, "metal")
	Props.box(self, Vector3(0.28, 0.24, 0.24), bench_pos + Vector3(-1.15, 1.04, 0.25), C_RUST)
	Props.box(self, Vector3(0.75, 0.02, 0.55), bench_pos + Vector3(0.85, 0.93, 0.0), Color(0.26, 0.46, 0.66))
	_solid_box(Vector3(3.3, 1.2, 1.45), bench_pos + Vector3(0.0, 0.6, 0.0))
	if not FieldState.flag("forest_winch_found"):
		_winch_bench_prop = Props.node(self, bench_pos + Vector3(0.0, 1.02, 0.0))
		Props.cyl(_winch_bench_prop, 0.24, 0.24, 0.18, Vector3(-0.22, 0.04, 0.0), C_STEEL, Vector3(0.0, 0.0, 90.0), 8)
		Props.box(_winch_bench_prop, Vector3(0.34, 0.14, 0.26), Vector3(0.16, 0.05, 0.0), C_GOLD)
		Props.glow(_winch_bench_prop, Vector3(0.26, 0.26, 0.26), Vector3(0.12, 0.15, 0.0), C_GOLD)
	var bench_use := Props.node(self, bench_pos + Vector3(0.0, 0.0, 1.30))
	_examine(bench_use, "Build Winch" if not FieldState.flag("forest_winch_found") else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_winch_found"):
			await f.say("Estar", "Not bad for a rush job with crashed elevator parts! Just keep the cable oiled.", "estar", f.party[1].figure if f.party.size() > 1 else null, "happy")
			return
		await _claim_winch_hook(f))

	# --- North Loading Bay Roll-Up Shutter (Micro-Test #1: Pull Anchor -> Counterweight Shaft) ---
	_lift_shutter = Props.node(self, Vector3(2.5, 0.0, -9.6))
	Props.tbox(_lift_shutter, Vector3(5.6, 3.6, 0.55), Vector3(0.0, 1.8, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_lift_shutter_solid = _solid_box(Vector3(5.6, 3.6, 0.65), Vector3(2.5, 1.8, -9.6))
	Props.tbox(self, Vector3(0.7, 3.8, 6.2), Vector3(-0.7, 1.9, -12.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.7, 3.8, 6.2), Vector3(-0.7, 1.9, -12.8))
	Props.tbox(self, Vector3(0.7, 3.8, 6.2), Vector3(5.7, 1.9, -12.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.7, 3.8, 6.2), Vector3(5.7, 1.9, -12.8))
	for jx: float in [-0.7, 5.7]:
		Props.box(self, Vector3(0.76, 0.28, 0.76), Vector3(jx, 1.35, -9.5), C_GOLD)
	var pull_anchor := _winch_anchor(Vector3(2.5, 2.7, -8.8), "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag("forest_lift_shutter_open"):
			return
		FieldState.set_flag("forest_lift_shutter_open")
		Sfx.play("menu_confirm")
		_open_lift_shutter(true)
		f.show_message("Counterweight latch released! The workshop bay shutter lifted.", 3.5), 11.5)
	if FieldState.flag("forest_lift_shutter_open"):
		_open_lift_shutter(false)
		pull_anchor.set_meta("disabled", true)
	_chest("forest_lift_alcove_chest", Vector3(4.4, 0.0, -12.6), -90.0, {"item": "warden_cleaver"})

	# --- South Workshop Storage Mezzanine (Micro-Test #2: Zip Anchor + Spare Parts Cache) ---
	_platform(Vector3(3.5, 2.22, 9.2), Vector3(9.5, 0.36, 5.8), C_CONCRETE_PALE)
	Props.box(self, Vector3(3.2, 0.85, 0.12), Vector3(6.6, 2.82, 6.4), C_RUST)
	Props.box(self, Vector3(0.12, 0.85, 5.6), Vector3(8.2, 2.82, 9.2), C_RUST)
	Props.tbox(self, Vector3(1.1, 0.85, 1.0), Vector3(7.2, 2.82, 10.8), C_BARK, "wood")
	_winch_anchor(Vector3(3.5, 2.85, 6.4), "zip", Vector3(3.5, 2.4, 8.0), Callable(), 12.0)
	FieldLedge.make(self, Vector3(-0.8, 2.4, 8.6), Vector3(-3.0, 0.0, 8.6), false)
	_chest("forest_lift_gantry_chest", Vector3(5.8, 2.4, 9.6), -90.0, {"marks": 150, "pouch": {"Ether": 1}})
	_pipe_rib(Vector3(14.0, 0.0, 0.0), 6.2, 4.2, 90.0)


func _open_lift_shutter(animate: bool) -> void:
	if _lift_shutter_solid and is_instance_valid(_lift_shutter_solid):
		_lift_shutter_solid.use_collision = false
	if _lift_shutter and is_instance_valid(_lift_shutter):
		if animate:
			var tw := _lift_shutter.create_tween()
			tw.tween_property(_lift_shutter, "position:y", 3.4, 0.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_lift_shutter.position.y = 3.4


func _claim_winch_hook(f: FieldScene) -> void:
	await f.scene_begin(true)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	f.camera.hold_shot(Vector3(0.6, 3.0, 4.6), Vector3(-4.5, 1.2, -1.8), 0.85)
	await f.say("Estar", "An elevator car punched straight through the ceiling! Look at the hoist drum on top of it, Wyr. The steel cable is still intact.", "estar", est_fig, "surprised")
	await f.say("Aurora", "Spring-loaded tension spool. Bolt the lathe's ratchet gear onto it and we can mount the whole rig to your bracer.", "aurora", null)
	await f.say("Wyr", "Bolt that ratchet gear onto the spool, Estar—we can make a grappling winch out of it.", "wyr", f.leader.figure)
	await f.say("Estar", "On it! Hand me the claw clamp and tell me how tight to set the recoil spring.", "estar", est_fig, "happy")
	await f.say("Aurora", "Half-turn past lock, then seat the brake pin.", "aurora", null)
	await f.say("Wyr", "Half-turn past lock, and seat the brake pin.", "wyr", f.leader.figure)
	Sfx.play("menu_confirm")
	await f.get_tree().create_timer(0.35).timeout
	await f.say("Estar", "Done! One field-built Winch-Hook, straight out of a crashed elevator.", "estar", est_fig, "happy")
	FieldState.set_flag("forest_winch_found")
	FieldState.add_tool("winch_hook")
	if _winch_bench_prop and is_instance_valid(_winch_bench_prop):
		_winch_bench_prop.queue_free()
	Sfx.play("menu_confirm")
	await f.announce("Built the *Winch-Hook*! Hold *Use Tool* to aim and fire; tap or hold *Switch Tool* to swap tools.")
	await f.scene_end()


# =============================================================================
# ROOM 6 — COUNTERWEIGHT SHAFT (Collapsed-Building Winch Climb -> Euclidean Cistern Shortcut)
# =============================================================================
func _build_shaft(rng: RandomNumberGenerator) -> void:
	# Deep dark hoist chasm below suspended concrete decks (players cannot fall in).
	Props.tbox(self, Vector3(44.0, 0.02, 42.0), Vector3(0.0, -3.5, 0.0), Color(0.04, 0.05, 0.06), "concrete")
	Props.light(self, Vector3(0.0, 6.8, 0.0), Color(0.90, 0.88, 0.78), 1.45, 20.0)
	# Framing ruined concrete towers flanking the shaft.
	_ruined_tower(Vector3(-15.5, -1.0, -13.5), Vector3(7.0, 9.2, 7.5), 0.0, rng, false)
	_ruined_tower(Vector3(15.5, -1.0, -13.5), Vector3(7.0, 9.2, 7.5), 0.0, rng, false)
	_ruined_tower(Vector3(-15.5, -1.0, 13.5), Vector3(7.0, 8.2, 7.5), 0.0, rng, false)

	# --- 1. South Entry Dock (Y = 0.0) ---
	_platform(Vector3(0.0, -0.25, 11.5), Vector3(9.2, 0.5, 10.0), C_CONCRETE_DARK)
	_pipe_rib(Vector3(0.0, 0.0, 14.8), 6.4, 4.2, 0.0)
	# Pit-edge curbs along the south entry dock (transparent to Winch-Hook LOS).
	_pit_curb(Vector3(0.45, 1.4, 10.2), Vector3(-4.6, 0.7, 11.5))
	_pit_curb(Vector3(0.45, 1.4, 10.2), Vector3(4.6, 0.7, 11.5))
	_pit_curb(Vector3(9.2, 1.4, 0.45), Vector3(0.0, 0.7, 6.5))
	# Return zip anchor back onto the South Entry Dock.
	_winch_anchor(Vector3(-4.1, 0.75, 7.6), "zip", Vector3(-2.6, 0.0, 7.6), Callable(), 10.5, 2.6)

	# --- 2. Collapsed West Apartment Building (Winch-Hook Climb: Y=0 -> Y=1.8 -> Y=3.6) ---
	# Lower cutaway floor (Y = 0.0, X = -12.5..-5.5, Z = 1.5..8.5) reached by zipping west from entry dock.
	_platform(Vector3(-9.0, -0.25, 5.0), Vector3(7.0, 0.5, 7.0), C_CONCRETE)
	_apartment_interior(Vector3(-10.2, 0.0, 6.2), 18.0)
	_winch_anchor(Vector3(-5.8, 0.75, 6.8), "zip", Vector3(-7.4, 0.0, 6.8), Callable(), 10.5, 2.4)
	_pit_curb(Vector3(0.45, 2.4, 7.2), Vector3(-12.5, 1.2, 5.0))
	_pit_curb(Vector3(7.2, 2.4, 0.45), Vector3(-9.0, 1.2, 8.5))
	_pit_curb(Vector3(0.45, 1.4, 7.2), Vector3(-5.5, 0.7, 5.0))
	_pit_curb(Vector3(7.2, 1.4, 0.45), Vector3(-9.0, 0.7, 1.5))

	# Mid-story sheared concrete landing inside the west building (Y = 1.8, Z = -5.5..+1.5).
	_platform(Vector3(-9.0, 1.58, -2.0), Vector3(7.0, 0.44, 7.0), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-8.8, 2.45, 1.2), "zip", Vector3(-8.8, 1.8, -0.4), Callable(), 10.5, 3.0)
	_pit_curb(Vector3(0.45, 2.4, 7.2), Vector3(-12.5, 3.0, -2.0))
	_pit_curb(Vector3(0.45, 1.4, 7.2), Vector3(-5.5, 2.5, -2.0))
	_pit_curb(Vector3(7.2, 1.4, 0.45), Vector3(-9.0, 2.5, 1.5))
	_pit_curb(Vector3(7.2, 1.4, 0.45), Vector3(-9.0, 2.5, -5.5))
	_chest("forest_shaft_west_chest", Vector3(-11.0, 1.8, -3.6), 90.0, {"marks": 200, "pouch": {"Potion": 1}})

	# Top-story ruined concrete lookout deck (Y = 3.6, X = -11.5..-3.5, Z = -10.5..-4.5).
	_platform(Vector3(-7.5, 3.38, -7.5), Vector3(8.0, 0.44, 6.0), C_CONCRETE)
	_winch_anchor(Vector3(-7.8, 4.25, -4.8), "zip", Vector3(-7.8, 3.6, -6.2), Callable(), 10.5, 3.0)
	_pit_curb(Vector3(0.45, 2.4, 6.2), Vector3(-11.5, 4.8, -7.5))
	_pit_curb(Vector3(8.2, 2.4, 0.45), Vector3(-7.5, 4.8, -10.5))
	_pit_curb(Vector3(8.2, 1.4, 0.45), Vector3(-7.5, 4.3, -4.5))
	_pit_curb(Vector3(0.45, 1.4, 6.2), Vector3(-3.5, 4.3, -7.5))

	# --- 3. Tip Heavy Concrete Block from Atop the West Building into the Counterweight Cart! ---
	var weighted := FieldState.flag("forest_shaft_weighted")
	# Aligned steel trough chute running flush from the top-story lip (-3.5, 3.6) straight into
	# the counterweight cart rim (+4.0, 2.75) with raised guide rails on both sides.
	var chute := Props.node(self, Vector3(0.25, 3.175, -6.4))
	chute.rotation_degrees.z = -6.5
	Props.tbox(chute, Vector3(7.6, 0.16, 1.45), Vector3.ZERO, C_RUST, "metal")
	Props.box(chute, Vector3(7.6, 0.24, 0.10), Vector3(0.0, 0.16, -0.72), C_STEEL)
	Props.box(chute, Vector3(7.6, 0.24, 0.10), Vector3(0.0, 0.16, 0.72), C_STEEL)

	# Counterweight Cart on the East Shortcut Deck (Y = 2.0, X = +3.5..+17.5, Z = -9.0..+2.0).
	_platform(Vector3(10.5, 1.75, -3.5), Vector3(14.0, 0.5, 11.0), C_CONCRETE_PALE)
	_pipe_rib(Vector3(16.0, 2.0, -2.0), 5.6, 3.8, 90.0)
	_pit_curb(Vector3(14.2, 1.4, 0.45), Vector3(10.5, 2.7, -9.0))
	_pit_curb(Vector3(14.2, 1.4, 0.45), Vector3(10.5, 2.7, 2.0))
	_pit_curb(Vector3(0.45, 1.4, 11.2), Vector3(3.5, 2.7, -3.5))

	var cart := Props.node(self, Vector3(4.6, 2.0, -6.4))
	Props.tbox(cart, Vector3(1.6, 0.75, 1.8), Vector3(0.0, 0.375, 0.0), C_STEEL, "metal")
	var rubble_load := Props.node(cart, Vector3(0.0, 0.75, 0.0))
	Props.tbox(rubble_load, Vector3(1.25, 0.95, 1.25), Vector3(0.0, 0.475, 0.0), C_CONCRETE_PALE, "concrete")
	rubble_load.visible = weighted

	# Upper concrete block perched on the top-story lip (X = -4.2, Y = 3.6, Z = -6.4).
	var block_pos := Vector3(-4.2, 3.6, -6.4)
	var pile_mesh := Props.tbox(self, Vector3(1.25, 0.95, 1.25), block_pos + Vector3(0.0, 0.475, 0.0), C_CONCRETE_PALE, "concrete")
	pile_mesh.visible = not weighted
	var cart_anchor := _winch_anchor(Vector3(4.0, 2.65, -3.6), "zip" if weighted else "pull", Vector3(6.8, 2.0, -3.6), func(f: FieldScene):
		if not FieldState.flag("forest_shaft_weighted"):
			var shake := cart.create_tween()
			shake.tween_property(cart, "position:x", 4.15, 0.12)
			shake.tween_property(cart, "position:x", 4.6, 0.16)
			f.show_message("The empty cart slides right back—too light to anchor your weight.", 3.0), 11.5, 3.2)

	var pile_use := Props.node(self, block_pos + Vector3(-1.05, 0.0, 0.0))
	_examine(pile_use, "Push Block" if not weighted else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_shaft_weighted"):
			f.show_message("The concrete block is wedged inside the counterweight cart below.", 2.6)
			return
		FieldState.set_flag("forest_shaft_weighted")
		if f.leader != null and f.leader.figure != null:
			Actor.gesture(f.leader.figure, Actor.TOSS)
		Sfx.play("hit_blade")
		if pile_mesh and is_instance_valid(pile_mesh):
			# 1. Shove block onto the steel chute lip.
			var slide_tw := pile_mesh.create_tween()
			slide_tw.tween_property(pile_mesh, "position", Vector3(-3.2, 4.05, -6.4), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			# 2. Accelerate down the tilted steel trough straight into the counterweight cart!
			slide_tw.parallel().tween_property(pile_mesh, "rotation_degrees:z", -6.5, 0.24)
			slide_tw.tween_property(pile_mesh, "position", Vector3(4.6, 3.225, -6.4), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			slide_tw.parallel().tween_property(pile_mesh, "rotation_degrees:z", 0.0, 0.14).set_delay(0.48)
			await slide_tw.finished
			pile_mesh.visible = false
		# 3. Heavy crash impact & suspension bounce on the counterweight cart!
		Sfx.play("hit_heavy")
		if rubble_load and is_instance_valid(rubble_load):
			rubble_load.visible = true
		if cart and is_instance_valid(cart):
			var bounce := cart.create_tween()
			bounce.tween_property(cart, "position:y", 1.84, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			bounce.tween_property(cart, "position:y", 2.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			await bounce.finished
		cart_anchor.set_meta("kind", "zip")
		f.show_message("The concrete block crashed down into the counterweight cart!", 3.2))


# =============================================================================
# ROOM 7 — SUB-CELLAR CISTERN (Bottomless-Pit Winch-Hook Island Puzzle — No Patrols)
# =============================================================================
func _build_cistern() -> void:
	# Deep dark subterranean chasm below suspended concrete islands (players cannot fall in).
	Props.tbox(self, Vector3(48.0, 0.02, 44.0), Vector3(0.0, -3.6, 0.0), Color(0.03, 0.05, 0.06), "concrete")
	for px: float in [-8.0, 4.0]:
		_pipe_rib(Vector3(px, 0.0, 0.0), 14.0, 4.6, 90.0)
		Props.light(self, Vector3(px, 3.8, 0.0), Color(0.70, 0.88, 0.88), 1.15, 13.0)
	_pipe_rib(Vector3(0.0, 0.0, 16.0), 7.0, 4.2, 0.0)
	_pipe_rib(Vector3(18.0, 0.0, 0.0), 6.2, 4.2, 90.0)

	# --- Island A: South Entry Dock (Z = +7.5..+18.5, X = -4.2..+4.2, Y = 0.0) ---
	_platform(Vector3(0.0, -0.25, 13.0), Vector3(8.4, 0.5, 11.0), C_CONCRETE_DARK)
	_pit_curb(Vector3(0.45, 1.4, 11.2), Vector3(-4.2, 0.7, 13.0))
	_pit_curb(Vector3(0.45, 1.4, 11.2), Vector3(4.2, 0.7, 13.0))
	_pit_curb(Vector3(8.4, 1.4, 0.45), Vector3(0.0, 0.7, 7.5))
	# Return zip anchor from Central Island back to South Entry Dock.
	_winch_anchor(Vector3(2.2, 0.75, 7.8), "zip", Vector3(2.2, 0.0, 9.4), Callable(), 10.5, 2.2)

	# --- Island B: Central Sluice Vault & Grate Platform (Z = -14.5..+1.5, X = -5.2..+5.2, Y = 0.0) ---
	_platform(Vector3(0.0, -0.25, -6.5), Vector3(10.4, 0.5, 16.0), C_CONCRETE)
	# North zip anchor from South Entry Dock onto Central Island.
	_winch_anchor(Vector3(0.0, 0.75, 1.1), "zip", Vector3(0.0, 0.0, -0.6), Callable(), 10.5, 2.2)
	# Perimeter pit curbs around Central Island (transparent to Winch-Hook LOS).
	_pit_curb(Vector3(10.4, 1.4, 0.45), Vector3(0.0, 0.7, 1.5))
	_pit_curb(Vector3(0.45, 1.4, 16.0), Vector3(-5.2, 0.7, -6.5))
	_pit_curb(Vector3(0.45, 1.4, 16.0), Vector3(5.2, 0.7, -6.5))
	_pit_curb(Vector3(10.6, 1.4, 0.45), Vector3(0.0, 0.7, -14.5))

	# Fully Enclosed North Barred Switch Chamber (sealed side & back walls with solid collision!).
	for bx in range(-3, 4):
		Props.cyl(self, 0.07, 0.07, 3.2, Vector3(float(bx), 1.6, -7.6), C_RUST, Vector3.ZERO, 6)
	Props.tbox(self, Vector3(7.8, 0.35, 0.55), Vector3(0.0, 3.25, -7.6), C_CONCRETE_DARK, "concrete")
	_solid_box(Vector3(6.8, 3.4, 0.45), Vector3(0.0, 1.7, -7.6))
	Props.tbox(self, Vector3(0.7, 3.6, 6.6), Vector3(-3.6, 1.8, -10.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.75, 3.6, 6.6), Vector3(-3.6, 1.8, -10.8))
	Props.tbox(self, Vector3(0.7, 3.6, 6.6), Vector3(3.6, 1.8, -10.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.75, 3.6, 6.6), Vector3(3.6, 1.8, -10.8))
	Props.tbox(self, Vector3(7.9, 3.6, 0.7), Vector3(0.0, 1.8, -13.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(7.9, 3.6, 0.75), Vector3(0.0, 1.8, -13.8))
	Props.light(self, Vector3(0.0, 2.5, -11.4), C_TEAL, 1.1, 8.0)

	# STEP 1: Heavy Debris Plug in front of the barred grate (yank clear with Winch-Hook "pull").
	var plugged := not FieldState.flag("forest_cistern_plug_pulled")
	_cistern_plug = Props.node(self, Vector3(0.0, 0.0, -6.6))
	Props.tbox(_cistern_plug, Vector3(2.8, 1.8, 1.2), Vector3(0.0, 0.9, 0.0), C_CONCRETE, "concrete")
	Props.tbox(_cistern_plug, Vector3(1.6, 1.2, 1.3), Vector3(0.4, 1.4, 0.1), C_RUST, "rust", Vector3(6, 14, -10))
	_cistern_plug_solid = _solid_box(Vector3(2.9, 2.0, 1.3), Vector3(0.0, 1.0, -6.6))
	var plug_anchor := _winch_anchor(Vector3(0.0, 1.35, -5.8), "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag("forest_cistern_plug_pulled"):
			return
		FieldState.set_flag("forest_cistern_plug_pulled")
		Sfx.play("menu_confirm")
		_clear_cistern_plug(true)
		f.show_message("Debris plug yanked clear.", 2.6), 7.5, 1.8)
	# Mount the pull anchor directly onto the debris plug so it rides away with the plug instead of floating.
	plug_anchor.reparent(_cistern_plug, true)
	var plug_cb: Callable = plug_anchor.get_meta("on_winch")
	plug_anchor.set_meta("on_winch", func(f: FieldScene) -> void:
		plug_anchor.set_meta("disabled", true)
		await plug_cb.call(f))
	if not plugged:
		_clear_cistern_plug(false)
		plug_anchor.set_meta("disabled", true)

	# Inner Steel Baffle sitting inside the barred chamber at Z = -9.4 (blocks marbles until Step 2!).
	_cistern_baffle = Props.node(self, Vector3(0.0, 0.0, -9.4))
	Props.tbox(_cistern_baffle, Vector3(6.2, 2.4, 0.36), Vector3(0.0, 1.2, 0.0), C_STEEL, "corrugated", Vector3.ZERO, true)
	_cistern_baffle_solid = _solid_box(Vector3(6.2, 2.4, 0.45), Vector3(0.0, 1.2, -9.4))
	if FieldState.flag("forest_cistern_baffle_open"):
		_open_cistern_baffle(false)

	# --- Island C: Elevated West Valve Deck (Y = 2.0) — also receives Euclidean exit from Room 6 Shaft! ---
	_platform(Vector3(-14.6, 1.75, -1.5), Vector3(7.4, 0.5, 5.8), C_CONCRETE_PALE)
	_pipe_rib(Vector3(-17.8, 2.0, -1.5), 5.4, 3.8, 90.0)
	# Two-way Winch-Hook zip between Central Island (Y=0) and West Valve Deck (Y=2.0).
	_winch_anchor(Vector3(-11.1, 2.45, -1.5), "zip", Vector3(-12.8, 2.0, -1.5), Callable(), 11.5, 3.0)
	_winch_anchor(Vector3(-4.9, 0.75, -5.6), "zip", Vector3(-3.4, 0.0, -5.6), Callable(), 11.5, 3.0)
	_slope_slab(Vector3(-14.2, 2.0, -4.2), Vector3(-14.2, 2.0, -8.0), 2.4, 0.28, "girder", C_STEEL)
	_platform(Vector3(-13.2, 1.75, -11.0), Vector3(6.8, 0.5, 6.4), C_CONCRETE_PALE)
	# Pit curbs along West Valve Deck & NW Balcony.
	_pit_curb(Vector3(0.45, 1.4, 5.8), Vector3(-11.0, 2.7, -1.5))
	_pit_curb(Vector3(7.4, 1.4, 0.45), Vector3(-14.6, 2.7, 1.4))
	_pit_curb(Vector3(0.45, 1.4, 6.4), Vector3(-9.8, 2.7, -11.0))
	_pit_curb(Vector3(6.8, 1.4, 0.45), Vector3(-13.2, 2.7, -14.2))
	_pit_curb(Vector3(0.45, 1.4, 6.4), Vector3(-16.6, 2.7, -11.0))

	# Seat the baffle counterweight anchor flush against the switch chamber's west wall.
	var baffle_anchor := _winch_anchor(Vector3(-4.05, 2.4, -10.8), "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag("forest_cistern_baffle_open"):
			return
		FieldState.set_flag("forest_cistern_baffle_open")
		Sfx.play("menu_confirm")
		_open_cistern_baffle(true)
		f.show_message("Counterweight tripped — inner sluice baffle raised.", 2.8), 10.5, 2.0)
	if FieldState.flag("forest_cistern_baffle_open"):
		baffle_anchor.set_meta("disabled", true)

	# High-value cistern treasure cache perched on the NW Balcony!
	_chest("forest_cistern_nw_chest", Vector3(-14.6, 2.0, -12.4), 45.0, {"item": "aether_silk_mantle", "marks": 120})

	# --- Island D: East Courtyard Shortcut Dock (X = +12.5..+20.5, Z = -3.6..+3.6, Y = 0.0) ---
	_platform(Vector3(16.5, -0.25, 0.0), Vector3(8.0, 0.5, 7.2), C_CONCRETE_DARK)
	_pit_curb(Vector3(8.0, 1.4, 0.45), Vector3(16.5, 0.7, -3.6))
	_pit_curb(Vector3(8.0, 1.4, 0.45), Vector3(16.5, 0.7, 3.6))
	_pit_curb(Vector3(0.45, 1.4, 7.2), Vector3(12.5, 0.7, 0.0))
	# Two-way Winch-Hook zip across the east chasm between Central Island and East Shortcut Dock.
	_winch_anchor(Vector3(12.7, 0.65, -2.6), "zip", Vector3(14.2, 0.0, -2.6), Callable(), 11.5, 2.2)
	_winch_anchor(Vector3(4.9, 0.75, -2.6), "zip", Vector3(3.2, 0.0, -2.6), Callable(), 11.5, 2.2)

	# STEP 3: Marble Plate behind the grate — opens the East Shortcut Bulkhead back to Collapsed Courtyard!
	var plate_pos := Vector3(0.0, 0.02, -11.6)
	Props.cyl(self, 0.58, 0.62, 0.08, plate_pos, C_STEEL, Vector3.ZERO, 10)
	var plate_glow := Props.glow(self, Vector3(0.55, 0.05, 0.55), plate_pos + Vector3(0.0, 0.05, 0.0),
			C_GOLD if FieldState.flag("forest_cistern_shortcut_open") else C_TEAL)
	var plate_node := Props.node(self, plate_pos)
	plate_node.name = "CisternMarblePlate"
	plate_node.add_to_group("marble_plate")
	plate_node.add_to_group("marble_target")
	plate_node.set_meta("radius", 0.72)
	plate_node.set_meta("reach", 14.0)
	plate_node.set_meta("on_marble", func() -> bool:
		if not FieldState.flag("forest_cistern_plug_pulled") or not FieldState.flag("forest_cistern_baffle_open") or FieldState.flag("forest_cistern_shortcut_open"):
			return false
		FieldState.set_flag("forest_cistern_shortcut_open")
		Sfx.play("menu_confirm")
		_open_cistern_gate(true)
		if plate_glow and is_instance_valid(plate_glow):
			var gmat := plate_glow.material_override as StandardMaterial3D
			if gmat:
				gmat.albedo_color = C_GOLD
				gmat.emission = C_GOLD
		if field != null:
			field.show_message("Cistern bulkhead lifted.", 3.0)
		return true)

	# East Shortcut Bulkhead blocking Door_courtyard until the 3-step puzzle is solved.
	_cistern_gate = Props.node(self, Vector3(17.2, 0.0, 0.0))
	Props.tbox(_cistern_gate, Vector3(0.55, 3.8, 5.8), Vector3(0.0, 1.9, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_cistern_gate_solid = _solid_box(Vector3(0.65, 3.8, 6.0), Vector3(17.2, 1.9, 0.0))
	if FieldState.flag("forest_cistern_shortcut_open"):
		_open_cistern_gate(false)


func _clear_cistern_plug(animate: bool) -> void:
	if _cistern_plug_solid and is_instance_valid(_cistern_plug_solid):
		_cistern_plug_solid.use_collision = false
	if _cistern_plug and is_instance_valid(_cistern_plug):
		if animate:
			var tw := _cistern_plug.create_tween()
			tw.tween_property(_cistern_plug, "position", Vector3(4.2, 0.0, -4.5), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			_cistern_plug.position = Vector3(4.2, 0.0, -4.5)


func _open_cistern_baffle(animate: bool) -> void:
	if _cistern_baffle_solid and is_instance_valid(_cistern_baffle_solid):
		_cistern_baffle_solid.use_collision = false
	if _cistern_baffle and is_instance_valid(_cistern_baffle):
		if animate:
			var tw := _cistern_baffle.create_tween()
			tw.tween_property(_cistern_baffle, "position:y", 2.3, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_cistern_baffle.position.y = 2.3


func _open_cistern_gate(animate: bool) -> void:
	if _cistern_gate_solid and is_instance_valid(_cistern_gate_solid):
		_cistern_gate_solid.use_collision = false
	if _cistern_gate and is_instance_valid(_cistern_gate):
		if animate:
			var tw := _cistern_gate.create_tween()
			tw.tween_property(_cistern_gate, "position:y", 3.6, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		else:
			_cistern_gate.position.y = 3.6


# =============================================================================
# ROOM 8 — OVERGROWN BALCONIES (Spiralling Rooftop Winch Climb + Open Battle Drop-Offs)
# =============================================================================
func _build_balconies(rng: RandomNumberGenerator) -> void:
	# Clear central ground-level highway lane (X = -4.2..+4.2, Z = -24..+24) kept completely
	# unobstructed so the Geldast Frontier Crawler can drive up once the relays are restored!
	Props.tbox(self, Vector3(44.0, 0.02, 48.0), Vector3(0.0, 0.01, 0.0), Color(0.14, 0.16, 0.17), "asphalt")
	Props.tbox(self, Vector3(7.6, 0.024, 48.0), Vector3(0.0, 0.014, 0.0), C_CONCRETE_DARK, "concrete")
	for sz: float in [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:
		Props.box(self, Vector3(0.18, 0.02, 2.6), Vector3(0.0, 0.028, sz), Color(0.66, 0.56, 0.24))

	_ruined_tower(Vector3(-18.5, 0.0, 16.0), Vector3(7.5, 8.6, 7.5), 4.0, rng)
	_ruined_tower(Vector3(18.5, 0.0, 16.0), Vector3(7.5, 8.2, 7.5), -5.0, rng)
	_ruined_tower(Vector3(-18.5, 0.0, -16.0), Vector3(7.5, 9.4, 7.5), -3.0, rng)
	_ruined_tower(Vector3(18.5, 0.0, -16.0), Vector3(7.5, 9.0, 7.5), 6.0, rng)

	# --- Step 1: Enterable South-West Ruined Tower -> Immediate Stairwell Climb (Y = 0.0 -> 1.8) ---
	# Block walking straight up the lower road on foot before Tahba is defeated; once the Frontier
	# Crawler route opens (won_forest_tahba), the crossbar is visibly smashed open and pushed aside.
	if FieldState.flag("won_forest_tahba"):
		Props.tbox(self, Vector3(0.45, 1.35, 0.45), Vector3(-3.7, 0.65, 16.2), C_CONCRETE_DARK, "concrete", Vector3(0.0, 0.0, 14.0))
		Props.tbox(self, Vector3(0.45, 1.15, 0.45), Vector3(3.7, 0.55, 16.2), C_CONCRETE_DARK, "concrete", Vector3(0.0, 0.0, -18.0))
		Props.tbox(self, Vector3(3.2, 0.30, 0.30), Vector3(-2.6, 0.18, 15.1), C_RUST, "rust", Vector3(0.0, 34.0, 8.0))
		Props.tbox(self, Vector3(3.6, 0.30, 0.30), Vector3(3.1, 0.18, 14.8), C_RUST, "rust", Vector3(0.0, -42.0, -6.0))
	else:
		_solid_box(Vector3(8.0, 2.2, 0.55), Vector3(0.0, 1.1, 16.2))
		Props.tbox(self, Vector3(7.8, 0.32, 0.32), Vector3(0.0, 1.25, 16.2), C_RUST, "rust")
		Props.tbox(self, Vector3(0.45, 2.4, 0.45), Vector3(-3.7, 1.2, 16.2), C_CONCRETE_DARK, "concrete")
		Props.tbox(self, Vector3(0.45, 2.4, 0.45), Vector3(3.7, 1.2, 16.2), C_CONCRETE_DARK, "concrete")

	# Flooded storm-drain washout & steep fractured concrete slabs beneath the north underpass:
	# clearly explains why Wyr & Estar take the balconies on foot even after the tracked Crawler churns through.
	# Stacked cleanly >= 6 mm above the Y = 0.026 concrete highway (pool top 0.032, grates top 0.038) to prevent z-fighting.
	Props.tbox(self, Vector3(7.6, 0.012, 6.4), Vector3(0.0, 0.026, -16.0), Color(0.14, 0.24, 0.26), "water")
	for gx_w: float in [-2.0, 0.0, 2.0]:
		Props.tbox(self, Vector3(1.1, 0.012, 0.75), Vector3(gx_w, 0.032, -14.2), C_RUST, "metal")
	Props.tbox(self, Vector3(3.4, 0.85, 2.6), Vector3(-1.9, 0.36, -15.4), C_CONCRETE, "concrete", Vector3(22.0, 12.0, -8.0))
	Props.tbox(self, Vector3(3.2, 0.95, 2.8), Vector3(1.8, 0.42, -16.0), C_CONCRETE_DARK, "concrete", Vector3(26.0, -14.0, 10.0))
	Props.tbox(self, Vector3(2.2, 0.60, 1.8), Vector3(0.0, 0.28, -14.8), C_CONCRETE_PALE, "concrete", Vector3(18.0, 6.0, -5.0))
	_solid_box(Vector3(8.2, 1.8, 1.6), Vector3(0.0, 0.9, -14.2))
	var washout_look := Props.node(self, Vector3(0.0, 0.0, -12.6))
	_examine(washout_look, "Inspect", func(f: FieldScene):
		await f.say("Wyr", "Flooded drainage washout and steep shattered slabs. We'd lose our footing down there.", "wyr", f.leader.figure)
		await f.say("Aurora", "Heavy treads like the Frontier Crawler could churn right through it, though. Best keep to the rooftops on foot.", "aurora", null))

	# Enterable SW tower ground vestibule -> concrete stairwell ramp rising to Rooftop 1 (Y = 1.8).
	Props.tbox(self, Vector3(9.5, 0.03, 10.5), Vector3(-9.2, 0.015, 15.2), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(0.65, 5.2, 10.8), Vector3(-13.8, 2.6, 15.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.75, 5.2, 10.8), Vector3(-13.8, 2.6, 15.2))
	_cutaway_wall(Vector3(-9.2, 2.6, 20.4), Vector3(9.4, 5.2, 0.6), Vector3(0.0, 0.0, 1.0), C_CONCRETE)
	_slope_slab(Vector3(-9.2, 0.0, 18.8), Vector3(-9.2, 1.8, 12.6), 3.6, 0.36, "concrete", C_CONCRETE_PALE)

	# --- Rooftop 1: South-West Apartment Roof (Y = 1.8, X = -14.5..-4.5, Z = 4.0..12.6) ---
	_platform(Vector3(-9.5, 1.58, 8.3), Vector3(10.0, 0.44, 8.6), C_CONCRETE_PALE)
	_apartment_interior(Vector3(-11.8, 1.8, 9.6), -16.0)

	# --- Step 2: Winch-Hook Rooftop Zip East Across the Highway -> Rooftop 2 (Y = 3.2) ---
	# Broad open-edged rooftop arena where BalconyStalkerA patrols (enemies & party can be knocked off!).
	_platform(Vector3(10.2, 2.98, 4.5), Vector3(11.6, 0.44, 11.0), C_CONCRETE)
	_winch_anchor(Vector3(4.6, 3.75, 6.2), "zip", Vector3(6.4, 3.2, 6.2), Callable(), 12.5, 2.8)
	_winch_anchor(Vector3(-4.7, 2.35, 6.2), "zip", Vector3(-6.4, 1.8, 6.2), Callable(), 12.5, 2.8)
	_apartment_interior(Vector3(13.2, 3.2, 7.6), 78.0)

	# --- Step 3: Winch-Hook Rooftop Zip West Across the Highway -> Rooftop 3 (Y = 4.4) ---
	# Open-edged gutted apartment roof housing Aurora Beat 2 kitchen & BalconyStalkerB!
	_platform(Vector3(-10.2, 4.18, -4.5), Vector3(11.6, 0.44, 11.0), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-4.6, 4.95, -2.5), "zip", Vector3(-6.4, 4.4, -2.5), Callable(), 12.5, 2.8)
	_winch_anchor(Vector3(4.6, 3.75, -0.5), "zip", Vector3(6.4, 3.2, -0.5), Callable(), 12.5, 2.8)
	_cutaway_wall(Vector3(-15.8, 5.8, -4.5), Vector3(0.55, 2.8, 10.6), Vector3(-1.0, 0.0, 0.0), C_CONCRETE)

	# Aurora Beat 2: Ruined Apartment Kitchen / Child's Room Alcove on Rooftop 3.
	var kit := Props.node(self, Vector3(-13.4, 4.4, -6.4))
	Props.tbox(kit, Vector3(2.4, 2.2, 0.35), Vector3(0.0, 1.1, -1.2), C_CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(kit, Vector3(1.5, 0.78, 0.72), Vector3(0.0, 0.39, -0.65), C_CONCRETE_DARK, "concrete")
	Props.box(kit, Vector3(0.18, 0.18, 0.18), Vector3(-0.35, 0.88, -0.62), Color(0.76, 0.36, 0.28))
	Props.box(kit, Vector3(0.14, 0.14, 0.14), Vector3(-0.14, 0.86, -0.58), Color(0.32, 0.58, 0.72))
	Props.cyl(kit, 0.06, 0.06, 0.14, Vector3(0.38, 0.85, -0.64), Color(0.86, 0.82, 0.74), Vector3.ZERO, 6)
	var kit_use := Props.node(self, Vector3(-12.4, 4.4, -4.8))
	_examine(kit_use, "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_aurora_beat2"):
			await f.say("Wyr", "A rusted kitchen counter and a couple of painted blocks. Still sitting where someone left them.", "wyr", f.leader.figure)
			return
		FieldState.set_flag("forest_aurora_beat2")
		var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
		await f.say("Estar", "Look at the tiled wall behind this counter... and those little painted blocks on the shelf. This was someone's kitchen.", "estar", est_fig)
		await f.say("Aurora", "{c:teal}...Warm light on tile. Steam from a kettle, someone calling down a hallway...{/c}", "aurora", null)
		await f.say("Wyr", "Aurora?", "wyr", f.leader.figure)
		await f.say("Aurora", "...Never mind. It's nothing. Let's keep moving north.", "aurora", null))

	# Optional NE Rooftop Treasure Perch (Y = 4.4): Zip east from Rooftop 3 across the chasm!
	_platform(Vector3(11.4, 4.18, -9.2), Vector3(7.6, 0.44, 7.6), C_CONCRETE)
	_winch_anchor(Vector3(7.8, 4.95, -8.2), "zip", Vector3(9.4, 4.4, -8.2), Callable(), 15.0, 2.2)
	_winch_anchor(Vector3(-4.6, 4.95, -8.2), "zip", Vector3(-6.4, 4.4, -8.2), Callable(), 15.0, 2.2)
	_chest("forest_balconies_east_chest", Vector3(12.6, 4.4, -10.2), -90.0, {"marks": 260, "pouch": {"Potion": 1}})

	# --- Step 4: Final Winch-Hook Zip North onto High Penthouse Skyway Deck (Y = 5.4) ---
	# Flush with Room 9's south skyway deck so the ascent flows continuously upward!
	_platform(Vector3(0.0, 5.18, -17.6), Vector3(11.2, 0.44, 10.8), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-4.2, 5.95, -12.4), "zip", Vector3(-4.2, 5.4, -14.2), Callable(), 11.5, 2.6)
	_winch_anchor(Vector3(-6.8, 4.95, -9.6), "zip", Vector3(-6.8, 4.4, -8.0), Callable(), 11.5, 2.6)
	for gx: float in [-4.5, 4.5]:
		Props.tbox(self, Vector3(1.0, 3.6, 1.0), Vector3(gx, 7.2, -21.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.0, 3.6, 1.0), Vector3(gx, 7.2, -21.6))
	Props.lantern(self, Vector3(-3.6, 5.4, -20.4), 2.1)
	Props.lantern(self, Vector3(3.6, 5.4, -20.4), 2.1)


# =============================================================================
# ROOM 9 — SKYWAY GIRDER CROSSING (Elevated Y = 5.4 Highway Overpass + Terminal #2)
# =============================================================================
func _build_skyway(rng: RandomNumberGenerator) -> void:
	const DECK_Y := 5.4
	# Clear ground-level avenue below (Y = 0.0) for the Frontier Crawler + dark chasm void.
	Props.tbox(self, Vector3(44.0, 0.02, 48.0), Vector3(0.0, 0.01, 0.0), Color(0.08, 0.10, 0.12), "asphalt")
	Props.tbox(self, Vector3(7.6, 0.024, 48.0), Vector3(0.0, 0.014, 0.0), C_CONCRETE_DARK, "concrete")
	# Layered high-altitude mist bank drifting below the skyway to convey the sheer drop.
	for layer_spec: Array in [
		[1.1, Color(0.42, 0.49, 0.55, 0.58)],
		[2.3, Color(0.50, 0.57, 0.62, 0.34)],
		[3.4, Color(0.58, 0.64, 0.68, 0.16)],
	]:
		var fog_plane := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(88.0, 88.0)
		fog_plane.mesh = pm
		fog_plane.position = Vector3(0.0, float(layer_spec[0]), 0.0)
		fog_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		fmat.albedo_color = layer_spec[1]
		fog_plane.material_override = fmat
		add_child(fog_plane)
	# Elevated South Highway Deck (Z = +6..+24, Y = 5.4) & North Overlook Approach Deck (Z = -24..-6, Y = 5.4).
	# All Room 9 platforms have lethal drop-off borders (unannounced — players discover ring-outs naturally).
	_platform(Vector3(0.0, DECK_Y - 0.22, 15.0), Vector3(28.0, 0.44, 18.0), C_CONCRETE_DARK, true)
	_platform(Vector3(0.0, DECK_Y - 0.22, -15.0), Vector3(28.0, 0.44, 18.0), C_CONCRETE_DARK, true)
	_ruined_tower(Vector3(-18.0, 0.0, 15.0), Vector3(7.5, 13.8, 8.0), 4.0, rng)
	_ruined_tower(Vector3(18.0, 0.0, 15.0), Vector3(7.5, 13.2, 8.0), -6.0, rng)
	_ruined_tower(Vector3(-18.0, 0.0, -15.0), Vector3(7.5, 14.4, 8.0), -4.0, rng)
	_ruined_tower(Vector3(18.0, 0.0, -15.0), Vector3(7.5, 14.0, 8.0), 5.0, rng)

	# Broken concrete highway Jersey barriers lining the south & north skyway decks.
	for bz: float in [14.0, -14.0]:
		Props.tbox(self, Vector3(0.6, 0.95, 7.5), Vector3(-13.4, DECK_Y + 0.475, bz), C_CONCRETE_PALE, "concrete")
		_solid_box(Vector3(0.7, 1.1, 7.6), Vector3(-13.4, DECK_Y + 0.55, bz))
		Props.tbox(self, Vector3(0.6, 0.95, 7.5), Vector3(13.4, DECK_Y + 0.475, bz), C_CONCRETE_PALE, "concrete")
		_solid_box(Vector3(0.7, 1.1, 7.6), Vector3(13.4, DECK_Y + 0.55, bz))

	# --- Enterable West Collapsed Overpass Ramp -> South Chasm Gantry (Y = 5.4 -> 7.8) ---
	_cutaway_wall(Vector3(-13.0, DECK_Y + 2.6, 14.5), Vector3(0.6, 5.2, 7.2), Vector3(-1.0, 0.0, 0.0), C_CONCRETE)
	_slope_slab(Vector3(-9.5, DECK_Y, 18.2), Vector3(-9.5, DECK_Y + 2.4, 11.0), 3.4, 0.36, "concrete", C_CONCRETE_PALE)
	_platform(Vector3(-9.5, DECK_Y + 2.22, 8.2), Vector3(6.4, 0.36, 5.6), C_CONCRETE_PALE, true)
	FieldLedge.make(self, Vector3(-6.6, DECK_Y + 2.4, 8.2), Vector3(-4.4, DECK_Y, 8.2), false)
	# Optional East Gantry Cache (Y = 7.8): Winch-Hook zip across above the south skyway deck!
	_platform(Vector3(9.5, DECK_Y + 2.22, 8.2), Vector3(6.0, 0.36, 5.6), C_CONCRETE, true)
	_winch_anchor(Vector3(6.7, DECK_Y + 2.85, 8.2), "zip", Vector3(8.2, DECK_Y + 2.4, 8.2), Callable(), 14.0, 2.4)
	FieldLedge.make(self, Vector3(9.5, DECK_Y + 2.4, 10.8), Vector3(9.5, DECK_Y, 13.0), false)
	_chest("forest_skyway_gantry_chest", Vector3(10.8, DECK_Y + 2.4, 7.6), -90.0, {"marks": 240, "pouch": {"Ether": 1}})

	# Chasm pit curbs flush with Z = +/-6.0 so Wyr can never slip off the deck edge into a narrow gap,
	# while keeping Winch-Hook line-of-sight rays unblocked (pit_curb group).
	_pit_curb(Vector3(12.2, 4.0, 12.0), Vector3(-8.3, DECK_Y + 2.0, 0.0))
	_pit_curb(Vector3(10.2, 4.0, 12.0), Vector3(9.3, DECK_Y + 2.0, 0.0))
	_sky_gap_blocker = _pit_curb(Vector3(6.8, 4.0, 12.0), Vector3(1.0, DECK_Y + 2.0, 0.0))
	# Outer deck side curbs & upper gantry chasm curbs to prevent sliding off deck sides.
	for sx: float in [-14.15, 14.15]:
		_pit_curb(Vector3(0.3, 3.6, 18.0), Vector3(sx, DECK_Y + 1.8, 15.0))
		_pit_curb(Vector3(0.3, 3.6, 18.0), Vector3(sx, DECK_Y + 1.8, -15.0))
	_pit_curb(Vector3(6.6, 2.4, 0.3), Vector3(-9.5, DECK_Y + 3.6, 5.25))
	_pit_curb(Vector3(0.3, 2.4, 5.8), Vector3(-12.85, DECK_Y + 3.6, 8.2))
	_pit_curb(Vector3(6.2, 2.4, 0.3), Vector3(9.5, DECK_Y + 3.6, 5.25))
	_pit_curb(Vector3(0.3, 2.4, 5.8), Vector3(12.65, DECK_Y + 3.6, 8.2))

	# --- Signature Combo Step 1: Winch-Hook swings the Rusted I-Beam Rail into alignment ---
	var aligned := FieldState.flag("forest_skyway_girder_aligned")
	_sky_girder = Props.node(self, Vector3(-4.2, DECK_Y, 6.0))
	# Extend south end 1.2 m onto the South Highway Deck (Z = +7.2) and stop north end at Z = -7.0
	# right in front of the upright SkywayMarbleLatch switch so the switch is never hidden under the beam.
	Props.tbox(_sky_girder, Vector3(0.95, 0.36, 14.2), Vector3(0.0, 0.18, -5.9), C_RUST, "metal")
	Props.box(_sky_girder, Vector3(0.10, 0.18, 14.0), Vector3(-0.42, 0.42, -5.9), C_GOLD)
	Props.box(_sky_girder, Vector3(0.10, 0.18, 14.0), Vector3(0.42, 0.42, -5.9), C_GOLD)
	# Solid collider attached to _sky_girder (in pit_curb group so Wyr can't walk through the beam
	# while marbles and Winch-Hook line-of-sight rays still pass cleanly).
	var girder_body := StaticBody3D.new()
	girder_body.position = Vector3(0.0, 0.32, -5.9)
	girder_body.collision_layer = 1
	girder_body.collision_mask = 0
	girder_body.add_to_group("pit_curb")
	var girder_cs := CollisionShape3D.new()
	var girder_shape := BoxShape3D.new()
	girder_shape.size = Vector3(0.95, 0.64, 14.2)
	girder_cs.shape = girder_shape
	girder_body.add_child(girder_cs)
	_sky_girder.add_child(girder_body)
	_sky_girder.rotation_degrees.y = 0.0 if aligned else -34.0

	var girder_anchor := _winch_anchor(Vector3.ZERO, "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag("forest_skyway_girder_aligned"):
			return
		FieldState.set_flag("forest_skyway_girder_aligned")
		Sfx.play("menu_confirm")
		var tw := _sky_girder.create_tween()
		tw.tween_property(_sky_girder, "rotation_degrees:y", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		f.show_message("I-beam rail locked across the chasm.", 3.0), 11.5, 2.6)
	# Bolt the anchor directly onto the top of the I-beam (beam top local Y = 0.36, anchor base offset = -0.44 -> Y = 0.80)
	# so it sits firmly on the girder and swings with it instead of floating midair.
	girder_anchor.reparent(_sky_girder, false)
	girder_anchor.position = Vector3(0.0, 0.80, -2.0)
	if aligned:
		girder_anchor.set_meta("disabled", true)

	# --- Signature Combo Step 2: Roll a Marble along the aligned I-Beam to drop the Highway Bridge ---
	var bridge_open := FieldState.flag("forest_skyway_bridge_open")
	var latch_pos := Vector3(-4.2, DECK_Y, -7.45)
	var latch_col: Color = C_GOLD if bridge_open else C_TEAL
	# Raised upright switch housing + glowing bullseye + beacon lamp so it reads clearly from the default camera.
	Props.tbox(self, Vector3(1.05, 0.30, 1.05), latch_pos + Vector3(0.0, 0.15, 0.0), C_STEEL, "metal")
	Props.tbox(self, Vector3(1.05, 1.20, 0.30), latch_pos + Vector3(0.0, 0.60, -0.38), C_STEEL, "metal")
	_pit_curb(Vector3(1.10, 1.50, 1.10), latch_pos + Vector3(0.0, 0.75, -0.05))
	var latch_glow := Props.glow(self, Vector3(0.76, 0.14, 0.76), latch_pos + Vector3(0.0, 0.34, 0.05), latch_col)
	var latch_beacon := Props.glow(self, Vector3(0.46, 0.46, 0.46), latch_pos + Vector3(0.0, 1.42, -0.38), latch_col)
	var trigger_bridge := func() -> bool:
		if not FieldState.flag("forest_skyway_girder_aligned") or FieldState.flag("forest_skyway_bridge_open"):
			return false
		FieldState.set_flag("forest_skyway_bridge_open")
		Sfx.play("menu_confirm")
		_lower_skyway_bridge(true)
		for glow_n in [latch_glow, latch_beacon]:
			if glow_n and is_instance_valid(glow_n):
				var gmat := (glow_n as MeshInstance3D).material_override as StandardMaterial3D
				if gmat:
					gmat.albedo_color = C_GOLD
					gmat.emission = C_GOLD
		if field != null:
			field.show_message("Highway drawbridge lowered.", 3.0)
		return true
	var latch_node := Props.node(self, latch_pos)
	latch_node.name = "SkywayMarbleLatch"
	latch_node.add_to_group("marble_plate")
	latch_node.add_to_group("marble_target")
	latch_node.set_meta("radius", 0.78)
	latch_node.set_meta("reach", 16.5)
	latch_node.set_meta("on_marble", trigger_bridge)

	# South-deck marble intake funnel on the girder's south mouth (Z = +7.0) so aiming & rolling
	# a marble onto the aligned I-beam smoothly guides it straight across into SkywayMarbleLatch.
	var mouth_pos := Vector3(-4.2, DECK_Y + 0.04, 7.0)
	var girder_funnel := Props.node(self, mouth_pos)
	girder_funnel.name = "SkywayGirderFunnel"
	girder_funnel.add_to_group("marble_groove")
	girder_funnel.add_to_group("marble_target")
	girder_funnel.set_meta("radius", 0.85)
	girder_funnel.set_meta("reach", 11.5)
	girder_funnel.set_meta("max_dy", 1.2)
	girder_funnel.set_meta("bank_node", latch_node)
	girder_funnel.set_meta("on_marble_node", func(m: Node3D) -> bool:
		if not FieldState.flag("forest_skyway_girder_aligned") or FieldState.flag("forest_skyway_bridge_open"):
			return false
		var start_pt := Vector3(-4.2, DECK_Y + 0.42, 7.0)
		var end_pt := Vector3(-4.2, DECK_Y + 0.42, -7.45)
		var tw := m.create_tween()
		tw.tween_property(m, "global_position", start_pt, 0.08)
		tw.tween_property(m, "global_position", end_pt, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(func() -> void:
			trigger_bridge.call()
			if is_instance_valid(m):
				m.queue_free())
		return true)

	# Highway drawbridge deck spanning X = -2.2..+4.2 across Z = -6..+6 at Y = 5.4.
	_sky_bridge = Props.node(self, Vector3(1.0, DECK_Y + 0.02, -6.0))
	Props.tbox(_sky_bridge, Vector3(6.4, 0.36, 12.6), Vector3(0.0, -0.16, 6.3), C_CONCRETE_PALE, "concrete")
	Props.box(_sky_bridge, Vector3(0.18, 0.55, 12.4), Vector3(-3.1, 0.30, 6.3), C_RUST)
	Props.box(_sky_bridge, Vector3(0.18, 0.55, 12.4), Vector3(3.1, 0.30, 6.3), C_RUST)
	_sky_bridge_solid = _solid_box(Vector3(6.4, 0.36, 12.6), Vector3(1.0, DECK_Y - 0.18, 0.0))
	_sky_bridge_solid.use_collision = FieldState.flag("forest_skyway_bridge_open")
	_sky_bridge.rotation_degrees.x = 0.0 if FieldState.flag("forest_skyway_bridge_open") else 78.0
	if FieldState.flag("forest_skyway_bridge_open"):
		_lower_skyway_bridge(false)

	# --- Sheltered Highway Control Booth + Save Terminal #2 (EREMERTH 02) right outside Tahba's door ---
	Props.tbox(self, Vector3(5.4, 0.03, 5.4), Vector3(5.2, DECK_Y + 0.015, -18.5), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(0.55, 3.6, 5.4), Vector3(7.9, DECK_Y + 1.8, -18.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.65, 3.6, 5.4), Vector3(7.9, DECK_Y + 1.8, -18.5))
	Props.tbox(self, Vector3(5.6, 3.6, 0.55), Vector3(5.2, DECK_Y + 1.8, -21.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(5.6, 3.6, 0.65), Vector3(5.2, DECK_Y + 1.8, -21.2))
	var booth_roof := Props.tbox(self, Vector3(5.8, 0.32, 5.6), Vector3(5.2, DECK_Y + 3.76, -18.5), C_STEEL, "metal")
	booth_roof.add_to_group("canopy")
	booth_roof.set_meta("canopy_min_y", DECK_Y + 3.4)
	_forest_terminal(Vector3(4.2, DECK_Y, -18.8), -15.0, "EREMERTH 02", "from_terminal")

	# --- Grand North Archway to High Overlook Plaza (Tahba's Rooftop Arena) ---
	for gx: float in [-4.4, 4.4]:
		Props.tbox(self, Vector3(1.2, 4.8, 1.2), Vector3(gx, DECK_Y + 2.4, -21.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.2, 4.8, 1.2), Vector3(gx, DECK_Y + 2.4, -21.6))
	var arch_top := Props.tbox(self, Vector3(10.2, 0.85, 1.4), Vector3(0.0, DECK_Y + 4.8, -21.6), C_CONCRETE, "concrete")
	arch_top.add_to_group("canopy")
	arch_top.set_meta("canopy_min_y", DECK_Y + 4.2)
	Props.lantern(self, Vector3(-3.4, DECK_Y, -20.2), 2.2)
	Props.lantern(self, Vector3(3.4, DECK_Y, -20.2), 2.2)


func extra_battle_exits(area: Rect2, platform_y: float) -> Array:
	var out: Array = []
	if kind == "skyway" and FieldState.flag("forest_skyway_bridge_open") and absf(platform_y - 5.4) < 0.8:
		if area.position.y < -10.0:
			# North Skyway Deck: lowered drawbridge at south edge (X = -2.2..+4.2, Z = -6.0).
			out.append({
				"pos": Vector3(1.0, 5.4, -6.0),
				"inside": Vector3(1.0, 5.4, 7.2),
				"facing": PI,
				"width": 6.0,
				"inward": Vector3(0.0, 0.0, -1.0),
				"label": "south across the drawbridge",
			})
		elif area.end.y > 10.0:
			# South Skyway Deck: lowered drawbridge at north edge (X = -2.2..+4.2, Z = +6.0).
			out.append({
				"pos": Vector3(1.0, 5.4, 6.0),
				"inside": Vector3(1.0, 5.4, -7.2),
				"facing": 0.0,
				"width": 6.0,
				"inward": Vector3(0.0, 0.0, 1.0),
				"label": "north across the drawbridge",
			})
	return out


func _lower_skyway_bridge(animate: bool) -> void:
	if _sky_bridge_solid and is_instance_valid(_sky_bridge_solid):
		_sky_bridge_solid.use_collision = true
	if _sky_gap_blocker and is_instance_valid(_sky_gap_blocker):
		_sky_gap_blocker.collision_layer = 0
	if _sky_bridge and is_instance_valid(_sky_bridge):
		if animate:
			var tw := _sky_bridge.create_tween()
			tw.tween_property(_sky_bridge, "rotation_degrees:x", 0.0, 0.90).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			_sky_bridge.rotation_degrees.x = 0.0


# =============================================================================
# ROOM 10 — HIGH OVERLOOK PLAZA (Sky-High 16x16 Square Rooftop Arena + Tahba Duel)
# =============================================================================
func _build_overlook(rng: RandomNumberGenerator) -> void:
	const STAGE_Y := 1.6
	var pad_c := Vector3(0.0, STAGE_Y, -1.0)
	# Multi-layer canyon mist bank far below so the sky-high altitude reads immediately.
	for layer_spec: Array in [
		[-6.0, Color(0.56, 0.54, 0.58, 0.22)],
		[-9.0, Color(0.52, 0.50, 0.55, 0.42)],
		[-12.0, Color(0.48, 0.47, 0.52, 0.68)],
	]:
		var fog_plane := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(110.0, 110.0)
		fog_plane.mesh = pm
		fog_plane.position = Vector3(0.0, float(layer_spec[0]), 0.0)
		fog_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		fmat.albedo_color = layer_spec[1]
		fog_plane.material_override = fmat
		add_child(fog_plane)

	# 16 x 16 m square elevated rooftop deck (Y = 1.6, centered at (0, 1.6, -1.0), X = -8..+8, Z = -9..+7)
	# with open air drop-offs on all four sides and deep concrete support piers plunging into the mist.
	_platform(Vector3(0.0, STAGE_Y - 0.25, -1.0), Vector3(16.0, 0.50, 16.0), C_CONCRETE_PALE, true)
	for px: float in [-6.8, 6.8]:
		for pz: float in [-7.8, 5.8]:
			Props.tbox(self, Vector3(1.15, 14.0, 1.15), Vector3(px, STAGE_Y - 7.5, pz), C_CONCRETE_DARK, "concrete")
	# Perimeter pit curbs on the field (keeps field walking safe off open air; ignored by Winch-Hook & battle).
	_pit_curb(Vector3(0.3, 2.4, 16.2), Vector3(-8.15, STAGE_Y + 1.2, -1.0))
	_pit_curb(Vector3(0.3, 2.4, 16.2), Vector3(8.15, STAGE_Y + 1.2, -1.0))
	for side_x: float in [-5.4, 5.4]:
		_pit_curb(Vector3(5.4, 2.4, 0.3), Vector3(side_x, STAGE_Y + 1.2, 7.15))
		_pit_curb(Vector3(5.4, 2.4, 0.3), Vector3(side_x, STAGE_Y + 1.2, -9.15))

	# Weathered amber/rust hazard stripes along all four straight outer edges (top = 1.614, >= 6 mm above 1.60).
	for si in 6:
		var offset := -6.25 + float(si) * 2.5
		var hcol: Color = Color(0.68, 0.54, 0.22) if (si % 2 == 0) else C_RUST
		Props.box(self, Vector3(1.75, 0.012, 0.34), pad_c + Vector3(offset, 0.008, -7.45), hcol)
		Props.box(self, Vector3(1.75, 0.012, 0.34), pad_c + Vector3(offset, 0.008, 7.45), hcol)
		Props.box(self, Vector3(0.34, 0.012, 1.75), pad_c + Vector3(-7.45, 0.008, offset), hcol)
		Props.box(self, Vector3(0.34, 0.012, 1.75), pad_c + Vector3(7.45, 0.008, offset), hcol)

	# Central weathered Architect compass-seal inlay (clean 6 mm vertical steps so zero faces are coplanar).
	Props.tcyl(self, 2.2, 2.25, 0.010, pad_c + Vector3(0.0, 0.006, 0.0), C_STEEL, "metal", Vector3.ZERO, 8)
	Props.tcyl(self, 1.85, 1.9, 0.010, pad_c + Vector3(0.0, 0.012, 0.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, 8)
	Props.box(self, Vector3(3.6, 0.010, 0.16), pad_c + Vector3(0.0, 0.018, 0.0), C_STEEL)
	Props.box(self, Vector3(0.16, 0.010, 3.6), pad_c + Vector3(0.0, 0.018, 0.0), C_STEEL)
	Props.glow(self, Vector3(0.45, 0.012, 0.45), pad_c + Vector3(0.0, 0.024, 0.0), C_TEAL)

	# Narrow South Approach Bridge (from Door_skyway at Z = +18.4 to south edge of square deck at Z = +7.0).
	_platform(Vector3(0.0, STAGE_Y - 0.22, 13.0), Vector3(5.6, 0.44, 12.0), C_CONCRETE_DARK)
	_pit_curb(Vector3(0.3, 2.4, 12.2), Vector3(-2.95, STAGE_Y + 1.2, 13.0))
	_pit_curb(Vector3(0.3, 2.4, 7.6), Vector3(2.95, STAGE_Y + 1.2, 15.2))
	_pit_curb(Vector3(0.3, 2.4, 1.8), Vector3(2.95, STAGE_Y + 1.2, 7.9))
	for gx: float in [-3.1, 3.1]:
		Props.tbox(self, Vector3(1.0, 3.8, 1.0), Vector3(gx, STAGE_Y + 1.9, 17.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.0, 3.8, 1.0), Vector3(gx, STAGE_Y + 1.9, 17.6))
	Props.lantern(self, Vector3(-2.3, STAGE_Y, 16.2), 2.1)
	Props.lantern(self, Vector3(2.3, STAGE_Y, 16.2), 2.1)

	# Visible East-Side Steel Service Staircase / Maintenance Hatch just outside the arena:
	# connects the south bridge east flank down to the under-deck service catwalk (used by Estar during the duel).
	Props.tbox(self, Vector3(3.6, 0.28, 3.2), Vector3(4.6, STAGE_Y - 0.14, 10.2), C_STEEL, "metal")
	Props.tbox(self, Vector3(0.14, 1.0, 3.2), Vector3(6.35, STAGE_Y + 0.50, 10.2), C_RUST, "metal")
	Props.tbox(self, Vector3(3.6, 1.0, 0.14), Vector3(4.6, STAGE_Y + 0.50, 11.75), C_RUST, "metal")
	# Yellow-striped maintenance hatch opening + steel ladder/stairs plunging down to the under-deck catwalk.
	Props.box(self, Vector3(1.3, 0.06, 1.3), Vector3(4.9, STAGE_Y + 0.02, 9.8), Color(0.06, 0.07, 0.08))
	Props.box(self, Vector3(1.5, 0.04, 0.12), Vector3(4.9, STAGE_Y + 0.04, 10.48), Color(0.76, 0.62, 0.22))
	_pit_curb(Vector3(0.3, 2.4, 3.2), Vector3(2.95, STAGE_Y + 1.2, 10.2))
	_slope_slab(Vector3(4.9, STAGE_Y - 0.1, 9.2), Vector3(4.9, STAGE_Y - 4.4, 3.4), 1.8, 0.22, "girder", C_STEEL)
	# Visible under-deck steel catwalk glimpse beneath the SE overhang.
	Props.tbox(self, Vector3(12.0, 0.28, 5.0), Vector3(0.0, STAGE_Y - 4.55, 2.6), C_STEEL, "metal")

	# Narrow North Exit Walkway (from north edge Z = -9.0 to Door_border_gate at Z = -18.4).
	_platform(Vector3(0.0, STAGE_Y - 0.22, -14.0), Vector3(5.6, 0.44, 10.0), C_CONCRETE_DARK)
	_pit_curb(Vector3(0.3, 2.4, 10.2), Vector3(-2.95, STAGE_Y + 1.2, -14.0))
	_pit_curb(Vector3(0.3, 2.4, 10.2), Vector3(2.95, STAGE_Y + 1.2, -14.0))
	for ngx: float in [-3.1, 3.1]:
		Props.tbox(self, Vector3(0.95, 3.6, 0.95), Vector3(ngx, STAGE_Y + 1.8, -17.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(0.95, 3.6, 0.95), Vector3(ngx, STAGE_Y + 1.8, -17.6))
	Props.lantern(self, Vector3(-2.3, STAGE_Y, -16.6), 2.1)
	Props.lantern(self, Vector3(2.3, STAGE_Y, -16.6), 2.1)

	# Distant valley spires & far mountain ridges beyond the open rooftop drop-offs.
	for sp: Array in [
		[Vector3(-28.0, -8.0, -34.0), Vector3(7.0, 22.0, 7.0)],
		[Vector3(-12.0, -10.0, -42.0), Vector3(9.0, 19.0, 8.0)],
		[Vector3(14.0, -9.0, -38.0), Vector3(8.0, 21.0, 7.5)],
		[Vector3(30.0, -8.0, -32.0), Vector3(7.5, 20.0, 7.0)],
	]:
		Props.tbox(self, sp[1], sp[0], Color(0.28, 0.32, 0.36), "concrete", Vector3(0.0, rng.randf_range(-12.0, 12.0), 0.0))

	if FieldState.flag("won_forest_tahba"):
		var rim_look := Props.node(self, Vector3(0.0, STAGE_Y, -8.2))
		_examine(rim_look, "Look", func(f: FieldScene):
			await f.say("Wyr", "The border valley sits clear below us. The descent road north is open.", "wyr", f.leader.figure))


# =============================================================================
# ROOM 11 — NORTHERN BORDER ROAD (Enemy-Free Descent from Rooftops + Ground-Level Crawler Stop)
# =============================================================================
func _build_border_gate(rng: RandomNumberGenerator) -> void:
	# South elevated rooftop landing (Y = 4.0) descending via a wide concrete overpass ramp
	# straight down to the ground-level border highway (Y = 0.0), where the Frontier Crawler parks.
	_platform(Vector3(0.0, 3.82, 17.5), Vector3(11.0, 0.36, 7.2), C_CONCRETE_PALE)
	_slope_slab(Vector3(0.0, 0.0, 4.0), Vector3(0.0, 4.0, 14.0), 5.6, 0.36, "concrete", C_CONCRETE_PALE)
	for sx_r: float in [-3.0, 3.0]:
		_pit_curb(Vector3(0.3, 2.2, 10.2), Vector3(sx_r, 3.1, 9.0))
	for sx_p: float in [-5.65, 5.65]:
		_pit_curb(Vector3(0.3, 2.4, 7.4), Vector3(sx_p, 5.2, 17.5))
	for gx: float in [-3.8, 3.8]:
		Props.tbox(self, Vector3(1.0, 3.6, 1.0), Vector3(gx, 5.8, 19.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.0, 3.6, 1.0), Vector3(gx, 5.8, 19.6))
	Props.lantern(self, Vector3(-3.0, 4.0, 18.6), 2.1)
	Props.lantern(self, Vector3(3.0, 4.0, 18.6), 2.1)

	# Ground-level border highway & gravel apron (Y = 0.0, cleanly layered >= 6 mm apart).
	Props.tbox(self, Vector3(8.4, 0.012, 26.0), Vector3(0.0, 0.008, -8.5), C_CONCRETE_DARK, "concrete")
	for sz: float in [-18.0, -13.0, -8.0, -3.0, 2.0]:
		Props.box(self, Vector3(0.18, 0.010, 2.2), Vector3(0.0, 0.020, sz), Color(0.66, 0.56, 0.24))
	# Ground-level Crawler pull-off pad on the west shoulder (clear of the highway).
	Props.tbox(self, Vector3(7.6, 0.012, 12.0), Vector3(-8.4, 0.008, -3.0), C_CONCRETE, "concrete")

	# Framing ruined city towers & sparse pines along the border canyon.
	_ruined_tower(Vector3(-15.5, 0.0, 12.0), Vector3(6.8, 9.2, 7.2), 5.0, rng)
	_ruined_tower(Vector3(15.5, 0.0, 12.0), Vector3(6.8, 8.8, 7.2), -6.0, rng)
	_sparse_tree(Vector3(11.5, 0.0, -4.5), 4.8)
	_sparse_tree(Vector3(12.2, 0.0, -13.5), 4.4)
	_sparse_tree(Vector3(-13.2, 0.0, -14.0), 4.6)

	# Scenic northern border archway & Cairnwell signpost (Z = -19.2).
	for bgx: float in [-4.6, 4.6]:
		Props.tbox(self, Vector3(1.2, 4.4, 1.2), Vector3(bgx, 2.2, -19.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.2, 4.4, 1.2), Vector3(bgx, 2.2, -19.2))
	Props.lantern(self, Vector3(-3.6, 0.0, -17.8), 2.2)
	Props.lantern(self, Vector3(3.6, 0.0, -17.8), 2.2)
	var sign_post := Props.node(self, Vector3(3.6, 0.0, -15.5))
	Props.tbox(sign_post, Vector3(0.14, 1.35, 0.14), Vector3(0.0, 0.675, 0.0), C_RUST, "metal")
	Props.tbox(sign_post, Vector3(1.15, 0.52, 0.10), Vector3(0.0, 1.22, 0.08), C_CONCRETE_PALE, "concrete")
	_examine(sign_post, "Read", func(f: FieldScene):
		await f.say("Wyr", "\"Northern Border Road — Cairnwell Valley ahead.\" The highway's clear from here.", "wyr", f.leader.figure))

	# Frontier Crawler Fast-Travel Stop parked naturally on the ground-level border road!
	if FieldState.flag("won_forest_tahba"):
		_transport_stop = TransportService.spawn_stop(self, _eremerth_stop_cfg())


func _eremerth_stop_cfg() -> Dictionary:
	return {
		"town_id": "eremerth",
		"bus_pos": Vector3(-8.2, 0.0, -3.0),
		"bus_yaw_deg": 180.0,
		"driver_pos": Vector3(-5.8, 0.0, -3.0),
		"driver_yaw_deg": 90.0,
		"disembark_spot": Vector3(-4.5, 0.0, -3.0),
		"disembark_yaw_deg": -90.0,
		"arrive_from": Vector3(-8.2, 0.0, -16.0),
		"arrive_yaw_deg": 0.0,
		"depart_mid": Vector3(-8.2, 0.0, -8.5),
		"depart_mid_yaw": 180.0,
		"depart_end": Vector3(-8.2, 0.0, -16.0),
		"depart_yaw_deg": 180.0,
		"cam_board_pos": Vector3(-1.2, 3.0, -6.2),
		"cam_board_look": Vector3(-8.0, 1.2, -3.0),
		"cam_exit_pos": Vector3(-1.2, 3.8, -1.5),
		"cam_exit_look": Vector3(-8.2, 1.2, -8.0),
		"cam_arrive_pos": Vector3(-1.2, 3.8, -6.5),
		"cam_arrive_look": Vector3(-8.2, 1.2, -3.5),
	}


func _spawn_tahba_actor(pos: Vector3, yaw := 0.0) -> Combatant:
	var packed := load(TAHBA_SCENE) as PackedScene
	var c := packed.instantiate() as Combatant
	c.name = "TahbaActor"
	c.display_name = "Tahba"
	c.set_physics_process(false)
	add_child(c)
	c.global_position = pos
	c.rotation.y = yaw
	# Hide combat NameLabel / SkillLabel so "Monk" or "Unnamed" never floats above him in cutscenes.
	var lbl := c.get_node_or_null("NameLabel") as Label3D
	if lbl:
		lbl.visible = false
	for ch in c.find_children("*", "Label3D", true, false):
		(ch as Label3D).visible = false
	return c


func _play_tahba_intro_and_duel(f: FieldScene) -> void:
	_tahba_busy = true
	await f.scene_begin(true)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	# --- Aurora Beat 3: City lights memory over the valley ---
	if not FieldState.flag("forest_aurora_beat3"):
		FieldState.set_flag("forest_aurora_beat3")
		f.camera.hold_shot(Vector3(6.5, 6.2, 11.5), Vector3(0.0, 2.4, -24.0), 1.1)
		await f.say("Aurora", "{c:teal}...Look out across the valley. Hundreds of windows, all of them lit gold against the evening.{/c}", "aurora", null)
		await f.say("Aurora", "{c:teal}I remember the towers after dark. Noise drifting up from the streets below—{/c}{cut}", "aurora", null)
	# --- Tahba leaps down onto the rooftop arena! ---
	var tahba := _spawn_tahba_actor(Vector3(0.0, 5.2, -11.5), PI)
	f.camera.hold_shot(Vector3(5.6, 4.4, 5.8), Vector3(0.0, 2.6, -4.2), 0.85)
	var jump_tw := tahba.create_tween()
	jump_tw.tween_property(tahba, "global_position", Vector3(0.0, 1.6, -5.2), 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await jump_tw.finished
	Sfx.play("hit_heavy")
	await f.say("Tahba", "So the rumors out of Geldast were true. A Royal Guard walking around with a live Pense on their arm.", "older_wyr", tahba)
	await f.say("Wyr", "Who are you? Step away from the road.", "wyr", f.leader.figure)
	await f.say("Tahba", "Tahba. I lead a kingdom far north of this valley. When word reached me that an Architect mind had woken up, I came to see who was carrying her.", "older_wyr", tahba)
	await f.say("Estar", "A tortoise martial artist? Wait—that stance. Those are forms straight out of pre-collapse training reels!", "estar", est_fig, "surprised")
	await f.say("Tahba", "Heh. Good eye, scholar. Old books and dusty tapes—and plenty of bruised knuckles. Step aside, apprentice. I want a clean test of the Guard.", "older_wyr", tahba)
	await f.say("Tahba", "No steel drawn to the death—just push your opponent off the rooftop brink. Show me what kind of Guard is carrying that Pensé.", "older_wyr", tahba)
	await f.say("Estar", "Careful near the edge, Wyr! I'll watch from the side.", "estar", est_fig)
	var tahba_pos := tahba.global_position
	tahba.queue_free()
	await f.scene_end()
	await f.start_set_fight([
		{"scene": TAHBA_SCENE, "pos": tahba_pos, "facing": PI, "name": "TahbaBoss", "display": "Tahba", "boss_flag": true},
	], {"kind": "tahba_duel", "boss": true, "can_escape": false, "solo_leader": true, "defeat": "retry"})


func _play_tahba_aftermath(f: FieldScene) -> void:
	FieldState.set_flag("won_forest_tahba")
	await f.scene_begin(true)
	var tahba := _spawn_tahba_actor(Vector3(0.0, 1.6, -4.2), PI)
	f.camera.hold_shot(Vector3(5.6, 4.4, 4.6), Vector3(0.0, 2.6, -2.5), 0.9)
	await f.say("Tahba", "Hah! Caught me off-balance, and your mage even put a lift under my shell before I hit the canyon. Fair fight, Guard.", "older_wyr", tahba)
	await f.say("Wyr", "You got your answer. We're not looking for a war.", "wyr", f.leader.figure)
	await f.say("Tahba", "Good. Because whatever sleeps in the deeper ruins north of here isn't going to be as polite as I was. Keep your eyes open past the border.", "older_wyr", tahba)
	await f.say("Tahba", "And since you got those old highway relays humming again, your Geldast crawlers can reach the border road just down the north stairs. We'll meet again, Wyr. You too, Aurora.", "older_wyr", tahba)
	await f.say("Aurora", "...He already knew my name. Thank you, Tahba.", "aurora", null)
	# Tahba departs down the northern border trail.
	var tw := tahba.create_tween()
	tw.tween_property(tahba, "global_position", Vector3(0.0, 1.6, -11.5), 1.1).set_trans(Tween.TRANS_SINE)
	await tw.finished
	tahba.queue_free()
	await f.announce("Eremerth Stone Forest cleared! Geldast Transport now reaches the *Northern Border Road* stop below.")
	await f.scene_end()
