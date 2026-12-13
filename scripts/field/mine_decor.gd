class_name MineDecor
extends Node3D
## Dresses a room of Geldast's Coal Mines, Floor 1 (the rooms' "Decor";
## the rooms themselves are drawn from Thiago's map), and runs what
## happens there. A working mine left in a hurry: timber props, rails and
## carts, lamps, a coal seam, tools where they were dropped, and nobody
## about. No enemies on this floor (Thiago): the party finds it strangely
## quiet.
##
## kind: "tunnel" (in from the camp), "cave" (the big working), "passage"
## (the old workings winding round to the way down).
##
## Places come from the room's Spots (Marker3D): door_<line> / at_<line>
## at each doorway (the doorway's middle / 1.6 m in; "width" metadata),
## line_<i> down the tunnel's middle, and named spots (lamps, the sign...).
##
## The cart: jammed in the cave's side doorway, so the way round is the
## long one. It won't move from either side (the push from the passage
## side, a shortcut back, was taken out on 7 Dec).

@export var kind := "tunnel"

const WOOD := Color(0.4, 0.31, 0.22)
const WOOD_DARK := Color(0.3, 0.23, 0.17)
const COAL := Color(0.09, 0.09, 0.1)
const IRON := Color(0.26, 0.25, 0.25)
const ROCK := Color(0.36, 0.33, 0.3)
const SIGN_TEXT := [
	"NORTH WORKINGS. Seam four closed by order of the foreman.",
	"Keep your lamp lit. Keep clear of the old air shafts.",
]

var field: FieldScene = null
## The save point's screen and its hum (the passage).
var screen: Label3D = null
## The glass is 0.5 m wide; text keeps 0.04 m in from each side.
const SCREEN_W := 0.42
const SCREEN_PIXEL := 0.002
var hum: AudioStreamPlayer3D = null
var _screen_busy := false
var _screen_hold := 0.0
## Where a lost fight brings the party back to (an entry of the terminal's
## room).
var terminal_entry := "from_below"
var _blink := 0.0
var _solids: Array[Node3D] = []  # what blocks the side doorway while the cart's there
var _cart: Node3D = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = hash(kind) + 41
	match kind:
		"tunnel":
			_tunnel()
		"cave":
			_cave()
			_secret_way()
			# (Thiago, 6 Dec) The Prologue's accessory, and some Marks.
			_chest("cave_token", Vector3(-8.0, 0, -3.6), -90.0, {"item": "miners_token"})
			_chest("cave_credits", Vector3(5.6, 0, 0.6), 90.0, {"marks": 40})  # (the id kept: old saves)
		"passage":
			_passage()
	_wall_dressing()


## On the field (not in a fight in the room, where the decor is built too).
func _in_field() -> bool:
	var p := get_parent()
	while p:
		if p is FieldScene:
			return true
		p = p.get_parent()
	return false


func spot(spot_name: String) -> Marker3D:
	var spots := get_parent().get_node_or_null("Spots")
	return spots.get_node_or_null(spot_name) as Marker3D if spots else null


func _at(spot_name: String) -> Vector3:
	var s := spot(spot_name)
	return s.position if s else Vector3.ZERO


# --- The rooms -----------------------------------------------------------------

func _tunnel() -> void:
	var line: Array[Vector3] = []
	var i := 0
	while spot("line_%d" % i):
		line.append(_at("line_%d" % i))
		i += 1
	# Rails all the way in from the camp (and on beyond, into the cave).
	var path: Array[Vector3] = [_at("door_camp")]
	path.append_array(line)
	path.append(_at("door_tc"))
	_rails(path)
	# Timber frames across the tunnel every few metres, a lamp on every
	# other one (the ones near the camp still lit; the far ones out).
	var frames := 0
	var along := 0.0
	for j in range(1, path.size()):
		along += path[j].distance_to(path[j - 1])
		if along < 3.2:
			continue
		along = 0.0
		var dir := (path[j] - path[j - 1]).normalized()
		_frame_across(path[j], dir, frames % 2 == 0, frames < 3)
		frames += 1
	# A spill of daylight from the camp end.
	Props.light(self, _at("at_camp") + Vector3(0, 2.2, 0), Color(0.9, 0.92, 0.95), 1.0, 7.0)
	# A cart left by the rails, a crate, a dropped pick.
	var mid := line[line.size() / 2] if not line.is_empty() else Vector3.ZERO
	_crate(mid + Vector3(1.0, 0, 0.6), 12.0)
	_pick(mid + Vector3(-0.9, 0, -1.8), 70.0)


func _cave() -> void:
	# The rails come in from the tunnel and end at a buffer by a loaded cart.
	var start := _at("door_tc")
	var end := _at("rail_end")
	var rail: Array[Vector3] = [start, end]
	_rails(rail)
	var dir := (end - start).normalized()
	var yaw := atan2(-dir.x, -dir.z)
	Props.box(self, Vector3(1.7, 0.5, 0.3), end + dir * 0.5 + Vector3(0, 0.25, 0), WOOD_DARK, Vector3(0, rad_to_deg(yaw), 0))
	_coal_cart(end - dir * 1.4, rad_to_deg(yaw), true)
	_solid(Vector3(1.2, 1.2, 1.7), end - dir * 1.4 + Vector3(0, 0.6, 0), rad_to_deg(yaw))
	# Crates, tools where they were dropped, a lantern on its side.
	var crates := _at("crates")
	var first := Vector3.ZERO
	for k in 4:
		var at := crates + Vector3(_rng.randf_range(-1.2, 1.2), 0, _rng.randf_range(-0.9, 0.9))
		if k == 0:
			first = at
		if k == 3:
			# On top of the first, not hanging in the air (Thiago, 6 Dec).
			at = first + Vector3(_rng.randf_range(-0.08, 0.08), 0.8, _rng.randf_range(-0.08, 0.08))
		_crate(at, _rng.randf_range(0, 40))
	_solid(Vector3(2.6, 1.2, 2.0), crates + Vector3(0, 0.6, 0))
	var tools := _at("tools")
	_pick(tools, 20.0)
	_pick(tools + Vector3(0.9, 0, 0.4), -60.0)
	_shovel(tools + Vector3(-0.8, 0, -0.3), 100.0)
	Props.cyl(self, 0.12, 0.12, 0.3, tools + Vector3(0.3, 0.12, -0.9), IRON, Vector3(0, 0, 90), 6)
	# Lamps on posts.
	for k in 2:
		_post_lamp(_at("lamp_%d" % k), true)
	# The coal seam the miners were working.
	_seam(_at("seam"), 7.0)
	# The side doorway: the cart jammed in it, or pushed aside.
	var side := spot("at_cp_left")
	if side:
		var w := float(side.get_meta("width", 3.0))
		var inward := -side.basis.z  # into the room
		if false:  # (the cart can't be pushed any more: it always blocks the side way)
			# It rolled through and came to rest against the wall.
			_coal_cart(side.position + inward * 1.6 + side.basis.x * (w * 0.5 + 0.4), rad_to_deg(side.rotation.y) + 70.0, false)
		else:
			_cart = _coal_cart(side.position, rad_to_deg(side.rotation.y) + 90.0, false)
			_solids.append(_solid(Vector3(w + 0.6, 2.0, 1.2), side.position + Vector3(0, 1.0, 0), rad_to_deg(side.rotation.y)))
			_examine(_cart, "Look", _cart_stuck)


