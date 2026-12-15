class_name FieldWalker
extends CharacterBody3D
## One party member walking on the field: the leader (steered with the move
## keys / left stick, relative to the camera) or a follower (walks the
## leader's trail, a set distance behind, like in more modern games).
##
## The figure is the class's own fighter scene (knight.tscn, ...), so the
## look and the walk cycle are the same as in a fight (FigureAnim follows
## how fast the figure really moves). Its floating name and reach ring are
## hidden out here.
##
## Physics: the room's floors, walls and ramps are on layer 1. The leader is
## on layer 2 (doors look for it), followers on layer 3; neither bumps into
## the other, so the party never jams in a doorway.

const LEADER_LAYER := 2
const FOLLOWER_LAYER := 3

## Metres per second at full stick: a run (Thiago: faster on the field;
## holding Sneak, Shift, walks). (The walk cycle is at full stride from
## 4 m/s.)
@export var walk_speed := 6.2
## How quickly it gets up to speed and stops (m/s per second).
@export var acceleration := 30.0
## Degrees per second it turns to face where it's going.
@export var turn_speed := 720.0
const GRAVITY := 20.0
## Maximum vertical seam/lip (metres) a walker automatically steps over so
## ramps, bridges, and connected floor slabs never snag the capsule.
const MAX_STEP_UP := 0.28

## The fighter scene shown (its Combatant: the figure, the walk cycle).
var figure: Combatant = null
## True for the one you steer.
var is_leader := false
## Followers: who they walk behind (the leader), and how far back along
## the leader's trail they stay, in metres.
var leader: FieldWalker = null
var follow_distance := 1.4
## Leader only: where it has walked, newest last (followers read it).
var trail: Array[Vector3] = []
const TRAIL_STEP := 0.15
const TRAIL_MAX := 200
## Set by the field: no steering (room changes, menus).
var frozen := false
## True while hopping a ledge or climbing a ladder (suspends gravity/walk).
var traversing := false
## Seconds left of a field swing (no walking meanwhile).
var swing_left := 0.0
## Leader: how fast it's really going, as a share of walk_speed (0..1).
## Unaware enemies move at this pace.
var pace := 0.0
## Leader: the steering direction this frame, on the floor (length 0-1),
## worked out by the field from the input and the camera.
var steer := Vector3.ZERO
## Where it faces (radians about Y; 0 = -Z, as fighters do).
var facing := 0.0
## Idle poses (IdlePoses) while the party stands still: seconds until the
## next one (Thiago, 6 Dec). The first comes after IDLE_FIRST, then every
## IDLE_EVERY; moving, a swing or a scene stops one and starts the count
## again.
var idle_in := 0.0
const IDLE_FIRST := Vector2(6.0, 10.0)
const IDLE_EVERY := Vector2(9.0, 15.0)
var _idle_rng := RandomNumberGenerator.new()
var _was_moving := false
## Set by the field: whether it's calm enough for one (not in a scene).
var idle_ok := Callable()


static func make(scene: PackedScene, leading: bool) -> FieldWalker:
	var w := FieldWalker.new()
	w.is_leader = leading
	w.name = "Leader" if leading else "Follower"
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	w.add_child(shape)
	w.collision_layer = 1 << (LEADER_LAYER - 1) if leading else 1 << (FOLLOWER_LAYER - 1)
	w.collision_mask = 1
	w.floor_snap_length = 0.4
	w.floor_max_angle = deg_to_rad(50.0)
	w.figure = scene.instantiate() as Combatant
	w.add_child(w.figure)
	return w


func _ready() -> void:
	_idle_rng.seed = get_instance_id()
	idle_in = _idle_rng.randf_range(IDLE_FIRST.x, IDLE_FIRST.y)
	# Out of a fight: no floating name, no reach ring.
	var label := figure.get_node_or_null("NameLabel") as Node3D
	if label:
		label.visible = false
	figure.hide_reach = true
	figure.update_reach_ring(false, false)
	figure.remove_from_group("combatants")


## Puts it somewhere at once (a room's entry), facing a direction.
func place(at: Vector3, face: float) -> void:
	ScenePaths.stop(self)
	_scripted_to = Vector3.INF
	_scripted_via.clear()
	_tween_pace = 0.0
	global_position = at
	_last_pos = at  # (a teleport, not a walk)
	velocity = Vector3.ZERO
	pace = 0.0
	facing = face
	figure.rotation.y = face
	if is_leader:
		trail.clear()


