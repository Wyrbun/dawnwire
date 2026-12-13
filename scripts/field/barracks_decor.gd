class_name BarracksDecor
extends Node3D
## Inside the Guard Base's barracks (Thiago, 9 Dec): the old hangar's
## ribbed vault, rows of bunks along both walls, lockers, a stove, a table
## where Wyr's squad plays cards. The squad: the pair from the road ambush
## in the Prologue (the one who shouted for help, and the one who was hurt,
## healed now). Wyr's own bunk at the end: lying down heals HP, free (no
## save; that's the Inn's book).

const HALF_X := 7.0
const HALF_Z := 4.0
const ENTRY := Vector3(0, 0, 3.0)
const TABLE_AT := Vector3(1.6, 0, -0.2)
const WYR_BUNK := Vector3(-5.6, 0, -2.4)
const VAULT := Color(0.46, 0.46, 0.43)
const FLOOR := Color(0.38, 0.33, 0.27)
const WOOD := Color(0.42, 0.31, 0.19)

var field: FieldScene = null
var nav: FieldNav
var corin: Combatant
var dace: Combatant
var bunk: Node3D
## Tests: rested in the bunk.
var rested := false


func _ready() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).music = "round_select"
	_room()
	_bunks()
	_table()
	_people()
	_build_nav.call_deferred()


func _solid(size: Vector3, at: Vector3) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


func _room() -> void:
	Props.tbox(self, Vector3(HALF_X * 2, 0.2, HALF_Z * 2), Vector3(0, -0.1, 0), FLOOR, "wood")
	for x in range(-6, 7, 2):
		Props.box(self, Vector3(0.04, 0.005, HALF_Z * 2), Vector3(x, 0.002, 0), FLOOR.darkened(0.15))
	# The vault: ribbed sheet down both sides, curving over (the camera
	# looks in from above the south side, so that side stays low).
	for k in 8:
		var x := -HALF_X + 0.9 + k * 1.75
		Props.box(self, Vector3(0.14, 3.2, 0.2), Vector3(x, 1.6, -HALF_Z), VAULT.darkened(0.2), Vector3(12, 0, 0))
	Props.tbox(self, Vector3(HALF_X * 2, 3.2, 0.12), Vector3(0, 1.6, -HALF_Z - 0.08), VAULT, "corrugated", Vector3(12, 0, 0), true)
	Props.tbox(self, Vector3(HALF_X * 2, 0.6, 0.12), Vector3(0, 0.3, HALF_Z), VAULT.darkened(0.1), "corrugated", Vector3.ZERO, true)
	for sx: float in [-1.0, 1.0]:
		Props.tbox(self, Vector3(0.12, 3.4, HALF_Z * 2), Vector3(sx * HALF_X, 1.7, 0), VAULT.darkened(0.08), "corrugated", Vector3.ZERO, true)
	# Lamps hung from an overhead steel wire, a stove with its pipe, lockers.
	Props.box(self, Vector3(HALF_X * 2.0, 0.04, 0.04), Vector3(0, 3.25, -1.4), Props.STEEL_DARK)
	for x in [-4.0, 0.0, 4.0]:
		Props.box(self, Vector3(0.03, 0.35, 0.03), Vector3(x, 3.08, -1.4), Props.STEEL_DARK)
		Props.box(self, Vector3(0.38, 0.06, 0.38), Vector3(x, 2.92, -1.4), Props.STEEL_DARK)
		Props.glow(self, Vector3(0.25, 0.2, 0.25), Vector3(x, 2.8, -1.4), Props.LAMP)
		Props.light(self, Vector3(x, 2.6, -1.0), Props.LAMP, 0.9, 5.0)
	Props.cyl(self, 0.35, 0.4, 0.9, Vector3(5.8, 0.45, 2.6), Props.STEEL_DARK, Vector3.ZERO, 10)
	Props.glow(self, Vector3(0.2, 0.15, 0.06), Vector3(5.8, 0.4, 2.97), Color(1.0, 0.5, 0.2))
	Props.cyl(self, 0.08, 0.08, 2.6, Vector3(5.8, 2.2, 2.6), Props.STEEL_DARK, Vector3.ZERO, 8)
	_solid(Vector3(0.9, 1.0, 0.9), Vector3(5.8, 0.5, 2.6))
	for k in 5:
		Props.box(self, Vector3(0.55, 1.9, 0.5), Vector3(-1.2 + k * 0.6, 0.95, -HALF_Z + 0.45), Color(0.36, 0.4, 0.38).darkened(0.05 * (k % 2)))
		Props.box(self, Vector3(0.04, 0.1, 0.02), Vector3(-1.05 + k * 0.6, 1.0, -HALF_Z + 0.71), Props.STEEL)
	_solid(Vector3(3.0, 2.0, 0.6), Vector3(0.0, 1.0, -HALF_Z + 0.45))
	# The way out, in the near (south) wall: a mat and the light from the
	# yard on the floor (no door frame to block the view in).
	Props.box(self, Vector3(1.4, 0.02, 0.8), Vector3(0, 0.01, HALF_Z - 0.5), Color(0.3, 0.24, 0.2))
	Props.glow(self, Vector3(1.6, 0.01, 0.3), Vector3(0, 0.005, HALF_Z - 0.05), Color(0.75, 0.72, 0.6))
	# The room's edges.
	_solid(Vector3(HALF_X * 2, 3, 0.6), Vector3(0, 1.5, -HALF_Z - 0.2)).add_to_group("bounds")
	for sx in [-1.0, 1.0]:
		_solid(Vector3(0.6, 3, HALF_Z * 2), Vector3(sx * (HALF_X + 0.2), 1.5, 0)).add_to_group("bounds")
		_solid(Vector3(HALF_X - 1.0, 3, 0.6), Vector3(sx * (HALF_X + 1.0) / 2.0, 1.5, HALF_Z + 0.2)).add_to_group("bounds")