func _passage() -> void:
	# Older workings: fewer timbers, rubble, the lamps mostly gone.
	for k in 3:
		var at := spot("lamp_%d" % k)
		if at:
			_post_lamp(at.position, k == 0)  # only one still lit
	for k in 2:
		if spot("rubble_%d" % k):
			_rubble(_at("rubble_%d" % k), 1.4)
	# The sign at the top of the loop.
	var s := spot("sign")
	if s:
		var sign := Props.node(self, s.position, rad_to_deg(s.rotation.y))
		Props.box(sign, Vector3(0.12, 1.5, 0.12), Vector3(0, 0.75, 0), WOOD_DARK)
		Props.box(sign, Vector3(1.3, 0.6, 0.08), Vector3(0, 1.45, 0), WOOD, Vector3(0, 0, -3))
		for line_i in 3:
			Props.box(sign, Vector3(0.9 - line_i * 0.15, 0.04, 0.02), Vector3(-0.1, 1.6 - line_i * 0.13, 0.05), Color(0.16, 0.13, 0.1))
		_solid(Vector3(0.3, 1.6, 0.3), s.position + Vector3(0, 0.8, 0))
		_examine(sign, "Read", _read_sign)
	# The side way: the cart's back end, jammed in from the cave side.
	var side := spot("at_cp_left")
	if side:
		var w := float(side.get_meta("width", 3.0))
		var outward := side.basis.z  # towards the doorway (and the cave)
		_cart = _coal_cart(side.position + outward * 0.9, rad_to_deg(side.rotation.y) + 90.0, false)
		_solids.append(_solid(Vector3(w + 0.6, 2.0, 1.2), side.position + outward * 0.9 + Vector3(0, 1.0, 0), rad_to_deg(side.rotation.y)))
		_examine(_cart, "Look", _cart_stuck_back)  # (Thiago, 23 Nov: no extra way in; it stays stuck)
	# An old air shaft coming down in the outer wall: daylight, and a rope
	# someone cut.
	if spot("shaft"):
		_air_shaft(_at("shaft"))
	# The save point: an old terminal the miners dug around.
	if spot("terminal"):
		_terminal(_at("terminal"))
	# The way down: rough steps cut into the rock, going into the dark.
	var down := spot("door_next")
	if down:
		var w := float(down.get_meta("width", 3.0))
		var out := down.basis.z  # beyond the doorway
		for k in 5:
			Props.box(self, Vector3(w - 0.4, 0.2, 0.55), down.position + out * (0.4 + k * 0.5) + Vector3(0, -0.05 - k * 0.22, 0), ROCK.darkened(0.15 + k * 0.12), Vector3(0, rad_to_deg(down.rotation.y), 0))
		_frame_across(down.position, out, false, false)


# --- What happens -------------------------------------------------------------

## The field arrived in this room.
func field_enter(f: FieldScene) -> void:
	field = f
	set_process(true)
	if kind == "cave" and FieldState.flag("secret_path_open") and not FieldState.flag("reunion"):
		_reunion.call_deferred()


func _process(delta: float) -> void:
	if _screen_hold > 0.0 and (field == null or not field.in_scene):
		_screen_hold = maxf(_screen_hold - delta, 0.0)
		if _screen_hold <= 0.0:
			_screen_busy = false
	if screen and not _screen_busy:
		_blink += delta
		screen.text = "> _" if fmod(_blink, 1.0) < 0.5 else ">"
	if hum:
		var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
		hum.volume_db = -8.0 + linear_to_db(maxf(percent, 0.01) / 100.0)
		_beat_chirps()
	if field == null or field.in_scene or field.changing or field.leader == null:
		return
	var at := field.leader.global_position
	match kind:
		"tunnel":
			if not FieldState.flag("mine_entered") and at.distance_to(global_position + _at("at_camp")) > 4.0:
				FieldState.set_flag("mine_entered")
				_banter([[1, "Albert", "Huh. I thought a mine would be louder.", "albert", "neutral"]])
		"cave":
			if not FieldState.flag("mine_cave_seen") and at.distance_to(global_position + _at("at_tc")) > 3.0:
				FieldState.set_flag("mine_cave_seen")
				_banter([
					[2, "Merlowe", "Picks, shovels, a loaded cart... all left where they were dropped.", "merlowe", "worried"],
					[1, "Albert", "It's strangely quiet, isn't it? Not a soul.", "albert", "worried"],
				])
		"passage":
			if not FieldState.flag("mine_quiet") and spot("quiet") and at.distance_to(global_position + _at("quiet")) < 4.0:
				FieldState.set_flag("mine_quiet")
				_banter([
					[1, "Albert", "Not even a rat down here.", "albert", "worried"],
					[2, "Merlowe", "Rats are the first to leave when something's wrong.", "merlowe", "stern"],
				])


## Lines over the party's heads one after another, while you keep
## walking ([party index, name, line, voice, expression]).
func _banter(lines: Array) -> void:
	for l in lines:
		if field == null or field.in_scene or field.changing or not is_inside_tree():
			return
		var who: Combatant = field.party[int(l[0])].figure if field.party.size() > int(l[0]) else null
		if who == null:
			continue
		field.remark(who, String(l[1]), String(l[2]), String(l[3]), 2.4, String(l[4]))
		await get_tree().create_timer(String(l[2]).length() / CutsceneUI.TYPE_SPEED + 2.6, false).timeout


func _read_sign(f: FieldScene) -> void:
	for line in SIGN_TEXT:
		await f.say("", line, "none")
	if not FieldState.flag("mine_sign_read"):
		FieldState.set_flag("mine_sign_read")
		await f.say("Albert", "Old air shafts... that'll be how the treasure hunters get in.", "albert", f.party[1].figure, "worried")


func _look_at_shaft(f: FieldScene) -> void:
	await f.say("Merlowe", "One of the old air shafts. There's daylight at the top.", "merlowe", f.party[2].figure)
	await f.say("Albert", "And a rope... cut through...", "albert", f.party[1].figure, "worried")
	await f.say("Merlowe", "Cut from down here. Whoever came in this way didn't want anyone following.", "merlowe", f.party[2].figure, "stern")


## The terminal: the screen types, everyone's rested (HP; not the pouch,
## for now), a lost fight comes back here, and the game can be saved in
## one of three slots (PrologueSave).
func _use_terminal(f: FieldScene) -> void:
	# The camera glides round to face the screen (Thiago); the chat's end
	# gives it back to the party.
	f.camera.hold_shot(screen_view_from(), screen_middle(), 0.9)
	# Anyone between the camera and the screen fades out of the way
	# (Thiago, 23 Nov), and back after.
	var hidden := _out_of_the_shot(f, screen_view_from(), screen_middle())
	await get_tree().create_timer(0.9).timeout
	await _terminal_first_words(f)
	_screen_busy = true
	await _type_on_screen("> STORE SESSION")
	await get_tree().create_timer(0.5).timeout
	_beep(1320.0)
	await get_tree().create_timer(0.12).timeout
	_beep(1760.0)
	var newly_mapped := not FieldState.is_map_revealed(f.room.scene_file_path)
	FieldState.rest(f.room.scene_file_path, terminal_entry)
	if newly_mapped and FieldState.flag(FieldMinimap.FLAG):
		f.show_message("Everyone's HP is restored. Dungeon layout downloaded to Surveyor's Slate.")
	else:
		f.show_message("Everyone's HP is restored.")
	# Which slot to store the game in (Thiago, 30 Nov: three slots).
	var slot := await _pick_slot(f)
	_stored = slot != ""
	if slot == "":
		screen.text = "> STORE SESSION\nNOT STORED."
	elif PrologueSave.save(slot, f, true):
		# (Thiago, 5 Dec: "SESSION STORED" back, so Albert's line fits.)
		screen.text = "> STORE SESSION\nSESSION STORED.\nSLOT %s." % slot
		f.show_message("Saved in slot %s." % slot)
	else:
		screen.text = "> STORE SESSION\nSTORAGE FAULT."
		f.show_message("Couldn't save.")
	await get_tree().create_timer(1.2).timeout
	await _terminal_after_words(f)
	_screen_hold = 0.6
	for c in hidden:
		if is_instance_valid(c):
			Actor.fade(c, 1.0, 0.35)


## The slot to save in: a choice of the three (each showing what's in it)
## or not saving; a slot that's in use asks first. "" = not saving.
func _pick_slot(f: FieldScene) -> String:
	while true:
		var rows := PackedStringArray()
		for slot in PrologueSave.SLOTS:
			rows.append(PrologueSave.label(slot))
		rows.append("Don't save")
		var pick: int = await f.talk_ui.choose(rows)
		if pick >= PrologueSave.SLOTS.size():
			return ""
		var slot: String = PrologueSave.SLOTS[pick]
		if not PrologueSave.exists(slot):
			return slot
		var sure: int = await f.talk_ui.choose(PackedStringArray(["Save over slot %s" % slot, "Pick another"]))
		if sure == 0:
			return slot
	return ""


## The party members standing in the way of a shot from `from` to `to`:
## faded out (returned, to fade back in).
func _out_of_the_shot(f: FieldScene, from: Vector3, to: Vector3) -> Array:
	var out := []
	for w in f.party:
		var c: Node3D = w.figure
		var p: Vector3 = c.global_position + Vector3(0, 1.0, 0)
		var seg := to - from
		var k := clampf((p - from).dot(seg) / seg.length_squared(), 0.0, 1.0)
		if p.distance_to(from + seg * k) < 1.1 or p.distance_to(from) < 1.4:
			Actor.fade(c, 0.0, 0.3)
			out.append(c)
	return out


