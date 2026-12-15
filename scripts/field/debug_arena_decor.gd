class_name DebugArenaDecor
extends Node3D
## Debug Combat Sandbox Room (accessible via New Game -> Jump to a chapter ->
## "[DEBUG] Combat Sandbox Room" when Options > Debug is On).
## Five clear stations surround an open 22 x 22 m sparring courtyard:
##   1. Sergeant Brask (North)     — Spawn any enemy/boss encounter + start mode toggle
##   2. Drill Master Vex (NW)      — Free level ups, Marks, learned attacks, Arts, all gear, flags
##   3. Master Trader (NE)         — Open any town shop + All-Passives boutique + free pouch refill
##   4. Roster Clerk (SW)          — Live party setup switcher (1 to 4 members) + steering toggle
##   5. Sandbox Terminal (SE)      — Instant full heal/restock, tools, save slots, area quick-warp

const C := "res://scenes/characters/"
const R := "res://scenes/field/rooms/"

const C_STONE := Color(0.32, 0.34, 0.38)
const C_RING := Color(0.56, 0.48, 0.30)
const C_STEEL := Color(0.42, 0.46, 0.52)
const C_WOOD := Color(0.42, 0.30, 0.19)
const C_GOLD := Color(0.95, 0.78, 0.35)
const C_TEAL := Color(0.35, 0.85, 0.82)

const ALL_PASSIVE_SHOP := {
	"name": "Debug Passive & Chest Gear",
	"keeper": "Master Trader",
	"slots": ["weapon", "armour", "accessory"],
	"mood": "happy",
	"stock": [
		"warden_cleaver", "resonance_scepter", "ironwood_cuirass", "aether_silk_mantle",
		"outlaw_talisman", "crawler_compass", "rust_forged_ring", "copper_coil_staff",
	],
}

var people := {}
var shop_window: ShopWindow = null
var _fight_how: String = FieldScene.NORMAL
var _fight_escape := true


func _ready() -> void:
	_build_courtyard()
	_spawn_stations()
	_wire_interactions()


# --- Courtyard Scenery --------------------------------------------------------

func _build_courtyard() -> void:
	# Central combat ring markings (flush floor overlays <= 0.02 m so battle telegraphs sit cleanly on top).
	Props.tbox(self, Vector3(13.0, 0.016, 13.0), Vector3(0, 0.008, 0), Color(0.26, 0.28, 0.33), "stone")
	Props.tbox(self, Vector3(13.4, 0.014, 0.22), Vector3(0, 0.012, -6.5), C_RING, "stone")
	Props.tbox(self, Vector3(13.4, 0.014, 0.22), Vector3(0, 0.012, 6.5), C_RING, "stone")
	Props.tbox(self, Vector3(0.22, 0.014, 13.4), Vector3(-6.5, 0.012, 0), C_RING, "stone")
	Props.tbox(self, Vector3(0.22, 0.014, 13.4), Vector3(6.5, 0.012, 0), C_RING, "stone")
	# Station floor pads so each debug station stands out at a glance.
	var pads: Array = [
		[Vector3(0.0, 0.010, -9.5), Color(0.55, 0.22, 0.20)],   # Combat Director (red)
		[Vector3(-8.5, 0.010, -6.5), Color(0.22, 0.42, 0.62)],  # Progression Trainer (blue)
		[Vector3(8.5, 0.010, -6.5), Color(0.62, 0.48, 0.20)],   # Master Trader (gold)
		[Vector3(-8.5, 0.010, 5.0), Color(0.45, 0.28, 0.56)],   # Party Roster Clerk (violet)
		[Vector3(8.5, 0.010, 5.0), Color(0.20, 0.52, 0.46)],    # Terminal / Warp (teal)
	]
	for pd: Array in pads:
		Props.tbox(self, Vector3(3.4, 0.016, 3.4), pd[0], pd[1], "stone")
	# Warm lanterns framing the 4 corners of the central sparring ring.
	for lx: float in [-7.2, 7.2]:
		for lz: float in [-7.2, 7.2]:
			Props.lantern(self, Vector3(lx, 0.0, lz), 2.3)
	# Perimeter weapon racks & crates tucked flush against the outer walls (out of battle lanes).
	for wx: float in [-4.5, 4.5]:
		Props.tbox(self, Vector3(2.4, 1.5, 0.45), Vector3(wx, 0.75, -12.5), C_WOOD, "wood")
		Props.tbox(self, Vector3(1.1, 0.85, 0.9), Vector3(wx, 0.425, 12.2), C_WOOD, "wood")
	# Architect Sandbox Terminal desk at SE station (8.5, 0, 5.0).
	var term := Props.node(self, Vector3(9.8, 0.0, 5.0), 90.0)
	term.name = "SandboxTerminal"
	Props.tbox(term, Vector3(1.3, 0.85, 0.85), Vector3(0, 0.425, 0), C_STEEL, "metal")
	Props.tbox(term, Vector3(0.92, 0.72, 0.58), Vector3(0, 1.21, -0.05), Color(0.68, 0.66, 0.58), "metal")
	Props.glow(term, Vector3(0.70, 0.48, 0.06), Vector3(0, 1.24, 0.25), C_TEAL)


