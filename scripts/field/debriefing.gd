class_name Debriefing
extends Node
## The end of the Prologue (Thiago, 8 Dec; the approved script is
## claude/prologue-debriefing-script.md in the project): the morning after
## the camp night. Wyr walks to the Captain's fuselage and tells it all
## again, from the start, while the memory panels (DebriefPanels) slide in
## over the scene; holds out the bracer to show him Aurora's core; asks him what they want to know
## (each question once, or "That's all"); then the transport comes and they
## ride for Geldast. End card.
##
## Runs on the camp's decor (OutskirtsDecor adds it on entering with the
## flag "prologue_morning"); the camp at night walks Wyr to the tent and
## sets that flag. Sets "prologue_over" at the end.

## The soldiers' tent nearest the fire: where Wyr turns in (in front of its
## opening, facing it).
const TENT_DOOR := Vector3(-7.0, 0, 5.1)
## Dawn: cold and grey.
const DAWN_SKY := Color(0.5, 0.54, 0.58)
const DAWN_AMBIENT := Color(0.62, 0.66, 0.74)
const DAWN_SUN := Color(0.86, 0.88, 0.96)

## The transport coming in (the way it left in the opening, backwards, so
## it parks facing east, its door toward the camp): [where, yaw degrees].
const BUS_IN := [[Vector3(8.6, 0.1, 32.0), 0.0], [Vector3(8.6, 0.1, 18.8), 0.0], [Vector3(7.8, 0.1, 17.0), 35.0],
	[Vector3(6.0, 0.1, 16.2), 82.0], [Vector3(3.2, 0.1, 15.9), 70.0], [Vector3(1.4, 0.1, 15.0), 30.0],
	[Vector3(0.8, 0.1, 13.2), -20.0], [Vector3(1.6, 0.1, 11.4), -60.0], [Vector3(3.6, 0.1, 10.6), -90.0],
	[Vector3(8.6, 0.1, 10.6), -90.0]]
## And out: on east, round, and out through the gate.
const BUS_OUT := [[Vector3(8.6, 0.1, 10.6), -90.0], [Vector3(11.4, 0.1, 10.6), -90.0], [Vector3(13.2, 0.1, 11.8), -140.0],
	[Vector3(13.6, 0.1, 13.8), -185.0], [Vector3(12.4, 0.1, 15.8), -215.0], [Vector3(10.0, 0.1, 17.6), -215.0],
	[Vector3(8.8, 0.1, 19.6), -185.0], [Vector3(8.6, 0.1, 34.0), -180.0]]
## The transport's door, parked (its left side, toward the camp).
const BUS_DOOR := Vector3(8.6, 0, 9.0)
## Where the scholars wait for it, packs at their feet.
const SCHOLARS_WAIT := [Vector3(6.2, 0, 7.4), Vector3(7.2, 0, 7.0)]

## The questions (each once). [speaker, line, expression]; "Wyr" and
## "Aurora" by name, the rest is the Captain.
const QUESTIONS := {
	"What are the ruins?": [
		["Captain", "Every kingdom on Haidran grew up around something the Architects left behind. Geldast grew up around a buried city we've never found the bottom of."],
		["Captain", "The mine's diggers broke into a piece of it two weeks ago. That's why we're here. Not for coal."],
		["Captain", "Most ruins are picked clean, or have nothing worth taking. The ones that still have power... those are the ones people don't come back from.", "stern"],
		["Aurora", "He's right to be careful. Not all of them are asleep."],
	],
	"Why were Albert and Merlowe with me?": [
		["Captain", "They're the Crown's scholars, from the Academy at Geldast. Every find of the Architects' work gets a pair of them, to judge what it is and what it's worth."],
		["Captain", "You were their escort. A light job, I thought. Watch two scholars poke at old walls for a week."],
		["Captain", "They wrote to the Academy last night. Pages of it. Mostly about you."],
		["Wyr", "...About me?", "surprised"],
		["Captain", "About a soldier who went back for them. Don't let it go to your head."],
	],
	"What is she? An Old Mind?": [
		["Captain", "I know what the records say, and the records say very little. That they speak. That they remember the world before."],
		["Captain", "That's why the Crown wants one. Whatever the Architects knew, she might still know it."],
		["Wyr", "She says parts of her memory are missing.", "worried"],
		["Captain", "Then the King and Queen will want to know where the rest of it went.", "stern"],
		["Aurora", "So would I."],
	],
}
const THATS_ALL := "That's all."

