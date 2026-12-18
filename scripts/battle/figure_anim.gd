class_name FigureAnim
extends Node
## Animates a figure (Figure for the party, EnemyFigure for the enemies) by
## turning its joints: Head, ArmL, ArmR, LegL, LegR and Tail under the Body
## (four-legged figures add LegBL, LegBR and WingL, WingR; a held weapon
## can turn at the wrist: WeapR, WeapL), plus a lean and a step of the Body
## itself. All in code, smooth, no rig.
##
## The figure's style (meta "figure_style") changes the idle and the moves:
## "biped", "quad" (walks on four legs, flaps its wings, bites), "float"
## (bobs in the air, darts at you) and "wall" (Gale Maw: breathes, leans).
## Enemies also wind up while they prepare a skill, or raise a guard while
## they hold a Defense or Counter stance.
##
## Always on: breathing (idle) and a walk cycle that follows how fast the
## fighter actually moves. On top, one action at a time, started with
## play(): "attack" (each hit; the class decides the swing, the move can
## make it a kick), "hit" / "hit_heavy", "defend", "parry", "cast",
## "item", "victory" (held until something else plays).
##
## Poses are joint offsets in degrees ({"ArmR": Vector3(-80, 0, 0)}), plus
## "lean" (the Body's turn, degrees) and "step" (the Body moved, metres;
## -Z is forward). X turns: negative swings an arm or leg forward and up,
## and tips a head or the body back; positive tips them forward.

var fighter: Combatant
var body: Node3D
var joints := {}
var rest := {}
var rest_pos := {}
var body_rest := Vector3.ZERO

var _time := 0.0
var _walk_phase := 0.0
var _walk := 0.0
var _run := 0.0
var _armed_w := 0.0
## Set by BattleArena when this party member is actively selecting an attack
## (Grandia 2-style tense, coiled battle-ready stance).
var attack_ready := false
var _ready_stance_w := 0.0
var _turn_yaw := 0.0
var _turn_bank := 0.0
var _pose_now: Dictionary = {}
var _pose_ready := false
## Lying or sitting (Actor.lie / Actor.sit): no walking swing of the arms
## and legs even if the body is moved, and the arms keep still (no standing
## sway), Thiago 5 Dec.
var still := false
var _last_pos := Vector3.ZERO
var _last_yaw := 0.0
var _pony: Node3D = null
var _pony_tip: Node3D = null
var _pony_rest := Vector3.ZERO
var _pony_tip_rest := Vector3.ZERO
var _pony_rot := Vector3.ZERO
var _pony_vel := Vector3.ZERO
var _pony_tip_rot := Vector3.ZERO
var _pony_tip_vel := Vector3.ZERO
## Set by things that move their fighter on physics ticks (the field): its
## real speed in m/s, so the walk cycle doesn't fade out when the screen
## draws faster than physics runs (most frames would show no movement).
## -1: measure the speed from the movement (fights).
var speed_override := -1.0
## Extra turns added on top of every pose (cutscenes: a head turned to look
## at someone, set by Face). Joint -> degrees, in the poses' convention.
var extra := {}
## What of `extra` is showing now: held poses (sitting, kneeling, an arm
## held) ease in and out rather than snapping (Thiago, 29 Nov: cutscene
## sweep). A figure that's only just been made takes them at once (set up
## sitting, it's sitting when the scene opens), as does snap_extra().
var _extra_now := {}
const EXTRA_RATE := 7.0
var _action := ""
var _action_t := 0.0
var _action_len := 0.0
var _wind := {}
var _strike := {}
var _side := 1.0  # alternates for two-handed classes (Assassin, Monk)
var _style := "biped"
var _ready_w := 0.0  # enemies: how far into the wind-up / guard pose
var _fly_from := Vector3.ZERO  # fly_in(): where it came from (world)
var _fly_t := -1.0
const FLY_SECONDS := 0.6

# Move sequences (MoveAnims): the one playing, where it is, the pose it
# started from, whether it waits at the impact for the hit (anticipation),
# and what's queued after it (AI turns land every hit at once).
var _seq := {}
var _seq_key := ""
var _seq_t := 0.0
var _seq_from := {}
var _seq_hold := false
var _seq_hold_left := 0.0
var _seq_pose_now := {}
var _queue: Array = []
var _gap := 0.0  # metres to the target's edge, for dashes
var _seq_speed := 1.0  # >1: a follow-through squeezed to fit before the next hit
var _built := false  # started early: the build-up pose comes first
var _build_from := -0.3  # where the build-up began (negative sequence time)
var _pending: Array = []  # [seq, key, gap, seconds until its hit]
var _trails: Array[WeaponTrail] = []
var _ghost_left := 0.0
# Enchant: a few faint motes in the element's colour at each weapon tip.
var _enchant_motes: Array[CPUParticles3D] = []
var _enchant_element := ""
## Orbiting golden dizzy stars shown above a knocked-down or stunned party member.
var _dizzy_ring: Node3D = null
var _dizzy_t := 0.0
const GHOST_EVERY := 0.05
## Rapid punches on top of whatever else plays (Tortoise Special's taps):
## each arm's punch time, -1 when it's back in guard.
var _flurry := {"ArmL": -1.0, "ArmR": -1.0}
var _flurry_next := "ArmR"
const FLURRY_PUNCH := 0.13


## The joints it turns, where a figure has them (Chest: the upper body at
## the waist; ForearmL/R at the elbows, ShinL/R at the knees).
const JOINTS := ["Head", "ArmL", "ArmR", "LegL", "LegR", "Tail", "LegBL", "LegBR", "WingL", "WingR", "WeapR", "WeapL",
		"Chest", "ForearmL", "ForearmR", "ShinL", "ShinR"]


## Scans `body` for all known rig joints and records their rest rotations and positions.
func refresh_joints() -> void:
	joints.clear()
	rest.clear()
	rest_pos.clear()
	for j in JOINTS:
		var node := body.find_child(j, true, false) as Node3D
		if node:
			joints[j] = node
			rest[j] = node.rotation_degrees
			rest_pos[j] = node.position
	body_rest = body.position


## Sets up the animator on a fighter whose figure was built.
static func attach(c: Combatant) -> FigureAnim:
	var anim := FigureAnim.new()
	anim.name = "FigureAnim"
	anim.fighter = c
	anim.body = c.get_node("Body")
	anim.refresh_joints()
	c.add_child(anim)
	# Weapon trails, where the figure marks a weapon's base and tip.
	for pair in [["TrailBase", "TrailTip"], ["TrailBase2", "TrailTip2"]]:
		var b := anim.body.find_child(pair[0], true, false) as Node3D
		var t := anim.body.find_child(pair[1], true, false) as Node3D
		if b and t:
			var trail := WeaponTrail.make(b, t, c.color.lightened(0.55))
			c.add_child(trail)
			anim._trails.append(trail)
	return anim


func _ready() -> void:
	_style = String(fighter.get_meta("figure_style", "biped"))
	_last_pos = fighter.global_position
	_last_yaw = fighter.global_rotation.y
	_turn_yaw = _last_yaw
	_armed_w = 1.0 if _is_armed_stance() else 0.0
	_find_ponytail()
	_time = randf() * 10.0  # not everyone breathes in step


## A pose sequence of its own, in MoveAnims' format (cutscenes: digging,
## prying). It starts from the current pose and ends at rest.
func play_sequence(seq: Dictionary) -> void:
	_start_seq(seq, "custom", 0.0, 0.0)


## Lets go of a sequence that's playing, easing back to rest over
## `seconds` (an idle pose cut short when you start walking).
func ease_out_sequence(seconds := 0.2) -> void:
	if _seq.is_empty():
		return
	_queue.clear()
	_pending = []
	_start_seq({"len": maxf(seconds, 0.01), "impact": 0.0, "keys": []}, "ease_out", 0.0, 0.0)


## The sequence each anticipated hit settled on (a move with several looks
## picks one), kept for when the hit lands: "move#hit" -> sequence.
var _picked := {}


## One hit of a party attack or Art with its own sequence (MoveAnims).
## Returns false if the move has none (the caller plays the basic swing).
## queued: after whatever is playing (an AI turn lands all hits at once).
## If the same hit was anticipated, the held wind-up is let go.
func play_move(move: Dictionary, hit: int, target: Node3D, queued := false) -> bool:
	var key := "%s#%d" % [move.get("name", ""), hit]
	var seq: Dictionary = _picked[key] if _picked.has(key) else MoveAnims.sequence(fighter.class_id, String(move.get("name", "")), hit)
	_picked.erase(key)
	if seq.is_empty():
		return false
	if queued and not _seq.is_empty():
		_queue.append([seq, key, _gap_to(target)])
		return true
	if key == _seq_key and _seq_hold:
		_seq_hold = false
		_seq_t = maxf(_seq_t, float(seq["impact"]))
		return true
	_pending = []
	_start_seq(seq, key, _gap_to(target), maxf(float(seq["impact"]) - 0.07, 0.0))
	return true


## The build-up of a hit that lands in `until` seconds (the combo bar's
## block): the figure coils into the move's build-up pose and holds it, then
## winds up and waits at the impact for play_move() of that hit. A long
## block shows a long build-up. If the previous hit's follow-through is
## still playing, it's sped up to end within half the time left, and the
## build-up takes the rest, so every move fits its block.
func anticipate(move: Dictionary, hit: int, target: Node3D, until: float) -> void:
	var key := "%s#%d" % [move.get("name", ""), hit]
	if not _picked.has(key):
		_picked[key] = MoveAnims.sequence(fighter.class_id, String(move.get("name", "")), hit)
	var seq: Dictionary = _picked[key]
	if seq.is_empty() or fighter.is_down:
		return
	if key == _seq_key and _seq_hold:
		return
	var gap := _gap_to(target)
	if not _seq.is_empty() and not _seq_hold and _seq_t > float(_seq["impact"]):
		var left := float(_seq["len"]) - _seq_t
		var follow := minf(left, until * 0.45)
		if follow > 0.03:
			_seq_speed = left / follow
			_pending = [seq, key, gap, until]
			return
	_begin_build(seq, key, gap, until)


func _begin_build(seq: Dictionary, key: String, gap: float, until: float) -> void:
	var impact := float(seq["impact"])
	_start_seq(seq, key, gap, impact - until)  # negative: before the move's own keys
	_built = until > impact
	_build_from = _seq_t
	_seq_hold = true
	_seq_hold_left = until + 0.5  # never stuck waiting


func _start_seq(seq: Dictionary, key: String, gap: float, at: float) -> void:
	_seq_from = _seq_pose_now.duplicate()
	_seq = seq
	_seq_key = key
	_seq_t = at
	_seq_hold = false
	_seq_speed = 1.0
	_built = false
	_gap = gap
	_armed_w = 0.0
	_ready_stance_w = 0.0
	if _action == "attack":
		_action = ""


## The pose a build-up coils into and holds: the sequence's "build" pose, or
## its first key.
func _build_pose() -> Dictionary:
	if _seq.has("build"):
		return _seq["build"]
	return (_seq["keys"] as Array)[0][1]


func _gap_to(target: Node3D) -> float:
	if target == null or not is_instance_valid(target):
		return 0.0
	var off := target.global_position - fighter.global_position
	off.y = 0.0
	var r := (target as Combatant).body_radius if target is Combatant else 0.5
	return clampf(off.length() - fighter.body_radius - r - 0.25, 0.0, 4.0)


