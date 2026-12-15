class_name ShopWindow
extends Control
## A town shop (Geldast & Hallingbough): buy and sell for Marks. Each shop sells
## its own stock and buys back only its own kind(s), at half the price; the
## Guard's / Academy's issue gear isn't for sale. On the left Buy / Sell / Leave,
## in the middle the list with prices, on the right the active character's stats
## now and with the highlighted item on (up green, down red), its passive, and
## its description. Bought gear can go straight on.
##
## A shop: {"name", "keeper", "slot" (or "slots": [...]), "stock": [item ids]}.

signal closed

const GOLD := Color(0.95, 0.78, 0.35)
const SOFT := Color(0.78, 0.8, 0.88)
const DIM := Color(0.38, 0.39, 0.45)
const UP := Color(0.5, 0.92, 0.55)
const DOWN := Color(0.95, 0.45, 0.4)
const TABS := ["Buy", "Sell", "Leave"]

var shop := {}
## "tabs" (Buy / Sell / Leave), "buy", "sell", or "equip" (put it on now?).
var mode := "tabs"
var tab := 0
var index := 0
var member_index := 0
var _tab_rects: Array[Rect2] = []
## Put it on now? (0 yes, 1 no) and what was just bought.
var equip_pick := 0
var bought := ""
var message := ""
var message_bad := false
var _flash := 0.0


