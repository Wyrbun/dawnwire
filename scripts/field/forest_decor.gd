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
var _cistern_plug: Node3D = null
var _cistern_plug_solid: CSGBox3D = null
var _cistern_gate: Node3D = null
var _cistern_gate_solid: CSGBox3D = null
var _sky_girder: Node3D = null
var _sky_bridge: Node3D = null
var _sky_bridge_solid: CSGBox3D = null
var _sky_gap_blocker: CSGBox3D = null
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
			if not _transport_stop.is_empty() and await TransportService.play_arrival_if_pending(f, _transport_stop):
				return
			if FieldState.flag("won_tahba_duel") and not FieldState.flag("won_forest_tahba"):
				await _play_tahba_aftermath(f)
			elif not FieldState.flag("won_forest_tahba") and not _tahba_busy:
				await _play_tahba_intro_and_duel(f)
		"pipes":
			if not FieldState.flag("forest_pipes_seen"):
				FieldState.set_flag("forest_pipes_seen")
				f.chatter([
					[f.leader.figure, "An apartment block punched straight down into the storm mains."],
				])
		"lift_room":
			if not FieldState.flag("forest_lift_seen"):
				FieldState.set_flag("forest_lift_seen")
				f.chatter([
					[f.party[1].figure if f.party.size() > 1 else f.leader.figure, "An old elevator machine room! Look at that cable rig on the workbench."],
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
func _platform(pos: Vector3, size: Vector3, color := C_CONCRETE_PALE) -> void:
	var top_y := pos.y + size.y * 0.5
	Props.tbox(self, size, pos, color, "concrete")
	var b := CSGBox3D.new()
	b.size = size
	b.position = pos
	b.use_collision = true
	b.visible = false
	add_child(b)
	if top_y > 0.6:
		var col_h := maxf(pos.y - size.y * 0.5, 0.2)
		for sx: float in [-size.x * 0.40, size.x * 0.40]:
			for sz: float in [-size.z * 0.40, size.z * 0.40]:
				Props.tbox(self, Vector3(0.38, col_h, 0.38), Vector3(pos.x + sx, col_h * 0.5, pos.z + sz), C_CONCRETE_DARK, "concrete")


## Concrete storm-pipe arch rib framing underground tunnel corridors.
func _pipe_rib(pos: Vector3, span_x: float, height: float, yaw := 0.0) -> void:
	var r := Props.node(self, pos, yaw)
	Props.tbox(r, Vector3(0.65, height, 0.72), Vector3(-span_x * 0.5, height * 0.5, 0.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.tbox(r, Vector3(0.65, height, 0.72), Vector3(span_x * 0.5, height * 0.5, 0.0), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.tbox(r, Vector3(span_x + 0.65, 0.68, 0.78), Vector3(0.0, height + 0.2, 0.0), C_CONCRETE, "concrete")
	Props.tbox(r, Vector3(0.55, 0.55, 0.70), Vector3(-span_x * 0.5 + 0.45, height - 0.35, 0.0), C_CONCRETE_DARK, "concrete", Vector3(0.0, 0.0, 45.0))
	Props.tbox(r, Vector3(0.55, 0.55, 0.70), Vector3(span_x * 0.5 - 0.45, height - 0.35, 0.0), C_CONCRETE_DARK, "concrete", Vector3(0.0, 0.0, -45.0))


## Builds a visible brass-ringed Winch-Hook anchor node in the "winch_anchor" group.
func _winch_anchor(anchor_pos: Vector3, anchor_kind: String, zip_to := Vector3.ZERO, on_winch := Callable(), reach := 11.5) -> Node3D:
	var a := Props.node(self, anchor_pos)
	a.name = "WinchAnchor"
	Props.tbox(a, Vector3(0.32, 0.52, 0.32), Vector3(0.0, -0.18, 0.0), C_STEEL, "metal")
	Props.cyl(a, 0.24, 0.24, 0.12, Vector3(0.0, 0.10, 0.0), C_GOLD, Vector3(90.0, 0.0, 0.0), 8)
	Props.glow(a, Vector3(0.18, 0.18, 0.18), Vector3(0.0, 0.10, 0.0), C_GOLD)
	a.add_to_group("winch_anchor")
	a.set_meta("kind", anchor_kind)
	a.set_meta("reach", reach)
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


## Builds one of the 3 far-away Winch-Hook Overlook Relays that unseal the
## final rooftop plaza (Tahba's arena). Pulling the brass anchor flips its
## beacon from crimson to bright teal and updates the 3-lamp seal counter.
func _overlook_relay(base_pos: Vector3, flag_name: String, label: String, reach := 11.0) -> Node3D:
	var done := FieldState.flag(flag_name)
	var tower := Props.node(self, base_pos)
	tower.name = "OverlookRelay_" + flag_name
	Props.tbox(tower, Vector3(0.75, 1.35, 0.75), Vector3(0.0, 0.675, 0.0), C_STEEL, "metal")
	Props.cyl(tower, 0.16, 0.22, 0.95, Vector3(0.0, 1.75, 0.0), C_CONCRETE_DARK, Vector3.ZERO, 8)
	var lamp := Props.glow(tower, Vector3(0.38, 0.38, 0.38), Vector3(0.0, 2.35, 0.0), C_TEAL if done else C_SEAL_LOCKED)
	_solid_box(Vector3(0.85, 2.2, 0.85), base_pos + Vector3(0.0, 1.1, 0.0))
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
			f.show_message("%s released! Overlook Seals: %d / 3." % [label, count], 4.0), reach)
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
# ROOM 1 — FOREST TRAILHEAD (Outer Concrete Jungle)
# =============================================================================
func _build_trailhead(rng: RandomNumberGenerator) -> void:
	Props.tbox(self, Vector3(5.6, 0.02, 16.0), Vector3(0.0, 0.01, 13.0), C_DIRT, "dirt")
	Props.tbox(self, Vector3(7.4, 0.02, 26.0), Vector3(0.0, 0.014, -7.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(5.0, 0.016, 12.0), Vector3(9.0, 0.008, -2.0), C_CONCRETE_DARK, "concrete")
	_ruined_tower(Vector3(-15.5, 0.0, 10.5), Vector3(8.0, 6.2, 7.5), 8.0, rng)
	_ruined_tower(Vector3(15.5, 0.0, 11.0), Vector3(8.5, 5.4, 7.0), -6.0, rng)
	_ruined_tower(Vector3(-16.0, 0.0, -11.5), Vector3(8.5, 7.4, 8.5), -5.0, rng)
	_ruined_tower(Vector3(16.0, 0.0, -11.0), Vector3(8.2, 6.8, 8.0), 7.0, rng)
	_sparse_tree(Vector3(-7.5, 0.0, 12.0), 4.6)
	_sparse_tree(Vector3(9.5, 0.0, -14.5), 4.2)
	Props.tbox(self, Vector3(11.0, 1.05, 1.15), Vector3(1.0, 0.525, 2.5), C_CONCRETE, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(11.0, 1.05, 1.15), Vector3(1.0, 0.525, 2.5))
	FieldLedge.make(self, Vector3(0.0, 0.0, 4.0), Vector3(0.0, 0.0, 1.0), true)
	# --- Elevated West Balcony (Y = 2.4): Winch-Hook backtracking for treasure + Overlook Relay #1 ---
	_platform(Vector3(-10.5, 2.15, -1.5), Vector3(6.8, 0.5, 7.2), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-7.4, 2.75, -1.5), "zip", Vector3(-9.2, 2.4, -1.5), Callable(), 12.0)
	FieldLedge.make(self, Vector3(-7.8, 2.4, 1.8), Vector3(-5.2, 0.0, 2.2), false)
	_chest("forest_trailhead_balcony_chest", Vector3(-11.8, 2.4, -2.4), 90.0, {"marks": 160, "pouch": {"Potion": 1}})
	_overlook_relay(Vector3(-12.2, 2.4, 0.6), "forest_relay_1", "Trailhead Relay (1/3)", 10.5)

	# --- First-Pass Apartment Platforming: East Slab -> Center Overpass -> Release North Roadblock ---
	_platform(Vector3(11.6, 2.15, -0.8), Vector3(5.4, 0.5, 7.2), C_CONCRETE_PALE)
	FieldLadder.make(self, Vector3(8.9, 0.0, 0.8), 2.4, -90.0, "steel")
	_platform(Vector3(4.2, 2.15, -1.5), Vector3(4.4, 0.5, 4.2), C_CONCRETE)
	FieldLedge.make(self, Vector3(9.6, 2.4, -1.5), Vector3(5.7, 2.4, -1.5), true)
	FieldLedge.make(self, Vector3(4.2, 2.4, -3.4), Vector3(4.2, 0.0, -5.4), false)
	# Manual Roadblock Crank on the Center Overpass.
	var crank_pos := Vector3(3.6, 2.4, -2.2)
	Props.tbox(self, Vector3(0.55, 0.95, 0.55), crank_pos + Vector3(0.0, 0.475, 0.0), C_STEEL, "metal")
	var crank_led := Props.glow(self, Vector3(0.22, 0.22, 0.22), crank_pos + Vector3(0.0, 1.05, 0.0),
			C_TEAL if FieldState.flag("forest_trailhead_gate_open") else C_GOLD)
	_solid_box(Vector3(0.65, 1.1, 0.65), crank_pos + Vector3(0.0, 0.55, 0.0))
	var crank_use := Props.node(self, crank_pos + Vector3(0.0, 0.0, 0.85))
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

	# --- North Roadblock Gate framing Door_courtyard (lifted by the Overpass crank) ---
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


# =============================================================================
# ROOM 2 — COLLAPSED COURTYARD (Central Hub + Save Terminal #1)
# =============================================================================
func _build_courtyard(rng: RandomNumberGenerator) -> void:
	Props.tbox(self, Vector3(26.0, 0.02, 26.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(8.0, 0.02, 16.0), Vector3(0.0, 0.014, 16.0), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(16.0, 0.02, 7.0), Vector3(-16.0, 0.014, 0.0), C_CONCRETE, "concrete")
	Props.tcyl(self, 3.2, 3.4, 0.55, Vector3(0.0, 0.275, 0.0), C_CONCRETE_PALE, "concrete", Vector3.ZERO, 10)
	_solid_box(Vector3(5.6, 1.0, 5.6), Vector3(0.0, 0.5, 0.0))
	_sparse_tree(Vector3(0.0, 0.45, 0.0), 5.2)
	_forest_terminal(Vector3(4.6, 0.0, 2.2), -25.0, "EREMERTH 01")
	_ruined_tower(Vector3(-17.5, 0.0, -16.5), Vector3(9.5, 7.6, 9.0), 4.0, rng)
	_ruined_tower(Vector3(17.5, 0.0, -16.5), Vector3(9.5, 8.0, 9.0), -5.0, rng)
	_ruined_tower(Vector3(-17.5, 0.0, 16.0), Vector3(9.0, 6.4, 8.5), -3.0, rng)
	_ruined_tower(Vector3(17.5, 0.0, 16.0), Vector3(9.0, 6.8, 8.5), 6.0, rng)
	# --- West Storm-Drain Tunnel Arch & Flood Grate (opened from NW Overlook Slab) ---
	_pipe_rib(Vector3(-20.0, 0.0, 0.0), 6.2, 4.2, 90.0)
	_court_grate = Props.node(self, Vector3(-20.0, 0.0, 0.0))
	Props.tbox(_court_grate, Vector3(0.55, 3.8, 5.8), Vector3(0.0, 1.9, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_court_grate_solid = _solid_box(Vector3(0.65, 3.8, 6.0), Vector3(-20.0, 1.9, 0.0))
	if FieldState.flag("forest_courtyard_pipes_open"):
		_open_courtyard_grate(false)
	Props.lantern(self, Vector3(-18.2, 0.0, -3.4), 2.1)

	# --- First-Pass Platforming: West-North Landing -> NW Overlook Slab -> Drain Valve ---
	_platform(Vector3(-14.2, 2.15, -7.5), Vector3(5.4, 0.5, 5.6), C_CONCRETE_PALE)
	FieldLadder.make(self, Vector3(-11.5, 0.0, -7.5), 2.4, 90.0, "steel")
	_platform(Vector3(-7.6, 2.15, -14.5), Vector3(6.2, 0.5, 5.0), C_CONCRETE)
	FieldLedge.make(self, Vector3(-12.2, 2.4, -9.6), Vector3(-9.8, 2.4, -12.7), true)
	FieldLedge.make(self, Vector3(-4.8, 2.4, -14.5), Vector3(-2.6, 0.0, -14.5), false)
	var valve_pos := Vector3(-7.6, 2.4, -15.4)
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

	# --- West-North Cistern Shortcut Arch (unlocked from Sub-Cellar Cistern) ---
	_pipe_rib(Vector3(-20.0, 0.0, -10.5), 5.6, 4.0, 90.0)
	_court_cistern_gate = Props.node(self, Vector3(-20.0, 0.0, -10.5))
	Props.tbox(_court_cistern_gate, Vector3(0.55, 3.6, 5.2), Vector3(0.0, 1.8, 0.0), C_STEEL, "corrugated", Vector3.ZERO, true)
	_court_cistern_gate_solid = _solid_box(Vector3(0.65, 3.6, 5.4), Vector3(-20.0, 1.8, -10.5))
	if FieldState.flag("forest_cistern_shortcut_open"):
		_court_cistern_gate_solid.use_collision = false
		_court_cistern_gate.position.y = 3.5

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

	# --- Elevated East Balcony (Y = 2.6): Winch-Hook backtracking for Relay #2 + treasure ---
	_platform(Vector3(17.5, 2.35, 0.0), Vector3(6.8, 0.5, 9.0), C_CONCRETE_PALE)
	_winch_anchor(Vector3(14.4, 2.95, 0.0), "zip", Vector3(16.2, 2.6, 0.0), Callable(), 12.0)
	FieldLedge.make(self, Vector3(14.5, 2.6, 3.6), Vector3(12.2, 0.0, 3.6), false)
	_overlook_relay(Vector3(19.0, 2.6, -1.8), "forest_relay_2", "Courtyard Relay (2/3)", 10.5)
	_chest("forest_courtyard_east_balcony_chest", Vector3(18.6, 2.6, 2.2), -90.0, {"marks": 180, "pouch": {"Potion": 1}})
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
# ROOM 3 — SUNKEN MAINLINE (Underground Storm Pipes + Marble Bag Puzzle)
# =============================================================================
func _build_pipes() -> void:
	Props.tbox(self, Vector3(44.0, 0.02, 8.6), Vector3(0.0, 0.01, 2.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(8.6, 0.02, 22.0), Vector3(-2.0, 0.014, -7.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(40.0, 0.016, 1.6), Vector3(0.0, 0.018, 6.2), C_WATER, "metal")
	Props.tbox(self, Vector3(1.6, 0.016, 18.0), Vector3(-6.4, 0.018, -8.0), C_WATER, "metal")
	for px: float in [-14.0, -6.0, 6.0, 14.0]:
		_pipe_rib(Vector3(px, 0.0, 2.0), 8.8, 4.4, 90.0)
		Props.light(self, Vector3(px, 3.4, 2.0), Color(0.75, 0.88, 0.86), 1.0, 11.0)
	for pz: float in [-6.0, -13.0]:
		_pipe_rib(Vector3(-2.0, 0.0, pz), 8.2, 4.4, 0.0)
		Props.light(self, Vector3(-2.0, 3.4, pz), Color(0.75, 0.88, 0.86), 1.0, 10.5)
	_solid_box(Vector3(16.0, 4.6, 16.0), Vector3(13.5, 2.3, -10.5))
	Props.tbox(self, Vector3(16.0, 4.6, 16.0), Vector3(13.5, 2.3, -10.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(14.0, 4.6, 16.0), Vector3(-15.5, 2.3, -10.5))
	Props.tbox(self, Vector3(14.0, 4.6, 16.0), Vector3(-15.5, 2.3, -10.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	for bx in range(-2, 5):
		Props.cyl(self, 0.07, 0.07, 3.2, Vector3(float(bx), 1.6, 7.2), C_RUST, Vector3.ZERO, 6)
	_solid_box(Vector3(6.8, 3.2, 0.45), Vector3(1.0, 1.6, 7.2))
	Props.tbox(self, Vector3(8.0, 0.02, 7.0), Vector3(1.0, 0.012, 11.0), C_CONCRETE, "concrete")
	Props.tbox(self, Vector3(0.7, 3.6, 8.0), Vector3(-3.0, 1.8, 11.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(0.7, 3.6, 8.0), Vector3(5.0, 1.8, 11.2), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.light(self, Vector3(1.0, 2.4, 11.2), C_TEAL, 1.1, 7.5)
	var plate_pos := Vector3(1.0, 0.02, 11.6)
	Props.cyl(self, 0.58, 0.62, 0.08, plate_pos, C_STEEL, Vector3.ZERO, 10)
	var plate_glow := Props.glow(self, Vector3(0.55, 0.05, 0.55), plate_pos + Vector3(0.0, 0.05, 0.0), C_TEAL)
	var plate_node := Props.node(self, plate_pos)
	plate_node.name = "PipesMarblePlate"
	plate_node.add_to_group("marble_plate")
	plate_node.add_to_group("marble_target")
	plate_node.set_meta("radius", 0.68)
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
# ROOM 4 — FLOODED JUNCTION (Multi-Level Cistern + Ladder + Teased Winch-Hook Gap)
# =============================================================================
func _build_junction(rng: RandomNumberGenerator) -> void:
	Props.tbox(self, Vector3(42.0, 0.02, 38.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(6.5, 0.016, 26.0), Vector3(2.0, 0.018, 0.0), C_WATER, "metal")
	Props.light(self, Vector3(0.0, 7.5, 0.0), Color(0.84, 0.90, 0.96), 1.9, 20.0)
	_ruined_tower(Vector3(-17.5, 0.0, 14.5), Vector3(8.5, 6.5, 8.0), 6.0, rng)
	_ruined_tower(Vector3(17.5, 0.0, 14.5), Vector3(8.5, 7.0, 8.0), -8.0, rng)
	_ruined_tower(Vector3(17.5, 0.0, -14.5), Vector3(8.5, 7.2, 8.0), 4.0, rng)
	_platform(Vector3(-12.5, 2.15, -9.0), Vector3(11.0, 0.5, 11.0), C_CONCRETE_PALE)
	FieldLadder.make(self, Vector3(-7.0, 0.0, -9.0), 2.4, 90.0, "steel")
	FieldLedge.make(self, Vector3(-11.0, 2.4, -3.8), Vector3(-11.0, 0.0, -1.6), false)
	_platform(Vector3(-19.5, 0.85, -9.0), Vector3(5.0, 0.5, 5.5), C_CONCRETE)
	FieldLedge.make(self, Vector3(-17.2, 2.4, -9.0), Vector3(-18.8, 1.1, -9.0), true)
	FieldLedge.make(self, Vector3(-19.5, 1.1, -6.5), Vector3(-19.5, 0.0, -4.4), true)
	_platform(Vector3(8.5, 2.15, -9.0), Vector3(7.4, 0.5, 7.6), C_CONCRETE_PALE)
	_winch_anchor(Vector3(5.1, 2.75, -9.0), "zip", Vector3(6.8, 2.4, -9.0), Callable(), 12.5)
	_winch_anchor(Vector3(-7.2, 2.75, -9.0), "zip", Vector3(-8.8, 2.4, -9.0), Callable(), 12.5)
	FieldLedge.make(self, Vector3(8.5, 2.4, -5.4), Vector3(8.5, 0.0, -3.2), false)
	_chest("forest_junction_ne_chest", Vector3(9.8, 2.4, -10.4), -45.0, {"marks": 220, "pouch": {"Potion": 1}})
	_overlook_relay(Vector3(10.4, 2.4, -7.0), "forest_relay_3", "Junction Relay (3/3)", 10.5)
	_pipe_rib(Vector3(0.0, 0.0, 17.5), 7.2, 4.2, 0.0)
	_pipe_rib(Vector3(0.0, 0.0, -17.8), 7.2, 4.2, 0.0)
	_pipe_rib(Vector3(-19.8, 0.0, -1.5), 6.2, 4.2, 90.0)
	Props.lantern(self, Vector3(-17.8, 0.0, -4.2), 2.1)


# =============================================================================
# ROOM 5 — LIFT MAINTENANCE ROOM (Salvage the Winch-Hook!)
# =============================================================================
func _build_lift_room() -> void:
	Props.tbox(self, Vector3(30.0, 0.02, 28.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "metal")
	Props.light(self, Vector3(0.0, 4.2, 0.0), Color(0.95, 0.84, 0.62), 1.35, 16.0)
	Props.light(self, Vector3(-7.5, 3.0, -4.0), C_GOLD, 1.0, 9.0)
	for dz: float in [-4.5, 4.5]:
		Props.tbox(self, Vector3(3.2, 0.8, 3.6), Vector3(-11.5, 0.4, dz), C_CONCRETE, "concrete")
		Props.tcyl(self, 1.25, 1.25, 2.6, Vector3(-11.5, 1.95, dz), C_RUST, "rust", Vector3(0.0, 0.0, 90.0), 10)
		_solid_box(Vector3(3.4, 3.2, 3.8), Vector3(-11.5, 1.6, dz))
	var bench_pos := Vector3(-4.0, 0.0, -2.5)
	Props.tbox(self, Vector3(2.8, 0.92, 1.3), bench_pos + Vector3(0.0, 0.46, 0.0), C_STEEL, "metal")
	_solid_box(Vector3(2.9, 1.2, 1.4), bench_pos + Vector3(0.0, 0.6, 0.0))
	if not FieldState.flag("forest_winch_found"):
		_winch_bench_prop = Props.node(self, bench_pos + Vector3(0.0, 1.02, 0.0))
		Props.cyl(_winch_bench_prop, 0.22, 0.22, 0.16, Vector3(-0.2, 0.04, 0.0), C_STEEL, Vector3(0.0, 0.0, 90.0), 8)
		Props.box(_winch_bench_prop, Vector3(0.32, 0.14, 0.24), Vector3(0.15, 0.05, 0.0), C_GOLD)
		Props.glow(_winch_bench_prop, Vector3(0.24, 0.24, 0.24), Vector3(0.12, 0.14, 0.0), C_GOLD)
	var bench_use := Props.node(self, bench_pos + Vector3(0.0, 0.0, 1.25))
	_examine(bench_use, "Take" if not FieldState.flag("forest_winch_found") else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_winch_found"):
			await f.say("Aurora", "The rest of the lift console is rusted solid, Wyr. The winch spool we salvaged was the only intact piece left.", "aurora", null)
			return
		await _claim_winch_hook(f))
	_lift_shutter = Props.node(self, Vector3(2.5, 0.0, -9.6))
	Props.tbox(_lift_shutter, Vector3(5.6, 3.6, 0.55), Vector3(0.0, 1.8, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_lift_shutter_solid = _solid_box(Vector3(5.6, 3.6, 0.65), Vector3(2.5, 1.8, -9.6))
	Props.tbox(self, Vector3(0.7, 3.8, 6.2), Vector3(-0.7, 1.9, -12.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.7, 3.8, 6.2), Vector3(-0.7, 1.9, -12.8))
	Props.tbox(self, Vector3(0.7, 3.8, 6.2), Vector3(5.7, 1.9, -12.8), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	_solid_box(Vector3(0.7, 3.8, 6.2), Vector3(5.7, 1.9, -12.8))
	var pull_anchor := _winch_anchor(Vector3(2.5, 2.7, -8.8), "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag("forest_lift_shutter_open"):
			return
		FieldState.set_flag("forest_lift_shutter_open")
		Sfx.play("menu_confirm")
		_open_lift_shutter(true)
		f.show_message("Counterweight latch released! The maintenance shutter lifted.", 3.5), 11.5)
	if FieldState.flag("forest_lift_shutter_open"):
		_open_lift_shutter(false)
		pull_anchor.set_meta("disabled", true)
	_chest("forest_lift_alcove_chest", Vector3(4.4, 0.0, -12.6), -90.0, {"marks": 250, "pouch": {"Revive": 1}})
	_platform(Vector3(3.5, 2.15, 9.2), Vector3(9.5, 0.5, 5.8), C_CONCRETE_PALE)
	_winch_anchor(Vector3(3.5, 2.75, 6.4), "zip", Vector3(3.5, 2.4, 8.0), Callable(), 12.0)
	FieldLedge.make(self, Vector3(-0.8, 2.4, 8.6), Vector3(-3.0, 0.0, 8.6), false)
	_chest("forest_lift_gantry_chest", Vector3(6.2, 2.4, 9.6), -90.0, {"marks": 150, "pouch": {"Ether": 1}})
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
	f.camera.hold_shot(Vector3(-0.5, 2.6, 2.2), Vector3(-4.0, 1.0, -2.5), 0.75)
	await f.say("Wyr", "An elevator winch spool. Spring-loaded, with a steel grappling claw still bolted to the cable.", "wyr", f.leader.figure)
	await f.say("Aurora", "Clip it onto your bracer mount, Wyr. I can regulate the recoil so it latches onto overhead rebar rings or yanks jammed counterweights loose.", "aurora", null)
	await f.say("Estar", "Hold on! That means we can zip right across those broken balconies we passed on the way in!", "estar", est_fig, "happy")
	FieldState.set_flag("forest_winch_found")
	FieldState.add_tool("winch_hook")
	if _winch_bench_prop and is_instance_valid(_winch_bench_prop):
		_winch_bench_prop.queue_free()
	Sfx.play("menu_confirm")
	await f.announce("Obtained the *Winch-Hook*! Hold *Use Tool* to aim at brass anchor rings, or press *Switch Tool* to swap with the Marble Bag.")
	await f.scene_end()


# =============================================================================
# ROOM 6 — COUNTERWEIGHT SHAFT (Teaches "Lighter Thing Moves" + Courtyard Shortcut)
# =============================================================================
func _build_shaft(rng: RandomNumberGenerator) -> void:
	Props.tbox(self, Vector3(36.0, 0.02, 34.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "metal")
	Props.light(self, Vector3(0.0, 6.2, 0.0), Color(0.90, 0.88, 0.78), 1.4, 18.0)
	# Flanking shaft walls & rusted elevator guide rails.
	_ruined_tower(Vector3(-15.5, 0.0, -12.0), Vector3(6.5, 6.8, 7.5), 0.0, rng, false)
	_ruined_tower(Vector3(-15.5, 0.0, 11.0), Vector3(6.5, 6.0, 7.5), 0.0, rng, false)
	# South entry landing & west treasure alcove.
	_pipe_rib(Vector3(0.0, 0.0, 14.5), 6.4, 4.2, 0.0)
	_chest("forest_shaft_west_chest", Vector3(-10.5, 0.0, 0.5), 90.0, {"marks": 200, "pouch": {"Potion": 1}})

	# --- Elevated East Shortcut Ledge (Y = 2.4) leading directly to Courtyard's East Balcony ---
	_platform(Vector3(11.5, 2.15, -2.0), Vector3(11.0, 0.5, 11.0), C_CONCRETE_PALE)
	_pipe_rib(Vector3(15.2, 2.4, -2.0), 5.6, 3.8, 90.0)

	# --- Counterweight Cart Weight-Shift Puzzle ("The Lighter Thing Moves") ---
	# Cart sits at (4.5, 2.4, -2.0) on the edge of the east ledge.
	# Unloaded = light ("pull" just rattles it). Loading loose rubble makes it heavy ("zip" pulls Wyr across!).
	var weighted := FieldState.flag("forest_shaft_weighted")
	var cart := Props.node(self, Vector3(5.6, 2.4, -2.0))
	Props.tbox(cart, Vector3(1.6, 0.75, 1.8), Vector3(0.0, 0.375, 0.0), C_STEEL, "metal")
	var rubble_load := Props.node(cart, Vector3(0.0, 0.82, 0.0))
	Props.tbox(rubble_load, Vector3(1.2, 0.45, 1.3), Vector3(0.0, 0.15, 0.0), C_CONCRETE, "concrete")
	Props.tbox(rubble_load, Vector3(0.75, 0.35, 0.85), Vector3(0.12, 0.48, -0.1), C_CONCRETE_DARK, "concrete", Vector3(6, 18, -8))
	rubble_load.visible = weighted

	# West Loading Platform (Y = 2.4, reached by ladder) where Wyr tips loose rubble down a chute into the cart.
	_platform(Vector3(-4.8, 2.15, -2.0), Vector3(6.2, 0.5, 7.6), C_CONCRETE)
	FieldLadder.make(self, Vector3(-4.8, 0.0, 1.8), 2.4, 0.0, "steel")
	FieldLedge.make(self, Vector3(-7.6, 2.4, -2.0), Vector3(-9.6, 0.0, -2.0), false)
	# Tilted steel chute aiming from west platform toward the counterweight cart.
	Props.tbox(self, Vector3(4.2, 0.14, 1.0), Vector3(0.2, 2.95, -2.0), C_RUST, "metal", Vector3(0.0, 0.0, -8.0))
	var cart_anchor := _winch_anchor(Vector3(4.8, 3.05, -2.0), "zip" if weighted else "pull", Vector3(7.4, 2.4, -2.0), func(f: FieldScene):
		if not FieldState.flag("forest_shaft_weighted"):
			var shake := cart.create_tween()
			shake.tween_property(cart, "position:x", 5.2, 0.12)
			shake.tween_property(cart, "position:x", 5.6, 0.16)
			f.show_message("Too light—the empty cart just rattles! Tip the loose concrete rubble down the chute to weigh it down.", 4.0), 12.5)

	# Loose rubble pile on the west platform to load the cart.
	var pile_pos := Vector3(-2.6, 2.4, -2.0)
	var pile_mesh := Props.tbox(self, Vector3(1.1, 0.65, 1.2), pile_pos + Vector3(0.0, 0.325, 0.0), C_CONCRETE_PALE, "concrete")
	pile_mesh.visible = not weighted
	var pile_use := Props.node(self, pile_pos + Vector3(-0.9, 0.0, 0.0))
	_examine(pile_use, "Tip Rubble" if not weighted else "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_shaft_weighted"):
			f.show_message("The counterweight cart is loaded and locked heavy—fire the Winch-Hook to zip across!", 3.0)
			return
		FieldState.set_flag("forest_shaft_weighted")
		Sfx.play("menu_confirm")
		if pile_mesh and is_instance_valid(pile_mesh):
			pile_mesh.visible = false
		if rubble_load and is_instance_valid(rubble_load):
			rubble_load.visible = true
		cart_anchor.set_meta("kind", "zip")
		f.show_message("Rubble loaded! The counterweight is heavy now—use the Winch-Hook to zip across.", 4.0))

	# Drop-down shortcut ledge from the East Ledge back to the lower shaft floor.
	FieldLedge.make(self, Vector3(7.2, 2.4, 3.2), Vector3(7.2, 0.0, 5.4), false)


# =============================================================================
# ROOM 7 — SUB-CELLAR CISTERN (Deep Pipe Puzzle: Debris-Plug Pull + Marble Switch)
# =============================================================================
func _build_cistern() -> void:
	Props.tbox(self, Vector3(42.0, 0.02, 38.0), Vector3(0.0, 0.01, 0.0), C_CONCRETE_DARK, "concrete")
	# Deep cistern runoff basins along the north & west edges.
	Props.tbox(self, Vector3(36.0, 0.016, 4.0), Vector3(0.0, 0.018, -14.5), C_WATER, "metal")
	Props.tbox(self, Vector3(4.0, 0.016, 26.0), Vector3(-16.5, 0.018, 0.0), C_WATER, "metal")
	for px: float in [-8.0, 4.0]:
		_pipe_rib(Vector3(px, 0.0, 0.0), 14.0, 4.6, 90.0)
		Props.light(self, Vector3(px, 3.8, 0.0), Color(0.70, 0.88, 0.88), 1.15, 13.0)
	_pipe_rib(Vector3(0.0, 0.0, 16.0), 7.0, 4.2, 0.0)
	_pipe_rib(Vector3(18.0, 0.0, 0.0), 6.2, 4.2, 90.0)

	# --- North Barred Switch Chamber + Debris Plug Blocking the Pipe Mouth ---
	# Barred grate along Z = -7.6 (X = -3.0..+3.0): blocks Wyr, lets marbles roll once Debris Plug is pulled!
	for bx in range(-3, 4):
		Props.cyl(self, 0.07, 0.07, 3.2, Vector3(float(bx), 1.6, -7.6), C_RUST, Vector3.ZERO, 6)
	_solid_box(Vector3(6.8, 3.2, 0.45), Vector3(0.0, 1.6, -7.6))
	Props.tbox(self, Vector3(0.7, 3.6, 8.0), Vector3(-3.6, 1.8, -11.4), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.tbox(self, Vector3(0.7, 3.6, 8.0), Vector3(3.6, 1.8, -11.4), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
	Props.light(self, Vector3(0.0, 2.5, -11.4), C_TEAL, 1.1, 8.0)

	# Heavy Debris Plug sitting right in front of the grate at Z = -6.8 (yanked out via Winch-Hook).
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
		f.show_message("Debris plug yanked clear! Now roll a marble through the grate onto the switch.", 4.0), 11.5)
	if not plugged:
		_clear_cistern_plug(false)
		plug_anchor.set_meta("disabled", true)

	# Marble Plate behind the grate — opens the East Shortcut Bulkhead back to Collapsed Courtyard!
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
		if not FieldState.flag("forest_cistern_plug_pulled") or FieldState.flag("forest_cistern_shortcut_open"):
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
			field.show_message("Cistern bulkhead lifted! Fast shortcut to Collapsed Courtyard unlocked.", 4.0)
		return true)

	# East Shortcut Bulkhead blocking Door_courtyard until the marble plate is hit.
	_cistern_gate = Props.node(self, Vector3(17.2, 0.0, 0.0))
	Props.tbox(_cistern_gate, Vector3(0.55, 3.8, 5.8), Vector3(0.0, 1.9, 0.0), C_RUST, "corrugated", Vector3.ZERO, true)
	_cistern_gate_solid = _solid_box(Vector3(0.65, 3.8, 6.0), Vector3(17.2, 1.9, 0.0))
	if FieldState.flag("forest_cistern_shortcut_open"):
		_open_cistern_gate(false)

	# High-value cistern treasure cache tucked in the NW corner.
	_chest("forest_cistern_nw_chest", Vector3(-12.5, 0.0, -9.5), 45.0, {"marks": 320, "pouch": {"Ether": 1, "Revive": 1}})


func _clear_cistern_plug(animate: bool) -> void:
	if _cistern_plug_solid and is_instance_valid(_cistern_plug_solid):
		_cistern_plug_solid.use_collision = false
	if _cistern_plug and is_instance_valid(_cistern_plug):
		if animate:
			var tw := _cistern_plug.create_tween()
			tw.tween_property(_cistern_plug, "position", Vector3(4.2, 0.0, -4.5), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			_cistern_plug.position = Vector3(4.2, 0.0, -4.5)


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
# ROOM 8 — OVERGROWN BALCONIES (North Stretch 1/3 + Chained Zips + Aurora Beat 2)
# =============================================================================
func _build_balconies(rng: RandomNumberGenerator) -> void:
	Props.tbox(self, Vector3(14.0, 0.02, 14.0), Vector3(0.0, 0.01, 16.0), C_CONCRETE_DARK, "concrete")
	_ruined_tower(Vector3(-17.0, 0.0, 14.0), Vector3(8.5, 7.6, 8.0), 4.0, rng)
	_ruined_tower(Vector3(17.0, 0.0, 14.0), Vector3(8.5, 7.2, 8.0), -5.0, rng)
	_ruined_tower(Vector3(-17.0, 0.0, -14.0), Vector3(8.5, 8.4, 8.0), -3.0, rng)
	_ruined_tower(Vector3(17.0, 0.0, -14.0), Vector3(8.5, 8.0, 8.0), 6.0, rng)
	_sparse_tree(Vector3(-11.0, 0.0, 6.0), 5.0)
	_sparse_tree(Vector3(11.5, 0.0, -6.5), 4.8)

	# --- Terrace 1 (South, Y = 2.4): Climb up from the south gate ---
	_platform(Vector3(0.0, 2.15, 7.5), Vector3(10.0, 0.5, 7.5), C_CONCRETE_PALE)
	FieldLadder.make(self, Vector3(0.0, 0.0, 11.25), 2.4, 0.0, "steel")

	# --- Terrace 2 (Central Ruined Apartment Floor, Y = 2.4): Winch-Hook zip across chasm ---
	_platform(Vector3(-3.0, 2.15, -3.0), Vector3(11.5, 0.5, 8.5), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-1.0, 2.75, 1.0), "zip", Vector3(-1.5, 2.4, -0.5), Callable(), 12.5)
	_winch_anchor(Vector3(0.0, 2.75, 4.0), "zip", Vector3(0.0, 2.4, 5.5), Callable(), 12.5)

	# --- Aurora Beat 2: Ruined Apartment Kitchen / Child's Room Alcove ---
	var kit := Props.node(self, Vector3(-7.2, 2.4, -4.6))
	Props.tbox(kit, Vector3(2.4, 2.2, 0.35), Vector3(0.0, 1.1, -1.2), C_CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(kit, Vector3(1.5, 0.78, 0.72), Vector3(0.0, 0.39, -0.65), C_CONCRETE_DARK, "concrete")
	# Faded wooden toy block & chipped ceramic mug on the counter.
	Props.box(kit, Vector3(0.18, 0.18, 0.18), Vector3(-0.35, 0.88, -0.62), Color(0.76, 0.36, 0.28))
	Props.box(kit, Vector3(0.14, 0.14, 0.14), Vector3(-0.14, 0.86, -0.58), Color(0.32, 0.58, 0.72))
	Props.cyl(kit, 0.06, 0.06, 0.14, Vector3(0.38, 0.85, -0.64), Color(0.86, 0.82, 0.74), Vector3.ZERO, 6)
	var kit_use := Props.node(self, Vector3(-6.4, 2.4, -3.0))
	_examine(kit_use, "Inspect", func(f: FieldScene):
		if FieldState.flag("forest_aurora_beat2"):
			await f.say("Wyr", "A rusted kitchen counter and a couple of painted blocks. Still sitting where someone left them.", "wyr", f.leader.figure)
			return
		FieldState.set_flag("forest_aurora_beat2")
		var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
		await f.say("Estar", "Look at the tiled wall behind this counter... and those little painted blocks on the shelf. This was someone's kitchen.", "estar", est_fig)
		await f.say("Aurora", "...Warm light on tile. Steam from a kettle, someone calling down a hallway...", "aurora", null)
		await f.say("Wyr", "Aurora?", "wyr", f.leader.figure)
		await f.say("Aurora", "...Never mind. It's nothing. Let's keep moving north.", "aurora", null))

	# --- East Side Treasure Balcony (Y = 2.4): Optional diagonal Winch-Hook zip ---
	_platform(Vector3(10.5, 2.15, -3.0), Vector3(6.8, 0.5, 6.8), C_CONCRETE)
	_winch_anchor(Vector3(7.3, 2.75, -3.0), "zip", Vector3(9.0, 2.4, -3.0), Callable(), 12.5)
	_winch_anchor(Vector3(2.4, 2.75, -3.0), "zip", Vector3(0.8, 2.4, -3.0), Callable(), 12.5)
	_chest("forest_balconies_east_chest", Vector3(11.6, 2.4, -3.8), -90.0, {"marks": 260, "pouch": {"Potion": 1}})

	# --- Terrace 3 (North Exit Platform, Y = 2.4): Final zip to Skyway Girder Crossing ---
	_platform(Vector3(0.0, 2.15, -16.8), Vector3(10.5, 0.5, 10.5), C_CONCRETE_PALE)
	_winch_anchor(Vector3(-1.0, 2.75, -11.8), "zip", Vector3(-1.0, 2.4, -13.6), Callable(), 12.5)
	_winch_anchor(Vector3(-1.0, 2.75, -7.0), "zip", Vector3(-1.0, 2.4, -5.4), Callable(), 12.5)
	Props.lantern(self, Vector3(-3.6, 2.4, -20.2), 2.1)
	Props.lantern(self, Vector3(3.6, 2.4, -20.2), 2.1)


# =============================================================================
# ROOM 9 — SKYWAY GIRDER CROSSING (North Stretch 2/3: Hook + Marble Combo + Terminal #2)
# =============================================================================
func _build_skyway(rng: RandomNumberGenerator) -> void:
	# South highway deck (Z = +6..+24) and North Overlook approach deck (Z = -24..-6),
	# separated by a sunken chasm (Z = -6..+6) that requires aligning the girder + marble latch!
	Props.tbox(self, Vector3(26.0, 0.02, 18.0), Vector3(0.0, 0.01, 15.0), C_CONCRETE_DARK, "concrete")
	Props.tbox(self, Vector3(26.0, 0.02, 18.0), Vector3(0.0, 0.01, -15.0), C_CONCRETE_DARK, "concrete")
	# Dark chasm void strip between Z = -6 and Z = +6.
	Props.tbox(self, Vector3(42.0, 0.016, 12.0), Vector3(0.0, 0.008, 0.0), Color(0.06, 0.08, 0.10), "concrete")
	_ruined_tower(Vector3(-17.5, 0.0, 15.0), Vector3(8.0, 8.2, 8.0), 4.0, rng)
	_ruined_tower(Vector3(17.5, 0.0, 15.0), Vector3(8.0, 7.6, 8.0), -6.0, rng)
	_ruined_tower(Vector3(-17.5, 0.0, -15.0), Vector3(8.0, 8.8, 8.0), -4.0, rng)
	_ruined_tower(Vector3(17.5, 0.0, -15.0), Vector3(8.0, 8.4, 8.0), 5.0, rng)

	# Invisible chasm barrier blocking walking straight across until the highway bridge drops.
	_sky_gap_blocker = _solid_box(Vector3(26.0, 3.6, 10.6), Vector3(0.0, 1.8, 0.0))

	# --- Signature Combo Step 1: Winch-Hook swings the Rusted I-Beam / Cable Rail into alignment ---
	var aligned := FieldState.flag("forest_skyway_girder_aligned")
	_sky_girder = Props.node(self, Vector3(-4.2, 0.0, 6.0))
	Props.tbox(_sky_girder, Vector3(0.95, 0.36, 13.6), Vector3(0.0, 0.18, -6.8), C_RUST, "metal")
	# Raised steel guide rails along the girder so marbles visually ride the beam!
	Props.box(_sky_girder, Vector3(0.10, 0.18, 13.4), Vector3(-0.42, 0.42, -6.8), C_GOLD)
	Props.box(_sky_girder, Vector3(0.10, 0.18, 13.4), Vector3(0.42, 0.42, -6.8), C_GOLD)
	_sky_girder.rotation_degrees.y = 0.0 if aligned else -34.0

	var girder_anchor := _winch_anchor(Vector3(-4.2, 1.25, 4.2), "pull", Vector3.ZERO, func(f: FieldScene):
		if FieldState.flag("forest_skyway_girder_aligned"):
			return
		FieldState.set_flag("forest_skyway_girder_aligned")
		Sfx.play("menu_confirm")
		var tw := _sky_girder.create_tween()
		tw.tween_property(_sky_girder, "rotation_degrees:y", 0.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		f.show_message("I-beam rail locked straight across the chasm! Now roll a marble down the beam to release the bridge.", 4.5), 11.5)
	if aligned:
		girder_anchor.set_meta("disabled", true)

	# --- Signature Combo Step 2: Roll a Marble along the aligned I-Beam to drop the Highway Bridge ---
	var latch_pos := Vector3(-4.2, 0.02, -7.2)
	Props.cyl(self, 0.62, 0.66, 0.10, latch_pos, C_STEEL, Vector3.ZERO, 10)
	var latch_glow := Props.glow(self, Vector3(0.58, 0.06, 0.58), latch_pos + Vector3(0.0, 0.06, 0.0),
			C_GOLD if FieldState.flag("forest_skyway_bridge_open") else C_TEAL)
	var latch_node := Props.node(self, latch_pos)
	latch_node.name = "SkywayMarbleLatch"
	latch_node.add_to_group("marble_plate")
	latch_node.add_to_group("marble_target")
	latch_node.set_meta("radius", 0.78)
	latch_node.set_meta("reach", 16.5)
	latch_node.set_meta("on_marble", func() -> bool:
		if not FieldState.flag("forest_skyway_girder_aligned") or FieldState.flag("forest_skyway_bridge_open"):
			return false
		FieldState.set_flag("forest_skyway_bridge_open")
		Sfx.play("menu_confirm")
		_lower_skyway_bridge(true)
		if latch_glow and is_instance_valid(latch_glow):
			var gmat := latch_glow.material_override as StandardMaterial3D
			if gmat:
				gmat.albedo_color = C_GOLD
				gmat.emission = C_GOLD
		if field != null:
			field.show_message("Highway drawbridge lowered! The path to the High Overlook Plaza is clear.", 4.0)
		return true)

	# Highway drawbridge deck spanning X = -2.2..+4.2 across Z = -6..+6.
	_sky_bridge = Props.node(self, Vector3(1.0, 0.0, -6.0))
	Props.tbox(_sky_bridge, Vector3(6.4, 0.36, 12.6), Vector3(0.0, 0.02, 6.3), C_CONCRETE_PALE, "concrete")
	Props.box(_sky_bridge, Vector3(0.18, 0.55, 12.4), Vector3(-3.1, 0.30, 6.3), C_RUST)
	Props.box(_sky_bridge, Vector3(0.18, 0.55, 12.4), Vector3(3.1, 0.30, 6.3), C_RUST)
	_sky_bridge.rotation_degrees.x = 0.0 if FieldState.flag("forest_skyway_bridge_open") else 78.0
	if FieldState.flag("forest_skyway_bridge_open"):
		_lower_skyway_bridge(false)

	# --- Save Terminal #2 (EREMERTH 02) right outside Tahba's door! ---
	_forest_terminal(Vector3(4.2, 0.0, -18.8), -15.0, "EREMERTH 02", "from_terminal")

	# --- North Archway to High Overlook Plaza (Tahba's Arena — wired live in Phase 4) ---
	for gx: float in [-4.4, 4.4]:
		Props.tbox(self, Vector3(1.2, 4.6, 1.2), Vector3(gx, 2.3, -21.6), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.2, 4.6, 1.2), Vector3(gx, 2.3, -21.6))
	Props.tbox(self, Vector3(10.2, 0.85, 1.4), Vector3(0.0, 4.6, -21.6), C_CONCRETE, "concrete")
	Props.lantern(self, Vector3(-3.4, 0.0, -20.2), 2.2)
	Props.lantern(self, Vector3(3.4, 0.0, -20.2), 2.2)
	# Live Door_overlook leads north onto the High Overlook Plaza (Tahba's arena).


func _lower_skyway_bridge(animate: bool) -> void:
	if _sky_gap_blocker and is_instance_valid(_sky_gap_blocker):
		_sky_gap_blocker.use_collision = false
	if _sky_bridge and is_instance_valid(_sky_bridge):
		if animate:
			var tw := _sky_bridge.create_tween()
			tw.tween_property(_sky_bridge, "rotation_degrees:x", 0.0, 0.90).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		else:
			_sky_bridge.rotation_degrees.x = 0.0


# =============================================================================
# ROOM 10 — HIGH OVERLOOK PLAZA (Aurora Beat 3 + Tahba Ring-Out Duel + Crawler Stop)
# =============================================================================
func _build_overlook(rng: RandomNumberGenerator) -> void:
	# Broad elevated concrete rooftop terrace overlooking the northern border valley.
	Props.tbox(self, Vector3(30.0, 0.02, 32.0), Vector3(0.0, 0.01, 2.0), C_CONCRETE_DARK, "concrete")
	# Circular raised stone dueling ring inlaid in the center of the rooftop plaza.
	Props.tcyl(self, 8.6, 8.8, 0.04, Vector3(0.0, 0.02, -1.0), C_CONCRETE_PALE, "concrete", Vector3.ZERO, 24)
	# Broken parapet pillars framing the south approach & distant skyline towers across the valley.
	for gx: float in [-4.5, 4.5]:
		Props.tbox(self, Vector3(1.1, 3.8, 1.1), Vector3(gx, 1.9, 17.5), C_CONCRETE_DARK, "concrete", Vector3.ZERO, true)
		_solid_box(Vector3(1.1, 3.8, 1.1), Vector3(gx, 1.9, 17.5))
	Props.lantern(self, Vector3(-3.6, 0.0, 16.0), 2.2)
	Props.lantern(self, Vector3(3.6, 0.0, 16.0), 2.2)
	# Distant valley spires & far mountain ridges beyond the northern drop-off.
	for sp: Array in [
		[Vector3(-28.0, -4.0, -34.0), Vector3(7.0, 18.0, 7.0)],
		[Vector3(-12.0, -6.0, -42.0), Vector3(9.0, 15.0, 8.0)],
		[Vector3(14.0, -5.0, -38.0), Vector3(8.0, 17.0, 7.5)],
		[Vector3(30.0, -4.0, -32.0), Vector3(7.5, 16.0, 7.0)],
	]:
		Props.tbox(self, sp[1], sp[0], Color(0.28, 0.32, 0.36), "concrete", Vector3(0.0, rng.randf_range(-12.0, 12.0), 0.0))
	# Sparse wind-bent pine on the east terrace corner.
	_sparse_tree(Vector3(12.2, 0.0, 9.5), 4.6)
	# Once Tahba is defeated, the restored highway relays let the Frontier Crawler reach this overlook!
	if FieldState.flag("won_forest_tahba"):
		_transport_stop = TransportService.spawn_stop(self, Vector3(-11.5, 0.0, 10.5), 0.0, "eremerth", _solid_box, _examine)
		# Northern border outlook inspect point.
		var rim_look := Props.node(self, Vector3(0.0, 0.0, -11.5))
		_examine(rim_look, "Look", func(f: FieldScene):
			await f.say("Wyr", "The border valley sits clear below us. The road north is open.", "wyr", f.leader.figure))


func _spawn_tahba_actor(pos: Vector3, yaw := 0.0) -> Combatant:
	var packed := load(TAHBA_SCENE) as PackedScene
	var c := packed.instantiate() as Combatant
	c.name = "TahbaActor"
	c.display_name = "Tahba"
	c.set_physics_process(false)
	add_child(c)
	c.global_position = pos
	c.rotation.y = yaw
	return c


func _play_tahba_intro_and_duel(f: FieldScene) -> void:
	_tahba_busy = true
	await f.scene_begin(true)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	# --- Aurora Beat 3: City lights memory over the valley ---
	if not FieldState.flag("forest_aurora_beat3"):
		FieldState.set_flag("forest_aurora_beat3")
		f.camera.hold_shot(Vector3(6.5, 5.2, 11.5), Vector3(0.0, 1.5, -24.0), 1.1)
		await f.say("Aurora", "...Look out across the valley. Hundreds of windows, all of them lit gold against the evening.", "aurora", null)
		await f.say("Aurora", "I remember the towers after dark. Noise drifting up from the streets below—", "aurora", null)
	# --- Tahba's arrival interrupts! ---
	var tahba := _spawn_tahba_actor(Vector3(0.0, 0.0, -6.2), PI)
	f.camera.hold_shot(Vector3(5.2, 3.2, 4.8), Vector3(0.0, 1.4, -4.5), 0.85)
	await f.say("Tahba", "So the rumors out of Geldast were true. A Royal Guard walking around with a live Pense on their arm.", "older_wyr", tahba)
	await f.say("Wyr", "Who are you? Step away from the road.", "wyr", f.leader.figure)
	await f.say("Tahba", "Tahba. I lead a kingdom far north of this valley. When word reached me that an Architect mind had woken up, I came to see who was carrying her.", "older_wyr", tahba)
	await f.say("Estar", "A tortoise martial artist? Wait—that stance. You're doing forms straight out of pre-collapse training reels!", "estar", est_fig, "surprised")
	await f.say("Tahba", "Heh. Good eye, scholar. Old books and dusty tapes—and plenty of bruised knuckles. Step aside, purple-coat. I want a clean test of the Guard.", "older_wyr", tahba)
	await f.say("Tahba", "Rooftop rules, Guard: push me off this ring and you win. If I knock you over the brink, I'll wait while your friend figures out those old lift consoles underneath the deck.", "older_wyr", tahba)
	await f.say("Estar", "Lift consoles underneath? Got it! If he knocks you off, Wyr, hang on with the Winch-Hook and I'll bring a platform right under you!", "estar", est_fig, "happy")
	var tahba_pos := tahba.global_position
	tahba.queue_free()
	await f.scene_end()
	await f.start_set_fight([
		{"scene": TAHBA_SCENE, "pos": tahba_pos, "facing": PI, "name": "TahbaBoss", "display": "Tahba", "boss_flag": true},
	], {"kind": "tahba_duel", "boss": true, "can_escape": false, "solo_leader": true, "defeat": "retry"})


func _play_tahba_aftermath(f: FieldScene) -> void:
	FieldState.set_flag("won_forest_tahba")
	await f.scene_begin(true)
	var est_fig: Combatant = f.party[1].figure if f.party.size() > 1 else null
	var tahba := _spawn_tahba_actor(Vector3(0.0, 0.0, -4.2), PI)
	f.camera.hold_shot(Vector3(5.6, 3.0, 4.2), Vector3(0.0, 1.3, -2.5), 0.9)
	await f.say("Tahba", "Hah! Caught me off-balance, and your mage even put a lift under my shell before I hit the canyon. Fair fight, Guard.", "older_wyr", tahba)
	await f.say("Wyr", "You got your answer. We're not looking for a war.", "wyr", f.leader.figure)
	await f.say("Tahba", "Good. Because whatever sleeps in the deeper ruins north of here isn't going to be as polite as I was. Keep your eyes open past the border.", "older_wyr", tahba)
	await f.say("Tahba", "And since you got those old highway relays humming again, your Geldast crawlers can climb right up to this overlook. We'll meet again, Wyr. You too, Aurora.", "older_wyr", tahba)
	await f.say("Aurora", "...He already knew my name. Thank you, Tahba.", "aurora", null)
	# Tahba departs down the northern border trail.
	var tw := tahba.create_tween()
	tw.tween_property(tahba, "global_position", Vector3(0.0, 0.0, -13.5), 1.1).set_trans(Tween.TRANS_SINE)
	await tw.finished
	tahba.queue_free()
	_transport_stop = TransportService.spawn_stop(self, Vector3(-11.5, 0.0, 10.5), 0.0, "eremerth", _solid_box, _examine)
	await f.announce("Eremerth Stone Forest cleared! Geldast Transport now reaches the *Eremerth Overlook* stop.")
	await f.scene_end()
