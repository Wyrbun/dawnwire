class_name ArchitectCircuit
extends Control
## Architect Lift Console circuit puzzle used during Estar's under-arena rescue
## in Tahba's ring-out duel. Steer a continuously moving cyan signal pulse
## through an Architect circuit board to reach the gold Platform Node before
## the timer expires. Hitting a wall or running out of time resets the circuit
## cleanly (no game over in Tahba's friendly test).

signal solved

const COLS := 10
const ROWS := 7
const CELL_PX := 42.0
const STEP_SECONDS := 0.24
const TIME_LIMIT := 16.0

## Three circuit layouts (10x7). '#' = barrier, 'S' = start, 'G' = platform node.
const MAPS := [
	[
		"..........",
		"..###.##..",
		"S.....#..G",
		"..#.#.#...",
		"..#...###.",
		"..###.....",
		"..........",
	],
	[
		"....#.....",
		".##.#.##..",
		"S...#....G",
		".###..##..",
		".....#....",
		"..##.#.##.",
		"..........",
	],
	[
		"..........",
		".###..###.",
		"S..#..#..G",
		"...#..#...",
		".##....##.",
		"....##....",
		"..........",
	],
]

var map_index := 0
var pulse := Vector2i(0, 2)
var dir := Vector2i(1, 0)
var queued_dir := Vector2i(1, 0)
var goal := Vector2i(9, 2)
var walls: Dictionary = {}
var trail: Array[Vector2i] = []
var time_left := TIME_LIMIT
var _step_accum := 0.0
var _status_msg := "Steer the signal pulse to the gold Platform Node!"
var _flash_red := 0.0
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	load_map(map_index)


func load_map(idx: int) -> void:
	map_index = posmod(idx, MAPS.size())
	walls.clear()
	trail.clear()
	var rows: Array = MAPS[map_index]
	for y in ROWS:
		var line: String = rows[y]
		for x in COLS:
			var ch := line[x]
			var cell := Vector2i(x, y)
			if ch == "#":
				walls[cell] = true
			elif ch == "S":
				pulse = cell
			elif ch == "G":
				goal = cell
	dir = Vector2i(1, 0)
	queued_dir = Vector2i(1, 0)
	trail = [pulse]
	time_left = TIME_LIMIT
	_step_accum = 0.0
	_done = false
	queue_redraw()


func restart_circuit(reason: String) -> void:
	_flash_red = 0.35
	_status_msg = "%s — Circuit reset! Try again." % reason
	Sfx.play("menu_cancel")
	load_map(map_index)


func steer(new_dir: Vector2i) -> void:
	if new_dir == Vector2i.ZERO:
		return
	# Prevent instant 180-degree reversal into self-path.
	if new_dir == -dir:
		return
	queued_dir = new_dir


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("move_up") or (event is InputEventKey and event.pressed and event.keycode in [KEY_W, KEY_UP]):
		steer(Vector2i(0, -1))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down") or (event is InputEventKey and event.pressed and event.keycode in [KEY_S, KEY_DOWN]):
		steer(Vector2i(0, 1))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_left") or (event is InputEventKey and event.pressed and event.keycode in [KEY_A, KEY_LEFT]):
		steer(Vector2i(-1, 0))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right") or (event is InputEventKey and event.pressed and event.keycode in [KEY_D, KEY_RIGHT]):
		steer(Vector2i(1, 0))
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _done:
		return
	_flash_red = maxf(_flash_red - delta, 0.0)
	time_left -= delta
	if time_left <= 0.0:
		restart_circuit("Signal timed out")
		return
	_step_accum += delta
	while _step_accum >= STEP_SECONDS and not _done:
		_step_accum -= STEP_SECONDS
		step_pulse()
	queue_redraw()


## Advances the signal pulse by one grid cell. Returns "goal", "reset", or "ok".
func step_pulse() -> String:
	dir = queued_dir
	var next := pulse + dir
	if next.x < 0 or next.x >= COLS or next.y < 0 or next.y >= ROWS or walls.has(next):
		restart_circuit("Signal grounded")
		return "reset"
	pulse = next
	trail.append(pulse)
	if trail.size() > 4:
		trail.remove_at(0)
	if pulse == goal:
		_done = true
		_status_msg = "PLATFORM LOCKED — LIFT DEPLOYING!"
		Sfx.play("menu_confirm")
		queue_redraw()
		solved.emit()
		return "goal"
	return "ok"


func _draw() -> void:
	var vp := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.04, 0.05, 0.78))
	var board_w := COLS * CELL_PX
	var board_h := ROWS * CELL_PX
	var panel_w := board_w + 64.0
	var panel_h := board_h + 136.0
	var origin := (vp - Vector2(panel_w, panel_h)) * 0.5
	var border_col := Color(0.92, 0.30, 0.25) if _flash_red > 0.0 else Color(0.28, 0.86, 0.74)
	draw_rect(Rect2(origin, Vector2(panel_w, panel_h)), Color(0.06, 0.10, 0.12, 0.96))
	draw_rect(Rect2(origin, Vector2(panel_w, panel_h)), border_col, false, 3.0)

	var font := ThemeDB.fallback_font
	draw_string(font, origin + Vector2(24.0, 32.0), "ARCHITECT LIFT CONSOLE — ROUTE PLATFORM SIGNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.72, 0.95, 0.90))
	# Timer bar
	var bar_rect := Rect2(origin + Vector2(24.0, 44.0), Vector2(panel_w - 48.0, 12.0))
	draw_rect(bar_rect, Color(0.14, 0.18, 0.20))
	var ratio := clampf(time_left / TIME_LIMIT, 0.0, 1.0)
	var bar_col := Color(0.28, 0.86, 0.74) if ratio > 0.3 else Color(0.95, 0.42, 0.26)
	draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * ratio, bar_rect.size.y)), bar_col)

	var grid_o := origin + Vector2(32.0, 70.0)
	for y in ROWS:
		for x in COLS:
			var cell := Vector2i(x, y)
			var r := Rect2(grid_o + Vector2(x * CELL_PX, y * CELL_PX), Vector2(CELL_PX - 2.0, CELL_PX - 2.0))
			if walls.has(cell):
				draw_rect(r, Color(0.24, 0.27, 0.30))
				draw_rect(r.grow(-5.0), Color(0.36, 0.30, 0.24))
			else:
				draw_rect(r, Color(0.09, 0.14, 0.16))
				draw_rect(r, Color(0.15, 0.24, 0.26), false, 1.0)
			if cell == goal:
				draw_rect(r.grow(-4.0), Color(0.92, 0.74, 0.26))
				draw_rect(r.grow(-11.0), Color(1.0, 0.94, 0.65))

	# Faint signal fade trail (purely visual — never blocks movement)
	for i in trail.size():
		var tc := trail[i]
		var alpha := 0.22 + 0.18 * float(i)
		var tr := Rect2(grid_o + Vector2(tc.x * CELL_PX + 8.0, tc.y * CELL_PX + 8.0), Vector2(CELL_PX - 18.0, CELL_PX - 18.0))
		draw_rect(tr, Color(0.28, 0.90, 0.84, alpha))

	# Active signal pulse head
	var pr := Rect2(grid_o + Vector2(pulse.x * CELL_PX + 4.0, pulse.y * CELL_PX + 4.0), Vector2(CELL_PX - 10.0, CELL_PX - 10.0))
	draw_rect(pr, Color(0.45, 1.0, 0.95))
	draw_string(font, origin + Vector2(24.0, panel_h - 24.0), "%s   [WASD / Arrows: Steer]" % _status_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.84, 0.90, 0.88))
