class_name PrologueChapters
extends RefCounted
## Debug: jump straight into any main-story room or beat (New Game page ->
## "Jump to a chapter (testing)"). Each entry starts a fresh game with all
## prior story flags, tools, respawn point, and party composition ("prologue"
## = Wyr/Albert/Merlowe, "solo" = Wyr alone, "estar" = Wyr + Estar).
## Optional side rooms (Guard Base/Barracks, Beach, Hidden Cave) are omitted.

const R := "res://scenes/field/rooms/"
const MAGE_SCENE := "res://scenes/characters/mage.tscn"

## Flags in story order: a chapter sets every flag up to its own `upto`.
const STORY := [
	# Prologue: Outskirts & Coal Mines
	"camp_arrival", "pouch_given", "mine_briefing", "mine_entered", "mine_cave_seen", "mine_quiet",
	"mine_terminal_seen", "mine2_entered", "mine2_hall_seen", "marble_bag",
	"mine2_puzzle_seen", "mine2_puzzle_solved",
	"hunters_met", "hunters_fought", "hunters_none", "hunters_talked",
	"compound_door_open", "hunters_to_camp", "hunters_left",
	# Prologue: Abandoned Subterranean Compound
	"compound_stairs_seen", "compound_intake_seen", "won_intake_sentry", "compound_intake_after",
	"compound_junction_seen", "compound_sorting_seen", "sort_plate_0", "sort_plate_1", "sort_plate_2", "compound_sort_solved",
	"compound_storage_seen", "compound_terminal_seen",
	"compound_broke_in", "compound_fell", "compound_landed", "aurora", "helmet_off",
	"won_haywire", "haywire_beaten", "secret_path_open", "shaft_seen", "reunion", "prologue_night", "prologue_morning", "prologue_over",
	# Act 1: Geldast & Southern Fields
	"geldast_arrival", "geldast_audience", "journal", "pouch_voucher", "geldast_goodbye",
	"fields_causeway_entered", "fields_relay_pulse", "fields_threshold_entered",
	"hallingbough_entered", "hallingbough_bandit_quest",
	# Act 1: Bandit Camp & Bunker (Estar stealth -> reunion -> Varnak)
	"fields_bandit_camp_entered", "fields_bandit_hatch_open", "bandit_wyr_entered_bunker",
	"bunker_f5_intro_seen", "bunker_f4_hint_seen", "bunker_f3_hint_seen",
	"estar_joined", "bunker_f1_term_hint",
	"won_bandit_camp_boss", "bandit_scholars_rescued",
	# Act 1: Hallingbough Inn recap & Fast Travel
	"hallingbough_free_inn_offered", "hallingbough_inn_recap",
	"hallingbough_north_objective", "transport_unlocked", "mini_map",
	# Act 1: Eremerth Stone Forest (First Half)
	"forest_entered", "forest_courtyard_seen", "forest_pipes_seen", "forest_pipes_gate_open",
	"forest_lift_seen", "forest_winch_found",
	# Act 1: Eremerth Stone Forest (Second Half)
	"forest_trailhead_gate_open", "forest_courtyard_pipes_open", "forest_aurora_beat1",
	"forest_lift_shutter_open", "forest_shaft_weighted",
	"forest_cistern_plug_pulled", "forest_cistern_shortcut_open",
	"forest_relay_1", "forest_relay_2", "forest_relay_3",
	"forest_balconies_seen", "forest_aurora_beat2",
	"forest_skyway_seen", "forest_skyway_girder_aligned", "forest_skyway_bridge_open",
	"forest_aurora_beat3", "won_tahba_duel", "won_forest_tahba",
]