## The panels, in order, with Wyr's line for each and the Captain's face
## after it ("" none).
const TELLING := [
	["stairs", "Below the second floor there's a door that shouldn't be there. Behind it, ruins. Architects' ones. The lights still work.", "surprised"],
	["sorting", "Machines, still doing their jobs. Sorting things nobody's sent in a thousand years.", ""],
	["breach", "Then something bigger. It came through the wall and cornered us.", "stern"],
	["fall", "The floor gave out under us. The machine and I went down together. Albert and Merlowe got away.", ""],
	["light", "I couldn't move. Then someone spoke to me. A woman's voice. She called herself Aurora.", "surprised"],
	["down", "She helped me up. I fought it. It stopped.", ""],
]

## (Tests) The questions asked, in order; the panels shown.
var asked: Array = []
var shown: Array = []
## (Tests) Pick these answers in turn instead of asking (indexes into the
## list as it stands each time), and don't wait on the panels.
static var auto_picks: Array = []

var decor: OutskirtsDecor
var f: FieldScene
var inside: Node3D
var wyr: Combatant
var captain: Combatant
var panel_layer: CanvasLayer
var panels: Array = []
var engine: AudioStreamPlayer


func morning(d: OutskirtsDecor) -> void:
	decor = d
	f = d.field
	if f == null or not is_inside_tree():
		return
	FieldScene.music_hold = "none"
	Sfx.stop_music()
	await f.scene_begin()
	f._banner_left = 0.0
	_dawn()
	await _walk_over()
	if not is_inside_tree():
		return
	await _in_the_fuselage()
	if not is_inside_tree():
		return
	await _transport()


# --- The night, in the tent ------------------------------------------------------

## (Thiago, 8 Dec) Wyr in the soldiers' tent, two others asleep: they ask
## Aurora (in a whisper) whether she opened the Mysterious Door. Starts and
## ends on black.
static func in_the_tent(decor: OutskirtsDecor, f: FieldScene) -> void:
	var tree := decor.get_tree()
	var tent := DebriefSets.tent_inside(decor)
	var wyr := Actor.make(tent, DebriefPanels.KNIGHT, DebriefSets.WYR_SITS, deg_to_rad(90))
	wyr.name = "Wyr"
	FieldScene.wyr_gear(wyr)
	Actor.sheathe(wyr, true)
	await tree.process_frame
	await tree.process_frame
	Actor.sit(wyr, true, DebriefSets.SEAT)
	_tent_shot(f, tent, "wide")
	await f._fade_to(0.0)
	await tree.create_timer(0.8).timeout
	# A look down at the bracer first.
	if Face.of(wyr):
		Face.of(wyr).look_at_point(wyr.global_position + Vector3(0.3, 0.5, 0.1))
	await tree.create_timer(0.9).timeout
	if Face.of(wyr):
		Face.of(wyr).look_ahead()
	for l in TENT_TALK:
		_tent_shot(f, tent, String(l[3]) if (l as Array).size() > 3 else ("face" if l[0] == "Wyr" else "wide"))
		if l[0] == "Wyr":
			await f.say("Wyr", l[1], "wyr", wyr, l[2] if (l as Array).size() > 2 else "neutral")
		else:
			await f.say("Aurora", l[1], "aurora", null)
	_tent_shot(f, tent, "wide")
	# Wyr lies down; the lantern turned right down; fade.
	var light := tent.get_node("LanternLight") as OmniLight3D
	var dim := tent.create_tween()
	dim.tween_property(light, "light_energy", 0.15, 1.4)
	await tree.create_timer(0.9).timeout
	Actor.sit(wyr, false)
	wyr.position = DebriefSets.WYR_COT + Vector3(0, DebriefSets.COT_TOP + DebriefSets.LIE_LIFT, -0.85)
	wyr.rotation = Vector3(PI / 2.0, 0, 0)
	Actor.lie(wyr)
	await tree.create_timer(1.0).timeout
	await f._fade_to(1.0)
	f.talk_ui.clear()
	tent.queue_free()


