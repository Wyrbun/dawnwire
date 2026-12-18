class_name CutsceneUI
extends Control
## The cutscene's screen: letterbox bars, the subtitle (typing out with the
## speaker's voice blips), a black fade, and "hold to skip".
##
## - say(text, voice, speaker): types the line out; Confirm (or a click)
##   shows the rest at once, then Confirm again moves on (say() returns).
##   Words between asterisks (*like this*) show highlighted (key words:
##   what to remember, what the game will ask of you).
## - choose(options): a short list over the subtitle (up / down or the
##   mouse, Confirm picks); returns the index picked.
## - Holding Esc (the pad's Start) for SKIP_HOLD seconds skips the whole
##   cutscene: skip_requested.

signal skip_requested
signal line_done

## Letters per second while typing, and a blip every this many letters.
const TYPE_SPEED := 38.0
const BLIP_EVERY := 2
const SKIP_HOLD := 1.0
## The bars: this share of the screen's height each. The subtitle sits in
## the lower one (readable over any picture), the skip hint in the upper.
const BAR_SHARE := 0.15
const TEXT_COLOR := Color(0.93, 0.9, 0.82)
const NAME_COLOR := Color(0.95, 0.78, 0.4)
const HIGHLIGHT := Color(0.98, 0.72, 0.42)
const CHOICE_COLOR := Color(0.6, 0.62, 0.68)

var text := ""
## Holding Esc skips (cutscenes); off for chats on the field.
var skippable := true
## A speech balloon (the field): the line pops up over this point's head
## instead of in the bottom bar, in the menus' style. Null: subtitles.
var anchor: Node3D = null
## A passing remark (the field): types out, stays a moment, clears itself;
## no waiting for Confirm, and Confirm isn't taken.
var remark := false
## Small talk (people chatting among themselves): a smaller, see-through
## balloon with no name, no blips, and only while they're on screen.
var small := false
var anchor_lift := 0.6
## The line whose form was settled, and whether it's a balloon.
var _form_line := ""
var _form_balloon := false
var camera: Camera3D = null
var _pop := 1.0
const BALLOON_BG := Color(0.05, 0.05, 0.07, 0.9)
const BALLOON_EDGE := Color(0.55, 0.5, 0.4, 0.85)
var speaker := ""
var voice := "default"
## Letters shown so far.
var shown := 0.0
var typing := false
var waiting := false
## The words are shown somewhere else (Geldast's audience, 9 Dec: Aurora's
## lines typed on the Academy machine's green screen), so not drawn here;
## the typing and waiting run as usual.
var off_screen := false
## 0..1: the bars sliding in.
var bars := 0.0
var fade := 1.0
var skip_held := 0.0
var _skipped := false
var _blip_count := 0
var _player: AudioStreamPlayer
var _input_guard := 0.0
## Inline text effects per letter:
##   {em}...{/em}       : subtle emphasis shake
##   {shout}...{/shout} : larger font + heavy menacing shake + punchier blip
##   {fear}...{/fear}   : shivering letters + slower typing + longer warbling blips
##   {c:teal}...{/c}    : Pensé / Old Mind word tinting (presets or #hex)
##   {cut}              : interrupted line — letters crumble & fall off-screen automatically
const FX_NONE := 0
const FX_EM := 1
const FX_SHOUT := 2
const FX_FEAR := 3
const SHOUT_SCALE := 1.35
const COLOR_PRESETS := {
	"teal": Color(0.28, 0.90, 0.90),
	"aurora": Color(0.28, 0.90, 0.90),
	"amber": Color(0.98, 0.72, 0.34),
	"atropos": Color(0.98, 0.72, 0.34),
	"crimson": Color(0.96, 0.34, 0.36),
	"pandora": Color(0.96, 0.34, 0.36),
	"ice": Color(0.68, 0.88, 1.00),
	"oldmind": Color(0.68, 0.88, 1.00),
	"gold": Color(0.98, 0.82, 0.38),
	"soft": Color(0.76, 0.78, 0.84),
}

