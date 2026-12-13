class_name IntroCutscene
extends Cutscene
## The Prologue's opening (Thiago's script, docs/prologue-design.md):
## narrated by an older Wyr over eight shots, from the Architects' world to
## the bus carrying Wyr and the soldiers to the mine; then, in the bus,
## Wyr meets Albert and Merlowe (with one Yes/No answer), the camp comes
## into view, the Captain gives the orders, and the field opens in the
## Outskirts.

const SCENE := "res://scenes/cutscene/intro.tscn"

## The narration, shot by shot (kept here so tests and the doc can check
## it).
const LINES := [
	"Many, many ages ago, lived a civilization that ruled the whole world. Haidran. Our world.",
	"However, just as the day turns into night, the whole world went silent, and none of that gilded civilization lived to tell the tale.",
	"All that's left of it are what we could dig up: old relics, machines and underground ruins, which led to many advances in technology.",
	"We owe a lot to the Architects, as we called them, for lack of a better name. Our lives have been significantly improved by what they left for us to glean. However...",
	"This also led to a lot of conflict over who controls those bountiful sites of technological marvel. Wars have risen, entire Empires have laid waste to one another.",
	"And yet, some would thrive off this. Treasure Hunters, they would call themselves. Who would delve into these ruins, in hopes of riches. Many would never return, for these ruins always demand a price, paid in blood.",
	"Those ruins were also how I ended up involved with the past. And the future of our land...",
]

## The bus scene (Thiago's dialogue, wording tidied): [speaker, line,
## the speaker's expression (Face; neutral if left out)].
## Speakers are named once they've introduced themselves.
const BUS := [
	["Arcanist", "So... any idea how much we'll get paid for this?"],
	["Physician", "No idea, but if they're mobilizing this many troops... it must be quite serious out there.", "worried"],
	["Arcanist", "Yeah... Hey, what's the deal with this one here? I thought this was just a quiet survey, not a whole platoon."],
	["Physician", "We don't know who, or what, is inside, so they sent reinforcements."],
	["Arcanist", "One extra pair of hands to help, I guess. So, what's your name?", "happy"],
	["Knight", "It's Wyr."],
	["Albert", "It's nice to meet you, Wyr. I'm Albert, and this is-", "happy"],
	["Merlowe", "Merlowe. I assume you've been briefed on what sort of mission this is, right?"],
]
## Wyr's answer, and what follows each.
const BRIEFED := ["Yes.", "No."]
const BRIEFED_YES := [
	["Merlowe", "Good. You were one of the best in your class, from what the Captain told us. We're in good hands. I just hope we don't run into too much resistance down there.", "happy"],
]
const BRIEFED_NO := [
	["Merlowe", "Then I'll keep it short. You're to escort us into the ruins beneath the mine, so we can investigate what's down there.", "stern"],
	["Albert", "People have gone missing in there, apparently. Treasure hunters, mostly... but still.", "worried"],
	["Merlowe", "So keep your eyes open. I'd rather we all walk back out of there.", "worried"],
]
const BUS_AFTER := [
	["Albert", "They've been digging there for ages. I'm surprised the whole thing hasn't caved in.", "worried"],
	["Merlowe", "Let's hope that if it DOES cave in, we're outside.", "happy"],
	["Albert", "I think we're almost there. Look!", "surprised"],
]
const ORDERS := [
	["Merlowe", "Well, I guess this is our stop. Oh, the Captain is coming this way.", "surprised"],
	["Captain", "Listen up. We are approaching Geldast's Coal Mines. Everyone knows their assignments. Dismissed!", "stern"],
	["Captain", "Wait.", "stern"],
	["Captain", "You three. Yours is a much more sensitive and dangerous mission.", "stern"],
	["Captain", "Investigate and report anything unusual. If you meet resistance down there, use *non-lethal* methods if possible. We are to bring in anyone inside for questioning. King's orders.", "stern"],
	["Albert & Merlowe", "Yes, sir!"],
	["Captain", "As for you... please, keep them safe. They're more than capable of handling themselves, but we don't know what's down there. If you must, *tell them to back out*. Their safety is paramount.", "worried"],
	["Captain", "Good. If you need anything, you may come back to camp to *restock*. May the Gods protect you.", "happy"],
]
const VOICE_OF := {"Arcanist": "albert", "Albert": "albert", "Physician": "merlowe", "Merlowe": "merlowe",
		"Knight": "wyr", "Wyr": "wyr", "Captain": "captain", "Albert & Merlowe": "albert"}
