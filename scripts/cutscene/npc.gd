class_name Npc
extends RefCounted
## Townsfolk and other extras for cutscenes (and, later, the field): built
## from parts the same way the party's figures are (Figure), so they move
## the same (FigureAnim: breathing, the walk cycle, pose sequences).
##
## A look is a Dictionary; anything left out is filled in:
##   species  one of SPECIES (no humans: Haidran's people are animals)
##   fur, light   coat and muzzle / belly colours (defaults per species)
##   height   0.55 (a small child) to 1.25 (very tall); 1.0 is the Knight's
##   build    "slim", "average", "stout"
##   child    true: a bigger head for the body, a smaller default height
##   outfit   one of OUTFITS, or a uniform: "armor" (a soldier; with
##            rank "captain": gold trim, a cape, bigger pauldrons) or
##            "coat" (a physician's long coat and satchel)
##   cloth, cloth2   the outfit's two colours (muted)
##   hat      one of HATS, or "helmet" (a soldier's open-faced helm)
##   tool_belt    true / false
##   tool     one of TOOLS, held in the right hand ("spear": on guard)
##   sidearm  "sword": a sword sheathed at the left hip (soldiers), or "none"
##   wounded  true: a bloodied bandage round the head, a torn, stained sleeve
##   weapon   what a fighter wearing this look holds instead of its class's
##            weapon: "book" (Albert's spellbook), "short_staff" (Merlowe's)
##   back     a staff slung on the back: "staff_orb" (Albert's),
##            "staff_sun" (Merlowe's), or "none"
##   antlers  deer only, true / false
##
## Npc.make(parent, look, position, yaw) puts one in a scene;
## Npc.random_look(seed, {child = true, ...}) makes a look, the same every
## time for the same seed (crowds), with any keys given kept.

const SPECIES := ["rabbit", "bear", "goat", "squirrel", "wolf", "turtle", "rat", "lizard", "boar", "hyena",
		"raccoon", "fox", "cat", "dog", "mouse", "deer", "horse", "badger", "otter", "owl", "mole", "sheep"]
## Species for named people only, never picked at random (adding them to
## SPECIES would change every random townsperson's look). Geldast (9 Dec):
## King Aldric the lion, Queen Isolde the snow leopard, Tobin the
## armadillo, Mirelle the fennec.
const NAMED_SPECIES := ["lion", "snow_leopard", "armadillo", "fennec"]
const OUTFITS := ["tunic", "apron", "overalls", "robe", "cloak", "hoodie", "vest"]
## Outfits for those in service (not picked at random for townsfolk).
const UNIFORMS := ["armor", "coat"]
const HATS := ["none", "hard_hat", "goggles", "hood", "cap", "straw_hat", "headscarf"]
## The Geldarian Kingdom's colours: everyone in its service wears them.
## The Kingdom's soldiers wear blue (Wyr's blue); red is for high-ranking
## officers (the Captain).
const KINGDOM_BLUE := Color(0.25, 0.45, 0.9)
const KINGDOM_RED := Color(0.44, 0.2, 0.18)
const KINGDOM_DARK := Color(0.24, 0.21, 0.2)
const GOLD := Color(0.64, 0.53, 0.32)
const TOOLS := ["none", "shovel", "pickaxe", "crowbar", "lantern", "basket"]
## Not picked at random: a guard's spear.
const GUARD_TOOLS := ["spear"]

## Coat and light (muzzle) colours per species.
const COATS := {
	"rabbit": [Color(0.72, 0.64, 0.54), Color(0.93, 0.89, 0.8)],
	"bear": [Color(0.42, 0.3, 0.22), Color(0.62, 0.5, 0.38)],
	"goat": [Color(0.82, 0.8, 0.74), Color(0.92, 0.9, 0.85)],
	"squirrel": [Color(0.66, 0.38, 0.2), Color(0.9, 0.82, 0.68)],
	"wolf": [Color(0.5, 0.5, 0.52), Color(0.78, 0.77, 0.74)],
	"turtle": [Color(0.44, 0.52, 0.34), Color(0.7, 0.68, 0.5)],
	"rat": [Color(0.5, 0.46, 0.44), Color(0.78, 0.74, 0.72)],
	"lizard": [Color(0.4, 0.55, 0.38), Color(0.72, 0.74, 0.52)],
	"boar": [Color(0.42, 0.33, 0.27), Color(0.68, 0.52, 0.48)],
	"hyena": [Color(0.66, 0.56, 0.4), Color(0.82, 0.74, 0.6)],
	"raccoon": [Color(0.5, 0.5, 0.52), Color(0.84, 0.83, 0.8)],
	"fox": [Color(0.74, 0.42, 0.22), Color(0.94, 0.9, 0.84)],
	"cat": [Color(0.56, 0.5, 0.44), Color(0.86, 0.82, 0.76)],
	"dog": [Color(0.62, 0.48, 0.32), Color(0.86, 0.78, 0.66)],
	"mouse": [Color(0.62, 0.56, 0.5), Color(0.88, 0.84, 0.8)],
	"deer": [Color(0.6, 0.44, 0.3), Color(0.9, 0.84, 0.74)],
	"horse": [Color(0.46, 0.33, 0.24), Color(0.62, 0.5, 0.42)],
	"badger": [Color(0.42, 0.42, 0.44), Color(0.9, 0.9, 0.88)],
	"otter": [Color(0.42, 0.32, 0.24), Color(0.7, 0.6, 0.5)],
	"owl": [Color(0.55, 0.45, 0.34), Color(0.84, 0.78, 0.66)],
	"mole": [Color(0.24, 0.22, 0.24), Color(0.85, 0.6, 0.62)],
	"sheep": [Color(0.3, 0.28, 0.27), Color(0.9, 0.88, 0.82)],
	"lion": [Color(0.68, 0.55, 0.36), Color(0.88, 0.8, 0.64)],
	"snow_leopard": [Color(0.78, 0.78, 0.76), Color(0.93, 0.93, 0.91)],
	"armadillo": [Color(0.6, 0.52, 0.45), Color(0.78, 0.7, 0.62)],
	"fennec": [Color(0.86, 0.74, 0.55), Color(0.95, 0.9, 0.82)],
}
## The lion's mane, the snow leopard's spots, the armadillo's bands.
const MANE := Color(0.46, 0.33, 0.2)
const SPOTS := Color(0.34, 0.34, 0.36)
const BANDS := Color(0.48, 0.42, 0.36)
## Muted cloth colours.
const CLOTHS := [Color(0.45, 0.38, 0.3), Color(0.38, 0.42, 0.36), Color(0.36, 0.38, 0.45), Color(0.5, 0.36, 0.32),
		Color(0.55, 0.5, 0.4), Color(0.32, 0.32, 0.34), Color(0.48, 0.44, 0.48), Color(0.4, 0.46, 0.5),
		Color(0.58, 0.54, 0.46), Color(0.44, 0.3, 0.28)]
const DENIM := Color(0.32, 0.38, 0.48)
const LEATHER := Color(0.36, 0.25, 0.16)
const DARK := Color(0.16, 0.15, 0.15)
const BLACK := Color(0.06, 0.06, 0.07)
const PINK := Color(0.9, 0.62, 0.64)
const HARD_HAT := Color(0.76, 0.62, 0.28)
const STRAW := Color(0.78, 0.68, 0.45)
const LENS := Color(0.45, 0.6, 0.6)
const STEEL := Color(0.55, 0.57, 0.6)
const WOOD := Color(0.45, 0.32, 0.2)


