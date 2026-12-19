class_name DevNoteOverlay
extends Node
## Dev-only F1 bug/note overlay (never active in exported player builds).
## Captures a downscaled screenshot (<= 960 px wide) before showing UI, pauses
## gameplay and blocks underlying input, lets the developer annotate directly
## on the preview (Box, Arrow, Freehand, Undo, Clear), and writes matching
## <timestamp>.png + <timestamp>.json files into res://.devnotes/.

const MAX_WIDTH := 960
const STROKE_COLOR := Color(1.0, 0.14, 0.14, 1.0)
const OUTLINE_COLOR := Color(0.08, 0.02, 0.02, 0.92)
const STROKE_PX := 3.5
const DEVNOTES_DIR := "res://.devnotes"

enum ToolMode { BOX, ARROW, FREEHAND }

var _is_open := false
var _prev_paused := false
var _prev_mouse_mode := Input.MOUSE_MODE_VISIBLE
var _captured_image: Image = null
var _annotations: Array[Dictionary] = []
var _mode: ToolMode = ToolMode.BOX
var _git_commit_cached := false
var _git_commit := ""

var _layer: CanvasLayer = null
var _root_panel: Control = null
var _canvas: _AnnotationCanvas = null
var _note_edit: TextEdit = null
var _btn_box: Button = null
var _btn_arrow: Button = null
var _btn_freehand: Button = null
var _status_label: Label = null
var _input_sink: _InputSink = null
var _toast_layer: CanvasLayer = null
var _toast_label: Label = null
var _toast_tween: Tween = null


class _InputSink extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _unhandled_input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()

	func _unhandled_key_input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()


