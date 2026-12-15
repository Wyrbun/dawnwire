class_name EquipmentWindow
extends Control
## Field menu > Equipment (Thiago, 6 Dec): Wyr's Weapon, Armour and
## Accessory slots on the left (the extra accessory slots shown locked till
## the Skill Paths' Accessory Slot nodes open them), what Wyr owns for the
## slot picked in the middle, and on the right each stat now and with the
## highlighted item on (up green, down red), with the item's description.
## Albert and Merlowe are greyed out (only Wyr equips anything in the
## Prologue).

signal closed

const GOLD := Color(0.95, 0.78, 0.35)
const SOFT := Color(0.78, 0.8, 0.88)
const DIM := Color(0.38, 0.39, 0.45)
const UP := Color(0.5, 0.92, 0.55)
const DOWN := Color(0.95, 0.45, 0.4)
const STATS := ["hp", "ap", "str", "mag", "def", "res", "spd", "luck"]
const STAT_NAMES := {"hp": "Max HP", "ap": "AP per turn", "str": "Strength", "mag": "Magic", "def": "Defence",
	"res": "Resistance", "spd": "Speed", "luck": "Luck"}

var names: Array = []
var classes: Array = []
var member_index := 0
var class_id := "knight"
var _tab_rects: Array[Rect2] = []
## "slots" (picking a slot) or "items" (picking what goes in it).
var mode := "slots"
var slot_index := 0
var item_index := 0
var message := ""
var message_bad := false
var _flash := 0.0


func _ready() -> void:
	MenuRepeat.ensure(self)  # (hold a direction: the cursor keeps going)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _tab_enabled(i: int) -> bool:
	var cid := String(classes[i]) if i < classes.size() else ("knight" if i == 0 else "")
	return FieldState.is_customizable(i, cid)


func _enabled_tab_count() -> int:
	var n := 0
	for i in names.size():
		if _tab_enabled(i):
			n += 1
	return n


func _select_member_tab(i: int) -> void:
	if not _tab_enabled(i):
		return
	member_index = i
	class_id = String(classes[i]) if i < classes.size() else "knight"
	mode = "slots"
	slot_index = 0
	item_index = 0
	message = ""


func _cycle_member_tab(dir_tab: int) -> void:
	var count := names.size()
	if count <= 1:
		return
	for step in range(1, count + 1):
		var cand := posmod(member_index + dir_tab * step, count)
		if _tab_enabled(cand):
			if cand != member_index:
				_select_member_tab(cand)
				Sfx.play("menu_move")
			break


func open(party_names: Array, party_classes := []) -> void:
	names = party_names.duplicate()
	classes = party_classes.duplicate()
	if classes.is_empty() and not names.is_empty():
		classes.append("knight")
	_select_member_tab(0)
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	if visible:
		_flash = maxf(_flash - delta, 0.0)
		queue_redraw()


# --- What's shown ---------------------------------------------------------------

## The slot rows: [slot, accessory index or -1, unlocked].
func slot_rows() -> Array:
	var rows: Array = [["weapon", -1, true], ["armour", -1, true]]
	var open_slots := FieldState.accessory_slots(member_index, class_id)
	for k in Equipment.BASE_ACCESSORIES + Equipment.MAX_EXTRA_ACCESSORIES:
		rows.append(["accessory", k, k < open_slots])
	return rows


## What's in a slot row now ("" nothing).
func in_slot(row: Array) -> String:
	var eq := FieldState.equipped_of(member_index, class_id)
	if row[0] == "accessory":
		var acc: Array = eq.get("accessory", [])
		return String(acc[row[1]]) if int(row[1]) < acc.size() else ""
	return String(eq.get(row[0], ""))


## The choices for a slot row: owned items that fit ("" = take it off, for
## accessories).
func choices(row: Array) -> Array:
	# Ensure the active member's starting gear is registered in owned before listing.
	FieldState.equipped_of(member_index, class_id)
	var out: Array = Equipment.owned_for(row[0], class_id, FieldState.owned)
	if row[0] == "accessory":
		out.insert(0, "")
	return out


