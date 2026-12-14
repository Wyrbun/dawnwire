extends SceneTree
## Verifies Eremerth Stone Forest Phase 1 foundation:
## - 3 new Forest enemy scenes (Vine Stalker, Concrete Brute, Relay Sentinel)
## - Tahba boss scene (using the Boss Rush Monk tortoise procedural figure)
## - Multi-zone follow-ups, Lv 8-10 stats, FieldRewards entries
## - Winch-Hook tool registration in FieldTools

var _done := false
var _fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		_fails += 1
		print("FAIL ", msg)


func _process(_delta: float) -> bool:
	if _done:
		return false
	_done = true
	_run_checks()
	return false


func _run_checks() -> void:
	var host := Node3D.new()
	root.add_child(host)

	var specs := [
		{
			"path": "res://scenes/characters/vine_stalker.tscn",
			"name": "Vine Stalker", "hp": 280, "spd": 12.0, "def": 14, "res": 12,
			"style": "quad", "xp": 48, "boss": false, "skills": ["Lash", "Vine Pounce"],
		},
		{
			"path": "res://scenes/characters/concrete_brute.tscn",
			"name": "Concrete Brute", "hp": 410, "spd": 9.0, "def": 24, "res": 12,
			"style": "biped", "xp": 68, "boss": false, "skills": ["Rebar Slam", "Pillar Charge", "Brace"],
		},
		{
			"path": "res://scenes/characters/relay_sentinel.tscn",
			"name": "Relay Sentinel", "hp": 260, "spd": 11.0, "def": 16, "res": 22,
			"style": "float", "xp": 56, "boss": false, "skills": ["Twin Arc", "Static Shell", "Overload Ring"],
		},
		{
			"path": "res://scenes/characters/tahba_monk.tscn",
			"name": "Tahba", "hp": 960, "spd": 12.6, "def": 20, "res": 18,
			"style": "biped", "xp": 160, "boss": true,
			"skills": ["Palm Flurry", "Chi Wave", "Spinning Kick", "Counter Stance"],
		},
	]

	for s in specs:
		var packed := load(s["path"]) as PackedScene
		check(packed != null, "%s scene loads" % s["name"])
		if packed == null:
			continue
		var c := packed.instantiate() as Combatant
		host.add_child(c)
		check(c.display_name == s["name"], "%s display_name matches" % s["name"])
		check(c.boss == bool(s["boss"]), "%s boss flag = %s" % [s["name"], str(s["boss"])])
		check(c.max_hp == int(s["hp"]) and absf(c.speed - float(s["spd"])) < 0.01,
				"%s HP/Speed (%d / %.1f)" % [s["name"], c.max_hp, c.speed])
		check(c.defence == int(s["def"]) and c.resistance == int(s["res"]),
				"%s Def/Res (%d / %d)" % [s["name"], c.defence, c.resistance])
		check(String(c.get_meta("figure_style", "")) == String(s["style"]),
				"%s procedural figure built (style=%s)" % [s["name"], String(c.get_meta("figure_style", ""))])
		var got_skills: Array = []
		var followups := 0
		for sk in c.skills:
			got_skills.append(sk.skill_name)
			if sk.follow_up != null:
				followups += 1
		check(got_skills == s["skills"], "%s skills (%s)" % [s["name"], str(got_skills)])
		check(followups >= 2, "%s has >= 2 multi-zone follow-ups (%d)" % [s["name"], followups])
		check(FieldRewards.experience(s["name"]) == int(s["xp"]),
				"%s FieldRewards XP = %d" % [s["name"], FieldRewards.experience(s["name"])])

	# Verify Winch-Hook registration in FieldTools.
	check(FieldTools.NAMES.get("winch_hook", "") == "Winch-Hook", "FieldTools registers winch_hook")
	FieldState.tools = ["marble_bag", "winch_hook"]
	FieldState.tool = 1
	var ft := FieldTools.new()
	host.add_child(ft)
	check(ft.held() == "winch_hook" and ft.held_name() == "Winch-Hook", "FieldTools holds Winch-Hook")

	print("FAILS: ", _fails)
	quit()