## Bunks down the north wall and the west end; Wyr's at the west end, a
## blanket in the Kingdom's blue, the helmet's peg above it.
func _bunks() -> void:
	for x in [-3.4, 3.4, 5.4]:
		_bunk_at(Vector3(x, 0, -2.4), Color(0.34, 0.36, 0.3))
	for x in [-3.4, 3.4]:
		_bunk_at(Vector3(x, 0, 2.2), Color(0.38, 0.34, 0.3))
	bunk = _bunk_at(WYR_BUNK, Npc.KINGDOM_BLUE.darkened(0.45))
	bunk.name = "WyrBunk"
	Props.box(self, Vector3(0.06, 0.06, 0.28), Vector3(WYR_BUNK.x, 1.5, -HALF_Z + 0.05), Props.STEEL_DARK)


func _bunk_at(at: Vector3, blanket: Color) -> Node3D:
	var b := Props.node(self, at)
	Props.box(b, Vector3(0.9, 0.08, 2.0), Vector3(0, 0.45, 0), WOOD)
	for dz in [-0.9, 0.9]:
		for dx in [-0.4, 0.4]:
			Props.box(b, Vector3(0.08, 0.45, 0.08), Vector3(dx, 0.22, dz), WOOD.darkened(0.2))
	Props.tbox(b, Vector3(0.84, 0.1, 1.5), Vector3(0, 0.54, 0.2), blanket, "cloth", Vector3.ZERO, false, true)
	Props.box(b, Vector3(0.6, 0.12, 0.35), Vector3(0, 0.55, -0.75), Color(0.82, 0.8, 0.74))
	_solid(Vector3(0.95, 0.7, 2.05), at + Vector3(0, 0.35, 0))
	return b