## Leader: a trail through these points (the farthest first), ending at
## the leader: followers standing on it walk on from where they are.
func lay_trail_through(points: Array) -> void:
	trail.clear()
	var all: Array = points.duplicate()
	all.append(global_position)
	for i in range(all.size() - 1):
		var a: Vector3 = all[i]
		var b: Vector3 = all[i + 1]
		var steps := maxi(int(a.distance_to(b) / TRAIL_STEP), 1)
		for k in steps:
			trail.append(a.lerp(b, float(k) / steps))
	trail.append(global_position)


## Leader: refills the trail as a straight line behind it, so followers
## start out lined up behind (entering a room).
func lay_trail_behind(length: float) -> void:
	trail.clear()
	var back := Vector3(sin(facing), 0.0, cos(facing))  # +Z of the figure: behind it
	var steps := int(length / TRAIL_STEP)
	for i in range(steps, 0, -1):
		trail.append(global_position + back * TRAIL_STEP * i)
	trail.append(global_position)


## Scenes: run (or walk) to a point by script, even while frozen; `arrived`
## when there.
signal arrived
var _scripted_to := Vector3.INF
var _scripted_speed := 0.0


func run_to(point: Vector3, speed := 4.5) -> void:
	_clear_t = 0.0
	_clear_from = INF
	# The way there, round anyone standing in it (Thiago, 6 Dec).
	_scripted_via.clear()
	if is_inside_tree():
		var still: Array = []
		for o in _others():
			if not (o is FieldWalker and (o as FieldWalker)._scripted_to != Vector3.INF):
				var at: Vector3 = (o as Node3D).global_position
				var off := at - point
				off.y = 0.0
				if off.length() < ScenePaths.GAP + 0.1:
					# Standing where this walk ends: they make room.
					var away := off.normalized() if off.length() > 0.05 else Vector3(-(point - global_position).z, 0, (point - global_position).x).normalized()
					at = point + away * (ScenePaths.GAP + 0.35)
					if o is FieldWalker:
						(o as FieldWalker).run_to(at, 2.5)
					elif o is Combatant:
						Actor.walk(o as Combatant, at, 0.5)
				still.append(at)
		var m := {"from": global_position, "points": [point], "speed": speed, "delay": 0.0}
		var space := get_world_3d().direct_space_state
		var free := func(p: Vector3) -> bool:
			var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), p + Vector3(0, 0.8, 0), 1)
			return space.intersect_ray(ray).is_empty()
		var aside := ScenePaths.plan([m], still, free)
		var points: Array = m["points"]
		for k in points.size() - 1:
			_scripted_via.append(points[k])
		if not aside.is_empty():
			# No way round: the one in the way steps aside.
			var others := _others().filter(func(o): return not (o is FieldWalker and (o as FieldWalker)._scripted_to != Vector3.INF))
			for a in aside:
				var o: Node3D = others[a[0]]
				if o is FieldWalker:
					(o as FieldWalker).run_to(a[1], 2.5)
				elif o is Combatant:
					Actor.walk(o as Combatant, a[1], 0.6)
	_scripted_to = point
	_scripted_speed = speed
	await arrived


## A follower just placed: waits where it is until the leader moves.
var hold_till_leader_moves := false
var _last_pos := Vector3.INF
var _tween_pace := 0.0


