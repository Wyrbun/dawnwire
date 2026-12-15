class_name HallingboughDecor
extends Node3D
## Hallingbough Village (eastern frontier farming & milling village east of Hallingbough Field).
## Features The Hearth & Grain Inn (rest + save), Doran's Supply Stall (Potions/Ethers/Revives),
## a turning wooden windmill, rural timber-and-plaster cottages, and the village square story beat
## where Elder Rowan warns Wyr about the bandits holding Geldast scholars in the Hollow Stockade.

const INN_PRICE := 25
const INN_ENTRY := "from_inn"

const SHOPS := {
	"torin": {
		"name": "Torin's Forge & Outfitters",
		"keeper": "Torin",
		"slots": ["weapon", "armour"],
		"mood": "happy",
		"line": "Salvaged springsteel and copper-threaded wards—forged right here in Hallingbough. Take a look.",
		"stock": ["serrated_broadsword", "conductor_rod", "brigandine_coat", "woven_ward_robe"],
	},
	"sera": {
		"name": "Sera's Curio Cart",
		"keeper": "Sera",
		"slot": "accessory",
		"mood": "happy",
		"line": "Trinkets pulled from the old road towers and tuned for travelers. Every piece carries a little edge.",
		"stock": ["vanguards_vambrace", "parry_buckler_pin", "kindling_lens", "bottle_cap_charm"],
	},
}

const C_GRASS := Color(0.32, 0.40, 0.25)
const C_DIRT := Color(0.43, 0.35, 0.25)
const C_PLASTER := Color(0.76, 0.72, 0.64)
const C_ROOF := Color(0.46, 0.27, 0.19)
const C_WOOD := Color(0.45, 0.33, 0.21)
const C_WOOD_DARK := Color(0.32, 0.22, 0.14)
const C_STONE := Color(0.46, 0.45, 0.43)
const C_HAY := Color(0.74, 0.64, 0.34)
const C_WARM_WIN := Color(0.95, 0.78, 0.42)

var field: FieldScene = null
var people := {}
var _windmill_blades: Node3D = null
var _quest_busy := false
var _inn_gate_busy := false
var _transport_spawned := false
var _transport_stop: Dictionary = {}
var shop_window: ShopWindow = null


func _ready() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).music = "hallingbough_village"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4505
	_add_ground_skirt(C_GRASS)
	_roads_and_plaza(rng)
	_village_well()
	_inn()
	_provisioner_stall()
	_smithy_stall()
	_accessory_cart()
	_windmill()
	_cottages(rng)
	_perimeter(rng)
	_west_vista(rng)
	_people()
	_set_lines()
	if FieldState.flag(TransportService.FLAG):
		_spawn_hallingbough_transport()


func _process(delta: float) -> void:
	if _windmill_blades and is_instance_valid(_windmill_blades):
		_windmill_blades.rotation.x += delta * 0.42
	if field == null or _quest_busy or field.in_scene or field.changing or field.leader == null:
		return
	if not FieldState.flag("hallingbough_bandit_quest"):
		var at := field.leader.global_position
		if Vector2(at.x, at.z).length() < 6.8:
			_play_village_story_beat(field)
	elif not FieldState.flag("hallingbough_north_objective") and not _inn_gate_busy:
		var at := field.leader.global_position
		if at.z < -20.2 or (FieldState.flag("bandit_scholars_rescued") and at.x < -22.6):
			_nudge_to_inn(field)


func field_enter(f: FieldScene) -> void:
	field = f
	if await TransportService.play_arrival_if_pending(f, _transport_stop):
		return
	if not FieldState.flag("hallingbough_entered"):
		FieldState.set_flag("hallingbough_entered")
		await f.scene_begin(true)
		await _village_intro(f)
		await f.scene_end()
	elif FieldState.flag("bandit_scholars_rescued") and not FieldState.flag("hallingbough_free_inn_offered"):
		FieldState.set_flag("hallingbough_free_inn_offered")
		await f.scene_begin(true)
		var oona: Combatant = people.get("oona", null)
		var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
		f.camera.hold_shot(Vector3(-15.5, 4.2, -1.5), Vector3(-11.2, 1.2, -8.2), 0.9)
		await f.say("Oona", "There are our heroes! Scholar Hal already told us what you did out at the stockade. A room at the Hearth & Grain is yours tonight—on the house!", "tamsin", oona, "happy")
		await f.say("Estar", "A real bed after that bunker floor? Yes, please! Let's go talk to Oona.", "estar", est_fig, "happy")
		await f.scene_end()


# --- Environment & Architecture ------------------------------------------------

func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


func _add_ground_skirt(col: Color) -> void:
	var skirt := Props.node(self)
	skirt.name = "GroundSkirt"
	Props.tbox(skirt, Vector3(260.0, 0.2, 260.0), Vector3(0, -0.26, 0), col, "grass")


func _roads_and_plaza(rng: RandomNumberGenerator) -> void:
	# Packed earth road entering from Hallingbough Field (West X=-26 -> Square X=0 -> East X=+11).
	for i in 16:
		var rx := -28.0 + float(i) * 2.5
		Props.tbox(self, Vector3(2.8, 0.016, 4.4 + rng.randf_range(-0.25, 0.25)),
				Vector3(rx, 0.008 + float(i % 2) * 0.003, rng.randf_range(-0.18, 0.18)),
				C_DIRT.darkened(rng.randf_range(0.0, 0.06)), "dirt")
	# Central village square around the stone well.
	Props.tbox(self, Vector3(13.5, 0.016, 12.5), Vector3(0.0, 0.010, 0.0), C_DIRT.lightened(0.04), "dirt")
	# Side lanes: north to the Inn & Windmill, south to Doran's Stall & South Cottage.
	Props.tbox(self, Vector3(3.2, 0.014, 7.5), Vector3(-10.5, 0.005, -4.5), C_DIRT, "dirt")
	Props.tbox(self, Vector3(3.2, 0.014, 7.5), Vector3(-10.5, 0.005, 4.5), C_DIRT, "dirt")
	Props.tbox(self, Vector3(3.4, 0.014, 8.5), Vector3(9.0, 0.005, -5.0), C_DIRT, "dirt")
	Props.tbox(self, Vector3(3.2, 0.014, 8.0), Vector3(8.5, 0.005, 5.5), C_DIRT, "dirt")
	# Grass tufts across open village greens.
	Props.grass(self, Vector3(-18.0, 0, -12.0), Vector2(10.0, 10.0), 26, rng)
	Props.grass(self, Vector3(-18.0, 0, 12.0), Vector2(10.0, 10.0), 26, rng)
	Props.grass(self, Vector3(2.0, 0, -14.0), Vector2(12.0, 8.0), 24, rng)
	Props.grass(self, Vector3(1.5, 0, 14.0), Vector2(12.0, 8.0), 24, rng)