## What the party says at the terminal, the first time (rooms with their own
## terminal override these).
func _terminal_first_words(f: FieldScene) -> void:
	if not FieldState.flag("mine_terminal_seen") and f.party.size() > 2 and FieldState.member_name(1) == "Albert":
		await f.say("Albert", "What is this thing? It's... humming.", "albert", f.party[1].figure, "surprised")
		await f.say("Merlowe", "It's older than the mine. The miners dug around it, not through it.", "merlowe", f.party[2].figure)


## Whether the last use of the terminal saved (Albert's line follows it).
var _stored := false


func _terminal_after_words(f: FieldScene) -> void:
	if not FieldState.flag("mine_terminal_seen") and f.party.size() > 2 and FieldState.member_name(1) == "Albert":
		FieldState.set_flag("mine_terminal_seen")
		if _stored:
			await f.say("Albert", "\"Session stored\"? Stored where?", "albert", f.party[1].figure, "worried")
		else:
			await f.say("Albert", "\"Store session\"? Store it where?", "albert", f.party[1].figure, "worried")
		await f.say("Merlowe", "Strange... I feel rested, just standing near it.", "merlowe", f.party[2].figure)


## The middle of the terminal's glass, and where to look at it from (in
## front of it, a little above).
func screen_middle() -> Vector3:
	return screen.global_position + screen.global_basis.x * (SCREEN_W / 2.0) - Vector3(0, 0.16, 0)


func screen_view_from() -> Vector3:
	var out := screen.global_basis.z
	out.y = 0.0
	return screen_middle() + out.normalized() * 1.5 + Vector3(0, 0.45, 0)


func _type_on_screen(line: String) -> void:
	for k in line.length() + 1:
		screen.text = line.substr(0, k) + "_"
		if k > 1 and line[k - 1] != " ":
			_beep(2400.0, 0.012, -26.0)
		await get_tree().create_timer(0.06).timeout


## A short square-wave beep from the terminal.
## The terminal chirps along with the music, softly, on the beat (Thiago,
## 23 Nov: so it blends in). Tempo per track: [beats a minute, first beat].
const MUSIC_BEATS := {"mines": [96.0, 0.0]}
const CHIRPS := [1320.0, 0.0, 1760.0, 0.0, 1480.0, 0.0, 1760.0, 1320.0]
var _last_beat := -1


func _beat_chirps() -> void:
	var track := Sfx.current_music()
	if not MUSIC_BEATS.has(track) or _screen_busy:
		return
	var pos := Sfx.music_position()
	if pos < 0.0:
		return
	var tempo: Array = MUSIC_BEATS[track]
	var beat := int(floor((pos - float(tempo[1])) * float(tempo[0]) / 60.0))
	if beat == _last_beat:
		return
	if beat < _last_beat:
		_last_beat = beat  # (the track looped)
		return
	_last_beat = beat
	var freq: float = CHIRPS[posmod(beat, CHIRPS.size())]
	if freq > 0.0:
		_beep(freq, 0.05, -24.0)


func _beep(freq: float, seconds := 0.07, db := -18.0) -> void:
	if hum == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = MineDecor.tone(freq, seconds)
	p.unit_size = 3.0
	p.max_distance = 14.0
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	p.volume_db = db + linear_to_db(maxf(percent, 0.01) / 100.0)
	hum.get_parent().add_child(p)
	p.position = hum.position
	p.finished.connect(p.queue_free)
	p.play()


func _cart_stuck(f: FieldScene) -> void:
	await f.say("Merlowe", "It's wedged in the doorway. Caught on something on the far side.", "merlowe", f.party[2].figure)


## From the passage side: it won't move this way either.
func _cart_stuck_back(f: FieldScene) -> void:
	await f.say("Merlowe", "That's the cart from the cave, from the back. Wedged solid.", "merlowe", f.party[2].figure)
	Actor.gesture(f.leader.figure, Actor.HAUL)
	await get_tree().create_timer(0.6).timeout
	await f.say("Albert", "Not even a wobble. We'll go round.", "albert", f.party[1].figure)


# --- Pieces -------------------------------------------------------------------

## The save point: a beige terminal half dug out of the rock by the miners,
## timber propped over it, a green screen with a blinking cursor, cables
## into the wall, and a faint hum with computer chirps (so you can hear
## which way it is).
func _terminal(near: Vector3) -> void:
	var wall := _nearest_wall(near)
	if wall == null:
		return
	var out: Vector3 = wall.get_meta("out")
	var face := wall.position - out * (wall.size.z / 2.0)
	var along := wall.basis.x.normalized()
	var at := face + along * (near - face).dot(along)
	at.y = 0.0
	var t := Props.node(self, at, rad_to_deg(atan2(-out.x, -out.z)))  # +Z into the room
	var beige := Color(0.7, 0.66, 0.56)
	var metal := Color(0.34, 0.35, 0.36)
	# Dug out of the rock: loose stone round it, timber propped over it.
	for s in [-1.0, 1.0]:
		Props.box(t, Vector3(0.22, 2.3, 0.22), Vector3(s * 0.85, 1.15, 0.15), WOOD)
	Props.box(t, Vector3(1.95, 0.22, 0.3), Vector3(0, 2.35, 0.15), WOOD_DARK)
	for k in 5:
		Props.box(t, Vector3(0.35, 0.25, 0.3), Vector3(_rng.randf_range(-1.1, 1.1), 0.12, _rng.randf_range(0.3, 0.9)), ROCK.darkened(0.15), Vector3(0, _rng.randf_range(0, 90), 0))
	# A metal desk, half in the rock.
	Props.box(t, Vector3(1.2, 0.08, 0.7), Vector3(0, 0.76, 0.2), metal)
	for s in [-1.0, 1.0]:
		Props.box(t, Vector3(0.08, 0.76, 0.6), Vector3(s * 0.55, 0.38, 0.2), metal.darkened(0.15))
	# The monitor: a deep beige box, the screen set into it.
	Props.box(t, Vector3(0.62, 0.52, 0.5), Vector3(0, 1.08, 0.12), beige)
	Props.box(t, Vector3(0.44, 0.38, 0.3), Vector3(0, 1.06, -0.2), beige.darkened(0.12))
	Props.box(t, Vector3(0.5, 0.38, 0.02), Vector3(0, 1.1, 0.375), Color(0.05, 0.11, 0.07))
	# The keyboard.
	Props.box(t, Vector3(0.56, 0.05, 0.2), Vector3(0, 0.83, 0.45), beige.darkened(0.05), Vector3(8, 0, 0))
	for row in 3:
		Props.box(t, Vector3(0.48, 0.012, 0.035), Vector3(0, 0.865 + row * 0.006, 0.39 + row * 0.05), beige.darkened(0.25), Vector3(8, 0, 0))
	# Cables into the rock.
	for k in 3:
		Props.box(t, Vector3(0.04, 0.04, 0.6), Vector3(-0.15 + k * 0.15, 0.85 - k * 0.12, -0.35), Color(0.12, 0.12, 0.12), Vector3(-25 + k * 15, 0, 0))
	# The screen's text, glowing faintly.
	screen = Label3D.new()
	screen.text = "> _"
	screen.font_size = 24
	screen.pixel_size = SCREEN_PIXEL
	# Kept inside the glass: wrapped to its width (less a margin).
	screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	screen.width = SCREEN_W / SCREEN_PIXEL
	screen.modulate = Color(0.55, 0.95, 0.62)
	screen.outline_size = 0
	screen.shaded = false
	screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	screen.position = Vector3(-0.21, 1.25, 0.39)
	t.add_child(screen)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 0.95, 0.6)
	glow.light_energy = 0.3
	glow.omni_range = 2.2
	glow.position = Vector3(0, 1.1, 0.7)
	t.add_child(glow)
	# The hum.
	hum = AudioStreamPlayer3D.new()
	hum.stream = MineDecor.hum_loop()
	hum.unit_size = 3.5
	hum.max_distance = 18.0
	hum.position = Vector3(0, 1.1, 0.3)
	t.add_child(hum)
	hum.play()
	_solid(Vector3(1.4, 1.4, 1.0), at - out * 0.3 + Vector3(0, 0.7, 0), rad_to_deg(wall.rotation.y))
	var use_at := Props.node(t, Vector3(0, 0, 0.7))
	_examine(use_at, "Use", _use_terminal)
	use_at.set_meta("save_terminal", true)  # (the field menu's Save uses it)