const SHOTS := 10
## The camp's grass (the room's floor colour).
const GRASS := Color(0.3, 0.36, 0.25)

## Which shot is on (tests and screenshots).
var shot := 0
## Wyr's answer in the bus (0 yes, 1 no; -1 before it).
var answer := -1
## Every line said in the bus scenes, [speaker, line] (tests).
var said: Array = []
## Start from this shot (1-10; recording and tests).
static var start_at := 1


## New Game: the opening, then the field.
static func start(tree: SceneTree) -> void:
	# The camp is where they rest and restock (it never respawns enemies).
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldScene.start_room = FieldScene.OUTSKIRTS
	FieldScene.start_entry = FieldScene.OUTSKIRTS_ENTRY
	FieldScene.start_party = FieldScene.PROLOGUE_PARTY
	tree.change_scene_to_file(SCENE)


func _ready() -> void:
	next_scene = FieldScene.SCENE
	super._ready()


func _exit_tree() -> void:
	OutskirtsDecor.arrival = false  # the field's camp is the settled one


## Inside the transport: only its engine and the road (no music; Thiago).
var engine: AudioStreamPlayer = null


func run() -> void:
	var shots := [_shot1, _shot2, _shot3, _shot4, _shot5, _shot6, _shot7, _shot8, _shot9, _shot10]
	# The opening's music (Town Theme, cynicmusic) until the transport.
	Footsteps.ground = "dirt"
	if start_at <= 7:
		Sfx.music("opening")
	for i in range(clampi(start_at, 1, SHOTS) - 1, SHOTS):
		await shots[i].call()
		if skipped:
			return


## 1. The world from high above, the old cities lit.
func _shot1() -> void:
	shot = 1
	show_set(IntroSets.city_lights())
	set_light(Color(0.048, 0.068, 0.122), Color(0.56, 0.64, 0.85), 1.05, Color(0.84, 0.90, 1.0), 0.95, Vector3(-55, 25, 0), Color(0.048, 0.068, 0.122), 0.0024)
	move_camera(Vector3(48, 92, 145), Vector3(-8, 8, -55), Vector3(-34, 66, 72), Vector3(-6, 6, -90), 22.0)
	await wait(0.6)
	await fade_in(2.0)
	await narrate(LINES[0])
	await _cut()
	if skipped:
		return


## 2. A field over the old world: wrecks and a road under the grass.
func _shot2() -> void:
	shot = 2
	show_set(IntroSets.wreck_field())
	set_light(Color(0.58, 0.61, 0.62), Color(0.55, 0.57, 0.56), 0.45, Color(0.95, 0.9, 0.8), 0.75, Vector3(-35, 40, 0), Color(0.56, 0.59, 0.6), 0.012)
	move_camera(Vector3(-28, 4.5, 20), Vector3(-16, 1.0, 0), Vector3(22, 4.0, 18), Vector3(26, 1.0, -2), 18.0)
	await fade_in()
	await narrate(LINES[1])
	await _cut()
	if skipped:
		return


## 3. Digging into a fallen apartment block, down to a steel door.
func _shot3() -> void:
	shot = 3
	show_set(IntroSets.dig_site())
	set_light(Color(0.56, 0.58, 0.6), Color(0.55, 0.55, 0.55), 0.45, Color(0.95, 0.9, 0.8), 0.75, Vector3(-40, -30, 0), Color(0.56, 0.58, 0.6), 0.01)
	move_camera(Vector3(11, 6.5, 15), Vector3(0, 1.0, -1), Vector3(5.5, 3.6, 8.5), Vector3(1.2, 0.2, 1.0), 16.0)
	await fade_in()
	await narrate(LINES[2])
	await _cut()
	if skipped:
		return


