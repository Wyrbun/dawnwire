class_name GuardBaseDecor
extends Node3D
## The Geldast Royal Guard Base (Thiago, 9 Dec): through the town's east
## gate. A yard inside its own scrap wall: the command post (the Captain),
## the barracks (an old half-round hangar; inside is its own room), the
## Training Grounds (a ring of tyres, dummies of tyres and car seats,
## recruits drilling, Sergeant Brask, who trained Wyr and goes over the
## fighting again on request), a flagpole, off-duty Guards with a word or
## two (drafts, Thiago reviews them as he meets them).

const HALF_X := 16.0
const HALF_Z := 14.0
const ENTRY := Vector3(-14.0, 0, 0)
const POST_AT := Vector3(-9.0, 0, -10.0)
const CAPTAIN_AT := Vector3(-9.0, 0, -7.2)
const HANGAR_AT := Vector3(6.0, 0, -9.5)
const HANGAR_LEN := 14.0
const HANGAR_R := 4.2
const RING_AT := Vector3(7.0, 0, 6.0)
const RING_R := 4.0
const BRASK_AT := Vector3(2.4, 0, 4.4)

const EARTH := Color(0.42, 0.37, 0.3)
const SHEET := Color(0.44, 0.45, 0.44)
const HANGAR := Color(0.5, 0.5, 0.47)
const WOOD := Color(0.42, 0.31, 0.19)
const TYRE := Color(0.13, 0.13, 0.14)

## A sword drill: raised, cut down and forward, back to guard.
const DRILL := {"len": 1.2, "impact": 0.55, "keys": [
	[0.35, {"ArmR": Vector3(-150, 0, -10), "ForearmR": Vector3(-40, 0, 0), "lean": Vector3(-6, 0, 0), "LegL": Vector3(-14, 0, 0)}],
	[0.55, {"ArmR": Vector3(-55, 0, -6), "ForearmR": Vector3(-10, 0, 0), "lean": Vector3(14, 0, 0), "step": Vector3(0, -0.03, -0.08),
			"LegL": Vector3(-24, 0, 0), "LegR": Vector3(12, 0, 0)}],
	[0.95, {"ArmR": Vector3(-40, 0, -6), "ForearmR": Vector3(-30, 0, 0)}],
]}

var field: FieldScene = null
var nav: FieldNav
var people := {}


func _ready() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).music = "round_select"
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	_ground(rng)
	_walls(rng)
	_command_post()
	_hangar()
	_training_grounds(rng)
	_yard_things(rng)
	_people()
	_build_nav.call_deferred()


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


func _ground(rng: RandomNumberGenerator) -> void:
	Props.box(self, Vector3(HALF_X * 2 + 20, 0.4, HALF_Z * 2 + 20), Vector3(0, -0.21, 0), EARTH)
	# A packed path from the gate to the post and the hangar; the yard
	# itself trampled bare.
	Props.box(self, Vector3(HALF_X * 2 - 2, 0.04, 3.0), Vector3(0, 0.02, 0), EARTH.darkened(0.12))
	Props.box(self, Vector3(3.0, 0.04, 8.0), Vector3(-9.0, 0.026, -4.0), EARTH.darkened(0.12))
	Props.box(self, Vector3(3.0, 0.04, 4.5), Vector3(6.0, 0.026, -3.0), EARTH.darkened(0.12))
	for i in 14:
		var p := Vector3(rng.randf_range(-HALF_X + 2, HALF_X - 2), 0, rng.randf_range(-HALF_Z + 2, HALF_Z - 2))
		if absf(p.z) < 2.5 or p.distance_to(RING_AT) < RING_R + 1.0:
			continue
		Props.grass(self, p, Vector2(1.4, 1.4), 3, rng)