## [name, room, entry, last flag set ("" none), party ("prologue"/"solo"/"estar"), special hook]
const CHAPTERS := [
	# --- Debug Combat Sandbox ---
	["[DEBUG] Combat Sandbox Room", "debug_arena.tscn", "start", "mini_map", "estar", "debug_sandbox"],
	# --- Prologue: Outskirts & Coal Mines ---
	["The camp (Outskirts)", "outskirts.tscn", "from_transport", "camp_arrival", "prologue", ""],
	["The camp, after the briefing", "outskirts.tscn", "from_mine", "mine_briefing", "prologue", ""],
	["Coal mines, Floor 1", "mine_tunnel.tscn", "from_camp", "mine_briefing", "prologue", ""],
	["Coal mines, Floor 1: Great Working", "mine_cave.tscn", "from_tunnel", "mine_entered", "prologue", ""],
	["Coal mines, Floor 1: Old Workings", "mine_passage.tscn", "from_cave", "mine_quiet", "prologue", ""],
	["Coal mines, Floor 2", "mine2_arrival.tscn", "from_above", "mine_terminal_seen", "prologue", ""],
	["Coal mines, Floor 2: Sealed Hall", "mine2_hall.tscn", "from_south", "mine2_entered", "prologue", ""],
	["The marble puzzle (bag in hand)", "mine2_puzzle.tscn", "from_hall", "marble_bag", "prologue", ""],
	["The treasure hunters", "mine2_hunters.tscn", "from_hall", "mine2_puzzle_solved", "prologue", ""],
	["The Mysterious Door, open", "mine2_hunters.tscn", "from_hall", "hunters_left", "prologue", ""],
	# --- Prologue: Abandoned Subterranean Compound ---
	["Compound: the stairs down", "compound_stairs.tscn", "from_door", "hunters_left", "prologue", ""],
	["Compound: the intake hall", "compound_intake.tscn", "from_stairs", "compound_stairs_seen", "prologue", ""],
	["Compound: the junction", "compound_junction.tscn", "from_intake", "compound_intake_after", "prologue", ""],
	["Compound: the sorting floor", "compound_sorting.tscn", "from_junction", "compound_junction_seen", "prologue", ""],
	["Compound: the storage hall", "compound_storage.tscn", "from_junction", "compound_sort_solved", "prologue", ""],
	["Compound: the terminal room", "compound_terminal.tscn", "from_storage", "compound_storage_seen", "prologue", ""],
	["Compound: the assembly hall", "compound_assembly.tscn", "from_terminal", "compound_terminal_seen", "prologue", ""],
	["The boss: the landing", "compound_lower.tscn", "from_fall", "compound_fell", "solo", "landing"],
	["The boss: straight to Aurora's part", "compound_lower.tscn", "from_fall", "helmet_off", "solo", "boss_aurora"],
	["After the boss", "compound_lower.tscn", "from_fall", "won_haywire", "solo", ""],
	["The way up (service way)", "compound_shaft.tscn", "from_lower", "secret_path_open", "solo", ""],
	["The reunion (cave)", "mine_cave.tscn", "from_secret", "shaft_seen", "solo", ""],
	["The camp at night (the end)", "outskirts.tscn", "from_mine", "prologue_night", "solo", ""],
	["The morning: the debriefing", "outskirts.tscn", "from_mine", "prologue_morning", "solo", ""],
	# --- Act 1: Geldast & Southern Fields ---
	["Geldast: the Castle Town", "geldast_town.tscn", "from_transport", "prologue_over", "solo", ""],
	["Geldast Castle: the Throne Room", "castle_throne.tscn", "from_town", "geldast_arrival", "solo", ""],
	["Geldast: leaving south (post-audience)", "geldast_town.tscn", "from_castle", "geldast_goodbye", "solo", ""],
	["Fields: South Gate Causeway", "fields_causeway.tscn", "from_town", "geldast_goodbye", "solo", ""],
	["Fields: Sunken Relay", "fields_relay.tscn", "from_causeway", "fields_causeway_entered", "solo", ""],
	["Hallingbough Field (Crossroads)", "fields_threshold.tscn", "from_relay", "fields_relay_pulse", "solo", ""],
	["Hallingbough Village (first visit)", "hallingbough_village.tscn", "from_threshold", "fields_threshold_entered", "solo", ""],
	# --- Act 1: Bandit Camp & Bunker ---
	["Bandit Camp: Hollow Stockade", "fields_bandit_camp.tscn", "from_threshold", "hallingbough_bandit_quest", "solo", ""],
	["Bandit Bunker: Floor 5 (Estar stealth)", "bandit_bunker_f5.tscn", "estar_cell", "bandit_wyr_entered_bunker", "solo", ""],
	["Bandit Bunker: Floor 4 (Dormitories)", "bandit_bunker_f4.tscn", "from_f5", "bunker_f5_intro_seen", "solo", ""],
	["Bandit Bunker: Floor 3 (Mess Hall)", "bandit_bunker_f3.tscn", "from_f4", "bunker_f4_hint_seen", "solo", ""],
	["Bandit Bunker: Floor 2 (Wyr & Estar meet)", "bandit_bunker_f2.tscn", "from_f3", "bunker_f3_hint_seen", "solo", ""],
	["Bandit Bunker: Floor 1 (Terminal Hall)", "bandit_bunker_f1.tscn", "from_f2", "estar_joined", "estar", ""],
	["Bandit Camp: Varnak boss fight", "fields_bandit_camp.tscn", "from_bunker", "bunker_f1_term_hint", "estar", ""],
	["Bandit Camp: after Varnak (rescue)", "fields_bandit_camp.tscn", "from_bunker", "won_bandit_camp_boss", "estar", ""],
	# --- Act 1: Hallingbough Inn Recap & Transport ---
	["Hallingbough: return for free Inn stay", "hallingbough_village.tscn", "from_threshold", "bandit_scholars_rescued", "estar", ""],
	["Hallingbough: morning & Transport", "hallingbough_village.tscn", "from_inn", "hallingbough_inn_recap", "estar", ""],
	["Hallingbough: Transport unlocked", "hallingbough_village.tscn", "from_transport", "mini_map", "estar", ""],
	# --- Act 1: Eremerth Stone Forest (First Half) ---
	["Eremerth Forest: Trailhead", "forest_trailhead.tscn", "from_hallingbough", "mini_map", "estar", ""],
	["Eremerth Forest: Collapsed Courtyard", "forest_courtyard.tscn", "from_trailhead", "forest_entered", "estar", ""],
	["Eremerth Forest: Lift Maintenance (Winch-Hook)", "forest_lift_room.tscn", "from_junction", "forest_pipes_gate_open", "estar", ""],
	["Eremerth Forest: Counterweight Shaft", "forest_shaft.tscn", "from_lift_room", "forest_lift_shutter_open", "estar", ""],
	["Eremerth Forest: Overgrown Balconies (3/3 Relays)", "forest_balconies.tscn", "from_courtyard", "forest_relay_3", "estar", ""],
	["Eremerth Forest: Skyway Crossing (Terminal #2)", "forest_skyway.tscn", "from_balconies", "forest_aurora_beat2", "estar", ""],
	["Eremerth Forest: High Overlook (Tahba Duel)", "forest_overlook.tscn", "from_skyway", "forest_skyway_bridge_open", "estar", ""],
	["Eremerth Forest: After Tahba (Crawler Stop)", "forest_overlook.tscn", "from_transport", "won_forest_tahba", "estar", ""],
]


