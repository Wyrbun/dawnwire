class_name FieldCamera
extends Camera3D
## The camera on the field: free, with the same controls and Options as in a
## fight (camera keys / right stick / right-drag turn and tilt, the wheel
## zooms, Camera speed, Mouse sensitivity, Invert camera), but each room
## (loading area) has its own set angle, and entering a room snaps back to
## it, like older games. The reset key goes back to the room's angle too.
##
## It follows the leader smoothly. Walls on its side of the room are cut
## away (FieldRoom.cut_away), so it never has to pull in for them; it only
## pulls in for things on the camera-block layer (CAMERA_BLOCK_LAYER, e.g.
## a low ceiling later).

const TURN_DEGREES_PER_SECOND := 100.0
const TILT_DEGREES_PER_SECOND := 60.0
const MOUSE_SENSITIVITY := 0.3
const FOLLOW_SPEED := 5.0
const MIN_PITCH := 15.0
const MAX_PITCH := 75.0
const MIN_DISTANCE := 4.0
const MAX_DISTANCE := 18.0
## Closest it pulls in to the leader when a wall is in the way.
const WALL_MIN := 1.5
## Physics layer of shapes the camera won't go through.
const CAMERA_BLOCK_LAYER := 4
## What it looks at: this far above the leader's feet.
const LOOK_HEIGHT := 1.0

## Thresholds past which a cutscene camera cut or exit briefly fades to black
## instead of snapping or whipping violently across the room.
const FADE_CUT_DIST := 7.0
const FADE_CUT_ANGLE_DIST := 4.5
const FADE_WHIP_DIST := 9.0
const FADE_WHIP_SPEED := 12.5
const FADE_RELEASE_DIST := 7.5

var target: Node3D = null
var yaw := 0.0
var pitch := 40.0
var distance := 10.0
## The room's set angle (reset_view / the reset key).
var home_yaw := 0.0
var home_pitch := 40.0
var home_distance := 10.0
var focus := Vector3.ZERO
## The camera input is ignored (menus, room changes).
var locked := false
## A held shot (a scene on the field): the camera sits here looking there,
## instead of following the party.
var shot_on := false
var shot_pos := Vector3.ZERO
var shot_look := Vector3.ZERO

## Hooked up by FieldScene so the camera can check whether the screen is already
## black and trigger a brief camera-cut fade without conflicting with room fades.
var is_screen_black := Callable()
var cut_fade := Callable()

var _shot_tween: Tween = null
var _reset_tween: Tween = null
var _shot_gen := 0
var _fade_hold := false
var _fade_hold_pos := Vector3.ZERO
var _fade_hold_look := Vector3.ZERO
var _return_on := false
var _return_t := 0.0
var _return_len := 0.40
var _return_from_pos := Vector3.ZERO
var _return_from_look := Vector3.ZERO


func _ready() -> void:
	process_physics_priority = 10  # follow right after FieldWalker moves in _physics_process
	fov = 55.0
	far = 200.0


## Sets the room's angle and jumps straight to it (entering a room).
func set_home(new_yaw: float, new_pitch: float, new_distance: float) -> void:
	_shot_gen += 1
	_kill_shot_tween()
	_kill_reset_tween()
	shot_on = false
	_fade_hold = false
	_return_on = false
	home_yaw = new_yaw
	home_pitch = clampf(new_pitch, MIN_PITCH, MAX_PITCH)
	home_distance = clampf(new_distance, MIN_DISTANCE, MAX_DISTANCE)
	reset_view(true)
	snap_to_target()


func reset_view(instant := false) -> void:
	_kill_reset_tween()
	if instant or not is_inside_tree():
		yaw = home_yaw
		pitch = home_pitch
		distance = home_distance
		return
	var dy := wrapf(home_yaw - yaw, -180.0, 180.0)
	if absf(dy) < 0.2 and absf(home_pitch - pitch) < 0.2 and absf(home_distance - distance) < 0.05:
		yaw = home_yaw
		pitch = home_pitch
		distance = home_distance
		return
	_reset_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_reset_tween.tween_property(self, "yaw", yaw + dy, 0.26)
	_reset_tween.tween_property(self, "pitch", home_pitch, 0.26)
	_reset_tween.tween_property(self, "distance", home_distance, 0.26)
	_reset_tween.chain().tween_callback(func() -> void: yaw = home_yaw)


## Immediately aligns the follow camera to `target` (call behind a black fade
## after placing/teleporting the party so fading in never whips the camera).
func snap_to_target() -> void:
	if target != null and is_instance_valid(target):
		focus = target.global_position + Vector3(0, LOOK_HEIGHT, 0)
	_place()