static var _hum: AudioStreamWAV = null
static var _tones := {}
const RATE := 22050


## The terminal's sound, made in code: a low hum and a little hiss under a
## slow, looping pattern of soft computer chirps (6 s, seamless).
static func hum_loop() -> AudioStreamWAV:
	if _hum:
		return _hum
	var seconds := 6.0
	var n := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# [start, pitch, length]
	var chirps := [[0.4, 1320.0, 0.05], [0.5, 1760.0, 0.04], [1.6, 990.0, 0.06], [2.9, 1480.0, 0.04],
			[3.0, 1320.0, 0.04], [3.1, 1175.0, 0.05], [4.4, 880.0, 0.08], [5.3, 1660.0, 0.03]]
	for i in n:
		var t := float(i) / RATE
		var v := 0.07 * sin(TAU * 110.0 * t) + 0.035 * sin(TAU * 220.0 * t) + 0.012 * (rng.randf() * 2.0 - 1.0)
		for c in chirps:
			var dt := t - float(c[0])
			if dt >= 0.0 and dt < float(c[2]):
				v += 0.16 * (1.0 - dt / float(c[2])) * (1.0 if sin(TAU * float(c[1]) * t) > 0.0 else -1.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	_hum = AudioStreamWAV.new()
	_hum.format = AudioStreamWAV.FORMAT_16_BITS
	_hum.mix_rate = RATE
	_hum.stereo = false
	_hum.data = data
	_hum.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hum.loop_begin = 0
	_hum.loop_end = n
	return _hum


## A short square-wave tone (made once per pitch and length).
static func tone(freq: float, seconds: float) -> AudioStreamWAV:
	var key := "%d:%d" % [int(freq), int(seconds * 1000.0)]
	if _tones.has(key):
		return _tones[key]
	var n := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var v := 0.3 * (1.0 - float(i) / n) * (1.0 if sin(TAU * freq * t) > 0.0 else -1.0)
		data.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	_tones[key] = w
	return w


## The shaft against the nearest wall to `near`: a timber-framed opening
## going up into the rock, a column of pale daylight falling through it,
## the rope hanging cut short and the rest of it coiled on the floor.
func _air_shaft(near: Vector3) -> void:
	var wall := _nearest_wall(near)
	if wall == null:
		return
	var out: Vector3 = wall.get_meta("out")
	var face := wall.position - out * (wall.size.z / 2.0)
	var along := wall.basis.x.normalized()
	var at := face + along * (near - face).dot(along)  # on the wall, level with the spot
	at.y = 0.0
	var yaw := rad_to_deg(atan2(-out.x, -out.z))  # the opening faces into the room
	var shaft := Props.node(self, at, yaw)
	# The opening: high up the rock face (a shaft coming down, not a way
	# in), timber framed, and the shaft's dark mouth showing in the rock
	# above it.
	var top := float(wall.size.y)
	Props.box(shaft, Vector3(0.95, 0.9, 0.1), Vector3(0, top - 0.6, 0.06), Color(0.05, 0.05, 0.05))
	for s in [-1.0, 1.0]:
		Props.box(shaft, Vector3(0.16, 1.05, 0.2), Vector3(s * 0.55, top - 0.6, 0.11), WOOD)
	Props.box(shaft, Vector3(1.3, 0.16, 0.22), Vector3(0, top - 1.1, 0.11), WOOD_DARK)  # the sill
	Props.box(shaft, Vector3(1.3, 0.16, 0.22), Vector3(0, top - 0.08, 0.11), WOOD_DARK)
	Props.box(shaft, Vector3(0.95, 0.02, 0.95), Vector3(0, top + 0.01, -0.48), Color(0.04, 0.04, 0.04))  # the hole, from above
	# Daylight slanting down out of it to the floor: a pale column
	# (dithered) and a light.
	var beam := Props.box(shaft, Vector3(0.75, top - 0.6, 0.55), Vector3(0, (top - 0.6) / 2.0, 0.55), Color(0.82, 0.85, 0.9), Vector3(-18, 0, 0))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Actor.fade(beam, 0.25, 0.01)
	Props.box(shaft, Vector3(1.0, 0.02, 0.9), Vector3(0, 0.02, 0.95), Color(0.42, 0.42, 0.4))  # the lit patch
	var light := OmniLight3D.new()
	light.light_color = Color(0.8, 0.86, 0.95)
	light.light_energy = 1.1
	light.omni_range = 4.5
	light.position = Vector3(0, top - 0.8, 0.7)
	shaft.add_child(light)
	# The rope: hanging out over the sill, cut off above head height
	# (frayed end); the rest coiled on the floor where it fell.
	Props.box(shaft, Vector3(0.05, 0.75, 0.05), Vector3(0.15, top - 1.45, 0.25), Color(0.55, 0.46, 0.32))
	for k in 3:
		Props.box(shaft, Vector3(0.02, 0.1, 0.02), Vector3(0.13 + k * 0.02, top - 1.85, 0.25), Color(0.6, 0.52, 0.38), Vector3(0, 0, -20 + k * 20))
	for k in 3:
		Props.cyl(shaft, 0.28 - k * 0.05, 0.28 - k * 0.05, 0.06, Vector3(-0.15, 0.04 + k * 0.06, 0.75), Color(0.55, 0.46, 0.32).darkened(k * 0.06), Vector3.ZERO, 8)
	_solid(Vector3(0.7, 0.4, 0.7), at + out * 0.75 + Vector3(0, 0.2, 0))
	var look_at := Props.node(shaft, Vector3(0, 0, 0.5))
	_examine(look_at, "Look", _look_at_shaft)


func _nearest_wall(near: Vector3) -> CSGBox3D:
	var walls := get_parent().get_node_or_null("Geometry")
	var best: CSGBox3D = null
	var best_d := 99.0
	for w in walls.get_children() if walls else []:
		if not (w is CSGBox3D and String(w.name).begins_with("Wall_")) or (w as CSGBox3D).size.x < 1.6:
			continue
		var box := w as CSGBox3D
		var out: Vector3 = box.get_meta("out", Vector3.ZERO)
		var face := box.position - out * (box.size.z / 2.0)
		var along := box.basis.x.normalized()
		var off := (near - face).dot(along)
		if absf(off) > box.size.x / 2.0 - 0.8:
			continue  # it has to fit on this wall
		var d := absf((near - face).dot(out))
		if d < best_d:
			best_d = d
			best = box
	return best


# --- Chests and switches (Thiago, 6 Dec) ----------------------------------------

## The chests in this room: id -> the chest (tests).
var chests := {}
const CHEST_WOOD := Color(0.4, 0.29, 0.19)
const CHEST_IRON := Color(0.33, 0.33, 0.35)
## An opened chest's lid: off, leaning against its right side ([position,
## rotation] of the hinge node, in the chest's space). The chest shows open
## from every side, its dark inside showing.
const LID_OFF := [Vector3(0.62, 0.0, 0.29), Vector3(0, 0, -72)]


## A chest: a low wooden box with iron bands and a lid on a hinge at the
## back. `contents`: {"item": Equipment id} or {"marks": n}. Opened once
## (flag "chest:<id>"), its lid stays up and it's empty.
## locked_by: a flag (a lever's gate) that has to be set before it can be
## opened; until then it can't be reached through the bars (Thiago, 6 Dec).
func _chest(id: String, at: Vector3, yaw: float, contents: Dictionary, locked_by := "") -> Node3D:
	var c := Props.node(self, at, yaw)
	c.name = "Chest_" + id
	c.set_meta("contents", contents)
	c.set_meta("chest_id", id)
	Props.box(c, Vector3(0.9, 0.46, 0.58), Vector3(0, 0.23, 0), CHEST_WOOD)
	Props.box(c, Vector3(0.78, 0.02, 0.46), Vector3(0, 0.465, 0), Color(0.09, 0.07, 0.05))  # the dark inside
	for bx in [-0.32, 0.32]:
		Props.box(c, Vector3(0.06, 0.48, 0.6), Vector3(bx, 0.23, 0), CHEST_IRON)
	var hinge := Props.node(c, Vector3(0, 0.46, 0.29))
	hinge.name = "Lid"
	Props.box(hinge, Vector3(0.92, 0.14, 0.6), Vector3(0, 0.07, -0.3), CHEST_WOOD.lightened(0.06))
	for bx in [-0.32, 0.32]:
		Props.box(hinge, Vector3(0.06, 0.16, 0.62), Vector3(bx, 0.07, -0.3), CHEST_IRON)
	Props.box(hinge, Vector3(0.12, 0.12, 0.04), Vector3(0, 0.0, -0.61), Color(0.62, 0.5, 0.28))  # the clasp
	_solid(Vector3(0.95, 0.6, 0.62), at + Vector3(0, 0.3, 0), yaw)
	chests[id] = c
	if FieldState.flag("chest:" + id):
		hinge.position = LID_OFF[0]
		hinge.rotation_degrees = LID_OFF[1]
	else:
		var look := Props.node(c, Vector3(0, 0, -0.55))
		look.name = "Open"
		_examine(look, "Open", func(f: FieldScene): await _open_chest(f, c))
		if locked_by != "" and not FieldState.flag(locked_by):
			look.remove_from_group("talkable")
			c.set_meta("locked_by", locked_by)
	return c


## Opening a chest: the lid swings up, the jingle, what was in it.
func _open_chest(f: FieldScene, c: Node3D) -> void:
	var id := String(c.get_meta("chest_id"))
	if FieldState.flag("chest:" + id):
		return
	FieldState.set_flag("chest:" + id)
	var look := c.get_node_or_null("Open")
	if look:
		look.remove_from_group("talkable")
	_sound(MineDecor.tone(180.0, 0.12), -14.0)
	# The lid lifts off and is set down leaning on the chest's side (Thiago,
	# 6 Dec: it should look open from anywhere).
	var lid := c.get_node("Lid") as Node3D
	var tween := create_tween()
	tween.tween_property(lid, "position", lid.position + Vector3(0, 0.25, 0), 0.18).set_ease(Tween.EASE_OUT)
	tween.tween_property(lid, "position", LID_OFF[0], 0.32).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(lid, "rotation_degrees", LID_OFF[1], 0.32).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_sound(MineDecor.tone(140.0, 0.08), -16.0)
	var contents: Dictionary = c.get_meta("contents")
	var parts: Array[String] = []
	if contents.has("item"):
		var item_id := String(contents["item"])
		FieldState.gain_item(item_id)
		parts.append("the *%s*" % Equipment.item_name(item_id))
	if contents.has("marks"):
		var amt := int(contents["marks"])
		FieldState.marks += amt
		parts.append("*%d Marks*" % amt)
	if contents.has("pouch"):
		var p_dict: Dictionary = contents["pouch"]
		for p_key in p_dict:
			var item_name := String(p_key)
			var qty := int(p_dict[p_key])
			var res := FieldState.add_pouch_item(item_name, qty)
			parts.append(FieldState.describe_pouch_gain(item_name, qty, res))
	if parts.size() == 1:
		await f.announce("Found %s." % parts[0])
	elif parts.size() == 2:
		await f.announce("Found %s and %s." % [parts[0], parts[1]])
	elif parts.size() > 2:
		var lead := ", ".join(parts.slice(0, parts.size() - 1))
		await f.announce("Found %s, and %s." % [lead, parts[parts.size() - 1]])


## A gate of bars that a lever opens (flag `flag`): the bars slide down into
## the floor and their block goes. Returns [gate, lever].
func _lever_gate(flag: String, gate_at: Vector3, gate_yaw: float, width: float, lever_at: Vector3, lever_yaw: float) -> Array:
	var gate := Props.node(self, gate_at, gate_yaw)
	gate.name = "Gate"
	var n := maxi(int(width / 0.22), 2)
	for k in n + 1:
		Props.box(gate, Vector3(0.05, 2.0, 0.05), Vector3(-width / 2.0 + width * k / n, 1.0, 0), CHEST_IRON)
	for y in [0.15, 1.0, 1.9]:
		Props.box(gate, Vector3(width, 0.06, 0.07), Vector3(0, y, 0), CHEST_IRON.darkened(0.2))
	var block := _solid(Vector3(width, 2.0, 0.2), gate_at + Vector3(0, 1.0, 0), gate_yaw)
	gate.set_meta("block", block)
	var lever := Props.node(self, lever_at, lever_yaw)
	lever.name = "Lever"
	Props.box(lever, Vector3(0.3, 0.42, 0.08), Vector3(0, 1.05, 0), CHEST_IRON.darkened(0.25))  # the plate on the wall
	var arm := Props.node(lever, Vector3(0, 1.05, -0.06))
	arm.name = "Arm"
	Props.box(arm, Vector3(0.05, 0.32, 0.05), Vector3(0, 0.14, 0), CHEST_IRON.lightened(0.15))
	Props.box(arm, Vector3(0.09, 0.09, 0.09), Vector3(0, 0.3, 0), Color(0.6, 0.18, 0.14))
	# (Thiago, 6 Dec: easy to miss.) A hazard-striped frame round the plate
	# and a lamp over it: red while the gate's shut, green once it's open,
	# glowing a little so it shows across a dark room.
	Props.box(lever, Vector3(0.44, 0.56, 0.05), Vector3(0, 1.05, 0.02), Color(0.46, 0.39, 0.2))
	for k in 4:
		Props.box(lever, Vector3(0.06, 0.05, 0.055), Vector3(-0.19 + k * 0.127, 0.8, 0.01), Color(0.16, 0.14, 0.11), Vector3(0, 0, 40))
		Props.box(lever, Vector3(0.06, 0.05, 0.055), Vector3(-0.19 + k * 0.127, 1.3, 0.01), Color(0.16, 0.14, 0.11), Vector3(0, 0, 40))
	var lamp := Props.glow(lever, Vector3(0.12, 0.12, 0.1), Vector3(0, 1.45, -0.02), LAMP_SHUT)
	lamp.name = "Lamp"
	var glow := Props.light(lever, Vector3(0, 1.45, -0.3), LAMP_SHUT, 0.8, 2.6)
	glow.name = "LampGlow"
	if FieldState.flag(flag):
		arm.rotation_degrees.x = 140.0
		gate.position.y = -2.1
		block.use_collision = false
		_lever_lamp(lever, true)
	else:
		arm.rotation_degrees.x = 40.0
		var look := Props.node(lever, Vector3(0, 0, -0.5))
		look.name = "Pull"
		_examine(look, "Pull", func(f: FieldScene): await _pull_lever(f, flag, gate, lever))
	return [gate, lever]


const LAMP_SHUT := Color(0.78, 0.26, 0.2)
const LAMP_OPEN := Color(0.36, 0.72, 0.4)


## The lever's lamp: green (open) or red.
func _lever_lamp(lever: Node3D, open: bool) -> void:
	var col := LAMP_OPEN if open else LAMP_SHUT
	var lamp := lever.get_node_or_null("Lamp") as MeshInstance3D
	if lamp and lamp.material_override is StandardMaterial3D:
		(lamp.material_override as StandardMaterial3D).albedo_color = col
	var glow := lever.get_node_or_null("LampGlow") as OmniLight3D
	if glow:
		glow.light_color = col


func _pull_lever(f: FieldScene, flag: String, gate: Node3D, lever: Node3D) -> void:
	if FieldState.flag(flag):
		return
	FieldState.set_flag(flag)
	# (Thiago, 8 Dec) The room's enemies stop where they are, sight and
	# all, while the lever's pulled and the gate goes down; they carry on
	# after. (Each as it was: one already stopped stays stopped.)
	var held := {}
	var list := f.room.get_node_or_null("Enemies")
	for e in (list.get_children() if list else []):
		if e is FieldEnemy:
			held[e] = e.process_mode
			e.process_mode = Node.PROCESS_MODE_DISABLED
	var look := lever.get_node_or_null("Pull")
	if look:
		look.remove_from_group("talkable")
	var arm := lever.get_node("Arm") as Node3D
	var pull := create_tween()
	pull.tween_property(arm, "rotation_degrees:x", 140.0, 0.35).set_trans(Tween.TRANS_BACK)
	await pull.finished
	_sound(MineDecor.tone(90.0, 0.6), -10.0)
	_lever_lamp(lever, true)
	# The gate, from where the party stands.
	f.frame([f.leader.global_position, gate.global_position + Vector3(0, 1.0, 0)], 0.6)
	var sink := create_tween()
	sink.tween_property(gate, "position:y", -2.1, 1.4).set_trans(Tween.TRANS_SINE)
	await sink.finished
	var block: CSGBox3D = gate.get_meta("block")
	block.use_collision = false
	# Whatever was shut away behind it can be opened now.
	for id in chests:
		var c: Node3D = chests[id]
		if String(c.get_meta("locked_by", "")) == flag:
			c.remove_meta("locked_by")
			var open_at := c.get_node_or_null("Open")
			if open_at and not FieldState.flag("chest:" + String(id)):
				open_at.add_to_group("talkable")
	f.show_message("Something opened.", 2.5)
	await get_tree().create_timer(0.4).timeout
	for e in held:
		if is_instance_valid(e):
			e.process_mode = held[e]


## Something Confirm can be used on, in a dungeon ("Read", "Push"...).
func _examine(node: Node3D, verb: String, action: Callable) -> void:
	node.add_to_group("talkable")
	node.set_meta("examine", verb)
	node.set_meta("on_talk", action)


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


func _rails(path: Array[Vector3]) -> void:
	for j in range(1, path.size()):
		var a := path[j - 1]
		var b := path[j]
		var d := b - a
		d.y = 0.0
		var length := d.length()
		if length < 0.05:
			continue
		var yaw := rad_to_deg(atan2(-d.x, -d.z))
		var mid := (a + b) / 2.0
		var side := Vector3(-d.z, 0, d.x).normalized()
		for s in [-0.5, 0.5]:
			Props.box(self, Vector3(0.08, 0.1, length + 0.05), mid + side * s + Vector3(0, 0.1 + (j % 2) * 0.002, 0), Props.RUST_DARK, Vector3(0, yaw, 0))
		var ties := int(length / 0.75)
		for k in ties:
			Props.box(self, Vector3(1.5, 0.08, 0.22), a + d * ((k + 0.5) / float(ties)) + Vector3(0, 0.04, 0), Color(0.3, 0.23, 0.17), Vector3(0, yaw, 0))


## A timber frame across a tunnel at `at` (going along `dir`): posts out to
## the walls, a beam over, maybe a lamp hung from it.
func _frame_across(at: Vector3, dir: Vector3, lamp: bool, lit: bool) -> void:
	var side := Vector3(-dir.z, 0, dir.x).normalized()
	var half := _half_width(at, side)
	var yaw := rad_to_deg(atan2(-side.x, -side.z)) + 90.0
	for s in [-1.0, 1.0]:
		Props.box(self, Vector3(0.28, 2.7, 0.28), at + side * s * (half - 0.15) + Vector3(0, 1.35, 0), WOOD)
	Props.box(self, Vector3(half * 2.0 + 0.2, 0.3, 0.32), at + Vector3(0, 2.75, 0), WOOD_DARK, Vector3(0, yaw - 90.0, 0))
	# Cobwebs in the corners between the posts and the beam (some frames).
	if _rng.randf() < 0.6:
		var s := -1.0 if _rng.randf() < 0.5 else 1.0
		var corner := at + side * s * (half - 0.35) + Vector3(0, 2.45, 0)
		Props.cyl(self, 0.0, 0.42, 0.01, corner, Color(0.62, 0.61, 0.58), Vector3(90, yaw - 90.0, 180.0 if s > 0 else 0.0), 3)
	if lamp:
		Props.box(self, Vector3(0.03, 0.3, 0.03), at + Vector3(0, 2.45, 0), IRON)
		if lit:
			Props.glow(self, Vector3(0.2, 0.26, 0.2), at + Vector3(0, 2.2, 0), Props.LAMP)
			Props.light(self, at + Vector3(0, 2.0, 0), Props.LAMP, 1.1, 6.0)
		else:
			Props.box(self, Vector3(0.2, 0.26, 0.2), at + Vector3(0, 2.2, 0), IRON)  # out, the oil gone


## How far the walls are either side of a point (across `side`).
func _half_width(at: Vector3, side: Vector3) -> float:
	var best := 2.0
	var walls := get_parent().get_node_or_null("Geometry")
	if walls == null:
		return best
	var found := 99.0
	for w in walls.get_children():
		if not (w is CSGBox3D and w.is_in_group("wall")):
			continue
		var box := w as CSGBox3D
		# Where the line across meets this wall's inner face.
		var out: Vector3 = box.get_meta("out", Vector3.ZERO)
		if out == Vector3.ZERO:
			continue
		var face := box.position - out * (box.size.z / 2.0)
		for s in [-1.0, 1.0]:
			var ray: Vector3 = side * s
			var denom: float = ray.dot(out)
			if denom <= 0.05:
				continue
			var t := (face - at).dot(out) / denom
			if t <= 0.0 or t > 6.0:
				continue
			var hit := at + ray * t
			var along := box.basis.x.normalized()
			if absf((hit - box.position).dot(along)) <= box.size.x / 2.0:
				found = minf(found, t)
	return found if found < 99.0 else best


func _post_lamp(at: Vector3, lit: bool) -> void:
	Props.box(self, Vector3(0.18, 2.2, 0.18), at + Vector3(0, 1.1, 0), WOOD)
	Props.box(self, Vector3(0.5, 0.12, 0.12), at + Vector3(0.2, 2.1, 0), WOOD_DARK)
	Props.box(self, Vector3(0.03, 0.16, 0.03), at + Vector3(0.4, 2.0, 0), IRON)
	if lit:
		Props.glow(self, Vector3(0.2, 0.26, 0.2), at + Vector3(0.4, 1.83, 0), Props.LAMP)
		Props.light(self, at + Vector3(0.4, 1.7, 0), Props.LAMP, 1.2, 7.0)
	else:
		Props.box(self, Vector3(0.2, 0.26, 0.2), at + Vector3(0.4, 1.83, 0), IRON)
	_solid(Vector3(0.3, 2.0, 0.3), at + Vector3(0, 1.0, 0))


func _coal_cart(at: Vector3, yaw_deg: float, loaded: bool) -> Node3D:
	return Props.minecart(self, at, yaw_deg, loaded, _rng)


func _crate(at: Vector3, yaw_deg: float) -> void:
	var c := Props.node(self, at, yaw_deg)
	c.name = "Crate"
	Props.tbox(c, Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0), WOOD, "wood", Vector3.ZERO, false, true)
	Props.box(c, Vector3(0.84, 0.10, 0.84), Vector3(0, 0.64, 0), WOOD_DARK)
	Props.box(c, Vector3(0.84, 0.10, 0.84), Vector3(0, 0.16, 0), WOOD_DARK)


