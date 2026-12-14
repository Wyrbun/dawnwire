class_name FieldLadder
extends RefCounted
## Reusable vertical ladder for 3D fields and ruins. Procedurally builds
## rails, rungs, and a thin backing collider, and exposes bottom/top
## "talkable" triggers with examine = "Climb" ("{confirm}: Climb").

const POSE_KEYS := ["Chest", "ArmL", "ArmR", "ForearmL", "ForearmR", "LegL", "LegR", "ShinL", "ShinR"]
const RUNG_STEP := 0.34
const CLIMB_SPEED := 2.35
const RAIL_HALF_W := 0.28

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
static func climb(f: FieldScene, root: Node3D, height: float,
		going_up: bool, opts := {}) -> void:
	if f == null or f.leader == null or not is_instance_valid(root):
		return
	var w: FieldWalker = f.leader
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

	var saved_layer := w.collision_layer
	var saved_mask := w.collision_mask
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
	var rungs := maxi(int(round(height / RUNG_STEP)), 2)
	var secs := maxf(height / CLIMB_SPEED, 0.45)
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
			Footsteps.step(w, 0.7, 0.9)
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
	Footsteps.step(w, 0.95)

	w.collision_layer = saved_layer
	w.collision_mask = saved_mask
	w.place(dest, end_face)
	w.traversing = false

	# Keep any followers safely on the landing floor (never pushed back off the ladder edge).
	if f.party.size() > 1:
		var last_safe := dest
		for i in range(1, f.party.size()):
			var fw: FieldWalker = f.party[i]
			if is_instance_valid(fw):
				var spot := FieldLedge.safe_follower_spot(f, dest, end_face, i)
				last_safe = spot
				fw.place(spot, end_face)
		w.lay_trail_through([last_safe, w.global_position])

	var cb = opts.get("on_finish", Callable())
	if cb is Callable and (cb as Callable).is_valid():
		await (cb as Callable).call(f, going_up)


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
