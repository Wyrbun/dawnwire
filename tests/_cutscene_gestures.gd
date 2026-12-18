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

	host.queue_free()
	print("FAILS: ", fails)
	quit(fails)
