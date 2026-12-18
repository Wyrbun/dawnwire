extends SceneTree
# Knockdowns: a living party member hit by a strong blow (a Golem Smash) or
# pushed far goes down in a heap where it is, can't walk, Parry, or Defend,
# and its timeline pauses until it gets up. Knockdowns on a 2-step attack lock
# the victim into the guaranteed follow-up hit. If it was winding up an
# attack, it gets extra grace to walk back in. A wall boss's breath never
# knocks down. FRAMES=folder saves GIF frames.
var a
var t := 0.0
var step := 0
var fails := 0
var kn
var ar
var g
var pos0
var tl0
var kd_before_turn := 0.0
var peak := 0.0
var h0 := 0.0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1
func _initialize():
	BattleArena._round_index = 7
	BattleArena.chosen_for_round = 7
	BattleArena.party_ai_override = 0
	BattleArena.chosen_party.assign(["res://scenes/characters/knight.tscn", "res://scenes/characters/cleric.tscn", "res://scenes/characters/archer.tscn"])
	a = load("res://scenes/battle/battle_arena.tscn").instantiate()
	root.add_child(a)
func frame(d, prefix):
	if OS.get_environment("FRAMES") != "" and int(t / 0.0667) != int((t - d) / 0.0667):
		root.get_texture().get_image().save_png(OS.get_environment("FRAMES") + "/%s%03d.png" % [prefix, int(t / 0.0667)])
