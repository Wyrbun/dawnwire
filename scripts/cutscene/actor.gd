class_name Actor
extends RefCounted
## Figures in a cutscene: the same fighters as in a fight (their look and
## animation), without names, reach rings or attack areas, and optionally
## recoloured (extras: soldiers in the bus with other fur and uniforms).

## The knight's own colours (figure.gd), for recolouring extras.
const KNIGHT_FUR := Figure.WYR_FUR
const KNIGHT_FUR_LIGHT := Figure.WYR_LIGHT
const KNIGHT_BLUE := Color(0.25, 0.45, 0.9)


## A figure from a fighter scene, at a spot, facing yaw (radians; 0 = -Z).
static func make(parent: Node3D, scene_path: String, pos: Vector3, yaw := 0.0) -> Combatant:
	var c := (load(scene_path) as PackedScene).instantiate() as Combatant
	parent.add_child(c)
	c.position = pos
	c.rotation.y = yaw
	c.hide_reach = true
	_when_ready(c, func(): _tidy(c))
	# A face that blinks, shows expressions and looks about (Wyr's subtle).
	Face.attach(c, c.class_id == "knight")
	return c


## Sets are put together before they go on screen, and a figure is only
## built once it's in the scene: run this then (or now, if it already is).
static func _when_ready(c: Combatant, f: Callable) -> void:
	if c.is_node_ready():
		f.call()
	else:
		c.ready.connect(f, CONNECT_ONE_SHOT)


## No names, rings or attack areas in a cutscene.
static func _tidy(c: Combatant) -> void:
	c.remove_from_group("combatants")
	for label in c.find_children("*", "Label3D", true, false):
		(label as Label3D).visible = false
	c.update_reach_ring(false, false)
	var area := c.get_node_or_null("AttackRange") as Node3D
	if area:
		area.visible = false
		area.process_mode = Node.PROCESS_MODE_DISABLED


## Swaps colours on a built figure: {old colour: new colour}.
static func recolor(c: Combatant, swaps: Dictionary) -> void:
	_when_ready(c, func(): _recolor_now(c, swaps))


static func _recolor_now(c: Combatant, swaps: Dictionary) -> void:
	var from := {}
	for old in swaps:
		from[Figure.material(old)] = Figure.material(swaps[old])
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override
		if from.has(m):
			(mi as MeshInstance3D).material_override = from[m]


