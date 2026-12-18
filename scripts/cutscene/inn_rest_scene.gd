class_name InnRestScene
extends RefCounted
## Cozy Inn Room interior set (built off to the side at ROOM_AT, like
## DebriefSets) used for:
##   1. play_note_writing(f, host): brief vignette of Wyr writing notes in
##      Albert's notebook whenever the party rests at any Inn.
##   2. play_hallingbough_recap(f, host): the mandatory free stay at Oona's
##      Hearth & Grain after rescuing the scholars—Wyr's first note-writing
##      beat, the 3-panel catch-up for Estar, the danger check, Aurora's vague
##      Architect memories, and Estar's exasperation at Wyr's brevity.

const ROOM_AT := Vector3(320.0, 0.0, 0.0)


## Canonical Inn rule: every Inn (innkeeper NPC or Inn counter) also works as a
## Save Station (enabling FieldMenu "Save" and appearing on the Surveyor's Slate).
static func register_inn(node: Node3D) -> void:
	if node == null:
		return
	node.set_meta("inn", true)
	node.set_meta("save_terminal", true)


## True if `node` is a Save Terminal OR an Inn (both count as Save Stations).
static func is_save_station(node: Node3D) -> bool:
	return node != null and (node.has_meta("save_terminal") or node.has_meta("inn"))
const KNIGHT := "res://scenes/characters/knight.tscn"
const MAGE := "res://scenes/characters/mage.tscn"

const WOOD_FLOOR := Color(0.32, 0.23, 0.16)
const WOOD_DARK := Color(0.24, 0.17, 0.12)
const WALL_WARM := Color(0.56, 0.49, 0.40)
const QUILT_BLUE := Color(0.26, 0.36, 0.52)
const QUILT_PLUM := Color(0.42, 0.25, 0.48)
const PAPER := Color(0.90, 0.86, 0.76)

## Held writing posture on top of seated legs (kept in `extra` so Wyr never
## flickers back to rest between quill-stroke loops).
const WRITE_HOLD := {
	"Chest": Vector3(14, 0, 0),
	"Head": Vector3(16, 0, 0),
	"ArmR": Vector3(-60, -10, -8),
	"ForearmR": Vector3(-44, 0, 0),
	"ArmL": Vector3(-48, 10, 6),
	"ForearmL": Vector3(-36, 0, 0),
}

## Relaxed seated upper body once Wyr stops writing and turns on the stool.
const SEATED_RELAX := {
	"Chest": Vector3(4, 0, 0),
	"Head": Vector3(0, 0, 0),
	"ArmL": Vector3(-12, 0, 5),
	"ForearmL": Vector3(-16, 0, 0),
	"ArmR": Vector3(-12, 0, -5),
	"ForearmR": Vector3(-16, 0, 0),
}

## Seamless relative quill-hand stroke (starts and ends at Vector3.ZERO so
## Actor.loop_sequence() loops continuously with zero snap or flicker).
const WRITE_SEQ := {
	"len": 1.5,
	"impact": 0.0,
	"keys": [
		[0.36, {"Chest": Vector3(1, 0, 0), "Head": Vector3(1, -2, 0), "ArmR": Vector3(-3, 7, 2), "ForearmR": Vector3(-5, 0, 0)}],
		[0.74, {"Chest": Vector3(0, 0, 0), "Head": Vector3(0, 1, 0), "ArmR": Vector3(2, -4, -2), "ForearmR": Vector3(4, 0, 0)}],
		[1.12, {"Chest": Vector3(1, 0, 0), "Head": Vector3(1, -1, 0), "ArmR": Vector3(-2, 5, 1), "ForearmR": Vector3(-4, 0, 0)}],
	],
}


static func _apply_writing_hold(wyr: Combatant, on: bool, snap := false) -> void:
	Actor._when_ready(wyr, func():
		if wyr.anim == null:
			return
		var pose: Dictionary = WRITE_HOLD if on else SEATED_RELAX
		for key in pose:
			wyr.anim.extra[key] = pose[key]
		if snap:
			wyr.anim.snap_extra())


