class_name FieldRewards
extends RefCounted
## What beating an enemy on the field is worth: experience, and the items
## it may drop (enemies don't drop Marks); by the enemy's name (copies'
## letters ignored).
##
## The Prologue (Thiago, 5 Dec): its five fights are the intake hall's
## sentry, the storage hall's three and the Haywire Automaton. A sentry is
## 30, the Automaton 60: Lv 2 after the intake hall, Lv 4 after the
## storage hall, Lv 5 after the Automaton (180). The rest are for the test
## rooms and later.

## Name -> [experience, [[item, chance 0-1], ...]].
const TABLE := {
	"Ratkin Fighter": [12, [["Potion", 0.35]]],
	"Kobold Archer": [14, [["Potion", 0.3], ["Ether", 0.1]]],
	"Bandit Arcanist": [18, [["Ether", 0.3]]],
	"Living Armor": [40, [["Revive", 0.25], ["Potion", 0.5]]],
	"Stone Golem": [40, [["Potion", 0.5]]],
	"Defective Sentry": [30, [["Potion", 0.35], ["Ether", 0.15]]],
	"Haywire Automaton": [60, [["Potion", 1.0]]],
	# Southern Geldast Fields (solo Wyr: Lv 5 -> Lv 7).
	"Brush Stalker": [22, [["Potion", 0.35]]],
	"Stray Relay Drone": [28, [["Ether", 0.3], ["Potion", 0.2]]],
	"Ironback Ram": [42, [["Potion", 0.6]]],
	# Bandit Camp Boss (Wyr + Estar).
	"Bandit Chief Varnak": [90, [["Potion", 1.0], ["Ether", 0.75]]],
	"Varnak's Lieutenant": [30, [["Ether", 0.5]]],
	# Eremerth Stone Forest (Lv 8 -> Lv 10).
	"Vine Stalker": [48, [["Potion", 0.35]]],
	"Concrete Brute": [68, [["Potion", 0.5]]],
	"Relay Sentinel": [56, [["Ether", 0.45]]],
	"Tahba": [160, [["Potion", 1.0], ["Ether", 1.0], ["Revive", 0.5]]],
}
const DEFAULT := [10, [["Potion", 0.2]]]


static func entry(display_name: String) -> Array:
	var base := display_name
	# "Kobold Archer B" -> "Kobold Archer"
	if base.length() > 2 and base[base.length() - 2] == " " and "ABCD".contains(base[base.length() - 1]):
		base = base.substr(0, base.length() - 2)
	return TABLE.get(base, DEFAULT)


static func experience(display_name: String) -> int:
	return int(entry(display_name)[0])


## The items this enemy drops this time (rolled with rng).
static func roll_drops(display_name: String, rng: RandomNumberGenerator) -> Array:
	var found: Array = []
	for drop in entry(display_name)[1]:
		if rng.randf() < float(drop[1]):
			found.append(String(drop[0]))
	return found