## The base's own wall: sheet and posts, the gate back to the town on the
## west, the Kingdom's banners over it.
func _walls(rng: RandomNumberGenerator) -> void:
	for side in 4:
		var along_x := side % 2 == 0
		var half := HALF_X if along_x else HALF_Z
		var off := HALF_Z if along_x else HALF_X
		var sgn := -1.0 if side < 2 else 1.0
		var x := -half
		while x < half:
			var piece := rng.randf_range(2.0, 3.2)
			var mid := x + piece / 2.0
			var gate := side == 1 and absf(mid) < 2.4
			if not gate:
				var h := rng.randf_range(3.0, 3.8)
				var col := SHEET.lerp(Props.RUST, rng.randf() * 0.5).darkened(rng.randf() * 0.15)
				var at := Vector3(mid, h / 2.0, sgn * off) if along_x else Vector3(sgn * off, h / 2.0, mid)
				Props.tbox(self, Vector3(piece, h, 0.3) if along_x else Vector3(0.3, h, piece), at, col, "corrugated", Vector3.ZERO, true)
			x += piece
		for k in 6:
			var px := -half + 2.5 + k * ((half * 2.0 - 5.0) / 5.0)
			if side == 1 and absf(px) < 3.0:
				continue
			var pat := Vector3(px, 2.0, sgn * (off - 0.22)) if along_x else Vector3(sgn * (off - 0.22), 2.0, px)
			Props.box(self, Vector3(0.22, 4.0, 0.22), pat, Props.STEEL_DARK)
	for sz in [-2.6, 2.6]:
		Props.box(self, Vector3(0.5, 4.8, 0.5), Vector3(-HALF_X, 2.4, sz), Props.STEEL_DARK)
		Props.box(self, Vector3(0.06, 2.2, 0.9), Vector3(-HALF_X + 0.3, 3.3, sz), Npc.KINGDOM_BLUE.darkened(0.35))
		Props.box(self, Vector3(0.08, 0.3, 0.3), Vector3(-HALF_X + 0.33, 3.55, sz), Npc.GOLD, Vector3(45, 0, 0))
	Props.box(self, Vector3(0.6, 0.5, 5.8), Vector3(-HALF_X, 4.7, 0), Props.STEEL_DARK)
	_solid(Vector3(HALF_X * 2, 3, 0.6), Vector3(0, 1.5, -HALF_Z)).add_to_group("bounds")
	_solid(Vector3(HALF_X * 2, 3, 0.6), Vector3(0, 1.5, HALF_Z)).add_to_group("bounds")
	_solid(Vector3(0.6, 3, HALF_Z * 2), Vector3(HALF_X, 1.5, 0)).add_to_group("bounds")
	for sz in [-1.0, 1.0]:
		_solid(Vector3(0.6, 3, HALF_Z - 2.4), Vector3(-HALF_X, 1.5, sz * (HALF_Z + 2.4) / 2.0)).add_to_group("bounds")


## The command post: a container office with a window and a flag, a desk
## of maps outside under an awning.
func _command_post() -> void:
	var p := Props.node(self, POST_AT, 0)
	p.name = "CommandPost"
	Props.tbox(p, Vector3(6.0, 2.6, 2.5), Vector3(0, 1.3, -0.6), Npc.KINGDOM_RED.darkened(0.15), "corrugated", Vector3.ZERO, true, true)
	Props.box(p, Vector3(6.14, 0.16, 2.64), Vector3(0, 2.62, -0.6), Npc.KINGDOM_RED.darkened(0.32))
	for k in 9:
		Props.box(p, Vector3(0.06, 2.5, 2.56), Vector3(-2.8 + k * 0.7, 1.3, -0.6), Npc.KINGDOM_RED.darkened(0.3))
	Props.box(p, Vector3(1.34, 0.94, 0.08), Vector3(1.4, 1.7, 0.64), Props.STEEL_DARK)
	Props.box(p, Vector3(1.18, 0.78, 0.06), Vector3(1.4, 1.7, 0.67), Props.WINDOW)
	Props.tbox(p, Vector3(0.9, 2.0, 0.08), Vector3(-1.4, 1.0, 0.66), WOOD.darkened(0.2), "wood", Vector3.ZERO, false, true)
	Props.tbox(p, Vector3(6.4, 0.08, 2.2), Vector3(0, 2.7, 1.4), Props.CLOTH.darkened(0.1), "cloth", Vector3(-10, 0, 0), false, true)
	for sx in [-3.0, 3.0]:
		Props.box(p, Vector3(0.1, 2.6, 0.1), Vector3(sx, 1.3, 2.4), WOOD)
	# The desk, maps on it.
	Props.box(p, Vector3(1.8, 0.08, 0.9), Vector3(0.6, 0.85, 1.6), WOOD)
	for sx in [-0.8, 0.8]:
		Props.box(p, Vector3(0.08, 0.85, 0.8), Vector3(0.6 + sx, 0.42, 1.6), WOOD.darkened(0.2))
	Props.box(p, Vector3(0.7, 0.01, 0.5), Vector3(0.3, 0.9, 1.6), Color(0.78, 0.72, 0.58), Vector3(0, 12, 0))
	Props.box(p, Vector3(0.5, 0.01, 0.4), Vector3(1.0, 0.905, 1.5), Color(0.72, 0.68, 0.56), Vector3(0, -8, 0))
	_solid(Vector3(6.2, 2.8, 2.7), POST_AT + Vector3(0, 1.4, -0.6))
	_solid(Vector3(1.9, 1.0, 1.0), POST_AT + Vector3(0.6, 0.5, 1.6))