## Walks it from where it is to a point over `seconds` (the walk cycle
## follows); returns the tween.
static func walk(c: Combatant, to: Vector3, seconds: float) -> Tween:
	var from := c.position
	var flat := to - from
	flat.y = 0.0
	if flat.length() > 0.01:
		var want_yaw := atan2(-flat.x, -flat.z)
		var dy := wrapf(want_yaw - c.rotation.y, -PI, PI)
		if absf(dy) > 0.02:
			var turn_t := clampf(absf(dy) / 7.5, 0.08, minf(0.26, maxf(seconds * 0.45, 0.08)))
			var rot_tw := c.create_tween()
			rot_tw.tween_property(c, "rotation:y", c.rotation.y + dy, turn_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if c.anim:
		c.anim.speed_override = flat.length() / maxf(seconds, 0.01)
	var tween := c.create_tween()
	tween.tween_property(c, "position", to, seconds)
	tween.tween_callback(func():
		if c.anim:
			c.anim.speed_override = 0.0)
	return tween


## Plays a move's animation over and over (digging, prying), every
## `every` seconds.
static func loop_action(c: Combatant, action: String, every: float) -> void:
	var timer := Timer.new()
	timer.wait_time = every
	timer.autostart = true
	c.add_child(timer)
	c.set_meta("busy", true)  # no idle fidgets while working
	timer.timeout.connect(func(): c.animate(action))
	_when_ready(c, func(): c.animate(action))


# --- Tools and work --------------------------------------------------------

## A crowbar: [rotation at the wrist, parts] (as Npc's tools): a steel bar
## running on along the arm from the hand, so with the arms reaching
## forward it points ahead, its hooked end out front.
const CROWBAR := [Vector3(-10, 0, 0), [
	["box", Vector3(0.035, 0.85, 0.035), Vector3(0, 0.3, 0), Vector3.ZERO, Color(0.42, 0.44, 0.48)],
	["box", Vector3(0.035, 0.14, 0.035), Vector3(0, 0.75, -0.05), Vector3(-45, 0, 0), Color(0.42, 0.44, 0.48)],
	["box", Vector3(0.04, 0.06, 0.04), Vector3(0, -0.1, 0), Vector3.ZERO, Color(0.55, 0.22, 0.18)],
]]
## Where a hand holds things, in a figure's Body coordinates.
const HAND := Vector3(0.37, -0.16, -0.13)

## Digging with a pickaxe: both hands on the haft, raised over the head
## with the elbows bent, brought down hard, bending at the waist and knees.
const DIG_PICK := {"len": 1.3, "impact": 0.62, "keys": [
	[0.45, {"ArmR": Vector3(-165, 0, -8), "ForearmR": Vector3(-55, 0, 0), "ArmL": Vector3(-150, 0, 18), "ForearmL": Vector3(-70, 0, 0),
			"lean": Vector3(-8, 0, 0), "Chest": Vector3(-6, 0, 0), "Head": Vector3(-12, 0, 0), "LegL": Vector3(-14, 0, 0), "ShinL": Vector3(10, 0, 0)}],
	[0.62, {"ArmR": Vector3(-62, 0, -6), "ForearmR": Vector3(-12, 0, 0), "ArmL": Vector3(-55, 0, 22), "ForearmL": Vector3(-25, 0, 0),
			"lean": Vector3(26, 0, 0), "Head": Vector3(10, 0, 0), "step": Vector3(0, -0.06, -0.05), "LegL": Vector3(-25, 0, 0), "LegR": Vector3(12, 0, 0), "ShinR": Vector3(10, 0, 0)}],
	[0.9, {"ArmR": Vector3(-60, 0, -6), "ForearmR": Vector3(-14, 0, 0), "ArmL": Vector3(-52, 0, 22), "ForearmL": Vector3(-28, 0, 0),
			"lean": Vector3(24, 0, 0), "Head": Vector3(8, 0, 0), "step": Vector3(0, -0.06, -0.05), "LegL": Vector3(-25, 0, 0), "LegR": Vector3(12, 0, 0), "ShinR": Vector3(10, 0, 0)}],
]}
## Shovelling: the blade pushed in with a foot, a scoop lifted and turned at
## the waist, the dirt tossed over the shoulder.
const DIG_SHOVEL := {"len": 1.7, "impact": 1.0, "keys": [
	[0.35, {"ArmR": Vector3(-30, 0, 0), "ForearmR": Vector3(-30, 0, 0), "ArmL": Vector3(-60, 0, 22), "ForearmL": Vector3(-20, 0, 0),
			"lean": Vector3(24, 0, 0), "Head": Vector3(8, 0, 0), "LegL": Vector3(-30, 0, 0), "ShinL": Vector3(25, 0, 0), "LegR": Vector3(10, 0, 0)}],
	[0.55, {"ArmR": Vector3(-34, 0, 0), "ForearmR": Vector3(-35, 0, 0), "ArmL": Vector3(-64, 0, 22), "ForearmL": Vector3(-22, 0, 0),
			"lean": Vector3(28, 0, 0), "Head": Vector3(10, 0, 0), "LegL": Vector3(-32, 0, 0), "ShinL": Vector3(30, 0, 0), "LegR": Vector3(12, 0, 0)}],
	[0.85, {"ArmR": Vector3(-70, 0, 0), "ForearmR": Vector3(-55, 0, 0), "ArmL": Vector3(-80, 0, 15), "ForearmL": Vector3(-40, 0, 0),
			"lean": Vector3(6, -30, 0), "Chest": Vector3(0, -12, 0), "Head": Vector3(0, -20, 0)}],
	[1.0, {"ArmR": Vector3(-120, 0, 0), "ForearmR": Vector3(-40, 0, 0), "ArmL": Vector3(-105, 0, 10), "ForearmL": Vector3(-35, 0, 0),
			"lean": Vector3(-6, -55, 0), "Chest": Vector3(-4, -15, 0), "Head": Vector3(-8, -25, 0), "LegR": Vector3(-6, 0, 0), "ShinR": Vector3(10, 0, 0)}],
	[1.2, {"ArmR": Vector3(-105, 0, 0), "ForearmR": Vector3(-45, 0, 0), "ArmL": Vector3(-95, 0, 10), "ForearmL": Vector3(-40, 0, 0),
			"lean": Vector3(-2, -42, 0), "Chest": Vector3(0, -12, 0), "Head": Vector3(0, -18, 0)}],
]}


## Prying something open with a crowbar: reaching in, then leaning back
## with a foot braced, straining, easing off. side: 1 pulls to the
## figure's right, -1 to its left.
static func pry(side := 1.0) -> Dictionary:
	# Reaching in, then hauling back with the elbows bent, the front knee
	# braced and the back leg straight, the weight thrown back.
	var pull := {"ArmR": Vector3(-55, 0, 12), "ForearmR": Vector3(-45, 0, 0), "ArmL": Vector3(-58, 0, -8), "ForearmL": Vector3(-45, 0, 0),
			"lean": Vector3(-20, 18 * side, 0), "Head": Vector3(-12, 8 * side, 0), "step": Vector3(0, -0.06, 0.2),
			"LegL": Vector3(-38, 0, 0), "ShinL": Vector3(35, 0, 0), "LegR": Vector3(18, 0, 0), "ShinR": Vector3(4, 0, 0)}
	var strain := pull.duplicate()
	strain["lean"] = Vector3(-23, 22 * side, 0)
	strain["step"] = Vector3(0, -0.07, 0.24)
	strain["ForearmR"] = Vector3(-60, 0, 0)
	strain["ForearmL"] = Vector3(-60, 0, 0)
	return {"len": 2.0, "impact": 0.9, "keys": [
		[0.35, {"ArmR": Vector3(-82, 0, 0), "ForearmR": Vector3(-10, 0, 0), "ArmL": Vector3(-82, 0, 0), "ForearmL": Vector3(-10, 0, 0),
				"lean": Vector3(10, 0, 0), "Head": Vector3(6, 0, 0), "LegL": Vector3(-12, 0, 0), "ShinL": Vector3(12, 0, 0)}],
		[0.9, pull],
		[1.05, strain],
		[1.2, pull],
		[1.35, strain],
		[1.65, {"ArmR": Vector3(-75, 0, 0), "ForearmR": Vector3(-20, 0, 0), "ArmL": Vector3(-75, 0, 0), "ForearmL": Vector3(-20, 0, 0),
				"lean": Vector3(4, 0, 0), "LegL": Vector3(-10, 0, 0), "ShinL": Vector3(10, 0, 0)}],
	]}


## Puts a tool in a figure's right hand (any figure with an ArmR joint),
## first putting away what it held there (and in the left hand) if asked.
## tool: [rotation at the wrist, parts], e.g. CROWBAR.
static func hold(c: Combatant, tool: Array, put_away := true) -> void:
	_when_ready(c, func():
		var body := c.get_node_or_null("Body") as Node3D
		var arm := body.find_child("ArmR", true, false) as Node3D if body else null
		if arm == null:
			return
		if put_away:
			for side in ["ArmR", "ArmL"]:
				var a := body.find_child(side, true, false) as Node3D
				if a:
					# What a hand holds is a group (a weapon); the arm itself is
					# meshes, and its forearm a joint (look in there too).
					var holders := [a]
					var fore := a.get_node_or_null("Forearm" + side.substr(3))
					if fore:
						holders.append(fore)
					for h in holders:
						for held in h.get_children():
							if held is Node3D and not held is MeshInstance3D and not String(held.name).begins_with("Forearm"):
								held.visible = false
		# In the hand: on the forearm, now arms bend at the elbow.
		var hand := arm.get_node_or_null("ForearmR") as Node3D
		if hand == null:
			hand = arm
		var wrist := Node3D.new()
		wrist.name = "Tool"
		wrist.position = HAND - Figure.rest_offset(body, hand)
		wrist.rotation_degrees = tool[0]
		hand.add_child(wrist)
		Figure._add_parts(wrist, tool[1]))


## Plays a pose sequence over and over, every `every` seconds; `beats`:
## {seconds into it: Callable} (dirt thrown, a door shaken).
static func loop_sequence(c: Combatant, seq: Dictionary, every: float, beats := {}, offset := 0.0) -> void:
	var timer := Timer.new()
	timer.wait_time = every
	c.add_child(timer)
	c.set_meta("busy", true)  # no idle fidgets while working
	# Timers are the figure's own children, so nothing fires once it's gone.
	var go := func():
		if c.anim:
			c.anim.play_sequence(seq)
		for at in beats:
			_after(c, float(at), beats[at])
	timer.timeout.connect(go)
	_when_ready(c, func():
		_after(c, offset + 0.01, func():
			go.call()
			timer.start()))


## Calls f after `seconds`, unless the figure has gone by then.
static func _after(c: Node, seconds: float, f: Callable) -> void:
	var t := Timer.new()
	t.one_shot = true
	t.wait_time = maxf(seconds, 0.001)
	t.autostart = true
	t.timeout.connect(func():
		f.call()
		t.queue_free())
	c.add_child(t)


# --- Gestures ----------------------------------------------------------------

## A small talking gesture: the forearm comes up from the elbow, the hand
## open, the head tipping with it.
const TALK := {"len": 1.1, "impact": 0.4, "keys": [
	[0.35, {"ArmR": Vector3(-8, 0, -6), "ForearmR": Vector3(-95, 0, 0), "Head": Vector3(4, 6, 0), "Chest": Vector3(0, -4, 0), "lean": Vector3(2, 3, 0)}],
	[0.75, {"ArmR": Vector3(-5, 0, -2), "ForearmR": Vector3(-80, 0, 0), "Head": Vector3(-3, -4, 0), "Chest": Vector3(0, 2, 0)}],
]}
## A nod, the shoulders going with it a little.
const NOD := {"len": 0.8, "impact": 0.25, "keys": [
	[0.2, {"Head": Vector3(22, 0, 0), "Chest": Vector3(4, 0, 0)}],
	[0.4, {"Head": Vector3(-4, 0, 0)}],
	[0.55, {"Head": Vector3(14, 0, 0), "Chest": Vector3(2, 0, 0)}],
]}
## A salute: heels together, the right hand up to the brow with the elbow
## bent, held, then down.
const SALUTE := {"len": 1.6, "impact": 0.3, "keys": [
	[0.3, {"ArmR": Vector3(-120, 0, -8), "ForearmR": Vector3(-45, 0, 0), "Head": Vector3(-4, 0, 0), "Chest": Vector3(-3, 0, 0), "lean": Vector3(-2, 0, 0)}],
	[1.2, {"ArmR": Vector3(-120, 0, -8), "ForearmR": Vector3(-45, 0, 0), "Head": Vector3(-4, 0, 0), "Chest": Vector3(-3, 0, 0), "lean": Vector3(-2, 0, 0)}],
]}
## Hauling on a rope over the shoulder: hands at the shoulder, leaning into
## it, the front knee bent, digging in, heaving.
const HAUL := {"len": 1.4, "impact": 0.7, "keys": [
	[0.4, {"ArmR": Vector3(-140, 0, -10), "ForearmR": Vector3(-70, 0, 0), "ArmL": Vector3(-130, 0, 10), "ForearmL": Vector3(-75, 0, 0),
			"lean": Vector3(20, 0, 0), "LegL": Vector3(-28, 0, 0), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(20, 0, 0), "step": Vector3(0, -0.06, -0.1)}],
	[0.8, {"ArmR": Vector3(-150, 0, -10), "ForearmR": Vector3(-80, 0, 0), "ArmL": Vector3(-140, 0, 10), "ForearmL": Vector3(-85, 0, 0),
			"lean": Vector3(26, 0, 0), "LegL": Vector3(-32, 0, 0), "ShinL": Vector3(28, 0, 0), "LegR": Vector3(24, 0, 0), "step": Vector3(0, -0.08, -0.16)}],
]}


## An underhand toss with the free (left) hand: drawn back with a soft
## elbow, then up and out, a little step into it.
const TOSS := {"len": 0.6, "impact": 0.3, "keys": [
	[0.14, {"ArmL": Vector3(35, 0, 6), "ForearmL": Vector3(-25, 0, 0), "Chest": Vector3(0, 8, 0), "lean": Vector3(-3, 0, 0)}],
	[0.3, {"ArmL": Vector3(-80, 0, 4), "ForearmL": Vector3(-15, 0, 0), "Chest": Vector3(0, -6, 0), "lean": Vector3(5, 0, 0), "step": Vector3(0, 0, -0.05),
			"LegL": Vector3(-10, 0, 0), "ShinL": Vector3(8, 0, 0)}],
]}


## Idle fidgets (Face plays one now and then on idle figures): shifting
## weight onto one leg (the other knee easing), a hand to the back of the
## head, a tug at the belt looking down. Sitting or kneeling, only the
## hand ones (SEATED_FIDGETS).
const SHIFT := {"len": 1.8, "impact": 0.6, "keys": [
	[0.6, {"lean": Vector3(0, 0, 4), "Chest": Vector3(0, 0, -3), "step": Vector3(0.03, -0.01, 0), "LegR": Vector3(-6, 0, 0), "ShinR": Vector3(14, 0, 0), "Head": Vector3(0, 0, -3)}],
	[1.2, {"lean": Vector3(0, 0, 4), "Chest": Vector3(0, 0, -3), "step": Vector3(0.03, -0.01, 0), "LegR": Vector3(-6, 0, 0), "ShinR": Vector3(14, 0, 0), "Head": Vector3(0, 0, -3)}],
]}
const SCRATCH := {"len": 1.9, "impact": 0.6, "keys": [
	[0.5, {"ArmR": Vector3(-145, 0, 30), "ForearmR": Vector3(-100, 0, 0), "Head": Vector3(10, 0, 6), "Chest": Vector3(0, 0, -3)}],
	[0.75, {"ArmR": Vector3(-150, 0, 26), "ForearmR": Vector3(-108, 0, 0), "Head": Vector3(10, 0, 6), "Chest": Vector3(0, 0, -3)}],
	[1.0, {"ArmR": Vector3(-145, 0, 30), "ForearmR": Vector3(-100, 0, 0), "Head": Vector3(10, 0, 6), "Chest": Vector3(0, 0, -3)}],
	[1.25, {"ArmR": Vector3(-150, 0, 26), "ForearmR": Vector3(-108, 0, 0), "Head": Vector3(10, 0, 6), "Chest": Vector3(0, 0, -3)}],
]}
const ADJUST := {"len": 1.5, "impact": 0.5, "keys": [
	[0.45, {"ArmL": Vector3(-22, 0, 14), "ForearmL": Vector3(-55, 0, 0), "ArmR": Vector3(-22, 0, -14), "ForearmR": Vector3(-55, 0, 0), "Head": Vector3(16, 0, 0), "Chest": Vector3(5, 0, 0)}],
	[1.0, {"ArmL": Vector3(-18, 0, 12), "ForearmL": Vector3(-50, 0, 0), "ArmR": Vector3(-26, 0, -14), "ForearmR": Vector3(-62, 0, 0), "Head": Vector3(16, 0, 0), "Chest": Vector3(5, 0, 0)}],
]}
const FIDGETS := [SHIFT, SCRATCH, ADJUST]
const SEATED_FIDGETS := [SCRATCH, ADJUST]

## A raised hand: "stop there", the forearm up and the palm out (held a
## moment).
const HALT := {"len": 1.8, "impact": 0.3, "keys": [
	[0.25, {"ArmR": Vector3(-60, 0, 2), "ForearmR": Vector3(-85, 0, 0), "Head": Vector3(-4, 0, 0), "Chest": Vector3(-2, -4, 0), "lean": Vector3(-2, 0, 0)}],
	[1.4, {"ArmR": Vector3(-60, 0, 2), "ForearmR": Vector3(-85, 0, 0), "Head": Vector3(-4, 0, 0), "Chest": Vector3(-2, -4, 0), "lean": Vector3(-2, 0, 0)}],
]}

## Shrug: shoulders hike up toward the ears, head dips & tilts ("beats me"),
## upper arms twist outward so forearms splay open to the sides.
const SHRUG := {"len": 1.45, "impact": 0.35, "keys": [
	[0.26, {"ArmL": Vector3(-24, 60, 0), "ForearmL": Vector3(-87, 0, 0), "ArmR": Vector3(-24, -60, 0), "ForearmR": Vector3(-87, 0, 0),
			"shrug": Vector3(0.0, 0.065, 0.0), "Chest": Vector3(-3, 0, 0), "Head": Vector3(-4, 6, 12)}],
	[0.95, {"ArmL": Vector3(-22, 56, 0), "ForearmL": Vector3(-84, 0, 0), "ArmR": Vector3(-22, -56, 0), "ForearmR": Vector3(-84, 0, 0),
			"shrug": Vector3(0.0, 0.055, 0.0), "Chest": Vector3(-2, 0, 0), "Head": Vector3(-3, 6, 10)}],
]}

## Crossed arms (one-shot beat): shoulders twist inward and pitch forward so
## both forearms fold flat in front of the chest (right stacked above left).
## Use `Actor.cross_arms(c, true)` to hold across multiple lines.
const CROSS_ARMS := {"len": 2.4, "impact": 0.4, "keys": [
	[0.35, {"ArmL": Vector3(-30, -78, -24), "ForearmL": Vector3(-63, 0, 0), "ArmR": Vector3(-36, 78, 30), "ForearmR": Vector3(-63, 0, 0),
			"Chest": Vector3(-3, -4, 0), "Head": Vector3(-2, 4, 0)}],
	[1.85, {"ArmL": Vector3(-30, -78, -24), "ForearmL": Vector3(-63, 0, 0), "ArmR": Vector3(-36, 78, 30), "ForearmR": Vector3(-63, 0, 0),
			"Chest": Vector3(-3, -4, 0), "Head": Vector3(-2, 4, 0)}],
]}

## Thinking (one-shot beat): left arm folded across the chest supporting the
## right elbow, right hand raised right up to the chin/muzzle, head tilted.
## Use `Actor.think(c, true)` to hold across multiple lines.
const THINK := {"len": 2.6, "impact": 0.45, "keys": [
	[0.42, {"ArmL": Vector3(-42, -90, -30), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-54, 84, 42), "ForearmR": Vector3(-87, 0, 0),
			"Head": Vector3(-4, 6, 10), "Chest": Vector3(0, -4, 0)}],
	[1.35, {"ArmL": Vector3(-42, -90, -30), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-56, 84, 42), "ForearmR": Vector3(-90, 0, 0),
			"Head": Vector3(-6, -4, 12), "Chest": Vector3(0, -2, 0)}],
	[2.05, {"ArmL": Vector3(-42, -90, -30), "ForearmL": Vector3(-45, 0, 0), "ArmR": Vector3(-54, 84, 42), "ForearmR": Vector3(-87, 0, 0),
			"Head": Vector3(-4, 4, 10), "Chest": Vector3(0, -4, 0)}],
]}

