class_name FieldMinimap
extends Control
## Surveyor's Slate (Mini-Map key item): given by Scholar Lin in Hallingbough
## after the Frontier Crawler arrives. Automatically scans each room's geometry,
## doors, save terminals, and enemies; reveals fog-of-war as Wyr explores; and
## downloads full dungeon layouts (unexplored areas in a dimmer tone) when
## using a Save Terminal.
##
## Press M to cycle: Corner Mini-Map -> Expanded Overlay -> Hidden.
## Orientation (North / Camera) and corner position (Top Right / Bottom Right /
## Bottom Left) are configurable in Options -> Display.

const FLAG := "mini_map"
const CELL := 2.0
const REVEAL_RADIUS := 7.5
const ENEMY_RADIUS := 12.0
const CORNER_SIZE := Vector2(196.0, 196.0)
const MARGIN := 22.0

enum Mode { CORNER, EXPANDED, HIDDEN }

var field: FieldScene = null
var mode: int = Mode.CORNER

var _room: FieldRoom = null
var _room_path := ""
var _bounds := Rect2(-10.0, -10.0, 20.0, 20.0)
var _cols := 1
var _rows := 1
## Cell kind: 0 = void/outside, 1 = walkable floor, 2 = wall/obstacle, 3 = elevated platform
var _cells := PackedByteArray()
var _doors: Array[Vector3] = []
var _terminals: Array[Vector3] = []
var _last_reveal_pos := Vector3(9999.0, 0.0, 9999.0)
var _rescan_left := 0.0
var _redraw_acc := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(true)


func cycle_mode() -> void:
	if not FieldState.flag(FLAG):
		return
	mode = (mode + 1) % 3
	Sfx.play("menu_move", -8.0)
	queue_redraw()


func set_room(r: FieldRoom, path: String) -> void:
	_room = r
	_room_path = path
	_last_reveal_pos = Vector3(9999.0, 0.0, 9999.0)
	_scan_room()
	_rescan_left = 0.20  # pick up any decor nodes added deferred
	queue_redraw()


func _process(delta: float) -> void:
	if _rescan_left > 0.0:
		_rescan_left -= delta
		if _rescan_left <= 0.0:
			_scan_room()
			queue_redraw()
	if not _should_draw():
		if visible:
			visible = false
		return
	if not visible:
		visible = true
	if field != null and field.leader != null and _room_path != "":
		var pos := field.leader.global_position
		if Vector2(pos.x - _last_reveal_pos.x, pos.z - _last_reveal_pos.z).length() >= 0.65:
			_last_reveal_pos = pos
			_reveal_around(pos)
			queue_redraw()
	_redraw_acc += delta
	if _redraw_acc >= 0.06:
		_redraw_acc = 0.0
		queue_redraw()


func _should_draw() -> bool:
	if field == null or _room == null or not is_instance_valid(_room) or field.leader == null:
		return false
	if not FieldState.flag(FLAG):
		return false
	if mode == Mode.HIDDEN:
		return false
	if field.in_scene or field.changing:
		return false
	if field.field_menu != null and field.field_menu.visible:
		return false
	if field.pause_menu != null and field.pause_menu.visible:
		return false
	if get_tree().paused:
		return false
	return true


func _cell_key(gx: int, gz: int) -> String:
	return "%d,%d" % [gx, gz]


func _reveal_around(world_pos: Vector3) -> void:
	if _room_path == "" or _cols <= 0 or _rows <= 0 or FieldState.is_map_pre_charted(_room_path):
		return
	var r_cells := int(ceil(REVEAL_RADIUS / CELL))
	var cx := int(floor((world_pos.x - _bounds.position.x) / CELL))
	var cz := int(floor((world_pos.z - _bounds.position.y) / CELL))
	var r_sq := REVEAL_RADIUS * REVEAL_RADIUS
	for gz in range(maxi(0, cz - r_cells), mini(_rows, cz + r_cells + 1)):
		var wz := _bounds.position.y + (float(gz) + 0.5) * CELL
		for gx in range(maxi(0, cx - r_cells), mini(_cols, cx + r_cells + 1)):
			var wx := _bounds.position.x + (float(gx) + 0.5) * CELL
			var dx := wx - world_pos.x
			var dz := wz - world_pos.z
			if dx * dx + dz * dz <= r_sq:
				FieldState.mark_map_explored(_room_path, _cell_key(gx, gz))


