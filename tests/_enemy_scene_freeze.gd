extends SceneTree
# Field enemies and scene freezes (18 Dec): cutscenes, talks and Save Terminal
# menus (FieldScene.in_scene) hold the room's enemies still and reset their
# alerts. The Tool Ring and the Winch-Hook's zips also freeze the party
# (FieldScene._set_frozen), but must not end a chase.
var f: FieldScene
var frames := 0
var fails := 0


func check(c: bool, l: String) -> void:
	print(("OK   " if c else "FAIL ") + l)
	if not c:
		fails += 1


func _initialize() -> void:
	FieldScene.fights_on = false
	FieldScene.start_room = FieldScene.PROLOGUE_ROOM
	FieldScene.start_entry = FieldScene.PROLOGUE_ENTRY
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	f = load(FieldScene.SCENE).instantiate()
	root.add_child(f)


func _first_enemy() -> FieldEnemy:
	for e in f.enemies:
		if is_instance_valid(e) and not e.gone and not e.off:
			return e
	return null


func _process(_d: float) -> bool:
	frames += 1
	if frames < 30:
		return false
	var e := _first_enemy()
	check(e != null, "the Prologue room has a field enemy")
	if e == null:
		print("FAILS: ", fails)
		return true
	# The Tool Ring: the party holds still, the chase goes on.
	FieldState.add_tool("marble_bag")
	FieldState.add_tool("winch_hook")
	e.state = FieldEnemy.State.CHASE
	var calm_before := e.calm_left
	f.tools._open_tool_ring()
	check(f.tools.ring_open and not e._scene_frozen and e.state == FieldEnemy.State.CHASE,
			"opening the Tool Ring leaves a chasing enemy chasing (%s)" % FieldEnemy.State.keys()[e.state])
	f.tools._close_tool_ring(false)
	check(e.state == FieldEnemy.State.CHASE and e.calm_left <= calm_before,
			"closing it gives the enemy no calm grace (%.2f s)" % e.calm_left)
	# A scene: enemies hold still and drop the alert.
	f.in_scene = true
	f._set_frozen(true)
	check(e._scene_frozen and e.state == FieldEnemy.State.UNAWARE, "a scene freezes the enemy and ends the chase")
	f._set_frozen(false)
	f.in_scene = false
	check(not e._scene_frozen and e.calm_left >= 1.0, "after the scene it moves again, with a 1 s calm grace")
	# An enemy a staged scene has claimed (calm_left >= 100) is left alone.
	e.calm_left = 120.0
	f.in_scene = true
	f._set_frozen(true)
	check(not e._scene_frozen, "an enemy claimed by a staged scene isn't frozen")
	f._set_frozen(false)
	f.in_scene = false
	print("FAILS: ", fails)
	return true