func _village_well() -> void:
	var w := Props.node(self, Vector3(0.0, 0.0, 0.0))
	w.name = "VillageWell"
	Props.tcyl(w, 1.35, 1.48, 0.95, Vector3(0, 0.475, 0), C_STONE, "stone", Vector3.ZERO, 8, true)
	# Steel rim band seated cleanly around the upper stone wall (top Y=0.85, below stone top Y=0.95).
	Props.tcyl(w, 1.43, 1.45, 0.14, Vector3(0, 0.78, 0), Props.STEEL_DARK, "metal", Vector3.ZERO, 8)
	# Dark water surface sitting cleanly above the stone cap without coplanar overlap.
	Props.cyl(w, 1.05, 1.05, 0.05, Vector3(0, 0.985, 0), Color(0.10, 0.16, 0.22), Vector3.ZERO, 8)
	for sx: float in [-1.18, 1.18]:
		Props.tbox(w, Vector3(0.16, 2.25, 0.16), Vector3(sx, 1.68, 0), C_WOOD_DARK, "wood")
		Props.box(w, Vector3(0.22, 0.24, 0.22), Vector3(sx, 1.02, 0), Props.RUST_DARK)
	# Properly pitched gable roof (front +Z slopes down with +26 deg, back -Z slopes down with -26 deg)
	# patched with a corrugated scrap iron sheet on one slope.
	Props.tbox(w, Vector3(2.9, 0.12, 1.45), Vector3(0, 2.92, -0.61), C_ROOF, "wood", Vector3(-26, 0, 0))
	Props.tbox(w, Vector3(2.9, 0.12, 1.45), Vector3(0, 2.92, 0.61), Color(0.42, 0.43, 0.42).lerp(Props.RUST, 0.45), "corrugated", Vector3(26, 0, 0))
	Props.tbox(w, Vector3(2.96, 0.14, 0.18), Vector3(0, 3.25, 0.0), Props.RUST_DARK, "rust")
	Props.tcyl(w, 0.07, 0.07, 2.3, Vector3(0, 1.85, 0), Props.STEEL_DARK, "metal", Vector3(0, 0, 90), 6)
	_solid(Vector3(2.8, 2.4, 2.8), Vector3(0.0, 1.2, 0.0))
	# Warm lanterns framing the square & a wooden village notice board.
	Props.lantern(self, Vector3(-6.2, 0.0, -5.6), 2.2)
	Props.lantern(self, Vector3(6.2, 0.0, -5.6), 2.2)
	Props.lantern(self, Vector3(-6.2, 0.0, 5.6), 2.2)
	Props.lantern(self, Vector3(6.2, 0.0, 5.6), 2.2)
	# Notice board on the north-west corner of the square.
	var nb := Props.node(self, Vector3(-4.8, 0.0, -5.8), 18.0)
	Props.tbox(nb, Vector3(0.14, 2.0, 0.14), Vector3(-0.75, 1.0, 0), C_WOOD_DARK, "wood")
	Props.tbox(nb, Vector3(0.14, 2.0, 0.14), Vector3(0.75, 1.0, 0), C_WOOD_DARK, "wood")
	Props.tbox(nb, Vector3(1.65, 1.05, 0.10), Vector3(0, 1.45, 0), C_WOOD, "wood")
	Props.box(nb, Vector3(0.45, 0.52, 0.12), Vector3(-0.32, 1.48, 0.02), Color(0.86, 0.82, 0.72))
	Props.box(nb, Vector3(0.42, 0.44, 0.12), Vector3(0.28, 1.42, 0.02), Color(0.84, 0.79, 0.68))
	_solid(Vector3(1.8, 2.0, 0.5), Vector3(-4.8, 1.0, -5.8), 18.0)
	_examine_at(Vector3(-4.5, 0.0, -4.8), "Read", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "'Alidurai Road CLOSED until the rockslide is cleared. Travelers eastbound or westbound are warned to stay off the western hollow trail.'", "wyr"],
			["Aurora", "So the villagers already know those bandits are camped out west.", "aurora"],
		]))


func _inn() -> void:
	# The Hearth & Grain Inn (North-West, centered at (-10.5, 0, -12.2), facing south).
	# Built over salvaged concrete foundation blocks with patched sheet-metal & timber walls.
	var at := Vector3(-10.5, 0.0, -12.2)
	var inn := Props.node(self, at, 0.0)
	inn.name = "HallingboughInn"
	var sheet := Color(0.43, 0.44, 0.42).lerp(Props.RUST, 0.30)
	# Salvaged concrete block foundation & weathered concrete/timber core.
	Props.tbox(inn, Vector3(9.4, 0.60, 6.8), Vector3(0, 0.30, 0), C_STONE.darkened(0.14), "concrete", Vector3.ZERO, true)
	Props.tbox(inn, Vector3(8.8, 3.35, 6.2), Vector3(0, 2.275, 0), C_PLASTER.darkened(0.10), "concrete", Vector3.ZERO, true)
	# Salvaged corrugated sheet-metal cladding bolted over the lower east/west walls & corners.
	Props.tbox(inn, Vector3(8.92, 1.45, 6.26), Vector3(0, 1.32, 0), sheet, "corrugated", Vector3.ZERO, true)
	Props.tbox(inn, Vector3(3.1, 1.55, 0.12), Vector3(-2.6, 2.95, 3.12), Props.RUST_DARK.lightened(0.08), "rust")
	Props.tbox(inn, Vector3(2.8, 1.25, 0.12), Vector3(2.8, 2.85, 3.12), C_WOOD, "wood")
	for tx: float in [-4.38, -1.45, 1.45, 4.38]:
		Props.tbox(inn, Vector3(0.24, 3.45, 6.38), Vector3(tx, 2.28, 0), Props.STEEL_DARK, "metal")
	Props.tbox(inn, Vector3(9.05, 0.24, 6.42), Vector3(0, 3.92, 0), C_WOOD_DARK, "wood")
	# Stepped gable-end infill walls under the pitched roof so the attic isn't hollow.
	Props.tbox(inn, Vector3(8.6, 0.85, 4.1), Vector3(0, 4.38, 0), C_WOOD_DARK, "wood")
	Props.tbox(inn, Vector3(8.6, 0.72, 2.1), Vector3(0, 5.05, 0), sheet.darkened(0.12), "corrugated")
	# Properly pitched gable roof (-28 deg back, +28 deg front) with patched metal sheets & ridge beam.
	Props.tbox(inn, Vector3(9.8, 0.18, 4.30), Vector3(0, 4.59, -1.86), C_ROOF.darkened(0.06), "wood", Vector3(-28, 0, 0))
	Props.tbox(inn, Vector3(9.8, 0.18, 4.30), Vector3(0, 4.59, 1.86), sheet.lerp(C_ROOF, 0.45), "corrugated", Vector3(28, 0, 0))
	# Overlapping salvaged scrap-metal roof patches bolted cleanly above the front roof slope.
	Props.tbox(inn, Vector3(3.2, 0.08, 2.3), Vector3(-2.4, 4.90, 1.60), Props.RUST, "corrugated", Vector3(28, 0, 0))
	Props.tbox(inn, Vector3(2.8, 0.08, 2.0), Vector3(2.6, 4.52, 2.29), Color(0.32, 0.39, 0.43), "corrugated", Vector3(28, 0, 0))
	Props.tbox(inn, Vector3(9.9, 0.22, 0.26), Vector3(0, 5.62, 0.0), Props.STEEL_DARK, "metal")
	# Concrete flue base + rusted steel stovepipe chimney with rain cap.
	Props.tbox(inn, Vector3(1.15, 1.55, 1.15), Vector3(-3.0, 4.85, -1.5), C_STONE.darkened(0.10), "concrete")
	Props.tcyl(inn, 0.26, 0.30, 2.1, Vector3(-3.0, 6.45, -1.5), Props.RUST_DARK, "rust", Vector3.ZERO, 8)
	Props.tcyl(inn, 0.44, 0.44, 0.08, Vector3(-3.0, 7.62, -1.5), Props.STEEL_DARK, "metal", Vector3.ZERO, 8)
	# Salvaged timber porch with corrugated scrap awning supported on steel pipe posts.
	Props.tbox(inn, Vector3(5.8, 0.28, 2.1), Vector3(0, 0.14, 4.05), C_WOOD, "wood")
	Props.tbox(inn, Vector3(5.6, 0.10, 2.15), Vector3(0, 2.92, 4.10), sheet.darkened(0.08), "corrugated", Vector3(14, 0, 0))
	for px: float in [-2.55, 2.55]:
		Props.tcyl(inn, 0.08, 0.08, 2.65, Vector3(px, 1.52, 4.95), Props.STEEL_DARK, "metal", Vector3.ZERO, 6)
	Props.tbox(inn, Vector3(1.4, 2.35, 0.14), Vector3(0, 1.45, 3.17), C_WOOD_DARK, "wood")
	for wx: float in [-2.85, 2.85]:
		Props.glow(inn, Vector3(1.25, 1.15, 0.12), Vector3(wx, 2.35, 3.18), C_WARM_WIN)
		Props.box(inn, Vector3(1.38, 0.10, 0.16), Vector3(wx, 1.74, 3.20), Props.STEEL_DARK)
		Props.box(inn, Vector3(1.38, 0.10, 0.16), Vector3(wx, 2.94, 3.20), Props.STEEL_DARK)
	# Painted scrap-metal Inn sign bolted above the porch awning.
	Props.tbox(inn, Vector3(2.4, 0.54, 0.10), Vector3(0, 3.38, 3.32), Props.STEEL_DARK, "metal")
	Props.box(inn, Vector3(2.1, 0.36, 0.12), Vector3(0, 3.38, 3.34), Color(0.82, 0.72, 0.50))
	# Rain barrel & firewood stack beside the porch.
	Props.tcyl(inn, 0.36, 0.38, 0.92, Vector3(-3.8, 0.46, 3.8), Props.RUST, "rust", Vector3.ZERO, 8, true)
	Props.lantern(self, at + Vector3(3.1, 0.0, 4.8), 2.1)
	_solid(Vector3(9.4, 4.2, 7.4), at + Vector3(0, 2.1, 0.3))


