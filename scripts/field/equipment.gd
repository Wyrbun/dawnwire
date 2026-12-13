class_name Equipment
extends RefCounted
## Equipment (Thiago, 6 Dec): a Weapon, Armour and Accessories. Weapons
## and armour are mostly stats (passives on them, later, weaker than the
## Skill Paths' and accessories'); accessories are the big customisation,
## each a passive that isn't on any Skill Path. Everyone has one accessory
## slot; each Skill Path has an Accessory Slot node on its main line, and up
## to two of those count (three slots at most).
##
## The Prologue's gear is stats only: Wyr's own sword and plate, one armour
## and one accessory, both from chests. Only Wyr equips anything (Albert and
## Merlowe are the Prologue's own).
##
## An item: {"name", "slot" ("weapon" / "armour" / "accessory"), "class"
## (who can wear it, "" anyone), "stats": {"str", "mag", "def", "res",
## "spd", "luck", "hp", "ap"} (hp: flat max HP), "desc", "passive" ("" none)}.

const SLOTS := ["weapon", "armour", "accessory"]
const SLOT_NAMES := {"weapon": "Weapon", "armour": "Armour", "accessory": "Accessory"}
## Accessory slots: one, plus one for each Accessory Slot node taken (two
## at most).
const BASE_ACCESSORIES := 1
const MAX_EXTRA_ACCESSORIES := 2

const ITEMS := {
	# Wyr's own: the Kingdom's issue (their stats are the class's own).
	# (Thiago, 9 Dec: "Guard's", was "Imperial"; the ids kept, for saves.)
	"imperial_sword": {"name": "Guard's Sword", "slot": "weapon", "class": "knight", "stats": {},
		"desc": "The Kingdom's issue blade. Well kept."},
	"imperial_plate": {"name": "Guard's Plate", "slot": "armour", "class": "knight", "stats": {},
		"desc": "The Kingdom's issue plate and mail, in its blue."},
	# Estar's own: Geldast Academy issue gear + her Pensé archive charm.
	"apprentice_staff": {"name": "Apprentice's Staff", "slot": "weapon", "class": "mage", "stats": {},
		"desc": "Geldast Academy's issue ash staff, capped with a copper focus ferrule. Slightly scorched near the tip."},
	"copper_coil_staff": {"name": "Copper-Coiled Staff", "slot": "weapon", "class": "mage",
		"stats": {"mag": 3, "res": 1}, "price": 300,
		"desc": "An Academy field staff wound with salvaged copper wire. Channels elemental codes cleanly and steadies stray sparks."},
	"apprentice_robes": {"name": "Apprentice's Robes", "slot": "armour", "class": "mage", "stats": {},
		"desc": "The Academy's purple-dyed wool robes, stitched with brass thread to ground stray sparks."},
	"archive_tuning_charm": {"name": "Archive Tuning Charm", "slot": "accessory", "class": "",
		"stats": {"mag": 2, "res": 2}, "price": 240,
		"desc": "A tiny brass tuning fork on a cord, nicked from the Academy's Pensé archives. It hums faintly near Old Mind hardware."},
	# The Prologue's finds (chests).
	"salvaged_plating": {"name": "Salvaged Plating", "slot": "armour", "class": "knight",
		"stats": {"def": 4, "res": 3, "hp": 12}, "price": 360,
		"desc": "Plates off an old machine, strapped over mail. Heavier, and it turns sparks."},
	"miners_token": {"name": "Miner's Token", "slot": "accessory", "class": "",
		"stats": {"luck": 3, "spd": 0.4}, "price": 300,
		"desc": "A worn brass shift token on a cord. Miners swore it brought them home."},
	# Geldast's shops (Thiago, 9 Dec: the stock and prices as drafted; the
	# descriptions are drafts). "price": what a shop asks, in Marks; it pays
	# half (SELL_SHARE). No price: no shop will take it (the Guard's issue).
	# Hedda's weapons, forged from Ancient scrap.
	"rebar_blade": {"name": "Rebar Blade", "slot": "weapon", "class": "knight",
		"stats": {"str": 3}, "price": 280,
		"desc": "A length of old rebar, hammered flat and ground sharp. Heavy at the tip."},
	"springsteel_sword": {"name": "Springsteel Sword", "slot": "weapon", "class": "knight",
		"stats": {"str": 5, "spd": 0.2}, "price": 520,
		"desc": "Forged from a car's leaf spring. Light, quick, and it rings when it lands."},
	# Tobin's armour, beaten out of car doors and road signs.
	"signplate_mail": {"name": "Signplate Mail", "slot": "armour", "class": "knight",
		"stats": {"def": 3, "res": 1}, "price": 240,
		"desc": "Road signs riveted over mail. If you look, the old words still show."},
	"door_panel_plate": {"name": "Door-Panel Plate", "slot": "armour", "class": "knight",
		"stats": {"def": 6, "hp": 15, "spd": -0.2}, "price": 480,
		"desc": "A car door's steel, beaten into plate. Heavy, and very hard to argue with."},
	# Mirelle's charms, strung from things found in the ruins.
	"bottle_cap_charm": {"name": "Bottle-Cap Charm", "slot": "accessory", "class": "",
		"stats": {"luck": 2}, "price": 120,
		"desc": "Bottle caps on a string. Mirelle swears it's lucky. She swears that about all of them."},
	"glass_bead_bracelet": {"name": "Glass-Bead Bracelet", "slot": "accessory", "class": "",
		"stats": {"res": 3}, "price": 200,
		"desc": "Old glass beads, worn smooth. They catch the light like water."},
	"watch_face_pendant": {"name": "Watch-Face Pendant", "slot": "accessory", "class": "",
		"stats": {"spd": 0.3}, "price": 220,
		"desc": "A watch face with no hands left. It still feels like it's hurrying."},
	"somebodys_key": {"name": "Somebody's Key", "slot": "accessory", "class": "",
		"stats": {"hp": 15}, "price": 260,
		"desc": "A key to something. Nobody knows what. That's the charm."},
}

