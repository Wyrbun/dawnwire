class_name FieldMenu
extends Control
## The Prologue's menu (Thiago's mock-up, 1 Dec): Esc on the field opens it
## and pauses.
##
## Top: the area and the room's own name; Marks and the play time.
## Left: Item, Equipment (not yet), Arts, Status, Save (at a save terminal),
## Quick Save, Load, Options (the PauseMenu's field pages: Display, Sound,
## Camera, Battle, Change Keys, Debug), Quit to title. Right: the Active Party's cards (only the
## members there are, up to four) and the Backline column (empty in the
## Prologue). Each card has the member's model walking, slowly turning,
## each at its own angle; the member picked (for Status, Arts or an item)
## does a little victory cheer on a loop.

signal closed

const GOLD := Color(0.95, 0.78, 0.35)
const SOFT := Color(0.72, 0.74, 0.8)
const DIM := Color(0.42, 0.44, 0.5)
## Row spacing on the left (46: eleven rows fit with the Journal's).
const ROW_PITCH := 46.0
const ITEMS := ["Item", "Equipment", "Arts", "Skills", "Status", "Journal", "Save", "Quick Save", "Load", "Options", "Quit to title"]
const NEW_COLOUR := Color(0.95, 0.83, 0.35)


## Whether an option has a "New" beside it: Skills, with points to spend.
static func new_mark(item: String) -> bool:
	return item == "Skills" and FieldState.total_skill_points_left() > 0
const ACTIVE := 4
## The card models: walk-cycle speed (m/s) and how fast they turn round.
const WALK_SPEED := 2.4
const TURN := 0.35
## The cheer, played over and over while a member is picked.
const CHEER := {"len": 1.5, "impact": 0.0, "keys": [
	[0.18, {"step": Vector3(0, -0.06, 0), "Chest": Vector3(6, 0, 0), "ArmR": Vector3(-40, 0, 10), "ForearmR": Vector3(-90, 0, 0),
			"ShinL": Vector3(15, 0, 0), "ShinR": Vector3(15, 0, 0), "LegL": Vector3(-8, 0, 0), "LegR": Vector3(-8, 0, 0)}],
	[0.42, {"step": Vector3(0, 0.08, 0), "Chest": Vector3(-6, 0, 0), "Head": Vector3(-10, 0, 0), "ArmR": Vector3(-170, 0, -8), "ForearmR": Vector3(-10, 0, 0),
			"ArmL": Vector3(-15, 0, -25)}],
	[0.62, {"step": Vector3(0, 0.0, 0), "Head": Vector3(-6, 0, 0), "ArmR": Vector3(-140, 0, -8), "ForearmR": Vector3(-70, 0, 0), "ArmL": Vector3(-10, 0, -20)}],
	[0.82, {"step": Vector3(0, 0.05, 0), "Head": Vector3(-12, 0, 0), "ArmR": Vector3(-172, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-15, 0, -28)}],
	[1.2, {"Head": Vector3(-10, 0, 0), "ArmR": Vector3(-170, 0, -8), "ForearmR": Vector3(-5, 0, 0), "ArmL": Vector3(-12, 0, -25)}],
]}

## What the menu is doing: "list" (the left column), "members" (picking a
## member for Status / Arts / an item), "items" (the pouch), "status",
## "arts" (a member's page).
var mode := "list"
var index := 0
## The member picked or being picked.
var member := 0
## What picking a member is for: "Status", "Arts" or an item's name.
var purpose := ""
var item_index := 0
var message := ""
## Quit to title chosen once: the next press quits (Thiago, 7 Dec: so
## nobody leaves by accident and loses what they haven't saved). Moving
## off the row, or closing the menu, takes it back.
var quit_armed := false
const QUIT_ASK := "Press again to quit to the title. Anything since the last save is lost"
## The message is a refusal (a greyed row, an item that can't be used): red,
## flashing for a moment, with the error sound (Thiago, 5 Dec).
var message_bad := false
var _flash := 0.0
var _refused := false
const OK_GREEN := Color(0.5, 0.95, 0.55)
const NO_RED := Color(0.95, 0.42, 0.4)
const FLASH := 0.6
var field: FieldScene = null
## Arts: the Boss Rush's Command List, on the field (Thiago, 5 Dec), with a
## stand-in fight for the moves' timing (never added to the tree).
var command_list: CommandList = null
var _timing: BattleArena = null
var _closing := false
## The fighters shown on the cards (one SubViewport each).
var cards: Array = []
var _t := 0.0


func _ready() -> void:
	MenuRepeat.ensure(self)  # (hold a direction: the cursor keeps going)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open() -> void:
	mode = "list"
	index = 0
	member = 0
	message = ""
	quit_armed = false
	visible = true
	get_tree().paused = true
	Sfx.duck(true)
	_build_cards()


func close() -> void:
	visible = false
	_closing = true
	if command_list and command_list.visible:
		command_list.close()
	if skill_window and skill_window.visible:
		skill_window.close()
	if equip_window and equip_window.visible:
		equip_window.close()
	_closing = false
	_clear_cards()
	get_tree().paused = false
	Sfx.duck(false)
	closed.emit()


func _exit_tree() -> void:
	if _timing:
		_timing.free()
		_timing = null


## Back from the PauseMenu's Options or Load page.
func back_from_pause() -> void:
	visible = true
	for c in cards:
		c["box"].visible = true


# --- What's shown -------------------------------------------------------------

func area_name() -> String:
	return field.room.room_name if field and field.room else ""


func sub_name() -> String:
	return field.room.sub_name if field and field.room else ""


static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


func member_count() -> int:
	return FieldState.party.size()


func member_label(i: int) -> String:
	var n := FieldState.member_name(i)
	return n if n != "" else String(cards[i]["fighter"].display_name)