func _provisioner_stall() -> void:
	# Doran's Provisioner Stall (South-West, (-10.5, 0, 11.6), facing north).
	var at := Vector3(-10.5, 0.0, 11.6)
	var st := Props.node(self, at, 180.0)
	st.name = "ProvisionerStall"
	Props.tbox(st, Vector3(5.6, 0.12, 3.8), Vector3(0, 0.06, 0), C_WOOD_DARK, "wood")
	Props.tbox(st, Vector3(4.8, 0.96, 0.85), Vector3(0, 0.54, 1.35), C_WOOD, "wood")
	for px: float in [-2.55, 2.55]:
		for pz: float in [-1.65, 1.65]:
			Props.tbox(st, Vector3(0.18, 2.6, 0.18), Vector3(px, 1.35, pz), C_WOOD_DARK, "wood")
	# Sloped fabric market awning.
	Props.tbox(st, Vector3(5.8, 0.10, 4.4), Vector3(0, 2.75, 0.1), Color(0.28, 0.44, 0.34), "cloth", Vector3(12, 0, 0))
	# Goods on the counter (potion bottles, herb bundles, supply crates).
	Props.cyl(st, 0.11, 0.13, 0.28, Vector3(-1.2, 1.16, 1.32), Color(0.85, 0.25, 0.25), Vector3.ZERO, 6)
	Props.cyl(st, 0.11, 0.13, 0.28, Vector3(-0.85, 1.16, 1.36), Color(0.28, 0.62, 0.92), Vector3.ZERO, 6)
	Props.tbox(st, Vector3(0.85, 0.72, 0.78), Vector3(1.6, 0.42, -0.6), C_WOOD, "wood", Vector3(0, 14, 0))
	Props.tcyl(st, 0.34, 0.34, 0.92, Vector3(-1.7, 0.52, -0.7), Props.RUST, "rust", Vector3.ZERO, 8, true)
	Props.lantern(self, at + Vector3(-3.2, 0.0, -2.1), 1.9)
	_solid(Vector3(5.8, 2.4, 3.8), at + Vector3(0, 1.2, 0))




func _smithy_stall() -> void:
	# Torin's Forge & Outfitters (East-North market lane, (11.2, 0, -4.0), facing west toward square).
	var at := Vector3(11.2, 0.0, -4.0)
	var st := Props.node(self, at, 90.0)
	st.name = "HallingboughSmithy"
	Props.tbox(st, Vector3(5.6, 0.14, 3.8), Vector3(0, 0.07, 0), C_STONE.darkened(0.12), "stone")
	Props.tbox(st, Vector3(4.8, 0.96, 0.85), Vector3(0, 0.54, 1.35), C_WOOD_DARK, "wood")
	for px: float in [-2.55, 2.55]:
		for pz: float in [-1.65, 1.65]:
			Props.tbox(st, Vector3(0.20, 2.65, 0.20), Vector3(px, 1.38, pz), Props.STEEL_DARK, "metal")
	# Sloped corrugated iron smithy awning.
	Props.tbox(st, Vector3(5.8, 0.10, 4.4), Vector3(0, 2.78, 0.1), Props.RUST.lerp(C_ROOF, 0.35), "corrugated", Vector3(12, 0, 0))
	# Stone forge hearth, glowing embers, anvil & display weapon/armour rack.
	Props.tbox(st, Vector3(1.3, 0.95, 1.1), Vector3(1.65, 0.52, -0.75), C_STONE, "stone")
	Props.glow(st, Vector3(0.75, 0.16, 0.65), Vector3(1.65, 1.02, -0.75), Color(1.0, 0.45, 0.12))
	Props.tbox(st, Vector3(0.75, 0.55, 0.38), Vector3(-1.45, 0.34, -0.55), Props.STEEL_DARK, "metal")
	Props.box(st, Vector3(1.15, 0.12, 0.08), Vector3(-0.9, 1.08, 1.35), Color(0.62, 0.66, 0.72), Vector3(0, 12, 0))
	Props.box(st, Vector3(0.95, 0.14, 0.14), Vector3(0.8, 1.08, 1.35), Color(0.35, 0.68, 0.86), Vector3(0, -10, 0))
	Props.lantern(self, at + Vector3(-2.3, 0.0, -2.6), 2.0)
	_solid(Vector3(3.8, 2.5, 5.8), at + Vector3(0, 1.25, 0))


func _accessory_cart() -> void:
	# Sera's Curio Cart (East-South market lane, (10.4, 0, 7.6), facing west toward square).
	var at := Vector3(10.4, 0.0, 7.6)
	var ct := Props.node(self, at, 90.0)
	ct.name = "HallingboughCurioCart"
	Props.tbox(ct, Vector3(4.6, 0.32, 2.6), Vector3(0, 0.56, 0), C_WOOD, "wood")
	for wx: float in [-1.55, 1.55]:
		Props.tcyl(ct, 0.44, 0.44, 0.16, Vector3(wx, 0.44, 1.38), C_WOOD_DARK, "wood", Vector3(90, 0, 0), 10)
		Props.tcyl(ct, 0.44, 0.44, 0.16, Vector3(wx, 0.44, -1.38), C_WOOD_DARK, "wood", Vector3(90, 0, 0), 10)
	for px: float in [-2.1, 2.1]:
		for pz: float in [-1.15, 1.15]:
			Props.tbox(ct, Vector3(0.14, 2.15, 0.14), Vector3(px, 1.75, pz), C_WOOD_DARK, "wood")
	# Warm striped market canopy & glowing curio display trays.
	Props.tbox(ct, Vector3(4.9, 0.10, 3.1), Vector3(0, 2.86, 0.05), Color(0.56, 0.34, 0.52), "cloth", Vector3(10, 0, 0))
	Props.glow(ct, Vector3(0.45, 0.10, 0.35), Vector3(-0.9, 0.78, 0.65), Color(0.95, 0.78, 0.35))
	Props.glow(ct, Vector3(0.45, 0.10, 0.35), Vector3(0.75, 0.78, 0.65), Color(0.45, 0.85, 0.92))
	Props.lantern(self, at + Vector3(-2.1, 0.0, 2.2), 1.95)
	_solid(Vector3(3.0, 2.4, 4.8), at + Vector3(0, 1.2, 0))


func _windmill() -> void:
	# Hallingbough Windmill (North-East rise, (14.5, 0, -11.8)) — matches the vista from Hallingbough Field!
	var at := Vector3(14.5, 0.0, -11.8)
	var wm := Props.node(self, at, 0.0)
	wm.name = "HallingboughWindmill"
	# Heavy concrete/stone base + tapered timber tower banded with salvaged rusted steel hoops.
	Props.tcyl(wm, 2.75, 3.15, 2.6, Vector3(0, 1.3, 0), C_STONE, "concrete", Vector3.ZERO, 10, true)
	Props.tcyl(wm, 2.92, 2.95, 0.24, Vector3(0, 2.48, 0), Props.STEEL_DARK, "metal", Vector3.ZERO, 10)
	Props.tcyl(wm, 1.65, 2.65, 8.4, Vector3(0, 6.8, 0), C_WOOD, "wood", Vector3.ZERO, 10, true)
	Props.tcyl(wm, 2.28, 2.34, 0.20, Vector3(0, 5.4, 0), Props.RUST_DARK, "rust", Vector3.ZERO, 10)
	Props.tcyl(wm, 1.92, 1.98, 0.20, Vector3(0, 8.2, 0), Props.STEEL_DARK, "metal", Vector3.ZERO, 10)
	Props.tcyl(wm, 0.25, 1.95, 2.2, Vector3(0, 12.0, 0), C_ROOF, "wood", Vector3.ZERO, 10)
	# Warm upper mill window pitched -6.8 deg to match the tapered timber tower (no wall clipping).
	var mill_win := Props.glow(wm, Vector3(0.75, 0.95, 0.12), Vector3(0, 4.6, 2.46), C_WARM_WIN)
	mill_win.rotation_degrees = Vector3(-6.8, 0, 0)
	Props.box(wm, Vector3(0.92, 0.10, 0.18), Vector3(0, 4.08, 2.53), Props.STEEL_DARK, Vector3(-6.8, 0, 0))
	Props.box(wm, Vector3(0.92, 0.10, 0.18), Vector3(0, 5.12, 2.41), Props.STEEL_DARK, Vector3(-6.8, 0, 0))
	# Curved cylindrical wooden door (5 staves hugging the tapered 10-sided stone base at -8.75 deg),
	# framed by curved iron strap bands, angled jambs, a curved lintel, and a stone step.
	var stave_angles := [-10.0, -5.0, 0.0, 5.0, 10.0]
	for si in stave_angles.size():
		var piv := Props.node(wm, Vector3.ZERO, stave_angles[si])
		var plank_col := C_WOOD_DARK if si % 2 == 0 else C_WOOD_DARK.lightened(0.06)
		Props.tbox(piv, Vector3(0.30, 2.04, 0.12), Vector3(0, 1.06, 3.05), plank_col, "wood", Vector3(-8.75, 0, 0))
		# Curved horizontal iron strap bands wrapping across the door face.
		Props.box(piv, Vector3(0.31, 0.09, 0.06), Vector3(0, 1.58, 3.03), Props.STEEL_DARK, Vector3(-8.75, 0, 0))
		Props.box(piv, Vector3(0.31, 0.09, 0.06), Vector3(0, 0.56, 3.19), Props.STEEL_DARK, Vector3(-8.75, 0, 0))
		# Curved timber lintel header & stone threshold step following the tower arc.
		Props.tbox(piv, Vector3(0.33, 0.18, 0.20), Vector3(0, 2.13, 2.92), C_WOOD, "wood", Vector3(-8.75, 0, 0))
		Props.tbox(piv, Vector3(0.36, 0.14, 0.34), Vector3(0, 0.07, 3.26), C_STONE.darkened(0.10), "stone")
	# Angled doorframe side jambs hugging the stone taper & iron door handle.
	for j_ang: float in [-13.5, 13.5]:
		var jpiv := Props.node(wm, Vector3.ZERO, j_ang)
		Props.tbox(jpiv, Vector3(0.16, 2.14, 0.20), Vector3(0, 1.09, 3.06), C_WOOD, "wood", Vector3(-8.75, 0, 0))
	var hpiv := Props.node(wm, Vector3.ZERO, 7.5)
	Props.box(hpiv, Vector3(0.07, 0.22, 0.08), Vector3(0, 1.06, 3.13), Props.RUST, Vector3(-8.75, 0, 0))
	# Rotating 4-blade wooden sails mounted on the west face (facing Hallingbough Field!).
	_windmill_blades = Props.node(wm, Vector3(-2.15, 9.6, 0.0))
	Props.tcyl(_windmill_blades, 0.28, 0.28, 0.85, Vector3(0.15, 0, 0), C_WOOD_DARK, "wood", Vector3(0, 0, 90), 8)
	for k in 4:
		var arm := Props.node(_windmill_blades, Vector3.ZERO)
		arm.rotation_degrees.x = float(k) * 90.0 + 25.0
		Props.tbox(arm, Vector3(0.14, 4.8, 0.16), Vector3(-0.22, 2.4, 0), C_WOOD_DARK, "wood")
		Props.tbox(arm, Vector3(0.06, 3.8, 0.92), Vector3(-0.24, 2.75, 0.42), Color(0.84, 0.78, 0.66), "cloth")
	# Stacked grain sacks & wooden cart outside the mill door.
	for s_pos: Vector3 in [Vector3(-2.4, 0.35, 2.8), Vector3(-1.7, 0.35, 3.1), Vector3(-2.05, 0.88, 2.95)]:
		Props.tcyl(wm, 0.32, 0.38, 0.70, s_pos, Color(0.68, 0.60, 0.44), "cloth", Vector3(0, 0, 12), 7)
	_solid(Vector3(6.2, 6.0, 6.2), at + Vector3(0, 3.0, 0))