class _AnnotationCanvas extends Control:
	var texture: ImageTexture = null
	var annotations: Array[Dictionary] = []
	var mode: ToolMode = ToolMode.BOX
	var on_changed: Callable = Callable()
	var on_undo: Callable = Callable()

	var _dragging := false
	var _drag_start := Vector2.ZERO
	var _drag_now := Vector2.ZERO
	var _freehand_pts: Array[Vector2] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_CLICK

	func _image_rect() -> Rect2:
		if texture == null:
			return Rect2(Vector2.ZERO, size)
		var tex_sz := Vector2(float(texture.get_width()), float(texture.get_height()))
		if tex_sz.x <= 0.0 or tex_sz.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
			return Rect2(Vector2.ZERO, size)
		var scale_f := minf(size.x / tex_sz.x, size.y / tex_sz.y)
		var draw_sz := tex_sz * scale_f
		var origin := (size - draw_sz) * 0.5
		return Rect2(origin, draw_sz)

	func _to_norm(local_pos: Vector2) -> Vector2:
		var r := _image_rect()
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return Vector2.ZERO
		var nx := clampf((local_pos.x - r.position.x) / r.size.x, 0.0, 1.0)
		var ny := clampf((local_pos.y - r.position.y) / r.size.y, 0.0, 1.0)
		return Vector2(nx, ny)

	func _from_norm(norm_pos: Vector2, r: Rect2) -> Vector2:
		return Vector2(r.position.x + norm_pos.x * r.size.x, r.position.y + norm_pos.y * r.size.y)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				if _dragging:
					_dragging = false
					_freehand_pts.clear()
					queue_redraw()
				elif on_undo.is_valid():
					on_undo.call()
				accept_event()
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				var r := _image_rect()
				if mb.pressed:
					if not r.has_point(mb.position):
						return
					grab_focus()
					_dragging = true
					_drag_start = _to_norm(mb.position)
					_drag_now = _drag_start
					_freehand_pts.clear()
					if mode == ToolMode.FREEHAND:
						_freehand_pts.append(_drag_start)
					queue_redraw()
					accept_event()
				elif _dragging:
					_dragging = false
					_drag_now = _to_norm(mb.position)
					_commit_shape()
					queue_redraw()
					accept_event()
		elif event is InputEventMouseMotion and _dragging:
			var mm := event as InputEventMouseMotion
			_drag_now = _to_norm(mm.position)
			if mode == ToolMode.FREEHAND:
				if _freehand_pts.is_empty() or _freehand_pts[_freehand_pts.size() - 1].distance_to(_drag_now) >= 0.004:
					_freehand_pts.append(_drag_now)
			queue_redraw()
			accept_event()

	func _commit_shape() -> void:
		if mode == ToolMode.BOX:
			if _drag_start.distance_to(_drag_now) < 0.005:
				return
			annotations.append({"type": "box", "a": _drag_start, "b": _drag_now})
		elif mode == ToolMode.ARROW:
			if _drag_start.distance_to(_drag_now) < 0.008:
				return
			annotations.append({"type": "arrow", "a": _drag_start, "b": _drag_now})
		elif mode == ToolMode.FREEHAND:
			if _freehand_pts.size() < 2:
				_freehand_pts.clear()
				return
			var pts_copy: Array[Vector2] = []
			for pt in _freehand_pts:
				pts_copy.append(pt)
			annotations.append({"type": "freehand", "points": pts_copy})
			_freehand_pts.clear()
		if on_changed.is_valid():
			on_changed.call()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.07, 0.09, 1.0), true)
		var r := _image_rect()
		if texture != null:
			draw_texture_rect(texture, r, false)
		draw_rect(r, Color(0.35, 0.38, 0.45, 0.9), false, 1.0)
		for shape in annotations:
			_draw_shape(shape, r)
		if _dragging:
			if mode == ToolMode.BOX:
				_draw_shape({"type": "box", "a": _drag_start, "b": _drag_now}, r)
			elif mode == ToolMode.ARROW:
				_draw_shape({"type": "arrow", "a": _drag_start, "b": _drag_now}, r)
			elif mode == ToolMode.FREEHAND and _freehand_pts.size() >= 2:
				_draw_shape({"type": "freehand", "points": _freehand_pts}, r)

	func _draw_shape(shape: Dictionary, r: Rect2) -> void:
		var kind: String = String(shape.get("type", ""))
		if kind == "box":
			var a_v: Vector2 = shape["a"] as Vector2
			var b_v: Vector2 = shape["b"] as Vector2
			var p1 := _from_norm(a_v, r)
			var p2 := _from_norm(b_v, r)
			var bx := Rect2(Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y)), Vector2(absf(p2.x - p1.x), absf(p2.y - p1.y)))
			draw_rect(bx, OUTLINE_COLOR, false, STROKE_PX + 2.0)
			draw_rect(bx, STROKE_COLOR, false, STROKE_PX)
		elif kind == "arrow":
			var a_v: Vector2 = shape["a"] as Vector2
			var b_v: Vector2 = shape["b"] as Vector2
			var p1 := _from_norm(a_v, r)
			var p2 := _from_norm(b_v, r)
			_draw_arrow(p1, p2)
		elif kind == "freehand":
			var pts_raw: Array = shape["points"] as Array
			if pts_raw.size() < 2:
				return
			var screen_pts := PackedVector2Array()
			for item in pts_raw:
				var nv: Vector2 = item as Vector2
				screen_pts.append(_from_norm(nv, r))
			draw_polyline(screen_pts, OUTLINE_COLOR, STROKE_PX + 2.0, true)
			draw_polyline(screen_pts, STROKE_COLOR, STROKE_PX, true)

	func _draw_arrow(p1: Vector2, p2: Vector2) -> void:
		var diff := p2 - p1
		var seg_len := diff.length()
		if seg_len < 1.0:
			return
		var dir := diff / seg_len
		var perp := Vector2(-dir.y, dir.x)
		var head_len := clampf(seg_len * 0.24, 14.0, 26.0)
		var head_w := head_len * 0.55
		var base := p2 - dir * head_len
		var tri := PackedVector2Array([p2, base + perp * head_w, base - perp * head_w])
		draw_line(p1, base, OUTLINE_COLOR, STROKE_PX + 2.0, true)
		draw_line(p1, base, STROKE_COLOR, STROKE_PX, true)
		draw_colored_polygon(tri, STROKE_COLOR)
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), OUTLINE_COLOR, 1.5, true)


