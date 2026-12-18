class_name FieldTools
extends Node
## Tools on the field (Thiago, 23 Nov): their own two buttons, so Confirm
## stays for talking and swinging the sword. Use Tool uses the one in hand;
## Switch Tool goes to the next (more tools to come). The ones the party
## has are FieldState.tools (FieldState.tool: which is in hand).
##
## The Bottomless Marble Bag ("marble_bag"): a marble thrown the way Wyr
## faces, in any room. It rolls along the floor, slows, bounces off walls
## and things with a click; one rolling onto a plate (a node in the
## "marble_plate" group, with metas "radius" and "on_marble", a Callable
## that returns true if it took the marble) is taken by it.
##
## Aiming (Thiago: hard to aim): holding Use Tool shows the marble's path as
## a faint dotted line, letting go throws. A throw roughly toward a target
## (a node in "marble_target": a chute's mouth, a groove's funnel) goes
## straight at it. A chute ("marble_chute", metas "radius" and "dir") sets
## a marble going straight along it; a groove ("marble_groove", metas
## "radius" and "on_marble_node", a Callable taking the marble that returns
## true if it took it) carries it off on its own.
##
## A small panel in the corner shows the tool in hand and the two buttons,
## once the party has a tool.

const NAMES := {"marble_bag": "Marble Bag", "winch_hook": "Winch-Hook"}
const WINCH_REACH := 11.5
const WINCH_SNAP_ANGLE := 28.0
const THROW_SPEED := 10.0
const ROLL_SLOWING := 1.0  # m/s lost each second while rolling on a floor
const GRAVITY := 18.0  # m/s^2 downward arc when airborne off a ledge
const FLOOR_BOUNCE := 0.35
const MARBLE_R := 0.06
const MAX_MARBLES := 10
## Snapping to a target: how far off Wyr can face, and how far it can be.
const SNAP_ANGLE := 25.0
const SNAP_REACH := 11.0
## The aim line: how far it looks ahead, and the gap between dots.
const AIM_LENGTH := 24.0
const AIM_GAP := 0.35

var field: FieldScene
## Rolling marbles: [node, velocity, still-for].
var marbles: Array = []
var _panel: Label
var _cooldown := 0.0
## Use Tool held: the aim line shows.
var aiming := false
var _dots: Array = []
var _winch_busy := false
var _cable: MeshInstance3D = null
var _claw: MeshInstance3D = null

## Orbiting 3D Tool Ring around Wyr (hold Switch Tool >= RING_HOLD_DELAY).
const RING_HOLD_DELAY := 0.18
var ring_open := false
var _switch_held := false
var _switch_hold_time := 0.0
var _ring_root: Node3D = null
var _ring_orbit: Node3D = null
var _ring_items: Array[Node3D] = []
var _ring_index := 0
var _ring_angle := 0.0
var _ring_label: Label = null
var _ring_hint: Label = null
var _ring_was_frozen := false
var _ring_stick_cool := 0.0


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_panel = Label.new()
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -300
	_panel.offset_right = -24
	_panel.offset_top = -86
	_panel.offset_bottom = -24
	_panel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_panel.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_panel.add_theme_constant_override("outline_size", 6)
	_panel.add_theme_font_size_override("font_size", 17)
	layer.add_child(_panel)

	_ring_label = Label.new()
	_ring_label.anchor_left = 0.5
	_ring_label.anchor_right = 0.5
	_ring_label.anchor_top = 0.5
	_ring_label.anchor_bottom = 0.5
	_ring_label.offset_left = -220
	_ring_label.offset_right = 220
	_ring_label.offset_top = 56
	_ring_label.offset_bottom = 92
	_ring_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ring_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.36))
	_ring_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_ring_label.add_theme_constant_override("outline_size", 7)
	_ring_label.add_theme_font_size_override("font_size", 22)
	_ring_label.visible = false
	layer.add_child(_ring_label)

	_ring_hint = Label.new()
	_ring_hint.anchor_left = 0.5
	_ring_hint.anchor_right = 0.5
	_ring_hint.anchor_top = 0.5
	_ring_hint.anchor_bottom = 0.5
	_ring_hint.offset_left = -260
	_ring_hint.offset_right = 260
	_ring_hint.offset_top = 88
	_ring_hint.offset_bottom = 116
	_ring_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ring_hint.add_theme_color_override("font_color", Color(0.86, 0.88, 0.90))
	_ring_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_ring_hint.add_theme_constant_override("outline_size", 5)
	_ring_hint.add_theme_font_size_override("font_size", 15)
	_ring_hint.visible = false
	layer.add_child(_ring_hint)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_ring_stick_cool = maxf(_ring_stick_cool - delta, 0.0)
	if _switch_held and not ring_open:
		if field == null or field.in_scene or field.changing or field._solo_walker != null or FieldState.tools.size() < 2:
			_switch_held = false
			_switch_hold_time = 0.0
		else:
			_switch_hold_time += delta
			if _switch_hold_time >= RING_HOLD_DELAY:
				_open_tool_ring()
	if ring_open:
		_tick_tool_ring(delta)
	if aiming and (field == null or field.in_scene or field.changing or _winch_busy or ring_open or not (held() in ["marble_bag", "winch_hook"])):
		aiming = false
	_show_aim()
	var hidden := field == null or field.in_scene or (field.changing and not ring_open) or field._solo_walker != null or FieldState.tools.is_empty()
	_panel.visible = not hidden
	if not hidden:
		var line := Keybinds.fill("{tool}: ") + held_name()
		if FieldState.tools.size() > 1:
			line += Keybinds.fill("   {tool_next}: Switch / Hold Ring")
		_panel.text = line


