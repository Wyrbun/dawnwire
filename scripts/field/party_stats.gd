class_name PartyStats
extends RefCounted
## The Prologue party's stats (Thiago, 5 Dec): what each class has at Lv 1,
## and how much of that each level adds. AP per turn doesn't grow with
## levels (the skill tree will raise it); the Boss Rush keeps its own
## numbers (these are applied only in the field and its fights).
##
## - hp: max HP.
## - str: Strength, for weapon hits. mag: Magic, for spells (the Mage's
##   attacks, any move with an element) and a bonus on heals.
## - def: Defence, cuts weapon damage taken: x 65 / (65 + def).
##   res: Resistance, the same for spells.
## - spd: Speed, how quickly their turn comes round.
## - luck: adds luck % to the damage of Perfect hits. It grows the least
##   of all. (It raised drop chances too, till Thiago cut that, 5 Dec.)
## - ap: AP per turn.

## Per-character base AP overrides (e.g. Estar starts at 50 AP; Albert keeps 25).
const MEMBER_BASE_AP := {
	"Estar": 50.0,
}

const BASE := {
	"knight": {"hp": 140, "str": 11, "mag": 4, "def": 14, "res": 6, "spd": 10.0, "luck": 5, "ap": 30.0},
	"mage": {"hp": 70, "str": 5, "mag": 12, "def": 5, "res": 12, "spd": 8.0, "luck": 6, "ap": 25.0},
	"cleric": {"hp": 90, "str": 8, "mag": 10, "def": 8, "res": 10, "spd": 9.0, "luck": 8, "ap": 30.0},
}
## Each level past the first adds this share of the Lv 1 value.
## (Luck grows the least of all: Thiago, 5 Dec.)
const GROWTH := {"hp": 0.08, "str": 0.06, "mag": 0.06, "def": 0.06, "res": 0.06, "spd": 0.015, "luck": 0.01}
## The order (and short names) they're listed in.
const ORDER := ["hp", "str", "mag", "def", "res", "spd", "luck"]
const NAMES := {"hp": "HP", "str": "Str", "mag": "Mag", "def": "Def", "res": "Res", "spd": "Spd", "luck": "Luck", "ap": "AP"}
const LONG_NAMES := {"hp": "HP", "str": "Strength", "mag": "Magic", "def": "Defence", "res": "Resistance", "spd": "Speed", "luck": "Luck", "ap": "AP per turn"}


static func has(class_id: String) -> bool:
	return BASE.has(class_id)


## A class's stats at a level (speed to one decimal, the rest whole).
static func at(class_id: String, level: int) -> Dictionary:
	var base: Dictionary = BASE[class_id]
	var out := {}
	for key in base:
		var grow := float(GROWTH.get(key, 0.0)) * (maxi(level, 1) - 1)
		var v := float(base[key]) * (1.0 + grow)
		out[key] = snappedf(v, 0.1) if key == "spd" or key == "ap" else roundi(v)
	return out


## Puts a class's stats at a level on a fighter (AP per turn too, unless
## its bar climbs by itself).
static func apply(fighter: Combatant, level: int, stats := {}) -> void:
	if not has(fighter.class_id):
		return
	var s := stats if not stats.is_empty() else at(fighter.class_id, level)
	fighter.max_hp = int(s["hp"])
	fighter.strength = int(s["str"])
	fighter.magic = int(s["mag"])
	fighter.defence = int(s["def"])
	fighter.resistance = int(s["res"])
	fighter.speed = float(s["spd"])
	fighter.luck = int(s["luck"])
	if not fighter.climbs():
		fighter.combo_limit = float(s["ap"])


## What went up between two levels: [[name, before, after], ...].
static func gains(class_id: String, from_level: int, to_level: int) -> Array:
	var out: Array = []
	if not has(class_id) or to_level <= from_level:
		return out
	var a := at(class_id, from_level)
	var b := at(class_id, to_level)
	for key in ORDER:
		if b[key] != a[key]:
			out.append([NAMES[key], a[key], b[key]])
	return out
