class_name FieldLedge
extends RefCounted
## Contextual ledge jump for 3D fields (two-way hops across low walls/gaps
## and one-way drop-downs from higher terraces). Registers as a "talkable"
## with examine = "Jump" so FieldScene displays "{confirm}: Jump".

const POSE_KEYS := ["Chest", "ArmL", "ArmR", "ForearmL", "ForearmR", "LegL", "LegR", "ShinL", "ShinR"]
const STRIP_COLOR := Color(0.76, 0.72, 0.62)
const STRIP_ACCENT := Color(0.86, 0.74, 0.42)


## Adds a jumpable ledge between world/parent-local points `a` and `b`.
## If `two_way` is false, only `a -> b` is offered (a one-way drop-down).
## Optional `opts`:
##   "marker_y": float (default 1.2)
##   "visual": bool (default true — draws a subtle chipped-stone edge strip)
##   "on_land": Callable(field: FieldScene, to_b: bool)
static func make(parent: Node3D, a: Vector3, b: Vector3, two_way := true,
		arc_height := 0.9, opts := {}) -> Node3D:
	var root := Props.node(parent)
	root.name = String(opts.get("name", "FieldLedge"))
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var yaw := rad_to_deg(atan2(flat.x, flat.z)) if flat.length() > 0.01 else 0.0
	var show_visual: bool = opts.get("visual", true)
	var trig_a := _endpoint(root, "JumpA", a, b, yaw, arc_height, true, show_visual, opts)
	root.set_meta("trigger_a", trig_a)
	if two_way:
		var trig_b := _endpoint(root, "JumpB", b, a, yaw + 180.0, arc_height, false, show_visual, opts)
		root.set_meta("trigger_b", trig_b)
	return root


static func _endpoint(root: Node3D, node_name: String, from_pos: Vector3, to_pos: Vector3,
		yaw: float, arc_height: float, to_b: bool, show_visual: bool, opts: Dictionary) -> Node3D:
	var trig := Props.node(root, from_pos, yaw)
	trig.name = node_name
	trig.add_to_group("talkable")
	trig.set_meta("examine", "Jump")
	trig.set_meta("traverse", true)
	trig.set_meta("marker_y", float(opts.get("marker_y", 1.2)))
	if show_visual:
		# Subtle pale-stone lip + worn paint stripe on the takeoff edge.
		Props.box(trig, Vector3(1.1, 0.05, 0.24), Vector3(0.0, 0.025, 0.22), STRIP_COLOR)
		Props.box(trig, Vector3(0.42, 0.055, 0.08), Vector3(0.0, 0.03, 0.28), STRIP_ACCENT)
	trig.set_meta("on_talk", func(f: FieldScene):
		var world_from := root.to_global(from_pos)
		var world_to := root.to_global(to_pos)
		await hop(f, world_from, world_to, arc_height, to_b, opts))
	return trig


## Executes a parabolic hop for the leader (and any followers behind them).
static func hop(f: FieldScene, from_at: Vector3, to_at: Vector3,
		arc_height := 0.9, to_b := true, opts := {}) -> void:
	if f == null or f.leader == null:
		return
	var flat := Vector3(to_at.x - from_at.x, 0.0, to_at.z - from_at.z)
	var face := atan2(-flat.x, -flat.z) if flat.length() > 0.01 else f.leader.facing
	await _hop_walker(f, f.leader, to_at, face, arc_height)
	# Keep any followers from being stranded—or dropped off the back edge of a narrow ledge.
	if f.party.size() > 1:
		var taken: Array[Vector3] = [to_at]
		var last_safe := to_at
		for i in range(1, f.party.size()):
			var w: FieldWalker = f.party[i]
			if not is_instance_valid(w):
				continue
			var land := safe_follower_spot(f, to_at, face, i, taken)
			taken.append(land)
			last_safe = land
			await _hop_walker(f, w, land, face, arc_height * 0.9)
		# Lay the trail strictly between verified on-platform points (never backwards off the gap).
		f.leader.lay_trail_through([last_safe, f.leader.global_position])
	var cb = opts.get("on_land", Callable())
	if cb is Callable and (cb as Callable).is_valid():
		await (cb as Callable).call(f, to_b)