## The sequence's pose at time t: eased between its keys, starting from
## the pose it began in and ending at rest (spins end facing forward).
func _seq_pose(t: float) -> Dictionary:
	if _built and t < 0.0:
		# The build-up: into the coiled pose within 0.3 s, then held.
		var w := _ease((t - _build_from) / minf(0.3, -_build_from))
		return _mix(_seq_from, _build_pose(), w)
	var keys: Array = [[0.0, _build_pose() if _built else _seq_from]] + (_seq["keys"] as Array)
	var last: Dictionary = keys[keys.size() - 1][1]
	var end := {}
	for k in last:
		# Full turns stay turned (a spin, a twirl): it ends where it started.
		if k != "dash" and k != "step" and k != "shrug":
			var v := Vector3(last[k])
			end[k] = Vector3(roundf(v.x / 360.0), roundf(v.y / 360.0), roundf(v.z / 360.0)) * 360.0
	keys.append([float(_seq["len"]), end])
	var i := 0
	while i < keys.size() - 2 and t >= float(keys[i + 1][0]):
		i += 1
	var t0 := float(keys[i][0])
	var t1 := float(keys[i + 1][0])
	var span := maxf(t1 - t0, 0.0001)
	var u := clampf((t - t0) / span, 0.0, 1.0)
	return _mix(keys[i][1], keys[i + 1][1], _ease(u))


func _mix(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a.keys() + b.keys():
		if out.has(k):
			continue
		if k == "dash":
			out[k] = lerpf(float(a.get(k, 0.0)), float(b.get(k, 0.0)), w)
		else:
			out[k] = Vector3(a.get(k, Vector3.ZERO)).lerp(Vector3(b.get(k, Vector3.ZERO)), w)
	return out


func _tick_seq(delta: float) -> void:
	if _seq.is_empty():
		_seq_pose_now = {}
		return
	var impact := float(_seq["impact"])
	if _seq_hold and _seq_t >= impact:
		_seq_t = impact
		_seq_hold_left -= delta
		if _seq_hold_left <= 0.0:
			_seq_hold = false
	else:
		_seq_t += delta * _seq_speed
	if not _pending.is_empty():
		_pending[3] = float(_pending[3]) - delta
	# A queued hit starts once this one has landed (AI turns).
	var next_ready := not _queue.is_empty() and _seq_t > impact + 0.1
	if _seq_t >= float(_seq["len"]) or next_ready:
		if not _pending.is_empty():
			var p: Array = _pending
			_pending = []
			_seq_pose_now = _seq_pose(float(_seq["len"]))
			_begin_build(p[0], p[1], p[2], maxf(float(p[3]), 0.0))
			_seq_pose_now = _seq_pose(_seq_t)
			return
		if _queue.is_empty():
			_seq = {}
			_seq_key = ""
			_seq_pose_now = {}
			return
		var q: Array = _queue.pop_front()
		_seq_pose_now = _seq_pose(minf(_seq_t, float(_seq["len"])))
		_start_seq(q[0], q[1], q[2], maxf(float(q[0]["impact"]) - 0.08, 0.0))
	_seq_pose_now = _seq_pose(_seq_t)
	# Afterimages (dashes).
	if _seq.get("ghost", false):
		_ghost_left -= delta
		if _ghost_left <= 0.0:
			_ghost_left = GHOST_EVERY
			_spawn_ghost()


## While an Enchant is on (statuses "enchant_<element>"), its colour drifts
## off the weapon tips (TrailTip / TrailTip2; else the hands), very lightly.
func _tick_enchant() -> void:
	var element := ""
	if not fighter.is_down:
		for e in ["fire", "ice", "lightning", "energy"]:
			if fighter.statuses.has("enchant_" + e):
				element = e
				break
	if element == _enchant_element:
		return
	_enchant_element = element
	if _enchant_motes.is_empty() and element != "":
		var anchors: Array[Node3D] = []
		for name in ["TrailTip", "TrailTip2"]:
			var tip := body.find_child(name, true, false) as Node3D
			if tip:
				anchors.append(tip)
		if anchors.is_empty():
			for arm in ["ArmR", "ArmL"]:
				if joints.has(arm):
					var hand := Node3D.new()
					hand.position = Vector3(0, -0.45, -0.05)
					(joints[arm] as Node3D).add_child(hand)
					anchors.append(hand)
		for anchor in anchors:
			var motes := CPUParticles3D.new()
			motes.amount = 10
			motes.lifetime = 0.7
			motes.local_coords = false  # they trail behind a swing
			motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			motes.emission_sphere_radius = 0.08
			motes.direction = Vector3.UP
			motes.spread = 60.0
			motes.initial_velocity_min = 0.1
			motes.initial_velocity_max = 0.3
			motes.gravity = Vector3(0, 0.25, 0)
			motes.scale_amount_min = 0.6
			motes.scale_amount_max = 1.0
			var quad := QuadMesh.new()
			quad.size = Vector2(0.1, 0.1)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.vertex_color_use_as_albedo = true
			quad.material = mat
			motes.mesh = quad
			var fade := Gradient.new()
			fade.set_color(0, Color(1, 1, 1, 0.75))
			fade.set_color(1, Color(1, 1, 1, 0.0))
			motes.color_ramp = fade
			anchor.add_child(motes)
			_enchant_motes.append(motes)
	var colors := {"fire": SpellFx.FIRE, "ice": SpellFx.ICE, "lightning": SpellFx.LIGHTNING, "energy": SpellFx.ENERGY}
	for motes in _enchant_motes:
		motes.emitting = element != ""
		if element != "":
			motes.color = Color(colors[element]).lightened(0.25)




## Orbiting golden dizzy stars above a knocked-down or stunned party member's head.
## Works both while sprawled on the floor (Ragdoll active) and while standing stunned,
## and automatically pauses during the Grandia II turn freeze because FigureAnim stops.
func _tick_dizzy_stars(delta: float) -> void:
	var show_dizzy := fighter.team == Combatant.Team.PARTY and not fighter.is_down and fighter.has_meta("knocked")
	if not show_dizzy:
		if _dizzy_ring != null and is_instance_valid(_dizzy_ring):
			_dizzy_ring.visible = false
		return
	if _dizzy_ring == null or not is_instance_valid(_dizzy_ring):
		_dizzy_ring = Node3D.new()
		_dizzy_ring.name = "DizzyStars"
		_dizzy_ring.top_level = true
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.88, 0.28)
		var star_mesh := SphereMesh.new()
		star_mesh.radius = 0.065
		star_mesh.height = 0.13
		star_mesh.radial_segments = 4
		star_mesh.rings = 2
		for i in 3:
			var a := TAU * float(i) / 3.0
			var star := MeshInstance3D.new()
			star.mesh = star_mesh
			star.material_override = mat
			star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			star.position = Vector3(cos(a) * 0.30, 0.0, sin(a) * 0.30)
			star.scale = Vector3(1.15, 0.75, 1.15)
			_dizzy_ring.add_child(star)
		add_child(_dizzy_ring)
	_dizzy_ring.visible = true
	_dizzy_t += delta
	var anchor := fighter.global_position + Vector3(0.0, 1.85 * body.scale.y, 0.0)
	var head := joints.get("Head") as Node3D
	if head != null and is_instance_valid(head):
		anchor = head.global_position + Vector3(0.0, 0.42, 0.0)
	_dizzy_ring.global_position = anchor + Vector3(0.0, sin(_dizzy_t * 5.0) * 0.04, 0.0)
	_dizzy_ring.rotation = Vector3(0.0, _dizzy_t * 3.4, 0.0)


## A fading see-through copy of the figure where it is now.
func _spawn_ghost() -> void:
	var holder := fighter.get_parent()
	if holder == null:
		return
	var ghost := body.duplicate() as Node3D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(fighter.color.lightened(0.3), 0.45)
	for node in [ghost] + ghost.find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).material_override = mat
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(ghost)
	ghost.global_transform = body.global_transform
	var fade := ghost.create_tween()
	fade.tween_property(mat, "albedo_color:a", 0.0, 0.3)
	fade.tween_callback(ghost.queue_free)


## One rapid punch (a tap of Tortoise Special), the other arm from the last.
## Once the sequence passes its build-up into the wind-up, the winding arm
## ("windup_hand") is drawing back for the last blow: the other one punches.
func flurry_punch() -> void:
	var winding := String(_seq.get("windup_hand", "")) if _seq_t >= 0.0 else ""
	if _flurry_next == winding:
		_flurry_next = "ArmL" if winding == "ArmR" else "ArmR"
	_flurry[_flurry_next] = 0.0
	if winding == "":
		_flurry_next = "ArmL" if _flurry_next == "ArmR" else "ArmR"