## Per letter of text: highlighted or not, effect code, and optional tint (a == 0 -> default).
var _hl := PackedByteArray()
var _fx := PackedByteArray()
var _col := PackedColorArray()
var _auto_cut := false
var _cut_timer := -1.0
## Recorded screen-space glyph snapshots for the current line (used by crumble/interrupt).
var _last_glyphs: Array = []
## Active crumbling letters falling off the game window (persists across say()/clear()).
var _falling_letters: Array = []
## The choice on screen (empty when none), the one under the cursor.
var options: PackedStringArray = []
var choice := 0
var _choice_rects: Array[Rect2] = []

signal chosen(index: int)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_player = AudioStreamPlayer.new()
	add_child(_player)


## Types a line out and waits for Confirm.
func say(line: String, voice_name := "default", who := "") -> void:
	_form_line = ""
	_tip_line = ""
	_set_text(line)
	speaker = who
	voice = voice_name
	shown = 0.0
	typing = true
	waiting = false
	_blip_count = 0
	_input_guard = 0.15
	_pop = 0.0
	_cut_timer = -1.0
	_last_glyphs.clear()
	await line_done


## Parses *highlights* and {em}/{shout}/{fear}/{c:...}/{cut} tags into plain `text`
## plus per-letter metadata arrays so existing text checks never see raw tags.
func _set_text(line: String) -> void:
	var plain := ""
	_hl = PackedByteArray()
	_fx = PackedByteArray()
	_col = PackedColorArray()
	_auto_cut = false
	var hl_on := false
	var fx_stack: Array[int] = [FX_NONE]
	var col_stack: Array[Color] = [Color(0, 0, 0, 0)]
	var i := 0
	var n := line.length()
	while i < n:
		var ch := line[i]
		if ch == "*":
			hl_on = not hl_on
			i += 1
			continue
		if ch == "{":
			var close := line.find("}", i + 1)
			if close > i:
				var tag := line.substr(i + 1, close - i - 1).strip_edges()
				var low := tag.to_lower()
				var consumed := true
				if low == "cut":
					_auto_cut = true
				elif low == "em":
					fx_stack.append(FX_EM)
				elif low == "/em":
					if fx_stack.size() > 1 and fx_stack.back() == FX_EM:
						fx_stack.pop_back()
				elif low == "shout":
					fx_stack.append(FX_SHOUT)
				elif low == "/shout":
					if fx_stack.size() > 1 and fx_stack.back() == FX_SHOUT:
						fx_stack.pop_back()
				elif low == "fear":
					fx_stack.append(FX_FEAR)
				elif low == "/fear":
					if fx_stack.size() > 1 and fx_stack.back() == FX_FEAR:
						fx_stack.pop_back()
				elif low.begins_with("c:"):
					var cname := low.substr(2).strip_edges()
					var parsed: Color = COLOR_PRESETS.get(cname, Color.from_string(cname, Color(0, 0, 0, 0)))
					col_stack.append(parsed)
				elif low == "/c":
					if col_stack.size() > 1:
						col_stack.pop_back()
				else:
					consumed = false
				if consumed:
					i = close + 1
					continue
		plain += ch
		_hl.append(1 if hl_on else 0)
		_fx.append(fx_stack.back())
		_col.append(col_stack.back())
		i += 1
	text = plain


## Offers a choice (Wyr's answers); returns the index picked.
func choose(list: PackedStringArray) -> int:
	options = list
	choice = 0
	_input_guard = 0.2
	var picked: int = await chosen
	options = PackedStringArray()
	return picked


## Picks (tests, and Confirm).
func pick(index: int) -> void:
	if options.is_empty():
		return
	Sfx.play("menu_confirm")
	chosen.emit(clampi(index, 0, options.size() - 1))


## Clears the subtitle.
func clear() -> void:
	text = ""
	speaker = ""
	typing = false
	waiting = false