func _pick(at: Vector3, yaw_deg: float) -> void:
	var p := Props.node(self, at, yaw_deg)
	Props.box(p, Vector3(0.06, 0.06, 1.0), Vector3(0, 0.05, 0), WOOD)
	Props.box(p, Vector3(0.7, 0.06, 0.08), Vector3(0, 0.06, -0.48), IRON, Vector3(0, 0, 0))


func _shovel(at: Vector3, yaw_deg: float) -> void:
	var p := Props.node(self, at, yaw_deg)
	Props.box(p, Vector3(0.06, 0.06, 1.1), Vector3(0, 0.05, 0), WOOD)
	Props.box(p, Vector3(0.3, 0.04, 0.35), Vector3(0, 0.05, -0.68), IRON)


func _rubble(at: Vector3, radius: float) -> void:
	for k in 11:
		var s := _rng.randf_range(0.32, 0.82)
		var off := Vector3(_rng.randf_range(-radius, radius), s * 0.26, _rng.randf_range(-radius, radius) * 0.6)
		var sc := Vector3(s * _rng.randf_range(0.85, 1.35), s * _rng.randf_range(0.55, 0.92), s * _rng.randf_range(0.85, 1.35))
		Props.rock(self, sc, at + off, ROCK.darkened(_rng.randf_range(0.0, 0.25)),
				Vector3(_rng.randf_range(-20, 20), _rng.randf_range(0, 360), _rng.randf_range(-20, 20)), "rock")
	_solid(Vector3(radius * 1.6, 0.8, radius), at + Vector3(0, 0.4, 0))