func _physics_process(delta: float) -> void:
	if traversing:
		velocity = Vector3.ZERO
		pace = 0.0
		_last_pos = global_position
		_tween_pace = 0.0
		if figure and figure.anim:
			figure.anim.speed_override = 0.0
		if figure:
			figure.rotation.y = facing
		return
	if _last_pos == Vector3.INF:
		_last_pos = global_position
	var want := Vector3.ZERO
	swing_left = maxf(swing_left - delta, 0.0)
	if _scripted_to != Vector3.INF:
		var to := _scripted_to - global_position
		to.y = 0.0
		if not _scripted_via.is_empty():
			# Round someone first (planned at the start: ScenePaths).
			var via: Vector3 = _scripted_via[0]
			var to_via := via - global_position
			to_via.y = 0.0
			if to_via.length() < 0.3:
				_scripted_via.pop_front()
			else:
				to = to_via
		if to.length() < 0.15 and _scripted_via.is_empty():
			_scripted_to = Vector3.INF
			arrived.emit()
		else:
			want = _steer_clear(to, _scripted_speed, delta)
	elif not frozen and swing_left <= 0.0:
		want = _leader_want() if is_leader else _follower_want()
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	flat = flat.move_toward(want, acceleration * delta)
	velocity.x = flat.x
	velocity.z = flat.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	var before := global_position
	var was_on_floor := is_on_floor()
	move_and_slide()
	if (was_on_floor or is_on_floor()) and flat.length() > 0.35:
		_try_step_up(before, flat, delta)
	var real := get_real_velocity()
	# In a scene the walkers are often moved by a tween, not by velocity:
	# measure how far they really went since the last step, so their legs
	# walk instead of them sliding along (Thiago, 23 Nov). Smoothed, since a
	# tween on the idle step doesn't land evenly on physics steps.
	var moved := Vector2(before.x - _last_pos.x, before.z - _last_pos.z).length() / maxf(delta, 0.001)
	_last_pos = global_position
	if moved > 8.0:
		moved = 0.0  # (a teleport, not a walk)
	_tween_pace = lerpf(_tween_pace, moved, 0.35)
	figure.anim.speed_override = maxf(Vector2(real.x, real.z).length(), _tween_pace if _tween_pace > 0.15 else 0.0)
	if _scripted_to != Vector3.INF:
		flat = want  # (scripted: no easing in, it's a dash)
		velocity.x = flat.x
		velocity.z = flat.z
	if flat.length() > 0.3:
		var want_yaw := atan2(-flat.x, -flat.z)
		facing = lerp_angle(facing, want_yaw, 1.0 - exp(-15.0 * delta))
	figure.rotation.y = facing
	if is_leader:
		_record_trail()
		_update_spread(delta)
		pace = clampf(Vector2(velocity.x, velocity.z).length() / walk_speed, 0.0, 1.0)
	_idle(delta, want.length() > 0.05 or figure.anim.speed_override > 0.3)


## A scripted walk towards `to` (from here) that goes round anyone in the
## way (Thiago, 6 Dec: Albert walked through Wyr): someone standing within
## a step of the straight line, nearer than the end of it, pushes the walk
## aside, away from them. If it makes no headway for a moment with one of
## the party in the way, that one steps aside.


## Smoothly steps over small vertical lips (<= MAX_STEP_UP) when walking onto
## a connected ramp, bridge deck, or floor slab seam without climbing tall walls.
func _try_step_up(before: Vector3, flat_vel: Vector3, delta: float) -> void:
	var want_step := Vector2(flat_vel.x, flat_vel.z).length() * delta
	var got_step := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if got_step >= want_step * 0.72 and not is_on_wall():
		return
	var dir := Vector3(flat_vel.x, 0.0, flat_vel.z).normalized()
	var probe_dist := maxf(want_step + 0.14, 0.20)
	var xform := global_transform
	# 1. Ensure headroom above the walker for the step height.
	if test_move(xform, Vector3(0.0, MAX_STEP_UP, 0.0)):
		return
	var raised := xform.translated(Vector3(0.0, MAX_STEP_UP, 0.0))
	# 2. Check that moving forward at the raised height is unobstructed.
	if test_move(raised, dir * probe_dist):
		return
	# 3. Sweep down onto the elevated floor and verify it is a real step (not air or a wall).
	var fwd := raised.translated(dir * probe_dist)
	var col := KinematicCollision3D.new()
	if not test_move(fwd, Vector3(0.0, -MAX_STEP_UP - 0.05, 0.0), col):
		return
	if col.get_normal().y < cos(floor_max_angle):
		return
	var rise := MAX_STEP_UP + col.get_travel().y
	if rise <= 0.005 or rise > MAX_STEP_UP:
		return
	global_position = Vector3(before.x + dir.x * maxf(want_step, 0.06), before.y + rise + 0.01, before.z + dir.z * maxf(want_step, 0.06))


const CLEAR_GAP := 0.62
func _steer_clear(to: Vector3, speed: float, delta: float) -> Vector3:
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var push := Vector3.ZERO
	var blocker: FieldWalker = null
	for o in _others():
		var rel: Vector3 = (o as Node3D).global_position - global_position
		rel.y = 0.0
		var ahead := rel.dot(dir)
		var lateral := rel - dir * ahead
		var close := rel.length()
		if close < CLEAR_GAP:
			# Too close already: straight away from them.
			push -= rel.normalized() * (CLEAR_GAP - close) / CLEAR_GAP * 2.0
		if ahead <= 0.0 or ahead > minf(dist + 0.2, 2.2) or lateral.length() >= CLEAR_GAP + 0.1:
			continue
		var side := -lateral.normalized() if lateral.length() > 0.02 else Vector3(-dir.z, 0, dir.x)
		push += side * (1.0 - lateral.length() / (CLEAR_GAP + 0.1)) * 1.6
		if o is FieldWalker and ahead < 1.0:
			blocker = o
	var want := (dir + push)
	want = want.normalized() * speed if want.length() > 0.01 else Vector3.ZERO
	# Stuck (a wall on the way round): someone of the party steps aside.
	_clear_t += delta
	if _clear_t > 0.6:
		if blocker and _clear_from - dist < 0.1 and blocker._scripted_to == Vector3.INF:
			var away := blocker.global_position - global_position
			away.y = 0.0
			var aside := Vector3(-dir.z, 0, dir.x)
			if aside.dot(away) < 0.0:
				aside = -aside
			blocker.run_to(blocker.global_position + aside * 0.9, 2.5)
		_clear_t = 0.0
		_clear_from = dist
	return want
