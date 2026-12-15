class_name SkillPaths
extends RefCounted
## Skill Paths (Thiago, 5 Dec): each character has three paths, Damage,
## Defense and Support, more "paths" than a tree. Every step costs Skill
## Points; a fork asks for one of two sides. Points come from levels (often
## early, further apart later), bosses and, later, Hard dungeons: 51 in a
## whole game against about 66 for all three paths, so nobody gets
## everything (66 + an Accessory Slot node on each path, 69). Respec is
## free, any time. Each character starts with one
## point spent in the path of their role (Wyr: Defense).
##
## The paths give stats and AP per turn, new Abilities and changes to the
## moves they have: things a clever player can build around ("break the
## game"), with caps so it isn't easy. Only Wyr has paths for now (Albert
## and Merlowe are the Prologue's own and won't get any).
##
## A node: {"id", "path", "name", "cost", "desc"}, plus any of
##   "stats": {"str": 2, ...} (added to PartyStats), "hp_pct": 0.05 (max HP),
##   "ap": 5 (AP per turn), "ability": "Rampart" (a new Ability),
##   "options": [{"id", "name", "desc"}, ...] (a fork: one side only),
##   "start": true (taken from the start, can't be refunded).
## Every node's effect works in fights (the last of them 7 Dec).
## The taken list holds node ids, and for a fork the side's id.

const PATHS := ["damage", "defense", "support"]
const PATH_NAMES := {
	"damage": "Edge", "defense": "Bulwark", "support": "Oath",
	"mage_damage": "Pyre & Flux", "mage_defense": "Aegis Ward", "mage_support": "Pensé Link",
}


static func path_name(class_id: String, path: String) -> String:
	if class_id == "mage":
		return String(PATH_NAMES.get("mage_" + path, PATH_NAMES.get(path, path)))
	return String(PATH_NAMES.get(path, path))
const PATH_KINDS := {"damage": "Damage", "defense": "Defense", "support": "Support"}

## Levels that give a Skill Point: every level to 10, every 2 to 30, every
## 3 to 60, then 70, 80, 90 and 99 (33 in all).
static func level_point_levels() -> Array:
	var out: Array = []
	for lv in range(2, 11):
		out.append(lv)
	for lv in range(12, 31, 2):
		out.append(lv)
	for lv in range(33, 61, 3):
		out.append(lv)
	out.append_array([70, 80, 90, 99])
	return out

## Bosses that give a point when beaten (their "won_" flag).
const BOSS_FLAGS := ["won_haywire", "won_bandit_camp_boss"]