## The barracks: an old half-round hangar of ribbed sheet, its end walls
## patched, a door in the middle of its long side (the way in is its own
## room).
func _hangar() -> void:
	var h := Props.node(self, HANGAR_AT, 0)
	h.name = "Barracks"
	Props.tcyl(h, HANGAR_R, HANGAR_R, HANGAR_LEN, Vector3(0, 0, 0), HANGAR, "corrugated", Vector3(0, 0, 90), 14, true)
	for k in 8:
		Props.cyl(h, HANGAR_R + 0.05, HANGAR_R + 0.05, 0.12, Vector3(-HANGAR_LEN / 2.0 + 1.0 + k * 1.7, 0, 0), HANGAR.darkened(0.2), Vector3(0, 0, 90), 14)
	# Round end caps matching the hangar's arch, plus a few rusted roof patches.
	for sx in [-1.0, 1.0]:
		Props.cyl(h, HANGAR_R - 0.02, HANGAR_R - 0.02, 0.14, Vector3(sx * HANGAR_LEN / 2.0, 0, 0), SHEET.darkened(0.12), Vector3(0, 0, 90), 14)
	for px in [-4.4, 3.6]:
		Props.box(h, Vector3(2.4, 1.4, 0.08), Vector3(px, 2.65, 3.25), Props.RUST.lerp(SHEET, 0.35), Vector3(-38, 0, 0))
	# Vestibule frame built out from the curved arch so the door, awning and lamp are grounded.
	Props.box(h, Vector3(2.2, 2.65, 1.25), Vector3(0, 1.32, HANGAR_R - 0.55), SHEET.darkened(0.18))
	Props.box(h, Vector3(1.6, 2.4, 0.12), Vector3(0, 1.2, HANGAR_R + 0.08), WOOD.darkened(0.25))
	Props.box(h, Vector3(2.4, 0.2, 1.55), Vector3(0, 2.7, HANGAR_R - 0.45), Props.STEEL_DARK)
	Props.box(h, Vector3(2.4, 0.12, 1.2), Vector3(0, 0.06, HANGAR_R + 0.6), WOOD)
	Props.box(h, Vector3(0.1, 0.25, 0.18), Vector3(0, 2.9, HANGAR_R + 0.12), Props.STEEL_DARK)
	Props.glow(h, Vector3(0.3, 0.18, 0.1), Vector3(0, 2.9, HANGAR_R + 0.24), Props.LAMP)
	# Windows seated flush on the curved side (radius 4.2 at y=1.8 -> z=3.79, tilt -25 deg).
	for k in 4:
		if k != 1 and k != 2:
			Props.box(h, Vector3(1.06, 0.74, 0.1), Vector3(-5.0 + k * 3.3, 1.8, 3.8), Props.STEEL_DARK, Vector3(-25, 0, 0))
			var win := Props.glow(h, Vector3(0.9, 0.6, 0.06), Vector3(-5.0 + k * 3.3, 1.8, 3.85), Props.LAMP.darkened(0.3))
			win.rotation_degrees = Vector3(-25, 0, 0)
	_solid(Vector3(HANGAR_LEN, HANGAR_R, HANGAR_R * 2.0 - 0.4), HANGAR_AT + Vector3(0, HANGAR_R / 2.0, 0))