## The tool in hand ("" for none).
func held() -> String:
	if FieldState.tools.is_empty():
		return ""
	FieldState.tool = clampi(FieldState.tool, 0, FieldState.tools.size() - 1)
	return String(FieldState.tools[FieldState.tool])


func held_name() -> String:
	return String(NAMES.get(held(), held().capitalize()))


## Switch Tool: the next one (or press/release for tap-cycle vs hold-ring).
func switch() -> void:
	if FieldState.tools.size() < 2:
		return
	FieldState.tool = (FieldState.tool + 1) % FieldState.tools.size()
	Sfx.play("menu_move")


func press_switch() -> void:
	if FieldState.tools.size() < 2 or _winch_busy or ring_open:
		return
	aiming = false
	_switch_held = true
	_switch_hold_time = 0.0


func release_switch() -> void:
	if ring_open:
		_close_tool_ring(true)
		_switch_held = false
		_switch_hold_time = 0.0
		return
	if _switch_held:
		_switch_held = false
		_switch_hold_time = 0.0
		switch()


func ring_step(dir: int) -> void:
	if not ring_open or FieldState.tools.is_empty():
		return
	var n := FieldState.tools.size()
	_ring_index = posmod(_ring_index + dir, n)
	Sfx.play("menu_move")
	_update_ring_labels()


func _open_tool_ring() -> void:
	if ring_open or field == null or field.leader == null or FieldState.tools.size() < 2:
		return
	ring_open = true
	aiming = false
	_ring_was_frozen = field.changing
	field._set_frozen(true)
	_ring_index = clampi(FieldState.tool, 0, FieldState.tools.size() - 1)
	var step_ang := TAU / float(FieldState.tools.size())
	_ring_angle = -float(_ring_index) * step_ang
	_build_tool_ring_3d()
	_update_ring_labels()
	Sfx.play("menu_open")


func _close_tool_ring(commit: bool) -> void:
	if not ring_open:
		return
	ring_open = false
	if commit and not FieldState.tools.is_empty():
		FieldState.tool = clampi(_ring_index, 0, FieldState.tools.size() - 1)
		Sfx.play("menu_confirm")
	if _ring_root != null and is_instance_valid(_ring_root):
		_ring_root.queue_free()
	_ring_root = null
	_ring_orbit = null
	_ring_items.clear()
	if _ring_label != null:
		_ring_label.visible = false
	if _ring_hint != null:
		_ring_hint.visible = false
	if field != null and not _ring_was_frozen:
		field._set_frozen(false)


func _update_ring_labels() -> void:
	if _ring_label == null or FieldState.tools.is_empty():
		return
	var tid := String(FieldState.tools[clampi(_ring_index, 0, FieldState.tools.size() - 1)])
	_ring_label.text = String(NAMES.get(tid, tid.capitalize()))
	_ring_label.visible = true
	if _ring_hint != null:
		_ring_hint.text = Keybinds.fill("A / D: Rotate   ·   Release {tool_next}: Equip")
		_ring_hint.visible = true


func _build_tool_ring_3d() -> void:
	if _ring_root != null and is_instance_valid(_ring_root):
		_ring_root.queue_free()
	_ring_items.clear()
	_ring_root = Node3D.new()
	_ring_root.name = "ToolRing3D"
	_ring_root.top_level = true
	add_child(_ring_root)
	_ring_root.global_position = field.leader.global_position + Vector3(0.0, 1.35, 0.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.98, 0.88, 0.56)
	glow.light_energy = 1.15
	glow.omni_range = 4.2
	glow.position = Vector3(0.0, 0.65, 0.0)
	_ring_root.add_child(glow)
	_ring_orbit = Node3D.new()
	_ring_root.add_child(_ring_orbit)
	var n := FieldState.tools.size()
	var rad := 1.05
	for i in n:
		var ang := float(i) * (TAU / float(n))
		var slot := Node3D.new()
		slot.position = Vector3(sin(ang) * rad, 0.0, cos(ang) * rad)
		_ring_orbit.add_child(slot)
		var model := _make_tool_ring_model(String(FieldState.tools[i]))
		slot.add_child(model)
		_ring_items.append(model)