## Crumbles the current line's visible letters so they fall off the bottom of the screen.
func crumble() -> void:
	if _last_glyphs.is_empty() and text != "":
		# Headless / pre-draw fallback so tests and instant interrupts still spawn particles.
		var base_x := size.x * 0.25 if size.x > 0.0 else 240.0
		var base_y := size.y * 0.78 if size.y > 0.0 else 540.0
		var vis := clampi(int(shown), 0, text.length())
		for i in vis:
			var ch := text[i]
			if ch == " ":
				continue
			_last_glyphs.append({"ch": ch, "pos": Vector2(base_x + i * 11.0, base_y), "fs": 20, "col": _char_color(i)})
	for g in _last_glyphs:
		_falling_letters.append({
			"ch": String(g["ch"]),
			"pos": Vector2(g["pos"]),
			"vel": Vector2(randf_range(-55.0, 55.0), randf_range(-90.0, 35.0)),
			"rot": 0.0,
			"rot_v": randf_range(-4.5, 4.5),
			"fs": int(g["fs"]),
			"col": Color(g["col"]),
			"age": 0.0,
		})
	_last_glyphs.clear()


## Interrupts the active line immediately: crumbles its letters and finishes say().
func interrupt() -> void:
	crumble()
	clear()
	_cut_timer = -1.0
	line_done.emit()


func _process(delta: float) -> void:
	_input_guard = maxf(_input_guard - delta, 0.0)
	_pop = minf(_pop + delta / 0.14, 1.0)
	if not _falling_letters.is_empty():
		var max_y := (size.y if size.y > 0.0 else 720.0) + 96.0
		var keep: Array = []
		for p in _falling_letters:
			p["age"] = float(p["age"]) + delta
			var vel: Vector2 = p["vel"]
			vel.y += 1050.0 * delta
			p["vel"] = vel
			p["pos"] = Vector2(p["pos"]) + vel * delta
			p["rot"] = float(p["rot"]) + float(p["rot_v"]) * delta
			if Vector2(p["pos"]).y < max_y and float(p["age"]) < 2.2:
				keep.append(p)
		_falling_letters = keep
	if typing:
		var before := int(shown)
		var cur_fx := _fx[before] if before < _fx.size() else FX_NONE
		var speed := TYPE_SPEED * (0.62 if cur_fx == FX_FEAR else 1.0)
		shown = minf(shown + speed * delta, text.length())
		for i in range(before, int(shown)):
			var ch := text[i]
			if ch != " " and not ".,!?:;-\"'()".contains(ch):
				var cfx := _fx[i] if i < _fx.size() else FX_NONE
				var every := (BLIP_EVERY + 1) if cfx == FX_FEAR else BLIP_EVERY
				_blip_count += 1
				if _blip_count % every == 1:
					_blip("fear" if cfx == FX_FEAR else ("shout" if cfx == FX_SHOUT else ""))
		if shown >= text.length():
			typing = false
			if _auto_cut and not remark:
				_cut_timer = 0.14
				waiting = false
			else:
				waiting = not remark
	elif _cut_timer >= 0.0:
		_cut_timer -= delta
		if _cut_timer <= 0.0:
			interrupt()
	if skippable and Input.is_action_pressed("menu") and not _skipped:
		skip_held += delta
		if skip_held >= SKIP_HOLD:
			_skipped = true
			skip_requested.emit()
	else:
		skip_held = maxf(skip_held - delta * 3.0, 0.0)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not options.is_empty():
		_choice_input(event)
		return
	var go: bool = event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept") \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	# Only while a line is up: otherwise Confirm belongs to the game (the
	# field's talking and swinging).
	if not go or _input_guard > 0.0 or not (typing or waiting) or remark:
		return
	get_viewport().set_input_as_handled()
	advance()


func _choice_input(event: InputEvent) -> void:
	if _input_guard > 0.0:
		return
	var step := 0
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_forward"):
		step = -1
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_back"):
		step = 1
	if step != 0:
		choice = wrapi(choice + step, 0, options.size())
		Sfx.play("menu_move")
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		for i in _choice_rects.size():
			if _choice_rects[i].has_point(event.position):
				choice = i
	if event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		pick(choice)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _choice_rects.size():
			if _choice_rects[i].has_point(event.position):
				get_viewport().set_input_as_handled()
				pick(i)


## Confirm: finish typing, or move on.
func advance() -> void:
	if typing:
		shown = text.length()
		typing = false
		if _auto_cut and not remark:
			interrupt()
		else:
			waiting = true
	elif waiting:
		waiting = false
		line_done.emit()


