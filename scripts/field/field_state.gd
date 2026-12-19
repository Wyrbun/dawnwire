class_name FieldState
extends RefCounted
## The Prologue's progress that outlives a room or a fight: who's in the
## party and their HP, the item pouch, experience, the enemies beaten
## (they stay gone until the party uses a save point), and where a lost
## fight sends the party (the last save point, or the dungeon's entrance).
## Static, so the field and the battle scenes share it. Saved to disk by
## PrologueSave (the terminals' slots and the Quick Save).

## Party members (scene paths), in order: the leader first.
static var party: Array = []
## Each member's look (an Npc look, {} for the fighter's own) and name:
## the Prologue's Mage and Cleric are Albert and Merlowe.
static var looks: Array = []
static var names: Array = []
## HP of each member (same order); -1 = full.
static var hp: Array = []
## The item pouch: Items.POTION / ETHER / REVIVE -> count. It carries over
## between fights (the camp's quartermaster refills it; save points don't,
## for now: Thiago).
static var pouch := {}
## Story flags: things that have happened ("camp_arrival", "pouch_given"...).
static var flags := {}
## Experience earned so far, shared by the party (PartyLevels: the level).
static var experience := 0
## Marks, the currency (Thiago, 9 Dec; it was "Credits"): the Ancients' own
## coins, dug out of the ruins. Nobody alive can make them (nobody can match
## the metal or the stamping), and every kingdom finds the same ones, so
## they're good everywhere and no king can cheapen them. Named for the
## markings on them nobody can read. Found in chests.
static var marks := 0
## How much AP each member can spend in a turn (same order as party);
## -1 = their class's own (combo_limit in the fighter scene). Abilities
## will raise it later (Thiago, 1 Dec).
static var ap: Array = []
## Wyr's Skill Paths: the nodes (and fork sides) taken (SkillPaths).
## Only the leader has paths in the Prologue (Thiago, 5 Dec).
static var skills: Array = []
static var member_skills := {}
## Equipment (Thiago, 6 Dec): Wyr's equipped gear ({"weapon", "armour",
## "accessory": [ids]}) and everything owned (item ids, Equipment.ITEMS).
## Only the leader equips anything in the Prologue.
static var equipped := {}
static var member_equipped := {}
static var owned: Array = []
## The Skill Paths window has been opened before (its long opening
## animation plays only the first time).
static var skills_seen := false
## Enemies beaten: "room path:enemy name" -> true.
static var beaten := {}
## Where a lost fight sends the party.
static var respawn_room := ""
static var respawn_entry := ""
## The soldiers can be steered in fights. Never in the Prologue (Thiago:
## you play as Wyr only, all the way through).
static var steer_unlocked := false
## Tools the party has ("marble_bag"...), in the order found, and which
## is in hand (FieldTools: Use Tool / Switch Tool).
static var tools: Array = []
static var tool := 0
## A fight that just ended, for the field to pick up (FieldFight), or null.
static var returning: FieldFight = null
## Mini-map fog-of-war: room_path -> {"gx,gz": true}, and dungeon/room reveal flags.
static var map_explored: Dictionary = {}
static var map_revealed: Dictionary = {}

## A new Prologue's pouch.
const START_POUCH := {"Potion": 3, "Ether": 2, "Revive": 1}


static func new_game(members: Array, room: String, entry: String) -> void:
	FieldScene.music_hold = ""
	PrologueSave.play_time = 0.0
	PrologueSave.place = {}
	if members == FieldScene.PROLOGUE_PARTY:
		ArtsBook.reset_prologue()
	party = members.duplicate()
	var prologue := members == FieldScene.PROLOGUE_PARTY
	looks = FieldScene.PROLOGUE_LOOKS.duplicate() if prologue else []
	names = FieldScene.PROLOGUE_NAMES.duplicate() if prologue else []
	hp = []
	ap = []
	for m in party:
		hp.append(-1)
		ap.append(-1)
	pouch = START_POUCH.duplicate()
	flags = {}
	experience = 0
	marks = 0
	skills = SkillPaths.start_taken("knight") if prologue else []
	member_skills = {}
	skills_seen = false
	equipped = Equipment.START_EQUIPPED.duplicate(true) if prologue else {}
	member_equipped = {}
	owned = Equipment.START_OWNED.duplicate() if prologue else []
	beaten = {}
	respawn_room = room
	respawn_entry = entry
	steer_unlocked = false
	tools = []
	tool = 0
	returning = null
	map_explored = {}
	map_revealed = {}