## Active member's stats with an item in a slot row (the item "" takes an
## accessory off), without changing anything.
func stats_with(row: Array, id: String) -> Dictionary:
	var saved_wyr := FieldState.equipped.duplicate(true)
	var saved_mem := FieldState.member_equipped.duplicate(true)
	if row[0] == "accessory":
		if id == "":
			FieldState.unequip_accessory(int(row[1]), member_index)
		else:
			FieldState.equip(id, int(row[1]), member_index)
	else:
		FieldState.equip(id, 0, member_index)
	var st := FieldState.stats_of(member_index, class_id)
	FieldState.equipped = saved_wyr
	FieldState.member_equipped = saved_mem
	return st


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _tab_rects.size():
			if _tab_rects[i].has_point(event.position) and _tab_enabled(i) and i != member_index:
				get_viewport().set_input_as_handled()
				_select_member_tab(i)
				Sfx.play("menu_move")
				return
	var up: bool = event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up")
	var down: bool = event.is_action_pressed("move_back") or event.is_action_pressed("ui_down")
	var ok: bool = event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")
	var back: bool = event.is_action_pressed("menu") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	var tab_prev: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q
	var tab_next: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E) or event.is_action_pressed("switch_tool")
	if not (up or down or ok or back or tab_prev or tab_next):
		return
	get_viewport().set_input_as_handled()
	message = ""
	if tab_prev:
		_cycle_member_tab(-1)
		return
	if tab_next:
		_cycle_member_tab(1)
		return
	var rows := slot_rows()
	if mode == "slots":
		if up or down:
			slot_index = (slot_index + (1 if down else -1) + rows.size()) % rows.size()
			Sfx.play("menu_move")
		elif ok:
			pick_slot(slot_index)
		elif back:
			Sfx.play("menu_back")
			close()
	else:
		var list := choices(rows[slot_index])
		if up or down:
			item_index = (item_index + (1 if down else -1) + list.size()) % maxi(list.size(), 1)
			Sfx.play("menu_move")
		elif ok:
			put_on(item_index)
		elif back:
			Sfx.play("menu_back")
			mode = "slots"


## A slot picked: on to its items, or a refusal (locked, nothing to wear).
func pick_slot(k: int) -> bool:
	var row: Array = slot_rows()[k]
	if not row[2]:
		_refuse("Locked: take an Accessory Slot on the Skill Paths")
		return false
	var list := choices(row)
	if list.is_empty() or (list.size() == 1 and list[0] == ""):
		_refuse("Nothing to wear here yet")
		return false
	mode = "items"
	item_index = maxi(list.find(in_slot(row)), 0)
	Sfx.play("menu_confirm")
	return true


## The highlighted item goes on (or the accessory comes off).
func put_on(k: int) -> void:
	var row: Array = slot_rows()[slot_index]
	var id: String = choices(row)[k]
	if row[0] == "accessory" and id == "":
		var had := in_slot(row)
		FieldState.unequip_accessory(int(row[1]), member_index)
		_say("Taken off", false)
		Sfx.play("unequip" if had != "" else "menu_confirm")  # (Thiago, 6 Dec)
	else:
		var was := in_slot(row)
		FieldState.equip(id, int(row[1]) if row[0] == "accessory" else 0, member_index)
		_say("%s on" % Equipment.item_name(id), false)
		Sfx.play("equip" if was != id else "menu_confirm")  # (Thiago, 6 Dec)
	mode = "slots"


func _refuse(text: String) -> void:
	_say(text, true)
	_flash = 0.5
	Sfx.play("menu_error")


func _say(text: String, bad: bool) -> void:
	message = text
	message_bad = bad


# --- Drawing ------------------------------------------------------------------

func _panel() -> Rect2:
	return Rect2(40, 36, size.x - 80, size.y - 72)