## Startled: sharp flinch back with a tiny hop, forearms snapping up in front,
## chest arched back, then settling down.
const STARTLED := {"len": 1.05, "impact": 0.14, "keys": [
	[0.12, {"ArmL": Vector3(-68, 0, -22), "ForearmL": Vector3(-92, 0, 0), "ArmR": Vector3(-68, 0, 22), "ForearmR": Vector3(-92, 0, 0),
			"Chest": Vector3(-12, 0, 0), "lean": Vector3(-8, 0, 0), "Head": Vector3(-14, 0, 0),
			"LegL": Vector3(-16, 0, 0), "ShinL": Vector3(22, 0, 0), "LegR": Vector3(-14, 0, 0), "ShinR": Vector3(20, 0, 0),
			"step": Vector3(0, 0.08, 0.12)}],
	[0.34, {"ArmL": Vector3(-52, 0, -14), "ForearmL": Vector3(-78, 0, 0), "ArmR": Vector3(-52, 0, 14), "ForearmR": Vector3(-78, 0, 0),
			"Chest": Vector3(-6, 0, 0), "lean": Vector3(-4, 0, 0), "Head": Vector3(-6, 0, 0),
			"step": Vector3(0, -0.02, 0.08)}],
	[0.65, {"ArmL": Vector3(-18, 0, -6), "ForearmL": Vector3(-30, 0, 0), "ArmR": Vector3(-18, 0, 6), "ForearmR": Vector3(-30, 0, 0),
			"Head": Vector3(-2, 0, 0), "step": Vector3(0, 0, 0.04)}],
]}