const NODES := {
	"knight": [
		# --- Defense: "Bulwark" (Wyr's role: the starting point is here) ---
		{"id": "steadfast", "path": "defense", "name": "Steadfast", "cost": 1, "start": true,
			"desc": "Defence +2, max HP +5%.", "stats": {"def": 2}, "hp_pct": 0.05},
		{"id": "hold_the_line", "path": "defense", "name": "Hold the Line", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "thick_hide", "path": "defense", "name": "Thick Hide", "cost": 1, "desc": "Defence +2, Resistance +2.", "stats": {"def": 2, "res": 2}},
		{"id": "defense_fork_1", "path": "defense", "name": "Brace or guard", "cost": 1, "options": [
			{"id": "iron_brace", "name": "Iron Brace", "desc": "While Wyr is Braced, allies within 3 m take 25% less damage too."},
			{"id": "unshaken", "name": "Unshaken", "desc": "Defending against a Smash lets through 25% of the damage instead of 60%."},
		]},
		{"id": "rampart", "path": "defense", "name": "Rampart", "cost": 2, "ability": "Rampart",
			"desc": "New Ability (35 AP): Wyr plants their shield. For 2 of their turns, allies behind them (a 120° cone at their back) take 30% less damage."},
		{"id": "hold_the_line_2", "path": "defense", "name": "Hold the Line II", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "sturdy", "path": "defense", "name": "Sturdy", "cost": 1, "desc": "Max HP +8%.", "hp_pct": 0.08},
		{"id": "defense_fork_2", "path": "defense", "name": "Answer or wall", "cost": 1, "options": [
			{"id": "retaliate", "name": "Retaliate", "desc": "A Parry while Braced makes Wyr's next Slash cost 0 AP (once per turn)."},
			{"id": "shield_wall_plus", "name": "Shield Wall+", "desc": "Shield Wall's barrier goes from 10% to 20% of max HP."},
		]},
		{"id": "guardians_poise", "path": "defense", "name": "Guardian's Poise", "cost": 1, "desc": "Brace costs 10 AP instead of 20, and 35% of damage taken while Defending becomes recoverable HP on your next turn."},
		{"id": "defense_slot", "path": "defense", "name": "Accessory Slot", "cost": 1, "accessory_slot": true,
			"desc": "One more accessory slot. (Every path has one; two of them count at most.)"},
		{"id": "hold_the_line_3", "path": "defense", "name": "Hold the Line III", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "martyrs_call", "path": "defense", "name": "Martyr's Call", "cost": 2,
			"desc": "While Taunt is up, each strike Wyr takes raises the party's max AP by 3 (at most +30 per Taunt)."},
		{"id": "iron_will", "path": "defense", "name": "Iron Will", "cost": 1, "desc": "Defence +3, Resistance +3.", "stats": {"def": 3, "res": 3}},
		{"id": "defense_fork_3", "path": "defense", "name": "Halt or hold", "cost": 1, "options": [
			{"id": "holdfast", "name": "Holdfast", "desc": "Guard Strike's halt goes from 0.5 s to 0.8 s."},
			{"id": "provoking_blow", "name": "Provoking Blow", "desc": "Guard Strike draws aggro for 2 turns instead of 1."},
		]},
		{"id": "bedrock", "path": "defense", "name": "Bedrock", "cost": 1, "desc": "Defence +3. While Braced, Wyr can't be knocked back.", "stats": {"def": 3}},
		{"id": "hold_the_line_4", "path": "defense", "name": "Hold the Line IV", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "unyielding", "path": "defense", "name": "Unyielding", "cost": 2,
			"desc": "Once per fight, a hit that would knock Wyr down from above 25% HP leaves them at 1 HP."},
		{"id": "last_bastion", "path": "defense", "name": "Last Bastion", "cost": 3,
			"desc": "Capstone. Once per fight, when an ally would be knocked down, Wyr steps in and takes the hit at half damage."},
		# --- Damage: "Edge" ---
		{"id": "honed", "path": "damage", "name": "Honed", "cost": 1, "desc": "Strength +2.", "stats": {"str": 2}},
		{"id": "quick_hands", "path": "damage", "name": "Quick Hands", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "keen_edge", "path": "damage", "name": "Keen Edge", "cost": 1, "desc": "Perfect hits do 10% more damage (on top of Luck's bonus)."},
		{"id": "damage_fork_1", "path": "damage", "name": "Flow or rend", "cost": 1, "options": [
			{"id": "follow_through", "name": "Follow Through", "desc": "A Thrust straight after a Slash on the Command Bar costs 10 AP instead of 15."},
			{"id": "rending_thrust", "name": "Rending Thrust", "desc": "Thrust leaves the target Rent for 2 of its turns: the party's hits on it do 5% more damage per Rent (stacks 3 times)."},
		]},
		{"id": "quick_hands_2", "path": "damage", "name": "Quick Hands II", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "momentum", "path": "damage", "name": "Momentum", "cost": 2,
			"desc": "Each Perfect in a combo adds 5% damage to the rest of that combo (at most +40%)."},
		{"id": "honed_2", "path": "damage", "name": "Honed II", "cost": 1, "desc": "Strength +3.", "stats": {"str": 3}},
		{"id": "damage_fork_2", "path": "damage", "name": "Finish or break", "cost": 1, "options": [
			{"id": "executioner", "name": "Executioner", "desc": "30% more damage to enemies under 30% HP."},
			{"id": "sunder", "name": "Sunder", "desc": "Smash-type moves and Crusader's Edge also fill 25% of a Stagger bar."},
		]},
		{"id": "swift_feet", "path": "damage", "name": "Swift Feet", "cost": 1, "desc": "Speed +0.5.", "stats": {"spd": 0.5}},
		{"id": "damage_slot", "path": "damage", "name": "Accessory Slot", "cost": 1, "accessory_slot": true,
			"desc": "One more accessory slot. (Every path has one; two of them count at most.)"},
		{"id": "quick_hands_3", "path": "damage", "name": "Quick Hands III", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "blade_oath", "path": "damage", "name": "Blade Oath", "cost": 2, "ability": "Blade Oath",
			"desc": "New Ability (30 AP): the next Art Wyr plays this turn costs 10 AP less and can't be Countered."},
		{"id": "unbroken_line", "path": "damage", "name": "Unbroken Line", "cost": 1,
			"desc": "If every hit of Crusader's Edge is Perfect, 20 AP comes back (once per turn)."},
		{"id": "damage_fork_3", "path": "damage", "name": "Weight or speed", "cost": 1, "options": [
			{"id": "heavy_hand", "name": "Heavy Hand", "desc": "Smash-type moves always knock back, 2 m further (Smash: 6 m)."},
			{"id": "clean_cuts", "name": "Clean Cuts", "desc": "Double Slash gets a third, lighter hit (0.6x)."},
		]},
		{"id": "honed_3", "path": "damage", "name": "Honed III", "cost": 1, "desc": "Strength +3, Luck +1.", "stats": {"str": 3, "luck": 1}},
		{"id": "quick_hands_4", "path": "damage", "name": "Quick Hands IV", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "battle_rhythm", "path": "damage", "name": "Battle Rhythm", "cost": 2,
			"desc": "A Parry makes the first hit of Wyr's next combo Perfect by itself (once per turn)."},
		{"id": "relentless", "path": "damage", "name": "Relentless", "cost": 3,
			"desc": "Capstone. After a combo where every hit was Perfect, Wyr's next turn comes 25% sooner (with Haste, at most 40% sooner)."},
		# --- Support: "Oath" ---
		{"id": "kind_heart", "path": "support", "name": "Kind Heart", "cost": 1, "desc": "Magic +2 (Light Heal grows with Magic).", "stats": {"mag": 2}},
		{"id": "shared_breath", "path": "support", "name": "Shared Breath", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "guarding_light", "path": "support", "name": "Guarding Light", "cost": 1,
			"desc": "Light Heal also heals the ally with the lowest HP by 50% of what it healed Wyr."},
		{"id": "support_fork_1", "path": "support", "name": "Reach or cover", "cost": 1, "options": [
			{"id": "wide_guard", "name": "Wide Guard", "desc": "Taunt's guard covers allies within 4.5 m instead of 3 m."},
			{"id": "cover", "name": "Cover", "desc": "Wyr's Block and Parry cover an ally within 2 m even without Taunt."},
		]},
		{"id": "shared_breath_2", "path": "support", "name": "Shared Breath II", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "rally", "path": "support", "name": "Rally", "cost": 2, "ability": "Rally",
			"desc": "New Ability (30 AP): allies within 6 m get 10 more AP on their next turn."},
		{"id": "steady_soul", "path": "support", "name": "Steady Soul", "cost": 1, "desc": "Resistance +3, Magic +2.", "stats": {"res": 3, "mag": 2}},
		{"id": "support_fork_2", "path": "support", "name": "Lift or share", "cost": 1, "options": [
			{"id": "vigil", "name": "Vigil", "desc": "Light Heal lifts a downed ally within 3 m back up at 10% HP (once per fight for each ally)."},
			{"id": "shared_brace", "name": "Shared Brace", "desc": "Brace also lands on the nearest ally."},
		]},
		{"id": "warm_hands", "path": "support", "name": "Warm Hands", "cost": 1, "desc": "Light Heal heals 25% of max HP instead of 20%."},
		{"id": "support_slot", "path": "support", "name": "Accessory Slot", "cost": 1, "accessory_slot": true,
			"desc": "One more accessory slot. (Every path has one; two of them count at most.)"},
		{"id": "shared_breath_3", "path": "support", "name": "Shared Breath III", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "banner", "path": "support", "name": "Banner", "cost": 2,
			"desc": "While Wyr is standing, the party's Perfects raise max AP by 2 more."},
		{"id": "support_fork_3", "path": "support", "name": "Mend or last", "cost": 1, "options": [
			{"id": "mending_wall", "name": "Mending Wall", "desc": "Shield Wall's barrier also clears one ailment."},
			{"id": "lasting_wall", "name": "Lasting Wall", "desc": "Shield Wall's barrier stays until it's broken."},
		]},
		{"id": "watchful", "path": "support", "name": "Watchful", "cost": 1, "desc": "Resistance +3. Taunt lasts 1 more turn.", "stats": {"res": 3}},
		{"id": "shared_breath_4", "path": "support", "name": "Shared Breath IV", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "second_oath", "path": "support", "name": "Second Oath", "cost": 2,
			"desc": "A Potion Wyr gives an ally also heals Wyr by half as much."},
		{"id": "steady_soul_2", "path": "support", "name": "Steady Soul II", "cost": 1, "desc": "Resistance +3, Magic +3.", "stats": {"res": 3, "mag": 3}},
		{"id": "sworn_shield", "path": "support", "name": "Sworn Shield", "cost": 3,
			"desc": "Capstone. Allies within 3 m of Wyr always take 15% less damage."},
	],
	"mage": [
		# --- Damage: "Pyre & Flux" (Estar's role: starting point is here) ---
		{"id": "sparking_conduit", "path": "damage", "name": "Sparking Conduit", "cost": 1, "start": true,
			"desc": "Magic +2. Starts every fight with 1 Focus charge (Bar 60).", "stats": {"mag": 2}},
		{"id": "flux_flow", "path": "damage", "name": "Flux Flow", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "elemental_catalyst", "path": "damage", "name": "Elemental Catalyst", "cost": 1,
			"desc": "Spells deal 15% more damage to enemies already Burning, Chilled, Frozen, or Staggered."},
		{"id": "mage_damage_fork_1", "path": "damage", "name": "Kindling or arc", "cost": 1, "options": [
			{"id": "pyroclasm", "name": "Pyroclasm", "desc": "Fire's Burn ticks 30% harder, and Flare detonates Burns for 1.25x damage."},
			{"id": "voltaic_surge", "name": "Voltaic Surge", "desc": "Lightning spells fill 25% more Stagger, and Chain Lightning jumps to 1 extra enemy."},
		]},
		{"id": "flux_flow_2", "path": "damage", "name": "Flux Flow II", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "kinetic_tap", "path": "damage", "name": "Kinetic Tap", "cost": 2,
			"desc": "Energy Blast, Arcane Barrage, and Arcane Overload get +4 max taps, and each tap adds +2% more damage."},
		{"id": "arcane_savant", "path": "damage", "name": "Arcane Savant", "cost": 1,
			"desc": "Magic +3.", "stats": {"mag": 3}},
		{"id": "mage_damage_fork_2", "path": "damage", "name": "Thermal or kinetic", "cost": 1, "options": [
			{"id": "frost_conduit", "name": "Frost Conduit", "desc": "Ice discounts Fire by 30% per stack (carry +30%, cap 60%)."},
			{"id": "shatterpoint", "name": "Shatterpoint", "desc": "Shatter hits 3.0x on Frozen and 2.0x on Chilled; her other spells deal +15% to Frozen enemies."},
		]},
		{"id": "quick_cast", "path": "damage", "name": "Quick Cast", "cost": 1,
			"desc": "Speed +0.5. Landing a Perfect Spell Code on a 3+ element Art restores 10 AP (once per turn).", "stats": {"spd": 0.5}},
		{"id": "mage_damage_slot", "path": "damage", "name": "Accessory Slot", "cost": 1, "accessory_slot": true,
			"desc": "One more accessory slot. (Every path has one; two of them count at most.)"},
		{"id": "flux_flow_3", "path": "damage", "name": "Flux Flow III", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "prism_channel", "path": "damage", "name": "Prism Channel", "cost": 2, "ability": "Prism Channel",
			"desc": "New Ability (20 AP): your next Art can't be Countered, and every spell in your next combo deals +8% damage per Focus charge held (up to +40%)."},
		{"id": "lingering_charge", "path": "damage", "name": "Lingering Charge", "cost": 1,
			"desc": "Casting a combo keeps 1 Focus charge (or 2 if every hit was a Perfect Spell Code) instead of resetting to 0."},
		{"id": "mage_damage_fork_3", "path": "damage", "name": "Focus or echo", "cost": 1, "options": [
			{"id": "deep_focus", "name": "Deep Focus", "desc": "Focus builds every 1.4 s instead of 2.0 s, and max Focus rises from 5 to 6 (+60 bar)."},
			{"id": "elemental_echo", "name": "Elemental Echo", "desc": "Multi-element Arts extend their ailments: Burn lasts +1 action; Ice Spear and Static Frost Freeze lasts +1 s."},
		]},
		{"id": "arc_mastery", "path": "damage", "name": "Arc Mastery", "cost": 1,
			"desc": "Magic +3, Luck +1. Spell Code Perfects deal 10% more damage.", "stats": {"mag": 3, "luck": 1}},
		{"id": "flux_flow_4", "path": "damage", "name": "Flux Flow IV", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "spellweave", "path": "damage", "name": "Spellweave", "cost": 2,
			"desc": "Casting an Art with 2+ distinct elements refunds 10 AP (15 AP for 3+ distinct elements, once per turn)."},
		{"id": "grand_convergence", "path": "damage", "name": "Grand Convergence", "cost": 3,
			"desc": "Capstone. Each distinct element cast in a combo adds +12% damage to the rest of that combo (+36% max); an all-Perfect combo using 3+ elements pulls Estar's next turn 25% sooner (cap 40% with Haste)."},
		# --- Defense: "Aegis Ward" ---
		{"id": "ward_touch", "path": "defense", "name": "Ward Touch", "cost": 1,
			"desc": "Resistance +2, max HP +5%.", "stats": {"res": 2}, "hp_pct": 0.05},
		{"id": "ward_reserve", "path": "defense", "name": "Ward Reserve", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "runic_plating", "path": "defense", "name": "Runic Plating", "cost": 1,
			"desc": "Defence +2, Resistance +2. When Arcane Barrier breaks, Estar gains a 10% max-HP shield.", "stats": {"def": 2, "res": 2}},
		{"id": "mage_defense_fork_1", "path": "defense", "name": "Thick or swift barrier", "cost": 1, "options": [
			{"id": "reinforced_barrier", "name": "Reinforced Barrier", "desc": "Arcane Barrier absorbs 2 hits before breaking instead of 1."},
			{"id": "quick_barrier", "name": "Quick Barrier", "desc": "Arcane Barrier costs 15 AP instead of 30 and immediately grants +1 Focus charge."},
		]},
		{"id": "aegis_shell", "path": "defense", "name": "Aegis Shell", "cost": 2, "ability": "Aegis Shell",
			"desc": "New Ability (35 AP): raise a ward dome giving Estar and allies within 5 m a 15% max-HP shield (2 turns)."},
		{"id": "ward_reserve_2", "path": "defense", "name": "Ward Reserve II", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "hardened_shell", "path": "defense", "name": "Hardened Shell", "cost": 1, "desc": "Max HP +8%.", "hp_pct": 0.08},
		{"id": "mage_defense_fork_2", "path": "defense", "name": "Blink or dome", "cost": 1, "options": [
			{"id": "phase_step", "name": "Phase Step", "desc": "Teleport costs 15 AP instead of 30; blinking away from an enemy within 3 m grants Arcane Barrier."},
			{"id": "aegis_shell_plus", "name": "Aegis Shell+", "desc": "Aegis Shell's barrier grows from 15% to 22% of max HP and stays until broken."},
		]},
		{"id": "static_ground", "path": "defense", "name": "Static Ground", "cost": 1,
			"desc": "Defence +3. While Arcane Barrier or a shield is up, Estar can't be knocked back and builds Focus 25% faster.", "stats": {"def": 3}},
		{"id": "mage_defense_slot", "path": "defense", "name": "Accessory Slot", "cost": 1, "accessory_slot": true,
			"desc": "One more accessory slot. (Every path has one; two of them count at most.)"},
		{"id": "ward_reserve_3", "path": "defense", "name": "Ward Reserve III", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "pense_grounding", "path": "defense", "name": "Pensé Grounding", "cost": 2,
			"desc": "Each hit Arcane Barrier absorbs raises party max AP by +6 (at most +24 per fight) and refunds 10 AP."},
		{"id": "ward_bastion_stat", "path": "defense", "name": "Ward Bastion", "cost": 1,
			"desc": "Defence +3, Resistance +3.", "stats": {"def": 3, "res": 3}},
		{"id": "mage_defense_fork_3", "path": "defense", "name": "Turret or frost", "cost": 1, "options": [
			{"id": "rooted_focus", "name": "Rooted Focus", "desc": "Walking 3.5 m loses a Focus charge instead of 2.0 m, and Estar takes 15% less damage while holding 3+ Focus."},
			{"id": "permafrost_chill", "name": "Permafrost Chill", "desc": "Chilled enemies walk at 30% speed instead of 50% and deal 15% less damage."},
		]},
		{"id": "counter_ward", "path": "defense", "name": "Counter-Ward", "cost": 1,
			"desc": "Resistance +3, max HP +5%. A Parry grants Estar +1 Focus charge and a 10% max-HP shield (once per turn).", "stats": {"res": 3}, "hp_pct": 0.05},
		{"id": "ward_reserve_4", "path": "defense", "name": "Ward Reserve IV", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "pense_failsafe", "path": "defense", "name": "Pensé Failsafe", "cost": 2,
			"desc": "Once per fight, a hit that would knock Estar down from above 25% HP leaves her at 1 HP and raises Arcane Barrier."},
		{"id": "archivist_bulwark", "path": "defense", "name": "Archivist Bulwark", "cost": 3,
			"desc": "Capstone. Once per fight, when an ally would be knocked down, Estar projects a remote ward from any range, negating the hit and giving them a 20% max-HP shield."},
		# --- Support: "Pensé Link" ---
		{"id": "archive_lore", "path": "support", "name": "Archive Lore", "cost": 1,
			"desc": "Magic +2, Resistance +1.", "stats": {"mag": 2, "res": 1}},
		{"id": "relay_cadence", "path": "support", "name": "Relay Cadence", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "long_enchant", "path": "support", "name": "Long Enchant", "cost": 1,
			"desc": "Enchant lasts 3 of Estar's turns instead of 2."},
		{"id": "mage_support_fork_1", "path": "support", "name": "Cost or potency", "cost": 1, "options": [
			{"id": "cheap_enchant", "name": "Cheap Enchant", "desc": "Enchant costs 15 AP instead of 30."},
			{"id": "elemental_infusion", "name": "Elemental Infusion", "desc": "Enchant converts 45% of allies' physical hits to Estar's Magic instead of 30% (and boosts its Burn and Push)."},
		]},
		{"id": "relay_cadence_2", "path": "support", "name": "Relay Cadence II", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "pense_bridge", "path": "support", "name": "Pensé Bridge", "cost": 2, "ability": "Pensé Bridge",
			"desc": "New Ability (30 AP): allies within 6 m get +15 AP on their next turn and have their active Enchant extended by +1 turn."},
		{"id": "scholar_insight", "path": "support", "name": "Scholar Insight", "cost": 1,
			"desc": "Resistance +3, Magic +2.", "stats": {"res": 3, "mag": 2}},
		{"id": "mage_support_fork_2", "path": "support", "name": "Blink or focus", "cost": 1, "options": [
			{"id": "blink_ward", "name": "Blink Ward", "desc": "Teleporting next to an ally gives both Estar and that ally a 12% max-HP shield and clears 1 ailment from that ally."},
			{"id": "shared_focus", "name": "Shared Focus", "desc": "While Estar stands still, the party's AP refills 80% faster instead of 50%."},
		]},
		{"id": "shared_enchant", "path": "support", "name": "Shared Enchant", "cost": 1,
			"desc": "Enchant also applies to Estar, adding its element's bonus effect (Burn, Chill, 1.5x Stagger, or Push) to all her spells."},
		{"id": "mage_support_slot", "path": "support", "name": "Accessory Slot", "cost": 1, "accessory_slot": true,
			"desc": "One more accessory slot. (Every path has one; two of them count at most.)"},
		{"id": "relay_cadence_3", "path": "support", "name": "Relay Cadence III", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "harmonic_chorus", "path": "support", "name": "Harmonic Chorus", "cost": 2,
			"desc": "When an Enchanted ally lands a Perfect hit, party max AP rises by +3 extra and Estar gains +1 Focus charge (once per ally turn)."},
		{"id": "mage_support_fork_3", "path": "support", "name": "Reach or mend", "cost": 1, "options": [
			{"id": "wide_relay", "name": "Wide Relay", "desc": "Pensé Bridge reaches 10 m and Teleport reaches 11 m instead of 8 m."},
			{"id": "siphon_relay", "name": "Siphon Relay", "desc": "Pensé Bridge also heals affected allies for 12% max HP and clears 1 ailment."},
		]},
		{"id": "resonance_tuning", "path": "support", "name": "Resonance Tuning", "cost": 1,
			"desc": "Resistance +3, Magic +2. Enemies hit by Enchanted allies are Primed, taking +10% damage from Estar's next spell.", "stats": {"res": 3, "mag": 2}},
		{"id": "relay_cadence_4", "path": "support", "name": "Relay Cadence IV", "cost": 1, "desc": "AP per turn +5.", "ap": 5},
		{"id": "ether_conduit", "path": "support", "name": "Ether Conduit", "cost": 2,
			"desc": "Using an Ether restores +25 extra AP and grants Estar 2 Focus charges; Potions Estar gives an ally also heal her for 50%."},
		{"id": "scholar_insight_2", "path": "support", "name": "Scholar Insight II", "cost": 1,
			"desc": "Resistance +3, Magic +3.", "stats": {"res": 3, "mag": 3}},
		{"id": "old_mind_harmony", "path": "support", "name": "Old Mind Harmony", "cost": 3,
			"desc": "Capstone. While any Enchant is active, all Enchanted allies take 15% less damage (from any distance) and move 10% faster on the timeline."},
	],
}