func _draw() -> void:
	if not visible:
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.82))
	var p := _panel()
	HudStyle.draw_panel(self, p, 0.97)
	HudStyle.draw_header(self, p.position + Vector2(20, 42), "EQUIPMENT", 32, GOLD)
	_tab_rects.clear()
	var x := p.position.x + 20.0
	for i in names.size():
		var enabled := _tab_enabled(i)
		var selected_tab := i == member_index
		var w := font.get_string_size(String(names[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 24.0
		var tab := Rect2(x, p.position.y + 58, w, 30)
		_tab_rects.append(tab)
		if selected_tab:
			HudStyle.draw_selection(self, tab, GOLD)
		_text(font, names[i], tab.position + Vector2(12, 21), 18, Color.WHITE if selected_tab else (SOFT if enabled else DIM))
		x += w + 6.0
	var rows := slot_rows()
	# Left: the slots.
	var lx := p.position.x + 24.0
	var y := p.position.y + 130.0
	_text(font, "SLOTS", Vector2(lx, y - 14), 14, GOLD.darkened(0.1))
	var col_w := (p.size.x - 80.0) / 3.0
	for k in rows.size():
		var row: Array = rows[k]
		var r := Rect2(lx - 8, y, col_w - 10, 52)
		if k == slot_index:
			HudStyle.draw_selection(self, r, GOLD if mode == "slots" else GOLD.darkened(0.4))
		var label := String(Equipment.SLOT_NAMES[row[0]]) + ("" if row[0] != "accessory" else " %d" % (int(row[1]) + 1))
		_text(font, label, r.position + Vector2(12, 20), 14, SOFT if row[2] else DIM)
		var now := in_slot(row)
		var shown := "Locked: Skill Paths" if not row[2] else (Equipment.item_name(now) if now != "" else "(nothing)")
		_text(font, shown, r.position + Vector2(12, 42), 18, (Color.WHITE if now != "" else SOFT.darkened(0.3)) if row[2] else DIM)
		y += 60.0
	# Middle: what can go in it.
	var mx := lx + col_w + 10.0
	var row_now: Array = rows[slot_index]
	var list := choices(row_now) if row_now[2] else []
	_text(font, "OWNED", Vector2(mx, p.position.y + 116), 14, GOLD.darkened(0.1))
	var my := p.position.y + 130.0
	for k in list.size():
		var id: String = list[k]
		var r := Rect2(mx - 8, my, col_w - 10, 44)
		var on := mode == "items" and k == item_index
		if on:
			HudStyle.draw_selection(self, r, GOLD)
		var worn := id != "" and (id == in_slot(row_now))
		var wearer := FieldState.worn_by(id) if (id != "" and not worn) else -1
		var tag := "   E" if worn else ("   (%s)" % String(names[wearer]) if wearer >= 0 and wearer < names.size() else "")
		_text(font, (Equipment.item_name(id) if id != "" else "(take it off)") + tag, r.position + Vector2(12, 20), 18, Color.WHITE if on else SOFT)
		if id != "":
			_text(font, Equipment.stats_text(id), r.position + Vector2(12, 38), 13, Color(0.6, 0.62, 0.7))
		my += 50.0
	if list.is_empty():
		_text(font, "Nothing for this slot yet." if row_now[2] else "Take an Accessory Slot on the Skill Paths.", Vector2(mx, my + 20), 15, DIM)
	# Right: the stats, now and with the highlighted item.
	var rx := mx + col_w + 10.0
	var now_st := FieldState.stats_of(member_index, class_id)
	var with_st := now_st
	var desc := ""
	var passive_line := ""
	if mode == "items" and not list.is_empty():
		var id: String = list[item_index]
		with_st = stats_with(row_now, id)
		desc = String(Equipment.item(id).get("desc", "")) if id != "" else ""
		passive_line = Equipment.passive_text(id) if id != "" else ""
	elif in_slot(row_now) != "":
		desc = String(Equipment.item(in_slot(row_now)).get("desc", ""))
		passive_line = Equipment.passive_text(in_slot(row_now))
	var active_label := String(names[member_index]).to_upper() if member_index < names.size() else "WYR"
	_text(font, active_label, Vector2(rx, p.position.y + 116), 14, GOLD.darkened(0.1))
	var ry := p.position.y + 150.0
	for key in STATS:
		var a = now_st.get(key, 0)
		var b = with_st.get(key, 0)
		_text(font, STAT_NAMES[key], Vector2(rx, ry), 17, SOFT)
		var fmt := "%.1f" if key == "spd" else "%d"
		var vx := rx + col_w - 140.0
		_text(font, fmt % a, Vector2(vx, ry), 17, Color.WHITE)
		if not is_equal_approx(float(a), float(b)):
			_text(font, "->  " + fmt % b, Vector2(vx + 50, ry), 17, UP if float(b) > float(a) else DOWN)
		ry += 30.0
	var text_y := ry + 16
	if passive_line != "":
		var used_lines := _wrapped(font, passive_line, Vector2(rx, text_y), col_w - 20, 15, Color(0.45, 0.88, 0.82))
		text_y += used_lines * 20 + 8
	if desc != "":
		_wrapped(font, desc, Vector2(rx, text_y), col_w - 20, 15, Color(0.72, 0.74, 0.8))
	if message != "":
		var mc := DOWN if message_bad else UP
		if message_bad and _flash > 0.0 and int(_flash * 12.0) % 2 == 0:
			mc = mc.lightened(0.4)
		_text(font, message, Vector2(lx, p.end.y - 44), 17, mc)
	var tab_hint := "Q / E: character     " if _enabled_tab_count() > 1 else ""
	var hint := tab_hint + ("{up} / {down}: choose     {confirm}: %s     Esc / {cancel}: %s" % ["pick" if mode == "slots" else "put on", "back" if mode == "items" else "close"])
	_text(font, Keybinds.fill(hint), Vector2(p.position.x + 20, p.end.y - 12), 15, Color(0.6, 0.6, 0.65))


func _text(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, color.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _wrapped(font: Font, text: String, pos: Vector2, width: float, font_size: int, color: Color) -> int:
	var lines := 0
	var line := ""
	for word in text.split(" "):
		var next := word if line == "" else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and line != "":
			_text(font, line, pos, font_size, color)
			pos.y += font_size + 5
			lines += 1
			line = word
		else:
			line = next
	if line != "":
		_text(font, line, pos, font_size, color)
		lines += 1
	return lines