static func names() -> Array:
	return CHAPTERS.map(func(c: Array) -> String: return String(c[0]))


static func expected_party_size(c: Array) -> int:
	match String(c[4]):
		"solo":
			return 1
		"estar":
			return 2
		_:
			return 3


## Starts chapter `i`.
static func start(tree: SceneTree, i: int) -> void:
	var c: Array = CHAPTERS[i]
	FieldScene.start_room = R + String(c[1])
	FieldScene.start_entry = String(c[2])
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.start_room, FieldScene.start_entry)
	var upto: int = STORY.find(String(c[3]))
	if upto >= 0:
		for k in upto + 1:
			FieldState.set_flag(STORY[k])
	if FieldState.flag("marble_bag") and FieldState.flag("mine2_puzzle_seen"):
		FieldState.add_tool("marble_bag")
	if FieldState.flag("forest_winch_found"):
		FieldState.add_tool("winch_hook")
	# Estar's solo stealth flag is active only between Wyr entering the hatch and their F2 reunion.
	if FieldState.flag("bandit_wyr_entered_bunker") and not FieldState.flag("estar_joined"):
		FieldState.set_flag("bandit_estar_stealth")
	match String(c[4]):
		"solo":
			FieldState.keep_party(1)
		"estar":
			FieldState.keep_party(1)
			FieldState.party.append(MAGE_SCENE)
			FieldState.looks.append({})
			FieldState.names.append("Estar")
			FieldState.hp.append(-1)
			FieldState.ap.append(-1)
			FieldState.steer_unlocked = true
	if FieldState.flag("hallingbough_inn_recap"):
		FieldState.respawn_room = R + "hallingbough_village.tscn"
		FieldState.respawn_entry = "from_inn"
	elif FieldState.flag("estar_joined"):
		FieldState.respawn_room = R + "bandit_bunker_f1.tscn"
		FieldState.respawn_entry = "from_terminal"
	elif FieldState.flag("prologue_over"):
		FieldState.respawn_room = R + "geldast_town.tscn"
		FieldState.respawn_entry = "from_inn"
	elif FieldState.flag("compound_landed"):
		FieldState.respawn_room = R + "compound_lower.tscn"
		FieldState.respawn_entry = "from_fall"
	if String(c[5]) == "debug_sandbox":
		FieldState.experience = PartyLevels.needed(8)
		FieldState.marks = 2000
		FieldState.add_tool("marble_bag")
		FieldState.add_tool("winch_hook")
		FieldState.respawn_room = R + "debug_arena.tscn"
		FieldState.respawn_entry = "start"
	FieldScene.start_hook = String(c[5])
	tree.change_scene_to_file(FieldScene.SCENE)