## Shake head ("no"): crisp left-right-left head shake with subtle chest counter.
const SHAKE_HEAD := {"len": 1.0, "impact": 0.25, "keys": [
	[0.18, {"Head": Vector3(2, 26, 0), "Chest": Vector3(0, 4, 0)}],
	[0.42, {"Head": Vector3(2, -26, 0), "Chest": Vector3(0, -4, 0)}],
	[0.66, {"Head": Vector3(2, 18, 0), "Chest": Vector3(0, 2, 0)}],
	[0.84, {"Head": Vector3(0, -8, 0)}],
]}

## Friendly wave: right arm raised high with two brisk side-to-side beats.
const WAVE := {"len": 1.5, "impact": 0.35, "keys": [
	[0.26, {"ArmR": Vector3(-148, 0, 22), "ForearmR": Vector3(-24, 0, -16), "Head": Vector3(-4, 0, -6), "Chest": Vector3(0, -4, -3)}],
	[0.52, {"ArmR": Vector3(-148, 0, 10), "ForearmR": Vector3(-24, 0, 18), "Head": Vector3(-4, 0, -4), "Chest": Vector3(0, -4, -2)}],
	[0.78, {"ArmR": Vector3(-148, 0, 24), "ForearmR": Vector3(-24, 0, -18), "Head": Vector3(-4, 0, -6), "Chest": Vector3(0, -4, -3)}],
	[1.04, {"ArmR": Vector3(-148, 0, 12), "ForearmR": Vector3(-24, 0, 14), "Head": Vector3(-4, 0, -4), "Chest": Vector3(0, -4, -2)}],
]}

## Pointing forward: decisive right-arm extension with slight forward lean.
const POINT := {"len": 1.6, "impact": 0.3, "keys": [
	[0.26, {"ArmR": Vector3(-88, 0, -4), "ForearmR": Vector3(-8, 0, 0), "Chest": Vector3(4, -10, 0), "lean": Vector3(4, 0, 0), "Head": Vector3(-2, 6, 0)}],
	[1.18, {"ArmR": Vector3(-88, 0, -4), "ForearmR": Vector3(-8, 0, 0), "Chest": Vector3(4, -10, 0), "lean": Vector3(4, 0, 0), "Head": Vector3(-2, 6, 0)}],
]}

## Sigh: small inhale lift, followed by a heavy slump of the shoulders and head.
const SIGH := {"len": 1.85, "impact": 0.75, "keys": [
	[0.35, {"Chest": Vector3(-6, 0, 0), "Head": Vector3(-8, 0, 0), "ArmL": Vector3(-6, 0, -8), "ArmR": Vector3(-6, 0, 8), "step": Vector3(0, 0.02, 0)}],
	[0.85, {"Chest": Vector3(12, 0, 0), "lean": Vector3(4, 0, 0), "Head": Vector3(18, 0, 0),
			"ArmL": Vector3(6, 0, 6), "ForearmL": Vector3(-14, 0, 0), "ArmR": Vector3(6, 0, -6), "ForearmR": Vector3(-14, 0, 0),
			"step": Vector3(0, -0.025, 0)}],
	[1.35, {"Chest": Vector3(10, 0, 0), "lean": Vector3(3, 0, 0), "Head": Vector3(16, 0, 0),
			"ArmL": Vector3(5, 0, 5), "ArmR": Vector3(5, 0, -5), "step": Vector3(0, -0.02, 0)}],
]}

## Hands on hips (one-shot beat): elbows flared out, chest up. Use
## `Actor.hands_on_hips(c, true)` to hold across multiple lines.
const HANDS_ON_HIPS := {"len": 2.2, "impact": 0.35, "keys": [
	[0.32, {"ArmL": Vector3(10, 0, -36), "ForearmL": Vector3(-86, 0, 44), "ArmR": Vector3(10, 0, 36), "ForearmR": Vector3(-86, 0, -44),
			"Chest": Vector3(-5, 0, 0), "Head": Vector3(-4, 0, 5)}],
	[1.70, {"ArmL": Vector3(10, 0, -36), "ForearmL": Vector3(-86, 0, 44), "ArmR": Vector3(10, 0, 36), "ForearmR": Vector3(-86, 0, -44),
			"Chest": Vector3(-5, 0, 0), "Head": Vector3(-4, 0, 5)}],
]}

## Laugh: head tips back slightly with two quick shoulder/chest chuckles.
const LAUGH := {"len": 1.35, "impact": 0.3, "keys": [
	[0.20, {"Head": Vector3(-14, 0, 4), "Chest": Vector3(-6, 0, 0), "ArmL": Vector3(-12, 0, -10), "ForearmL": Vector3(-32, 0, 0),
			"ArmR": Vector3(-12, 0, 10), "ForearmR": Vector3(-32, 0, 0), "step": Vector3(0, 0.02, 0)}],
	[0.42, {"Head": Vector3(-4, 0, 2), "Chest": Vector3(3, 0, 0), "ArmL": Vector3(-8, 0, -6), "ForearmL": Vector3(-24, 0, 0),
			"ArmR": Vector3(-8, 0, 6), "ForearmR": Vector3(-24, 0, 0), "step": Vector3(0, -0.015, 0)}],
	[0.64, {"Head": Vector3(-14, 0, -4), "Chest": Vector3(-6, 0, 0), "ArmL": Vector3(-12, 0, -10), "ForearmL": Vector3(-32, 0, 0),
			"ArmR": Vector3(-12, 0, 10), "ForearmR": Vector3(-32, 0, 0), "step": Vector3(0, 0.02, 0)}],
	[0.88, {"Head": Vector3(-4, 0, -2), "Chest": Vector3(2, 0, 0), "step": Vector3(0, -0.01, 0)}],
]}

## Name -> gesture sequence lookup (for cutscenes & Debug Room Stage Director).
const GESTURES := {
	"shrug": SHRUG,
	"cross_arms": CROSS_ARMS,
	"think": THINK,
	"startled": STARTLED,
	"shake_head": SHAKE_HEAD,
	"wave": WAVE,
	"point": POINT,
	"sigh": SIGH,
	"hands_on_hips": HANDS_ON_HIPS,
	"laugh": LAUGH,
	"talk": TALK,
	"nod": NOD,
	"salute": SALUTE,
	"halt": HALT,
}

## Sitting down, standing up, kneeling and getting up: a lean forward from
## the waist on the way (as people do), over the eased held pose.
const SETTLE := {"len": 0.95, "impact": 0.38, "keys": [
	[0.20, {"Chest": Vector3(12, 0, 0), "Head": Vector3(-4, 0, 0), "ArmL": Vector3(-16, 0, 4), "ArmR": Vector3(-16, 0, -4), "step": Vector3(0, -0.02, -0.03)}],
	[0.45, {"lean": Vector3(14, 0, 0), "Chest": Vector3(16, 0, 0), "Head": Vector3(-8, 0, 0), "ArmL": Vector3(-28, 0, 6), "ArmR": Vector3(-28, 0, -6), "step": Vector3(0, -0.03, -0.04)}],
	[0.72, {"Chest": Vector3(-2, 0, 0), "Head": Vector3(2, 0, 0)}],
]}


## The lean on the way down or up (SETTLE), unless the figure's only just
## been made (set up sitting or kneeling: it's that way as the scene opens).
static func _settle(c: Combatant) -> void:
	if c.anim._time > 0.3:
		c.anim.play_sequence(SETTLE)


# --- Legs ---------------------------------------------------------------------