func member_max_hp(i: int) -> int:
	return FieldState.max_hp(cards[i]["base"], i)


func member_hp(i: int) -> int:
	var hp := int(FieldState.hp[i]) if i < FieldState.hp.size() else -1
	return member_max_hp(i) if hp < 0 else mini(hp, member_max_hp(i))


## What each stat does, for the Status page (Thiago, 5 Dec).
const STAT_HELP := {
	"hp": "Health. At 0 they're down.",
	"ap": "How much AP they can spend in a turn. Grows from the Skill Paths, not levels.",
	"str": "Power of weapon hits.",
	"mag": "Power of spells and the magic part of mixed attacks; also adds to their heals.",
	"def": "Cuts the physical part of hits taken.",
	"res": "Cuts the magic part of hits taken.",
	"spd": "How quickly their turn comes round.",
	"luck": "A little more damage on Perfect hits.",
}


## The Status page's stats in order (the row picked shows its detail).
const STAT_KEYS := ["hp", "ap", "str", "mag", "def", "res", "spd", "luck"]
## The stat picked on the Status page (Thiago, 5 Dec: each one shows what it
## does, its formula and examples with this member's own numbers).
var stat_index := 0
## The Journal page: which tab (Journal.TABS) and which entry.
var journal_tab := 0
var journal_index := 0


## A stat's detail for a member: {"title", "what", "formula", "examples"}.
## Worked out from the same numbers and maths the fights use.
func stat_detail(i: int, key: String) -> Dictionary:
	var cid: String = cards[i]["base"].class_id
	var who := member_label(i)
	var lv := PartyLevels.now()
	var st := member_stats(i)
	var base: Dictionary = PartyStats.BASE.get(cid, {})
	var member_node: Combatant = cards[i]["base"]
	var m_attacks := Moves.attacks_of(member_node)
	var first: Dictionary = m_attacks[0] if not m_attacks.is_empty() else {}
	var first_name := String(first.get("name", "an attack"))
	var first_mult := float((first.get("hits", [1.0]) as Array)[0]) if not first.is_empty() else 1.0
	var spells := cid == "mage"  # her attacks are all spells
	var out := {"title": PartyStats.LONG_NAMES.get(key, key), "what": STAT_HELP.get(key, ""), "formula": "", "examples": []}
	match key:
		"hp":
			var most := member_max_hp(i)
			out["what"] = "Health. At 0 they're down, and can't act until revived."
			var paths_pct := float(SkillPaths.bonuses(cid, FieldState.skills_of(i, cid))["hp_pct"]) if SkillPaths.has_paths(cid) else 0.0
			var eq_i := FieldState.equipped_of(i, cid)
			var eq_hp := int(Equipment.bonuses(eq_i)["hp"]) if not eq_i.is_empty() else 0
			if base.has("hp"):
				var from_level := int(PartyStats.at(cid, lv)["hp"])
				var after_paths := roundi(float(from_level) * (1.0 + paths_pct))
				out["formula"] = "Max HP = Lv 1 HP x (1 + 8%% for each level after the first)\n%d x (1 + 0.08 x %d) = %d" % [base["hp"], lv - 1, from_level]
				if paths_pct > 0.0:
					out["formula"] += "\nSkill Paths: +%d%%, so %d" % [roundi(paths_pct * 100.0), after_paths]
				if eq_hp != 0:
					out["formula"] += "\nEquipment: %+d, so %d" % [eq_hp, most]
			var potion := ceili(most * float(Items.info(Items.POTION)["heal"]))
			out["examples"] = [
				"A Potion heals 35%% of max HP: +%d." % potion,
				"Next level: %d max HP." % (roundi(float(PartyStats.at(cid, lv + 1)["hp"]) * (1.0 + paths_pct)) + eq_hp) if base.has("hp") else "",
			]
		"ap":
			var ap := member_ap(i)
			out["what"] = "How much AP they can spend in one turn, on attacks and Arts (an ability or item comes on top). It doesn't grow with levels: the Skill Paths raise it."
			out["formula"] = "Each attack costs its AP; an Art costs what its moves cost."
			var ex: Array = []
			for move in m_attacks:
				var c := int(move["cost"])
				if c > 0:
					ex.append("%s (%d AP): %d in a turn." % [move["name"], c, ap / c])
			out["examples"] = ex.slice(0, 3)
		"str":
			var v := int(st.get("str", 0))
			out["what"] = "Power of weapon hits."
			out["formula"] = "Damage = Strength x the hit's multiplier, rounded up, then cut by the target's Defence."
			out["examples"] = [
				"%s (x%.2f): %d x %.2f = %d before Defence." % [first_name, first_mult, v, first_mult, ceili(v * first_mult)],
				"%s's attacks are spells: they use Magic, not Strength." % who if spells else "Thrust ignores Defence: the full %d lands." % ceili(v * 1.4) if cid == "knight" else "",
			]
		"mag":
			var v := int(st.get("mag", 0))
			out["what"] = "Power of spells and the magic part of mixed attacks (a Smite, Enchant's share). It also adds to the heals they cast."
			out["formula"] = "Spell damage = Magic x the hit's multiplier, rounded up, then cut by the target's Resistance.\nHeals they cast = target's max HP x share + Magic x share x 4."
			var ex: Array = []
			if spells:
				ex.append("%s (x%.2f): %d x %.2f = %d before Resistance." % [first_name, first_mult, v, first_mult, ceili(v * first_mult)])
			for skill in Moves.skills(cid):
				if skill.has("heal") and float(skill["heal"]) < 1.0:
					var share := float(skill["heal"])
					var wyr_hp := member_max_hp(0)
					ex.append("%s on %s (%d HP): %d x %d%% + %d x %d%% x 4 = %d." % [skill["name"], member_label(0), wyr_hp,
							wyr_hp, roundi(share * 100), v, roundi(share * 100), ceili(wyr_hp * share + v * share * 4.0)])
					break
			if ex.is_empty():
				ex.append("%s's attacks are weapon hits: Magic only counts for moves with an element." % who)
			ex.append("Potions and other items don't use Magic.")
			out["examples"] = ex
		"def", "res":
			var v := int(st.get(key, 0))
			var weapon := key == "def"
			out["what"] = "Cuts the physical part of hits taken (weapons, claws, bodies, rocks)." if weapon else "Cuts the magic part of hits taken (spells, energy, elements; half of a mixed hit like steam)."
			var denom := roundi(Combatant.MITIGATION_DENOM)
			out["formula"] = "Damage taken = damage x %d / (%d + %s), rounded up, at least 1." % [denom, denom, "Defence" if weapon else "Resistance"]
			var ex: Array = []
			for hit in [20, 40]:
				ex.append("A %d-damage %s: %d x %d / %d = %d." % [hit, "hit" if weapon else "spell", hit, denom, denom + v, maxi(ceili(hit * float(denom) / (float(denom) + v)), 1)])
			ex.append("%s %d cuts about %d%% of every %s." % [out["title"], v, roundi(100.0 * v / (float(denom) + v)), "hit" if weapon else "spell"])
			if weapon:
				ex.append("Piercing moves (like Thrust) ignore it.")
			out["examples"] = ex
		"spd":
			var v := float(st.get("spd", 0.0))
			var rate := BattleArena.timeline_rate(v)
			out["what"] = "How quickly their turn comes round on the timeline."
			out["formula"] = "The timeline is 100 long; they move along it at Speed x %.2f a second. Their turn comes at the end." % BattleArena.timeline_rate(1.0)
			out["examples"] = [
				"Speed %.1f: a turn about every %.1f s." % [v, 100.0 / rate],
				"Speed %.1f: about every %.1f s." % [v + 1.0, 100.0 / BattleArena.timeline_rate(v + 1.0)],
				"Haste (the Cleric) brings turns 25% sooner.",
			]
		"luck":
			var v := int(st.get("luck", 0))
			var power := int(st.get("mag" if spells else "str", 0))
			var plain := ceili(power * first_mult)
			out["what"] = "A little more damage on Perfect hits. It grows the least of all the stats."
			out["formula"] = "A Perfect hit does +50%% damage, plus Luck %%.\nDamage x (1 + 0.5 + %d / 100)" % v
			out["examples"] = [
				"%s: %d normally, %d on a Perfect (%d without Luck)." % [first_name, plain, ceili(power * first_mult * (1.5 + v * 0.01)), ceili(power * first_mult * 1.5)],
				"Grows 1%% of its Lv 1 value a level (%d now)." % v,
			]
	out["examples"] = (out["examples"] as Array).filter(func(e): return String(e) != "")
	return out


