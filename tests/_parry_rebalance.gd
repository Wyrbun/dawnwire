extends SceneTree
## Verifies the Parry rebalance & unparryable telegraph colors:
## - parry_window tightened to 0.10s
## - Physical melee/dash attacks remain parryable with standard Attack/Smash colors
## - Magic/elemental beams, party-placed ground bursts, and DONUT shockwaves are
##   unparryable and render in EnemySkill.UNPARRYABLE_COLOR
## - Pull skills (Gale Maw's Inhale) keep EnemySkill.PULL_COLOR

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


func _skill_by_name(c: Combatant, nm: String) -> EnemySkill:
	for s in c.skills:
		if s.skill_name == nm:
			return s
		if s.follow_up != null and s.follow_up.skill_name == nm:
			return s.follow_up
	return null


func _run_checks() -> void:
	var arena_ps := load("res://scenes/battle/battle_arena.tscn") as PackedScene
	var arena := arena_ps.instantiate() as BattleArena
	check(is_equal_approx(arena.parry_window, 0.10), "BattleArena.parry_window == 0.10 (got %.2f)" % arena.parry_window)
	arena.free()

	# Defective Sentry: Swipe physical (parryable), Sight Beam magic (unparryable).
	var sentry := (load("res://scenes/characters/defective_sentry.tscn") as PackedScene).instantiate() as Combatant
	var swipe := _skill_by_name(sentry, "Swipe")
	var beam := _skill_by_name(sentry, "Sight Beam")
	check(swipe != null and swipe.parryable() and swipe.color() != EnemySkill.UNPARRYABLE_COLOR, "Sentry Swipe: parryable, standard color")
	check(beam != null and not beam.parryable() and beam.color() == EnemySkill.UNPARRYABLE_COLOR, "Sentry Sight Beam: unparryable, crimson-magenta")
	sentry.free()

	# Stray Relay Drone: Arc Pulse & Discharge (magic/placed/donut -> unparryable).
	var drone := (load("res://scenes/characters/stray_relay_drone.tscn") as PackedScene).instantiate() as Combatant
	var pulse := _skill_by_name(drone, "Arc Pulse")
	var dis := _skill_by_name(drone, "Discharge")
	check(pulse != null and not pulse.parryable() and pulse.color() == EnemySkill.UNPARRYABLE_COLOR, "Drone Arc Pulse: unparryable, crimson-magenta")
	check(dis != null and not dis.parryable() and dis.color() == EnemySkill.UNPARRYABLE_COLOR, "Drone Discharge: unparryable, crimson-magenta")
	drone.free()

	# Tahba: Palm Flurry & Spinning Kick parryable; Chi Wave & Ground Breaker unparryable.
	var tahba := (load("res://scenes/characters/tahba_monk.tscn") as PackedScene).instantiate() as Combatant
	var flurry := _skill_by_name(tahba, "Palm Flurry")
	var chi := _skill_by_name(tahba, "Chi Wave")
	var breaker := _skill_by_name(tahba, "Ground Breaker")
	check(flurry != null and flurry.parryable(), "Tahba Palm Flurry: parryable")
	check(chi != null and not chi.parryable() and chi.color() == EnemySkill.UNPARRYABLE_COLOR, "Tahba Chi Wave: unparryable, crimson-magenta")
	check(breaker != null and not breaker.parryable() and breaker.color() == EnemySkill.UNPARRYABLE_COLOR, "Tahba Ground Breaker (DONUT): unparryable, crimson-magenta")
	tahba.free()

	# Gale Maw: Inhale keeps PULL_COLOR.
	var maw := (load("res://scenes/characters/gale_maw.tscn") as PackedScene).instantiate() as Combatant
	var inhale := _skill_by_name(maw, "Inhale")
	check(inhale != null and inhale.color() == EnemySkill.PULL_COLOR, "Gale Maw Inhale keeps PULL_COLOR")
	maw.free()

	print("FAILS: ", _fails)
	quit()