static func look(i: int) -> Dictionary:
	return looks[i] if i < looks.size() else {}


static func member_name(i: int) -> String:
	return String(names[i]) if i < names.size() else ""


static func enemy_id(room_path: String, enemy_name: String) -> String:
	return "%s:%s" % [room_path, enemy_name]


static func is_beaten(room_path: String, enemy_name: String) -> bool:
	return beaten.has(enemy_id(room_path, enemy_name))


## Only the first `keep` members stay in the party (the others leave the
## story for now: Albert and Merlowe, sent back to the camp).
static func keep_party(keep: int) -> void:
	party = party.slice(0, keep)
	looks = looks.slice(0, keep)
	names = names.slice(0, keep)
	hp = hp.slice(0, keep)
	ap = ap.slice(0, keep)


## Fast class_id lookup from party slot scene path (no scene instantiation).
static func class_id_of(i: int) -> String:
	if i < 0 or i >= party.size():
		return "knight" if i == 0 else ""
	var base := String(party[i]).get_file().get_basename()
	return base if PartyStats.has(base) or SkillPaths.has_paths(base) else ""


## Guest party members (Prologue-only soldiers) who stay locked in Arts,
## Equipment, and Skill Paths. Permanent party members (Estar and anyone who
## joins later) are automatically unlocked.
const GUEST_NAMES := ["Albert", "Merlowe"]


static func is_guest(i: int) -> bool:
	if i <= 0:
		return false
	return GUEST_NAMES.has(member_name(i))


## Whether party slot `i` has Skill Paths & Equipment unlocked.
## Wyr (slot 0) and any permanent party member with Skill Paths do; guests stay locked.
static func is_customizable(i: int, class_id := "") -> bool:
	if i < 0 or is_guest(i):
		return false
	var cid := class_id if class_id != "" else class_id_of(i)
	if cid == "" or not SkillPaths.has_paths(cid):
		return false
	return true


## A member's taken Skill Path nodes for slot `i` (defaulting to the
## class's starting nodes if not yet customized).
static func skills_of(i: int, class_id := "") -> Array:
	if i == 0:
		return skills
	if not is_customizable(i, class_id):
		return []
	if member_skills.has(i):
		var cid_now := class_id if class_id != "" else class_id_of(i)
		if cid_now != "" and SkillPaths.has_paths(cid_now):
			var cleaned := SkillPaths.sanitize(cid_now, member_skills[i] as Array)
			if cleaned != (member_skills[i] as Array):
				member_skills[i] = cleaned
		return member_skills[i] as Array
	var cid := class_id if class_id != "" else class_id_of(i)
	if cid != "" and SkillPaths.has_paths(cid):
		member_skills[i] = SkillPaths.start_taken(cid)
		return member_skills[i] as Array
	return []


## A member's equipped gear dictionary for slot `i`.
## Initializes Estar's Academy gear + accessory automatically on first access.
static func equipped_of(i: int, class_id := "") -> Dictionary:
	if i == 0:
		return equipped
	if not is_customizable(i, class_id):
		return {}
	if member_equipped.has(i):
		return member_equipped[i] as Dictionary
	var cid := class_id if class_id != "" else class_id_of(i)
	if cid == "mage":
		for item_id in Equipment.ESTAR_START_OWNED:
			gain_item(item_id)
		member_equipped[i] = Equipment.ESTAR_START_EQUIPPED.duplicate(true)
		return member_equipped[i] as Dictionary
	return {}