func _person(pos: Vector3, yaw_deg: float, look: Dictionary, display: String) -> Combatant:
	var c := Npc.make(self, look, pos, deg_to_rad(yaw_deg))
	c.name = display
	c.display_name = display
	c.add_to_group("talkable")
	return c


func _spawn_stations() -> void:
	# 1. Sergeant Brask — Combat Director (North center)
	people["spawner"] = _person(Vector3(0.0, 0.0, -9.5), 180.0, {
		"species": "boar", "outfit": "vest", "build": "stout", "height": 1.06, "hat": "cap",
		"cloth": Npc.KINGDOM_RED, "cloth2": Color(0.24, 0.22, 0.22),
		"fur": Color(0.42, 0.34, 0.28), "light": Color(0.68, 0.58, 0.48),
	}, "Combat Director")

	# 2. Drill Master Vex — Level Ups, Marks, Learned Attacks, Arts & Gear (NW)
	people["trainer"] = _person(Vector3(-8.5, 0.0, -6.5), -125.0, {
		"species": "wolf", "outfit": "tunic", "build": "average", "height": 1.0, "hat": "goggles",
		"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
		"fur": Color(0.46, 0.48, 0.52), "light": Color(0.78, 0.80, 0.84),
	}, "Drill Master (Levels & Unlocks)")

	# 3. Master Trader — All Shops Hub (NE)
	people["trader"] = _person(Vector3(8.5, 0.0, -6.5), 125.0, {
		"species": "badger", "outfit": "apron", "build": "stout", "height": 0.98, "hat": "none",
		"cloth": Color(0.56, 0.42, 0.22), "cloth2": Color(0.28, 0.26, 0.28),
		"fur": Color(0.36, 0.36, 0.38), "light": Color(0.86, 0.84, 0.80),
	}, "Master Trader (All Shops)")

	# 4. Roster Clerk — Live Party Composition Switcher (SW)
	people["roster"] = _person(Vector3(-8.5, 0.0, 5.0), -90.0, {
		"species": "owl", "outfit": "robe", "build": "slim", "height": 0.98, "hat": "none",
		"cloth": Color(0.42, 0.28, 0.58), "cloth2": Color(0.22, 0.16, 0.34),
		"fur": Color(0.58, 0.50, 0.40), "light": Color(0.88, 0.84, 0.76),
	}, "Roster Clerk (Party Setup)")

	# 5. Sandbox Terminal — Heal, Tools, Save & Area Warp (SE)
	var term_use := Props.node(self, Vector3(8.5, 0.0, 5.0))
	term_use.name = "SandboxTerminalUse"
	term_use.add_to_group("talkable")
	term_use.set_meta("examine", "Use Terminal")
	term_use.set_meta("save_terminal", true)
	people["terminal"] = term_use


func _wire_interactions() -> void:
	(people["spawner"] as Combatant).set_meta("on_talk", func(f: FieldScene):
		await _encounter_menu(f, people["spawner"]))
	(people["trainer"] as Combatant).set_meta("on_talk", func(f: FieldScene):
		await _trainer_menu(f, people["trainer"]))
	(people["trader"] as Combatant).set_meta("on_talk", func(f: FieldScene):
		await _trader_menu(f, people["trader"]))
	(people["roster"] as Combatant).set_meta("on_talk", func(f: FieldScene):
		await _roster_menu(f, people["roster"]))
	(people["terminal"] as Node3D).set_meta("on_talk", func(f: FieldScene):
		await _terminal_menu(f))


# =============================================================================
# 1. COMBAT ENCOUNTER SPAWNER (All Story & Boss Rush Enemies)
# =============================================================================

