extends SceneTree
# Not a test: frames of a story fight for the README's top image. Starts debug
# chapter CH (default 18: the Haywire Automaton, Aurora's part), waits for
# Wyr's turn, plans a combo one move at a time like a player, executes it
# aiming at Perfects, and keeps recording a little after. FRAMES = folder,
# FPS = frames per second saved, PLAN = comma list of move names.
var t := 0.0
var step := 0
var n := 0
var a: BattleArena
var wyr: Combatant
var target: Combatant
var _d := 0.0


func _initialize() -> void:
	var ch := 18
	if OS.get_environment("CH") != "":
		ch = int(OS.get_environment("CH"))
	FieldScene.fights_on = true
	PrologueChapters.start(self, ch)


func press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


func idx(move_name: String) -> int:
	for i in a._moves.size():
		if String(a._moves[i]["name"]) == move_name:
			return i
	return -1


func grab() -> void:
	var fps := float(OS.get_environment("FPS"))
	if int(t * fps) != int((t - _d) * fps):
		root.get_texture().get_image().save_png(OS.get_environment("FRAMES") + "/f%04d.png" % n)
		n += 1


func _process(d: float) -> bool:
	_d = d
	t += d
	match step:
		0:
			var found := root.find_children("*", "BattleArena", true, false)
			if found.is_empty():
				return false
			a = found[0] as BattleArena
			step = 1
			t = 0.0
		1:
			# Wyr's turn, the command menu up.
			if t < 1.5 or not a._command_phase or a.active == null or a.active.class_id != "knight":
				if t > 60.0:
					print("no turn")
					quit()
				return false
			wyr = a.active
			target = a.enemies[0]
			# Step in to striking distance (Wyr starts out of reach), then let the
			# camera settle before recording.
			var side := (wyr.global_position - target.global_position)
			side.y = 0.0
			side = side.normalized() if side.length() > 0.01 else Vector3(1, 0, 0)
			wyr.global_position = target.global_position + side * (target.body_radius + wyr.body_radius + 0.35)
			wyr.face_toward(target.global_position - wyr.global_position, 1.0, 100000.0)
			step = 5
			t = 0.0
		5:
			if t < 0.8:
				return false
			a._set_controlled(wyr)
			a.current_max_ap = 200
			a.ap = 200
			a._command_phase = false
			a._open_combo_bar(target)
			step = 2
			t = 0.0
		2:
			grab()
			var plan := OS.get_environment("PLAN").split(",", false)
			if plan.is_empty():
				plan = PackedStringArray(["Slash", "Slash", "Thrust", "Slash", "Guard Strike"])
			var k := int(t / 0.35)
			if k >= 1 and k <= plan.size() and a._plan.size() < k:
				var m := idx(plan[k - 1])
				if m >= 0:
					a._add_to_combo(m)
			if t > 0.35 * plan.size() + 0.7:
				a._execute_combo()
				step = 3
		3:
			grab()
			if a._menu_mode == BattleMenu.Mode.EXECUTING:
				var e: Dictionary = a._plan[a._exec_slot]
				var h: int = a._exec_hits_done
				var times: Array = e["times"]
				if h < times.size() and a._exec_lead_in <= 0:
					var ht: float = float(e["duration"]) * float(times[h])
					if a._exec_time >= ht - float(e["window"]) * float(e["duration"]) * 0.5 and int(a._exec_timings[h]) == 0:
						press("confirm")
			elif t > 30.0 or a._menu_mode != BattleMenu.Mode.EXECUTING:
				step = 4
				t = 0.0
		4:
			grab()
			if t > float(OS.get_environment("TAIL") if OS.get_environment("TAIL") != "" else "1.5"):
				quit()
				return true
	return false