## The Training Grounds: a ring of half-buried tyres, dummies (tyres
## stacked on posts, car seats for shoulders), a rack of wooden swords.
func _training_grounds(rng: RandomNumberGenerator) -> void:
	for k in 22:
		var a := k * TAU / 22.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.35:
			continue  # (the way in, on the west)
		var at := RING_AT + Vector3(cos(a), 0, sin(a)) * RING_R
		Props.cyl(self, 0.38, 0.38, 0.26, at + Vector3(0, 0.25, 0), TYRE, Vector3(90, rad_to_deg(-a) + 90.0, 0), 10)
	Props.cyl(self, RING_R - 0.2, RING_R - 0.2, 0.03, RING_AT + Vector3(0, 0.015, 0), EARTH.lightened(0.06), Vector3.ZERO, 16)
	for z in [1.8, 4.6, 7.4, 10.2]:
		var d := Props.node(self, Vector3(13.0, 0, z), -90)
		Props.box(d, Vector3(0.14, 1.6, 0.14), Vector3(0, 0.8, 0), WOOD.darkened(0.2))
		for j in 2:
			Props.cyl(d, 0.3, 0.3, 0.22, Vector3(0, 0.9 + j * 0.26, 0), TYRE, Vector3.ZERO, 10)
		Props.box(d, Vector3(0.75, 0.5, 0.3), Vector3(0, 1.55, 0), Color(0.36, 0.3, 0.28))
		Props.ball(d, 0.17, Vector3(0, 1.95, 0), Color(0.6, 0.52, 0.38), 6)
		_solid(Vector3(0.7, 2.0, 0.7), Vector3(13.0, 1.0, z))
	var rack := Props.node(self, Vector3(2.2, 0, 9.6), 90)
	for sx in [-0.92, 0.92]:
		Props.box(rack, Vector3(0.1, 1.15, 0.12), Vector3(sx, 0.575, 0), WOOD.darkened(0.2))
		Props.box(rack, Vector3(0.1, 0.08, 0.48), Vector3(sx, 0.04, 0), WOOD.darkened(0.25))
	Props.box(rack, Vector3(2.0, 0.1, 0.3), Vector3(0, 1.0, 0), WOOD)
	Props.box(rack, Vector3(2.0, 0.1, 0.3), Vector3(0, 0.3, 0), WOOD)
	for k in 6:
		Props.box(rack, Vector3(0.06, 1.0, 0.05), Vector3(-0.8 + k * 0.32, 0.75, 0.08), WOOD.lightened(0.15), Vector3(0, 0, rng.randf_range(-4, 4)))
	_solid(Vector3(0.5, 1.2, 2.1), Vector3(2.2, 0.6, 9.6))


func _yard_things(rng: RandomNumberGenerator) -> void:
	# The flagpole, the Kingdom's flag.
	Props.cyl(self, 0.08, 0.1, 8.0, Vector3(-3.0, 4.0, -4.6), Props.STEEL, Vector3.ZERO, 8)
	Props.box(self, Vector3(1.6, 1.0, 0.04), Vector3(-2.15, 7.3, -4.6), Npc.KINGDOM_BLUE.darkened(0.3))
	Props.box(self, Vector3(0.36, 0.36, 0.05), Vector3(-2.15, 7.3, -4.6), Npc.GOLD, Vector3(0, 0, 45))
	_solid(Vector3(0.4, 3, 0.4), Vector3(-3.0, 1.5, -4.6))
	# A fire barrel, crates to sit on, lamps.
	var fire := Vector3(-6.0, 0, 6.5)
	Props.cyl(self, 0.35, 0.35, 0.9, fire + Vector3(0, 0.45, 0), Props.RUST_DARK, Vector3.ZERO, 10)
	Props.glow(self, Vector3(0.45, 0.2, 0.45), fire + Vector3(0, 0.95, 0), Color(1.0, 0.55, 0.25))
	Props.light(self, fire + Vector3(0, 1.4, 0), Color(1.0, 0.6, 0.3), 1.0, 5.0)
	_solid(Vector3(0.8, 1.0, 0.8), fire + Vector3(0, 0.5, 0))
	for c in [Vector3(-7.4, 0, 5.6), Vector3(-4.8, 0, 7.6)]:
		Props.box(self, Vector3(0.6, 0.45, 0.5), c + Vector3(0, 0.22, 0), WOOD, Vector3(0, rng.randf_range(0, 40), 0))
	for at in [Vector3(-12.0, 0, -2.2), Vector3(-1.0, 0, -6.6), Vector3(10.0, 0, -2.6), Vector3(0.6, 0, 11.0)]:
		Props.lantern(self, at, 2.6)
		_solid(Vector3(0.3, 2.6, 0.3), at + Vector3(0, 1.3, 0))
	# Supply crates by the post.
	for k in 5:
		Props.box(self, Vector3(0.9, 0.8, 0.9), Vector3(-13.2 + (k % 3) * 1.0, 0.4 + (k / 3) * 0.8, -11.6), WOOD.darkened(0.1 * (k % 2)))
	_solid(Vector3(3.0, 1.6, 1.0), Vector3(-12.2, 0.8, -11.6))


