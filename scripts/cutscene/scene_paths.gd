class_name ScenePaths
## Walking paths in scenes that don't go through anyone (Thiago, 6 Dec:
## "always check if a character's pathing will collide with another and
## avoid it; if not possible, have the character move out of the way").
##
## A mover: {"from": Vector3, "points": [Vector3, ...], "speed": m/s,
## "delay": seconds before it sets off}. plan() plays everyone's walk
## forward in small steps; where two come closer than GAP (or one walks into
## someone standing still), the one that gives way (the later in the list;
## always the walker, never someone standing) goes round: a corner beside
## the other, on the side away from them, if the room has floor there
## (`free`). With no room either side it waits for the other to pass; and
## someone standing in the way with no room round them steps aside
## (returned, for the scene to move them).

## Closest two people may come, centre to centre (metres).
const GAP := 0.62
const STEP := 0.05
const TRIES := 10


## Where a mover is `t` seconds in.
static func position_at(m: Dictionary, t: float) -> Vector3:
	var at: Vector3 = m["from"]
	var left := t - float(m.get("delay", 0.0))
	if left <= 0.0:
		return at
	var speed := maxf(float(m["speed"]), 0.01)
	for p in m["points"]:
		var to: Vector3 = p
		var leg := Vector2(to.x - at.x, to.z - at.z).length()
		var need := leg / speed
		if left < need:
			return at.lerp(to, left / maxf(need, 0.0001))
		left -= need
		at = to
	return at


## How long a mover takes, its wait included.
static func duration(m: Dictionary) -> float:
	var at: Vector3 = m["from"]
	var total := 0.0
	for p in m["points"]:
		total += Vector2(Vector3(p).x - at.x, Vector3(p).z - at.z).length()
		at = p
	return float(m.get("delay", 0.0)) + total / maxf(float(m["speed"]), 0.01)


## The closest two people come over everyone's walk: [distance, time,
## mover index, other (a mover index, or -1 - the index of someone
## standing)].
static func closest(movers: Array, still: Array) -> Array:
	var end := 0.0
	for m in movers:
		end = maxf(end, duration(m))
	var best := [INF, 0.0, -1, -1]
	var t := 0.0
	while t <= end + STEP:
		var at: Array = []
		for m in movers:
			at.append(position_at(m, t))
		for i in movers.size():
			var a: Vector3 = at[i]
			for j in range(i + 1, movers.size()):
				var d := Vector2(a.x - at[j].x, a.z - at[j].z).length()
				if d < best[0] and not _both_arrived(movers, i, j, t):
					best = [d, t, j, i]  # (the later one gives way)
			for k in still.size():
				var s: Vector3 = still[k]
				var d2 := Vector2(a.x - s.x, a.z - s.z).length()
				# (Someone walking up to a person stands near them: only the
				# way there counts, not where they stop.)
				if d2 < best[0] and t < duration(movers[i]) - 0.05:
					best = [d2, t, i, -1 - k]
		t += STEP
	return best


static func _both_arrived(movers: Array, i: int, j: int, t: float) -> bool:
	return t >= duration(movers[i]) and t >= duration(movers[j])