## Starts an action. `move` is the attack's move (a kick, a spell).
func play(action: String, move: Dictionary = {}) -> void:
	_action = action
	_action_t = 0.0
	_wind = {}
	_strike = {}
	if action in ["attack", "parry", "cast"]:
		_armed_w = 0.0
		_ready_stance_w = 0.0
	match action:
		"attack":
			_attack_poses(move)
			_action_len = 0.38
		"hit":
			# A flinch: head and shoulders snap back, elbows tuck, knees give.
			_strike = {"Head": Vector3(-12, 0, 0), "Chest": Vector3(-8, 0, 0), "ArmL": Vector3(10, 0, -10), "ArmR": Vector3(10, 0, 10),
					"ForearmL": Vector3(-30, 0, 0), "ForearmR": Vector3(-30, 0, 0), "ShinL": Vector3(10, 0, 0), "ShinR": Vector3(10, 0, 0),
					"lean": Vector3(-4, 0, 0), "step": Vector3(0, -0.02, 0.08)}
			_action_len = 0.32
		"hit_heavy":
			# Knocked back a step: the upper body thrown back, a foot back to
			# catch it, arms flung out.
			_strike = {"Head": Vector3(-18, 0, 0), "Chest": Vector3(-14, 0, 0), "ArmL": Vector3(30, 0, -30), "ArmR": Vector3(30, 0, 30),
					"ForearmL": Vector3(-35, 0, 0), "ForearmR": Vector3(-35, 0, 0), "LegL": Vector3(-12, 0, 0), "LegR": Vector3(22, 0, 0),
					"ShinL": Vector3(14, 0, 0), "ShinR": Vector3(18, 0, 0), "lean": Vector3(-7, 0, 0), "step": Vector3(0, -0.05, 0.22)}
			_action_len = 0.55
		"defend":
			# Braced, upright: feet set, knees bent, weight low; the guard up in
			# front of the chest (no tipping forward: Thiago, 29 Nov).
			if fighter.class_id == "knight":
				# the shield up across the body, the sword drawn back ready
				_strike = {"ArmL": Vector3(-72, -25, 20), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-15, 0, 8), "ForearmR": Vector3(-35, 0, 0),
						"Chest": Vector3(3, 10, 0), "Head": Vector3(4, -4, 0), "LegL": Vector3(-14, 0, 0), "ShinL": Vector3(18, 0, 0), "LegR": Vector3(10, 0, 0), "ShinR": Vector3(16, 0, 0),
						"step": Vector3(0, -0.05, 0)}
			else:
				# forearms crossed up in front of the face
				_strike = {"ArmL": Vector3(-75, 0, 28), "ArmR": Vector3(-75, 0, -28), "ForearmL": Vector3(-70, 0, 0), "ForearmR": Vector3(-70, 0, 0),
						"Chest": Vector3(4, 0, 0), "Head": Vector3(6, 0, 0), "LegL": Vector3(-12, 0, 0), "ShinL": Vector3(16, 0, 0), "LegR": Vector3(8, 0, 0), "ShinR": Vector3(14, 0, 0),
						"step": Vector3(0, -0.05, 0)}
			_action_len = 0.6
		"parry":
			# A crisp deflection: coiled inward behind the guard, then snapped across
			# with wrist turn, waist torque, and a grounded front-knee step.
			_wind = {"ArmR": Vector3(-28, 0, 26), "ForearmR": Vector3(-68, 0, 0), "WeapR": Vector3(25, 0, 18),
					"ArmL": Vector3(-54, -18, 16), "ForearmL": (-48.0 * Vector3.RIGHT),
					"Chest": Vector3(4, 11, 0), "LegL": Vector3(-10, 0, 0), "ShinL": Vector3(16, 0, 0), "step": Vector3(0, -0.04, 0.04)}
			_strike = {"ArmR": Vector3(-88, 0, -40), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(72, 0, -24),
					"ArmL": Vector3(-34, -10, 18), "ForearmL": Vector3(-34, 0, 0),
					"Chest": Vector3(2, -13, 0), "lean": Vector3(2, -8, 0), "Head": Vector3(0, 6, 0),
					"LegL": Vector3(-20, 0, 0), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(12, 0, 0), "ShinR": Vector3(14, 0, 0), "step": Vector3(0, -0.05, -0.10)}
			_action_len = 0.42
		"cast":
			var own := MoveAnims.ability(fighter.class_id, String(move.get("name", "")))
			if not own.is_empty():
				_action = ""
				_pending = []
				_queue.clear()
				_start_seq(own, "ability", _gap_to(move.get("_target")), 0.0)
				return
			_wind = {"ArmR": Vector3(-60, 0, 0)}
			_strike = {"ArmR": Vector3(-165, 0, 0), "ArmL": Vector3(-40, 0, -20), "Head": Vector3(-12, 0, 0), "lean": Vector3(-6, 0, 0)}
			_action_len = 0.8
		"item":
			_strike = {"ArmR": Vector3(-125, 0, 30), "Head": Vector3(-25, 0, 0), "lean": Vector3(-4, 0, 0)}
			_action_len = 0.8
		"throw":
			# Gale Maw flinging a Gust Sprite with the paw on that side.
			var paw := "ArmL" if float(move.get("side", 1.0)) < 0.0 else "ArmR"
			_wind = {paw: Vector3(-45, 0, 0)}
			_strike = {paw: Vector3(35, 0, 0), "step": Vector3(0, 0, -0.2)}
			_action_len = 0.7
		"getup":
			# Back up after a knockdown: from a crouch on one knee to standing.
			_action = ""
			_pending = []
			_queue.clear()
			_start_seq({"len": 0.55, "impact": 0.0, "keys": [
				# (one knee down, the other foot planted: knees and elbows bend now)
				[0.0, {"step": Vector3(0, -0.3, 0), "lean": Vector3(18, 0, 0), "Chest": Vector3(14, 0, 0), "LegL": Vector3(-80, 0, 0), "ShinL": Vector3(80, 0, 0), "LegR": Vector3(10, 0, 0), "ShinR": Vector3(95, 0, 0),
						"ArmL": Vector3(-35, 0, -15), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-25, 0, 20), "ForearmR": Vector3(-35, 0, 0), "Head": Vector3(12, 0, 0)}],
				[0.3, {"step": Vector3(0, -0.12, 0), "lean": Vector3(8, 0, 0), "Chest": Vector3(6, 0, 0), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(35, 0, 0), "LegR": Vector3(8, 0, 0), "ShinR": Vector3(25, 0, 0)}],
			]}, "getup", 0.0, 0.0)
			return
		"victory":
			_strike = {"ArmR": Vector3(-170, 0, -10), "ArmL": Vector3(-20, 0, -25), "Head": Vector3(-10, 0, 0)}
			_action_len = -1.0  # held
		_:
			_action = ""


func _attack_poses(move: Dictionary) -> void:
	var name := String(move.get("name", ""))
	_side = -_side
	var r := "ArmR" if _side > 0.0 else "ArmL"
	if fighter.team == Combatant.Team.ENEMY:
		_enemy_attack()
		return
	match fighter.class_id:
		"knight":
			# fallback slash: coiled back with elbow & waist, driven through on the front knee
			_wind = {"ArmR": Vector3(-148, 0, 38), "ForearmR": Vector3(-52, 0, 0), "WeapR": Vector3(52, 0, 0),
					"ArmL": Vector3(-48, -14, 14), "ForearmL": Vector3(-40, 0, 0), "Chest": Vector3(-4, -12, 0), "lean": Vector3(-2, -10, 0)}
			_strike = {"ArmR": Vector3(-62, 0, -34), "ForearmR": Vector3(-10, 0, 0), "WeapR": Vector3(104, 0, -20),
					"ArmL": Vector3(-26, -8, 20), "ForearmL": Vector3(-34, 0, 0), "Chest": Vector3(6, 12, 0), "lean": Vector3(6, 10, 0),
					"LegL": Vector3(-28, 0, 0), "ShinL": Vector3(28, 0, 0), "LegR": Vector3(20, 0, 0), "step": Vector3(0, -0.06, -0.24)}
		"archer":
			# draw to the cheek, loose
			_wind = {"ArmL": Vector3(-85, 0, 0), "ArmR": Vector3(-85, 35, 0)}
			_strike = {"ArmL": Vector3(-88, 0, 0), "ArmR": Vector3(-55, 60, 35), "lean": Vector3(-4, 0, 0)}
		"mage":
			# the staff thrust at the target, the other hand forward
			_wind = {"ArmR": Vector3(-140, 0, 0), "lean": Vector3(-6, 0, 0)}
			_strike = {"ArmR": Vector3(-85, 0, 0), "ArmL": Vector3(-60, 0, 0), "lean": Vector3(8, 0, 0), "step": Vector3(0, 0, -0.1)}
		"cleric":
			# a staff swing
			_wind = {"ArmR": Vector3(-150, 0, 20), "lean": Vector3(0, 15, 0)}
			_strike = {"ArmR": Vector3(-50, 0, -25), "lean": Vector3(8, -15, 0), "step": Vector3(0, 0, -0.15)}
		"assassin":
			# a stab, one hand then the other
			_wind = {r: Vector3(35, 0, 0), "lean": Vector3(0, 15 * _side, 0)}
			_strike = {r: Vector3(-60, 0, 0), "lean": Vector3(10, -15 * _side, 0), "step": Vector3(0, 0, -0.3)}
		"monk":
			if name.contains("Kick") or name.contains("Knee"):
				var leg := "LegR" if _side > 0.0 else "LegL"
				_wind = {leg: Vector3(-30, 0, 0), "lean": Vector3(-6, 0, 0)}
				_strike = {leg: Vector3(-95, 0, 0), "ArmL": Vector3(-30, 0, -20), "ArmR": Vector3(-30, 0, 20), "lean": Vector3(-14, 20 * _side, 0), "step": Vector3(0, 0.05, -0.2)}
			elif name.contains("Headbutt"):
				_wind = {"lean": Vector3(-18, 0, 0), "Head": Vector3(-20, 0, 0)}
				_strike = {"lean": Vector3(22, 0, 0), "Head": Vector3(25, 0, 0), "step": Vector3(0, 0, -0.3)}
			else:
				_wind = {r: Vector3(45, 0, 0), "lean": Vector3(0, 18 * _side, 0)}
				_strike = {r: Vector3(-90, 0, 0), "lean": Vector3(4, -22 * _side, 0), "step": Vector3(0, 0, -0.25)}
		_:
			_strike = {"step": Vector3(0, 0, -0.45)}