## A soldier of the Kingdom (its red, armour, maybe a helmet): any species.
static func soldier_look(seed: int, keep := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 31 + 7
	var look := random_look(seed, {"child": false, "outfit": "armor", "cloth": KINGDOM_BLUE, "cloth2": STEEL.darkened(0.3),
			"hat": "helmet" if rng.randf() < 0.6 else "none", "tool": "none", "tool_belt": false, "sidearm": "sword"})
	for k in keep:
		look[k] = keep[k]
	return look


## A complete look from a seed (the same seed, the same person). Keys in
## `keep` are used as given.
static func random_look(seed: int, keep := {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var child := bool(keep.get("child", rng.randf() < 0.15))
	var look := {
		"species": SPECIES[rng.randi() % SPECIES.size()],
		"child": child,
		"height": rng.randf_range(0.55, 0.72) if child else rng.randf_range(0.86, 1.2),
		"build": ["slim", "average", "average", "stout"][rng.randi() % 4],
		"outfit": OUTFITS[rng.randi() % OUTFITS.size()],
		"cloth": CLOTHS[rng.randi() % CLOTHS.size()],
		"cloth2": CLOTHS[rng.randi() % CLOTHS.size()],
		"hat": HATS[rng.randi() % HATS.size()] if rng.randf() < 0.55 else "none",
		"tool_belt": not child and rng.randf() < 0.3,
		"tool": "none",
		"antlers": rng.randf() < 0.5,
		"shade": rng.randf_range(-0.12, 0.12),
	}
	for k in keep:
		look[k] = keep[k]
	return look


## One NPC in a scene. Returns the figure (a Combatant, as the fighters
## are, without any fighting); it's built as it enters the scene.
static func make(parent: Node3D, look: Dictionary, pos: Vector3, yaw := 0.0) -> Combatant:
	var full := _complete(look)
	var c := (load("res://scenes/characters/party_member.tscn") as PackedScene).instantiate() as Combatant
	c.class_id = "npc"  # no fighter of that name: the figure is built here
	c.display_name = String(full["species"]).capitalize()
	c.set_meta("look", full)
	parent.add_child(c)
	c.position = pos
	c.rotation.y = yaw
	c.hide_reach = true
	c.add_to_group("people")  # (scripted walkers keep clear of them: FieldWalker)
	Actor._when_ready(c, func():
		Actor._tidy(c)
		_build(c, full))
	Face.attach(c)  # blinks, expressions, glances and fidgets
	return c


## Gives a fighter (the party's Mage, Cleric...) an NPC's look while it
## keeps its class: Albert fights as the Mage, Merlowe as the Cleric. What
## it holds in its right hand (the staff, with its spell and trail marks)
## moves over to the new hand. Call once the fighter is built.
static func restyle(c: Combatant, look: Dictionary) -> void:
	var full := _complete(look)
	c.set_meta("look", full)
	var body := c.get_node("Body") as MeshInstance3D
	var held := body.find_child("WeapR", true, false) as Node3D
	full["back"] = "none"  # the fighter's own weapon is carried instead
	var weapon := String(full.get("weapon", ""))
	if held:
		held.get_parent().remove_child(held)
		full["tool"] = "none"
		full["sidearm"] = "none"
		if HELD.has(weapon):
			# Their own weapon instead of the class's (the same wrist, so the
			# moves still swing it; the trail marks move with it).
			var kind: Array = HELD[weapon]
			for part in held.get_children():
				part.free()
			held.rotation_degrees = kind[0]
			Figure._add_parts(held, kind[1])
			held.set_meta("carry", kind[2])
	var old_k := maxf(body.scale.y, 0.01)
	for part in body.get_children():
		part.free()
	body.position.y /= old_k
	body.scale = Vector3.ONE
	_build(c, full, false)
	if held:
		var arm := body.find_child("ForearmR", true, false) as Node3D
		if arm == null:
			arm = body.find_child("ArmR", true, false) as Node3D
		if arm:
			arm.add_child(held)
	c._body_rest_position = body.position
	if c.anim:
		# The animator keeps going with the new joints (and the same trails).
		c.anim.joints.clear()
		c.anim.rest.clear()
		for j in FigureAnim.JOINTS:
			var node := body.find_child(j, true, false) as Node3D
			if node:
				c.anim.joints[j] = node
				c.anim.rest[j] = node.rotation_degrees
		c.anim.body_rest = body.position
	else:
		c.anim = FigureAnim.attach(c)


static func _complete(look: Dictionary) -> Dictionary:
	var full := random_look(hash(str(look)), {})
	for k in look:
		full[k] = look[k]
	var sp := String(full["species"])
	if not COATS.has(sp):
		sp = "rabbit"
		full["species"] = sp
	if not look.has("fur"):
		full["fur"] = (COATS[sp][0] as Color).lightened(maxf(float(full.get("shade", 0.0)), 0.0)).darkened(maxf(-float(full.get("shade", 0.0)), 0.0))
	if not look.has("light"):
		full["light"] = COATS[sp][1]
	if bool(full["child"]) and not look.has("height"):
		full["height"] = 0.62
	return full


# --- Building ----------------------------------------------------------------

static func _build(c: Combatant, look: Dictionary, animate := true) -> void:
	var body := c.get_node("Body") as MeshInstance3D
	var fur: Color = look["fur"]
	var light: Color = look["light"]
	var cloth: Color = look["cloth"]
	var cloth2: Color = look["cloth2"]
	var outfit := String(look["outfit"])
	var build := String(look["build"])
	var w := {"slim": 0.88, "average": 1.0, "stout": 1.18}.get(build, 1.0) as float
	var parts: Array = []
	# Torso: the outfit's top (or the shirt under it).
	var top := cloth
	match outfit:
		"overalls", "vest":
			top = cloth2
		"apron":
			top = cloth2
		"armor":
			top = cloth2  # mail under the plates
	var torso := ["cyl", 0.29, 0.25, 0.62, 6, Vector3(0, 0.12, 0)]
	parts += _head(look)
	# Legs, trousers and boots (a robe hides them under its skirt).
	var trousers := DENIM if outfit == "overalls" else cloth.darkened(0.25)
	parts += [
		["box", Vector3(0.17, 0.5, 0.19), Vector3(-0.12, -0.6, 0), Vector3.ZERO, trousers],
		["box", Vector3(0.17, 0.5, 0.19), Vector3(0.12, -0.6, 0), Vector3.ZERO, trousers],
		["box", Vector3(0.19, 0.12, 0.28), Vector3(-0.12, -0.84, -0.04), Vector3.ZERO, LEATHER.darkened(0.3)],
		["box", Vector3(0.19, 0.12, 0.28), Vector3(0.12, -0.84, -0.04), Vector3.ZERO, LEATHER.darkened(0.3)],
	]
	# Arms: sleeves in the top's colour (bare fur for a vest or overalls),
	# paws in the light colour.
	var sleeve := top
	if outfit == "armor":
		sleeve = cloth2.darkened(0.1)
	parts += [
		["box", Vector3(0.13, 0.44, 0.14), Vector3(-0.36, 0.1, 0), Vector3(0, 0, -6), sleeve],
		["box", Vector3(0.13, 0.44, 0.14), Vector3(0.36, 0.1, 0), Vector3(0, 0, 6), sleeve],
		["ball", 0.075, 6, Vector3(-0.37, -0.16, 0), Vector3.ZERO, light],
		["ball", 0.075, 6, Vector3(0.37, -0.16, 0), Vector3.ZERO, light],
	]
	# The outfit's own pieces.
	match outfit:
		"tunic":
			parts += [
				["cyl", 0.27, 0.31, 0.24, 6, Vector3(0, -0.28, 0), Vector3.ZERO, cloth.darkened(0.08)],
				["cyl", 0.27, 0.27, 0.06, 6, Vector3(0, -0.15, 0), Vector3.ZERO, LEATHER],
			]
		"apron":
			parts += [
				["cyl", 0.26, 0.29, 0.2, 6, Vector3(0, -0.26, 0), Vector3.ZERO, cloth2.darkened(0.1)],
				["box", Vector3(0.36, 0.72, 0.04), Vector3(0, -0.1, -0.27), Vector3(-4, 0, 0), cloth],
				["box", Vector3(0.12, 0.1, 0.05), Vector3(0.08, -0.16, -0.3), Vector3.ZERO, cloth.darkened(0.15)],
				["cyl", 0.262, 0.262, 0.04, 6, Vector3(0, -0.05, 0), Vector3.ZERO, cloth.darkened(0.1)],
			]
		"overalls":
			parts += [
				["box", Vector3(0.36, 0.34, 0.05), Vector3(0, 0.0, -0.25), Vector3.ZERO, DENIM],
				["cyl", 0.27, 0.29, 0.26, 6, Vector3(0, -0.27, 0), Vector3.ZERO, DENIM],
				["box", Vector3(0.05, 0.4, 0.04), Vector3(-0.12, 0.25, -0.25), Vector3.ZERO, DENIM],
				["box", Vector3(0.05, 0.4, 0.04), Vector3(0.12, 0.25, -0.25), Vector3.ZERO, DENIM],
				["box", Vector3(0.04, 0.04, 0.02), Vector3(-0.12, 0.12, -0.28), Vector3.ZERO, STEEL],
				["box", Vector3(0.04, 0.04, 0.02), Vector3(0.12, 0.12, -0.28), Vector3.ZERO, STEEL],
			]
		"robe":
			parts += [
				["cyl", 0.28, 0.38, 0.72, 7, Vector3(0, -0.5, 0), Vector3.ZERO, cloth],
				["cyl", 0.27, 0.27, 0.05, 6, Vector3(0, -0.14, 0), Vector3.ZERO, cloth2],
				["box", Vector3(0.06, 0.62, 0.04), Vector3(0, 0.1, -0.27), Vector3.ZERO, cloth2],
			]
		"cloak":
			parts += [
				["cyl", 0.27, 0.31, 0.24, 6, Vector3(0, -0.28, 0), Vector3.ZERO, cloth.darkened(0.08)],
				["box", Vector3(0.56, 1.05, 0.05), Vector3(0, -0.12, 0.27), Vector3(4, 0, 0), cloth2],
				["box", Vector3(0.6, 0.12, 0.36), Vector3(0, 0.42, 0.06), Vector3.ZERO, cloth2],
				["ball", 0.04, 4, Vector3(0, 0.38, -0.24), Vector3.ZERO, STEEL],
			]
		"hoodie":
			parts += [
				["cyl", 0.27, 0.3, 0.16, 6, Vector3(0, -0.24, 0), Vector3.ZERO, cloth.darkened(0.06)],
				["box", Vector3(0.26, 0.12, 0.04), Vector3(0, -0.06, -0.26), Vector3.ZERO, cloth.darkened(0.12)],
				# patches, and the hood down on the back
				["box", Vector3(0.1, 0.1, 0.02), Vector3(-0.1, 0.22, -0.26), Vector3(0, 0, 12), cloth2],
				["box", Vector3(0.1, 0.08, 0.02), Vector3(0.38, 0.0, -0.06), Vector3.ZERO, cloth2],
				["box", Vector3(0.36, 0.2, 0.14), Vector3(0, 0.42, 0.2), Vector3(20, 0, 0), cloth.darkened(0.1)],
			]
		"armor":
			var rank := String(look.get("rank", ""))
			var captain := rank == "captain"
			var warden := rank == "warden"
			var trim := GOLD if (captain or warden) else STEEL.darkened(0.25)
			var big := 1.25 if captain else (1.14 if warden else 1.0)
			parts += [
				# the tabard's skirt, a belt, the breast and back plates
				["cyl", 0.28, 0.32, 0.28, 6, Vector3(0, -0.28, 0), Vector3.ZERO, cloth],
				["cyl", 0.276, 0.276, 0.06, 6, Vector3(0, -0.14, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.42, 0.38, 0.07), Vector3(0, 0.17, -0.25), Vector3(-4, 0, 0), STEEL],
				["box", Vector3(0.42, 0.38, 0.06), Vector3(0, 0.17, 0.25), Vector3(4, 0, 0), STEEL.darkened(0.08)],
				# the tabard down the front over the plate
				["box", Vector3(0.18, 0.5, 0.02), Vector3(0, -0.06, -0.29), Vector3(-4, 0, 0), cloth],
				["box", Vector3(0.2, 0.03, 0.025), Vector3(0, 0.19, -0.3), Vector3.ZERO, trim],
				# pauldrons
				["oval", Vector3(0.14 * big, 0.1 * big, 0.15 * big), 6, Vector3(-0.36, 0.36, 0), Vector3(0, 0, 12), STEEL],
				["oval", Vector3(0.14 * big, 0.1 * big, 0.15 * big), 6, Vector3(0.36, 0.36, 0), Vector3(0, 0, -12), STEEL],
				["box", Vector3(0.62, 0.06, 0.4), Vector3(0, 0.42, 0), Vector3.ZERO, trim],
			]
			if captain:
				parts += [
					["box", Vector3(0.62, 1.1, 0.04), Vector3(0, -0.12, 0.3), Vector3(5, 0, 0), cloth],
					["box", Vector3(0.64, 0.05, 0.05), Vector3(0, 0.4, 0.3), Vector3.ZERO, GOLD],
					["box", Vector3(0.05, 0.5, 0.03), Vector3(-0.14, 0.05, -0.3), Vector3(-4, 0, 0), GOLD],
					["box", Vector3(0.05, 0.5, 0.03), Vector3(0.14, 0.05, -0.3), Vector3(-4, 0, 0), GOLD],
					["box", Vector3(0.08, 0.08, 0.03), Vector3(0, 0.08, -0.31), Vector3(0, 0, 45), GOLD],
					["box", Vector3(0.06, 0.4, 0.05), Vector3(0.22, -0.02, -0.25), Vector3(0, 0, 38), cloth2.lightened(0.2)],
				]
			elif warden:
				# Harbour warden's distinctive coat/mantle & gold chest/belt trim (distinct from Captain's full cape).
				parts += [
					["cyl", 0.29, 0.35, 0.44, 6, Vector3(0, -0.34, 0), Vector3.ZERO, cloth],
					["box", Vector3(0.56, 0.62, 0.04), Vector3(0, -0.12, 0.29), Vector3(6, 0, 0), cloth2],
					["box", Vector3(0.44, 0.035, 0.08), Vector3(0, 0.35, -0.25), Vector3(-4, 0, 0), GOLD],
					["box", Vector3(0.10, 0.08, 0.04), Vector3(0, -0.14, -0.29), Vector3.ZERO, GOLD],
				]
		"coat":
			parts += [
				# a long coat to the knees, lapels, buttons; a satchel on a strap
				["cyl", 0.29, 0.35, 0.56, 7, Vector3(0, -0.38, 0), Vector3.ZERO, cloth],
				["box", Vector3(0.08, 0.46, 0.03), Vector3(-0.08, 0.15, -0.27), Vector3(0, 0, 8), cloth2],
				["box", Vector3(0.08, 0.46, 0.03), Vector3(0.08, 0.15, -0.27), Vector3(0, 0, -8), cloth2],
				["box", Vector3(0.03, 0.03, 0.02), Vector3(0, 0.0, -0.28), Vector3.ZERO, GOLD],
				["box", Vector3(0.03, 0.03, 0.02), Vector3(0, -0.15, -0.28), Vector3.ZERO, GOLD],
				["box", Vector3(0.05, 0.78, 0.03), Vector3(0.02, 0.06, -0.28), Vector3(0, 0, -42), LEATHER],
				["box", Vector3(0.05, 0.78, 0.03), Vector3(0.02, 0.06, 0.28), Vector3(0, 0, -42), LEATHER],
				["box", Vector3(0.12, 0.2, 0.26), Vector3(-0.3, -0.26, 0.0), Vector3.ZERO, LEATHER.lightened(0.08)],
				["box", Vector3(0.13, 0.06, 0.27), Vector3(-0.3, -0.15, 0.0), Vector3.ZERO, LEATHER.darkened(0.1)],
				["box", Vector3(0.02, 0.05, 0.05), Vector3(-0.37, -0.2, 0.0), Vector3.ZERO, GOLD],
			]
		"vest":
			parts += [
				["cyl", 0.27, 0.3, 0.22, 6, Vector3(0, -0.27, 0), Vector3.ZERO, cloth.darkened(0.25)],
				["box", Vector3(0.15, 0.56, 0.05), Vector3(-0.1, 0.1, -0.25), Vector3.ZERO, cloth],
				["box", Vector3(0.15, 0.56, 0.05), Vector3(0.1, 0.1, -0.25), Vector3.ZERO, cloth],
				["box", Vector3(0.58, 0.56, 0.05), Vector3(0, 0.1, 0.25), Vector3.ZERO, cloth],
			]
	if bool(look.get("tool_belt", false)):
		parts += [
			["cyl", 0.275, 0.275, 0.06, 6, Vector3(0, -0.15, 0), Vector3.ZERO, LEATHER],
			["box", Vector3(0.1, 0.12, 0.08), Vector3(-0.2, -0.22, -0.18), Vector3.ZERO, LEATHER.lightened(0.1)],
			["box", Vector3(0.09, 0.1, 0.08), Vector3(0.2, -0.22, -0.18), Vector3.ZERO, LEATHER.lightened(0.1)],
			["box", Vector3(0.03, 0.22, 0.03), Vector3(0.24, -0.3, -0.12), Vector3(0, 0, 10), WOOD],
			["box", Vector3(0.1, 0.05, 0.05), Vector3(0.25, -0.2, -0.12), Vector3.ZERO, STEEL],
		]
	parts += _hat(look)
	parts += _tail(look)
	parts += _shell(look)
	parts += _carried(look)
	if bool(look.get("wounded", false)):
		var blood := Color(0.5, 0.12, 0.1)
		parts += [
			["cyl", 0.175, 0.175, 0.07, 8, Vector3(0, 0.74, 0.0), Vector3(0, 0, -8), Color(0.86, 0.84, 0.78)],
			["box", Vector3(0.07, 0.06, 0.03), Vector3(0.09, 0.75, -0.16), Vector3.ZERO, blood],
			["box", Vector3(0.15, 0.2, 0.16), Vector3(-0.36, 0.0, -0.01), Vector3(0, 0, -6), blood.darkened(0.15)],
		]
	# A bandage wound round the head (Thiago, 5 Dec: Tamsin's sat on top of
	# it like a tile): a band over the brow, slanting, and a pad over the
	# wound at the side.
	if bool(look.get("bandage", false)):
		var gauze := Color(0.86, 0.84, 0.78)
		parts += [
			["cyl", 0.14, 0.158, 0.07, 8, Vector3(0, 0.855, 0.0), Vector3(-6, 0, 12), gauze],
			["box", Vector3(0.05, 0.11, 0.1), Vector3(0.15, 0.84, -0.02), Vector3(0, 0, 18), gauze.darkened(0.05)],
		]
	var tool := _tool(String(look.get("tool", "none")))
	if not tool.is_empty():
		parts.append(["subj", "WeapR", Vector3(0.38, -0.16, -0.12), tool[0], tool[1]])
	# Something in hand (a lantern, a tool): no talking with the hands
	# (Thiago, 5 Dec: they waved the lamp about).
	if tool.is_empty():
		c.remove_meta("holding")
	else:
		c.set_meta("holding", true)
	body.mesh = Figure._shape(torso, Transform3D(Basis(), torso[torso.size() - 1]))
	body.material_override = Figure.material(top)
	Figure.dress(body, parts)
	var nose := c.get_node_or_null("Nose") as Node3D
	if nose:
		nose.visible = false
	# Height and build: the whole figure scales, feet staying on the floor;
	# a build widens or narrows the body, not the head.
	var k := clampf(float(look["height"]), 0.45, 1.4)
	body.scale = Vector3(k * w, k, k * w)
	body.position.y *= k
	var head := body.find_child("Head", true, false) as Node3D
	if head:
		var hk := 1.2 if bool(look["child"]) else 1.0
		head.scale = Vector3(hk / w, hk, hk / w)
	if animate:
		var label := c.get_node_or_null("NameLabel") as Label3D
		if label:
			label.visible = false
		c.anim = FigureAnim.attach(c)


# --- Heads -------------------------------------------------------------------

static func _head(look: Dictionary) -> Array:
	var sp := String(look["species"])
	var fur: Color = look["fur"]
	var light: Color = look["light"]
	# The party's species keep the party's heads (the wolf without the
	# Assassin's scar and red eyes).
	if sp in ["rabbit", "bear", "goat", "squirrel", "turtle", "rat", "lizard", "boar", "hyena", "raccoon"]:
		return Figure._head(fur, light, sp)
	var eye := BLACK
	var parts := [["cyl", 0.16, 0.17, 0.3, 8, Vector3(0, 0.62, 0), Vector3.ZERO, fur],
			["ball", 0.165, 8, Vector3(0, 0.75, 0), Vector3.ZERO, fur]]
	match sp:
		"wolf":
			eye = Color(0.75, 0.55, 0.2)
			parts += [
				["box", Vector3(0.13, 0.11, 0.22), Vector3(0, 0.56, -0.22), Vector3.ZERO, light],
				["box", Vector3(0.06, 0.05, 0.04), Vector3(0, 0.6, -0.34), Vector3.ZERO, BLACK],
				["cyl", 0.0, 0.065, 0.2, 4, Vector3(-0.1, 0.93, 0.0), Vector3(0, 0, 10), fur],
				["cyl", 0.0, 0.065, 0.2, 4, Vector3(0.1, 0.93, 0.0), Vector3(0, 0, -10), fur],
			]
		"fox":
			eye = Color(0.55, 0.38, 0.12)
			parts += [
				["box", Vector3(0.11, 0.09, 0.21), Vector3(0, 0.56, -0.22), Vector3(4, 0, 0), light],
				["box", Vector3(0.05, 0.04, 0.03), Vector3(0, 0.58, -0.33), Vector3.ZERO, BLACK],
				["cyl", 0.0, 0.085, 0.25, 4, Vector3(-0.11, 0.95, 0.0), Vector3(0, 0, 14), fur],
				["cyl", 0.0, 0.085, 0.25, 4, Vector3(0.11, 0.95, 0.0), Vector3(0, 0, -14), fur],
				["cyl", 0.0, 0.035, 0.08, 4, Vector3(-0.135, 1.05, 0.0), Vector3(0, 0, 14), DARK],
				["cyl", 0.0, 0.035, 0.08, 4, Vector3(0.135, 1.05, 0.0), Vector3(0, 0, -14), DARK],
			]
		"cat":
			eye = Color(0.45, 0.6, 0.3)
			parts += [
				["box", Vector3(0.12, 0.08, 0.07), Vector3(0, 0.57, -0.17), Vector3.ZERO, light],
				["box", Vector3(0.04, 0.03, 0.02), Vector3(0, 0.6, -0.21), Vector3.ZERO, PINK],
				["cyl", 0.0, 0.07, 0.15, 4, Vector3(-0.11, 0.9, 0.0), Vector3(0, 0, 14), fur],
				["cyl", 0.0, 0.07, 0.15, 4, Vector3(0.11, 0.9, 0.0), Vector3(0, 0, -14), fur],
				["box", Vector3(0.16, 0.008, 0.008), Vector3(-0.12, 0.57, -0.19), Vector3(0, 0, 8), light.lightened(0.3)],
				["box", Vector3(0.16, 0.008, 0.008), Vector3(0.12, 0.57, -0.19), Vector3(0, 0, -8), light.lightened(0.3)],
			]
		"dog":
			parts += [
				["box", Vector3(0.14, 0.12, 0.18), Vector3(0, 0.56, -0.21), Vector3.ZERO, light],
				["box", Vector3(0.07, 0.05, 0.04), Vector3(0, 0.6, -0.3), Vector3.ZERO, BLACK],
				["box", Vector3(0.06, 0.24, 0.14), Vector3(-0.18, 0.68, 0.0), Vector3(0, 0, -12), fur.darkened(0.2)],
				["box", Vector3(0.06, 0.24, 0.14), Vector3(0.18, 0.68, 0.0), Vector3(0, 0, 12), fur.darkened(0.2)],
			]
		"mouse":
			parts += [
				["box", Vector3(0.09, 0.08, 0.15), Vector3(0, 0.56, -0.2), Vector3(8, 0, 0), light],
				["box", Vector3(0.04, 0.035, 0.03), Vector3(0, 0.56, -0.28), Vector3.ZERO, PINK],
				["cyl", 0.12, 0.12, 0.03, 8, Vector3(-0.16, 0.86, 0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.12, 0.12, 0.03, 8, Vector3(0.16, 0.86, 0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.08, 0.08, 0.02, 8, Vector3(-0.16, 0.86, 0.0), Vector3(90, 0, 0), PINK],
				["cyl", 0.08, 0.08, 0.02, 8, Vector3(0.16, 0.86, 0.0), Vector3(90, 0, 0), PINK],
			]
		"deer":
			parts += [
				["cyl", 0.055, 0.082, 0.18, 6, Vector3(0, 0.56, -0.20), Vector3(-84, 0, 0), light],
				["box", Vector3(0.052, 0.042, 0.032), Vector3(0, 0.585, -0.295), Vector3.ZERO, BLACK],
				["cyl", 0.046, 0.014, 0.18, 5, Vector3(-0.21, 0.80, 0.0), Vector3(0, 0, 62), fur],
				["cyl", 0.046, 0.014, 0.18, 5, Vector3(0.21, 0.80, 0.0), Vector3(0, 0, -62), fur],
			]
			if bool(look.get("antlers", false)):
				for s in [-1.0, 1.0]:
					parts += [
						["box", Vector3(0.035, 0.22, 0.035), Vector3(s * 0.08, 0.98, 0.02), Vector3(0, 0, -s * 18), WOOD.lightened(0.25)],
						["box", Vector3(0.03, 0.12, 0.03), Vector3(s * 0.15, 1.06, -0.02), Vector3(0, 0, -s * 55), WOOD.lightened(0.25)],
						["box", Vector3(0.03, 0.1, 0.03), Vector3(s * 0.11, 1.12, 0.03), Vector3(20, 0, -s * 5), WOOD.lightened(0.25)],
					]
		"horse":
			parts += [
				["box", Vector3(0.15, 0.15, 0.28), Vector3(0, 0.54, -0.24), Vector3(10, 0, 0), light],
				["box", Vector3(0.03, 0.03, 0.02), Vector3(-0.04, 0.52, -0.385), Vector3.ZERO, BLACK],
				["box", Vector3(0.03, 0.03, 0.02), Vector3(0.04, 0.52, -0.385), Vector3.ZERO, BLACK],
				["cyl", 0.0, 0.05, 0.14, 4, Vector3(-0.08, 0.92, 0.02), Vector3(0, 0, 8), fur],
				["cyl", 0.0, 0.05, 0.14, 4, Vector3(0.08, 0.92, 0.02), Vector3(0, 0, -8), fur],
				["box", Vector3(0.06, 0.18, 0.4), Vector3(0, 0.82, 0.1), Vector3.ZERO, fur.darkened(0.45)],
			]
		"badger":
			parts += [
				["cyl", 0.052, 0.08, 0.19, 6, Vector3(0, 0.56, -0.20), Vector3(-90, 0, 0), light],
				["box", Vector3(0.05, 0.04, 0.03), Vector3(0, 0.58, -0.295), Vector3.ZERO, BLACK],
				["box", Vector3(0.07, 0.04, 0.34), Vector3(0, 0.9, -0.02), Vector3.ZERO, light],
				["box", Vector3(0.05, 0.16, 0.2), Vector3(-0.1, 0.72, -0.1), Vector3.ZERO, BLACK],
				["box", Vector3(0.05, 0.16, 0.2), Vector3(0.1, 0.72, -0.1), Vector3.ZERO, BLACK],
				["cyl", 0.048, 0.048, 0.032, 6, Vector3(-0.15, 0.83, 0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.048, 0.048, 0.032, 6, Vector3(0.15, 0.83, 0.02), Vector3(90, 0, 0), fur],
			]
		"otter":
			parts += [
				["box", Vector3(0.18, 0.1, 0.12), Vector3(0, 0.57, -0.18), Vector3.ZERO, light],
				["box", Vector3(0.06, 0.04, 0.03), Vector3(0, 0.6, -0.245), Vector3.ZERO, BLACK],
				["cyl", 0.04, 0.04, 0.03, 6, Vector3(-0.15, 0.8, 0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.04, 0.04, 0.03, 6, Vector3(0.15, 0.8, 0.02), Vector3(90, 0, 0), fur],
				["box", Vector3(0.14, 0.008, 0.008), Vector3(-0.13, 0.57, -0.2), Vector3(0, 0, 6), light.lightened(0.3)],
				["box", Vector3(0.14, 0.008, 0.008), Vector3(0.13, 0.57, -0.2), Vector3(0, 0, -6), light.lightened(0.3)],
			]
		"owl":
			eye = Color(0.95, 0.68, 0.2)
			parts += [
				["box", Vector3(0.3, 0.22, 0.03), Vector3(0, 0.68, -0.16), Vector3.ZERO, light],
				["cyl", 0.0, 0.035, 0.1, 4, Vector3(0, 0.6, -0.19), Vector3(-150, 0, 0), Color(0.7, 0.55, 0.25)],
				["cyl", 0.0, 0.05, 0.13, 4, Vector3(-0.11, 0.92, 0.0), Vector3(0, 0, 18), fur.darkened(0.15)],
				["cyl", 0.0, 0.05, 0.13, 4, Vector3(0.11, 0.92, 0.0), Vector3(0, 0, -18), fur.darkened(0.15)],
				# big round eyes
				["cyl", 0.06, 0.06, 0.02, 8, Vector3(-0.075, 0.69, -0.18), Vector3(90, 0, 0), eye],
				["cyl", 0.06, 0.06, 0.02, 8, Vector3(0.075, 0.69, -0.18), Vector3(90, 0, 0), eye],
			]
		"mole":
			parts += [
				["cyl", 0.04, 0.07, 0.16, 6, Vector3(0, 0.58, -0.22), Vector3(-90, 0, 0), light],
				["ball", 0.04, 5, Vector3(0, 0.58, -0.31), Vector3.ZERO, PINK.darkened(0.1)],
			]
			eye = DARK.lightened(0.05)
		"lion":
			eye = Color(0.62, 0.45, 0.16)
			var mane: Color = look.get("mane", MANE)
			parts += [
				# The mane: a ring behind the face, fuller on top and at the chin.
				["cyl", 0.27, 0.27, 0.2, 10, Vector3(0, 0.71, 0.05), Vector3(90, 0, 0), mane],
				["ball", 0.2, 6, Vector3(0, 0.82, 0.08), Vector3.ZERO, mane],
				["box", Vector3(0.26, 0.16, 0.16), Vector3(0, 0.5, 0.02), Vector3.ZERO, mane],
				["box", Vector3(0.14, 0.1, 0.12), Vector3(0, 0.57, -0.19), Vector3.ZERO, light],
				["box", Vector3(0.06, 0.04, 0.03), Vector3(0, 0.61, -0.255), Vector3.ZERO, BLACK.lightened(0.15)],
				["cyl", 0.05, 0.05, 0.03, 6, Vector3(-0.13, 0.88, -0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.05, 0.05, 0.03, 6, Vector3(0.13, 0.88, -0.02), Vector3(90, 0, 0), fur],
			]
		"snow_leopard":
			eye = Color(0.55, 0.65, 0.68)
			var spot: Color = look.get("spots", SPOTS)
			parts += [
				["box", Vector3(0.12, 0.08, 0.08), Vector3(0, 0.57, -0.17), Vector3.ZERO, light],
				["box", Vector3(0.04, 0.03, 0.02), Vector3(0, 0.6, -0.215), Vector3.ZERO, PINK.darkened(0.2)],
				["cyl", 0.045, 0.05, 0.05, 6, Vector3(-0.12, 0.88, 0.0), Vector3(0, 0, 18), fur],
				["cyl", 0.045, 0.05, 0.05, 6, Vector3(0.12, 0.88, 0.0), Vector3(0, 0, -18), fur],
				["box", Vector3(0.04, 0.04, 0.02), Vector3(-0.1, 0.8, -0.15), Vector3.ZERO, spot],
				["box", Vector3(0.035, 0.035, 0.02), Vector3(0.11, 0.82, -0.14), Vector3.ZERO, spot],
				["box", Vector3(0.04, 0.035, 0.02), Vector3(0.0, 0.88, -0.13), Vector3.ZERO, spot],
				["box", Vector3(0.02, 0.04, 0.04), Vector3(-0.165, 0.72, -0.04), Vector3.ZERO, spot],
				["box", Vector3(0.02, 0.04, 0.04), Vector3(0.165, 0.7, -0.02), Vector3.ZERO, spot],
				["box", Vector3(0.16, 0.008, 0.008), Vector3(-0.12, 0.57, -0.19), Vector3(0, 0, 8), light.lightened(0.3)],
				["box", Vector3(0.16, 0.008, 0.008), Vector3(0.12, 0.57, -0.19), Vector3(0, 0, -8), light.lightened(0.3)],
			]
		"armadillo":
			var band: Color = look.get("bands", BANDS)
			parts += [
				# A long narrow snout, little upright ears, a banded plate on top.
				["cyl", 0.035, 0.07, 0.22, 6, Vector3(0, 0.58, -0.24), Vector3(-80, 0, 0), light],
				["box", Vector3(0.05, 0.035, 0.03), Vector3(0, 0.6, -0.355), Vector3.ZERO, BLACK.lightened(0.1)],
				["box", Vector3(0.05, 0.12, 0.04), Vector3(-0.1, 0.92, 0.04), Vector3(0, 0, 12), fur],
				["box", Vector3(0.05, 0.12, 0.04), Vector3(0.1, 0.92, 0.04), Vector3(0, 0, -12), fur],
				["oval", Vector3(0.15, 0.06, 0.15), 8, Vector3(0, 0.88, -0.02), Vector3.ZERO, band],
				["box", Vector3(0.24, 0.015, 0.02), Vector3(0, 0.9, -0.08), Vector3.ZERO, band.darkened(0.25)],
				["box", Vector3(0.26, 0.015, 0.02), Vector3(0, 0.91, 0.0), Vector3.ZERO, band.darkened(0.25)],
				["box", Vector3(0.24, 0.015, 0.02), Vector3(0, 0.9, 0.08), Vector3.ZERO, band.darkened(0.25)],
			]
		"fennec":
			eye = Color(0.3, 0.22, 0.14)
			parts += [
				["cyl", 0.042, 0.072, 0.18, 6, Vector3(0, 0.56, -0.20), Vector3(-86, 0, 0), light],
				["box", Vector3(0.045, 0.035, 0.03), Vector3(0, 0.582, -0.292), Vector3.ZERO, BLACK],
				["cyl", 0.0, 0.05, 0.10, 4, Vector3(-0.15, 0.56, -0.06), Vector3(0, 10, 74), light],
				["cyl", 0.0, 0.05, 0.10, 4, Vector3(0.15, 0.56, -0.06), Vector3(0, -10, -74), light],
				# The ears: huge.
				["cyl", 0.0, 0.115, 0.37, 4, Vector3(-0.16, 1.0, 0.02), Vector3(0, 0, 24), fur],
				["cyl", 0.0, 0.115, 0.37, 4, Vector3(0.16, 1.0, 0.02), Vector3(0, 0, -24), fur],
				["cyl", 0.0, 0.072, 0.27, 4, Vector3(-0.155, 0.98, -0.02), Vector3(0, 0, 24), light],
				["cyl", 0.0, 0.072, 0.27, 4, Vector3(0.155, 0.98, -0.02), Vector3(0, 0, -24), light],
			]
		"sheep":
			var wool: Color = look.get("wool", Color(0.9, 0.88, 0.82))
			parts += [
				["box", Vector3(0.13, 0.12, 0.16), Vector3(0, 0.56, -0.19), Vector3.ZERO, fur],
				["box", Vector3(0.05, 0.035, 0.03), Vector3(0, 0.58, -0.27), Vector3.ZERO, BLACK],
				["box", Vector3(0.16, 0.05, 0.08), Vector3(-0.22, 0.7, 0.0), Vector3(0, 0, 20), fur],
				["box", Vector3(0.16, 0.05, 0.08), Vector3(0.22, 0.7, 0.0), Vector3(0, 0, -20), fur],
				["ball", 0.1, 5, Vector3(-0.08, 0.88, 0.0), Vector3.ZERO, wool],
				["ball", 0.11, 5, Vector3(0.07, 0.9, 0.02), Vector3.ZERO, wool],
				["ball", 0.09, 5, Vector3(0.0, 0.86, -0.1), Vector3.ZERO, wool],
			]
	var hair := String(look.get("hair", "none"))
	if hair != "none":
		var hcol: Color = look.get("hair_color", fur.darkened(0.14))
		match hair:
			"tuft":
				parts += [
					["cyl", 0.0, 0.055, 0.14, 4, Vector3(-0.02, 0.90, -0.10), Vector3(-24, 0, 18), hcol],
					["cyl", 0.0, 0.042, 0.11, 4, Vector3(0.04, 0.89, -0.11), Vector3(-28, 0, -16), hcol.lightened(0.08)],
				]
			"bob":
				parts += [
					["oval", Vector3(0.178, 0.12, 0.185), 8, Vector3(0, 0.81, 0.02), Vector3.ZERO, hcol],
					["cyl", 0.045, 0.018, 0.13, 4, Vector3(-0.07, 0.74, -0.165), Vector3(-14, 0, -24), hcol],
					["cyl", 0.045, 0.018, 0.13, 4, Vector3(0.07, 0.74, -0.165), Vector3(-14, 0, 24), hcol],
					["cyl", 0.048, 0.022, 0.24, 5, Vector3(-0.165, 0.65, -0.02), Vector3(8, 0, -10), hcol],
					["cyl", 0.048, 0.022, 0.24, 5, Vector3(0.165, 0.65, -0.02), Vector3(8, 0, 10), hcol],
					["box", Vector3(0.30, 0.22, 0.11), Vector3(0, 0.64, 0.135), Vector3(8, 0, 0), hcol],
				]
			"swept":
				parts += [
					["cyl", 0.045, 0.015, 0.15, 4, Vector3(0.05, 0.75, -0.165), Vector3(-14, 0, 32), hcol],
					["cyl", 0.042, 0.018, 0.26, 5, Vector3(-0.155, 0.64, 0.02), Vector3(10, 0, -8), hcol],
					["cyl", 0.042, 0.018, 0.26, 5, Vector3(0.155, 0.64, 0.02), Vector3(10, 0, 8), hcol],
					["cyl", 0.095, 0.06, 0.28, 6, Vector3(0, 0.60, 0.155), Vector3(16, 0, 0), hcol],
				]
	Figure._clear_eyes(parts, eye)  # eyes never vanish into a marking
	if sp != "owl":
		parts += [
			["box", Vector3(0.05, 0.05, 0.02), Vector3(-0.07, 0.66, -0.165), Vector3.ZERO, eye],
			["box", Vector3(0.05, 0.05, 0.02), Vector3(0.07, 0.66, -0.165), Vector3.ZERO, eye],
		]
	return parts


static func _hat(look: Dictionary) -> Array:
	var cloth: Color = look["cloth"]
	var cloth2: Color = look["cloth2"]
	match String(look.get("hat", "none")):
		"hard_hat":
			return [
				["oval", Vector3(0.2, 0.13, 0.21), 8, Vector3(0, 0.83, 0.0), Vector3.ZERO, HARD_HAT],
				["cyl", 0.23, 0.23, 0.03, 8, Vector3(0, 0.8, -0.02), Vector3.ZERO, HARD_HAT.darkened(0.1)],
				["box", Vector3(0.04, 0.05, 0.3), Vector3(0, 0.95, 0.0), Vector3.ZERO, HARD_HAT.darkened(0.15)],
			]
		"goggles":
			return [
				["cyl", 0.172, 0.172, 0.04, 8, Vector3(0, 0.78, 0), Vector3.ZERO, LEATHER.darkened(0.2)],
				["cyl", 0.05, 0.05, 0.05, 8, Vector3(-0.07, 0.8, -0.165), Vector3(90, 0, 0), STEEL],
				["cyl", 0.05, 0.05, 0.05, 8, Vector3(0.07, 0.8, -0.165), Vector3(90, 0, 0), STEEL],
				["cyl", 0.038, 0.038, 0.02, 8, Vector3(-0.07, 0.8, -0.192), Vector3(90, 0, 0), LENS],
				["cyl", 0.038, 0.038, 0.02, 8, Vector3(0.07, 0.8, -0.192), Vector3(90, 0, 0), LENS],
			]
		"hood":
			return [
				["oval", Vector3(0.2, 0.19, 0.21), 8, Vector3(0, 0.76, 0.03), Vector3.ZERO, cloth2],
				["box", Vector3(0.3, 0.1, 0.1), Vector3(0, 0.57, 0.14), Vector3.ZERO, cloth2],
			]
		"cap":
			return [
				["cyl", 0.17, 0.175, 0.08, 8, Vector3(0, 0.86, 0.0), Vector3.ZERO, cloth2],
				["box", Vector3(0.2, 0.025, 0.14), Vector3(0, 0.83, -0.2), Vector3.ZERO, cloth2.darkened(0.15)],
			]
		"straw_hat":
			return [
				["cyl", 0.34, 0.34, 0.025, 10, Vector3(0, 0.84, 0.0), Vector3.ZERO, STRAW],
				["cyl", 0.15, 0.17, 0.13, 8, Vector3(0, 0.91, 0.0), Vector3.ZERO, STRAW],
				["cyl", 0.172, 0.172, 0.03, 8, Vector3(0, 0.86, 0.0), Vector3.ZERO, cloth.darkened(0.2)],
			]
		"helmet":
			return [
				["oval", Vector3(0.19, 0.15, 0.2), 8, Vector3(0, 0.82, 0.0), Vector3.ZERO, STEEL],
				["cyl", 0.2, 0.2, 0.04, 8, Vector3(0, 0.76, 0.0), Vector3.ZERO, STEEL.darkened(0.15)],
				["box", Vector3(0.04, 0.16, 0.12), Vector3(-0.17, 0.64, -0.02), Vector3.ZERO, STEEL.darkened(0.08)],
				["box", Vector3(0.04, 0.16, 0.12), Vector3(0.17, 0.64, -0.02), Vector3.ZERO, STEEL.darkened(0.08)],
				["box", Vector3(0.04, 0.06, 0.34), Vector3(0, 0.96, 0.0), Vector3.ZERO, look["cloth"]],
			]
		"crown":
			# (Up on top of a lion's mane.)
			var y := 0.88 + (0.13 if String(look.get("species", "")) == "lion" else 0.0)
			var parts := [["cyl", 0.17, 0.17, 0.07, 8, Vector3(0, y, 0.0), Vector3.ZERO, GOLD]]
			for k in 6:
				var a := k * TAU / 6.0
				parts.append(["cyl", 0.0, 0.035, 0.09, 4, Vector3(sin(a) * 0.16, y + 0.08, cos(a) * 0.16), Vector3.ZERO, GOLD])
			parts.append(["box", Vector3(0.04, 0.04, 0.02), Vector3(0, y, -0.172), Vector3(0, 0, 45), Color(0.4, 0.5, 0.6)])
			return parts
		"circlet":
			return [
				["cyl", 0.168, 0.168, 0.025, 8, Vector3(0, 0.84, 0.0), Vector3.ZERO, GOLD],
				["box", Vector3(0.035, 0.035, 0.02), Vector3(0, 0.85, -0.168), Vector3(0, 0, 45), Color(0.55, 0.7, 0.8)],
			]
		"headscarf":
			return [
				["oval", Vector3(0.18, 0.11, 0.19), 8, Vector3(0, 0.84, 0.01), Vector3.ZERO, cloth2],
				["box", Vector3(0.08, 0.14, 0.03), Vector3(0.05, 0.66, 0.17), Vector3(15, 0, 15), cloth2],
			]
	return []


static func _tail(look: Dictionary) -> Array:
	var fur: Color = look["fur"]
	var light: Color = look["light"]
	var tail: Array = []
	match String(look["species"]):
		"fox":
			tail = [["cyl", 0.045, 0.14, 0.52, 6, Vector3(0, -0.4, 0.42), Vector3(-60, 0, 0), fur],
					["oval", Vector3(0.085, 0.12, 0.085), 6, Vector3(0, -0.58, 0.66), Vector3(-60, 0, 0), light]]
		"cat", "mouse", "rat":
			var c := PINK if String(look["species"]) != "cat" else fur
			tail = [["cyl", 0.02, 0.035, 0.6, 5, Vector3(0, -0.5, 0.42), Vector3(-55, 0, 0), c]]
		"dog", "wolf", "hyena":
			tail = [["cyl", 0.03, 0.07, 0.36, 5, Vector3(0, -0.3, 0.38), Vector3(-40, 0, 0), fur]]
		"squirrel":
			tail = [["oval", Vector3(0.14, 0.32, 0.1), 6, Vector3(0, 0.0, 0.42), Vector3(-15, 0, 0), fur]]
		"rabbit", "deer", "goat", "bear", "badger", "mole":
			tail = [["ball", 0.07, 5, Vector3(0, -0.3, 0.3), Vector3.ZERO, light if String(look["species"]) in ["rabbit", "deer"] else fur]]
		"horse":
			tail = [["box", Vector3(0.08, 0.5, 0.06), Vector3(0, -0.5, 0.33), Vector3(-15, 0, 0), fur.darkened(0.45)]]
		"otter", "lizard":
			tail = [["cyl", 0.02, 0.09, 0.55, 5, Vector3(0, -0.52, 0.38), Vector3(-65, 0, 0), fur]]
		"raccoon":
			tail = [["cyl", 0.05, 0.09, 0.45, 6, Vector3(0, -0.4, 0.38), Vector3(-50, 0, 0), fur],
					["cyl", 0.07, 0.07, 0.06, 6, Vector3(0, -0.45, 0.45), Vector3(-50, 0, 0), DARK]]
		"lion":
			tail = [["cyl", 0.02, 0.035, 0.6, 5, Vector3(0, -0.5, 0.42), Vector3(-55, 0, 0), fur],
					["ball", 0.06, 5, Vector3(0, -0.76, 0.62), Vector3.ZERO, look.get("mane", MANE)]]
		"snow_leopard":
			tail = [["cyl", 0.06, 0.07, 0.7, 6, Vector3(0, -0.55, 0.46), Vector3(-55, 0, 0), fur],
					["cyl", 0.065, 0.075, 0.06, 6, Vector3(0, -0.45, 0.39), Vector3(-55, 0, 0), look.get("spots", SPOTS)],
					["cyl", 0.06, 0.07, 0.06, 6, Vector3(0, -0.7, 0.56), Vector3(-55, 0, 0), look.get("spots", SPOTS)]]
		"armadillo":
			var band: Color = look.get("bands", BANDS)
			tail = [["cyl", 0.015, 0.06, 0.42, 6, Vector3(0, -0.42, 0.38), Vector3(-55, 0, 0), band]]
			for k in 3:
				tail.append(["cyl", 0.065 - k * 0.012, 0.065 - k * 0.012, 0.025, 6, Vector3(0, -0.3 - k * 0.09, 0.3 + k * 0.065), Vector3(-55, 0, 0), band.darkened(0.25)])
		"fennec":
			tail = [["cyl", 0.04, 0.12, 0.46, 6, Vector3(0, -0.4, 0.42), Vector3(-60, 0, 0), fur],
					["cyl", 0.0, 0.05, 0.12, 6, Vector3(0, -0.55, 0.62), Vector3(-60, 0, 0), DARK]]
		"sheep":
			tail = [["ball", 0.08, 5, Vector3(0, -0.3, 0.3), Vector3.ZERO, look.get("wool", Color(0.9, 0.88, 0.82))]]
		"owl":
			tail = [["box", Vector3(0.22, 0.04, 0.2), Vector3(0, -0.35, 0.3), Vector3(-30, 0, 0), fur.darkened(0.15)]]
	if tail.is_empty():
		return []
	return [["joint", "Tail", Vector3(0, -0.3, 0.24), tail]]


## The armadillo's shell (Thiago, 9 Dec: Tobin's, on his back over his
## clothes): a dome of plates with bands across it, a rim at the bottom.
static func _shell(look: Dictionary) -> Array:
	if String(look["species"]) != "armadillo":
		return []
	var band: Color = look.get("bands", BANDS)
	var parts: Array = [
		["oval", Vector3(0.36, 0.4, 0.18), 10, Vector3(0, 0.1, 0.2), Vector3.ZERO, band],
		["box", Vector3(0.56, 0.05, 0.14), Vector3(0, -0.27, 0.26), Vector3.ZERO, band.darkened(0.2)],
	]
	# Bands across the dome, each as wide and as far out as the dome is there.
	for k in 5:
		var y := -0.16 + k * 0.11
		var f := sqrt(maxf(0.0, 1.0 - pow((y - 0.1) / 0.4, 2.0)))
		parts.append(["box", Vector3(0.6 * f, 0.03, 0.05), Vector3(0, y, 0.2 + 0.17 * f),
				Vector3(-(y - 0.1) * 90.0, 0, 0), band.darkened(0.3)])
	return parts


## A held tool: [rotation at the wrist, parts]. Its handle runs along the
## wrist's +Y from the hand.
## What's carried rather than held: a sword in its scabbard at the left
## hip, a staff slung across the back.
static func _carried(look: Dictionary) -> Array:
	var parts := []
	if String(look.get("sidearm", "none")) == "sword":
		parts.append(["sub", SWORD_AT_HIP[0], SWORD_AT_HIP[1], [
			["box", Vector3(0.085, 0.7, 0.05), Vector3(0, 0.46, 0), Vector3.ZERO, LEATHER.darkened(0.1)],
			["box", Vector3(0.24, 0.045, 0.06), Vector3(0, 0.84, 0), Vector3.ZERO, STEEL],
			["box", Vector3(0.05, 0.16, 0.05), Vector3(0, 0.94, 0), Vector3.ZERO, LEATHER],
		]])
	match String(look.get("sidearm", "none")):
		"book":
			parts.append(["sub", BOOK_AT_HIP[0], BOOK_AT_HIP[1], [
				["box", Vector3(0.06, 0.25, 0.19), Vector3(0, 0, 0), Vector3.ZERO, BOOK_COVER],
				["box", Vector3(0.062, 0.23, 0.17), Vector3(0, 0, 0.012), Vector3.ZERO, Color(0.86, 0.82, 0.7)],
				["box", Vector3(0.07, 0.04, 0.22), Vector3(0, 0.05, 0), Vector3.ZERO, LEATHER],
			]])
		"short_staff":
			parts.append(["sub", SHORT_STAFF_AT_HIP[0], SHORT_STAFF_AT_HIP[1], [
				["cyl", 0.022, 0.022, 0.72, 6, Vector3(0, 0.2, 0), Vector3.ZERO, IVORY],
				["cyl", 0.08, 0.08, 0.03, 8, Vector3(0, 0.58, 0), Vector3(90, 0, 0), GOLD],
			]])
	match String(look.get("back", "none")):
		"staff_orb":
			parts.append(["sub", STAFF_ON_BACK[0], STAFF_ON_BACK[1], [
				["cyl", 0.03, 0.03, 1.5, 6, Vector3(0, 0.25, 0), Vector3.ZERO, WOOD],
				["cyl", 0.08, 0.03, 0.14, 6, Vector3(0, 0.98, 0), Vector3.ZERO, GOLD],
				["ball", 0.1, 6, Vector3(0, 1.1, 0), Vector3.ZERO, Color(0.55, 0.85, 0.92)],
			]])
		"staff_sun":
			parts.append(["sub", STAFF_ON_BACK[0], STAFF_ON_BACK[1], [
				["cyl", 0.03, 0.03, 1.45, 6, Vector3(0, 0.25, 0), Vector3.ZERO, Color(0.86, 0.85, 0.82)],
				["cyl", 0.15, 0.15, 0.04, 8, Vector3(0, 1.05, 0), Vector3(90, 0, 0), GOLD],
			]])
	return parts


## Where things are carried, in a figure's Body: [position, rotation].
const SWORD_AT_HIP := [Vector3(-0.27, -0.12, 0.06), Vector3(150, 0, 8)]
const STAFF_ON_BACK := [Vector3(0.2, -0.42, 0.33), Vector3(-4, 0, 32)]
## Albert's book hangs from his belt at the front of the right hip, flat
## on the robe with the cover out, where his arm doesn't hide it.
const BOOK_AT_HIP := [Vector3(0.255, -0.26, -0.21), Vector3(0, 40, 0)]
## The same spot for the book he fights with (built thin along z, not x).
const BOOK_STOWED := [Vector3(0.270, -0.360, -0.223), Vector3(0, 130, 0)]
const SHORT_STAFF_AT_HIP := [Vector3(-0.29, -0.1, 0.02), Vector3(160, 0, 10)]
const BOOK_COVER := Color(0.36, 0.2, 0.18)
const IVORY := Color(0.86, 0.84, 0.78)

## Held weapons for looks with "weapon": [wrist rotation, parts (with the
## trail marks), where it's carried when put away].
const HELD := {
	# Albert's spellbook, closed, held up in the right hand.
	"book": [Vector3(-70, 0, 0), [
		["box", Vector3(0.21, 0.27, 0.06), Vector3(0, 0.1, -0.02), Vector3.ZERO, BOOK_COVER],
		["box", Vector3(0.19, 0.25, 0.062), Vector3(0.012, 0.1, -0.02), Vector3.ZERO, Color(0.86, 0.82, 0.7)],
		["box", Vector3(0.03, 0.27, 0.07), Vector3(-0.1, 0.1, -0.02), Vector3.ZERO, Color(0.27, 0.15, 0.13)],
		["box", Vector3(0.07, 0.07, 0.065), Vector3(0.02, 0.12, -0.02), Vector3(0, 0, 45), GOLD],
		["mark", "TrailBase", Vector3(0, 0.0, 0)],
		["mark", "TrailTip", Vector3(0, 0.25, 0)],
	], "book"],
	# Merlowe's short staff: a short-sword's length, a small sun disc on top.
	"short_staff": [Vector3(-8, 0, 0), [
		["cyl", 0.022, 0.022, 0.72, 6, Vector3(0, 0.2, 0), Vector3.ZERO, IVORY],
		["cyl", 0.08, 0.08, 0.03, 8, Vector3(0, 0.58, 0), Vector3(90, 0, 0), GOLD],
		["cyl", 0.04, 0.04, 0.035, 6, Vector3(0, 0.58, -0.005), Vector3(90, 0, 0), Color(0.95, 0.85, 0.55)],
		["mark", "TrailBase", Vector3(0, 0.3, 0)],
		["mark", "TrailTip", Vector3(0, 0.6, 0)],
	], "short_staff"],
}


static func _tool(kind: String) -> Array:
	match kind:
		"spear":
			# Upright beside the guard, the head well above it.
			return [Vector3(-6, 0, 0), [
				["box", Vector3(0.04, 1.9, 0.04), Vector3(0, 0.3, 0), Vector3.ZERO, WOOD],
				["cyl", 0.0, 0.05, 0.22, 4, Vector3(0, 1.35, 0), Vector3.ZERO, STEEL],
				["box", Vector3(0.12, 0.03, 0.03), Vector3(0, 1.23, 0), Vector3.ZERO, STEEL],
			]]
		"shovel":
			return [Vector3(-127, 0, 0), [
				["box", Vector3(0.04, 1.1, 0.04), Vector3(0, 0.25, 0), Vector3.ZERO, WOOD],
				["box", Vector3(0.12, 0.05, 0.04), Vector3(0, -0.28, 0), Vector3.ZERO, WOOD.darkened(0.2)],
				["box", Vector3(0.22, 0.28, 0.03), Vector3(0, 0.9, 0.0), Vector3(12, 0, 0), STEEL],
			]]
		"pickaxe":
			return [Vector3(-80, 0, 0), [
				["box", Vector3(0.045, 0.95, 0.045), Vector3(0, 0.3, 0), Vector3.ZERO, WOOD],
				["cyl", 0.0, 0.04, 0.32, 4, Vector3(0, 0.75, -0.16), Vector3(-90, 0, 0), STEEL],
				["cyl", 0.0, 0.04, 0.32, 4, Vector3(0, 0.75, 0.16), Vector3(90, 0, 0), STEEL],
			]]
		"crowbar":
			return Actor.CROWBAR
		"lantern":
			return [Vector3(0, 0, 0), [
				["box", Vector3(0.02, 0.12, 0.02), Vector3(0, -0.08, 0), Vector3.ZERO, DARK],
				["box", Vector3(0.12, 0.16, 0.12), Vector3(0, -0.22, 0), Vector3.ZERO, Color(1.0, 0.8, 0.5)],
			]]
		"basket":
			return [Vector3(0, 0, 0), [
				["cyl", 0.16, 0.12, 0.16, 7, Vector3(0, -0.14, -0.05), Vector3.ZERO, STRAW.darkened(0.15)],
				["box", Vector3(0.02, 0.2, 0.02), Vector3(0, 0.0, -0.05), Vector3.ZERO, STRAW.darkened(0.3)],
			]]
	return []