func _ready() -> void:
	MenuRepeat.ensure(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func open(the_shop: Dictionary) -> void:
	shop = the_shop
	mode = "tabs"
	tab = 0
	index = 0
	member_index = 0
	message = ""
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	if visible:
		_flash = maxf(_flash - delta, 0.0)
		queue_redraw()


# --- Party & Slot Helpers -------------------------------------------------------

func _customizable_members() -> Array[int]:
	var out: Array[int] = []
	for i in FieldState.party.size():
		if FieldState.is_customizable(i):
			out.append(i)
	if out.is_empty():
		out.append(0)
	return out


func _cycle_member(step: int) -> void:
	var members := _customizable_members()
	if members.size() <= 1:
		return
	var pos := members.find(member_index)
	pos = posmod((pos if pos >= 0 else 0) + step, members.size())
	member_index = members[pos]
	Sfx.play("menu_move")


func _member_class(i: int) -> String:
	var cid := FieldState.class_id_of(i)
	return cid if cid != "" else ("knight" if i == 0 else "mage")


func _member_label(i: int) -> String:
	var nm := FieldState.member_name(i)
	if nm != "":
		return nm
	return "Wyr" if i == 0 else "Estar"


func _target_member_for(id: String) -> int:
	var req := String(Equipment.item(id).get("class", ""))
	if req == "":
		return member_index if _customizable_members().has(member_index) else 0
	if _member_class(member_index) == req:
		return member_index
	for idx in _customizable_members():
		if _member_class(idx) == req:
			return idx
	return member_index


func _accepted_slots() -> Array:
	if shop.has("slots"):
		return shop["slots"]
	var s := String(shop.get("slot", ""))
	return [s] if s != "" else []


# --- What's on offer ------------------------------------------------------------

func stock() -> Array:
	return shop.get("stock", [])


## What the party could sell here: owned, this shop's kind(s), priced, not worn.
func sellable() -> Array:
	var accepted := _accepted_slots()
	return FieldState.owned.filter(func(id):
		var it := Equipment.item(String(id))
		return accepted.has(String(it.get("slot", ""))) and Equipment.price(id) > 0 and not worn(id))


func worn(id: String) -> bool:
	return FieldState.worn_by(id) >= 0


## The list in the middle for the tab (Buy: the stock; Sell: owned).
func list() -> Array:
	return sellable() if (mode == "sell" or (mode == "tabs" and tab == 1)) else stock()


## Where an item would go: its slot, and for an accessory the first empty
## accessory slot (else the first).
func slot_for(id: String, for_member := -1) -> int:
	var m := for_member if for_member >= 0 else _target_member_for(id)
	if String(Equipment.item(id).get("slot", "")) != "accessory":
		return 0
	var cid := _member_class(m)
	var eq := FieldState.equipped_of(m, cid)
	var acc: Array = eq.get("accessory", [])
	for k in FieldState.accessory_slots(m, cid):
		if k >= acc.size() or String(acc[k]) == "":
			return k
	return 0


## Member `for_member`'s stats with an item on, without changing anything.
func stats_with(id: String, for_member := -1) -> Dictionary:
	var m := for_member if for_member >= 0 else _target_member_for(id)
	var cid := _member_class(m)
	var saved_wyr := FieldState.equipped.duplicate(true)
	var saved_mem := FieldState.member_equipped.duplicate(true)
	var had := FieldState.owned.has(id)
	if not had:
		FieldState.owned.append(id)
	FieldState.equip(id, slot_for(id, m), m)
	var st := FieldState.stats_of(m, cid)
	FieldState.equipped = saved_wyr
	FieldState.member_equipped = saved_mem
	if not had:
		FieldState.owned.erase(id)
	return st


# --- Buying and selling -----------------------------------------------------------

## Buys the stock's k-th item. Returns true if bought.
func buy(k: int) -> bool:
	var s := stock()
	if k < 0 or k >= s.size():
		return false
	var id: String = s[k]
	if FieldState.owned.has(id):
		_refuse("Already yours")
		return false
	if FieldState.marks < Equipment.price(id):
		_refuse("Not enough Marks")
		return false
	FieldState.marks -= Equipment.price(id)
	FieldState.gain_item(id)
	bought = id
	member_index = _target_member_for(id)
	_say("Bought the %s" % Equipment.item_name(id), false)
	Sfx.play("item_get", -4.0)
	mode = "equip"
	equip_pick = 0
	return true


## Sells the k-th sellable item. Returns true if sold.
func sell(k: int) -> bool:
	var s := sellable()
	if k < 0 or k >= s.size():
		return false
	var id: String = s[k]
	FieldState.marks += Equipment.sell_price(id)
	FieldState.owned.erase(id)
	_say("Sold the %s for %d Marks" % [Equipment.item_name(id), Equipment.sell_price(id)], false)
	Sfx.play("menu_confirm")
	if sellable().is_empty():
		mode = "tabs"
	index = clampi(index, 0, maxi(sellable().size() - 1, 0))
	return true


## Bought: put it on now (or not).
func answer_equip(yes: bool) -> void:
	if yes and bought != "":
		var m := _target_member_for(bought)
		FieldState.equip(bought, slot_for(bought, m), m)
		_say("%s on (%s)" % [Equipment.item_name(bought), _member_label(m)], false)
		Sfx.play("equip")
	mode = "buy"


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _tab_rects.size():
			if _tab_rects[i].has_point(event.position):
				var members := _customizable_members()
				if i < members.size() and members[i] != member_index:
					get_viewport().set_input_as_handled()
					member_index = members[i]
					Sfx.play("menu_move")
					return
	var up: bool = event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up")
	var down: bool = event.is_action_pressed("move_back") or event.is_action_pressed("ui_down")
	var left: bool = event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")
	var right: bool = event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")
	var swap: bool = event.is_action_pressed("switch_tool") or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Q, KEY_E])
	var ok: bool = event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")
	var back: bool = event.is_action_pressed("menu") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	if not (up or down or left or right or swap or ok or back):
		return
	get_viewport().set_input_as_handled()
	if not ok:
		message = ""
	if left or right or swap:
		_cycle_member(-1 if left else 1)
		return
	match mode:
		"tabs":
			if up or down:
				tab = (tab + (1 if down else -1) + TABS.size()) % TABS.size()
				Sfx.play("menu_move")
			elif ok:
				pick_tab(tab)
			elif back:
				Sfx.play("menu_back")
				close()
		"buy", "sell":
			var n := maxi(list().size(), 1)
			if up or down:
				index = (index + (1 if down else -1) + n) % n
				Sfx.play("menu_move")
			elif ok:
				if mode == "buy":
					buy(index)
				else:
					sell(index)
			elif back:
				Sfx.play("menu_back")
				mode = "tabs"
		"equip":
			if up or down:
				equip_pick = 1 - equip_pick
				Sfx.play("menu_move")
			elif ok:
				answer_equip(equip_pick == 0)
			elif back:
				answer_equip(false)


