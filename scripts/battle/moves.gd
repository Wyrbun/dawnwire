class_name Moves
## Each class's attacks (built into combos in the combo bar, Legend of
## Legaia-style) and skills (the Abilities menu: one skill per turn, and you
## can still Attack or Wait after it).
##
## All numbers live here, one line per move, so they're easy to tune.
##
## Attack fields:
##   cost      AP: how much of the combo bar it fills (paid from party AP)
##   hits      one multiplier of attack_power per hit
##   kind      its place in the skill triangle (Attack = "basic", Smash)
##   effect    vs an enemy Defense stance: NONE blocked, PIERCE ignores it,
##             BREAK breaks it
##   duration  animation length in seconds (how fast the playhead crosses it)
##   window    size of each timing box, in seconds
##   times     (optional) where each hit lands, as a fraction of the block;
##             without it, hits are spread evenly with the last at the end
##   area      who each hit reaches (see Area); area_size in meters
##   reach     (optional) its own reach in meters; UNLIMITED = anywhere
##   falloff   LINE only: damage share on enemies behind the first one
##   knockback meters each enemy hit is pushed away
##   pin       the enemy hit can't walk until its next turn (Pinning Shot)
##   heal_allies  share of max HP healed on allies within heal_radius of the
##             user, once per move (perfect_heal replaces it on a Perfect)
##   chill     the enemy hit walks at half speed until its next turn (Frost)
##   last_hit  (optional) fields that change on the last hit only, e.g.
##             {"effect": PIERCE} (Triple Shot) or {"add_marks": 2}
##   add_marks Assassin's Marks this hit puts on the target
##   stun      cancels the target's turn if it's preparing an attack
##   rally     Cleric's Bash: on hitting an enemy, the party's max AP grows
##             this much (a Perfect adds its usual +5 on top)
##   draws_aggro  Knight's shield blows: the enemy hit targets the attacker
##             for one of their turns; each more one adds a turn (up to 3)
##   barrier   share of max HP given as a barrier to allies near the user
##             (barrier_radius meters), once per move; perfect_barrier and
##             perfect_barrier_radius replace them on a Perfect (given on
##             the move's last hit)
##   Assassin fields (all optional):
##   behind_mult   damage multiplier when the attacker is behind the target
##   front_miss    always misses when not behind the target (Backstab)
##   front_mult    multiplier when the move starts in front of the target
##   teleport_behind  appears behind the target before the hit (Shadowstep)
##   marked_any_range reaches any enemy carrying a Mark, however far
##   marks_from_behind  Marks put on the target by a hit from behind
##   stab_marks    every 3rd of these hits on a Marked enemy adds a Mark
##   mark_discount / min_cost  AP off per Mark on the target, and the floor
##   consume_marks removes all of the target's Marks when it hits
##   random_timing the hit lands at a random point of its block (the first
##                 move of a combo: always in the middle or late part)
##   timed     which hits are timed: "all" (the default), "last" or "first";
##             the others land by themselves (no box, no Perfect, no penalty)
##   bar_reset Monk's Headbutt: when more moves follow it, the combo bar
##             starts over from empty (once per combo, bar_resets_per_combo)
##   Monk Art fields (all optional):
##   grants    tokens this Art leaves on the Monk, e.g. {"Rush": 1}, only
##             when every timing of the Art was Perfect; they stay between
##             turns until an Art uses them up
##   consumes  tokens this Art uses up (Perfect or not): each one adds +10%
##             to its damage
##   contains  the smaller Arts inside its recipe, in order: their tokens are
##             given first (so Triple Rush makes the Triple and Rush it uses)
##   climb     a climb Art: raises the Monk's bar one step (30 -> 50 -> 80
##             -> 100), Perfect or not; only the Art actually played, not the
##             smaller ones inside it. Played all Perfect at the top, it also
##             earns Crowd Cheer
##   needs_marks  the Art only forms on a target with this many Marks (Thousand
##             Cuts: 2); spend_marks uses that many up as it starts
##   needs_token  the Art only forms (and can only be played) while the Monk
##             holds this token (Tortoise Special: Crowd Cheer)
##   cashout   Tortoise Special: [[bar length, damage multiplier], ...];
##             it spends the whole climb (the bar goes back to its start)
##   recipe_text  how the Arts list writes the recipe once the smaller Arts
##             inside it are known (else the moves, shortened if long)
##   timing    how the move's (last) hit is timed (see TimingType):
##             PRESS  press inside the box (the default)
##             HOLD   press in the first box (at hold_start, a fraction of the
##                    block), keep holding, let go in the box at the hit.
##                    A bad release only loses the Perfect.
##             TAP    tap the key `taps` times between tap_start and the hit;
##                    each tap adds part of the bonus, all of them = Perfect.
##                    Taps can't be wrong: no miss, no AP lost.
##             CODE   Mage: type `code` (WASD directions) after code_start and
##                    before the last hit = Perfect. A wrong direction starts
##                    the code over; not done = a normal hit, nothing lost.
##                    With `surge`, taps after the code add damage.
##
## Skill fields: cost, target (see Target), range (meters, for ENEMY / POINT),
## turns (how many of the caster's turns it lasts), and the effect's numbers.

enum Effect { NONE, PIERCE, BREAK }
enum TimingType { PRESS, HOLD, TAP, CODE }

## Mage spell codes (CODE timing): each element is one WASD direction,
## typed while the spell casts (Helldivers-style). The code is the spell's
## elements in bar order; done before the hit = Perfect.
const ELEMENT_DIRS := {"Fire": "up", "Ice": "down", "Lightning": "left", "Energy Blast": "right"}
enum Area { SINGLE, TARGET_CIRCLE, LINE, SELF_CIRCLE, ALL }


## Story-only Knight attack catalog (base Sweep + Act-learned attacks).
## Unlearned attacks are never returned by attacks_of() so they stay invisible.
static func _knight_story_catalog() -> Dictionary:
	return {
		"Sweep": _attack("Sweep", 10, [0.75], 0.58, 0.16, TEAL,
				"Wide sweep around you (2.4 m): clips nearby foes and pulls them inward",
				{"area": Area.SELF_CIRCLE, "area_size": 2.4, "reach": 2.4, "pull_inward": 1.2}),
		"Cleave": _attack("Cleave", 20, [1.85], 0.85, 0.16, ORANGE,
				"Heavy overhead cut: Smash type, breaks Defense",
				{"kind": Skills.Kind.SMASH, "effect": Effect.BREAK, "learned": true}),
		"Feint": _attack("Feint", 15, [1.15], 0.65, 0.16, VIOLET,
				"Sidestep slash: shatters Counter stances",
				{"breaks_counter": true, "learned": true}),
		"Aurora Pulse": _attack("Aurora Pulse", 20, [1.55], 0.75, 0.16, Color(0.55, 0.88, 1.0),
				"Bracer resonance strike: 50% physical, 50% magic",
				{"magic": 0.5, "learned": true}),
	}