func _scan_room() -> void:
	_doors.clear()
	_terminals.clear()
	if _room == null or not is_instance_valid(_room):
		_cols = 0
		_rows = 0
		_cells = PackedByteArray()
		return
	var min_x := _room.battle_area.position.x
	var max_x := _room.battle_area.end.x
	var min_z := _room.battle_area.position.y
	var max_z := _room.battle_area.end.y
	var floor_rects: Array[Rect2] = []
	var wall_rects: Array[Rect2] = []
	var plat_rects: Array[Rect2] = []
	for shape in _room.find_children("*", "CSGShape3D", true, false):
		var csg := shape as CSGShape3D
		if csg == null or not csg.use_collision or not csg.is_inside_tree():
			continue
		if csg.is_in_group("ramp"):
			continue
		var skip := false
		var p: Node = csg.get_parent()
		while p != null:
			if p is Combatant or p.is_in_group("ramp"):
				skip = true
				break
			p = p.get_parent()
		if skip:
			continue
		var rect := _shape_xz_rect(csg)
		if rect.size.x <= 0.05 or rect.size.y <= 0.05:
			continue
		var top_y := _shape_top_y(csg)
		var bot_y := _shape_bot_y(csg)
		if csg.is_in_group("bounds"):
			continue
		if top_y <= 0.25 and bot_y <= 0.1:
			floor_rects.append(rect)
			min_x = minf(min_x, rect.position.x)
			max_x = maxf(max_x, rect.end.x)
			min_z = minf(min_z, rect.position.y)
			max_z = maxf(max_z, rect.end.y)
		elif not csg.is_in_group("wall") and rect.size.x >= 2.6 and rect.size.y >= 2.6 and top_y >= 0.45 and top_y <= 4.0:
			plat_rects.append(rect)
			min_x = minf(min_x, rect.position.x)
			max_x = maxf(max_x, rect.end.x)
			min_z = minf(min_z, rect.position.y)
			max_z = maxf(max_z, rect.end.y)
		elif top_y >= 0.6 and bot_y < 2.2:
			wall_rects.append(rect)
	var doors_node := _room.get_node_or_null("Doors")
	if doors_node != null:
		for child in doors_node.get_children():
			if child is Node3D:
				var dp := (child as Node3D).global_position
				_doors.append(dp)
				min_x = minf(min_x, dp.x - 1.5)
				max_x = maxf(max_x, dp.x + 1.5)
				min_z = minf(min_z, dp.z - 1.5)
				max_z = maxf(max_z, dp.z + 1.5)
	for n in get_tree().get_nodes_in_group("talkable"):
		var nd := n as Node3D
		if nd != null and nd.is_inside_tree() and InnRestScene.is_save_station(nd):
			if _room.is_ancestor_of(nd):
				_terminals.append(nd.global_position)
	_bounds = Rect2(min_x - 2.0, min_z - 2.0, (max_x - min_x) + 4.0, (max_z - min_z) + 4.0)
	_cols = clampi(int(ceil(_bounds.size.x / CELL)), 1, 120)
	_rows = clampi(int(ceil(_bounds.size.y / CELL)), 1, 120)
	_cells = PackedByteArray()
	_cells.resize(_cols * _rows)
	_cells.fill(0)
	if floor_rects.is_empty():
		floor_rects.append(_room.battle_area)
	for fr in floor_rects:
		_fill_rect(fr, 1)
	for wr in wall_rects:
		_fill_rect(wr, 2)
	for pr in plat_rects:
		_fill_rect(pr, 3)


func _fill_rect(rect: Rect2, kind: int) -> void:
	var x0 := clampi(int(floor((rect.position.x - _bounds.position.x) / CELL)), 0, _cols - 1)
	var x1 := clampi(int(floor((rect.end.x - _bounds.position.x) / CELL)), 0, _cols - 1)
	var z0 := clampi(int(floor((rect.position.y - _bounds.position.y) / CELL)), 0, _rows - 1)
	var z1 := clampi(int(floor((rect.end.y - _bounds.position.y) / CELL)), 0, _rows - 1)
	for gz in range(z0, z1 + 1):
		var row_off := gz * _cols
		for gx in range(x0, x1 + 1):
			_cells[row_off + gx] = kind


func _shape_xz_rect(csg: CSGShape3D) -> Rect2:
	var xf := csg.global_transform
	if csg is CSGBox3D:
		var h := (csg as CSGBox3D).size * 0.5
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var wp := xf * Vector3(sx * h.x, 0.0, sz * h.z)
				mn.x = minf(mn.x, wp.x)
				mn.y = minf(mn.y, wp.z)
				mx.x = maxf(mx.x, wp.x)
				mx.y = maxf(mx.y, wp.z)
		return Rect2(mn, mx - mn)
	if csg is CSGCylinder3D:
		var r := (csg as CSGCylinder3D).radius
		var p := xf.origin
		return Rect2(p.x - r, p.z - r, r * 2.0, r * 2.0)
	if csg is CSGPolygon3D:
		var poly := (csg as CSGPolygon3D).polygon
		if poly.is_empty():
			return Rect2()
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for pt in poly:
			var wp := xf * Vector3(pt.x, pt.y, 0.0)
			mn.x = minf(mn.x, wp.x)
			mn.y = minf(mn.y, wp.z)
			mx.x = maxf(mx.x, wp.x)
			mx.y = maxf(mx.y, wp.z)
		return Rect2(mn, mx - mn)
	return Rect2()