static func has_paths(class_id: String) -> bool:
	return NODES.has(class_id)


## A class's nodes on one path, in order.
static func path_nodes(class_id: String, path: String) -> Array:
	return (NODES.get(class_id, []) as Array).filter(func(n): return n["path"] == path)


static func node(class_id: String, id: String) -> Dictionary:
	for n in NODES.get(class_id, []):
		if n["id"] == id:
			return n
	return {}


## The nodes taken from the start (each class's role).
static func start_taken(class_id: String) -> Array:
	var out: Array = []
	for n in NODES.get(class_id, []):
		if n.get("start", false):
			out.append(n["id"])
	return out


## Whether a node is taken (a fork: either side).
static func is_taken(n: Dictionary, taken: Array) -> bool:
	if taken.has(n["id"]):
		return true
	for o in n.get("options", []):
		if taken.has(o["id"]):
			return true
	return false


## The side of a fork that's taken ("" if none).
static func side_taken(n: Dictionary, taken: Array) -> String:
	for o in n.get("options", []):
		if taken.has(o["id"]):
			return o["id"]
	return ""


## Points spent on the nodes taken.
static func spent(class_id: String, taken: Array) -> int:
	var total := 0
	for n in NODES.get(class_id, []):
		if is_taken(n, taken):
			total += int(n["cost"])
	return total


