extends SceneTree
## Verifies the new cutscene gestures (SHRUG, CROSS_ARMS, THINK, STARTLED,
## SHAKE_HEAD, WAVE, POINT, SIGH, HANDS_ON_HIPS, LAUGH) and persistent held
## poses (cross_arms, hands_on_hips, think, clear_pose) on a live rigged figure.

var fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		fails += 1
		print("FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var wyr := Actor.make(host, "res://scenes/characters/knight.tscn", Vector3.ZERO, 0.0)
	for _i in 3:
		await process_frame

	# 1. All 10 new gestures exist in Actor.GESTURES with valid keys and durations.
	var expected := ["shrug", "cross_arms", "think", "startled", "shake_head", "wave", "point", "sigh", "hands_on_hips", "laugh"]
	for gname in expected:
		check(Actor.GESTURES.has(gname), "Actor.GESTURES has '%s'" % gname)
		var seq: Dictionary = Actor.GESTURES[gname]
		check(float(seq.get("len", 0.0)) > 0.5 and not (seq.get("keys", []) as Array).is_empty(),
				"Gesture '%s' has valid length & keyframes" % gname)
		check(Actor.gesture_by_name(wyr, gname), "Actor.gesture_by_name('%s') plays cleanly" % gname)
		await process_frame

	# 1b. Shrug shoulder-lift channel raises ArmL/ArmR in Y and dips Head slightly.
	var arm_l := wyr.anim.joints.get("ArmL") as Node3D
	var rest_y := float(Vector3(wyr.anim.rest_pos["ArmL"]).y) if arm_l != null else 0.0
	Actor.gesture(wyr, Actor.SHRUG)
	wyr.anim._process(0.28)
	check(arm_l != null and arm_l.position.y > rest_y + 0.03,
			"Actor.SHRUG lifts shoulders via FigureAnim shrug channel (%.3f -> %.3f)" % [rest_y, arm_l.position.y if arm_l else 0.0])

	# 2. Persistent held poses set metadata & extra keys, and clear_pose() wipes them.
	Actor.cross_arms(wyr, true)
	check(String(wyr.get_meta("cutscene_pose", "")) == "cross_arms" and wyr.anim.extra.has("ArmL") and wyr.anim.extra.has("ArmR"),
			"Actor.cross_arms() applies held arms-crossed pose")
	Actor.hands_on_hips(wyr, true)
	check(String(wyr.get_meta("cutscene_pose", "")) == "hands_on_hips", "Actor.hands_on_hips() applies held pose")
	Actor.think(wyr, true)
	check(String(wyr.get_meta("cutscene_pose", "")) == "think", "Actor.think() applies held pose")
	Actor.clear_pose(wyr)
	check(not wyr.has_meta("cutscene_pose") and not wyr.anim.extra.has("ArmL"), "Actor.clear_pose() clears held pose cleanly")

	# 3. Held cutscene poses save and restore prior arm holds (e.g. hold_arm) and clear_pose is a no-op without a pose.
	Actor.hold_arm(wyr, true)
	var saved_arm_l: Vector3 = wyr.anim.extra["ArmL"]
	Actor.clear_pose(wyr)
	check(wyr.anim.extra.has("ArmL") and wyr.anim.extra["ArmL"] == saved_arm_l,
			"Actor.clear_pose() does not wipe hold_arm when no cutscene_pose is set")
	Actor.cross_arms(wyr, true)
	Actor.think(wyr, true)
	Actor.clear_pose(wyr)
	check(wyr.anim.extra.has("ArmL") and wyr.anim.extra["ArmL"] == saved_arm_l,
			"Held cutscene pose -> clear_pose() restores prior hold_arm cleanly")
	Actor.hold_arm(wyr, false)

	host.queue_free()
	print("FAILS: ", fails)
	quit(fails)