func _people() -> void:
	people["captain"] = _person(CAPTAIN_AT, 180.0, Cast.CAPTAIN)
	people["brask"] = _person(BRASK_AT, -60.0, Cast.BRASK)
	# Recruits drilling in the ring, in pairs; a soldier at each dummy.
	var n := 0
	for pair in [[Vector3(6.0, 0, 5.0), Vector3(7.6, 0, 5.0)], [Vector3(6.4, 0, 7.6), Vector3(8.0, 0, 7.6)]]:
		for k in 2:
			var c := _person(pair[k], -90.0 if k == 0 else 90.0, Npc.soldier_look(500 + n, {"hat": "helmet"}))
			Actor.loop_sequence(c, DRILL, 1.6 + 0.2 * k, {}, 0.3 * n)
			people["recruit%d" % n] = c
			n += 1
	for z in [4.6, 10.2]:
		var c := _person(Vector3(12.1, 0, z), -90.0, Npc.soldier_look(520 + n, {"hat": "none"}))
		Actor.loop_sequence(c, DRILL, 1.4, {}, 0.5 * n)
		people["recruit%d" % n] = c
		n += 1
	# Off duty, by the fire barrel, and one watching the drill.
	people["offduty0"] = _person(Vector3(-7.2, 0, 6.6), 60.0, Npc.soldier_look(540, {"hat": "none"}))
	people["offduty1"] = _person(Vector3(-5.0, 0, 7.4), 220.0, Npc.soldier_look(541, {"hat": "none"}))
	people["offduty2"] = _person(Vector3(1.6, 0, 2.0), -100.0, Npc.soldier_look(542, {"hat": "helmet"}))
	# A sentry at the gate.
	people["sentry"] = _person(Vector3(-14.4, 0, -3.4), -90.0, Npc.soldier_look(543, {"tool": "spear"}))


func _person(at: Vector3, yaw_deg: float, look: Dictionary) -> Combatant:
	var c := Npc.make(self, look, at, deg_to_rad(yaw_deg))
	var post := CSGCylinder3D.new()
	post.radius = 0.4
	post.height = 1.8
	post.position = Vector3(0, 0.9, 0)
	post.use_collision = true
	post.visible = false
	c.add_child(post)
	return c


func _build_nav() -> void:
	var spots: Array = []
	for k in people:
		spots.append((people[k] as Node3D).global_position)
	nav = FieldNav.build(get_parent() if get_parent() is Node3D else self, Rect2(-HALF_X, -HALF_Z, HALF_X * 2, HALF_Z * 2), spots)


# --- On the field --------------------------------------------------------------------

func field_enter(f: FieldScene) -> void:
	field = f
	for k in ["captain", "brask", "offduty0", "offduty1", "offduty2", "sentry"]:
		(people[k] as Node).add_to_group("talkable")
	people["captain"].name = "Captain"
	people["brask"].name = "Brask"
	var cap: Combatant = people["captain"]
	cap.set_meta("on_talk", func(ff: FieldScene):
		if not FieldState.flag("base_captain_talked"):
			FieldState.set_flag("base_captain_talked")
			await ff.say("Captain", "Keeper now, is it. It suits you better than gate duty did.", "captain", cap)
			await ff.say("Captain", "The pair from the road are in the barracks. They've been telling the road story to anyone who'll sit still.", "captain", cap)
		else:
			await ff.say("Captain", "Go on, soldier. The Fields won't walk themselves.", "captain", cap, "stern"))
	var brask: Combatant = people["brask"]
	brask.set_meta("on_talk", func(ff: FieldScene):
		await drill_sergeant(ff, brask))
	_lines(people["offduty0"], "Guard", "Harbor duty's the worst of it. Osk has half the Guard down there and nobody's saying why.", "soldier")
	_lines(people["offduty1"], "Guard", "Wages come out of the mines' Marks. Some months the mines pay late. Some months so do we.", "soldier2")
	_lines(people["offduty2"], "Guard", "Brask had me running the yard till sundown. Again. I think he likes me.", "soldier2")
	_lines(people["sentry"], "Sentry", "Royal Guard Base. You're one of ours, go on through.", "soldier")