func _encounter_menu(f: FieldScene, npc: Combatant) -> void:
	while true:
		var how_lbl := _fight_how.capitalize()
		var esc_lbl := "On" if _fight_escape else "Off"
		await f.say("Combat Director", "Pick an encounter to test. Start: %s | Escape: %s." % [how_lbl, esc_lbl], "brask", npc)
		var cat: int = await f.talk_ui.choose(PackedStringArray([
			"Prologue & Coal Mines",
			"Southern Fields & Bandit Camp",
			"Eremerth Stone Forest",
			"Boss Rush Roster (Sandbox)",
			"Start Condition: %s (cycle)" % how_lbl,
			"Allow Escape: %s (toggle)" % esc_lbl,
			"Cancel",
		]))
		match cat:
			0:
				if await _pick_prologue_fight(f):
					return
			1:
				if await _pick_fields_fight(f):
					return
			2:
				if await _pick_forest_fight(f):
					return
			3:
				if await _pick_boss_rush_fight(f):
					return
			4:
				var order := [FieldScene.NORMAL, FieldScene.AMBUSH, FieldScene.CAUGHT]
				_fight_how = order[(order.find(_fight_how) + 1) % order.size()]
			5:
				_fight_escape = not _fight_escape
			_:
				return


func _launch_debug_fight(f: FieldScene, list: Array, boss := false, solo_leader := false) -> void:
	f.place_party(Vector3(0.0, 0.0, 4.5), 0.0)
	await f.start_set_fight(list, {
		"how": _fight_how,
		"boss": boss,
		"can_escape": _fight_escape,
		"solo_leader": solo_leader,
		"kind": "debug_sandbox_fight",
	})


func _pick_prologue_fight(f: FieldScene) -> bool:
	var pick: int = await f.talk_ui.choose(PackedStringArray([
		"Training Golem (Dummy)",
		"Defective Sentry (Solo)",
		"Defective Sentry x2",
		"Haywire Automaton (Boss — Direct)",
		"Back",
	]))
	match pick:
		0:
			await _launch_debug_fight(f, [
				{"scene": C + "training_golem.tscn", "pos": Vector3(0, 0, -2.5), "facing": PI, "name": "DbgGolem"},
			])
			return true
		1:
			await _launch_debug_fight(f, [
				{"scene": C + "defective_sentry.tscn", "pos": Vector3(0, 0, -2.5), "facing": PI, "name": "DbgSentry1"},
			])
			return true
		2:
			await _launch_debug_fight(f, [
				{"scene": C + "defective_sentry.tscn", "pos": Vector3(-2.4, 0, -2.5), "facing": PI, "name": "DbgSentryA"},
				{"scene": C + "defective_sentry.tscn", "pos": Vector3(2.4, 0, -2.5), "facing": PI, "name": "DbgSentryB"},
			])
			return true
		3:
			await _launch_debug_fight(f, [
				{"scene": C + "haywire_automaton.tscn", "pos": Vector3(0, 0, -3.2), "facing": PI, "name": "DbgHaywire", "boss_flag": true},
			], true)
			return true
	return false