func _ready() -> void:
	if not OS.is_debug_build():
		set_process_input(false)
		set_process_unhandled_input(false)
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			var code: Key = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
			if code == KEY_F1 and not ke.ctrl_pressed and not ke.alt_pressed and not ke.shift_pressed:
				get_viewport().set_input_as_handled()
				if not _is_open:
					_open_overlay()
				return
			if _is_open:
				if code == KEY_ESCAPE:
					get_viewport().set_input_as_handled()
					_close_overlay()
					return
				if (code == KEY_ENTER or code == KEY_KP_ENTER) and ke.ctrl_pressed:
					get_viewport().set_input_as_handled()
					_submit_note()
					return
				if code == KEY_Z and ke.ctrl_pressed and _note_edit != null and not _note_edit.has_focus():
					get_viewport().set_input_as_handled()
					_undo_annotation()
					return
	if _is_open and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.name = "DevNoteCanvasLayer"
	_layer.layer = 128
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_layer.visible = false
	add_child(_layer)

	_root_panel = Control.new()
	_root_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_root_panel)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.07, 0.88)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_panel.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_root_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Top toolbar: title + annotation mode buttons
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	vbox.add_child(bar)

	var title := Label.new()
	title.text = "DEV NOTE (F1)"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	bar.add_child(title)

	var sep1 := VSeparator.new()
	bar.add_child(sep1)

	_btn_box = _make_tool_button("Box", func() -> void: _set_mode(ToolMode.BOX))
	_btn_arrow = _make_tool_button("Arrow", func() -> void: _set_mode(ToolMode.ARROW))
	_btn_freehand = _make_tool_button("Freehand", func() -> void: _set_mode(ToolMode.FREEHAND))
	bar.add_child(_btn_box)
	bar.add_child(_btn_arrow)
	bar.add_child(_btn_freehand)

	var sep2 := VSeparator.new()
	bar.add_child(sep2)

	var btn_undo := Button.new()
	btn_undo.text = "Undo"
	btn_undo.pressed.connect(_undo_annotation)
	bar.add_child(btn_undo)

	var btn_clear := Button.new()
	btn_clear.text = "Clear"
	btn_clear.pressed.connect(_clear_annotations)
	bar.add_child(btn_clear)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)

	_status_label = Label.new()
	_status_label.text = "Left-drag to mark  |  Right-click: Undo  |  Ctrl+Enter: Send  |  Esc: Cancel"
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	bar.add_child(_status_label)

	# Center: drawable screenshot preview
	_canvas = _AnnotationCanvas.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(640, 360)
	_canvas.annotations = _annotations
	_canvas.on_changed = _refresh_status
	_canvas.on_undo = _undo_annotation
	vbox.add_child(_canvas)

	# Bottom: note input + action buttons
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	bottom.custom_minimum_size = Vector2(0, 96)
	vbox.add_child(bottom)

	_note_edit = TextEdit.new()
	_note_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_note_edit.placeholder_text = "Describe the bug or note here... (Ctrl+Enter to save, Esc to cancel)"
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	bottom.add_child(_note_edit)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	actions.custom_minimum_size = Vector2(150, 0)
	bottom.add_child(actions)

	var btn_send := Button.new()
	btn_send.text = "Send (Ctrl+Enter)"
	btn_send.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn_send.pressed.connect(_submit_note)
	actions.add_child(btn_send)

	var btn_cancel := Button.new()
	btn_cancel.text = "Cancel (Esc)"
	btn_cancel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn_cancel.pressed.connect(_close_overlay)
	actions.add_child(btn_cancel)

	# Lightweight confirmation toast layer
	_toast_layer = CanvasLayer.new()
	_toast_layer.name = "DevNoteToastLayer"
	_toast_layer.layer = 127
	_toast_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_toast_layer)

	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_label.offset_left = -460
	_toast_label.offset_right = -20
	_toast_label.offset_top = 18
	_toast_label.offset_bottom = 52
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast_label.add_theme_font_size_override("font_size", 15)
	_toast_label.add_theme_color_override("font_color", Color(0.70, 0.98, 0.72))
	_toast_label.visible = false
	_toast_layer.add_child(_toast_label)

	_set_mode(ToolMode.BOX)