## Finds a floor-verified spot on the same elevation near `anchor` so a
## follower never lands in mid-air past the lip of a narrow platform/ledge.
## When `taken` is provided (for 2–4 member parties), picks a compact fan spot
## separated from already-placed party members, falling back to a tight tuck
## on `anchor` only when the platform is genuinely too narrow.
static func safe_follower_spot(f: FieldScene, anchor: Vector3, face: float, idx: int,
		taken: Array[Vector3] = []) -> Vector3:
	var fwd := Vector3(-sin(face), 0.0, -cos(face))
	var side := Vector3(cos(face), 0.0, -sin(face))
	var back := -fwd
	var sign_pref := 1.0 if idx % 2 == 1 else -1.0
	var candidates: Array[Vector3] = [
		anchor + side * (0.50 * sign_pref),
		anchor - side * (0.50 * sign_pref),
		anchor + fwd * 0.48 + side * (0.42 * sign_pref),
		anchor + fwd * 0.48 - side * (0.42 * sign_pref),
		anchor + fwd * 0.56,
		anchor + side * (0.92 * sign_pref),
		anchor - side * (0.92 * sign_pref),
		anchor + fwd * 0.90 + side * (0.45 * sign_pref),
		anchor + fwd * 0.90 - side * (0.45 * sign_pref),
		anchor + back * 0.46 + side * (0.42 * sign_pref),
		anchor + back * 0.46 - side * (0.42 * sign_pref),
		anchor + back * 0.48,
	]
	var world := f.get_world_3d()
	if world == null:
		return anchor
	var space := world.direct_space_state
	var exclude: Array[RID] = []
	for pw in f.party:
		if is_instance_valid(pw):
			exclude.append(pw.get_rid())
	var valid_spots: Array[Vector3] = []
	for cand in candidates:
		var q := PhysicsRayQueryParameters3D.create(cand + Vector3(0.0, 0.9, 0.0), cand + Vector3(0.0, -0.45, 0.0))
		q.exclude = exclude
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var hy := float(Vector3(hit["position"]).y)
		if absf(hy - anchor.y) > 0.35:
			continue
		var spot := Vector3(cand.x, hy, cand.z)
		valid_spots.append(spot)
		var clear := true
		for t in taken:
			if Vector2(spot.x - t.x, spot.z - t.z).length() < 0.42:
				clear = false
				break
		if clear:
			return spot
	# Ultra-tight ledge fallback: tuck neatly beside anchor on verified floor.
	if not valid_spots.is_empty():
		return valid_spots[mini(idx - 1, valid_spots.size() - 1)]
	return anchor


static func _hop_walker(f: FieldScene, w: FieldWalker, dest: Vector3,
		face: float, arc_height: float) -> void:
	var start := w.global_position
	var saved_layer := w.collision_layer
	var saved_mask := w.collision_mask
	w.traversing = true
	w.collision_layer = 0
	w.collision_mask = 0
	w.facing = face
	if w.figure:
		w.figure.rotation.y = face

	# Brief crouch anticipation.
	_set_pose(w, {
		"Chest": Vector3(14, 0, 0),
		"LegL": Vector3(-24, 0, 0), "LegR": Vector3(-24, 0, 0),
		"ShinL": Vector3(36, 0, 0), "ShinR": Vector3(36, 0, 0),
		"ArmL": Vector3(18, 0, 8), "ArmR": Vector3(18, 0, -8),
	})
	await f.get_tree().create_timer(0.08).timeout
	if not is_instance_valid(w):
		return

	# Launch into parabolic arc.
	Footsteps.step(w, 0.85)
	_set_pose(w, {
		"Chest": Vector3(8, 0, 0),
		"LegL": Vector3(-34, 0, 0), "ShinL": Vector3(44, 0, 0),
		"LegR": Vector3(18, 0, 0), "ShinR": Vector3(26, 0, 0),
		"ArmL": Vector3(-32, 0, 16), "ArmR": Vector3(-32, 0, -16),
		"ForearmL": Vector3(-24, 0, 0), "ForearmR": Vector3(-24, 0, 0),
	})
	var flat_dist := Vector2(dest.x - start.x, dest.z - start.z).length()
	var drop := maxf(start.y - dest.y, 0.0)
	var peak := maxf(arc_height, 0.35 + drop * 0.15)
	var secs := clampf(0.30 + flat_dist * 0.045 + drop * 0.03, 0.34, 0.56)
	var tw := w.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(w):
			return
		var p := start.lerp(dest, t)
		p.y += sin(t * PI) * peak
		w.global_position = p, 0.0, 1.0, secs)
	await tw.finished
	if not is_instance_valid(w):
		return

	# Landing settle.
	Footsteps.step(w, 1.2)
	_set_pose(w, {
		"Chest": Vector3(12, 0, 0),
		"LegL": Vector3(-18, 0, 0), "LegR": Vector3(-18, 0, 0),
		"ShinL": Vector3(28, 0, 0), "ShinR": Vector3(28, 0, 0),
	})
	await f.get_tree().create_timer(0.07).timeout
	if not is_instance_valid(w):
		return

	_clear_pose(w)
	w.collision_layer = saved_layer
	w.collision_mask = saved_mask
	w.place(dest, face)
	w.traversing = false


static func _set_pose(w: FieldWalker, pose: Dictionary) -> void:
	if w.figure == null or w.figure.anim == null:
		return
	for k in POSE_KEYS:
		if pose.has(k):
			w.figure.anim.extra[k] = pose[k]
		else:
			w.figure.anim.extra.erase(k)


static func _clear_pose(w: FieldWalker) -> void:
	if w.figure == null or w.figure.anim == null:
		return
	for k in POSE_KEYS:
		w.figure.anim.extra.erase(k)
