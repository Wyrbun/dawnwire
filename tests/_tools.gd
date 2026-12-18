extends SceneTree
# Tools on the field (Thiago, 23 Nov): their own buttons, Use Tool and
# Switch Tool (Confirm stays for talking and the sword). No tools, no
# panel; the Marble Bag throws a marble the way Wyr faces in any room; it
# rolls and stops; Switch Tool goes round the tools; a new room clears the
# old room's marbles; both buttons are listed in Change Keys.
var f: FieldScene
var t := 0.0
var step := 0
var fails := 0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func press(action: String, on: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = on
	Input.parse_input_event(ev)
func _initialize():
	FieldScene.fights_on = false
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldScene.start_room = "res://scenes/field/rooms/mine_cave.tscn"
	FieldScene.start_entry = "from_tunnel"
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	f = load(FieldScene.SCENE).instantiate()
	root.add_child(f)
	var listed := Keybinds.ACTIONS.map(func(a): return a[0])
	check(listed.has("use_tool") and listed.has("switch_tool"), "Use Tool and Switch Tool are in Change Keys")
	check(InputMap.has_action("use_tool") and InputMap.has_action("switch_tool"), "with default keys (%s, %s)" % [Keybinds.fill("{tool}"), Keybinds.fill("{tool_next}")])
func _process(d) -> bool:
	t += d
	match step:
		0:
			if t < 1.0 or f.changing: return false
			check(FieldState.tools.is_empty() and not f.tools._panel.visible, "no tools yet: no tool panel")
			press("use_tool", true)
			step = 1
			t = 0.0
		1:
			if t < 0.1: return false
			press("use_tool", false)
			if t < 0.6: return false
			check(f.tools.marbles.is_empty(), "and the button does nothing")
			FieldState.add_tool("marble_bag")
			press("use_tool", true)
			step = 2
			t = 0.0
		2:
			if t < 0.1: return false
			press("use_tool", false)
			if t < 0.5: return false
			check(f.tools.marbles.size() == 1, "with the Marble Bag, Use Tool throws a marble (in the cave too)")
			var m: Node3D = f.tools.marbles[0][0]
			var ahead := f.leader.flat_forward()
			check((m.global_position - f.leader.global_position).dot(ahead) > 1.0, "the way Wyr faces")
			check(f.tools._panel.visible and not f.tools._panel.text.contains("Switch"), "one tool: the panel shows it, no Switch")
			step = 3
			t = 0.0
		3:
			if t < 12.0 and not f.tools.marbles.is_empty(): return false
			check(f.tools.marbles.is_empty(), "it rolls, slows, stops, and is gone")
			FieldState.add_tool("rope")  # (a second tool, for the test)
			check(f.tools.held() == "rope", "a new tool goes in hand")
			press("switch_tool", true)
			step = 4
			t = 0.0
		4:
			if t < 0.1: return false
			press("switch_tool", false)
			step = 5
			t = 0.0
		5:
			check(f.tools.held() == "marble_bag", "Switch Tool: back to the Marble Bag")
			check(f.tools._panel.text.contains("Switch"), "two tools: the panel shows Switch too (%s)" % f.tools._panel.text)
			f.tools.throw_marble(f.leader.global_position + Vector3(0, 0, -1), Vector3(0, 0, -1))
			f.go_to("res://scenes/field/rooms/mine_tunnel.tscn", "from_cave")
			step = 6
			t = 0.0
		6:
			if t < 1.5 or f.changing: return false
			check(f.tools.marbles.is_empty(), "a new room: the old room's marbles are gone")
			print("FAILS: ", fails)
			quit()
			return true
	return false