func _make_tool_button(label_text: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.toggle_mode = true
	btn.pressed.connect(cb)
	return btn


func _set_mode(m: ToolMode) -> void:
	_mode = m
	if _canvas != null:
		_canvas.mode = m
	if _btn_box != null:
		_btn_box.set_pressed_no_signal(m == ToolMode.BOX)
	if _btn_arrow != null:
		_btn_arrow.set_pressed_no_signal(m == ToolMode.ARROW)
	if _btn_freehand != null:
		_btn_freehand.set_pressed_no_signal(m == ToolMode.FREEHAND)


func _undo_annotation() -> void:
	if _annotations.is_empty():
		return
	_annotations.pop_back()
	if _canvas != null:
		_canvas.queue_redraw()
	_refresh_status()


func _clear_annotations() -> void:
	if _annotations.is_empty():
		return
	_annotations.clear()
	if _canvas != null:
		_canvas.queue_redraw()
	_refresh_status()


func _refresh_status() -> void:
	if _status_label == null:
		return
	var count := _annotations.size()
	var mark_txt := "No marks" if count == 0 else ("%d mark" % count if count == 1 else "%d marks" % count)
	_status_label.text = "%s  |  Right-click: Undo  |  Ctrl+Enter: Send  |  Esc: Cancel" % mark_txt


func _open_overlay() -> void:
	# Capture clean viewport image BEFORE showing any overlay UI.
	var vp := get_viewport()
	var raw_img: Image = null
	if vp != null and vp.get_texture() != null:
		raw_img = vp.get_texture().get_image()
	if raw_img == null:
		raw_img = Image.create(640, 360, false, Image.FORMAT_RGBA8)
		raw_img.fill(Color(0.1, 0.1, 0.12, 1.0))
	_captured_image = downscale_image(raw_img, MAX_WIDTH)

	_annotations.clear()
	_set_mode(ToolMode.BOX)
	if _canvas != null:
		_canvas.texture = ImageTexture.create_from_image(_captured_image)
		_canvas.annotations = _annotations
		_canvas.queue_redraw()
	if _note_edit != null:
		_note_edit.text = ""
	_refresh_status()

	_prev_paused = get_tree().paused
	_prev_mouse_mode = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if _input_sink == null or not is_instance_valid(_input_sink):
		_input_sink = _InputSink.new()
		_input_sink.name = "DevNoteInputSink"
		get_tree().root.add_child(_input_sink)

	_is_open = true
	if _layer != null:
		_layer.visible = true
	if _note_edit != null:
		_note_edit.grab_focus()


func _close_overlay() -> void:
	_is_open = false
	if _layer != null:
		_layer.visible = false
	if _input_sink != null and is_instance_valid(_input_sink):
		_input_sink.queue_free()
	_input_sink = null
	get_tree().paused = _prev_paused
	Input.mouse_mode = _prev_mouse_mode


func _submit_note() -> void:
	var note_text := _note_edit.text.strip_edges() if _note_edit != null else ""
	var out_img: Image = bake_annotations(_captured_image, _annotations)
	var payload: Dictionary = build_payload(get_tree(), note_text, _annotations.size(), _get_git_commit())
	var saved: Dictionary = save_devnote(out_img, payload, DEVNOTES_DIR)
	_close_overlay()
	var ok: bool = bool(saved.get("ok", false))
	var stamp: String = String(saved.get("stamp", ""))
	if ok:
		_show_toast("Saved .devnotes/%s.png + .json" % stamp)
	else:
		_show_toast("Dev note save failed: %s" % String(saved.get("error", "unknown")))


func _show_toast(msg: String) -> void:
	if _toast_label == null:
		return
	_toast_label.text = msg
	_toast_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_toast_label.visible = true
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func() -> void: _toast_label.visible = false)


