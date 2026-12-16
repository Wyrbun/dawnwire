class_name FieldsDecor
extends MineDecor
## Dresses the three rooms of the Southern Geldast Fields ("causeway",
## "relay", "threshold") and runs their exploration beats, traversal
## helpers (FieldLedge / FieldLadder), Marble Bag switch, save terminal,
## and Wyr & Aurora dialogue.

const Ledge := preload("res://scripts/field/field_ledge.gd")
const Ladder := preload("res://scripts/field/field_ladder.gd")

const STALKER_SCENE := "res://scenes/characters/brush_stalker.tscn"
const DRONE_SCENE := "res://scenes/characters/stray_relay_drone.tscn"
const RAM_SCENE := "res://scenes/characters/ironback_ram.tscn"
const OGRE_SCENE := "res://scenes/characters/ogre_warrior.tscn"
const ARCANIST_SCENE := "res://scenes/characters/bandit_arcanist.tscn"
const GOBLIN_SCENE := "res://scenes/characters/goblin_fighter.tscn"
const MAGE_PATH := "res://scenes/characters/mage.tscn"

const C_GRASS := Color(0.30, 0.38, 0.24)
const C_ROAD := Color(0.45, 0.43, 0.38)
const C_CONCRETE := Color(0.47, 0.46, 0.43)
const C_RUST := Color(0.44, 0.30, 0.20)
const C_ROCK := Color(0.39, 0.37, 0.33)
const C_AMBER := Color(1.0, 0.72, 0.22)
const C_SAND := Color(0.70, 0.64, 0.50)
const C_SAND_WET := Color(0.50, 0.45, 0.35)
const C_SEA_SHALLOW := Color(0.24, 0.47, 0.54)
const C_SEA_DEEP := Color(0.16, 0.31, 0.44)
const C_FOAM := Color(0.84, 0.90, 0.92)

var _field: FieldScene = null
var _wave_strips: Array[Node3D] = []
var _wave_t := 0.0
var _latch_lamp: MeshInstance3D = null
var _grate: Node3D = null
var _pass_trigger: Node3D = null
var _keeper_trigger: Node3D = null
var _pulse_light: OmniLight3D = null
var _pulse_t := 0.0
var _cave_switch_lamps: Array[MeshInstance3D] = []
var _cave_door_lamps: Array[MeshInstance3D] = []
var _cave_conduit_strips: Array[Array] = []
var _cave_door: Node3D = null
var _cave_door_solid: CSGBox3D = null
var _cave_door_look: Node3D = null
var _cave_cage: Node3D = null
var _cave_cage_lamp: MeshInstance3D = null
var _cave_cage_wire: MeshInstance3D = null
var _term_glass: MeshInstance3D = null
var _term_led: MeshInstance3D = null
var _term_light: OmniLight3D = null
var _term_conduit: MeshInstance3D = null
var _term_use: Node3D = null
var _bandit_gate: Node3D = null
var _bandit_gate_solid: CSGBox3D = null
var _bandit_gate_look: Node3D = null
var _bandit_hatch_looks: Array[Node3D] = []
var _bandit_latch_lamp: MeshInstance3D = null
var _bandit_bridge2_body: StaticBody3D = null
var _bandit_bridge2_lamp: MeshInstance3D = null
var _bandit_bridge2_timer := 0.0
var _bandit_bridge2_top_y := 2.6
var _bandit_bridge2_stowed_y := 0.34
var _bandit_bridge2_height := 0.32
var _bandit_bridge2_tween: Tween = null
var _bandit_container_ladder: Node3D = null
var _bandit_lock_lever_lamp: MeshInstance3D = null
var _bandit_lock_lever_look: Node3D = null
var _bandit_turnback_busy := false
var _estar_stealth_active := false
var _estar_stealth_busy := false
var _estar_checkpoint := Vector3(-16.2, 0.0, -5.8)
var _estar_checkpoint_stage := 0
var _bandit_boss_busy := false
var _pen_estar: Combatant = null
var _pen_scholars: Array[Combatant] = []
var _camp_flicker_t := 0.8
var _camp_flicker_on := true
var _camp_flicker_rng := RandomNumberGenerator.new()


func _ready() -> void:
	if get_parent() is FieldRoom:
		var track := "geldast_fields"
		if kind == "beach":
			track = "tropical_island"
		elif kind == "hidden_cave":
			track = "hidden_caves"
		elif kind == "bandit_camp":
			track = "bandit_camp"
		(get_parent() as FieldRoom).music = track
	if kind != "beach" and kind != "hidden_cave":
		_add_ground_skirt(C_GRASS, "grass")
	match kind:
		"causeway":
			_build_causeway()
		"beach":
			_build_beach()
		"hidden_cave":
			_build_hidden_cave()
		"relay":
			_build_relay()
		"threshold":
			_build_threshold()
		"bandit_camp":
			_build_bandit_camp()


func _process(delta: float) -> void:
	if _pulse_light:
		_pulse_t += delta
		# Faint, uneven heartbeat pulse on the buried Architects' pylon.
		var beat := pow(maxf(sin(_pulse_t * 2.1), 0.0), 4.0) + 0.55 * pow(maxf(sin(_pulse_t * 2.1 - 0.75), 0.0), 6.0)
		_pulse_light.light_energy = 0.25 + 1.15 * beat
	if not _wave_strips.is_empty():
		_wave_t += delta
		for i in _wave_strips.size():
			var w := _wave_strips[i]
			if is_instance_valid(w):
				var base_x := float(w.get_meta("base_x", w.position.x))
				w.position.x = base_x + sin(_wave_t * 1.15 + float(i) * 0.75) * 0.42
	if kind == "threshold" and not _bandit_turnback_busy and _field != null and not _field.in_scene and not _field.changing and _field.leader != null:
		if not FieldState.flag("hallingbough_bandit_quest"):
			var at := _field.leader.global_position
			if at.x < -24.2 and absf(at.z - (-13.0)) < 4.5:
				_bandit_camp_turnback(_field)
	if kind == "bandit_camp":
		if _bandit_bridge2_timer > 0.0 and not FieldState.flag("fields_bandit_bridge_2"):
			var prev_t := _bandit_bridge2_timer
			_bandit_bridge2_timer = maxf(_bandit_bridge2_timer - delta, 0.0)
			if _bandit_bridge2_lamp and is_instance_valid(_bandit_bridge2_lamp):
				var lmat := _bandit_bridge2_lamp.material_override as StandardMaterial3D
				if lmat:
					var blink_col := C_AMBER if (_bandit_bridge2_timer < 2.5 and int(_bandit_bridge2_timer * 6.0) % 2 == 0) else C_CAVE_TEAL
					lmat.albedo_color = blink_col
					lmat.emission = blink_col
			if prev_t >= 2.0 and _bandit_bridge2_timer < 2.0:
				_sound(MineDecor.tone(360.0, 0.12), -12.0)
			if _bandit_bridge2_timer <= 0.0:
				_lower_timed_bridge2()
		if _field != null and not _field.in_scene and not _field.changing and _field.leader != null:
			var pos := _field.leader.global_position
			if FieldState.flag("estar_joined") and not FieldState.flag("won_bandit_camp_boss") and not _bandit_boss_busy:
				if pos.x > 16.5 and absf(pos.z - 2.0) < 6.5:
					_trigger_bandit_boss(_field)


func holds_fade_on_enter() -> bool:
	return kind == "bandit_camp" and FieldState.flag("won_bandit_camp_boss") and not FieldState.flag("bandit_scholars_rescued")


func field_enter(f: FieldScene) -> void:
	_field = f
	match kind:
		"causeway":
			if not FieldState.flag("fields_causeway_entered"):
				FieldState.set_flag("fields_causeway_entered")
				await f.scene_begin(true)
				await _causeway_intro(f)
				await f.scene_end()
		"beach":
			if not FieldState.flag("fields_beach_entered"):
				FieldState.set_flag("fields_beach_entered")
				await f.scene_begin(true)
				await _beach_intro(f)
				await f.scene_end()
		"hidden_cave":
			if not FieldState.flag("fields_hidden_cave_entered"):
				FieldState.set_flag("fields_hidden_cave_entered")
				await f.scene_begin(true)
				await _hidden_cave_intro(f)
				await f.scene_end()
		"relay":
			if not FieldState.flag("fields_relay_pulse"):
				FieldState.set_flag("fields_relay_pulse")
				await f.scene_begin(true)
				await _relay_intro(f)
				await f.scene_end()
		"threshold":
			_refresh_threshold_pass()
			if not FieldState.flag("fields_threshold_entered"):
				FieldState.set_flag("fields_threshold_entered")
				await f.scene_begin(true)
				await _threshold_intro(f)
				await f.scene_end()
		"bandit_camp":
			if FieldState.flag("won_bandit_camp_boss") or FieldState.flag("bandit_scholars_rescued"):
				for e in f.enemies:
					if is_instance_valid(e) and not e.gone:
						e.remove()
				f.enemies.clear()
			if FieldState.flag("won_bandit_camp_boss") and not FieldState.flag("bandit_scholars_rescued"):
				await f.scene_begin(true, false)
				await _bandit_rescue_ending(f)
				await f.scene_end()
			elif not FieldState.flag("fields_bandit_camp_entered"):
				FieldState.set_flag("fields_bandit_camp_entered")
				await f.scene_begin(true)
				await _bandit_camp_intro(f)
				await f.scene_end()


## Plays a non-blocking, auto-advancing ambient exchange between Wyr and Aurora
## via FieldScene.chatter() so exploration remarks don't freeze gameplay.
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


# --- Room 1: fields_causeway ---------------------------------------------------