static func set_skills_of(i: int, taken: Array) -> void:
	if i == 0:
		skills = taken
	else:
		member_skills[i] = taken


## A member's stats at the party's level, with the Skill Paths' bonuses
## for any class that has Skill Paths (Wyr, Estar...).
static func stats_of(i: int, class_id: String) -> Dictionary:
	if not PartyStats.has(class_id):
		return {}
	var st := PartyStats.at(class_id, PartyLevels.now())
	var mname := member_name(i)
	if PartyStats.MEMBER_BASE_AP.has(mname):
		st["ap"] = float(PartyStats.MEMBER_BASE_AP[mname])
	if is_customizable(i, class_id):
		var taken := skills_of(i, class_id)
		var b := SkillPaths.bonuses(class_id, taken)
		for key in ["str", "mag", "def", "res", "luck"]:
			st[key] = int(st[key]) + int(b[key])
		st["spd"] = snappedf(float(st["spd"]) + float(b["spd"]), 0.1)
		st["hp"] = roundi(float(st["hp"]) * (1.0 + float(b["hp_pct"])))
		st["ap"] = float(st["ap"]) + float(b["ap"])
	var eq := equipped_of(i, class_id)
	if not eq.is_empty():
		# Equipment (flat, after the paths' share of HP).
		var e := Equipment.bonuses(eq)
		for key in ["str", "mag", "def", "res", "luck", "hp"]:
			st[key] = int(st[key]) + int(e[key])
		st["spd"] = snappedf(float(st["spd"]) + float(e["spd"]), 0.1)
		st["ap"] = float(st["ap"]) + float(e["ap"])
	return st


## Accessory slots for party slot `i` (from their Skill Paths' Accessory Slot nodes).
static func accessory_slots(i := 0, class_id := "") -> int:
	var cid := class_id if class_id != "" else class_id_of(i)
	if cid == "" and i == 0:
		cid = "knight"
	return Equipment.accessory_slots(cid, skills_of(i, cid))


## Which party slot is currently wearing `id` (-1 if nobody).
static func worn_by(id: String) -> int:
	if id == "":
		return -1
	for idx in party.size():
		var eq := equipped_of(idx)
		if eq.is_empty():
			continue
		if String(eq.get("weapon", "")) == id or String(eq.get("armour", "")) == id 				or (eq.get("accessory", []) as Array).has(id):
			return idx
	return -1


## Puts an owned item on party slot `i` (an accessory: into slot `k`).
## If another party member is wearing that unique item, it moves off them cleanly.
static func equip(id: String, k := 0, i := 0) -> bool:
	var it := Equipment.item(id)
	if it.is_empty() or not owned.has(id):
		return false
	var cid := class_id_of(i)
	if cid == "" and i == 0:
		cid = "knight"
	if not is_customizable(i, cid):
		return false
	var eq := equipped_of(i, cid)
	var slot := String(it["slot"])
	if slot == "accessory":
		if k < 0 or k >= accessory_slots(i, cid):
			return false
		# Remove from any other party member who is currently wearing this accessory.
		for other in party.size():
			if other == i:
				continue
			var oeq := equipped_of(other)
			var oacc: Array = (oeq.get("accessory", []) as Array).duplicate()
			var oidx := oacc.find(id)
			if oidx >= 0:
				oacc[oidx] = ""
				oeq["accessory"] = oacc
		var acc: Array = (eq.get("accessory", []) as Array).duplicate()
		var old := acc.find(id)
		if old >= 0:
			acc[old] = ""  # (from another slot: moved)
		while acc.size() <= k:
			acc.append("")
		acc[k] = id
		eq["accessory"] = acc
	else:
		eq[slot] = id
	return true


## Takes an accessory off party slot `i` (weapons and armour are swapped, not removed).
static func unequip_accessory(k: int, i := 0) -> void:
	var eq := equipped_of(i)
	if eq.is_empty():
		return
	var acc: Array = (eq.get("accessory", []) as Array).duplicate()
	if k < acc.size():
		acc[k] = ""
	eq["accessory"] = acc


