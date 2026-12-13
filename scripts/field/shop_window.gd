class_name ShopWindow
extends Control
## A Geldast shop (Thiago, 9 Dec): buy and sell for Marks. Each shop sells
## its own stock and buys back only its own kind (Hedda weapons, Tobin
## armour, Mirelle charms), at half the price; the Guard's issue gear isn't
## for sale. On the left Buy / Sell / Leave, in the middle the list with
## prices, on the right Wyr's stats now and with the highlighted item on
## (up green, down red) and its description. Bought gear can go straight on.
##
## A shop: {"name", "keeper", "slot", "stock": [item ids]}.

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
	message = ""
	visible = true


func close() -> void:
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	if visible:
		_flash = maxf(_flash - delta, 0.0)
		queue_redraw()


# --- What's on offer ------------------------------------------------------------

func stock() -> Array:
	return shop.get("stock", [])


## What Wyr could sell here: owned, this shop's kind, priced, not worn.
func sellable() -> Array:
	return FieldState.owned.filter(func(id):
		var it := Equipment.item(String(id))
		return String(it.get("slot", "")) == String(shop.get("slot", "")) and Equipment.price(id) > 0 and not worn(id))


func worn(id: String) -> bool:
	return FieldState.worn_by(id) >= 0


## The list in the middle for the tab (Buy: the stock; Sell: Wyr's).
func list() -> Array:
	return sellable() if (mode == "sell" or (mode == "tabs" and tab == 1)) else stock()


## Where an item would go: its slot, and for an accessory the first empty
## accessory slot (else the first).
func slot_for(id: String) -> int:
	if String(Equipment.item(id).get("slot", "")) != "accessory":
		return 0
	var acc: Array = FieldState.equipped.get("accessory", [])
	for k in FieldState.accessory_slots():
		if k >= acc.size() or String(acc[k]) == "":
			return k
	return 0


## Wyr's stats with an item on, without changing anything (owned or not).
func stats_with(id: String) -> Dictionary:
	var saved := FieldState.equipped.duplicate(true)
	var had := FieldState.owned.has(id)
	if not had:
		FieldState.owned.append(id)
	FieldState.equip(id, slot_for(id))
	var st := FieldState.stats_of(0, "knight")
	FieldState.equipped = saved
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
		FieldState.equip(bought, slot_for(bought))
		_say("%s on" % Equipment.item_name(bought), false)
		Sfx.play("equip")
	mode = "buy"


# --- Input --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var up: bool = event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up")
	var down: bool = event.is_action_pressed("move_back") or event.is_action_pressed("ui_down")
	var ok: bool = event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")
	var back: bool = event.is_action_pressed("menu") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	if not (up or down or ok or back):
		return
	get_viewport().set_input_as_handled()
	if not ok:
		message = ""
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
	_text(font, "WYR'S, TO SELL" if selling else "FOR SALE", Vector2(mx, p.position.y + 96), 14, GOLD.darkened(0.1))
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
		_text(font, Equipment.item_name(id), r.position + Vector2(12, 22), 19, DIM if have else (Color.WHITE if on else SOFT))
		_text(font, Equipment.stats_text(id), r.position + Vector2(12, 42), 13, Color(0.6, 0.62, 0.7))
		_text_right(font, "Owned" if have else "%d" % cost, Vector2(r.end.x - 12, r.position.y + 22), 18,
				DIM if have else (GOLD if afford else DOWN))
		my += 56.0
	if items.is_empty():
		_text(font, "Nothing %s will buy." % String(shop.get("keeper", "they")) if selling else "Sold out.", Vector2(mx, my + 20), 16, DIM)
	# Right: Wyr's stats now and with the highlighted item on.
	var rx := mx + mw + 24.0
	var rw := p.end.x - rx - 24.0
	var now_st := FieldState.stats_of(0, "knight")
	var with_st := now_st
	var desc := ""
	if not items.is_empty():
		var id: String = items[clampi(index if mode != "tabs" else 0, 0, items.size() - 1)]
		if not selling:
			with_st = stats_with(id)
		desc = String(Equipment.item(id).get("desc", ""))
	_text(font, "WYR", Vector2(rx, p.position.y + 96), 14, GOLD.darkened(0.1))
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
	if desc != "":
		_wrapped(font, desc, Vector2(rx, ry + 16), rw, 15, Color(0.72, 0.74, 0.8))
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
