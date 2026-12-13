extends SceneTree
# README captures from the story. Starts debug chapter CH (PrologueChapters),
# saves frames at the TIMES (seconds, comma list) to "<SHOT>_<CH>_<t>.png",
# and, if ADV > 0, advances each dialogue line after ADV seconds on screen.
# FIGHTS=1 leaves field fights on.
var t := 0.0
var line_t := 0.0
var times: Array[float] = []
var started := false
var prefix := ""


func _initialize() -> void:
	var ch := int(OS.get_environment("CH"))
	for s in OS.get_environment("TIMES").split(",", false):
		times.append(float(s))
	prefix = "%s_%02d" % [OS.get_environment("SHOT"), ch]
	FieldScene.fights_on = OS.get_environment("FIGHTS") == "1"
	PrologueChapters.start(self, ch)


func _field() -> FieldScene:
	for c in root.get_children():
		if c is FieldScene:
			return c as FieldScene
	return null


func _process(delta: float) -> bool:
	t += delta
	var f := _field()
	var adv := float(OS.get_environment("ADV"))
	if f != null and adv > 0.0 and f.talk_ui != null and f.talk_ui.waiting:
		line_t += delta
		if line_t >= adv:
			line_t = 0.0
			f.talk_ui.advance()
	else:
		line_t = 0.0
	if not times.is_empty() and t >= times[0]:
		var at: float = times.pop_front()
		root.get_texture().get_image().save_png("%s_%05.1f.png" % [prefix, at])
		if times.is_empty():
			quit()
	return false
