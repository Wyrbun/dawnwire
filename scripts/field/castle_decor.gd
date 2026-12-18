class_name CastleDecor
extends Node3D
## Geldast Castle: the throne room (part 2, 9 Dec; the script is
## claude/geldast-audience-script.md in the project). The top floor of the
## half-buried Ancient tower, its own top broken off and open to the sky:
## windows all round (some panes gone), the Kingdom's banners, a carpet up
## to the dais and the two thrones (old high-backed seats, draped). A glass
## panel in the floor shows the tower dropping away into the dark below.
##
## The audience plays once, on first coming in (flag `geldast_audience`):
## presented; the Academy's machine (Aurora typed on its green screen); the
## vault (off the bracer she goes quiet); the split; the King makes Wyr her
## keeper, the purse, the transport promised. After it, the town is open.

const HALF_X := 9.0
const HALF_Z := 11.0
const WALL_H := 4.6
const DAIS_TOP := 0.5
const SEAT_H := 0.5
## Where everyone stands (north is -Z: the thrones).
const KING_AT := Vector3(-1.15, DAIS_TOP, -8.3)
const QUEEN_AT := Vector3(1.15, DAIS_TOP, -8.3)
const ENTRY := Vector3(0, 0, 9.2)
const WYR_AT := Vector3(0.0, 0, -4.0)
const CAPTAIN_AT := Vector3(1.5, 0, -3.6)
const CART_AT := Vector3(-1.75, 0, -4.1)
const ALBERT_AT := Vector3(-3.3, 0, -4.4)
const MERLOWE_AT := Vector3(-2.55, 0, -4.9)
## The glass panel in the floor (looking down the tower).
const GLASS_AT := Vector3(0, 0, 3.0)
const GLASS := 2.8
## The Academy's door, in the west wall (the goodbye: the next part).
const ACADEMY_DOOR := Vector3(-HALF_X + 0.3, 0, -1.0)
## The King's purse (claude/geldast-design.md: 400 Marks).
const PURSE := 400
## Merlowe's gift at the goodbye: Potions.
const GIFT_POTIONS := 3
## The goodbye at the Academy's door: where everyone stands.
const BYE_WYR := ACADEMY_DOOR + Vector3(3.2, 0, 0.0)
const BYE_ALBERT := ACADEMY_DOOR + Vector3(1.6, 0, 0.7)
const BYE_MERLOWE := ACADEMY_DOOR + Vector3(1.6, 0, -0.7)

const FLOOR := Color(0.4, 0.4, 0.39)
## The Kingdom's blue, muted for the hangings (easy on the eyes).
const ROYAL := Color(0.27, 0.33, 0.45)
const WALL := Color(0.42, 0.44, 0.45)
const STEEL := Color(0.4, 0.42, 0.44)
const SCREEN_GREEN := Color(0.45, 0.95, 0.5)
const WOOD := Color(0.42, 0.31, 0.19)
const SCREEN_COLS := 20
const SCREEN_ROWS := 6

var field: FieldScene = null
var nav: FieldNav
var king: Combatant
var queen: Combatant
var captain: Combatant
var albert: Combatant
var merlowe: Combatant
var guards: Array[Combatant] = []
var cart: Node3D
var screen_label: Label3D
var screen_face: MeshInstance3D
var crank: Node3D
var cable: Node3D
var vault_case: Node3D
var busy := false
## What's on the screen: the last line typed, a cursor blinking after it.
var screen_on := false
var cursor_on := true
var cranking := false
var _screen_text := ""
var _blink := 0.0
## Tests: the purse paid, the core off and back on.
var paid := false
var core_was_off := false


func _ready() -> void:
	if get_parent() is FieldRoom:
		(get_parent() as FieldRoom).music = "geldast_castle"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	_floor()
	_glass_panel()
	_walls(rng)
	_dais_and_thrones()
	_academy_door()
	_people()
	_build_nav.call_deferred()


func _process(delta: float) -> void:
	if screen_label == null:
		return
	if cranking and crank:
		crank.rotation.z += delta * 6.0
	_blink += delta
	if field and field.talk_ui and field.talk_ui.off_screen and field.talk_ui.text != "":
		_screen_text = field.talk_ui.text.substr(0, int(field.talk_ui.shown))
	var c := "_" if cursor_on and fmod(_blink, 0.9) < 0.5 else " "
	screen_label.text = _terminal(_screen_text, c) if screen_on else ""


## The screen's text as a terminal shows it: wrapped at SCREEN_COLS first,
## then the blinking cursor appended after wrapping so a line at the exact
## column width never jumps between rows when the cursor blinks.
func _terminal(text: String, cursor := "") -> String:
	var rows: Array[String] = []
	var line := ""
	for word in text.split(" "):
		if line != "" and line.length() + 1 + word.length() > SCREEN_COLS:
			rows.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	rows.append(line + cursor)
	while rows.size() < SCREEN_ROWS:
		rows.append("")
	var out: Array[String] = []
	var pad_w := SCREEN_COLS + cursor.length()
	for r in rows:
		out.append(r + "\u00a0".repeat(maxi(0, pad_w - r.length())))
	return "\n".join(out)


func _solid(size: Vector3, at: Vector3, yaw := 0.0) -> CSGBox3D:
	var b := CSGBox3D.new()
	b.size = size
	b.position = at
	b.rotation_degrees.y = yaw
	b.use_collision = true
	b.visible = false
	add_child(b)
	return b


# --- The room ------------------------------------------------------------------------