func _build_causeway() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4101
	# Main flagstone highway: from central crossroads (Z=+3) north (-Z) through
	# the north exit and continuing out toward Geldast's distant south gate.
	Props.road(self, Vector3(0, 0.0, 3.0), 51.0, 6.2, rng, 0.15, true)
	# Eastbound highway spur (yaw -90 so local -Z points +X east) out toward fields_relay.
	# Starts at z=-3.2 (world X=+3.2) and slightly higher Y so slabs never Z-fight the N-S highway.
	var east_road := Props.node(self, Vector3(0, 0, 0), -90.0)
	Props.road(east_road, Vector3(0, 0.006, -3.2), 48.0, 5.4, rng, 0.15, true)
	# Westbound sandy coastal track running from the crossroads out through the west rim into the beach sand.
	# Starts at x=-4.2 (clear of the N-S highway edge at X=-3.1) and sits cleanly below asphalt top Y.
	for i in 22:
		var x := -4.2 - float(i) * 1.9
		var t := clampf(float(i) / 12.0, 0.0, 1.0)
		var col := Color(0.45, 0.40, 0.31).lerp(Color(0.70, 0.64, 0.50), t)
		Props.tbox(self, Vector3(2.15, 0.018, 5.2 + rng.randf_range(-0.2, 0.2)),
				Vector3(x, 0.003 + float(i % 2) * 0.002, rng.randf_range(-0.15, 0.15)), col, "dirt")
	Props.tbox(self, Vector3(16.0, 0.018, 9.2), Vector3(-34.0, 0.002, 0.0), C_SAND, "dirt")
	# South-east dirt mining track continuing past the south rim toward the Coal Mines.
	# Sits at top Y = 0.011..0.013 (cleanly under N-S asphalt top Y = 0.016) so it never flickers.
	for i in 16:
		var k := float(i) / 9.0
		var tx := lerpf(1.9, 11.5, k)
		var tz := lerpf(3.8, 20.8, k)
		Props.tbox(self, Vector3(4.0, 0.016, 2.4), Vector3(tx, 0.003 + float(i % 2) * 0.002, tz),
				Color(0.39, 0.34, 0.27), "dirt", Vector3(0, -30.0, 0))
		# Weathered wooden rail ties half-buried along the mine track.
		Props.tbox(self, Vector3(1.6, 0.022, 0.22), Vector3(tx, 0.015, tz), WOOD_DARK, "wood", Vector3(0, -30.0, 0))

	# Grass tufts scattered across the open verges (avoiding roads & gully).
	Props.grass(self, Vector3(-16.0, 0, -11.0), Vector2(18.0, 14.0), 55, rng)
	Props.grass(self, Vector3(19.0, 0, -12.0), Vector2(14.0, 14.0), 42, rng)
	Props.grass(self, Vector3(20.0, 0, 12.0), Vector2(12.0, 14.0), 38, rng)
	Props.grass(self, Vector3(-2.0, 0, 12.5), Vector2(10.0, 12.0), 32, rng)

	# Salvaged Architects' retaining walls along the north-west road verge.
	for z: float in [-16.0, -8.5]:
		Props.tbox(self, Vector3(0.65, 0.85, 5.2), Vector3(-4.2, 0.425, z), C_CONCRETE, "concrete", Vector3.ZERO, true)
		_solid(Vector3(0.7, 0.9, 5.3), Vector3(-4.2, 0.45, z))
	for rz: float in [-13.4, -5.9]:
		Props.box(self, Vector3(0.06, 0.42, 0.06), Vector3(-4.2, 0.95, rz), C_RUST, Vector3(10, 0, -14))

	# --- North-East Ruined Roadside Checkpoint / Abandoned Traveler's Shelter ---
	# Weathered concrete foundation slabs inside the enclosure (cracked & grass-grown).
	Props.tbox(self, Vector3(7.4, 0.016, 9.2), Vector3(10.5, 0.006, -10.2), C_CONCRETE.darkened(0.14), "concrete")
	Props.tbox(self, Vector3(3.6, 0.018, 3.8), Vector3(12.1, 0.011, -12.4), C_CONCRETE.darkened(0.08), "concrete", Vector3(0, 2, 0))
	Props.grass(self, Vector3(9.4, 0, -8.4), Vector2(4.2, 4.0), 12, rng)
	# Perimeter retaining walls (lower on the west hop wall, taller ruined corner on the NE).
	Props.tbox(self, Vector3(0.7, 0.95, 10.0), Vector3(6.5, 0.475, -10.2), C_CONCRETE, "concrete", Vector3.ZERO, true)
	_solid(Vector3(0.75, 1.0, 10.2), Vector3(6.5, 0.5, -10.2))
	Props.tbox(self, Vector3(8.0, 1.12, 0.7), Vector3(10.5, 0.56, -15.2), C_CONCRETE.darkened(0.05), "concrete", Vector3.ZERO, true)
	_solid(Vector3(8.1, 1.12, 0.75), Vector3(10.5, 0.56, -15.2))
	Props.tbox(self, Vector3(8.0, 1.12, 0.7), Vector3(10.5, 0.56, -5.2), C_CONCRETE.darkened(0.05), "concrete", Vector3.ZERO, true)
	_solid(Vector3(8.1, 1.12, 0.75), Vector3(10.5, 0.56, -5.2))
	Props.tbox(self, Vector3(0.7, 1.08, 9.6), Vector3(14.5, 0.54, -10.2), C_CONCRETE, "concrete", Vector3.ZERO, true)
	_solid(Vector3(0.75, 1.1, 10.0), Vector3(14.5, 0.55, -10.2))
	# Taller ruined watch-booth corner on the north-east (stepped concrete + rebar).
	Props.tbox(self, Vector3(4.2, 1.15, 0.65), Vector3(12.4, 1.65, -15.2), C_CONCRETE.darkened(0.08), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(0.65, 1.15, 4.6), Vector3(14.5, 1.62, -12.8), C_CONCRETE.darkened(0.06), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(2.2, 0.55, 0.65), Vector3(13.4, 2.42, -15.2), C_CONCRETE.darkened(0.1), "concrete", Vector3.ZERO, true)
	for rb: Vector3 in [Vector3(10.6, 2.35, -15.2), Vector3(11.4, 2.28, -15.2), Vector3(14.5, 2.32, -10.8), Vector3(14.5, 1.25, -7.4)]:
		Props.box(self, Vector3(0.06, 0.45, 0.06), rb, C_RUST, Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-16, 16)))
	Props.tbox(self, Vector3(1.6, 0.14, 0.76), Vector3(8.8, 1.16, -15.2), C_CONCRETE.darkened(0.12), "concrete", Vector3(0, 0, 2))
	Props.tbox(self, Vector3(1.4, 0.14, 0.76), Vector3(11.6, 1.16, -5.2), C_CONCRETE.darkened(0.1), "concrete", Vector3(0, 0, -3))
	# Collapsed corrugated metal lean-to canopy sheltering the back-east corner.
	Props.tbox(self, Vector3(0.16, 2.55, 0.16), Vector3(10.6, 1.275, -10.4), Props.RUST_DARK, "rust")
	Props.tbox(self, Vector3(0.16, 2.35, 0.16), Vector3(10.6, 1.175, -14.5), Props.RUST_DARK, "rust")
	Props.tbox(self, Vector3(4.4, 0.10, 5.2), Vector3(12.5, 2.48, -12.5), Color(0.46, 0.36, 0.30), "corrugated", Vector3(0, 0, 10))
	Props.tbox(self, Vector3(4.3, 0.10, 0.14), Vector3(12.5, 2.38, -10.3), Props.STEEL_DARK, "metal", Vector3(0, 0, 10))
	# Abandoned camp gear: crates, rusted oil drum, bedroll, cold campfire, and rubble.
	Props.tbox(self, Vector3(0.85, 0.85, 0.85), Vector3(13.2, 0.425, -13.6), WOOD, "wood", Vector3(0, 14, 0), false, true)
	Props.tbox(self, Vector3(0.75, 0.75, 0.75), Vector3(12.3, 0.375, -14.1), WOOD_DARK, "wood", Vector3(0, -18, 0), false, true)
	Props.tbox(self, Vector3(0.65, 0.65, 0.65), Vector3(13.15, 1.15, -13.55), WOOD.darkened(0.08), "wood", Vector3(0, -8, 0), false, true)
	Props.tcyl(self, 0.36, 0.36, 1.05, Vector3(13.5, 0.525, -6.5), Props.RUST, "rust", Vector3.ZERO, 8, true)
	Props.tcyl(self, 0.24, 0.24, 1.35, Vector3(8.5, 0.24, -13.9), Color(0.32, 0.40, 0.46), "cloth", Vector3(0, 12, 90), 8, true)
	Props.box(self, Vector3(0.18, 0.26, 0.18), Vector3(12.3, 0.88, -14.1), Props.STEEL_DARK)
	Props.box(self, Vector3(0.12, 0.14, 0.12), Vector3(12.3, 0.88, -14.1), Color(0.55, 0.52, 0.44))
	_solid(Vector3(1.8, 1.4, 1.5), Vector3(12.8, 0.7, -13.8))
	_solid(Vector3(0.85, 1.1, 0.85), Vector3(13.5, 0.55, -6.5))
	# Cold stone campfire ring inside the shelter (optional examine).
	var fire_at := Vector3(10.0, 0.0, -7.8)
	Props.cyl(self, 0.58, 0.64, 0.05, fire_at + Vector3(0, 0.03, 0), Color(0.14, 0.13, 0.13), Vector3.ZERO, 8)
	for fi in 7:
		var fa := TAU * float(fi) / 7.0
		Props.rock(self, Vector3(0.30, 0.22, 0.26), fire_at + Vector3(cos(fa) * 0.58, 0.08, sin(fa) * 0.58),
				C_ROCK.darkened(0.12), Vector3(0, rad_to_deg(fa), 0), "rock")
	Props.tbox(self, Vector3(0.68, 0.10, 0.12), fire_at + Vector3(0.02, 0.08, -0.04), Color(0.16, 0.13, 0.11), "wood", Vector3(0, 28, 8))
	Props.tbox(self, Vector3(0.62, 0.10, 0.11), fire_at + Vector3(-0.04, 0.09, 0.06), Color(0.14, 0.11, 0.10), "wood", Vector3(0, -42, -6))
	var fire_look := Props.node(self, fire_at + Vector3(0, 0, 0.85))
	_examine(fire_look, "Look", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Cold ashes. Whoever camped under this roof cleared out days ago.", "wyr"],
			["Aurora", "They left their supplies behind, though. Something must have hurried them along.", "aurora"],
		]))
	# Weathered rubble outside the checkpoint corners + broken road bollard.
	Props.rubble(self, Vector3(15.8, 0, -14.8), 1.8, 5, rng, [C_CONCRETE, C_ROCK])
	Props.rubble(self, Vector3(7.4, 0, -6.2), 1.2, 4, rng, [C_CONCRETE, C_ROCK])
	Props.tcyl(self, 0.18, 0.22, 0.95, Vector3(5.4, 0.475, -14.8), Props.RUST_DARK, "rust", Vector3(8, 0, -10), 6, true)

	# Two-way contextual ledge hop over the east retaining wall to the cache.
	Ledge.make(self, Vector3(5.2, 0.0, -10.2), Vector3(7.8, 0.0, -10.2), true, 1.05, {
		"name": "CausewayWallLedge",
		"on_land": func(f: FieldScene, to_b: bool):
			if to_b and not FieldState.flag("fields_causeway_pack_seen"):
				FieldState.set_flag("fields_causeway_pack_seen")
				_ambient(f, [
					["Aurora", "Someone left their pack behind the wall. Or didn't come back for it.", "aurora"],
					["Wyr", "Either way, we can use it.", "wyr"],
				])
	})

	# Off-road cache tucked under the shelter roof (75 Marks).
	_chest("fields_causeway_pack", Vector3(12.6, 0.0, -10.6), -90.0, {"marks": 75})

	# Crossroads wooden signpost at the junction.
	var sign_at := Vector3(-4.6, 0.0, -4.4)
	var sp := Props.node(self, sign_at)
	sp.name = "CrossroadsSign"
	Props.tbox(sp, Vector3(0.22, 2.35, 0.22), Vector3(0, 1.175, 0), WOOD_DARK, "wood")
	Props.tbox(sp, Vector3(1.15, 0.24, 0.08), Vector3(-0.35, 2.02, 0.12), WOOD, "wood", Vector3(0, 6, 0))
	Props.tbox(sp, Vector3(1.15, 0.24, 0.08), Vector3(0.38, 1.72, -0.10), WOOD.darkened(0.08), "wood", Vector3(0, -12, 0))
	Props.tbox(sp, Vector3(1.05, 0.22, 0.08), Vector3(0.28, 1.42, 0.12), WOOD.darkened(0.14), "wood", Vector3(0, 28, 0))
	_solid(Vector3(0.45, 2.4, 0.45), sign_at + Vector3(0, 1.2, 0))
	var sp_look := Props.node(sp, Vector3(0.85, 0.0, 0.4))
	_examine(sp_look, "Read", func(f: FieldScene):
		await f.say("", "NORTH: Geldast  |  WEST: Coast & Harbor  |  EAST: Sunken Relay  |  SOUTH-EAST: Coal Mines", "none"))

	# Weathered roadside conduit marker (optional examine).
	var marker := Props.node(self, Vector3(-4.4, 0.0, -14.0))
	marker.name = "RoadsideMarker"
	Props.tbox(marker, Vector3(0.42, 1.25, 0.34), Vector3(0, 0.625, 0), C_CONCRETE.darkened(0.08), "concrete", Vector3.ZERO, true)
	Props.tbox(marker, Vector3(0.48, 0.14, 0.40), Vector3(0, 1.22, 0), C_RUST, "rust")
	_solid(Vector3(0.55, 1.3, 0.45), Vector3(-4.4, 0.65, -14.0))
	var m_look := Props.node(marker, Vector3(0.65, 0.0, 0.0))
	_examine(m_look, "Look", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Old milepost. The numbers are worn flat.", "wyr"],
			["Aurora", "Not a milepost. A power-line marker. ...Don't worry. That line's been dead for centuries.", "aurora"],
			["Wyr", "Good to know.", "wyr"],
		]))

	# Abandoned rusted car off the north-west verge + overturned minecart by the SE track.
	Props.car(self, Vector3(-11.0, 0.0, -16.5), 24.0, Props.RUST.lerp(Props.OLIVE, 0.35), rng, true)
	_solid(Vector3(2.2, 1.5, 4.2), Vector3(-11.0, 0.75, -16.5), 24.0)
	Props.minecart(self, Vector3(17.5, 0.0, 15.8), -40.0, false, rng)
	_solid(Vector3(1.2, 1.1, 1.6), Vector3(17.5, 0.55, 15.8), -40.0)

	# --- South-West Flooded Culvert & Stepping Piers -> Hidden Cave Hillside ---
	# Murky flooded drainage channel framed by concrete curbs, side banks, and drain pipes.
	Props.box(self, Vector3(14.6, 0.06, 9.0), Vector3(-14.5, 0.015, 13.4), Color(0.10, 0.17, 0.20))
	Props.box(self, Vector3(13.8, 0.07, 8.2), Vector3(-14.5, 0.018, 13.4), Color(0.13, 0.21, 0.24))
	Props.tbox(self, Vector3(15.2, 0.36, 0.58), Vector3(-14.5, 0.18, 8.75), C_CONCRETE.darkened(0.08), "concrete")
	Props.tbox(self, Vector3(15.2, 0.36, 0.58), Vector3(-14.5, 0.18, 18.0), C_CONCRETE.darkened(0.08), "concrete")
	# Weathered side retaining banks + rusted storm-drain pipes & reeds along the culvert.
	Props.tbox(self, Vector3(0.85, 0.82, 9.6), Vector3(-21.9, 0.41, 13.4), C_CONCRETE.darkened(0.12), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(0.85, 0.82, 9.6), Vector3(-7.1, 0.41, 13.4), C_CONCRETE.darkened(0.12), "concrete", Vector3.ZERO, true)
	Props.tcyl(self, 0.44, 0.44, 1.3, Vector3(-21.1, 0.44, 11.4), Props.RUST_DARK, "rust", Vector3(0, 0, 90), 8, true)
	Props.tcyl(self, 0.38, 0.38, 1.2, Vector3(-7.9, 0.40, 15.2), Props.RUST_DARK, "rust", Vector3(0, 0, 90), 8, true)
	Props.grass(self, Vector3(-22.8, 0, 13.4), Vector2(2.2, 9.0), 18, rng)
	Props.grass(self, Vector3(-6.2, 0, 13.4), Vector2(2.2, 9.0), 18, rng)
	Props.grass(self, Vector3(-17.8, 0, 8.2), Vector2(6.5, 1.2), 12, rng)
	for bank_r: Array in [
		[Vector3(-22.3, 0.55, 9.6), Vector3(1.9, 1.1, 1.7)],
		[Vector3(-22.5, 0.70, 15.8), Vector3(2.2, 1.3, 2.0)],
		[Vector3(-6.7, 0.55, 10.2), Vector3(1.8, 1.0, 1.6)],
		[Vector3(-6.5, 0.65, 16.4), Vector3(2.0, 1.2, 1.8)],
	]:
		Props.rock(self, bank_r[1], bank_r[0], C_ROCK.darkened(rng.randf_range(0.0, 0.16)),
				Vector3(rng.randf_range(-8, 8), rng.randf() * 360.0, rng.randf_range(-8, 8)), "rock")

	# Two wide, walkable broken concrete piers rising out of the culvert.
	# Pillar 1: X=-13.6..-10.8, Z=10.1..12.9 | Pillar 2: X=-16.4..-13.6, Z=13.7..16.5
	for pil: Vector3 in [Vector3(-12.2, 0.0, 11.5), Vector3(-15.0, 0.0, 15.1)]:
		Props.tbox(self, Vector3(2.8, 0.28, 2.8), pil + Vector3(0, 0.14, 0), C_CONCRETE, "concrete")
		Props.tbox(self, Vector3(2.4, 0.12, 2.4), pil + Vector3(0, 0.06, 0), C_CONCRETE.darkened(0.22), "concrete")
		Props.box(self, Vector3(0.06, 0.36, 0.06), pil + Vector3(1.18, 0.34, -1.18), C_RUST, Vector3(12, 0, -10))
		Props.rock(self, Vector3(0.55, 0.32, 0.50), pil + Vector3(-1.12, 0.30, 1.10), C_ROCK.darkened(0.1), Vector3(0, 24, 0), "rock")
		# Walkable floor collider on each pier top (Y = 0.28).
		_solid(Vector3(2.8, 0.28, 2.8), pil + Vector3(0, 0.14, 0))

	# Water barriers partitioned cleanly AROUND the two pier footprints so Wyr can walk
	# freely on each pier top and trigger jumps cleanly in both directions.
	_solid(Vector3(5.8, 2.0, 9.2), Vector3(-19.3, 1.0, 13.4))
	_solid(Vector3(4.0, 2.0, 9.2), Vector3(-8.8, 1.0, 13.4))
	_solid(Vector3(2.8, 2.0, 4.9), Vector3(-15.0, 1.0, 11.25))
	_solid(Vector3(2.8, 2.0, 5.1), Vector3(-12.2, 1.0, 15.45))
	_solid(Vector3(2.8, 2.0, 1.3), Vector3(-12.2, 1.0, 9.45))
	_solid(Vector3(2.8, 2.0, 1.5), Vector3(-15.0, 1.0, 17.25))
	# Physical rock & collapsed-concrete debris sealing both flanks between the culvert
	# and the cave hillside so the player visually & physically must jump the piers.
	for flank_r: Array in [
		# East flank (X ~ -7.0, bridging culvert bank at Z=18 into the hillside)
		[Vector3(-7.1, 0.95, 18.6), Vector3(2.8, 2.2, 2.6)],
		[Vector3(-6.4, 0.70, 20.1), Vector3(2.6, 1.8, 2.4)],
		[Vector3(-5.6, 0.48, 17.8), Vector3(1.9, 1.2, 1.8)],
		# West flank (X ~ -22.2, bridging culvert bank at Z=18 into the hillside)
		[Vector3(-22.1, 0.95, 18.6), Vector3(2.8, 2.2, 2.6)],
		[Vector3(-22.8, 0.75, 20.2), Vector3(2.7, 1.9, 2.5)],
		[Vector3(-23.6, 0.50, 17.8), Vector3(2.0, 1.2, 1.9)],
	]:
		Props.rock(self, flank_r[1], flank_r[0], C_ROCK.darkened(rng.randf_range(0.04, 0.18)),
				Vector3(rng.randf_range(-10, 10), rng.randf() * 360.0, rng.randf_range(-10, 10)), "rock")
	# Fallen concrete highway slabs & rusted rebar wedged into both rubble chokepoints.
	Props.tbox(self, Vector3(2.2, 0.34, 1.5), Vector3(-6.8, 0.65, 19.3), C_CONCRETE.darkened(0.08), "concrete", Vector3(14, -22, 24))
	Props.tbox(self, Vector3(2.3, 0.34, 1.5), Vector3(-22.4, 0.68, 19.4), C_CONCRETE.darkened(0.08), "concrete", Vector3(-16, 18, -26))
	Props.box(self, Vector3(0.08, 0.9, 0.08), Vector3(-6.9, 1.25, 19.1), C_RUST, Vector3(18, 0, 28))
	Props.box(self, Vector3(0.08, 0.95, 0.08), Vector3(-22.3, 1.30, 19.2), C_RUST, Vector3(-14, 0, -24))
	Props.rubble(self, Vector3(-5.8, 0.0, 16.5), 1.6, 5, rng, [C_ROCK, C_CONCRETE])
	Props.rubble(self, Vector3(-23.5, 0.0, 16.6), 1.6, 5, rng, [C_ROCK, C_CONCRETE])
	# Solid colliders matching the rock/debris flank barriers.
	_solid(Vector3(2.4, 2.4, 5.2), Vector3(-6.9, 1.2, 20.0))
	_solid(Vector3(2.4, 2.4, 5.2), Vector3(-22.3, 1.2, 20.0))

	# Three sequential two-way ledge hops with distinct opposite-edge endpoints on each pier
	# (never stacked on the same point, so both forward and return jumps always trigger cleanly).
	Ledge.make(self, Vector3(-12.2, 0.0, 8.05), Vector3(-12.2, 0.28, 10.45), true, 1.0, {"name": "CausewayGap1"})
	Ledge.make(self, Vector3(-12.85, 0.28, 12.55), Vector3(-14.35, 0.28, 14.05), true, 1.0, {"name": "CausewayGap2"})
	Ledge.make(self, Vector3(-15.0, 0.28, 16.15), Vector3(-15.0, 0.0, 18.45), true, 1.0, {
		"name": "CausewayGap3",
		"on_land": func(f: FieldScene, to_b: bool):
			if to_b and not FieldState.flag("fields_causeway_cave_found"):
				FieldState.set_flag("fields_causeway_cave_found")
				_ambient(f, [
					["Aurora", "A cave mouth tucked right behind the collapsed drain. Good eye, Wyr.", "aurora"],
					["Wyr", "Cold air coming out of it. Somebody dug this out, or hid something inside.", "wyr"],
				])
	})

	# Deep 3D rocky hillside massif framing the recessed Hidden Cave mouth at the south-west rim
	# (layered boulders & earth-rock mound extending far behind so it reads as a real hill, not a flat wall).
	var cave_at := Vector3(-15.0, 0.0, 21.2)
	# Recessed dark cave interior tucked directly behind the timber frame so its edges never poke out.
	Props.box(self, Vector3(2.45, 2.42, 0.55), cave_at + Vector3(0, 1.21, 0.22), Color(0.03, 0.03, 0.04))
	# Timber frame posts + beam bracing the cave mouth.
	Props.tbox(self, Vector3(0.28, 2.55, 0.34), cave_at + Vector3(-1.35, 1.275, -0.10), WOOD_DARK, "wood")
	Props.tbox(self, Vector3(0.28, 2.55, 0.34), cave_at + Vector3(1.35, 1.275, -0.10), WOOD_DARK, "wood")
	Props.tbox(self, Vector3(3.15, 0.28, 0.38), cave_at + Vector3(0.0, 2.55, -0.10), WOOD_DARK, "wood")
	# Rock collar snugly clasping both sides, upper corners, and brow of the timber doorway
	# so the entrance is fully embedded in the hillside with zero floating gap.
	for collar: Array in [
		# Inner jamb rocks hugging the left & right timber posts and sealing the black box sides
		[Vector3(-2.15, 1.25, 0.45), Vector3(1.75, 2.85, 1.95)],
		[Vector3(2.15, 1.25, 0.45), Vector3(1.75, 2.85, 1.95)],
		# Lower base boulders grounding both outer posts into the turf
		[Vector3(-2.25, 0.52, -0.05), Vector3(1.45, 1.30, 1.20)],
		[Vector3(2.25, 0.52, -0.05), Vector3(1.45, 1.30, 1.20)],
		# Upper corner keystones & heavy rock brow resting right on top of the timber lintel
		[Vector3(-1.75, 2.72, 0.35), Vector3(1.95, 1.50, 1.75)],
		[Vector3(1.75, 2.72, 0.35), Vector3(1.95, 1.50, 1.75)],
		[Vector3(0.0, 3.22, 0.55), Vector3(4.30, 1.55, 2.10)],
	]:
		Props.rock(self, collar[1], cave_at + collar[0], C_ROCK.darkened(rng.randf_range(0.02, 0.14)),
				Vector3(rng.randf_range(-4, 4), rng.randf_range(-10, 10), rng.randf_range(-4, 4)), "rock")
	# Broad earthy-rock hill base seated behind the cave mouth (small yaw jitter only
	# so wide base rocks never swing forward into the timber doorway or lantern).
	for base_m: Array in [
		[Vector3(0.0, 1.2, 6.8), Vector3(18.0, 3.4, 9.0)],
		[Vector3(-7.6, 0.9, 5.4), Vector3(10.0, 2.6, 7.6)],
		[Vector3(7.6, 0.9, 5.4), Vector3(10.0, 2.6, 7.6)],
		[Vector3(0.0, 0.8, 11.4), Vector3(21.0, 2.6, 8.0)],
	]:
		Props.rock(self, base_m[1], cave_at + base_m[0], C_ROCK.darkened(0.22),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-8, 8), rng.randf_range(-3, 3)), "rock")
	# Front arch & immediate shoulders bridging the doorway collar into the hillside massif.
	for front_r: Array in [
		[Vector3(-3.3, 1.45, 0.85), Vector3(2.8, 3.1, 2.6)],
		[Vector3(3.3, 1.45, 0.85), Vector3(2.8, 3.1, 2.6)],
		[Vector3(0.0, 3.75, 1.25), Vector3(5.0, 2.3, 2.9)],
		[Vector3(-5.2, 1.6, 1.1), Vector3(4.2, 3.5, 3.4)],
		[Vector3(5.2, 1.5, 1.1), Vector3(4.2, 3.3, 3.4)],
		[Vector3(-7.4, 1.2, 0.1), Vector3(3.0, 2.5, 2.8)],
		[Vector3(7.4, 1.2, 0.1), Vector3(3.0, 2.5, 2.8)],
	]:
		Props.rock(self, front_r[1], cave_at + front_r[0], C_ROCK.darkened(rng.randf_range(0.0, 0.16)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
	# Mid-slope, tall central crest, and back-slope boulders tapering into the southern horizon.
	for hill: Array in [
		[Vector3(-2.8, 3.3, 3.0), Vector3(5.2, 4.1, 4.4)],
		[Vector3(2.8, 3.2, 3.0), Vector3(5.2, 3.9, 4.4)],
		[Vector3(0.0, 4.2, 5.0), Vector3(7.4, 4.5, 5.8)],
		[Vector3(-6.2, 2.5, 3.8), Vector3(5.6, 3.7, 5.0)],
		[Vector3(6.2, 2.4, 3.8), Vector3(5.6, 3.5, 5.0)],
		[Vector3(-9.8, 1.5, 2.8), Vector3(4.8, 2.8, 4.4)],
		[Vector3(9.8, 1.4, 3.0), Vector3(4.8, 2.6, 4.4)],
		[Vector3(-3.8, 2.4, 7.8), Vector3(6.8, 3.4, 5.6)],
		[Vector3(3.8, 2.2, 8.0), Vector3(6.8, 3.2, 5.6)],
		[Vector3(0.0, 1.6, 11.4), Vector3(8.4, 2.8, 5.4)],
		[Vector3(-8.8, 1.4, 7.4), Vector3(5.6, 2.4, 4.8)],
		[Vector3(8.8, 1.3, 7.6), Vector3(5.6, 2.2, 4.8)],
	]:
		Props.rock(self, hill[1], cave_at + hill[0], C_ROCK.darkened(rng.randf_range(0.0, 0.18)),
				Vector3(rng.randf_range(-8, 8), rng.randf() * 360.0, rng.randf_range(-8, 8)), "rock")
	# A single fallen rock tucked into the lower-right corner of the mouth (narrow, but passable).
	Props.rock(self, Vector3(0.95, 0.85, 0.80), cave_at + Vector3(0.95, 0.40, -0.05), C_ROCK.darkened(0.08), Vector3(6, 22, -8), "rock")
	# Small stone cairn & old lantern clearly visible beside the cave mouth.
	Props.rock(self, Vector3(0.55, 0.38, 0.50), cave_at + Vector3(2.2, 0.18, -1.2), C_ROCK, Vector3(0, 15, 0), "rock")
	Props.rock(self, Vector3(0.36, 0.28, 0.34), cave_at + Vector3(2.2, 0.44, -1.2), C_ROCK.lightened(0.06), Vector3(0, 48, 0), "rock")
	Props.lantern(self, cave_at + Vector3(-2.1, 0.0, -1.1), 1.5)
	Props.rubble(self, cave_at + Vector3(-4.0, 0.0, -1.4), 1.6, 5, rng, [C_ROCK, C_CONCRETE])
	# Split the hillside collider around the timber doorway so Wyr can walk straight into Door_cave.
	_solid(Vector3(6.2, 3.0, 2.0), cave_at + Vector3(-4.5, 1.5, 0.6))
	_solid(Vector3(6.2, 3.0, 2.0), cave_at + Vector3(4.5, 1.5, 0.6))

	# --- West coastal boundary: rocky headland outcrops, driftwood & weathered fence ---
	# Mirrors the grassy coastal bluffs on Geldast Beach so both sides of the pass match.
	for sz: float in [-4.4, 4.4]:
		Props.tbox(self, Vector3(0.28, 1.35, 0.28), Vector3(-26.2, 0.675, sz), WOOD_DARK, "wood")
		_solid(Vector3(0.42, 1.35, 0.42), Vector3(-26.2, 0.675, sz))
	for w_bluff: Array in [
		[Vector3(-26.6, 0.50, -7.6), Vector3(3.2, 1.8, 4.2)],
		[Vector3(-27.0, 0.68, -13.8), Vector3(3.8, 2.3, 5.0)],
		[Vector3(-26.4, 0.55, -19.8), Vector3(3.6, 2.0, 4.6)],
		[Vector3(-26.8, 0.55, 7.6), Vector3(3.2, 1.9, 4.2)],
	]:
		Props.rock(self, Vector3(w_bluff[1].x * 1.15, w_bluff[1].y * 0.75, w_bluff[1].z * 1.15),
				w_bluff[0] + Vector3(0, -0.25, 0), C_ROCK.darkened(0.20),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-12, 12), rng.randf_range(-3, 3)), "rock")
		Props.rock(self, w_bluff[1], w_bluff[0] + Vector3(0, 0.35, 0), C_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-16, 16), rng.randf_range(-5, 5)), "rock")
	_solid(Vector3(2.8, 2.6, 16.5), Vector3(-27.0, 1.3, -13.6))
	_solid(Vector3(2.8, 2.6, 4.4), Vector3(-27.0, 1.3, 7.6))
	# Weathered wooden split-rail fencing & scrap panels along the north-west & north-east rims.
	for fz: float in [-20.5, -16.5, -12.5, -8.5]:
		Props.tbox(self, Vector3(0.20, 1.15, 0.20), Vector3(-24.8, 0.575, fz), WOOD_DARK, "wood")
		if fz < -9.0:
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(-24.8, 0.88, fz + 2.0), WOOD, "wood", Vector3(rng.randf_range(-3, 3), 0, 0))
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(-24.8, 0.46, fz + 2.0), WOOD_DARK, "wood", Vector3(rng.randf_range(-2, 2), 0, 0))
	# Salvaged corrugated scrap & concrete barrier blocks delimiting the north & east verges.
	for bx: float in [-19.5, -13.5, -7.5, 8.5, 15.5, 21.5]:
		Props.tbox(self, Vector3(3.4, 0.72, 0.65), Vector3(bx, 0.36, -21.2), C_CONCRETE.darkened(rng.randf_range(0.02, 0.14)), "concrete", Vector3(0, rng.randf_range(-4, 4), 0), true)
		_solid(Vector3(3.5, 0.9, 0.8), Vector3(bx, 0.45, -21.2))
	for ez: float in [-17.5, -12.5, -7.5, 6.5, 11.5, 16.5]:
		Props.tbox(self, Vector3(0.32, 1.35, 3.2), Vector3(27.2, 0.675, ez), Color(0.42, 0.43, 0.42).lerp(Props.RUST, rng.randf_range(0.15, 0.45)), "corrugated", Vector3(0, rng.randf_range(-5, 5), rng.randf_range(-4, 4)), true)
		Props.tbox(self, Vector3(0.22, 1.55, 0.22), Vector3(27.1, 0.775, ez - 1.5), WOOD_DARK, "wood")

	# --- South-East mine track cues & rocky boundary (toward Geldast Coal Mines approach) ---
	for sx: float in [8.8, 14.4]:
		Props.tbox(self, Vector3(0.26, 1.6, 0.26), Vector3(sx, 0.8, 20.6), WOOD_DARK, "wood")
		_solid(Vector3(0.4, 1.6, 0.4), Vector3(sx, 0.8, 20.6))
	for se_r: Array in [
		[Vector3(19.5, 0.65, 20.4), Vector3(4.6, 2.2, 3.6)],
		[Vector3(24.5, 0.80, 19.6), Vector3(5.2, 2.6, 4.2)],
		[Vector3(3.2, 0.60, 20.8), Vector3(4.2, 2.0, 3.4)],
		[Vector3(-2.5, 0.70, 21.0), Vector3(4.8, 2.3, 3.8)],
	]:
		Props.rock(self, Vector3(se_r[1].x * 1.12, se_r[1].y * 0.72, se_r[1].z * 1.12),
				se_r[0] + Vector3(0, -0.22, 0), C_ROCK.darkened(0.20),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-10, 10), rng.randf_range(-3, 3)), "rock")
		Props.rock(self, se_r[1], se_r[0] + Vector3(0, 0.30, 0), C_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
	_solid(Vector3(9.5, 2.4, 2.4), Vector3(22.0, 1.2, 20.2))
	_solid(Vector3(9.5, 2.4, 2.4), Vector3(0.5, 1.2, 21.0))
	# Live exit (Door_mines) leads south into the abandoned Coal Mines camp (outskirts.tscn).

	# Roadside rubble & rusted scrap clusters for PS1 silhouette variety.
	Props.rubble(self, Vector3(-21.5, 0, -15.0), 3.0, 6, rng, [C_ROCK, C_CONCRETE])
	Props.rubble(self, Vector3(21.5, 0, -14.5), 3.0, 6, rng, [C_ROCK, C_CONCRETE])
	Props.rubble(self, Vector3(22.5, 0, 14.5), 3.0, 6, rng, [C_ROCK, C_CONCRETE])
	_causeway_vistas(rng)


## Visual-only terrain skirt extending past the walkable bounds so outdoor rooms
## dissolve into the horizon fog instead of ending in a flat void drop-off.
func _add_ground_skirt(color: Color, surface := "grass") -> void:
	var skirt := Props.tbox(self, Vector3(240.0, 0.2, 240.0), Vector3(0.0, -0.14, 0.0), color, surface)
	skirt.name = "HorizonSkirt"


## Distant, non-colliding silhouettes outside fields_causeway's walkable bounds
## hinting at Geldast (North), the coast (West), Sunken Relay (East), and Mines (SE).
func _causeway_vistas(rng: RandomNumberGenerator) -> void:
	var v := Props.node(self)
	v.name = "DistantVistas"
	# --- North: Geldast's south gate, scrap town wall, packed-earth town floor, and Castle Tower ---
	var wall_z := -46.0
	Props.tbox(v, Vector3(60.6, 0.08, 60.6), Vector3(0.0, 0.01, wall_z - 30.3), Color(0.4, 0.35, 0.28), "dirt")
	for sx: float in [-3.4, 3.4]:
		Props.tbox(v, Vector3(0.6, 5.4, 0.6), Vector3(sx, 2.7, wall_z), Props.STEEL_DARK, "metal")
	Props.tbox(v, Vector3(7.6, 0.65, 0.65), Vector3(0, 5.3, wall_z), Props.STEEL_DARK, "metal")
	Props.tbox(v, Vector3(6.4, 0.85, 0.16), Vector3(0, 4.6, wall_z + 0.2), Color(0.44, 0.45, 0.44), "corrugated")
	for side_s: float in [-1.0, 1.0]:
		for k in 8:
			var wx := side_s * (5.6 + float(k) * 3.4)
			var wh := 3.4 + fmod(float(k * 7 + (1 if side_s > 0.0 else 3)), 3.0) * 0.45
			var wcol := Color(0.44, 0.45, 0.44).lerp(Props.RUST, 0.2 + float(k % 3) * 0.18)
			Props.tbox(v, Vector3(3.3, wh, 0.4), Vector3(wx, wh * 0.5, wall_z), wcol, "corrugated", Vector3.ZERO, true)
	# Half-buried Castle Tower silhouette behind Geldast's wall.
	Props.tbox(v, Vector3(24.0, 34.0, 14.0), Vector3(0.0, 17.0, -76.0), Color(0.38, 0.40, 0.42), "concrete")
	Props.tbox(v, Vector3(12.0, 7.0, 14.0), Vector3(-5.0, 37.5, -76.0), Color(0.40, 0.42, 0.44), "concrete")
	# --- West: Sandy coastal rise and distant sea hinting at Geldast Beach ---
	Props.tbox(v, Vector3(28.0, 0.16, 56.0), Vector3(-42.0, -0.09, 0.0), Color(0.68, 0.63, 0.49), "dirt")
	Props.box(v, Vector3(70.0, 0.12, 160.0), Vector3(-96.0, -0.11, 0.0), Color(0.24, 0.38, 0.48))
	for vz: float in [-4.4, 4.4]:
		Props.tbox(v, Vector3(0.26, 1.3, 0.26), Vector3(-26.2, 0.65, vz), WOOD_DARK, "wood")
	# --- East: Tilted relay pylons hinting at the Sunken Relay ---
	for p: Array in [[Vector3(44.0, 0, -9.0), Vector3(10, 14, -8)], [Vector3(52.0, 0, 8.5), Vector3(-8, -20, 12)]]:
		var pyl := Props.node(v, p[0])
		pyl.rotation_degrees = p[1]
		Props.tbox(pyl, Vector3(1.5, 4.2, 1.5), Vector3(0, 2.0, 0), C_CONCRETE, "concrete")
		Props.tbox(pyl, Vector3(1.7, 0.32, 1.7), Vector3(0, 3.6, 0), C_RUST, "rust")
	# --- South & South-East: Low rocky hills framing the mine approach & southern rim ---
	for r: Array in [
		[Vector3(24.0, 0.8, 32.0), Vector3(7.5, 3.2, 6.0)],
		[Vector3(4.0, 0.6, 34.0), Vector3(6.0, 2.4, 5.2)],
		[Vector3(-34.0, 0.6, -24.0), Vector3(6.5, 2.2, 5.5)],
		[Vector3(34.0, 0.6, -26.0), Vector3(6.5, 2.4, 5.5)],
	]:
		Props.rock(v, r[1], r[0], C_ROCK.darkened(rng.randf_range(0.0, 0.15)),
				Vector3(rng.randf_range(-6, 6), rng.randf() * 360.0, rng.randf_range(-6, 6)), "rock")


func _causeway_intro(f: FieldScene) -> void:
	# Wide establishing shot from behind Wyr looking down the highway into the crossroads.
	f.camera.hold_shot(Vector3(-4.2, 5.6, -24.2), Vector3(0.0, 1.1, -3.5), 1.4)
	await f.say("Aurora", "It's quiet out here.", "aurora", null)
	await f.say("Wyr", "Give it a minute. The road doesn't stay quiet for long.", "wyr", f.leader.figure)
	# Glide across the concrete verge wall & north-east ruined checkpoint shelter.
	f.camera.hold_shot(Vector3(-1.5, 4.4, -16.8), Vector3(10.0, 1.1, -10.4), 2.2)
	await f.say("Aurora", "Look at the wall by the verge. That isn't quarry stone. It's poured concrete, cut into blocks from one of our roads.", "aurora", null)
	await f.say("Wyr", "If it holds up a road, Geldast uses it.", "wyr", f.leader.figure)
	# High sweeping overview west & south-west across the crossroads, coastal pass, and flooded culvert/cave.
	f.camera.hold_shot(Vector3(6.5, 13.0, -9.5), Vector3(-14.5, 1.0, 11.5), 2.8)
	await f.say("Aurora", "...Strange, walking on pieces of a world I can't quite remember.", "aurora", null)
	# Sweep east over the junction toward the east highway spur, distant relay pylons, and south-east mine track.
	f.camera.hold_shot(Vector3(-9.5, 11.5, 9.5), Vector3(16.5, 1.2, 2.0), 2.6)
	await f.say("Wyr", "First time out here without Albert and Merlowe.", "wyr", f.leader.figure)
	# Return to a closer frame on Wyr standing on the road.
	var wp := f.leader.global_position
	f.camera.hold_shot(wp + Vector3(3.4, 2.2, 4.6), wp + Vector3(0.0, 1.1, 0.0), 1.6)
	await f.say("Aurora", "You still have me. ...For whatever that's worth on a road.", "aurora", null)


# --- Room 1B: geldast_beach ----------------------------------------------------

func _build_beach() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4155
	_wave_strips.clear()

	# --- Split Horizon Skirt: Ocean (West) + Coastal Sand + Grassy Bluffs (East) ---
	var east_grass := Props.tbox(self, Vector3(150.0, 0.2, 240.0), Vector3(88.0, -0.14, 0.0), C_GRASS, "grass")
	east_grass.name = "HorizonGrass"
	var sand_strip := Props.tbox(self, Vector3(34.0, 0.2, 240.0), Vector3(2.0, -0.13, 0.0), C_SAND, "dirt")
	sand_strip.name = "HorizonSand"
	var deep_sea := Props.box(self, Vector3(190.0, 0.16, 260.0), Vector3(-106.0, -0.09, 0.0), C_SEA_DEEP)
	deep_sea.name = "HorizonSea"

	# --- Shoreline: Wet Sand Band, Shallow Water, Animated Surf Foam ---
	for i in 12:
		var z := -24.5 + float(i) * 4.5
		var curve := sin(float(i) * 0.55) * 0.9
		# Wet sand darkening along the surf edge
		Props.tbox(self, Vector3(3.4, 0.025, 4.9), Vector3(-8.4 + curve, 0.008, z), C_SAND_WET, "dirt")
		# Shallow turquoise water lapping over the western floor
		Props.box(self, Vector3(9.0, 0.03, 5.0), Vector3(-14.3 + curve, 0.014, z), C_SEA_SHALLOW)
		# Animated surf foam strip gently oscillating in _process()
		var foam := Props.box(self, Vector3(0.65, 0.035, 4.1), Vector3(-9.75 + curve, 0.022, z), C_FOAM, Vector3(0, rng.randf_range(-5, 5), 0))
		foam.set_meta("base_x", -9.75 + curve)
		_wave_strips.append(foam)

	# --- Broken Wooden Fishing Pier jutting west into the shallows (walkable!) ---
	var pier_z := -1.4
	for k in 8:
		var px := -8.8 - float(k) * 0.85
		var plank_w := 2.6 if k < 6 else 1.8
		Props.tbox(self, Vector3(0.76, 0.05, plank_w), Vector3(px, 0.045, pier_z + rng.randf_range(-0.08, 0.08)),
				WOOD.darkened(rng.randf_range(0.0, 0.16)), "wood", Vector3(0, rng.randf_range(-2, 2), 0))
	for px: float in [-9.4, -12.0, -14.6]:
		for pz: float in [pier_z - 1.35, pier_z + 1.35]:
			Props.tcyl(self, 0.15, 0.17, 0.95, Vector3(px, 0.45, pz), WOOD_DARK, "wood", Vector3.ZERO, 6, true)
			_solid(Vector3(0.36, 1.0, 0.36), Vector3(px, 0.5, pz))
	Props.lantern(self, Vector3(-9.4, 0.0, pier_z - 1.35), 2.1)
	# Water barriers along the western shoreline (leaving the pier walkable out to X = -14.8).
	_solid(Vector3(6.2, 2.2, 24.0), Vector3(-13.4, 1.1, -15.0))
	_solid(Vector3(6.2, 2.2, 16.5), Vector3(-13.4, 1.1, 8.6))
	_solid(Vector3(1.2, 2.2, 4.2), Vector3(-15.4, 1.1, pier_z))

	# --- East Transition Trail (back to fields_causeway) & Grassy Coastal Bluffs ---
	# Wide sandy threshold apron & continuous path extending past the east rim toward the causeway.
	Props.tbox(self, Vector3(14.0, 0.016, 9.6), Vector3(18.6, 0.005, 0.0), C_SAND, "dirt")
	for i in 12:
		var tx := 6.8 + float(i) * 1.6
		var t := clampf(float(i) / 8.0, 0.0, 1.0)
		var col := C_SAND.lerp(Color(0.45, 0.40, 0.31), t)
		Props.tbox(self, Vector3(1.85, 0.018, 5.4), Vector3(tx, 0.009 + float(i % 2) * 0.003, rng.randf_range(-0.14, 0.14)), col, "dirt")
	# Grassy coastal bluffs north & south of the Z = 0 trail, with grounded bases & outcroppings.
	Props.tbox(self, Vector3(6.2, 0.020, 22.0), Vector3(13.6, 0.006, -15.8), C_GRASS.lerp(C_SAND, 0.22), "grass")
	Props.tbox(self, Vector3(6.2, 0.020, 22.0), Vector3(13.6, 0.006, 15.8), C_GRASS.lerp(C_SAND, 0.22), "grass")
	Props.grass(self, Vector3(13.0, 0, -14.5), Vector2(4.6, 15.5), 36, rng)
	Props.grass(self, Vector3(13.0, 0, 13.5), Vector2(4.6, 15.5), 36, rng)
	for ez: float in [-4.4, 4.4]:
		Props.tbox(self, Vector3(0.28, 1.35, 0.28), Vector3(14.8, 0.675, ez), WOOD_DARK, "wood")
		_solid(Vector3(0.42, 1.35, 0.42), Vector3(14.8, 0.675, ez))
		# Anchor boulders & driftwood rails framing the pass mouth on the beach side too.
		Props.rock(self, Vector3(1.8, 1.0, 1.6), Vector3(14.3, 0.35, ez + signf(ez) * 1.45), C_ROCK.darkened(0.06), Vector3(0, 28, 0), "rock")
	# Weathered driftwood fence rails & salvaged pier timbers delimiting the east dune border.
	for fz: float in [-19.0, -14.5, -10.0, 9.5, 14.0, 18.5]:
		Props.tbox(self, Vector3(0.22, 1.2, 0.22), Vector3(13.2, 0.6, fz), WOOD_DARK, "wood")
		Props.tbox(self, Vector3(0.09, 0.14, 3.8), Vector3(13.2, 0.86, fz + 1.9), Color(0.52, 0.46, 0.38), "wood", Vector3(rng.randf_range(-4, 4), 0, 0))
		Props.tbox(self, Vector3(0.09, 0.14, 3.8), Vector3(13.2, 0.45, fz + 1.9), WOOD_DARK, "wood", Vector3(rng.randf_range(-3, 3), 0, 0))
	# Rusted coastal buoy hull & salvaged corrugated windbreak scrap tucked into the east bluffs.
	Props.tcyl(self, 0.42, 0.48, 1.6, Vector3(13.8, 0.45, -11.4), Props.RUST, "rust", Vector3(16, 25, -72), 8, true)
	Props.tbox(self, Vector3(0.32, 1.3, 2.8), Vector3(14.1, 0.65, 11.6), Color(0.27, 0.35, 0.44).lerp(Props.RUST, 0.35), "corrugated", Vector3(0, -14, 8), true)
	for bluff: Array in [
		[Vector3(14.8, 0.55, -7.8), Vector3(3.4, 1.9, 4.4)],
		[Vector3(15.2, 0.72, -14.2), Vector3(4.0, 2.4, 5.2)],
		[Vector3(14.8, 0.60, -20.2), Vector3(3.6, 2.1, 4.6)],
		[Vector3(14.8, 0.55, 8.2), Vector3(3.4, 1.9, 4.4)],
		[Vector3(15.2, 0.72, 14.8), Vector3(4.0, 2.4, 5.2)],
		[Vector3(14.6, 0.60, 20.6), Vector3(3.8, 2.1, 4.8)],
	]:
		# Half-sunk rock base + upper boulder so the bluffs sit planted in the grass with no floating undersides.
		Props.rock(self, Vector3(bluff[1].x * 1.15, bluff[1].y * 0.75, bluff[1].z * 1.15),
				bluff[0] + Vector3(0, -0.25, 0), C_ROCK.darkened(0.20),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-12, 12), rng.randf_range(-3, 3)), "rock")
		Props.rock(self, bluff[1], bluff[0] + Vector3(0, 0.35, 0), C_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-16, 16), rng.randf_range(-5, 5)), "rock")
	# Grassy coastal ridge & rock outcrops beyond the east boundary in the vista.
	Props.tbox(self, Vector3(34.0, 0.06, 140.0), Vector3(33.0, -0.02, 0.0), C_GRASS, "grass")
	for e_vista: Array in [
		[Vector3(24.5, 0.45, -14.0), Vector3(5.2, 2.4, 4.8)],
		[Vector3(27.0, 0.50, -3.5), Vector3(5.8, 2.6, 5.2)],
		[Vector3(25.5, 0.45, 9.0), Vector3(5.4, 2.4, 4.8)],
		[Vector3(36.0, 0.55, -22.0), Vector3(7.2, 3.0, 6.4)],
		[Vector3(38.0, 0.55, 18.0), Vector3(7.0, 2.8, 6.2)],
	]:
		Props.rock(self, e_vista[1], e_vista[0], C_ROCK.darkened(rng.randf_range(0.04, 0.18)),
				Vector3(rng.randf_range(-4, 4), rng.randf_range(-14, 14), rng.randf_range(-4, 4)), "rock")
	_solid(Vector3(2.8, 2.6, 20.5), Vector3(15.0, 1.3, -15.0))
	_solid(Vector3(2.8, 2.6, 20.5), Vector3(15.0, 1.3, 15.0))

	# --- North: Geldast Harbor Approach — Blocked by Royal Guards ---
	var bar_z := -23.4
	# Timber & corrugated-metal roadblock across the harbor approach.
	for bx: float in [-7.6, -4.4, -1.2, 2.0, 5.2, 8.4]:
		var h := 1.45 + fmod(absf(bx) * 0.37, 0.35)
		Props.tbox(self, Vector3(3.1, h, 0.36), Vector3(bx, h * 0.5, bar_z), Color(0.42, 0.43, 0.42).lerp(Props.RUST, 0.25), "corrugated", Vector3.ZERO, true)
		Props.tbox(self, Vector3(0.24, 1.8, 0.24), Vector3(bx - 1.45, 0.9, bar_z + 0.12), WOOD_DARK, "wood")
	# Guard checkpoint container & supply crates on the east side of the barricade.
	Props.tbox(self, Vector3(2.8, 2.5, 5.4), Vector3(11.4, 1.25, -24.2), Color(0.27, 0.35, 0.44), "corrugated", Vector3(0, 6, 0), true)
	Props.tbox(self, Vector3(0.9, 0.85, 0.9), Vector3(8.5, 0.425, -22.1), WOOD, "wood", Vector3(0, 12, 0), false, true)
	Props.tbox(self, Vector3(0.75, 0.72, 0.75), Vector3(7.4, 0.36, -22.2), WOOD_DARK, "wood", Vector3(0, -18, 0), false, true)
	Props.lantern(self, Vector3(-5.8, 0.0, -22.0), 2.3)
	Props.lantern(self, Vector3(6.0, 0.0, -22.0), 2.3)
	_solid(Vector3(24.0, 2.8, 1.4), Vector3(0.5, 1.4, bar_z))
	_solid(Vector3(3.2, 2.6, 5.8), Vector3(11.4, 1.3, -24.2))
	# Two Royal Guards blocking the beach road into Geldast Harbor (interactable even in dungeon rooms).
	var g_west := _beach_guard(Vector3(-2.6, 0.0, -21.7), 180.0, 96)
	var g_east := _beach_guard(Vector3(2.6, 0.0, -21.7), 180.0, 97)
	g_west.set_meta("on_talk", func(f: FieldScene):
		await f.say("Guard", "Beach ends here, keeper. Harbor's sealed from the coast side too, by Warden Osk's orders.", "soldier", g_west)
		if FieldState.flag("osk_slipped"):
			await f.say("Aurora", "They're watching the water as closely as the gates.", "aurora", null)
		else:
			await f.say("Wyr", "Must be serious if they're posting spears on the sand.", "wyr", f.leader.figure))
	g_east.set_meta("on_talk", func(f: FieldScene):
		await f.say("Guard", "Nothing coming up from the tide, nothing getting through to the docks. Move along, please.", "soldier2", g_east)
		await f.say("Guard", "If you want answers, ask Warden Osk at the town's west gate.", "soldier2", g_east))

	# --- Mid-Beach Landmarks: Beached Fishing Skiff & Washed-Up Ancient Conduit ---
	# 1. Beached wooden rowboat pulled up on the upper wet sand.
	var boat_at := Vector3(-4.6, 0.0, -7.8)
	var boat := Props.node(self, boat_at, -22.0)
	boat.name = "BeachedSkiff"
	Props.tbox(boat, Vector3(1.5, 0.24, 3.6), Vector3(0, 0.14, 0), WOOD_DARK, "wood", Vector3(0, 0, 8))
	Props.tbox(boat, Vector3(0.14, 0.56, 3.5), Vector3(-0.72, 0.42, 0), WOOD, "wood", Vector3(0, 0, -10))
	Props.tbox(boat, Vector3(0.14, 0.56, 3.5), Vector3(0.72, 0.42, 0), WOOD, "wood", Vector3(0, 0, 10))
	Props.tbox(boat, Vector3(1.38, 0.52, 0.16), Vector3(0, 0.40, 1.72), WOOD_DARK, "wood")
	Props.tbox(boat, Vector3(1.05, 0.50, 0.42), Vector3(0, 0.38, -1.78), WOOD_DARK, "wood")
	Props.tbox(boat, Vector3(1.32, 0.09, 0.34), Vector3(0, 0.44, -0.35), WOOD.lightened(0.08), "wood")
	Props.tbox(boat, Vector3(1.32, 0.09, 0.34), Vector3(0, 0.44, 0.65), WOOD.lightened(0.08), "wood")
	Props.tbox(boat, Vector3(0.08, 0.08, 2.3), Vector3(0.28, 0.54, 0.1), WOOD_DARK, "wood", Vector3(6, 18, 0))
	_solid(Vector3(1.9, 1.0, 3.9), boat_at + Vector3(0, 0.5, 0), -22.0)
	var boat_look := Props.node(self, boat_at + Vector3(1.6, 0.0, 0.2))
	_examine(boat_look, "Look", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Local fishing skiff. Pulled well above the tide line and left in a hurry.", "wyr"],
			["Aurora", "Salt crust on the oars... nobody's taken her out since the Harbor closed.", "aurora"],
		]))

	# 2. Half-buried Architects' marine relay buoy / salvage casing in the wet sand.
	var buoy_at := Vector3(-6.4, 0.0, 7.6)
	var buoy := Props.node(self, buoy_at, 28.0)
	buoy.name = "WashedUpSalvage"
	Props.tcyl(buoy, 0.65, 0.78, 2.1, Vector3(0, 0.55, 0), Props.RUST, "rust", Vector3(24, 0, -18), 8, true)
	Props.tbox(buoy, Vector3(0.95, 0.22, 0.95), Vector3(0.18, 1.15, -0.25), Props.STEEL_DARK, "metal", Vector3(24, 0, -18))
	Props.glow(buoy, Vector3(0.22, 0.22, 0.22), Vector3(0.28, 1.28, -0.35), Color(0.30, 0.82, 0.85))
	Props.rubble(self, buoy_at + Vector3(0.6, 0, 0.5), 1.6, 5, rng, [C_ROCK, Props.RUST_DARK])
	_solid(Vector3(1.7, 1.5, 1.7), buoy_at + Vector3(0, 0.75, 0))
	var buoy_look := Props.node(self, buoy_at + Vector3(1.5, 0.0, 0.0))
	_examine(buoy_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Aurora", "Marine-grade housing... one of ours. The salt's eaten right through the seals, yet the beacon cell still holds a trickle.", "aurora"],
			["Wyr", "Must've washed in from further out. No wonder the fishers keep seeing lights under the water.", "wyr"],
		]))

	# Bleached driftwood & dune rocks scattered across the open beach.
	Props.tbox(self, Vector3(2.8, 0.28, 0.34), Vector3(7.4, 0.14, -14.5), Color(0.54, 0.48, 0.40), "wood", Vector3(0, 22, 0))
	Props.tbox(self, Vector3(2.4, 0.26, 0.30), Vector3(8.2, 0.13, 5.2), Color(0.52, 0.46, 0.38), "wood", Vector3(0, -35, 0))
	Props.rubble(self, Vector3(8.5, 0, -5.8), 2.0, 5, rng, [C_ROCK])
	Props.rubble(self, Vector3(9.2, 0, 12.2), 2.2, 5, rng, [C_ROCK])

	# --- South Tidepool Channel & Jumping Sea-Stack -> Washed-Up Salvage Cove ---
	# Shallow tidepool channel spanning X = -10..+12, Z = 15.8..21.4 blocking direct walking south.
	Props.box(self, Vector3(23.5, 0.05, 5.8), Vector3(0.8, 0.015, 18.6), C_SEA_SHALLOW)
	Props.box(self, Vector3(22.5, 0.06, 4.6), Vector3(0.8, 0.019, 18.6), Color(0.18, 0.39, 0.47))
	# Rocky sea-stacks sealing the west & east flanks of the tidepool channel.
	for stack: Array in [
		[Vector3(-8.8, 1.1, 17.5), Vector3(3.4, 2.4, 3.2)],
		[Vector3(-9.6, 1.3, 21.4), Vector3(3.6, 2.8, 3.8)],
		[Vector3(-8.6, 1.0, 25.0), Vector3(3.4, 2.4, 3.4)],
		[Vector3(10.6, 1.1, 17.6), Vector3(3.4, 2.4, 3.2)],
		[Vector3(11.4, 1.3, 21.8), Vector3(3.8, 2.8, 4.0)],
		[Vector3(9.8, 1.1, 25.2), Vector3(3.6, 2.5, 3.4)],
		[Vector3(0.5, 1.5, 26.8), Vector3(14.5, 3.2, 3.2)],
	]:
		Props.rock(self, stack[1], stack[0], C_ROCK.darkened(rng.randf_range(0.02, 0.18)),
				Vector3(rng.randf_range(-6, 6), rng.randf() * 360.0, rng.randf_range(-6, 6)), "rock")
	# Flat, walkable sea-stack stepping rock in the middle of the tidepool (X=-2.4..+0.4, Z=17.2..20.0).
	var step_at := Vector3(-1.0, 0.0, 18.6)
	Props.tbox(self, Vector3(2.8, 0.26, 2.8), step_at + Vector3(0, 0.13, 0), C_ROCK.lightened(0.06), "rock")
	Props.rock(self, Vector3(3.2, 0.36, 3.2), step_at + Vector3(0, 0.06, 0), C_ROCK.darkened(0.14), Vector3(0, 14, 0), "rock")
	_solid(Vector3(2.8, 0.26, 2.8), step_at + Vector3(0, 0.13, 0))
	# Tidepool water barriers cleanly partitioned AROUND the stepping rock.
	_solid(Vector3(9.0, 2.0, 6.0), Vector3(-6.9, 1.0, 18.6))
	_solid(Vector3(12.2, 2.0, 6.0), Vector3(6.5, 1.0, 18.6))
	_solid(Vector3(2.8, 2.0, 1.5), Vector3(-1.0, 1.0, 16.45))
	_solid(Vector3(2.8, 2.0, 1.5), Vector3(-1.0, 1.0, 20.75))
	# Cove flank & southern rim colliders.
	_solid(Vector3(3.0, 2.4, 7.0), Vector3(-9.2, 1.2, 23.6))
	_solid(Vector3(3.0, 2.4, 7.0), Vector3(10.6, 1.2, 23.6))
	_solid(Vector3(20.0, 2.6, 2.0), Vector3(0.5, 1.3, 26.4))

	# Two-way ledge hops across the tidepool to the southern salvage cove.
	Ledge.make(self, Vector3(-1.0, 0.0, 15.2), Vector3(-1.0, 0.26, 17.65), true, 1.0, {"name": "BeachTideGap1"})
	Ledge.make(self, Vector3(-1.0, 0.26, 19.55), Vector3(-1.0, 0.0, 22.0), true, 1.0, {
		"name": "BeachTideGap2",
		"on_land": func(f: FieldScene, to_b: bool):
			if to_b and not FieldState.flag("fields_beach_cove_found"):
				FieldState.set_flag("fields_beach_cove_found")
				_ambient(f, [
					["Aurora", "Something washed into this little cove and caught behind the rocks.", "aurora"],
					["Wyr", "Let's see if the salt left anything worth keeping.", "wyr"],
				])
	})

	# Washed-up wreckage ribs & salvage chest (85 Marks + 1 Potion) in the south cove.
	for rib: float in [-4.8, -3.9, -3.0]:
		Props.tbox(self, Vector3(0.22, 1.45, 0.24), Vector3(rib, 0.65, 24.4), WOOD_DARK, "wood", Vector3(-18, 8, 12))
	Props.rubble(self, Vector3(3.6, 0, 24.0), 1.8, 5, rng, [C_ROCK, Props.RUST_DARK])
	_chest("fields_beach_cache", Vector3(1.8, 0.0, 24.1), 180.0, {"marks": 85})

	_beach_vistas(rng)