## Black coal showing in the walls near a spot.
func _seam(at: Vector3, reach: float) -> void:
	var walls := get_parent().get_node_or_null("Geometry")
	if walls == null:
		return
	for w in walls.get_children():
		if not (w is CSGBox3D and w.is_in_group("wall")) or (w as Node3D).position.distance_to(at) > reach + 2.0:
			continue
		var box := w as CSGBox3D
		var out: Vector3 = box.get_meta("out", Vector3.ZERO)
		# On the wall itself, so it's cut away with it.
		var local_out: Vector3 = box.basis.inverse() * out
		var face := -local_out * (box.size.z / 2.0)
		for k in 3:
			var p := face + Vector3(_rng.randf_range(-box.size.x * 0.4, box.size.x * 0.4), 0, 0) - local_out * 0.04
			Props.rock(box, Vector3(_rng.randf_range(0.95, 1.9), _rng.randf_range(0.38, 0.75), 0.24),
					p + Vector3(0, _rng.randf_range(0.6, 2.2) - box.size.y / 2.0, 0), COAL,
					Vector3(0, 0, _rng.randf_range(-14, 14)), "rock", true)


## Props along the walls of the bigger rooms: timber posts here and there,
## loose stones at their feet.
func _wall_dressing() -> void:
	if kind == "tunnel":
		return  # (the tunnel has its frames)
	var walls := get_parent().get_node_or_null("Geometry")
	if walls == null:
		return
	var secret_spot := spot("secret") if kind == "cave" else null
	var every := 3 if kind == "cave" else 5
	var n := 0
	for w in walls.get_children():
		if not (w is CSGBox3D and String(w.name).begins_with("Wall_")):
			continue
		var box := w as CSGBox3D
		if box.size.x < 2.6:
			continue
		n += 1
		if not box.visible:
			continue  # (opened up: the hidden way out of the Compound)
		var out: Vector3 = box.get_meta("out", Vector3.ZERO)
		var face := box.position - out * (box.size.z / 2.0)
		if secret_spot != null and Vector2(face.x - secret_spot.position.x, face.z - secret_spot.position.z).length() < 2.0:
			continue  # keep timber posts/rocks clear of the secret passage mouth
		if n % every == 0:
			# A timber against the wall: flat on it, no taller than it, and on
			# the wall itself (hidden with it when it's cut away), so it never
			# stands against nothing (Thiago, 5 Dec: they looked like they were
			# floating).
			var top := box.position.y + box.size.y / 2.0 - 0.08
			var post := Props.box(self, Vector3(0.26, top, 0.26), face - out * 0.13 + Vector3(0, top / 2.0, 0), WOOD)
			var cap := Props.box(self, Vector3(0.24, 0.24, 0.5), face - out * 0.2 + Vector3(0, top - 0.2, 0), WOOD_DARK, Vector3(0, rad_to_deg(atan2(-out.x, -out.z)), 0))
			for piece in [post, cap]:
				piece.reparent(box, true)
		elif n % 2 == 0:
			# A faceted boulder seated at the foot of the wall (floor level, never
			# floating mid-wall). Parented to the wall so it hides on cutaway.
			var s := _rng.randf_range(0.42, 0.78)
			var floor_y := box.position.y - box.size.y * 0.5
			var at_foot := Vector3(face.x, floor_y, face.z) - out * (s * 0.25) + Vector3(0, s * 0.26, 0)
			var rock := Props.rock(self, Vector3(s * 1.15, s * 0.72, s * 0.95), at_foot,
					ROCK.darkened(_rng.randf_range(0.08, 0.20)),
					Vector3(_rng.randf_range(-8, 8), rad_to_deg(atan2(-out.x, -out.z)) + _rng.randf_range(-25, 25), _rng.randf_range(-8, 8)), "rock")
			rock.name = "WallRock"
			rock.reparent(box, true)