func _cottages(rng: RandomNumberGenerator) -> void:
	_cottage(Vector3(17.5, 0.0, 1.5), -90.0, Color(0.56, 0.54, 0.50), Color(0.42, 0.40, 0.38).lerp(Props.RUST, 0.42), 0)
	_cottage(Vector3(12.0, 0.0, 12.8), 180.0, Color(0.52, 0.51, 0.47), Color(0.30, 0.37, 0.41).lerp(Props.RUST, 0.36), 1)
	# Golden hay bales & salvaged scrap barrel beside the south-east cottage.
	for hb: Vector3 in [Vector3(5.8, 0.5, 13.8), Vector3(7.1, 0.5, 14.3), Vector3(6.4, 1.4, 14.0)]:
		Props.tbox(self, Vector3(1.15, 0.95, 0.95), hb, C_HAY, "cloth", Vector3(0, rng.randf_range(-12, 12), 0))
	Props.tcyl(self, 0.34, 0.34, 0.95, Vector3(7.8, 0.475, 12.6), Props.RUST, "rust", Vector3.ZERO, 8, true)
	_solid(Vector3(2.8, 1.8, 2.0), Vector3(6.5, 0.9, 13.8))


## Frontier cottage cobbled together from salvaged precast concrete slabs, bolted corrugated
## sheet-metal panels, weathered timber framing, and a properly pitched patched gable roof.
func _cottage(at: Vector3, yaw: float, wall_col: Color, metal_col: Color, variant := 0) -> void:
	var c := Props.node(self, at, yaw)
	# Salvaged cracked concrete slab foundation plinth.
	Props.tbox(c, Vector3(6.6, 0.46, 5.4), Vector3(0, 0.23, 0), C_STONE.darkened(0.16), "concrete", Vector3.ZERO, true)
	# Main weathered concrete wall shell.
	Props.tbox(c, Vector3(6.2, 2.8, 5.0), Vector3(0, 1.85, 0), wall_col, "concrete", Vector3.ZERO, true)
	# Patchwork salvaged wall cladding: corrugated sheet metal, dark reclaimed planks & rusted plates.
	Props.tbox(c, Vector3(6.28, 1.22, 5.08), Vector3(0, 1.08, 0), metal_col, "corrugated", Vector3.ZERO, true)
	Props.tbox(c, Vector3(2.55, 1.38, 0.10), Vector3(-1.65, 2.48, 2.52), C_WOOD if variant == 0 else Props.RUST_DARK.lightened(0.08), "wood" if variant == 0 else "rust")
	Props.tbox(c, Vector3(0.10, 1.45, 2.65), Vector3(3.12, 2.42, -0.55), Props.RUST.darkened(0.08), "corrugated")
	Props.tbox(c, Vector3(0.10, 1.35, 2.40), Vector3(-3.12, 2.38, 0.65), C_WOOD_DARK, "wood")
	# Corner steel angle brackets & horizontal timber eave plate.
	for tx: float in [-3.06, 3.06]:
		Props.tbox(c, Vector3(0.24, 2.86, 5.14), Vector3(tx, 1.85, 0), Props.STEEL_DARK, "metal")
	Props.tbox(c, Vector3(6.42, 0.20, 5.20), Vector3(0, 3.24, 0), C_WOOD_DARK, "wood")
	# Stepped gable-end infill walls under the pitched roof (no hollow gaps).
	Props.tbox(c, Vector3(6.05, 0.68, 3.3), Vector3(0, 3.58, 0), C_WOOD_DARK, "wood")
	Props.tbox(c, Vector3(6.05, 0.56, 1.6), Vector3(0, 4.14, 0), metal_col.darkened(0.12), "corrugated")
	# Properly pitched gable roof (-28 deg back, +28 deg front) with mismatched salvaged sheets.
	var back_col := C_ROOF.darkened(0.10) if variant == 0 else metal_col.darkened(0.08)
	var front_col := metal_col.lerp(C_ROOF, 0.35) if variant == 0 else C_ROOF.lerp(Props.RUST, 0.35)
	Props.tbox(c, Vector3(7.0, 0.16, 3.55), Vector3(0, 3.75, -1.53), back_col, "corrugated" if variant == 1 else "wood", Vector3(-28, 0, 0))
	Props.tbox(c, Vector3(7.0, 0.16, 3.55), Vector3(0, 3.75, 1.53), front_col, "corrugated", Vector3(28, 0, 0))
	# Bolted scrap-metal patch plate sitting cleanly proud of the front roof slope + ridge cap beam.
	Props.tbox(c, Vector3(2.45, 0.08, 1.85), Vector3(-1.4 if variant == 0 else 1.5, 4.00, 1.32), Props.RUST, "corrugated", Vector3(28, 0, 0))
	Props.tbox(c, Vector3(7.08, 0.20, 0.24), Vector3(0, 4.60, 0.0), Props.STEEL_DARK, "metal")
	# Salvaged rusted metal stovepipe chimney & concrete collar.
	var cx := 1.8 if variant == 0 else -1.7
	Props.tbox(c, Vector3(0.85, 1.05, 0.85), Vector3(cx, 4.05, -1.05), C_STONE.darkened(0.12), "concrete")
	Props.tcyl(c, 0.20, 0.23, 1.75, Vector3(cx, 5.25, -1.05), Props.RUST_DARK, "rust", Vector3.ZERO, 8)
	Props.tcyl(c, 0.36, 0.36, 0.07, Vector3(cx, 6.20, -1.05), Props.STEEL_DARK, "metal", Vector3.ZERO, 8)
	# Salvaged door with iron strap hinges, framed warm window & small scrap door-hood awning.
	Props.tbox(c, Vector3(1.18, 2.02, 0.14), Vector3(-0.9, 1.26, 2.57), C_WOOD_DARK, "wood")
	Props.box(c, Vector3(0.95, 0.08, 0.18), Vector3(-0.9, 1.82, 2.59), Props.STEEL_DARK)
	Props.box(c, Vector3(0.95, 0.08, 0.18), Vector3(-0.9, 0.78, 2.59), Props.STEEL_DARK)
	Props.tbox(c, Vector3(1.75, 0.08, 0.85), Vector3(-0.9, 2.48, 2.90), metal_col.darkened(0.08), "corrugated", Vector3(18, 0, 0))
	Props.glow(c, Vector3(1.05, 0.92, 0.12), Vector3(1.4, 1.95, 2.58), C_WARM_WIN)
	Props.box(c, Vector3(1.18, 0.09, 0.16), Vector3(1.4, 1.46, 2.60), Props.STEEL_DARK)
	Props.box(c, Vector3(1.18, 0.09, 0.16), Vector3(1.4, 2.44, 2.60), Props.STEEL_DARK)
	# Salvaged crate & rusted drum tucked against the front corner.
	Props.tbox(c, Vector3(0.75, 0.62, 0.72), Vector3(2.35, 0.31, 2.95), C_WOOD, "wood", Vector3(0, 14, 0))
	_solid(Vector3(6.8, 3.6, 5.6), at + Vector3(0, 1.8, 0), yaw)