func _beach_guard(at: Vector3, yaw_deg: float, seed_id: int) -> Combatant:
	var g := Npc.make(self, Npc.soldier_look(seed_id, {"tool": "spear"}), at, deg_to_rad(yaw_deg))
	g.add_to_group("talkable")
	g.set_meta("examine", "Talk")
	var post := CSGCylinder3D.new()
	post.radius = 0.42
	post.height = 1.8
	post.position = Vector3(0, 0.9, 0)
	post.use_collision = true
	post.visible = false
	g.add_child(post)
	return g


## Distant non-colliding silhouettes outside Geldast Beach: Harbor docks & crane (North),
## sea-stacks (West & South), and grassy inland ridge (East).
func _beach_vistas(rng: RandomNumberGenerator) -> void:
	var v := Props.node(self)
	v.name = "BeachVistas"
	# --- North: Geldast Harbor pier pilings, dock warehouses, and crane in the coastal haze ---
	for k in 6:
		var pz := -32.0 - float(k) * 5.0
		Props.tbox(v, Vector3(10.0, 0.25, 4.6), Vector3(-6.0, 0.65, pz), WOOD_DARK, "wood")
		for px: float in [-10.5, -1.5]:
			Props.tcyl(v, 0.24, 0.26, 1.6, Vector3(px, 0.1, pz), WOOD_DARK, "wood", Vector3.ZERO, 6, true)
	# Harbor container warehouse & tall crane boom beyond the barricade.
	Props.tbox(v, Vector3(10.0, 4.8, 14.0), Vector3(12.0, 2.4, -44.0), Color(0.42, 0.30, 0.26), "corrugated")
	Props.tbox(v, Vector3(8.5, 3.8, 10.0), Vector3(2.0, 1.9, -54.0), Color(0.28, 0.35, 0.42), "corrugated")
	Props.tbox(v, Vector3(1.1, 14.0, 1.1), Vector3(-5.0, 7.0, -48.0), Props.RUST, "rust")
	Props.tbox(v, Vector3(14.0, 0.9, 0.9), Vector3(-9.0, 13.8, -48.0), Props.RUST.lightened(0.08), "rust", Vector3(0, 14, 0))
	# --- West & South: Offshore sea-stacks rising out of the water ---
	for sea_r: Array in [
		[Vector3(-34.0, 1.6, -18.0), Vector3(6.5, 4.8, 5.5)],
		[Vector3(-42.0, 2.1, 8.0), Vector3(8.0, 6.2, 6.8)],
		[Vector3(-28.0, 1.2, 28.0), Vector3(6.0, 3.6, 5.2)],
		[Vector3(14.0, 1.4, 38.0), Vector3(9.0, 3.8, 7.5)],
		[Vector3(34.0, 1.2, -16.0), Vector3(8.5, 3.0, 7.0)],
	]:
		Props.rock(v, sea_r[1], sea_r[0], C_ROCK.darkened(rng.randf_range(0.05, 0.22)),
				Vector3(rng.randf_range(-6, 6), rng.randf() * 360.0, rng.randf_range(-6, 6)), "rock")


func _beach_intro(f: FieldScene) -> void:
	# Wide shot looking west across the sand, broken fishing pier, and open ocean.
	f.camera.hold_shot(Vector3(10.5, 5.2, 5.5), Vector3(-11.0, 0.8, -1.4), 1.8)
	await f.say("Aurora", "The sea... it's louder than I expected. And colder.", "aurora", null)
	# Pan north along the coastline toward the Royal Guard barricade and distant Harbor crane.
	f.camera.hold_shot(Vector3(4.5, 5.8, -6.5), Vector3(-1.0, 1.8, -24.0), 2.4)
	await f.say("Wyr", "Geldast's harbor is just north up this strip. Looks like the Guard sealed it off from the beach too.", "wyr", f.leader.figure)
	# Pan south down the tide line toward the glowing washed-up marine relay buoy & tidepool cove.
	f.camera.hold_shot(Vector3(5.5, 4.6, 1.0), Vector3(-5.8, 0.9, 8.5), 2.2)
	await f.say("Aurora", "Something's washing in on the tide. Let's have a look along the shore before we head back.", "aurora", null)


# --- Room 1C: fields_hidden_cave -----------------------------------------------

const C_CAVE_ROCK := Color(0.27, 0.27, 0.29)
const C_CAVE_TEAL := Color(0.28, 0.92, 0.68)


func _build_hidden_cave() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4188
	_cave_switch_lamps.clear()
	_cave_door_lamps.clear()
	_cave_conduit_strips.clear()
	_cave_door = null
	_cave_door_solid = null
	_cave_door_look = null
	_cave_cage = null
	_cave_cage_lamp = null
	_cave_cage_wire = null

	# --- Underground Cavern Floor Texture & Ancient Architects' Flagstones ---
	Props.tbox(self, Vector3(29.6, 0.014, 43.6), Vector3(0, 0.003, 0), Color(0.23, 0.24, 0.26), "stone")
	# Central masonry runner leading from the cave mouth south toward the Vault Door.
	for i in 12:
		var tz := -18.5 + float(i) * 2.4
		Props.tbox(self, Vector3(3.4 + rng.randf_range(-0.2, 0.2), 0.016, 2.15),
				Vector3(rng.randf_range(-0.15, 0.15), 0.010 + float(i % 2) * 0.003, tz),
				C_CONCRETE.darkened(0.22 + rng.randf_range(0.0, 0.08)), "concrete", Vector3(0, rng.randf_range(-2, 2), 0))
	# Polished concrete vault floor past the puzzle door (Z = +10..+20).
	Props.tbox(self, Vector3(22.0, 0.018, 10.6), Vector3(0, 0.011, 15.2), C_CONCRETE.darkened(0.18), "concrete")

	# --- North Entrance Tunnel Timber Bracing (matching exterior cave mouth) ---
	Props.tbox(self, Vector3(0.30, 2.7, 0.34), Vector3(-1.75, 1.35, -20.6), WOOD_DARK, "wood")
	Props.tbox(self, Vector3(0.30, 2.7, 0.34), Vector3(1.75, 1.35, -20.6), WOOD_DARK, "wood")
	Props.tbox(self, Vector3(3.9, 0.30, 0.38), Vector3(0.0, 2.7, -20.6), WOOD_DARK, "wood")
	Props.lantern(self, Vector3(-2.3, 0.0, -19.2), 1.8)
	Props.lantern(self, Vector3(2.3, 0.0, -19.2), 1.8)
	Props.light(self, Vector3(0.0, 2.6, -18.5), Color(0.82, 0.90, 0.96), 0.85, 8.5)

	# --- Cavern Perimeter Rock Walls (West, East, North flanks, South back wall) ---
	for nx: float in [-12.2, -8.4, -4.6, 4.6, 8.4, 12.2]:
		Props.rock(self, Vector3(4.6, 4.2, 3.6), Vector3(nx, 1.8, -21.0), C_CAVE_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-16, 16), rng.randf_range(-5, 5)), "rock")
	_solid(Vector3(12.2, 3.6, 2.2), Vector3(-8.5, 1.8, -21.1))
	_solid(Vector3(12.2, 3.6, 2.2), Vector3(8.5, 1.8, -21.1))
	for wz in range(-18, 22, 4):
		var fz := float(wz)
		Props.rock(self, Vector3(3.6, 4.4, 4.8), Vector3(-14.2, 1.9, fz), C_CAVE_ROCK.darkened(rng.randf_range(0.0, 0.16)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
		Props.rock(self, Vector3(3.6, 4.4, 4.8), Vector3(14.2, 1.9, fz), C_CAVE_ROCK.darkened(rng.randf_range(0.0, 0.16)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
	_solid(Vector3(2.4, 3.6, 44.0), Vector3(-14.2, 1.8, 0.0))
	_solid(Vector3(2.4, 3.6, 44.0), Vector3(14.2, 1.8, 0.0))
	for sx: float in [-11.5, -7.2, -2.8, 1.6, 6.0, 10.6]:
		Props.rock(self, Vector3(5.0, 4.5, 3.6), Vector3(sx, 1.9, 21.2), C_CAVE_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-4, 4), rng.randf_range(-12, 12), rng.randf_range(-4, 4)), "rock")
	_solid(Vector3(30.0, 3.6, 2.2), Vector3(0.0, 1.8, 21.2))

	# --- Atmospheric Cavern Lighting & Stalagmite Clusters ---
	Props.light(self, Vector3(0.0, 3.8, -4.0), Color(0.55, 0.72, 0.85), 0.95, 16.0)
	Props.light(self, Vector3(-9.0, 2.8, -2.0), Color(0.32, 0.70, 0.82), 0.9, 12.0)
	Props.light(self, Vector3(10.0, 4.4, 1.0), Color(0.88, 0.68, 0.38), 0.95, 13.0)
	Props.light(self, Vector3(0.0, 3.0, 15.5), Color(0.95, 0.76, 0.44), 1.15, 13.0)
	for stal: Array in [
		[Vector3(-7.6, 0.9, -15.0), Vector3(1.6, 2.2, 1.5)],
		[Vector3(6.8, 1.0, -15.4), Vector3(1.8, 2.4, 1.6)],
	]:
		Props.rock(self, stal[1], stal[0], C_CAVE_ROCK.lightened(0.05), Vector3(0, rng.randf() * 360.0, 0), "rock")
		_solid(Vector3(stal[1].x * 0.75, 2.0, stal[1].z * 0.75), Vector3(stal[0].x, 1.0, stal[0].z))

	# =========================================================================
	# PUZZLE ROOM: Multi-Stage Jumping & Marble Bag Conduit Circuit
	# =========================================================================

	# --- STAGE 1: West Flooded Sump & 3-Pier Jumping Chain -> Marble Relay 0 ---
	# Dark subterranean water basin (X = -13.0..-4.8, Z = -7.6..+5.8).
	Props.box(self, Vector3(8.2, 0.05, 13.4), Vector3(-8.9, 0.015, -0.9), Color(0.07, 0.14, 0.18))
	Props.box(self, Vector3(7.4, 0.06, 12.6), Vector3(-8.9, 0.019, -0.9), Color(0.10, 0.19, 0.23))
	Props.tbox(self, Vector3(8.6, 0.32, 0.44), Vector3(-8.9, 0.16, -7.7), C_CONCRETE.darkened(0.16), "concrete")
	Props.tbox(self, Vector3(8.6, 0.32, 0.44), Vector3(-8.9, 0.16, 5.9), C_CONCRETE.darkened(0.16), "concrete")
	Props.tbox(self, Vector3(0.44, 0.32, 13.8), Vector3(-4.7, 0.16, -0.9), C_CONCRETE.darkened(0.16), "concrete")
	# Tall broken concrete baffle along the north-east sump edge shielding Relay 0 from the main floor.
	Props.tbox(self, Vector3(0.75, 2.6, 4.6), Vector3(-4.6, 1.3, -5.4), C_CONCRETE.darkened(0.14), "concrete", Vector3.ZERO, true)
	_solid(Vector3(0.85, 2.6, 4.7), Vector3(-4.6, 1.3, -5.4))

	# Three staggered, walkable concrete stepping piers inside the flooded sump:
	#   Pier 1: (-6.4, 0, -5.2) | Pier 2: (-10.0, 0, -1.8) | Pier 3: (-7.6, 0, +2.4)
	for pil: Vector3 in [Vector3(-6.4, 0.0, -5.2), Vector3(-10.0, 0.0, -1.8), Vector3(-7.6, 0.0, 2.4)]:
		Props.tbox(self, Vector3(2.6, 0.28, 2.6), pil + Vector3(0, 0.14, 0), C_CONCRETE.darkened(0.06), "concrete")
		Props.box(self, Vector3(0.06, 0.34, 0.06), pil + Vector3(1.1, 0.32, -1.1), C_RUST, Vector3(10, 0, -12))
		_solid(Vector3(2.6, 0.28, 2.6), pil + Vector3(0, 0.14, 0))

	# Exact Z-band water barriers partitioned cleanly AROUND all 3 piers (zero overlap).
	_solid(Vector3(8.2, 2.0, 1.1), Vector3(-8.9, 1.0, -7.05))      # Z: -7.6 .. -6.5
	_solid(Vector3(5.3, 2.0, 2.6), Vector3(-10.35, 1.0, -5.2))     # Z: -6.5 .. -3.9 (west of P1)
	_solid(Vector3(0.3, 2.0, 2.6), Vector3(-4.95, 1.0, -5.2))      # Z: -6.5 .. -3.9 (east of P1)
	_solid(Vector3(8.2, 2.0, 0.8), Vector3(-8.9, 1.0, -3.5))       # Z: -3.9 .. -3.1
	# Raised slightly above pier height (Y=0.55..2.15) so Wyr stays blocked on Pier 2
	# while marbles thrown west at Y=0.34 pass cleanly into the sump rail funnel.
	_solid(Vector3(1.7, 1.6, 2.6), Vector3(-12.15, 1.35, -1.8))    # Z: -3.1 .. -0.5 (west of P2)
	_solid(Vector3(3.9, 2.0, 2.6), Vector3(-6.75, 1.0, -1.8))      # Z: -3.1 .. -0.5 (east of P2)
	_solid(Vector3(8.2, 2.0, 1.6), Vector3(-8.9, 1.0, 0.3))        # Z: -0.5 .. +1.1
	_solid(Vector3(4.1, 2.0, 2.6), Vector3(-10.95, 1.0, 2.4))      # Z: +1.1 .. +3.7 (west of P3)
	_solid(Vector3(1.5, 2.0, 2.6), Vector3(-5.55, 1.0, 2.4))       # Z: +1.1 .. +3.7 (east of P3)
	_solid(Vector3(8.2, 2.0, 2.1), Vector3(-8.9, 1.0, 4.75))       # Z: +3.7 .. +5.8

	# Four two-way ledge hops linking North Rim <-> P1 <-> P2 <-> P3 <-> South Rim (opposite-edge endpoints).
	Ledge.make(self, Vector3(-6.4, 0.0, -8.4), Vector3(-6.4, 0.28, -6.0), true, 1.0, {"name": "CaveSumpHop1"})
	Ledge.make(self, Vector3(-7.2, 0.28, -4.4), Vector3(-9.2, 0.28, -2.6), true, 1.0, {"name": "CaveSumpHop2"})
	Ledge.make(self, Vector3(-9.6, 0.28, -0.9), Vector3(-8.2, 0.28, 1.6), true, 1.0, {"name": "CaveSumpHop3"})
	Ledge.make(self, Vector3(-7.6, 0.28, 3.2), Vector3(-7.6, 0.0, 6.5), true, 1.0, {"name": "CaveSumpHop4"})

	# Relay 0: Perched on an isolated mossy rock pillar in the far west corner (-12.0, 1.2, -5.8).
	# Hop to Pier 2 and aim a marble WEST into the sump rail funnel; the inclined steel railing
	# carries the marble up the slope straight onto Relay 0!
	Props.rock(self, Vector3(2.2, 1.6, 2.2), Vector3(-12.0, 0.6, -5.8), C_CAVE_ROCK, Vector3(0, 22, 0), "rock")
	_build_cave_switch(0, Vector3(-12.0, 1.2, -5.8), [
		[Vector3(-12.0, 0.024, 0.6), Vector3(0.24, 0.03, 12.6)],
		[Vector3(-6.6, 0.024, 6.8), Vector3(11.0, 0.03, 0.24)],
		[Vector3(-1.1, 0.024, 8.0), Vector3(0.24, 0.03, 2.6)],
	], false, 9.5, func(f: FieldScene) -> bool:
		return f != null and f.leader != null and f.leader.global_position.x <= -5.2)
	_build_marble_rail("CaveRail_0", [
		Vector3(-12.3, 0.20, -1.8),
		Vector3(-12.1, 0.72, -3.8),
		Vector3(-12.0, 1.24, -5.6),
	], func() -> void: _activate_cave_switch(0), 6.5, Vector3(-1, 0, 0))

	# --- STAGE 2: Central Shrouded Conduit Pillar -> High-Angle Marble Shot (Relay 1) ---
	# Tall concrete tower in mid-chamber (0.0, 0, -2.5) with a 3-sided shroud blocking North/West/South.
	# Its ONLY open slot faces EAST (+X) at Y = 2.4 — shoot a marble straight across from the East Catwalk!
	var tower_at := Vector3(0.0, 0.0, -2.5)
	Props.tbox(self, Vector3(2.6, 2.4, 2.6), tower_at + Vector3(0, 1.2, 0), C_CONCRETE.darkened(0.14), "concrete", Vector3.ZERO, true)
	# 3-sided upper shroud (West backplate, North & South side cheeks, and cap roof; East face wide open).
	Props.tbox(self, Vector3(0.36, 1.55, 2.4), tower_at + Vector3(-1.12, 3.15, 0), C_CONCRETE.darkened(0.18), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(2.4, 1.55, 0.36), tower_at + Vector3(0, 3.15, -1.08), C_CONCRETE.darkened(0.18), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(2.4, 1.55, 0.36), tower_at + Vector3(0, 3.15, 1.08), C_CONCRETE.darkened(0.18), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(2.7, 0.36, 2.7), tower_at + Vector3(0, 4.02, 0), Props.STEEL_DARK, "metal")
	_solid(Vector3(2.7, 4.1, 2.7), tower_at + Vector3(0, 2.05, 0))
	_build_cave_switch(1, tower_at + Vector3(0.35, 2.4, 0.0), [
		[Vector3(0.0, 0.024, 3.4), Vector3(0.24, 0.03, 11.4)],
	], false, 11.0, func(f: FieldScene) -> bool:
		return f != null and f.leader != null and f.leader.global_position.y >= 1.6)
	# Elevated catch-funnel & rising sky-rail: climb the East Ladder to the North Catwalk (Y=2.4)
	# and toss a marble west so it arcs down into the Y=1.55 funnel and rides up into the tower!
	_build_marble_rail("CaveRail_1", [
		Vector3(4.4, 1.55, -2.5),
		Vector3(2.4, 2.00, -2.5),
		Vector3(0.45, 2.40, -2.5),
	], func() -> void: _activate_cave_switch(1), 7.0, Vector3(-1, 0, 0))

	# --- STAGE 3: Elevated East Catwalk (Y = 2.4) — Ladder, High Ledge Hops & Caged Relay 2 ---
	# North Catwalk Deck (X = +7.5..+12.7, Z = -6.8..-0.8, Y = 2.4).
	_platform(Vector3(10.1, 2.4, -3.8), Vector3(5.2, 2.4, 6.0), C_CONCRETE.darkened(0.10), "gantry")
	# Rusted steel ladder up the west face of the North Catwalk (faces -X into central hall -> yaw = -90).
	Ladder.make(self, Vector3(7.5, 0.0, -4.6), 2.4, -90.0, "steel", {"name": "CaveCatwalkLadder"})
	# Bonus high rock shelf north of the catwalk (Y = 2.4) reached via a two-way ledge hop!
	_platform(Vector3(10.6, 2.4, -10.8), Vector3(4.0, 2.4, 3.4), C_CAVE_ROCK, "crag")
	Ledge.make(self, Vector3(10.4, 2.4, -6.4), Vector3(10.4, 2.4, -9.4), true, 1.0, {"name": "CaveStashLedge"})
	_chest("fields_hidden_cave_side", Vector3(11.4, 2.4, -11.2), -90.0, {"marks": 60})

	# South Catwalk Deck (X = +7.5..+12.7, Z = +1.8..+6.8, Y = 2.4) across a 2.6m jump gap!
	_platform(Vector3(10.1, 2.4, 4.3), Vector3(5.2, 2.4, 5.0), C_CONCRETE.darkened(0.12), "gantry")
	Ledge.make(self, Vector3(9.8, 2.4, -1.2), Vector3(9.8, 2.4, 2.2), true, 1.0, {"name": "CaveCatwalkGap"})
	# One-way drop-down shortcut from the south-west edge of the South Catwalk back to the vault apron.
	Ledge.make(self, Vector3(8.0, 2.4, 6.2), Vector3(6.0, 0.0, 7.6), false, 0.7, {"name": "CaveCatwalkDrop"})

	# Isolated Rock Spire (3.8, 2.4, 4.6) holding the Shutter Release Latch for Relay 2's cage.
	# Overhead steel conduit wire visually connects the spire latch straight to the caged relay!
	_platform(Vector3(3.8, 2.4, 4.6), Vector3(2.0, 2.4, 2.0), C_CAVE_ROCK, "crag")
	var cage_open := FieldState.flag("fields_cave_cage_open") or FieldState.flag("fields_cave_puzzle_solved")
	_cave_cage_wire = Props.glow(self, Vector3(6.4, 0.08, 0.08), Vector3(7.1, 2.52, 4.6), C_CAVE_TEAL if cage_open else C_AMBER)
	var latch_node := Props.node(self, Vector3(3.8, 2.4, 4.6))
	latch_node.name = "CaveCageLatch"
	Props.tbox(latch_node, Vector3(0.72, 0.22, 0.72), Vector3(0, 0.11, 0), Props.STEEL_DARK, "metal")
	_cave_cage_lamp = Props.glow(latch_node, Vector3(0.34, 0.22, 0.34), Vector3(0, 0.28, 0), C_CAVE_TEAL if cage_open else C_AMBER)
	latch_node.add_to_group("marble_plate")
	latch_node.add_to_group("marble_target")
	latch_node.set_meta("radius", 0.75)
	latch_node.set_meta("reach", 9.5)
	latch_node.set_meta("on_marble", func() -> bool:
		if _field and _field.leader and _field.leader.global_position.y < 1.6:
			return false
		return _trip_cave_cage())
	# Elevated L-shaped catch-rail: toss west from the South Catwalk (Y=2.4) so the marble arcs
	# into the Y=1.90 funnel and rides around the bend up onto the Rock Spire's Cage Release Latch.
	_build_marble_rail("CaveRail_2", [
		Vector3(5.1, 1.90, 3.0),
		Vector3(3.8, 2.15, 3.0),
		Vector3(3.8, 2.40, 4.5),
	], func() -> void: _trip_cave_cage(), 7.0, Vector3(-1, 0, 0))

	# Relay 2 on the South Catwalk (10.6, 2.4, 4.6): encased in a rusted steel cage until the spire latch trips!
	_build_cave_switch(2, Vector3(10.6, 2.4, 4.6), [
		[Vector3(10.6, 0.024, 7.6), Vector3(0.24, 0.03, 1.4)],
		[Vector3(5.9, 0.024, 8.0), Vector3(9.6, 0.03, 0.24)],
		[Vector3(1.1, 0.024, 8.6), Vector3(0.24, 0.03, 1.4)],
	], true, 9.0, func(_f: FieldScene) -> bool:
		if not FieldState.flag("fields_cave_cage_open"):
			if _field:
				_ambient(_field, [
					["Aurora", "That rusted cage is blocking the relay. Follow the overhead wire to the release latch on that rock spire.", "aurora"],
				])
			return false
		return true)
	if not cage_open:
		_cave_cage = Props.node(self, Vector3(10.6, 2.4, 4.6))
		_cave_cage.name = "CaveRelayCage"
		for cx: float in [-0.62, 0.62]:
			for cz: float in [-0.62, 0.62]:
				Props.box(_cave_cage, Vector3(0.08, 1.35, 0.08), Vector3(cx, 0.675, cz), C_RUST)
		for bar: float in [-0.32, 0.0, 0.32]:
			Props.box(_cave_cage, Vector3(0.05, 1.3, 0.05), Vector3(bar, 0.65, -0.62), C_RUST)
			Props.box(_cave_cage, Vector3(0.05, 1.3, 0.05), Vector3(bar, 0.65, 0.62), C_RUST)
			Props.box(_cave_cage, Vector3(0.05, 1.3, 0.05), Vector3(-0.62, 0.65, bar), C_RUST)
		Props.box(_cave_cage, Vector3(1.36, 0.09, 1.36), Vector3(0, 1.36, 0), Props.RUST_DARK)

	# --- Partition Wall & Puzzle-Locked Vault Door (Z = +9.2) ---
	Props.tbox(self, Vector3(12.2, 3.6, 1.4), Vector3(-7.9, 1.8, 9.2), C_CONCRETE.darkened(0.18), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(12.2, 3.6, 1.4), Vector3(7.9, 1.8, 9.2), C_CONCRETE.darkened(0.18), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(4.2, 0.85, 1.6), Vector3(0.0, 3.25, 9.2), Props.STEEL_DARK, "metal")
	_solid(Vector3(12.6, 3.6, 1.6), Vector3(-8.0, 1.8, 9.2))
	_solid(Vector3(12.6, 3.6, 1.6), Vector3(8.0, 1.8, 9.2))
	for li in 3:
		var lx := -1.1 + float(li) * 1.1
		var is_on := FieldState.flag("fields_cave_sw_%d" % li) or FieldState.flag("fields_cave_puzzle_solved")
		Props.box(self, Vector3(0.42, 0.42, 0.16), Vector3(lx, 3.22, 8.42), Props.STEEL_DARK)
		var lamp := Props.glow(self, Vector3(0.26, 0.26, 0.18), Vector3(lx, 3.22, 8.38), C_CAVE_TEAL if is_on else C_AMBER)
		_cave_door_lamps.append(lamp)

	if not FieldState.flag("fields_cave_puzzle_solved"):
		_cave_door = Props.node(self, Vector3(0.0, 0.0, 9.2))
		_cave_door.name = "CaveVaultDoor"
		Props.tbox(_cave_door, Vector3(3.4, 2.85, 0.55), Vector3(0, 1.425, 0), Props.STEEL_DARK, "metal")
		Props.tbox(_cave_door, Vector3(2.9, 2.4, 0.62), Vector3(0, 1.425, 0), Color(0.26, 0.29, 0.33), "corrugated")
		Props.box(_cave_door, Vector3(0.18, 2.5, 0.66), Vector3(0, 1.425, 0), Props.RUST_DARK)
		Props.glow(_cave_door, Vector3(0.45, 0.16, 0.68), Vector3(0, 1.45, 0), C_AMBER)
		_cave_door_solid = _solid(Vector3(3.6, 3.0, 1.2), Vector3(0.0, 1.5, 9.2))
		_cave_door_look = Props.node(self, Vector3(0.0, 0.0, 8.0))
		_examine(_cave_door_look, "Inspect", func(f: FieldScene):
			var lit := 0
			for idx in 3:
				if FieldState.flag("fields_cave_sw_%d" % idx):
					lit += 1
			var left := 3 - lit
			var hint := "Three high relays feed this lock: one across the flooded sump, one inside the central shroud, and one on the east catwalk." if lit == 0 \
					else ("Still %d relay%s left to wake up in this chamber." % [left, "" if left == 1 else "s"])
			_ambient(f, [
				["Wyr", "Solid Architects' alloy. Won't budge.", "wyr"],
				["Aurora", hint, "aurora"],
			]))

	# =========================================================================
	# TREASURE VAULT (Z = +10.2..+20.0)
	# =========================================================================
	Props.tbox(self, Vector3(4.8, 0.24, 3.8), Vector3(0.0, 0.12, 16.6), C_CONCRETE.darkened(0.06), "concrete")
	Props.tbox(self, Vector3(5.4, 0.12, 4.4), Vector3(0.0, 0.06, 16.6), C_CONCRETE.darkened(0.18), "concrete")
	Props.lantern(self, Vector3(-2.6, 0.0, 14.8), 1.9)
	Props.lantern(self, Vector3(2.6, 0.0, 14.8), 1.9)
	_chest("fields_hidden_cave_chest", Vector3(0.0, 0.24, 16.6), 180.0, {"marks": 200, "pouch": {"Potion": 1}})

	Props.tbox(self, Vector3(1.1, 1.0, 1.1), Vector3(-7.4, 0.5, 16.8), WOOD_DARK, "wood", Vector3(0, 14, 0), false, true)
	Props.tbox(self, Vector3(0.9, 0.85, 0.9), Vector3(-6.2, 0.425, 17.5), WOOD, "wood", Vector3(0, -18, 0), false, true)
	Props.tbox(self, Vector3(1.1, 1.0, 1.1), Vector3(7.4, 0.5, 16.5), WOOD_DARK, "wood", Vector3(0, -12, 0), false, true)
	Props.tcyl(self, 0.38, 0.38, 1.1, Vector3(6.2, 0.55, 17.4), Props.RUST, "rust", Vector3.ZERO, 8, true)
	_solid(Vector3(2.4, 1.2, 2.0), Vector3(-6.8, 0.6, 17.2))
	_solid(Vector3(2.4, 1.2, 2.0), Vector3(6.8, 0.6, 17.0))

	var relic_at := Vector3(-4.2, 0.0, 13.4)
	var relic := Props.node(self, relic_at, 32.0)
	Props.tbox(relic, Vector3(0.85, 1.35, 0.65), Vector3(0, 0.675, 0), Props.STEEL_DARK, "metal")
	Props.glow(relic, Vector3(0.55, 0.36, 0.08), Vector3(0, 1.05, 0.32), C_CAVE_TEAL)
	_solid(Vector3(1.0, 1.4, 0.8), relic_at + Vector3(0, 0.7, 0), 32.0)
	var relic_look := Props.node(self, relic_at + Vector3(0.9, 0.0, 0.7))
	_examine(relic_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Aurora", "An emergency supply cache for maintenance crews along the southern line. Half the log is corrupted, but the stores held.", "aurora"],
			["Wyr", "Good thing nobody from Geldast ever jumped that drain.", "wyr"],
		]))