## Points earned: the starting one, levels, and bosses beaten.
static func earned(level: int, flags: Dictionary) -> int:
	var total := 1
	for lv in level_point_levels():
		if level >= lv:
			total += 1
	for f in BOSS_FLAGS:
		if bool(flags.get(f, false)):
			total += 1
	return total


## Why a node can't be taken now ("" if it can). side: a fork's side id.
static func blocked(class_id: String, id: String, side: String, taken: Array, points_left: int) -> String:
	var n := node(class_id, id)
	if n.is_empty():
		return "No such node"
	if is_taken(n, taken) and (side == "" or taken.has(side)):
		return "Already taken"
	var nodes := path_nodes(class_id, n["path"])
	var at := nodes.find(n)
	if at > 0 and not is_taken(nodes[at - 1], taken):
		return "Take %s first" % nodes[at - 1]["name"]
	if n.has("options") and side == "":
		return "Pick a side"
	# Swapping a fork's side is free (its cost is already paid).
	if not is_taken(n, taken) and int(n["cost"]) > points_left:
		return "Needs %d point%s" % [int(n["cost"]), "" if int(n["cost"]) == 1 else "s"]
	return ""


## Takes a node (a fork: that side, swapping the other one out). Returns
## the new taken list.
static func take(class_id: String, id: String, side: String, taken: Array) -> Array:
	var n := node(class_id, id)
	var out := taken.duplicate()
	for o in n.get("options", []):
		out.erase(o["id"])
	out.append(side if n.has("options") else id)
	return out