## An enemy's strike landing, by style.
func _enemy_attack() -> void:
	match _style:
		"quad":
			_wind = {"Head": Vector3(-25, 0, 0), "lean": Vector3(-8, 0, 0)}
			_strike = {"Head": Vector3(30, 0, 0), "LegL": Vector3(-30, 0, 0), "LegR": Vector3(-30, 0, 0), "WingL": Vector3(0, 0, 35), "WingR": Vector3(0, 0, -35), "lean": Vector3(8, 0, 0), "step": Vector3(0, 0, -0.4)}
		"float":
			_strike = {"Tail": Vector3(30, 0, 0), "lean": Vector3(25, 0, 0), "step": Vector3(0, -0.1, -0.5)}
		"wall":
			# the paws come down on the arena
			_wind = {"ArmL": Vector3(-25, 0, 0), "ArmR": Vector3(-25, 0, 0)}
			_strike = {"ArmL": Vector3(18, 10, 0), "ArmR": Vector3(18, -10, 0), "lean": Vector3(4, 0, 0), "step": Vector3(0, -0.1, -0.3), "Tail": Vector3(0, 15, 0)}
		_:
			match _smash_side():
				1:
					# the right fist comes down on the right half
					_wind = {"ArmR": Vector3(-175, 0, 25), "ArmL": Vector3(-20, 0, -15), "lean": Vector3(-8, -12, -10)}
					_strike = {"ArmR": Vector3(-35, 0, 45), "ArmL": Vector3(-20, 0, -10), "Head": Vector3(10, 0, 0), "lean": Vector3(18, -20, 12), "step": Vector3(0, -0.08, -0.2)}
				-1:
					_wind = {"ArmL": Vector3(-175, 0, -25), "ArmR": Vector3(-20, 0, 15), "lean": Vector3(-8, 12, 10)}
					_strike = {"ArmL": Vector3(-35, 0, -45), "ArmR": Vector3(-20, 0, 10), "Head": Vector3(10, 0, 0), "lean": Vector3(18, 20, -12), "step": Vector3(0, -0.08, -0.2)}
				_:
					# weighted overhead blow with elbow bend, waist torque, and knee drive
					_wind = {"ArmR": Vector3(-158, 0, 18), "ForearmR": Vector3(-46, 0, 0), "ArmL": Vector3(-58, 0, 12), "ForearmL": Vector3(-38, 0, 0),
							"Chest": Vector3(-6, -10, 0), "Head": Vector3(-6, 0, 0), "lean": Vector3(-8, -8, 0), "step": Vector3(0, -0.02, 0.08)}
					_strike = {"ArmR": Vector3(-38, 0, -18), "ForearmR": Vector3(-8, 0, 0), "ArmL": Vector3(-24, 0, 18), "ForearmL": Vector3(-30, 0, 0),
							"Chest": Vector3(8, 10, 0), "Head": Vector3(10, 0, 0), "lean": Vector3(15, 8, 0),
							"LegL": Vector3(-28, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(20, 0, 0), "step": Vector3(0, -0.08, -0.30)}
	_action_len = 0.5


## Enemies: the pose held while preparing a skill (a wind-up), or while a
## Defense or Counter stance is up (a guard).
func _ready_pose() -> Dictionary:
	var guard := fighter.loaded_def != null and (fighter.loaded_def.kind == Skills.Kind.DEFENSE or fighter.loaded_def.kind == Skills.Kind.COUNTER)
	match _style:
		"quad":
			return {"Head": Vector3(-20, 0, 0), "WingL": Vector3(0, 0, 25), "WingR": Vector3(0, 0, -25), "lean": Vector3(-6, 0, 0), "Tail": Vector3(-15, 0, 0)}
		"float":
			return {"step": Vector3(0, 0.15, 0.15), "lean": Vector3(-12, 0, 0)}
		"wall":
			return {"ArmL": Vector3(-30, 15, 0), "ArmR": Vector3(-30, -15, 0), "step": Vector3(0, 0.15, 0.1), "lean": Vector3(-3, 0, 0)}
	if guard:
		return {"ArmL": Vector3(-95, 0, 35), "ArmR": Vector3(-95, 0, -35), "Head": Vector3(10, 0, 0), "lean": Vector3(6, 0, 0)}
	match _smash_side():
		1:
			# Right Golem Smash: the right fist high, leaning that way.
			return {"ArmR": Vector3(-170, 0, 25), "ArmL": Vector3(-20, 0, -15), "lean": Vector3(-8, -12, -10)}
		-1:
			# Left Golem Smash: the left fist (the mirror image).
			return {"ArmL": Vector3(-170, 0, -25), "ArmR": Vector3(-20, 0, 15), "lean": Vector3(-8, 12, 10)}
	return {"ArmR": Vector3(-130, 0, 15), "ArmL": Vector3(-35, 0, -10), "lean": Vector3(-6, 0, 0)}


## A skill aimed at one side (the Golem's Right / Left Smash, by its
## aim_offset_degrees: 90 is its right): 1 right, -1 left, 0 straight ahead.
## The arm on that side winds up and comes down (play-test: it always
## raised the right arm).
func _smash_side() -> int:
	var def := fighter.loaded_def
	if def == null or absf(def.aim_offset_degrees) < 45.0:
		return 0
	return 1 if def.aim_offset_degrees > 0.0 else -1


func _process(delta: float) -> void:
	_tick_enchant()
	_tick_dizzy_stars(delta)
	if fighter.is_down or fighter.get_node_or_null("Limp") != null:
		_action = ""
		_seq = {}
		_queue.clear()
		_seq_pose_now = {}
		for trail in _trails:
			trail.emitting = false
		_last_pos = fighter.global_position
		if _bow.has("arrow"):
			(_bow["arrow"] as Node3D).visible = false
		return
	_time += delta
	if _fly_t >= 0.0:
		_fly_t += delta
		_last_pos = fighter.global_position  # the flight isn't walking
	# Walking: how fast the fighter is really moving (steered, AI or pushed).
	var moved := fighter.global_position - _last_pos
	moved.y = 0.0
	_last_pos = fighter.global_position
	var speed := moved.length() / maxf(delta, 0.0001)
	if speed_override >= 0.0:
		speed = speed_override
	var valid_spd := speed if (speed > 0.3 and speed < 30.0) else 0.0
	var target := clampf(valid_spd / 3.6, 0.0, 1.0)
	var run_target := clampf((valid_spd - 3.6) / 2.4, 0.0, 1.0)
	# A charge (Shield Bash) keys its own legs while the root runs: the walk
	# cycle on top flickered.
	var charging: bool = not _seq.is_empty() and _seq.get("charge", false)
	if charging or still:
		target = 0.0  # (still: lying or sitting, even while carried or moved)
		run_target = 0.0
	var walk_rate := 14.0 if charging else 8.0
	_walk = lerpf(_walk, target, 1.0 - exp(-walk_rate * delta))
	if target == 0.0 and _walk < 0.01:
		_walk = 0.0
	_run = lerpf(_run, run_target, 1.0 - exp(-7.5 * delta))
	if run_target == 0.0 and _run < 0.01:
		_run = 0.0
	# Smooth angular velocity for natural turn banking & head-lead while moving.
	var cur_yaw := fighter.global_rotation.y
	var yaw_vel := wrapf(cur_yaw - _turn_yaw, -PI, PI) / maxf(delta, 0.001)
	_turn_yaw = cur_yaw
	var bank_target := clampf(yaw_vel * 0.22, -1.0, 1.0) * _walk if not (still or charging) else 0.0
	_turn_bank = lerpf(_turn_bank, bank_target, 1.0 - exp(-10.0 * delta))
	var is_stunned := fighter.team == Combatant.Team.PARTY and fighter.has_meta("knocked") and not fighter.is_down
	# Smooth ready-stance blend when holding a drawn weapon (party members).
	var want_armed := 1.0 if (_is_armed_stance() and not still and not is_stunned and _seq.is_empty() and _action == "") else 0.0
	_armed_w = lerpf(_armed_w, want_armed, 1.0 - exp(-9.0 * delta))
	# Grandia 2-style coiled attack-ready stance when actively choosing attacks on the bar.
	var want_ready := 1.0 if (attack_ready and not still and not is_stunned and _seq.is_empty() and _action == "") else 0.0
	_ready_stance_w = lerpf(_ready_stance_w, want_ready, 1.0 - exp(-11.0 * delta))
	if want_ready == 0.0 and _ready_stance_w < 0.005:
		_ready_stance_w = 0.0
	if not charging:
		var before := _walk_phase
		var dist := speed_override * delta if speed_override >= 0.0 else moved.length()
		# Running lengthens the stride instead of spinning feet twice as fast.
		var cadence := lerpf(4.2, 3.05, _run)
		_walk_phase += dist * cadence
		# A foot comes down each half cycle: a footstep (faint; lower for
		# bigger walkers).
		if _walk > 0.25 and floor(_walk_phase / PI + 0.5) != floor(before / PI + 0.5) and _style != "float" and _style != "wall":
			var step_str := _walk + _run * 0.22
			var par := fighter.get_parent()
			if par is FieldWalker and not (par as FieldWalker).is_leader:
				step_str *= 0.78
			Footsteps.step(fighter, step_str, _footstep_size(), _footstep_ground())
	var pose := _base_pose()
	# Settled offsets (eased in and out): a knight's sword arm hanging
	# straight with the sword away (Actor.sheathe).
	# (A pose held on purpose, extra or a move's sequence, has the arm:
	# it's not let hang then. The helmet off, say.)
	for key in relax:
		var want: Vector3 = Vector3.ZERO if (extra.has(key) or _seq_pose_now.has(key)) else relax[key]
		_relax_now[key] = Vector3(_relax_now.get(key, Vector3.ZERO)).lerp(want, minf(delta * 6.0, 1.0))
	for key in _relax_now.keys():
		if not relax.has(key):
			_relax_now[key] = Vector3(_relax_now[key]).lerp(Vector3.ZERO, minf(delta * 6.0, 1.0))
			if Vector3(_relax_now[key]).length() < 0.05:
				_relax_now.erase(key)
				continue
		pose[key] = Vector3(pose.get(key, Vector3.ZERO)) + Vector3(_relax_now[key])
	# A move's sequence.
	_tick_seq(delta)
	# Both arms in the move (a staff held in both hands): the breathing
	# stops moving them, or it pulls the hands apart, a few cm and each its
	# own way (the Mage's left hand came up to 12 cm off her staff in
	# Energy Blast; Thiago, 7 Dec). At once: it's only a degree or two, and
	# easing it in left quick moves half-breathing at their start. Staff
	# users (the Mage and the Cleric): other two-handed moves are fine.
	# Only the breath's sway goes (_base_pose reads _seq_hands next frame):
	# the arms' resting bend stays, as the moves were made on top of it.
	var both := not _seq.is_empty() and _seq_pose_now.has("ArmL") and _seq_pose_now.has("ArmR") \
			and STAFF_USERS.has(fighter.class_id)
	_seq_hands = 1.0 if both else 0.0
	for key in _seq_pose_now:
		if key == "dash":
			var step := Vector3(pose.get("step", Vector3.ZERO))
			step.z -= float(_seq_pose_now[key]) * _gap / maxf(body.scale.z, 0.01)
			pose["step"] = step
		else:
			pose[key] = Vector3(pose.get(key, Vector3.ZERO)) + Vector3(_seq_pose_now[key])
	for trail in _trails:
		trail.emitting = not _seq.is_empty() and _seq.get("trail", false)
	# Enemies preparing a skill: the wind-up (or guard) pose, eased in.
	if fighter.team == Combatant.Team.ENEMY:
		var preparing := fighter.loaded_skill != Skills.NONE and fighter.loaded_def != null
		_ready_w = move_toward(_ready_w, 1.0 if preparing else 0.0, delta * 3.0)
		if _ready_w > 0.0:
			var rp := _ready_pose()
			var w := _ease(_ready_w)
			for key in rp:
				pose[key] = Vector3(pose.get(key, Vector3.ZERO)) + Vector3(rp[key]) * w
	# Rapid punches (one per tap), arms taking turns.
	for arm in _flurry:
		if float(_flurry[arm]) < 0.0:
			continue
		if arm == String(_seq.get("windup_hand", "-")) and _seq_t >= 0.0:
			_flurry[arm] = -1.0  # it's drawing back for the last blow
			continue
		_flurry[arm] = float(_flurry[arm]) + delta
		var k := float(_flurry[arm]) / FLURRY_PUNCH
		if k >= 1.0:
			_flurry[arm] = -1.0
			continue
		var w := sin(k * PI)
		var side := -1.0 if arm == "ArmL" else 1.0
		pose[arm] = Vector3(pose.get(arm, Vector3.ZERO)).lerp(Vector3(-95, 0, 6 * side), w)
		# (the elbow straightens as it lands: the Monk's guard is bent)
		var fore: String = "Forearm" + String(arm).substr(3)
		pose[fore] = Vector3(pose.get(fore, Vector3.ZERO)).lerp(Vector3.ZERO, w)
		pose["lean"] = Vector3(pose.get("lean", Vector3.ZERO)) + Vector3(3, -16 * side, 0) * w
	# The action on top.
	if _action != "":
		_action_t += delta
		var w := _weights()
		if w.x < 0.0:
			_action = ""
		else:
			for key in _wind.keys() + _strike.keys():
				var v := Vector3(_wind.get(key, Vector3.ZERO)) * w.x + Vector3(_strike.get(key, Vector3.ZERO)) * w.y
				pose[key] = Vector3(pose.get(key, Vector3.ZERO)) + v
	if joints.has("Chest"):
		_naturalize(pose)
		_secondary(pose)
	_ease_extra(delta)
	for key in _extra_now:
		pose[key] = Vector3(pose.get(key, Vector3.ZERO)) + Vector3(_extra_now[key])
	pose = _smooth_pose(pose, delta)
	_hold_steady(pose)
	_apply(pose)
	_tick_ponytail(delta, moved)


## What's held stays held the way it was meant to be (Thiago, 29 Nov): the
## hand goes where the bent forearm takes it (no floating), but the wrist
## turns back by the elbow's bend, so a sword, staff, bow or tool keeps the
## angle it had on a straight arm, the angle every move was made for.
func _hold_steady(pose: Dictionary) -> void:
	for side in ["L", "R"]:
		var fore: String = "Forearm" + side
		if not joints.has(fore):
			continue
		var bend := float(Vector3(pose.get(fore, Vector3.ZERO)).x)
		var weap: String = "Weap" + side
		if joints.has(weap):
			var w := Vector3(pose.get(weap, Vector3.ZERO))
			w.x -= bend
			pose[weap] = w
		# A tool put in the hand (Actor.hold) isn't a joint: turned here.
		var tool := (joints[fore] as Node3D).get_node_or_null("Tool") as Node3D
		if tool:
			if not tool.has_meta("rest_x"):
				tool.set_meta("rest_x", tool.rotation_degrees.x)
			tool.rotation_degrees.x = float(tool.get_meta("rest_x")) + bend


## People don't tip over from the ankles (Thiago, 29 Nov: no bending 30°
## forward to defend): past a few degrees, the body's lean becomes a bend
## at the waist and in the knees, the head looking where it was; a sideways
## lean becomes a tilt of the shoulders; and a lunge forward puts a foot
## forward with the knees bent.
func _naturalize(pose: Dictionary) -> void:
	var lean := Vector3(pose.get("lean", Vector3.ZERO))
	var chest := Vector3(pose.get("Chest", Vector3.ZERO))
	var over := lean.x - clampf(lean.x, -BODY_TILT, BODY_TILT)
	# ...but a flip is a flip (Thiago, 30 Nov: the Monk's Flash Kick
	# backflip folded up at the waist): past 30° the whole body turns, all of
	# it by 90°.
	over *= 1.0 - clampf((absf(lean.x) - 30.0) / 60.0, 0.0, 1.0)
	if absf(over) > 0.01:
		lean.x -= over
		chest.x += clampf(over * 0.8, -14.0, 28.0)
		pose["Head"] = Vector3(pose.get("Head", Vector3.ZERO)) - Vector3(over * 0.3, 0, 0)
		if over > 0.0:
			# Bent forward: knees give and the hips sink a little.
			var k := minf(over, 30.0)
			for side in ["L", "R"]:
				pose["Leg" + side] = Vector3(pose.get("Leg" + side, Vector3.ZERO)) - Vector3(k * 0.45, 0, 0)
				pose["Shin" + side] = Vector3(pose.get("Shin" + side, Vector3.ZERO)) + Vector3(k * 0.7, 0, 0)
			pose["step"] = Vector3(pose.get("step", Vector3.ZERO)) + Vector3(0, -k * 0.0025, 0)
	var side_over := lean.z - clampf(lean.z, -BODY_TILT, BODY_TILT)
	if absf(side_over) > 0.01:
		lean.z -= side_over
		chest.z += side_over * 0.6
	pose["lean"] = lean
	pose["Chest"] = chest
	var step := Vector3(pose.get("step", Vector3.ZERO))
	if step.z < -0.1:
		var k := clampf((-step.z - 0.1) / 0.3, 0.0, 1.0)
		pose["LegL"] = Vector3(pose.get("LegL", Vector3.ZERO)) - Vector3(22.0 * k, 0, 0)
		pose["ShinL"] = Vector3(pose.get("ShinL", Vector3.ZERO)) + Vector3(18.0 * k, 0, 0)
		pose["LegR"] = Vector3(pose.get("LegR", Vector3.ZERO)) + Vector3(14.0 * k, 0, 0)
		pose["ShinR"] = Vector3(pose.get("ShinR", Vector3.ZERO)) + Vector3(12.0 * k, 0, 0)


## How far the whole body tips from the feet before the waist and knees take
## over (degrees).
const BODY_TILT := 8.0


## Follow-through from the new joints, on top of any pose (the moves'
## sequences and actions were written for stiff limbs): the upper body
## turns with the arms and into the body's own turn (at most CHEST_TURN
## degrees) and bends a little at the waist with a lean; an arm drawn back
## or raised high bends at the elbow; a leg swung forward bends at the knee.
func _secondary(pose: Dictionary) -> void:
	var arm_l := Vector3(pose.get("ArmL", Vector3.ZERO))
	var arm_r := Vector3(pose.get("ArmR", Vector3.ZERO))
	var lean := Vector3(pose.get("lean", Vector3.ZERO))
	var chest := Vector3(pose.get("Chest", Vector3.ZERO))
	chest.y = clampf(chest.y + 0.1 * (arm_l.x - arm_r.x) + 0.45 * lean.y, -CHEST_TURN, CHEST_TURN)
	chest.x += 0.35 * lean.x
	pose["Chest"] = chest
	for side in ["L", "R"]:
		var arm := Vector3(pose.get("Arm" + side, Vector3.ZERO))
		var bend := 0.0
		if arm.x > 15.0:
			bend -= 35.0 * clampf((arm.x - 15.0) / 45.0, 0.0, 1.0)
		elif arm.x < -120.0:
			bend -= 25.0 * clampf((-arm.x - 120.0) / 40.0, 0.0, 1.0)
		pose["Forearm" + side] = Vector3(pose.get("Forearm" + side, Vector3.ZERO)) + Vector3(bend, 0, 0)
		var leg := Vector3(pose.get("Leg" + side, Vector3.ZERO))
		if leg.x < -15.0:
			pose["Shin" + side] = Vector3(pose.get("Shin" + side, Vector3.ZERO)) + Vector3(clampf((-leg.x - 15.0) * 0.45, 0.0, 45.0), 0, 0)


## How far the upper body turns at the waist (degrees; Thiago: subtle).
const CHEST_TURN := 15.0


## Wind-up and strike weights for the action's time (x, y); x < 0: done.
func _weights() -> Vector2:
	var t := _action_t
	if _action_len < 0.0:
		return Vector2(0.0, _ease(minf(t / 0.25, 1.0)))  # held (victory)
	if t >= _action_len:
		return Vector2(-1.0, 0.0)
	var wind_end := 0.06 if not _wind.is_empty() else 0.0
	var hit_at := wind_end + 0.07
	if t < wind_end:
		return Vector2(_ease(t / wind_end), 0.0)
	if t < hit_at:
		var k := _ease((t - wind_end) / (hit_at - wind_end))
		return Vector2(1.0 - k if wind_end > 0.0 else 0.0, k)
	var hold := hit_at + (_action_len - hit_at) * 0.35
	if t < hold:
		return Vector2(0.0, 1.0)
	return Vector2(0.0, 1.0 - _ease((t - hold) / (_action_len - hold)))


func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## Breathing, the walk cycle, ears and tail sway.
## Offsets held on top of the base pose until cleared (eased).
var relax := {}
var _relax_now := {}
## How far the breathing is kept off the arms (0-1): see the two-handed
## holds in _process.
var _seq_hands := 0.0
const STAFF_USERS := ["mage", "cleric"]


func _base_pose() -> Dictionary:
	var breathe := sin(_time * 2.0)
	var stride := sin(_walk_phase) * _walk
	var bob := absf(cos(_walk_phase)) * _walk
	match _style:
		"float":
			return {
				"Tail": Vector3(sin(_time * 3.0) * 15.0, sin(_time * 2.2) * 25.0, 0),
				"lean": Vector3(8.0 * _walk + sin(_time * 1.3) * 4.0, 0, sin(_time * 1.7) * 6.0),
				"step": Vector3(0, sin(_time * 2.6) * 0.12, 0),
			}
		"wall":
			# Gale Maw: a slow breath; its paws drift and bob on their own.
			return {
				"Tail": Vector3(0, sin(_time * 0.6) * 4.0, sin(_time * 0.9) * 3.0),
				"ArmL": Vector3(sin(_time * 0.8) * 4.0, sin(_time * 0.5) * 5.0, sin(_time * 1.1) * 3.0),
				"ArmR": Vector3(sin(_time * 0.9 + 1.5) * 4.0, sin(_time * 0.6 + 1.0) * 5.0, sin(_time * 1.0 + 2.0) * 3.0),
				"lean": Vector3(breathe * 0.6, 0, 0),
				"step": Vector3(0, breathe * 0.04, 0),
			}
		"quad":
			return {
				"Head": Vector3(breathe * 3.0 + bob * 5.0, sin(_time * 0.7) * 10.0 * (1.0 - _walk), 0),
				"LegL": Vector3(-stride * 30.0, 0, 0),
				"LegR": Vector3(stride * 30.0, 0, 0),
				"LegBL": Vector3(stride * 30.0, 0, 0),
				"LegBR": Vector3(-stride * 30.0, 0, 0),
				"WingL": Vector3(0, 0, sin(_time * 3.0) * 8.0 + bob * 20.0),
				"WingR": Vector3(0, 0, -sin(_time * 3.0) * 8.0 - bob * 20.0),
				"Tail": Vector3(sin(_time * 1.3) * 4.0, sin(_time * 1.8) * 12.0 + stride * 15.0, 0),
				"step": Vector3(0, breathe * 0.02 + bob * 0.06, 0),
			}
	# Biped locomotion & alive idle:
	#   - Asymmetrical contrapposto idle (gentle weight shift + delayed arm breath)
	#   - Weighted walk -> athletic run continuum (hip drop on plant, counter-twist,
	#     phase-lagged knee & elbow recovery, forward lean, and turn banking)
	#   - Weapon-out ready stance blended smoothly via _armed_w
	if still:
		# Lying or sitting: soft breath in chest & head, no arm/leg standing sway.
		return {
			"Head": Vector3(breathe * 1.1, sin(_time * 0.42) * 1.8, 0),
			"Chest": Vector3(-breathe * 1.0, 0, sin(_time * 0.35) * 0.6),
			"Tail": Vector3(sin(_time * 1.6) * 3.0, sin(_time * 2.3 + 1.0) * 5.0, 0),
		}
	if fighter.team == Combatant.Team.PARTY and fighter.has_meta("knocked") and not fighter.is_down:
		# Standing stun / reeling dizzy loop (e.g. Shout push-stun): buckled knees,
		# hunched swaying chest, drooping arms, and head rolling woozily under dizzy stars.
		var w1 := sin(_time * 4.4)
		var w2 := cos(_time * 4.4)
		return {
			"Head": Vector3(18.0 + w1 * 7.0, w2 * 16.0, w1 * 12.0),
			"Chest": Vector3(16.0 + w2 * 4.0, w1 * 6.0, w1 * 9.0),
			"ArmL": Vector3(-18.0 + w1 * 6.0, 0.0, -10.0 + w2 * 5.0),
			"ArmR": Vector3(-16.0 - w1 * 6.0, 0.0, 10.0 - w2 * 5.0),
			"ForearmL": Vector3(-34.0, 0.0, 0.0),
			"ForearmR": Vector3(-30.0, 0.0, 0.0),
			"LegL": Vector3(-22.0, 0.0, -6.0),
			"LegR": Vector3(-18.0, 0.0, 6.0),
			"ShinL": Vector3(36.0, 0.0, 0.0),
			"ShinR": Vector3(32.0, 0.0, 0.0),
			"lean": Vector3(4.0, 0.0, w1 * 5.0),
			"step": Vector3(w1 * 0.04, -0.10, 0.0),
			"Tail": Vector3(-10.0, w1 * 10.0, 0.0),
		}
	var idle_w := 1.0 - _walk
	var arm_breath := sin(_time * 2.0 - 0.55) * (1.0 - _seq_hands)  # slight phase lag behind chest
	var sway := sin(_time * 0.52) * idle_w  # slow natural weight shift at rest
	# Stride kinematics: phase-lagged knees bend sharply on swing-through and straighten before heel-strike.
	var s_raw := sin(_walk_phase)
	var knee_l := maxf(0.0, cos(_walk_phase - 0.48))
	var knee_r := maxf(0.0, -cos(_walk_phase - 0.48))
	var plant_l := maxf(0.0, -s_raw) * 0.22  # subtle knee cushion on weight-bearing foot
	var plant_r := maxf(0.0, s_raw) * 0.22
	var leg_amp := lerpf(32.0, 50.0, _run) * _walk
	var knee_amp := lerpf(44.0, 74.0, _run) * _walk
	var leg_l_x := -s_raw * leg_amp - (maxf(0.0, s_raw) * 8.0 * _run * _walk) + idle_w * (-2.5 + sway * 2.0)
	var leg_r_x := s_raw * leg_amp - (maxf(0.0, -s_raw) * 8.0 * _run * _walk) + idle_w * (2.5 - sway * 2.0)
	var shin_l_x := 3.5 + idle_w * (2.0 + maxf(0.0, sway) * 4.5) + _walk * (5.0 + 7.0 * _run) + knee_amp * (knee_l + plant_l)
	var shin_r_x := 3.5 + idle_w * (2.0 + maxf(0.0, -sway) * 4.5) + _walk * (5.0 + 7.0 * _run) + knee_amp * (knee_r + plant_r)

	# Arms: relaxed swing while walking -> bent athletic pump while running.
	var arm_amp := lerpf(26.0, 44.0, _run) * _walk
	var arm_l := Vector3(
		s_raw * arm_amp - 6.0 * _run * _walk,
		0.0,
		-2.5 - arm_breath * 1.6 - _walk * 2.0 + 4.0 * _run * _walk
	)
	var arm_r := Vector3(
		-s_raw * arm_amp - 6.0 * _run * _walk,
		0.0,
		2.5 + arm_breath * 1.6 + _walk * 2.0 - 4.0 * _run * _walk
	)
	var fore_base := lerpf(11.0, 20.0, _walk) + 34.0 * _run * _walk
	var fore_l_x := -(fore_base + maxf(0.0, -s_raw) * lerpf(22.0, 32.0, _run) * _walk) - arm_breath * 1.5
	var fore_r_x := -(fore_base + maxf(0.0, s_raw) * lerpf(22.0, 32.0, _run) * _walk) - arm_breath * 1.5

	# Grounded double-frequency bounce (sinks on heel-strike, rises through passing step) + lateral weight transfer.
	var bounce := -cos(_walk_phase * 2.0)  # -1 at plant, +1 at mid-stride passing
	var step_y := breathe * 0.009 * idle_w + _walk * (lerpf(-0.008, -0.020, _run) + bounce * lerpf(0.030, 0.052, _run))
	var step_x := sway * 0.018 + s_raw * 0.022 * _walk * (1.0 - 0.35 * _run)

	# Spine counter-twist, weight roll, forward sprint pitch, and turn banking.
	var chest_x := -breathe * 1.1 * idle_w + (3.5 + 8.5 * _run) * _walk
	var chest_y := (sin(_time * 0.44) * 2.2 + sin(_time * 0.21) * 1.2) * idle_w - s_raw * lerpf(4.8, 7.5, _run) * _walk
	var chest_z := -sway * 1.8 + s_raw * lerpf(2.2, 3.6, _run) * _walk + _turn_bank * (4.5 + 4.0 * _run)
	var lean_x := lerpf(4.0, 7.5, _run) * _walk
	var lean_z := _turn_bank * (3.2 + 3.0 * _run)
	# Head counter-pitches against sprint lean and leads into turns.
	var head_x := breathe * 1.4 * idle_w - (2.5 + 6.5 * _run) * _walk + bounce * 2.4 * _walk
	var head_y := (sin(_time * 0.63) * 3.0 + sin(_time * 0.29 + 1.1) * 2.0) * idle_w + _turn_bank * 12.0
	var head_z := -_turn_bank * 3.5

	var weap_r := Vector3.ZERO
	var has_weap_r := false
	var leg_l_z := -1.5 * idle_w
	var leg_r_z := 1.5 * idle_w

	# Weapon-out ready stance overlay (Knight low-outward guard, Mage/Cleric staff, etc.).
	if _armed_w > 0.005:
		var aw := _armed_w
		var bob_arm := bounce * lerpf(2.2, 4.2, _run) * _walk
		if fighter.class_id == "knight":
			# Low-outward guard: shield angled forward-left, sword arm relaxed & angled
			# out to the right so the blade sits cleanly low-outward (and trails back when sprinting).
			var shield_arm := Vector3(-28.0 + s_raw * 6.0 * _walk - 8.0 * _run * _walk + bob_arm, -12.0, 12.0 - 2.0 * _run)
			var sword_arm := Vector3(10.0 + 16.0 * _run * _walk - s_raw * 8.0 * _walk + bob_arm, 0.0, 20.0 + 2.0 * _run)
			arm_l = arm_l.lerp(shield_arm, aw)
			arm_r = arm_r.lerp(sword_arm, aw)
			fore_l_x = lerpf(fore_l_x, -(40.0 + 6.0 * _walk + 6.0 * _run), aw)
			fore_r_x = lerpf(fore_r_x, -(26.0 + 4.0 * _walk + maxf(0.0, s_raw) * 10.0 * _walk), aw)
			# Keep WeapR.y == 0 so _hold_steady maintains exact blade stability during walking.
			weap_r = Vector3(42.0, 0.0, -28.0) * aw
			has_weap_r = true
			chest_y = lerpf(chest_y, clampf(chest_y - 7.5 * idle_w, -12.0, 12.0), aw)
			head_y = lerpf(head_y, head_y + 7.5 * idle_w, aw)
			chest_x += 3.0 * idle_w * aw
			leg_l_x = lerpf(leg_l_x, -6.0 + sway * 1.5, idle_w * aw)
			leg_r_x = lerpf(leg_r_x, 6.0 - sway * 1.5, idle_w * aw)
			shin_l_x += 8.0 * idle_w * aw
			shin_r_x += 8.0 * idle_w * aw
			step_y -= 0.020 * idle_w * aw
		elif STAFF_USERS.has(fighter.class_id):
			# Staff carried steadily forward-right instead of swinging like a pendulum.
			var staff_arm := Vector3(-18.0 - s_raw * 8.0 * _walk + bob_arm, 0.0, -4.0)
			arm_r = arm_r.lerp(staff_arm, aw)
			fore_r_x = lerpf(fore_r_x, -(24.0 + 8.0 * _walk + 6.0 * _run), aw)
			if idle_w > 0.2:
				arm_l = arm_l.lerp(Vector3(-10.0, 0.0, 5.0), aw * idle_w)
				fore_l_x = lerpf(fore_l_x, -22.0, aw * idle_w)
		else:
			# Other armed party classes: lighter damped weapon arm & alert stance.
			arm_r = arm_r.lerp(Vector3(-16.0 - s_raw * 14.0 * _walk + bob_arm, 0.0, -4.0), aw * 0.75)
			fore_r_x = lerpf(fore_r_x, -(22.0 + 14.0 * _walk), aw * 0.75)

	# Grandia 2-style coiled battle-ready stance when locked in & in reach.
	# Upper body stays coiled on target even while strafing/backpedaling; legs step underneath.
	if _ready_stance_w > 0.005:
		var rw := _ready_stance_w
		var leg_rw := rw * idle_w
		var pulse := sin(_time * 3.8)
		var step_bob := bounce * 2.4 * _walk
		lean_z *= 1.0 - 0.6 * rw
		match fighter.class_id:
			"knight":
				# Drop low behind the kite shield, sword cocked back-and-out ready to whip across.
				arm_l = arm_l.lerp(Vector3(-64.0 + pulse * 1.8 + step_bob, -22.0, 18.0), rw)
				fore_l_x = lerpf(fore_l_x, -52.0 - pulse * 1.5, rw)
				arm_r = arm_r.lerp(Vector3(22.0 - pulse * 2.0 + step_bob, 0.0, 26.0), rw)
				fore_r_x = lerpf(fore_r_x, -42.0 - pulse * 2.0, rw)
				weap_r = weap_r.lerp(Vector3(28.0, 0.0, -26.0), rw)
				has_weap_r = true
				chest_x = lerpf(chest_x, 8.0 + pulse * 1.2, rw)
				chest_y = lerpf(chest_y, -11.0, rw)
				chest_z = lerpf(chest_z, 0.0, rw * 0.75)
				head_x = lerpf(head_x, -4.0 + pulse * 0.8, rw)
				head_y = lerpf(head_y, 11.0, rw)
				leg_l_x = lerpf(leg_l_x, -16.0, leg_rw)
				leg_r_x = lerpf(leg_r_x, 14.0, leg_rw)
				leg_l_z = lerpf(leg_l_z, -6.0, leg_rw)
				leg_r_z = lerpf(leg_r_z, 6.0, leg_rw)
				shin_l_x = lerpf(shin_l_x, 24.0 + pulse * 1.5, leg_rw) + 8.0 * rw * _walk
				shin_r_x = lerpf(shin_r_x, 22.0 + pulse * 1.5, leg_rw) + 8.0 * rw * _walk
				step_x = lerpf(step_x, 0.0, leg_rw)
				step_y = lerpf(step_y, -0.060 - pulse * 0.006, leg_rw) - 0.032 * rw * _walk
			"mage":
				# Staff braced upright-right, free left palm raised forward priming spell energy.
				arm_r = arm_r.lerp(Vector3(-24.0 + pulse * 2.0 + step_bob, 0.0, 10.0), rw)
				fore_r_x = lerpf(fore_r_x, -46.0 - pulse * 1.5, rw)
				weap_r = weap_r.lerp(Vector3(16.0, 0.0, -8.0), rw)
				has_weap_r = true
				arm_l = arm_l.lerp(Vector3(-62.0 - pulse * 2.5 + step_bob, 0.0, 8.0), rw)
				fore_l_x = lerpf(fore_l_x, -56.0 + pulse * 2.0, rw)
				chest_x = lerpf(chest_x, 5.0 + pulse * 1.0, rw)
				chest_y = lerpf(chest_y, 10.0, rw)
				head_x = lerpf(head_x, -2.0, rw)
				head_y = lerpf(head_y, -10.0, rw)
				step_y = lerpf(step_y, -0.035 - pulse * 0.005, leg_rw) - 0.018 * rw * _walk
			"cleric":
				arm_r = arm_r.lerp(Vector3(-30.0 + pulse * 1.8 + step_bob, 0.0, 12.0), rw)
				fore_r_x = lerpf(fore_r_x, -54.0, rw)
				arm_l = arm_l.lerp(Vector3(-42.0 + step_bob, 0.0, 16.0), rw)
				fore_l_x = lerpf(fore_l_x, -64.0, rw)
				chest_x = lerpf(chest_x, 5.0 + pulse * 1.0, rw)
				chest_y = lerpf(chest_y, -8.0, rw)
				head_y = lerpf(head_y, 8.0, rw)
				step_y = lerpf(step_y, -0.03, leg_rw) - 0.016 * rw * _walk
			"monk":
				# Tight low boxing guard, shoulders rolled, bouncing lightly on the balls of the feet.
				arm_l = arm_l.lerp(Vector3(-78.0 + pulse * 2.5 + step_bob, 0.0, 20.0), rw)
				fore_l_x = lerpf(fore_l_x, -72.0, rw)
				arm_r = arm_r.lerp(Vector3(-76.0 - pulse * 2.5 + step_bob, 18.0, -6.0), rw)
				fore_r_x = lerpf(fore_r_x, -74.0, rw)
				chest_x = lerpf(chest_x, 8.0, rw)
				chest_y = lerpf(chest_y, -14.0, rw)
				head_y = lerpf(head_y, 14.0, rw)
				leg_l_x = lerpf(leg_l_x, -20.0, leg_rw)
				leg_r_x = lerpf(leg_r_x, 16.0, leg_rw)
				shin_l_x = lerpf(shin_l_x, 28.0, leg_rw) + 8.0 * rw * _walk
				shin_r_x = lerpf(shin_r_x, 30.0, leg_rw) + 8.0 * rw * _walk
				step_y = lerpf(step_y, -0.10 - pulse * 0.012, leg_rw) - 0.04 * rw * _walk
			"assassin":
				# Low predator crouch, twin daggers tucked low and poised.
				arm_l = arm_l.lerp(Vector3(-22.0 + step_bob, 0.0, -14.0), rw)
				fore_l_x = lerpf(fore_l_x, -64.0, rw)
				arm_r = arm_r.lerp(Vector3(18.0 + step_bob, 0.0, 18.0), rw)
				fore_r_x = lerpf(fore_r_x, -56.0, rw)
				chest_x = lerpf(chest_x, 14.0 + pulse * 1.4, rw)
				chest_y = lerpf(chest_y, -12.0, rw)
				head_x = lerpf(head_x, -10.0, rw)
				head_y = lerpf(head_y, 12.0, rw)
				leg_l_x = lerpf(leg_l_x, -26.0, leg_rw)
				leg_r_x = lerpf(leg_r_x, 22.0, leg_rw)
				shin_l_x = lerpf(shin_l_x, 38.0, leg_rw) + 10.0 * rw * _walk
				shin_r_x = lerpf(shin_r_x, 36.0, leg_rw) + 10.0 * rw * _walk
				step_y = lerpf(step_y, -0.11 - pulse * 0.008, leg_rw) - 0.045 * rw * _walk
			"archer":
				# Side-on stance, bow half-raised, right hand near the string.
				arm_l = arm_l.lerp(Vector3(-68.0 + pulse * 1.5 + step_bob, 0.0, -6.0), rw)
				fore_l_x = lerpf(fore_l_x, -14.0, rw)
				arm_r = arm_r.lerp(Vector3(-36.0 + step_bob, 24.0, 14.0), rw)
				fore_r_x = lerpf(fore_r_x, -76.0, rw)
				chest_y = lerpf(chest_y, -14.0, rw)
				head_y = lerpf(head_y, 14.0, rw)
				leg_l_x = lerpf(leg_l_x, -14.0, leg_rw)
				leg_r_x = lerpf(leg_r_x, 14.0, leg_rw)
				shin_l_x = lerpf(shin_l_x, 18.0, leg_rw) + 6.0 * rw * _walk
				shin_r_x = lerpf(shin_r_x, 18.0, leg_rw) + 6.0 * rw * _walk
				step_y = lerpf(step_y, -0.045, leg_rw) - 0.02 * rw * _walk

	var out := {
		"Head": Vector3(head_x, head_y, head_z),
		"ArmL": arm_l,
		"ArmR": arm_r,
		"ForearmL": Vector3(fore_l_x, 0, 0),
		"ForearmR": Vector3(fore_r_x, 0, 0),
		"LegL": Vector3(leg_l_x, 0, leg_l_z),
		"LegR": Vector3(leg_r_x, 0, leg_r_z),
		"ShinL": Vector3(shin_l_x, 0, 0),
		"ShinR": Vector3(shin_r_x, 0, 0),
		"Chest": Vector3(chest_x, chest_y, chest_z),
		"Tail": Vector3(sin(_time * 1.6) * 5.0 + 6.0 * _run * _walk, sin(_time * 2.3 + 1.0) * 10.0 + s_raw * lerpf(18.0, 26.0, _run) * _walk - _turn_bank * 14.0, 0),
		"lean": Vector3(lean_x, 0, lean_z),
		"step": Vector3(step_x, step_y, 0),
	}
	if has_weap_r:
		out["WeapR"] = weap_r
	return out


func _ease_extra(delta: float) -> void:
	var k := 1.0 if _time < 0.3 else 1.0 - exp(-delta * EXTRA_RATE)
	for key in extra:
		_extra_now[key] = Vector3(_extra_now.get(key, Vector3.ZERO)).lerp(Vector3(extra[key]), k)
	for key in _extra_now.keys():
		if not extra.has(key):
			var v := Vector3(_extra_now[key]).lerp(Vector3.ZERO, k)
			if v.length() < 0.05:
				_extra_now.erase(key)
			else:
				_extra_now[key] = v


## Effective weight/size for Footsteps: accounts for native-sized large
## enemies (golems, living armor, rams, dragons) whose body.scale stays 1.0.
func _footstep_size() -> float:
	var s := fighter.scale.y * (body.scale.y if body else 1.0)
	var id := fighter.scene_file_path.get_file().get_basename()
	match id:
		"haywire_automaton":
			s = maxf(s, 2.35)
		"stone_golem", "training_golem":
			s = maxf(s, 1.85)
		"ogre_warrior":
			s = maxf(s * 1.25, 1.65)
		"living_armor":
			s = maxf(s, 1.55)
		"dragon_hatchling":
			s = maxf(s, 1.50)
		"ironback_ram":
			s = maxf(s, 1.45)
	if fighter.body_radius >= 0.85:
		s = maxf(s, fighter.body_radius / 0.58)
	return s


func _footstep_ground() -> String:
	var id := fighter.scene_file_path.get_file().get_basename()
	if id == "living_armor" or id == "haywire_automaton" or id == "defective_sentry":
		return "metal"
	return ""


func _is_armed_stance() -> bool:
	return fighter != null and fighter.team == Combatant.Team.PARTY and joints.has("WeapR")


## Smoothly damps every joint, lean, and body step toward the composed target
## pose so transitions (start/stop walking, walk->run, sit/stand, weapon draw)
## never snap on a single frame. Combat sequences use a crisp high rate so
## timed attacks and parries stay snappy.
func _smooth_pose(target: Dictionary, delta: float) -> Dictionary:
	var in_combat_move := not _seq.is_empty() or _action != "" \
			or float(_flurry["ArmL"]) >= 0.0 or float(_flurry["ArmR"]) >= 0.0
	if not _pose_ready or _time < 0.3 or in_combat_move:
		_pose_now = target.duplicate()
		_pose_ready = true
		return _pose_now
	var rot_rate := 15.0
	var step_rate := 17.0
	var k_rot := 1.0 - exp(-rot_rate * delta)
	var k_step := 1.0 - exp(-step_rate * delta)
	var all_keys: Dictionary = {}
	for key in target:
		all_keys[key] = true
	for key in _pose_now:
		all_keys[key] = true
	for key in all_keys:
		if key == "GripR" or key == "GripL" or key == "Draw" or key == "Nock" or key == "WeapR" or key == "WeapL":
			# Weapon wrist & bow/grip channels stay exact (no lag vs _hold_steady / arrow).
			if target.has(key):
				_pose_now[key] = target[key]
			else:
				_pose_now.erase(key)
			continue
		var want: Vector3 = Vector3(target.get(key, Vector3.ZERO))
		var cur: Vector3 = Vector3(_pose_now.get(key, Vector3.ZERO))
		var is_pos_key: bool = key == "step" or key == "shrug"
		var next_v: Vector3 = cur.lerp(want, k_step if is_pos_key else k_rot)
		if not target.has(key) and next_v.length() < (0.002 if is_pos_key else 0.02):
			_pose_now.erase(key)
		else:
			_pose_now[key] = next_v
	return _pose_now


## Held poses straight to where they're going (no easing).
func snap_extra() -> void:
	_extra_now = extra.duplicate()
	_pose_ready = false



func _find_ponytail() -> void:
	if body == null:
		return
	_pony = body.find_child("Ponytail", true, false) as Node3D
	if _pony:
		_pony_rest = _pony.rotation_degrees
		_pony_tip = _pony.find_child("PonytailTip", true, false) as Node3D
		if _pony_tip:
			_pony_tip_rest = _pony_tip.rotation_degrees


## Spring-damper wind and movement inertia for Wyr's centered ponytail.
func _tick_ponytail(delta: float, moved: Vector3) -> void:
	if _pony == null:
		_find_ponytail()
		if _pony == null:
			return
	var dt := minf(delta, 0.05)
	var yaw_now := fighter.global_rotation.y
	var yaw_rate := wrapf(yaw_now - _last_yaw, -PI, PI) / maxf(dt, 0.001)
	_last_yaw = yaw_now
	# Transform world motion into fighter-local space (-Z is forward).
	var local_v := fighter.global_basis.inverse() * (moved / maxf(dt, 0.001))
	if speed_override >= 0.0 and local_v.length() < 0.1:
		local_v = Vector3(0, 0, -speed_override)
	var fwd := clampf(-local_v.z, -4.0, 7.0)
	var side := clampf(local_v.x, -4.0, 4.0)
	# Layered ambient breeze + stride bob + movement trail + turn swing.
	var wind_x := sin(_time * 1.7) * 3.8 + sin(_time * 3.3 + 0.8) * 1.8
	var wind_z := sin(_time * 1.25 + 0.5) * 4.5 + cos(_time * 2.6) * 2.0
	var bob_x := sin(_walk_phase * 2.0) * 5.0 * _walk
	var target_x := clampf(-fwd * 6.5 + wind_x + bob_x, -48.0, 14.0)
	var target_z := clampf(side * 5.5 + clampf(yaw_rate * 4.2, -24.0, 24.0) + wind_z, -30.0, 30.0)
	var target := Vector3(target_x, 0.0, target_z)
	# Damped spring on the root joint.
	var acc := (target - _pony_rot) * 42.0 - _pony_vel * 7.5
	_pony_vel += acc * dt
	_pony_rot += _pony_vel * dt
	_pony.rotation_degrees = _pony_rest + _pony_rot
	# Softer, delayed follow-through spring on the lower tip joint.
	if _pony_tip:
		var tip_target := Vector3(
			clampf(_pony_rot.x * 0.55 + sin(_time * 2.1 - 0.7) * 3.5, -28.0, 22.0),
			0.0,
			clampf(_pony_rot.z * 0.75 + sin(_time * 1.5 - 0.6) * 4.0, -34.0, 34.0)
		)
		var tip_acc := (tip_target - _pony_tip_rot) * 28.0 - _pony_tip_vel * 5.5
		_pony_tip_vel += tip_acc * dt
		_pony_tip_rot += _pony_tip_vel * dt
		_pony_tip.rotation_degrees = _pony_tip_rest + _pony_tip_rot


func _apply(pose: Dictionary) -> void:
	# Poses read "negative X = forward" (arms and legs swing forward; a
	# head or the whole body tips back): Godot's X turn is the other way.
	var flip := Vector3(-1, 1, 1)
	for j in joints:
		(joints[j] as Node3D).rotation_degrees = Vector3(rest[j]) + Vector3(pose.get(j, Vector3.ZERO)) * flip
	var shrug := Vector3(pose.get("shrug", Vector3.ZERO))
	for j in ["ArmL", "ArmR"]:
		if joints.has(j) and rest_pos.has(j):
			(joints[j] as Node3D).position = Vector3(rest_pos[j]) + shrug
	if joints.has("Head") and rest_pos.has("Head"):
		(joints["Head"] as Node3D).position = Vector3(rest_pos["Head"]) + Vector3(0.0, -shrug.y * 0.42, 0.0)
	_apply_grips(pose)
	_apply_bow(pose)
	var lean := Vector3(pose.get("lean", Vector3.ZERO)) * flip
	var step := Vector3(pose.get("step", Vector3.ZERO))
	body.rotation_degrees = lean
	# Lean about the feet, not the middle: the feet stay where they were.
	var feet := Vector3(0, -body_rest.y, 0)
	body.position = body_rest + feet - body.basis.orthonormalized() * feet + step * body.scale.x
	if _fly_t >= 0.0:
		var k := minf(_fly_t / FLY_SECONDS, 1.0)
		var start := fighter.to_local(_fly_from) - body_rest
		body.position += start * (1.0 - _ease(k)) + Vector3(0, sin(k * PI) * 2.0, 0)
		body.rotation_degrees.x += (1.0 - k) * 720.0  # tumbling as it flies
		if k >= 1.0:
			_fly_t = -1.0


## Sliding a held weapon through the hand (Thiago, 30 Nov: the Cleric
## plants her staff): "GripR" / "GripL" in a pose, x in metres: how far the
## hand slides up the weapon toward its tip (the weapon moves down through
## the hand, along its own length). Where each weapon sits in the hand,
## and its length's direction (toward the tip, in its own space), found the
## first time.
var _grip_rest := {}
var _gripping := {}


func _apply_grips(pose: Dictionary) -> void:
	for side in ["R", "L"]:
		var key: String = "Grip" + side
		var j: String = "Weap" + side
		if not joints.has(j):
			continue
		var w: Node3D = joints[j]
		var slide := Vector3(pose.get(key, Vector3.ZERO)).x
		var sliding := absf(slide) > 0.0001
		if not sliding and not _gripping.get(j, false):
			continue  # (not sliding: hands off, wherever the weapon is)
		if not _grip_rest.has(j):
			_grip_rest[j] = [w.position, _weapon_axis(w)]
		var at: Array = _grip_rest[j]
		w.position = Vector3(at[0]) - w.basis * (Vector3(at[1]) * slide)
		_gripping[j] = sliding  # (back at rest: let go after this frame)
		_cord(side, w, slide < -0.3)


## A thrown weapon on a cord (Thiago, 30 Nov: the Assassin's Hook): a
## negative grip slide past the hand sends the weapon out along its length,
## and a cord runs from the hand to it.
var _cords := {}


func _cord(side: String, w: Node3D, shown: bool) -> void:
	var cord: MeshInstance3D = _cords.get(side)
	if cord == null:
		if not shown:
			return
		cord = MeshInstance3D.new()
		cord.name = "Cord" + side
		cord.mesh = BoxMesh.new()
		cord.material_override = Figure.material(Color(0.3, 0.26, 0.22))
		cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fighter.add_child(cord)
		_cords[side] = cord
	cord.visible = shown
	if not shown:
		return
	var a := hand_point(side)
	var b := w.global_position
	var length := maxf(a.distance_to(b), 0.01)
	(cord.mesh as BoxMesh).size = Vector3(0.015, 0.015, length)
	var dir := (b - a) / length
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
	cord.global_transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)