func _pick_fields_fight(f: FieldScene) -> bool:
	var pick: int = await f.talk_ui.choose(PackedStringArray([
		"Brush Stalker x2",
		"Stray Relay Drone x2",
		"Ironback Ram + Brush Stalker",
		"Ratkin Fighter + Bandit Arcanist",
		"Ogre Warrior (Solo)",
		"BOSS: Bandit Chief Varnak Trio",
		"Back",
	]))
	match pick:
		0:
			await _launch_debug_fight(f, [
				{"scene": C + "brush_stalker.tscn", "pos": Vector3(-2.4, 0, -2.5), "facing": PI, "name": "DbgStalkerA"},
				{"scene": C + "brush_stalker.tscn", "pos": Vector3(2.4, 0, -2.5), "facing": PI, "name": "DbgStalkerB"},
			])
			return true
		1:
			await _launch_debug_fight(f, [
				{"scene": C + "stray_relay_drone.tscn", "pos": Vector3(-2.6, 0, -3.0), "facing": PI, "name": "DbgDroneA"},
				{"scene": C + "stray_relay_drone.tscn", "pos": Vector3(2.6, 0, -3.0), "facing": PI, "name": "DbgDroneB"},
			])
			return true
		2:
			await _launch_debug_fight(f, [
				{"scene": C + "ironback_ram.tscn", "pos": Vector3(-2.0, 0, -2.5), "facing": PI, "name": "DbgRam"},
				{"scene": C + "brush_stalker.tscn", "pos": Vector3(2.4, 0, -2.2), "facing": PI, "name": "DbgStalker"},
			])
			return true
		3:
			await _launch_debug_fight(f, [
				{"scene": C + "goblin_fighter.tscn", "pos": Vector3(-2.0, 0, -2.2), "facing": PI, "name": "DbgRatkin"},
				{"scene": C + "bandit_arcanist.tscn", "pos": Vector3(2.4, 0, -3.8), "facing": PI, "name": "DbgArcanist"},
			])
			return true
		4:
			await _launch_debug_fight(f, [
				{"scene": C + "ogre_warrior.tscn", "pos": Vector3(0, 0, -2.8), "facing": PI, "name": "DbgOgre"},
			])
			return true
		5:
			await _launch_debug_fight(f, [
				{"scene": C + "ogre_warrior.tscn", "pos": Vector3(0.0, 0, -3.0), "facing": PI, "name": "DbgVarnak",
					"display": "Bandit Chief Varnak", "boss_flag": true, "hp_mult": 1.75, "scale": 1.12},
				{"scene": C + "bandit_arcanist.tscn", "pos": Vector3(3.0, 0, -4.2), "facing": PI, "name": "DbgVarnakLt",
					"display": "Varnak's Lieutenant", "hp_mult": 1.35},
				{"scene": C + "goblin_fighter.tscn", "pos": Vector3(-2.8, 0, -2.4), "facing": PI, "name": "DbgVarnakCut",
					"display": "Bandit Cutthroat", "hp_mult": 1.25},
			], true)
			return true
	return false


func _pick_forest_fight(f: FieldScene) -> bool:
	var pick: int = await f.talk_ui.choose(PackedStringArray([
		"Vine Stalker x2",
		"Relay Sentinel x2",
		"Concrete Brute (Solo)",
		"Concrete Brute + Vine Stalker",
		"Concrete Brute + Relay Sentinel",
		"BOSS: Tahba (Full Party)",
		"BOSS: Tahba (Solo 1v1)",
		"Back",
	]))
	match pick:
		0:
			await _launch_debug_fight(f, [
				{"scene": C + "vine_stalker.tscn", "pos": Vector3(-2.4, 0, -2.5), "facing": PI, "name": "DbgVineA"},
				{"scene": C + "vine_stalker.tscn", "pos": Vector3(2.4, 0, -2.5), "facing": PI, "name": "DbgVineB"},
			])
			return true
		1:
			await _launch_debug_fight(f, [
				{"scene": C + "relay_sentinel.tscn", "pos": Vector3(-2.8, 0, -3.2), "facing": PI, "name": "DbgRelA"},
				{"scene": C + "relay_sentinel.tscn", "pos": Vector3(2.8, 0, -3.2), "facing": PI, "name": "DbgRelB"},
			])
			return true
		2:
			await _launch_debug_fight(f, [
				{"scene": C + "concrete_brute.tscn", "pos": Vector3(0, 0, -3.0), "facing": PI, "name": "DbgBrute"},
			])
			return true
		3:
			await _launch_debug_fight(f, [
				{"scene": C + "concrete_brute.tscn", "pos": Vector3(-2.2, 0, -3.0), "facing": PI, "name": "DbgBrute"},
				{"scene": C + "vine_stalker.tscn", "pos": Vector3(2.6, 0, -2.2), "facing": PI, "name": "DbgVine"},
			])
			return true
		4:
			await _launch_debug_fight(f, [
				{"scene": C + "concrete_brute.tscn", "pos": Vector3(-2.2, 0, -3.0), "facing": PI, "name": "DbgBrute"},
				{"scene": C + "relay_sentinel.tscn", "pos": Vector3(2.8, 0, -3.8), "facing": PI, "name": "DbgRel"},
			])
			return true
		5:
			await _launch_debug_fight(f, [
				{"scene": C + "tahba_monk.tscn", "pos": Vector3(0, 0, -3.0), "facing": PI, "name": "DbgTahba", "display": "Tahba", "boss_flag": true},
			], true, false)
			return true
		6:
			await _launch_debug_fight(f, [
				{"scene": C + "tahba_monk.tscn", "pos": Vector3(0, 0, -3.0), "facing": PI, "name": "DbgTahbaSolo", "display": "Tahba", "boss_flag": true},
			], true, true)
			return true
	return false