## The tent's shots (Thiago, 8 Dec: nothing from the waist down where the
## legs would show through the cot): "wide", low behind Wyr's pillow (it
## hides the legs); "face", from the aisle in front, the head and shoulders
## only. [from, look] in the tent's space.
const TENT_SHOTS := {
	"wide": [Vector3(1.3, 1.0, -1.8), Vector3(0.7, 0.85, 0.5)],
	"face": [Vector3(-0.15, 1.42, 0.75), Vector3(0.9, 1.36, 0.3)],
}


static func _tent_shot(f: FieldScene, tent: Node3D, which: String) -> void:
	var s: Array = TENT_SHOTS[which]
	f.camera.hold_shot(tent.to_global(s[0]), tent.to_global(s[1]), 0.0)


## The lines in the tent (Thiago approved, 8 Dec). [speaker, line,
## expression, shot] (the shot: Wyr's lines on their face, Aurora's wide,
## unless given).
const TENT_TALK := [
	["Wyr", "Aurora. Are you awake?"],
	["Aurora", "I don't sleep. Not the way you do."],
	["Wyr", "The door in the mine. The one with no handle. Was that you?"],
	["Aurora", "...Yes."],
	["Wyr", "The hunters said they'd been trying it for a week.", "surprised"],
	["Aurora", "They had. I heard every attempt."],
	["Wyr", "Then why us?"],
	["Aurora", "I don't know, exactly. When you came, something told me I should let you in."],
	["Aurora", "I'd been alone in the dark for a long time. If someone was going to find me, I didn't want it to be someone who'd only want to sell what they found."],
	["Wyr", "And the machines? The big one nearly killed us.", "worried"],
	["Aurora", "I couldn't stop them. I could open a door, but I couldn't tell them anything. I could only watch."],
	["Aurora", "I'm sorry, Wyr.", "neutral", "face"],
	["Wyr", "...You got me back on my feet. That counts."],
	["Aurora", "Sleep. I'll keep watch. It seems to be what I'm good at."],
]


# --- Morning --------------------------------------------------------------------

## Cold and grey; the fire out, a thread of smoke; the night's people gone
## to their posts.
func _dawn() -> void:
	_dawn_light()
	if decor.fire_flame:
		decor.fire_flame.visible = false
	if decor.fire_light:
		decor.fire_light.light_energy = 0.0
	_smoke(Vector3(-4.6, 0.3, 1.6))


func _dawn_light() -> void:
	f._env.background_color = DAWN_SKY
	f._env.ambient_light_color = DAWN_AMBIENT
	f._env.ambient_light_energy = 0.5
	f._sun.light_color = DAWN_SUN
	f._sun.light_energy = 0.55


## Inside the fuselage: dim, the lamp and the windows doing the work.
func _inside_light() -> void:
	f._env.ambient_light_color = Color(0.6, 0.62, 0.68)
	f._env.ambient_light_energy = 0.2
	f._sun.light_energy = 0.0


## A thin thread of smoke off the dead fire.
func _smoke(at: Vector3) -> void:
	var t := create_tween().set_loops()
	t.tween_callback(func() -> void:
		var puff := Props.box(decor, Vector3.ONE * 0.16, at + Vector3(randf_range(-0.1, 0.1), 0, randf_range(-0.1, 0.1)), Color(0.55, 0.55, 0.56))
		var up := puff.create_tween().set_parallel()
		up.tween_property(puff, "position", puff.position + Vector3(randf_range(-0.3, 0.3), 2.2, randf_range(-0.3, 0.3)), 3.5)
		up.tween_property(puff, "scale", Vector3.ONE * 2.4, 3.5)
		up.chain().tween_callback(puff.queue_free))
	t.tween_interval(0.5)