func _shape_top_y(csg: CSGShape3D) -> float:
	if csg is CSGBox3D:
		return csg.global_position.y + (csg as CSGBox3D).size.y * 0.5
	if csg is CSGCylinder3D:
		return csg.global_position.y + (csg as CSGCylinder3D).height * 0.5
	return csg.global_position.y + 0.1


func _shape_bot_y(csg: CSGShape3D) -> float:
	if csg is CSGBox3D:
		return csg.global_position.y - (csg as CSGBox3D).size.y * 0.5
	if csg is CSGCylinder3D:
		return csg.global_position.y - (csg as CSGCylinder3D).height * 0.5
	return csg.global_position.y - 0.5


func _panel_rect(vp: Vector2) -> Rect2:
	if mode == Mode.EXPANDED:
		var side := clampf(minf(vp.x * 0.52, vp.y * 0.62), 320.0, 560.0)
		return Rect2((vp - Vector2(side, side)) * 0.5, Vector2(side, side))
	var sz := CORNER_SIZE
	match Settings.map_corner():
		"bottom_right":
			return Rect2(vp.x - sz.x - MARGIN, vp.y - sz.y - 96.0, sz.x, sz.y)
		"bottom_left":
			return Rect2(MARGIN, vp.y - sz.y - 44.0, sz.x, sz.y)
	return Rect2(vp.x - sz.x - MARGIN, MARGIN, sz.x, sz.y)


func _world_to_map(world_xz: Vector2, center_xz: Vector2, map_center: Vector2, px_per_m: float, rot: float) -> Vector2:
	var dx := world_xz.x - center_xz.x
	var dy := world_xz.y - center_xz.y
	if absf(rot) > 0.0001:
		var c := cos(rot)
		var s := sin(rot)
		var rx := dx * c - dy * s
		var ry := dx * s + dy * c
		dx = rx
		dy = ry
	return map_center + Vector2(dx * px_per_m, dy * px_per_m)


