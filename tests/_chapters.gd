extends SceneTree
# Debug chapter select (the title's New Game page, for testing): every
# chapter opens the field at its room, with the story so far, the right
# party and the bag where it's had; the boss chapters run their scene.
var t := 0.0
var i := 0
var fails := 0
var started := false
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func _initialize():
	FieldScene.fights_on = false
func _process(d) -> bool:
	t += d
	if i >= PrologueChapters.CHAPTERS.size():
		print("FAILS: ", fails)
		quit()
		return true
	if not started:
		started = true
		t = 0.0
		PrologueChapters.start(self, i)
		return false
	if t < 1.2: return false
	var c: Array = PrologueChapters.CHAPTERS[i]
	var f: FieldScene = null
	var b: BattleArena = null
	for n in root.get_children():
		if n is FieldScene: f = n
		if n is BattleArena: b = n
	var where := f.room_path.get_file() if f and f.room else ("a fight" if b else "?")
	var ok := (f != null and f.room_path.ends_with(String(c[1]))) or (String(c[5]) == "boss_aurora" and (b != null or f != null))
	var party_ok := f == null or f.party.size() == PrologueChapters.expected_party_size(c)
	check(ok and party_ok, "%s: %s (%s, party %d)" % [c[0], where, String(c[3]), f.party.size() if f else 0])
	i += 1
	started = false
	return false