## A yawn: the head back, a hand up to the mouth.
const YAWN := {"len": 2.0, "impact": 0.5, "keys": [
	[0.5, {"Head": Vector3(-22, 0, 0), "Chest": Vector3(-6, 0, 0), "ArmL": Vector3(-120, 0, 14), "ForearmL": Vector3(-115, 0, 0)}],
	[1.3, {"Head": Vector3(-26, 0, 0), "Chest": Vector3(-8, 0, 0), "ArmL": Vector3(-125, 0, 12), "ForearmL": Vector3(-118, 0, 0)}],
]}


## Out of the tent, across the camp to the fuselage; its door swings open.
## Cut.
func _walk_over() -> void:
	f.place_party(TENT_DOOR, 0.0)
	var fig := f.leader.figure
	Actor.sheathe(fig)
	f.face_toward(fig, OutskirtsDecor.BARRACKS_DOOR)
	f.camera.hold_shot(Vector3(-1.6, 6.2, 12.6), Vector3(1.6, 0.4, 1.0), 0.0)
	await f._fade_to(0.0)
	# A soldier yawns at the mine's gate.
	if decor.soldiers.has("guard_e"):
		Actor.gesture(decor.soldiers["guard_e"], YAWN)
	await get_tree().create_timer(0.8).timeout
	f.camera.hold_shot(Vector3(2.6, 5.0, 9.2), Vector3(7.0, 0.6, -1.4), 6.0)
	await f.walk_party_to(OutskirtsDecor.BARRACKS_DOOR + Vector3(0, 0, 0.9), OutskirtsDecor.BARRACKS_DOOR + Vector3(0, 0, -3.0), 2.0, 0.25, false)
	await decor.door_open(true)
	var through := create_tween()
	through.tween_property(f.leader, "global_position", OutskirtsDecor.BARRACKS_DOOR + Vector3(0, 0, -0.6), 0.8)
	await Actor.fade(fig, 0.0, 0.8).finished
	await f._fade_to(1.0)
	decor.door_open(false)


# --- In the fuselage --------------------------------------------------------------