## Attacks available to a specific fighter (includes story-only extra_attacks
## attached to Wyr while leaving Boss Rush and Tutorial unchanged).
static func attacks_of(fighter: Combatant) -> Array[Dictionary]:
	if fighter == null:
		return []
	var base := attacks(fighter.class_id)
	var extras: Array = fighter.get_meta("extra_attacks", [])
	if extras.is_empty() or fighter.class_id != "knight":
		return base
	var catalog := _knight_story_catalog()
	var out: Array[Dictionary] = []
	for m in base:
		out.append(m)
		# Keep Sweep right below Slash (10 -> 10 -> 15 -> 15 -> learned).
		if String(m["name"]) == "Slash" and extras.has("Sweep") and catalog.has("Sweep"):
			var sw: Dictionary = (catalog["Sweep"] as Dictionary).duplicate(true)
			sw["class"] = "knight"
			out.append(sw)
	for learn_name in ["Cleave", "Feint", "Aurora Pulse"]:
		if extras.has(learn_name) and catalog.has(learn_name):
			var lm: Dictionary = (catalog[learn_name] as Dictionary).duplicate(true)
			lm["class"] = "knight"
			out.append(lm)
	return out


## Arts available to a specific fighter: filters by the attacks that fighter
## currently has so unlearned attacks and their Arts stay completely invisible.
static func arts_of(fighter: Combatant) -> Array[Dictionary]:
	if fighter == null:
		return []
	var avail_moves := attacks_of(fighter)
	var extras: Array = fighter.get_meta("extra_attacks", [])
	if extras.is_empty() or fighter.class_id != "knight":
		return arts(fighter.class_id)
	var known_names := {}
	for m in avail_moves:
		known_names[String(m["name"])] = true
	var all_story := _knight_story_arts(avail_moves)
	var out: Array[Dictionary] = []
	for art in all_story:
		var ok := true
		for part in art["recipe"]:
			if not known_names.has(String(part)):
				ok = false
				break
		if ok:
			out.append(art)
	return out


## Expanded Knight Arts pool for story mode (17 Arts total; filtered by
## arts_of() so only Arts whose moves are known appear).
static func _knight_story_arts(basics: Array[Dictionary]) -> Array[Dictionary]:
	var list: Array[Dictionary] = arts("knight")
	var extra_arts: Array[Dictionary] = [
		# --- Starter Arts (available from the 4 starting attacks) ---
		_art(["Guard Strike", "Thrust"], "Counter-Cleaver", [2.4], 0.85, 0.16, VIOLET,
				"Shatters Counter stances and ignores Defense",
				{"breaks_counter": true, "effect": Effect.PIERCE}),
		_art(["Sweep", "Slash"], "Vanguard Cross", [1.1, 1.2], 0.9, 0.16, TEAL,
				"Wide sweep and cross-cut around you (2.6 m): pulls nearby foes inward",
				{"area": Area.SELF_CIRCLE, "area_size": 2.6, "reach": 2.6, "pull_inward": 1.2}),
		_art(["Sweep", "Sweep"], "Whirlwind Sweep", [1.6], 0.9, 0.16, BLUE,
				"360° spin around you (3 m): pulls nearby foes inward",
				{"area": Area.SELF_CIRCLE, "area_size": 3.0, "reach": 3.0, "pull_inward": 1.5}),
		_art(["Sweep", "Guard Strike"], "Bulwark Slam", [1.8], 0.95, 0.16, GREEN,
				"Sweeping shield slam around you (2.6 m): halts 0.6 s, draws aggro, Braces you 1 turn",
				{"area": Area.SELF_CIRCLE, "area_size": 2.6, "reach": 2.6, "freeze": 0.6, "draws_aggro": true, "self_brace": 1}),
		_art(["Thrust", "Guard Strike", "Sweep"], "Phalanx Breaker", [1.3, 1.3, 2.2], 1.3, 0.17, PURPLE,
				"Piercing thrust, shield halt and wide cleave (2.4 m): breaks Defense, party max AP +5",
				{"area": Area.TARGET_CIRCLE, "area_size": 2.4, "effect": Effect.BREAK, "rally": 5.0, "times": [0.28, 0.58, 1.0]}),
		# --- Act 1 Cleave Arts ---
		_art(["Slash", "Cleave"], "Sundering Cleave", [3.7], 1.1, 0.17, ORANGE,
				"Heavy Smash cut: breaks Defense and launches enemies 4.5 m back",
				{"kind": Skills.Kind.SMASH, "effect": Effect.BREAK, "knockback": 4.5}),
		_art(["Sweep", "Guard Strike", "Cleave"], "Earthsplitter", [1.2, 1.2, 2.8], 1.4, 0.18, ORANGE,
				"Ground-shaking shockwave (3.2 m): Smash type, breaks Defense, pushes 3.5 m",
				{"area": Area.SELF_CIRCLE, "area_size": 3.2, "reach": 3.2, "kind": Skills.Kind.SMASH,
				"effect": Effect.BREAK, "knockback": 3.5, "times": [0.28, 0.58, 1.0]}),
		# --- Act 2 Feint Arts ---
		_art(["Thrust", "Feint"], "Gale Disengage", [1.4, 1.5], 0.95, 0.16, VIOLET,
				"Piercing lunge and back-vault cut: shatters Counter and leaps 3.5 m back",
				{"effect": Effect.PIERCE, "breaks_counter": true, "self_knockback": 3.5}),
		_art(["Feint", "Slash", "Thrust"], "Mirage Sever", [1.4, 1.5, 2.3], 1.35, 0.17, VIOLET,
				"Shatters Counter and cuts a line through enemies; breaks Defense",
				{"area": Area.LINE, "area_size": 1.4, "effect": Effect.BREAK, "breaks_counter": true,
				"times": [0.28, 0.58, 1.0]}),
		# --- Act 3 Aurora Pulse Arts ---
		_art(["Sweep", "Aurora Pulse"], "Resonance Nova", [2.8], 1.15, 0.17, Color(0.55, 0.88, 1.0),
				"3.5 m physical/arcane shockwave around you: 1.5x Stagger fill",
				{"area": Area.SELF_CIRCLE, "area_size": 3.5, "reach": 3.5, "magic": 0.5, "stagger_mult": 1.5}),
		_art(["Slash", "Thrust", "Aurora Pulse"], "Oathblade", [1.4, 1.6, 3.0], 1.5, 0.18, GOLD,
				"Finisher: 50% magic, breaks Defense & Counter; +8% damage per Perfect in combo (up to +24%)",
				{"magic": 0.5, "effect": Effect.BREAK, "breaks_counter": true, "oathblade_scale": 0.08,
				"finisher": true, "times": [0.28, 0.58, 1.0]}),
	]
	_inherit(extra_arts, basics)
	for art in extra_arts:
		art["class"] = "knight"
	list.append_array(extra_arts)
	return list