## Builds the Inn Room set under `host` at ROOM_AT and returns {"root", "wyr", "estar", "lantern"}.
static func _build_room(host: Node3D, include_estar: bool) -> Dictionary:
	var root := Props.node(host, ROOM_AT, 0.0)
	root.name = "InnRoomSet"
	# Warm wooden floor & walls (6.6 m wide x 5.6 m deep x 3.2 m tall).
	Props.tbox(root, Vector3(6.8, 0.14, 5.8), Vector3(0.0, -0.07, 0.0), WOOD_FLOOR, "wood")
	Props.tbox(root, Vector3(6.8, 3.2, 0.22), Vector3(0.0, 1.6, -2.9), WALL_WARM, "concrete")
	Props.tbox(root, Vector3(0.22, 3.2, 5.8), Vector3(-3.4, 1.6, 0.0), WALL_WARM.darkened(0.06), "concrete")
	Props.tbox(root, Vector3(0.22, 3.2, 5.8), Vector3(3.4, 1.6, 0.0), WALL_WARM.darkened(0.06), "concrete")
	# Timber ceiling beams & wall posts.
	for bx: float in [-3.25, 0.0, 3.25]:
		Props.tbox(root, Vector3(0.22, 3.2, 0.22), Vector3(bx, 1.6, -2.76), WOOD_DARK, "wood")
	Props.tbox(root, Vector3(6.8, 0.20, 0.24), Vector3(0.0, 3.05, -2.74), WOOD_DARK, "wood")
	# Nighttime moonlit window on the north wall.
	Props.box(root, Vector3(1.55, 1.25, 0.10), Vector3(1.35, 1.85, -2.78), WOOD_DARK)
	Props.glow(root, Vector3(1.32, 1.02, 0.08), Vector3(1.35, 1.85, -2.76), Color(0.16, 0.22, 0.36))
	Props.box(root, Vector3(1.36, 0.06, 0.12), Vector3(1.35, 1.85, -2.75), WOOD_DARK)
	Props.box(root, Vector3(0.06, 1.06, 0.12), Vector3(1.35, 1.85, -2.75), WOOD_DARK)
	# Two wooden beds along the east wall (mattress top at Y = 0.42 so Estar's knees bend cleanly).
	for bz_idx in 2:
		var bz := -1.55 if bz_idx == 0 else 1.05
		var qcol := QUILT_BLUE if bz_idx == 0 else QUILT_PLUM
		Props.tbox(root, Vector3(1.95, 0.26, 1.15), Vector3(2.2, 0.13, bz), WOOD_DARK, "wood")
		Props.tbox(root, Vector3(1.85, 0.16, 1.05), Vector3(2.2, 0.34, bz), qcol, "cloth")
		Props.box(root, Vector3(0.36, 0.14, 0.85), Vector3(2.92, 0.48, bz), Color(0.86, 0.84, 0.78))
		Props.tbox(root, Vector3(0.12, 0.80, 1.18), Vector3(3.15, 0.40, bz), WOOD_DARK, "wood")
	# Wooden writing desk & round pedestal stool on the west-north side.
	var desk_at := Vector3(-1.45, 0.0, -1.75)
	Props.tbox(root, Vector3(1.65, 0.08, 0.86), desk_at + Vector3(0.0, 0.66, 0.0), WOOD_DARK.lightened(0.10), "wood")
	for lx: float in [-0.74, 0.74]:
		for lz: float in [-0.36, 0.36]:
			Props.tbox(root, Vector3(0.09, 0.64, 0.09), desk_at + Vector3(lx, 0.32, lz), WOOD_DARK, "wood")
	# Round pedestal stool centered under Wyr (seat top Y = 0.28 for Wyr's 0.47 m leg length,
	# so knees bend cleanly at ~80° and shins/boots hang clear of the central post at any angle).
	var stool_at := desk_at + Vector3(0.0, 0.0, 0.76)
	Props.tcyl(root, 0.16, 0.16, 0.05, stool_at + Vector3(0.0, 0.255, 0.0), WOOD_DARK.lightened(0.06), "wood", Vector3.ZERO, 10)
	Props.tcyl(root, 0.055, 0.065, 0.22, stool_at + Vector3(0.0, 0.12, 0.0), WOOD_DARK, "wood", Vector3.ZERO, 8)
	Props.tcyl(root, 0.085, 0.095, 0.035, stool_at + Vector3(0.0, 0.0175, 0.0), WOOD_DARK.darkened(0.08), "wood", Vector3.ZERO, 8)
	# Albert's open ruled notebook, inkwell & quill, and warm desk lantern.
	Props.box(root, Vector3(0.42, 0.02, 0.30), desk_at + Vector3(0.02, 0.71, 0.12), Color(0.26, 0.20, 0.14))
	Props.box(root, Vector3(0.38, 0.025, 0.26), desk_at + Vector3(0.02, 0.72, 0.12), PAPER)
	Props.cyl(root, 0.04, 0.05, 0.08, desk_at + Vector3(0.34, 0.74, 0.02), Color(0.12, 0.14, 0.18), Vector3.ZERO, 6)
	Props.cyl(root, 0.09, 0.10, 0.24, desk_at + Vector3(-0.56, 0.82, -0.14), Props.STEEL_DARK, Vector3.ZERO, 6)
	Props.glow(root, Vector3(0.14, 0.18, 0.14), desk_at + Vector3(-0.56, 0.82, -0.14), Color(1.0, 0.82, 0.46))
	var lantern := Props.light(root, desk_at + Vector3(-0.35, 1.25, 0.15), Color(1.0, 0.78, 0.45), 2.4, 9.5)
	Props.light(root, Vector3(1.1, 2.3, 0.4), Color(0.55, 0.65, 0.88), 0.7, 8.5)
	# Wyr seated at the desk writing notes (seat_h = 0.32 matches Wyr's short rabbit legs).
	var wyr := Actor.make(root, KNIGHT, stool_at, 0.0)
	wyr.name = "InnWyr"
	wyr.remove_from_group("combatants")
	FieldScene.wyr_gear(wyr)
	Actor.sheathe(wyr, true)
	Actor.sit(wyr, true, 0.32)
	_apply_writing_hold(wyr, true, true)
	Actor.loop_sequence(wyr, WRITE_SEQ, 1.55)
	var estar: Combatant = null
	if include_estar:
		var est_pos := Vector3(0.45, 0.0, -0.95)
		var to_wyr := (desk_at + Vector3(0.0, 0.0, 0.76)) - est_pos
		var yaw_e := atan2(-to_wyr.x, -to_wyr.z)
		estar = Actor.make(root, MAGE, est_pos, yaw_e)
		estar.name = "InnEstar"
		estar.remove_from_group("combatants")
		if not FieldState.look(1).is_empty():
			Npc.restyle(estar, FieldState.look(1))
		Actor.sheathe(estar, true)
	return {"root": root, "wyr": wyr, "estar": estar, "lantern": lantern}


