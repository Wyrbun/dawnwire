extends SceneTree
## The Prologue's ending (Thiago, 8 Dec): the camp at night, Wyr to the
## tent, the morning, the Captain's debriefing (six memory panels, Aurora's
## core on the table, the questions each once), the hunters' lines (sent to
## the camp / let go / neither), the transport and the end card.
##
## Three runs: the hunters sent to the camp, asking every question; let go,
## asking one then "That's all"; neither, "That's all" straight away.

const RUNS := [
	{"hunters": "hunters_to_camp", "picks": [0, 0, 0, 0], "asks": 3},
	{"hunters": "hunters_let_go", "picks": [1, 2], "asks": 1},
	{"hunters": "", "picks": [3], "asks": 0},
]
var fails := 0
var f: FieldScene = null
var lines: Array = []
var choices: Array = []
## SHOTS=<folder>: a frame of each line (needs a screen: xvfb-run).
var shots_dir := OS.get_environment("SHOTS")
var shot_n := 0
var line_frames := 0


func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1


func _initialize():
	OutskirtsDecor.quick_end = true
	_run_all.call_deferred()


func said(part: String) -> bool:
	return lines.any(func(l): return String(l[1]).contains(part))


func said_by(who: String, part: String) -> bool:
	return lines.any(func(l): return l[0] == who and String(l[1]).contains(part))


func _run_all() -> void:
	var only := OS.get_environment("ONLY")
	for i in RUNS.size():
		if only == "" or only == str(i):
			await _run(RUNS[i], i)
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)


func _run(run: Dictionary, i: int) -> void:
	print("--- run %d (%s)" % [i, run.hunters if run.hunters != "" else "no hunters"])
	lines = []
	choices = []
	# (START=morning: from the morning chapter, for a picture tour.)
	var chapter := PrologueChapters.names().find("The morning: the debriefing" if OS.get_environment("START") == "morning" else "The camp at night (the end)")
	check(chapter >= 0, "the night chapter's there")
	PrologueChapters.start(self, chapter)
	FieldState.flags.erase("hunters_to_camp")
	FieldState.flags.erase("hunters_let_go")
	if run.hunters != "":
		FieldState.set_flag(run.hunters)
	var picks: Array = run.picks.duplicate()
	var deb: Debriefing = null
	var saw_morning := false
	var saw_inside := false
	var saw_core := false
	var max_panels := 0
	var saw_bus := false
	var captain_still := false
	var t := 0.0
	while t < 400.0:
		await process_frame
		t += 1.0 / 60.0
		var in_geldast := f != null and is_instance_valid(f) and f.room != null and f.room_path.ends_with("geldast_town.tscn")
		if in_geldast:
			break
		f = null
		for c in root.get_children():
			if c is FieldScene:
				f = c
		if f == null or f.talk_ui == null:
			continue
		if f.room and f.room.has_node("Decor/Debriefing"):
			deb = f.room.get_node("Decor/Debriefing")
			saw_morning = true
			if deb.inside and is_instance_valid(deb.inside):
				saw_inside = true
			if deb.showed_bracer:
				saw_core = true
			if deb.captain and is_instance_valid(deb.captain) and f.talk_ui.speaker == "Captain" and f.talk_ui.text != "":
				captain_still = captain_still or deb.captain.has_meta(IdlePoses.STILL)
			max_panels = maxi(max_panels, deb.shown.size())
			if deb.decor and deb.decor.bus and is_instance_valid(deb.decor.bus):
				saw_bus = true
		if f.talk_ui.text != "" and (lines.is_empty() or lines.back()[1] != f.talk_ui.text):
			lines.append([f.talk_ui.speaker, f.talk_ui.text])
			line_frames = 0
		line_frames += 1
		if not f.talk_ui.options.is_empty():
			choices.append(Array(f.talk_ui.options))
			f.talk_ui.pick(int(picks.pop_front()) if not picks.is_empty() else 0)
		elif f.talk_ui.waiting:
			if shots_dir != "" and line_frames < int(OS.get_environment("WAIT") if OS.get_environment("WAIT") != "" else "40"):
				continue
			if shots_dir != "":
				shot_n += 1
				root.get_texture().get_image().save_png("%s/d%d_%03d.png" % [shots_dir, i, shot_n])
			f.talk_ui.advance()
	check(t < 400.0, "reached Geldast (%.0f s)" % t)
	check(FieldState.flag("prologue_morning"), "the morning came")
	check(FieldState.flag("prologue_over"), "the Prologue's over")
	check(saw_morning and saw_inside, "the debriefing ran in the fuselage")
	check(max_panels == 6, "all six memory panels shown (%d)" % max_panels)
	check(saw_core, "Wyr held the bracer out to show Aurora's core (it never comes off: 9 Dec)")
	check(saw_bus, "the transport came")
	check(captain_still, "the Captain, speaking in the scene, holds still (no idle fidgets)")
	if OS.get_environment("START") != "morning":
		check(said_by("Wyr", "The door in the mine. The one with no handle. Was that you?") and said_by("Aurora", "Sleep. I'll keep watch."), "the tent: Wyr asks Aurora about the door")
		check(lines.filter(func(l): return Debriefing.TENT_TALK.any(func(t): return t[1] == l[1])).size() == Debriefing.TENT_TALK.size(), "every line in the tent, once")
	check(said_by("Captain", "From the start, soldier."), "the debriefing starts")
	check(said_by("Wyr", "Below the second floor"), "Wyr tells it (the first panel)")
	check(said_by("Wyr", "She helped me up. I fought it. It stopped."), "Wyr tells it (the last panel)")
	check(said_by("Aurora", "Gently, please."), "Aurora on the table")
	check(said_by("Captain", "Keep her safe."), "That's all")
	check(said_by("Captain", "Mount up. We ride for Geldast."), "the transport")
	check(said_by("Aurora", "Geldast. I'd like to see what your people built, Wyr."), "Aurora's last line")
	# The questions, each once.
	var asked := 0
	for q in Debriefing.QUESTIONS:
		var first: String = Debriefing.QUESTIONS[q][0][1]
		var n := lines.filter(func(l): return l[1] == first).size()
		check(n <= 1, "'%s' answered at most once" % q)
		asked += n
	check(asked == run.asks, "questions asked: %d (want %d)" % [asked, run.asks])
	check(not choices.is_empty() and choices[0].size() == 4, "four options at first")
	var once := true
	for k in range(1, choices.size()):
		if choices[k].size() != choices[k - 1].size() - 1:
			once = false
	check(once, "each question leaves the list once asked (%s)" % [choices.map(func(c): return c.size())])
	# The hunters.
	check(said("Your treasure hunters.") == (run.hunters == "hunters_to_camp"), "the hunters at the camp: lines only if so")
	check(said("you let them walk") == (run.hunters == "hunters_let_go"), "the hunters let go: lines only if so")
	# No Empire left anywhere in what was said.
	check(not lines.any(func(l): return String(l[1]).contains("Empire")), "no 'Empire' in the lines")
	await process_frame