## The squad's table: crates for seats, cards and two mugs.
func _table() -> void:
	Props.box(self, Vector3(1.4, 0.08, 0.9), TABLE_AT + Vector3(0, 0.75, 0), WOOD)
	for dx in [-0.6, 0.6]:
		for dz in [-0.35, 0.35]:
			Props.box(self, Vector3(0.08, 0.75, 0.08), TABLE_AT + Vector3(dx, 0.37, dz), WOOD.darkened(0.2))
	for k in 5:
		Props.box(self, Vector3(0.09, 0.005, 0.13), TABLE_AT + Vector3(-0.3 + k * 0.14, 0.795, 0.05 * (k % 2)), Color(0.85, 0.83, 0.78), Vector3(0, k * 17, 0))
	for x in [-0.45, 0.5]:
		Props.cyl(self, 0.05, 0.05, 0.12, TABLE_AT + Vector3(x, 0.85, -0.2), Color(0.5, 0.42, 0.34), Vector3.ZERO, 8)
	for x in [-1.1, 1.1]:
		Props.box(self, Vector3(0.5, 0.45, 0.5), TABLE_AT + Vector3(x, 0.22, 0), WOOD.darkened(0.1))
	_solid(Vector3(1.5, 0.9, 1.0), TABLE_AT + Vector3(0, 0.45, 0))


func _people() -> void:
	# The pair from the road (the Prologue's camp: soldier_look 44 and 45).
	corin = Npc.make(self, Npc.soldier_look(44, {"hat": "none"}), TABLE_AT + Vector3(-1.1, 0, 0), deg_to_rad(-90))
	dace = Npc.make(self, Npc.soldier_look(45, {"hat": "none"}), TABLE_AT + Vector3(1.1, 0, 0), deg_to_rad(90))
	corin.name = "Ciran"
	dace.name = "Dace"
	for c in [corin, dace]:
		Actor.sit(c, true, 0.45)
		var post := CSGCylinder3D.new()
		post.radius = 0.4
		post.height = 1.6
		post.position = Vector3(0, 0.8, 0)
		post.use_collision = true
		post.visible = false
		c.add_child(post)


func _build_nav() -> void:
	nav = FieldNav.build(get_parent() if get_parent() is Node3D else self, Rect2(-HALF_X, -HALF_Z, HALF_X * 2, HALF_Z * 2),
			[corin.global_position, dace.global_position])


func field_enter(f: FieldScene) -> void:
	field = f
	for c in [corin, dace]:
		c.add_to_group("talkable")
		c.set_meta("no_turn", true)  # (sat at the table: they turn their heads)
	corin.set_meta("on_talk", func(ff: FieldScene):
		if not FieldState.flag("barracks_ciran"):
			FieldState.set_flag("barracks_ciran")
			await ff.say("Ciran", "Wyr! They said you met the King. The actual King!", "soldier2", corin, "happy")
			await ff.say("Ciran", "Did anyone say anything about the road? We never did catch who jumped us.", "soldier2", corin, "worried")
		else:
			await ff.say("Ciran", "Sit in, if you want. Dace cheats, so watch the deck.", "soldier2", corin))
	dace.set_meta("on_talk", func(ff: FieldScene):
		if not FieldState.flag("barracks_dace"):
			FieldState.set_flag("barracks_dace")
			await ff.say("Dace", "Told you it wasn't deep. ...Medic says I'm a liar. Medic's wrong.", "wounded", dace, "happy")
			await ff.say("Dace", "Heard you've got a voice in your head now. Mine just tells me I'm hungry.", "wounded", dace)
			await ff.say("Aurora", "...Tell him I'm much better company.", "aurora", null, "happy")
		else:
			await ff.say("Dace", "I do not cheat. I win creatively.", "wounded", dace))
	bunk.add_to_group("talkable")
	bunk.set_meta("examine", "Rest")
	bunk.set_meta("marker_y", 1.25)
	bunk.set_meta("on_talk", func(ff: FieldScene):
		await rest_in_bunk(ff))


## Wyr's own bunk: a rest, free. HP healed; the pouch and saving are the
## Inn's (Thiago, 9 Dec: free rest, no save).
func rest_in_bunk(f: FieldScene) -> void:
	var pick: int = await f.talk_ui.choose(PackedStringArray(["Rest a while", "Not now"]))
	if pick != 0:
		return
	await f._fade_to(1.0)
	for i in FieldState.hp.size():
		FieldState.hp[i] = -1
	rested = true
	await get_tree().create_timer(0.8).timeout
	await f._fade_to(0.0)
	f.show_message("HP restored.")
	if not FieldState.flag("barracks_rested"):
		FieldState.set_flag("barracks_rested")
		await f.say("Aurora", "You talk in your sleep. ...Only a little.", "aurora", null, "happy")