## The Archer's bowstring and arrow (Thiago, 30 Nov): "Draw" in a pose (x,
## 0-1) pulls the string's middle back to the right hand, a V from the bow's
## tips; let go (Draw dropping fast) and it snaps straight and quivers.
## "Nock" (x over 0.9: it shows late in a blend) puts an arrow in the right hand, lying on the bow
## once the string is drawn. Any figure with a string on WeapL (a thin, tall
## box) gets this; the string is rebuilt as two halves the first time.
var _bow := {}
var _bow_peak := 0.0  # how far it's been drawn since last let go
var _twang := -1.0  # seconds since the string was let go
const TWANG_SECONDS := 0.3
const ARROW_LENGTH := 0.8


func _apply_bow(pose: Dictionary) -> void:
	if _bow.is_empty():
		_bow = _find_bow()
		if _bow.is_empty():
			_bow = {"none": true}
	if _bow.has("none"):
		return
	var parent: Node3D = _bow["parent"]
	var top: Vector3 = _bow["top"]
	var bottom: Vector3 = _bow["bottom"]
	var mid := (top + bottom) * 0.5
	var draw := clampf(Vector3(pose.get("Draw", Vector3.ZERO)).x, 0.0, 1.0)
	var dt := get_process_delta_time()
	if draw < 0.1 and _bow_peak > 0.6:
		_twang = 0.0
		_bow_peak = 0.0
	elif _twang >= 0.0:
		_twang += dt
		if _twang > TWANG_SECONDS:
			_twang = -1.0
	_bow_peak = maxf(_bow_peak, draw)
	# The string only goes to a hand that's at it: behind the bow, near its
	# line (not one still on its way from the quiver).
	var hand := parent.to_local(right_hand_point())
	var reach := clampf(1.0 - (absf(hand.x) - 0.15) / 0.2, 0.0, 1.0) * clampf((hand.z - mid.z + 0.05) / 0.1, 0.0, 1.0)
	var pull := draw * reach
	var nock := mid.lerp(hand, pull)
	if _twang >= 0.0 and draw < 0.05:
		var k := _twang / TWANG_SECONDS
		nock.z += sin(k * TAU * 3.0) * 0.07 * (1.0 - k) * (1.0 - k)
	_segment(_bow["upper"], top, nock)
	_segment(_bow["lower"], nock, bottom)
	# The arrow, its nock in the hand: hanging down the quiver as it's
	# pulled out, swinging onto the bow (through the grip) as it's drawn.
	var arrow: Node3D = _bow["arrow"]
	var shown := Vector3(pose.get("Nock", Vector3.ZERO)).x > 0.9
	arrow.visible = shown
	if not shown:
		return
	var hand_w := right_hand_point()
	var hang := Vector3.DOWN
	var quiver: Node3D = _bow.get("quiver")
	if quiver and is_instance_valid(quiver):
		hang = -quiver.global_basis.y.normalized()
	var to_grip := (parent.global_position - hand_w).normalized()
	var along := hang.slerp(to_grip, clampf(pull * 1.5, 0.0, 1.0)).normalized()
	var up := Vector3.UP if absf(along.y) < 0.95 else Vector3.FORWARD
	arrow.global_transform = Transform3D(Basis.looking_at(along, up), hand_w)
	# long enough to reach past the bow however far it's drawn
	var reach_len := maxf(ARROW_LENGTH, hand_w.distance_to(parent.global_position) + 0.12)
	arrow.scale = Vector3(1, 1, reach_len / ARROW_LENGTH)