## Builds a visible 3D twin-rail marble track with an aim-snapping intake funnel at
## `waypoints[0]` (group "marble_groove" + "marble_target"). Marbles entering the funnel
## visibly roll along the 3D rail segments (including upward slopes & elevated bridges)
## and invoke `on_arrive` at the final waypoint.
func _build_marble_rail(rail_name: String, waypoints: Array, on_arrive: Callable,
		speed := 6.5, mouth_dir := Vector3.ZERO) -> void:
	if waypoints.size() < 2:
		return
	var root := Props.node(self)
	root.name = rail_name
	var start: Vector3 = waypoints[0]
	# Slender support column beneath elevated funnels (stops cleanly below rail height).
	if start.y > 0.35:
		Props.tcyl(root, 0.16, 0.22, start.y - 0.04, Vector3(start.x, (start.y - 0.04) * 0.5, start.z),
				Props.STEEL_DARK, "metal", Vector3.ZERO, 6, true)
	# Intake funnel rim + dark catcher cup + glowing amber ring so it reads clearly as an aim target.
	Props.cyl(root, 0.44, 0.30, 0.10, start + Vector3(0, 0.02, 0), Props.STEEL_DARK, Vector3.ZERO, 8)
	Props.cyl(root, 0.32, 0.22, 0.11, start + Vector3(0, 0.03, 0), Color(0.06, 0.07, 0.09), Vector3.ZERO, 8)
	Props.glow(root, Vector3(0.56, 0.04, 0.56), start + Vector3(0, 0.07, 0), C_AMBER)
	var funnel := Props.node(root, start)
	funnel.name = rail_name + "_Funnel"
	funnel.add_to_group("marble_groove")
	funnel.add_to_group("marble_target")
	funnel.set_meta("radius", 0.62)
	funnel.set_meta("reach", 11.5)
	funnel.set_meta("max_dy", 1.10)
	if mouth_dir.length() > 0.01:
		funnel.set_meta("dir", mouth_dir.normalized())
	funnel.set_meta("on_marble_node", func(m: Node3D) -> bool:
		_sound(MineDecor.tone(420.0, 0.07), -18.0)
		var tw := m.create_tween()
		var prev := m.global_position
		for wp in waypoints:
			var to_pt := to_global(Vector3(wp) + Vector3(0, 0.07, 0))
			var seg_t := maxf(prev.distance_to(to_pt) / speed, 0.08)
			tw.tween_property(m, "global_position", to_pt, seg_t)
			prev = to_pt
		tw.tween_callback(func():
			if on_arrive.is_valid():
				on_arrive.call()
			if is_instance_valid(m):
				m.queue_free())
		return true)
	# Build 3D twin-rail trough segments + stanchions between consecutive waypoints.
	for i in waypoints.size() - 1:
		var a: Vector3 = waypoints[i]
		var b: Vector3 = waypoints[i + 1]
		var delta_v := b - a
		var seg_len := delta_v.length()
		if seg_len < 0.05:
			continue
		var seg := Node3D.new()
		root.add_child(seg)
		seg.position = (a + b) * 0.5
		seg.look_at(to_global(b), Vector3.UP)
		# Dark rail bed + two raised steel guide rails on left/right edges.
		Props.box(seg, Vector3(0.28, 0.04, seg_len + 0.12), Vector3(0, 0.0, 0), Color(0.14, 0.16, 0.19))
		Props.box(seg, Vector3(0.055, 0.11, seg_len + 0.14), Vector3(-0.15, 0.05, 0), Props.STEEL)
		Props.box(seg, Vector3(0.055, 0.11, seg_len + 0.14), Vector3(0.15, 0.05, 0), Props.STEEL)
		# Mid-span support stanchion for elevated or sloped segments.
		if seg.position.y > 0.35:
			Props.tcyl(root, 0.10, 0.14, seg.position.y - 0.02,
					Vector3(seg.position.x, (seg.position.y - 0.02) * 0.5, seg.position.z),
					Props.RUST_DARK, "rust", Vector3.ZERO, 6, true)


func _build_cave_switch(idx: int, at: Vector3, conduit_segs: Array,
		allow_press := false, reach := 10.0, guard: Callable = Callable()) -> void:
	var lit := FieldState.flag("fields_cave_sw_%d" % idx) or FieldState.flag("fields_cave_puzzle_solved")
	var sw := Props.node(self, at)
	sw.name = "CaveSwitch_%d" % idx
	Props.tbox(sw, Vector3(0.86, 0.72, 0.86), Vector3(0, 0.36, 0), Props.STEEL_DARK, "metal")
	Props.tbox(sw, Vector3(0.68, 0.14, 0.68), Vector3(0, 0.78, 0), C_CONCRETE.darkened(0.1), "concrete")
	var lamp := Props.glow(sw, Vector3(0.36, 0.26, 0.36), Vector3(0, 0.96, 0), C_CAVE_TEAL if lit else C_AMBER)
	_cave_switch_lamps.append(lamp)
	_solid(Vector3(0.9, 1.0, 0.9), at + Vector3(0, 0.5, 0))
	sw.add_to_group("marble_plate")
	sw.add_to_group("marble_target")
	sw.set_meta("radius", 0.75)
	sw.set_meta("reach", reach)
	sw.set_meta("on_marble", func() -> bool:
		if guard.is_valid() and not bool(guard.call(_field)):
			return false
		return _activate_cave_switch(idx))
	if allow_press:
		var use_node := Props.node(sw, Vector3(-0.82, 0.0, 0.0))
		_examine(use_node, "Press", func(f: FieldScene):
			if guard.is_valid() and not bool(guard.call(f)):
				return
			_activate_cave_switch(idx))
	var strips: Array = []
	for seg: Array in conduit_segs:
		var strip := Props.glow(self, seg[1], seg[0], C_CAVE_TEAL if lit else Color(0.38, 0.28, 0.14))
		strips.append(strip)
	_cave_conduit_strips.append(strips)


func _trip_cave_cage() -> bool:
	if FieldState.flag("fields_cave_cage_open") or FieldState.flag("fields_cave_puzzle_solved"):
		return false
	FieldState.set_flag("fields_cave_cage_open")
	if _cave_cage_lamp and is_instance_valid(_cave_cage_lamp):
		var lmat := _cave_cage_lamp.material_override as StandardMaterial3D
		if lmat:
			lmat.albedo_color = C_CAVE_TEAL
			lmat.emission = C_CAVE_TEAL
	if _cave_cage_wire and is_instance_valid(_cave_cage_wire):
		var wmat := _cave_cage_wire.material_override as StandardMaterial3D
		if wmat:
			wmat.albedo_color = C_CAVE_TEAL
			wmat.emission = C_CAVE_TEAL
	if _cave_cage and is_instance_valid(_cave_cage):
		_cave_cage.queue_free()
		_cave_cage = null
	_sound(MineDecor.tone(640.0, 0.16), -11.0)
	if _field:
		_ambient(_field, [
			["Aurora", "Nice shot! That dropped the cage around the catwalk relay.", "aurora"],
		])
	return true


func _activate_cave_switch(idx: int) -> bool:
	var flag_name := "fields_cave_sw_%d" % idx
	if FieldState.flag(flag_name) or FieldState.flag("fields_cave_puzzle_solved"):
		return false
	FieldState.set_flag(flag_name)
	if idx < _cave_switch_lamps.size() and is_instance_valid(_cave_switch_lamps[idx]):
		var mat := _cave_switch_lamps[idx].material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = C_CAVE_TEAL
			mat.emission = C_CAVE_TEAL
	if idx < _cave_door_lamps.size() and is_instance_valid(_cave_door_lamps[idx]):
		var dmat := _cave_door_lamps[idx].material_override as StandardMaterial3D
		if dmat:
			dmat.albedo_color = C_CAVE_TEAL
			dmat.emission = C_CAVE_TEAL
	if idx < _cave_conduit_strips.size():
		for st in _cave_conduit_strips[idx]:
			if is_instance_valid(st):
				var smat := (st as MeshInstance3D).material_override as StandardMaterial3D
				if smat:
					smat.albedo_color = C_CAVE_TEAL
					smat.emission = C_CAVE_TEAL
	var lit := 0
	for i in 3:
		if FieldState.flag("fields_cave_sw_%d" % i):
			lit += 1
	if lit >= 3:
		FieldState.set_flag("fields_cave_puzzle_solved")
		_sound(MineDecor.tone(780.0, 0.24), -10.0)
		if _cave_door and is_instance_valid(_cave_door):
			_cave_door.queue_free()
			_cave_door = null
		if _cave_door_solid and is_instance_valid(_cave_door_solid):
			_cave_door_solid.queue_free()
			_cave_door_solid = null
		if _cave_door_look and is_instance_valid(_cave_door_look):
			_cave_door_look.queue_free()
			_cave_door_look = null
		if _field:
			_ambient(_field, [
				["Aurora", "That's the third relay! Hear that? The vault seal just dropped.", "aurora"],
				["Wyr", "Let's see what they locked away down here.", "wyr"],
			])
	else:
		_sound(MineDecor.tone(520.0 + float(lit) * 90.0, 0.14), -12.0)
		if _field:
			var rem := 3 - lit
			_ambient(_field, [
				["Aurora", "Relay lit. %d more to open the vault door." % rem, "aurora"],
			])
	return true


func _hidden_cave_intro(f: FieldScene) -> void:
	# Opening shot on Wyr stepping out of the narrow cave mouth into the subterranean cavern.
	f.camera.hold_shot(Vector3(3.6, 2.8, -14.8), Vector3(0.0, 1.1, -18.2), 1.2)
	await f.say("Wyr", "Tight squeeze... and colder down here than I thought.", "wyr", f.leader.figure)
	# Sweep across the west flooded stepping piers and the central shrouded relay tower.
	f.camera.hold_shot(Vector3(6.8, 6.4, -12.5), Vector3(-6.2, 1.2, -2.5), 2.4)
	await f.say("Aurora", "This is no natural cave. Look at the catwalk and piers. Someone built a relay chamber into the rock.", "aurora", null)
	# Pan across the elevated east catwalk, rock spire latch, and the sealed vault door at the south end.
	f.camera.hold_shot(Vector3(-4.5, 5.2, -1.5), Vector3(5.5, 2.2, 6.2), 2.4)
	await f.say("Aurora", "Three relays feed that vault door, all out of reach. Those elevated rails run straight to the locks if you roll a marble down them.", "aurora", null)
	await f.say("Wyr", "Good thing I kept my aim sharp. Let's have a look around.", "wyr", f.leader.figure)


# --- Room 2: fields_relay ------------------------------------------------------

func _build_relay() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4202

	# --- Cracked Asphalt Highway: straight West (from Causeway) <-> East (to Hallingbough Field) ---
	var ew_road := Props.node(self, Vector3(0, 0, 0), 90.0)
	Props.road(ew_road, Vector3(0, 0.005, 54.0), 100.0, 5.6, rng, 0.15, true)
	# Broad cracked concrete service pad in the middle of the relay basin.
	Props.tbox(self, Vector3(7.2, 0.018, 7.2), Vector3(0.0, 0.015, 0.0), Props.ASPHALT.lightened(0.05), "concrete")

	# Grass tufts across the basin & outer verges (avoiding the roads).
	Props.grass(self, Vector3(-14.0, 0, 10.5), Vector2(14.0, 14.0), 45, rng)
	Props.grass(self, Vector3(13.5, 0, -7.5), Vector2(14.0, 14.0), 42, rng)
	Props.grass(self, Vector3(13.5, 0, 11.0), Vector2(14.0, 14.0), 38, rng)
	Props.grass(self, Vector3(-13.5, 0, -6.5), Vector2(12.0, 8.0), 26, rng)

	# --- Three Half-Buried Architects' Relay Pylons & Ground Conduit Trenches ---
	var pylon_pos := [Vector3(-2.5, 0, -8.0), Vector3(5.2, 0, -4.5), Vector3(2.4, 0, 6.8)]
	for i in pylon_pos.size():
		var p: Vector3 = pylon_pos[i]
		var tilt := Vector3(12, 18 * i, -8) if i != 1 else Vector3(4, 0, 0)
		# Cracked concrete foundation collar seated into the turf around each pylon base.
		Props.tbox(self, Vector3(2.4, 0.24, 2.4), p + Vector3(0, 0.10, 0), C_CONCRETE.darkened(0.18), "concrete", Vector3(0, 12 * i, 0))
		var pyl := Props.node(self, p)
		pyl.rotation_degrees = tilt
		Props.tbox(pyl, Vector3(1.35, 3.6, 1.35), Vector3(0, 1.6, 0), C_CONCRETE, "concrete", Vector3.ZERO, true)
		Props.tbox(pyl, Vector3(1.58, 0.30, 1.58), Vector3(0, 2.85, 0), C_RUST, "rust")
		Props.tbox(pyl, Vector3(1.52, 0.16, 1.52), Vector3(0, 0.85, 0), Props.STEEL_DARK, "metal")
		Props.box(pyl, Vector3(0.08, 0.65, 0.08), Vector3(0.32, 3.45, -0.22), C_RUST, Vector3(8, 0, -10))
		Props.box(pyl, Vector3(0.07, 0.48, 0.07), Vector3(-0.30, 3.35, 0.26), C_RUST, Vector3(-12, 0, 8))
		if i == 1:
			Props.box(pyl, Vector3(0.16, 1.62, 0.46), Vector3(-0.70, 1.55, 0), Props.STEEL_DARK)
			Props.glow(pyl, Vector3(0.20, 1.44, 0.28), Vector3(-0.74, 1.55, 0), C_AMBER)
		_solid(Vector3(1.6, 3.2, 1.6), p + Vector3(0, 1.6, 0))
		Props.rubble(self, p + Vector3(0.8, 0, 0.6), 1.6, 4, rng, [C_ROCK, C_CONCRETE])
	# Recessed steel conduit strips in the grass linking the active pylon to the other two.
	Props.tbox(self, Vector3(0.32, 0.03, 7.6), Vector3(1.4, 0.014, -6.2), Props.STEEL_DARK, "metal", Vector3(0, 65, 0))
	Props.tbox(self, Vector3(0.32, 0.03, 11.4), Vector3(3.8, 0.014, 1.1), Props.STEEL_DARK, "metal", Vector3(0, -14, 0))
	# Pulsing amber conduit light, spatial hum, and ambient inspection on the active pylon.
	_pulse_light = Props.light(self, Vector3(4.1, 1.7, -4.5), C_AMBER, 0.85, 7.0)
	var pylon_hum := AudioStreamPlayer3D.new()
	pylon_hum.stream = MineDecor.hum_loop()
	pylon_hum.unit_size = 2.0
	pylon_hum.max_distance = 18.0
	pylon_hum.position = Vector3(5.2, 1.6, -4.5)
	add_child(pylon_hum)
	pylon_hum.play()
	var pylon_look := Props.node(self, Vector3(3.6, 0.0, -4.5))
	_examine(pylon_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Warm to the touch, even out in the wind. Still trying to send a signal?", "wyr"],
			["Aurora", "Weak carrier wave, aimed straight east past the ridge. Whatever it's pinging hasn't answered in a long time.", "aurora"],
		]))

	# --- North Elevated Relay Catwalk (Y = 2.6) — Clear of the West Entrance Highway ---
	# West Catwalk Deck (X = -14.5..-6.5, Z = -15.1..-9.9, Y = 2.6).
	_platform(Vector3(-10.5, 2.6, -12.5), Vector3(8.0, 2.6, 5.2), C_CONCRETE.darkened(0.08), "vehicles")
	for rx in [-14.1, -11.7, -9.3, -6.9]:
		Props.box(self, Vector3(0.08, 0.95, 0.08), Vector3(rx, 3.075, -14.95), C_RUST)
	Props.box(self, Vector3(7.4, 0.08, 0.08), Vector3(-10.5, 3.52, -14.95), C_RUST)
	Props.box(self, Vector3(7.4, 0.06, 0.06), Vector3(-10.5, 3.12, -14.95), C_RUST.darkened(0.15))
	# Rusted steel ladder up the south face of the West Catwalk (faces +Z into the road -> yaw = 0.0).
	Ladder.make(self, Vector3(-10.5, 0.0, -9.86), 2.6, 0.0, "steel", {
		"name": "RelayCatwalkLadder",
		"on_finish": func(f: FieldScene, going_up: bool):
			if going_up and not FieldState.flag("fields_relay_keeper"):
				await _play_keeper_beat(f)
	})

	# East Catwalk Alcove across a 3.0m jump gap (X = -3.5..+4.5, Z = -15.1..-9.9, Y = 2.6).
	_platform(Vector3(0.5, 2.6, -12.5), Vector3(8.0, 2.6, 5.2), C_CONCRETE.darkened(0.12), "container")
	for rx in [-3.1, -0.7, 1.7, 4.1]:
		Props.box(self, Vector3(0.08, 0.95, 0.08), Vector3(rx, 3.075, -14.95), C_RUST)
	Props.box(self, Vector3(7.4, 0.08, 0.08), Vector3(0.5, 3.52, -14.95), C_RUST)
	Ledge.make(self, Vector3(-7.1, 2.6, -12.5), Vector3(-2.9, 2.6, -12.5), true, 1.0, {
		"name": "RelayCatwalkGap",
	})
	# One-way drop-down shortcut off the south-east corner of the East Alcove back to the basin floor.
	Ledge.make(self, Vector3(3.4, 2.6, -10.3), Vector3(3.4, 0.0, -8.3), false, 0.7, {
		"name": "RelayAlcoveDrop",
	})

	# Marble Bag Gravity-Arc Catch Rail -> Isolated Service Latch Strut (east of the East Alcove).
	# Toss a marble EAST off the Y = 2.6 East Alcove so it arcs into the Y = 1.85 catch funnel
	# and rides up the steel railing onto RelayLatch at (10.2, 2.35, -12.5)!
	_platform(Vector3(10.2, 2.35, -12.5), Vector3(2.2, 2.35, 2.2), C_RUST.darkened(0.15), "pylon_stump")
	# Overhead conduit cable visually linking the latch strut back to the alcove grate.
	Props.box(self, Vector3(8.8, 0.07, 0.07), Vector3(5.8, 2.30, -13.6), Props.STEEL_DARK)
	var latch_at := Vector3(10.2, 2.35, -12.5)
	var latch := Props.node(self, latch_at)
	latch.name = "RelayLatch"
	Props.box(latch, Vector3(0.7, 0.14, 0.7), Vector3(0, 0.07, 0), Props.STEEL_DARK)
	_latch_lamp = Props.glow(latch, Vector3(0.32, 0.18, 0.32), Vector3(0, 0.18, 0),
			Color(0.35, 0.88, 0.45) if FieldState.flag("fields_relay_latch") else C_AMBER)
	latch.add_to_group("marble_plate")
	latch.add_to_group("marble_target")
	latch.set_meta("radius", 0.65)
	latch.set_meta("reach", 10.5)
	latch.set_meta("on_marble", func() -> bool:
		return _trip_relay_latch())
	_build_marble_rail("RelayLatchRail", [
		Vector3(7.4, 1.85, -12.5),
		Vector3(8.8, 2.12, -12.5),
		Vector3(10.1, 2.35, -12.5),
	], func() -> void: _trip_relay_latch(), 6.5, Vector3(1, 0, 0))

	# Side-alcove chest locked behind a rusted grate on the north edge until the Marble Bag latch trips.
	_chest("fields_relay_cache", Vector3(0.5, 2.6, -14.1), 0.0, {"marks": 120}, "fields_relay_latch")
	if not FieldState.flag("fields_relay_latch"):
		_grate = Props.node(self, Vector3(0.5, 2.6, -13.1))
		_grate.name = "AlcoveGrate"
		for bx in [-0.7, -0.35, 0.0, 0.35, 0.7]:
			Props.box(_grate, Vector3(0.06, 1.2, 0.06), Vector3(bx, 0.6, 0), C_RUST)
		Props.box(_grate, Vector3(1.6, 0.08, 0.08), Vector3(0, 1.15, 0), C_RUST)

	# --- South-West Architects' Relay Substation Bunker & Dormant Save Terminal ---
	var sub_at := Vector3(-13.5, 0.0, 11.2)
	# Recessed steel conduit running from the southern relay pylon directly into the substation.
	Props.tbox(self, Vector3(0.32, 0.03, 13.0), Vector3(-3.8, 0.014, 8.8), Props.STEEL_DARK, "metal", Vector3(0, -72.1, 0))
	# Concrete bunker floor pad, tall sheltered west wall, low south parapet, and corrugated awning roof.
	Props.tbox(self, Vector3(7.6, 0.018, 6.6), sub_at + Vector3(0, 0.008, 0), C_CONCRETE.darkened(0.18), "concrete")
	Props.tbox(self, Vector3(0.65, 2.5, 5.8), sub_at + Vector3(-3.3, 1.25, 0.2), C_CONCRETE.darkened(0.06), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(6.8, 1.45, 0.65), sub_at + Vector3(0.0, 0.725, 3.0), C_CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(3.4, 0.10, 5.8), sub_at + Vector3(-1.9, 2.58, 0.2), Color(0.38, 0.40, 0.41).lerp(Props.RUST, 0.35), "corrugated", Vector3(0, 0, -8))
	for pz: float in [-2.3, 2.7]:
		Props.tbox(self, Vector3(0.14, 2.45, 0.14), sub_at + Vector3(-0.35, 1.225, pz), Props.STEEL_DARK, "metal")
	# Stripped transformer coil (SW corner) & rusted breaker cabinet (SE corner), keeping center clear.
	Props.tcyl(self, 0.55, 0.58, 1.5, sub_at + Vector3(-1.8, 0.75, 1.9), Props.RUST, "rust", Vector3(0, 0, 10), 8, true)
	Props.tbox(self, Vector3(1.1, 0.9, 0.9), sub_at + Vector3(1.8, 0.45, 1.8), Props.STEEL_DARK, "metal", Vector3(0, -14, 0))
	Props.rubble(self, sub_at + Vector3(1.6, 0, -2.0), 1.8, 5, rng, [C_ROCK, C_CONCRETE, Props.RUST_DARK])
	_solid(Vector3(7.0, 1.6, 0.85), sub_at + Vector3(0.0, 0.8, 3.0))
	_solid(Vector3(0.9, 2.6, 6.0), sub_at + Vector3(-3.3, 1.3, 0.2))
	_solid(Vector3(1.3, 1.5, 1.3), sub_at + Vector3(-1.8, 0.75, 1.9))
	_solid(Vector3(1.3, 1.0, 1.1), sub_at + Vector3(1.8, 0.5, 1.8))
	var sub_look := Props.node(self, sub_at + Vector3(1.6, 0.0, 0.6))
	_examine(sub_look, "Look", func(f: FieldScene):
		_ambient(f, [
			["Aurora", "A step-down bunker for the old relay grid. Scavengers stripped the copper coils generations ago, but they never touched the Architect console.", "aurora"],
			["Wyr", "Can't blame them—most folks in Geldast wouldn't go near anything built by the Architects.", "wyr"],
		]))
	# Dormant Architect Save Terminal sheltered inside the west bunker wall (facing east into the courtyard).
	_build_relay_terminal(Vector3(-16.1, 0.0, 10.8))

	# --- Perimeter Framing: Corrugated Scrap, Split-Rail Fences & Grounded Rocky Outcrops ---
	# West border (mirrors fields_causeway's east rusted scrap panels, leaving Z = -4.5..+4.5 open for Door_causeway).
	for wz: float in [-18.0, -12.5, -7.2, 7.2, 12.5, 18.0]:
		Props.tbox(self, Vector3(0.32, 1.35, 3.4), Vector3(-24.2, 0.675, wz),
				Color(0.42, 0.43, 0.42).lerp(Props.RUST, rng.randf_range(0.15, 0.45)), "corrugated",
				Vector3(0, rng.randf_range(-5, 5), rng.randf_range(-4, 4)), true)
		Props.tbox(self, Vector3(0.22, 1.55, 0.22), Vector3(-24.1, 0.775, wz - 1.6), WOOD_DARK, "wood")
	for wz_p: float in [-4.0, 4.0]:
		Props.tbox(self, Vector3(0.28, 1.4, 0.28), Vector3(-23.6, 0.7, wz_p), WOOD_DARK, "wood")
		_solid(Vector3(0.42, 1.4, 0.42), Vector3(-23.6, 0.7, wz_p))
	# North, South & East-flank rocky ridges enclosing the basin (leaving East Z = -4.5..+4.5 open for Door_threshold).
	for r_edge: Array in [
		# North rim
		[Vector3(-19.5, 0.65, -21.2), Vector3(6.2, 2.6, 4.2)],
		[Vector3(-11.0, 0.75, -21.8), Vector3(6.8, 2.9, 4.4)],
		[Vector3(-2.5, 0.70, -21.6), Vector3(6.6, 2.7, 4.2)],
		[Vector3(6.5, 0.75, -21.8), Vector3(7.0, 2.9, 4.4)],
		[Vector3(16.0, 0.80, -21.2), Vector3(7.2, 3.0, 4.6)],
		# East flanks north & south of the highway exit (leaving Z = -4.5..+4.5 clear)
		[Vector3(23.5, 0.75, -15.5), Vector3(4.6, 2.8, 6.4)],
		[Vector3(23.8, 0.70, -8.5), Vector3(4.4, 2.6, 5.2)],
		[Vector3(23.8, 0.70, 8.5), Vector3(4.4, 2.6, 5.2)],
		[Vector3(23.2, 0.80, 15.8), Vector3(4.8, 2.9, 6.6)],
		# Continuous South rim
		[Vector3(-18.5, 0.70, 21.5), Vector3(6.4, 2.6, 4.2)],
		[Vector3(-9.5, 0.65, 21.6), Vector3(6.4, 2.5, 4.2)],
		[Vector3(0.0, 0.72, 21.6), Vector3(6.8, 2.7, 4.4)],
		[Vector3(10.0, 0.65, 21.6), Vector3(6.4, 2.5, 4.2)],
		[Vector3(18.8, 0.72, 21.4), Vector3(6.4, 2.6, 4.2)],
	]:
		Props.rock(self, Vector3(r_edge[1].x * 1.12, r_edge[1].y * 0.72, r_edge[1].z * 1.12),
				r_edge[0] + Vector3(0, -0.22, 0), C_ROCK.darkened(0.20),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-10, 10), rng.randf_range(-3, 3)), "rock")
		Props.rock(self, r_edge[1], r_edge[0] + Vector3(0, 0.32, 0), C_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
	_solid(Vector3(46.0, 2.8, 2.4), Vector3(0.0, 1.4, -21.8))
	_solid(Vector3(46.0, 2.8, 2.4), Vector3(0.0, 1.4, 21.6))
	_solid(Vector3(2.8, 2.8, 16.0), Vector3(23.6, 1.4, -12.8))
	_solid(Vector3(2.8, 2.8, 16.0), Vector3(23.6, 1.4, 12.8))
	# Gateposts & split-rail fencing framing the east highway exit toward Hallingbough Field.
	for ez_p: float in [-4.0, 4.0]:
		Props.tbox(self, Vector3(0.28, 1.4, 0.28), Vector3(23.4, 0.7, ez_p), WOOD_DARK, "wood")
		_solid(Vector3(0.42, 1.4, 0.42), Vector3(23.4, 0.7, ez_p))
	for efz: float in [-16.0, -12.0, -8.0, 8.0, 12.0, 16.0]:
		Props.tbox(self, Vector3(0.20, 1.15, 0.20), Vector3(21.4, 0.575, efz), WOOD_DARK, "wood")
		if efz in [-16.0, -12.0, 8.0, 12.0]:
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(21.4, 0.86, efz + 2.0), WOOD, "wood", Vector3(rng.randf_range(-3, 3), 0, 0))
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(21.4, 0.45, efz + 2.0), WOOD_DARK, "wood", Vector3(rng.randf_range(-2, 2), 0, 0))
	_relay_vistas(rng)


## Distant non-colliding silhouettes outside fields_relay: Geldast Castle far NW,
## and the true Hallingbough Field crossroads vista east (clear highway, crossroads
## signpost, distant NE watchtower ruin, and far SE Alidurai archway).
func _relay_vistas(rng: RandomNumberGenerator) -> void:
	var v := Props.node(self)
	v.name = "RelayVistas"
	# --- North-West: Geldast Castle Tower rising faintly above the horizon fog ---
	Props.tbox(v, Vector3(22.0, 32.0, 14.0), Vector3(-56.0, 16.0, -64.0), Color(0.38, 0.40, 0.42), "concrete")
	Props.tbox(v, Vector3(11.0, 6.5, 14.0), Vector3(-61.0, 35.0, -64.0), Color(0.40, 0.42, 0.44), "concrete")
	# --- East: Hallingbough Field Seam Continuity (relay_pos = threshold_pos + (52.8, 0, -10.0)) ---
	# Keep the eastbound highway (Z = -6..+6) completely clear; only flank the outer meadow edges.
	for er: Array in [
		[Vector3(34.0, 0.70, -18.5), Vector3(7.2, 2.8, 5.4)],
		[Vector3(44.0, 0.75, -24.0), Vector3(9.0, 3.2, 6.4)],
		[Vector3(34.0, 0.72, 16.5), Vector3(7.4, 2.8, 5.4)],
		[Vector3(45.0, 0.80, 18.0), Vector3(8.6, 3.1, 5.8)],
	]:
		Props.rock(v, er[1], er[0], C_ROCK.darkened(rng.randf_range(0.06, 0.20)),
				Vector3(rng.randf_range(-4, 4), rng.randf() * 360.0, rng.randf_range(-4, 4)), "rock")
	# Distant Hallingbough N-S crossroads highway (X = +52.8), junction pad, and 4-way signpost.
	Props.road(v, Vector3(52.8, 0.0, 18.0), 48.0, 5.6, rng, 0.15, true)
	Props.tbox(v, Vector3(7.2, 0.03, 7.2), Vector3(52.8, 0.012, 0.0), Props.ASPHALT.lightened(0.05), "concrete")
	Props.tbox(v, Vector3(0.24, 2.6, 0.24), Vector3(57.2, 1.3, -3.8), WOOD_DARK, "wood")
	Props.tbox(v, Vector3(1.2, 0.26, 0.08), Vector3(56.7, 2.2, -3.8), WOOD, "wood")
	Props.tbox(v, Vector3(0.08, 0.26, 1.2), Vector3(57.2, 1.8, -4.3), WOOD, "wood")
	# Distant North-East Watchtower Ruin silhouette (threshold (14.5, 2.6, -14.0) -> relay (67.3, 2.6, -24.0)).
	Props.tbox(v, Vector3(9.0, 2.6, 7.0), Vector3(67.3, 1.3, -24.0), C_ROCK.darkened(0.08), "stone")
	Props.tbox(v, Vector3(8.8, 0.65, 0.55), Vector3(67.3, 2.92, -27.2), C_CONCRETE.darkened(0.14), "concrete")
	# Distant South-East Alidurai Broken Archway (threshold (0, 0, 20.5) -> relay (52.8, 0, 10.5), off the road).
	Props.tbox(v, Vector3(1.15, 4.4, 1.15), Vector3(49.0, 2.2, 10.5), C_CONCRETE, "concrete")
	Props.tbox(v, Vector3(1.15, 3.7, 1.15), Vector3(56.6, 1.85, 10.5), C_CONCRETE, "concrete")
	Props.tbox(v, Vector3(4.8, 0.85, 1.25), Vector3(51.3, 4.35, 10.5), C_CONCRETE, "concrete", Vector3(0, 0, -6))
	# Faint Eremerth Stone Forest monoliths rising far to the north-east.
	for sf: Array in [
		[Vector3(46.0, 6.2, -52.0), Vector3(3.6, 14.0, 3.4)],
		[Vector3(60.0, 7.4, -56.0), Vector3(4.0, 16.5, 3.8)],
	]:
		Props.rock(v, sf[1], sf[0], Color(0.46, 0.48, 0.49).darkened(0.06), Vector3(0, rng.randf() * 360.0, 0), "rock")