## Refunds a node and every node after it on its path (free; the starting
## node stays). Returns the new taken list.
static func refund(class_id: String, id: String, taken: Array) -> Array:
	var n := node(class_id, id)
	var nodes := path_nodes(class_id, n["path"])
	var out := taken.duplicate()
	for k in range(nodes.find(n), nodes.size()):
		var m: Dictionary = nodes[k]
		if m.get("start", false):
			continue
		out.erase(m["id"])
		for o in m.get("options", []):
			out.erase(o["id"])
	return out


## What the taken nodes add: {"str", "mag", "def", "res", "spd", "luck",
## "hp_pct", "ap"}.
static func bonuses(class_id: String, taken: Array) -> Dictionary:
	var out := {"str": 0, "mag": 0, "def": 0, "res": 0, "spd": 0.0, "luck": 0, "hp_pct": 0.0, "ap": 0}
	for n in NODES.get(class_id, []):
		if not is_taken(n, taken):
			continue
		for key in n.get("stats", {}):
			out[key] += n["stats"][key]
		out["hp_pct"] += float(n.get("hp_pct", 0.0))
		out["ap"] += int(n.get("ap", 0))
		for o in n.get("options", []):
			if taken.has(o["id"]):
				for key in o.get("stats", {}):
					out[key] += o["stats"][key]
				out["hp_pct"] += float(o.get("hp_pct", 0.0))
				out["ap"] += int(o.get("ap", 0))
	return out


