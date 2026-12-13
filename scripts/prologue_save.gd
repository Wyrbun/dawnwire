class_name PrologueSave
extends RefCounted
## Saving the Prologue (Thiago, 30 Nov): three slots, written at the save
## terminals, and one Quick Save slot, written from the pause menu anywhere
## on the field. Loading a terminal save puts the party back at that
## terminal; loading a Quick Save puts them back exactly where they stood.
## (The terminals still heal everyone and set where a lost fight sends the
## party; a Quick Save doesn't.)
##
## Each slot is its own file in the game's user data folder
## (user://prologue_1.cfg ... prologue_3.cfg, prologue_quick.cfg; on Windows
## %APPDATA%\Godot\app_userdata\Dawnwire\). The Boss Rush's save
## (SaveGame, user://save.cfg) is separate.
##
## What's in one: everything FieldState keeps (the party and their HP, the
## pouch, story flags, experience, enemies beaten, where a lost fight sends
## the party, the tools), the Prologue's Arts book, the room and the spot,
## the music a scene left playing, and the play time.

const SLOTS := ["1", "2", "3"]
const QUICK := "quick"
## Bumped if what's stored changes shape; older files then don't load.
const VERSION := 1

## Where the files go: tests point this elsewhere so they never touch the
## player's own saves.
static var folder := "user://"
## Time spent on the field (and in its fights) this game, in seconds.
static var play_time := 0.0
## Where the next field scene puts the party after a load: {"at", "face"},
## or {} for the room entry.
static var place := {}


static func path(slot: String) -> String:
	return "%sprologue_%s.cfg" % [folder, slot]


static func exists(slot: String) -> bool:
	return not info(slot).is_empty()


## Any Prologue save at all (the title screen's Load Game).
static func any() -> bool:
	for slot in SLOTS + [QUICK]:
		if exists(slot):
			return true
	return false

## Returns a snapshot of the most recently written save slot across Slots 1–3
## and Quick Save ({"room": scene_path, "flags": {}, "beaten": {}}), or {}
## when no valid save exists. Used by TitleBackdrop to show the last saved map.
static func latest_room_snapshot() -> Dictionary:
	var best_at := ""
	var best: Dictionary = {}
	for slot in SLOTS + [QUICK]:
		var file := ConfigFile.new()
		if file.load(path(slot)) != OK or int(file.get_value("meta", "version", 0)) != VERSION:
			continue
		var room_path := String(file.get_value("where", "room", ""))
		if room_path == "" or not ResourceLoader.exists(room_path):
			continue
		var saved_at := String(file.get_value("meta", "saved_at", ""))
		if best.is_empty() or saved_at >= best_at:
			best_at = saved_at
			best = {
				"room": room_path,
				"flags": Dictionary(file.get_value("state", "flags", {})).duplicate(true),
				"beaten": Dictionary(file.get_value("state", "beaten", {})).duplicate(true),
			}
	return best



## What a slot shows in a list: "room", "time" (seconds), "saved_at",
## "kind" ("terminal" / "quick"); {} when the slot is empty (or unreadable).
static func info(slot: String) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path(slot)) != OK or int(file.get_value("meta", "version", 0)) != VERSION:
		return {}
	return {
		"room": String(file.get_value("meta", "room", "")),
		"time": float(file.get_value("meta", "time", 0.0)),
		"saved_at": String(file.get_value("meta", "saved_at", "")),
		"kind": String(file.get_value("meta", "kind", "terminal")),
	}


## One line for a slot in a list: "Slot 2: Compound, Terminal Room  1:04"
## (or "Slot 2: empty").
static func label(slot: String) -> String:
	var name := "Quick Save" if slot == QUICK else "Slot %s" % slot
	var i := info(slot)
	if i.is_empty():
		return "%s: empty" % name
	return "%s: %s  %s" % [name, i["room"] if i["room"] != "" else "Prologue", clock(i["time"])]