func _build_relay_terminal(at: Vector3) -> void:
	terminal_entry = "from_terminal"
	var online := FieldState.flag("fields_relay_terminal_on")
	var t := Props.node(self, at, 90.0)
	t.name = "RelayTerminal"
	Props.tbox(t, Vector3(1.3, 2.1, 0.55), Vector3(0, 1.05, 0), Props.STEEL_DARK, "metal")
	_term_glass = Props.box(t, Vector3(0.86, 0.64, 0.06), Vector3(0, 1.55, 0.28),
			Color(0.06, 0.12, 0.08) if online else Color(0.03, 0.035, 0.04))
	_term_led = Props.glow(t, Vector3(0.12, 0.12, 0.07), Vector3(0.42, 1.02, 0.28),
			Color(0.35, 0.92, 0.52) if online else Color(0.16, 0.11, 0.08))
	# Floor conduit strip feeding the terminal base from the substation junction.
	_term_conduit = Props.glow(self, Vector3(5.6, 0.025, 0.16), at + Vector3(3.1, 0.024, 0.0),
			Color(0.30, 0.85, 0.52) if online else Color(0.14, 0.16, 0.17))
	screen = Label3D.new()
	screen.text = "> RELAY\n> _" if online else ""
	screen.font_size = 24
	screen.pixel_size = SCREEN_PIXEL
	screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.width = SCREEN_W / SCREEN_PIXEL
	screen.modulate = Color(0.55, 0.95, 0.62)
	screen.outline_size = 0
	screen.shaded = false
	screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	screen.position = Vector3(-0.21, 1.79, 0.325)
	t.add_child(screen)
	_term_light = Props.light(t, Vector3(0, 1.6, 0.7), Color(0.5, 0.95, 0.6), 0.42 if online else 0.0, 2.8)
	_solid(Vector3(0.7, 2.1, 1.4), at + Vector3(0, 1.05, 0))
	_term_use = Props.node(t, Vector3(0, 0, 0.85))
	_term_use.name = "TerminalUse"
	_examine(_term_use, "Use" if online else "Inspect", func(f: FieldScene):
		if not FieldState.flag("fields_relay_terminal_on"):
			await _activate_relay_terminal(f)
		if not FieldState.flag("fields_relay_keeper"):
			_play_keeper_beat(f)
		await _use_terminal(f))
	_term_use.set_meta("save_terminal", true)


## First interaction with the dormant substation terminal: Aurora bridges auxiliary power
## from the humming pylon conduit through her bracer to bring the node back online.
func _activate_relay_terminal(f: FieldScene) -> void:
	f.camera.hold_shot(screen_view_from(), screen_middle(), 0.9)
	var hidden := _out_of_the_shot(f, screen_view_from(), screen_middle())
	await get_tree().create_timer(0.85).timeout
	await f.say("Wyr", "Another one of those Architect terminals... tucked under the substation roof. Dead, though.", "wyr", f.leader.figure)
	await f.say("Aurora", "Not completely. The conduit from that pylon outside still feeds into this bunker. The relay breaker just tripped.", "aurora", null)
	await f.say("Aurora", "Hold your arm near the housing, Wyr. Let me bridge a handshake through the bracer.", "aurora", null)
	_screen_busy = true
	_beep(440.0, 0.09, -14.0)
	await get_tree().create_timer(0.16).timeout
	_beep(660.0, 0.09, -13.0)
	await get_tree().create_timer(0.16).timeout
	_beep(880.0, 0.14, -12.0)
	if _term_glass:
		var gmat := _term_glass.material_override as StandardMaterial3D
		if gmat:
			gmat.albedo_color = Color(0.06, 0.12, 0.08)
	if _term_led:
		var lmat := _term_led.material_override as StandardMaterial3D
		if lmat:
			lmat.albedo_color = Color(0.35, 0.92, 0.52)
			lmat.emission = Color(0.35, 0.92, 0.52)
	if _term_conduit:
		var cmat := _term_conduit.material_override as StandardMaterial3D
		if cmat:
			cmat.albedo_color = Color(0.30, 0.85, 0.52)
			cmat.emission = Color(0.30, 0.85, 0.52)
	if _term_light:
		var ltw := create_tween()
		ltw.tween_property(_term_light, "light_energy", 0.42, 0.45)
	await _type_on_screen("> HANDSHAKE OK")
	await get_tree().create_timer(0.35).timeout
	await _type_on_screen("> HANDSHAKE OK\n> RELAY NODE ONLINE")
	await get_tree().create_timer(0.45).timeout
	_screen_busy = false
	FieldState.set_flag("fields_relay_terminal_on")
	if _term_use:
		_term_use.set_meta("examine", "Use")
	await f.say("Aurora", "There. Auxiliary power's holding—it should work just like the ones down in the mines.", "aurora", null)
	await f.say("Wyr", "Handy having you along.", "wyr", f.leader.figure)
	for c in hidden:
		if is_instance_valid(c):
			Actor.fade(c, 1.0, 0.25)


func _terminal_first_words(_f: FieldScene) -> void:
	pass


func _terminal_after_words(_f: FieldScene) -> void:
	pass


func _trip_relay_latch() -> bool:
	if FieldState.flag("fields_relay_latch"):
		return false
	FieldState.set_flag("fields_relay_latch")
	if _latch_lamp:
		var mat := _latch_lamp.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = Color(0.35, 0.88, 0.45)
			mat.emission = Color(0.35, 0.88, 0.45)
	if _grate and is_instance_valid(_grate):
		_grate.queue_free()
		_grate = null
	var cache: Node3D = chests.get("fields_relay_cache")
	if cache:
		var look := cache.get_node_or_null("Open")
		if look:
			look.add_to_group("talkable")
	_sound(MineDecor.tone(660.0, 0.14), -12.0)
	if _field and not _field.in_scene:
		_play_latch_lines.call_deferred(_field)
	return true


func _play_latch_lines(f: FieldScene) -> void:
	_ambient(f, [
		["Aurora", "A marble, against a service latch. ...And it worked.", "aurora"],
		["Wyr", "It opened.", "wyr"],
		["Aurora", "I'll remember to put that in the Queen's report.", "aurora"],
	])


func _relay_intro(f: FieldScene) -> void:
	# Beat on Wyr arriving on the west highway and stopping short as Aurora senses the relay.
	var wp := f.leader.global_position
	f.camera.hold_shot(wp + Vector3(3.8, 2.5, 4.4), wp + Vector3(0.0, 1.1, 0.0), 1.0)
	await f.say("Aurora", "Wyr. ...Hold still a moment.", "aurora", null)
	await f.say("Wyr", "What is it? Machines?", "wyr", f.leader.figure)
	# Wide framing across the sunken basin showing all three half-buried Architects' pylons.
	f.camera.hold_shot(Vector3(-12.5, 6.2, -3.0), Vector3(2.8, 1.6, -2.5), 2.2)
	await f.say("Aurora", "No. Beneath the grass—those pylons. One of them is still humming.", "aurora", null)
	await f.say("Wyr", "I don't hear anything.", "wyr", f.leader.figure)
	# Push in directly onto the active pylon's pulsing amber conduit at (5.2, 1.65, -4.5).
	f.camera.hold_shot(Vector3(0.6, 2.2, -3.0), Vector3(4.9, 1.65, -4.5), 2.4)
	await f.say("Aurora", "You wouldn't. It's faint, and uneven... like a heartbeat that keeps skipping. A relay, maybe. Still trying to reach something east of here.", "aurora", null)
	# Slow pull along the highway looking east toward the broken arch and Hallingbough Field.
	f.camera.hold_shot(Vector3(-2.5, 4.8, 5.0), Vector3(16.0, 1.6, 0.0), 2.2)
	await f.say("Wyr", "Like the compound under the mine?", "wyr", f.leader.figure)
	await f.say("Aurora", "Maybe. Or something larger. Be careful.", "aurora", null)


func _play_keeper_beat(f: FieldScene) -> void:
	FieldState.set_flag("fields_relay_keeper")
	_ambient(f, [
		["Aurora", "Wyr.", "aurora"],
		["Wyr", "Hm?", "wyr"],
		["Aurora", "Back in the Castle, when the King called you my keeper... you didn't argue.", "aurora"],
		["Wyr", "You don't argue with the King. Not with the Queen looking at you like that.", "wyr"],
		["Aurora", "Fair. Even so, I'm not a relic you're stuck carrying. If this gets too dangerous, say so.", "aurora"],
		["Wyr", "I agreed to see this through. Besides... you're the only one who knows what we're looking for.", "wyr"],
		["Aurora", "...Half of what we're looking for. The rest is still blank. Thank you, Wyr.", "aurora"],
	])


# --- Room 3: fields_threshold (Hallingbough Field) -------------------------------

func _build_threshold() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4303

	# --- Road Network: 5-Way Hallingbough Field Crossroads ---
	# 1. Main North <-> South Highway (Eremerth Stone Forest <-> Alidurai Road, X = 0.0).
	Props.road(self, Vector3(0.0, 0.0, 28.0), 74.0, 5.6, rng, 0.15, true)
	# 2. Lower-West Highway from Geldast Field 2 / Sunken Relay (continues cleanly past X = -29 into west vista).
	var west_hwy := Props.node(self, Vector3(0.0, 0.0, 10.0), 90.0)
	Props.road(west_hwy, Vector3(0.0, 0.005, 0.0), 56.0, 5.4, rng, 0.15, true)
	# 3. East Highway to Hallingbough Village (continues past X = +29 toward the village rooftops).
	var east_hwy := Props.node(self, Vector3(0.0, 0.0, 0.0), -90.0)
	Props.road(east_hwy, Vector3(0.0, 0.005, 0.0), 48.0, 5.4, rng, 0.15, true)
	# Cracked concrete junction pads at the two main T-intersections (seated cleanly above road slabs & dashes).
	Props.tbox(self, Vector3(7.2, 0.020, 7.2), Vector3(0.0, 0.016, 10.0), Props.ASPHALT.lightened(0.05), "concrete")
	Props.tbox(self, Vector3(7.2, 0.020, 7.2), Vector3(0.0, 0.016, 0.0), Props.ASPHALT.lightened(0.05), "concrete")

	# 4. Upper-West Dirt Trail branching off toward the Bandit Camp (X = -3..-28.5, Z = -13.0).
	for bi in 11:
		var bx := -4.0 - float(bi) * 2.45
		var bz := -11.5 - clampf(float(bi) * 0.25, 0.0, 1.5) + rng.randf_range(-0.22, 0.22)
		Props.tbox(self, Vector3(2.8, 0.018, 3.6 + rng.randf_range(-0.3, 0.3)),
				Vector3(bx, 0.011 + float(bi % 2) * 0.004, bz),
				Color(0.42, 0.34, 0.24).darkened(rng.randf_range(0.0, 0.08)), "dirt",
				Vector3(0, rng.randf_range(-4, 4), 0))

	# Grass clusters across all four open meadow quadrants (kept clear of roads & trails).
	Props.grass(self, Vector3(-14.5, 0, 20.0), Vector2(18.0, 11.0), 40, rng)
	Props.grass(self, Vector3(-14.5, 0, -1.5), Vector2(18.0, 12.0), 36, rng)
	Props.grass(self, Vector3(-14.5, 0, -21.5), Vector2(18.0, 9.0), 30, rng)
	Props.grass(self, Vector3(14.5, 0, 15.0), Vector2(18.0, 18.0), 48, rng)
	Props.grass(self, Vector3(14.5, 0, -21.5), Vector2(16.0, 8.0), 28, rng)

	# --- Central Crossroads 4-Way Signpost (4.4, 0, 6.2) ---
	var sign_at := Vector3(4.4, 0.0, 6.2)
	Props.tbox(self, Vector3(0.22, 2.5, 0.22), sign_at + Vector3(0, 1.25, 0), WOOD_DARK, "wood")
	Props.tbox(self, Vector3(1.15, 0.26, 0.08), sign_at + Vector3(-0.52, 2.15, 0.0), WOOD, "wood", Vector3(0, 8, 0))
	Props.tbox(self, Vector3(1.15, 0.26, 0.08), sign_at + Vector3(0.52, 1.95, 0.0), WOOD, "wood", Vector3(0, -6, 0))
	Props.tbox(self, Vector3(0.08, 0.26, 1.15), sign_at + Vector3(0.0, 1.72, -0.52), WOOD, "wood", Vector3(0, 5, 0))
	Props.tbox(self, Vector3(0.08, 0.26, 1.15), sign_at + Vector3(0.0, 1.48, 0.52), WOOD_DARK, "wood", Vector3(0, -4, 0))
	_solid(Vector3(0.5, 2.5, 0.5), sign_at + Vector3(0, 1.25, 0))
	var sign_look := Props.node(self, sign_at + Vector3(-0.9, 0, 0.6))
	_examine(sign_look, "Read", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "West: Geldast. East: Hallingbough Village. North: Eremerth Stone Forest. South: Alidurai Road. Someone scratched 'CLOSED' across the bottom board.", "wyr"],
			["Aurora", "Looks like this field is the crossroads for the whole southern frontier.", "aurora"],
		]))

	# --- North-East Watchtower Ruins & Elevated Overlook (Y = 2.6) ---
	# Main Overlook Plateau (X = +10.0..+19.0, Z = -17.5..-10.5, Y = 2.6).
	_platform(Vector3(14.5, 2.6, -14.0), Vector3(9.0, 2.6, 7.0), C_ROCK.darkened(0.06), "masonry_fort")
	Props.grass(self, Vector3(14.5, 2.6, -14.0), Vector2(7.0, 5.0), 16, rng)
	# Low broken stone battlements along the north & west edges of the overlook.
	Props.tbox(self, Vector3(8.8, 0.65, 0.55), Vector3(14.5, 2.925, -17.2), C_CONCRETE.darkened(0.14), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(0.55, 0.65, 6.2), Vector3(10.25, 2.925, -14.0), C_CONCRETE.darkened(0.14), "concrete", Vector3.ZERO, true)
	# Steel ladder up the south face of the overlook (faces +Z south -> yaw = 0.0).
	Ladder.make(self, Vector3(12.2, 0.0, -10.46), 2.6, 0.0, "steel", {
		"name": "RidgeLadder",
		"on_finish": func(f: FieldScene, going_up: bool):
			if going_up and not FieldState.flag("fields_threshold_overlook"):
				FieldState.set_flag("fields_threshold_overlook")
				_ambient(f, [
					["Wyr", "Good view from up here. Hallingbough to the east, the Stone Forest north, and that rockslide blocking the southern pass.", "wyr"],
					["Aurora", "The relay hum was pointing straight through that southern arch. If Alidurai Road is buried, we'll need to ask around Hallingbough.", "aurora"],
					["Wyr", "Makes sense. Let's check the field first.", "wyr"],
				])
	})
	# One-way drop-down shortcut on the south-east corner back to the east road approach.
	Ledge.make(self, Vector3(17.5, 2.6, -10.9), Vector3(17.5, 0.0, -8.2), false, 0.75, {
		"name": "RidgeDropShortcut",
	})
	# Isolated East Bastion Pillar across a 2.6m hop (X = +21.6..+26.0, Z = -16.2..-11.8, Y = 2.6)
	# holding a Watchtower Treasure Chest (150 Marks + 1 Ether).
	_platform(Vector3(23.8, 2.6, -14.0), Vector3(4.4, 2.6, 4.4), C_ROCK.darkened(0.10), "masonry_fort")
	Ledge.make(self, Vector3(18.5, 2.6, -14.0), Vector3(22.1, 2.6, -14.0), true, 1.0, {
		"name": "HallingboughWatchHop",
	})
	_chest("fields_threshold_chest", Vector3(24.2, 2.6, -14.0), -90.0, {"marks": 150, "pouch": {"Ether": 1}})

	# --- Upper-West Bandit Camp Trailhead (X = -27.5, Z = -13.0) ---
	# Spiked timber barricade pulled half-aside, lantern post, and ambushed Geldast blue-canvas wagon.
	Props.tbox(self, Vector3(0.24, 1.5, 2.8), Vector3(-24.8, 0.75, -16.2), WOOD_DARK, "wood", Vector3(0, 18, 0))
	Props.tbox(self, Vector3(0.16, 1.25, 0.16), Vector3(-24.3, 0.62, -15.4), WOOD, "wood", Vector3(16, 0, -24))
	Props.tbox(self, Vector3(0.24, 1.4, 2.6), Vector3(-24.6, 0.7, -9.8), WOOD_DARK, "wood", Vector3(0, -16, 0))
	Props.lantern(self, Vector3(-23.6, 0.0, -10.6), 1.7)
	Props.rubble(self, Vector3(-22.5, 0.0, -15.4), 1.8, 5, rng, [C_ROCK, WOOD_DARK])
	_solid(Vector3(1.4, 1.6, 2.8), Vector3(-24.8, 0.8, -16.2))
	_solid(Vector3(1.4, 1.6, 2.6), Vector3(-24.6, 0.8, -9.8))
	# Ambushed blue-canvas Geldast Academy supply wagon ditched on the north verge of the upper-west trail.
	var twag := Props.node(self, Vector3(-19.2, 0.0, -16.6), 22.0)
	twag.name = "TrailBlueWagon"
	Props.tbox(twag, Vector3(3.4, 1.05, 1.8), Vector3(0, 0.68, 0), WOOD_DARK, "wood", Vector3(-16, 0, 0))
	Props.tbox(twag, Vector3(3.55, 0.42, 1.92), Vector3(0, 1.32, 0.14), Color(0.22, 0.34, 0.56), "cloth", Vector3(-16, 0, 0))
	for wx: float in [-1.15, 1.15]:
		Props.tcyl(twag, 0.54, 0.54, 0.14, Vector3(wx, 0.48, 1.02), WOOD, "wood", Vector3(90, 0, 0), 8)
		Props.tcyl(twag, 0.54, 0.54, 0.14, Vector3(wx, 0.38, -0.92), WOOD, "wood", Vector3(90, 0, 0), 8)
	# Snapped wheel & spilled crates in the dirt beside the ditched wagon.
	Props.tcyl(self, 0.52, 0.52, 0.14, Vector3(-16.6, 0.08, -15.2), WOOD, "wood", Vector3(8, 0, 6), 8)
	Props.tbox(self, Vector3(0.85, 0.65, 0.75), Vector3(-17.4, 0.325, -15.9), WOOD, "wood", Vector3(0, -18, 0))
	Props.tbox(self, Vector3(0.70, 0.52, 0.65), Vector3(-21.2, 0.26, -15.6), WOOD_DARK, "wood", Vector3(0, 26, 0))
	_solid(Vector3(3.8, 1.6, 2.4), Vector3(-19.2, 0.8, -16.6), 22.0)
	var twag_look := Props.node(self, Vector3(-18.6, 0.0, -14.8))
	_examine(twag_look, "Inspect", func(f: FieldScene):
		FieldState.set_flag("fields_threshold_wagon_seen")
		_ambient(f, [
			["Wyr", "Kingdom-blue canvas and a snapped axle... someone ambushed a Geldast convoy right on this trail.", "wyr"],
			["Aurora", "Drag marks lead straight west past those timber barricades.", "aurora"],
		]))
	# Gate Door_bandits until the Hallingbough Village story beat ("hallingbough_bandit_quest") unlocks it.
	var door_bandits := get_parent().get_node_or_null("Doors/Door_bandits") as Area3D
	if door_bandits and not FieldState.flag("hallingbough_bandit_quest"):
		door_bandits.monitoring = false
		door_bandits.set_deferred("monitoring", false)

	# --- North Exit Framing: Eremerth Stone Forest Trailhead (X = 0.0, Z = -27.5) ---
	for fm: Array in [
		[Vector3(-4.6, 1.8, -25.2), Vector3(1.3, 3.8, 1.3), Vector3(6, 12, -8)],
		[Vector3(4.8, 2.1, -24.8), Vector3(1.5, 4.4, 1.4), Vector3(-5, -18, 10)],
		[Vector3(-6.8, 1.3, -23.0), Vector3(1.1, 2.8, 1.1), Vector3(8, 24, 5)],
	]:
		Props.rock(self, fm[1], fm[0], C_ROCK.darkened(0.08), fm[2], "rock")
		_solid(Vector3(fm[1].x * 0.85, 2.6, fm[1].z * 0.85), Vector3(fm[0].x, 1.3, fm[0].z))
	var door_forest := get_parent().get_node_or_null("Doors/Door_forest") as Area3D
	if not FieldState.flag("hallingbough_north_objective"):
		if door_forest:
			door_forest.monitoring = false
			door_forest.set_deferred("monitoring", false)
		var forest_look := Props.node(self, Vector3(0.0, 0.0, -26.8))
		_examine(forest_look, "Look", func(f: FieldScene):
			_ambient(f, [
				["Wyr", "Eremerth Stone Forest to the north. Tall pale stone pillars as far as you can see.", "wyr"],
				["Aurora", "The air turns cold past those monoliths. Not our road yet.", "aurora"],
			]))

	# --- East Exit Framing: Hallingbough Village Road (X = +27.5, Z = 0.0) ---
	for vz: float in [-4.0, 4.0]:
		Props.tbox(self, Vector3(0.28, 1.5, 0.28), Vector3(26.8, 0.75, vz), WOOD_DARK, "wood")
		_solid(Vector3(0.45, 1.5, 0.45), Vector3(26.8, 0.75, vz))
	Props.lantern(self, Vector3(25.6, 0.0, -4.2), 2.1)
	# Live exit (Door_village) leads east into Hallingbough Village (hallingbough_village.tscn).

	# --- South: Alidurai Road — Broken Architects' Archway & Fallen Stones Blockade ---
	# Broken Architects' archway straddling Alidurai Road at Z = +20.5.
	Props.tbox(self, Vector3(1.15, 4.4, 1.15), Vector3(-3.8, 2.2, 20.5), C_CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(1.4, 0.32, 1.4), Vector3(-3.8, 0.16, 20.5), C_CONCRETE.darkened(0.14), "concrete")
	Props.tbox(self, Vector3(1.15, 3.7, 1.15), Vector3(3.8, 1.85, 20.5), C_CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(1.4, 0.32, 1.4), Vector3(3.8, 0.16, 20.5), C_CONCRETE.darkened(0.14), "concrete")
	Props.tbox(self, Vector3(4.8, 0.85, 1.25), Vector3(-1.5, 4.35, 20.5), C_CONCRETE, "concrete", Vector3(0, 0, -6))
	Props.box(self, Vector3(1.1, 0.08, 0.08), Vector3(1.1, 4.10, 20.3), C_RUST, Vector3(0, 6, -14))
	Props.box(self, Vector3(0.85, 0.08, 0.08), Vector3(1.0, 4.32, 20.7), C_RUST, Vector3(0, -8, -4))
	Props.box(self, Vector3(0.08, 0.75, 0.08), Vector3(3.6, 3.90, 20.4), C_RUST, Vector3(10, 0, 12))
	Props.box(self, Vector3(0.08, 0.55, 0.08), Vector3(4.05, 3.80, 20.65), C_RUST, Vector3(-8, 0, -15))
	Props.rubble(self, Vector3(2.8, 0.0, 20.2), 1.6, 5, rng, [C_CONCRETE, C_ROCK])
	_solid(Vector3(1.3, 4.4, 1.3), Vector3(-3.8, 2.2, 20.5))
	_solid(Vector3(1.3, 3.8, 1.3), Vector3(3.8, 1.9, 20.5))

	# Massive fallen-stones rockslide completely choking Alidurai Road and seamlessly
	# merging into the flanking south rim formations (X = -11..+11, Z = +23.8..+29.0).
	for block: Array in [
		# Front tumble spilling across the road & out past both arch pillars
		[Vector3(-8.8, 1.05, 26.2), Vector3(4.6, 2.6, 4.0)],
		[Vector3(-5.8, 1.25, 25.6), Vector3(4.4, 2.9, 3.8)],
		[Vector3(-3.0, 1.20, 25.3), Vector3(3.8, 2.7, 3.4)],
		[Vector3(0.0, 1.65, 26.0), Vector3(4.6, 3.6, 4.0)],
		[Vector3(3.1, 1.18, 25.2), Vector3(3.8, 2.7, 3.4)],
		[Vector3(6.0, 1.28, 25.7), Vector3(4.4, 2.9, 3.8)],
		[Vector3(9.0, 1.08, 26.4), Vector3(4.6, 2.6, 4.0)],
		# Lower foreground talus stones wedged at the base of the slide (clear of PassArchTrigger at Z=21.8)
		[Vector3(-6.6, 0.65, 24.0), Vector3(2.4, 1.4, 2.2)],
		[Vector3(-3.8, 0.62, 23.9), Vector3(2.2, 1.3, 2.0)],
		[Vector3(-1.4, 0.72, 24.1), Vector3(2.3, 1.5, 2.1)],
		[Vector3(1.6, 0.68, 24.0), Vector3(2.2, 1.4, 2.0)],
		[Vector3(4.2, 0.64, 23.9), Vector3(2.3, 1.4, 2.1)],
		[Vector3(7.0, 0.68, 24.2), Vector3(2.5, 1.5, 2.2)],
		# Taller back-tier collapsed hillside boulders sealing the pass behind the front pile
		[Vector3(-7.4, 1.75, 28.4), Vector3(5.6, 3.8, 4.4)],
		[Vector3(-2.6, 2.05, 28.6), Vector3(5.8, 4.4, 4.6)],
		[Vector3(2.6, 1.95, 28.5), Vector3(5.6, 4.2, 4.6)],
		[Vector3(7.6, 1.70, 28.4), Vector3(5.6, 3.7, 4.4)],
	]:
		Props.rock(self, block[1], block[0], C_ROCK.darkened(rng.randf_range(0.0, 0.18)),
				Vector3(rng.randf_range(-8, 8), rng.randf() * 360.0, rng.randf_range(-8, 8)), "rock")
	Props.rubble(self, Vector3(0.0, 0.0, 23.0), 4.2, 12, rng, [C_ROCK, C_CONCRETE])
	Props.rubble(self, Vector3(-6.2, 0.0, 23.2), 2.6, 6, rng, [C_ROCK, C_CONCRETE])
	Props.rubble(self, Vector3(6.4, 0.0, 23.2), 2.6, 6, rng, [C_ROCK, C_CONCRETE])
	_solid(Vector3(22.0, 3.6, 4.6), Vector3(0.0, 1.8, 25.8))

	# Pass trigger at the archway (gatekeeper pack first, then blocked Alidurai Road beat).
	_pass_trigger = Props.node(self, Vector3(0.0, 0.0, 21.8))
	_pass_trigger.name = "PassArchTrigger"
	_examine(_pass_trigger, "Approach", _on_pass_arch)
	_pass_trigger.set_meta("marker_y", 1.5)

	# --- Perimeter Framing: Grounded Rocky Ridges & Split-Rail Fences ---
	# Gaps left open for: Lower-West (Z=+6..+14), Upper-West (Z=-17..-9), North (X=-4.5..+4.5), East (Z=-4.5..+4.5).
	for r_edge: Array in [
		# North rim (left & right of Eremerth Stone Forest trail)
		[Vector3(-23.5, 0.75, -27.2), Vector3(7.4, 2.8, 4.6)],
		[Vector3(-14.5, 0.80, -27.6), Vector3(7.8, 3.0, 4.6)],
		[Vector3(-8.2, 0.70, -27.4), Vector3(5.6, 2.6, 4.2)],
		[Vector3(8.2, 0.70, -27.4), Vector3(5.6, 2.6, 4.2)],
		[Vector3(15.0, 0.80, -27.6), Vector3(7.8, 3.0, 4.6)],
		[Vector3(23.8, 0.75, -27.2), Vector3(7.4, 2.8, 4.6)],
		# West rim (leaving Upper-West Z=-17..-9 and Lower-West Z=+6..+14 clear)
		[Vector3(-27.6, 0.75, -22.2), Vector3(4.6, 2.8, 6.4)],
		[Vector3(-27.6, 0.80, -3.5), Vector3(4.8, 3.0, 6.8)],
		[Vector3(-27.6, 0.75, 2.2), Vector3(4.6, 2.8, 5.8)],
		[Vector3(-27.6, 0.80, 20.5), Vector3(4.8, 3.0, 8.2)],
		# East rim (leaving East Z=-4.5..+4.5 clear for Hallingbough Village road)
		[Vector3(27.6, 0.80, -21.0), Vector3(4.8, 3.0, 7.2)],
		[Vector3(27.6, 0.75, -10.0), Vector3(4.6, 2.8, 7.6)],
		[Vector3(27.6, 0.75, 10.5), Vector3(4.6, 2.8, 7.6)],
		[Vector3(27.6, 0.80, 21.0), Vector3(4.8, 3.0, 7.2)],
		# South rim flanking the Alidurai Road rockslide
		[Vector3(-22.5, 0.75, 27.4), Vector3(7.6, 2.9, 4.6)],
		[Vector3(-12.8, 0.80, 27.6), Vector3(8.2, 3.1, 4.8)],
		[Vector3(12.8, 0.80, 27.6), Vector3(8.2, 3.1, 4.8)],
		[Vector3(22.5, 0.75, 27.4), Vector3(7.6, 2.9, 4.6)],
	]:
		Props.rock(self, Vector3(r_edge[1].x * 1.12, r_edge[1].y * 0.72, r_edge[1].z * 1.12),
				r_edge[0] + Vector3(0, -0.22, 0), C_ROCK.darkened(0.20),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-10, 10), rng.randf_range(-3, 3)), "rock")
		Props.rock(self, r_edge[1], r_edge[0] + Vector3(0, 0.32, 0), C_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
	# Colliders for perimeter rock ridges (leaving all 4 open road/trail gaps passable).
	_solid(Vector3(22.0, 2.8, 2.4), Vector3(-16.5, 1.4, -27.5))
	_solid(Vector3(22.0, 2.8, 2.4), Vector3(16.5, 1.4, -27.5))
	_solid(Vector3(2.6, 2.8, 9.5), Vector3(-27.6, 1.4, -22.2))
	_solid(Vector3(2.6, 2.8, 13.5), Vector3(-27.6, 1.4, -1.2))
	_solid(Vector3(2.6, 2.8, 13.5), Vector3(-27.6, 1.4, 21.0))
	_solid(Vector3(2.6, 2.8, 21.0), Vector3(27.6, 1.4, -15.8))
	_solid(Vector3(2.6, 2.8, 21.0), Vector3(27.6, 1.4, 15.8))
	_solid(Vector3(22.0, 2.8, 2.4), Vector3(-16.5, 1.4, 27.5))
	_solid(Vector3(22.0, 2.8, 2.4), Vector3(16.5, 1.4, 27.5))
	# Gateposts & matching split-rail fencing on the lower-west relay entrance (Z = +6..+14).
	for wz_p: float in [6.0, 14.0]:
		Props.tbox(self, Vector3(0.28, 1.4, 0.28), Vector3(-26.8, 0.7, wz_p), WOOD_DARK, "wood")
		_solid(Vector3(0.42, 1.4, 0.42), Vector3(-26.8, 0.7, wz_p))
	for wfz: float in [-2.0, 2.0, 16.0, 20.0]:
		Props.tbox(self, Vector3(0.20, 1.15, 0.20), Vector3(-25.4, 0.575, wfz), WOOD_DARK, "wood")
		if wfz in [-2.0, 16.0]:
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(-25.4, 0.86, wfz + 2.0), WOOD, "wood", Vector3(rng.randf_range(-3, 3), 0, 0))
			Props.tbox(self, Vector3(0.08, 0.14, 3.9), Vector3(-25.4, 0.45, wfz + 2.0), WOOD_DARK, "wood", Vector3(rng.randf_range(-2, 2), 0, 0))
	_threshold_vistas(rng)