## True if moving from the current camera pose to `(pos, look)` over `seconds`
## would feel like a jarring snap or a painful high-speed whip across the room.
func needs_fade_to(pos: Vector3, look: Vector3, seconds: float) -> bool:
	var dist := global_position.distance_to(pos)
	if dist < FADE_CUT_ANGLE_DIST:
		return false
	var cur_dir := (-global_basis.z).normalized()
	var want_dir := (look - pos).normalized() if look.distance_to(pos) > 0.01 else cur_dir
	var ang_deg := rad_to_deg(cur_dir.angle_to(want_dir))
	if seconds <= 0.15:
		return dist >= FADE_CUT_DIST or (dist >= FADE_CUT_ANGLE_DIST and ang_deg >= 70.0)
	var speed := dist / maxf(seconds, 0.01)
	if dist >= FADE_WHIP_DIST and speed >= FADE_WHIP_SPEED:
		return true
	if dist >= 12.5 and ang_deg >= 75.0 and speed >= 8.0:
		return true
	return false


## True if releasing the current cutscene shot back to the gameplay camera
## would jump too far or flip too sharply without a brief fade.
func needs_fade_on_release() -> bool:
	if not shot_on or target == null or not is_instance_valid(target):
		return false
	var fp := _follow_pose()
	var want_pos: Vector3 = fp[0]
	var want_look: Vector3 = fp[1]
	var dist := global_position.distance_to(want_pos)
	var cur_dir := (-global_basis.z).normalized()
	var want_dir := (want_look - want_pos).normalized() if want_look.distance_to(want_pos) > 0.01 else cur_dir
	var ang_deg := rad_to_deg(cur_dir.angle_to(want_dir))
	return dist >= FADE_RELEASE_DIST or (dist >= FADE_CUT_ANGLE_DIST and ang_deg >= 70.0) or ang_deg >= 105.0


## Holds a shot (gliding there over `seconds`, or cutting if 0). If the cut or
## pan is too far/fast while visible, briefly fades to black to avoid jarring
## camera snaps or high-speed whips.
func hold_shot(pos: Vector3, look: Vector3, seconds := 0.0, allow_fade := true) -> void:
	_shot_gen += 1
	var gen := _shot_gen
	_kill_shot_tween()
	_kill_reset_tween()
	var from_pos := global_position
	var look_dist := maxf(global_position.distance_to(look), 2.0)
	var from_look := shot_look if shot_on else (_fade_hold_look if _fade_hold else (global_position - global_basis.z * look_dist))
	_return_on = false
	_fade_hold = false
	var black := is_screen_black.is_valid() and bool(is_screen_black.call())
	if allow_fade and not black and cut_fade.is_valid() and needs_fade_to(pos, look, seconds):
		shot_pos = from_pos
		shot_look = from_look
		shot_on = true
		cut_fade.call(func() -> void:
			if gen != _shot_gen or not is_instance_valid(self):
				return
			_kill_shot_tween()
			shot_on = true
			if seconds >= 0.7:
				# Land close to the destination behind black, then glide the gentle final settle.
				var settle_from := pos.lerp(from_pos, 0.14)
				var settle_look := look.lerp(from_look, 0.14)
				shot_pos = settle_from
				shot_look = settle_look
				global_position = shot_pos
				if shot_look.distance_to(shot_pos) > 0.01:
					look_at(shot_look, Vector3.UP)
				var settle_t := clampf(seconds * 0.45, 0.35, 0.85)
				_shot_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				_shot_tween.tween_property(self, "shot_pos", pos, settle_t)
				_shot_tween.tween_property(self, "shot_look", look, settle_t)
			else:
				shot_pos = pos
				shot_look = look
				global_position = pos
				if look.distance_to(pos) > 0.01:
					look_at(look, Vector3.UP), 0.15, 0.20)
		return
	shot_on = true
	if seconds <= 0.01:
		shot_pos = pos
		shot_look = look
		global_position = pos
		if look.distance_to(pos) > 0.01:
			look_at(look, Vector3.UP)
		return
	shot_pos = from_pos
	shot_look = from_look
	_shot_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shot_tween.tween_property(self, "shot_pos", pos, seconds)
	_shot_tween.tween_property(self, "shot_look", look, seconds)


## Back to following the party. Smoothly glides back for nearby shots, or
## briefly fades to black for far/wide-angle shots unless `instant` is true
## (or the screen is already faded black).
func release_shot(instant := false) -> void:
	_shot_gen += 1
	var gen := _shot_gen
	_kill_shot_tween()
	if not shot_on:
		_return_on = false
		_fade_hold = false
		return
	var from_pos := global_position
	var from_look := shot_look
	var far_release := not instant and needs_fade_on_release()
	shot_on = false
	var black := is_screen_black.is_valid() and bool(is_screen_black.call())
	if instant or black or target == null or not is_instance_valid(target):
		_return_on = false
		_fade_hold = false
		snap_to_target()
		return
	if far_release and cut_fade.is_valid():
		_return_on = false
		_fade_hold = true
		_fade_hold_pos = from_pos
		_fade_hold_look = from_look
		cut_fade.call(func() -> void:
			if gen != _shot_gen or not is_instance_valid(self):
				return
			_fade_hold = false
			snap_to_target(), 0.16, 0.22)
		return
	# Nearby cutscene exit: smoothly blend back into the live follow camera.
	_fade_hold = false
	focus = target.global_position + Vector3(0, LOOK_HEIGHT, 0)
	var fp := _follow_pose()
	var dist := from_pos.distance_to(fp[0])
	if dist < 0.25:
		_return_on = false
		_place()
		return
	_return_on = true
	_return_t = 0.0
	_return_len = clampf(0.28 + dist * 0.04, 0.28, 0.52)
	_return_from_pos = from_pos
	_return_from_look = from_look