## The effects (node and fork-side ids) and Abilities the taken nodes give.
static func effects(class_id: String, taken: Array) -> Dictionary:
	var out := {}
	for n in NODES.get(class_id, []):
		if not is_taken(n, taken):
			continue
		out[n["id"]] = true
		var s := side_taken(n, taken)
		if s != "":
			out[s] = true
	return out


static func abilities(class_id: String, taken: Array) -> Array:
	var out: Array = []
	for n in NODES.get(class_id, []):
		if n.has("ability") and is_taken(n, taken):
			out.append(n["ability"])
	return out


## (Fights) Whether a fighter has a path effect (set by the field's fights).
static func has(fighter: Node, effect_id: String) -> bool:
	return fighter != null and (fighter.get_meta("skill_effects", {}) as Dictionary).has(effect_id)


## Cleans a saved taken-node list against the current path layout: drops
## obsolete/renamed node IDs and any downstream nodes whose prerequisite was
## removed (returning their points as unspent Skill Points), and guarantees
## the class's starting node is present.
static func sanitize(class_id: String, taken: Array) -> Array:
	if not has_paths(class_id):
		return []
	var clean: Array = []
	for path in PATHS:
		var nodes := path_nodes(class_id, path)
		for n in nodes:
			if n.get("start", false):
				clean.append(n["id"])
				continue
			if n.has("options"):
				var picked := side_taken(n, taken)
				if picked != "":
					clean.append(picked)
				else:
					break
			elif taken.has(n["id"]):
				clean.append(n["id"])
			else:
				break
	return clean


## (Fights) Puts the taken nodes' effects and Abilities on a fighter.
static func equip(fighter: Combatant, taken: Array) -> void:
	var eff := effects(fighter.class_id, taken)
	fighter.set_meta("skill_effects", eff)
	fighter.set_meta("extra_skills", abilities(fighter.class_id, taken))
	if fighter.focus_max > 0:
		fighter.focus_max = 6 if eff.has("deep_focus") else 5