## Accessories in slots that are gone (a Skill Path refunded) come off.
static func fit_accessories(i := 0) -> void:
	var eq := equipped_of(i)
	if eq.is_empty():
		return
	var slots := accessory_slots(i)
	var acc: Array = eq.get("accessory", [])
	if acc.size() > slots:
		eq["accessory"] = acc.slice(0, slots)


static func gain_item(id: String) -> void:
	if not owned.has(id):
		owned.append(id)


## Skill Points left to spend for party slot `i` (default 0).
static func skill_points_left(i := 0, class_id := "") -> int:
	var cid := class_id if class_id != "" else class_id_of(i)
	if cid == "" and i == 0:
		cid = "knight"
	if not is_customizable(i, cid):
		return 0
	var taken := skills_of(i, cid)
	return SkillPaths.earned(PartyLevels.now(), flags) - SkillPaths.spent(cid, taken)


## Total unspent Skill Points across all party members who have Skill Paths.
static func total_skill_points_left() -> int:
	var total := 0
	for i in party.size():
		var cid := class_id_of(i)
		if is_customizable(i, cid):
			total += maxi(skill_points_left(i, cid), 0)
	return total


## A member's AP per turn: their own, or the class's (from the scene).
static func ap_per_turn(i: int, fighter: Combatant) -> int:
	if i < ap.size() and int(ap[i]) >= 0:
		return int(ap[i])
	if PartyStats.has(fighter.class_id):
		return int(stats_of(i, fighter.class_id)["ap"])
	return int(fighter.combo_limit)


## A member's max HP at the party's level (base: the fighter scene's).
## i: their place in the party (classes with Skill Paths get their path HP%).
static func max_hp(fighter: Combatant, i := -1) -> int:
	if PartyStats.has(fighter.class_id):
		var idx := i if i >= 0 else 0
		return int(stats_of(idx, fighter.class_id)["hp"])
	return PartyLevels.max_hp(fighter.max_hp, PartyLevels.now())


static func flag(name: String) -> bool:
	return bool(flags.get(name, false))


## Story-only extra attacks Wyr knows (Sweep from the start, plus Act-learned
## attacks unlocked via story flags). Unlearned attacks stay completely invisible.
static func wyr_extra_attacks() -> Array[String]:
	var extra: Array[String] = ["Sweep"]
	if flag("learned_cleave"):
		extra.append("Cleave")
	if flag("learned_feint"):
		extra.append("Feint")
	if flag("learned_aurora_pulse"):
		extra.append("Aurora Pulse")
	return extra


static func set_flag(name: String, on := true) -> void:
	flags[name] = on


## The camp's quartermaster tops the pouch back up to a full kit. Returns
## true if anything was missing.
static func pouch_cap(item: String) -> int:
	return int(START_POUCH.get(item, 0)) + (1 if flag("pouch_cap_" + item) else 0)


## Adds `amount` of a pouch item up to `pouch_cap(item)`. Any excess is
## immediately used to heal the party member with the lowest current HP
## (35% of max HP per excess item, matching a Potion).
static func add_pouch_item(item: String, amount := 1) -> Dictionary:
	if amount <= 0:
		return {"stored": 0, "overflow": 0, "healed_name": "", "healed_hp": 0}
	var cap := pouch_cap(item)
	var cur := int(pouch.get(item, 0))
	var room := maxi(cap - cur, 0)
	var stored := mini(amount, room)
	var overflow := amount - stored
	if stored > 0:
		pouch[item] = cur + stored
	var healed_name := ""
	var total_healed := 0
	var heal_share := float(Items.info(Items.POTION)["heal"])
	for _k in overflow:
		var best_i := -1
		var best_hp := 999999
		var best_max := 0
		for i in party.size():
			var cid := class_id_of(i)
			var st := stats_of(i, cid)
			var mhp := int(st.get("hp", 100))
			var chp := mhp if (i >= hp.size() or int(hp[i]) < 0) else int(hp[i])
			if chp < mhp and chp < best_hp:
				best_i = i
				best_hp = chp
				best_max = mhp
		if best_i >= 0:
			var gain := mini(ceili(float(best_max) * heal_share), best_max - best_hp)
			if best_i < hp.size():
				hp[best_i] = -1 if best_hp + gain >= best_max else best_hp + gain
			total_healed += gain
			if healed_name == "":
				healed_name = member_name(best_i)
			elif healed_name != member_name(best_i):
				healed_name = "the party"
	if total_healed > 0:
		Sfx.play("heal_spell", -4.0)
	return {"stored": stored, "overflow": overflow, "healed_name": healed_name, "healed_hp": total_healed}