func _blip(mood := "") -> void:
	if small or voice == "none":
		return  # small talk is quiet; so is reading a sign
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	if percent <= 0:
		return
	_player.stream = Voice.blip(voice, mood)
	var boost := 2.5 if mood == "shout" else (-1.0 if mood == "fear" else 0.0)
	_player.volume_db = Voice.volume_db(voice) + boost + linear_to_db(percent / 100.0)
	var w := Voice.wander(voice)
	var base_pitch := 1.04 if mood == "shout" else (0.96 if mood == "fear" else 1.0)
	_player.pitch_scale = base_pitch * randf_range(1.0 - w, 1.0 + w)
	_player.play()


## Where bottom-bar text goes when there's no letterbox to hold it: a box
## of its own at the bottom of the screen (Rect2() when the bars hold it).
func bottom_box(line_count: int, font_size: int, bar_h: float) -> Rect2:
	var need := font_size * (1.3 * line_count + 1.0 + (0.9 if speaker != "" else 0.0))
	if bar_h >= need:
		return Rect2()
	var width := size.x * 0.76
	return Rect2((size.x - width) / 2.0, size.y - need - size.y * 0.04, width, need)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	# The fade first, so the bars and words stay on top of it.
	if fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))
	var bar_h := size.y * BAR_SHARE * bars
	if bar_h > 0.5:
		draw_rect(Rect2(0, 0, size.x, bar_h), Color.BLACK)
		draw_rect(Rect2(0, size.y - bar_h, size.x, bar_h), Color.BLACK)
	# A line keeps the form it opened in (Thiago, 6 Dec: a camera sweep
	# turned the bottom words into a balloon halfway through).
	_draw_form_check()
	_last_glyphs.clear()
	if off_screen:
		pass
	elif text != "" and _form_balloon and _balloon(font):
		pass
	elif text != "":
		var font_size := int(clampf(size.y * 0.026, 15.0, 28.0))
		var width := size.x * 0.72
		# The whole line is wrapped first (so words don't jump lines as it
		# types), then drawn word by word up to the letters shown.
		var lines := _wrap_words(font, width, font_size)
		var y := size.y - bar_h + font_size * 1.35
		var box := bottom_box(lines.size(), font_size, bar_h)
		if box.size.y > 0.0:
			# No letterbox to sit in (a sign read in a plain chat): a box of
			# its own at the bottom, in the balloons' style.
			draw_rect(box, BALLOON_BG)
			draw_rect(box, BALLOON_EDGE, false, 2.0)
			y = box.position.y + font_size * (1.35 + (0.9 if speaker != "" else 0.0))
		var left := (size.x - width) / 2.0
		if speaker != "":
			_outlined(font, Vector2(left, y - font_size * 1.05), speaker, int(font_size * 0.85), NAME_COLOR)
		var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		for i in lines.size():
			var x := left
			for w in lines[i]:
				var start: int = w[0]
				var word: String = w[1]
				var visible := clampi(int(shown) - start, 0, word.length())
				if visible > 0:
					_draw_word(font, Vector2(x, y + i * font_size * 1.3), start, word, visible, font_size, Vector2.ZERO, 1.0)
				x += _word_width(font, start, word, font_size) + space
		if waiting and options.is_empty():
			var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
			var tip := Vector2(size.x / 2.0 + width / 2.0, y + lines.size() * font_size * 1.3 - font_size * 0.6)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-7, -5), tip + Vector2(7, -5), tip + Vector2(0, 4)]), Color(TEXT_COLOR, blink))
	# A choice: a small list just above the lower bar.
	_choice_rects.clear()
	if not options.is_empty():
		var cs := int(clampf(size.y * 0.026, 15.0, 26.0))
		var row := cs * 1.6
		# As wide as the longest answer needs (at least 300).
		var widest := 0.0
		for o in options:
			widest = maxf(widest, font.get_string_size("> " + o, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x)
		var box_w := maxf(300.0, widest + 52.0)
		var box := Rect2(size.x * 0.5 - box_w / 2.0, size.y - bar_h - row * options.size() - 24.0, box_w, row * options.size() + 14.0)
		draw_rect(box, Color(0.05, 0.05, 0.07, 0.88))
		draw_rect(box, Color(0.55, 0.5, 0.4, 0.8), false, 1.5)
		for i in options.size():
			var r := Rect2(box.position.x + 6.0, box.position.y + 7.0 + i * row, box.size.x - 12.0, row)
			_choice_rects.append(r)
			if i == choice:
				draw_rect(r, Color(0.95, 0.78, 0.4, 0.16))
			var mark := "> " if i == choice else "   "
			_outlined(font, Vector2(r.position.x + 14.0, r.position.y + row * 0.7), mark + options[i], cs, TEXT_COLOR if i == choice else CHOICE_COLOR)
	# Hold to skip: a hint in the upper bar, a filling ring while held.
	if bars > 0.5 and skippable:
		var hint := "Hold Esc to skip" if Input.get_connected_joypads().is_empty() else "Hold Esc / Start to skip"
		var hs := int(clampf(size.y * 0.018, 12.0, 18.0))
		var w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x
		var at := Vector2(size.x - w - 34.0, bar_h / 2.0 + hs * 0.35)
		draw_string(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color(0.55, 0.55, 0.6, 0.8))
		if skip_held > 0.0:
			var c := at + Vector2(-16, -hs * 0.35)
			draw_arc(c, 8.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(skip_held / SKIP_HOLD, 0.0, 1.0), 24, TEXT_COLOR, 2.5)
	_draw_falling_letters(font)


## How quickly a balloon catches up with its speaker (higher: closer).
const TIP_FOLLOW := 9.0
var _tip_at := Vector2.INF
var _tip_ms := 0
var _tip_line := ""


## The balloon's tail: at most this long; under this (no room below the
## box), none.
const TAIL_MAX := 18.0
const TAIL_MIN := 6.0
## (Tests) The tail drawn last: its length (0: none).
var last_tail_len := -1.0


## The line in a speech balloon over the anchor's head (popping up, a
## tail down to them; kept on screen). False if there's no anchor on
## screen (then the bottom subtitles show it).
## A new line: settles its form (a balloon or the bottom bar) for good.
func _draw_form_check() -> void:
	if text != _form_line:
		_form_line = text
		_form_balloon = _balloon_fits()


## Whether the line can open as a balloon now: someone to hang it on, in
## front of the camera.
func _balloon_fits() -> bool:
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_inside_tree() or camera == null:
		return false
	var head := anchor.global_position + Vector3(0, anchor_lift, 0)
	if camera.is_position_behind(head):
		return false
	if small:
		return true  # (small talk is a balloon or nothing)
	# Prefer speech balloons for any speaker in front of the camera (even near
	# the frame edges); only behind-camera speakers or unanchored voices (Aurora)
	# fall back to the bottom letterbox bar.
	var tip := camera.unproject_position(head)
	var view := camera.get_viewport().get_visible_rect()
	return view.grow(view.size.x * 0.35).has_point(tip)


func _balloon(font: Font) -> bool:
	if anchor == null or not is_instance_valid(anchor) or not anchor.is_inside_tree() or camera == null:
		return false
	var head := anchor.global_position + Vector3(0, anchor_lift, 0)
	var behind := camera.is_position_behind(head)
	if behind and (_tip_at == Vector2.INF or _tip_line != text):
		return false
	# (Behind the camera now, mid-line: it stays a balloon where it was.)
	var tip := _tip_at if behind else camera.unproject_position(head)
	# (Thiago, 5 Dec: hard to read with people running.) The balloon
	# follows its speaker smoothly, not every bob of a running stride, and
	# sits on whole pixels, so the words don't shimmer.
	var now := Time.get_ticks_msec()
	if _tip_line != text or _tip_at == Vector2.INF or tip.distance_to(_tip_at) > 160.0:
		_tip_at = tip
	else:
		var dt := clampf((now - _tip_ms) / 1000.0, 0.0, 0.1)
		_tip_at = _tip_at.lerp(tip, 1.0 - exp(-dt * TIP_FOLLOW))
	_tip_ms = now
	_tip_line = text
	tip = _tip_at.round()
	if small and (tip.x < 0.0 or tip.x > size.x or tip.y < 0.0 or tip.y > size.y):
		return true  # small talk off screen: not shown
	# Just out of frame: the balloon stays at the edge, its tail towards them.
	tip = Vector2(clampf(tip.x, 30.0, size.x - 30.0), clampf(tip.y, size.y * BAR_SHARE * bars + 60.0, size.y - 30.0))
	var fs := int(clampf(size.y * 0.022, 14.0, 24.0) * (0.9 if small else 1.0))
	var pad := fs * 0.8
	var width := minf(size.x * 0.34, 460.0)
	var lines := _wrap_words(font, width, fs)
	# As wide as the longest line (short lines, a small balloon).
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var widest := font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, int(fs * 0.85)).x
	for l in lines:
		var w := 0.0
		for word in l:
			w += _word_width(font, int(word[0]), String(word[1]), fs) + space
		widest = maxf(widest, w - space)
	var name_h := fs * 1.15 if speaker != "" and not small else 0.0
	var box := Rect2(0, 0, widest + pad * 2.0, pad * 2.0 + name_h + lines.size() * fs * 1.3)
	var bar_h := size.y * BAR_SHARE * bars
	box.position.x = clampf(tip.x - box.size.x / 2.0, 12.0, size.x - box.size.x - 12.0)
	box.position.y = clampf(tip.y - box.size.y - 22.0, bar_h + 10.0, size.y - bar_h - box.size.y - 10.0)
	box.position = box.position.round()
	# It pops: grows from the tail's tip, a little past full size and back.
	var k := _pop
	var s := 1.0 + sin(k * PI) * 0.08 if k < 1.0 else 1.0
	s *= minf(k * 1.6, 1.0) * 0.85 + 0.15
	draw_set_transform(tip * (1.0 - s), 0.0, Vector2(s, s))
	var foot := clampf(tip.x, box.position.x + 18.0, box.end.x - 18.0)
	# The tail, down to the speaker: as long as there's room for under the
	# box (up to 18 px). Pushed down onto them (no room above their head),
	# it'd have pointed up through the words: shorter, or none at all
	# (Thiago, 9 Dec).
	var tail_len := minf(tip.y - 4.0 - box.end.y, TAIL_MAX)
	var half := 10.0 * clampf(tail_len / TAIL_MAX, 0.5, 1.0)
	var tail := PackedVector2Array([Vector2(foot - half, box.end.y - 1.0), Vector2(foot + half, box.end.y - 1.0), Vector2(tip.x, box.end.y + tail_len)])
	var has_tail := tail_len >= TAIL_MIN
	last_tail_len = tail_len if has_tail else 0.0
	# (Small talk a touch lighter than a scene's lines, but solid enough to
	# read over a moving room.)
	var bg := Color(BALLOON_BG, 0.86) if small else BALLOON_BG
	var edge := Color(BALLOON_EDGE, 0.6) if small else BALLOON_EDGE
	draw_rect(box, bg)
	if has_tail:
		draw_colored_polygon(tail, bg)
	draw_rect(box, edge, false, 1.5)
	if has_tail:
		draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), edge, 1.5)
		draw_line(tail[0] + Vector2(1, 0), tail[1] - Vector2(1, 0), bg, 2.0)
	var x0 := box.position.x + pad
	var y := box.position.y + pad + fs * 0.85
	if name_h > 0.0:
		_outlined(font, Vector2(x0, y), speaker, int(fs * 0.85), NAME_COLOR)
		y += name_h
	var xform_off := tip * (1.0 - s)
	for i in lines.size():
		var x := x0
		for w in lines[i]:
			var start: int = w[0]
			var word: String = w[1]
			var visible := clampi(int(shown) - start, 0, word.length())
			if visible > 0:
				_draw_word(font, Vector2(x, y + i * fs * 1.3), start, word, visible, fs, xform_off, s)
			x += _word_width(font, start, word, fs) + space
	if waiting and options.is_empty():
		var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
		var arrow := Vector2(box.end.x - pad * 0.7, box.end.y - pad * 0.6)
		draw_colored_polygon(PackedVector2Array([arrow + Vector2(-6, -4), arrow + Vector2(6, -4), arrow + Vector2(0, 4)]), Color(TEXT_COLOR, blink))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return true