## Distant non-colliding silhouettes outside Hallingbough Field:
## Eremerth Stone Forest north, Hallingbough Village east, Alidurai canyon south.
func _threshold_vistas(rng: RandomNumberGenerator) -> void:
	var v := Props.node(self)
	v.name = "ThresholdVistas"
	# --- North: Eremerth Stone Forest monoliths rising in the haze ---
	for sf: Array in [
		[Vector3(-18.0, 5.5, -46.0), Vector3(3.2, 12.0, 3.2)],
		[Vector3(-6.5, 7.2, -52.0), Vector3(3.8, 16.0, 3.6)],
		[Vector3(7.5, 6.4, -48.0), Vector3(3.4, 14.0, 3.4)],
		[Vector3(20.0, 5.0, -45.0), Vector3(3.0, 11.0, 3.0)],
		[Vector3(0.0, 8.5, -62.0), Vector3(4.5, 19.0, 4.2)],
	]:
		Props.rock(v, sf[1], sf[0], Color(0.46, 0.48, 0.49).darkened(rng.randf_range(0.0, 0.12)),
				Vector3(rng.randf_range(-4, 4), rng.randf() * 360.0, rng.randf_range(-4, 4)), "rock")
	# --- East: Hallingbough Village rooftops & windmill silhouette ---
	for vh: Array in [
		[Vector3(46.0, 2.2, -6.5), Vector3(6.0, 4.4, 5.0)],
		[Vector3(52.0, 2.6, 5.5), Vector3(7.0, 5.2, 5.6)],
		[Vector3(49.0, 2.0, 14.0), Vector3(5.6, 4.0, 4.8)],
	]:
		Props.tbox(v, vh[1], vh[0], Color(0.46, 0.42, 0.36), "concrete")
		Props.tbox(v, Vector3(vh[1].x + 0.8, 1.4, vh[1].z + 0.8),
				vh[0] + Vector3(0, vh[1].y * 0.5 + 0.6, 0), Color(0.44, 0.26, 0.18), "wood")
	# Distant wooden windmill tower on the eastern ridge.
	Props.tcyl(v, 1.4, 2.2, 11.5, Vector3(56.0, 5.75, -11.5), Color(0.44, 0.38, 0.32), "wood", Vector3.ZERO, 8)
	Props.box(v, Vector3(0.35, 9.5, 0.7), Vector3(54.2, 9.2, -11.5), WOOD, Vector3(25, 0, 0))
	Props.box(v, Vector3(0.35, 0.7, 9.5), Vector3(54.2, 9.2, -11.5), WOOD, Vector3(25, 0, 0))
	# --- South: Steep canyon bluffs beyond the buried Alidurai Road ---
	for sb: Array in [
		[Vector3(-18.0, 4.0, 44.0), Vector3(16.0, 10.0, 12.0)],
		[Vector3(18.0, 4.2, 44.0), Vector3(16.0, 10.5, 12.0)],
	]:
		Props.rock(v, sb[1], sb[0], C_ROCK.darkened(0.14), Vector3(0, rng.randf() * 40.0, 0), "rock")
	# --- West: Sunken Relay Seam Continuity (threshold_pos = relay_pos + (-52.8, 0, +10.0)) ---
	# The three tilted Architects' relay pylons visible back down the west highway (Z = +10.0 clear).
	for rp: Array in [
		[Vector3(-47.6, 0, 5.5), Vector3(4, 0, 0), true],
		[Vector3(-50.4, 0, 16.8), Vector3(12, 36, -8), false],
		[Vector3(-55.3, 0, 2.0), Vector3(12, 0, -8), false],
	]:
		var pyl := Props.node(v, rp[0])
		pyl.rotation_degrees = rp[1]
		Props.tbox(pyl, Vector3(1.35, 3.6, 1.35), Vector3(0, 1.6, 0), C_CONCRETE, "concrete")
		Props.tbox(pyl, Vector3(1.58, 0.30, 1.58), Vector3(0, 2.85, 0), C_RUST, "rust")
		if bool(rp[2]):
			Props.glow(pyl, Vector3(0.20, 1.44, 0.28), Vector3(-0.74, 1.55, 0), C_AMBER)
	# Distant shipping-container catwalk silhouette north of the relay road (relay (0.5, 2.6, -12.5) -> (-52.3, 0, -2.5)).
	Props.tbox(v, Vector3(8.0, 2.6, 5.2), Vector3(-52.3, 1.3, -2.5), Color(0.27, 0.36, 0.42).lerp(Props.RUST, 0.26), "corrugated")
	# Flanking northern & southern rim boulders of the Relay basin (kept well clear of Z = +10.0 road).
	for wr: Array in [
		[Vector3(-38.0, 0.75, -9.5), Vector3(7.6, 2.9, 5.0)],
		[Vector3(-38.0, 0.75, 29.5), Vector3(7.6, 2.9, 5.0)],
	]:
		Props.rock(v, wr[1], wr[0], C_ROCK.darkened(0.14), Vector3(0, rng.randf() * 360.0, 0), "rock")


func _threshold_intro(f: FieldScene) -> void:
	# Opening shot on Wyr arriving from the Sunken Relay onto the lower-west highway.
	var wp := f.leader.global_position
	f.camera.hold_shot(wp + Vector3(4.0, 2.8, 4.6), wp + Vector3(0.0, 1.1, 0.0), 1.0)
	await f.say("Wyr", "Hallingbough Field. The road opens up from here.", "wyr", f.leader.figure)
	# Wide sweep across the crossroads toward the north-east watchtower & Eremerth Stone Forest.
	f.camera.hold_shot(Vector3(-8.5, 7.5, 14.0), Vector3(8.5, 2.2, -14.0), 2.4)
	await f.say("Aurora", "Hallingbough Village to the east, and those pale stone spires to the north... there's a lot of ground out here.", "aurora", null)
	# Pan down Alidurai Road to the broken archway and the fallen stones blocking the southern pass.
	f.camera.hold_shot(Vector3(-5.5, 5.0, 10.5), Vector3(0.0, 1.8, 24.5), 2.2)
	await f.say("Wyr", "And Alidurai Road south. Looks like a rockslide buried the pass behind that arch.", "wyr", f.leader.figure)
	await f.say("Aurora", "Still, that's the direction the relay was pinging. Let's have a closer look when you're ready.", "aurora", null)


func _refresh_threshold_pass() -> void:
	if _pass_trigger == null:
		return
	if FieldState.flag("fields_threshold_cleared"):
		_pass_trigger.set_meta("examine", "Inspect")
	else:
		_pass_trigger.set_meta("examine", "Approach")


func _on_pass_arch(f: FieldScene) -> void:
	if not FieldState.flag("fields_threshold_cleared"):
		await f.say("Aurora", "There's something by the arch. More than one.", "aurora", null)
		await f.say("Wyr", "Then we clear them out.", "wyr", f.leader.figure)
		FieldState.set_flag("fields_threshold_cleared")
		_refresh_threshold_pass()
		await f.start_set_fight([
			{"scene": RAM_SCENE, "pos": Vector3(-1.8, 0.0, 21.0), "facing": 0.0, "name": "PassRam"},
			{"scene": STALKER_SCENE, "pos": Vector3(2.0, 0.0, 20.8), "facing": 0.0, "name": "PassStalker"},
		], {"kind": "fields_threshold_pack", "can_escape": true})
		return
	if not FieldState.flag("fields_threshold_crossed"):
		FieldState.set_flag("fields_threshold_crossed")
		await f.say("Wyr", "Fallen boulders all the way across Alidurai Road. No getting through here on foot.", "wyr", f.leader.figure)
		await f.say("Aurora", "Past Geldast's reach now, and the southern road is buried. Someone in Hallingbough Village might know another way around.", "aurora", null)
		await f.say("Wyr", "...Let's head east when we're done exploring.", "wyr", f.leader.figure)
	else:
		_ambient(f, [
			["Wyr", "Alidurai Road's completely choked with fallen stones. We'll need another route south.", "wyr"],
		])

func _bandit_camp_turnback(f: FieldScene) -> void:
	_bandit_turnback_busy = true
	await f.scene_begin(false)
	if not FieldState.flag("fields_bandit_warned"):
		FieldState.set_flag("fields_bandit_warned")
		await f.say("Wyr", "Hold on... armed lookouts and a spiked palisade just past this hollow. Marching in blind without a plan is too dangerous.", "wyr", f.leader.figure)
		await f.say("Aurora", "Agreed. Let's check Hallingbough Village to the east first. Someone there will know who's holding this camp.", "aurora", null)
	else:
		await f.say("Wyr", "Too dangerous to walk into that bandit camp without a plan. We should check Hallingbough Village to the east first.", "wyr", f.leader.figure)
	await f.walk_party_to(Vector3(-21.2, 0.0, -13.0), Vector3(-16.0, 0.0, -13.0), 2.4)
	await f.scene_end()
	_bandit_turnback_busy = false



# --- Room 4: fields_bandit_camp (Bandit Camp — Ground Floor & Bunker Hatch) ----

