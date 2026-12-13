class_name SkillPathsWindow
extends Control
## Field menu > Skills: Wyr's Skill Paths (Thiago, 5 Dec). Wyr's emblem on
## the left, the three paths fanning out from it (Edge, Bulwark, Oath),
## each a line of small diamonds; a fork splits into two (one side only).
## Taken nodes glow in their path's colour, the ones that can be taken next
## pulse, the rest stay dim. On the right: the picked node, what it does,
## its cost and what it needs. Confirm takes a node, {swap} refunds it and
## the ones after it on its path (free: respec any time).
##
## Opening: the very first time, the paths draw out from the emblem and the
## taken nodes light up one after another (any key skips it); after that, a
## quicker version. Albert and Merlowe are greyed out: they have no paths.

signal closed

const GOLD := Color(0.95, 0.78, 0.35)
const DIM := Color(0.36, 0.38, 0.46)
const SOFT := Color(0.78, 0.8, 0.88)
## Each path's colour, muted.
const COLORS := {
	"damage": Color(0.84, 0.5, 0.44),
	"defense": Color(0.5, 0.66, 0.88),
	"support": Color(0.55, 0.8, 0.58),
}
## Top to bottom.
const ROWS := ["damage", "defense", "support"]
const FIRST_OPEN := 2.6  ## seconds, the very first time
const QUICK_OPEN := 0.55  ## seconds, every time after

var class_id := "knight"
var member_index := 0
var classes: Array = []
var _tab_rects: Array[Rect2] = []
## The party's names for the tabs (members with SkillPaths are selectable).
var names: Array = []
## The cursor: which row (path), which node on it, which side of a fork.
var row := 1
var col := 0
var side := 0
## The opening animation: time so far, and how long it runs.
var _open_t := 0.0
var _open_len := QUICK_OPEN
var _t := 0.0
var message := ""
var message_bad := false
var _flash := 0.0


func _ready() -> void:
	MenuRepeat.ensure(self)  # (hold a direction: the cursor keeps going)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _active_skills() -> Array:
	return FieldState.skills_of(member_index, class_id)


func _set_active_skills(val: Array) -> void:
	FieldState.set_skills_of(member_index, val)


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
	var default_path := "defense" if class_id == "knight" else "damage"
	row = maxi(ROWS.find(default_path), 0)
	col = 0
	side = 0
	message = ""
	var taken := _active_skills()
	var nodes := _nodes(ROWS[row])
	for k in nodes.size():
		if SkillPaths.is_taken(nodes[k], taken):
			col = k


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
	_open_t = 0.0
	_open_len = QUICK_OPEN if FieldState.skills_seen else FIRST_OPEN
	FieldState.skills_seen = true
	_select_member_tab(0)
	visible = true
	if _open_len > 1.0:
		Sfx.play("menu_confirm", -6.0)


func close() -> void:
	visible = false
	closed.emit()