var _clear_t := 0.0
var _scripted_via: Array = []
var _clear_from := INF


## Everyone a scripted walk keeps clear of: the rest of the party and the
## room's people (not those lying down or hidden).
func _others() -> Array:
	var out: Array = []
	for n in get_parent().get_children():
		if n is FieldWalker and n != self and (n as FieldWalker).visible:
			out.append(n)
	for n in get_tree().get_nodes_in_group("people"):
		var c := n as Node3D
		if c.is_visible_in_tree() and not c.has_meta("lying") and c.global_position.distance_to(global_position) < 3.0:
			out.append(c)
	return out


## Standing about: now and then an idle pose; stopped the moment it moves.
## Not in scenes (frozen, scripted), mid-swing, with the sword out, or
## while something else is playing.
func _idle(delta: float, moving: bool) -> void:
	var held: bool = frozen or _scripted_to != Vector3.INF or swing_left > 0.0 or (idle_ok.is_valid() and not idle_ok.call())
	for m in ["drawing", "busy", "seated", "kneeling", "holding_arm", "lying"]:
		held = held or figure.has_meta(m)
	if moving or held:
		if IdlePoses.playing(figure):
			IdlePoses.stop(figure, 0.15 if moving else 0.3)
		_was_moving = true
		return
	if _was_moving:
		_was_moving = false
		idle_in = _idle_rng.randf_range(IDLE_FIRST.x, IDLE_FIRST.y)
	if IdlePoses.playing(figure):
		return
	idle_in -= delta
	if idle_in > 0.0:
		return
	idle_in = _idle_rng.randf_range(IDLE_EVERY.x, IDLE_EVERY.y)
	var drawn := figure.class_id == "knight" and not Actor.is_sheathed(figure)
	if figure.anim and figure.anim._seq.is_empty() and not drawn:
		IdlePoses.play_random(figure, _idle_rng)


## The facing direction on the floor.
func flat_forward() -> Vector3:
	return Vector3(-sin(facing), 0.0, -cos(facing))


func _leader_want() -> Vector3:
	var s := steer
	if s.length() > 1.0:
		s = s.normalized()
	return s * walk_speed


## Followers walk to the point of the leader's trail that is
## follow_distance behind the leader (measured along the trail), catching
## up a bit faster when they fall behind.
func _follower_want() -> Vector3:
	if leader == null:
		return Vector3.ZERO
	# Just placed (a room's entry, after a fight): stay put until the
	# leader sets off, then fall in from here; no sliding over to the line
	# on arrival (Thiago, 23 Nov).
	if hold_till_leader_moves:
		if Vector2(leader.velocity.x, leader.velocity.z).length() < 0.6:
			return Vector3.ZERO
		hold_till_leader_moves = false
	var target := leader.slot_point(slot) if leader.spread else trail_point(leader, follow_distance)
	var to := target - global_position
	to.y = 0.0
	var dist := to.length()
	_check_stuck(dist)
	if dist < 0.12:
		return Vector3.ZERO
	# The leader's own speed, plus a little more for every metre behind.
	var lead_speed := Vector2(leader.velocity.x, leader.velocity.z).length()
	var speed := minf(lead_speed + dist * 4.0, leader.walk_speed * 1.35)
	return to / dist * speed