func _in_the_fuselage() -> void:
	inside = DebriefSets.fuselage_inside(decor)
	captain = inside.get_node("Captain") as Combatant
	wyr = Actor.make(inside, DebriefPanels.KNIGHT, Vector3(-1.15, DebriefSets.DECK, DebriefSets.DOOR_Z), deg_to_rad(-90))
	wyr.name = "Wyr"
	FieldScene.wyr_gear(wyr)  # (the helmet gone, Aurora on the arm)
	Actor.sheathe(wyr)
	_inside_light()
	panel_layer = CanvasLayer.new()
	panel_layer.layer = 5  # (under the lines)
	add_child(panel_layer)
	# From behind the Captain's shoulder: Wyr comes in.
	_shot(Vector3(1.0, 2.3, -3.2), Vector3(-0.4, 1.3, 0.6), 0.0)
	await f._fade_to(0.0)
	await Actor.walk(wyr, DebriefSets.WYR_AT, 1.2).finished
	var turn := wyr.create_tween()
	turn.tween_property(wyr, "rotation:y", 0.0, 0.3)
	await turn.finished
	_shot(Vector3(0.9, 2.1, 1.9), Vector3(-0.1, 1.6, -2.2), 1.0)
	await _say("Captain", "Close the door. ...Well. Here you are.")
	await _shut_door()
	await _say("Captain", "From the start, soldier. Leave nothing out.", "stern")
	await _say("Wyr", "Yes, sir.")
	# The camera eases past Wyr's shoulder; the panels, one by one.
	_shot(Vector3(0.75, 2.2, 2.3), Vector3(-0.55, 1.8, -2.4), 1.4)
	await get_tree().create_timer(1.0).timeout
	await _telling()
	await _say("Captain", "...And this Aurora. Where is she now?", "stern")
	await _say("Wyr", "Here, sir.")
	await _show_bracer(true)
	await _say("Aurora", "Gently, please.")
	await _lean_in()
	await _say("Captain", "I've seen this before. Not this one. A drawing of one, in the old records at Geldast.")
	await _say("Captain", "The scholars call them Penses: things the Architects made that think. Everyone else says Old Minds. The Kingdom's been looking for one for as long as there's been a Kingdom.")
	await _say("Wyr", "...Not a goddess, then. Still saved my life.")
	_lean_in(false)
	await _say("Captain", "And you walked out of a coal mine with one strapped to your arm.", "surprised")
	_show_bracer(false)
	await _say("Aurora", "He's taking this better than your friends did.")
	await _say("Captain", "This goes to the King and Queen. Today. I've called a transport; it'll be here within the hour.", "stern")
	_shot(Vector3(0.9, 2.1, 1.9), Vector3(-0.1, 1.6, -2.2), 1.0)
	await _say("Captain", "Until then: ask. You've earned that much.")
	await _questions()
	await _say("Captain", "Then get your things. And soldier...")
	await _say("Captain", "Keep her safe. Until she's in the Crown's hands, she's in yours.", "stern")
	await _hunters()
	await get_tree().create_timer(0.6).timeout
	await f._fade_to(1.0)
	f.talk_ui.clear()
	for p in panels:
		if is_instance_valid(p):
			p.queue_free()
	inside.queue_free()