## How far the opening has got (0 to 1).
func opening() -> float:
	return clampf(_open_t / _open_len, 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_open_t += delta
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


# --- What's where -------------------------------------------------------------

func _nodes(path: String) -> Array:
	return SkillPaths.path_nodes(class_id, path)


func selected() -> Dictionary:
	var nodes := _nodes(ROWS[row])
	return nodes[clampi(col, 0, nodes.size() - 1)]


## The fork side under the cursor ("" for a plain node).
func selected_side() -> String:
	var n := selected()
	return String(n["options"][side]["id"]) if n.has("options") else ""


func points_left() -> int:
	return FieldState.skill_points_left(member_index, class_id)


func _panel() -> Rect2:
	return Rect2(40, 36, size.x - 80, size.y - 72)


func _detail_rect() -> Rect2:
	var p := _panel()
	return Rect2(p.end.x - 420, p.position.y + 110, 400, p.size.y - 150)


func _tree_rect() -> Rect2:
	var p := _panel()
	var d := _detail_rect()
	return Rect2(p.position.x + 20, p.position.y + 110, d.position.x - p.position.x - 40, p.size.y - 150)


func emblem_pos() -> Vector2:
	var r := _tree_rect()
	return Vector2(r.position.x + 70, r.get_center().y)


func _row_y(i: int) -> float:
	var r := _tree_rect()
	return r.get_center().y + (i - 1) * minf(r.size.y / 3.2, 190.0)


## Where a node sits (a fork's side: above or below the line).
func node_pos(i: int, k: int, fork_side := -1) -> Vector2:
	var r := _tree_rect()
	var n := _nodes(ROWS[i]).size()
	var x0 := emblem_pos().x + 170.0
	var step := (r.end.x - 30.0 - x0) / maxf(n - 1, 1)
	var p := Vector2(x0 + k * step, _row_y(i))
	if fork_side >= 0:
		p.y += -24.0 if fork_side == 0 else 24.0
	return p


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
	var left: bool = event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")
	var right: bool = event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")
	var ok: bool = event.is_action_pressed("confirm") or event.is_action_pressed("ui_accept")
	var back: bool = event.is_action_pressed("menu") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_cancel")
	var refund_key: bool = event.is_action_pressed("swap_character")
	var tab_prev: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q
	var tab_next: bool = (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E) or event.is_action_pressed("switch_tool")
	if not (up or down or left or right or ok or back or refund_key or tab_prev or tab_next):
		return
	get_viewport().set_input_as_handled()
	if opening() < 1.0 and not back:
		_open_t = _open_len  # any key: skip the opening
		return
	message = ""
	if back:
		Sfx.play("menu_back")
		close()
	elif left or right:
		var n := _nodes(ROWS[row]).size()
		col = clampi(col + (1 if right else -1), 0, n - 1)
		if not selected().has("options"):
			side = 0
		Sfx.play("menu_move")
	elif up or down:
		var n2 := selected()
		if n2.has("options") and side == 0 and down:
			side = 1
		elif n2.has("options") and side == 1 and up:
			side = 0
		else:
			var to := clampi(row + (1 if down else -1), 0, ROWS.size() - 1)
			if to != row:
				row = to
				col = clampi(col, 0, _nodes(ROWS[row]).size() - 1)
				side = 0 if down else 1
				if not selected().has("options"):
					side = 0
		Sfx.play("menu_move")
	elif ok:
		take_selected()
	elif refund_key:
		refund_selected()
	elif tab_prev:
		_cycle_member_tab(-1)
	elif tab_next:
		_cycle_member_tab(1)


## Takes the node (or fork side) under the cursor. Returns true if done.
func take_selected() -> bool:
	var n := selected()
	var taken := _active_skills()
	var why := SkillPaths.blocked(class_id, n["id"], selected_side(), taken, points_left())
	if why != "":
		_refuse(why)
		return false
	_set_active_skills(SkillPaths.take(class_id, n["id"], selected_side(), taken))
	_say("%s taken" % _name_now(), false)
	Sfx.play("menu_confirm")
	return true


## Refunds the node under the cursor and the ones after it on its path.
func refund_selected() -> bool:
	var n := selected()
	if n.get("start", false):
		_refuse("Starting step can't be refunded")
		return false
	var taken := _active_skills()
	if not SkillPaths.is_taken(n, taken):
		_refuse("Not taken")
		return false
	var before := SkillPaths.spent(class_id, taken)
	_set_active_skills(SkillPaths.refund(class_id, n["id"], taken))
	FieldState.fit_accessories(member_index)  # (an Accessory Slot refunded: what was in it comes off)
	var back_pts := before - SkillPaths.spent(class_id, _active_skills())
	_say("Refunded: %d point%s back" % [back_pts, "" if back_pts == 1 else "s"], false)
	Sfx.play("menu_back")
	return true


func _name_now() -> String:
	var n := selected()
	return String(n["options"][side]["name"]) if n.has("options") else String(n["name"])


func _refuse(text: String) -> void:
	_say(text, true)
	_flash = 0.5
	Sfx.play("menu_error")


func _say(text: String, bad: bool) -> void:
	message = text
	message_bad = bad


# --- Drawing ------------------------------------------------------------------

func _draw() -> void:
	if not visible:
		return
	var font := ThemeDB.fallback_font
	var o := opening()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.82 * minf(o * 4.0, 1.0)))
	var p := _panel()
	HudStyle.draw_panel(self, p, 0.97)
	HudStyle.draw_header(self, p.position + Vector2(20, 42), "SKILL PATHS", 32, GOLD)
	# Tabs: Wyr and any party member with Skill Paths (like Estar) are selectable.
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
		_text(font, names[i], tab.position + Vector2(12, 21), 18, Color.WHITE if selected_tab else (SOFT if enabled else Color(0.38, 0.39, 0.45)))
		x += w + 6.0
	var ui_a := clampf((o - 0.75) / 0.25, 0.0, 1.0)  # text fades in at the end
	_text_right(font, "Skill Points  %d" % points_left(), Vector2(p.end.x - 24, p.position.y + 44), 22, Color(GOLD, ui_a))
	var st_now := FieldState.stats_of(member_index, class_id)
	var ap_now := int(st_now.get("ap", FieldState.ap_per_turn(0, _wyr())))
	_text_right(font, "AP per turn  %d" % ap_now, Vector2(p.end.x - 24, p.position.y + 76), 17, Color(SOFT, ui_a))
	_draw_paths(font, o)
	_draw_detail(font, ui_a)
	var tab_hint := "Q / E: character     " if _enabled_tab_count() > 1 else ""
	var hint := Keybinds.fill(tab_hint + "{up} / {down} / {left} / {right}: move     {confirm}: take     {swap}: refund     Esc / {cancel}: back")
	if o < 1.0:
		hint = Keybinds.fill("{confirm}: skip")
	_text(font, hint, Vector2(p.position.x + 20, p.end.y - 12), 15, Color(0.6, 0.6, 0.65))