func _floor() -> void:
	# Old office floor tiles, the carpet up the middle; the hole for the glass.
	var g := GLASS_AT
	var hx := GLASS / 2.0
	Props.box(self, Vector3(HALF_X * 2, 0.2, HALF_Z - g.z - hx + HALF_Z * 0.0), Vector3(0, -0.1, (g.z + hx + HALF_Z) / 2.0), FLOOR)
	Props.box(self, Vector3(HALF_X * 2, 0.2, g.z - hx + HALF_Z), Vector3(0, -0.1, (g.z - hx - HALF_Z) / 2.0), FLOOR)
	for sx in [-1.0, 1.0]:
		Props.box(self, Vector3(HALF_X - hx, 0.2, GLASS), Vector3(sx * (HALF_X + hx) / 2.0, -0.1, g.z), FLOOR)
	for x in range(-8, 9, 2):
		if absf(x - g.x) < hx:
			# Split the centre tile groove around the glass floor panel.
			Props.box(self, Vector3(0.03, 0.005, HALF_Z - g.z - hx), Vector3(x, 0.002, (g.z + hx + HALF_Z) / 2.0), FLOOR.darkened(0.1))
			Props.box(self, Vector3(0.03, 0.005, g.z - hx + HALF_Z), Vector3(x, 0.002, (g.z - hx - HALF_Z) / 2.0), FLOOR.darkened(0.1))
		else:
			Props.box(self, Vector3(0.03, 0.005, HALF_Z * 2), Vector3(x, 0.002, 0), FLOOR.darkened(0.1))
	for z in range(-10, 11, 2):
		if absf(z - g.z) > hx:
			Props.box(self, Vector3(HALF_X * 2, 0.005, 0.03), Vector3(0, 0.003, z), FLOOR.darkened(0.1))
	# The carpet and its gold trim, split cleanly either side of the glass.
	var carpet := ROYAL.darkened(0.15)
	var south_len := HALF_Z - g.z - hx - 0.4
	var south_z := (g.z + hx + HALF_Z - 0.4) / 2.0
	var north_len := g.z - hx + 6.8
	var north_z := (g.z - hx - 6.8) / 2.0
	Props.box(self, Vector3(2.2, 0.02, south_len), Vector3(0, 0.01, south_z), carpet)
	Props.box(self, Vector3(2.2, 0.02, north_len), Vector3(0, 0.01, north_z), carpet)
	for sx in [-1.12, 1.12]:
		Props.box(self, Vector3(0.06, 0.022, south_len), Vector3(sx, 0.011, south_z), Npc.GOLD.darkened(0.15))
		Props.box(self, Vector3(0.06, 0.022, north_len), Vector3(sx, 0.011, north_z), Npc.GOLD.darkened(0.15))


## A pane of thick old glass in the floor, a steel frame; below it, the
## tower's floors dropping away into the dark, a lamp here and there.
func _glass_panel() -> void:
	var g := GLASS_AT
	var hx := GLASS / 2.0
	for sx in [-1.0, 1.0]:
		Props.box(self, Vector3(0.12, 0.08, GLASS + 0.24), g + Vector3(sx * (hx + 0.06), 0.0, 0), STEEL.darkened(0.2))
		Props.box(self, Vector3(GLASS + 0.24, 0.08, 0.12), g + Vector3(0, 0.0, sx * (hx + 0.06)), STEEL.darkened(0.2))
	var pane := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(GLASS, 0.03, GLASS)
	pane.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.7, 0.75, 0.25)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.1
	pane.material_override = mat
	pane.position = g + Vector3(0, -0.02, 0)
	add_child(pane)
	# The shaft: its walls, a floor's edge every few metres, a few lamps
	# still lit, then nothing.
	var shaft := Props.node(self, g)
	shaft.name = "Shaft"
	for k in 10:
		var y := -1.2 - k * 3.4
		var dark := 0.12 + k * 0.08
		for sx in [-1.0, 1.0]:
			Props.box(shaft, Vector3(0.2, 3.4, GLASS + 1.0), Vector3(sx * (hx + 0.3), y - 1.7, 0), WALL.darkened(0.45 + dark))
			Props.box(shaft, Vector3(GLASS + 1.0, 3.4, 0.2), Vector3(0, y - 1.7, sx * (hx + 0.3)), WALL.darkened(0.5 + dark))
		Props.box(shaft, Vector3(GLASS + 0.6, 0.15, 0.5), Vector3(0, y, -hx + 0.1), WALL.darkened(0.4 + dark))
		if k in [1, 3, 6]:
			Props.glow(shaft, Vector3(0.3, 0.1, 0.06), Vector3(0.6 - k * 0.15, y - 0.8, hx + 0.18), Props.LAMP.darkened(0.2 + k * 0.08))
	Props.box(shaft, Vector3(GLASS + 1.0, 0.2, GLASS + 1.0), Vector3(0, -36.0, 0), Color(0.02, 0.02, 0.03))


