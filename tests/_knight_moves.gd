extends SceneTree
# Wyr's reworked moves (Thiago, 29 Nov): Slash takes turns between three
# cuts (right to left, left to right, overhead); Double Slash picks one pair
# per use and keeps it for both hits (any two cuts, or a cut and the rising
# backhand); every Knight sequence is well formed; and the sword goes the
# right way in each cut and never into the floor.
var fails := 0
var fig: Node3D
var queue: Array = []
var cur: Dictionary = {}
var t := 0.0
var wait := 0.6
var lo := 999.0
var tips: Array = []
var battle_step := 0
var wound: Dictionary
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func _initialize():
	# Slash: three different cuts on three uses, then round again.
	var seen := []
	for i in 4:
		seen.append(MoveAnims.sequence("knight", "Slash", 0))
	check(seen[0] != seen[1] and seen[1] != seen[2] and seen[0] != seen[2], "Slash: three different cuts in a row")
	check(seen[3] == seen[0], "Slash: then round again")
	var a := MoveAnims.sequence("knight", "Slash", 0)
	check(MoveAnims.sequence("knight", "Slash", 0, false) == a, "Slash: asked again for the same swing, the same cut")
	# Double Slash: the pair holds over both hits.
	var combos: Array = MoveAnims.DATA["knight"]["Double Slash"]["combos"]
	check(combos.size() >= 6, "Double Slash: six pairs")
	var ok := true
	for i in 12:
		var h0 := MoveAnims.sequence("knight", "Double Slash", 0)
		var h1 := MoveAnims.sequence("knight", "Double Slash", 1)
		var found := false
		for c in combos:
			if c[0] == h0 and c[1] == h1: found = true
		ok = ok and found
	check(ok, "Double Slash: both hits come from the same pair")
	check(combos.any(func(c): return c.has(MoveAnims.KN_CUT_RISE)), "Double Slash: the rising backhand is one of them")
	# Every Knight sequence is well formed.
	var all := []
	for name in MoveAnims.DATA["knight"]:
		var e: Dictionary = MoveAnims.DATA["knight"][name]
		if e.has("variants"): all.append_array(e["variants"])
		elif e.has("combos"):
			for c in e["combos"]: all.append_array(c)
		elif e.has("hits"): all.append_array(e["hits"])
		else: all.append(e)
	for name in MoveAnims.ABILITIES["knight"]:
		all.append(MoveAnims.ABILITIES["knight"][name])
	var bad := 0
	for s in all:
		var last := -1.0
		if float(s["impact"]) >= float(s["len"]): bad += 1
		for k in s["keys"]:
			if float(k[0]) <= last or float(k[0]) >= float(s["len"]): bad += 1
			last = float(k[0])
			for j in k[1]:
				if not (j in FigureAnim.JOINTS or j in ["lean", "step", "dash", "WeapR", "WeapL"]): bad += 1
	check(bad == 0, "every Knight sequence: keys in order, impact inside, known joints (%d bad)" % bad)
	# Play the cuts and the planted-sword moves on Wyr.
	var world := Node3D.new()
	root.add_child(world)
	fig = Actor.make(world, "res://scenes/characters/knight.tscn", Vector3.ZERO, 0.0)
	fig.set_meta("busy", true)  # (no idle fidgets: they start on a random timer between moves and blend into the next; 7 Dec)
	queue = [
		{"n": "cut right to left", "s": MoveAnims.KN_CUT_RL, "dir": -1},
		{"n": "cut left to right", "s": MoveAnims.KN_CUT_LR, "dir": 1},
		{"n": "overhead cut", "s": MoveAnims.KN_CUT_OVER, "dir": 0},
		{"n": "Sweep", "s": MoveAnims.DATA["knight"]["Sweep"], "dir": 1},
		{"n": "Cleave", "s": MoveAnims.DATA["knight"]["Cleave"], "dir": 0},
		{"n": "Feint", "s": MoveAnims.DATA["knight"]["Feint"], "dir": 0},
		{"n": "Aurora Pulse", "s": MoveAnims.DATA["knight"]["Aurora Pulse"], "dir": 0},
		{"n": "Smash", "s": MoveAnims.DATA["knight"]["Smash"], "dir": 0},
		{"n": "Crusader's Edge leap", "s": MoveAnims.DATA["knight"]["Crusader's Edge"]["hits"][2], "dir": 0},
		{"n": "Light Heal", "s": MoveAnims.ABILITIES["knight"]["Light Heal"], "dir": 0},
	]

func _tip() -> Vector3:
	var w: Node3D = fig.find_child("WeapR", true, false)
	var best := w.global_position
	var bd := 0.0
	for m in w.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = m.get_aabb()
		for c in 8:
			var p: Vector3 = m.global_transform * a.get_endpoint(c)
			if p.distance_to(w.global_position) > bd:
				bd = p.distance_to(w.global_position)
				best = p
	return fig.global_transform.affine_inverse() * best

func _process(d):
	if fig == null or fig.anim == null:
		return false
	if wait > 0.0:
		wait -= d
		return false
	# In battle: the cut chosen for the wind-up is the one that lands, and
	# the next Slash is a different cut.
	if battle_step < 3:
		var mv := {"name": "Slash"}
		if battle_step == 0:
			fig.anim.anticipate(mv, 0, null, 0.6)
			wound = fig.anim._picked["Slash#0"]
			wait = 0.4
		elif battle_step == 1:
			fig.anim.anticipate(mv, 0, null, 0.6)  # asked again while holding
			fig.anim.play_move(mv, 0, null)
			check(fig.anim._seq == wound and not fig.anim._picked.has("Slash#0"), "battle: the wound-up cut is the one that lands")
			wait = 0.8
		else:
			fig.anim.play_move(mv, 0, null)
			check(fig.anim._seq != wound, "battle: the next Slash is a different cut")
			wait = 0.8
		battle_step += 1
		return false
	if cur.is_empty():
		if queue.is_empty():
			print("FAILS: ", fails)
			quit()
			return false
		cur = queue.pop_front()
		fig.anim._start_seq(cur["s"], "test", 1.7, 0.0)
		t = 0.0
		lo = 999.0
		tips = []
		return false
	t += d
	var tip := _tip()
	lo = minf(lo, tip.y)
	var keys: Array = cur["s"]["keys"]
	if tips.size() < keys.size() and t >= float(keys[tips.size()][0]):
		tips.append(tip)
	if t >= float(cur["s"]["len"]):
		check(lo > -0.03, "%s: the sword stays above the floor (lowest %.2f)" % [cur["n"], lo])
		var dir: int = cur["dir"]
		if dir != 0:
			# wound up on one side, high; finishing low on the other
			var first: Vector3 = tips[0]
			var lastp: Vector3 = tips[tips.size() - 1]
			check((lastp.x - first.x) * dir > 0.4 and first.y > lastp.y + 0.3, "%s: sweeps across and down (x %.2f -> %.2f, y %.2f -> %.2f)" % [cur["n"], first.x, lastp.x, first.y, lastp.y])
		if cur["n"] == "overhead cut":
			check(tips[0].y > 1.5 and tips[tips.size() - 1].y < 0.8, "overhead cut: raised high, brought down (%.2f -> %.2f)" % [tips[0].y, tips[tips.size() - 1].y])
		if cur["n"] == "Light Heal":
			check(tips[1].y < 0.1, "Light Heal: the sword's point set down (%.2f)" % tips[1].y)
		cur = {}
		wait = 0.3
	return false
