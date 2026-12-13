class_name PartyControlPopup
extends Control
## Modal pop-up shown when Estar joins the party: lets the player choose
## between Full Control (Party AI: OFF) and Party AI (ON), matching the Boss
## Rush play-style picker, with a reminder that it can be changed under Options.

signal chosen(party_ai_on: bool)

const GOLD := Color(0.95, 0.78, 0.35)
const SOFT := Color(0.80, 0.82, 0.90)
const REMINDER := Color(0.55, 0.85, 1.0)

var selected := 0  # 0 = Full Control (AI OFF), 1 = Party AI (AI ON)


static func ask(parent: Node) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 20
	parent.add_child(layer)
	var pop := PartyControlPopup.new()
	layer.add_child(pop)
	var result: bool = await pop.chosen
	layer.queue_free()
	return result


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	selected = 1 if Settings.party_ai() else 0


func _process(_delta: float) -> void:
	queue_redraw()


func _panel() -> Rect2:
	var w := minf(880.0, size.x - 48.0)
	var h := minf(440.0, size.y - 60.0)
	return Rect2((size.x - w) * 0.5, (size.y - h) * 0.5, w, h)


func _row_rect(i: int) -> Rect2:
	var p := _panel()
	var top := 92.0 + float(i) * 124.0
	return Rect2(p.position.x + 24.0, p.position.y + top, p.size.x - 48.0, 112.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		for i in 2:
			if _row_rect(i).has_point(event.position):
				if selected != i:
					selected = i
					Sfx.play("menu_move")
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in 2:
			if _row_rect(i).has_point(event.position):
				selected = i
				get_viewport().set_input_as_handled()
				_confirm()
				return
	if event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up") 			or event.is_action_pressed("move_back") or event.is_action_pressed("ui_down") 			or event.is_action_pressed("move_left") or event.is_action_pressed("ui_left") 			or event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		selected = 1 - selected
		Sfx.play("menu_move")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_confirm()


func _confirm() -> void:
	var ai_on := selected == 1
	Settings.set_party_ai(ai_on)
	Sfx.play("menu_confirm")
	chosen.emit(ai_on)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.78))
	var p := _panel()
	HudStyle.draw_panel(self, p, 0.97)
	_centered(font, "PARTY CONTROL", p.position.y + 42.0, 28, GOLD)
	_centered(font, "Choose how you'd like to control party members in battle", p.position.y + 72.0, 16, SOFT)
	var rows := [
		[
			"Full Control",
			"PARTY AI: OFF",
			Keybinds.fill("You choose every party member's turn yourself. The full experience: every Perfect is yours. Press {swap} in free roam to switch between Wyr and Estar."),
		],
		[
			"Party AI",
			"PARTY AI: ON",
			Keybinds.fill("Only the fighter you steer is yours: allies play their own turns automatically (moves, Arts, healing), leaving you AP. Press {swap} any time to take over Estar."),
		],
	]
	for i in 2:
		var r := _row_rect(i)
		if selected == i:
			HudStyle.draw_selection(self, r, GOLD)
		else:
			draw_rect(r, Color(0.08, 0.09, 0.13, 0.55))
			draw_rect(r, Color(0.32, 0.34, 0.42, 0.45), false, 1.0)
		var row: Array = rows[i]
		_text(font, r.position + Vector2(18.0, 32.0), String(row[0]), 22, Color.WHITE if selected == i else SOFT)
		var tag := String(row[1])
		var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_text(font, Vector2(r.end.x - tw - 18.0, r.position.y + 30.0), tag, 16, GOLD if selected == i else Color(0.65, 0.62, 0.52))
		var lines := _wrap(font, String(row[2]), r.size.x - 36.0, 15)
		for j in lines.size():
			_text(font, r.position + Vector2(18.0, 58.0 + float(j) * 21.0), lines[j], 15, SOFT)
	_centered(font, "You can change this option any time under Options -> Battle.", p.end.y - 54.0, 16, REMINDER)
	_centered(font, Keybinds.fill("{up} / {down}: choose     {confirm}: confirm     ({swap} in battle: switch character)"), p.end.y - 22.0, 14, Color(0.62, 0.64, 0.70))


func _text(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0.0, 0.0, 0.0, color.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _centered(font: Font, text: String, y: float, font_size: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(font, Vector2((size.x - w) * 0.5, y), text, font_size, color)


func _wrap(font: Font, text: String, width: float, font_size: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in text.split(" "):
		var next := word if line == "" else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width and line != "":
			out.append(line)
			line = word
		else:
			line = next
	if line != "":
		out.append(line)
	return out