## The line's words in lines that fit: [[[start letter, word], ...], ...].
func _wrap_words(font: Font, width: float, font_size: int) -> Array:
	var out: Array = []
	var line: Array = []
	var line_w := 0.0
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := 0
	for word in text.split(" "):
		var w := _word_width(font, at, word, font_size)
		if not line.is_empty() and line_w + space + w > width:
			out.append(line)
			line = []
			line_w = 0.0
		line_w += (space if not line.is_empty() else 0.0) + w
		line.append([at, word])
		at += word.length() + 1
	if not line.is_empty():
		out.append(line)
	return out


func _outlined(font: Font, pos: Vector2, s: String, font_size: int, color: Color) -> void:
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0, 0, 0, 0.9))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _char_fs(idx: int, base_fs: int) -> int:
	if idx < _fx.size() and _fx[idx] == FX_SHOUT:
		return int(round(base_fs * SHOUT_SCALE))
	return base_fs


func _char_color(idx: int) -> Color:
	if idx < _col.size() and _col[idx].a > 0.01:
		return _col[idx]
	if idx < _hl.size() and _hl[idx] == 1:
		return HIGHLIGHT
	return TEXT_COLOR


func _word_width(font: Font, start: int, word: String, base_fs: int) -> float:
	var has_shout := false
	for k in word.length():
		var idx := start + k
		if idx < _fx.size() and _fx[idx] == FX_SHOUT:
			has_shout = true
			break
	if not has_shout:
		return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fs).x
	var w := 0.0
	for k in word.length():
		var cfs := _char_fs(start + k, base_fs)
		w += font.get_string_size(word[k], HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x
	return w


func _draw_word(font: Font, pos: Vector2, start: int, word: String, shown_count: int, base_fs: int, xform_off: Vector2, xform_scale: float) -> void:
	var needs_per_char := false
	var first_col := _char_color(start)
	for k in shown_count:
		var idx := start + k
		if (idx < _fx.size() and _fx[idx] != FX_NONE) or _char_color(idx) != first_col:
			needs_per_char = true
			break
	if not needs_per_char:
		var sub := word.substr(0, shown_count)
		_outlined(font, pos, sub, base_fs, first_col)
		var gx := pos.x
		for k in shown_count:
			var ch := word[k]
			_last_glyphs.append({
				"ch": ch,
				"pos": xform_off + Vector2(gx, pos.y) * xform_scale,
				"fs": base_fs,
				"col": first_col,
			})
			gx += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, base_fs).x
		return
	var t := Time.get_ticks_msec() / 1000.0
	var cx := pos.x
	for k in shown_count:
		var idx := start + k
		var ch := word[k]
		var fx := _fx[idx] if idx < _fx.size() else FX_NONE
		var cfs := _char_fs(idx, base_fs)
		var col := _char_color(idx)
		var jitter := Vector2.ZERO
		match fx:
			FX_EM:
				jitter = Vector2(sin(t * 34.0 + idx * 1.9), cos(t * 31.0 + idx * 2.3)) * 0.75
			FX_SHOUT:
				jitter = Vector2(sin(t * 46.0 + idx * 2.7) * 1.6, cos(t * 50.0 + idx * 3.1) * 1.8)
			FX_FEAR:
				jitter = Vector2(sin(t * 42.0 + idx * 3.7) * 1.05, absf(sin(t * 18.0 + idx * 1.3)) * 0.55)
		var draw_pos := Vector2(cx, pos.y) + jitter
		_outlined(font, draw_pos, ch, cfs, col)
		_last_glyphs.append({
			"ch": ch,
			"pos": xform_off + draw_pos * xform_scale,
			"fs": cfs,
			"col": col,
		})
		cx += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x


func _draw_falling_letters(font: Font) -> void:
	if _falling_letters.is_empty():
		return
	for p in _falling_letters:
		var pos: Vector2 = p["pos"]
		var rot: float = p["rot"]
		var fs: int = p["fs"]
		var age: float = p["age"]
		var col: Color = p["col"]
		var alpha := clampf(1.0 - maxf(age - 0.85, 0.0) / 0.9, 0.0, 1.0)
		draw_set_transform(pos, rot, Vector2.ONE)
		draw_string_outline(font, Vector2.ZERO, String(p["ch"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9 * alpha))
		draw_string(font, Vector2.ZERO, String(p["ch"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col.r, col.g, col.b, col.a * alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