## The tower's outer walls: a low sill, tall windows between steel
## mullions (a few panes gone), the broken top edge with ribs sticking up.
## The stair door in the south wall.
func _walls(rng: RandomNumberGenerator) -> void:
	for side in 4:
		var along_x := side % 2 == 0
		var half := HALF_X if along_x else HALF_Z
		var off := HALF_Z if along_x else HALF_X
		var sgn := -1.0 if side < 2 else 1.0
		var w := Props.node(self, Vector3.ZERO)
		var x := -half
		var k := 0
		while x < half - 0.01:
			var pane := 1.6
			var mid := x + pane / 2.0
			var at := Vector3(mid, 0, sgn * off) if along_x else Vector3(sgn * off, 0, mid)
			var size_sill := Vector3(pane, 0.9, 0.35) if along_x else Vector3(0.35, 0.9, pane)
			var door := side == 2 and absf(mid) < 1.4
			if not door:
				Props.box(w, size_sill, at + Vector3(0, 0.45, 0), WALL)
				var top := WALL_H - (rng.randf_range(0.0, 1.6) if side != 0 else rng.randf_range(0.0, 0.4))
				var glass := Vector3(pane - 0.12, top - 1.0, 0.04) if along_x else Vector3(0.04, top - 1.0, pane - 0.12)
				if rng.randf() > 0.22:
					Props.box(w, glass, at + Vector3(0, 0.9 + (top - 0.9) / 2.0, 0), Props.WINDOW.lerp(Color(0.7, 0.78, 0.82), 0.3))
				var mull := Vector3(0.1, top, 0.3) if along_x else Vector3(0.3, top, 0.1)
				var edge := at + (Vector3(-pane / 2.0, 0, 0) if along_x else Vector3(0, 0, -pane / 2.0))
				Props.box(w, mull, edge + Vector3(0, top / 2.0, 0), STEEL)
				if k % 3 == 1:
					Props.box(w, Vector3(0.08, 1.2, 0.08), edge + Vector3(0, top + 0.5, 0), Props.RUST_DARK, Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-12, 12)))
			x += pane
			k += 1
	# The stair door (south): a frame, the dark of the stairwell.
	Props.box(self, Vector3(2.8, 0.3, 0.4), Vector3(0, 3.0, HALF_Z), STEEL.darkened(0.15))
	for sx in [-1.45, 1.45]:
		Props.box(self, Vector3(0.3, 3.0, 0.4), Vector3(sx, 1.5, HALF_Z), STEEL.darkened(0.15))
	Props.box(self, Vector3(2.6, 2.9, 0.1), Vector3(0, 1.45, HALF_Z + 0.3), Color(0.06, 0.06, 0.07))
	# Banners: three behind the thrones, two on each side wall.
	for sx in [-3.2, 0.0, 3.2]:
		_banner(Vector3(sx, 3.9, -HALF_Z + 0.25), 0.0, 1.5 if sx == 0.0 else 1.1, 3.4 if sx == 0.0 else 2.8)
	for z in [-5.0, 5.0]:
		_banner(Vector3(-HALF_X + 0.25, 3.6, z), 90.0, 1.0, 2.4)
		_banner(Vector3(HALF_X - 0.25, 3.6, z), -90.0, 1.0, 2.4)
	# Collision round the edge.
	_solid(Vector3(HALF_X * 2, 3, 0.6), Vector3(0, 1.5, -HALF_Z)).add_to_group("bounds")
	for sx in [-1.0, 1.0]:
		_solid(Vector3(0.6, 3, HALF_Z * 2), Vector3(sx * HALF_X, 1.5, 0)).add_to_group("bounds")
		_solid(Vector3(HALF_X - 1.3, 3, 0.6), Vector3(sx * (HALF_X + 1.3) / 2.0, 1.5, HALF_Z)).add_to_group("bounds")


func _banner(top: Vector3, yaw: float, w: float, h: float) -> void:
	var b := Props.node(self, top, yaw)
	Props.box(b, Vector3(w + 0.3, 0.08, 0.08), Vector3(0, 0, 0), Npc.GOLD.darkened(0.2))
	Props.box(b, Vector3(w, h, 0.04), Vector3(0, -h / 2.0, 0.05), ROYAL.darkened(0.05))
	Props.box(b, Vector3(w * 0.4, w * 0.4, 0.05), Vector3(0, -h * 0.4, 0.08), Npc.GOLD, Vector3(0, 0, 45))
	Props.box(b, Vector3(w, 0.12, 0.05), Vector3(0, -h + 0.06, 0.07), Npc.GOLD.darkened(0.1))


## The dais (two steps) and the thrones: old high-backed seats from some
## Ancient hall, draped in the Kingdom's blue, the King's the taller.
func _dais_and_thrones() -> void:
	Props.box(self, Vector3(6.4, 0.25, 3.8), Vector3(0, 0.125, -8.9), FLOOR.darkened(0.12))
	Props.box(self, Vector3(5.4, 0.25, 3.0), Vector3(0, 0.375, -9.3), FLOOR.darkened(0.18))
	Props.box(self, Vector3(5.4, 0.02, 3.0), Vector3(0, 0.505, -9.3), ROYAL.darkened(0.2))
	_solid(Vector3(6.4, 0.5, 3.8), Vector3(0, 0.25, -8.9))
	for t in [[KING_AT, 1.0], [QUEEN_AT, 0.85]]:
		var at: Vector3 = t[0]
		var tall: float = t[1]
		var th := Props.node(self, at + Vector3(0, 0, -0.3))
		Props.box(th, Vector3(0.9, SEAT_H, 0.7), Vector3(0, SEAT_H / 2.0, 0), Color(0.24, 0.22, 0.22))
		Props.box(th, Vector3(0.92, 0.1, 0.72), Vector3(0, SEAT_H, 0), ROYAL)
		Props.box(th, Vector3(0.9, 1.9 * tall, 0.18), Vector3(0, SEAT_H + 0.95 * tall, -0.32), Color(0.24, 0.22, 0.22), Vector3(-6, 0, 0))
		Props.box(th, Vector3(0.7, 1.6 * tall, 0.04), Vector3(0, SEAT_H + 0.9 * tall, -0.21), ROYAL, Vector3(-6, 0, 0))
		Props.box(th, Vector3(0.24, 0.24, 0.05), Vector3(0, SEAT_H + 1.5 * tall, -0.17), Npc.GOLD, Vector3(-6, 0, 45))
		for sx in [-0.5, 0.5]:
			Props.box(th, Vector3(0.12, 0.35, 0.6), Vector3(sx, SEAT_H + 0.15, 0.02), Color(0.24, 0.22, 0.22))
			Props.box(th, Vector3(0.14, 0.04, 0.62), Vector3(sx, SEAT_H + 0.34, 0.02), Npc.GOLD.darkened(0.15))