## A figure's legs, measured off its rig (world units, standing): hip height
## over the feet, thigh and shin lengths, the body's scale; ok false if it
## has no leg joints (long robes: the Mage, the Cleric).
static func legs(c: Combatant) -> Dictionary:
	var body := c.get_node_or_null("Body") as Node3D
	var out := {"ok": false, "k": 1.0, "hip": 0.5, "thigh": 0.22, "shin": 0.26}
	if body == null or c.anim == null:
		return out
	var k := maxf(body.scale.y, 0.01)
	out["k"] = k
	out["hip"] = c.anim.body_rest.y * 0.61
	var leg := c.anim.joints.get("LegL") as Node3D
	var shin := c.anim.joints.get("ShinL") as Node3D
	if leg == null or shin == null:
		return out
	var hip := c.anim.body_rest.y + Figure.rest_offset(body, leg).y * k
	var thigh := shin.position.length() * k
	out["ok"] = true
	out["hip"] = hip
	out["thigh"] = thigh
	out["shin"] = maxf(hip - thigh, 0.05)
	return out


## Thigh and knee angles (degrees, as poses: the thigh forward negative, the
## knee bent positive) that put the foot `drop` below the hip and `ahead`
## in front of it, for a thigh and shin this long; as near as it reaches.
static func leg_ik(thigh: float, shin: float, drop: float, ahead: float) -> Vector2:
	var d := clampf(Vector2(ahead, drop).length(), absf(thigh - shin) + 0.01, (thigh + shin) * 0.999)
	var knee := PI - acos(clampf((thigh * thigh + shin * shin - d * d) / (2.0 * thigh * shin), -1.0, 1.0))
	var swing := atan2(ahead, drop) + acos(clampf((thigh * thigh + d * d - shin * shin) / (2.0 * thigh * d), -1.0, 1.0))
	return Vector2(-rad_to_deg(swing), rad_to_deg(knee))


## Sits a figure down on a seat `seat_h` high (a bench, a log, the ground):
## its hips on the seat, knees bent and feet on the floor (worked out from
## its own legs), hands resting on its thighs, a little forward; or stands
## it back up. Eases into it with a lean forward (SETTLE). seat_h is in
## world units.
static func sit(c: Combatant, on := true, seat_h := 0.47) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		for key in ["LegL", "LegR", "ShinL", "ShinR", "ArmL", "ArmR", "ForearmL", "ForearmR", "Chest", "step"]:
			c.anim.extra.erase(key)
		if on != c.has_meta("seated"):
			_settle(c)
		if on:
			var m := legs(c)
			var k: float = m["k"]
			c.anim.extra["step"] = Vector3(0, (seat_h - float(m["hip"])) / k, 0.04)
			if m["ok"]:
				var thigh: float = m["thigh"]
				var shin: float = m["shin"]
				# Feet a thigh's length out (the shins upright on a chair-high
				# seat), further out the lower the seat.
				var ahead := thigh * 1.0 + maxf(0.0, shin - seat_h) * 0.9
				if seat_h < 0.3:
					# On the floor: knees drawn up, feet flat near the body
					# (legs out straight looked wrong, Thiago 5 Dec).
					ahead = (thigh + shin) * 0.62
				var l := leg_ik(thigh, shin, seat_h - 0.02, ahead)
				var r := leg_ik(thigh, shin, seat_h - 0.02, ahead * 0.92)
				c.anim.extra["LegL"] = Vector3(l.x, 0, -5)
				c.anim.extra["ShinL"] = Vector3(l.y, 0, 0)
				c.anim.extra["LegR"] = Vector3(r.x, 0, 5)
				c.anim.extra["ShinR"] = Vector3(r.y, 0, 0)
			c.anim.extra["Chest"] = Vector3(4, 0, 0)
			c.anim.extra["ArmL"] = Vector3(-12, 0, 5)
			c.anim.extra["ForearmL"] = Vector3(-16, 0, 0)
			# Mage's right arm has a built-in -25° forward tilt for her staff; counter it
			# when sheathed so both arms rest symmetrically in her lap.
			var mage_sheathed := c.class_id == "mage" and is_sheathed(c)
			c.anim.extra["ArmR"] = Vector3(12, 0, -5) if mage_sheathed else Vector3(-12, 0, -5)
			c.anim.extra["ForearmR"] = Vector3(-16, 0, 0)
			c.set_meta("seated", true)
			c.anim.still = true
		else:
			c.remove_meta("seated")
			c.anim.still = c.has_meta("lying"))


## Standing, holding the broken left arm with the right (Wyr in Aurora's
## space; Thiago, 23 Nov): the left forearm across the belly, the right
## hand under it; or letting go.
static func hold_arm(c: Combatant, on := true) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		# (The arms only: it goes with kneeling or standing.)
		for key in ["ArmL", "ArmR", "ForearmL", "ForearmR"]:
			c.anim.extra.erase(key)
		if on:
			c.anim.extra["ArmL"] = Vector3(-28, 0, 22)
			c.anim.extra["ForearmL"] = Vector3(-88, 0, 0)
			c.anim.extra["ArmR"] = Vector3(-30, 0, -40)
			c.anim.extra["ForearmR"] = Vector3(-55, 0, 0)
			c.set_meta("holding_arm", true)
		else:
			c.remove_meta("holding_arm"))


## Kneels a figure on one knee (the right knee down, the left foot planted,
## the head a little bowed), or stands it back up, easing into it with a
## lean forward. Worked out from its own legs: the hips a thigh's length
## off the floor, the right shin flat behind, the left foot under the knee.
static func kneel(c: Combatant, on := true) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		for key in ["LegL", "LegR", "ShinL", "ShinR", "ArmL", "ArmR", "ForearmL", "ForearmR", "Chest", "step", "Head"]:
			c.anim.extra.erase(key)
		if on != c.has_meta("kneeling"):
			_settle(c)
		if on:
			var m := legs(c)
			var k: float = m["k"]
			var thigh: float = m["thigh"]
			var shin: float = m["shin"]
			# The right thigh a little back of upright, its knee on the floor.
			# (The knee joint a shin's thickness up, so the shin lies on the
			# floor, not in it; the planted foot's sole likewise.)
			var back := 8.0
			var hip_h := thigh * cos(deg_to_rad(back)) + 0.1 * k
			c.anim.extra["step"] = Vector3(0, (hip_h - float(m["hip"])) / k, 0)
			if m["ok"]:
				var l := leg_ik(thigh, shin, hip_h - 0.06 * k, thigh * 0.98)
				c.anim.extra["LegL"] = Vector3(l.x, 0, -4)
				c.anim.extra["ShinL"] = Vector3(l.y, 0, 0)
				c.anim.extra["LegR"] = Vector3(back, 0, 4)
				# The shin rising a little from the knee to the ankle, the toes
				# tucked under on the floor (flat, the foot would point down
				# into it).
				c.anim.extra["ShinR"] = Vector3(112.0 - back, 0, 0)
			c.anim.extra["Chest"] = Vector3(8, 0, 0)
			c.anim.extra["ArmL"] = Vector3(-38, 0, 8)
			c.anim.extra["ForearmL"] = Vector3(-40, 0, 0)
			c.anim.extra["ArmR"] = Vector3(-10, 0, -6)
			c.anim.extra["ForearmR"] = Vector3(-15, 0, 0)
			c.set_meta("kneeling", true)
		else:
			c.remove_meta("kneeling"))


## Lying on its back, out cold (the figure itself turned flat, as Tamsin
## on her bedroll): limbs slack, not a plank: arms a little out and soft
## at the elbow, knees a touch bent, feet falling out. Or not (`on` false).
static func lie(c: Combatant, on := true) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		var slack := {"ArmL": Vector3(-6, 0, -14), "ForearmL": Vector3(-22, 0, 0), "ArmR": Vector3(-6, 0, 14), "ForearmR": Vector3(-18, 0, 0),
				"LegL": Vector3(-10, 0, -5), "ShinL": Vector3(14, 0, 0), "LegR": Vector3(-6, 0, 6), "ShinR": Vector3(9, 0, 0), "Chest": Vector3(-3, 0, 0)}
		for key in slack:
			if on:
				c.anim.extra[key] = slack[key]
			else:
				c.anim.extra.erase(key)
		# No standing sway of the arms, no walking swing if moved (Thiago).
		if on:
			c.set_meta("lying", true)
		else:
			c.remove_meta("lying")
		c.anim.still = on or c.has_meta("seated"))


