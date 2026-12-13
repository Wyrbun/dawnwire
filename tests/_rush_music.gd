extends SceneTree
# Music on the Boss Rush's results screen (Thiago, 30 Nov): after a loss
# the defeat jingle plays, then the Round Select theme fades in (it used to
# stay silent); after a win, the victory theme, the last round included.
# Back to the title, the title theme plays.
var a
var t := 0.0
var step := 0
var fails := 0
var lose := false
var heard := {}
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func _initialize():
	_fight()
func _fight():
	var probe = load("res://scenes/battle/battle_arena.tscn").instantiate()
	var n: int = probe.boss_rush.rounds.size()
	probe.free()
	BattleArena._round_index = n - 1  # the last round (the Special Match)
	BattleArena.chosen_for_round = n - 1
	BattleArena.chosen_party.assign(["res://scenes/characters/knight.tscn", "res://scenes/characters/archer.tscn"])
	a = load("res://scenes/battle/battle_arena.tscn").instantiate()
	root.add_child(a)
	current_scene = a
	heard = {}
	step = 0
	t = 0.0
func _process(d):
	t += d
	match step:
		0:
			if t < 0.6: return false
			if lose:
				for m in a.party:
					m.hp = 0
					m._go_down()
				a._check_party()
			else:
				for g in a.enemies:
					g.hp = 0
					g._go_down()
				a._check_enemies()
			step = 1
			t = 0
		1:
			if a.end_screen != null and Sfx._node._music.playing:
				heard[Sfx.current_music()] = true
			if t < 9.0: return false
			if lose:
				check(a.end_screen != null and a.end_screen.data["result"] == "defeat", "lost the last round")
				check(heard.has("round_select") and Sfx._node._music.playing and Sfx._node._music.volume_db > -30.0, "after a loss the Round Select theme plays (%s)" % str(heard.keys()))
				a.end_screen.pick("menu")
				step = 2
				t = 0
			else:
				check(heard.has("victory") and Sfx._node._music.playing, "after winning the last round the victory theme plays (%s)" % str(heard.keys()))
				a.queue_free()
				lose = true
				_fight.call_deferred()
		2:
			if t < 2.0: return false
			check(current_scene is Control and Sfx.current_music() == "main_menu" and Sfx._node._music.playing, "back at the title, the title theme plays")
			print("FAILS: %d" % fails)
			quit()
			return true
	return false