func _pick_boss_rush_fight(f: FieldScene) -> bool:
	var pick: int = await f.talk_ui.choose(PackedStringArray([
		"Ratkin x2 + Kobold Archer",
		"Kobold Archer x2 (Team Tactics)",
		"Desert Shaman + Ogre Warrior",
		"BOSS: Stone Golem",
		"BOSS: Living Armor",
		"BOSS: Dragon Hatchling",
		"BOSS: Gale Maw (Wall Boss)",
		"Back",
	]))
	match pick:
		0:
			await _launch_debug_fight(f, [
				{"scene": C + "goblin_fighter.tscn", "pos": Vector3(-2.4, 0, -2.0), "facing": PI, "name": "DbgRatA"},
				{"scene": C + "goblin_fighter.tscn", "pos": Vector3(2.4, 0, -2.0), "facing": PI, "name": "DbgRatB"},
				{"scene": C + "kobold_archer.tscn", "pos": Vector3(0.0, 0, -4.5), "facing": PI, "name": "DbgKobold"},
			])
			return true
		1:
			await _launch_debug_fight(f, [
				{"scene": C + "kobold_archer.tscn", "pos": Vector3(-3.2, 0, -4.0), "facing": PI, "name": "DbgKoboldA"},
				{"scene": C + "kobold_archer.tscn", "pos": Vector3(3.2, 0, -4.0), "facing": PI, "name": "DbgKoboldB"},
			])
			return true
		2:
			await _launch_debug_fight(f, [
				{"scene": C + "orc_shaman.tscn", "pos": Vector3(-2.8, 0, -4.2), "facing": PI, "name": "DbgShaman"},
				{"scene": C + "ogre_warrior.tscn", "pos": Vector3(2.2, 0, -2.5), "facing": PI, "name": "DbgOgre"},
			])
			return true
		3:
			await _launch_debug_fight(f, [
				{"scene": C + "stone_golem.tscn", "pos": Vector3(0, 0, -4.0), "facing": PI, "name": "DbgStoneGolem", "boss_flag": true},
			], true)
			return true
		4:
			await _launch_debug_fight(f, [
				{"scene": C + "living_armor.tscn", "pos": Vector3(0, 0, -3.5), "facing": PI, "name": "DbgLivingArmor", "boss_flag": true},
			], true)
			return true
		5:
			await _launch_debug_fight(f, [
				{"scene": C + "dragon_hatchling.tscn", "pos": Vector3(0, 0, -4.0), "facing": PI, "name": "DbgDragon", "boss_flag": true},
			], true)
			return true
		6:
			await _launch_debug_fight(f, [
				{"scene": C + "gale_maw.tscn", "pos": Vector3(0, 0, -9.2), "facing": PI, "name": "DbgGaleMaw", "boss_flag": true},
			], true)
			return true
	return false


# =============================================================================
# 2. DRILL MASTER VEX (Level Ups, Marks, Learned Attacks, Arts, All Equipment)
# =============================================================================

func _trainer_menu(f: FieldScene, npc: Combatant) -> void:
	while true:
		var lv := PartyLevels.now()
		var sp := FieldState.skill_points_left(0, "knight")
		await f.say("Drill Master", "Party Lv %d | Marks %d | Wyr Free SP: %d. What do you need?" % [lv, FieldState.marks, sp], "soldier2", npc)
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			"Level Up (+1 Lv / +5 Lv / Set Lv)",
			"Add Marks (+1,000 / +5,000)",
			"Wyr Learned Attacks (Cleave / Feint / Aurora Pulse)",
			"Arts Book (Discover All / Reset)",
			"Grant All Equipment (Weapons, Armour & Accessories)",
			"Boss Skill Points & Story Flags",
			"Done",
		]))
		match pick:
			0:
				await _level_submenu(f)
			1:
				var mp: int = await f.talk_ui.choose(PackedStringArray(["+1,000 Marks", "+5,000 Marks", "Set to 0 Marks", "Back"]))
				if mp == 0:
					FieldState.marks += 1000
					Sfx.play("item_get", -4.0)
					f.show_message("+1,000 Marks! Total: %d" % FieldState.marks)
				elif mp == 1:
					FieldState.marks += 5000
					Sfx.play("item_get", -4.0)
					f.show_message("+5,000 Marks! Total: %d" % FieldState.marks)
				elif mp == 2:
					FieldState.marks = 0
					f.show_message("Marks reset to 0.")
			2:
				await _learned_attacks_submenu(f)
			3:
				await _arts_book_submenu(f)
			4:
				grant_all_equipment()
				Sfx.play("item_get", -4.0)
				f.show_message("Granted all %d weapons, armours, and accessories!" % Equipment.ITEMS.size())
			5:
				await _flags_submenu(f)
			_:
				return