func _draw() -> void:
	if not _should_draw() or _cols <= 0 or _rows <= 0:
		return
	var vp := get_viewport_rect().size
	var rect := _panel_rect(vp)
	var expanded := mode == Mode.EXPANDED
	var bg_alpha := 0.72 if expanded else 0.84
	draw_rect(rect, Color(0.06, 0.07, 0.09, bg_alpha), true)
	draw_rect(rect, Color(0.68, 0.64, 0.54, 0.85), false, 2.0)

	var inner := rect.grow(-6.0)
	var map_center := inner.get_center()
	var leader_pos := field.leader.global_position
	var leader_xz := Vector2(leader_pos.x, leader_pos.z)
	var rot := deg_to_rad(field.camera.yaw) if Settings.map_orient() == "camera" and field.camera != null else 0.0

	var center_xz: Vector2
	var px_per_m: float
	if expanded:
		center_xz = _bounds.get_center()
		var max_span := maxf(_bounds.size.x, _bounds.size.y)
		px_per_m = (minf(inner.size.x, inner.size.y) * 0.88) / maxf(max_span, 10.0)
	else:
		center_xz = leader_xz
		px_per_m = 4.4

	var pre_charted := FieldState.is_map_pre_charted(_room_path)
	var revealed := pre_charted or FieldState.is_map_revealed(_room_path)
	var explored: Dictionary = FieldState.map_explored.get(_room_path, {})
	var cell_px := maxf(CELL * px_per_m, 2.0)

	for gz in _rows:
		var wz := _bounds.position.y + (float(gz) + 0.5) * CELL
		var row_off := gz * _cols
		for gx in _cols:
			var kind := _cells[row_off + gx]
			if kind == 0:
				continue
			var key := _cell_key(gx, gz)
			var is_exp := pre_charted or explored.has(key)
			if not is_exp and not revealed:
				continue
			var wx := _bounds.position.x + (float(gx) + 0.5) * CELL
			var pt := _world_to_map(Vector2(wx, wz), center_xz, map_center, px_per_m, rot)
			if not inner.has_point(pt):
				continue
			var col: Color
			if is_exp:
				match kind:
					1: col = Color(0.36, 0.40, 0.44, 0.90)
					2: col = Color(0.76, 0.74, 0.68, 0.92)
					_: col = Color(0.48, 0.52, 0.56, 0.92)
			else:
				match kind:
					1: col = Color(0.16, 0.21, 0.28, 0.78)
					2: col = Color(0.36, 0.46, 0.58, 0.82)
					_: col = Color(0.22, 0.28, 0.36, 0.82)
			draw_rect(Rect2(pt - Vector2(cell_px, cell_px) * 0.5, Vector2(cell_px + 0.6, cell_px + 0.6)), col, true)

	for dp in _doors:
		var dgx := clampi(int(floor((dp.x - _bounds.position.x) / CELL)), 0, _cols - 1)
		var dgz := clampi(int(floor((dp.z - _bounds.position.y) / CELL)), 0, _rows - 1)
		if not revealed and not explored.has(_cell_key(dgx, dgz)):
			continue
		var pt := _world_to_map(Vector2(dp.x, dp.z), center_xz, map_center, px_per_m, rot)
		if inner.has_point(pt):
			draw_rect(Rect2(pt - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.95, 0.82, 0.36, 0.95), true)

	for tp in _terminals:
		var tgx := clampi(int(floor((tp.x - _bounds.position.x) / CELL)), 0, _cols - 1)
		var tgz := clampi(int(floor((tp.z - _bounds.position.y) / CELL)), 0, _rows - 1)
		if not revealed and not explored.has(_cell_key(tgx, tgz)):
			continue
		var pt := _world_to_map(Vector2(tp.x, tp.z), center_xz, map_center, px_per_m, rot)
		if inner.has_point(pt):
			draw_rect(Rect2(pt - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), Color(0.28, 0.90, 0.76, 0.96), true)

	for e in field.enemies:
		if not is_instance_valid(e) or e.gone or e.off:
			continue
		var ep := e.global_position
		var egx := clampi(int(floor((ep.x - _bounds.position.x) / CELL)), 0, _cols - 1)
		var egz := clampi(int(floor((ep.z - _bounds.position.y) / CELL)), 0, _rows - 1)
		var near := Vector2(ep.x - leader_pos.x, ep.z - leader_pos.z).length() <= ENEMY_RADIUS
		if not revealed and not explored.has(_cell_key(egx, egz)) and not near:
			continue
		var pt := _world_to_map(Vector2(ep.x, ep.z), center_xz, map_center, px_per_m, rot)
		if inner.has_point(pt):
			draw_circle(pt, 3.6 if expanded else 3.0, Color(0.95, 0.26, 0.22, 0.96))

	var wp := _world_to_map(leader_xz, center_xz, map_center, px_per_m, rot)
	if inner.has_point(wp):
		var fwd3 := field.leader.flat_forward()
		var fdir := Vector2(fwd3.x, fwd3.z)
		if absf(rot) > 0.0001:
			var c := cos(rot)
			var s := sin(rot)
			fdir = Vector2(fdir.x * c - fdir.y * s, fdir.x * s + fdir.y * c)
		fdir = fdir.normalized() if fdir.length_squared() > 0.0001 else Vector2(0.0, -1.0)
		var side := Vector2(-fdir.y, fdir.x)
		var sz_a := 7.0 if expanded else 6.0
		var tri := PackedVector2Array([
			wp + fdir * sz_a,
			wp - fdir * (sz_a * 0.65) + side * (sz_a * 0.65),
			wp - fdir * (sz_a * 0.25),
			wp - fdir * (sz_a * 0.65) - side * (sz_a * 0.65),
		])
		draw_colored_polygon(tri, Color(0.98, 0.94, 0.66, 1.0))

	var font := ThemeDB.fallback_font
	var n_dir := Vector2(0.0, -1.0)
	if absf(rot) > 0.0001:
		var c := cos(rot)
		var s := sin(rot)
		n_dir = Vector2(n_dir.x * c - n_dir.y * s, n_dir.x * s + n_dir.y * c)
	var n_pos := map_center + n_dir * (minf(inner.size.x, inner.size.y) * 0.5 - 10.0)
	draw_string(font, n_pos + Vector2(-4.0, 5.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.85, 0.55, 0.95))

	var label := _room.room_name if _room.room_name != "" else "Map"
	if _room.sub_name != "":
		label = "%s — %s" % [label, _room.sub_name]
	var hint := "%s  [M]" % label
	var fsize := 13 if expanded else 12
	var str_w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	var tx := clampf(rect.position.x + (rect.size.x - str_w) * 0.5, 10.0, vp.x - str_w - 10.0)
	var ty := rect.end.y + 16.0
	draw_string(font, Vector2(tx + 1.0, ty + 1.0), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.04, 0.04, 0.06, 0.9))
	draw_string(font, Vector2(tx, ty), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0.92, 0.88, 0.78, 0.95))