## 4. A town of the old world's leftovers, at dusk.
func _shot4() -> void:
	shot = 4
	var town := IntroSets.scrap_city()
	show_set(town)
	set_light(Color(0.34, 0.31, 0.38), Color(0.48, 0.43, 0.46), 0.5, Color(1.0, 0.72, 0.5), 0.8, Vector3(-18, -60, 0), Color(0.36, 0.32, 0.38), 0.01)
	for i in town.get_meta("walkers").size():
		var who: Combatant = town.get_meta("walkers")[i]
		Actor.walk(who, who.position + Vector3(0, 0, -6.0 if i % 2 == 0 else 6.0), 7.0 + i)
	move_camera(Vector3(1.5, 2.2, 26), Vector3(1, 2.5, 4), Vector3(-5, 10, 12), Vector3(6, 8.0, -12), 18.0)
	await fade_in()
	await narrate(LINES[3])
	await _cut()
	if skipped:
		return


## 5. Two armies charge; as they meet, black.
func _shot5() -> void:
	shot = 5
	var war := IntroSets.armies()
	show_set(war)
	set_light(Color(0.5, 0.5, 0.52), Color(0.5, 0.5, 0.52), 0.45, Color(0.95, 0.9, 0.85), 0.75, Vector3(-30, 70, 0), Color(0.5, 0.5, 0.5), 0.01)
	move_camera(Vector3(-52, 4.0, 15), Vector3(-42, 1.0, 0), Vector3(-2, 4.5, 17), Vector3(0, 1.0, 0), 7.5)
	var charge := _charge(war)
	await fade_in(0.5)
	# The fade to black comes as they meet, while the line goes on.
	_fade_when_met(war)
	await narrate(LINES[4])
	charge.kill()
	await _cut()
	if skipped:
		return


## 6. Three treasure hunters prying open an elevator.
func _shot6() -> void:
	shot = 6
	var lift := IntroSets.elevator()
	show_set(lift)
	set_light(Color(0.04, 0.04, 0.05), Color(0.35, 0.35, 0.4), 0.35, Color(0.6, 0.65, 0.75), 0.25, Vector3(-70, 10, 0))
	_guard_looks(lift.get_meta("guard"))
	move_camera(Vector3(7, 2.8, 6), Vector3(0, 1.4, -4), Vector3(3.5, 2.0, 4.0), Vector3(-0.2, 1.4, -4.2), 16.0)
	await fade_in()
	await narrate(LINES[5])
	await _cut()
	if skipped:
		return


## 7. A long pause; the tread bus on the broken highway.
func _shot7() -> void:
	shot = 7
	var road := IntroSets.highway()
	show_set(road)
	set_light(Color(0.58, 0.62, 0.66), Color(0.55, 0.57, 0.58), 0.45, Color(0.95, 0.9, 0.82), 0.75, Vector3(-30, 60, 0), Color(0.58, 0.62, 0.66), 0.008)
	var bus: Node3D = road.get_node("Bus")
	var drive := create_tween()
	drive.tween_property(bus, "position:z", -25.0, 16.0)
	move_camera(Vector3(16, 6, 60), Vector3(0, 1.5, 48), Vector3(4.2, 2.6, -14), Vector3(0, 2.4, -24), 14.0, Tween.EASE_IN)
	await fade_in(1.2)
	await wait(1.6)
	await narrate(LINES[6])
	await fade_out(0.9)
	drive.kill()
	if skipped:
		return


## 8. Inside: the soldiers, and the three at the back.
func _shot8() -> void:
	shot = 8
	ui.clear()
	_inside_the_transport()
	var inside := IntroSets.bus_inside()
	show_set(inside)
	_bus_light()
	_sway(inside)
	var albert: Combatant = inside.get_node("Albert")
	var merlowe: Combatant = inside.get_node("Merlowe")
	var wyr: Combatant = inside.get_node("Wyr")
	move_camera(Vector3(-0.3, 1.9, -5.0), Vector3(0, 1.3, 0), Vector3(-0.25, 1.65, 0.3), Vector3(0, 1.1, 4.0), 8.0)
	await fade_in(0.8)
	await wait(6.0)
	# Closer on the three at the back.
	move_camera(Vector3(0.05, 1.7, 1.5), Vector3(0, 1.2, 4.0), Vector3(-0.05, 1.65, 1.75), Vector3(0, 1.2, 4.0), 30.0)
	await _lines(inside, BUS.slice(0, 2))
	_turn(albert, wyr.position)
	await _lines(inside, BUS.slice(2, 5))
	_turn(merlowe, wyr.position)
	await _lines(inside, BUS.slice(5))
	if skipped:
		return
	answer = await ask(PackedStringArray(BRIEFED))
	await _lines(inside, BRIEFED_YES if answer == 0 else BRIEFED_NO)
	_turn(albert, merlowe.position)
	await _lines(inside, BUS_AFTER.slice(0, 2))
	Actor.gesture(wyr, Actor.NOD)
	await wait(1.0)
	_turn(albert, Vector3(-1.4, 0, 3.0))  # out of the window
	await _lines(inside, BUS_AFTER.slice(2))
	await _cut()