## The Academy's door, set in the west wall: the way through to the
## Academy (attached to the Castle, Thiago 9 Dec). Shut, for now.
func _academy_door() -> void:
	var d := Props.node(self, ACADEMY_DOOR, 90)
	d.name = "AcademyDoor"
	Props.box(d, Vector3(2.4, 3.0, 0.22), Vector3(0, 1.5, -0.12), WALL.darkened(0.1))
	# The way through, dark, behind the door (its leaf hinged at one side).
	Props.box(d, Vector3(1.7, 2.5, 0.04), Vector3(0, 1.25, 0.0), Color(0.07, 0.06, 0.06))
	var leaf := Props.node(d, Vector3(-0.85, 0, 0.06))
	leaf.name = "Leaf"
	Props.box(leaf, Vector3(1.7, 2.5, 0.08), Vector3(0.85, 1.25, 0), WOOD.darkened(0.15))
	Props.box(leaf, Vector3(0.12, 0.12, 0.06), Vector3(1.5, 1.2, 0.06), Npc.GOLD.darkened(0.2))
	for y in [0.5, 1.25, 2.0]:
		Props.box(leaf, Vector3(1.6, 0.06, 0.09), Vector3(0.85, y, 0), WOOD.darkened(0.35))
	# Its sign: an open book.
	Props.box(d, Vector3(0.36, 0.26, 0.04), Vector3(-0.2, 2.75, 0.06), Color(0.85, 0.8, 0.68), Vector3(0, 15, 0))
	Props.box(d, Vector3(0.36, 0.26, 0.04), Vector3(0.2, 2.75, 0.06), Color(0.85, 0.8, 0.68), Vector3(0, -15, 0))
	Props.lantern(self, ACADEMY_DOOR + Vector3(0.5, 0, 1.6), 2.2)


# --- People ---------------------------------------------------------------------------

func _people() -> void:
	king = Npc.make(self, Cast.KING, KING_AT, PI)
	queen = Npc.make(self, Cast.QUEEN, QUEEN_AT, PI)
	king.name = "King"
	queen.name = "Queen"
	for c in [king, queen]:
		Actor.sit(c, true, SEAT_H)
		c.set_meta(IdlePoses.STILL, true)
	# Guards along the walls, facing in.
	var n := 0
	for z in [-6.0, -1.0, 5.0]:
		for sx in [-1.0, 1.0]:
			if sx < 0 and z == -1.0:
				continue  # (the Academy's door)
			var g := Npc.make(self, Npc.soldier_look(400 + n, {"tool": "spear"}), Vector3(sx * (HALF_X - 1.3), 0, z), deg_to_rad(90.0 * sx))
			g.name = "Guard%d" % n
			guards.append(g)
			n += 1


func _build_nav() -> void:
	var spots: Array = []
	for c in guards:
		spots.append(c.global_position)
	nav = FieldNav.build(get_parent() if get_parent() is Node3D else self, Rect2(-HALF_X, -HALF_Z, HALF_X * 2, HALF_Z * 2), spots)


# --- On the field -----------------------------------------------------------------------