static func set_party_level(target_lv: int) -> void:
	var lv := clampi(target_lv, 1, PartyLevels.MAX_LEVEL)
	FieldState.experience = PartyLevels.needed(lv)
	for i in FieldState.hp.size():
		FieldState.hp[i] = -1


static func grant_all_equipment() -> void:
	for id in Equipment.ITEMS.keys():
		FieldState.gain_item(String(id))


func _level_submenu(f: FieldScene) -> void:
	var cur := PartyLevels.now()
	var pick: int = await f.talk_ui.choose(PackedStringArray([
		"Level Up +1 (to Lv %d)" % mini(cur + 1, PartyLevels.MAX_LEVEL),
		"Level Up +5 (to Lv %d)" % mini(cur + 5, PartyLevels.MAX_LEVEL),
		"Set Lv 1 (Prologue Start)",
		"Set Lv 5 (Post-Compound)",
		"Set Lv 8 (Stone Forest)",
		"Set Lv 12 (Late Act 1)",
		"Set Lv 20 (Mid-Game)",
		"Back",
	]))
	var goals := [cur + 1, cur + 5, 1, 5, 8, 12, 20]
	if pick >= 0 and pick < goals.size():
		set_party_level(goals[pick])
		Sfx.play("item_get", -4.0)
		f.show_message("Party set to Lv %d! (HP restored; open Skills to spend SP)" % PartyLevels.now())


func _learned_attacks_submenu(f: FieldScene) -> void:
	while true:
		var c_on := "ON" if FieldState.flag("learned_cleave") else "off"
		var f_on := "ON" if FieldState.flag("learned_feint") else "off"
		var a_on := "ON" if FieldState.flag("learned_aurora_pulse") else "off"
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			"Toggle Cleave (Act 1): %s" % c_on,
			"Toggle Feint (Act 2): %s" % f_on,
			"Toggle Aurora Pulse (Act 3): %s" % a_on,
			"Unlock All 3 Learned Attacks",
			"Reset All Learned Attacks",
			"Back",
		]))
		match pick:
			0:
				FieldState.set_flag("learned_cleave", not FieldState.flag("learned_cleave"))
			1:
				FieldState.set_flag("learned_feint", not FieldState.flag("learned_feint"))
			2:
				FieldState.set_flag("learned_aurora_pulse", not FieldState.flag("learned_aurora_pulse"))
			3:
				FieldState.set_flag("learned_cleave", true)
				FieldState.set_flag("learned_feint", true)
				FieldState.set_flag("learned_aurora_pulse", true)
				Sfx.play("item_get", -4.0)
			4:
				FieldState.set_flag("learned_cleave", false)
				FieldState.set_flag("learned_feint", false)
				FieldState.set_flag("learned_aurora_pulse", false)
			_:
				return
		f.show_message("Wyr attacks: %s" % ", ".join(PackedStringArray(["Slash", "Sweep", "Thrust", "Guard Strike"] + FieldState.wyr_extra_attacks().slice(1))))


func _arts_book_submenu(f: FieldScene) -> void:
	var pick: int = await f.talk_ui.choose(PackedStringArray([
		"Discover All Wyr & Estar Story Arts",
		"Discover All Classes' Arts (Prologue Book)",
		"Forget All Prologue Arts",
		"Back",
	]))
	var was := ArtsBook.book
	ArtsBook.book = "prologue."
	if pick == 0 or pick == 1:
		# Discover Wyr's full 17-Art story pool as well as Mage (and optionally all other classes).
		var wyr_tmp := (load(C + "knight.tscn") as PackedScene).instantiate() as Combatant
		wyr_tmp.set_meta("extra_attacks", ["Sweep", "Cleave", "Feint", "Aurora Pulse"])
		for art in Moves.arts_of(wyr_tmp):
			ArtsBook.discover("knight", String(art["name"]))
		wyr_tmp.free()
		var classes := ["mage"] if pick == 0 else ["mage", "archer", "cleric", "assassin", "monk"]
		for cid in classes:
			for art in Moves.arts(cid):
				ArtsBook.discover(cid, String(art["name"]))
		Sfx.play("item_get", -4.0)
		f.show_message("Arts discovered in the story Arts Book!")
	elif pick == 2:
		ArtsBook.reset_prologue()
		f.show_message("Prologue Arts Book cleared.")
	ArtsBook.book = was