func _make_tool_ring_model(tool_id: String) -> Node3D:
	var m := Node3D.new()
	match tool_id:
		"marble_bag":
			# Tied cloth pouch + glinting glass marbles spilling from the cuff.
			var pouch := Props.ball(m, 0.24, Vector3(0.0, 0.0, 0.0), Color(0.56, 0.38, 0.22), 8)
			pouch.scale = Vector3(1.0, 1.15, 0.92)
			Props.cyl(m, 0.13, 0.16, 0.12, Vector3(0.0, 0.22, 0.0), Color(0.72, 0.54, 0.26), Vector3.ZERO, 8)
			Props.cyl(m, 0.18, 0.12, 0.12, Vector3(0.0, 0.31, 0.0), Color(0.62, 0.44, 0.26), Vector3.ZERO, 8)
			Props.ball(m, 0.08, Vector3(0.18, -0.14, 0.14), Color(0.45, 0.78, 0.96), 6)
			Props.ball(m, 0.07, Vector3(-0.16, -0.16, 0.16), Color(0.32, 0.88, 0.74), 6)
		"winch_hook":
			# Connected brass-and-steel tension spool, side frame struts, barrel collar & 3-pronged claw.
			var steel := Color(0.30, 0.34, 0.38)
			var dark_steel := Color(0.20, 0.23, 0.26)
			var brass := Color(0.88, 0.70, 0.26)
			var bright_brass := Color(0.95, 0.78, 0.32)
			# Central steel core axle running continuously from rear cap to nose hub.
			Props.cyl(m, 0.07, 0.07, 0.44, Vector3(0.0, 0.0, 0.02), dark_steel, Vector3(90.0, 0.0, 0.0), 8)
			# Wound cable drum & brass spool flanges.
			Props.cyl(m, 0.17, 0.17, 0.16, Vector3(0.0, 0.0, -0.08), steel, Vector3(90.0, 0.0, 0.0), 10)
			Props.cyl(m, 0.21, 0.21, 0.04, Vector3(0.0, 0.0, -0.16), brass, Vector3(90.0, 0.0, 0.0), 10)
			Props.cyl(m, 0.21, 0.21, 0.04, Vector3(0.0, 0.0, 0.00), brass, Vector3(90.0, 0.0, 0.0), 10)
			# Side mounting frame rails bridging the spool flanges into the forward barrel.
			for sx: float in [-0.19, 0.19]:
				Props.box(m, Vector3(0.045, 0.08, 0.24), Vector3(sx, 0.0, -0.06), dark_steel)
			Props.box(m, Vector3(0.42, 0.07, 0.06), Vector3(0.0, 0.0, 0.05), dark_steel)
			# Forward brass barrel sleeve & solid claw hub.
			Props.cyl(m, 0.10, 0.13, 0.18, Vector3(0.0, 0.0, 0.12), brass, Vector3(90.0, 0.0, 0.0), 8)
			Props.cyl(m, 0.11, 0.11, 0.08, Vector3(0.0, 0.0, 0.22), bright_brass, Vector3(90.0, 0.0, 0.0), 8)
			# Three two-segment grappling prongs rooted directly into the hub.
			for p_ang: float in [0.0, 120.0, 240.0]:
				var prong := Props.node(m, Vector3(0.0, 0.0, 0.22), 0.0)
				prong.rotation_degrees.z = p_ang
				# Base shoulder emerging straight out of the hub.
				Props.box(prong, Vector3(0.055, 0.14, 0.065), Vector3(0.0, 0.08, 0.02), brass, Vector3(-22.0, 0.0, 0.0))
				# Forward hooked tip continuing seamlessly from the shoulder.
				Props.box(prong, Vector3(0.045, 0.12, 0.055), Vector3(0.0, 0.16, 0.09), bright_brass, Vector3(-58.0, 0.0, 0.0))
		_:
			Props.box(m, Vector3(0.30, 0.30, 0.30), Vector3.ZERO, Color(0.75, 0.78, 0.82), Vector3(20.0, 35.0, 0.0))
	return m


func _tick_tool_ring(delta: float) -> void:
	if _ring_root == null or not is_instance_valid(_ring_root) or field == null or field.leader == null:
		_close_tool_ring(false)
		return
	# Rotation is driven by discrete input events in FieldScene._unhandled_input
	# so a single tap never double-steps on the same frame.
	var n := maxi(FieldState.tools.size(), 1)
	var step_ang := TAU / float(n)
	var cam_yaw := deg_to_rad(field.camera.yaw) if field.camera != null else 0.0
	var target_ang := cam_yaw - float(_ring_index) * step_ang
	_ring_angle = lerp_angle(_ring_angle, target_ang, clampf(delta * 16.0, 0.0, 1.0))
	_ring_root.global_position = field.leader.global_position + Vector3(0.0, 1.38, 0.0)
	if _ring_orbit != null:
		_ring_orbit.rotation.y = _ring_angle
	for i in _ring_items.size():
		var item := _ring_items[i]
		if not is_instance_valid(item):
			continue
		var selected := (i == _ring_index)
		var want_s := 1.35 if selected else 0.82
		item.scale = item.scale.lerp(Vector3(want_s, want_s, want_s), clampf(delta * 14.0, 0.0, 1.0))
		item.position.y = (0.14 + sin(Time.get_ticks_msec() * 0.006) * 0.05) if selected else 0.0
		item.rotation.y += delta * (2.4 if selected else 0.8)


## Use Tool pressed: the bag aims first (the line shows while it's held);
## other tools are used at once.
func press_use() -> void:
	if _winch_busy:
		return
	if held() in ["marble_bag", "winch_hook"]:
		aiming = true
	else:
		use()


## Use Tool let go: the aimed marble goes.
func release_use() -> void:
	if aiming:
		aiming = false
		use()


## Use Tool: the one in hand.
func use() -> void:
	if field == null or field.leader == null or _cooldown > 0.0 or _winch_busy:
		return
	match held():
		"marble_bag":
			_cooldown = 0.45
			Actor.gesture(field.leader.figure, Actor.TOSS)
			await get_tree().create_timer(0.22).timeout
			if field and field.leader:
				var from := throw_from()
				throw_marble(from, aim_dir(from, field.leader.flat_forward()))
		"winch_hook":
			_fire_winch()