## Where the right hand is (the middle of the forearm's far end), world.
func right_hand_point() -> Vector3:
	return hand_point("R")


## Where a hand is ("R" / "L"; the middle of the forearm's far end), world.
func hand_point(side: String) -> Vector3:
	var fore: Node3D = joints.get("Forearm" + side, joints.get("Arm" + side))
	if fore == null:
		return Vector3.ZERO
	if not fore.has_meta("hand_at"):
		var best := Vector3.ZERO
		var bd := -1.0
		for m in fore.find_children("*", "MeshInstance3D", false, false):
			var mi := m as MeshInstance3D
			var c: Vector3 = mi.transform * mi.get_aabb().get_center()
			if c.length() > bd:
				bd = c.length()
				best = c
		fore.set_meta("hand_at", best)
	return fore.to_global(Vector3(fore.get_meta("hand_at")))


func _find_bow() -> Dictionary:
	if not joints.has("WeapL"):
		return {}
	var w: Node3D = joints["WeapL"]
	for m in w.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.mesh is BoxMesh:
			continue
		var size: Vector3 = (mi.mesh as BoxMesh).size
		if size.y < 0.5 or size.x > 0.02 or size.z > 0.02:
			continue
		var parent := mi.get_parent() as Node3D
		var half := mi.transform.basis * Vector3(0, size.y * 0.5, 0)
		var out := {"parent": parent, "top": mi.position + half, "bottom": mi.position - half, "thick": size.x}
		for side in ["upper", "lower"]:
			var seg := MeshInstance3D.new()
			seg.name = "String" + side.capitalize()
			seg.mesh = BoxMesh.new()
			seg.material_override = mi.material_override
			if seg.material_override == null and mi.mesh.surface_get_material(0):
				seg.material_override = mi.mesh.surface_get_material(0)
			parent.add_child(seg)
			out[side] = seg
		mi.visible = false
		# the quiver: what holds the little feathered arrow ends
		for q in fighter.find_children("*", "MeshInstance3D", true, false):
			var qm := q as MeshInstance3D
			if qm.mesh is BoxMesh and ((qm.mesh as BoxMesh).size - Vector3(0.035, 0.16, 0.035)).length() < 0.001:
				out["quiver"] = qm.get_parent()
				break
		out["arrow"] = _make_arrow()
		parent.add_child(out["arrow"])
		(out["arrow"] as Node3D).visible = false
		return out
	return {}