## Makes everyone's walk clear of everyone else (see the top). `free`:
## whether a spot has floor to stand on (a Callable taking a Vector3; none:
## everywhere). Returns the people standing who have to step aside:
## [[index in `still`, where to], ...].
static func plan(movers: Array, still: Array = [], free := Callable()) -> Array:
	var aside: Array = []
	for _i in TRIES:
		var c := closest(movers, still)
		if float(c[0]) >= GAP or int(c[2]) < 0:
			break
		var before_d: float = float(c[0])
		var t: float = float(c[1])
		var mi: int = int(c[2])
		var other_idx: int = int(c[3])
		var m: Dictionary = movers[mi]
		# If this mover is still sitting on its start delay while another mover walks
		# right into it (e.g. a follower standing ahead when the party turns back),
		# try starting immediately so it steps out of the way instead of zig-zagging.
		var cur_delay := float(m.get("delay", 0.0))
		if other_idx >= 0 and cur_delay > 0.0 and t <= cur_delay + 0.3:
			m["delay"] = 0.0
			if float(closest(movers, still)[0]) > before_d + 0.05:
				continue
			m["delay"] = cur_delay
		var other: Vector3 = position_at(movers[other_idx], t) if other_idx >= 0 else Vector3(still[-1 - other_idx])
		if _detour(m, t, other, free, still, movers, mi, before_d):
			continue
		if other_idx >= 0:
			# Nowhere to go round cleanly: wait for the other to go by.
			m["delay"] = float(m.get("delay", 0.0)) + 0.4
			continue
		# Someone standing, no room round them: they step aside.
		var k: int = -1 - other_idx
		var away := _side(m, t, other) * (GAP + 0.3)
		var spot: Vector3 = other + away
		if free.is_valid() and not free.call(spot):
			spot = other - away
		still[k] = spot
		aside.append([k, spot])
	for m_dict in movers:
		(m_dict as Dictionary).erase("_detours")
	return aside


## Which way is "aside" from a mover's walk at `t`, away from `other`.
static func _side(m: Dictionary, t: float, other: Vector3) -> Vector3:
	var a := position_at(m, maxf(t - 0.1, 0.0))
	var b := position_at(m, t + 0.1)
	var dir := Vector3(b.x - a.x, 0, b.z - a.z)
	if dir.length() < 0.001:
		dir = Vector3(other.x - a.x, 0, other.z - a.z)
	dir = dir.normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var here := position_at(m, t)
	if side.dot(Vector3(here.x - other.x, 0, here.z - other.z)) < 0.0:
		side = -side
	return side


## A corner round `other` into the mover's points, at the leg it's on at
## `t`: the shortest of a few, either side and further out, whose two legs
## keep clear of everyone standing (`still`) and have floor (`free`).
## False if there's none.
static func _detour(m: Dictionary, t: float, other: Vector3, free: Callable,
		still: Array = [], movers: Array = [], mi := -1, before_d := 0.0) -> bool:
	# Cap detours per mover so a tight pass never piles up side-to-side zig-zags.
	if int(m.get("_detours", 0)) >= 2:
		return false
	var side := _side(m, t, other)
	# The leg it's on at t.
	var left := t - float(m.get("delay", 0.0))
	var at: Vector3 = m["from"]
	var leg_i := 0
	var points: Array = m["points"]
	for p in points:
		var need := Vector2(Vector3(p).x - at.x, Vector3(p).z - at.z).length() / maxf(float(m["speed"]), 0.01)
		if left < need:
			break
		left -= need
		at = p
		leg_i += 1
	if leg_i >= points.size():
		return false  # (already there: someone's walking into it)
	var prev: Vector3 = m["from"] if leg_i == 0 else points[leg_i - 1]
	var next: Vector3 = points[leg_i]
	# Never place a detour corner on top of another mover's stopping destination.
	var other_ends: Array[Vector3] = []
	for k in movers.size():
		if k == mi:
			continue
		var k_pts: Array = (movers[k] as Dictionary)["points"]
		if not k_pts.is_empty():
			other_ends.append(Vector3(k_pts[k_pts.size() - 1]))
	var best := Vector3.INF
	var best_clear := false
	var best_score := -INF
	for out in [GAP + 0.25, GAP + 0.6, GAP + 1.0, GAP + 1.5]:
		for s in [side, -side]:
			var corner: Vector3 = other + s * out
			corner.y = next.y
			if Vector2(corner.x - next.x, corner.z - next.z).length() < GAP:
				continue  # (round them to where they're going: no good)
			var hits_end := false
			for oe in other_ends:
				if Vector2(corner.x - oe.x, corner.z - oe.z).length() < GAP + 0.05:
					hits_end = true
					break
			if hits_end:
				continue
			if free.is_valid() and not free.call(corner):
				continue
			if not _leg_clear(prev, corner, still, next) or not _leg_clear(corner, next, still, next):
				continue
			var clears := true
			var after_d := GAP
			if not movers.is_empty():
				points.insert(leg_i, corner)
				after_d = float(closest(movers, still)[0])
				points.remove_at(leg_i)
				clears = after_d >= GAP - 0.01
				if not clears and after_d <= before_d + 0.05:
					continue
			var length := prev.distance_to(corner) + corner.distance_to(next)
			var score := (1000.0 - length) if clears else (after_d * 100.0 - length * 0.5)
			if (clears and not best_clear) or (clears == best_clear and score > best_score):
				best_clear = clears
				best_score = score
				best = corner
		if best_clear:
			break
	if best == Vector3.INF:
		return false
	points.insert(leg_i, best)
	m["_detours"] = int(m.get("_detours", 0)) + 1
	return true