## Crouched low to reach the floor (lifting something, tending someone):
## bent at the knees and waist, the arms reaching down. Or back up.
static func crouch(c: Combatant, on := true) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		for key in ["LegL", "LegR", "ShinL", "ShinR", "Chest", "step", "ArmL", "ArmR", "ForearmL", "ForearmR", "Head"]:
			c.anim.extra.erase(key)
		if on:
			var m := legs(c)
			var drop := float(m["hip"]) * 0.36
			c.anim.extra["step"] = Vector3(0, -drop / float(m["k"]), 0.06)
			if m["ok"]:
				var l := leg_ik(float(m["thigh"]), float(m["shin"]), float(m["hip"]) - drop, float(m["thigh"]) * 0.45)
				var r := leg_ik(float(m["thigh"]), float(m["shin"]), float(m["hip"]) - drop, float(m["thigh"]) * 0.2)
				c.anim.extra["LegL"] = Vector3(l.x, 0, -6)
				c.anim.extra["ShinL"] = Vector3(l.y, 0, 0)
				c.anim.extra["LegR"] = Vector3(r.x, 0, 6)
				c.anim.extra["ShinR"] = Vector3(r.y, 0, 0)
			c.anim.extra["Chest"] = Vector3(30, 0, 0)
			c.anim.extra["Head"] = Vector3(-10, 0, 0)
			c.anim.extra["ArmL"] = Vector3(-55, 0, 10)
			c.anim.extra["ForearmL"] = Vector3(-12, 0, 0)
			c.anim.extra["ArmR"] = Vector3(-55, 0, -10)
			c.anim.extra["ForearmR"] = Vector3(-12, 0, 0))


## Puts a fighter's weapon away, or takes it out again (`on` false): the
## Knight's sword goes in a scabbard at the left hip (the scabbard stays
## there either way), Albert's book to his right hip, Merlowe's short staff
## to her left hip, any other staff slung across the back. Outside dungeons
## everyone's weapon is away (Thiago); in the crowded bus too, so nobody
## loses an eye.
## A turn on the spot to `yaw` (radians about Y), at a turning pace with
## little steps round for a real turn (Thiago, 6 Dec: slowly, in place,
## not a snap). Returns the tween.
static func turn_in_place(c: Combatant, yaw: float) -> Tween:
	var turn := wrapf(yaw - c.rotation.y, -PI, PI)
	var secs := clampf(absf(turn) / (PI * 1.25), 0.2, 0.8)
	var tween := c.create_tween()
	tween.tween_property(c, "rotation:y", c.rotation.y + turn, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if c.anim and absf(turn) > 0.6 and not c.anim.still and not c.has_meta("seated") and not c.has_meta("lying"):
		c.anim.speed_override = 0.9
		tween.tween_callback(func():
			if is_instance_valid(c) and c.anim and is_equal_approx(c.anim.speed_override, 0.9):
				c.anim.speed_override = -1.0)
	return tween


## Wyr's sword arm with the sword away: no offset any more (9 Dec: the
## arm's own pieces are rebuilt to hang instead, _sword_arm_hanging).
const SWORD_ARM_EMPTY := {}


## Wyr's sword arm is *built* bent, holding the sword out front: the upper
## arm, the elbow, the forearm and the fist all modelled at an angle (the
## battle model). With the sword away no turn of the joints could make it
## hang like the left arm, so it always looked wrong (Thiago, 9 Dec: "the
## arm that holds the sword", ever since the start). Sword away: its
## pieces are laid out as the left arm's, mirrored (the pieces as they
## were kept, and put back when the sword comes out).
static func _sword_arm_hanging(c: Combatant, on: bool) -> void:
	if c.class_id != "knight" or c.anim == null:
		return
	var arm_r: Node3D = c.anim.joints.get("ArmR")
	var arm_l: Node3D = c.anim.joints.get("ArmL")
	var fore_r: Node3D = c.anim.joints.get("ForearmR")
	var fore_l: Node3D = c.anim.joints.get("ForearmL")
	if arm_r == null or arm_l == null or fore_r == null or fore_l == null:
		return
	var parts := _arm_parts(arm_r, fore_r)
	if parts.is_empty():
		return
	if not on:
		if c.has_meta("sword_arm_built"):
			var kept: Array = c.get_meta("sword_arm_built")
			for i in parts.size():
				(parts[i] as Node3D).transform = kept[i]
			c.remove_meta("sword_arm_built")
		return
	if c.has_meta("sword_arm_built"):
		return
	var left := _arm_parts(arm_l, fore_l)
	if left.size() != parts.size():
		return
	c.set_meta("sword_arm_built", parts.map(func(n): return (n as Node3D).transform))
	for i in parts.size():
		var l := left[i] as Node3D
		var r := parts[i] as Node3D
		var keep_scale := r.scale
		r.position = Vector3(-l.position.x, l.position.y, l.position.z)
		r.rotation_degrees = Vector3(l.rotation_degrees.x, -l.rotation_degrees.y, -l.rotation_degrees.z)
		r.scale = keep_scale


## The pieces of an arm, in order: the upper arm (a box under the shoulder
## joint), the elbow (a ball halfway down), the forearm joint itself, the
## forearm (the longer box) and the fist (the small box at its end).
static func _arm_parts(arm: Node3D, fore: Node3D) -> Array:
	var upper: Node3D = null
	var elbow: Node3D = null
	# (Only the arm's own pieces, along its line: the shield's and the
	# bracer's sit well out to the side.)
	for n in arm.get_children():
		if not n is MeshInstance3D or absf((n as Node3D).position.x) > 0.05:
			continue
		var mesh := (n as MeshInstance3D).mesh
		if mesh is BoxMesh and (mesh as BoxMesh).size.y > 0.2 and (mesh as BoxMesh).size.y < 0.3 and upper == null:
			upper = n
		elif mesh is SphereMesh and (n as Node3D).position.y < -0.2:
			elbow = n
	var forearm: Node3D = null
	var fist: Node3D = null
	for n in fore.get_children():
		if not (n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh) or absf((n as Node3D).position.x) > 0.05:
			continue
		var size: Vector3 = ((n as MeshInstance3D).mesh as BoxMesh).size
		if absf(size.y - 0.12) < 0.02 and absf(size.x - 0.12) < 0.02:
			fist = n
		elif size.y > 0.18 and size.y < 0.3 and size.x < 0.2:
			forearm = n
	if upper == null or elbow == null or forearm == null or fist == null:
		return []
	return [upper, elbow, fore, forearm, fist]
static func sheathe(c: Combatant, on := true) -> void:
	_when_ready(c, func():
		var body := c.get_node_or_null("Body") as Node3D
		var weapon := body.find_child("WeapR", true, false) as Node3D if body else null
		if weapon == null:
			_stow_hand_gear(c, on)  # (the hunters and other built figures)
			return
		var away := weapon.get_parent() == body
		if on == away:
			return
		var sword := c.class_id == "knight"
		var spot := stow_spot(c, weapon)
		if sword and body.get_node_or_null("Scabbard") == null:
			var scabbard := Node3D.new()
			scabbard.name = "Scabbard"
			body.add_child(scabbard)
			scabbard.position = spot[0]
			scabbard.rotation_degrees = spot[1]
			Figure._add_parts(scabbard, [
				["box", Vector3(0.085, 0.76, 0.05), Vector3(0, 0.5, 0), Vector3.ZERO, Color(0.3, 0.21, 0.14)],
				["box", Vector3(0.095, 0.06, 0.06), Vector3(0, 0.88, 0), Vector3.ZERO, Figure.GOLD],
			])
		if sword:
			_shield_on_back(c, on)
		if on:
			# Where it sits in the hand at rest: kept once, from the rest pose,
			# never from the moment it's put away (mid-swing it would come
			# back crooked, and stay that way: Thiago, 6 Dec).
			if not weapon.has_meta("hand"):
				var held := weapon.transform
				if c.anim and c.anim.rest.has("WeapR"):
					var r: Vector3 = c.anim.rest["WeapR"]
					held.basis = Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z)), weapon.rotation_order) * Basis.from_scale(weapon.scale)
				weapon.set_meta("hand", [weapon.get_parent(), held])
			weapon.get_parent().remove_child(weapon)
			body.add_child(weapon)
			weapon.position = spot[0]
			weapon.rotation_degrees = spot[1]
			if c.anim:
				c.anim.joints.erase("WeapR")  # it stays put
				# The sword arm, built to hold the sword forward, hangs
				# straight by the side with nothing in the hand (Thiago,
				# 6 Dec: it looked broken).
				if sword:
					c.anim.relax.merge(SWORD_ARM_EMPTY, true)
					_sword_arm_hanging(c, true)
				for trail in c.anim._trails:
					trail.emitting = false
		else:
			var hand: Array = weapon.get_meta("hand")
			body.remove_child(weapon)
			(hand[0] as Node3D).add_child(weapon)
			weapon.transform = hand[1]
			if c.anim:
				c.anim.joints["WeapR"] = weapon
				c.anim.rest["WeapR"] = weapon.rotation_degrees
				for key in SWORD_ARM_EMPTY:
					c.anim.relax.erase(key)
				_sword_arm_hanging(c, false))