var _wyr_base: Combatant = null

## A plain Wyr for the scene's numbers (AP per turn falls back on it).
func _wyr() -> Combatant:
	if _wyr_base == null and not FieldState.party.is_empty():
		_wyr_base = (load(FieldState.party[0]) as PackedScene).instantiate() as Combatant
	return _wyr_base


func _exit_tree() -> void:
	if _wyr_base:
		_wyr_base.free()


## The emblem, the fan of lines out to each path, and the nodes. o: the
## opening's progress (lines grow out, nodes appear as the line reaches
## them, the taken ones flash as they light).
func _draw_paths(font: Font, o: float) -> void:
	var e := emblem_pos()
	var grow := clampf(o / 0.85, 0.0, 1.0)
	# The emblem: a shield, scaling in first.
	var es := clampf(o / 0.15, 0.0, 1.0)
	_draw_emblem(e, 34.0 * _ease(es), es)
	for i in ROWS.size():
		var path: String = ROWS[i]
		var col_c: Color = COLORS[path]
		var nodes := _nodes(path)
		var n := nodes.size()
		# The fan: a curve from the emblem to the path's first node.
		var start := node_pos(i, 0)
		var fan_share := 1.0 / (n + 1)
		var fan_t := clampf(grow / fan_share, 0.0, 1.0)
		var curve := PackedVector2Array()
		for s in 13:
			var u := float(s) / 12.0 * fan_t
			var a := e + Vector2(36, 0)
			var c1 := Vector2(e.x + 110, e.y)
			var c2 := Vector2(start.x - 90, start.y)
			curve.append(_bezier(a, c1, c2, start, u))
		if curve.size() > 1:
			draw_polyline(curve, Color(col_c, 0.55), 3.0, true)
		# The path's name by its first stretch.
		if fan_t >= 1.0:
			var label := "%s  ·  %s" % [SkillPaths.path_name(class_id, path).to_upper(), SkillPaths.PATH_KINDS[path]]
			_text(font, label, Vector2(start.x - 4, start.y - 40), 15, Color(col_c.lightened(0.15), clampf((grow - fan_share) * 6.0, 0.0, 1.0)))
		# Lines between nodes, then the nodes.
		for k in n:
			var shown := clampf((grow - fan_share * (k + 1)) / fan_share, 0.0, 1.0)
			if shown <= 0.0:
				continue
			var taken_list := _active_skills()
			var nd: Dictionary = nodes[k]
			var taken := SkillPaths.is_taken(nd, taken_list)
			if k > 0:
				var link_color := Color(col_c, 0.75) if taken else Color(DIM, 0.6)
				for a_pt in _points(i, k - 1):
					for b_pt in _points(i, k):
						draw_line(a_pt, a_pt.lerp(b_pt, shown), link_color, 2.5 if taken else 1.5, true)
			if shown < 1.0:
				continue
			if nd.has("options"):
				for s2 in 2:
					var sid := String(nd["options"][s2]["id"])
					_draw_node(node_pos(i, k, s2), nd, taken_list.has(sid), i, k, s2, col_c, o)
			else:
				_draw_node(node_pos(i, k), nd, taken, i, k, -1, col_c, o)


## A node's points (a fork: both sides).
func _points(i: int, k: int) -> Array:
	var nd: Dictionary = _nodes(ROWS[i])[k]
	if nd.has("options"):
		return [node_pos(i, k, 0), node_pos(i, k, 1)]
	return [node_pos(i, k)]