## A shop pays this share of an item's price.
const SELL_SHARE := 0.5

## Wyr's gear at the start of the Prologue.
const START_EQUIPPED := {"weapon": "imperial_sword", "armour": "imperial_plate", "accessory": []}
const START_OWNED := ["imperial_sword", "imperial_plate"]
const ESTAR_START_EQUIPPED := {"weapon": "apprentice_staff", "armour": "apprentice_robes", "accessory": ["archive_tuning_charm"]}
const ESTAR_START_OWNED := ["apprentice_staff", "apprentice_robes", "archive_tuning_charm"]


static func item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


## What a shop asks for an item (0: not for sale), and what it pays.
static func price(id: String) -> int:
	return int(item(id).get("price", 0))


static func sell_price(id: String) -> int:
	return int(floor(price(id) * SELL_SHARE))


static func item_name(id: String) -> String:
	return String(item(id).get("name", id))


## How many accessory slots a character has, from the Skill Paths taken.
static func accessory_slots(class_id: String, taken: Array) -> int:
	var extra := 0
	for n in SkillPaths.NODES.get(class_id, []):
		if n.get("accessory_slot", false) and SkillPaths.is_taken(n, taken):
			extra += 1
	return BASE_ACCESSORIES + mini(extra, MAX_EXTRA_ACCESSORIES)


## What the equipped items add: {"str", "mag", "def", "res", "spd", "luck",
## "hp", "ap"}.
static func bonuses(equipped: Dictionary) -> Dictionary:
	var out := {"str": 0, "mag": 0, "def": 0, "res": 0, "spd": 0.0, "luck": 0, "hp": 0, "ap": 0}
	var ids: Array = [equipped.get("weapon", ""), equipped.get("armour", "")]
	ids.append_array(equipped.get("accessory", []))
	for id in ids:
		var stats: Dictionary = item(String(id)).get("stats", {})
		for key in stats:
			out[key] += stats[key]
	return out


## Items owned that fit a slot (for a class).
static func owned_for(slot: String, class_id: String, owned: Array) -> Array:
	return owned.filter(func(id):
		var it := item(String(id))
		return String(it.get("slot", "")) == slot and (String(it.get("class", "")) == "" or String(it["class"]) == class_id))


## "Def +4, Res +3, HP +12" for an item's stats.
static func stats_text(id: String) -> String:
	var stats: Dictionary = item(id).get("stats", {})
	if stats.is_empty():
		return "No bonus"
	var names := {"str": "Str", "mag": "Mag", "def": "Def", "res": "Res", "spd": "Spd", "luck": "Luck", "hp": "HP", "ap": "AP"}
	var parts: PackedStringArray = []
	for key in ["hp", "ap", "str", "mag", "def", "res", "spd", "luck"]:
		if stats.has(key):
			var v = stats[key]
			parts.append("%s %s%s" % [names[key], "+" if float(v) >= 0 else "", ("%.1f" % v) if typeof(v) == TYPE_FLOAT else str(v)])
	return ", ".join(parts)