func _flags_submenu(f: FieldScene) -> void:
	while true:
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			"Boss SP — Haywire (%s)" % ("ON" if FieldState.flag("won_haywire") else "off"),
			"Boss SP — Varnak (%s)" % ("ON" if FieldState.flag("won_bandit_camp_boss") else "off"),
			"Aurora HUD & Telegraph Sight (%s)" % ("ON" if FieldState.flag("aurora") else "off"),
			"Wyr Helmet Off / Bracer (%s)" % ("ON" if FieldState.flag("helmet_off") else "off"),
			"Back",
		]))
		match pick:
			0:
				FieldState.set_flag("won_haywire", not FieldState.flag("won_haywire"))
			1:
				FieldState.set_flag("won_bandit_camp_boss", not FieldState.flag("won_bandit_camp_boss"))
			2:
				FieldState.set_flag("aurora", not FieldState.flag("aurora"))
			3:
				var on := not FieldState.flag("helmet_off")
				FieldState.set_flag("compound_fell", on)
				FieldState.set_flag("helmet_off", on)
				FieldState.set_flag("aurora", on)
				if f.leader and f.leader.figure:
					FieldScene.wyr_gear(f.leader.figure)
			_:
				return


# =============================================================================
# 3. MASTER TRADER (Access Every Shop in the Game from One List)
# =============================================================================

func open_shop(f: FieldScene, shop: Dictionary) -> void:
	if shop_window == null:
		shop_window = ShopWindow.new()
		f.talk_ui.get_parent().add_child(shop_window)
	shop_window.open(shop)
	await shop_window.closed
	f.refresh_party_weapons()


func _trader_menu(f: FieldScene, npc: Combatant) -> void:
	while true:
		await f.say("Master Trader", "Every storefront from Geldast and Hallingbough, right here. Which counter?", "quartermaster", npc)
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			"Hedda's Weapons (Geldast)",
			"Tobin's Armour (Geldast)",
			"Mirelle's Charms (Geldast)",
			"Torin's Forge & Outfitters (Hallingbough)",
			"Sera's Curio Cart (Hallingbough)",
			"All Passive & Chest Gear Boutique (Debug)",
			"Free Instant Pouch Refill + Max Caps",
			"Leave",
		]))
		match pick:
			0:
				await open_shop(f, GeldastDecor.SHOPS["hedda"])
			1:
				await open_shop(f, GeldastDecor.SHOPS["tobin"])
			2:
				await open_shop(f, GeldastDecor.SHOPS["mirelle"])
			3:
				await open_shop(f, HallingboughDecor.SHOPS["torin"])
			4:
				await open_shop(f, HallingboughDecor.SHOPS["sera"])
			5:
				await open_shop(f, ALL_PASSIVE_SHOP)
			6:
				for it_k in [Items.POTION, Items.ETHER, Items.REVIVE]:
					FieldState.set_flag("pouch_cap_" + it_k, true)
				FieldState.restock()
				Sfx.play("item_get", -4.0)
				f.show_message("Pouch maxed & refilled (%d Potions, %d Ethers, %d Revives)!" % [
					int(FieldState.pouch.get(Items.POTION, 0)),
					int(FieldState.pouch.get(Items.ETHER, 0)),
					int(FieldState.pouch.get(Items.REVIVE, 0)),
				])
			_:
				return


# =============================================================================
# 4. ROSTER CLERK (Live Party Composition & Steering Switcher)
# =============================================================================