## Where a fighter's weapon goes when put away, in its Body: [position,
## rotation]. Wyr's sword in the scabbard at the left hip, Albert's book on
## his belt, Merlowe's staff across her back (Thiago, 5 Dec), any other
## staff on the back too.
static func stow_spot(c: Combatant, weapon: Node3D) -> Array:
	if c.class_id == "knight":
		return Npc.SWORD_AT_HIP
	match String(weapon.get_meta("carry", "")):
		"book":
			return Npc.BOOK_STOWED
		"short_staff":
			return SHORT_STAFF_ON_BACK
	return Npc.STAFF_ON_BACK


## Merlowe's short staff slung across her back, its disc over her right
## shoulder.
const SHORT_STAFF_ON_BACK := [Vector3(-0.16, -0.18, 0.31), Vector3(0, 0, -38)]
## Wyr's shield on their back while the sword's away: flat, the cross out.
const SHIELD_ON_BACK := [Vector3(0.0, 0.1, 0.35), Vector3(0, 90, 0)]


## Wyr's shield: to the back (`on`) or back on the left arm. Its three
## pieces ride on one pivot (made the first time, where the shield sat).
static func _shield_on_back(c: Combatant, on: bool) -> void:
	var body := c.get_node_or_null("Body") as Node3D
	if body == null:
		return
	var pivot := body.find_child("ShieldPivot", true, false) as Node3D
	if pivot == null:
		var pieces := WyrGear._shield(c)
		if pieces.is_empty():
			return
		var main: MeshInstance3D = pieces[0]
		for p in pieces:
			if (p as MeshInstance3D).mesh is BoxMesh and ((p as MeshInstance3D).mesh as BoxMesh).size.y > 0.6:
				main = p
		var arm := main.get_parent() as Node3D
		pivot = Node3D.new()
		pivot.name = "ShieldPivot"
		arm.add_child(pivot)
		pivot.transform = main.transform
		pivot.set_meta("arm", [arm, main.transform])
		for p in pieces:
			var keep := (p as Node3D).global_transform
			p.get_parent().remove_child(p)
			pivot.add_child(p)
			(p as Node3D).global_transform = keep
	var arm_at: Array = pivot.get_meta("arm")
	var want_parent: Node3D = body if on else arm_at[0]
	if pivot.get_parent() == want_parent:
		return
	pivot.get_parent().remove_child(pivot)
	want_parent.add_child(pivot)
	if on:
		pivot.position = SHIELD_ON_BACK[0]
		pivot.rotation_degrees = SHIELD_ON_BACK[1]
	else:
		pivot.transform = arm_at[1]


## Whether a fighter's weapon is put away.
static func is_sheathed(c: Combatant) -> bool:
	var body := c.get_node_or_null("Body") as Node3D
	var weapon := body.find_child("WeapR", true, false) as Node3D if body else null
	if weapon == null and body:
		return body.has_meta("gear_stowed")
	return weapon != null and weapon.get_parent() == body


## Figures without a WeapR (the treasure hunters, built from parts; Thiago,
## 8 Dec: Gritt and Vessa carried Tamsin sword, shield and bow in hand):
## whatever's held at the forearms goes away. In the left hand (a shield,
## a bow) onto the back; in the right (a sword) at the left hip. Each keeps
## where it was in the hand, for drawing it again.
const GEAR_ON_BACK := [Vector3(-0.05, 0.1, 0.3), Vector3(0, 0, -20)]
const SHIELD_GEAR_ON_BACK := [Vector3(0.0, 0.08, 0.3), Vector3(90, 0, 0)]
const GEAR_AT_HIP := [Vector3(-0.34, -0.14, 0.04), Vector3(0, 0, 182)]
static func _stow_hand_gear(c: Combatant, on: bool) -> void:
	var body := c.get_node_or_null("Body") as Node3D
	if body == null or body.has_meta("gear_stowed") == on:
		return
	var chest := body.find_child("Chest", true, false) as Node3D
	if chest == null:
		return
	if on:
		var stowed := []
		for side in ["ForearmL", "ForearmR"]:
			var arm := body.find_child(side, true, false) as Node3D
			if arm == null:
				continue
			for held in arm.get_children():
				# (Held gear: an unnamed group of parts; joints and single
				# meshes, the hand itself, stay.)
				if not (held is Node3D) or held is MeshInstance3D or not String(held.name).begins_with("@"):
					continue
				var shield := (held as Node3D).get_child_count() > 0 and (held.get_child(0) is MeshInstance3D) \
						and ((held.get_child(0) as MeshInstance3D).mesh is CylinderMesh)
				var spot: Array = GEAR_AT_HIP if side == "ForearmR" else (SHIELD_GEAR_ON_BACK if shield else GEAR_ON_BACK)
				stowed.append([held, arm, (held as Node3D).transform])
				arm.remove_child(held)
				chest.add_child(held)
				held.position = spot[0]
				held.rotation_degrees = spot[1]
		body.set_meta("gear_stowed", stowed)
	else:
		for entry in body.get_meta("gear_stowed"):
			var held: Node3D = entry[0]
			if not is_instance_valid(held):
				continue
			held.get_parent().remove_child(held)
			(entry[1] as Node3D).add_child(held)
			held.transform = entry[2]
		body.remove_meta("gear_stowed")


## Draws the weapon (`out`) or puts it away, as a move (Thiago, 5 Dec): the
## right hand reaches to where it's carried (across to the left hip for
## Wyr's sword, down to the right hip for Albert's book, up over the
## shoulder for a staff on the back), takes it or leaves it there, and comes
## back. About half a second (`seconds`). Await it, or not.
static func draw_weapon(c: Combatant, out := true, seconds := 0.5) -> void:
	if c == null or not is_instance_valid(c) or not c.is_inside_tree() or c.anim == null:
		if c and is_instance_valid(c):
			sheathe(c, not out)
		return
	if is_sheathed(c) != out:
		return  # already that way
	var body := c.get_node_or_null("Body") as Node3D
	var weapon := body.find_child("WeapR", true, false) as Node3D if body else null
	if weapon == null:
		sheathe(c, not out)  # (built figures: their gear just goes away / comes out)
		return
	var spot := stow_spot(c, weapon)
	var reach := {}
	var flourish := {}
	if c.class_id == "knight":
		reach = {"ArmR": Vector3(-16, 0, -42), "ForearmR": Vector3(-54, 0, 0), "Chest": Vector3(4, -14, 0), "Head": Vector3(6, -12, 0)}
		if out:
			flourish = {"ArmR": Vector3(-42, 0, 14), "ForearmR": Vector3(-18, 0, 0), "Chest": Vector3(2, 6, 0), "ArmL": Vector3(-24, 0, 10), "ForearmL": Vector3(-36, 0, 0)}
		else:
			flourish = {"ArmR": Vector3(-6, 0, -12), "ForearmR": Vector3(-18, 0, 0), "Chest": Vector3(0, -4, 0)}
	elif Vector3(spot[0]).z > 0.2:
		reach = {"ArmR": Vector3(-165, 0, 10), "ForearmR": Vector3(-70, 0, 0), "Chest": Vector3(3, 8, 0), "Head": Vector3(-4, 10, 0)}
		if out:
			flourish = {"ArmR": Vector3(-55, 0, 8), "ForearmR": Vector3(-22, 0, 0), "Chest": Vector3(0, -6, 0)}
		else:
			flourish = {"ArmR": Vector3(-45, 0, 6), "ForearmR": Vector3(-24, 0, 0)}
	else:
		reach = {"ArmR": Vector3(8, 0, -14), "ForearmR": Vector3(-62, 0, 0), "Chest": Vector3(2, -6, 0)}
		if out:
			flourish = {"ArmR": Vector3(-34, 0, -4), "ForearmR": Vector3(-24, 0, 0)}
	if c.class_id == "knight":
		# The left arm tucks in a little as the shield goes on (or comes off)
		# the back: no swinging it out behind (Thiago, 6 Dec: it stuck out).
		reach["ArmL"] = Vector3(-20, 0, 14)
		reach["ForearmL"] = Vector3(-32, 0, 0)
	for key in reach:
		c.anim.extra[key] = reach[key]
	c.set_meta("drawing", true)
	if seconds <= 0.01:
		sheathe(c, not out)
		for key in reach:
			c.anim.extra.erase(key)
		c.remove_meta("drawing")
		return
	# Phase 1: Reach to scabbard / back strap.
	await c.get_tree().create_timer(seconds * 0.42).timeout
	if not is_instance_valid(c):
		return
	# Phase 2: Tactile catch & weapon swap.
	sheathe(c, not out)
	if out:
		Sfx.play("draw_blade", -8.0 if c.class_id == "knight" else -16.0)
	else:
		Sfx.play("draw_blade", -18.0)
	await c.get_tree().create_timer(minf(0.06, seconds * 0.12)).timeout
	if not is_instance_valid(c):
		return
	# Phase 3: Follow-through flourish into ready stance (draw) or relaxed settle (stow).
	for key in reach:
		if not flourish.has(key):
			c.anim.extra.erase(key)
	for key in flourish:
		c.anim.extra[key] = flourish[key]
	await c.get_tree().create_timer(seconds * 0.24).timeout
	if not is_instance_valid(c):
		return
	for key in flourish:
		c.anim.extra.erase(key)
	for key in reach:
		c.anim.extra.erase(key)
	await c.get_tree().create_timer(seconds * 0.22).timeout
	if is_instance_valid(c):
		c.remove_meta("drawing")