# --- The way out (the Prologue's ending; Thiago, 23 Nov) -------------------
## The hidden way up from the Compound comes out in the cave's west wall,
## a little north of the cart: a slab of rock that slides aside. Shut (just
## the wall) until Wyr comes up it ("secret_path_open"); then an opening
## with a dark way behind, the slab leaning beside it.
const CAVE_ROCK := Color(0.36, 0.32, 0.28)
var _slab: Node3D = null


func _secret_way() -> void:
	var s := spot("secret")
	if s == null or not FieldState.flag("secret_path_open"):
		return
	var wall := get_parent().get_node_or_null("Geometry/Wall_2") as CSGBox3D
	if wall == null:
		return
	var wall_xform := wall.transform
	var wall_out: Vector3 = wall.get_meta("out", Vector3.ZERO)
	wall.remove_from_group("wall")
	wall.use_collision = false
	wall.visible = false
	wall.queue_free()
	# WayWall_cp_left_0 overlaps straight across Wall_2 (X -13.15..-8.26, Z -2.04..-0.29),
	# blocking the secret opening once the reunion camera releases. Remove it too.
	var overlap_wall := get_parent().get_node_or_null("Geometry/WayWall_cp_left_0") as CSGBox3D
	if overlap_wall != null:
		overlap_wall.remove_from_group("wall")
		overlap_wall.use_collision = false
		overlap_wall.visible = false
		overlap_wall.queue_free()
	var frame := Node3D.new()
	frame.name = "SecretWay"
	add_child(frame)
	frame.transform = wall_xform
	frame.position.y = 0.0
	# Slim rock jambs with an open top (no overhead lintel) so the passage
	# stays unmistakably open from the normal high-angle cave camera too.
	for x: float in [-1.20, 1.20]:
		var jamb := CSGBox3D.new()
		jamb.size = Vector3(0.55, 2.6, 0.9)
		jamb.position = Vector3(x, 1.3, 0)
		jamb.use_collision = true
		jamb.material = _plain(CAVE_ROCK)
		jamb.add_to_group("wall")
		jamb.set_meta("out", wall_out)
		frame.add_child(jamb)
	var way := CSGBox3D.new()  # (the floor through the opening)
	way.size = Vector3(1.7, 0.5, 2.6)
	way.position = Vector3(0, -0.25, 1.2)
	way.use_collision = true
	way.material = _plain(Color(0.17, 0.15, 0.13))
	frame.add_child(way)
	Props.box(frame, Vector3(1.9, 2.4, 0.2), Vector3(0, 1.2, 2.3), Color(0.03, 0.03, 0.035))
	for side in [-1.0, 1.0]:
		var sidewall := CSGBox3D.new()
		sidewall.size = Vector3(0.3, 2.6, 2.4)
		sidewall.position = Vector3(side * 0.95, 1.3, 1.3)
		sidewall.use_collision = true
		sidewall.material = _plain(CAVE_ROCK.darkened(0.3))
		frame.add_child(sidewall)
	# A little light inside once it's open (the way Wyr came: Aurora's glow).
	_secret_light = Props.light(frame, Vector3(0, 1.6, 0.9), Color(0.6, 0.78, 0.9), 0.0, 4.0)
	if FieldState.flag("reunion"):
		_secret_light.light_energy = 1.3
	# The slab: in the opening until it slides aside (the first time).
	_slab = Props.node(frame, Vector3.ZERO, 0.0)
	Props.tbox(_slab, Vector3(1.65, 2.2, 0.35), Vector3(0, 1.1, 0), CAVE_ROCK.darkened(0.05), "rock", Vector3.ZERO, false, true)
	Props.tbox(_slab, Vector3(0.5, 0.4, 0.37), Vector3(-0.4, 1.6, 0), CAVE_ROCK.darkened(0.12), "rock", Vector3(0, 0, 20), false, true)
	_slab.position = Vector3(0, 0, -0.35) if not FieldState.flag("reunion") else _slab_aside()
	if FieldState.flag("reunion"):
		_slab.rotation_degrees.y = 12.0


## The reunion: the cave's walking grid (built once the way's open), the
## area it covers (x, z), and where Wyr steps out to (in the way's space:
## out of the opening and clear of the cart).
var _nav: FieldNav = null
const REUNION_AREA := Rect2(-18.0, -14.0, 36.0, 30.0)
const REUNION_WYR := Vector3(0.0, 0.0, -7.0)  # (the open middle of the cave: 3 m clear all round)
## The direction the reunion's shot looks from, and how far and high.
const REUNION_FROM := Vector3(1, 0, 0.6)
const REUNION_SHOT := Vector2(3.0, 2.7)


## (Tests) The points Wyr walked through in the reunion.
var reunion_path: Array = []


## Whether a straight walk from a to b keeps clear of everything (the
## walking grid, with a body's width either side).
func straight_clear(a: Vector3, b: Vector3) -> bool:
	if _nav == null:
		return true
	var d := b - a
	d.y = 0.0
	var side := Vector3(-d.z, 0, d.x).normalized() * 0.25
	var n := maxi(int(d.length() / 0.2), 1)
	# (Starting in a doorway: the grid counts its cells as wall; only what
	# comes after it counts.)
	var out_of_door := false
	for k in n + 1:
		var p := a + d * (float(k) / n)
		var hit := _nav.blocked(p) or _nav.blocked(p + side) or _nav.blocked(p - side)
		if not hit:
			out_of_door = true
		elif out_of_door or d.length() * float(k) / n > 2.5:
			return false
	return true