func _build_bandit_camp() -> void:
	if FieldState.flag("won_bandit_camp_boss") or FieldState.flag("bandit_scholars_rescued"):
		var parent_room := get_parent()
		var enemies_node := parent_room.get_node_or_null("Enemies") if parent_room else null
		if enemies_node:
			for ch in enemies_node.get_children():
				enemies_node.remove_child(ch)
				ch.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4404
	_bandit_gate = null
	_bandit_gate_solid = null
	_bandit_gate_look = null
	_bandit_hatch_looks.clear()
	_bandit_latch_lamp = null
	_bandit_bridge2_body = null
	_bandit_bridge2_lamp = null
	_bandit_bridge2_timer = 0.0
	_bandit_bridge2_tween = null
	_bandit_container_ladder = null
	_bandit_lock_lever_lamp = null
	_bandit_lock_lever_look = null
	_pen_estar = null
	_pen_scholars.clear()

	# --- Dirt Wagon Track & Trampled Camp Clearing ---
	for ti in 16:
		var tx := 28.0 - float(ti) * 2.5
		var tz := 2.0 + rng.randf_range(-0.22, 0.22)
		Props.tbox(self, Vector3(2.9, 0.018, 3.8 + rng.randf_range(-0.3, 0.3)),
				Vector3(tx, 0.012 + float(ti % 2) * 0.004, tz),
				Color(0.41, 0.33, 0.23).darkened(rng.randf_range(0.0, 0.08)), "dirt",
				Vector3(0, rng.randf_range(-4, 4), 0))
	Props.tbox(self, Vector3(17.5, 0.014, 17.0), Vector3(0.5, 0.004, 2.5), Color(0.36, 0.30, 0.22), "dirt")
	Props.tbox(self, Vector3(13.5, 0.014, 19.0), Vector3(-16.5, 0.004, -1.0), Color(0.34, 0.29, 0.21), "dirt")

	Props.grass(self, Vector3(15.0, 0, -13.0), Vector2(14.0, 10.0), 34, rng)
	Props.grass(self, Vector3(15.0, 0, 14.5), Vector2(14.0, 10.0), 36, rng)
	Props.grass(self, Vector3(-2.0, 0, 16.0), Vector2(16.0, 7.0), 28, rng)
	Props.grass(self, Vector3(-18.0, 0, 15.5), Vector2(12.0, 7.0), 22, rng)

	# --- East Entry Ravine Barricades & Looted Geldast Scholar Convoy Wagon ---
	Props.tbox(self, Vector3(0.24, 1.5, 2.8), Vector3(22.2, 0.75, -1.6), WOOD_DARK, "wood", Vector3(0, -18, 0))
	Props.tbox(self, Vector3(0.24, 1.4, 2.6), Vector3(22.0, 0.70, 5.6), WOOD_DARK, "wood", Vector3(0, 16, 0))
	Props.lantern(self, Vector3(20.6, 0.0, -1.2), 1.9)
	_solid(Vector3(1.4, 1.6, 2.8), Vector3(22.2, 0.8, -1.6))
	_solid(Vector3(1.4, 1.6, 2.6), Vector3(22.0, 0.8, 5.6))

	var wag := Props.node(self, Vector3(14.5, 0.0, 7.6), -26.0)
	Props.tbox(wag, Vector3(3.4, 1.1, 1.8), Vector3(0, 0.72, 0), WOOD_DARK, "wood", Vector3(18, 0, 0))
	Props.tbox(wag, Vector3(3.5, 0.14, 1.9), Vector3(0, 1.24, -0.16), Color(0.24, 0.34, 0.52), "cloth", Vector3(18, 0, 0))
	for wx: float in [-1.15, 1.15]:
		Props.tcyl(wag, 0.56, 0.56, 0.14, Vector3(wx, 0.54, 1.02), WOOD, "wood", Vector3(90, 0, 0), 8)
		Props.tcyl(wag, 0.56, 0.56, 0.14, Vector3(wx, 0.42, -0.92), WOOD, "wood", Vector3(90, 0, 0), 8)
	Props.tbox(self, Vector3(0.85, 0.65, 0.75), Vector3(12.2, 0.325, 6.2), WOOD, "wood", Vector3(0, 24, 0))
	Props.tbox(self, Vector3(0.75, 0.55, 0.65), Vector3(13.1, 0.275, 5.5), WOOD_DARK, "wood", Vector3(0, -18, 0))
	_solid(Vector3(3.8, 1.5, 2.4), Vector3(14.5, 0.75, 7.6), -26.0)
	var wag_look := Props.node(self, Vector3(12.6, 0.0, 4.6))
	_examine(wag_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Kingdom blue canvas... that's a Geldast convoy wagon, stripped to the axle.", "wyr"],
			["Aurora", "Field instruments and broken ink cases spilled in the dirt. Whoever was riding in this was a scholar.", "aurora"],
		]))

	# --- Outer Courtyard: Crackling Bandit Campfire, Canvas Tents & Stolen Crates ---
	var fire_at := Vector3(1.5, 0.0, 3.2)
	for i in 8:
		var a := TAU * float(i) / 8.0
		Props.box(self, Vector3(0.32, 0.22, 0.26), fire_at + Vector3(cos(a) * 0.68, 0.11, sin(a) * 0.68),
				Props.CONCRETE_DARK, Vector3(0, rad_to_deg(-a), 0))
	for i in 3:
		Props.box(self, Vector3(0.12, 0.12, 0.82), fire_at + Vector3(0, 0.12, 0), WOOD_DARK, Vector3(0, float(i) * 60.0, 12))
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.30
	cone.height = 0.78
	cone.radial_segments = 5
	flame.mesh = cone
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.albedo_color = Color(1.0, 0.58, 0.24)
	flame.material_override = fmat
	flame.position = fire_at + Vector3(0, 0.48, 0)
	add_child(flame)
	var flicker := flame.create_tween().set_loops()
	flicker.tween_property(flame, "scale", Vector3(0.88, 1.18, 0.88), 0.18)
	flicker.tween_property(flame, "scale", Vector3(1.08, 0.90, 1.08), 0.22)
	Props.light(self, fire_at + Vector3(0, 1.15, 0), Color(1.0, 0.62, 0.30), 2.1, 9.0)
	_solid(Vector3(1.6, 0.8, 1.6), fire_at + Vector3(0, 0.4, 0))
	Props.tbox(self, Vector3(1.8, 0.32, 0.36), fire_at + Vector3(0.0, 0.16, 1.85), WOOD_DARK, "wood", Vector3(0, 6, 0))
	Props.tbox(self, Vector3(1.7, 0.32, 0.36), fire_at + Vector3(1.95, 0.16, -0.3), WOOD_DARK, "wood", Vector3(0, 84, 0))

	_bandit_tent(Vector3(5.8, 0.0, 13.8), -12.0, Color(0.54, 0.24, 0.18))
	_bandit_tent(Vector3(-3.8, 0.0, 14.2), 14.0, Color(0.52, 0.44, 0.32))
	Props.tbox(self, Vector3(1.0, 0.9, 1.0), Vector3(-0.2, 0.45, 13.6), WOOD, "wood", Vector3(0, 14, 0))
	Props.tcyl(self, 0.36, 0.36, 1.0, Vector3(1.0, 0.50, 13.9), Props.RUST, "rust", Vector3.ZERO, 8, true)
	_solid(Vector3(2.4, 1.1, 1.4), Vector3(0.4, 0.55, 13.8))

	# --- High-Road Traversal Puzzles from the East Entrance to the Gong (Y = 2.6) ---
	# 1) Climb scaffolding -> NE Pier -> bank a Marble off the Angled Steel Deflector behind
	#    the baffle wall to raise the mid-span catwalk.
	# 2) Sprint across the timed counterweight drawbridge -> pull the Lock-Pin Lever on the
	#    enterable cutaway Smuggler's Container to lock the bridge & drop a shortcut ladder.
	# 3) Ping the alarm gong chute from the container roof to force the bunker hatch open!

	# 1. East Entry Scaffolding (X = 16.6..21.4, Z = -10.0..-5.6) — climb up near the east entrance!
	_platform(Vector3(19.0, 2.6, -7.8), Vector3(4.8, 2.6, 4.4), C_CONCRETE.darkened(0.10), "gantry")
	Ladder.make(self, Vector3(19.0, 0.0, -5.56), 2.6, 0.0, "wood", {"name": "BanditEntryLadder"})
	Props.lantern(self, Vector3(20.7, 0.0, -5.2), 1.9)

	# 2. North-East Salvage Pier (X = 11.3..16.3, Z = -15.9..-11.1) — reached by jumping from Entry Scaffolding.
	_platform(Vector3(13.8, 2.6, -13.5), Vector3(5.0, 2.6, 4.8), C_CONCRETE.darkened(0.12), "gantry")
	Ledge.make(self, Vector3(17.1, 2.6, -9.6), Vector3(15.4, 2.6, -11.6), true, 0.95, {"name": "BanditEntryHop"})

	# 3. Marble Puzzle 1 — Baffle-Shielded Switch + Angled Steel Ricochet Plate!
	var bridge1_ledges_made := [false]
	var make_bridge1_ledges := func() -> void:
		if bridge1_ledges_made[0]:
			return
		bridge1_ledges_made[0] = true
		Ledge.make(self, Vector3(11.6, 2.6, -13.5), Vector3(9.35, 2.6, -13.5), true, 0.9, {"name": "BanditBridge1East"})
		Ledge.make(self, Vector3(6.95, 2.6, -13.5), Vector3(4.7, 2.6, -13.5), true, 0.9, {"name": "BanditBridge1West"})
	var raise_bridge1: Callable = _build_marble_lift("fields_bandit_bridge_1",
			Vector3(8.15, 2.6, -13.5), Vector3(3.0, 0.34, 3.2), 0.36,
			Vector3(5.35, 2.95, -15.4), make_bridge1_ledges, "Bank shot! Mid-span catwalk raised!")
	# Rusted corrugated baffle plate shielding the counterweight catch from direct east-west fire.
	var baffle := Props.node(self, Vector3(7.6, 0.0, -15.4))
	baffle.name = "BanditBridge1Baffle"
	Props.tcyl(baffle, 0.10, 0.13, 3.55, Vector3(0.0, 1.775, -0.78), Props.STEEL_DARK, "metal", Vector3.ZERO, 6)
	Props.tcyl(baffle, 0.10, 0.13, 3.55, Vector3(0.0, 1.775, 0.78), Props.STEEL_DARK, "metal", Vector3.ZERO, 6)
	Props.tbox(baffle, Vector3(0.24, 1.75, 1.80), Vector3(0.0, 2.85, 0.0), Props.RUST.lerp(Props.STEEL_DARK, 0.35), "corrugated")
	Props.box(baffle, Vector3(0.28, 0.14, 1.65), Vector3(0.0, 3.52, 0.0), C_AMBER.darkened(0.14))
	# Angled steel ricochet deflector plate at (9.4, 2.20, -10.8) angled cleanly (-7 deg)
	# to mirror shots from the NE Salvage Pier straight behind the baffle into the shielded switch!
	_build_ricochet_plate("BanditRicochetPlate", Vector3(9.4, 2.20, -10.8), -7.0,
			Vector3(5.35, 2.95, -15.4), raise_bridge1, "fields_bandit_bridge_1")
	var pier_hint := Props.node(self, Vector3(11.9, 2.6, -12.0))
	_examine(pier_hint, "Inspect", func(f: FieldScene):
		if FieldState.flag("fields_bandit_bridge_1"):
			_ambient(f, [
				["Wyr", "Clean bank shot. The mid-span catwalk is locked in place.", "wyr"],
			])
		else:
			_ambient(f, [
				["Aurora", "That rusted plate shields the counterweight catch from a straight shot.", "aurora"],
			]))

	# 4. Central Watchtower (X = -1.0..+5.0, Z = -15.9..-11.1) — ground ladder removed so players take the high road.
	_platform(Vector3(2.0, 2.6, -13.5), Vector3(6.0, 2.6, 4.8), C_CONCRETE.darkened(0.10), "gantry")
	for rx: float in [-0.7, 1.1, 2.9, 4.7]:
		Props.box(self, Vector3(0.08, 0.95, 0.08), Vector3(rx, 3.075, -15.75), WOOD_DARK)
	Props.box(self, Vector3(5.6, 0.08, 0.08), Vector3(2.0, 3.52, -15.75), WOOD)
	Ledge.make(self, Vector3(4.5, 2.6, -11.5), Vector3(4.5, 0.0, -8.8), false, 0.75, {"name": "BanditWatchDrop"})

	# 5. Marble Puzzle 2 — Timed 8.0s Counterweight Drawbridge (X = -5.1..-0.9, Z = -13.5)!
	# Cross quickly to the Smuggler's Container and pull the Lock-Pin Lever to latch it permanently
	# and drop a shortcut ladder straight down to the courtyard.
	var trigger_timed_bridge2 := _build_bandit_timed_bridge2(
			Vector3(-3.0, 2.6, -13.5), Vector3(4.2, 0.32, 3.0), 0.34, Vector3(-5.3, 2.95, -11.5))
	_build_marble_rail("BanditBridge2Rail", [
		Vector3(-3.5, 2.05, -11.5),
		Vector3(-4.4, 2.25, -11.5),
		Vector3(-5.3, 2.45, -11.5),
	], trigger_timed_bridge2, 7.0, Vector3(-1, 0, 0))

	# 6. Enterable Cutaway Smuggler's Container (X = -12.0..-5.0, Z = -15.9..-11.1, roof at Y = 2.6)
	_build_cutaway_smuggler_container(Vector3(-8.5, 0.0, -13.5))
	Ledge.make(self, Vector3(-10.6, 2.6, -11.5), Vector3(-10.6, 0.0, -8.8), false, 0.75, {"name": "BanditContainerDrop"})
	_chest("fields_bandit_container_chest", Vector3(-6.4, 2.6, -14.8), 0.0, {"item": "watchmans_buckle", "marks": 60})

	# Optional Acoustic Scrap-Bell Distraction in the central courtyard (6.4, 0, -4.6) —
	# ping with a marble from the yard or watchtower to turn nearby patrols for an Ambush!
	_build_scrap_bell(Vector3(6.4, 0.0, -4.6))

	# Suspended Scrap-Metal Alarm Gong / Noise Rig at (-10.5, 0, -1.8) fed by gravity-arc Marble Rail!
	var hatch_open := FieldState.flag("fields_bandit_hatch_open")
	var gong_at := Vector3(-10.5, 0.0, -1.8)
	Props.tbox(self, Vector3(0.22, 3.2, 0.22), gong_at + Vector3(0, 1.6, -1.2), Props.STEEL_DARK, "metal")
	Props.tbox(self, Vector3(0.22, 3.2, 0.22), gong_at + Vector3(0, 1.6, 1.2), Props.STEEL_DARK, "metal")
	Props.tbox(self, Vector3(0.26, 0.24, 2.8), gong_at + Vector3(0, 3.15, 0), Props.STEEL_DARK, "metal")
	# Hanging rusted steel bell plate & stacked empty oil drums beneath it.
	Props.tcyl(self, 0.58, 0.64, 0.16, gong_at + Vector3(0, 2.25, 0), Props.RUST, "rust", Vector3(0, 0, 90), 8, true)
	Props.tcyl(self, 0.36, 0.36, 0.95, gong_at + Vector3(0.2, 0.475, -0.5), Props.RUST_DARK, "rust", Vector3(0, 0, 8), 8)
	Props.tcyl(self, 0.36, 0.36, 0.95, gong_at + Vector3(-0.2, 0.475, 0.5), Props.STEEL_DARK, "metal", Vector3(0, 0, -10), 8)
	_bandit_latch_lamp = Props.glow(self, Vector3(0.32, 0.24, 0.32), gong_at + Vector3(0, 3.38, 0),
			C_CAVE_TEAL if hatch_open else C_AMBER)
	_solid(Vector3(1.2, 2.4, 2.6), gong_at + Vector3(0, 1.2, 0))
	var gong_look := Props.node(self, gong_at + Vector3(1.5, 0.0, 0.0))
	_examine(gong_look, "Inspect", func(f: FieldScene):
		if FieldState.flag("fields_bandit_hatch_open"):
			_ambient(f, [
				["Wyr", "That scrap gong's still ringing. Did the trick—the bunker hatch is wide open.", "wyr"],
			])
		else:
			_ambient(f, [
				["Aurora", "A scrap gong rigged over empty oil drums, with a metal chute leading down from above.", "aurora"],
			]))
	_build_marble_rail("BanditNoiseRail", [
		Vector3(-8.5, 1.85, -8.2),
		Vector3(-9.6, 2.10, -5.0),
		Vector3(-10.5, 2.25, -1.9),
	], func() -> void: _trip_bandit_noise(), 6.5, Vector3(0, 0, 1))

	# --- West Ruined Concrete & Steel Bunker Entrance + Heavy Steel Hatch (-17.5, 0, -7.8) ---
	var b_at := Vector3(-17.5, 0.0, -7.8)
	# Destroyed reinforced concrete bunker pad, sheared blast walls & twisted steel I-beams.
	Props.tbox(self, Vector3(8.6, 0.018, 7.6), b_at + Vector3(0, 0.010, 0), C_CONCRETE.darkened(0.20), "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(8.2, 2.8, 0.9), b_at + Vector3(0, 1.4, -3.5), C_CONCRETE.darkened(0.08), "concrete", Vector3(0, 0, 2), true)
	Props.tbox(self, Vector3(0.9, 2.5, 7.0), b_at + Vector3(-3.9, 1.25, 0), C_CONCRETE.darkened(0.10), "concrete", Vector3(-3, 0, 0), true)
	Props.tbox(self, Vector3(2.8, 1.6, 0.8), b_at + Vector3(2.6, 0.8, -2.6), C_CONCRETE, "concrete", Vector3(0, -18, 8))
	# Twisted salvaged steel girders & rebar sticking out of the shattered concrete roof.
	Props.tbox(self, Vector3(5.6, 0.24, 0.24), b_at + Vector3(-1.2, 2.65, -2.6), Props.RUST_DARK, "rust", Vector3(6, 12, -16))
	Props.tbox(self, Vector3(0.22, 0.22, 4.8), b_at + Vector3(-3.2, 2.45, 0.4), Props.STEEL_DARK, "metal", Vector3(14, -8, 4))
	for rx: float in [-2.8, -1.6, 0.8, 2.4]:
		Props.box(self, Vector3(0.06, 0.85, 0.06), b_at + Vector3(rx, 2.85, -3.5), C_RUST, Vector3(rng.randf_range(-18, 18), 0, rng.randf_range(-18, 18)))
	Props.rubble(self, b_at + Vector3(-2.6, 0.0, 2.8), 2.2, 6, rng, [C_CONCRETE, C_ROCK, Props.RUST_DARK])
	_solid(Vector3(8.4, 3.0, 1.2), b_at + Vector3(0, 1.5, -3.5))
	_solid(Vector3(1.2, 2.8, 7.2), b_at + Vector3(-3.9, 1.4, 0))

	# Heavy Steel Bunker Hatch (X = -17.2, Z = -6.8): bolted shut until the noise distraction opens it!
	var hatch_pos := b_at + Vector3(0.4, 0.03, 0.8)
	Props.tbox(self, Vector3(3.2, 0.34, 2.8), hatch_pos + Vector3(0, 0.17, 0), Props.STEEL_DARK, "metal")
	Props.box(self, Vector3(2.5, 0.36, 2.1), hatch_pos + Vector3(0, 0.18, 0), Color(0.03, 0.035, 0.04))
	_bandit_gate = Props.node(self, hatch_pos + Vector3(0, 0.36, -1.05))
	_bandit_gate.name = "BunkerHatchLid"
	Props.tbox(_bandit_gate, Vector3(2.65, 0.16, 2.25), Vector3(0, 0.08, 1.05), Props.RUST_DARK.lightened(0.08), "metal")
	Props.box(_bandit_gate, Vector3(0.55, 0.12, 0.55), Vector3(0, 0.20, 1.05), Props.STEEL)
	if hatch_open:
		_bandit_gate.rotation_degrees.x = -78.0
	_solid(Vector3(3.2, 0.8, 2.8), hatch_pos + Vector3(0, 0.4, 0))
	# Place interaction nodes along the East, South, and West edges of the hatch
	# so approaching from any open side reliably shows "Enter Bunker" / "Inspect".
	var hatch_cb := func(f: FieldScene):
		if not FieldState.flag("fields_bandit_hatch_open"):
			_ambient(f, [
				["Wyr", "Heavy reinforced steel hatch, bolted from the inside. No way to pry it open quietly.", "wyr"],
				["Aurora", "Something loud enough outside might get them to throw it open.", "aurora"],
			])
			return
		await _enter_bunker_hatch(f)
	for h_off: Vector3 in [Vector3(1.85, 0.0, 0.0), Vector3(0.0, 0.0, 1.65), Vector3(-1.85, 0.0, 0.0)]:
		var hl := Props.node(self, Vector3(hatch_pos.x + h_off.x, 0.0, hatch_pos.z + h_off.z))
		hl.name = "BunkerHatchUse"
		_examine(hl, "Enter Bunker" if hatch_open else "Inspect", hatch_cb)
		_bandit_hatch_looks.append(hl)
	_bandit_gate_look = _bandit_hatch_looks[0]

	# Enterable Cutaway Varnak's Command Shack in the SW corner (-19.5, 0, 10.6),
	# draped with stolen Geldast-blue canvas and housing Varnak's war table & strongbox!
	_build_varnak_command_shack(Vector3(-19.5, 0.0, 10.6))
	_chest("fields_bandit_chief_chest", Vector3(-18.6, 0.0, 12.6), 90.0, {"item": "outlaw_talisman", "marks": 90})

	# Path-First Dead-Corner Sealing (SE, NE behind scaffolding, SW south flank)
	# Keeps Varnak's east ravine boss arena (X=13..24, Z=-2.5..5.5) and rescue lanes clear.
	_build_stockade_barricades(rng)

	# --- Perimeter Framing: Grounded Rocky Hollow Bluffs (leaving East Z = -2.5..+6.5 clear) ---
	for r_edge: Array in [
		[Vector3(-21.5, 0.85, -21.2), Vector3(8.0, 3.4, 4.8)],
		[Vector3(-12.5, 0.90, -21.6), Vector3(8.4, 3.6, 4.8)],
		[Vector3(-3.0, 0.85, -21.6), Vector3(8.4, 3.4, 4.8)],
		[Vector3(6.5, 0.90, -21.6), Vector3(8.4, 3.6, 4.8)],
		[Vector3(16.5, 0.85, -21.2), Vector3(8.4, 3.4, 4.8)],
		[Vector3(-25.8, 0.90, -14.0), Vector3(4.8, 3.6, 8.2)],
		[Vector3(-26.0, 0.95, -4.0), Vector3(5.0, 3.8, 8.4)],
		[Vector3(-26.0, 0.95, 6.0), Vector3(5.0, 3.8, 8.4)],
		[Vector3(-25.6, 0.88, 15.5), Vector3(4.8, 3.5, 8.2)],
		[Vector3(-20.0, 0.85, 21.4), Vector3(8.4, 3.4, 4.8)],
		[Vector3(-10.0, 0.88, 21.6), Vector3(8.6, 3.5, 4.8)],
		[Vector3(0.0, 0.85, 21.6), Vector3(8.6, 3.4, 4.8)],
		[Vector3(10.0, 0.88, 21.6), Vector3(8.6, 3.5, 4.8)],
		[Vector3(20.0, 0.85, 21.2), Vector3(8.4, 3.4, 4.8)],
		[Vector3(25.6, 0.85, -14.5), Vector3(4.8, 3.4, 7.6)],
		[Vector3(25.6, 0.80, -6.5), Vector3(4.6, 3.1, 6.4)],
		[Vector3(25.6, 0.80, 10.5), Vector3(4.6, 3.1, 6.4)],
		[Vector3(25.6, 0.85, 17.5), Vector3(4.8, 3.4, 6.6)],
	]:
		Props.rock(self, Vector3(r_edge[1].x * 1.12, r_edge[1].y * 0.72, r_edge[1].z * 1.12),
				r_edge[0] + Vector3(0, -0.22, 0), C_ROCK.darkened(0.20),
				Vector3(rng.randf_range(-3, 3), rng.randf_range(-10, 10), rng.randf_range(-3, 3)), "rock")
		Props.rock(self, r_edge[1], r_edge[0] + Vector3(0, 0.34, 0), C_ROCK.darkened(rng.randf_range(0.0, 0.14)),
				Vector3(rng.randf_range(-5, 5), rng.randf_range(-14, 14), rng.randf_range(-5, 5)), "rock")
	_solid(Vector3(52.0, 3.4, 2.6), Vector3(0.0, 1.7, -21.6))
	_solid(Vector3(52.0, 3.4, 2.6), Vector3(0.0, 1.7, 21.6))
	_solid(Vector3(2.8, 3.4, 44.0), Vector3(-25.8, 1.7, 0.0))
	_solid(Vector3(2.8, 3.4, 17.0), Vector3(25.6, 1.7, -12.0))
	_solid(Vector3(2.8, 3.4, 16.0), Vector3(25.6, 1.7, 15.0))


func _bandit_tent(at: Vector3, yaw: float, color: Color, sc := 1.0) -> void:
	var t := Props.node(self, at, yaw)
	Props.box(t, Vector3(0.08 * sc, 2.0 * sc, 0.08 * sc), Vector3(0, 1.0 * sc, -1.6 * sc), WOOD_DARK)
	Props.box(t, Vector3(0.08 * sc, 2.0 * sc, 0.08 * sc), Vector3(0, 1.0 * sc, 1.6 * sc), WOOD_DARK)
	Props.tbox(t, Vector3(2.62 * sc, 0.06, 3.4 * sc), Vector3(-0.84 * sc, 1.0 * sc, 0), color, "cloth", Vector3(0, 0, 50), false, true)
	Props.tbox(t, Vector3(2.62 * sc, 0.06, 3.4 * sc), Vector3(0.84 * sc, 1.0 * sc, 0), color.darkened(0.14), "cloth", Vector3(0, 0, -50), false, true)
	Props.box(t, Vector3(0.1 * sc, 0.1 * sc, 3.55 * sc), Vector3(0, 2.0 * sc, 0), WOOD_DARK)
	# Full triangular canvas gables closing both ends cleanly beneath the A-frame (no floating black doorway).
	var gable_mesh := PrismMesh.new()
	gable_mesh.left_to_right = 0.5
	gable_mesh.size = Vector3(3.24 * sc, 1.96 * sc, 0.06)
	var gable_mat := WorldTex.material(color.darkened(0.22), "cloth", false, 0.0, true)
	for gz: float in [-1.54 * sc, 1.54 * sc]:
		var g := MeshInstance3D.new()
		g.mesh = gable_mesh
		g.material_override = gable_mat
		g.position = Vector3(0.0, 0.98 * sc, gz)
		t.add_child(g)
	_solid(Vector3(2.5 * sc, 2.0 * sc, 3.4 * sc), at + Vector3(0, 1.0 * sc, 0), yaw)




## Builds a textured cutaway wall that smoothly fades when the camera looks
## through it at the party walking inside, while keeping solid collision.
func _cutaway_wall(pos: Vector3, size: Vector3, out_dir: Vector3,
		col := C_CONCRETE, tex := "concrete") -> MeshInstance3D:
	var m := Props.tbox(self, size, pos, col, tex, Vector3.ZERO, true)
	m.add_to_group("wall")
	m.set_meta("out", out_dir)
	_solid(size, pos)
	return m


## Angled brushed-steel ricochet deflector plate: banks a marble thrown from an
## elevated vantage into a baffle-shielded target behind cover!
func _build_ricochet_plate(plate_name: String, at: Vector3, yaw_deg: float,
		bank_to: Vector3, on_arrive: Callable, done_flag := "") -> void:
	var root := Props.node(self, at, yaw_deg)
	root.name = plate_name
	var done := done_flag != "" and FieldState.flag(done_flag)
	# Heavy steel stanchion anchored down to the courtyard floor.
	Props.tcyl(self, 0.14, 0.19, at.y - 0.12, Vector3(at.x, (at.y - 0.12) * 0.5, at.z),
			Props.STEEL_DARK, "metal", Vector3.ZERO, 6, true)
	Props.tbox(self, Vector3(0.62, 0.22, 0.62), Vector3(at.x, 0.11, at.z), C_CONCRETE.darkened(0.18), "concrete")
	# Angled mirror-bright brushed-steel deflector shield + amber aim trim.
	Props.tbox(root, Vector3(1.26, 0.92, 0.12), Vector3(0, 0.08, 0), Props.STEEL.lightened(0.24), "metal")
	var top_trim := Props.glow(root, Vector3(1.30, 0.10, 0.16), Vector3(0, 0.50, 0), C_CAVE_TEAL if done else C_AMBER)
	var plate_glow := Props.glow(root, Vector3(1.00, 0.10, 0.16), Vector3(0, -0.34, 0), C_CAVE_TEAL if done else C_AMBER)
	var bank_marker := Props.node(self, bank_to)
	bank_marker.name = plate_name + "_BankTo"
	var target := Props.node(self, at + Vector3(0, 0.05, 0))
	target.name = plate_name + "_Target"
	target.add_to_group("marble_groove")
	target.add_to_group("marble_target")
	target.set_meta("radius", 0.90)
	target.set_meta("reach", 11.5)
	target.set_meta("max_dy", 1.60)
	target.set_meta("bank_node", bank_marker)
	target.set_meta("on_marble_node", func(m: Node3D) -> bool:
		_sound(MineDecor.tone(680.0, 0.10), -6.0)
		var spark := Props.glow(self, Vector3(0.42, 0.42, 0.42), at + Vector3(0, 0.12, 0), C_AMBER)
		var stw := spark.create_tween()
		stw.tween_property(spark, "scale", Vector3(0.05, 0.05, 0.05), 0.24)
		stw.tween_callback(spark.queue_free)
		var hit_pt := to_global(at + Vector3(0, 0.08, 0))
		var end_pt := to_global(bank_to)
		var tw := m.create_tween()
		var t1 := maxf(m.global_position.distance_to(hit_pt) / 11.0, 0.06)
		var t2 := maxf(hit_pt.distance_to(end_pt) / 10.5, 0.16)
		tw.tween_property(m, "global_position", hit_pt, t1)
		tw.tween_callback(func(): _sound(MineDecor.tone(860.0, 0.08), -7.0))
		tw.tween_property(m, "global_position", end_pt, t2)
		tw.tween_callback(func():
			for gm: MeshInstance3D in [top_trim, plate_glow]:
				if gm and is_instance_valid(gm):
					var pmat := gm.material_override as StandardMaterial3D
					if pmat:
						pmat.albedo_color = C_CAVE_TEAL
						pmat.emission = C_CAVE_TEAL
			if on_arrive.is_valid():
				on_arrive.call()
			if is_instance_valid(m):
				m.queue_free())
		return true)


## Timed counterweight steel drawbridge (Bridge 2): stays raised for 8.0 seconds
## when triggered by a marble until Wyr latches the Lock-Pin Lever on the Container.
func _build_bandit_timed_bridge2(top_center: Vector3, size: Vector3, stowed_y: float, lamp_pos: Vector3) -> Callable:
	var locked := FieldState.flag("fields_bandit_bridge_2")
	_bandit_bridge2_top_y = top_center.y
	_bandit_bridge2_stowed_y = stowed_y
	_bandit_bridge2_height = size.y
	var body := StaticBody3D.new()
	body.name = "fields_bandit_bridge_2_Lift"
	body.collision_layer = 1
	body.collision_mask = 0
	var start_top := top_center.y if locked else stowed_y
	body.position = Vector3(top_center.x, start_top - size.y * 0.5, top_center.z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	Props.tbox(body, size, Vector3.ZERO, Props.STEEL_DARK.lightened(0.08), "metal")
	Props.tbox(body, Vector3(size.x - 0.24, 0.04, size.z - 0.24), Vector3(0, size.y * 0.5 + 0.022, 0), WOOD_DARK.lightened(0.06), "wood")
	Props.box(body, Vector3(size.x - 0.16, 0.06, 0.04), Vector3(0, size.y * 0.5 - 0.07, size.z * 0.5 + 0.015), C_AMBER.darkened(0.1))
	Props.box(body, Vector3(size.x - 0.16, 0.06, 0.04), Vector3(0, size.y * 0.5 - 0.07, -size.z * 0.5 - 0.015), C_AMBER.darkened(0.1))
	add_child(body)
	_bandit_bridge2_body = body
	for px: float in [-size.x * 0.36, size.x * 0.36]:
		for pz: float in [-size.z * 0.36, size.z * 0.36]:
			Props.tcyl(self, 0.11, 0.14, top_center.y - 0.16, Vector3(top_center.x + px, (top_center.y - 0.16) * 0.5, top_center.z + pz),
					Props.RUST_DARK, "rust", Vector3.ZERO, 6)
	Props.tbox(self, Vector3(0.55, 0.55, 0.55), lamp_pos + Vector3(0, -0.35, 0), Props.STEEL_DARK, "metal")
	_bandit_bridge2_lamp = Props.glow(self, Vector3(0.30, 0.22, 0.30), lamp_pos, C_CAVE_TEAL if locked else C_AMBER)
	return func() -> void:
		_trigger_timed_bridge2()


func _trigger_timed_bridge2() -> void:
	if _bandit_bridge2_body == null or not is_instance_valid(_bandit_bridge2_body):
		return
	_sound(MineDecor.tone(250.0, 0.22), -8.0)
	_sound(MineDecor.tone(440.0, 0.18), -10.0)
	if _bandit_bridge2_tween and _bandit_bridge2_tween.is_running():
		_bandit_bridge2_tween.kill()
	var target_y := _bandit_bridge2_top_y - _bandit_bridge2_height * 0.5
	_bandit_bridge2_tween = create_tween()
	_bandit_bridge2_tween.tween_property(_bandit_bridge2_body, "position:y", target_y, 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not FieldState.flag("fields_bandit_bridge_2"):
		_bandit_bridge2_timer = 8.0
		if _field:
			_field.show_message("Counterweight raised — it's already slipping back!", 2.4)


func _lower_timed_bridge2() -> void:
	if FieldState.flag("fields_bandit_bridge_2") or _bandit_bridge2_body == null or not is_instance_valid(_bandit_bridge2_body):
		return
	if _bandit_bridge2_lamp and is_instance_valid(_bandit_bridge2_lamp):
		var lmat := _bandit_bridge2_lamp.material_override as StandardMaterial3D
		if lmat:
			lmat.albedo_color = C_AMBER
			lmat.emission = C_AMBER
	_sound(MineDecor.tone(175.0, 0.26), -10.0)
	if _bandit_bridge2_tween and _bandit_bridge2_tween.is_running():
		_bandit_bridge2_tween.kill()
	var low_y := _bandit_bridge2_stowed_y - _bandit_bridge2_height * 0.5
	_bandit_bridge2_tween = create_tween()
	_bandit_bridge2_tween.tween_property(_bandit_bridge2_body, "position:y", low_y, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _lock_bandit_bridge2_and_ladder(f: FieldScene) -> void:
	if FieldState.flag("fields_bandit_bridge_2"):
		_ambient(f, [["Wyr", "The counterweight pin is locked and the shortcut ladder is down.", "wyr"]])
		return
	FieldState.set_flag("fields_bandit_bridge_2")
	_bandit_bridge2_timer = 0.0
	if _bandit_bridge2_body and is_instance_valid(_bandit_bridge2_body):
		if _bandit_bridge2_tween and _bandit_bridge2_tween.is_running():
			_bandit_bridge2_tween.kill()
		_bandit_bridge2_body.position.y = _bandit_bridge2_top_y - _bandit_bridge2_height * 0.5
	for lamp_n: MeshInstance3D in [_bandit_bridge2_lamp, _bandit_lock_lever_lamp]:
		if lamp_n and is_instance_valid(lamp_n):
			var mat := lamp_n.material_override as StandardMaterial3D
			if mat:
				mat.albedo_color = C_CAVE_TEAL
				mat.emission = C_CAVE_TEAL
	if _bandit_container_ladder == null or not is_instance_valid(_bandit_container_ladder):
		_bandit_container_ladder = Ladder.make(self, Vector3(-5.9, 0.0, -11.04), 2.6, 0.0, "wood", {"name": "BanditContainerLadder"})
	if _bandit_lock_lever_look and is_instance_valid(_bandit_lock_lever_look):
		_bandit_lock_lever_look.set_meta("examine", "Inspect")
	_sound(MineDecor.tone(320.0, 0.18), -7.0)
	_sound(MineDecor.tone(520.0, 0.22), -7.0)
	if f:
		f.show_message("Drawbridge locked. Ladder dropped.", 2.4)


## Enterable Cutaway Smuggler's Container (X = -12.0..-5.0, Z = -15.9..-11.1):
## Walk inside through the open south cargo doors (roof dithers via "canopy"),
## or cross the solid corrugated roof deck at Y = 2.6 to reach the gong & chest!
func _build_cutaway_smuggler_container(center: Vector3) -> void:
	var w := 7.0
	var d := 4.8
	var wall_h := 2.42
	var roof_h := 0.18
	var body_col := Color(0.27, 0.36, 0.42).lerp(Props.RUST, 0.26)
	var frame_col := Props.STEEL_DARK.lerp(Props.RUST_DARK, 0.35)
	# Floor plate inside the container (flush above camp dirt).
	Props.tbox(self, Vector3(w - 0.16, 0.04, d - 0.16), center + Vector3(0, 0.02, 0), Props.STEEL_DARK.darkened(0.18), "metal")
	# Solid Back (North), West, and East walls.
	Props.tbox(self, Vector3(w, wall_h, 0.24), center + Vector3(0, wall_h * 0.5, -d * 0.5 + 0.12), body_col, "corrugated", Vector3.ZERO, true)
	_solid(Vector3(w, wall_h, 0.26), center + Vector3(0, wall_h * 0.5, -d * 0.5 + 0.12))
	Props.tbox(self, Vector3(0.24, wall_h, d), center + Vector3(-w * 0.5 + 0.12, wall_h * 0.5, 0), body_col, "corrugated", Vector3.ZERO, true)
	_solid(Vector3(0.26, wall_h, d), center + Vector3(-w * 0.5 + 0.12, wall_h * 0.5, 0))
	Props.tbox(self, Vector3(0.24, wall_h, d), center + Vector3(w * 0.5 - 0.12, wall_h * 0.5, 0), body_col, "corrugated", Vector3.ZERO, true)
	_solid(Vector3(0.26, wall_h, d), center + Vector3(w * 0.5 - 0.12, wall_h * 0.5, 0))
	# Cutaway South Wall split around a wide 2.4 m central double-doorway (X = -9.7..-7.3).
	_cutaway_wall(center + Vector3(-2.35, wall_h * 0.5, d * 0.5 - 0.12), Vector3(2.3, wall_h, 0.24), Vector3(0, 0, 1), body_col, "corrugated")
	_cutaway_wall(center + Vector3(2.35, wall_h * 0.5, d * 0.5 - 0.12), Vector3(2.3, wall_h, 0.24), Vector3(0, 0, 1), body_col, "corrugated")
	# Swung-open corrugated cargo door leaves flanking the entrance.
	Props.tbox(self, Vector3(1.15, wall_h - 0.16, 0.10), center + Vector3(-1.55, wall_h * 0.5, d * 0.5 + 0.52), body_col.darkened(0.08), "corrugated", Vector3(0, 58, 0))
	Props.tbox(self, Vector3(1.15, wall_h - 0.16, 0.10), center + Vector3(1.55, wall_h * 0.5, d * 0.5 + 0.52), body_col.darkened(0.08), "corrugated", Vector3(0, -58, 0))
	# Corner steel frame castings.
	for cx: float in [-w * 0.5 + 0.12, w * 0.5 - 0.12]:
		for cz: float in [-d * 0.5 + 0.12, d * 0.5 - 0.12]:
			Props.tbox(self, Vector3(0.28, wall_h + roof_h, 0.28), center + Vector3(cx, (wall_h + roof_h) * 0.5, cz), frame_col, "metal")
	# Walkable corrugated roof deck at Y = 2.42..2.60 tagged "canopy" so it dithers when walking inside!
	var roof_deck := Props.tbox(self, Vector3(w, roof_h, d), center + Vector3(0, wall_h + roof_h * 0.5, 0), body_col.lightened(0.06), "corrugated")
	roof_deck.name = "SmugglerContainerRoof"
	roof_deck.add_to_group("canopy")
	roof_deck.set_meta("canopy_min_y", wall_h)
	_solid(Vector3(w, roof_h, d), center + Vector3(0, wall_h + roof_h * 0.5, 0))
	# Interior storytelling: stolen Geldast-blue stenciled scholar trunks, sleeping roll & warm lamp.
	Props.tbox(self, Vector3(1.1, 0.72, 0.78), center + Vector3(-2.3, 0.36, -1.4), Color(0.22, 0.34, 0.52), "wood", Vector3(0, 8, 0))
	Props.tbox(self, Vector3(0.95, 0.64, 0.72), center + Vector3(2.1, 0.32, -1.3), WOOD_DARK, "wood", Vector3(0, -12, 0))
	Props.tbox(self, Vector3(0.85, 0.55, 0.65), center + Vector3(2.2, 0.90, -1.35), Color(0.24, 0.36, 0.54), "wood", Vector3(0, 16, 0))
	Props.light(self, center + Vector3(0.0, 2.05, -0.4), Color(1.0, 0.78, 0.44), 1.35, 6.5)
	_solid(Vector3(1.2, 0.9, 0.9), center + Vector3(-2.3, 0.45, -1.4))
	_solid(Vector3(1.1, 1.2, 0.9), center + Vector3(2.15, 0.6, -1.3))
	var ledger := Props.node(self, center + Vector3(-1.3, 0.0, -0.8))
	_examine(ledger, "Read", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "A stolen shipping manifest... stamped with the Geldast Academy seal.", "wyr"],
			["Aurora", "They didn't just rob a supply wagon—Varnak's crew sorted out the survey charts and carried the scholars down into that bunker.", "aurora"],
		]))
	# Roof Lock-Pin Lever at (-5.8, 2.6, -11.9) to permanently lock Bridge 2 & drop the shortcut ladder!
	var locked := FieldState.flag("fields_bandit_bridge_2")
	var lev_pos := Vector3(-5.8, 2.6, -11.9)
	Props.tbox(self, Vector3(0.54, 0.68, 0.48), lev_pos + Vector3(0, 0.34, 0), Props.STEEL_DARK, "metal")
	Props.box(self, Vector3(0.08, 0.56, 0.08), lev_pos + Vector3(0, 0.84, 0), Props.RUST, Vector3(0, 0, -24 if locked else 24))
	_bandit_lock_lever_lamp = Props.glow(self, Vector3(0.24, 0.16, 0.24), lev_pos + Vector3(0, 0.76, 0.18), C_CAVE_TEAL if locked else C_AMBER)
	_bandit_lock_lever_look = Props.node(self, lev_pos + Vector3(-0.65, 0.0, 0.0))
	_bandit_lock_lever_look.name = "BanditBridge2LockLever"
	_examine(_bandit_lock_lever_look, "Inspect" if locked else "Latch Bridge & Drop Ladder", func(f: FieldScene):
		_lock_bandit_bridge2_and_ladder(f))
	if locked:
		_bandit_container_ladder = Ladder.make(self, Vector3(-5.9, 0.0, -11.04), 2.6, 0.0, "wood", {"name": "BanditContainerLadder"})


## Enterable Cutaway Varnak's Command Shack in the SW corner (-19.5, 0, 10.6):
## corrugated iron & timber lean-to draped with stolen Geldast-blue canvas,
## cutaway south/east walls, "canopy" roof, war table & Captain's Strongbox inside.
func _build_varnak_command_shack(center: Vector3) -> void:
	var w := 6.0
	var d := 6.4
	var wall_h := 2.45
	var metal_col := Color(0.42, 0.28, 0.24).lerp(Props.RUST, 0.35)
	Props.tbox(self, Vector3(w - 0.16, 0.04, d - 0.16), center + Vector3(0, 0.02, 0), WOOD_DARK.darkened(0.18), "wood")
	# Solid West & North walls.
	Props.tbox(self, Vector3(0.26, wall_h, d), center + Vector3(-w * 0.5 + 0.13, wall_h * 0.5, 0), metal_col, "corrugated", Vector3.ZERO, true)
	_solid(Vector3(0.28, wall_h, d), center + Vector3(-w * 0.5 + 0.13, wall_h * 0.5, 0))
	Props.tbox(self, Vector3(w, wall_h, 0.26), center + Vector3(0, wall_h * 0.5, -d * 0.5 + 0.13), metal_col, "corrugated", Vector3.ZERO, true)
	_solid(Vector3(w, wall_h, 0.28), center + Vector3(0, wall_h * 0.5, -d * 0.5 + 0.13))
	# Cutaway South wall & split Cutaway East wall leaving a wide 2.6 m entrance facing the yard.
	_cutaway_wall(center + Vector3(0, wall_h * 0.5, d * 0.5 - 0.13), Vector3(w, wall_h, 0.26), Vector3(0, 0, 1), metal_col, "corrugated")
	_cutaway_wall(center + Vector3(w * 0.5 - 0.13, wall_h * 0.5, -2.25), Vector3(0.26, wall_h, 1.9), Vector3(1, 0, 0), metal_col, "corrugated")
	_cutaway_wall(center + Vector3(w * 0.5 - 0.13, wall_h * 0.5, 2.25), Vector3(0.26, wall_h, 1.9), Vector3(1, 0, 0), metal_col, "corrugated")
	# Sloped canopy roof draped with stolen Geldast-blue convoy canvas.
	var roof_holder := Props.node(self, center + Vector3(0, wall_h + 0.12, 0))
	roof_holder.name = "VarnakShackRoof"
	Props.tbox(roof_holder, Vector3(w + 0.55, 0.14, d + 0.55), Vector3.ZERO, Props.RUST_DARK, "corrugated", Vector3(0, 0, -6))
	Props.tbox(roof_holder, Vector3(3.4, 0.08, 3.8), Vector3(0.4, 0.12, -0.3), Color(0.22, 0.34, 0.54), "cloth", Vector3(0, 4, -6))
	roof_holder.add_to_group("canopy")
	roof_holder.set_meta("canopy_min_y", wall_h)
	# Interior war table with stolen Geldast survey map & lantern.
	Props.tbox(self, Vector3(1.65, 0.78, 1.15), center + Vector3(-1.35, 0.39, -1.2), WOOD, "wood")
	Props.box(self, Vector3(1.05, 0.03, 0.72), center + Vector3(-1.35, 0.80, -1.2), Color(0.84, 0.79, 0.66))
	Props.box(self, Vector3(0.18, 0.12, 0.18), center + Vector3(-1.05, 0.86, -1.1), Color(0.75, 0.18, 0.16))
	_solid(Vector3(1.75, 0.9, 1.25), center + Vector3(-1.35, 0.45, -1.2))
	Props.lantern(self, center + Vector3(3.4, 0.0, -2.4), 1.95)
	Props.light(self, center + Vector3(0.0, 2.0, 0.0), Color(1.0, 0.74, 0.40), 1.5, 7.5)
	var map_look := Props.node(self, center + Vector3(-0.3, 0.0, -1.1))
	_examine(map_look, "Inspect", func(f: FieldScene):
		_ambient(f, [
			["Wyr", "Pinned maps of Alidurai Pass and Hallingbough Village—with circles around the windmill and the rockslide.", "wyr"],
			["Aurora", "Varnak timed the ambush for the exact day the southern road closed. No wonder no courier made it back to Geldast.", "aurora"],
		]))


## Acoustic Scrap-Bell Distraction: ping with a marble to clang loudly and
## pull nearby patrol bandits' facing toward the bell for an easy Ambush!
func _build_scrap_bell(at: Vector3) -> void:
	var b := Props.node(self, at)
	b.name = "BanditCampBell"
	Props.tbox(b, Vector3(0.95, 0.72, 0.85), Vector3(0, 0.36, 0), WOOD_DARK, "wood", Vector3(0, 14, 0))
	Props.tbox(b, Vector3(0.16, 2.25, 0.16), Vector3(-0.48, 1.125, 0), WOOD_DARK, "wood")
	Props.tbox(b, Vector3(0.92, 0.14, 0.16), Vector3(-0.08, 2.18, 0), WOOD_DARK, "wood")
	var bell := Props.tcyl(b, 0.34, 0.38, 0.12, Vector3(0.18, 1.65, 0), Props.STEEL.lightened(0.12), "metal", Vector3(90, 0, 0), 8)
	var bell_glow := Props.glow(b, Vector3(0.24, 0.24, 0.18), Vector3(0.18, 1.65, 0), C_AMBER)
	_solid(Vector3(1.2, 2.2, 1.1), at + Vector3(0, 1.1, 0))
	var target := Props.node(self, at + Vector3(0.0, 0.85, 0.0))
	target.name = "BanditCampBell_Target"
	target.add_to_group("marble_plate")
	target.add_to_group("marble_target")
	target.set_meta("radius", 1.05)
	target.set_meta("reach", 12.0)
	target.set_meta("max_dy", 3.2)
	target.set_meta("on_marble", func() -> bool:
		_sound(MineDecor.tone(760.0, 0.28), -5.0)
		_sound(MineDecor.tone(1120.0, 0.18), -9.0)
		if bell and is_instance_valid(bell):
			var sw := bell.create_tween()
			sw.tween_property(bell, "rotation_degrees:z", 22.0, 0.08)
			sw.tween_property(bell, "rotation_degrees:z", -18.0, 0.10)
			sw.tween_property(bell, "rotation_degrees:z", 0.0, 0.12)
		if bell_glow and is_instance_valid(bell_glow):
			var gtw := bell_glow.create_tween()
			gtw.tween_property(bell_glow, "scale", Vector3(1.8, 1.8, 1.8), 0.10)
			gtw.tween_property(bell_glow, "scale", Vector3.ONE, 0.22)
		if _field:
			var world_bell := to_global(at)
			for e in _field.enemies:
				if not is_instance_valid(e) or e.gone:
					continue
				if e.global_position.distance_to(world_bell) <= 11.5:
					var d := world_bell - e.global_position
					e.facing = atan2(-d.x, -d.z)
					e.calm_left = maxf(e.calm_left, 4.5)
		return true)


## Path-First Dead-Corner Sealing for the Hollow Stockade: fills empty SE, NE,
## and SW pockets with stacked felled logs, stolen Geldast canvas lean-tos, and
## spiked log barricades so exploration flows cleanly along active lanes.
func _build_stockade_barricades(rng: RandomNumberGenerator) -> void:
	# SE dead corner (X = 12.0..22.5, Z = 12.0..19.0): stolen Geldast canvas lean-to & log piles.
	var se_lean := Props.node(self, Vector3(17.2, 0.0, 15.6), -22.0)
	for px: float in [-2.6, 2.6]:
		Props.tbox(se_lean, Vector3(0.20, 2.2, 0.20), Vector3(px, 1.1, -1.2), WOOD_DARK, "wood")
		Props.tbox(se_lean, Vector3(0.20, 1.6, 0.20), Vector3(px, 0.8, 1.2), WOOD_DARK, "wood")
	Props.tbox(se_lean, Vector3(5.8, 0.12, 3.0), Vector3(0, 1.92, 0), Color(0.22, 0.34, 0.54), "cloth", Vector3(14, 0, 0))
	Props.tbox(se_lean, Vector3(1.2, 0.85, 0.95), Vector3(-1.3, 0.425, 0.2), WOOD, "wood")
	Props.tbox(se_lean, Vector3(1.1, 0.75, 0.90), Vector3(1.1, 0.375, -0.1), WOOD_DARK, "wood")
	_solid(Vector3(6.2, 2.2, 3.4), Vector3(17.2, 1.1, 15.6), -22.0)
	for log_pos: Vector3 in [Vector3(12.2, 0.34, 16.5), Vector3(13.0, 0.34, 17.2), Vector3(12.6, 0.92, 16.8)]:
		Props.tcyl(self, 0.32, 0.34, 3.6, log_pos, WOOD_DARK, "wood", Vector3(0, rng.randf_range(-12, 12), 90), 7)
	_solid(Vector3(4.0, 1.4, 2.2), Vector3(12.6, 0.7, 16.8))
	# NE dead pocket behind East Entry Scaffolding (X = 18.8..23.5, Z = -17.5..-12.0).
	Props.tbox(self, Vector3(4.2, 1.65, 3.6), Vector3(21.0, 0.825, -15.2), Props.RUST_DARK, "corrugated", Vector3(0, 8, 0))
	Props.tbox(self, Vector3(1.4, 1.1, 1.2), Vector3(19.0, 0.55, -12.6), WOOD, "wood", Vector3(0, -14, 0))
	_solid(Vector3(5.2, 2.0, 5.4), Vector3(20.6, 1.0, -14.6))
	# South-West palisade stakes tightening the lane between the tents and Command Shack.
	for sx: float in [-13.0, -11.4, -9.8]:
		Props.tcyl(self, 0.14, 0.20, 2.1, Vector3(sx, 1.05, 16.2), WOOD_DARK, "wood", Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5)), 6)
	_solid(Vector3(4.4, 2.0, 1.2), Vector3(-11.4, 1.0, 16.2))


## Marble hits the suspended steel alarm gong -> loud metallic clang forces the bandits
## inside the bunker to throw open the steel hatch and bolt out toward the noise!
func _trip_bandit_noise() -> bool:
	if FieldState.flag("fields_bandit_hatch_open"):
		return false
	FieldState.set_flag("fields_bandit_hatch_open")
	if _bandit_latch_lamp and is_instance_valid(_bandit_latch_lamp):
		var mat := _bandit_latch_lamp.material_override as StandardMaterial3D
		if mat:
			mat.albedo_color = C_CAVE_TEAL
			mat.emission = C_CAVE_TEAL
	_sound(MineDecor.tone(320.0, 0.35), -4.0)
	_sound(MineDecor.tone(540.0, 0.28), -6.0)
	if _field:
		_play_hatch_open_cutscene.call_deferred(_field)
	return true


func _play_hatch_open_cutscene(f: FieldScene) -> void:
	await f.scene_begin(true)
	await f._camera_cut_fade(func() -> void:
		f.camera.hold_shot(Vector3(-9.5, 4.8, -1.2), Vector3(-17.0, 1.2, -7.2), 1.0))
	await get_tree().create_timer(0.45).timeout
	# Swing the heavy steel bunker hatch lid open.
	if _bandit_gate and is_instance_valid(_bandit_gate):
		var tw := create_tween()
		tw.tween_property(_bandit_gate, "rotation_degrees:x", -78.0, 0.55)
	_sound(MineDecor.tone(180.0, 0.25), -8.0)
	# Spawn two alarmed bandits bolting out of the hatch toward the ringing gong!
	var b1 := Npc.make(self, {"species": "hyena", "outfit": "vest", "build": "slim", "height": 0.98, "hat": "cap",
			"cloth": Color(0.32, 0.16, 0.14), "cloth2": Color(0.22, 0.20, 0.18)}, Vector3(-16.0, 0.0, -5.8), deg_to_rad(-115.0))
	var b2 := Npc.make(self, {"species": "rat", "outfit": "tunic", "build": "slim", "height": 0.92, "hat": "none",
			"cloth": Color(0.28, 0.20, 0.16), "cloth2": Color(0.18, 0.18, 0.18)}, Vector3(-15.2, 0.0, -6.5), deg_to_rad(-110.0))
	await f.say("Bandit", "What in the—?! Who's ringing the alarm gong?! Come on, check the watchtower!", "gritt", b1, "surprised")
	var run_tw := create_tween().set_parallel(true)
	run_tw.tween_property(b1, "position", Vector3(-6.5, 0.0, -1.5), 1.15)
	run_tw.tween_property(b2, "position", Vector3(-7.5, 0.0, -2.5), 1.15)
	await run_tw.finished
	b1.queue_free()
	b2.queue_free()
	for hl in _bandit_hatch_looks:
		if is_instance_valid(hl):
			hl.set_meta("examine", "Enter Bunker")
	await f.say("Aurora", "They took the bait and left the hatch open. Move before they circle back.", "aurora", null)
	# Automatically move Wyr straight to the open hatch and send them inside into Estar's Floor 5 PoV.
	await f._fade_to(1.0)
	f.place_party(Vector3(-15.0, 0.0, -7.0), deg_to_rad(90.0))
	f.camera.hold_shot(Vector3(-11.8, 3.2, -3.2), Vector3(-16.2, 0.9, -7.0), 0.35)
	await f._fade_to(0.0)
	await _enter_bunker_hatch(f)


func _enter_bunker_hatch(f: FieldScene) -> void:
	if not FieldState.flag("estar_joined"):
		await f.say("Wyr", "The hatch is clear. Going in.", "wyr", f.leader.figure)
		await f.say("Aurora", "Stay quiet once we're underground—no telling how many floors down they're holding the scholars.", "aurora", null)
		FieldState.set_flag("bandit_wyr_entered_bunker")
		FieldState.set_flag("bandit_estar_stealth")
		await f.go_to("res://scenes/field/rooms/bandit_bunker_f5.tscn", "estar_cell", true)
	else:
		await f.go_to("res://scenes/field/rooms/bandit_bunker_f1.tscn", "from_surface", true)


## Bandit Boss Varnak blocks the east ravine exit once Wyr & Estar emerge from the bunker!
func _spawn_cutscene_fighter(scene_path: String, pos: Vector3, yaw: float, display: String, sc := 1.0) -> Combatant:
	var c := (load(scene_path) as PackedScene).instantiate() as Combatant
	c.display_name = display
	c.hide_reach = true
	add_child(c)
	c.position = pos
	c.rotation.y = yaw
	c.scale = Vector3(sc, sc, sc)
	c.remove_from_group("combatants")
	for label in c.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	var area := c.get_node_or_null("AttackRange") as Node3D
	if area:
		area.visible = false
		area.process_mode = Node.PROCESS_MODE_DISABLED
	return c