## Whether an attack or Art can hit more than one enemy: an area of any
## shape, or a chain (Chain Lightning). The menus show it as an icon.
static func hits_many(move: Dictionary) -> bool:
	return int(move.get("area", Area.SINGLE)) != Area.SINGLE or int(move.get("chain", 0)) > 0
enum Target { SELF, ALLY, OTHER_ALLY, ENEMY, POINT, NONE, DOWNED_ALLY }

const UNLIMITED := 1000.0

const BLUE := Color(0.45, 0.65, 0.95)
const TEAL := Color(0.3, 0.8, 0.75)
const PURPLE := Color(0.7, 0.5, 0.95)
const ORANGE := Color(1.0, 0.6, 0.2)
const GREEN := Color(0.45, 0.85, 0.45)
const GOLD := Color(1.0, 0.85, 0.4)
const RED := Color(0.95, 0.4, 0.3)
const VIOLET := Color(0.62, 0.35, 0.95)
const BROWN := Color(0.8, 0.55, 0.3)


static func attacks(class_id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	match class_id:
		"knight":
			list = [
				# Basic moves: in the right order they become Arts (see arts()).
				_attack("Slash", 10, [1.0], 0.55, 0.16, BLUE, "Basic attack"),
				_attack("Thrust", 15, [1.4], 0.7, 0.14, TEAL, "Ignores Defense", {"effect": Effect.PIERCE}),
				_attack("Guard Strike", 15, [0.9], 0.6, 0.16, GREEN, "Shield blow: stops its timeline 0.5 s, draws its aggro",
						{"freeze": 0.5, "draws_aggro": true}),
			]
		"archer":
			list = [
				# Basic moves: in the right order they become Arts (see arts()).
				_attack("Shoot", 10, [1.0], 0.55, 0.16, BLUE, "Basic attack"),
				# Hold move: a slower playhead, and the arrow flies at 85% of the
				# block, so there's a breath after letting go before the next move.
				_attack("Power Draw", 20, [1.8], 1.2, 0.18, GOLD, "Strong shot (Hold)",
						{"timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85]}),
				_attack("Exposing Shot", 15, [0.9], 0.6, 0.16, GREEN, "Exposed: +15% damage from everyone until its next turn",
						{"expose": 0.15}),
			]
		"mage":
			list = [
				# The four elements (see docs/battle-design.md, Mage). Any two to
				# four of them on the bar, in any order, make an Art (see arts()).
				# Reach 5 m (the Mage's own too): she casts from a safe spot,
				# just short of the Archer's 6.
				# Fire: raw damage and Burn. Ice makes it cheaper (ice_discount).
				_attack("Fire", 20, [1.2], 1.1, 0.16, RED, "Line: 100% first, 75% behind; burns 2 turns; reach 5 m",
						{"reach": 5.0, "area": Area.LINE, "area_size": 1.2, "falloff": 0.75,
						"burn": 0.35, "burn_turns": 2, "element": "fire"}),
				# Ice: control. Chills, and every Fire after it costs less.
				_attack("Ice", 20, [1.0], 1.0, 0.16, BLUE, "Small circle; chills; Fire after it costs 20% less (next turn too)",
						{"area": Area.TARGET_CIRCLE, "area_size": 1.8, "chill": true,
						"element": "ice"}),
				# Lightning: one target; interrupts what it's preparing.
				_attack("Lightning", 20, [1.0], 0.7, 0.15, GOLD, "One target: interrupts its attack; reach 5 m",
						{"reach": 5.0, "stun": true, "element": "lightning"}),
				# Energy Blast: the wildcard. Free tapping (extra taps are
				# ignored, never wrong) and a push.
				_attack("Energy Blast", 25, [0.9], 1.0, 0.16, Color(0.75, 0.55, 1.0), "Code, then tap freely: each tap +10% (up to 10); pushes 3 m; reach 5 m",
						{"reach": 5.0, "taps": 10, "surge": 0.10, "tap_start": 0.08,
						"knockback": 3.0, "element": "energy"}),
			]
		"cleric":
			list = [
				# Basic moves: in the right order they become Arts (see arts()).
				# Bash is the Cleric's investment: little damage, but each one that
				# lands grows the party's max AP (+5, +10 with a Perfect).
				_attack("Bash", 10, [0.5], 0.5, 0.15, BLUE, "Party max AP +5 (+10 Perfect); each Bash in a row hits harder",
						{"rally": 5.0, "flurry": 0.1, "flurry_max": 0.9}),
				_attack("Holy Light", 20, [1.2], 1.0, 0.16, Color(1.0, 0.95, 0.7), "Long range, breaks Defense",
						{"effect": Effect.BREAK, "reach": 9.0, "magic": 1.0}),
				_attack("Divine Barrier", 20, [1.0], 1.5, 0.18, GOLD, "Barrier to allies near you; Perfect: bigger",
						{"magic": 1.0, "barrier": 0.10, "barrier_radius": 4.0, "perfect_barrier": 0.15, "perfect_barrier_radius": 5.5,
						"timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85]}),
			]
		"assassin":
			# Slower playheads than the Knight's: the timings are random, so the
			# eye needs a moment to find each box.
			list = [
				_attack("Stab", 10, [1.0], 0.8, 0.18, BLUE, "1.5x from behind; 3 Stabs grow a Mark",
						{"behind_mult": 1.5, "stab_marks": true, "random_timing": true}),
				_attack("Shadowstep", 20, [1.0], 1.1, 0.18, VIOLET, "Teleport behind; 1.5x if from the front",
						{"teleport_behind": true, "front_mult": 1.5, "marked_any_range": true, "random_timing": true}),
				_attack("Backstab", 25, [1.0], 1.2, 0.18, RED, "2x + a Mark from behind; misses in front",
						{"behind_mult": 2.0, "front_miss": true, "marks_from_behind": 1, "random_timing": true}),
				_attack("Execute", 100, [1.0], 1.6, 0.2, GOLD, "4x from behind, +0.6x per Mark it spends; -15 AP per Mark",
						{"behind_mult": 4.0, "mark_bonus": 0.15, "mark_discount": 15, "min_cost": 40, "consume_marks": true, "random_timing": true}),
			]
		"monk":
			# Weak alone, built to chain. Punch and Kick aren't timed (every hit
			# lands by itself); heavy punches are Taps, heavy kicks Holds.
			# Headbutt restarts the bar when more moves follow it.
			list = [
				_attack("Punch", 5, [0.15, 0.15, 0.15], 0.3, 0.12, BLUE, "3 quick hits, no timing",
						{"timed": "none"}),
				_attack("Kick", 5, [0.25, 0.2], 0.3, 0.12, TEAL, "2 hits, no timing",
						{"timed": "none", "times": [0.55, 1.0]}),
				_attack("Heavy Punch", 20, [1.5], 1.0, 0.16, ORANGE, "Tap: cancels a turn about to strike",
						{"stun": true, "timing": TimingType.TAP, "taps": 4}),
				_attack("Heavy Kick", 20, [1.5], 1.0, 0.16, GREEN, "Hold: breaks Defense",
						{"effect": Effect.BREAK, "timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85]}),
				_attack("Headbutt", 30, [2.6], 1.0, 0.18, BROWN, "Big hit; moves after it start a fresh bar",
						{"bar_reset": true}),
			]
		_:
			list = [_attack("Attack", 10, [1.0], 0.55, 0.16, BLUE, "Basic attack")]
	if class_id == "mage":
		for move in list:
			move["timing"] = TimingType.CODE
			move["code"] = spell_code([move["name"]])
	for move in list:
		move["class"] = class_id  # (its damage type: magic_share)
	return list


## Arts: named attacks made from basic moves in a set order (Legend of
## Legaia style). When the moves on the combo bar spell a recipe, those
## blocks merge into the Art. An Art costs what its moves cost, but hits
## harder (+25-50%), and longer ones add effects. The bar reads left to
## right and always takes the longest recipe it can.
## Extra fields: recipe (move names in order), and "freeze" (seconds the
## enemy's timeline stops, like Guard Strike: once per enemy action, so it
## can't be chained into a lock).
static func arts(class_id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	match class_id:
		"knight":
			list = [
				_art(["Slash", "Slash"], "Double Slash", [1.10, 1.10], 0.9, 0.16, PURPLE, "Two quick hits"),
				_art(["Slash", "Thrust"], "Lunge", [2.6], 0.8, 0.15, TEAL, "Piercing lunge: ignores Defense",
						{"effect": Effect.PIERCE}),
				_art(["Guard Strike", "Slash"], "Shield Rush", [1.2, 1.2], 0.9, 0.16, GREEN, "Two hits; stops its timeline 1 s, draws its aggro",
						{"freeze": 1.0, "draws_aggro": true}),
				_art(["Guard Strike", "Guard Strike"], "Shield Wall", [1.5], 1.0, 0.16, GREEN,
						"Shield sweep around you: stops every enemy hit 0.5 s, draws their aggro, barrier to allies near you",
						{"area": Area.SELF_CIRCLE, "area_size": 3.0, "reach": 3.0, "draws_aggro": true, "freeze": 0.5,
						"barrier": 0.10, "barrier_radius": 3.0}),
				_art(["Thrust", "Thrust", "Slash"], "Smash", [4.8], 1.2, 0.18, ORANGE, "Heavy blow: Smash type. Breaks Defense; knocks back 4 m if it wasn't defending",
						{"kind": Skills.Kind.SMASH, "effect": Effect.BREAK, "knockback": 4.0, "knockback_unguarded": true}),
				_art(["Slash", "Slash", "Thrust", "Guard Strike"], "Crusader's Edge", [1.5, 1.5, 3.6], 1.8, 0.18, GOLD,
						"Finisher: breaks Defense, cancels its turn, knocks it back (you follow), draws its aggro",
						{"effect": Effect.BREAK, "stun": true, "knockback": 3.0, "follow": true, "times": [0.3, 0.55, 1.0], "finisher": true, "draws_aggro": true}),
			]
		"archer":
			list = [
				_art(["Shoot", "Shoot"], "Double Shot", [1.15, 1.15], 0.9, 0.16, PURPLE, "Two strong arrows"),
				_art(["Shoot", "Shoot", "Shoot"], "Triple Shot", [0.95, 0.95, 1.5], 1.4, 0.15, PURPLE, "3 arrows; the delayed last one ignores Defense",
						{"times": [0.2, 0.4, 1.0], "last_hit": {"effect": Effect.PIERCE}}),
				_art(["Shoot", "Power Draw"], "Piercing Arrow", [3.3], 1.5, 0.18, TEAL, "Hold: flies through every enemy in a line (75% after the first)",
						{"area": Area.LINE, "area_size": 1.2, "falloff": 0.75, "effect": Effect.PIERCE,
						"timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85]}),
				_art(["Exposing Shot", "Power Draw"], "Stunning Arrow", [3.1], 1.5, 0.18, GOLD, "Hold: cancels an attack about to strike",
						{"stun": true, "timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85]}),
				_art(["Power Draw", "Power Draw"], "Gale Shot", [4.2], 1.8, 0.2, TEAL, "Hold: breaks Defense, pushes back 4 m",
						{"effect": Effect.BREAK, "knockback": 4.0, "timing": TimingType.HOLD, "hold_start": 0.3, "times": [0.85]}),
				_art(["Exposing Shot", "Shoot", "Shoot", "Power Draw"], "Arrow Rain", [1.6, 1.6, 2.6], 1.8, 0.18, ORANGE,
						"Finisher: 3 volleys on a circle; breaks Defense, pins all it hits",
						{"area": Area.TARGET_CIRCLE, "area_size": 2.5, "effect": Effect.BREAK, "pin": true,
						"times": [0.3, 0.55, 1.0], "finisher": true}),
			]
		"mage":
			list = [
				# Order-free (any_order): Fire + Ice = Ice + Fire. Two or three of one
				# element strengthen its property; Energy twists the element it
				# joins (and those mixes don't push). See docs/battle-design.md.
				# -- Fire --
				_art(["Fire", "Fire"], "Fireball", [3.3], 1.5, 0.18, ORANGE, "Big blast on a circle at the target; Burn x2",
						{"reach": 5.0, "area": Area.TARGET_CIRCLE, "area_size": 2.2,
						"burn_stacks": 2}),
				_art(["Fire", "Fire", "Fire"], "Inferno", [0.6], 1.8, 0.2, RED,
						"Marks a 3 m circle that explodes 3 s later (enemies can walk out): her biggest area hit; Burn x3",
						{"reach": 5.0, "burn_stacks": 3,
						"delayed_blast": {"seconds": 3.0, "radius": 3.0, "hit": 6.0}}),
				# -- Ice --
				_art(["Ice", "Ice"], "Blizzard", [2.6], 1.5, 0.18, BLUE, "Wide circle, chills everyone hit",
						{"area": Area.TARGET_CIRCLE, "area_size": 3.0, "chill": true}),
				_art(["Ice", "Ice", "Ice"], "Ice Spear", [3.6], 1.8, 0.2, Color(0.55, 0.85, 1.0),
						"Freezes it 3 s and pushes its turn back; bosses only lose turn time (less each time)",
						{"reach": 5.0, "deep_freeze": 3.0, "turn_push": 15.0}),
				# -- Lightning --
				_art(["Lightning", "Lightning"], "Chain Lightning", [2.4], 1.0, 0.16, GOLD, "Jumps to 2 more enemies within 5 m; interrupts each",
						{"reach": 5.0, "chain": 2, "chain_range": 5.0, "chain_share": 0.75}),
				_art(["Lightning", "Lightning", "Lightning"], "Thunder", [0.9, 0.9, 2.0], 1.8, 0.16, GOLD,
						"3 strikes; the last stuns (bosses: a big Stagger fill instead)",
						{"reach": 5.0, "times": [0.3, 0.6, 1.0], "no_inherit": ["stun"],
						"last_hit": {"stun": true, "stun_not_bosses": true, "stagger_mult": 3.0}}),
				# -- Energy --
				_art(["Energy Blast", "Energy Blast"], "Arcane Barrage", [1.5], 1.4, 0.18, Color(0.75, 0.55, 1.0),
						"Code, then tap freely: each tap +12% (up to 12); pushes 4 m",
						{"reach": 5.0, "taps": 12, "surge": 0.12, "tap_start": 0.08, "knockback": 4.0}),
				_art(["Energy Blast", "Energy Blast", "Energy Blast"], "Arcane Overload", [2.8], 1.9, 0.2, VIOLET,
						"Code, then tap freely (+12%, up to 15): her biggest single hit, pushes 8 m, 20 AP back",
						{"reach": 5.0, "taps": 15, "surge": 0.12, "tap_start": 0.08, "knockback": 8.0,
						"ap_refund": 20.0}),
				# -- Energy + an element (no push) --
				_art(["Fire", "Energy Blast"], "Flare", [1.8], 1.2, 0.18, ORANGE,
						"Detonates every burning enemy: all its Burn left lands at once",
						{"reach": 5.0, "detonate_burns": true, "no_inherit": ["knockback", "burn", "burn_turns"]}),
				_art(["Ice", "Energy Blast"], "Shatter", [2.0], 1.2, 0.18, Color(0.55, 0.85, 1.0),
						"Frozen: 2.5x and the Freeze ends; Chilled: 1.6x; otherwise 0.6x",
						{"reach": 5.0, "shatter": [2.5, 1.6, 0.6], "no_inherit": ["knockback"]}),
				_art(["Lightning", "Energy Blast"], "Overcharge", [2.0], 1.0, 0.16, GOLD,
						"Interrupts even a boss that just shrugged one off (not its unstoppable moves); 3x Stagger fill",
						{"reach": 5.0, "ignore_cancel_lock": true, "stagger_mult": 3.0, "no_inherit": ["knockback"]}),
				# -- Two elements --
				_art(["Fire", "Ice"], "Steam Burst", [2.8], 1.3, 0.18, Color(0.85, 0.85, 0.95), "Focused blast (1.2 m), breaks Defense; burns and chills",
						{"area": Area.TARGET_CIRCLE, "area_size": 1.2, "effect": Effect.BREAK}),
				_art(["Fire", "Lightning"], "Plasma", [2.6], 1.1, 0.16, Color(1.0, 0.5, 0.75), "Burns it and interrupts its attack",
						{"reach": 5.0}),
				_art(["Ice", "Lightning"], "Static Frost", [2.2], 1.0, 0.16, Color(0.6, 0.9, 1.0),
						"Chills and interrupts; already Chilled: it freezes (bosses only lose turn time)",
						{"reach": 5.0, "freeze_if_chilled": {"deep_freeze": 2.0, "turn_push": 10.0}}),
				# -- Three elements --
				_art(["Fire", "Ice", "Lightning"], "Tri-Disaster", [3.6], 1.6, 0.18, Color(1.0, 0.75, 0.5),
						"Burn, Chill and an interrupt on everyone within 2.5 m of the target",
						{"reach": 5.0, "area": Area.TARGET_CIRCLE, "area_size": 2.5}),
				_art(["Fire", "Ice", "Energy Blast"], "Thermal Shock", [5.0], 1.5, 0.18, Color(0.9, 0.8, 1.0),
						"Breaks Defense: the heavy Defense-breaker (Steam Burst is the cheap one)",
						{"reach": 5.0, "effect": Effect.BREAK, "no_inherit": ["knockback"]}),
				_art(["Fire", "Lightning", "Energy Blast"], "Nova", [3.4], 1.4, 0.18, Color(1.0, 0.6, 0.9),
						"Blasts everything within 4 m of the Mage, burns and interrupts it all: her escape",
						{"area": Area.SELF_CIRCLE, "area_size": 4.0, "reach": 4.0, "no_inherit": ["knockback"]}),
				_art(["Ice", "Lightning", "Energy Blast"], "Stasis", [1.0], 1.4, 0.18, Color(0.7, 0.75, 1.0),
						"Every enemy's timeline stops 3 s; bosses only lose turn time (less each time)",
						{"area": Area.ALL, "reach": UNLIMITED, "stasis": 3.0, "turn_push": 8.0, "no_inherit": ["knockback", "stun"]}),
				# -- All four --
				_art(["Fire", "Ice", "Lightning", "Energy Blast"], "Meteor", [6.0], 1.9, 0.2, ORANGE,
						"Finisher: hits every enemy, breaks Defense, Smash type",
						{"area": Area.ALL, "reach": UNLIMITED, "effect": Effect.BREAK, "kind": Skills.Kind.SMASH,
						"finisher": true, "no_inherit": ["knockback", "stun"]}),
			]
		"assassin":
			# Execute is never part of a recipe: its Mark discount stays its own.
			# Multi-hit Arts keep random timings, one hit per stretch of the block.
			list = [
				_art(["Stab", "Stab"], "Twin Fangs", [1.1, 1.1], 1.4, 0.18, BLUE, "2 hits, 1.5x each from behind; both count as Stabs",
						{"behind_mult": 1.5, "stab_marks": true, "random_timing": true}),
				_art(["Shadowstep", "Stab"], "Ambush", [2.4], 1.2, 0.18, VIOLET, "Teleport behind, strike 1.5x, +1 Mark, kicks it 3 m away",
						{"teleport_behind": true, "behind_mult": 1.5, "marked_any_range": true, "random_timing": true, "knockback": 3.0,
						"last_hit": {"add_marks": 1}}),
				_art(["Shadowstep", "Shadowstep"], "Phantom Rush", [1.8, 1.8], 1.6, 0.18, PURPLE, "Teleport behind, 2 hits at 1.5x, +1 Mark",
						{"teleport_behind": true, "behind_mult": 1.5, "marked_any_range": true, "random_timing": true, "last_hit": {"add_marks": 1}}),
				_art(["Stab", "Backstab"], "Cutthroat", [1.3, 1.3], 1.6, 0.18, RED, "2 hits, 2x + a Mark each from behind; misses in front",
						{"behind_mult": 2.0, "front_miss": true, "marks_from_behind": 1, "random_timing": true}),
				_art(["Stab", "Shadowstep", "Stab"], "Thousand Cuts", [0.8, 0.8, 0.8, 0.8, 0.8, 0.8], 2.6, 0.16, GOLD,
						"Finisher: needs 2 Marks; teleport behind, 6 cuts at 1.5x, spends 2 Marks",
						{"teleport_behind": true, "behind_mult": 1.5, "marked_any_range": true, "random_timing": true,
						"needs_marks": 2, "spend_marks": 2, "finisher": true}),
			]
		"cleric":
			list = [
				_art(["Bash", "Holy Light"], "Smite", [2.4], 0.9, 0.16, Color(1.0, 0.95, 0.7), "Holy blow up close, breaks Defense, pushes 3 m",
						{"effect": Effect.BREAK, "knockback": 3.0}),
				_art(["Holy Light", "Holy Light"], "Judgment", [3.2], 1.3, 0.18, GOLD, "Long range circle, breaks Defense",
						{"effect": Effect.BREAK, "reach": 9.0, "area": Area.TARGET_CIRCLE, "area_size": 2.0}),
				_art(["Bash", "Divine Barrier"], "Blessed Strike", [2.2], 1.5, 0.18, GREEN, "Hold: heals allies near you 8% (Perfect 12%)",
						{"heal_allies": 0.08, "heal_radius": 4.0, "perfect_heal": 0.12,
						"timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85]}),
				_art(["Divine Barrier", "Divine Barrier"], "Sanctuary", [2.4], 1.7, 0.2, Color(0.55, 0.8, 1.0), "Hold: big barrier 20% in 6 m (Perfect 28% in 7.5 m)",
						{"barrier": 0.20, "barrier_radius": 6.0, "perfect_barrier": 0.28, "perfect_barrier_radius": 7.5,
						"timing": TimingType.HOLD, "hold_start": 0.3, "times": [0.85]}),
				_art(["Bash", "Holy Light", "Bash", "Divine Barrier"], "Divine Judgment", [1.2, 1.2, 2.6], 1.8, 0.18, GOLD,
						"Finisher: breaks Defense; whole party healed 15% + 10% barrier",
						{"effect": Effect.BREAK, "heal_allies": 0.15, "heal_radius": UNLIMITED,
						"barrier": 0.10, "barrier_radius": UNLIMITED, "times": [0.3, 0.55, 1.0], "finisher": true}),
			]
		"monk":
			# Build, then cash out: every climb Art (Knee Smash, Triple Rush,
			# Mountain Crusher) raises the Monk's bar one step (30 -> 50 -> 80
			# -> 100); he picks the one that fits the turn. Played all Perfect,
			# an Art leaves a token another one uses up (+10% damage each), and
			# reaching the top all Perfect earns Crowd Cheer. Tortoise Special
			# (needs Crowd Cheer) spends the climb. Bigger climb Arts hit
			# harder per AP than Knee Smash, on top of their effects.
			list = [
				_art(["Punch", "Punch"], "Palm Strike", [1.0], 1.0, 0.16, BLUE, "Tap: Perfect: grants Triple (for Triple Rush)",
						{"timing": TimingType.TAP, "taps": 3, "grants": {"Triple": 1}}),
				_art(["Kick", "Kick"], "Flash Kick", [1.0], 1.0, 0.16, TEAL, "Hold: pushes 3 m (you follow); Perfect: grants Mountain (for Mountain Crusher)",
						{"timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85], "grants": {"Mountain": 1}, "knockback": 3.0, "follow": true}),
				_art(["Kick", "Heavy Kick"], "Knee Smash", [2.5], 1.0, 0.16, GREEN, "Hold: climbs a step; Perfect: grants Rush",
						{"timing": TimingType.HOLD, "hold_start": 0.35, "times": [0.85], "grants": {"Rush": 1}, "climb": true}),
				_art(["Punch", "Punch", "Kick", "Heavy Kick"], "Triple Rush", [0.6, 0.6, 3.2], 1.0, 0.16, PURPLE,
						"Hold: breaks Defense; climbs a step; uses Triple + Rush; Perfect: Crusher",
						{"effect": Effect.PIERCE, "timing": TimingType.HOLD, "hold_start": 0.5, "times": [0.15, 0.3, 0.9],
						"contains": ["Palm Strike", "Knee Smash"], "recipe_text": "Palm Strike + Knee Smash",
						"consumes": ["Triple", "Rush"], "grants": {"Crusher": 1}, "climb": true}),
				_art(["Heavy Punch", "Kick", "Kick", "Kick", "Heavy Kick"], "Mountain Crusher",
						[0.9, 0.5, 0.5, 4.4], 1.0, 0.16, ORANGE,
						"Tap: hits all around; climbs a step; uses Mountain + Crusher; Perfect: Triple",
						{"area": Area.TARGET_CIRCLE, "area_size": 2.5, "timing": TimingType.TAP, "taps": 6, "tap_start": 0.6,
						"times": [0.15, 0.32, 0.48, 0.92],
						"contains": ["Flash Kick", "Knee Smash"], "recipe_text": "Heavy Punch + Flash Kick + Knee Smash",
						"consumes": ["Mountain", "Crusher"], "grants": {"Triple": 1}, "climb": true}),
				_art(["Heavy Punch", "Heavy Kick", "Headbutt"], "Tortoise Special", [0.8, 0.8, 1.25], 1.0, 0.2, GOLD,
						"Finisher (needs Crowd Cheer): then tap as fast as you can, no limit; spends the climb; 1.5x at bar 80, 2.5x at 100",
						{"effect": Effect.BREAK, "times": [0.15, 0.3, 1.0], "bar_reset": true, "finisher": true,
						"timing": TimingType.TAP, "taps": 30, "surge": 0.04, "surge_uncapped": true, "tap_start": 0.4,
						"consumes": ["Crowd Cheer"], "needs_token": "Crowd Cheer", "cashout": [[80.0, 1.5], [100.0, 2.5]],
						"recipe_text": "Heavy Punch + Heavy Kick + Headbutt"}),
			]
	_inherit(list, attacks(class_id))
	if class_id == "mage":
		for art in list:
			art["any_order"] = true  # the elements combine in any order
			# The code shown in the list follows the recipe; on the bar it
			# follows the bar's order (see battle_arena._parse_combo).
			art["timing"] = TimingType.CODE
			art["code"] = spell_code(art["recipe"])
	for art in list:
		art["class"] = class_id  # (its damage type: magic_share)
	return list


## A Mage spell's code: one direction per element, in this order.
static func spell_code(elements: Array) -> Array:
	var code := []
	for element in elements:
		if ELEMENT_DIRS.has(element):
			code.append(ELEMENT_DIRS[element])
	return code


## What an Art takes on from the moves it's made of: their on-hit effects.
## The strongest effect wins (Break > Pierce), numbers take the larger value,
## flags add up. Shape, reach, timing and class mechanics (marks, flurry,
## Monk timing, teleports) stay the Art's own.
const INHERITED_MAX := ["freeze", "expose", "burn", "burn_turns", "knockback", "rally", "front_mult"]
const INHERITED_FLAGS := ["stun", "draws_aggro", "chill", "stab_marks"]


static func _inherit(list: Array[Dictionary], basics: Array[Dictionary]) -> void:
	var by_name := {}
	for move in basics:
		by_name[move["name"]] = move
	for art in list:
		var skip: Array = art.get("no_inherit", [])
		for part_name in art["recipe"]:
			var part: Dictionary = by_name.get(part_name, {})
			if part.is_empty():
				continue
			art["effect"] = maxi(int(art.get("effect", Effect.NONE)), int(part.get("effect", Effect.NONE)))
			for key in INHERITED_MAX:
				if part.has(key) and not skip.has(key):
					art[key] = maxf(float(art.get(key, 0.0)), float(part[key]))
			for key in INHERITED_FLAGS:
				if part.get(key, false) and not skip.has(key):
					art[key] = true
			if float(part.get("barrier", 0.0)) > float(art.get("barrier", 0.0)):
				art["barrier"] = part["barrier"]
				art["barrier_radius"] = maxf(float(art.get("barrier_radius", 0.0)), float(part["barrier_radius"]))
				if part.has("perfect_barrier") and int(art.get("timing", 0)) == int(part.get("timing", 0)):
					# Same timing (a Hold): its Perfect barrier comes along too.
					art["perfect_barrier"] = part["perfect_barrier"]
					art["perfect_barrier_radius"] = part["perfect_barrier_radius"]
		if art.has("burn_turns"):
			art["burn_turns"] = int(art["burn_turns"])


## How much of a move's damage is magic (Thiago, 6 Dec): 0 pure physical
## (Strength, cut by Defence), 1 pure magic (Magic, cut by Resistance), in
## between mixed. What makes contact decides it: steel, fists, arrows,
## bodies are physical; energy, elements, light are magic. A move's own
## "magic" if it has one; an Art: the average of its moves; anything with an
## element, and the Mage's spells, magic; the rest physical (the Knight, the
## Archer's arrows, the Assassin, the Monk, the Cleric's Bash).
static func magic_share(class_id: String, move: Dictionary) -> float:
	if move.has("magic"):
		return clampf(float(move["magic"]), 0.0, 1.0)
	if move.has("element") or class_id == "mage":
		return 1.0
	if move.has("recipe"):
		var by_name := {}
		for m in attacks(class_id):
			by_name[m["name"]] = m
		if class_id == "knight":
			var catalog := _knight_story_catalog()
			for k: String in catalog:
				by_name[k] = catalog[k]
		var total := 0.0
		var parts := 0
		for part in move["recipe"]:
			if by_name.has(part):
				total += magic_share(class_id, by_name[part])
				parts += 1
		return total / parts if parts > 0 else 0.0
	return 0.0


## "Physical", "Magical", or "Mixed: 70% physical, 30% magic".
static func damage_type(share: float) -> String:
	if share <= 0.001:
		return "Physical"
	if share >= 0.999:
		return "Magical"
	return "Mixed: %d%% physical, %d%% magic" % [roundi((1.0 - share) * 100.0), roundi(share * 100.0)]


static func _art(recipe: Array, art_name: String, hits: Array, duration: float, window: float,
		color: Color, desc: String, extra: Dictionary = {}) -> Dictionary:
	var art := _attack(art_name, 0, hits, duration, window, color, desc, extra)
	art["recipe"] = recipe
	return art


## A fighter's Abilities: their class's, plus any the Skill Paths gave them
## (SkillPaths.equip: "extra_skills").
static func skills_of(fighter: Combatant) -> Array[Dictionary]:
	var list := skills(fighter.class_id)
	for skill_name in fighter.get_meta("extra_skills", []):
		var extra := path_skill(String(skill_name))
		if not extra.is_empty():
			list.append(extra)
	# Skill Paths that change an Ability (Thiago, 7 Dec).
	for k in list.size():
		var skill := list[k]
		match String(skill["name"]):
			"Brace":
				if SkillPaths.has(fighter, "guardians_poise"):
					skill = skill.duplicate()
					skill["cost"] = GUARDIANS_POISE_COST
			"Light Heal":
				if SkillPaths.has(fighter, "warm_hands"):
					skill = skill.duplicate()
					skill["heal"] = WARM_HANDS_HEAL
					skill["desc"] = "Heal %d%% of max HP" % roundi(WARM_HANDS_HEAL * 100.0)
			"Taunt":
				if SkillPaths.has(fighter, "watchful"):
					skill = skill.duplicate()
					skill["turns"] = int(skill["turns"]) + 1
					skill["desc"] = "Enemies nearby target you, %d turns; you guard allies near you" % int(skill["turns"])
			"Arcane Barrier":
				if SkillPaths.has(fighter, "quick_barrier") or SkillPaths.has(fighter, "reinforced_barrier"):
					skill = skill.duplicate()
					if SkillPaths.has(fighter, "quick_barrier"):
						skill["cost"] = 15
						skill["desc"] = "Ignore the next hit and gain +1 Focus charge"
					if SkillPaths.has(fighter, "reinforced_barrier"):
						skill["desc"] = "Ignore the next 2 hits"
			"Teleport":
				if SkillPaths.has(fighter, "phase_step") or SkillPaths.has(fighter, "wide_relay"):
					skill = skill.duplicate()
					if SkillPaths.has(fighter, "phase_step"):
						skill["cost"] = 15
					var r_tp := 11 if SkillPaths.has(fighter, "wide_relay") else 8
					if SkillPaths.has(fighter, "wide_relay"):
						skill["range"] = 11.0
					skill["desc"] = "Blink to a spot within %d m, or next to any ally (Tab)" % r_tp
			"Enchant":
				if SkillPaths.has(fighter, "cheap_enchant") or SkillPaths.has(fighter, "long_enchant"):
					skill = skill.duplicate()
					if SkillPaths.has(fighter, "cheap_enchant"):
						skill["cost"] = 15
					if SkillPaths.has(fighter, "long_enchant"):
						skill["turns"] = int(skill.get("turns", 2)) + 1
						skill["desc"] = "Pick an element (W/S/A/D): allies carry it for %d of her turns" % int(skill["turns"])
			"Aegis Shell":
				if SkillPaths.has(fighter, "aegis_shell_plus"):
					skill = skill.duplicate()
					skill["shield"] = 0.22
					skill["desc"] = "Ward dome: allies within 5 m get a 22% max-HP shield that stays until broken"
			"Pensé Bridge":
				if SkillPaths.has(fighter, "wide_relay") or SkillPaths.has(fighter, "siphon_relay"):
					skill = skill.duplicate()
					var r_br := "10 m" if SkillPaths.has(fighter, "wide_relay") else "6 m"
					if SkillPaths.has(fighter, "wide_relay"):
						skill["radius"] = 10.0
					var extra_br := "; heals 12% HP and clears 1 ailment" if SkillPaths.has(fighter, "siphon_relay") else ""
					skill["desc"] = "Allies within %s get +15 AP next turn and +1 Enchant turn%s" % [r_br, extra_br]
		list[k] = skill
	return list
## Guardian's Poise: Brace's cost. Warm Hands: Light Heal's share.
const GUARDIANS_POISE_COST := 10
const WARM_HANDS_HEAL := 0.25


## The Abilities the Skill Paths give (Thiago, 5 Dec). Only Rampart is
## reachable in the Prologue; the others are listed on the paths for later.
static func path_skill(skill_name: String) -> Dictionary:
	match skill_name:
		"Rampart":
			return _skill("Rampart", 35, Target.SELF, BLUE, "Plant your shield: allies behind you take 30% less damage, 2 turns", {"turns": 2})
		"Blade Oath":
			return _skill("Blade Oath", 30, Target.SELF, GOLD, "This turn, your next Art costs 10 AP less and can't be Countered")
		"Rally":
			return _skill("Rally", 30, Target.NONE, GREEN, "Allies within 6 m get 10 more AP on their next turn", {"radius": 6.0})
		"Prism Channel":
			return _skill("Prism Channel", 20, Target.SELF, GOLD, "Next Art can't be Countered; next combo deals +8% damage per Focus charge (up to +40%)")
		"Aegis Shell":
			return _skill("Aegis Shell", 35, Target.NONE, BLUE, "Ward dome: allies within 5 m get a 15% max-HP shield (2 turns)", {"radius": 5.0, "shield": 0.15})
		"Pensé Bridge":
			return _skill("Pensé Bridge", 30, Target.NONE, GREEN, "Allies within 6 m get +15 AP next turn and +1 Enchant turn", {"radius": 6.0})
	return {}


static func skills(class_id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	match class_id:
		"knight":
			list = [
				_skill("Light Heal", 25, Target.SELF, GREEN, "Heal 20% of max HP", {"heal": 0.2}),
				_skill("Brace", 20, Target.SELF, TEAL, "Take 50% less damage, 2 turns", {"turns": 2}),
				_skill("Shield Bash", 30, Target.ENEMY, ORANGE, "Rush to an enemy; next turn 33% sooner", {"range": 9.0}),
				_skill("Taunt", 40, Target.NONE, RED, "Enemies nearby target you, 3 turns; you guard allies near you", {"radius": 6.0, "turns": 3}),
			]
		"archer":
			list = [
				_skill("Jump", 30, Target.POINT, TEAL, "Leap to a spot you choose", {"range": 8.0}),
				# Siphon Shot (replaced Riposte): she keeps herself up by hitting.
				_skill("Siphon Shot", 30, Target.ENEMY, GREEN, "Your hits on it heal you 3% (Perfect 6%), 3 turns",
						{"range": 6.0, "turns": 3, "siphon": 0.03}),
				_skill("True Sight", 40, Target.NONE, BLUE, "Allies' reach +25%; see enemy attacks early, 3 turns", {"turns": 3}),
				_skill("Agility", 60, Target.SELF, PURPLE, "+1 half-strength hit on every attack, 5 turns", {"turns": 5}),
			]
		"mage":
			list = [
				_skill("Arcane Barrier", 30, Target.SELF, BLUE, "Ignore the next hit"),
				# Enchant (replaces Concentrate): one element on every ally but her,
				# picked with a direction like her spell codes (choose_element).
				_skill("Enchant", 30, Target.NONE, GOLD, "Pick an element (W/S/A/D): every ally but her, 2 of her turns",
						{"choose_element": true, "turns": 2}),
				_skill("Teleport", 30, Target.POINT, PURPLE, "Blink to a spot within 8 m, or next to any ally (Tab)",
						{"range": 8.0, "ally_snap": true}),
			]
		"cleric":
			list = [
				_skill("Healing", 25, Target.ALLY, GREEN, "Heal 25% of the target's max HP", {"heal": 0.25}),
				_skill("Shielding", 40, Target.NONE, BLUE, "Shield of 15% max HP on all allies", {"shield": 0.15}),
				_skill("Haste", 40, Target.ALLY, TEAL, "Turns come 25% sooner, run +20%; 2 of their turns", {"turns": 2}),
				_skill("Full Cure", 60, Target.ALLY, GOLD, "Fully heal an ally", {"heal": 1.0}),
				# Lifeline: an escape that heals. She dashes out of whatever she
				# stands in, to an ally within 8 m, and both heal.
				_skill("Lifeline", 30, Target.OTHER_ALLY, GREEN, "Dash to an ally within 8 m; both heal 15% of max HP",
						{"range": 8.0, "heal": 0.15}),
			]
		"assassin":
			list = [
				_skill("Hook", 20, Target.ENEMY, ORANGE, "Stop its move, pull it in; uses its Marks",
						{"range": 6.0, "pull": 2.0}),
				_skill("Death Sentence", 40, Target.ENEMY, VIOLET, "Put 3 Marks on an enemy", {"range": 6.0, "marks": 3}),
				_skill("Shadow Cloak", 50, Target.ENEMY, BLUE, "Its Marks become a shield (10% max HP each)",
						{"range": UNLIMITED, "needs_marks": true, "shield": 0.10}),
				_skill("Vanish", 25, Target.SELF, PURPLE, "Enemies lose track of you until you attack", {"turns": 2}),
			]
		"monk":
			list = [
				_skill("Provoke", 20, Target.ENEMY, RED, "One enemy targets you, 1 turn; each Parry: +1 Rush",
						{"range": 6.0, "turns": 1}),
				_skill("Suplex", 20, Target.SELF, GOLD, "Counter stance for 4 s: throw the attacker, +1 Mountain",
						{"seconds": 4.0}),
				_skill("Deep Breath", 30, Target.SELF, GREEN, "Heal 20%; get back the last step you lost",
						{"heal": 0.2}),
			]
	return list


static func _attack(move_name: String, cost: int, hits: Array, duration: float, window: float,
		color: Color, desc: String, extra: Dictionary = {}) -> Dictionary:
	var move := {
		"name": move_name, "cost": cost, "hits": hits, "duration": duration, "window": window,
		"color": color, "desc": desc, "kind": Skills.Kind.ATTACK, "effect": Effect.NONE,
		"area": Area.SINGLE, "area_size": 0.0, "reach": -1.0, "falloff": 1.0, "knockback": 0.0,
		"stun": false, "barrier": 0.0, "barrier_radius": 0.0,
		"timing": TimingType.PRESS, "hold_start": 0.35, "taps": 0, "tap_start": 0.12,
	}
	move.merge(extra, true)
	return move


static func _skill(skill_name: String, cost: int, target: int, color: Color, desc: String,
		extra: Dictionary = {}) -> Dictionary:
	var skill := {"name": skill_name, "cost": cost, "target": target, "color": color, "desc": desc,
			"range": 0.0, "turns": 0}
	skill.merge(extra, true)
	return skill
