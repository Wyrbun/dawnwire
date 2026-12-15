class_name FieldLadder
extends RefCounted
## Reusable vertical ladder for 3D fields and ruins. Procedurally builds
## rails, rungs, and a thin backing collider, and exposes bottom/top
## "talkable" triggers with examine = "Climb" ("{confirm}: Climb").

const POSE_KEYS := ["Chest", "ArmL", "ArmR", "ForearmL", "ForearmR", "LegL", "LegR", "ShinL", "ShinR"]
const RUNG_STEP := 0.34
const CLIMB_SPEED := 2.35
const RAIL_HALF_W := 0.28
## Delay between consecutive party members mounting the ladder (~2.5 rungs apart).
const FOLLOWER_STAGGER := 0.34

const PALETTES := {
	"steel": {"rail": Color(0.28, 0.30, 0.33), "rung": Color(0.42, 0.36, 0.30)},
	"wood": {"rail": Color(0.40, 0.27, 0.16), "rung": Color(0.50, 0.35, 0.20)},
}


## Builds a ladder rooted at `bottom` (in `parent`'s local space), rising
## `height` metres. `yaw` points OUTWARD from the ladder face (the side
## the player approaches from at the bottom; e.g. yaw = 0 faces +Z).
static func make(parent: Node3D, bottom: Vector3, height: float, yaw := 0.0,
		style := "steel", opts := {}) -> Node3D:
	var root := Props.node(parent, bottom, yaw)
	root.name = String(opts.get("name", "FieldLadder"))
	var pal: Dictionary = PALETTES.get(style, PALETTES["steel"])
	var rail_col: Color = pal["rail"]
	var rung_col: Color = pal["rung"]
	var top_ext := 0.35
	var full_h := height + top_ext

	# Side rails + evenly spaced rungs (local +Z is outward face).
	Props.box(root, Vector3(0.06, full_h, 0.06), Vector3(-RAIL_HALF_W, full_h * 0.5, 0.0), rail_col)
	Props.box(root, Vector3(0.06, full_h, 0.06), Vector3(RAIL_HALF_W, full_h * 0.5, 0.0), rail_col)
	var rungs := maxi(int(floor(height / RUNG_STEP)), 2)
	for i in range(1, rungs + 1):
		var ry := (float(i) - 0.35) * (height / float(rungs))
		Props.box(root, Vector3(RAIL_HALF_W * 2.0, 0.045, 0.045), Vector3(0.0, ry, 0.0), rung_col)

	# Thin static backing so walking beside the ladder doesn't clip through it.
	var body := StaticBody3D.new()
	body.name = "LadderBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(RAIL_HALF_W * 2.0 + 0.08, height, 0.14)
	col.shape = box
	col.position = Vector3(0.0, height * 0.5, -0.05)
	body.add_child(col)
	root.add_child(body)

	# Bottom & top interaction endpoints.
	var marker_y := float(opts.get("marker_y", 1.25))
	var bot_trig := Props.node(root, Vector3(0.0, 0.0, 0.62))
	bot_trig.name = "ClimbBottom"
	bot_trig.add_to_group("talkable")
	bot_trig.set_meta("examine", "Climb")
	bot_trig.set_meta("traverse", true)
	bot_trig.set_meta("marker_y", marker_y)
	bot_trig.set_meta("on_talk", func(f: FieldScene):
		await climb(f, root, height, true, opts))

	var top_trig := Props.node(root, Vector3(0.0, height, -0.62))
	top_trig.name = "ClimbTop"
	top_trig.add_to_group("talkable")
	top_trig.set_meta("examine", "Climb")
	top_trig.set_meta("traverse", true)
	top_trig.set_meta("marker_y", marker_y)
	top_trig.set_meta("on_talk", func(f: FieldScene):
		await climb(f, root, height, false, opts))

	root.set_meta("trigger_bottom", bot_trig)
	root.set_meta("trigger_top", top_trig)
	return root


## Climbs the ladder up (`going_up = true`) or down (`going_up = false`).
## Followers mount in a staggered column right behind Wyr with the full climbing
## animation; Wyr regains control as soon as Wyr dismounts while any trailing
## followers finish climbing onto floor-verified fan spots asynchronously.
static func climb(f: FieldScene, root: Node3D, height: float,
		going_up: bool, opts := {}) -> void:
	if f == null or f.leader == null or not is_instance_valid(root):
		return
	var w: FieldWalker = f.leader
	if w.traversing:
		return
	var out := (root.global_basis * Vector3(0, 0, 1))
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3(0, 0, 1)
	# Facing into the rungs (-out): FieldWalker forward is (-sin(f), 0, -cos(f)).
	var climb_face := atan2(out.x, out.z)
	var end_face := climb_face if going_up else atan2(-out.x, -out.z)

	var rung_bot := root.to_global(Vector3(0.0, 0.12, 0.34))
	var rung_top := root.to_global(Vector3(0.0, maxf(height - 0.15, 0.2), 0.34))
	var land_top := root.to_global(Vector3(0.0, height, -0.78))
	var land_bot := root.to_global(Vector3(0.0, 0.0, 0.78))

	var entry := rung_bot if going_up else rung_top
	var finish := rung_top if going_up else rung_bot
	var dest := land_top if going_up else land_bot

	var rungs := maxi(int(round(height / RUNG_STEP)), 2)
	var secs := maxf(height / CLIMB_SPEED, 0.45)

	# Pre-compute floor-verified fan spots on the landing so up to 4 party members
	# spread cleanly without overlapping or stepping back off the ladder lip.
	var taken: Array[Vector3] = [dest]
	var follower_spots: Array[Vector3] = []
	for i in range(1, f.party.size()):
		var spot := FieldLedge.safe_follower_spot(f, dest, end_face, i, taken)
		taken.append(spot)
		follower_spots.append(spot)

	# Launch followers right behind Wyr in a staggered column (non-blocking for
	# Wyr's dismount so 3-4 member parties never feel sluggish on ladders).
	for i in range(1, f.party.size()):
		var fw: FieldWalker = f.party[i]
		if is_instance_valid(fw) and not fw.traversing:
			_climb_follower_async(f, fw, entry, finish, follower_spots[i - 1],
					climb_face, end_face, rungs, secs, FOLLOWER_STAGGER * float(i))

	await _climb_walker(w, entry, finish, dest, climb_face, end_face, rungs, secs, 0.7)
	if not is_instance_valid(w):
		return
	if not follower_spots.is_empty():
		w.lay_trail_through([follower_spots[0], w.global_position])

	var cb = opts.get("on_finish", Callable())
	if cb is Callable and (cb as Callable).is_valid():
		await (cb as Callable).call(f, going_up)