## The Status page's rows: [name, value, what it does].
func stat_rows(i: int) -> Array:
	var rows: Array = [["HP", "%d / %d" % [member_hp(i), member_max_hp(i)], STAT_HELP["hp"]],
			["AP per turn", str(member_ap(i)), STAT_HELP["ap"]]]
	var st := member_stats(i)
	for key in ["str", "mag", "def", "res", "spd", "luck"]:
		if st.has(key):
			var v = st[key]
			rows.append([PartyStats.LONG_NAMES[key], ("%.1f" % v) if typeof(v) == TYPE_FLOAT else str(v), STAT_HELP[key]])
	return rows


## A member's stats at the party's level ({} for a class without them).
func member_stats(i: int) -> Dictionary:
	var cid: String = cards[i]["base"].class_id
	return FieldState.stats_of(i, cid)


func member_ap(i: int) -> int:
	return FieldState.ap_per_turn(i, cards[i]["base"])


## The rows on the left now: the Journal only once Wyr has it (Albert's
## notebook, given at the Academy's door, Thiago 9 Dec).
func rows() -> Array:
	return ITEMS.filter(func(r): return r != "Journal" or Journal.owned())


## Whether a row on the left can be used now, and the line under the list.
func usable(item: String) -> bool:
	match item:
		"Save":
			return terminal() != null
		"Quick Save":
			return field != null and field.can_save()
	return true


func note(item: String) -> String:
	match item:
		"Item":
			return "Use a Potion on someone"
		"Equipment":
			return "Wyr's weapon, armour and accessories"
		"Arts":
			return "Each one's Arts: the ones found and how to play them"
		"Skills":
			return "Skill Paths: spend Skill Points (%d to spend)" % FieldState.total_skill_points_left()
		"Status":
			return "Level, HP, AP per turn, attacks and Arts found"
		"Journal":
			return "Albert's notebook: what to do now, your reports for the Queen, the story so far"
		"Save":
			return "Save in a slot (and rest)" if terminal() != null else "Stand at a save terminal to save in a slot"
		"Quick Save":
			return "Save here, in the Quick Save slot (terminals heal; this doesn't)"
		"Load":
			return "Load a saved game"
		"Options":
			return "Display, sound, camera, battle, keys"
		"Quit to title":
			return "Leave the Prologue (anything since the last save is lost)"
	return ""


## The save terminal the party stands at (the thing Confirm would use).
func terminal() -> Node3D:
	if field == null or field.in_scene:
		return null
	var t: Node3D = field.talk_target
	return t if t != null and t.has_meta("save_terminal") else null


# --- The card models ----------------------------------------------------------