func field_enter(f: FieldScene) -> void:
	field = f
	for c in [king, queen]:
		c.add_to_group("talkable")
	# After the audience (lines drafted 9 Dec, docs/lines-to-review-geldast.md).
	king.set_meta("on_talk", func(ff: FieldScene):
		await ff.say("King Aldric", "Go carefully, keeper. Come back with stories.", "aldric", king))
	queen.set_meta("on_talk", func(ff: FieldScene):
		await ff.say("Queen Isolde", "The Academy is through that door, soldier. The Architects' work is there—and I expect to see you in it.", "isolde", queen))
	var door := get_node("AcademyDoor")
	door.add_to_group("talkable")
	door.set_meta("on_talk", func(ff: FieldScene):
		var leaf := get_node_or_null("AcademyDoor/Leaf") as Node3D
		if leaf and not leaf.has_meta("peeking"):
			leaf.set_meta("peeking", true)
			var open_t := create_tween()
			open_t.tween_property(leaf, "rotation_degrees:y", -32.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await open_t.finished
		await ff.say("Aurora", "They're in there, taking the machine apart. ...Gently, I hope.", "aurora", null)
		if leaf and is_instance_valid(leaf):
			var close_t := create_tween()
			close_t.tween_property(leaf, "rotation_degrees:y", 0.0, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			await close_t.finished
			leaf.remove_meta("peeking"))
	if not FieldState.flag("geldast_audience"):
		_audience.call_deferred()


# --- The machine ---------------------------------------------------------------------

## The Academy's machine on its cart: a salvaged screen in a wooden case, a
## board of mismatched keys, a hand-cranked generator, cable everywhere.
func _make_cart() -> Node3D:
	var c := Props.node(self, ENTRY + Vector3(-1.2, 0, 1.0))
	c.name = "Machine"
	Props.box(c, Vector3(1.1, 0.08, 0.8), Vector3(0, 0.62, 0), WOOD)
	Props.box(c, Vector3(1.1, 0.5, 0.06), Vector3(0, 0.38, 0.37), WOOD.darkened(0.1))
	for x in [-0.45, 0.45]:
		for z in [-0.3, 0.3]:
			Props.cyl(c, 0.13, 0.13, 0.06, Vector3(x, 0.13, z), Color(0.16, 0.15, 0.15), Vector3(0, 0, 90), 8)
	Props.box(c, Vector3(0.06, 0.5, 0.06), Vector3(0.0, 0.38, -0.36), WOOD.darkened(0.2))
	# The screen, facing +Z out of the cart's front (turned to the court).
	var scr := Props.node(c, Vector3(-0.15, 0.66, 0.0))
	Props.box(scr, Vector3(0.66, 0.54, 0.5), Vector3(0, 0.27, 0), WOOD.darkened(0.05))
	Props.box(scr, Vector3(0.56, 0.42, 0.02), Vector3(0, 0.28, 0.25), Color(0.08, 0.1, 0.08))
	screen_face = Props.box(scr, Vector3(0.5, 0.36, 0.01), Vector3(0, 0.28, 0.262), Color(0.04, 0.06, 0.04))
	screen_label = Label3D.new()
	screen_label.position = Vector3(-0.215, 0.28, 0.27)
	screen_label.pixel_size = 0.0016
	screen_label.font = _mono()
	screen_label.font_size = 21
	screen_label.outline_size = 0
	screen_label.modulate = SCREEN_GREEN
	screen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	screen_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen_label.line_spacing = -2.0
	screen_label.text = ""
	scr.add_child(screen_label)
	# The keys.
	var board := Props.node(c, Vector3(-0.15, 0.68, 0.36))
	Props.box(board, Vector3(0.6, 0.04, 0.22), Vector3.ZERO, Color(0.3, 0.28, 0.26))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for row in 3:
		for k in 8:
			Props.box(board, Vector3(0.05, 0.03, 0.05), Vector3(-0.25 + k * 0.07, 0.03, -0.07 + row * 0.07),
					[Color(0.7, 0.68, 0.62), Color(0.3, 0.3, 0.32), Color(0.55, 0.4, 0.3)][rng.randi() % 3])
	# The generator: a drum, a crank.
	var gen := Props.node(c, Vector3(0.38, 0.66, -0.12))
	Props.cyl(gen, 0.16, 0.16, 0.3, Vector3(0, 0.16, 0), Props.RUST, Vector3(90, 0, 0), 10)
	crank = Props.node(gen, Vector3(0, 0.16, -0.17))
	Props.box(crank, Vector3(0.04, 0.24, 0.03), Vector3(0, 0.1, 0), STEEL)
	Props.box(crank, Vector3(0.04, 0.04, 0.12), Vector3(0, 0.22, -0.05), WOOD.darkened(0.3))
	# Cable coils.
	for k in 3:
		Props.cyl(c, 0.12 - k * 0.02, 0.12 - k * 0.02, 0.03, Vector3(0.3, 0.68 + k * 0.03, 0.22), Color(0.12, 0.12, 0.12), Vector3.ZERO, 8)
	# The Academy's padded case, for the vault.
	vault_case = Props.node(c, Vector3(0.3, 0.66, 0.22))
	Props.box(vault_case, Vector3(0.26, 0.12, 0.2), Vector3(0, 0.06, 0), Color(0.3, 0.22, 0.18))
	Props.box(vault_case, Vector3(0.2, 0.02, 0.15), Vector3(0, 0.125, 0), Color(0.5, 0.15, 0.15))
	var core := Props.cyl(vault_case, 0.05, 0.05, 0.03, Vector3(0, 0.15, 0), WyrGear.CORE, Vector3.ZERO, 8)
	core.name = "CaseCore"
	core.visible = false
	vault_case.visible = false
	return c


## A plain monospaced font for the screen (the system's), so the letters
## look typed.
func _mono() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Courier New", "DejaVu Sans Mono", "Liberation Mono", "monospace"])
	return f


## Lights the screen (or puts it out).
func _screen_power(on: bool) -> void:
	screen_on = on
	if screen_face:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.03, 0.08, 0.04) if on else Color(0.04, 0.05, 0.04)
		if on:
			m.emission_enabled = true
			m.emission = Color(0.02, 0.1, 0.04)
		screen_face.material_override = m


## A line typed on the screen, letter by letter (Thiago, 9 Dec: typed words
## on screen, not a balloon); Confirm moves on as with any line.
func _screen(line: String) -> void:
	field.talk_ui.off_screen = true
	_screen_text = ""
	cursor_on = true
	await field.say("Screen", line, "screen")
	field.talk_ui.off_screen = false


## The cable from the machine to the core on Wyr's bracer.
func _plug_in(on: bool) -> void:
	if cable:
		cable.queue_free()
		cable = null
	if not on:
		return
	var bracer := field.leader.figure.find_child("AuroraBracer", true, false) as Node3D
	var a := cart.global_position + Vector3(0.45, 0.7, 0.2)
	var b := bracer.global_position if bracer else field.leader.global_position + Vector3(-0.3, 1.0, 0)
	cable = Props.node(self, Vector3.ZERO)
	var mid := (a + b) / 2.0 + Vector3(0, -0.35, 0)
	for seg in [[a, mid], [mid, b]]:
		var p: Vector3 = seg[0]
		var q: Vector3 = seg[1]
		var box := Props.box(cable, Vector3(0.025, 0.025, p.distance_to(q)), (p + q) / 2.0, Color(0.1, 0.1, 0.1))
		box.look_at_from_position((p + q) / 2.0, q, Vector3.UP)


## Aurora's core off the bracer and into the case (her light fades), or
## back on.
func _core_on_bracer(on: bool) -> void:
	var bracer := field.leader.figure.find_child("AuroraBracer", true, false) as Node3D
	if bracer:
		for c in bracer.get_children():
			if (c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh) or c is OmniLight3D:
				(c as Node3D).visible = on
	vault_case.visible = true
	var cc := vault_case.get_node("CaseCore") as Node3D
	cc.visible = not on
	if not on:
		core_was_off = true


# --- The audience --------------------------------------------------------------------

func _shot(pos: Vector3, look: Vector3, t := 1.0) -> void:
	field.camera.hold_shot(pos, look, t)


func _audience() -> void:
	if field == null:
		return
	busy = true
	await field.scene_begin()
	var fig := field.leader.figure
	captain = Npc.make(self, Cast.CAPTAIN, ENTRY + Vector3(1.1, 0, 0.3), 0.0)
	captain.name = "Captain"
	field.leader.global_position = ENTRY
	field.face_toward(fig, KING_AT)
	# In, up the carpet, over the glass.
	_shot(Vector3(0, 7.5, 12.5), Vector3(0, 1.0, -6.0), 0.0)
	await field._fade_to(0.0)
	Actor.walk(captain, CAPTAIN_AT, 5.2)
	_shot(Vector3(2.6, 3.2, 1.0), GLASS_AT + Vector3(0, -3.0, 0), 2.5)
	await field.walk_party_to(WYR_AT, KING_AT, 2.4)
	field.face_toward(fig, (KING_AT + QUEEN_AT) / 2.0)
	field.face_toward(captain, (KING_AT + QUEEN_AT) / 2.0)
	# 1. Presented.
	_shot(Vector3(-2.4, 2.4, -1.0), Vector3(0.4, 1.2, -6.6), 1.0)
	await field.say("Captain", "Your Majesties. The soldier from the coal mines, as I wrote.", "captain", captain, "stern")
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("King Aldric", "Thank you, Captain. Come closer, soldier. You're not on trial.", "aldric", king)
	await field.say("Queen Isolde", "Not yet, at least. And that would be the bracer.", "isolde", queen)
	_shot(Vector3(-1.3, 1.6, -6.2), WYR_AT + Vector3(0, 1.3, 0), 1.0)
	await field.say("Wyr", "Yes, Your Majesty.", "wyr", fig)
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("King Aldric", "The Captain's letter was short. The scholars' was not. I'd like to hear it from you.", "aldric", king)
	_shot(Vector3(-1.3, 1.6, -6.2), WYR_AT + Vector3(0, 1.3, 0), 1.0)
	await field.say("Wyr", "...There was a door under the mine. Ruins behind it. Machines.", "wyr", fig)
	await field.say("Wyr", "One of them nearly killed me. And then there was her.", "wyr", fig)
	await field.say("Aurora", "Short, and true. I like that.", "aurora", null)
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("King Aldric", "Her.", "aldric", king)
	_shot(Vector3(-1.3, 1.6, -6.2), WYR_AT + Vector3(0, 1.3, 0), 1.0)
	await field.say("Wyr", "She talks, Your Majesty. Only I can hear her.", "wyr", fig)
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("Queen Isolde", "Which is why we prepared something.", "isolde", queen)
	# 2. The machine: Albert and Merlowe wheel it in.
	cart = _make_cart()
	albert = Npc.make(self, Cast.ALBERT, cart.position + Vector3(-0.5, 0, 0.9), 0.0)
	merlowe = Npc.make(self, Cast.MERLOWE, cart.position + Vector3(0.5, 0, 0.9), 0.0)
	albert.name = "Albert"
	merlowe.name = "Merlowe"
	_shot(Vector3(-4.6, 2.6, -2.0), Vector3(-1.2, 0.9, 3.0), 0.8)
	var push := create_tween().set_parallel()
	push.tween_property(cart, "position", CART_AT, 4.0)
	Actor.walk(albert, CART_AT + Vector3(-0.55, 0, 0.95), 4.0)
	Actor.walk(merlowe, CART_AT + Vector3(0.55, 0, 0.95), 4.0)
	await push.finished
	Actor.walk(albert, ALBERT_AT, 0.75)
	await Actor.walk(merlowe, MERLOWE_AT, 0.75).finished
	field.face_toward(albert, (KING_AT + QUEEN_AT) / 2.0)
	field.face_toward(merlowe, CART_AT)
	_shot(Vector3(-4.4, 2.0, -6.8), Vector3(-1.8, 1.1, -3.4), 1.0)
	await field.say("Albert", "Your Majesties. The Academy's... well. Our best guess. Built last night.", "albert", albert)
	await field.say("Merlowe", "Mostly last night. Some of it's still warm.", "merlowe", merlowe, "happy")
	field.face_toward(albert, fig.global_position)
	await field.say("Albert", "If she speaks to Wyr through the bracer, she might speak through this. A cable to the core, here... Wyr, if you'd hold still.", "albert", albert)
	_plug_in(true)
	# Merlowe cranks; the screen flickers green; a cursor; then letters.
	cranking = true
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 1.0)
	await get_tree().create_timer(1.2).timeout
	for k in 3:
		_screen_power(true)
		await get_tree().create_timer(0.12).timeout
		_screen_power(false)
		await get_tree().create_timer(0.1).timeout
	_screen_power(true)
	await get_tree().create_timer(1.0).timeout
	await _screen("HELLO.")
	# The court murmurs (shown, not told: Thiago 9 Dec): the guards turn to
	# look at the machine.
	_shot(Vector3(-3.6, 2.4, 1.0), Vector3(0, 1.2, -6.0), 1.0)
	for g in guards:
		field.face_toward(g, CART_AT)
	await get_tree().create_timer(1.4).timeout
	field.face_toward(albert, CART_AT)
	await field.say("Albert", "\"Hello.\"", "albert", albert, "happy")
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("Queen Isolde", "It works.", "isolde", queen, "happy")
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 1.0)
	await _screen("IT DOES. THANK YOU. YOUR MACHINE IS VERY BRAVE.")
	await field.say("Merlowe", "...Did she just compliment it?", "merlowe", merlowe)
	# 3. Aurora speaks.
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("King Aldric", "Then I'll ask you myself. What are you?", "aldric", king)
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 1.0)
	await _screen("MY NAME IS AURORA. I WAS MADE TO HELP PEOPLE. THAT IS MOST OF WHAT I REMEMBER.")
	await field.say("King Aldric", "Most.", "aldric", king)
	await _screen("MY MEMORY IS BROKEN. PIECES ARE MISSING. I THINK THEY ARE IN OTHER PLACES LIKE THE ONE WYR FOUND ME IN.")
	await field.say("King Aldric", "And what do you want?", "aldric", king)
	await _screen("TO FIND THEM. TO REMEMBER MY PURPOSE.")
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await get_tree().create_timer(1.2).timeout
	# 4. The vault.
	await field.say("Queen Isolde", "The Academy can give her that, Aldric. Safe walls, our best minds, all the time she needs. Better than a soldier's arm on a road.", "isolde", queen)
	await field.say("Queen Isolde", "Captain. Have the core taken off the bracer. Gently. For the vault.", "isolde", queen, "stern")
	_shot(Vector3(3.8, 1.8, -5.8), Vector3(0.8, 1.2, -3.6), 1.0)
	field.face_toward(captain, fig.global_position)
	await field.say("Captain", "...Soldier.", "captain", captain, "stern")
	# Wyr lays the core in the case; its light fades; the screen stops.
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 1.0)
	field.face_toward(fig, CART_AT)
	await get_tree().create_timer(0.6).timeout
	_core_on_bracer(false)
	field.talk_ui.off_screen = true
	_screen_text = ""
	cursor_on = true
	await field.say("Screen", "WYR, I CAN'T SE", "screen")
	field.talk_ui.off_screen = false
	cursor_on = false
	await get_tree().create_timer(2.0).timeout
	await field.say("Albert", "It isn't the machine. The machine's fine.", "albert", albert, "worried")
	await field.say("Merlowe", "She's just... gone quiet.", "merlowe", merlowe, "worried")
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 0.6)
	await field.say("Queen Isolde", "Put it back. {em}Now.{/em}", "isolde", queen, "worried")
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 0.8)
	await get_tree().create_timer(0.6).timeout
	_core_on_bracer(true)
	vault_case.visible = false
	await get_tree().create_timer(1.0).timeout
	await _screen("THERE YOU ARE.")
	await field.say("Aurora", "{fear}Please don't do that again.{/fear}", "aurora", null)
	# 5. The split.
	field.face_toward(fig, (KING_AT + QUEEN_AT) / 2.0)
	field.face_toward(albert, (KING_AT + QUEEN_AT) / 2.0)
	_shot(Vector3(-4.4, 2.0, -6.8), Vector3(-1.8, 1.1, -3.4), 1.0)
	await field.say("Albert", "Your Majesty, it seems she has to be... worn. By someone. The bracer, or Wyr; we don't know which.", "albert", albert)
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("Queen Isolde", "Then we find out which. At the Academy. Bring the soldier too, if we must. A better machine. Better questions.", "isolde", queen)
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 1.0)
	await _screen("I DON'T WANT TO BE IN A VAULT.")
	await _screen("WYR. TAKE ME WITH YOU.")
	# Everyone looks at Wyr; Wyr looks at the King.
	for c in [albert, merlowe, captain]:
		field.face_toward(c, fig.global_position)
	_shot(Vector3(-0.9, 1.7, -6.4), WYR_AT + Vector3(0, 1.3, 0), 1.0)
	await get_tree().create_timer(1.4).timeout
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("King Aldric", "...She asks you, not us. That's worth something.", "aldric", king)
	# 6. The decision.
	await field.say("King Aldric", "Soldier. From today you are her keeper. Not the Academy's, not the Guard's. Hers. Go to the ruins and find what she's lost.", "aldric", king)
	await field.say("Queen Isolde", "Aldric.", "isolde", queen, "stern")
	await field.say("King Aldric", "She can't be kept, Isolde. You saw it. One of the Architects' minds won't sit in a vault—so she'll be kept safe instead.", "aldric", king)
	await field.say("Queen Isolde", "...Then the soldier reports to the Academy. Every ruin. Every word she says.", "isolde", queen)
	await field.say("Queen Isolde", "I'll be reading, soldier. Closely.", "isolde", queen, "stern")
	await field.say("King Aldric", "The Crown won't send you out with empty hands. Captain.", "aldric", king)
	# The purse.
	_shot(Vector3(3.8, 1.8, -5.8), Vector3(0.8, 1.2, -3.6), 1.0)
	field.face_toward(captain, fig.global_position)
	field.face_toward(fig, captain.global_position)
	await Actor.walk(captain, WYR_AT + Vector3(0.75, 0, 0.2), 0.7).finished
	field.face_toward(captain, fig.global_position)
	await field.say("Captain", "Marks, for the road—dug out of the Architects' ruins. Spend them on whatever keeps you alive.", "captain", captain)
	FieldState.marks += PURSE
	paid = true
	await field.announce("Received *%d Marks*." % PURSE)
	await Actor.walk(captain, CAPTAIN_AT, 0.7).finished
	field.face_toward(captain, (KING_AT + QUEEN_AT) / 2.0)
	field.face_toward(fig, (KING_AT + QUEEN_AT) / 2.0)
	_shot(Vector3(0.0, 1.6, -5.0), (KING_AT + QUEEN_AT) / 2.0 + Vector3(0, 1.2, 0), 1.0)
	await field.say("King Aldric", "You'll need more than your own two feet, too. Transports are rare, and slow to build; there's none to spare today. When one is ready, the Kingdom will send it to you, wherever you are.", "aldric", king)
	_shot(Vector3(-1.3, 1.6, -6.2), WYR_AT + Vector3(0, 1.3, 0), 1.0)
	await field.say("Wyr", "Thank you, Your Majesty.", "wyr", fig)
	await field.say("Aurora", "One with treads, I hope. I liked the treads.", "aurora", null, "happy")
	_shot(Vector3(3.8, 1.8, -5.8), Vector3(0.8, 1.2, -3.6), 1.0)
	await field.say("Captain", "You heard Their Majesties.", "captain", captain)
	_shot(Vector3(-1.9, 1.38, -3.05), CART_AT + Vector3(-0.15, 0.95, 0.1), 1.0)
	await _screen("THANK YOU.")
	# Merlowe stops cranking; the screen fades to black.
	cranking = false
	await get_tree().create_timer(0.8).timeout
	_screen_power(false)
	_plug_in(false)
	await get_tree().create_timer(0.8).timeout
	_shot(Vector3(0, 3.4, 3.0), Vector3(0, 1.2, -6.0), 2.0)
	await field.say("Aurora", "We have somewhere to go, Wyr.", "aurora", null)
	FieldState.set_flag("geldast_audience")
	# After: the Captain and the machine gone; the scholars at the
	# Academy's door with their packs: the goodbye (Thiago, 9 Dec: right
	# after the audience).
	await field._fade_to(1.0)
	field.talk_ui.clear()
	for c in [captain, cart]:
		if is_instance_valid(c):
			c.queue_free()
	captain = null
	cart = null
	screen_label = null
	for g in guards:
		g.rotation.y = deg_to_rad(90.0 * signf(g.position.x))
	await _goodbye()
	busy = false
	await field.scene_end()