## Play time as h:mm.
static func clock(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	return "%d:%02d" % [minutes / 60, minutes % 60]


## Writes the game as it is now to a slot. `field`: the field scene (its
## room and where the leader stands). `at_terminal`: a terminal save (loads
## at the terminal's entry) rather than a Quick Save (loads at the leader's
## spot). Returns true if it was written.
static func save(slot: String, field: FieldScene, at_terminal: bool, entry_override := "") -> bool:
	var file := ConfigFile.new()
	file.set_value("meta", "version", VERSION)
	file.set_value("meta", "room", field.room.room_name if field.room else "")
	file.set_value("meta", "time", play_time)
	file.set_value("meta", "saved_at", Time.get_datetime_string_from_system().replace("T", " "))
	file.set_value("meta", "kind", "terminal" if at_terminal else "quick")
	file.set_value("state", "party", FieldState.party)
	file.set_value("state", "looks", FieldState.looks)
	file.set_value("state", "names", FieldState.names)
	file.set_value("state", "hp", FieldState.hp)
	file.set_value("state", "pouch", FieldState.pouch)
	file.set_value("state", "flags", FieldState.flags)
	file.set_value("state", "experience", FieldState.experience)
	file.set_value("state", "marks", FieldState.marks)
	file.set_value("state", "skills", FieldState.skills)
	file.set_value("state", "member_skills", FieldState.member_skills)
	file.set_value("state", "skills_seen", FieldState.skills_seen)
	file.set_value("state", "equipped", FieldState.equipped)
	file.set_value("state", "member_equipped", FieldState.member_equipped)
	file.set_value("state", "owned", FieldState.owned)
	file.set_value("state", "ap", FieldState.ap)
	file.set_value("state", "beaten", FieldState.beaten)
	file.set_value("state", "respawn_room", FieldState.respawn_room)
	file.set_value("state", "respawn_entry", FieldState.respawn_entry)
	file.set_value("state", "steer_unlocked", FieldState.steer_unlocked)
	file.set_value("state", "tools", FieldState.tools)
	file.set_value("state", "tool", FieldState.tool)
	file.set_value("state", "map_explored", FieldState.map_explored)
	file.set_value("state", "map_revealed", FieldState.map_revealed)
	file.set_value("where", "room", field.room_path)
	file.set_value("where", "music_hold", FieldScene.music_hold)
	if at_terminal:
		file.set_value("where", "entry", entry_override if entry_override != "" else FieldState.respawn_entry)
	else:
		file.set_value("where", "entry", field.last_entry())
		file.set_value("where", "at", field.leader.global_position)
		file.set_value("where", "face", field.leader.facing)
	file.set_value("arts", "book", ArtsBook.prologue_book())
	return file.save(path(slot)) == OK


## Loads a slot into the game and opens the field there. False if the slot
## is empty or unreadable (nothing changes then).
static func load_game(tree: SceneTree, slot: String) -> bool:
	if not restore(slot):
		return false
	tree.paused = false
	Sfx.duck(false)
	tree.change_scene_to_file(FieldScene.SCENE)
	return true


## Puts a slot's state back (FieldState, the Arts book, the play time, and
## where the next field scene opens) without changing scenes (tests).
static func restore(slot: String) -> bool:
	var file := ConfigFile.new()
	if file.load(path(slot)) != OK or int(file.get_value("meta", "version", 0)) != VERSION:
		return false
	FieldState.party = file.get_value("state", "party", [])
	FieldState.looks = file.get_value("state", "looks", [])
	FieldState.names = file.get_value("state", "names", [])
	FieldState.hp = file.get_value("state", "hp", [])
	FieldState.pouch = file.get_value("state", "pouch", {})
	FieldState.flags = file.get_value("state", "flags", {})
	FieldState.experience = int(file.get_value("state", "experience", 0))
	# (9 Dec: "Credits" became Marks; a save from before has "credits".)
	FieldState.marks = int(file.get_value("state", "marks", file.get_value("state", "credits", 0)))
	FieldState.skills = file.get_value("state", "skills", SkillPaths.start_taken("knight"))
	var raw_ms = file.get_value("state", "member_skills", {})
	FieldState.member_skills = Dictionary(raw_ms).duplicate(true) if raw_ms is Dictionary else {}
	for mk in FieldState.member_skills.keys():
		var midx := int(mk)
		var mcid := FieldState.class_id_of(midx)
		if mcid != "" and SkillPaths.has_paths(mcid) and FieldState.member_skills[mk] is Array:
			FieldState.member_skills[mk] = SkillPaths.sanitize(mcid, FieldState.member_skills[mk] as Array)
	FieldState.skills_seen = bool(file.get_value("state", "skills_seen", false))
	FieldState.equipped = file.get_value("state", "equipped", Equipment.START_EQUIPPED.duplicate(true))
	var raw_me = file.get_value("state", "member_equipped", {})
	FieldState.member_equipped = Dictionary(raw_me).duplicate(true) if raw_me is Dictionary else {}
	FieldState.owned = file.get_value("state", "owned", Equipment.START_OWNED.duplicate())
	FieldState.ap = file.get_value("state", "ap", [])
	FieldState.beaten = file.get_value("state", "beaten", {})
	FieldState.respawn_room = String(file.get_value("state", "respawn_room", ""))
	FieldState.respawn_entry = String(file.get_value("state", "respawn_entry", ""))
	FieldState.steer_unlocked = bool(file.get_value("state", "steer_unlocked", false)) or FieldState.flag("estar_joined")
	FieldState.tools = file.get_value("state", "tools", [])
	FieldState.tool = int(file.get_value("state", "tool", 0))
	var raw_me_map = file.get_value("state", "map_explored", {})
	FieldState.map_explored = Dictionary(raw_me_map).duplicate(true) if raw_me_map is Dictionary else {}
	var raw_mr_map = file.get_value("state", "map_revealed", {})
	FieldState.map_revealed = Dictionary(raw_mr_map).duplicate(true) if raw_mr_map is Dictionary else {}
	FieldState.returning = null
	ArtsBook.set_prologue_book(file.get_value("arts", "book", {}))
	play_time = float(file.get_value("meta", "time", 0.0))
	FieldScene.music_hold = String(file.get_value("where", "music_hold", ""))
	FieldScene.start_room = String(file.get_value("where", "room", FieldScene.PROLOGUE_ROOM))
	FieldScene.start_entry = String(file.get_value("where", "entry", ""))
	FieldScene.start_party = FieldState.party
	FieldScene.start_hook = ""
	place = {}
	if file.has_section_key("where", "at"):
		place = {"at": file.get_value("where", "at"), "face": float(file.get_value("where", "face", 0.0))}
	return true


static func delete(slot: String) -> void:
	if FileAccess.file_exists(path(slot)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(slot)))