func _perimeter(rng: RandomNumberGenerator) -> void:
	# West village gateposts & split-rail fences (leaving Z = -4.2..+4.2 clear for Door_threshold).
	for gz: float in [-4.0, 4.0]:
		Props.tbox(self, Vector3(0.32, 1.8, 0.32), Vector3(-23.8, 0.9, gz), C_WOOD_DARK, "wood")
		_solid(Vector3(0.45, 1.8, 0.45), Vector3(-23.8, 0.9, gz))
	Props.lantern(self, Vector3(-22.8, 0.0, -4.2), 2.1)
	for fz: float in [-16.0, -12.0, -8.0, 8.0, 12.0, 16.0]:
		Props.tbox(self, Vector3(0.20, 1.15, 0.20), Vector3(-23.8, 0.575, fz), C_WOOD_DARK, "wood")
		if fz in [-16.0, -12.0, 8.0, 12.0]:
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(-23.8, 0.86, fz + 2.0), C_WOOD, "wood")
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(-23.8, 0.45, fz + 2.0), C_WOOD_DARK, "wood")
	# Grounded rocky hillside outcrops framing North, East, and South edges.
	for r_edge: Array in [
		[Vector3(-19.0, 0.80, -21.2), Vector3(8.0, 3.0, 4.8)],
		[Vector3(-9.5, 0.85, -21.6), Vector3(9.4, 3.2, 4.8)],
		[Vector3(12.2, 0.90, -21.4), Vector3(9.8, 3.4, 4.8)],
		[Vector3(21.5, 0.85, -20.8), Vector3(7.6, 3.2, 5.0)],
		[Vector3(24.5, 0.90, -11.5), Vector3(4.8, 3.4, 8.2)],
		[Vector3(24.8, 0.95, -1.0), Vector3(5.0, 3.6, 8.6)],
		[Vector3(24.6, 0.90, 9.5), Vector3(4.8, 3.4, 8.4)],
		[Vector3(23.8, 0.85, 18.5), Vector3(5.2, 3.2, 6.8)],
		[Vector3(-19.0, 0.80, 21.4), Vector3(8.0, 3.0, 4.8)],
		[Vector3(-9.0, 0.85, 21.6), Vector3(8.6, 3.2, 4.8)],
		[Vector3(1.5, 0.85, 21.6), Vector3(8.6, 3.2, 4.8)],
		[Vector3(12.5, 0.85, 21.4), Vector3(8.6, 3.2, 4.8)],
	]:
		Props.rock(self, r_edge[1], r_edge[0], C_STONE.darkened(rng.randf_range(0.05, 0.18)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-16, 16), rng.randf_range(-5, 5)), "rock")
	# Split north perimeter solid to leave X = -1.7..+4.7 clear for the North Forest trailhead.
	_solid(Vector3(23.3, 3.2, 2.6), Vector3(-13.35, 1.6, -21.5))
	_solid(Vector3(20.3, 3.2, 2.6), Vector3(14.85, 1.6, -21.5))
	# Dirt trail, timber trailhead posts, and lantern leading north to Eremerth Stone Forest.
	Props.tbox(self, Vector3(4.6, 0.018, 13.5), Vector3(1.5, 0.009, -15.8), C_DIRT, "dirt")
	for gx: float in [-1.4, 4.4]:
		Props.tbox(self, Vector3(0.32, 1.9, 0.32), Vector3(gx, 0.95, -21.2), C_WOOD_DARK, "wood")
		_solid(Vector3(0.45, 1.9, 0.45), Vector3(gx, 0.95, -21.2))
	Props.lantern(self, Vector3(-1.4, 0.0, -20.2), 2.15)
	Props.tbox(self, Vector3(0.14, 1.45, 0.14), Vector3(4.2, 0.725, -19.2), C_WOOD_DARK, "wood")
	Props.tbox(self, Vector3(1.15, 0.30, 0.08), Vector3(3.75, 1.22, -19.2), C_WOOD, "wood")
	_solid(Vector3(50.0, 3.2, 2.6), Vector3(0.0, 1.6, 21.5))
	_solid(Vector3(2.8, 3.2, 44.0), Vector3(24.6, 1.6, 0.0))
	_solid(Vector3(1.2, 2.2, 16.0), Vector3(-23.8, 1.1, -13.0))
	_solid(Vector3(1.2, 2.2, 16.0), Vector3(-23.8, 1.1, 13.0))


func _west_vista(rng: RandomNumberGenerator) -> void:
	var v := Props.node(self)
	v.name = "WestVista"
	# Distant Hallingbough Field Watchtower Ruin & Eremerth Stone Forest spires visible west.
	Props.tbox(v, Vector3(9.0, 2.6, 7.0), Vector3(-42.0, 1.3, -14.0), C_STONE.darkened(0.08), "stone")
	for sf: Array in [
		[Vector3(-54.0, 6.4, -38.0), Vector3(3.6, 14.0, 3.4)],
		[Vector3(-64.0, 7.8, -46.0), Vector3(4.2, 17.5, 3.8)],
	]:
		Props.rock(v, sf[1], sf[0], Color(0.46, 0.48, 0.49), Vector3(0, rng.randf() * 360.0, 0), "rock")


# --- Villagers, Services & Story Beat ------------------------------------------

func _person(pos: Vector3, yaw_deg: float, look: Dictionary, display: String) -> Combatant:
	var c := Npc.make(self, look, pos, deg_to_rad(yaw_deg))
	c.name = display
	c.display_name = display
	c.add_to_group("talkable")
	return c