## A straight leg keeps GAP from everyone standing (but someone right by
## where the walk ends doesn't count: walking up to them).
static func _leg_clear(a: Vector3, b: Vector3, still: Array, end: Vector3) -> bool:
	for p in still:
		var q: Vector3 = p
		if Vector2(q.x - end.x, q.z - end.z).length() < GAP + 0.3:
			continue
		var c := Geometry3D.get_closest_point_to_segment(Vector3(q.x, a.y, q.z), a, Vector3(b.x, a.y, b.z))
		if Vector2(c.x - q.x, c.z - q.z).length() < GAP - 0.01:
			return false
	return true


## Walks something along a planned mover with one tween: a FieldWalker
## (its facing turned leg by leg) or any other Node3D (turned on Y).
## Returns the tween.
## Stops any active ScenePaths movement or turn tween on `node`.
static func stop(node: Node3D) -> void:
	if node == null or not is_instance_valid(node):
		return
	for meta_key: String in ["_scene_path_tween", "_scene_turn_tween"]:
		if node.has_meta(meta_key):
			var tw: Variant = node.get_meta(meta_key)
			if tw is Tween and (tw as Tween).is_valid():
				(tw as Tween).kill()
			node.remove_meta(meta_key)


static func run(node: Node3D, m: Dictionary) -> Tween:
	stop(node)
	var tween := node.create_tween()
	node.set_meta("_scene_path_tween", tween)
	if float(m.get("delay", 0.0)) > 0.0:
		tween.tween_interval(float(m["delay"]))
	var at: Vector3 = m["from"]
	for p in m["points"]:
		var to: Vector3 = p
		var leg := Vector3(to.x - at.x, 0, to.z - at.z)
		if leg.length() < 0.02:
			continue
		var yaw := atan2(-leg.x, -leg.z)
		var leg_t := leg.length() / maxf(float(m["speed"]), 0.01)
		tween.tween_callback(func():
			if not is_instance_valid(node):
				return
			var cur := (node as FieldWalker).facing if node is FieldWalker else node.rotation.y
			var dy := wrapf(yaw - cur, -PI, PI)
			if absf(dy) <= 0.02:
				return
			var turn_t := clampf(absf(dy) / 8.0, 0.08, minf(0.24, maxf(leg_t * 0.45, 0.08)))
			if node.has_meta("_scene_turn_tween"):
				var old_rt: Variant = node.get_meta("_scene_turn_tween")
				if old_rt is Tween and (old_rt as Tween).is_valid():
					(old_rt as Tween).kill()
			var rt := node.create_tween()
			node.set_meta("_scene_turn_tween", rt)
			if node is FieldWalker:
				rt.tween_property(node, "facing", cur + dy, turn_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			else:
				rt.tween_property(node, "rotation:y", cur + dy, turn_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT))
		tween.tween_property(node, "global_position", to, leg_t)
		at = to
	# (Already there: an empty tween is an engine error, and anyone waiting
	# on it still needs it to finish. Found by the whole-Prologue run.)
	tween.tween_interval(0.0)
	return tween