func _get_git_commit() -> String:
	if _git_commit_cached:
		return _git_commit
	_git_commit_cached = true
	var out: Array = []
	var code: int = OS.execute("git", ["rev-parse", "--short", "HEAD"], out, false)
	if code == 0 and out.size() > 0:
		_git_commit = String(out[0]).strip_edges()
	return _git_commit


# --- Static helpers (pure & unit-testable in headless mode) ----------------

static func downscale_image(src: Image, max_width: int = MAX_WIDTH) -> Image:
	var img := src.duplicate() as Image
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	if w > max_width and w > 0:
		var scale_f := float(max_width) / float(w)
		var new_h := maxi(1, roundi(float(h) * scale_f))
		img.resize(max_width, new_h, Image.INTERPOLATE_LANCZOS)
	return img


static func bake_annotations(src: Image, shapes: Array[Dictionary]) -> Image:
	var img := src.duplicate() as Image
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	if shapes.is_empty():
		return img
	var w := float(img.get_width())
	var h := float(img.get_height())
	var radius := maxi(2, roundi(STROKE_PX * 0.5))
	var outline_r := radius + 1
	for shape in shapes:
		var kind: String = String(shape.get("type", ""))
		if kind == "box":
			var a_v: Vector2 = shape["a"] as Vector2
			var b_v: Vector2 = shape["b"] as Vector2
			var p1 := Vector2(a_v.x * w, a_v.y * h)
			var p2 := Vector2(b_v.x * w, b_v.y * h)
			var tl := Vector2(minf(p1.x, p2.x), minf(p1.y, p2.y))
			var top_r := Vector2(maxf(p1.x, p2.x), minf(p1.y, p2.y))
			var br := Vector2(maxf(p1.x, p2.x), maxf(p1.y, p2.y))
			var bl := Vector2(minf(p1.x, p2.x), maxf(p1.y, p2.y))
			_raster_rect_outline(img, tl, top_r, br, bl, outline_r, OUTLINE_COLOR)
			_raster_rect_outline(img, tl, top_r, br, bl, radius, STROKE_COLOR)
		elif kind == "arrow":
			var a_v: Vector2 = shape["a"] as Vector2
			var b_v: Vector2 = shape["b"] as Vector2
			var p1 := Vector2(a_v.x * w, a_v.y * h)
			var p2 := Vector2(b_v.x * w, b_v.y * h)
			_raster_arrow(img, p1, p2, radius, outline_r)
		elif kind == "freehand":
			var pts_raw: Array = shape["points"] as Array
			if pts_raw.size() < 2:
				continue
			for i in range(pts_raw.size() - 1):
				var pa := (pts_raw[i] as Vector2) * Vector2(w, h)
				var pb := (pts_raw[i + 1] as Vector2) * Vector2(w, h)
				_raster_segment(img, pa, pb, outline_r, OUTLINE_COLOR)
			for i in range(pts_raw.size() - 1):
				var pa := (pts_raw[i] as Vector2) * Vector2(w, h)
				var pb := (pts_raw[i + 1] as Vector2) * Vector2(w, h)
				_raster_segment(img, pa, pb, radius, STROKE_COLOR)
	return img


static func _raster_rect_outline(img: Image, tl: Vector2, top_r: Vector2, br: Vector2, bl: Vector2, r: int, col: Color) -> void:
	_raster_segment(img, tl, top_r, r, col)
	_raster_segment(img, top_r, br, r, col)
	_raster_segment(img, br, bl, r, col)
	_raster_segment(img, bl, tl, r, col)