## Wyr turns and pulls the door shut; the daylight goes.
func _shut_door() -> void:
	var door := inside.get_node("Door") as Node3D
	var near := Vector3(-DebriefSets.DECK_HALF + 0.75, DebriefSets.DECK, DebriefSets.DOOR_Z + 0.15)
	await Actor.walk(wyr, near, 0.7).finished
	wyr.rotation.y = deg_to_rad(90.0)  # (facing the door, -x)
	Actor.gesture(wyr, Actor.TALK)
	await get_tree().create_timer(0.3).timeout
	Sfx.play("door_close", -10.0)
	var t := door.create_tween()
	t.tween_property(door, "rotation_degrees:y", 0.0, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	await get_tree().create_timer(0.3).timeout
	await Actor.walk(wyr, DebriefSets.WYR_AT, 0.7).finished
	var turn := wyr.create_tween()
	turn.tween_property(wyr, "rotation:y", 0.0, 0.3)
	await turn.finished


## The camera inside: `from` and `look` in the fuselage's own space.
func _shot(from: Vector3, look: Vector3, seconds: float) -> void:
	f.camera.hold_shot(inside.to_global(from), inside.to_global(look), seconds)


func _say(who: String, line: String, expression := "neutral") -> void:
	match who:
		"Wyr":
			await f.say("Wyr", line, "wyr", wyr, expression)
		"Aurora":
			await f.say("Aurora", line, "aurora", null)
		"Captain":
			await f.say("Captain", line, "captain", captain, expression)
		_:
			await f.say(who, line, "default", null, expression)


## Wyr tells it; a panel for each part, the Captain reacting behind.
func _telling() -> void:
	var screen := f.get_viewport().get_visible_rect().size
	var width := screen.x * 0.43
	var spots := [Vector2(screen.x * 0.03, screen.y * 0.19), Vector2(screen.x * 0.045, screen.y * 0.21)]
	var k := 0
	for part in TELLING:
		var p := DebriefPanels.make(panel_layer, part[0], width)
		shown.append(part[0])
		# The one before slides off as this one comes (8 Dec: stacked, the
		# one behind only showed as a sliver under the new one).
		for old in panels:
			if is_instance_valid(old):
				(old as MemoryPanel).slide_out()
		panels.clear()
		panels.append(p)
		Sfx.play("menu_move", -8.0)
		await p.slide_in(spots[k % 2], -2.5 if k % 2 == 0 else 1.8).finished
		k += 1
		# Speech balloon over Wyr on the right while the memory panel sits on the left.
		await f.say("Wyr", part[1], "wyr", wyr)
		if part[2] != "" and Face.of(captain):
			Face.of(captain).show_expression(part[2])
			await get_tree().create_timer(0.7).timeout
	# The panels slide away.
	for p in panels:
		if is_instance_valid(p):
			(p as MemoryPanel).slide_out()
	panels.clear()
	_shot(Vector3(0.9, 2.1, 1.9), Vector3(-0.1, 1.6, -2.2), 0.9)
	await get_tree().create_timer(0.7).timeout


## (Thiago, 9 Dec) Wyr shows the Captain Aurora's core by holding the arm
## out, the core still on the bracer: off it she goes quiet (the audience
## shows why), so it never comes off. `on` false: the arm back down.
const SHOW_ARM := {"ArmL": Vector3(-78, 0, 8), "ForearmL": Vector3(-18, 0, 0), "Head": Vector3(14, 0, 0)}
## (Tests) Whether Wyr held the bracer out.
var showed_bracer := false


func _show_bracer(on: bool) -> void:
	if wyr.anim == null:
		return
	var from := {}
	for k in SHOW_ARM:
		from[k] = wyr.anim.extra.get(k, Vector3.ZERO)
	var t := wyr.create_tween()
	t.tween_method(func(w: float) -> void:
		if not is_instance_valid(wyr):
			return
		for k in SHOW_ARM:
			wyr.anim.extra[k] = (from[k] as Vector3).lerp(SHOW_ARM[k] if on else Vector3.ZERO, w)
		if not on and w >= 1.0:
			for k in SHOW_ARM:
				wyr.anim.extra.erase(k), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if on:
		showed_bracer = true
		_shot(Vector3(-1.15, 2.0, 1.05), DebriefSets.CORE_SPOT + Vector3(0.1, 0.25, -0.5), 0.8)
		await t.finished
		await get_tree().create_timer(0.5).timeout


## Where the core is now: on Wyr's bracer.
func _core_at() -> Vector3:
	var holder := wyr.find_child("AuroraBracer", true, false) as Node3D
	return holder.global_position if holder else inside.to_global(DebriefSets.CORE_SPOT)


## The Captain leans in over the table for a long look at the core on
## Wyr's arm (or straightens).
func _lean_in(on := true) -> void:
	var t := captain.create_tween()
	t.tween_property(captain, "position:z", DebriefSets.CAPTAIN_AT.z + (0.35 if on else 0.0), 0.8).set_trans(Tween.TRANS_SINE)
	if Face.of(captain):
		if on:
			Face.of(captain).look_at_point(_core_at())
		else:
			Face.of(captain).look_ahead()
	if on:
		await t.finished
		await get_tree().create_timer(1.2).timeout


## The questions: each once; "That's all" ends it.
func _questions() -> void:
	var left: Array = QUESTIONS.keys()
	while true:
		var options: Array = left.duplicate()
		options.append(THATS_ALL)
		var pick := 0
		if not auto_picks.is_empty():
			pick = mini(int(auto_picks.pop_front()), options.size() - 1)
		else:
			pick = await f.talk_ui.choose(PackedStringArray(options))
		if pick >= left.size():
			asked.append(THATS_ALL)
			return
		var q: String = left[pick]
		left.remove_at(pick)
		asked.append(q)
		for l in QUESTIONS[q]:
			await _say(l[0], l[1], l[2] if (l as Array).size() > 2 else "neutral")


## The treasure hunters: a line or two, if they came to the camp or were let go.
func _hunters() -> void:
	if FieldState.flag("hunters_to_camp"):
		await _say("Captain", "One more thing. Your treasure hunters.")
		await _say("Captain", "The girl's on her feet again. The other two have been more help than I'd like to admit; they know the old shafts better than my maps do.")
		await _say("Captain", "They'll ride with us to Geldast. What happens after that is for the Crown to say.")
	elif FieldState.flag("hunters_let_go"):
		await _say("Captain", "One more thing. The scholars said there were others down there. Treasure hunters, and you let them walk.", "stern")
		await _say("Wyr", "They had someone hurt, sir. They weren't a threat.")
		await _say("Captain", "...Hm. Maybe not. I'll leave it out of my report.")


# --- The transport ------------------------------------------------------------------

func _transport() -> void:
	# Outside again: the camp's packing up; Wyr out of the fuselage, the
	# scholars waiting by the road with their packs.
	_dawn_light()
	var fig := f.leader.figure
	f.leader.global_position = OutskirtsDecor.BARRACKS_DOOR + Vector3(-0.6, 0, 2.2)
	Actor.fade(fig, 1.0, 0.01)
	var albert := Npc.make(decor, Cast.ALBERT, SCHOLARS_WAIT[0], deg_to_rad(150))
	var merlowe := Npc.make(decor, Cast.MERLOWE, SCHOLARS_WAIT[1], deg_to_rad(165))
	albert.name = "Albert"
	merlowe.name = "Merlowe"
	for at in SCHOLARS_WAIT:
		Props.box(decor, Vector3(0.45, 0.5, 0.3), Vector3(at) + Vector3(0.45, 0.25, 0.2), Color(0.4, 0.33, 0.22), Vector3(0, 20, 0))
	var cap := Npc.make(decor, Cast.CAPTAIN, OutskirtsDecor.BARRACKS_DOOR + Vector3(0.9, 0, 1.6), deg_to_rad(160))
	cap.name = "CaptainOut"
	_packing_up()
	f.camera.hold_shot(Vector3(1.2, 3.8, 2.4), Vector3(7.6, 0.8, 12.0), 0.0)
	f.face_toward(fig, Vector3(8.6, 0, 18.0))
	await f._fade_to(0.0)
	# A rumble down the track: the transport.
	await _bus_arrives()
	f.camera.hold_shot(Vector3(4.2, 2.4, 3.4), Vector3(7.2, 1.0, 8.0), 1.4)
	await f.walk_party_to(Vector3(7.9, 0, 6.8), SCHOLARS_WAIT[1], 2.0, 0.25, false)
	f.face_toward(albert, fig.global_position)
	f.face_toward(merlowe, fig.global_position)
	f.face_toward(fig, merlowe.global_position)
	await f.say("Merlowe", "There you are. Did he shout?", "merlowe", merlowe)
	await f.say("Wyr", "No.", "wyr", fig)
	await f.say("Albert", "He didn't shout at us either. I find that more worrying.", "albert", albert, "worried")
	await Actor.walk(cap, Vector3(9.6, 0, 7.4), 2.8).finished
	f.face_toward(cap, fig.global_position)
	await f.say("Captain", "Mount up. We ride for Geldast.", "captain", cap, "stern")
	# Everyone aboard, the Captain last.
	for c in [albert, merlowe]:
		_board(c, 0.0)
	await get_tree().create_timer(0.5).timeout
	_board(fig, 0.0)
	await get_tree().create_timer(0.7).timeout
	await _board(cap, 0.0)
	# The camera holds on the mine as it goes.
	f.camera.hold_shot(Vector3(2.2, 4.4, 8.4), Vector3(-0.4, 1.6, -12.0), 2.4)
	_bus_leaves()
	await get_tree().create_timer(3.2).timeout
	await f.say("Aurora", "Geldast. I'd like to see what your people built, Wyr.", "aurora", null)
	await get_tree().create_timer(0.6).timeout
	await f._fade_to(1.0)
	f.talk_ui.clear()
	if engine:
		engine.stop()
	FieldState.set_flag("prologue_over")
	# Continue straight into Geldast (skipping the Prologue end card so a full
	# playthrough can flow all the way through Geldast and out to the new fields).
	FieldScene.music_hold = ""
	Actor.fade(fig, 1.0, 0.0)
	await get_tree().create_timer(0.1 if OutskirtsDecor.quick_end else 0.8).timeout
	f._load_room("res://scenes/field/rooms/geldast_town.tscn", "from_transport")


## Someone walks to the transport's door and in (fading inside).
func _board(c: Combatant, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	if not is_instance_valid(c):
		return
	var walker := c.get_parent() as FieldWalker
	if walker:
		await f.walk_party_to(BUS_DOOR + Vector3(0, 0, -0.3), BUS_DOOR + Vector3(0, 0, 2.0), 2.0, 0.25, false)
		Actor.fade(c, 0.0, 0.5)
		return
	var to := BUS_DOOR + Vector3(0, 0, -0.3)
	await Actor.walk(c, to, c.position.distance_to(to) / 2.0).finished
	c.rotation.y = PI
	await Actor.fade(c, 0.0, 0.5).finished


## The camp's packing up: the soldiers not on guard carrying crates about.
func _packing_up() -> void:
	for key in ["fire_1", "fire_2", "idle_2"]:
		if not decor.soldiers.has(key):
			continue
		var c: Combatant = decor.soldiers[key]
		c.visible = true
		var crate := Props.box(c, Vector3(0.5, 0.35, 0.4), Vector3(0, 1.0, -0.38), Color(0.42, 0.31, 0.19))
		crate.name = "Crate"
		var from := c.position
		var to := from + Vector3(randf_range(-3.0, 3.0), 0, randf_range(2.0, 4.0))
		var t := create_tween().set_loops()
		t.tween_callback(func(): Actor.walk(c, to, from.distance_to(to) / 1.2))
		t.tween_interval(from.distance_to(to) / 1.2 + 0.8)
		t.tween_callback(func(): Actor.walk(c, from, from.distance_to(to) / 1.2))
		t.tween_interval(from.distance_to(to) / 1.2 + 0.8)


func _engine_sound(to_db: float, seconds: float) -> void:
	if engine == null:
		engine = AudioStreamPlayer.new()
		engine.stream = Ambience.bus_loop()
		engine.volume_db = -40.0
		add_child(engine)
		engine.play()
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	var t := create_tween()
	t.tween_property(engine, "volume_db", to_db + linear_to_db(maxf(percent, 0.01) / 100.0), seconds)


func _bus_arrives() -> void:
	var bus := IntroSets._bus(decor)
	bus.name = "Transport"
	decor.bus = bus
	_engine_sound(-14.0, 6.0)
	Actor.fade(bus, 1.0, 2.5)
	await _drive(bus, BUS_IN, 3.2)


func _bus_leaves() -> void:
	var bus := decor.bus
	if bus == null:
		return
	_engine_sound(-40.0, 7.0)
	await _drive(bus, BUS_OUT, 3.4, 15.0)
	if is_instance_valid(bus):
		bus.queue_free()
	decor.bus = null


## Drives `bus` along `route` ([where, yaw]) at `speed` m/s; fading out once
## past `fade_z` (if given).
func _drive(bus: Node3D, route: Array, speed: float, fade_z := INF) -> void:
	bus.position = route[0][0]
	bus.rotation_degrees.y = route[0][1]
	var faded := false
	for i in range(1, route.size()):
		var from: Array = route[i - 1]
		var to: Array = route[i]
		var seconds := Vector3(from[0]).distance_to(to[0]) / speed
		var t := create_tween()
		t.tween_method(func(k: float):
			if is_instance_valid(bus):
				bus.position = Vector3(from[0]).lerp(to[0], k)
				bus.rotation_degrees.y = lerpf(from[1], to[1], k), 0.0, 1.0, seconds)
		await t.finished
		if not is_instance_valid(bus):
			return
		if not faded and bus.position.z > fade_z:
			faded = true
			Actor.fade(bus, 0.0, 2.0)