## The goodbye at the Academy's door: the Journal, Potions, and they go in.
func _goodbye() -> void:
	var fig := field.leader.figure
	albert.position = BYE_ALBERT
	merlowe.position = BYE_MERLOWE
	for c in [albert, merlowe]:
		_pack(c)
	field.leader.global_position = BYE_WYR
	field.face_toward(fig, ACADEMY_DOOR)
	field.face_toward(albert, BYE_WYR)
	field.face_toward(merlowe, BYE_WYR)
	_shot(BYE_WYR + Vector3(1.6, 1.75, 1.1), ACADEMY_DOOR + Vector3(1.3, 1.1, 0.0), 0.0)
	await get_tree().create_timer(0.3).timeout
	await field._fade_to(0.0)
	await field.say("Merlowe", "There's our keeper. Did the Queen frighten you?", "merlowe", merlowe, "happy")
	await field.say("Wyr", "A little.", "wyr", fig)
	await field.say("Albert", "She frightens the Academy too. She also pays for it.", "albert", albert)
	await Actor.walk(albert, BYE_ALBERT + Vector3(0.6, 0, -0.1), 0.5).finished
	field.face_toward(albert, BYE_WYR)
	_shot(BYE_WYR + Vector3(0.9, 1.6, 0.9), ACADEMY_DOOR + Vector3(2.0, 1.15, 0.6), 0.8)
	await field.say("Albert", "Here. For your reports. The Queen will want them neat. I've ruled the pages for you.", "albert", albert)
	FieldState.set_flag(Journal.FLAG)
	await field.announce("Received the *Journal*.")
	field.show_message("The Journal is in the menu", 3.0)
	await Actor.walk(albert, BYE_ALBERT, 0.5).finished
	field.face_toward(albert, BYE_WYR)
	await Actor.walk(merlowe, BYE_MERLOWE + Vector3(0.6, 0, 0.1), 0.5).finished
	field.face_toward(merlowe, BYE_WYR)
	_shot(BYE_WYR + Vector3(0.9, 1.6, -0.9), ACADEMY_DOOR + Vector3(2.0, 1.15, -0.6), 0.8)
	await field.say("Merlowe", "And this—an Item Shop Voucher. Take it to Pell at the inn and she'll stitch an extra slot into your pouch, for a Potion or an Ether.", "merlowe", merlowe, "happy")
	FieldState.set_flag("pouch_voucher")
	await field.announce("Received an *Item Shop Voucher*.")
	await Actor.walk(merlowe, BYE_MERLOWE, 0.5).finished
	field.face_toward(merlowe, BYE_WYR)
	_shot(BYE_WYR + Vector3(1.6, 1.75, 1.1), ACADEMY_DOOR + Vector3(1.3, 1.1, 0.0), 0.8)
	await field.say("Albert", "We'll be in there, taking the Architects' machine apart and putting it back together better. Come and see us when you're back.", "albert", albert)
	await field.say("Merlowe", "Come back, Wyr. That's the whole request.", "merlowe", merlowe)
	# The door opens; they go in; it shuts.
	var leaf := get_node("AcademyDoor/Leaf") as Node3D
	var t := create_tween()
	t.tween_property(leaf, "rotation_degrees:y", -95.0, 0.8).set_trans(Tween.TRANS_SINE)
	await t.finished
	for c in [merlowe, albert]:
		field.face_toward(c, ACADEMY_DOOR)
		Actor.walk(c, ACADEMY_DOOR + Vector3(0.2, 0, 0.0), 1.3)
		await get_tree().create_timer(0.5).timeout
	await get_tree().create_timer(0.7).timeout
	for c in [merlowe, albert]:
		Actor.fade(c, 0.0, 0.3)
	await get_tree().create_timer(0.4).timeout
	t = create_tween()
	t.tween_property(leaf, "rotation_degrees:y", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	await t.finished
	for c in [albert, merlowe]:
		if is_instance_valid(c):
			c.queue_free()
	albert = null
	merlowe = null
	FieldState.set_flag("geldast_goodbye")
	_shot(BYE_WYR + Vector3(2.6, 2.3, 2.2), ACADEMY_DOOR + Vector3(0.4, 1.3, 0.0), 1.2)
	await field.say("Aurora", "I'll miss them. ...Is that strange?", "aurora", null)


## A traveller's pack on someone's back.
func _pack(c: Combatant) -> void:
	var body := c.get_node_or_null("Body") as Node3D
	if body == null or body.has_node("Pack"):
		return
	var p := Props.node(body, Vector3(0, 0.15, 0.3))
	p.name = "Pack"
	Props.box(p, Vector3(0.36, 0.42, 0.2), Vector3.ZERO, Color(0.4, 0.33, 0.24))
	Props.box(p, Vector3(0.38, 0.1, 0.22), Vector3(0, 0.22, 0), Color(0.34, 0.27, 0.2))
	Props.cyl(p, 0.07, 0.07, 0.4, Vector3(0, 0.3, 0.02), Color(0.45, 0.42, 0.36), Vector3(0, 0, 90), 6)
