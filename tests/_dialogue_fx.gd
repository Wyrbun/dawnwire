extends SceneTree

var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		fails += 1
	else:
		print("OK   " + msg)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ui := CutsceneUI.new()
	root.add_child(ui)
	await process_frame

	# 1. Inline markup strips cleanly from `text` while populating per-letter metadata.
	ui._set_text("*Key* {em}now{/em} {shout}HEY!{/shout} {fear}wait{/fear} {c:teal}Aurora{/c}{cut}")
	check(ui.text == "Key now HEY! wait Aurora", "plain text strips all markup tags cleanly (got: '%s')" % ui.text)
	check(ui._auto_cut == true, "{cut} arms auto-crumble interrupt")
	check(ui._hl[0] == 1 and ui._hl[4] == 0, "*highlight* still works backwards-compatibly")
	check(ui._fx[4] == CutsceneUI.FX_EM, "{em} sets FX_EM on stressed word")
	check(ui._fx[8] == CutsceneUI.FX_SHOUT, "{shout} sets FX_SHOUT on shouted word")
	check(ui._fx[13] == CutsceneUI.FX_FEAR, "{fear} sets FX_FEAR on afraid word")
	check(ui._col[18].is_equal_approx(CutsceneUI.COLOR_PRESETS["teal"]), "{c:teal} sets Pensé teal tint")

	# 2. Voice.blip("fear") produces a longer WAV than standard blip.
	var normal_wav := Voice.blip("aurora")
	var fear_wav := Voice.blip("aurora", "fear")
	check(fear_wav.data.size() > int(normal_wav.data.size() * 1.5),
			"Voice.blip(voice, 'fear') is noticeably longer (%d vs %d bytes)" % [fear_wav.data.size(), normal_wav.data.size()])

	# 2b. Atropos's recorded voice must import as 16-bit PCM (not QOA), or
	# Voice._sample_blip() can't reshape it and {fear} / {shout} play it plain.
	var atropos := load("res://audio/sfx/voice_atropos.wav") as AudioStreamWAV
	check(atropos != null and atropos.format == AudioStreamWAV.FORMAT_16_BITS, "the Atropos voice sample imports as 16-bit PCM")
	if atropos != null:
		var at_fear := Voice.blip("atropos", "fear")
		var at_shout := Voice.blip("atropos", "shout")
		check(at_fear != atropos and at_fear.data.size() > atropos.data.size(),
				"Voice.blip('atropos', 'fear') is a slower reshaped copy (%d vs %d bytes)" % [at_fear.data.size(), atropos.data.size()])
		check(at_shout != atropos, "Voice.blip('atropos', 'shout') is a reshaped copy")

	# 3. interrupt() / crumble() spawns falling letters that simulate downward.
	ui.shown = ui.text.length()
	ui.interrupt()
	check(ui._falling_letters.size() > 0, "interrupt() spawns falling letters (%d)" % ui._falling_letters.size())
	var y0: float = Vector2(ui._falling_letters[0]["pos"]).y
	ui._process(0.15)
	var y1: float = Vector2(ui._falling_letters[0]["pos"]).y
	check(y1 > y0, "crumbled letters accelerate downward under gravity (%.1f -> %.1f)" % [y0, y1])

	ui.queue_free()
	print("FAILS: ", fails)
	quit(fails)