## Where Wyr's marble starts.
func throw_from() -> Vector3:
	return field.leader.global_position + field.leader.flat_forward() * 0.45


## The way a marble goes from `from` with Wyr facing `facing`: straight at
## a target if one is roughly ahead (the nearest to the facing), or just
## the facing.
func aim_dir(from: Vector3, facing: Vector3) -> Vector3:
	facing.y = 0.0
	facing = facing.normalized()
	var best := facing
	var best_angle := SNAP_ANGLE
	for t in get_tree().get_nodes_in_group("marble_target"):
		var to: Vector3 = (t as Node3D).global_position - from
		if absf(to.y) > float(t.get_meta("max_dy", 1.35)):
			continue
		to.y = 0.0
		if to.length() < 0.3 or to.length() > float(t.get_meta("reach", SNAP_REACH)):
			continue
		var angle := rad_to_deg(facing.angle_to(to))
		# A chute's mouth only from in front of it.
		if t.has_meta("dir") and rad_to_deg(to.angle_to(Vector3(t.get_meta("dir")))) > 65.0:
			continue
		if angle < best_angle:
			best_angle = angle
			best = to.normalized()
	return best


## A marble from `from`, rolling along `dir` (on the floor).
func throw_marble(from: Vector3, dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() < 0.01 or field == null or field.room == null:
		return
	var m := Props.ball(field.room, MARBLE_R, Vector3.ZERO, Color(0.55, 0.75, 0.9), 6)
	m.global_position = Vector3(from.x, from.y + MARBLE_R, from.z)
	marbles.append([m, dir.normalized() * THROW_SPEED, 0.0, true])
	_beep(1480.0, 0.03, -24.0)
	if marbles.size() > MAX_MARBLES:
		if is_instance_valid(marbles[0][0]):
			marbles[0][0].queue_free()
		marbles.remove_at(0)


## A new room: the old room's marbles went with it.
func clear() -> void:
	marbles.clear()
	_winch_busy = false
	_hide_cable()


func _physics_process(delta: float) -> void:
	if marbles.is_empty() or field == null:
		return
	var space := field.get_world_3d().direct_space_state
	var party_rids: Array[RID] = _marble_exclude()
	for m in marbles.duplicate():
		var node: Node3D = m[0]
		if not is_instance_valid(node):
			marbles.erase(m)
			continue
		var vel: Vector3 = m[1]
		var grounded: bool = bool(m[3]) if m.size() > 3 else true
		var speed := vel.length()
		if speed > 0.01 or not grounded:
			# A few small steps a frame, so it can't skip through a bar or funnel.
			var steps := maxi(1, int(ceil(maxf(speed, 2.0) * delta / 0.08)))
			var taken := false
			var carried := false
			for i in steps:
				var from := node.global_position
				# Into a groove (it carries the marble off), or a chute (it
				# straightens it).
				var groove := _groove_at(from)
				if groove and (groove.get_meta("on_marble_node") as Callable).call(node):
					carried = true
					break
				vel = _chute(node, vel)
				# An enemy in the way: knocked back and stunned; the marble
				# bounces off it.
				var hit_enemy := _hittable_at(from, vel)
				if hit_enemy:
					hit_enemy.marble_hit(vel)
					var away: Vector3 = from - hit_enemy.global_position
					away.y = 0.0
					vel = away.normalized() * vel.length() * 0.35
					_beep(1400.0, 0.03, -22.0)
				var stepped := _step(space, from, vel, delta / steps, party_rids)
				node.global_position = stepped[0]
				if stepped[2]:
					_beep(2200.0, 0.015, -30.0)
					_noise(node.global_position)
				vel = stepped[1]
				grounded = bool(stepped[3])
				if _onto_plate(node):
					taken = true
					break
			if carried:
				marbles.erase(m)
				continue
			if taken or (field.room and node.global_position.y < field.room.global_position.y - 12.0):
				node.queue_free()
				marbles.erase(m)
				continue
			if grounded:
				var horiz := Vector3(vel.x, 0.0, vel.z)
				var hspd := maxf(horiz.length() - ROLL_SLOWING * delta, 0.0)
				vel = horiz.normalized() * hspd if hspd > 0.0 else Vector3.ZERO
			node.rotate_x(Vector2(vel.x, vel.z).length() * delta / MARBLE_R)
			m[1] = vel
			if m.size() > 3:
				m[3] = grounded
		else:
			m[2] = float(m[2]) + delta
			if float(m[2]) > 2.5:
				node.queue_free()
				marbles.erase(m)


## One small step of a marble: [new position, new velocity, bounced, grounded].
## Rolls smoothly on horizontal floors, arcs downward under GRAVITY off ledges,
## bounces crisply off walls and lower floors.
func _step(space: PhysicsDirectSpaceState3D, from: Vector3, vel: Vector3, dt: float, exclude: Array[RID]) -> Array:
	var grounded := false
	if vel.y <= 0.05:
		var fq := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.02, 0), from - Vector3(0, MARBLE_R + 0.08, 0))
		fq.exclude = exclude
		var fhit := space.intersect_ray(fq)
		if not fhit.is_empty() and Vector3(fhit["normal"]).y > 0.5:
			from.y = Vector3(fhit["position"]).y + MARBLE_R
			vel.y = 0.0
			grounded = true
	if not grounded:
		vel.y -= GRAVITY * dt
	var step_vec := vel * dt
	if step_vec.length() < 0.0001:
		return [from, vel, false, grounded]
	var to := from + step_vec
	var q := PhysicsRayQueryParameters3D.create(from, to + step_vec.normalized() * MARBLE_R)
	q.exclude = exclude
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return [to, vel, false, grounded]
	var n: Vector3 = hit["normal"]
	if n.y > 0.5:
		var land: Vector3 = Vector3(hit["position"]) + Vector3(0, MARBLE_R, 0)
		if vel.y < -1.2:
			return [land, Vector3(vel.x * 0.85, -vel.y * FLOOR_BOUNCE, vel.z * 0.85), true, false]
		return [land, Vector3(vel.x, 0.0, vel.z), false, true]
	var nh := Vector3(n.x, 0.0, n.z)
	if nh.length() > 0.01:
		var vh := Vector3(vel.x, 0.0, vel.z).bounce(nh.normalized()) * 0.8
		return [from, Vector3(vh.x, vel.y, vh.z), true, grounded]
	return [from, vel, false, grounded]