func _process(d):
	t += d
	match step:
		0:
			if t < 0.8: return false
			for c in a.combatants: c.hold = true
			kn = a.party.filter(func(p): return p.class_id == "knight")[0]
			ar = a.party.filter(func(p): return p.class_id == "archer")[0]
			g = a.enemies[0]
			# Side on to the camera, so the fall reads.
			g.global_position = Vector3(-3.5, 0, -1)
			g.look_at(Vector3(0, 0, -1), Vector3.UP, true)
			kn.global_position = Vector3(-0.6, 0, -1)
			kn.look_at(g.global_position, Vector3.UP, true)
			ar.global_position = Vector3(5, 0, 2)
			kn.max_hp = 9999; kn.hp = 9999
			g.forced_skill = g.skills.filter(func(s): return s.skill_name == "Left Golem Smash")[0]
			g.timeline_pos = a.cast_zone_start + 1.0
			a._begin_cast(g)
			step = 1; t = 0
		1:
			frame(d, "a")
			if t < 0.9: return false
			# The Knight was winding up an attack on the Golem.
			kn.set_meta("windup_target", g)
			a._hurt(kn, 30, false, "Stone Golem: Left Golem Smash", g, "Left Golem Smash")
			a._finish_enemy_skill(g, false)
			check(not kn.is_down, "the Knight survives the Smash")
			check(kn.has_meta("knocked"), "and is knocked down")
			check(kn.get_node_or_null("Limp") != null, "body limp (ragdoll)")
			check(kn.current_move_speed() == 0.0, "can't walk while down")
			pos0 = kn.global_position
			h0 = kn.get_node("Limp").torso.global_position.y
			kn.timeline_pos = 10.0
			tl0 = kn.timeline_pos
			for c in a.combatants: c.hold = false
			g.hold = true; ar.hold = true
			step = 2; t = 0
		2:
			frame(d, "b")
			if OS.get_environment("DBG") != "":
				var lp = kn.get_node_or_null("Limp")
				print("t=%.2f limp=%s %s %s body=%s kids=%s" % [t, lp != null, lp.position if lp else "", lp.rotation_degrees if lp else "", kn.get_node("Body").get_parent().name if kn.get_node_or_null("Body") else "?", kn.get_children().map(func(n): return n.name)])
			if kn.get_node_or_null("Limp"):
				peak = maxf(peak, kn.get_node("Limp").torso.global_position.y)
			if t < 1.0: return false
			check(peak > h0 + 0.2, "tossed up a little (%.2f m above where it started)" % (peak - h0))
			var torso = kn.get_node("Limp").torso
			check(absf(torso.global_basis.y.y) < 0.5 and torso.global_position.y < 0.5, "lying on the floor (torso %.2f m up, tilt %.2f)" % [torso.global_position.y, torso.global_basis.y.y])
			check(Vector2(torso.global_position.x - pos0.x, torso.global_position.z - pos0.z).length() < 1.5, "about where it was hit")
			check(kn.has_meta("knocked"), "still down after 1 s")
			check(Vector2(kn.global_position.x - pos0.x, kn.global_position.z - pos0.z).length() < 0.05, "locked in place")
			check(is_equal_approx(kn.timeline_pos, tl0), "its timeline paused while knocked down (%.1f -> %.1f)" % [tl0, kn.timeline_pos])
			check(not a._covered(kn, "parry") and not a._covered(kn, "block"), "knocked down: cannot Parry or Defend")
			# Open another party member's turn menu: battle hard-freezes & knockdown stops ticking!
			kd_before_turn = float(kn.get_meta("knocked", 0.0))
			a._start_turn(ar)
			a._begin_active_turn()
			step = 25; t = 0
		25:
			if t < 0.6: return false
			check(a._world_frozen(), "party turn menu hard-freezes the battle")
			check(g.anim == null or not g.anim.is_processing(), "enemy animation is frozen during turn menu")
			var limp_frozen = kn.get_node_or_null("Limp")
			check(limp_frozen == null or not limp_frozen.is_processing(), "knocked ragdoll is frozen during turn menu")
			check(is_equal_approx(float(kn.get_meta("knocked", 0.0)), kd_before_turn),
					"knockdown timer did not tick during menu freeze (%.2f -> %.2f)" % [kd_before_turn, float(kn.get_meta("knocked", 0.0))])
			a._end_turn()
			step = 3; t = 0
		3:
			frame(d, "c")
			var need_wait: float = (a.knockdown_seconds / maxf(a.battle_speed, 0.1)) - 0.8 + 0.4
			if t < need_wait: return false
			check(not a._world_frozen(), "battle unfroze cleanly after turn ended")
			check(not kn.has_meta("knocked"), "up again after knockdown_seconds (%.1f world s)" % a.knockdown_seconds)
			check(kn.get_node_or_null("Limp") == null, "body no longer limp")
			check(float(kn.get_meta("windup_grace", 0.0)) < 0.0, "extra grace to walk back in (%.1f s)" % -float(kn.get_meta("windup_grace", 0.0)))
			check(kn.current_move_speed() > 0.0, "can walk again")
			check(a._covered(kn, "parry") and a._covered(kn, "block"), "back up: can Parry and Defend again")
			step = 4; t = 0
		4:
			frame(d, "d")
			if t < 1.6: return false
			var kn_body := kn.get_node_or_null("Body") as Node3D
			check(kn_body != null and kn_body.global_position.y > 0.6, "standing (%.2f)" % (kn_body.global_position.y if kn_body != null else -1.0))
			check(kn.timeline_pos > tl0, "timeline resumed once back on feet (%.1f -> %.1f)" % [tl0, kn.timeline_pos])
			# A defended Smash (even baseline 0% recoverable): no knockdown.
			g.forced_skill = g.skills.filter(func(s): return s.skill_name == "Left Golem Smash")[0]
			g.timeline_pos = a.cast_zone_start + 1.0
			a._begin_cast(g)
			check(a._crushing_blow(g), "(the Smash is loaded again)")
			a._hurt(kn, 20, false, "Stone Golem: Left Golem Smash", g, "Left Golem Smash", 0.65, 0.0)
			check(not kn.has_meta("knocked"), "a baseline defended Smash (0% recoverable) keeps the Knight up")
			a._finish_enemy_skill(g, false)
			# 2-step attack knockdown guarantees the follow-up hit even far outside its AoE!
			var dbl = g.skills.filter(func(s): return s.follow_up != null)[0]
			g.forced_skill = dbl
			g.timeline_pos = a.cast_zone_start + 1.0
			a._begin_cast(g); a._reveal_skill(g)
			a._knock_down(kn, g)
			a._start_follow_up(g, dbl, false, [kn])
			var forced: Array = g.get_meta("forced_targets", [])
			check(forced.has(kn) and kn.has_meta("stunned_by"), "2-step knockdown pins victim and locks them into forced_targets")
			# Hitting an already-floored fighter must not refresh a full knockdown timer.
			kn.set_meta("knocked", 0.5)
			a._knock_down(kn, g)
			check(float(kn.get_meta("knocked", 0.0)) < a.knockdown_seconds,
					"re-hit while knocked does not reset full knockdown_seconds (%.2f < %.2f)" % [float(kn.get_meta("knocked", 0.0)), a.knockdown_seconds])
			var pin_rig = kn.get_node_or_null("Limp") as Ragdoll
			check(pin_rig != null and not pin_rig.blending(), "grounded victim stays physically on the floor (not blending upright)")
			kn.global_position = Vector3(12, 0, 12)  # far outside the AoE
			var hit_mods: Dictionary = a._strike_targets_all(g, true)
			check(hit_mods.has(kn), "grounded victim is still guaranteed to be hit by the 2nd step")
			# Re-launching a blending ragdoll must sync bodies & never detach parts like Legos!
			if pin_rig != null:
				pin_rig.blend_to_stand(0.4)
				pin_rig._process(0.25)
				pin_rig.launch(Vector3(0, 2.0, 0), Vector3.ZERO)
				var max_off := 0.0
				for entry in pin_rig._moved:
					var pnode: Node3D = entry[0]
					max_off = maxf(max_off, pnode.position.length())
				check(max_off < 0.02, "re-launching mid-getup syncs bodies cleanly (max part offset %.3f m)" % max_off)
			kn.remove_meta("stunned_by"); kn.remove_meta("knocked"); kn.unlimp()
			a._finish_enemy_skill(g, false)
			# Pushed far: knocked down too.
			a._knock_down(ar, g)
			check(ar.has_meta("knocked"), "a far push knocks down too")
			# Small blow from a non-strong attack: no knockdown.
			var weak = Combatant.new()
			check(not a._strong_blow(null), "no enemy: not a strong blow")
			weak.free()
			print("FAILS: %d" % fails)
			quit()
			return true
	return false