## Quick cozy vignette shown whenever resting at any Inn (after Wyr has the Journal):
## fades to black, shows Wyr writing notes by lantern light for a beat, then fades back to black.
static func play_note_writing(f: FieldScene, host: Node3D) -> void:
	if not Journal.owned():
		await f.get_tree().create_timer(0.75).timeout
		return
	var room := _build_room(host, FieldState.flag("estar_joined"))
	var root: Node3D = room["root"]
	f.camera.hold_shot(ROOM_AT + Vector3(0.85, 1.85, 0.95), ROOM_AT + Vector3(-1.35, 1.05, -1.35), 0.0)
	await f._fade_to(0.0)
	f.camera.hold_shot(ROOM_AT + Vector3(0.55, 1.78, 0.55), ROOM_AT + Vector3(-1.42, 1.02, -1.45), 2.3)
	f.show_message("Wyr updates Albert's notebook before turning in...", 2.2)
	await f.get_tree().create_timer(2.35).timeout
	await f._fade_to(1.0)
	f.camera.release_shot()
	if is_instance_valid(root):
		root.queue_free()


## Mandatory Hallingbough free Inn stay: Wyr writes notes, brings Estar up to speed
## with 3 live MemoryPanels, checks if she's sure, relays Aurora's Architect memories
## with classic Wyr brevity, and both turn in for the night.
static func play_hallingbough_recap(f: FieldScene, host: Node3D) -> void:
	var prev_music := Sfx.current_music()
	await f.scene_begin(true)
	await f._fade_to(1.0)
	Sfx.music("inn_recap")
	var room := _build_room(host, true)
	var root: Node3D = room["root"]
	var wyr: Combatant = room["wyr"]
	var estar: Combatant = room["estar"]
	var lantern: OmniLight3D = room["lantern"]
	var panel_layer := CanvasLayer.new()
	panel_layer.layer = 5  # under dialogue boxes, matching debriefing.gd
	host.add_child(panel_layer)

	# 1. Opening beat: Wyr writing in Albert's notebook at the desk, Estar standing nearby in frame.
	f.camera.hold_shot(ROOM_AT + Vector3(0.95, 1.88, 1.95), ROOM_AT + Vector3(-0.65, 1.12, -1.15), 0.0)
	await f._fade_to(0.0)
	f.camera.hold_shot(ROOM_AT + Vector3(0.75, 1.85, 1.80), ROOM_AT + Vector3(-0.60, 1.15, -1.10), 1.5)
	await f.get_tree().create_timer(1.4).timeout
	await f.say("Estar", "Are you writing a field report before bed? Hold on—that's Albert's handwriting on the index tabs, isn't it?", "estar", estar, "surprised")
	await f.say("Wyr", "He gave me his notebook before we left Geldast. The Queen wants every ruin written down.", "wyr", wyr)
	await f.say("Estar", "The Queen?! Hang on, you still haven't told me the full story. How did a junior Royal Guard end up bonded to a living Pensé?", "estar", estar, "surprised")
	await f.say("Wyr", "...Sit down. I'll start from after the mines.", "wyr", wyr)

	# Stop Wyr's quill loop and relax upper body while staying seated on the stool;
	# Estar walks over to the edge of the north bed and sits down, while Wyr
	# smoothly swivels around on the stool to face her.
	for ch in wyr.get_children():
		if ch is Timer:
			ch.queue_free()
	wyr.remove_meta("busy")
	if wyr.anim:
		wyr.anim.ease_out_sequence(0.25)
	_apply_writing_hold(wyr, false, false)

	var bed_sit := Vector3(1.22, 0.0, -1.25)
	var d_we := bed_sit - wyr.position
	var yaw_w := atan2(-d_we.x, -d_we.z)
	var yaw_e := atan2(d_we.x, d_we.z)
	f.camera.hold_shot(ROOM_AT + Vector3(-0.15, 1.82, 2.20), ROOM_AT + Vector3(-0.15, 1.05, -1.12), 0.95)
	# Wyr swivels on the stool while Estar walks to the north bed.
	var swivel := wyr.create_tween()
	swivel.tween_property(wyr, "rotation:y", wyr.rotation.y + wrapf(yaw_w - wyr.rotation.y, -PI, PI), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await Actor.walk(estar, bed_sit, 0.72).finished
	var e_turn := estar.create_tween()
	e_turn.tween_property(estar, "rotation:y", estar.rotation.y + wrapf(yaw_e - estar.rotation.y, -PI, PI), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await e_turn.finished
	Actor.sit(estar, true, 0.41)
	await f.get_tree().create_timer(0.50).timeout

	# Frame both seated Wyr & Estar on the right so the photo cards sit cleanly on
	# the left below the top black bar and Wyr's lines open as speech balloons.
	f.camera.hold_shot(ROOM_AT + Vector3(-1.55, 1.95, 2.75), ROOM_AT + Vector3(-1.85, 1.02, -1.10), 0.85)
	await f.get_tree().create_timer(0.45).timeout
	var screen := f.get_viewport().get_visible_rect().size
	var p_width := screen.x * 0.43
	var spots := [Vector2(screen.x * 0.03, screen.y * 0.19), Vector2(screen.x * 0.045, screen.y * 0.21)]
	var active_panels: Array = []

	var telling := [
		["geldast", "After the ruins under the coal mine collapsed, I came up with Aurora's bracer on my arm. The Captain put us on the transport straight back to Geldast.", "surprised"],
		["audience", "Albert and Merlowe built a machine so the King and Queen could hear her. It worked until the bracer came off my arm. Off me, she goes quiet. So the King made me her keeper and sent us south.", "surprised"],
		["bandit_camp", "We took the south road out of Geldast looking for more Architect ruins to piece her memory back together. Then the rockslide blocked the pass, Elder Rowan told us about your convoy, and we came to the stockade.", "happy"],
	]
	for k in telling.size():
		var part: Array = telling[k]
		var p := EstarRecapPanels.make(panel_layer, String(part[0]), p_width)
		for old in active_panels:
			if is_instance_valid(old):
				(old as MemoryPanel).slide_out()
		active_panels.clear()
		active_panels.append(p)
		Sfx.play("menu_move", -8.0)
		await p.slide_in(spots[k % 2], -2.2 if k % 2 == 0 else 1.8).finished
		await f.say("Wyr", String(part[1]), "wyr", wyr)
		if String(part[2]) != "" and Face.of(estar):
			Face.of(estar).show_expression(String(part[2]))
			await f.get_tree().create_timer(0.55).timeout

	for p in active_panels:
		if is_instance_valid(p):
			(p as MemoryPanel).slide_out()
	active_panels.clear()
	await f.get_tree().create_timer(0.5).timeout

	# 2. Wyr checks if Estar is sure—cozy two-shot of Wyr on the stool & Estar on the bed.
	f.camera.hold_shot(ROOM_AT + Vector3(-0.15, 1.80, 2.20), ROOM_AT + Vector3(-0.15, 1.05, -1.12), 0.75)
	await f.say("Wyr", "You should think twice before coming any further, Estar. What's waiting in those ruins isn't bandits. It'll be a lot more dangerous than a scholar caravan.", "wyr", wyr, "stern")
	await f.say("Estar", "I know. And I'm not changing my mind.", "estar", estar, "stern")
	await f.say("Estar", "An awake Architect Pensé, out in the field, tracking down working Old Mind sites? Every archivist at the Academy would trade ten years of research for one week of this. It's the opportunity of a lifetime.", "estar", estar, "happy")
	await f.say("Wyr", "...Alright. Just stay behind my shield when things go sideways.", "wyr", wyr)

	# 3. Estar asks what Aurora remembers of the Architects' old world -> Wyr's brevity!
	await f.say("Estar", "Before we turn in, ask her one thing for me. What does Aurora remember about the old world? About the Architects?", "estar", estar, "surprised")
	await f.say("Aurora", "Not nearly enough, Wyr... Only flashes. {c:teal}Glass towers, humming relays, streets lit bright as noon{/c}, and people who thought they were building something that would last.", "aurora", null)
	await f.say("Aurora", "I remember the pride in their voices when they spoke to us. Whatever happened after that... it's still dark.", "aurora", null)
	await f.say("Wyr", "She says she doesn't remember much. Big bright cities. Helping them build a better future.", "wyr", wyr)
	await f.say("Estar", "...That's it?! She talked for ten seconds and {shout}THAT'S{/shout} all you're giving me?!", "estar", estar, "angry")
	await f.say("Wyr", "That's the gist of it.", "wyr", wyr)
	await f.say("Estar", "Unbelievable! You are the single worst translator in the Kingdom of Geldast.", "estar", estar, "stressed")
	await f.say("Estar", "Fine! If Albert and Merlowe cobbled together a voice rig in one night, I can build something smaller for the road. I am not relying on five-word summaries across the whole continent!", "estar", estar, "stern")
	await f.say("Aurora", "I like her already, Wyr.", "aurora", null)
	await f.say("Wyr", "Get some sleep, Estar. We'll ask Elder Rowan about the southern road in the morning.", "wyr", wyr, "happy")

	# 3b. Late-night private Wyr & Aurora beat (hallingbough_night) inside the dimmed
	# Inn room before waking up to Oona's "Good morning".
	FieldState.set_flag("hallingbough_inn_recap")
	var night_talk: Dictionary = CampTalks.next_ready()
	if String(night_talk.get("id", "")) == "hallingbough_night":
		await f._fade_to(1.0, 0.35)
		if lantern != null and is_instance_valid(lantern):
			lantern.light_energy = 0.55
		if estar != null and is_instance_valid(estar) and Face.of(estar) != null:
			Face.of(estar).eyes_closed = true
		var wyr_at: Vector3 = wyr.global_position
		var fwd: Vector3 = Vector3(-sin(wyr.rotation.y), 0.0, -cos(wyr.rotation.y))
		var left_dir: Vector3 = Vector3(fwd.z, 0.0, -fwd.x)
		var bracer_light := OmniLight3D.new()
		bracer_light.light_color = Color(0.25, 0.85, 0.85)
		bracer_light.light_energy = 0.0
		bracer_light.omni_range = 2.4
		bracer_light.position = root.to_local(wyr_at + left_dir * 0.28 + fwd * 0.14 + Vector3(0.0, 0.86, 0.0))
		root.add_child(bracer_light)
		f.camera.hold_shot(wyr_at + fwd * 1.65 + left_dir * 0.45 + Vector3(0.0, 1.35, 0.0), wyr_at + Vector3(0.0, 0.92, 0.0), 0.0)
		await f._fade_to(0.0, 0.35)
		var night_lines: Array = night_talk.get("lines", [])
		for raw_entry in night_lines:
			var entry: Array = raw_entry
			var spk := String(entry[0])
			var txt := String(entry[1])
			var vox := String(entry[2]) if entry.size() > 2 else "default"
			var expr := String(entry[3]) if entry.size() > 3 else "default"
			var ptw := bracer_light.create_tween()
			ptw.tween_property(bracer_light, "light_energy", 0.90 if spk == "Aurora" else 0.18, 0.22)
			var who: Combatant = wyr if spk == "Wyr" else null
			await f.say(spk, txt, vox, who, expr)
		CampTalks.mark_seen(night_talk)
		if is_instance_valid(bracer_light):
			bracer_light.queue_free()

	# 4. Fade to rest, restore HP & pouch, clean up set.
	await f._fade_to(1.0)
	for i in FieldState.hp.size():
		FieldState.hp[i] = -1
	FieldState.restock()
	FieldState.respawn_room = (host.get_parent() as Node).scene_file_path
	FieldState.respawn_entry = "from_inn"
	f.camera.release_shot()
	if is_instance_valid(panel_layer):
		panel_layer.queue_free()
	if is_instance_valid(root):
		root.queue_free()
	if prev_music != "":
		Sfx.music(prev_music)
	await f.get_tree().create_timer(0.7).timeout
	await f._fade_to(0.0)
	f.show_message("HP restored. Your Potions, Ethers and Revives are topped up.")
	await f.scene_end()