static func party_preset(preset_id: String) -> Dictionary:
	match preset_id:
		"solo":
			return {
				"party": [C + "knight.tscn"],
				"names": ["Wyr"],
				"looks": [{}],
				"steer": false,
			}
		"estar":
			return {
				"party": [C + "knight.tscn", C + "mage.tscn"],
				"names": ["Wyr", "Estar"],
				"looks": [{}, {}],
				"steer": true,
			}
		"prologue":
			return {
				"party": FieldScene.PROLOGUE_PARTY.duplicate(),
				"names": FieldScene.PROLOGUE_NAMES.duplicate(),
				"looks": FieldScene.PROLOGUE_LOOKS.duplicate(),
				"steer": true,
			}
		"trio_archer":
			return {
				"party": [C + "knight.tscn", C + "mage.tscn", C + "archer.tscn"],
				"names": ["Wyr", "Estar", "Archer"],
				"looks": [{}, {}, {}],
				"steer": true,
			}
		"quad_balanced":
			return {
				"party": [C + "knight.tscn", C + "mage.tscn", C + "cleric.tscn", C + "monk.tscn"],
				"names": ["Wyr", "Estar", "Cleric", "Monk"],
				"looks": [{}, {}, {}, {}],
				"steer": true,
			}
		"quad_offense":
			return {
				"party": [C + "knight.tscn", C + "mage.tscn", C + "assassin.tscn", C + "archer.tscn"],
				"names": ["Wyr", "Estar", "Assassin", "Archer"],
				"looks": [{}, {}, {}, {}],
				"steer": true,
			}
	return party_preset("estar")


func _roster_menu(f: FieldScene, npc: Combatant) -> void:
	while true:
		var steer_txt := "ON" if FieldState.steer_unlocked else "off"
		await f.say("Roster Clerk", "Current party: %s. Party steering: %s." % [", ".join(PackedStringArray(FieldState.names)), steer_txt], "albert", npc)
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			"Wyr Solo (1 member — 30 AP/turn)",
			"Wyr + Estar (2 members — Act 1, 30 AP/turn)",
			"Wyr + Albert + Merlowe (3 members — 25 AP/turn)",
			"Wyr + Estar + Archer (3 members — 25 AP/turn)",
			"Wyr + Estar + Cleric + Monk (4 members — 20 AP/turn)",
			"Wyr + Estar + Assassin + Archer (4 members — 20 AP/turn)",
			"Toggle Party Steering: %s" % steer_txt,
			"Done",
		]))
		var ids := ["solo", "estar", "prologue", "trio_archer", "quad_balanced", "quad_offense"]
		if pick >= 0 and pick < ids.size():
			var pre := party_preset(ids[pick])
			FieldState.steer_unlocked = bool(pre["steer"])
			f.rebuild_party(pre["party"], pre["names"], pre["looks"])
			Sfx.play("menu_confirm")
			f.show_message("Party switched to: %s" % ", ".join(PackedStringArray(pre["names"])))
		elif pick == 6:
			FieldState.steer_unlocked = not FieldState.steer_unlocked
			f.show_message("Party steering %s." % ("enabled" if FieldState.steer_unlocked else "locked to Wyr"))
		else:
			return


# =============================================================================
# 5. SANDBOX TERMINAL (Full Heal, Tools, Save & Area Quick-Warp)
# =============================================================================

func _terminal_menu(f: FieldScene) -> void:
	while true:
		var pick: int = await f.talk_ui.choose(PackedStringArray([
			"Instant Full Heal + Full Pouch Refill",
			"Grant All Tools (Marble Bag, Winch-Hook, Surveyor's Slate)",
			"Quick-Warp to Area...",
			"Close",
		]))
		match pick:
			0:
				for i in FieldState.hp.size():
					FieldState.hp[i] = -1
				FieldState.restock()
				Sfx.play("heal")
				f.show_message("Party HP and Pouch fully restored!")
			1:
				FieldState.add_tool("marble_bag")
				FieldState.add_tool("winch_hook")
				FieldState.set_flag(FieldMinimap.FLAG)
				FieldState.set_flag("forest_winch_found")
				Sfx.play("item_get", -4.0)
				f.show_message("Granted Marble Bag, Winch-Hook, and Surveyor's Slate!")
			2:
				var wp: int = await f.talk_ui.choose(PackedStringArray([
					"Geldast Castle Town",
					"Hallingbough Village",
					"Bandit Camp (Hollow Stockade)",
					"Eremerth Stone Forest: Trailhead",
					"Eremerth High Overlook (Tahba Ring-Out)",
					"Back",
				]))
				var dests := [
					[R + "geldast_town.tscn", "from_transport"],
					[R + "hallingbough_village.tscn", "from_threshold"],
					[R + "fields_bandit_camp.tscn", "from_threshold"],
					[R + "forest_trailhead.tscn", "from_hallingbough"],
					[R + "forest_overlook.tscn", "from_skyway"],
				]
				if wp >= 0 and wp < dests.size():
					await f.go_to(dests[wp][0], dests[wp][1], true)
					return
			_:
				return