## Stuck (Thiago, 6 Dec: one caught on the terrain): a follower that's
## made no headway to its place for STUCK_SECONDS while well behind it, or
## that's ended up very far from the leader, appears on the leader's trail
## just behind them instead.
const STUCK_SECONDS := 1.6
const STUCK_BEHIND := 1.5
const STUCK_FAR := 9.0
var _stuck_t := 0.0
var _stuck_best := INF
var _stuck_from := Vector3.INF
## How often it's been put back (tests read it).
var unstuck := 0
func _check_stuck(dist: float) -> void:
	if frozen or _scripted_to != Vector3.INF:
		_stuck_t = 0.0
		_stuck_best = INF
		return
	var far := global_position.distance_to(leader.global_position) > STUCK_FAR
	if dist < STUCK_BEHIND and not far:
		_stuck_t = 0.0
		_stuck_best = INF
		return
	# Headway: closer to its place, or simply moving (keeping pace with a
	# leader who's walking on isn't being stuck).
	if dist < _stuck_best - 0.25 or global_position.distance_to(_stuck_from) > 0.5:
		_stuck_best = dist
		_stuck_from = global_position
		_stuck_t = 0.0
	_stuck_t += get_physics_process_delta_time()
	if _stuck_t >= STUCK_SECONDS or far:
		var spot := trail_point(leader, minf(follow_distance, 1.2))
		spot.y = leader.global_position.y
		place(spot, leader.facing)
		_stuck_t = 0.0
		_stuck_best = INF
		unstuck += 1


## Formations (Thiago, 6 Dec): where there's room (a wide corridor, a
## room), the others walk spread out behind the leader instead of in single
## file: two, one back either side; three, a row behind. Narrow ways (or a
## wall where a place would be) and it's single file again.
## Leader: whether they're spread now, how many follow, which way "behind"
## is (the way it's been walking, smoothed).
var spread := false
var followers := 0
var _heading := Vector3(0, 0, -1)
var _spread_check := 0.0
var _spread_votes := 0
const SPREAD_EVERY := 0.2
const SPREAD_VOTES := 3  # checks in a row before switching (no flicker)
## Followers: their place in the formation (0 = the first behind).
var slot := 0


## Where follower `i`'s place is (leader).
func slot_point(i: int) -> Vector3:
	var off: Vector2 = slot_offset(i, followers)
	var back := -_heading
	var right := Vector3(-_heading.z, 0, _heading.x)
	return global_position + right * off.x + back * off.y


## A place's offset: [to the right, back] in metres.
static func slot_offset(i: int, count: int) -> Vector2:
	match count:
		1:
			return Vector2(0.0, 1.2)
		2:
			return Vector2(-1.0 if i == 0 else 1.0, 0.85)
		_:
			return Vector2((i - 1) * 1.2, 1.15)


## Leader: the heading, and whether there's room to spread out.
func _update_spread(delta: float) -> void:
	var moved := Vector3(velocity.x, 0, velocity.z)
	if moved.length() > 0.8:
		_heading = _heading.slerp(moved.normalized(), minf(delta * 5.0, 1.0)).normalized()
	_spread_check -= delta
	if followers < 1 or _spread_check > 0.0:
		return
	_spread_check = SPREAD_EVERY
	var room := has_room()
	if room == spread:
		_spread_votes = 0
		return
	_spread_votes += 1
	if _spread_votes >= SPREAD_VOTES:
		spread = room
		_spread_votes = 0


## Every place in the formation clear: a line of sight to it from the
## leader with a little to spare past it, and floor under it.
func has_room() -> bool:
	if not is_inside_tree():
		return false
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.8, 0)
	for i in followers:
		var p := slot_point(i) + Vector3(0, 0.8, 0)
		var past := from + (p - from) * (1.0 + 0.45 / maxf((p - from).length(), 0.1))
		var ray := PhysicsRayQueryParameters3D.create(from, past, 1)
		if not space.intersect_ray(ray).is_empty():
			return false
		var down := PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 2.0, 0), 1)
		var hit := space.intersect_ray(down)
		if hit.is_empty() or absf(Vector3(hit["position"]).y - global_position.y) > 0.5:
			return false
	return true


## The point on a leader's trail this many metres behind it.
static func trail_point(lead: FieldWalker, back: float) -> Vector3:
	var at := lead.global_position
	var left := back
	var i := lead.trail.size() - 1
	while i >= 0:
		var p: Vector3 = lead.trail[i]
		var step := Vector2(at.x - p.x, at.z - p.z).length()
		if step >= left:
			return at.lerp(p, left / maxf(step, 0.0001))
		left -= step
		at = p
		i -= 1
	return at


func _record_trail() -> void:
	if trail.is_empty():
		trail.append(global_position)
		return
	var last: Vector3 = trail[trail.size() - 1]
	if Vector2(global_position.x - last.x, global_position.z - last.z).length() >= TRAIL_STEP:
		trail.append(global_position)
		if trail.size() > TRAIL_MAX:
			trail.remove_at(0)