static func _climb_follower_async(f: FieldScene, fw: FieldWalker, entry: Vector3,
		finish: Vector3, spot: Vector3, climb_face: float, end_face: float,
		rungs: int, secs: float, delay: float) -> void:
	var saved_layer := fw.collision_layer
	var saved_mask := fw.collision_mask
	fw.traversing = true
	fw.collision_layer = 0
	fw.collision_mask = 0
	var tree := fw.get_tree()
	if tree == null:
		fw.collision_layer = saved_layer
		fw.collision_mask = saved_mask
		fw.traversing = false
		return
	# Gently glide toward the ladder base during the stagger window so the follower
	# steps up to the rungs right behind the person ahead of them.
	var approach := Vector3(entry.x, fw.global_position.y, entry.z)
	var app_tw := fw.create_tween()
	app_tw.tween_property(fw, "global_position", approach, delay).set_trans(Tween.TRANS_SINE)
	await app_tw.finished
	if not is_instance_valid(fw) or not fw.is_inside_tree():
		return
	await _climb_walker(fw, entry, finish, spot, climb_face, end_face, rungs, secs, 0.42, saved_layer, saved_mask)
	if is_instance_valid(fw) and is_instance_valid(f) and is_instance_valid(f.leader):
		# Let the follower fall into Wyr's trail naturally if Wyr already walked on.
		fw.hold_till_leader_moves = false


static func _climb_walker(w: FieldWalker, entry: Vector3, finish: Vector3, dest: Vector3,
		climb_face: float, end_face: float, rungs: int, secs: float, step_vol: float,
		restore_layer := -1, restore_mask := -1) -> void:
	var saved_layer := w.collision_layer if restore_layer < 0 else restore_layer
	var saved_mask := w.collision_mask if restore_mask < 0 else restore_mask
	w.traversing = true
	w.collision_layer = 0
	w.collision_mask = 0
	w.facing = climb_face
	if w.figure:
		w.figure.rotation.y = climb_face

	# Step onto the rungs while keeping the character squarely facing the ladder.
	var mount := w.create_tween()
	mount.tween_property(w, "global_position", entry, 0.16).set_trans(Tween.TRANS_SINE)
	await mount.finished
	if not is_instance_valid(w):
		return
	w.facing = climb_face
	if w.figure:
		w.figure.rotation.y = climb_face

	# Climb rung by rung with alternating limbs and rung footsteps.
	var last_rung := [-1]
	var tw := w.create_tween()
	tw.tween_method(func(t: float):
		if not is_instance_valid(w):
			return
		w.global_position = entry.lerp(finish, t)
		w.facing = climb_face
		if w.figure:
			w.figure.rotation.y = climb_face
		var cycle := t * float(rungs)
		var rung_idx := int(floor(cycle))
		if rung_idx != last_rung[0]:
			last_rung[0] = rung_idx
			Footsteps.step(w, step_vol, 0.9)
		var s := sin(cycle * PI)
		_set_pose(w, {
			"Chest": Vector3(6, 0, 0),
			"ArmL": Vector3(-115.0 + s * 32.0, 0, 10),
			"ArmR": Vector3(-115.0 - s * 32.0, 0, -10),
			"ForearmL": Vector3(-42.0 - s * 14.0, 0, 0),
			"ForearmR": Vector3(-42.0 + s * 14.0, 0, 0),
			"LegL": Vector3(-28.0 - s * 22.0, 0, 0),
			"LegR": Vector3(-28.0 + s * 22.0, 0, 0),
			"ShinL": Vector3(44.0 + s * 22.0, 0, 0),
			"ShinR": Vector3(44.0 - s * 22.0, 0, 0),
		}), 0.0, 1.0, secs)
	await tw.finished
	if not is_instance_valid(w):
		return

	# Step cleanly onto the top/bottom landing.
	_clear_pose(w)
	var dismount := w.create_tween()
	dismount.tween_property(w, "global_position", dest, 0.18).set_trans(Tween.TRANS_SINE)
	await dismount.finished
	if not is_instance_valid(w):
		return
	Footsteps.step(w, step_vol + 0.25)

	w.collision_layer = saved_layer
	w.collision_mask = saved_mask
	w.place(dest, end_face)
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