func _draw_node(at: Vector2, nd: Dictionary, taken: bool, i: int, k: int, fork_side: int, col_c: Color, o: float) -> void:
	var cost := int(nd["cost"])
	var r := 9.0 + (cost - 1) * 3.5
	var sid := String(nd["options"][fork_side]["id"]) if fork_side >= 0 else ""
	var can := SkillPaths.blocked(class_id, nd["id"], sid, _active_skills(), points_left()) == "" and not taken
	var pts := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	if taken:
		# Lit: a soft glow, then the filled diamond. In the opening each one
		# flashes as it lights.
		var light_at := (float(k + 1) / (_nodes(ROWS[i]).size() + 1)) * 0.85
		var flash := clampf(1.0 - (o - light_at) / 0.12, 0.0, 1.0) if o < 1.0 else 0.0
		draw_circle(at, r * 1.9, Color(col_c, 0.16 + 0.4 * flash))
		draw_colored_polygon(pts, col_c.lightened(0.1 + 0.5 * flash))
		draw_polyline(pts + PackedVector2Array([pts[0]]), col_c.lightened(0.45), 1.5, true)
	elif can:
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		draw_colored_polygon(pts, Color(col_c, 0.18 + 0.15 * pulse))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col_c.lightened(0.2), 0.6 + 0.4 * pulse), 2.0, true)
	else:
		draw_colored_polygon(pts, Color(0.1, 0.11, 0.16, 0.9))
		draw_polyline(pts + PackedVector2Array([pts[0]]), DIM, 1.5, true)
	# A new Ability: a dot inside; a capstone: a second ring.
	if nd.has("ability"):
		draw_circle(at, 3.0, Color.WHITE if taken else Color(SOFT, 0.6))
	if cost >= 3:
		draw_arc(at, r + 6.0, 0, TAU, 24, Color(col_c, 0.7) if taken else Color(DIM, 0.8), 1.5, true)
	# The cursor.
	if i == row and k == col and (fork_side < 0 or fork_side == side):
		var c := Color(GOLD, 0.75 + 0.25 * sin(_t * 6.0))
		draw_arc(at, r + 8.0, 0, TAU, 28, c, 2.5, true)


func _draw_emblem(at: Vector2, s: float, a: float) -> void:
	if s <= 0.5:
		return
	if class_id == "mage":
		# Estar's emblem: an Apprentice's open purple grimoire inside a Pensé astrolabe ring & gold star.
		draw_circle(at, s * 1.55, Color(0.68, 0.38, 0.95, 0.10 * a))
		draw_arc(at, s * 1.05, 0, TAU, 32, Color(0.72, 0.44, 0.98, 0.55 * a), 2.0, true)
		var left_page := PackedVector2Array([
			at + Vector2(-s * 0.78, -s * 0.48), at + Vector2(-s * 0.05, -s * 0.58),
			at + Vector2(-s * 0.05, s * 0.62), at + Vector2(-s * 0.78, s * 0.52)])
		var right_page := PackedVector2Array([
			at + Vector2(s * 0.05, -s * 0.58), at + Vector2(s * 0.78, -s * 0.48),
			at + Vector2(s * 0.78, s * 0.52), at + Vector2(s * 0.05, s * 0.62)])
		draw_colored_polygon(left_page, Color(0.46, 0.24, 0.68, a))
		draw_colored_polygon(right_page, Color(0.56, 0.30, 0.82, a))
		draw_polyline(left_page + PackedVector2Array([left_page[0]]), Color(GOLD, a), 2.0, true)
		draw_polyline(right_page + PackedVector2Array([right_page[0]]), Color(GOLD, a), 2.0, true)
		var sy := at.y - s * 0.28
		var r1 := s * 0.34
		var r2 := s * 0.11
		var star := PackedVector2Array([
			Vector2(at.x, sy - r1), Vector2(at.x + r2, sy - r2),
			Vector2(at.x + r1, sy), Vector2(at.x + r2, sy + r2),
			Vector2(at.x, sy + r1), Vector2(at.x - r2, sy + r2),
			Vector2(at.x - r1, sy), Vector2(at.x - r2, sy - r2)])
		draw_colored_polygon(star, Color(0.96, 0.84, 0.42, a))
		return
	# Wyr's shield: a heater shape with a band across and a small diamond.
	var shape := PackedVector2Array([
		at + Vector2(-s * 0.8, -s * 0.85), at + Vector2(s * 0.8, -s * 0.85),
		at + Vector2(s * 0.8, s * 0.1), at + Vector2(0, s), at + Vector2(-s * 0.8, s * 0.1)])
	draw_circle(at, s * 1.5, Color(GOLD, 0.08 * a))
	draw_colored_polygon(shape, Color(0.27, 0.36, 0.55, a))
	draw_polyline(shape + PackedVector2Array([shape[0]]), Color(GOLD.darkened(0.1), a), 2.5, true)
	draw_rect(Rect2(at + Vector2(-s * 0.08, -s * 0.85), Vector2(s * 0.16, s * 1.7)), Color(GOLD.darkened(0.25), a * 0.9))
	var d := s * 0.22
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -d), at + Vector2(d, 0), at + Vector2(0, d), at + Vector2(-d, 0)]), Color(0.6, 0.8, 1.0, a))