func pick_tab(t: int) -> void:
	message = ""
	tab = t
	match t:
		0:
			mode = "buy"
			index = 0
			Sfx.play("menu_confirm")
		1:
			if sellable().is_empty():
				_refuse("Nothing %s will buy" % String(shop.get("keeper", "they")))
				return
			mode = "sell"
			index = 0
			Sfx.play("menu_confirm")
		2:
			Sfx.play("menu_back")
			close()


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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.7))
	var p := _panel()
	HudStyle.draw_panel(self, p, 0.97)
	HudStyle.draw_header(self, p.position + Vector2(20, 42), String(shop.get("name", "Shop")).to_upper(), 32, GOLD)
	_text_right(font, "Marks  %d" % FieldState.marks, Vector2(p.end.x - 24, p.position.y + 40), 22, GOLD)
	var col_w := (p.size.x - 80.0) / 3.0
	# Left: Buy / Sell / Leave.
	var lx := p.position.x + 24.0
	var y := p.position.y + 110.0
	for t in TABS.size():
		var r := Rect2(lx - 8, y, col_w * 0.6, 44)
		var on := t == tab
		if on:
			HudStyle.draw_selection(self, r, GOLD if mode == "tabs" else GOLD.darkened(0.4))
		var dim := t == 1 and sellable().is_empty()
		_text(font, TABS[t], r.position + Vector2(14, 30), 22, DIM if dim else (Color.WHITE if on else SOFT))
		y += 52.0
	# Middle: the list.
	var mx := lx + col_w * 0.6 + 20.0
	var mw := col_w * 1.25
	var items := list()
	var selling := mode == "sell" or (mode == "tabs" and tab == 1)
	_text(font, "PARTY GEAR, TO SELL" if selling else "FOR SALE", Vector2(mx, p.position.y + 96), 14, GOLD.darkened(0.1))
	var my := p.position.y + 110.0
	for k in items.size():
		var id: String = items[k]
		var r := Rect2(mx - 8, my, mw, 50)
		var on := (mode == "buy" or mode == "sell" or mode == "equip") and k == index
		if on:
			HudStyle.draw_selection(self, r, GOLD)
		var have := FieldState.owned.has(id) and not selling
		var cost := Equipment.sell_price(id) if selling else Equipment.price(id)
		var afford := selling or FieldState.marks >= cost
		var req := String(Equipment.item(id).get("class", ""))
		var who_tag := "  [Wyr]" if req == "knight" else ("  [Estar]" if req == "mage" else "")
		_text(font, Equipment.item_name(id) + who_tag, r.position + Vector2(12, 22), 19, DIM if have else (Color.WHITE if on else SOFT))
		_text(font, Equipment.stats_text(id), r.position + Vector2(12, 42), 13, Color(0.6, 0.62, 0.7))
		_text_right(font, "Owned" if have else "%d" % cost, Vector2(r.end.x - 12, r.position.y + 22), 18,
				DIM if have else (GOLD if afford else DOWN))
		my += 56.0
	if items.is_empty():
		_text(font, "Nothing %s will buy." % String(shop.get("keeper", "they")) if selling else "Sold out.", Vector2(mx, my + 20), 16, DIM)
	# Right: active character stats now and with the highlighted item on.
	var rx := mx + mw + 24.0
	var rw := p.end.x - rx - 24.0
	var preview_m := member_index
	var desc := ""
	var passive_line := ""
	if not items.is_empty():
		var id: String = items[clampi(index if mode != "tabs" else 0, 0, items.size() - 1)]
		preview_m = _target_member_for(id)
		desc = String(Equipment.item(id).get("desc", ""))
		passive_line = Equipment.passive_text(id)
	var cid := _member_class(preview_m)
	var now_st := FieldState.stats_of(preview_m, cid)
	var with_st := now_st
	if not items.is_empty() and not selling:
		var id: String = items[clampi(index if mode != "tabs" else 0, 0, items.size() - 1)]
		with_st = stats_with(id, preview_m)
	_tab_rects.clear()
	var members := _customizable_members()
	var tx := rx
	for m_idx in members:
		var lbl := _member_label(m_idx).to_upper()
		var tw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 18.0
		var tr := Rect2(tx, p.position.y + 78, tw, 24)
		_tab_rects.append(tr)
		if m_idx == preview_m:
			HudStyle.draw_selection(self, tr, GOLD)
		_text(font, lbl, tr.position + Vector2(9, 17), 15, GOLD if m_idx == preview_m else SOFT)
		tx += tw + 6.0
	var ry := p.position.y + 130.0
	for key in EquipmentWindow.STATS:
		var a = now_st.get(key, 0)
		var b = with_st.get(key, 0)
		_text(font, EquipmentWindow.STAT_NAMES[key], Vector2(rx, ry), 17, SOFT)
		var fmt := "%.1f" if key == "spd" else "%d"
		var vx := rx + rw - 150.0
		_text(font, fmt % a, Vector2(vx, ry), 17, Color.WHITE)
		if not is_equal_approx(float(a), float(b)):
			_text(font, "->  " + fmt % b, Vector2(vx + 50, ry), 17, UP if float(b) > float(a) else DOWN)
		ry += 30.0
	var text_y := ry + 12.0
	if passive_line != "":
		var plines := _wrapped(font, passive_line, Vector2(rx, text_y), rw, 15, Color(0.45, 0.88, 0.82))
		text_y += plines * 20 + 6.0
	if desc != "":
		_wrapped(font, desc, Vector2(rx, text_y), rw, 15, Color(0.72, 0.74, 0.8))
	# Bought: put it on now?
	if mode == "equip":
		var bx := Rect2(lx - 8, p.position.y + 290, col_w * 0.6 + 8, 120)
		draw_rect(bx, Color(0.04, 0.06, 0.12, 0.95))
		draw_rect(bx, GOLD, false, 1.5)
		_text(font, "Put it on now?", bx.position + Vector2(14, 28), 17, Color.WHITE)
		for k in 2:
			var r := Rect2(bx.position.x + 8, bx.position.y + 40 + k * 36, bx.size.x - 16, 32)
			if k == equip_pick:
				HudStyle.draw_selection(self, r, GOLD)
			_text(font, ["Yes", "No"][k], r.position + Vector2(14, 23), 18, Color.WHITE if k == equip_pick else SOFT)
	if message != "":
		var mc := DOWN if message_bad else UP
		if message_bad and _flash > 0.0 and int(_flash * 12.0) % 2 == 0:
			mc = mc.lightened(0.4)
		_text(font, message, Vector2(lx, p.end.y - 44), 17, mc)
	var hint := "{up} / {down}: choose     {confirm}: %s     Esc / {cancel}: %s" % [
			{"tabs": "pick", "buy": "buy", "sell": "sell", "equip": "answer"}[mode], "leave" if mode == "tabs" else "back"]
	_text(font, Keybinds.fill(hint), Vector2(p.position.x + 20, p.end.y - 12), 15, Color(0.6, 0.6, 0.65))


func _text(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, color.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_right(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	_text(font, text, pos - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), font_size, color)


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