## Fades something (a figure, a prop) in or out over `seconds` with the
## PS1 shader's dithered dissolve: people arriving at or leaving a scene
## near its edge. Returns the tween. Fading in starts from nothing. The
## thing gets its own copies of its materials (the shared ones stay as
## they are).
static func fade(node: Node3D, to: float, seconds: float) -> Tween:
	if node.has_meta("_fade_tween"):
		var old_tw: Variant = node.get_meta("_fade_tween")
		if old_tw is Tween and (old_tw as Tween).is_valid():
			(old_tw as Tween).kill()
	var mats: Array[ShaderMaterial] = []
	var meshes := node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		meshes.append(node)
	for m in meshes:
		var mat := _own_material(m)
		if mat:
			mats.append(mat)
	var from := 0.0 if to > 0.5 else float(node.get_meta("fade", 1.0))
	var set_fade := func(v: float):
		node.set_meta("fade", v)
		for mat in mats:
			mat.set_shader_parameter("fade", v)
	set_fade.call(from)
	if to > 0.0:
		node.visible = true
	var tween := node.create_tween()
	node.set_meta("_fade_tween", tween)
	tween.tween_method(set_fade, from, to, maxf(seconds, 0.01))
	if to <= 0.0:
		tween.tween_callback(func(): node.visible = false)
	return tween


## A mesh's material made its own (once), if it's a PS1 one.
static func _own_material(m: Node) -> ShaderMaterial:
	if m.has_meta("own_mat"):
		return m.get_meta("own_mat")
	var mat: Material = null
	if m is MeshInstance3D:
		mat = (m as MeshInstance3D).material_override
		if mat == null and (m as MeshInstance3D).mesh and (m as MeshInstance3D).mesh.get_surface_count() > 0:
			mat = (m as MeshInstance3D).get_surface_override_material(0)
	elif m is CSGShape3D:
		mat = m.get("material")
	if not mat is ShaderMaterial:
		return null
	var own := (mat as ShaderMaterial).duplicate() as ShaderMaterial
	if m is MeshInstance3D:
		if (m as MeshInstance3D).material_override:
			(m as MeshInstance3D).material_override = own
		else:
			(m as MeshInstance3D).set_surface_override_material(0, own)
	else:
		m.set("material", own)
	m.set_meta("own_mat", own)
	return own


## Holding on to a grab pole overhead with the right hand (standing).
static func hold_pole(c: Combatant, on := true) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		if on:
			c.anim.extra["ArmR"] = Vector3(-160, 0, 12)
			c.anim.extra["ForearmR"] = Vector3(-18, 0, 0)
			c.anim.extra["Chest"] = Vector3(0, 0, -3)
		else:
			for key in ["ArmR", "ForearmR", "Chest"]:
				c.anim.extra.erase(key))


## Plays a gesture once (if the figure is built).
static func gesture(c: Combatant, seq: Dictionary) -> void:
	if is_instance_valid(c) and c.anim and not c.has_meta("lying"):  # (lying down: still)
		c.anim.play_sequence(seq)


## Plays a named gesture from `GESTURES` (e.g. "shrug", "startled", "think").
static func gesture_by_name(c: Combatant, gesture_name: String) -> bool:
	if not GESTURES.has(gesture_name):
		return false
	gesture(c, GESTURES[gesture_name] as Dictionary)
	return true


const _CUTSCENE_POSE_KEYS := ["ArmL", "ArmR", "ForearmL", "ForearmR", "Chest"]


static func _apply_cutscene_pose(c: Combatant, pose_name: String, values: Dictionary) -> void:
	_when_ready(c, func():
		if not c.anim:
			return
		if not c.has_meta("cutscene_pose"):
			var prev := {}
			for key in _CUTSCENE_POSE_KEYS:
				if c.anim.extra.has(key):
					prev[key] = c.anim.extra[key]
			c.set_meta("_cutscene_pose_prev", prev)
		for key in _CUTSCENE_POSE_KEYS:
			c.anim.extra.erase(key)
		for key in values:
			c.anim.extra[key] = values[key]
		c.set_meta("cutscene_pose", pose_name))


## Clears any held upper-body cutscene pose (cross_arms / hands_on_hips / think)
## and restores any prior arm hold (hold_pole, hold_arm, etc.). No-op if none set.
static func clear_pose(c: Combatant) -> void:
	_when_ready(c, func():
		if not c.anim or not c.has_meta("cutscene_pose"):
			return
		for key in _CUTSCENE_POSE_KEYS:
			c.anim.extra.erase(key)
		var prev: Dictionary = c.get_meta("_cutscene_pose_prev", {})
		for key in prev:
			c.anim.extra[key] = prev[key]
		c.remove_meta("cutscene_pose")
		c.remove_meta("_cutscene_pose_prev"))


## Held cutscene pose: arms crossed over the chest across multiple lines.
static func cross_arms(c: Combatant, on := true) -> void:
	if not on:
		clear_pose(c)
		return
	_apply_cutscene_pose(c, "cross_arms", {
		"ArmL": Vector3(-30, -78, -24),
		"ForearmL": Vector3(-63, 0, 0),
		"ArmR": Vector3(-36, 78, 30),
		"ForearmR": Vector3(-63, 0, 0),
		"Chest": Vector3(-3, -4, 0),
	})


## Held cutscene pose: hands planted on hips across multiple lines.
static func hands_on_hips(c: Combatant, on := true) -> void:
	if not on:
		clear_pose(c)
		return
	_apply_cutscene_pose(c, "hands_on_hips", {
		"ArmL": Vector3(10, 0, -36),
		"ForearmL": Vector3(-86, 0, 44),
		"ArmR": Vector3(10, 0, 36),
		"ForearmR": Vector3(-86, 0, -44),
		"Chest": Vector3(-5, 0, 0),
	})


## Held cutscene pose: hand to chin thinking pose across multiple lines.
static func think(c: Combatant, on := true) -> void:
	if not on:
		clear_pose(c)
		return
	_apply_cutscene_pose(c, "think", {
		"ArmL": Vector3(-42, -90, -30),
		"ForearmL": Vector3(-45, 0, 0),
		"ArmR": Vector3(-54, 84, 42),
		"ForearmR": Vector3(-87, 0, 0),
		"Chest": Vector3(0, -4, 0),
	})