func _build_cards() -> void:
	_clear_cards()
	for i in member_count():
		var box := SubViewportContainer.new()
		box.stretch = true
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(box)
		var view := SubViewport.new()
		view.own_world_3d = true
		view.transparent_bg = true
		view.msaa_3d = Viewport.MSAA_2X
		box.add_child(view)
		var world := Node3D.new()
		view.add_child(world)
		var env := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_CLEAR_COLOR
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.62, 0.62, 0.66)
		e.ambient_light_energy = 0.9
		env.environment = e
		world.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-40, 30, 0)
		sun.light_energy = 0.85
		world.add_child(sun)
		var cam := Camera3D.new()
		cam.fov = 30.0
		world.add_child(cam)
		cam.position = Vector3(0, 1.25, 6.2)
		cam.look_at(Vector3(0, 0.95, 0), Vector3.UP)
		cam.current = true
		var fighter := (load(FieldState.party[i]) as PackedScene).instantiate() as Combatant
		world.add_child(fighter)
		fighter.remove_from_group("combatants")
		var label := fighter.get_node_or_null("NameLabel") as Node3D
		if label:
			label.visible = false
		fighter.hide_reach = true
		fighter.update_reach_ring(false, false)
		if not FieldState.look(i).is_empty():
			Npc.restyle(fighter, FieldState.look(i))
		# Wyr as they are now: the broken gear, the helmet off, Aurora on the
		# arm and the blue eyes, as the story's gone (Thiago, 5 Dec).
		if i == 0:
			FieldScene.wyr_gear(fighter)
		FieldScene.apply_member_weapon(fighter, i)
		# Each at its own angle, all turning slowly the same way.
		fighter.rotation.y = [0.7, -0.6, 2.3, -2.2, 1.4, -1.4][i % 6]
		# A plain copy for the numbers (the scene's own max HP and AP).
		var base := (load(FieldState.party[i]) as PackedScene).instantiate() as Combatant
		if base.class_id == "knight":
			base.set_meta("extra_attacks", FieldState.wyr_extra_attacks())
		cards.append({"box": box, "view": view, "fighter": fighter, "base": base, "cheering": false})
	_layout()


func _clear_cards() -> void:
	for c in cards:
		c["base"].free()
		c["box"].queue_free()
	cards = []


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_flash = maxf(_flash - delta, 0.0)
	var picked := mode != "list" and mode != "items"
	for i in cards.size():
		var c: Dictionary = cards[i]
		var fighter: Combatant = c["fighter"]
		if fighter.anim == null:
			continue
		var cheer := picked and i == member
		if cheer:
			fighter.anim.speed_override = 0.0
			fighter.rotation.y = rotate_toward(fighter.rotation.y, PI - 0.35, 4.0 * delta)  # (turned to the camera)
			if not c["cheering"] or fighter.anim._seq.is_empty():
				fighter.anim.play_sequence(CHEER)
			c["cheering"] = true
		else:
			if c["cheering"]:
				fighter.anim.reset()
				c["cheering"] = false
			fighter.anim.speed_override = WALK_SPEED
			fighter.rotation.y += TURN * delta
	_layout()
	queue_redraw()


# --- Layout -------------------------------------------------------------------

func _top() -> Rect2:
	return Rect2(24, 18, size.x - 48, 118)


func _left() -> Rect2:
	return Rect2(24, 152, 300, size.y - 176)


func _party() -> Rect2:
	var x := 340.0
	return Rect2(x, 152, (size.x - x - 24.0) * 0.7, size.y - 176)


func _backline() -> Rect2:
	var p := _party()
	return Rect2(p.end.x, p.position.y, size.x - 24.0 - p.end.x, p.size.y)


## The card of the i-th member (Active Party: 2 x 2; past four: Backline).
func card_rect(i: int) -> Rect2:
	if i < ACTIVE:
		var p := _party().grow(-18)
		p.position.y += 26
		p.size.y -= 26
		var w := (p.size.x - 18.0) / 2.0
		var h := (p.size.y - 18.0) / 2.0
		return Rect2(p.position + Vector2((i % 2) * (w + 18.0), (i / 2) * (h + 18.0)), Vector2(w, h))
	var b := _backline().grow(-16)
	b.position.y += 26
	b.size.y -= 26
	var bh := (b.size.y - 18.0) / 2.0
	return Rect2(b.position + Vector2(0, ((i - ACTIVE) % 2) * (bh + 18.0)), Vector2(b.size.x, bh))


## The model's part of a card (its left side); on a member's own page, the
## left of the page.
func model_rect(i: int) -> Rect2:
	if (mode == "status" or mode == "arts") and i == member:
		var p := _page()
		return Rect2(p.position + Vector2(10, 40), Vector2(p.size.x * 0.3, p.size.y - 60))
	var r := card_rect(i)
	return Rect2(r.position + Vector2(6, 6), Vector2(r.size.x * 0.38, r.size.y - 12))


## A member's Status or Arts page: over the party area.
func _page() -> Rect2:
	return Rect2(_party().position, Vector2(_backline().end.x - _party().position.x, _party().size.y))


func _layout() -> void:
	var page := mode == "status" or mode == "arts" or mode == "journal"
	for i in cards.size():
		var c: Dictionary = cards[i]
		var r := model_rect(i)
		var box: SubViewportContainer = c["box"]
		box.visible = visible and (not page or (i == member and mode != "journal"))
		box.position = r.position
		box.size = r.size