## A box from a to b (the parent's space), as thick as the string.
func _segment(seg: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var length := maxf(a.distance_to(b), 0.001)
	var box := seg.mesh as BoxMesh
	var t := float(_bow["thick"])
	box.size = Vector3(t, length, t)
	var y := (b - a) / length
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	seg.transform = Transform3D(Basis(x, y, z), (a + b) * 0.5)


## The nocked arrow: a wooden shaft along -z from the string, a steel head,
## red feathers at the tail (like the ones in her quiver).
static func _make_arrow() -> Node3D:
	var arrow := Node3D.new()
	arrow.name = "NockedArrow"
	var parts := [
		[Vector3(0.02, 0.02, ARROW_LENGTH), Vector3(0, 0, -ARROW_LENGTH * 0.5), Color(0.55, 0.4, 0.25)],
		[Vector3(0.045, 0.045, 0.09), Vector3(0, 0, -ARROW_LENGTH - 0.03), Color(0.62, 0.64, 0.66)],
		[Vector3(0.006, 0.06, 0.12), Vector3(0, 0, -0.09), Color(0.62, 0.2, 0.18)],
		[Vector3(0.06, 0.006, 0.12), Vector3(0, 0, -0.09), Color(0.62, 0.2, 0.18)],
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = p[0]
		m.mesh = box
		m.position = p[1]
		m.material_override = Figure.material(p[2])
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.add_child(m)
	return arrow


## A held weapon's length: the direction toward its far end (the tip: the
## end higher at rest), in its own space.
static func _weapon_axis(w: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	var inv := w.global_transform.affine_inverse()
	for m in w.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (m as MeshInstance3D).get_aabb()
		for k in 8:
			var p: Vector3 = inv * ((m as Node3D).global_transform * a.get_endpoint(k))
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
	if first:
		return Vector3.UP
	var axis := Vector3.ZERO
	axis[box.get_longest_axis_index()] = 1.0
	# toward the end further from the hand
	var c := box.get_center()
	if c.dot(axis) < 0.0:
		axis = -axis
	return axis


## Looks only: the figure flies in from `from` (world) to where the fighter
## already stands, in an arc (a Gust Sprite flung by the Gale Maw's paw).
func fly_in(from: Vector3) -> void:
	_fly_from = from
	_fly_t = 0.0


## Back to standing still (revive).
func reset() -> void:
	_action = ""
	_seq = {}
	_queue.clear()
	_pending = []
	attack_ready = false
	_ready_stance_w = 0.0
	_pose_ready = false
	_pose_now.clear()
	_last_pos = fighter.global_position