func _lines(c: Combatant, who: String, line: String, voice: String) -> void:
	c.set_meta("on_talk", func(ff: FieldScene):
		await ff.say(who, line, voice, c))


# --- Sergeant Brask ---------------------------------------------------------------------

## What Brask goes over (Thiago, 9 Dec: the drill sergeant's tips), in his
## words; [topic, lines]. Keys named as the player has them (Keybinds).
const TIPS := [
	["The timeline", [
		"The bar up top's the timeline. Everyone's icon slides along it at their own speed: ours above, theirs below.",
		"At COM, the gold mark, you choose. At ACT, the end, it happens. And the orange stretch, CAST? That's where they get ready to hit you. Watch it."]],
	["Your turn", [
		"At COM: Attack, and pick who. You don't need to be close yet, just close by ACT, or the turn's wasted. TOO FAR, they'll shout. I'll shout louder.",
		"Wait skips the turn, costs nothing, and brings your next one round sooner. Each party turn adds 30 AP to the pool. Spend it at ACT, on the combo bar."]],
	["Timed hits", [
		"While the combo plays, a playhead sweeps the bar. Press {confirm} as it enters a hit's box: a Perfect, half again the damage.",
		"Press wrong and the chain ends, and all your AP goes with it. In doubt, don't press. A skipped hit's still a hit."]],
	["Arts", [
		"Put the right moves in the right order and they become an Art. Hits harder than its parts. Slash, Slash: Double Slash. You'll find the rest yourself.",
		"Once you've found one, press {swap} on the combo bar for the Arts list, and the whole thing goes on in one go."]],
	["Reading the enemy", [
		"When they start a skill, its area shows on the ground, grey, \"???\". Later it's named, in colour. It lands at their ACT.",
		"Be out of that area when it lands. Or don't, and we'll talk about Parrying."]],
	["Parry and Defend", [
		"When a strike comes for you, a ring shrinks onto you. Press {parry} as it turns gold. No damage, they're knocked back, and your AP grows.",
		"{defend} Defends: costs 10 AP, you still take some, but it comes back on them next turn. Not against a Smash. Parry those, or move."]],
	["The skill triangle", [
		"Attack beats Smash: it interrupts it. Smash breaks Defense. Defense blocks Attack. And Counter catches whatever hits it.",
		"Works both ways. Picking moves, the ones that answer what they're doing get a green tag. Read it."]],
	["Max AP", [
		"AP's shared and comes back over time. Every Perfect and every Parry raises the most you can hold, for the rest of the fight.",
		"More AP, faster refill, longer combos. So time your hits. That's the whole trick, recruit."]],
]

## Tests: the topics heard.
var heard: Array = []


## Brask: a greeting, then the topics one at a time till Wyr's done.
func drill_sergeant(f: FieldScene, brask: Combatant) -> void:
	if not FieldState.flag("base_brask_met"):
		FieldState.set_flag("base_brask_met")
		await f.say("Sergeant Brask", "Wyr! Still in one piece. Good. I heard the King made you something fancy. Doesn't matter in my yard.", "brask", brask, "happy")
	await f.say("Sergeant Brask", "What do you want to go over?", "brask", brask)
	while true:
		var rows := PackedStringArray()
		for t in TIPS:
			rows.append(String(t[0]))
		rows.append("That's all, Sergeant")
		var pick: int = await f.talk_ui.choose(rows)
		if pick >= TIPS.size():
			await f.say("Sergeant Brask", "Then off with you. And keep your guard up!", "brask", brask, "stern")
			return
		heard.append(String(TIPS[pick][0]))
		for line in TIPS[pick][1]:
			await f.say("Sergeant Brask", Keybinds.fill(String(line)), "brask", brask)
		await f.say("Sergeant Brask", "Anything else?", "brask", brask)