## Walks someone (an NPC) to a point round anything in the way, at a pace
## (m/s); returns when they're there.
func _walk_round(c: Combatant, to: Vector3, pace: float) -> void:
	var points: Array = _nav.route(c.global_position, to) if _nav else [to]
	for p in points:
		if not (is_instance_valid(c) and is_inside_tree()):
			return
		var local := to_local(Vector3(p.x, c.global_position.y, p.z))
		var dist := Vector2(local.x - c.position.x, local.z - c.position.z).length()
		if dist < 0.05:
			continue
		await Actor.walk(c, local, dist / pace).finished


## The service way's light (on as the slab slides).
var _secret_light: Light3D = null


func _slab_aside() -> Vector3:
	return Vector3(1.95, 0, -0.95)


## A sound made in code (MineDecor.tone etc.), at the sound volume.
func _sound(stream: AudioStream, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	var percent := Settings.sound_volume() * Settings.master_volume() / 100.0
	p.volume_db = db + linear_to_db(maxf(percent, 0.01) / 100.0)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _plain(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


## Wyr comes up into the cave; Albert and Merlowe are on their way down with
## two soldiers and lanterns. Wyr tells them about Aurora (Thiago, 23 Nov:
## Wyr tells them). Then the camp, at night. Lines by Claude (Thiago to
## review).
func _reunion() -> void:
	var f := field
	await get_tree().process_frame
	if f == null or not is_inside_tree() or f.in_scene:
		return
	FieldState.set_flag("reunion")
	Actor.sheathe(f.leader.figure)  # (the sword away before it starts)
	await f.scene_begin()
	var wyr := f.leader.figure
	var frame := get_node_or_null("SecretWay") as Node3D
	if frame:
		# Just behind the slab (in the opening, short of the way back down),
		# then out as it grinds aside.
		var face := f.leader.global_rotation.y
		f.leader.place(frame.to_global(Vector3(0, 0, 0.3)), face)
		# From high above the way's far side, looking down it into the cave:
		# the slab, the opening as it clears, Wyr walking out (Thiago, 23
		# Nov: from the room's own view the way never showed).
		f.camera.hold_shot(frame.to_global(Vector3(0.6, 7.5, 6.0)), frame.to_global(Vector3(0, 0.4, -1.0)), 0.6)
		await get_tree().create_timer(0.8).timeout
		_sound(MineDecor.tone(60.0, 1.2), -12.0)
		var slide := create_tween().set_parallel()
		slide.tween_property(_slab, "position", _slab_aside(), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		slide.tween_property(_slab, "rotation_degrees:y", 12.0, 1.6)
		if _secret_light:
			slide.tween_property(_secret_light, "light_energy", 1.3, 1.6)
		await slide.finished
		# Out and clear of the stuck cart and the rock either side, round
		# things, not through them (Thiago, 23 Nov: Wyr stood behind the cart).
		_nav = FieldNav.build(get_parent(), REUNION_AREA)
		var out := frame.to_global(REUNION_WYR)
		# Straight out down the middle of the opening first, then straight on
		# to the spot if nothing's in the way: no curving close to the
		# opening's sides (Thiago, 5 Dec: Wyr grazed the wall).
		var mouth := frame.to_global(Vector3(0, 0, -1.8))
		reunion_path = [f.leader.global_position, mouth]
		f.leader.run_to(Vector3(mouth.x, f.leader.global_position.y, mouth.z), 1.6)
		await f.leader.arrived
		var rest: Array = [out] if straight_clear(mouth, out) else Array(_nav.route(f.leader.global_position, out))
		for p in rest:
			reunion_path.append(p)
			f.leader.run_to(Vector3(p.x, f.leader.global_position.y, p.z), 1.6)
			await f.leader.arrived
		f.camera.release_shot()
	await f.say("Wyr", "...The mine. I'm back in the mine.", "wyr", wyr, "surprised")
	await f.say("Aurora", "Just as I thought. Those old service ways go everywhere.", "aurora", null)
	# Voices from the tunnel; lanterns coming.
	var from := _at("from_tunnel") + Vector3(0, 0, 2.0)
	var albert := Npc.make(self, Cast.ALBERT, from, PI)
	var merlowe := Npc.make(self, Cast.MERLOWE, from + Vector3(0.9, 0, 0.6), PI)
	var s1 := Npc.make(self, Npc.soldier_look(31, {"hat": "helmet", "tool": "lantern"}), from + Vector3(-0.8, 0, 1.4), PI)
	var s2 := Npc.make(self, Npc.soldier_look(32, {"hat": "helmet", "tool": "lantern"}), from + Vector3(0.6, 0, 2.0), PI)
	for c in [s1, s2]:
		Props.light(c, Vector3(0.3, 1.0, -0.3), Color(1.0, 0.75, 0.45), 1.2, 5.0)
	# Happy music (Thiago, 23 Nov): they've found Wyr.
	FieldScene.music_hold = "reunion"
	Sfx.music("reunion")
	await f.say("Merlowe", "...over here! I heard something over here!", "merlowe", merlowe)
	f.face_toward(wyr, to_global(from))
	f.frame([f.leader.global_position, to_global(from + Vector3(0, 0, -2.0))], 1.0, REUNION_FROM)
	# They walk up round the carts and crates, not through them (Thiago, 23
	# Nov).
	if _nav == null:
		_nav = FieldNav.build(get_parent(), REUNION_AREA)
	var lead := f.leader.global_position
	# They stop in an arc in front of Wyr, on the side they came from (no
	# walking round behind; Thiago, 24 Nov), and the camera looks at them
	# over Wyr's shoulder from the other side.
	var toward := to_global(from) - lead
	toward.y = 0.0
	toward = toward.normalized()
	var to_cam := -toward
	var side := Vector3(-to_cam.z, 0, to_cam.x)
	var left := [4]
	var spots := [lead - to_cam * 1.5 - side * 1.0, lead - to_cam * 1.5 + side * 1.0,
			lead - to_cam * 1.6 - side * 2.3, lead - to_cam * 1.6 + side * 2.3]
	for w in [[albert, spots[0], 1.2], [merlowe, spots[1], 1.25], [s1, spots[2], 1.1], [s2, spots[3], 1.1]]:
		var go := func():
			await _walk_round(w[0], w[1], w[2])
			left[0] -= 1
		go.call()
	while left[0] > 0 and is_inside_tree():
		await get_tree().process_frame
	for c in [albert, merlowe, s1, s2]:
		f.face_toward(c, f.leader.global_position)
	f.face_toward(wyr, (albert.global_position + merlowe.global_position) / 2.0)
	var middle := (lead + albert.global_position + merlowe.global_position) / 3.0
	f.camera.hold_shot(lead + to_cam * REUNION_SHOT.x + Vector3(0, REUNION_SHOT.y, 0), middle + Vector3(0, 1.0, 0), 0.8)
	await f.say("Merlowe", "Wyr! You're alive!", "merlowe", merlowe, "surprised")
	await f.say("Albert", "We brought help, like we said... wait, where did you come from? That wall was solid rock!", "albert", albert, "surprised")
	await f.say("Wyr", "There's a way through. It goes all the way down to the ruins.", "wyr", wyr)
	await f.say("Merlowe", "Your helmet... your shield. Wyr, what happened down there?", "merlowe", merlowe, "worried")
	await f.say("Wyr", "That machine cornered me, and the floor gave way. We both fell. I fought it.", "wyr", wyr)
	await f.say("Wyr", "I wouldn't have made it alone. Someone helped me.", "wyr", wyr)
	await f.say("Albert", "Someone? Down there?", "albert", albert)
	await f.say("Wyr", "Her. She's called Aurora. She spoke to me... inside my head. She healed my arm.", "wyr", wyr)
	await f.say("Albert", "...Right. Inside your head.", "albert", albert, "worried")
	await f.say("Merlowe", "That bracer's glowing, though. That's not something you hit your head and imagine.", "merlowe", merlowe, "worried")
	await f.say("Aurora", "They don't believe you. That's all right. Neither would I.", "aurora", null)
	await f.say("Soldier", "Let's get them out of here. Can you walk?", "soldier", s1)
	await f.say("Wyr", "I can walk.", "wyr", wyr)
	await f.say("Merlowe", "Then the camp. The Captain will want to hear all of this.", "merlowe", merlowe)
	FieldState.set_flag("prologue_night")
	await f._fade_to(1.0)
	f._load_room(FieldScene.OUTSKIRTS, "from_mine")  # (this decor goes with the room: nothing after)