func _physics_process(delta: float) -> void:
	if shot_on:
		global_position = shot_pos
		if shot_look.distance_to(shot_pos) > 0.01:
			look_at(shot_look, Vector3.UP)
		return
	if _fade_hold:
		global_position = _fade_hold_pos
		if _fade_hold_look.distance_to(_fade_hold_pos) > 0.01:
			look_at(_fade_hold_look, Vector3.UP)
		return
	if not locked:
		var turn := Input.get_axis("camera_left", "camera_right")
		if absf(turn) > 0.01:
			_kill_reset_tween()
		yaw -= turn * _turn_sign() * TURN_DEGREES_PER_SECOND * Settings.camera_speed() / 100.0 * delta
		if InputMap.has_action("camera_tilt_up"):
			var tilt := Input.get_axis("camera_tilt_up", "camera_tilt_down")
			if absf(tilt) > 0.01:
				_kill_reset_tween()
			pitch = clampf(pitch + tilt * _tilt_sign() * TILT_DEGREES_PER_SECOND * Settings.camera_speed() / 100.0 * delta,
					MIN_PITCH, MAX_PITCH)
	if target != null and is_instance_valid(target):
		var want := target.global_position + Vector3(0, LOOK_HEIGHT, 0)
		if focus.distance_to(want) > 14.0:
			focus = want
		else:
			focus = focus.lerp(want, 1.0 - exp(-FOLLOW_SPEED * delta))
	if _return_on:
		_return_t += delta
		var k := clampf(_return_t / maxf(_return_len, 0.01), 0.0, 1.0)
		var s := k * k * (3.0 - 2.0 * k)
		var fp := _follow_pose()
		var p := _return_from_pos.lerp(fp[0], s)
		var lk := _return_from_look.lerp(fp[1], s)
		global_position = p
		if lk.distance_to(p) > 0.01:
			look_at(lk, Vector3.UP)
		if k >= 1.0:
			_return_on = false
		return
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_RIGHT):
		_kill_reset_tween()
		var mouse := MOUSE_SENSITIVITY * Settings.mouse_sensitivity() / 100.0
		yaw -= event.relative.x * mouse * _turn_sign()
		pitch = clampf(pitch + event.relative.y * mouse * _tilt_sign(), MIN_PITCH, MAX_PITCH)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_kill_reset_tween()
		distance = maxf(distance * 0.9, MIN_DISTANCE)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_kill_reset_tween()
		distance = minf(distance * 1.1, MAX_DISTANCE)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera_reset") or _double_right(event):
		reset_view(false)
		get_viewport().set_input_as_handled()


## A double click of the right mouse button (Thiago, 5 Dec: resets the
## camera, like Reset camera's key or R3).
static func _double_right(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.pressed and event.double_click and event.button_index == MOUSE_BUTTON_RIGHT


## Turns a stick / WASD input into a direction on the floor, relative to the
## camera (up always walks away from the screen).
func relative(input: Vector2) -> Vector3:
	var right := global_basis.x
	var forward := -global_basis.z
	right.y = 0.0
	forward.y = 0.0
	return right.normalized() * input.x - forward.normalized() * input.y


func _follow_pose() -> Array[Vector3]:
	var foc := target.global_position + Vector3(0, LOOK_HEIGHT, 0) if (target != null and is_instance_valid(target)) else focus
	var b := Basis.from_euler(Vector3(deg_to_rad(-pitch), deg_to_rad(yaw), 0.0))
	var back := b.z
	var reach := distance
	if is_inside_tree() and get_world_3d() != null:
		var space := get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(foc, foc + back * distance, 1 << (CAMERA_BLOCK_LAYER - 1))
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			reach = maxf(foc.distance_to(Vector3(hit["position"])) - 0.3, WALL_MIN)
	return [foc + back * reach, foc]


func _place() -> void:
	global_rotation_degrees = Vector3(-pitch, yaw, 0.0)
	var back := global_basis.z
	var reach := distance
	# Something on the camera-block layer in the way: come in front of it.
	if is_inside_tree() and get_world_3d() != null:
		var space := get_world_3d().direct_space_state
		var query := PhysicsRayQueryParameters3D.create(focus, focus + back * distance, 1 << (CAMERA_BLOCK_LAYER - 1))
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			reach = maxf(focus.distance_to(Vector3(hit["position"])) - 0.3, WALL_MIN)
	global_position = focus + back * reach


func _kill_shot_tween() -> void:
	if _shot_tween != null and _shot_tween.is_valid():
		_shot_tween.kill()
	_shot_tween = null


func _kill_reset_tween() -> void:
	if _reset_tween != null and _reset_tween.is_valid():
		_reset_tween.kill()
	_reset_tween = null


func _turn_sign() -> float:
	return -1.0 if Settings.invert_x() else 1.0


func _tilt_sign() -> float:
	return -1.0 if Settings.invert_y() else 1.0