func _row(i: int) -> Rect2:
	var l := _left()
	return Rect2(l.position.x + 12, l.position.y + 16 + i * ROW_PITCH, l.size.x - 24, ROW_PITCH - 6.0)


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# (Confirm's own sound waits: a refusal plays the error sound instead)
	_refused = false
	if not (event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")):
		Sfx.menu_keys(event)
	var handled := true
	var up: bool = event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up")
	var down: bool = event.is_action_pressed("move_back") or event.is_action_pressed("ui_down")
	var left: bool = event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")
	var right: bool = event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")
	var ok: bool = event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")
	var back: bool = event.is_action_pressed("menu") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mode == "list":
		for i in rows().size():
			if _row(i).has_point(event.position):
				index = i
				ok = true
	match mode:
		"list":
			if (up or down or back) and quit_armed:
				quit_armed = false
				message = ""
			if up:
				index = (index - 1 + rows().size()) % rows().size()
			elif down:
				index = (index + 1) % rows().size()
			elif ok:
				choose(rows()[index])
			elif back:
				close()
			else:
				handled = false
		"items":
			if up:
				item_index = (item_index - 1 + Items.ORDER.size()) % Items.ORDER.size()
			elif down:
				item_index = (item_index + 1) % Items.ORDER.size()
			elif ok:
				pick_item(item_index)
			elif back:
				mode = "list"
			else:
				handled = false
		"members":
			# Round the cards as they're laid out (two a row): left / right
			# along a row, up / down between rows (Thiago, 5 Dec).
			if left or right:
				member = step_member(member, -1 if left else 1)
			elif up or down:
				member = row_member(member, -1 if up else 1)
			elif ok:
				pick_member(member)
			elif back:
				mode = "items" if purpose in Items.ORDER else "list"
			else:
				handled = false
		"status":
			# Up / down: the stat (its detail on the right); left / right:
			# the member.
			var n := member_count()
			var rows_n := stat_rows(member).size()
			if up:
				stat_index = (stat_index - 1 + rows_n) % rows_n
			elif down:
				stat_index = (stat_index + 1) % rows_n
			elif left:
				member = (member - 1 + n) % n
			elif right:
				member = (member + 1) % n
			elif back or ok:
				mode = "list"
			else:
				handled = false
		"journal":
			var n := maxi(Journal.entries(journal_tab).size(), 1)
			if left or right:
				journal_tab = (journal_tab + (-1 if left else 1) + Journal.TABS.size()) % Journal.TABS.size()
				journal_index = 0
			elif up:
				journal_index = (journal_index - 1 + n) % n
			elif down:
				journal_index = (journal_index + 1) % n
			elif back or ok:
				mode = "list"
			else:
				handled = false
		"arts":
			var n := member_count()
			if left or up:
				member = (member - 1 + n) % n
			elif right or down:
				member = (member + 1) % n
			elif back or ok:
				mode = "list"
			else:
				handled = false
	if ok and not _refused and not event.is_echo():
		Sfx.play("menu_confirm")
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		handled = handled and (ok or back or up or down or left or right)
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


## A row of the left column chosen.
func choose(item: String) -> void:
	message = ""
	if item != "Quit to title":
		quit_armed = false
	if not usable(item):
		refuse({"Equipment": "Not yet", "Quick Save": "Can't save right now"}.get(item, "Stand at a save terminal to save"))
		return
	match item:
		"Item":
			mode = "items"
			item_index = 0
		"Status":
			purpose = item
			mode = "members"
		"Journal":
			mode = "journal"
			journal_tab = 0
			journal_index = 0
		"Skills":
			open_skills()
		"Equipment":
			open_equipment()
		"Arts":
			# Only Wyr is played here: straight to their list.
			purpose = item
			member = 0
			open_arts(0)
		"Save":
			var t := terminal()
			close()
			field._talk_to(t)  # the terminal's own rest and slot list
		"Quick Save":
			if PrologueSave.save(PrologueSave.QUICK, field, false):
				message = "Saved (Quick Save)"
				message_bad = false
				Sfx.play("menu_confirm")
			else:
				refuse("Couldn't save")
		"Load":
			_to_pause("load")
		"Options":
			_to_pause("options")
		"Quit to title":
			if not quit_armed:
				quit_armed = true
				refuse(QUIT_ASK)
				return
			quit_armed = false
			close()
			field.get_tree().change_scene_to_file("res://scenes/ui/title_menu.tscn")


func _to_pause(page: String) -> void:
	visible = false
	for c in cards:
		c["box"].visible = false
	if page == "load":
		field.pause_menu.open_load()
	else:
		field.pause_menu.open()


## The next member along (wraps round).
func step_member(i: int, by: int) -> int:
	var n := member_count()
	return (i + by + n) % n


## The member above or below on the cards (two a row; wraps round within
## the column, and stays put when the column has just the one).
func row_member(i: int, by: int) -> int:
	var n := member_count()
	var rows := []
	for j in n:
		if j % 2 == i % 2:
			rows.append(j)
	var at := rows.find(i)
	return rows[(at + by + rows.size()) % rows.size()]


## Says no: the message in red, flashing, and the error sound.
func refuse(text: String) -> void:
	message = text
	message_bad = true
	_flash = FLASH
	_refused = true
	Sfx.play("menu_error")


## The message's colour: green for done, red for no (flashing at first).
func message_color() -> Color:
	if not message_bad:
		return OK_GREEN
	if _flash > 0.0 and int(_flash * 10.0) % 2 == 1:
		return NO_RED.lightened(0.5)
	return NO_RED


func pick_item(i: int) -> void:
	var item: String = Items.ORDER[i]
	if int(FieldState.pouch.get(item, 0)) <= 0:
		refuse("No %ss left" % item)
	elif item != Items.POTION:
		refuse("%s: only in a fight" % item if item == Items.ETHER else "Nobody is down (only in a fight)")
	else:
		purpose = item
		mode = "members"


func pick_member(i: int) -> void:
	member = i
	match purpose:
		"Status":
			mode = "status"
			stat_index = 0
		"Arts":
			open_arts(i)
		Items.POTION:
			var most := member_max_hp(i)
			var hp := member_hp(i)
			if hp >= most:
				refuse("%s's HP is full" % member_label(i))
				return
			var healed := mini(ceili(most * float(Items.info(Items.POTION)["heal"])), most - hp)
			FieldState.hp[i] = -1 if hp + healed >= most else hp + healed
			FieldState.pouch[Items.POTION] = int(FieldState.pouch.get(Items.POTION, 0)) - 1
			message = "%s recovers %d HP" % [member_label(i), healed]
			message_bad = false
			Sfx.play("heal_spell", -4.0)
			mode = "items"


## Wyr's equipment (Thiago, 6 Dec); Albert and Merlowe greyed out.
var equip_window: EquipmentWindow = null


func open_equipment() -> void:
	if equip_window == null:
		equip_window = EquipmentWindow.new()
		get_parent().add_child(equip_window)
		equip_window.closed.connect(_skills_closed)
	var party_names: Array = []
	var party_classes: Array = []
	for k in cards.size():
		party_names.append(member_label(k))
		var b: Combatant = cards[k]["base"]
		party_classes.append(b.class_id if b else "")
	visible = false
	for c in cards:
		c["box"].visible = false
	equip_window.open(party_names, party_classes)


## Wyr's Skill Paths (Thiago, 5 Dec); Albert and Merlowe greyed out.
var skill_window: SkillPathsWindow = null


func open_skills() -> void:
	if skill_window == null:
		skill_window = SkillPathsWindow.new()
		get_parent().add_child(skill_window)
		skill_window.closed.connect(_skills_closed)
	var party_names: Array = []
	var party_classes: Array = []
	for k in cards.size():
		party_names.append(member_label(k))
		var b: Combatant = cards[k]["base"]
		party_classes.append(b.class_id if b else "")
	visible = false
	for c in cards:
		c["box"].visible = false
	skill_window.open(party_names, party_classes)


func refresh_card_weapons() -> void:
	for k in cards.size():
		var fig: Combatant = cards[k].get("fighter", null)
		if fig != null and is_instance_valid(fig):
			FieldScene.apply_member_weapon(fig, k)


func _skills_closed() -> void:
	if _closing:
		return
	refresh_card_weapons()
	if field != null and is_instance_valid(field):
		field.refresh_party_weapons()
	mode = "list"
	# The stats may have changed: the cards' numbers are read when drawn.
	back_from_pause()


## The Command List from the Boss Rush, on this member: attacks, the
## Arts found in the Prologue, abilities and items, each played in the
## preview, and practice.
func open_arts(i: int) -> void:
	if command_list == null:
		command_list = CommandList.new()
		get_parent().add_child(command_list)
		command_list.closed.connect(_arts_closed)
	if _timing == null:
		_timing = BattleArena.new()
	command_list.arena = _timing
	command_list.book = "prologue."
	command_list.pouch = FieldState.pouch.duplicate()
	var party: Array = []
	for k in cards.size():
		var b: Combatant = cards[k]["base"]
		b.display_name = member_label(k)
		if SkillPaths.has_paths(b.class_id):
			SkillPaths.equip(b, FieldState.skills_of(k, b.class_id))
		party.append(b)
	command_list.member_index = i
	# Guest party members (Albert, Merlowe) stay greyed; Wyr and all permanent
	# party members (Estar, etc.) are unlocked.
	var locked_tabs: Array = []
	for k in party.size():
		if FieldState.is_guest(k):
			locked_tabs.append(k)
	command_list.locked = locked_tabs
	command_list.dress = _dress
	visible = false
	for c in cards:
		c["box"].visible = false
	command_list.open(party)


## A member's model as they look now (the preview's copy).
func _dress(fighter: Combatant, i: int) -> void:
	if not FieldState.look(i).is_empty():
		Npc.restyle(fighter, FieldState.look(i))
	if i == 0:
		FieldScene.wyr_gear(fighter)
	FieldScene.apply_member_weapon(fighter, i)


func _arts_closed() -> void:
	if _closing:
		return
	mode = "list"
	back_from_pause()


## A member's attacks, and their Arts: [name, recipe text or "", found].
func arts_of(i: int) -> Array:
	var member_node: Combatant = cards[i]["base"]
	var class_id: String = member_node.class_id
	var was := ArtsBook.book
	ArtsBook.book = "prologue."
	var out: Array = []
	for art in Moves.arts_of(member_node):
		var found := ArtsBook.known(class_id, art["name"])
		out.append([art["name"], " - ".join(PackedStringArray(art["recipe"])) if found else "", found])
	ArtsBook.book = was
	return out


func attacks_of(i: int) -> Array:
	var names: Array = []
	for move in Moves.attacks_of(cards[i]["base"]):
		names.append("%s (%d AP)" % [move["name"], int(move["cost"])])
	return names


# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.72))
	var font := ThemeDB.fallback_font
	# The top bar.
	var top := _top()
	HudStyle.draw_panel(self, top, 0.95)
	HudStyle.draw_header(self, top.position + Vector2(28, 50), area_name(), 28, Color(0.9, 0.9, 0.94))
	_text(font, sub_name(), top.position + Vector2(30, 86), 19, SOFT)
	_text_right(font, "Marks  %d" % FieldState.marks, Vector2(top.end.x - 28, top.position.y + 44), 20, GOLD)
	_text_right(font, "Time  %s" % clock(PrologueSave.play_time), Vector2(top.end.x - 28, top.end.y - 24), 20, SOFT)
	# The left column.
	var l := _left()
	HudStyle.draw_panel(self, l, 0.95)
	for i in rows().size():
		var r := _row(i)
		var item: String = rows()[i]
		var on := mode == "list" and i == index
		if on:
			HudStyle.draw_selection(self, r, GOLD)
		var color := (Color.WHITE if on else Color(0.86, 0.87, 0.92)) if usable(item) else DIM
		_text(font, item, r.position + Vector2(22, 28), 22, color)
		# Skill Points to spend (Thiago, 6 Dec): a yellow "New" beside it.
		if new_mark(item):
			var w := font.get_string_size(item, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			_text(font, "New", r.position + Vector2(22 + w + 12, 28), 16, NEW_COLOUR)
	var under := message if message != "" else (note(rows()[index]) if mode == "list" else "")
	if mode == "items":
		_draw_items(font)
	elif under != "":
		_wrapped(font, under, Vector2(l.position.x + 20, _row(rows().size()).position.y + 30), l.size.x - 40, 16,
				message_color() if message != "" else Color(0.6, 0.62, 0.7))
	# The party.
	if mode == "journal":
		_draw_journal(font)
	elif mode == "status" or mode == "arts":
		_draw_page(font)
	else:
		_draw_party(font)
	var hint := "{up} / {down}: choose     {confirm}: select     Esc / {cancel}: close"
	match mode:
		"members":
			hint = "{up} / {down} / {left} / {right}: who     {confirm}: pick     Esc / {cancel}: back"
		"items":
			hint = "{up} / {down}: choose     {confirm}: use     Esc / {cancel}: back"
		"status":
			hint = "{up} / {down}: stat     {left} / {right}: next member     Esc / {cancel}: back"
		"arts":
			hint = "{up} / {down} / {left} / {right}: next member     Esc / {cancel}: back"
		"journal":
			hint = "{left} / {right}: tab     {up} / {down}: entry     Esc / {cancel}: back"
	var h := Keybinds.fill(hint)
	_text(font, h, Vector2(size.x / 2.0 - font.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, size.y - 6), 15, Color(0.6, 0.6, 0.65))


func _draw_items(font: Font) -> void:
	var l := _left()
	var y := _row(rows().size()).position.y + 6
	_text(font, "ITEMS", Vector2(l.position.x + 20, y + 14), 15, GOLD)
	for i in Items.ORDER.size():
		var item: String = Items.ORDER[i]
		var r := Rect2(l.position.x + 12, y + 24 + i * 34.0, l.size.x - 24, 30)
		if i == item_index:
			HudStyle.draw_selection(self, r, GOLD)
		var count := int(FieldState.pouch.get(item, 0))
		var color := Color.WHITE if item == Items.POTION and count > 0 else DIM
		_text(font, item, r.position + Vector2(22, 21), 18, color)
		_text_right(font, "x%d" % count, Vector2(r.end.x - 12, r.position.y + 21), 18, color)
	var line := message if message != "" else String(Items.info(Items.ORDER[item_index])["desc"])
	_wrapped(font, line, Vector2(l.position.x + 20, y + 24 + Items.ORDER.size() * 34.0 + 22), l.size.x - 40, 15,
			message_color() if message != "" else Color(0.6, 0.62, 0.7))


func _draw_party(font: Font) -> void:
	var p := _party()
	HudStyle.draw_panel(self, p, 0.9)
	_text_center(font, "Active Party", Vector2(p.get_center().x, p.position.y + 30), 18, SOFT)
	var b := _backline()
	HudStyle.draw_panel(self, b, 0.9)
	_text_center(font, "Backline", Vector2(b.get_center().x, b.position.y + 30), 18, SOFT)
	for i in cards.size():
		var r := card_rect(i)
		var picked := mode == "members" and i == member
		draw_rect(r, Color(0.05, 0.07, 0.14, 0.85))
		if picked:
			HudStyle.draw_selection(self, r, GOLD)
		draw_rect(r, GOLD if picked else Color(0.55, 0.6, 0.72, 0.8), false, 2.0 if picked else 1.0)
		var x := r.position.x + r.size.x * 0.42
		var y := r.position.y + 40
		_text(font, member_label(i), Vector2(x, y), 22, Color.WHITE)
		if i == 0:
			_text_right(font, "LEADER", Vector2(r.end.x - 14, y), 14, GOLD)
		y += 34
		var lv := PartyLevels.now()
		_text(font, "Level  %d" % lv, Vector2(x, y), 17, SOFT)
		y += 28
		var hp := member_hp(i)
		var most := member_max_hp(i)
		_text(font, "HP  %d / %d" % [hp, most], Vector2(x, y), 17, SOFT)
		HudStyle.draw_gauge(self, Rect2(x, y + 7, r.end.x - x - 18, 7), float(hp) / maxf(most, 1.0), Color(0.42, 0.8, 0.48))
		y += 36
		_text(font, "AP  %d" % member_ap(i), Vector2(x, y), 17, SOFT)
		_text(font, "Next Lv  %d" % PartyLevels.to_next(FieldState.experience), Vector2(x + (r.end.x - x) * 0.45, y), 17, SOFT)


func _draw_page(font: Font) -> void:
	var p := _page()
	HudStyle.draw_panel(self, p, 0.95)
	var i := member
	var x := p.position.x + p.size.x * 0.33
	var y := p.position.y + 50
	HudStyle.draw_header(self, Vector2(x, y), member_label(i), 30, Color.WHITE)
	_text_right(font, "%s   %d / %d" % ["STATUS" if mode == "status" else "ARTS", i + 1, member_count()], Vector2(p.end.x - 24, p.position.y + 40), 16, GOLD)
	y += 40
	if mode == "status":
		# Left: level, experience, then every stat with what it does
		# (Thiago, 5 Dec). Right: attacks and the Arts found.
		var lv := PartyLevels.now()
		var col := (p.end.x - x - 30.0) * 0.56
		var right_x := x + col + 30.0
		_text(font, "Level  %d" % lv, Vector2(x, y), 19, Color.WHITE)
		_text(font, "Experience  %d     Next Lv  %d" % [FieldState.experience, PartyLevels.to_next(FieldState.experience)], Vector2(x + 110, y), 17, SOFT)
		y += 34
		var rows := stat_rows(i)
		stat_index = clampi(stat_index, 0, rows.size() - 1)
		for k in rows.size():
			var row: Array = rows[k]
			var lines := _wrap_count(font, row[2], col - 12.0, 14)
			var h := 30.0 + lines * 20.0
			if k == stat_index:
				HudStyle.draw_selection(self, Rect2(x - 10, y - 22, col + 20, h - 2), GOLD)
			_text(font, row[0], Vector2(x, y), 18, Color.WHITE if k == stat_index else Color(0.9, 0.9, 0.95))
			_text_right(font, row[1], Vector2(x + col, y), 18, GOLD)
			# What it does, on its own line(s) underneath.
			_wrapped(font, row[2], Vector2(x + 12, y + 20), col - 12.0, 14, Color(0.62, 0.64, 0.72))
			y += h
		# Right: the picked stat, its formula and examples.
		var d := stat_detail(i, STAT_KEYS[stat_index])
		var w := p.end.x - right_x - 30.0
		var ry := p.position.y + 104
		_text(font, String(d["title"]).to_upper(), Vector2(right_x, ry), 17, GOLD)
		ry += 28
		ry += _wrapped(font, d["what"], Vector2(right_x, ry), w, 16, Color(0.88, 0.89, 0.94)) * 22 + 14
		if String(d["formula"]) != "":
			_text(font, "FORMULA", Vector2(right_x, ry), 14, GOLD.darkened(0.1))
			ry += 24
			for part in String(d["formula"]).split("\n"):
				ry += _wrapped(font, part, Vector2(right_x + 10, ry), w - 10, 15, Color(0.7, 0.86, 1.0)) * 21
			ry += 14
		if not (d["examples"] as Array).is_empty():
			_text(font, "EXAMPLES", Vector2(right_x, ry), 14, GOLD.darkened(0.1))
			ry += 24
			for e in d["examples"]:
				ry += _wrapped(font, "- " + String(e), Vector2(right_x + 10, ry), w - 10, 15, Color(0.84, 0.85, 0.9)) * 21 + 4
	else:
		var arts := arts_of(i)
		for a in arts:
			if y > p.end.y - 30:
				break
			if a[2]:
				_text(font, a[0], Vector2(x, y), 19, Color.WHITE)
				_text(font, a[1], Vector2(x + 230, y), 16, SOFT)
			else:
				_text(font, "???", Vector2(x, y), 19, DIM)
			y += 30


## The Journal: tabs along the top, the entries down the left of the page,
## the picked one's words on the right.
func _draw_journal(font: Font) -> void:
	var p := _page()
	HudStyle.draw_panel(self, p, 0.95)
	HudStyle.draw_header(self, p.position + Vector2(28, 50), "Journal", 30, Color.WHITE)
	_text_right(font, "Albert's notebook", Vector2(p.end.x - 24, p.position.y + 40), 16, GOLD)
	var x := p.position.x + 28
	for t in Journal.TABS.size():
		var label: String = Journal.TABS[t]
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var r := Rect2(x - 12, p.position.y + 72, w + 24, 34)
		if t == journal_tab:
			HudStyle.draw_selection(self, r, GOLD)
		_text(font, label, Vector2(x, p.position.y + 96), 19, Color.WHITE if t == journal_tab else SOFT)
		x += w + 44
	var list := Journal.entries(journal_tab)
	var col := p.size.x * 0.34
	var top := p.position.y + 136
	if list.is_empty():
		_text(font, "Nothing yet.", Vector2(p.position.x + 28, top + 26), 18, DIM)
		return
	journal_index = clampi(journal_index, 0, list.size() - 1)
	for k in list.size():
		var r := Rect2(p.position.x + 16, top + k * 40.0, col, 34)
		if k == journal_index:
			HudStyle.draw_selection(self, r, GOLD)
		_text(font, String(list[k][0]), r.position + Vector2(14, 24), 18, Color.WHITE if k == journal_index else Color(0.86, 0.87, 0.92))
	var rx := p.position.x + col + 48
	var e: Array = list[journal_index]
	_text(font, String(e[0]).to_upper(), Vector2(rx, top + 24), 17, GOLD)
	_wrapped(font, String(e[1]), Vector2(rx, top + 58), p.end.x - rx - 32, 18, Color(0.88, 0.89, 0.94))


func _text(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color.BLACK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_right(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	_text(font, text, pos - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), font_size, color)


func _text_center(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	_text(font, text, pos - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0, 0), font_size, color)


## How many lines the text takes wrapped to the width (without drawing).
func _wrap_count(font: Font, text: String, width: float, font_size: int) -> int:
	var lines := 0
	var line := ""
	for word in text.split(" "):
		var next := word if line == "" else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and line != "":
			lines += 1
			line = word
		else:
			line = next
	return lines + (1 if line != "" else 0)


## Draws the text wrapped to the width; returns how many lines it took.
func _wrapped(font: Font, text: String, pos: Vector2, width: float, font_size: int, color: Color) -> int:
	var lines := 0
	var line := ""
	for word in text.split(" "):
		var next := word if line == "" else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and line != "":
			_text(font, line, pos, font_size, color)
			pos.y += font_size + 6
			lines += 1
			line = word
		else:
			line = next
	if line != "":
		_text(font, line, pos, font_size, color)
		lines += 1
	return lines
