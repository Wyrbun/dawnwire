extends SceneTree
## Verifies the three Southern Geldast Fields enemies: scene loading,
## procedural EnemyFigure builds, stats, skill triangle setup, and FieldRewards.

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
			"path": "res://scenes/characters/brush_stalker.tscn",
			"name": "Brush Stalker", "hp": 165, "spd": 11.4, "def": 10, "res": 8,
			"style": "quad", "xp": 22, "skills": ["Lunge", "Pounce"],
		},
		{
			"path": "res://scenes/characters/stray_relay_drone.tscn",
			"name": "Stray Relay Drone", "hp": 145, "spd": 10.2, "def": 14, "res": 16,
			"style": "float", "xp": 28, "skills": ["Arc Pulse", "Static Shell", "Discharge"],
		},
		{
			"path": "res://scenes/characters/ironback_ram.tscn",
			"name": "Ironback Ram", "hp": 260, "spd": 8.8, "def": 20, "res": 10,
			"style": "quad", "xp": 42, "skills": ["Horn Sweep", "Battering Charge", "Brace"],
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
		check(c.max_hp == int(s["hp"]) and absf(c.speed - float(s["spd"])) < 0.01,
				"%s HP/Speed (%d / %.1f)" % [s["name"], c.max_hp, c.speed])
		check(c.defence == int(s["def"]) and c.resistance == int(s["res"]),
				"%s Def/Res (%d / %d)" % [s["name"], c.defence, c.resistance])
		check(String(c.get_meta("figure_style", "")) == String(s["style"]),
				"%s procedural figure built (style=%s)" % [s["name"], String(c.get_meta("figure_style", ""))])
		var got_skills: Array = []
		for sk in c.skills:
			got_skills.append(sk.skill_name)
		check(got_skills == s["skills"], "%s skills (%s)" % [s["name"], str(got_skills)])
		check(FieldRewards.experience(s["name"]) == int(s["xp"]),
				"%s FieldRewards XP = %d" % [s["name"], FieldRewards.experience(s["name"])])
		check(FieldRewards.experience(s["name"] + " B") == int(s["xp"]),
				"%s copy suffix XP matches" % s["name"])

	print("FAILS: ", _fails)
	quit()