## A marble clacks against something: enemies in earshot look that way.
func _noise(at: Vector3) -> void:
	for e in get_tree().get_nodes_in_group("marble_hittable"):
		if e.has_method("hear"):
			e.hear(at)


## Something a marble knocks (an enemy, "marble_hittable") it's running
## into: within its body, the marble heading toward it.
func _hittable_at(at: Vector3, vel: Vector3) -> Node3D:
	for e in get_tree().get_nodes_in_group("marble_hittable"):
		var n := e as Node3D
		if not n.is_visible_in_tree() or ("gone" in n and n.gone):
			continue
		var d: Vector3 = n.global_position - at
		d.y = 0.0
		var r: float = float(n.get("body_radius")) if "body_radius" in n else 0.45
		if d.length() < r + MARBLE_R and vel.dot(d) > 0.0:
			return n
	return null


## A groove whose funnel the point is in (null for none).
func _groove_at(at: Vector3) -> Node3D:
	for g in get_tree().get_nodes_in_group("marble_groove"):
		var d: Vector3 = at - (g as Node3D).global_position
		if absf(d.y) > float(g.get_meta("max_dy", 0.65)):
			continue
		d.y = 0.0
		if d.length() < float(g.get_meta("radius", 0.4)):
			return g
	return null


## A chute's mouth: the marble is set going straight along it (once per
## chute: the chutes it went through are kept on it).
func _chute(marble: Node3D, vel: Vector3) -> Vector3:
	for c in get_tree().get_nodes_in_group("marble_chute"):
		var d: Vector3 = marble.global_position - (c as Node3D).global_position
		if absf(d.y) > float(c.get_meta("max_dy", 1.25)):
			continue
		d.y = 0.0
		var dir: Vector3 = c.get_meta("dir")
		var done: Array = marble.get_meta("chutes", [])
		if d.length() < float(c.get_meta("radius", 0.35)) and vel.dot(dir) > 0.0 and not done.has(c.get_instance_id()):
			done.append(c.get_instance_id())
			marble.set_meta("chutes", done)
			var mouth: Vector3 = (c as Node3D).global_position
			marble.global_position = Vector3(mouth.x, marble.global_position.y, mouth.z)
			return dir.normalized() * vel.length()
	return vel


## Party walkers plus invisible pit-edge curbs ("pit_curb") so curbs stop
## walking off chasms without bouncing marbles or deflecting their aim line.
func _marble_exclude() -> Array[RID]:
	var rids: Array[RID] = []
	if field != null:
		for w in field.party:
			rids.append(w.get_rid())
	for cn in get_tree().get_nodes_in_group("pit_curb"):
		if cn is CollisionObject3D:
			rids.append((cn as CollisionObject3D).get_rid())
	return rids


## The aim line: dots along the path a marble would take now (bounces and
## all), up to a groove's funnel, a plate, an enemy it'd hit, or AIM_LENGTH.
func aim_path() -> Array:
	var points: Array = []
	if field == null or field.leader == null or field.room == null:
		return points
	var space := field.get_world_3d().direct_space_state
	var rids: Array[RID] = _marble_exclude()
	var pos := throw_from()
	pos.y = pos.y + MARBLE_R
	var vel := aim_dir(pos, field.leader.flat_forward()) * THROW_SPEED
	var ghost := Node3D.new()  # stands in for the marble at chutes
	add_child(ghost)
	ghost.top_level = true
	var travelled := 0.0
	var next_dot := 0.0
	var dt := 0.08 / THROW_SPEED
	var iter := 0
	while travelled < AIM_LENGTH and iter < 360:
		iter += 1
		var g_hit := _groove_at(pos)
		if g_hit:
			points.append(pos)
			var bank_n: Node3D = g_hit.get_meta("bank_node", null) as Node3D
			if bank_n != null and is_instance_valid(bank_n):
				var b_end := bank_n.global_position
				var b_len := pos.distance_to(b_end)
				var b_steps := maxi(int(floor(b_len / AIM_GAP)), 1)
				for bi in range(1, b_steps + 1):
					points.append(pos.lerp(b_end, float(bi) / float(b_steps)))
			break
		if _hittable_at(pos, vel):
			points.append(pos)  # (it'd hit someone here)
			break
		ghost.global_position = pos
		vel = _chute(ghost, vel)
		pos = ghost.global_position
		var stepped := _step(space, pos, vel, dt, rids)
		travelled += (stepped[0] - pos).length() + (0.0 if not stepped[2] else 0.08)
		pos = stepped[0]
		vel = stepped[1]
		if bool(stepped[3]):
			var horiz := Vector3(vel.x, 0.0, vel.z)
			var hspd := maxf(horiz.length() - ROLL_SLOWING * dt, 0.0)
			vel = horiz.normalized() * hspd if hspd > 0.0 else Vector3.ZERO
		if vel.length() < 0.05 and bool(stepped[3]):
			break
		if travelled >= next_dot:
			points.append(pos)
			next_dot += AIM_GAP
		if _plate_at(pos):
			break
	ghost.queue_free()
	return points