func _people() -> void:
	# Village Square trio: Elder Rowan (deer), Maren (cat miller), Bram (dog watchman),
	# facing inward toward one another in a worried huddle (characters face -Z at yaw 0).
	people["rowan"] = _person(Vector3(-2.6, 0.0, -1.6), 0.0, {
		"species": "deer", "outfit": "robe", "build": "stout", "height": 1.04, "hat": "none",
		"cloth": Color(0.36, 0.30, 0.22), "cloth2": Color(0.56, 0.48, 0.34),
		"fur": Color(0.62, 0.50, 0.36), "light": Color(0.84, 0.78, 0.68),
	}, "Elder Rowan")
	if Face.of(people["rowan"]):
		Face.of(people["rowan"]).max_turn = 32.0
	people["maren"] = _person(Vector3(-1.4, 0.0, -3.2), 118.0, {
		"species": "cat", "outfit": "overalls", "build": "average", "height": 0.94, "hat": "straw_hat",
		"cloth": Color(0.42, 0.48, 0.36), "cloth2": Color(0.68, 0.62, 0.52),
		"fur": Color(0.66, 0.54, 0.42),
	}, "Maren")
	people["bram"] = _person(Vector3(-3.8, 0.0, -2.9), -105.0, {
		"species": "dog", "outfit": "tunic", "build": "stout", "height": 1.02, "hat": "cap",
		"cloth": Color(0.46, 0.32, 0.24), "cloth2": Color(0.34, 0.26, 0.20),
		"fur": Color(0.52, 0.40, 0.28),
	}, "Bram")
	# Innkeeper Oona (sheep) on the porch of The Hearth & Grain Inn, facing south toward the road.
	people["oona"] = _person(Vector3(-10.5, 0.0, -7.2), 180.0, {
		"species": "sheep", "outfit": "apron", "build": "average", "height": 0.92, "hat": "headscarf",
		"cloth": Color(0.62, 0.34, 0.26), "cloth2": Color(0.84, 0.78, 0.68),
		"fur": Color(0.88, 0.85, 0.78),
	}, "Oona")
	# Blacksmith Torin (badger) at Torin's Forge & Outfitters, facing west toward the square.
	people["torin"] = _person(Vector3(8.6, 0.0, -4.0), 90.0, {
		"species": "badger", "outfit": "apron", "build": "stout", "height": 0.98, "hat": "none",
		"cloth": Color(0.44, 0.28, 0.20), "cloth2": Color(0.28, 0.26, 0.28),
		"fur": Color(0.36, 0.36, 0.38), "light": Color(0.86, 0.84, 0.80),
	}, "Torin")
	# Curio Merchant Sera (fennec) at Sera's Curio Cart, facing west toward the square.
	people["sera"] = _person(Vector3(8.2, 0.0, 7.6), 90.0, {
		"species": "fennec", "outfit": "tunic", "build": "slim", "height": 0.90, "hat": "headscarf",
		"cloth": Color(0.52, 0.30, 0.48), "cloth2": Color(0.78, 0.66, 0.44),
		"fur": Color(0.82, 0.68, 0.48), "light": Color(0.94, 0.88, 0.78),
	}, "Sera")
	# Provisioner Doran (otter) at the South-West supply stall, facing north toward the road.
	people["doran"] = _person(Vector3(-10.5, 0.0, 9.2), 0.0, {
		"species": "otter", "outfit": "vest", "build": "slim", "height": 0.95, "hat": "goggles",
		"cloth": Color(0.30, 0.42, 0.36), "cloth2": Color(0.58, 0.48, 0.34),
		"fur": Color(0.46, 0.36, 0.28),
	}, "Doran")
	# Once rescued from the Bandit Camp, Scholar Hal, Scholar Lin, and Talia regroup outside the Inn!
	if FieldState.flag("bandit_scholars_rescued"):
		people["hal"] = _person(Vector3(-14.2, 0.0, -5.2), -105.0, {
			"species": "owl", "outfit": "robe", "build": "slim", "height": 1.0, "hat": "none",
			"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
			"fur": Color(0.58, 0.50, 0.40), "light": Color(0.84, 0.80, 0.72),
		}, "Scholar Hal")
		people["lin"] = _person(Vector3(-12.4, 0.0, -5.0), 110.0, {
			"species": "deer", "outfit": "robe", "build": "slim", "height": 0.96, "hat": "none",
			"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
			"fur": Color(0.68, 0.54, 0.38), "light": Color(0.88, 0.82, 0.74),
		}, "Scholar Lin")
		people["talia"] = _person(Vector3(-13.4, 0.0, -3.6), 5.0, {
			"species": "cat", "outfit": "robe", "build": "slim", "height": 0.92, "hat": "none",
			"cloth": Color(0.56, 0.28, 0.78), "cloth2": Color(0.34, 0.16, 0.50),
			"fur": Color(0.76, 0.68, 0.58), "light": Color(0.92, 0.88, 0.82),
		}, "Talia")


func _set_lines() -> void:
	var rowan: Combatant = people["rowan"]
	rowan.set_meta("on_talk", func(f: FieldScene):
		if not FieldState.flag("hallingbough_bandit_quest"):
			await _play_village_story_beat(f)
		elif FieldState.flag("hallingbough_inn_recap") and not FieldState.flag("hallingbough_north_objective"):
			await _morning_rowan_and_transport(f)
		elif FieldState.flag("hallingbough_north_objective"):
			await f.say("Elder Rowan", "Alidurai Pass will stay buried for weeks yet. Watch yourself in the forest north, and take that Geldast crawler whenever you need supplies from the capital.", "older_wyr", rowan, "happy")
		elif FieldState.flag("bandit_scholars_rescued"):
			await f.say("Elder Rowan", "Hallingbough owes you a deep debt, young guard. Go take Oona up on that free room at the Hearth & Grain—we'll talk roads in the morning.", "older_wyr", rowan, "happy")
		else:
			await f.say("Elder Rowan", "The bandits dug into the Hollow Stockade off the upper-west trail of Hallingbough Field. Please bring those Geldast scholars back alive.", "older_wyr", rowan, "worried"))

	var maren: Combatant = people["maren"]
	maren.set_meta("on_talk", func(f: FieldScene):
		if FieldState.flag("bandit_scholars_rescued"):
			await f.say("Maren", "We can grind grain again without watching the tree line every five minutes. Thank you!", "merlowe", maren, "happy")
		else:
			await f.say("Maren", "They threatened to put a torch to the windmill if anyone rode west to warn Geldast. We're farmers, not soldiers...", "merlowe", maren, "worried"))

	var bram: Combatant = people["bram"]
	bram.set_meta("on_talk", func(f: FieldScene):
		if FieldState.flag("bandit_scholars_rescued"):
			await f.say("Bram", "Bandits scattered and the scholars safe. Best news we've had all season.", "soldier2", bram, "happy")
		else:
			await f.say("Bram", "I saw them haul two blue-robed Geldast scholars up the upper-west dirt track across Hallingbough Field. Watch out for their arcanists.", "soldier2", bram, "stern"))

	var oona: Combatant = people["oona"]
	oona.set_meta("on_talk", func(f: FieldScene):
		await _at_the_inn(f, oona))

	var doran: Combatant = people["doran"]
	doran.set_meta("on_talk", func(f: FieldScene):
		await _at_provisioner(f, doran))
	for k in SHOPS:
		var shop: Dictionary = SHOPS[k]
		var keeper: Combatant = people[k]
		keeper.set_meta("on_talk", func(f: FieldScene):
			await f.say(String(shop["keeper"]), String(shop["line"]), "quartermaster" if k == "torin" else "mirelle", keeper, String(shop["mood"]))
			await open_shop(f, shop))

	if people.has("hal"):
		var hal: Combatant = people["hal"]
		hal.set_meta("on_talk", func(f: FieldScene):
			await f.say("Scholar Hal", "Oona's tea is doing wonders for my nerves. Keep good field notes, Estar. If you're really studying a live Pensé, the Academy will want every detail dated.", "albert", hal, "happy"))
	if people.has("lin"):
		var lin: Combatant = people["lin"]
		lin.set_meta("on_talk", func(f: FieldScene):
			if FieldState.flag(TransportService.FLAG) and not FieldState.flag(FieldMinimap.FLAG):
				await f.say("Scholar Lin", "Before you head into the northern forest, take this Surveyor's Slate we pulled from the wagon. With Aurora's bracer nearby, it should chart the trails as you walk.", "merlowe", lin, "happy")
				FieldState.set_flag(FieldMinimap.FLAG)
				await f.announce("Received the *Surveyor's Slate*! Press *M* to toggle the mini-map.")
				return
			await f.say("Scholar Lin", "We salvaged most of our survey charts from the wagon, and a courier's already on the way to Geldast for a fresh escort. Safe travels, both of you.", "merlowe", lin, "happy"))
	if people.has("talia"):
		var talia: Combatant = people["talia"]
		talia.set_meta("on_talk", func(f: FieldScene):
			await f.say("Talia", "I still can't believe you actually crawled out through that cell wall and pulled this off, Estar! Don't forget us when you earn your blue robes!", "merlowe", talia, "happy"))


func _nudge_to_inn(f: FieldScene) -> void:
	_inn_gate_busy = true
	await f.scene_begin(false)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	if not FieldState.flag("hallingbough_inn_recap"):
		await f.say("Estar", "Hold on, Wyr. Oona offered us a free room at the Hearth & Grain. Let's get some rest before heading back out.", "estar", est_fig)
	else:
		await f.say("Estar", "Wait, Wyr. Let's ask Elder Rowan in the square about that southern rockslide before we leave.", "estar", est_fig)
	await f.walk_party_to(Vector3(-19.5, 0.0, 0.0), Vector3(-10.5, 0.0, -5.0), 2.6)
	await f.scene_end()
	_inn_gate_busy = false


func _hallingbough_stop_cfg() -> Dictionary:
	return {
		"town_id": "hallingbough",
		"bus_pos": Vector3(-17.0, 0.0, 4.6),
		"bus_yaw_deg": -90.0,
		"driver_pos": Vector3(-16.2, 0.0, 2.4),
		"driver_yaw_deg": 0.0,
		"disembark_spot": Vector3(-17.2, 0.0, 0.8),
		"disembark_yaw_deg": -90.0,
		"arrive_from": Vector3(-28.5, 0.0, 4.6),
		"arrive_yaw_deg": -90.0,
		"depart_mid": Vector3(-15.5, 0.0, 0.8),
		"depart_mid_yaw": 45.0,
		"depart_end": Vector3(-28.5, 0.0, 0.4),
		"depart_yaw_deg": 90.0,
		"cam_board_pos": Vector3(-12.8, 2.7, -0.6),
		"cam_board_look": Vector3(-17.0, 1.2, 3.6),
		"cam_exit_pos": Vector3(-10.8, 3.8, -1.8),
		"cam_exit_look": Vector3(-21.5, 1.3, 2.2),
		"cam_arrive_pos": Vector3(-11.2, 3.8, -1.5),
		"cam_arrive_look": Vector3(-20.0, 1.3, 4.2),
	}