func _trigger_bandit_boss(f: FieldScene) -> void:
	if _bandit_boss_busy or FieldState.flag("won_bandit_camp_boss"):
		return
	_bandit_boss_busy = true
	await f.scene_begin(true)
	var varnak_mark := Vector3(20.5, 0.0, 1.4)
	var lt_mark := Vector3(20.8, 0.0, 3.4)
	var cut_mark := Vector3(21.2, 0.0, -0.4)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	# Smoothly step Wyr & Estar into a clean confrontation spot if they triggered wide or too close.
	var lpos := f.leader.global_position
	if lpos.x > 18.2 or absf(lpos.z - 2.0) > 2.4:
		await f.walk_party_to(Vector3(17.1, 0.0, 1.8), varnak_mark, 2.8, 0.0)
	else:
		f.face_toward(f.leader, varnak_mark)
		if f.party.size() > 1:
			f.face_toward(f.party[1], lt_mark)
	# Spawn Varnak, his Lieutenant & a Bandit Cutthroat further east in the ravine
	# and dissolve them in smoothly as they stride into view (2v3 boss fight, zero pop).
	var varnak := _spawn_cutscene_fighter(OGRE_SCENE, Vector3(27.4, 0.0, 1.4), deg_to_rad(90.0), "Varnak", 1.12)
	var lt := _spawn_cutscene_fighter(ARCANIST_SCENE, Vector3(28.2, 0.0, 3.4), deg_to_rad(90.0), "Bandit Lieutenant", 1.0)
	var cut := _spawn_cutscene_fighter(GOBLIN_SCENE, Vector3(28.4, 0.0, -0.4), deg_to_rad(90.0), "Bandit Cutthroat", 1.0)
	for b_fig: Combatant in [varnak, lt, cut]:
		Actor.fade(b_fig, 1.0, 0.50)
	if varnak.anim:
		varnak.anim.speed_override = 2.6
	if lt.anim:
		lt.anim.speed_override = 2.9
	if cut.anim:
		cut.anim.speed_override = 3.1
	# 1. Low establishing shot as all three bandits march in from the east ravine.
	f.camera.hold_shot(Vector3(16.6, 0.95, 4.4), Vector3(21.4, 0.55, 1.6), 0.65)
	var walk_tw := create_tween().set_parallel(true)
	walk_tw.tween_property(varnak, "position", varnak_mark, 1.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	walk_tw.tween_property(lt, "position", lt_mark, 1.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	walk_tw.tween_property(cut, "position", cut_mark, 1.80).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await walk_tw.finished
	for b_fig: Combatant in [varnak, lt, cut]:
		if is_instance_valid(b_fig) and b_fig.anim:
			b_fig.anim.speed_override = -1.0
	# 2. Dramatic bottom-to-top tilt pan up Varnak's hulking frame.
	f.camera.hold_shot(Vector3(16.8, 0.85, 3.2), Vector3(20.5, 0.45, 1.4), 0.30)
	await get_tree().create_timer(0.32).timeout
	f.camera.hold_shot(Vector3(16.9, 2.05, 3.1), Vector3(20.5, 2.05, 1.4), 1.05)
	await get_tree().create_timer(1.08).timeout
	# 3. Push/zoom in close on Varnak before he speaks.
	f.camera.hold_shot(Vector3(17.9, 2.05, 2.55), Vector3(20.5, 1.90, 1.4), 0.55)
	await get_tree().create_timer(0.68).timeout
	await f.say("Varnak", "Going somewhere, little Guard? And you brought one of the Academy's purple-coats out of my bunker!", "bandit_boss", varnak)
	# Pull back to the wide confrontation shot for Estar & Wyr's replies.
	f.camera.hold_shot(Vector3(14.5, 3.6, 7.2), Vector3(19.8, 1.4, 2.0), 0.85)
	await f.say("Estar", "I'm an Academy arcanist, not your prisoner, and you're blocking the road back to Hallingbough!", "estar", est_fig, "stern")
	await f.say("Wyr", "Step aside and drop your weapons, or we clear the ravine the hard way.", "wyr", f.leader.figure)
	await f.say("Varnak", "Heh! Boys—burn 'em down!", "bandit_boss", varnak)
	# Keep all three bandits on screen through weapon draw & battle transition.
	await f.start_set_fight([
		{"scene": OGRE_SCENE, "pos": varnak_mark, "facing": deg_to_rad(90.0), "name": "BanditBossVarnak",
			"display": "Bandit Chief Varnak", "boss_flag": true, "hp_mult": 1.75, "scale": 1.12},
		{"scene": ARCANIST_SCENE, "pos": lt_mark, "facing": deg_to_rad(90.0), "name": "BanditLieutenant",
			"display": "Varnak's Lieutenant", "hp_mult": 1.35},
		{"scene": GOBLIN_SCENE, "pos": cut_mark, "facing": deg_to_rad(90.0), "name": "BanditCutthroat",
			"display": "Bandit Cutthroat", "hp_mult": 1.25},
	], {"kind": "bandit_camp_boss", "boss": true, "can_escape": false})


## After defeating Varnak, the bandits scatter; Wyr & Estar bring the scholars & apprentices
## up out of the bunker, and Estar decides to travel with Wyr & Aurora for her Academy thesis!
func _bandit_rescue_ending(f: FieldScene) -> void:
	FieldState.set_flag("bandit_scholars_rescued")
	for e in f.enemies:
		if is_instance_valid(e) and not e.gone:
			e.remove()
	# Place Wyr & Estar facing Varnak with weapons drawn (hold them out until the bandits flee).
	f.keep_drawn = true
	f.place_party(Vector3(17.3, 0.0, 1.8), deg_to_rad(-90.0))
	if f.party.size() > 1:
		f.party[1].place(Vector3(16.7, 0.0, 3.3), deg_to_rad(-82.0))
	for w in f.party:
		if w.figure:
			Actor.sheathe(w.figure, false)
	var varnak := _spawn_cutscene_fighter(OGRE_SCENE, Vector3(20.5, 0.0, 1.4), deg_to_rad(90.0), "Varnak", 1.12)
	var lt := _spawn_cutscene_fighter(ARCANIST_SCENE, Vector3(20.8, 0.0, 3.4), deg_to_rad(90.0), "Bandit Lieutenant", 1.0)
	var cut := _spawn_cutscene_fighter(GOBLIN_SCENE, Vector3(21.2, 0.0, -0.4), deg_to_rad(90.0), "Bandit Cutthroat", 1.0)
	f.camera.hold_shot(Vector3(13.8, 3.5, 7.2), Vector3(19.2, 1.3, 2.0), 0.0)
	await get_tree().process_frame
	await f._fade_to(0.0, 0.35)
	await f.say("Varnak", "Tch—not worth dying over a bunch of bookworms! Fall back, boys! Scatter!", "bandit_boss", varnak)
	# Smooth 180° turn before sprinting out, dissolving smoothly into the east ravine.
	var turn_tw := create_tween().set_parallel(true)
	var flee_yaw := deg_to_rad(-90.0)
	for b_fig: Combatant in [varnak, lt, cut]:
		var dy := wrapf(flee_yaw - b_fig.rotation.y, -PI, PI)
		turn_tw.tween_property(b_fig, "rotation:y", b_fig.rotation.y + dy, 0.24).set_trans(Tween.TRANS_SINE)
	await turn_tw.finished
	if varnak.anim:
		varnak.anim.speed_override = 4.2
	if lt.anim:
		lt.anim.speed_override = 4.6
	if cut.anim:
		cut.anim.speed_override = 4.8
	var flee_tw := create_tween().set_parallel(true)
	flee_tw.tween_property(varnak, "position", Vector3(28.0, 0.0, 1.2), 1.10)
	flee_tw.tween_property(lt, "position", Vector3(28.4, 0.0, 3.2), 1.00)
	flee_tw.tween_property(cut, "position", Vector3(28.6, 0.0, -0.6), 0.98)
	await get_tree().create_timer(0.62).timeout
	for b_fig: Combatant in [varnak, lt, cut]:
		if is_instance_valid(b_fig):
			Actor.fade(b_fig, 0.0, 0.45)
	if flee_tw.is_running():
		await flee_tw.finished
	for b_fig: Combatant in [varnak, lt, cut]:
		if is_instance_valid(b_fig):
			b_fig.queue_free()
	# Bandits are gone: put weapons away cleanly before heading back to the bunker.
	f.keep_drawn = false
	for w in f.party:
		if w.figure and not Actor.is_sheathed(w.figure):
			Actor.draw_weapon(w.figure, false, 0.45)
	await f.say("Wyr", "They're running. Let's head back down into the bunker and free the rest of the caravan.", "wyr", f.leader.figure)
	await f._fade_to(1.0)
	var wyr_pos := Vector3(-13.8, 0.0, -1.2)
	var est_pos := Vector3(-12.4, 0.0, -1.5)
	var party_mid := (wyr_pos + est_pos) * 0.5
	var hal_pos := Vector3(-14.6, 0.0, -3.6)
	var lin_pos := Vector3(-13.2, 0.0, -4.0)
	var talia_pos := Vector3(-15.6, 0.0, -4.6)
	var scholar_mid := (hal_pos + lin_pos) * 0.5
	var yaw_to := func(from: Vector3, to: Vector3) -> float:
		return atan2(-(to.x - from.x), -(to.z - from.z))
	var hal := Npc.make(self, {
		"species": "owl", "outfit": "robe", "build": "slim", "height": 1.0, "hat": "none",
		"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
		"fur": Color(0.58, 0.50, 0.40), "light": Color(0.84, 0.80, 0.72),
	}, hal_pos, yaw_to.call(hal_pos, party_mid))
	var lin := Npc.make(self, {
		"species": "deer", "outfit": "robe", "build": "slim", "height": 0.96, "hat": "none",
		"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
		"fur": Color(0.68, 0.54, 0.38), "light": Color(0.88, 0.82, 0.74),
	}, lin_pos, yaw_to.call(lin_pos, party_mid))
	var talia := Npc.make(self, {
		"species": "cat", "outfit": "robe", "build": "slim", "height": 0.92, "hat": "none",
		"cloth": Color(0.56, 0.28, 0.78), "cloth2": Color(0.34, 0.16, 0.50),
		"fur": Color(0.76, 0.68, 0.58), "light": Color(0.92, 0.88, 0.82),
	}, talia_pos, yaw_to.call(talia_pos, party_mid))
	f.place_party(wyr_pos, yaw_to.call(wyr_pos, scholar_mid))
	if f.party.size() > 1:
		f.party[1].place(est_pos, yaw_to.call(est_pos, scholar_mid))
	for w in f.party:
		if w.figure:
			Actor.sheathe(w.figure, true)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	f.camera.hold_shot(Vector3(-9.5, 3.2, 1.4), Vector3(-14.0, 1.1, -3.2), 0.0)
	await f._fade_to(0.0)
	await f.say("Scholar Hal", "Fresh air at last! Thank you both—we'll gather what's left of our notes and lead the apprentices east to Hallingbough Village until a fresh wagon arrives.", "albert", hal, "happy")
	await f.say("Scholar Lin", "Come along, Estar. Once we're back in Geldast, the Academy will want a full report.", "merlowe", lin)
	await f.say("Estar", "Actually, Scholar Hal... Scholar Lin... I'd like to stay with Wyr for a while!", "estar", est_fig)
	await f.say("Scholar Hal", "Stay out on the frontier? Whatever for?", "albert", hal, "surprised")
	await f.say("Estar", "You both know I need an original field thesis for my blue robes. Wyr is bonded to a live Architect Pensé, Aurora, and they're tracking Old Mind ruins across the south!", "estar", est_fig, "happy")
	await f.say("Scholar Hal", "A bonded Pensé? Estar, I know you've spent half your apprenticeship buried in Old Mind folios, but—", "albert", hal, "surprised")
	await f.say("Aurora", "I'm not sure I love being called a thesis subject, Wyr... though having an arcanist who actually understands Architect circuitry wouldn't hurt.", "aurora", null)
	await f.say("Wyr", "She's real, Scholar, even if only I hear her. Estar held her own out here. If she wants to come, she can.", "wyr", f.leader.figure)
	await f.say("Scholar Hal", "Hmph... stubborn as ever. Very well, Estar—bring us back a thesis worthy of the blue robes, and keep each other alive out there.", "albert", hal, "happy")
	await f._fade_to(1.0)
	hal.queue_free()
	lin.queue_free()
	talia.queue_free()
	await f._fade_to(0.0)
	await f.announce("The kidnapped scholars are safe! *Estar* will continue accompanying Wyr.")


## Arrival cutscene: Wyr spots two bandits slipping inside the destroyed-concrete bunker hatch!
func _bandit_camp_intro(f: FieldScene) -> void:
	var wp := f.leader.global_position
	f.camera.hold_shot(wp + Vector3(-4.2, 2.8, 4.4), wp + Vector3(0.0, 1.1, 0.0), 1.0)
	await f.say("Wyr", "They dug a whole camp into this hollow... and look at that Geldast wagon.", "wyr", f.leader.figure)
	# Pan to the destroyed concrete & steel bunker hatch where two bandits duck inside!
	var b1 := Npc.make(self, {"species": "hyena", "outfit": "vest", "build": "slim", "height": 0.98, "hat": "cap",
			"cloth": Color(0.32, 0.16, 0.14), "cloth2": Color(0.22, 0.20, 0.18)}, Vector3(-13.8, 0.0, -4.8), deg_to_rad(55.0))
	var b2 := Npc.make(self, {"species": "rat", "outfit": "tunic", "build": "slim", "height": 0.92, "hat": "none",
			"cloth": Color(0.28, 0.20, 0.16), "cloth2": Color(0.18, 0.18, 0.18)}, Vector3(-12.6, 0.0, -4.2), deg_to_rad(55.0))
	if _bandit_gate and is_instance_valid(_bandit_gate):
		_bandit_gate.rotation_degrees.x = -75.0
	await f._camera_cut_fade(func() -> void:
		f.camera.hold_shot(Vector3(-8.5, 4.8, 0.2), Vector3(-17.0, 1.2, -7.2), 1.6))
	var tw := create_tween().set_parallel(true)
	tw.tween_property(b1, "position", Vector3(-17.1, 0.0, -7.0), 1.1)
	tw.tween_property(b2, "position", Vector3(-17.1, 0.0, -7.0), 1.35)
	await tw.finished
	b1.queue_free()
	b2.queue_free()
	if _bandit_gate and is_instance_valid(_bandit_gate):
		var close_tw := create_tween()
		close_tw.tween_property(_bandit_gate, "rotation_degrees:x", 0.0, 0.35)
		await close_tw.finished
	_sound(MineDecor.tone(160.0, 0.22), -8.0)
	await f.say("Aurora", "They went down a hatch under that collapsed concrete and bolted it from the inside.", "aurora", null)
	await f.say("Wyr", "That's got to be where they're holding the scholars. If we can make enough noise out here to force them to open that hatch, I can slip inside.", "wyr", f.leader.figure)
	# Glance over at the suspended steel alarm gong & north watchtower container.
	f.camera.hold_shot(Vector3(-3.5, 5.2, 1.5), Vector3(-9.5, 2.2, -6.5), 1.6)
	await f.say("Aurora", "There's an alarm gong rigged over those oil drums. That ought to do it.", "aurora", null)


# --- Helpers -------------------------------------------------------------------

## Builds a walkable elevated platform whose exact collision footprint is `size` topped at
## `top_center.y`, dressed in a distinct low-poly architectural style:
##   "gantry"       — open steel stanchion frame, cross-bracing, bolted walkway deck & hazard lip
##   "crag"         — sculpted multi-layered rock outcrop supporting a flat natural stone cap
##   "vehicles"     — pileup of wrecked pre-war cars & rusted hulls bridged by a timber/scrap deck
##   "container"    — weathered corrugated steel shipping container with ribbed walls & cargo doors
##   "pylon_stump"  — sheared Architects' concrete column with steel collar bands & jutting rebar
##   "masonry_fort" — old frontier stone watchtower base with corner buttresses & timber joists
##   "concrete"     — weathered textured concrete block with foundation plinth & steel corner trim
## Builds a marble-activated salvage lift/drawbridge platform that starts stowed low
## and rises smoothly to `top_center.y` when triggered, persisting via `flag_name`.
func _build_marble_lift(flag_name: String, top_center: Vector3, size: Vector3, stowed_y: float,
		lamp_pos: Vector3, on_raised: Callable, msg: String) -> Callable:
	var raised := FieldState.flag(flag_name)
	var body := StaticBody3D.new()
	body.name = flag_name + "_Lift"
	body.collision_layer = 1
	body.collision_mask = 0
	var start_top := top_center.y if raised else stowed_y
	body.position = Vector3(top_center.x, start_top - size.y * 0.5, top_center.z)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	# Steel frame + plank deck + amber hazard trim (offset proud of steel faces to prevent z-fighting).
	Props.tbox(body, size, Vector3.ZERO, Props.STEEL_DARK.lightened(0.08), "metal")
	Props.tbox(body, Vector3(size.x - 0.24, 0.04, size.z - 0.24), Vector3(0, size.y * 0.5 + 0.022, 0), WOOD_DARK.lightened(0.06), "wood")
	Props.box(body, Vector3(size.x - 0.16, 0.06, 0.04), Vector3(0, size.y * 0.5 - 0.07, size.z * 0.5 + 0.015), C_AMBER.darkened(0.1))
	Props.box(body, Vector3(size.x - 0.16, 0.06, 0.04), Vector3(0, size.y * 0.5 - 0.07, -size.z * 0.5 - 0.015), C_AMBER.darkened(0.1))
	add_child(body)
	# Guide piston posts anchored to the ground so the lift reads mechanically grounded.
	for px: float in [-size.x * 0.36, size.x * 0.36]:
		for pz: float in [-size.z * 0.36, size.z * 0.36]:
			Props.tcyl(self, 0.11, 0.14, top_center.y - 0.16, Vector3(top_center.x + px, (top_center.y - 0.16) * 0.5, top_center.z + pz),
					Props.RUST_DARK, "rust", Vector3.ZERO, 6)
	# Status beacon box at the marble switch endpoint.
	Props.tbox(self, Vector3(0.55, 0.55, 0.55), lamp_pos + Vector3(0, -0.35, 0), Props.STEEL_DARK, "metal")
	var lamp := Props.glow(self, Vector3(0.30, 0.22, 0.30), lamp_pos, C_CAVE_TEAL if raised else C_AMBER)
	if raised and on_raised.is_valid():
		on_raised.call()
	return func() -> void:
		if FieldState.flag(flag_name):
			return
		FieldState.set_flag(flag_name)
		if lamp and is_instance_valid(lamp):
			var mat := lamp.material_override as StandardMaterial3D
			if mat:
				mat.albedo_color = C_CAVE_TEAL
				mat.emission = C_CAVE_TEAL
		_sound(MineDecor.tone(240.0, 0.22), -8.0)
		_sound(MineDecor.tone(420.0, 0.18), -10.0)
		var target_y := top_center.y - size.y * 0.5
		var tw := create_tween()
		tw.tween_property(body, "position:y", target_y, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			if on_raised.is_valid():
				on_raised.call()
			if _field and msg != "":
				_field.show_message(msg, 2.4))


func _platform(top_center: Vector3, size: Vector3, color: Color, style := "concrete") -> void:
	var mid := Vector3(top_center.x, top_center.y - size.y * 0.5, top_center.z)
	_solid(size, mid)
	var root := Props.node(self, Vector3(top_center.x, top_center.y - size.y, top_center.z))
	var w := size.x
	var h := size.y
	var d := size.z
	var rng := RandomNumberGenerator.new()
	rng.seed = int(absf(top_center.x * 73.0 + top_center.z * 137.0 + w * 19.0)) + 17

	match style:
		"gantry":
			# Top bolted steel & concrete walkway deck (0.34m thick) with amber hazard rim.
			Props.tbox(root, Vector3(w, 0.28, d), Vector3(0, h - 0.14, 0), Props.STEEL_DARK.lightened(0.08), "metal")
			Props.tbox(root, Vector3(w - 0.32, 0.05, d - 0.32), Vector3(0, h - 0.015, 0), color, "concrete")
			Props.box(root, Vector3(0.04, 0.10, d - 0.12), Vector3(-w * 0.5 - 0.015, h - 0.10, 0), C_AMBER.darkened(0.18))
			# Corner & mid-span vertical steel I-beam legs + concrete footing pads.
			var leg_h := h - 0.28
			for lx: float in [-w * 0.5 + 0.26, w * 0.5 - 0.26]:
				for lz: float in [-d * 0.5 + 0.26, 0.0, d * 0.5 - 0.26]:
					Props.tbox(root, Vector3(0.24, leg_h, 0.24), Vector3(lx, leg_h * 0.5, lz), Props.STEEL_DARK, "metal")
					Props.tbox(root, Vector3(0.46, 0.20, 0.46), Vector3(lx, 0.10, lz), C_CONCRETE.darkened(0.18), "concrete")
			# Horizontal steel girders & diagonal cross-braces beneath the deck.
			for lz: float in [-d * 0.5 + 0.26, d * 0.5 - 0.26]:
				Props.tbox(root, Vector3(w - 0.4, 0.16, 0.14), Vector3(0, h - 0.36, lz), Props.RUST_DARK, "rust")
				Props.box(root, Vector3(w - 0.6, 0.09, 0.09), Vector3(0, leg_h * 0.5, lz), C_RUST, Vector3(0, 0, 22))
				Props.box(root, Vector3(w - 0.6, 0.09, 0.09), Vector3(0, leg_h * 0.5, lz), C_RUST, Vector3(0, 0, -22))
			for lx: float in [-w * 0.5 + 0.26, w * 0.5 - 0.26]:
				Props.tbox(root, Vector3(0.14, 0.16, d - 0.4), Vector3(lx, h - 0.36, 0), Props.RUST_DARK, "rust")
			# Under-deck steel conduit pipe running lengthwise.
			Props.tcyl(root, 0.14, 0.14, d - 0.5, Vector3(0.0, h - 0.52, 0.0), C_RUST.darkened(0.1), "rust", Vector3(90, 0, 0), 6)

		"crag":
			# Flat natural stone tabletop cap seated cleanly at Y = h.
			Props.tbox(root, Vector3(w * 0.96, 0.26, d * 0.96), Vector3(0, h - 0.13, 0), color.lightened(0.05), "stone")
			# Layered sculpted rock boulders tapering outward toward the cavern floor.
			Props.rock(root, Vector3(w * 1.06, h * 0.92, d * 1.06), Vector3(0, h * 0.44, 0), color.darkened(0.06),
					Vector3(0, rng.randf_range(-12, 12), 0), "rock")
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					Props.rock(root, Vector3(w * 0.56, h * 0.82, d * 0.56),
							Vector3(sx * w * 0.28, h * 0.38, sz * d * 0.28),
							color.darkened(rng.randf_range(0.08, 0.20)),
							Vector3(rng.randf_range(-6, 6), rng.randf_range(-30, 30), rng.randf_range(-6, 6)), "rock")
			# Base talus skirt around the foot of the spire.
			Props.rock(root, Vector3(w * 1.24, 0.72, d * 1.24), Vector3(0, 0.24, 0), color.darkened(0.22),
					Vector3(0, rng.randf_range(-20, 20), 0), "rock")

		"vehicles":
			# Wrecked highway convoy pileup: crushed pre-war cars & rusted hulls wedged together
			# beneath a scavenged timber-plank & corrugated scrap boardwalk deck at Y = h.
			# Lower rubble & dirt embankment anchoring the wrecks.
			Props.tbox(root, Vector3(w * 0.92, 0.46, d * 0.90), Vector3(0, 0.23, 0), Color(0.32, 0.28, 0.23), "dirt")
			# Two lower wrecked cars jammed side-by-side (east-west).
			Props.car(root, Vector3(-1.85, 0.08, -0.75), 84.0, Color(0.46, 0.30, 0.24), rng, true)
			Props.car(root, Vector3(1.85, 0.08, 0.75), -96.0, Color(0.34, 0.40, 0.44), rng, true)
			# Two upper wrecked cars wedged diagonally on top of the lower hulls.
			Props.car(root, Vector3(-1.65, 1.05, 0.85), -82.0, Color(0.48, 0.42, 0.30), rng, true)
			Props.car(root, Vector3(1.65, 1.08, -0.75), 98.0, Color(0.42, 0.34, 0.28), rng, true)
			# Central rusted steel crib & timber support posts holding up the top catwalk planks.
			Props.tbox(root, Vector3(w - 0.7, h - 0.32, d - 1.4), Vector3(0, (h - 0.32) * 0.5, 0), Props.RUST_DARK.darkened(0.18), "rust")
			for px: float in [-w * 0.5 + 0.22, 0.0, w * 0.5 - 0.22]:
				for pz: float in [-d * 0.5 + 0.22, d * 0.5 - 0.22]:
					Props.tbox(root, Vector3(0.20, h - 0.12, 0.20), Vector3(px, (h - 0.12) * 0.5, pz), WOOD_DARK, "wood")
			# Salvaged corrugated scrap & weathered plank boardwalk deck flush at Y = h.
			Props.tbox(root, Vector3(w, 0.18, d), Vector3(0, h - 0.09, 0), Color(0.40, 0.38, 0.35).lerp(Props.RUST, 0.28), "corrugated")
			var plank_n := maxi(int(round(w / 0.85)), 4)
			for i in plank_n:
				var px := -w * 0.5 + (float(i) + 0.5) * (w / float(plank_n))
				Props.tbox(root, Vector3(w / float(plank_n) - 0.06, 0.04, d - 0.24),
						Vector3(px, h - 0.015, rng.randf_range(-0.04, 0.04)),
						WOOD.darkened(rng.randf_range(0.0, 0.18)), "wood")

		"container":
			# Weathered corrugated steel shipping container seated on low concrete piers.
			var body_col := Color(0.27, 0.36, 0.42).lerp(Props.RUST, 0.26)
			var frame_col := Props.STEEL_DARK.lerp(Props.RUST_DARK, 0.35)
			# Low concrete plinth piers under the container corners.
			Props.tbox(root, Vector3(w + 0.16, 0.28, d + 0.16), Vector3(0, 0.14, 0), C_CONCRETE.darkened(0.20), "concrete")
			# Main corrugated steel container shell.
			Props.tbox(root, Vector3(w - 0.12, h - 0.32, d - 0.12), Vector3(0, 0.28 + (h - 0.32) * 0.5, 0), body_col, "corrugated", Vector3.ZERO, true)
			# Heavy corner steel castings & top/bottom perimeter frame rails.
			for cx: float in [-w * 0.5 + 0.12, w * 0.5 - 0.12]:
				for cz: float in [-d * 0.5 + 0.12, d * 0.5 - 0.12]:
					Props.tbox(root, Vector3(0.26, h - 0.24, 0.26), Vector3(cx, 0.24 + (h - 0.24) * 0.5, cz), frame_col, "metal")
			for cz: float in [-d * 0.5 + 0.10, d * 0.5 - 0.10]:
				Props.tbox(root, Vector3(w, 0.20, 0.22), Vector3(0, h - 0.10, cz), frame_col, "metal")
				Props.tbox(root, Vector3(w, 0.18, 0.22), Vector3(0, 0.34, cz), frame_col, "metal")
			for cx: float in [-w * 0.5 + 0.10, w * 0.5 - 0.10]:
				Props.tbox(root, Vector3(0.22, 0.20, d), Vector3(cx, h - 0.10, 0), frame_col, "metal")
			# Raised vertical ribs along the front & back faces + recessed cargo door locking bars on south face.
			for ri in range(-3, 4):
				var rx := float(ri) * (w * 0.125)
				Props.box(root, Vector3(0.10, h - 0.64, 0.08), Vector3(rx, 0.30 + (h - 0.30) * 0.5, d * 0.5 - 0.03), body_col.darkened(0.14))
				Props.box(root, Vector3(0.10, h - 0.64, 0.08), Vector3(rx, 0.30 + (h - 0.30) * 0.5, -d * 0.5 + 0.03), body_col.darkened(0.14))
			# Vertical steel door lock rods & painted warning stripe on the south face.
			for bx: float in [-0.35, 0.35]:
				Props.box(root, Vector3(0.06, h - 0.70, 0.09), Vector3(bx, h * 0.52, d * 0.5 + 0.01), Props.STEEL)
			Props.box(root, Vector3(w * 0.65, 0.18, 0.05), Vector3(0, h - 0.44, d * 0.5 + 0.01), C_AMBER.darkened(0.22))
			# Walkable corrugated roof deck flush at Y = h.
			Props.tbox(root, Vector3(w - 0.22, 0.05, d - 0.22), Vector3(0, h - 0.02, 0), body_col.lightened(0.06), "corrugated")

		"pylon_stump":
			# Sheared Architects' concrete relay strut with dark steel bands & exposed rebar.
			Props.tbox(root, Vector3(w * 1.18, 0.34, d * 1.18), Vector3(0, 0.17, 0), C_CONCRETE.darkened(0.22), "concrete")
			Props.tbox(root, Vector3(w * 0.90, h - 0.20, d * 0.90), Vector3(0, (h - 0.20) * 0.5, 0), C_CONCRETE.darkened(0.06), "concrete", Vector3.ZERO, true)
			Props.tbox(root, Vector3(w * 1.02, 0.24, d * 1.02), Vector3(0, h - 0.12, 0), Props.STEEL_DARK, "metal")
			Props.tbox(root, Vector3(w * 0.98, 0.18, d * 0.98), Vector3(0, h * 0.48, 0), C_RUST, "rust")
			for rx: float in [-w * 0.38, w * 0.38]:
				for rz: float in [-d * 0.38, d * 0.38]:
					Props.box(root, Vector3(0.06, 0.38, 0.06), Vector3(rx, h + 0.06, rz), C_RUST, Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-16, 16)))

		"masonry_fort":
			# Old frontier stone watchtower ruin: weathered stone blockwork, thick corner buttresses,
			# timber beam joists, a boarded-up south archway niche, and mossy stone/turf parapet top.
			var stone_col := color.lightened(0.04)
			Props.tbox(root, Vector3(w + 0.28, 0.38, d + 0.28), Vector3(0, 0.19, 0), stone_col.darkened(0.18), "stone")
			Props.tbox(root, Vector3(w - 0.16, h - 0.24, d - 0.16), Vector3(0, (h - 0.24) * 0.5, 0), stone_col, "stone", Vector3.ZERO, true)
			# Heavy stone coping slab & recessed turf cap at Y = h.
			Props.tbox(root, Vector3(w + 0.12, 0.24, d + 0.12), Vector3(0, h - 0.12, 0), C_CONCRETE.darkened(0.08), "concrete")
			Props.tbox(root, Vector3(w - 0.55, 0.04, d - 0.55), Vector3(0, h - 0.012, 0), C_GRASS.darkened(0.04), "grass")
			# Corner stone pilasters / buttresses grounding the ruin.
			for bx: float in [-w * 0.5 + 0.26, w * 0.5 - 0.26]:
				for bz: float in [-d * 0.5 + 0.26, d * 0.5 - 0.26]:
					Props.tbox(root, Vector3(0.72, h - 0.18, 0.72), Vector3(bx, (h - 0.18) * 0.5, bz), stone_col.darkened(0.12), "stone")
			# Weathered timber floor joists poking out just under the coping slab.
			var joist_n := maxi(int(round(w / 2.2)), 2)
			for j in joist_n:
				var jx := -w * 0.36 + float(j) * (w * 0.72 / maxf(float(joist_n - 1), 1.0))
				Props.tbox(root, Vector3(0.22, 0.22, d + 0.42), Vector3(jx, h - 0.36, 0), WOOD_DARK, "wood")
			# Boarded-up recessed stone doorway niche on the south face (for wider ruins).
			if w >= 6.5:
				Props.tbox(root, Vector3(2.1, 1.85, 0.22), Vector3(1.6, 0.925, d * 0.5 - 0.02), C_CONCRETE.darkened(0.18), "concrete")
				Props.box(root, Vector3(1.55, 1.55, 0.18), Vector3(1.6, 0.80, d * 0.5 + 0.03), Color(0.09, 0.08, 0.08))
				Props.tbox(root, Vector3(1.75, 0.20, 0.10), Vector3(1.6, 1.08, d * 0.5 + 0.11), WOOD, "wood", Vector3(0, 0, 8))
				Props.tbox(root, Vector3(1.75, 0.20, 0.10), Vector3(1.6, 0.55, d * 0.5 + 0.11), WOOD_DARK, "wood", Vector3(0, 0, -6))

		_:
			# Default weathered concrete block with plinth & steel corner trim.
			Props.tbox(root, Vector3(w + 0.14, 0.26, d + 0.14), Vector3(0, 0.13, 0), color.darkened(0.18), "concrete")
			Props.tbox(root, Vector3(w, h, d), Vector3(0, h * 0.5, 0), color, "concrete", Vector3.ZERO, true)
			Props.tbox(root, Vector3(w + 0.08, 0.14, d + 0.08), Vector3(0, h - 0.07, 0), Props.STEEL_DARK, "metal")