func _plate_at(at: Vector3) -> bool:
	for p in get_tree().get_nodes_in_group("marble_plate"):
		var d: Vector3 = at - (p as Node3D).global_position
		if absf(d.y) > float(p.get_meta("max_dy", 1.25)):
			continue
		d.y = 0.0
		if d.length() < float(p.get_meta("radius", 0.42)):
			return true
	return false


## Finds the best winch target ahead of Wyr: {"kind": "anchor"/"enemy"/"none", "node": Node3D, "pos": Vector3}.
func winch_target() -> Dictionary:
	if field == null or field.leader == null:
		return {"kind": "none", "node": null, "pos": Vector3.ZERO}
	var from := field.leader.global_position + Vector3(0.0, 0.95, 0.0)
	var facing := field.leader.flat_forward()
	facing.y = 0.0
	facing = facing.normalized() if facing.length_squared() > 0.0001 else Vector3(0.0, 0.0, -1.0)
	var best_node: Node3D = null
	var best_kind := "none"
	var best_score := 9999.0
	var world := field.get_world_3d()
	var space := world.direct_space_state if world != null else null
	var curb_rids: Array[RID] = []
	for cn in get_tree().get_nodes_in_group("pit_curb"):
		if cn is CollisionObject3D:
			curb_rids.append((cn as CollisionObject3D).get_rid())
		elif cn is CSGShape3D:
			# CSGBox3D creates an internal StaticBody3D child on layer 1 when use_collision is true.
			for ch in cn.get_children():
				if ch is CollisionObject3D:
					curb_rids.append((ch as CollisionObject3D).get_rid())
	for n in get_tree().get_nodes_in_group("winch_anchor"):
		var a := n as Node3D
		if a == null or not a.is_inside_tree() or not a.visible:
			continue
		if a.has_meta("disabled") and bool(a.get_meta("disabled")):
			continue
		var to := a.global_position - from
		var max_dy := float(a.get_meta("max_dy", 3.6))
		if absf(to.y) > max_dy:
			continue
		var flat := Vector3(to.x, 0.0, to.z)
		var dist := flat.length()
		var reach := float(a.get_meta("reach", WINCH_REACH))
		if dist < 0.8 or dist > reach:
			continue
		var ang := rad_to_deg(facing.angle_to(flat))
		if ang > WINCH_SNAP_ANGLE:
			continue
		# Require unobstructed line-of-sight so relays/anchors cannot be sniped through floors or walls.
		# Invisible pit-edge curbs ("pit_curb") stop walking off chasms without blocking Winch-Hook shots.
		if space != null and to.length() > 1.0:
			var dir_to := to.normalized()
			var q := PhysicsRayQueryParameters3D.create(from + dir_to * 0.35, a.global_position - dir_to * 0.58, 1)
			q.hit_from_inside = false
			q.exclude = curb_rids
			if not space.intersect_ray(q).is_empty():
				continue
		var score := ang + dist * 1.2
		if score < best_score:
			best_score = score
			best_node = a
			best_kind = "anchor"
	if best_node == null:
		for e in field.enemies:
			if not is_instance_valid(e) or e.gone or e.off:
				continue
			var to := (e.global_position + Vector3(0.0, 0.85, 0.0)) - from
			if absf(to.y) > 2.2:
				continue
			var flat := Vector3(to.x, 0.0, to.z)
			var dist := flat.length()
			if dist < 1.0 or dist > WINCH_REACH:
				continue
			var ang := rad_to_deg(facing.angle_to(flat))
			if ang <= WINCH_SNAP_ANGLE:
				var score := ang + dist * 1.2
				if score < best_score:
					best_score = score
					best_node = e
					best_kind = "enemy"
	if best_node != null:
		var tpos := best_node.global_position
		if best_kind == "enemy":
			tpos += Vector3(0.0, 0.85, 0.0)
		return {"kind": best_kind, "node": best_node, "pos": tpos}
	return {"kind": "none", "node": null, "pos": from + facing * 5.5}


func winch_aim_path() -> Array:
	if field == null or field.leader == null:
		return []
	var from := field.leader.global_position + Vector3(0.0, 0.95, 0.0) + field.leader.flat_forward() * 0.35
	var tgt := winch_target()
	var to: Vector3 = tgt["pos"]
	var dist := from.distance_to(to)
	var steps := clampi(int(ceil(dist / 0.42)), 2, 32)
	var out: Array = []
	for i in range(1, steps + 1):
		out.append(from.lerp(to, float(i) / float(steps)))
	return out