func _spawn_hallingbough_transport() -> void:
	if _transport_spawned:
		return
	_transport_spawned = true
	_transport_stop = TransportService.spawn_stop(self, _hallingbough_stop_cfg())


## Part 2 & Part 3: Next morning with Elder Rowan (rockslide -> forest north ->
## rumored border ruin), followed immediately by the Geldast Transport arriving
## to unlock the fast-travel network.
func _morning_rowan_and_transport(f: FieldScene) -> void:
	await f.scene_begin(true)
	var rowan: Combatant = people["rowan"]
	var wyr_spot := Vector3(-3.8, 0.0, 0.4)
	var est_spot := Vector3(-2.3, 0.0, 0.9)
	var party_mid := (wyr_spot + est_spot) * 0.5
	await f.walk_party_to(wyr_spot, rowan.global_position, 2.6)
	f.face_toward(f.leader, rowan.global_position)
	if f.party.size() > 1:
		f.face_toward(f.party[1], rowan.global_position)
	var t_face := f.face_toward(rowan, party_mid)
	if t_face > 0.0:
		await get_tree().create_timer(t_face).timeout
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	f.camera.hold_shot(Vector3(-6.2, 2.7, 3.6), Vector3(-2.8, 1.15, -0.8), 0.85)
	await f.say("Elder Rowan", "Morning, you two! Looking much better after a night at Oona's.", "older_wyr", rowan, "happy")
	await f.say("Wyr", "Elder. Any word on the rockslide blocking Alidurai Road south?", "wyr", f.leader.figure)
	await f.say("Elder Rowan", "Our diggers checked the pass at first light. Ten feet of shale and timber across the road. It'll take weeks to cut a wagon lane through.", "older_wyr", rowan, "worried")
	await f.say("Wyr", "Then our only way forward is through the forest north?", "wyr", f.leader.figure)
	await f.say("Elder Rowan", "Aye. The canopy road's overgrown, and the beasts have grown bolder since the bandits moved in—but it's the only open route out of the valley.", "older_wyr", rowan)
	await f.say("Elder Rowan", "Come to think of it, trappers coming down from the high timber mentioned stone arches up north. Some old ruin near the border of the next kingdom.", "older_wyr", rowan)
	await f.say("Estar", "The northern border ruin! Scholar Hal had a footnote on it in the Academy's survey ledgers. An Architect relay past the stone forest!", "estar", est_fig, "surprised")
	await f.say("Aurora", "I can almost feel a faint hum from that direction, Wyr. If there's an intact relay up there, it could hold another piece of what I lost.", "aurora", null)
	await f.say("Wyr", "Then that's where we're headed. Through the forest north.", "wyr", f.leader.figure)
	FieldState.set_flag("hallingbough_north_objective")

	# --- Part 3: Smaller salvaged tracked Frontier Crawler arrives down the western road! ---
	var cfg := _hallingbough_stop_cfg()
	f.camera.hold_shot(Vector3(-11.2, 3.8, -1.5), Vector3(-20.5, 1.3, 4.4), 0.9)
	var bus := TransportService.build_crawler(self)
	bus.name = "FastTravelTransport"
	bus.position = Vector3(-28.5, 0.0, 4.6)
	bus.rotation_degrees.y = -90.0
	var bob := bus.create_tween().set_loops(8)
	bob.tween_property(bus, "position:y", 0.06, 0.14)
	bob.tween_property(bus, "position:y", 0.0, 0.14)
	var drive_tw := create_tween()
	drive_tw.tween_property(bus, "position", Vector3(-17.0, 0.0, 4.6), 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await drive_tw.finished
	bob.kill()
	bus.position = Vector3(-17.0, 0.0, 4.6)
	# Add solid collider & spawn the Transport Driver stepping out of the north-facing side door.
	var col := CSGBox3D.new()
	col.size = Vector3(2.9, 3.0, 5.8)
	col.position = Vector3(-17.0, 1.5, 4.6)
	col.rotation_degrees.y = -90.0
	col.use_collision = true
	col.visible = false
	add_child(col)
	var driver := Npc.make(self, TransportService.DRIVER_LOOK, Vector3(-17.0, 0.0, 3.0), deg_to_rad(-90.0))
	driver.display_name = "Transport Driver"
	driver.name = "TransportDriver"
	_transport_stop = cfg.duplicate()
	_transport_stop["bus"] = bus
	_transport_stop["driver"] = driver
	_transport_stop["collider"] = col
	TransportService.attach_interactions(_transport_stop)
	_transport_spawned = true
	Actor.walk(driver, Vector3(-14.2, 0.0, 2.2), 0.95)
	# Wyr & Estar turn west to face the arriving crawler and walk closer to greet the driver.
	f.camera.hold_shot(Vector3(-8.8, 3.0, 5.8), Vector3(-15.0, 1.2, 2.8), 1.0)
	await f.walk_party_to(Vector3(-11.4, 0.0, 1.6), Vector3(-14.2, 0.0, 2.2), 2.8)
	f.face_toward(f.leader, driver.global_position)
	if f.party.size() > 1:
		f.face_toward(f.party[1], driver.global_position)
	f.face_toward(driver, f.leader.global_position)
	await get_tree().create_timer(0.4).timeout
	await f.say("Aurora", "...Wait. Did the Royal workshops actually build this one with treads? I like it already.", "aurora", null)
	await f.say("Transport Driver", "Ho there, Keeper! Word reached Geldast that you cleared those bandits out of the hollow and opened the road to Hallingbough.", "soldier2", driver, "happy")
	await f.say("Transport Driver", "Royal Guard orders: whenever you clear the road to a new town, a Transport pulls in behind you. We can run you back to Geldast, or any stop on the route, whenever you need.", "soldier2", driver)
	await f.say("Estar", "A tracked frontier crawler all the way back to Geldast if we need supplies or gear? That'll save us days on foot!", "estar", est_fig, "happy")
	await f.say("Transport Driver", "Just come talk to me by the crawler whenever you want a lift. Safe travels north!", "soldier2", driver, "happy")
	# Driver steps back to his post beside the crawler door facing north toward the road.
	var post: Vector3 = cfg["driver_pos"]
	await Actor.walk(driver, post, 0.85).finished
	var d_turn := driver.create_tween()
	d_turn.tween_property(driver, "rotation:y", driver.rotation.y + wrapf(0.0 - driver.rotation.y, -PI, PI), 0.30).set_trans(Tween.TRANS_SINE)
	await d_turn.finished
	FieldState.set_flag(TransportService.FLAG)
	# Scholar Lin steps over before you leave town and hands Wyr the Surveyor's Slate (Mini-Map).
	if people.has("lin") and not FieldState.flag(FieldMinimap.FLAG):
		var lin: Combatant = people["lin"]
		var lin_home := lin.position
		var lin_home_yaw := lin.rotation.y
		var lin_meet := f.leader.global_position + Vector3(0.0, 0.0, -2.0)
		f.camera.hold_shot(f.leader.global_position + Vector3(3.6, 2.5, 3.2), f.leader.global_position + Vector3(0.0, 1.1, -0.8), 0.7)
		await Actor.walk(lin, lin_meet, 1.1).finished
		f.face_toward(lin, f.leader.global_position)
		f.face_toward(f.leader, lin.global_position)
		if f.party.size() > 1:
			f.face_toward(f.party[1], lin.global_position)
		await f.say("Scholar Lin", "Before you two leave town! We pulled this Surveyor's Slate out of the wagon wreckage.", "merlowe", lin, "happy")
		await f.say("Scholar Lin", "None of us could get its compass to calibrate, but with Aurora's bracer nearby it should map every trail you walk, and pull floor plans straight from any Save Terminal.", "merlowe", lin, "happy")
		await f.say("Aurora", "A pocket surveyor. Let me sync with it... There. It'll track where we've been, and any threats nearby, once we're under the canopy.", "aurora", null)
		FieldState.set_flag(FieldMinimap.FLAG)
		await f.announce("Received the *Surveyor's Slate*! Press *M* to toggle the mini-map.")
		await Actor.walk(lin, lin_home, 1.1).finished
		var l_turn := lin.create_tween()
		l_turn.tween_property(lin, "rotation:y", lin.rotation.y + wrapf(lin_home_yaw - lin.rotation.y, -PI, PI), 0.30).set_trans(Tween.TRANS_SINE)
		await l_turn.finished
	await f.scene_end()
	f.show_message("Geldast Transport & Surveyor's Slate unlocked! Press M to toggle the mini-map.", 4.5)


func _at_the_inn(f: FieldScene, oona: Combatant) -> void:
	var free_stay := FieldState.flag("bandit_scholars_rescued") and not FieldState.flag("hallingbough_inn_recap")
	if free_stay:
		await f.say("Oona", "Your room's all made up, on the house! Ready to turn in for the night?", "tamsin", oona, "happy")
	else:
		await f.say("Oona", "Welcome to the Hearth & Grain, traveler. Need a warm bed or the guestbook?", "tamsin", oona, "happy")
	while true:
		var stay_label := "Stay the night (Free — on the house!)" if free_stay else "Stay the night (%d Marks)" % INN_PRICE
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			stay_label,
			"Sign the book (save)",
			"Nothing, thanks",
		]))
		if pick == 0:
			if free_stay:
				await InnRestScene.play_hallingbough_recap(f, self)
				await f.say("Oona", "Good morning, you two! Elder Rowan was asking after you out in the square.", "tamsin", oona, "happy")
				return
			if FieldState.marks < INN_PRICE:
				await f.say("Oona", "Twenty-five Marks for the room, dear. Come back once your purse is heavier.", "tamsin", oona)
				continue
			FieldState.marks -= INN_PRICE
			await f._fade_to(1.0)
			for i in FieldState.hp.size():
				FieldState.hp[i] = -1
			FieldState.restock()
			FieldState.respawn_room = (get_parent() as Node).scene_file_path
			FieldState.respawn_entry = INN_ENTRY
			await InnRestScene.play_note_writing(f, self)
			await f._fade_to(0.0)
			f.show_message("HP restored. Your Potions, Ethers and Revives are topped up.")
			await f.say("Oona", "Slept like a stone! Safe roads out there.", "tamsin", oona, "happy")
			return
		elif pick == 1:
			await _sign_book(f)
			return
		else:
			return