func _draw_detail(font: Font, a: float) -> void:
	if a <= 0.0:
		return
	var d := _detail_rect()
	draw_rect(d, Color(0.04, 0.05, 0.1, 0.7 * a))
	draw_rect(d, Color(0.55, 0.6, 0.72, 0.5 * a), false, 1.0)
	var nd := selected()
	var path := String(nd["path"])
	var col_c: Color = COLORS[path]
	var x := d.position.x + 18
	var w := d.size.x - 36
	var y := d.position.y + 34
	_text(font, "%s  ·  %s" % [SkillPaths.path_name(class_id, path).to_upper(), SkillPaths.PATH_KINDS[path]], Vector2(x, y), 14, Color(col_c.lightened(0.1), a))
	y += 30
	var cost := int(nd["cost"])
	var taken_list := _active_skills()
	var taken := SkillPaths.is_taken(nd, taken_list)
	if nd.has("options"):
		_text(font, "Fork: pick one", Vector2(x, y), 22, Color(Color.WHITE, a))
		_text_right(font, "%d pt" % cost, Vector2(d.end.x - 18, y), 17, Color(GOLD, a))
		y += 32
		for s in 2:
			var opt: Dictionary = nd["options"][s]
			var on := s == side
			var has_it := taken_list.has(opt["id"])
			var name_c := GOLD if on else SOFT
			_text(font, ("> " if on else "  ") + String(opt["name"]) + ("   (taken)" if has_it else ""), Vector2(x, y), 18, Color(name_c, a))
			y += 24
			y += _wrapped(font, opt["desc"], Vector2(x + 16, y), w - 16, 15, Color(Color(0.84, 0.85, 0.9) if on else Color(0.6, 0.62, 0.7), a)) * 21 + 12
	else:
		_text(font, nd["name"], Vector2(x, y), 22, Color(Color.WHITE, a))
		_text_right(font, "%d pt%s" % [cost, "" if cost == 1 else "s"], Vector2(d.end.x - 18, y), 17, Color(GOLD, a))
		y += 32
		if nd.has("ability"):
			_text(font, "NEW ABILITY", Vector2(x, y), 13, Color(col_c.lightened(0.2), a))
			y += 22
		elif cost >= 3:
			_text(font, "CAPSTONE", Vector2(x, y), 13, Color(col_c.lightened(0.2), a))
			y += 22
		y += _wrapped(font, nd["desc"], Vector2(x, y), w, 16, Color(Color(0.86, 0.87, 0.92), a)) * 22 + 12
	# Its state.
	var why := SkillPaths.blocked(class_id, nd["id"], selected_side(), _active_skills(), points_left())
	var state := ""
	var state_c := SOFT
	if nd.get("start", false):
		state = "Starting step (from the start)"
		state_c = col_c.lightened(0.2)
	elif taken and (not nd.has("options") or FieldState.skills.has(selected_side())):
		state = "Taken   ({swap}: refund)"
		state_c = col_c.lightened(0.2)
	elif why == "":
		state = "{confirm}: take" if not taken else "{confirm}: switch to this side (free)"
		state_c = Color(0.6, 0.9, 0.6)
	else:
		state = why
		state_c = Color(0.75, 0.6, 0.55)
	_text(font, Keybinds.fill(state), Vector2(x, y + 6), 16, Color(state_c, a))
	# The last message (taken / refunded / why not), red and flashing for no.
	if message != "":
		var mc := Color(0.95, 0.35, 0.3) if message_bad else Color(0.55, 0.95, 0.6)
		if message_bad and _flash > 0.0 and int(_flash * 12.0) % 2 == 0:
			mc = mc.lightened(0.4)
		_wrapped(font, message, Vector2(x, d.end.y - 40), w, 16, Color(mc, a))


func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	var v := 1.0 - u
	return a * v * v * v + b * 3.0 * v * v * u + c * 3.0 * v * u * u + d * u * u * u


func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _text(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, color.a))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _text_right(font: Font, text: String, pos: Vector2, font_size: int, color: Color) -> void:
	_text(font, text, pos - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, 0), font_size, color)


func _wrapped(font: Font, text: String, pos: Vector2, width: float, font_size: int, color: Color) -> int:
	var lines := 0
	var line := ""
	for word in String(text).split(" "):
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