## 9. Outside: the transport rolls up the track into the camp outside
## Geldast's Coal Mines; the soldiers are still hauling the barracks in.
func _shot9() -> void:
	shot = 9
	ui.clear()
	OutskirtsDecor.arrival = true
	var camp := (load(FieldScene.OUTSKIRTS) as PackedScene).instantiate() as Node3D
	camp.name = "CampArrival"
	show_set(camp)
	set_light(Color(0.56, 0.6, 0.62), Color(0.8, 0.8, 0.78), 0.75, Color(1.0, 0.94, 0.84), 1.0, Vector3(-48, 35, 0))
	# Grass on past the room's edge (the camera starts out behind the bus).
	Props.box(camp, Vector3(140, 0.1, 140), Vector3(0, -0.08, 0), GRASS)
	var bus := IntroSets._bus(camp)
	bus.name = "Bus"
	bus.position = Vector3(8.6, 0.1, 21.0)
	var drive := bus.create_tween()
	drive.tween_property(bus, "position:z", 12.5, 9.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	move_camera(Vector3(4.5, 3.2, 31.0), Vector3(8.6, 2.0, 16.0), Vector3(-3.0, 9.5, 24.0), Vector3(1.0, 0.5, -4.0), 9.5)
	await fade_in(0.8)
	await wait(8.6)
	await _cut()
	OutskirtsDecor.arrival = false


## 10. Back inside, stopped: the Captain's orders; everyone gets off, and
## Wyr last.
func _shot10() -> void:
	shot = 10
	ui.clear()
	_inside_the_transport()
	OutskirtsDecor.arrival = false
	var inside := IntroSets.bus_inside()
	show_set(inside)
	_bus_light()
	var albert: Combatant = inside.get_node("Albert")
	var merlowe: Combatant = inside.get_node("Merlowe")
	var wyr: Combatant = inside.get_node("Wyr")
	var captain: Combatant = inside.get_node("Captain")
	camera_to(Vector3(0.05, 1.7, 1.5), Vector3(0, 1.2, 4.0))
	await fade_in(0.6)
	# The Captain steps in at the front.
	captain.visible = true
	Actor.walk(captain, Vector3(-0.08, 0, -4.6), 0.8)
	Actor._after(captain, 0.85, func(): Actor.turn_in_place(captain, PI))  # (round on the spot)
	await _lines(inside, ORDERS.slice(0, 1))
	# From the back, down the bus to him, calling everyone out.
	camera_to(Vector3(0.0, 2.2, 5.3), Vector3(0, 1.0, -3.0))
	await _lines(inside, ORDERS.slice(1, 2))
	# Everyone gets off by the door in the middle, the nearest first.
	var extras: Array = inside.get_meta("extras").duplicate()
	extras.sort_custom(func(a: Node3D, b: Node3D): return absf(a.position.z - IntroSets.DOOR_Z) < absf(b.position.z - IntroSets.DOOR_Z))
	for i in extras.size():
		var k: Node3D = extras[i]
		_walk_out(k, [Vector3(-0.08, 0, k.position.z), Vector3(-0.08, 0, IntroSets.DOOR_Z), IntroSets.DOOR_OUT], 2.0, 0.3 + i * 0.3)
	var waited := 0.0
	while waited < 10.0 and not skipped and extras.any(func(k): return is_instance_valid(k) and k.visible):
		await get_tree().create_timer(0.2).timeout
		waited += 0.2
	# The three go to follow; the Captain raises a hand and they stop.
	var moving := [Actor.walk(albert, Vector3(-0.35, 0, 3.55), 0.9), Actor.walk(merlowe, Vector3(0.35, 0, 3.5), 0.9),
			Actor.walk(wyr, Vector3(0, 0, 3.0), 0.9)]
	await wait(0.4)
	Actor.gesture(captain, Actor.HALT)
	for t in moving:
		if t and t.is_valid():
			t.kill()
	for c in [albert, merlowe, wyr]:
		if c.anim:
			c.anim.speed_override = 0.0
	_feel(inside, "Wyr", "surprised")  # one of Wyr's few clear looks
	await _lines(inside, ORDERS.slice(2, 3))
	# He comes down the aisle to them.
	_feel(inside, "Wyr", "neutral")
	move_camera(Vector3(0.9, 1.9, 4.9), Vector3(0, 1.4, -2.0), Vector3(0.6, 1.95, 5.0), Vector3(-0.08, 1.6, 2.0), 3.4)
	await _await_tween(Actor.walk(captain, Vector3(-0.08, 0, 2.0), 3.4))
	Actor.turn_in_place(captain, PI)
	for c in [albert, merlowe, wyr]:
		_turn(c, captain.position)
	# Over Wyr's shoulder, up at the Captain.
	camera_to(Vector3(0.3, 2.0, 4.8), Vector3(-0.08, 1.6, 1.9))
	await _lines(inside, ORDERS.slice(3, 5))
	await _lines(inside, ORDERS.slice(5, 6))
	Actor.gesture(albert, Actor.SALUTE)
	Actor.gesture(merlowe, Actor.SALUTE)
	await wait(1.2)
	# The Captain steps aside to let them by; out by the door.
	_await_tween(Actor.walk(captain, Vector3(0.42, 0, 2.0), 0.6))
	Actor._after(captain, 0.65, func(): Actor.turn_in_place(captain, deg_to_rad(-160)))
	var out := [Vector3(-0.25, 0, 2.2), Vector3(-0.08, 0, IntroSets.DOOR_Z), IntroSets.DOOR_OUT]
	_walk_out(albert, out, 1.5, 0.0)
	_walk_out(merlowe, [Vector3(0.0, 0, 2.9)] + out, 1.5, 0.7)
	await wait(2.2)
	camera_to(Vector3(1.15, 1.7, 5.0), Vector3(0.15, 1.45, 2.4))
	# He turns a little to his right, to Wyr, for "As for you..." (he was
	# still facing the camera. Thiago, 23 Nov).
	_turn(captain, wyr.position)
	await _lines(inside, ORDERS.slice(6, 7))
	Actor.gesture(wyr, Actor.SALUTE)
	await wait(1.7)
	await _lines(inside, ORDERS.slice(7))
	_walk_out(wyr, out, 1.6, 0.0)
	await wait(2.2)
	await fade_out(1.0)


## The bus's own light.
## The music fades out; the engine and the road's rumble take over (and
## footsteps on its metal floor).
func _inside_the_transport() -> void:
	Sfx.stop_music()
	Footsteps.ground = "metal"
	if engine:
		return
	engine = AudioStreamPlayer.new()
	engine.stream = Ambience.bus_loop()
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	engine.volume_db = -12.0 + linear_to_db(maxf(percent, 0.01) / 100.0)
	add_child(engine)
	engine.play()


func _bus_light() -> void:
	set_light(Color(0.05, 0.05, 0.05), Color(0.55, 0.52, 0.48), 0.5, Color(0.9, 0.9, 0.85), 0.35, Vector3(-60, 90, 0))


## Says lines in turn: whoever speaks makes a small gesture and shows the
## line's expression; everyone else turns their head to look at them.
func _lines(inside: Node3D, lines: Array) -> void:
	for l in lines:
		if skipped:
			return
		var who := String(l[0])
		said.append(l)
		var node_name := {"Arcanist": "Albert", "Physician": "Merlowe", "Knight": "Wyr", "Albert & Merlowe": "Albert"}.get(who, who) as String
		var speaker := inside.get_node_or_null(node_name) as Combatant
		if speaker:
			speaker.set_meta(IdlePoses.STILL, true)  # (no fidgets once they've a part: Thiago, 8 Dec)
			if who == "Albert & Merlowe":
				inside.get_node("Merlowe").set_meta(IdlePoses.STILL, true)
			if who != "Knight" and who != "Wyr":
				Actor.gesture(speaker, Actor.TALK)
				if who == "Albert & Merlowe":
					Actor.gesture(inside.get_node("Merlowe"), Actor.TALK)
			var face := Face.of(speaker)
			if face:
				face.show_expression(String(l[2]) if l.size() > 2 else "neutral")
				face.look_ahead()
			_all_look_at(inside, speaker)
		await say(String(l[1]), who, VOICE_OF.get(who, "default"))


## Everyone on the set (who can see them) turns their head to someone.
func _all_look_at(inside: Node3D, who: Combatant) -> void:
	var at := who.global_position + Vector3(0, 1.5 * who.scale.y, 0)
	for c in inside.get_children():
		if c is Combatant and c != who and (c as Combatant).visible:
			var face := Face.of(c)
			if face:
				face.look_at_point(at)


## Shows an expression on someone in the set.
func _feel(inside: Node3D, who: String, expression: String) -> void:
	var c := inside.get_node_or_null(who) as Combatant
	if c and Face.of(c):
		Face.of(c).show_expression(expression)


## Turns someone to face a point.
func _turn(c: Combatant, at: Vector3) -> void:
	var d := at - c.position
	Actor.turn_in_place(c, atan2(-d.x, -d.z))


## Walks someone through points (after a delay) and out of sight.
func _walk_out(c: Combatant, points: Array, speed: float, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if not is_instance_valid(c):
		return
	# Up off the bench / letting go of the pole first.
	if c.has_meta("seated"):
		Actor.sit(c, false)
		await get_tree().create_timer(0.35).timeout
	Actor.hold_pole(c, false)
	for p in points:
		if not is_instance_valid(c) or not c.is_inside_tree():
			return
		var to: Vector3 = p
		await _await_tween(Actor.walk(c, to, maxf(c.position.distance_to(to) / speed, 0.05)))
	if is_instance_valid(c):
		c.visible = false


func _await_tween(t: Tween) -> void:
	if t and t.is_valid() and t.is_running():
		await t.finished


## Black between shots.
func _cut() -> void:
	await fade_out(0.7)
	ui.clear()


## The two armies run at each other (riders faster).
func _charge(war: Node3D) -> Tween:
	var tween := create_tween().set_parallel(true)
	for m in war.get_meta("movers"):
		var who: Node3D = m[0]
		var speed: float = m[1]
		var dir := -signf(who.position.x)
		var to := who.position + Vector3(dir * speed * 9.0, 0, 0)
		if who is Combatant and (who as Combatant).anim:
			(who as Combatant).anim.speed_override = speed
		tween.tween_property(who, "position", to, 9.0)
	return tween


## Fades to black when the front riders meet.
func _fade_when_met(war: Node3D) -> void:
	while not skipped and is_inside_tree() and is_instance_valid(war) and war.is_inside_tree():
		var left := -INF
		var right := INF
		for m in war.get_meta("movers"):
			var x: float = (m[0] as Node3D).position.x
			if x < 0.0:
				left = maxf(left, x)
			else:
				right = minf(right, x)
		if right - left < 7.0:
			break
		await get_tree().process_frame
	if is_instance_valid(war) and war.is_inside_tree():
		fade_out(0.5)


## The guard looks one way, then the other.
func _guard_looks(kob: Combatant) -> void:
	var tween := kob.create_tween().set_loops()
	tween.tween_property(kob, "rotation:y", deg_to_rad(110), 1.6).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.2)
	tween.tween_property(kob, "rotation:y", deg_to_rad(190), 1.6).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.2)


## The bus rocks gently on its treads.
func _sway(inside: Node3D) -> void:
	var tween := inside.create_tween().set_loops()  # stops with the set
	tween.tween_property(inside, "rotation_degrees:z", 0.6, 1.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(inside, "rotation_degrees:z", -0.6, 1.3).set_trans(Tween.TRANS_SINE)