func _sign_book(f: FieldScene) -> void:
	while true:
		var rows := PackedStringArray()
		for slot in PrologueSave.SLOTS:
			rows.append(PrologueSave.label(slot))
		rows.append("Don't sign")
		var pick: int = await f.talk_ui.choose(rows)
		if pick >= PrologueSave.SLOTS.size():
			return
		var slot := String(PrologueSave.SLOTS[pick])
		if PrologueSave.save(slot, f, false):
			f.show_message("Saved in slot %s." % slot)
		else:
			f.show_message("Couldn't save.")
		return




func open_shop(f: FieldScene, shop: Dictionary) -> void:
	if shop_window == null:
		shop_window = ShopWindow.new()
		f.talk_ui.get_parent().add_child(shop_window)
	shop_window.open(shop)
	await shop_window.closed
	f.refresh_party_weapons()


func _at_provisioner(f: FieldScene, doran: Combatant) -> void:
	await f.say("Doran", "Road's rough with bandits about. Need Potions or Ethers before heading back out?", "albert", doran)
	while true:
		var opts := PackedStringArray([
			"Buy Potion (20 Marks) — have %d/%d" % [int(FieldState.pouch.get(Items.POTION, 0)), FieldState.pouch_cap(Items.POTION)],
			"Buy Ether (30 Marks) — have %d/%d" % [int(FieldState.pouch.get(Items.ETHER, 0)), FieldState.pouch_cap(Items.ETHER)],
			"Buy Revive (50 Marks) — have %d/%d" % [int(FieldState.pouch.get(Items.REVIVE, 0)), FieldState.pouch_cap(Items.REVIVE)],
			"Leave",
		])
		var pick: int = await f.talk_ui.choose(opts)
		if pick == 3:
			return
		var items_list := [Items.POTION, Items.ETHER, Items.REVIVE]
		var prices := [20, 30, 50]
		var item_key: String = items_list[pick]
		var price: int = prices[pick]
		if int(FieldState.pouch.get(item_key, 0)) >= FieldState.pouch_cap(item_key):
			await f.say("Doran", "Your pouch can't hold any more %ss right now, friend." % item_key, "albert", doran)
			continue
		if FieldState.marks < price:
			await f.say("Doran", "Short a few Marks for that one, friend.", "albert", doran)
			continue
		FieldState.marks -= price
		FieldState.add_pouch_item(item_key, 1)
		Sfx.play("menu_confirm")
		f.show_message("Bought 1 %s. (%d Marks left)" % [item_key, FieldState.marks])


# --- Cutscenes -----------------------------------------------------------------

func _village_intro(f: FieldScene) -> void:
	var wp := f.leader.global_position
	f.camera.hold_shot(wp + Vector3(4.2, 2.8, 4.4), wp + Vector3(0.0, 1.1, 0.0), 1.0)
	await f.say("Wyr", "Hallingbough Village. Too quiet for midday.", "wyr", f.leader.figure)
	f.camera.hold_shot(Vector3(-8.0, 7.2, 11.0), Vector3(8.5, 4.2, -9.5), 2.2)
	await f.say("Aurora", "There's a group gathered by the well in the square. They look rattled.", "aurora", null)
	f.camera.hold_shot(Vector3(-7.6, 3.2, 2.6), Vector3(-2.5, 1.2, -2.2), 1.8)
	await f.say("Wyr", "Let's go hear what's happened.", "wyr", f.leader.figure)


func _play_village_story_beat(f: FieldScene) -> void:
	if FieldState.flag("hallingbough_bandit_quest"):
		return
	_quest_busy = true
	FieldState.set_flag("hallingbough_bandit_quest")
	var own_scene := not f.in_scene
	if own_scene:
		await f.scene_begin(true)
	var rowan: Combatant = people["rowan"]
	var maren: Combatant = people["maren"]
	var bram: Combatant = people["bram"]
	await f.walk_party_to(Vector3(-3.8, 0.0, 0.8), rowan.global_position, 2.4)
	f.camera.hold_shot(Vector3(-7.4, 2.7, 2.8), Vector3(-2.6, 1.15, -1.8), 1.2)
	f.face_toward(maren, rowan.global_position)
	var t1 := f.face_toward(rowan, maren.global_position)
	f.face_toward(bram, maren.global_position)
	if t1 > 0.0:
		await f.get_tree().create_timer(t1).timeout
	await f.say("Maren", "We can't just sit here, Rowan! If they burn the mill, half the valley starves come winter!", "merlowe", maren, "worried")
	f.face_toward(bram, maren.global_position)
	f.face_toward(maren, bram.global_position)
	var t2 := f.face_toward(rowan, bram.global_position)
	if t2 > 0.0:
		await f.get_tree().create_timer(t2).timeout
	await f.say("Bram", "And if we march out there with pitchforks, they'll cut us down before we reach the palisade!", "soldier2", bram, "stern")
	var t3 := f.face_toward(rowan, f.leader.global_position)
	f.face_toward(maren, f.leader.global_position)
	f.face_toward(bram, f.leader.global_position)
	if t3 > 0.0:
		await f.get_tree().create_timer(t3).timeout
	await f.say("Elder Rowan", "Hold on. That crest on your tabard—you're with the Geldast Guard!", "older_wyr", rowan, "surprised")
	await f.say("Wyr", "Wyr, Royal Guard. What's going on here?", "wyr", f.leader.figure)
	Sfx.music("preparing_for_battle")
	await f.say("Elder Rowan", "Thank the stars. Two days ago, an Academy convoy heading west was ambushed on the road, right after that rockslide buried Alidurai Pass.", "older_wyr", rowan, "worried")
	await f.say("Elder Rowan", "An armed band dragged the scholars off into the Hollow Stockade west of Hallingbough Field. They sent a rider threatening to torch our village if anyone sends word to Geldast.", "older_wyr", rowan, "worried")
	if FieldState.flag("fields_threshold_wagon_seen") or FieldState.flag("fields_bandit_warned"):
		await f.say("Aurora", "Geldast scholars? That explains the blue canvas wagon and the barricades on the upper-west trail, Wyr.", "aurora", null)
	else:
		await f.say("Aurora", "Geldast scholars? Then that upper-west trail out of Hallingbough Field is where we need to look, Wyr.", "aurora", null)
	await f.say("Wyr", "If they're holding Crown scholars in that camp, I can't leave them there. Where's the best way in?", "wyr", f.leader.figure)
	await f.say("Bram", "Take the upper-west dirt track out of Hallingbough Field. They've got a heavy timber gate sealing the inner yard, so keep your eyes open for a way around or above it.", "soldier2", bram)
	await f.say("Elder Rowan", "Please be careful, Wyr. Rest at Oona's inn or stock up at Doran's stall before you go.", "older_wyr", rowan)
	f.show_message("Objective updated: Rescue the kidnapped scholars at the Bandit Camp.")
	Sfx.music("hallingbough_village")
	if own_scene:
		await f.scene_end()
	_quest_busy = false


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