## Short human-readable description of a pouch item gain (for chest/reward popups).
static func describe_pouch_gain(item: String, amount: int, res: Dictionary) -> String:
	var label := ("*%d %ss*" % [amount, item]) if amount > 1 else ("*%s*" % item)
	var overflow := int(res.get("overflow", 0))
	if overflow <= 0:
		return label
	var healed_hp := int(res.get("healed_hp", 0))
	var healed_name := String(res.get("healed_name", ""))
	if healed_hp > 0:
		return "%s (pouch full — healed %s for +%d HP)" % [label, healed_name, healed_hp]
	return "%s (pouch full)" % label


static func restock() -> bool:
	var added := false
	for item in START_POUCH:
		var cap := pouch_cap(item)
		if int(pouch.get(item, 0)) < cap:
			pouch[item] = cap
			added = true
	return added


## A save point: everyone healed, every enemy back, and a lost fight
## comes back here. The pouch isn't refilled (Thiago: not for now).
static func dungeon_group_of(room_path: String) -> String:
	var base := room_path.get_file().get_basename()
	if base.begins_with("mine"):
		return "coal_mines"
	if base.begins_with("compound_"):
		return "compound"
	if base.begins_with("bandit_bunker_"):
		return "bandit_bunker"
	if base.begins_with("fields_"):
		return "southern_fields"
	if base in ["forest_balconies", "forest_skyway", "forest_overlook", "forest_border_gate"]:
		return "northern_forest_upper"
	if base.begins_with("forest_"):
		return "northern_forest"
	return room_path


static func mark_map_explored(room_path: String, cell_key: String) -> void:
	if not map_explored.has(room_path):
		map_explored[room_path] = {}
	var cells: Dictionary = map_explored[room_path]
	cells[cell_key] = true


static func reveal_dungeon_map(room_path: String) -> bool:
	var grp := dungeon_group_of(room_path)
	var was := bool(map_revealed.get(grp, false))
	map_revealed[grp] = true
	return not was


## Areas up through Hallingbough (Prologue, both towns, Southern Fields,
## Bandit Camp & Bunker) start at 100% exploration on the Surveyor's Slate;
## from the Northern Forest onward, fog-of-war exploration is up to the player.
const PRE_CHARTED_PREFIXES := [
	"outskirts", "mine", "compound_", "geldast_", "castle_", "guard_",
	"fields_", "bandit_bunker_", "hallingbough_",
]


static func is_map_pre_charted(room_path: String) -> bool:
	var base := room_path.get_file().get_basename()
	for prefix: String in PRE_CHARTED_PREFIXES:
		if base.begins_with(prefix):
			return true
	return false


static func is_map_revealed(room_path: String) -> bool:
	if is_map_pre_charted(room_path):
		return true
	var grp := dungeon_group_of(room_path)
	return bool(map_revealed.get(grp, false)) or bool(map_revealed.get(room_path, false))


static func rest(room: String, entry: String) -> void:
	for i in hp.size():
		hp[i] = -1
	beaten = {}
	respawn_room = room
	respawn_entry = entry
	reveal_dungeon_map(room)


## A new tool: it goes in hand.
static func add_tool(tool_id: String) -> void:
	if not tools.has(tool_id):
		tools.append(tool_id)
	tool = tools.find(tool_id)