func _ensure_cable() -> void:
	if _cable == null or not is_instance_valid(_cable):
		_cable = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.028
		cyl.bottom_radius = 0.028
		cyl.height = 1.0
		cyl.radial_segments = 6
		_cable.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.65, 0.68)
		mat.metallic = 0.6
		_cable.material_override = mat
		_cable.top_level = true
		_cable.visible = false
		add_child(_cable)
	if _claw == null or not is_instance_valid(_claw):
		_claw = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.18, 0.14, 0.24)
		_claw.mesh = box
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.88, 0.68, 0.26)
		_claw.material_override = cmat
		_claw.top_level = true
		_claw.visible = false
		add_child(_claw)


func _update_cable(a: Vector3, b: Vector3) -> void:
	_ensure_cable()
	var span := b - a
	var length := span.length()
	if length < 0.05:
		_cable.visible = false
		_claw.visible = false
		return
	_cable.visible = true
	_claw.visible = true
	_cable.global_position = (a + b) * 0.5
	var up := span / length
	var ref := Vector3.RIGHT if absf(up.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var x_axis := ref.cross(up).normalized()
	var z_axis := up.cross(x_axis).normalized()
	_cable.global_basis = Basis(x_axis, up, z_axis).scaled(Vector3(1.0, length, 1.0))
	_claw.global_position = b
	_claw.global_basis = Basis(x_axis, z_axis, up)


func _hide_cable() -> void:
	if _cable != null and is_instance_valid(_cable):
		_cable.visible = false
	if _claw != null and is_instance_valid(_claw):
		_claw.visible = false


## Winch-Hook weight classification: heavy foes pull Wyr in; lighter foes are yanked toward Wyr.
static func is_heavy_enemy(enemy: FieldEnemy) -> bool:
	if enemy == null:
		return false
	var fpath := enemy.fighter_scene.resource_path if enemy.fighter_scene != null else ""
	for tag: String in ["concrete_brute", "ironback_ram", "ogre_warrior", "stone_golem", "living_armor", "haywire_automaton"]:
		if fpath.contains(tag):
			return true
	return enemy.body_radius >= 0.80


func _fire_winch() -> void:
	if field == null or field.leader == null or _winch_busy:
		return
	_winch_busy = true
	_cooldown = 0.55
	var tgt := winch_target()
	var kind := String(tgt["kind"])
	var node: Node3D = tgt["node"]
	var target_pos: Vector3 = tgt["pos"]
	var hand_pos := func() -> Vector3:
		if field == null or field.leader == null:
			return Vector3.ZERO
		var fwd := field.leader.flat_forward()
		var right := Vector3(-fwd.z, 0.0, fwd.x)
		return field.leader.global_position + Vector3(0.0, 0.96, 0.0) + fwd * 0.36 - right * 0.18
	if kind != "none":
		field.face_toward(field.leader, target_pos)
	Actor.gesture(field.leader.figure, Actor.TOSS)
	_beep(620.0, 0.07, -14.0)
	# Shoot claw out cleanly from Wyr's bracer along the cable.
	var shoot_tw := create_tween()
	shoot_tw.tween_method(func(t: float) -> void:
		var h: Vector3 = hand_pos.call()
		_update_cable(h, h.lerp(target_pos, t)), 0.0, 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await shoot_tw.finished
	if field == null or field.leader == null or not is_inside_tree():
		_hide_cable()
		_winch_busy = false
		return
	if kind == "anchor" and node != null and is_instance_valid(node):
		_beep(1180.0, 0.05, -12.0)
		# Brief latch beat so the hook visibly bites before pulling or zipping.
		await get_tree().create_timer(0.08).timeout
		if field == null or field.leader == null or not is_inside_tree() or not is_instance_valid(node):
			_hide_cable()
			_winch_busy = false
			return
		var a_kind := String(node.get_meta("kind", "pull"))
		if a_kind == "zip":
			var dest: Vector3 = node.get_meta("zip_to", node.global_position)
			var start_p := field.leader.global_position
			var face_yaw := atan2(-(dest.x - start_p.x), -(dest.z - start_p.z))
			field.leader.facing = face_yaw
			field._set_frozen(true)
			var fig := field.leader.figure
			var zip_tw := create_tween()
			zip_tw.tween_method(func(t: float) -> void:
				var p := start_p.lerp(dest, t)
				p.y += sin(t * PI) * 0.42
				field.leader.global_position = p
				if fig != null and is_instance_valid(fig):
					fig.rotation.x = -sin(t * PI) * 0.24
				_update_cable(hand_pos.call(), target_pos), 0.0, 1.0, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
			await zip_tw.finished
			if fig != null and is_instance_valid(fig):
				fig.rotation.x = 0.0
			_hide_cable()
			field.leader.place(dest, face_yaw)
			if field.party.size() > 1:
				var last_safe := dest
				for i in range(1, field.party.size()):
					var fw: FieldWalker = field.party[i]
					if is_instance_valid(fw):
						var spot := FieldLedge.safe_follower_spot(field, dest, face_yaw, i)
						last_safe = spot
						fw.place(spot, face_yaw)
				field.leader.lay_trail_through([last_safe, field.leader.global_position])
			field._set_frozen(false)
			if is_instance_valid(node) and node.has_meta("on_winch"):
				var zcb: Callable = node.get_meta("on_winch")
				if zcb.is_valid():
					await zcb.call(field)
			_winch_busy = false
			return
		else:
			# Pull / yank anchor: Wyr braces and leans back as the cable draws taut, then triggers the mechanism.
			var fig := field.leader.figure
			var yank_tw := create_tween()
			yank_tw.tween_method(func(t: float) -> void:
				if fig != null and is_instance_valid(fig):
					fig.rotation.x = sin(t * PI) * 0.20
				_update_cable(hand_pos.call(), target_pos), 0.0, 1.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			await yank_tw.finished
			if fig != null and is_instance_valid(fig):
				fig.rotation.x = 0.0
			_beep(340.0, 0.10, -10.0)
			if is_instance_valid(node) and node.has_meta("on_winch"):
				var cb: Callable = node.get_meta("on_winch")
				if cb.is_valid():
					await cb.call(field)
	elif kind == "enemy" and node != null and is_instance_valid(node) and node is FieldEnemy:
		# Winch-Hook "lighter thing moves" rule:
		# - Heavy enemies (Concrete Brute, Ironback Ram, Ogre...) pull Wyr in for a first strike.
		# - Light enemies (Vine Stalker, Relay Sentinel...) are yanked toward Wyr & staggered/grounded.
		var enemy := node as FieldEnemy
		var heavy := is_heavy_enemy(enemy)
		var to_enemy := enemy.global_position - field.leader.global_position
		to_enemy.y = 0.0
		var dist := to_enemy.length()
		var dir := to_enemy / maxf(dist, 0.001)
		if heavy and dist > 2.0:
			_beep(420.0, 0.08, -10.0)
			var start_p := field.leader.global_position
			var stop_p := enemy.global_position - dir * (enemy.body_radius + 0.95)
			stop_p.y = start_p.y
			var face_yaw := atan2(-dir.x, -dir.z)
			field._set_frozen(true)
			var rush_tw := create_tween()
			rush_tw.tween_method(func(t: float) -> void:
				var p := start_p.lerp(stop_p, t)
				field.leader.global_position = p
				_update_cable(p + Vector3(0.0, 0.95, 0.0), enemy.global_position + Vector3(0.0, 0.85, 0.0)), 0.0, 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await rush_tw.finished
			_hide_cable()
			field.leader.place(stop_p, face_yaw)
			field._set_frozen(false)
			_winch_busy = false
			if is_instance_valid(enemy) and not enemy.gone and not enemy.off:
				Sfx.play("hit_blade")
				field.engage(enemy, FieldScene.AMBUSH)
			return
		else:
			_beep(880.0, 0.06, -12.0)
			if dist > 2.2:
				var yank_start := enemy.global_position
				var yank_end := yank_start - dir * minf(2.4, dist - 1.7)
				var yank_tw := create_tween()
				yank_tw.tween_method(func(t: float) -> void:
					if is_instance_valid(enemy):
						enemy.global_position = yank_start.lerp(yank_end, t)
						_update_cable(hand_pos.call(), enemy.global_position + Vector3(0.0, 0.85, 0.0)), 0.0, 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				await yank_tw.finished
			if is_instance_valid(enemy):
				enemy.marble_hit(-dir)
				var fpath := enemy.fighter_scene.resource_path if enemy.fighter_scene != null else ""
				if fpath.contains("relay_sentinel") or fpath.contains("stray_relay_drone"):
					field.show_message("Grounded! Strike now for an ambush.", 2.2)
	else:
		_beep(240.0, 0.05, -20.0)
	# Retract cable cleanly.
	var ret_tw := create_tween()
	ret_tw.tween_method(func(t: float) -> void:
		var h: Vector3 = hand_pos.call()
		_update_cable(h, target_pos.lerp(h, t)), 0.0, 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ret_tw.finished
	_hide_cable()
	_winch_busy = false


func _show_aim() -> void:
	var is_winch := held() == "winch_hook"
	var points: Array = (winch_aim_path() if is_winch else aim_path()) if aiming else []
	var locked := is_winch and aiming and String(winch_target()["kind"]) != "none"
	var dot_col := Color(0.98, 0.82, 0.32, 0.92) if locked else (Color(0.78, 0.80, 0.84, 0.72) if is_winch else Color(0.75, 0.9, 1.0, 0.75))
	while _dots.size() < points.size():
		var dot := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.05
		mesh.height = 0.1
		mesh.radial_segments = 6
		mesh.rings = 3
		dot.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.75, 0.9, 1.0, 0.75)
		dot.material_override = mat
		dot.top_level = true
		add_child(dot)
		_dots.append(dot)
	for i in _dots.size():
		var dot: MeshInstance3D = _dots[i]
		dot.visible = i < points.size()
		if dot.visible:
			dot.global_position = points[i]
			var dmat := dot.material_override as StandardMaterial3D
			if dmat != null:
				dmat.albedo_color = dot_col


func _onto_plate(marble: Node3D) -> bool:
	for p in get_tree().get_nodes_in_group("marble_plate"):
		var d: Vector3 = marble.global_position - (p as Node3D).global_position
		if absf(d.y) > float(p.get_meta("max_dy", 1.25)):
			continue
		d.y = 0.0
		if d.length() < float(p.get_meta("radius", 0.42)):
			var take: Callable = p.get_meta("on_marble")
			if take.is_valid() and take.call():
				return true
	return false


func _beep(freq: float, seconds: float, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = MineDecor.tone(freq, seconds)
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	p.volume_db = db + linear_to_db(maxf(percent, 0.01) / 100.0)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