static func _raster_arrow(img: Image, p1: Vector2, p2: Vector2, r: int, outline_r: int) -> void:
	var diff := p2 - p1
	var seg_len := diff.length()
	if seg_len < 1.0:
		return
	var dir := diff / seg_len
	var perp := Vector2(-dir.y, dir.x)
	var head_len := clampf(seg_len * 0.24, 14.0, 26.0)
	var head_w := head_len * 0.55
	var base := p2 - dir * head_len
	var v1 := base + perp * head_w
	var v2 := base - perp * head_w
	_raster_segment(img, p1, base, outline_r, OUTLINE_COLOR)
	_raster_segment(img, p2, v1, 1, OUTLINE_COLOR)
	_raster_segment(img, v1, v2, 1, OUTLINE_COLOR)
	_raster_segment(img, v2, p2, 1, OUTLINE_COLOR)
	_raster_segment(img, p1, base, r, STROKE_COLOR)
	_raster_triangle(img, p2, v1, v2, STROKE_COLOR)


static func _raster_segment(img: Image, a: Vector2, b: Vector2, radius: int, col: Color) -> void:
	var dist := a.distance_to(b)
	var steps := maxi(1, ceili(dist))
	var iw := img.get_width()
	var ih := img.get_height()
	var r2 := radius * radius
	for s in range(steps + 1):
		var t := float(s) / float(steps)
		var cx := roundi(lerpf(a.x, b.x, t))
		var cy := roundi(lerpf(a.y, b.y, t))
		for dy in range(-radius, radius + 1):
			var py := cy + dy
			if py < 0 or py >= ih:
				continue
			for dx in range(-radius, radius + 1):
				if dx * dx + dy * dy > r2:
					continue
				var px := cx + dx
				if px < 0 or px >= iw:
					continue
				img.set_pixel(px, py, col)


static func _raster_triangle(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var min_x := maxi(0, floori(minf(a.x, minf(b.x, c.x))))
	var max_x := mini(iw - 1, ceili(maxf(a.x, maxf(b.x, c.x))))
	var min_y := maxi(0, floori(minf(a.y, minf(b.y, c.y))))
	var max_y := mini(ih - 1, ceili(maxf(a.y, maxf(b.y, c.y))))
	var area := _edge_fn(a, b, c)
	if absf(area) < 0.001:
		return
	var sign_f := 1.0 if area > 0.0 else -1.0
	for py in range(min_y, max_y + 1):
		for px in range(min_x, max_x + 1):
			var pt := Vector2(float(px) + 0.5, float(py) + 0.5)
			if _edge_fn(a, b, pt) * sign_f >= 0.0 and _edge_fn(b, c, pt) * sign_f >= 0.0 and _edge_fn(c, a, pt) * sign_f >= 0.0:
				img.set_pixel(px, py, col)


static func _edge_fn(a: Vector2, b: Vector2, p: Vector2) -> float:
	return (p.x - a.x) * (b.y - a.y) - (p.y - a.y) * (b.x - a.x)


static func build_payload(tree: SceneTree, note_text: String, annotation_count: int, git_sha: String) -> Dictionary:
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var iso := "%04d-%02d-%02dT%02d:%02d:%02d" % [
		int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1)),
		int(dt.get("hour", 0)), int(dt.get("minute", 0)), int(dt.get("second", 0)),
	]
	var cur_scene: Node = tree.current_scene if tree != null else null
	var scene_path := cur_scene.scene_file_path if cur_scene != null else ""

	var field_node: FieldScene = cur_scene as FieldScene
	var arena_node: BattleArena = cur_scene as BattleArena
	var in_scene := field_node.in_scene if field_node != null else false
	var in_battle := arena_node != null

	var payload: Dictionary = {
		"note": note_text,
		"timestamp": iso,
		"processed": false,
		"has_annotations": annotation_count > 0,
		"annotation_count": annotation_count,
		"git_commit": git_sha,
		"scene_path": scene_path,
		"in_scene": in_scene,
		"in_battle": in_battle,
	}

	# Field / party state
	var party_list: Array[Dictionary] = []
	for i in range(FieldState.party.size()):
		var hp_val: int = int(FieldState.hp[i]) if i < FieldState.hp.size() else -1
		party_list.append({
			"name": FieldState.member_name(i),
			"class_id": FieldState.class_id_of(i),
			"hp": hp_val,
		})
	var active_tool := ""
	if field_node != null and field_node.tools != null:
		active_tool = field_node.tools.held_name()
	elif FieldState.tool >= 0 and FieldState.tool < FieldState.tools.size():
		var tool_id: String = String(FieldState.tools[FieldState.tool])
		active_tool = String(FieldTools.NAMES.get(tool_id, tool_id))

	if field_node != null:
		var lpos: Array[float] = []
		if field_node.leader != null and is_instance_valid(field_node.leader):
			var lp := field_node.leader.global_position
			lpos = [snappedf(lp.x, 0.01), snappedf(lp.y, 0.01), snappedf(lp.z, 0.01)]
		var cam_info: Dictionary = {}
		if field_node.camera != null and is_instance_valid(field_node.camera):
			cam_info = {
				"yaw": snappedf(field_node.camera.yaw, 0.1),
				"pitch": snappedf(field_node.camera.pitch, 0.1),
				"distance": snappedf(field_node.camera.distance, 0.1),
			}
		payload["field"] = {
			"room_path": field_node.room_path,
			"room_name": field_node.room.room_name if field_node.room != null else "",
			"leader_pos": lpos,
			"camera": cam_info,
			"active_tool": active_tool,
			"party_level": PartyLevels.now(),
			"party": party_list,
		}
	elif not party_list.is_empty():
		payload["party_level"] = PartyLevels.now()
		payload["party"] = party_list
		payload["active_tool"] = active_tool

	if arena_node != null:
		var b_party: Array[Dictionary] = []
		for p in arena_node.party:
			if p != null and is_instance_valid(p):
				b_party.append({
					"name": p.display_name,
					"class_id": p.class_id,
					"hp": p.hp,
					"max_hp": p.max_hp,
					"is_down": p.is_down,
				})
		var b_enemies: Array[Dictionary] = []
		for e in arena_node.enemies:
			if e != null and is_instance_valid(e):
				var ep := e.global_position
				b_enemies.append({
					"name": e.display_name,
					"hp": e.hp,
					"max_hp": e.max_hp,
					"is_down": e.is_down,
					"pos": [snappedf(ep.x, 0.01), snappedf(ep.y, 0.01), snappedf(ep.z, 0.01)],
				})
		var active_name := ""
		if arena_node.active != null and is_instance_valid(arena_node.active):
			active_name = arena_node.active.display_name
		var battle_dict: Dictionary = {
			"round_index": BattleArena._round_index,
			"is_field_fight": BattleArena.field_fight != null,
			"active_fighter": active_name,
			"party": b_party,
			"enemies": b_enemies,
		}
		if BattleArena.field_fight != null:
			battle_dict["room_path"] = BattleArena.field_fight.room_path
		payload["battle"] = battle_dict

	return payload


static func save_devnote(img: Image, payload: Dictionary, dir_res: String = DEVNOTES_DIR) -> Dictionary:
	var abs_dir := ProjectSettings.globalize_path(dir_res)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK:
		return {"ok": false, "error": "mkdir failed (%d)" % mk_err}
	var dt: Dictionary = Time.get_datetime_dict_from_system()
	var base := "%04d%02d%02d_%02d%02d%02d" % [
		int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1)),
		int(dt.get("hour", 0)), int(dt.get("minute", 0)), int(dt.get("second", 0)),
	]
	var stamp := base
	var suffix := 1
	while FileAccess.file_exists(abs_dir.path_join(stamp + ".json")) or FileAccess.file_exists(abs_dir.path_join(stamp + ".png")):
		stamp = "%s_%02d" % [base, suffix]
		suffix += 1
	var png_path := abs_dir.path_join(stamp + ".png")
	var json_path := abs_dir.path_join(stamp + ".json")
	var png_err := img.save_png(png_path)
	if png_err != OK:
		return {"ok": false, "error": "save_png failed (%d)" % png_err}
	var f := FileAccess.open(json_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "open json failed (%d)" % FileAccess.get_open_error()}
	f.store_string(JSON.stringify(payload, "\t") + "\n")
	f.close()
	return {"ok": true, "stamp": stamp, "png_path": png_path, "json_path": json_path}
