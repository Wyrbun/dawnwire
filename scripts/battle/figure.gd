class_name Figure
extends RefCounted
## Low-poly class figures (PS1 style) built from simple shapes, so each class
## reads at a glance: the Knight's helmet and shield, and so on. The parts go
## under the fighter's Body node, so everything that moves the Body (lunges,
## the knocked-out pose, ragdolls) moves the whole figure. The Body keeps its
## class-colour material (read for the HUD); it's drawn as the torso.
##
## Coordinates are the Body's: its centre is 0.9 m up, the feet at y -0.9,
## the figure faces -Z, its right hand is +X.

const PS1_SHADER := preload("res://shaders/ps1.gdshader")

const STEEL := Color(0.5, 0.53, 0.6)
const DARK_STEEL := Color(0.27, 0.29, 0.34)
const LEATHER := Color(0.42, 0.27, 0.16)
const GOLD := Color(0.92, 0.74, 0.3)
const BLACK := Color(0.06, 0.06, 0.08)
const SKIN := Color(0.93, 0.75, 0.6)
const WOOD := Color(0.45, 0.3, 0.18)
const WHITE := Color(0.9, 0.9, 0.93)
const CLOTH_DARK := Color(0.15, 0.14, 0.2)
const RED := Color(0.75, 0.18, 0.14)
const BOOT := Color(0.26, 0.17, 0.1)

static var _materials := {}


## The wobble of every PS1 material (the screen filter sets it: 0 is none).
static var _snap_lines := 320.0


static func set_snap_lines(lines: float) -> void:
	_snap_lines = lines
	for m in _materials.values():
		(m as ShaderMaterial).set_shader_parameter("snap_lines", lines)
	WorldTex.set_snap_lines(lines)


## A shared PS1 material for one colour.
static func material(color: Color) -> ShaderMaterial:
	var key := color.to_html()
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = PS1_SHADER
		m.set_shader_parameter("albedo", color)
		m.set_shader_parameter("snap_lines", _snap_lines)
		_materials[key] = m
	return _materials[key]


## Wyr's colours (from Thiago's reference sheet, kept muted).
const WYR_FUR := Color(0.75, 0.71, 0.65)
const WYR_LIGHT := Color(0.92, 0.87, 0.77)
const WYR_HAIR := Color(0.70, 0.64, 0.58)
const WYR_EYE := Color(0.38, 0.25, 0.14)
const WYR_EYE_BLUE := Color(0.56, 0.82, 0.92)
const WYR_CHEEK_BLUE := Color(0.68, 0.80, 0.85)
const WYR_EAR_PINK := Color(0.92, 0.73, 0.74)
const WYR_TIE := Color(0.46, 0.44, 0.44)
const WYR_SCAR := Color(0.9, 0.66, 0.66)

## Height of each class, as a scale of the 1.9 m base figure: shortest to
## tallest, Cleric, Knight, Mage, Assassin, Archer, Monk. Looks only: reach
## and body size in the fight don't change.
## How different (in brightness) a marking under the eyes must be from them.
const EYE_CONTRAST := 0.25
const HEIGHTS := {"cleric": 0.78, "knight": 0.86, "mage": 0.95, "assassin": 1.0, "archer": 1.07, "monk": 1.15}


## Gives this fighter its class figure (the party classes). Returns false if
## the class has none (it keeps its capsule).
static func build(c: Combatant) -> bool:
	var body := c.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return false
	var main := c.color
	var parts: Array = []
	var torso: Array = []
	match c.class_id:
		"knight":
			# Wyr (Thiago's reference sheet, in everyone's simple style): a
			# lop-eared rabbit, grey-beige fur, cream muzzle and ears, brown
			# eyes, a ponytail out from under an open-faced helm.
			torso = ["cyl", 0.3, 0.25, 0.62, 6, Vector3(0, 0.12, 0)]
			parts = _head(WYR_FUR, WYR_LIGHT, "wyr") + [
				# legs and boots
				["box", Vector3(0.17, 0.5, 0.19), Vector3(-0.12, -0.6, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.17, 0.5, 0.19), Vector3(0.12, -0.6, 0), Vector3.ZERO, DARK_STEEL],
				# boots, long like a rabbit's feet
				["box", Vector3(0.19, 0.12, 0.36), Vector3(-0.12, -0.84, -0.08), Vector3.ZERO, BLACK],
				["box", Vector3(0.19, 0.12, 0.36), Vector3(0.12, -0.84, -0.08), Vector3.ZERO, BLACK],
				# skirt of mail, belt, a gold trim down the tabard; a fluffy
				# tail, the pink scar where it joins
				["cyl", 0.27, 0.3, 0.2, 6, Vector3(0, -0.27, 0), Vector3.ZERO, STEEL],
				["cyl", 0.27, 0.27, 0.07, 6, Vector3(0, -0.17, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.07, 0.5, 0.05), Vector3(0, 0.1, -0.27), Vector3.ZERO, GOLD],
				["joint", "Tail", Vector3(0, -0.3, 0.24), [
					["ball", 0.12, 6, Vector3(0, -0.3, 0.31), Vector3.ZERO, WYR_FUR],
					["box", Vector3(0.1, 0.07, 0.02), Vector3(0, -0.4, 0.27), Vector3(-30, 0, 0), WYR_SCAR],
				]],
				# arms and pauldrons
				["box", Vector3(0.13, 0.46, 0.14), Vector3(-0.36, 0.08, 0), Vector3(0, 0, -6), DARK_STEEL],
				["box", Vector3(0.13, 0.46, 0.14), Vector3(0.36, 0.08, -0.04), Vector3(-25, 0, 6), DARK_STEEL],
				# gauntleted fists (Thiago, 5 Dec): the right round the sword's
				# grip, the left inside the shield
				["box", Vector3(0.12, 0.12, 0.13), Vector3(0.38, -0.16, -0.12), Vector3(-25, 0, 6), DARK_STEEL.lightened(0.18)],
				["box", Vector3(0.12, 0.12, 0.13), Vector3(-0.385, -0.2, -0.01), Vector3(0, 0, -6), DARK_STEEL.lightened(0.18)],
				["ball", 0.16, 6, Vector3(-0.34, 0.38, 0), Vector3.ZERO, STEEL],
				["ball", 0.16, 6, Vector3(0.34, 0.38, 0), Vector3.ZERO, STEEL],
				# open-faced helm: a dome cap close to the head (Thiago, 23 Nov:
				# the jump in size when it comes off felt off), its rim, the plume
				# (the shape of Wyr's hair, a size up: WyrGear.helm_mesh)
				["wyr_helm", "dome", 0, Vector3(0, 0.75, 0), Vector3.ZERO, STEEL],
				["wyr_helm", "band", 0, Vector3(0, 0.75, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.07, 0.14, 0.18), Vector3(0, 1.0, 0.02), Vector3.ZERO, main],
				# kite shield on the left arm, in the class colour, with the Geldarian
				# Kingdom's crest (Thiago, 6 Dec): a gold eight-point star (two squares
				# turned 45° apart, a stud in the middle) in a ring
				["box", Vector3(0.07, 0.62, 0.44), Vector3(-0.5, 0.0, -0.12), Vector3(0, -12, 0), main],
				["box", Vector3(0.075, 0.18, 0.18), Vector3(-0.510, 0.040, -0.130), Vector3(0, -12, 0), GOLD],
				["box", Vector3(0.075, 0.18, 0.18), Vector3(-0.510, 0.040, -0.130), Vector3(45, -12, 0), GOLD],
				["box", Vector3(0.08, 0.06, 0.06), Vector3(-0.513, 0.040, -0.130), Vector3(45, -12, 0), main],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.510, 0.210, -0.130), Vector3(0, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.528, 0.187, -0.047), Vector3(30, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.541, 0.125, 0.014), Vector3(60, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.545, 0.040, 0.036), Vector3(90, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.541, -0.045, 0.014), Vector3(120, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.528, -0.107, -0.047), Vector3(150, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.510, -0.130, -0.130), Vector3(180, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.492, -0.107, -0.213), Vector3(210, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.479, -0.045, -0.274), Vector3(240, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.475, 0.040, -0.296), Vector3(270, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.479, 0.125, -0.274), Vector3(300, -12, 0), GOLD],
				["box", Vector3(0.075, 0.03, 0.095), Vector3(-0.492, 0.187, -0.213), Vector3(330, -12, 0), GOLD],
				# sword in the right hand, held up and forward (WeapR: the wrist)
				["subj", "WeapR", Vector3(0.38, -0.16, -0.12), Vector3(-55, 0, 0), [
					["box", Vector3(0.07, 0.2, 0.07), Vector3(0, 0, 0), Vector3.ZERO, LEATHER],
					["box", Vector3(0.28, 0.05, 0.07), Vector3(0, 0.12, 0), Vector3.ZERO, GOLD],
					["box", Vector3(0.06, 0.72, 0.025), Vector3(0, 0.5, 0), Vector3.ZERO, STEEL],
					["mark", "TrailBase", Vector3(0, 0.2, 0)],
					["mark", "TrailTip", Vector3(0, 0.86, 0)],
				]],
			]
		"archer":
			# Bear, brown fur, a tan muzzle; tall and sturdy, hood down.
			var fur := Color(0.47, 0.3, 0.17)
			var hood := main.darkened(0.3)
			torso = ["cyl", 0.3, 0.26, 0.6, 6, Vector3(0, 0.12, 0)]
			parts = _head(fur, Color(0.76, 0.6, 0.42), "bear") + [
				["box", Vector3(0.17, 0.5, 0.19), Vector3(-0.12, -0.6, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.17, 0.5, 0.19), Vector3(0.12, -0.6, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.19, 0.18, 0.28), Vector3(-0.12, -0.81, -0.03), Vector3.ZERO, BOOT],
				["box", Vector3(0.19, 0.18, 0.28), Vector3(0.12, -0.81, -0.03), Vector3.ZERO, BOOT],
				["cyl", 0.28, 0.33, 0.22, 6, Vector3(0, -0.27, 0), Vector3.ZERO, main],
				["cyl", 0.275, 0.275, 0.06, 6, Vector3(0, -0.15, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.13, 0.44, 0.14), Vector3(-0.36, 0.08, -0.04), Vector3(-20, 0, -6), main],
				["box", Vector3(0.13, 0.44, 0.14), Vector3(0.36, 0.08, 0), Vector3(0, 0, 6), main],
				["ball", 0.085, 6, Vector3(-0.38, -0.15, -0.14), Vector3.ZERO, fur],
				["ball", 0.085, 6, Vector3(0.38, -0.17, 0), Vector3.ZERO, fur],
				# hood down around the shoulders, and a short cape
				["cyl", 0.25, 0.3, 0.12, 6, Vector3(0, 0.44, 0.02), Vector3.ZERO, hood],
				["box", Vector3(0.36, 0.2, 0.14), Vector3(0, 0.44, 0.24), Vector3(-15, 0, 0), hood],
				["box", Vector3(0.5, 0.62, 0.05), Vector3(0, 0.05, 0.3), Vector3(8, 0, 0), hood],
				# quiver on the back, red-feathered arrows
				["sub", Vector3(0.16, 0.12, 0.34), Vector3(0, 0, -20), [
					["cyl", 0.08, 0.07, 0.55, 6, Vector3.ZERO, Vector3.ZERO, LEATHER],
					["box", Vector3(0.035, 0.16, 0.035), Vector3(-0.03, 0.33, 0), Vector3.ZERO, RED],
					["box", Vector3(0.035, 0.18, 0.035), Vector3(0.03, 0.34, 0.02), Vector3.ZERO, RED],
					["box", Vector3(0.035, 0.14, 0.035), Vector3(0.0, 0.32, -0.03), Vector3.ZERO, WHITE],
				]],
				# long bow in the left hand, tips curving back toward her
				["subj", "WeapL", Vector3(-0.42, -0.12, -0.26), Vector3(0, 0, 8), [
					["box", Vector3(0.06, 0.15, 0.07), Vector3.ZERO, Vector3.ZERO, LEATHER],
					["box", Vector3(0.045, 0.52, 0.05), Vector3(0, 0.3, 0.05), Vector3(20, 0, 0), WOOD],
					["box", Vector3(0.045, 0.52, 0.05), Vector3(0, -0.3, 0.05), Vector3(-20, 0, 0), WOOD],
					["box", Vector3(0.012, 1.08, 0.012), Vector3(0, 0, 0.14), Vector3.ZERO, WHITE],
				]],
			]
		"mage":
			# Goat, cream fur, horns swept back, long purple hair.
			var fur := Color(0.92, 0.89, 0.83)
			var hair := Color(0.72, 0.42, 0.86)
			var hat := main.darkened(0.35)
			torso = ["cyl", 0.24, 0.27, 0.55, 6, Vector3(0, 0.15, 0)]
			parts = _head(fur, Color(0.98, 0.96, 0.92), "goat") + [
				["cyl", 0.27, 0.44, 0.78, 8, Vector3(0, -0.5, 0), Vector3.ZERO, main],
				["cyl", 0.445, 0.445, 0.05, 8, Vector3(0, -0.865, 0), Vector3.ZERO, GOLD],
				["cyl", 0.275, 0.275, 0.06, 6, Vector3(0, -0.12, 0), Vector3.ZERO, GOLD],
				["cyl", 0.07, 0.13, 0.45, 6, Vector3(-0.32, 0.08, 0), Vector3(0, 0, -8), main],
				["cyl", 0.07, 0.13, 0.45, 6, Vector3(0.33, 0.06, -0.06), Vector3(-25, 0, 8), main],
				["ball", 0.07, 6, Vector3(-0.35, -0.18, 0), Vector3.ZERO, fur],
				["ball", 0.07, 6, Vector3(0.38, -0.12, -0.16), Vector3.ZERO, fur],
				# long purple hair: down the back, a fringe at the front
				["box", Vector3(0.38, 0.56, 0.13), Vector3(0, 0.48, 0.13), Vector3.ZERO, hair],
				["box", Vector3(0.34, 0.07, 0.06), Vector3(0, 0.74, -0.15), Vector3.ZERO, hair],
				# horns sweeping back from under the brim
				["sub", Vector3(-0.15, 0.78, -0.04), Vector3(0, -30, 40), _horn()],
				["sub", Vector3(0.15, 0.78, -0.04), Vector3(0, 30, -40), _horn()],
				# pointed hat with a gold band, its tip flopping back
				["cyl", 0.37, 0.37, 0.035, 8, Vector3(0, 0.81, 0), Vector3.ZERO, hat],
				["cyl", 0.195, 0.2, 0.06, 8, Vector3(0, 0.85, 0), Vector3.ZERO, GOLD],
				["cyl", 0.0, 0.19, 0.55, 8, Vector3(0, 1.12, 0.06), Vector3(14, 0, 0), hat],
				# staff with a glowing orb (WeapR: turns at the wrist)
				["subj", "WeapR", Vector3(0.38, -0.12, -0.16), Vector3(-8, 0, 0), [
					["cyl", 0.03, 0.03, 1.5, 6, Vector3(0, 0.25, 0), Vector3.ZERO, WOOD],
					["cyl", 0.08, 0.03, 0.14, 6, Vector3(0, 0.98, 0), Vector3.ZERO, GOLD],
					["ball", 0.1, 6, Vector3(0, 1.1, 0), Vector3.ZERO, Color(0.55, 0.92, 1.0)],
					["mark", "TrailBase", Vector3(0, 0.75, 0)],
					["mark", "TrailTip", Vector3(0, 1.15, 0)],
				]],
			]
		"cleric":
			# Squirrel, red-brown fur, crusader mail and surcoat over her robe,
			# a nasal helm with her ear tufts poking out, a big curled tail.
			var fur := Color(0.78, 0.42, 0.18)
			torso = ["cyl", 0.25, 0.27, 0.55, 6, Vector3(0, 0.15, 0)]
			parts = _head(fur, Color(0.97, 0.9, 0.78), "squirrel") + [
				["cyl", 0.27, 0.4, 0.78, 8, Vector3(0, -0.5, 0), Vector3.ZERO, WHITE],
				["cyl", 0.405, 0.405, 0.05, 8, Vector3(0, -0.865, 0), Vector3.ZERO, GOLD],
				["cyl", 0.275, 0.275, 0.06, 6, Vector3(0, -0.12, 0), Vector3.ZERO, LEATHER],
				# mail at the shoulders and arms, a white surcoat with a gold cross
				["cyl", 0.2, 0.3, 0.14, 6, Vector3(0, 0.4, 0), Vector3.ZERO, STEEL],
				["box", Vector3(0.4, 0.5, 0.05), Vector3(0, 0.12, -0.25), Vector3.ZERO, WHITE],
				["box", Vector3(0.07, 0.36, 0.06), Vector3(0, 0.12, -0.27), Vector3.ZERO, GOLD],
				["box", Vector3(0.26, 0.07, 0.06), Vector3(0, 0.2, -0.27), Vector3.ZERO, GOLD],
				["cyl", 0.07, 0.11, 0.45, 6, Vector3(-0.32, 0.08, 0), Vector3(0, 0, -8), STEEL],
				["cyl", 0.07, 0.11, 0.45, 6, Vector3(0.33, 0.06, -0.06), Vector3(-25, 0, 8), STEEL],
				["ball", 0.07, 6, Vector3(-0.35, -0.18, 0), Vector3.ZERO, fur],
				["ball", 0.07, 6, Vector3(0.38, -0.12, -0.16), Vector3.ZERO, fur],
				# nasal helm
				["oval", Vector3(0.195, 0.15, 0.2), 8, Vector3(0, 0.8, 0.01), Vector3.ZERO, STEEL],
				["cyl", 0.2, 0.2, 0.045, 8, Vector3(0, 0.76, 0.01), Vector3.ZERO, GOLD],
				["box", Vector3(0.04, 0.13, 0.04), Vector3(0, 0.7, -0.2), Vector3.ZERO, STEEL],
				# the tail: a big fluffy curl up her back
				["joint", "Tail", Vector3(0, -0.5, 0.28), [
					["oval", Vector3(0.15, 0.2, 0.15), 6, Vector3(0, -0.55, 0.38), Vector3(-40, 0, 0), fur],
					["oval", Vector3(0.19, 0.24, 0.19), 6, Vector3(0, -0.3, 0.52), Vector3(-15, 0, 0), fur],
					["oval", Vector3(0.21, 0.25, 0.2), 6, Vector3(0, -0.02, 0.58), Vector3.ZERO, fur],
					["oval", Vector3(0.2, 0.23, 0.19), 6, Vector3(0, 0.25, 0.56), Vector3(15, 0, 0), fur],
					["oval", Vector3(0.17, 0.18, 0.16), 6, Vector3(0, 0.48, 0.47), Vector3(40, 0, 0), fur],
					["oval", Vector3(0.12, 0.12, 0.12), 6, Vector3(0, 0.62, 0.36), Vector3.ZERO, Color(0.97, 0.9, 0.78)],
				]],
				# staff topped with a sun disc (WeapR: turns at the wrist)
				["subj", "WeapR", Vector3(0.38, -0.12, -0.16), Vector3(-8, 0, 0), [
					["cyl", 0.03, 0.03, 1.45, 6, Vector3(0, 0.25, 0), Vector3.ZERO, WHITE],
					["cyl", 0.15, 0.15, 0.04, 8, Vector3(0, 1.05, 0), Vector3(90, 0, 0), GOLD],
					["cyl", 0.07, 0.07, 0.05, 6, Vector3(0, 1.05, -0.01), Vector3(90, 0, 0), main],
					["mark", "TrailBase", Vector3(0, 0.7, 0)],
					["mark", "TrailTip", Vector3(0, 1.1, 0)],
				]],
			]
		"assassin":
			# Grey wolf, red eyes, a scar over one eye, ears up through the
			# hood, a bushy tail.
			var fur := Color(0.45, 0.46, 0.5)
			var hood := main.darkened(0.45)
			torso = ["cyl", 0.25, 0.21, 0.58, 6, Vector3(0, 0.12, 0)]
			parts = _head(fur, Color(0.8, 0.8, 0.82), "wolf") + [
				["box", Vector3(0.14, 0.52, 0.16), Vector3(-0.1, -0.6, 0), Vector3.ZERO, CLOTH_DARK],
				["box", Vector3(0.14, 0.52, 0.16), Vector3(0.1, -0.6, 0), Vector3.ZERO, CLOTH_DARK],
				["box", Vector3(0.16, 0.14, 0.25), Vector3(-0.1, -0.83, -0.03), Vector3.ZERO, BLACK],
				["box", Vector3(0.16, 0.14, 0.25), Vector3(0.1, -0.83, -0.03), Vector3.ZERO, BLACK],
				["cyl", 0.22, 0.22, 0.06, 6, Vector3(0, -0.17, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.08, 0.36, 0.03), Vector3(0.12, -0.36, 0.23), Vector3(12, 0, 0), main],
				# bushy tail, pale at the tip
				["joint", "Tail", Vector3(0, -0.25, 0.22), [
					["cyl", 0.07, 0.13, 0.5, 6, Vector3(0, -0.42, 0.36), Vector3(-50, 0, 0), fur],
					["ball", 0.075, 6, Vector3(0, -0.6, 0.57), Vector3.ZERO, Color(0.8, 0.8, 0.82)],
				]],
				# arms forward, a dagger in each hand
				["box", Vector3(0.11, 0.44, 0.12), Vector3(-0.3, 0.06, -0.08), Vector3(-32, 0, -4), CLOTH_DARK],
				["box", Vector3(0.11, 0.44, 0.12), Vector3(0.3, 0.06, -0.08), Vector3(-32, 0, 4), CLOTH_DARK],
				["ball", 0.07, 6, Vector3(-0.31, -0.13, -0.2), Vector3.ZERO, BLACK],
				["ball", 0.07, 6, Vector3(0.31, -0.13, -0.2), Vector3.ZERO, BLACK],
				# (WeapL / WeapR: each dagger turns at the wrist.) Held in a reverse
				# grip (Thiago, 30 Nov): the blade comes out of the bottom of
				# the fist, down when the fist is held out in front.
				["subj", "WeapL", Vector3(-0.31, -0.14, -0.22), Vector3(100, 0, 0), _dagger() + [
					["mark", "TrailBase2", Vector3(0, 0.1, 0)],
					["mark", "TrailTip2", Vector3(0, 0.37, 0)],
				]],
				["subj", "WeapR", Vector3(0.31, -0.14, -0.22), Vector3(100, 0, 0), _dagger() + [
					["mark", "TrailBase", Vector3(0, 0.1, 0)],
					["mark", "TrailTip", Vector3(0, 0.37, 0)],
				]],
				# hood (the back of it) and a scarf tail
				["box", Vector3(0.4, 0.42, 0.2), Vector3(0, 0.63, 0.1), Vector3.ZERO, hood],
				["box", Vector3(0.38, 0.06, 0.32), Vector3(0, 0.83, 0.02), Vector3.ZERO, hood],
				["box", Vector3(0.12, 0.55, 0.03), Vector3(0.1, 0.22, 0.26), Vector3(25, 0, 8), main],
			]
		"monk":
			# Snapping turtle: green skin, a hooked beak, a ridged shell on his
			# back over the gi, a spiky tail, clawed feet.
			var skin := Color(0.42, 0.5, 0.3)
			var shell := Color(0.3, 0.27, 0.17)
			var pants := main.darkened(0.2)
			torso = ["cyl", 0.31, 0.25, 0.6, 6, Vector3(0, 0.13, 0)]
			parts = _head(skin, Color(0.75, 0.68, 0.42), "turtle") + [
				# the gi's open neck shows the plastron; a dark red sash
				["box", Vector3(0.16, 0.16, 0.03), Vector3(0, 0.36, -0.27), Vector3(0, 0, 45), Color(0.75, 0.68, 0.42)],
				["cyl", 0.27, 0.27, 0.08, 6, Vector3(0, -0.16, 0), Vector3.ZERO, Color(0.5, 0.12, 0.1)],
				["box", Vector3(0.07, 0.3, 0.03), Vector3(0.18, -0.3, -0.22), Vector3(0, 0, 10), Color(0.5, 0.12, 0.1)],
				# the shell, with a ridge of spikes down the middle
				["oval", Vector3(0.4, 0.46, 0.2), 8, Vector3(0, 0.1, 0.34), Vector3.ZERO, shell],
				["oval", Vector3(0.42, 0.48, 0.08), 8, Vector3(0, 0.1, 0.24), Vector3.ZERO, Color(0.75, 0.68, 0.42)],
				["cyl", 0.0, 0.05, 0.1, 4, Vector3(0, 0.3, 0.52), Vector3(70, 0, 0), shell.darkened(0.3)],
				["cyl", 0.0, 0.05, 0.1, 4, Vector3(0, 0.1, 0.55), Vector3(80, 0, 0), shell.darkened(0.3)],
				["cyl", 0.0, 0.05, 0.1, 4, Vector3(0, -0.1, 0.52), Vector3(95, 0, 0), shell.darkened(0.3)],
				["joint", "Tail", Vector3(0, -0.3, 0.22), [
					["cyl", 0.0, 0.07, 0.4, 5, Vector3(0, -0.45, 0.3), Vector3(120, 0, 0), skin],
				]],
				# baggy trousers, wrapped ankles, clawed feet
				["cyl", 0.12, 0.15, 0.55, 6, Vector3(-0.13, -0.5, 0), Vector3.ZERO, pants],
				["cyl", 0.12, 0.15, 0.55, 6, Vector3(0.13, -0.5, 0), Vector3.ZERO, pants],
				["cyl", 0.1, 0.1, 0.1, 6, Vector3(-0.13, -0.8, 0), Vector3.ZERO, WHITE],
				["cyl", 0.1, 0.1, 0.1, 6, Vector3(0.13, -0.8, 0), Vector3.ZERO, WHITE],
				["box", Vector3(0.16, 0.08, 0.26), Vector3(-0.13, -0.86, -0.05), Vector3.ZERO, skin],
				["box", Vector3(0.16, 0.08, 0.26), Vector3(0.13, -0.86, -0.05), Vector3.ZERO, skin],
				["box", Vector3(0.14, 0.04, 0.05), Vector3(-0.13, -0.88, -0.2), Vector3.ZERO, BLACK],
				["box", Vector3(0.14, 0.04, 0.05), Vector3(0.13, -0.88, -0.2), Vector3.ZERO, BLACK],
				# bare arms, short sleeves, wrapped fists raised
				["box", Vector3(0.17, 0.17, 0.18), Vector3(-0.38, 0.33, 0), Vector3.ZERO, main],
				["box", Vector3(0.17, 0.17, 0.18), Vector3(0.38, 0.33, 0), Vector3.ZERO, main],
				["box", Vector3(0.14, 0.42, 0.15), Vector3(-0.39, 0.08, -0.08), Vector3(-30, 0, 0), skin],
				["box", Vector3(0.14, 0.42, 0.15), Vector3(0.39, 0.08, -0.08), Vector3(-30, 0, 0), skin],
				["box", Vector3(0.16, 0.14, 0.16), Vector3(-0.39, -0.1, -0.2), Vector3.ZERO, WHITE],
				["box", Vector3(0.16, 0.14, 0.16), Vector3(0.39, -0.1, -0.2), Vector3.ZERO, WHITE],
				# headband, prayer beads
				["cyl", 0.172, 0.172, 0.05, 8, Vector3(0, 0.7, 0), Vector3.ZERO, RED],
				["box", Vector3(0.05, 0.18, 0.02), Vector3(0.04, 0.62, 0.18), Vector3(15, 0, 20), RED],
			] + _beads()
		_:
			return false
	body.mesh = _shape(torso, Transform3D(Basis(), torso[torso.size() - 1]))
	body.material_override = material(main)
	dress(body, parts)
	var nose := c.get_node_or_null("Nose") as Node3D
	if nose:
		nose.visible = false  # the figure's face and weapon show where it faces
	# Height: the whole figure scales, feet staying on the floor.
	var k: float = HEIGHTS.get(c.class_id, 1.0)
	body.scale = Vector3(k, k, k)
	body.position.y *= k
	var label := c.get_node_or_null("NameLabel") as Node3D
	if label:
		label.position.y = 1.95 * k + 0.35
	return true


## Where each joint turns, in the Body's coordinates.
const PIVOTS := {
	"Head": Vector3(0, 0.45, 0),
	"ArmL": Vector3(-0.34, 0.38, 0), "ArmR": Vector3(0.34, 0.38, 0),
	"LegL": Vector3(-0.12, -0.35, 0), "LegR": Vector3(0.12, -0.35, 0),
}


## Sorts the parts onto joints (FigureAnim turns them): the head and what
## sits on it, each arm with what it holds, each leg; the rest stays on the
## torso. Tails come already wrapped in a "Tail" joint. A joint's parts
## keep the Body's coordinates here; _add_parts makes them the joint's.
static func _rig(parts: Array) -> Array:
	var groups := {}
	var out := []
	var chest := []
	for p in parts:
		var kind := String(p[0])
		if kind == "joint":
			out.append(p)
			continue
		var at := _part_at(p)
		var joint := ""
		if at.y >= 0.5 and absf(at.x) < 0.3:
			joint = "Head"
		elif absf(at.x) >= 0.28 and at.y >= -0.3 and at.y <= 0.45:
			joint = "ArmL" if at.x < 0.0 else "ArmR"
		elif absf(at.x) >= 0.08 and at.y <= -0.45:
			joint = "LegL" if at.x < 0.0 else "LegR"
		if joint == "":
			# The upper body turns at the waist (Chest); the hips, belt and
			# skirt stay with the legs.
			if at.y >= WAIST.y + 0.06:
				chest.append(p)
			else:
				out.append(p)
		else:
			if not groups.has(joint):
				groups[joint] = []
			groups[joint].append(p)
	# Elbows and knees (Thiago, 29 Nov): each limb's long piece is cut in two
	# at its middle, a small cap over the bend; what's below the bend (hand,
	# weapon, shield, boot) goes on the lower joint.
	for joint in ["ArmL", "ArmR", "LegL", "LegR"]:
		if groups.has(joint):
			groups[joint] = _bend(joint, groups[joint])
	for joint in ["LegL", "LegR"]:
		if groups.has(joint):
			out.append(["joint", joint, PIVOTS[joint], groups[joint]])
	for joint in ["Head", "ArmL", "ArmR"]:
		if groups.has(joint):
			chest.append(["joint", joint, PIVOTS[joint], groups[joint]])
	out.append(["joint", "Chest", WAIST, chest])
	return out


## Puts the parts on a figure's Body, rigged (joints for the head, chest,
## arms with elbows, legs with knees), and moves the torso itself onto the
## Chest so the upper body turns as one. (The Body keeps its mesh for
## anything that reads its colour, but no longer draws it.)
static func dress(body: MeshInstance3D, parts: Array) -> void:
	_add_parts(body, _rig(parts))
	var chest := body.get_node_or_null("Chest") as Node3D
	if chest and body.mesh:
		var torso := MeshInstance3D.new()
		torso.name = "Torso"
		torso.mesh = body.mesh
		torso.material_override = body.material_override
		torso.position = -WAIST
		chest.add_child(torso)
		chest.move_child(torso, 0)
		body.layers = 0


## Where a joint sits, at rest, in the Body's coordinates (the sum of its
## and its parents' places: joints don't turn at rest).
static func rest_offset(body: Node3D, joint: Node3D) -> Vector3:
	var at := Vector3.ZERO
	var n: Node = joint
	while n != null and n != body:
		at += (n as Node3D).position
		n = n.get_parent()
	return at


## Where the upper body turns (Chest), in the Body's coordinates.
const WAIST := Vector3(0, -0.12, 0)


## A part's place (its position entry).
static func _part_at(p: Array) -> Vector3:
	var kind := String(p[0])
	return p[1] if kind == "sub" else (p[2] if kind in ["mark", "subj"] else p[p.size() - 3])


## Cuts a limb's longest upright box in two at its middle (the elbow or
## knee) and moves everything below it onto a lower joint (ForearmL/R,
## ShinL/R), with a cap over the bend. A limb without one stays whole.
static func _bend(joint: String, parts: Array) -> Array:
	var main := -1
	var best := 0.0
	var pivot: Vector3 = PIVOTS[joint]
	for i in parts.size():
		var p: Array = parts[i]
		var tall := _limb_length(p)
		# (the limb itself runs down from its joint: not a shield's trim
		# off to the side)
		if absf(_part_at(p).x - pivot.x) > 0.1:
			continue
		if tall >= 0.3 and tall > best:
			main = i
			best = tall
	if main < 0:
		return parts
	var long: Array = parts[main]
	var n := long.size()
	var mid: Vector3 = long[n - 3]
	var turn: Vector3 = long[n - 2]
	var colour: Color = long[n - 1]
	var up := Basis.from_euler(turn * PI / 180.0).y
	var upper := []
	var lower := []
	for i in parts.size():
		if i == main:
			continue
		var p: Array = parts[i]
		(lower if _part_at(p).y < mid.y - 0.02 else upper).append(p)
	# The hand (Thiago, 5 Dec: hands mustn't float): an arm's lowest small
	# ball. The lower sleeve runs from the elbow straight to it, so the hand
	# always sits on the end of the arm, whatever the sleeve's tilt.
	var hand := -1
	if joint.begins_with("Arm"):
		for i in lower.size():
			var q: Array = lower[i]
			if _hand_size(q) > 0.0 and (hand < 0 or _part_at(q).y < _part_at(lower[hand]).y):
				hand = i
	var low_mid: Vector3 = mid - up * _limb_length(long) * 0.25
	var low_turn := turn
	var low_len := _limb_length(long) * 0.5 + 0.02
	if hand >= 0:
		var at: Vector3 = _part_at(lower[hand])
		var reach := mid - at
		if reach.length() > 0.05:
			# (its end half a hand's radius into the hand: joined, and the
			# hand still shows)
			low_len = reach.length() - _hand_size(lower[hand]) * 0.5
			low_mid = mid - reach.normalized() * low_len * 0.5
			low_turn = Basis(Quaternion(Vector3.UP, reach.normalized())).get_euler() * 180.0 / PI
	var cap := 0.0
	if String(long[0]) == "box":
		var size: Vector3 = long[1]
		var half := Vector3(size.x, size.y * 0.5 + 0.02, size.z)
		upper.append(["box", half, mid + up * size.y * 0.25, turn, colour])
		lower.append(["box", Vector3(size.x, low_len, size.z), low_mid, low_turn, colour])
		cap = minf(size.x, size.z) * 0.62
	else:  # an upright cylinder (baggy trousers, sleeves)
		var top: float = long[1]
		var bottom: float = long[2]
		var tall: float = long[3]
		var sides: int = long[4]
		var waist := (top + bottom) / 2.0
		upper.append(["cyl", top, waist, tall * 0.5 + 0.02, sides, mid + up * tall * 0.25, turn, colour])
		lower.append(["cyl", waist, bottom, low_len, sides, low_mid, low_turn, colour])
		cap = waist * 0.9
	upper.append(["ball", cap, 6, mid, Vector3.ZERO, colour])
	# Shoulders (Thiago, 30 Nov: the Archer's raised arm left a gap): a cap
	# between the joint and the top of the sleeve, so a raised or swung arm
	# stays joined to the body.
	if joint.begins_with("Arm"):
		var length := _limb_length(long)
		var thick := 0.0
		if String(long[0]) == "box":
			var size: Vector3 = long[1]
			thick = maxf(size.x, size.z) * 0.5
		else:
			thick = float(long[1])
		var top := mid + up * length * 0.5
		upper.append(["ball", thick + 0.025, 6, top.lerp(pivot, 0.5), Vector3.ZERO, colour])
	var name := ("Forearm" if joint.begins_with("Arm") else "Shin") + joint.substr(joint.length() - 1)
	upper.append(["joint", name, mid, lower])
	return upper


## A hand's size (its radius, or half a fist's width), or 0 if the part
## isn't a hand: a small ball, or a small block (the Monk's wrapped fists).
static func _hand_size(p: Array) -> float:
	match String(p[0]):
		"ball":
			return float(p[1]) if float(p[1]) <= 0.11 else 0.0
		"box":
			var size: Vector3 = p[1]
			var big := maxf(size.x, maxf(size.y, size.z))
			return big * 0.5 if big <= 0.18 and minf(size.x, minf(size.y, size.z)) >= 0.08 else 0.0
	return 0.0


## How long a limb piece is, upright (0 for anything else).
static func _limb_length(p: Array) -> float:
	match String(p[0]):
		"box":
			# (a limb's thin: not a shield or a cape on the arm)
			var size: Vector3 = p[1]
			return size.y if maxf(size.x, size.z) <= 0.24 else 0.0
		"cyl":
			return float(p[3]) if maxf(float(p[1]), float(p[2])) <= 0.2 else 0.0
	return 0.0


## An animal head: the skull in fur, a muzzle in a lighter colour, the
## eyes, and each species' own ears, nose and the rest. Faces -Z.
static func _head(fur: Color, light: Color, kind: String) -> Array:
	var eye := BLACK
	var parts := [["cyl", 0.16, 0.17, 0.3, 8, Vector3(0, 0.62, 0), Vector3.ZERO, fur],
			["ball", 0.165, 8, Vector3(0, 0.75, 0), Vector3.ZERO, fur]]
	var ear := light if kind == "wyr" else fur
	match kind:
		"rabbit", "wyr":
			parts += [
				["box", Vector3(0.16, 0.11, 0.08), Vector3(0, 0.57, -0.17), Vector3.ZERO, light],
				["box", Vector3(0.05, 0.035, 0.03), Vector3(0, 0.615, -0.215), Vector3.ZERO, Color(0.95, 0.55, 0.6)],
				["box", Vector3(0.025, 0.05, 0.02), Vector3(0, 0.53, -0.212), Vector3.ZERO, WHITE],
				# lop ears, hanging past the cheeks, pink inside
				["sub", Vector3(-0.21, 0.74, -0.02), Vector3(0, 0, -16), [
					["box", Vector3(0.06, 0.42, 0.13), Vector3(0, -0.17, 0), Vector3.ZERO, ear],
					["box", Vector3(0.02, 0.32, 0.08), Vector3(0.03, -0.17, 0), Vector3.ZERO, Color(0.95, 0.7, 0.72)],
				]],
				["sub", Vector3(0.21, 0.74, -0.02), Vector3(0, 0, 16), [
					["box", Vector3(0.06, 0.42, 0.13), Vector3(0, -0.17, 0), Vector3.ZERO, ear],
					["box", Vector3(0.02, 0.32, 0.08), Vector3(-0.03, -0.17, 0), Vector3.ZERO, Color(0.95, 0.7, 0.72)],
				]],
			]
		"bear":
			parts += [
				["oval", Vector3(0.105, 0.068, 0.078), 8, Vector3(0, 0.568, -0.185), Vector3.ZERO, light],
				["box", Vector3(0.076, 0.046, 0.038), Vector3(0, 0.598, -0.256), Vector3.ZERO, BLACK],
				["cyl", 0.082, 0.082, 0.055, 8, Vector3(-0.13, 0.84, 0), Vector3(90, 0, 0), fur],
				["cyl", 0.082, 0.082, 0.055, 8, Vector3(0.13, 0.84, 0), Vector3(90, 0, 0), fur],
				["cyl", 0.044, 0.044, 0.024, 8, Vector3(-0.13, 0.84, -0.032), Vector3(90, 0, 0), light],
				["cyl", 0.044, 0.044, 0.024, 8, Vector3(0.13, 0.84, -0.032), Vector3(90, 0, 0), light],
			]
		"goat":
			parts += [
				["oval", Vector3(0.078, 0.072, 0.092), 6, Vector3(0, 0.56, -0.195), Vector3(10, 0, 0), light],
				["box", Vector3(0.068, 0.034, 0.03), Vector3(0, 0.59, -0.282), Vector3.ZERO, Color(0.35, 0.3, 0.3)],
				# tapered floppy ears out to the sides
				["cyl", 0.048, 0.015, 0.19, 5, Vector3(-0.22, 0.66, 0), Vector3(0, 0, 66), fur],
				["cyl", 0.048, 0.015, 0.19, 5, Vector3(0.22, 0.66, 0), Vector3(0, 0, -66), fur],
			]
		"squirrel":
			parts += [
				["box", Vector3(0.14, 0.1, 0.08), Vector3(0, 0.57, -0.17), Vector3.ZERO, light],
				["box", Vector3(0.05, 0.035, 0.03), Vector3(0, 0.61, -0.215), Vector3.ZERO, Color(0.25, 0.15, 0.1)],
				# tufted ears poking up through the helm
				["cyl", 0.0, 0.05, 0.16, 4, Vector3(-0.1, 0.92, 0), Vector3(0, 0, 12), fur],
				["cyl", 0.0, 0.05, 0.16, 4, Vector3(0.1, 0.92, 0), Vector3(0, 0, -12), fur],
				["cyl", 0.0, 0.025, 0.08, 4, Vector3(-0.115, 1.02, 0), Vector3(0, 0, 12), Color(0.45, 0.2, 0.08)],
				["cyl", 0.0, 0.025, 0.08, 4, Vector3(0.115, 1.02, 0), Vector3(0, 0, -12), Color(0.45, 0.2, 0.08)],
			]
		"wolf":
			eye = Color(1.0, 0.12, 0.08)
			parts += [
				# long snout, black nose, cheek ruff, and scar over right eye
				["box", Vector3(0.13, 0.11, 0.22), Vector3(0, 0.56, -0.22), Vector3.ZERO, light],
				["box", Vector3(0.06, 0.05, 0.04), Vector3(0, 0.6, -0.34), Vector3.ZERO, BLACK],
				["cyl", 0.0, 0.052, 0.10, 4, Vector3(-0.15, 0.56, -0.06), Vector3(0, 10, 74), light],
				["cyl", 0.0, 0.052, 0.10, 4, Vector3(0.15, 0.56, -0.06), Vector3(0, -10, -74), light],
				["box", Vector3(0.022, 0.17, 0.008), Vector3(0.07, 0.665, -0.14), Vector3(0, -22.5, -15), Color(0.74, 0.52, 0.52)],
				# pointed ears up through the hood with inner lining
				["cyl", 0.0, 0.068, 0.21, 4, Vector3(-0.1, 0.93, 0.0), Vector3(0, 0, 10), fur],
				["cyl", 0.0, 0.068, 0.21, 4, Vector3(0.1, 0.93, 0.0), Vector3(0, 0, -10), fur],
				["cyl", 0.0, 0.036, 0.13, 4, Vector3(-0.096, 0.90, -0.022), Vector3(0, 0, 10), light],
				["cyl", 0.0, 0.036, 0.13, 4, Vector3(0.096, 0.90, -0.022), Vector3(0, 0, -10), light],
			]
		"turtle":
			parts += [
				# a hooked beak
				["box", Vector3(0.16, 0.1, 0.1), Vector3(0, 0.57, -0.18), Vector3.ZERO, Color(0.3, 0.3, 0.2)],
				["box", Vector3(0.08, 0.08, 0.06), Vector3(0, 0.53, -0.24), Vector3(30, 0, 0), Color(0.3, 0.3, 0.2)],
				["box", Vector3(0.14, 0.025, 0.02), Vector3(0, 0.555, -0.232), Vector3.ZERO, light],
			]
		"rat":
			parts += [
				["cyl", 0.045, 0.075, 0.21, 6, Vector3(0, 0.56, -0.22), Vector3(-84, 0, 0), light],
				["box", Vector3(0.046, 0.038, 0.028), Vector3(0, 0.565, -0.332), Vector3.ZERO, Color(0.95, 0.6, 0.65)],
				["cyl", 0.105, 0.105, 0.032, 8, Vector3(-0.15, 0.83, 0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.105, 0.105, 0.032, 8, Vector3(0.15, 0.83, 0.02), Vector3(90, 0, 0), fur],
				["cyl", 0.068, 0.068, 0.022, 8, Vector3(-0.15, 0.83, -0.002), Vector3(90, 0, 0), Color(0.95, 0.65, 0.68)],
				["cyl", 0.068, 0.068, 0.022, 8, Vector3(0.15, 0.83, -0.002), Vector3(90, 0, 0), Color(0.95, 0.65, 0.68)],
			]
		"lizard":
			eye = Color(1.0, 0.85, 0.2)
			parts += [
				["box", Vector3(0.16, 0.09, 0.24), Vector3(0, 0.57, -0.23), Vector3.ZERO, fur],
				["box", Vector3(0.14, 0.03, 0.2), Vector3(0, 0.52, -0.22), Vector3.ZERO, light],
				["cyl", 0.0, 0.04, 0.16, 4, Vector3(-0.09, 0.84, 0.1), Vector3(-50, 0, 0), light],
				["cyl", 0.0, 0.04, 0.16, 4, Vector3(0.09, 0.84, 0.1), Vector3(-50, 0, 0), light],
				["cyl", 0.0, 0.035, 0.12, 4, Vector3(0, 0.8, 0.15), Vector3(-60, 0, 0), light],
			]
		"boar":
			parts += [
				["box", Vector3(0.2, 0.16, 0.16), Vector3(0, 0.56, -0.2), Vector3.ZERO, fur],
				["cyl", 0.085, 0.085, 0.04, 8, Vector3(0, 0.56, -0.29), Vector3(90, 0, 0), light],
				["box", Vector3(0.025, 0.04, 0.02), Vector3(-0.03, 0.56, -0.31), Vector3.ZERO, BLACK],
				["box", Vector3(0.025, 0.04, 0.02), Vector3(0.03, 0.56, -0.31), Vector3.ZERO, BLACK],
				["cyl", 0.0, 0.03, 0.14, 4, Vector3(-0.1, 0.55, -0.27), Vector3(0, 0, -15), WHITE],
				["cyl", 0.0, 0.03, 0.14, 4, Vector3(0.1, 0.55, -0.27), Vector3(0, 0, 15), WHITE],
				["cyl", 0.0, 0.06, 0.14, 4, Vector3(-0.13, 0.82, 0.02), Vector3(0, 0, 25), fur],
				["cyl", 0.0, 0.06, 0.14, 4, Vector3(0.13, 0.82, 0.02), Vector3(0, 0, -25), fur],
				["box", Vector3(0.06, 0.12, 0.36), Vector3(0, 0.86, 0.06), Vector3.ZERO, Color(0.2, 0.15, 0.12)],
			]
		"hyena":
			parts += [
				["box", Vector3(0.14, 0.11, 0.16), Vector3(0, 0.56, -0.2), Vector3.ZERO, Color(0.3, 0.22, 0.15)],
				["box", Vector3(0.06, 0.04, 0.03), Vector3(0, 0.59, -0.285), Vector3.ZERO, BLACK],
				["cyl", 0.08, 0.08, 0.04, 8, Vector3(-0.14, 0.86, 0.01), Vector3(90, 0, 0), fur],
				["cyl", 0.08, 0.08, 0.04, 8, Vector3(0.14, 0.86, 0.01), Vector3(90, 0, 0), fur],
				["box", Vector3(0.05, 0.14, 0.35), Vector3(0, 0.8, 0.12), Vector3(-20, 0, 0), Color(0.3, 0.22, 0.15)],
				["ball", 0.035, 4, Vector3(-0.1, 0.72, -0.13), Vector3.ZERO, Color(0.35, 0.25, 0.15)],
				["ball", 0.035, 4, Vector3(0.12, 0.6, -0.15), Vector3.ZERO, Color(0.35, 0.25, 0.15)],
			]
		"raccoon":
			eye = WHITE
			parts += [
				["box", Vector3(0.14, 0.1, 0.12), Vector3(0, 0.56, -0.19), Vector3.ZERO, light],
				["box", Vector3(0.05, 0.04, 0.03), Vector3(0, 0.6, -0.255), Vector3.ZERO, BLACK],
				# the mask across the eyes
				["box", Vector3(0.3, 0.09, 0.03), Vector3(0, 0.66, -0.157), Vector3.ZERO, Color(0.12, 0.12, 0.14)],
				["cyl", 0.0, 0.06, 0.13, 4, Vector3(-0.12, 0.85, 0.01), Vector3(0, 0, 18), fur],
				["cyl", 0.0, 0.06, 0.13, 4, Vector3(0.12, 0.85, 0.01), Vector3(0, 0, -18), fur],
			]
	if kind == "wyr":
		parts += _wyr_face()
		return parts
	_clear_eyes(parts, eye)
	parts += [
		["box", Vector3(0.05, 0.05, 0.02), Vector3(-0.07, 0.66, -0.165), Vector3.ZERO, eye],
		["box", Vector3(0.05, 0.05, 0.02), Vector3(0.07, 0.66, -0.165), Vector3.ZERO, eye],
	]
	return parts


## A rule for every face: a marking the eyes sit on (a badger's stripes, a
## mask) must not be the eyes' colour, or the eyes vanish into it. Such a
## marking gets a lighter shade (or a darker one, for light eyes). Changes
## `parts` in place.
static func _clear_eyes(parts: Array, eye: Color) -> void:
	for i in parts.size():
		var p: Array = parts[i]
		if String(p[0]) != "box":
			continue
		var size: Vector3 = p[1]
		var at: Vector3 = p[2]
		if size.x <= 0.06 and size.y <= 0.06:
			continue  # an eye, a nose: not a marking
		if at.z - size.z / 2.0 > -0.12:
			continue  # not on the front of the face
		var covers := false
		for x in [-0.07, 0.07]:
			# touching counts (an eye is 0.05 across)
			if absf(x - at.x) <= size.x / 2.0 + 0.03 and absf(0.66 - at.y) <= size.y / 2.0 + 0.03:
				covers = true
		var c: Color = p[p.size() - 1]
		if not covers or absf(c.get_luminance() - eye.get_luminance()) >= EYE_CONTRAST:
			continue
		var k := 0.0
		var shade := c
		while absf(shade.get_luminance() - eye.get_luminance()) < EYE_CONTRAST and k < 1.0:
			k += 0.05
			shade = c.lightened(k) if eye.get_luminance() < 0.5 else c.darkened(k)
		var q := p.duplicate()
		q[q.size() - 1] = shade
		parts[i] = q


## Wyr's face and hair, kept as simple as everyone else's: brown eyes, a
## fringe and side locks under the
## helm, and the ponytail (a grey hair tie) down the back.
static func _wyr_face() -> Array:
	var parts := []
	for s in [-1.0, 1.0]:
		var side_tag := "L" if s < 0.0 else "R"
		parts += [
			# Dark brown iris kept directly on Head for Face blinking & expressions.
			["box", Vector3(0.05, 0.055, 0.02), Vector3(s * 0.068, 0.662, -0.168), Vector3.ZERO, WYR_EYE],
			# Centered white catchlight and level dark lash/brow (no under-eye blue mark).
			["subj", "WyrEyeDetail" + side_tag, Vector3(s * 0.068, 0.662, -0.164), Vector3.ZERO, [
				["box", Vector3(0.015, 0.015, 0.012), Vector3(0.0, 0.0, -0.011), Vector3.ZERO, WHITE],
				["box", Vector3(0.062, 0.012, 0.018), Vector3(0.0, 0.030, -0.003), Vector3.ZERO, WYR_EYE.darkened(0.45)],
			]],
			# Tapered side locks visible both under the helmet and bare-headed.
			["cyl", 0.032, 0.016, 0.22, 4, Vector3(s * 0.155, 0.64, -0.095), Vector3(4, 0, s * 8), WYR_HAIR],
		]
	parts += [
		# Center-parted brow fringe (tucks cleanly under the helmet rim).
		["cyl", 0.036, 0.014, 0.12, 4, Vector3(-0.075, 0.725, -0.155), Vector3(-12, 0, -28), WYR_HAIR],
		["cyl", 0.036, 0.014, 0.12, 4, Vector3(0.075, 0.725, -0.155), Vector3(-12, 0, 28), WYR_HAIR],
		["box", Vector3(0.28, 0.15, 0.095), Vector3(0, 0.675, 0.125), Vector3.ZERO, WYR_HAIR],
		# Centered low ponytail with two spring-animated joints (Ponytail + PonytailTip) for wind & movement sway.
		["subj", "Ponytail", Vector3(0.0, 0.60, 0.185), Vector3(-22, 0, 0), [
			["cyl", 0.040, 0.040, 0.045, 6, Vector3(0, -0.015, 0), Vector3.ZERO, WYR_TIE],
			["cyl", 0.046, 0.058, 0.20, 6, Vector3(0, -0.12, 0), Vector3.ZERO, WYR_HAIR],
			["subj", "PonytailTip", Vector3(0, -0.21, 0), Vector3(14, 0, 0), [
				["cyl", 0.054, 0.038, 0.24, 6, Vector3(0, -0.11, 0), Vector3.ZERO, WYR_HAIR.darkened(0.04)],
				["cyl", 0.036, 0.008, 0.20, 5, Vector3(0, -0.31, 0.01), Vector3(8, 0, 0), WYR_HAIR],
			]],
		]],
	]
	return parts


## A goat horn: three segments curving up and back.
static func _horn() -> Array:
	var horn := Color(0.55, 0.48, 0.38)
	return [
		["box", Vector3(0.075, 0.18, 0.075), Vector3(0, 0.08, 0.02), Vector3(25, 0, 0), horn],
		["box", Vector3(0.065, 0.17, 0.065), Vector3(0, 0.17, 0.14), Vector3(75, 0, 0), horn],
		["box", Vector3(0.05, 0.15, 0.05), Vector3(0, 0.12, 0.28), Vector3(130, 0, 0), horn],
		["box", Vector3(0.04, 0.1, 0.04), Vector3(0, 0.02, 0.33), Vector3(170, 0, 0), horn],
	]


static func _dagger() -> Array:
	return [
		["box", Vector3(0.04, 0.1, 0.04), Vector3.ZERO, Vector3.ZERO, LEATHER],
		["box", Vector3(0.12, 0.03, 0.04), Vector3(0, 0.06, 0), Vector3.ZERO, STEEL],
		["box", Vector3(0.04, 0.3, 0.015), Vector3(0, 0.22, 0), Vector3.ZERO, STEEL],
	]


## The Monk's prayer beads, an arc across the chest.
static func _beads() -> Array:
	var out := []
	for i in 7:
		var a := deg_to_rad(-60.0 + i * 20.0)
		out.append(["ball", 0.04, 4, Vector3(sin(a) * 0.27, 0.32 - cos(a) * 0.06, -cos(a) * 0.27), Vector3.ZERO, Color(0.35, 0.2, 0.12)])
	return out


## Parts under a node. ["sub", position, rotation, [parts]] groups parts
## that turn together (a sword held at an angle); ["subj", name, position,
## rotation, [parts]] is the same with a name FigureAnim can turn (WeapR,
## WeapL: a weapon at the wrist); `origin` is subtracted
## from the positions given (a joint's pivot).
## ["joint", name, pivot, [parts]] makes a named joint at the pivot; its
## parts are given in the parent's coordinates. ["mark", name, position]
## is an empty named point (TrailBase / TrailTip: where a weapon trail runs;
## a second weapon uses TrailBase2 / TrailTip2).


## Custom low-poly 3D weapon models (PS1 style) for Wyr's swords and Estar's
## staffs, built in WeapR local space with the exact same grip origin and
## length bounds so MoveAnims, WeaponTrail, and Actor.sheathe() stay exact.
static func weapon_parts(weapon_id: String) -> Array:
	var rust := Color(0.46, 0.29, 0.20)
	var rust_dark := Color(0.32, 0.21, 0.16)
	var silver := Color(0.72, 0.78, 0.85)
	var copper := Color(0.80, 0.48, 0.24)
	var alloy := Color(0.74, 0.78, 0.84)
	match weapon_id:
		# --- Wyr's Swords (grip at Y=0, guard Y=0.12, tip Y<=0.86) ---
		"imperial_sword":
			return [
				["box", Vector3(0.07, 0.20, 0.07), Vector3(0, 0, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.085, 0.05, 0.08), Vector3(0, -0.11, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.28, 0.05, 0.07), Vector3(0, 0.12, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.06, 0.72, 0.025), Vector3(0, 0.50, 0), Vector3.ZERO, STEEL],
			]
		"rebar_blade":
			# Hammered iron rebar with diagonal ribbing ridges and a heavier beaten tip.
			return [
				["box", Vector3(0.074, 0.21, 0.074), Vector3(0, 0, 0), Vector3.ZERO, CLOTH_DARK],
				["cyl", 0.055, 0.055, 0.055, 6, Vector3(0, -0.115, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.24, 0.06, 0.08), Vector3(0, 0.12, 0), Vector3(0, 0, 3), rust],
				["box", Vector3(0.055, 0.42, 0.036), Vector3(0, 0.35, 0), Vector3.ZERO, rust_dark],
				["box", Vector3(0.085, 0.32, 0.030), Vector3(0, 0.69, 0), Vector3.ZERO, STEEL.darkened(0.14)],
				# Diagonal rebar ridges along the lower shaft
				["box", Vector3(0.072, 0.022, 0.044), Vector3(0, 0.24, 0), Vector3(0, 0, 22), rust],
				["box", Vector3(0.072, 0.022, 0.044), Vector3(0, 0.34, 0), Vector3(0, 0, 22), rust],
				["box", Vector3(0.072, 0.022, 0.044), Vector3(0, 0.44, 0), Vector3(0, 0, 22), rust],
				["box", Vector3(0.072, 0.022, 0.044), Vector3(0, 0.54, 0), Vector3(0, 0, 22), rust],
			]
		"serrated_broadsword":
			# Wide steel broadsword with central dark fuller and 4 sawtooth back-notches.
			return [
				["box", Vector3(0.072, 0.20, 0.072), Vector3(0, 0, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.085, 0.055, 0.08), Vector3(0, -0.11, 0), Vector3.ZERO, STEEL],
				["box", Vector3(0.30, 0.055, 0.076), Vector3(0, 0.12, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.09, 0.065, 0.084), Vector3(0, 0.12, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.084, 0.70, 0.026), Vector3(0, 0.49, 0), Vector3.ZERO, STEEL],
				["box", Vector3(0.024, 0.54, 0.031), Vector3(0, 0.46, 0), Vector3.ZERO, DARK_STEEL],
				# Four sawtooth serrations along the +X edge
				["box", Vector3(0.036, 0.065, 0.022), Vector3(0.046, 0.30, 0), Vector3(0, 0, -32), silver],
				["box", Vector3(0.036, 0.065, 0.022), Vector3(0.046, 0.44, 0), Vector3(0, 0, -32), silver],
				["box", Vector3(0.036, 0.065, 0.022), Vector3(0.046, 0.58, 0), Vector3(0, 0, -32), silver],
				["box", Vector3(0.036, 0.065, 0.022), Vector3(0.046, 0.72, 0), Vector3(0, 0, -32), silver],
			]
		"springsteel_sword":
			# Light curved leaf-spring sabre with bright silver-blue sheen and knuckle-bow.
			return [
				["box", Vector3(0.064, 0.20, 0.064), Vector3(0, 0, 0), Vector3.ZERO, Color(0.22, 0.28, 0.38)],
				["cyl", 0.045, 0.04, 0.05, 6, Vector3(0, -0.11, 0), Vector3.ZERO, silver],
				["box", Vector3(0.22, 0.042, 0.062), Vector3(0.02, 0.115, 0), Vector3.ZERO, GOLD],
				# Curved knuckle-bow protecting the sword hand along +X
				["box", Vector3(0.024, 0.22, 0.032), Vector3(0.115, 0.01, 0), Vector3(0, 0, -6), GOLD],
				["box", Vector3(0.10, 0.024, 0.032), Vector3(0.065, -0.10, 0), Vector3.ZERO, GOLD],
				# Gently swept two-segment leaf-spring blade
				["box", Vector3(0.054, 0.40, 0.022), Vector3(0, 0.33, 0), Vector3.ZERO, silver],
				["box", Vector3(0.044, 0.34, 0.020), Vector3(-0.016, 0.68, 0), Vector3(0, 0, 6), silver.lightened(0.08)],
			]
		"warden_cleaver":
			# Broad flat-backed tower-guard chopping blade with reinforced dark steel spine.
			return [
				["box", Vector3(0.076, 0.21, 0.076), Vector3(0, 0, 0), Vector3.ZERO, LEATHER],
				["box", Vector3(0.098, 0.068, 0.086), Vector3(0, -0.12, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.32, 0.070, 0.086), Vector3(0, 0.125, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.032, 0.032, 0.094), Vector3(-0.10, 0.125, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.032, 0.032, 0.094), Vector3(0.10, 0.125, 0), Vector3.ZERO, GOLD],
				# Heavy dark-steel flat spine (+X) bonded to broad silver chopping edge (-X)
				["box", Vector3(0.046, 0.70, 0.038), Vector3(0.034, 0.50, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.084, 0.68, 0.024), Vector3(-0.020, 0.51, 0), Vector3.ZERO, silver],
				["box", Vector3(0.115, 0.14, 0.028), Vector3(-0.010, 0.78, 0), Vector3.ZERO, silver.lightened(0.05)],
			]
		# --- Estar's Staffs (shaft Y=-0.50..+1.00, crown/orb Y=0.98..1.15) ---
		"apprentice_staff":
			return [
				["cyl", 0.03, 0.03, 1.50, 6, Vector3(0, 0.25, 0), Vector3.ZERO, WOOD],
				["cyl", 0.034, 0.034, 0.14, 6, Vector3(0, 0.85, 0), Vector3.ZERO, Color(0.24, 0.18, 0.14)],
				["cyl", 0.08, 0.032, 0.14, 6, Vector3(0, 0.98, 0), Vector3.ZERO, copper],
				["ball", 0.10, 6, Vector3(0, 1.10, 0), Vector3.ZERO, Color(0.55, 0.92, 1.0)],
			]
		"copper_coil_staff":
			# Ash field staff wound with copper wire coils and a faceted turquoise focus crystal.
			return [
				["cyl", 0.032, 0.032, 1.50, 6, Vector3(0, 0.25, 0), Vector3.ZERO, WOOD.darkened(0.12)],
				["cyl", 0.046, 0.046, 0.032, 8, Vector3(0, 0.46, 0), Vector3(10, 0, 14), copper],
				["cyl", 0.046, 0.046, 0.032, 8, Vector3(0, 0.58, 0), Vector3(10, 0, 14), copper],
				["cyl", 0.046, 0.046, 0.032, 8, Vector3(0, 0.70, 0), Vector3(10, 0, 14), copper],
				["cyl", 0.046, 0.046, 0.032, 8, Vector3(0, 0.82, 0), Vector3(10, 0, 14), copper],
				["cyl", 0.075, 0.038, 0.14, 6, Vector3(0, 0.96, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.025, 0.16, 0.025), Vector3(-0.075, 1.06, 0), Vector3(0, 0, 14), copper],
				["box", Vector3(0.025, 0.16, 0.025), Vector3(0.075, 1.06, 0), Vector3(0, 0, -14), copper],
				["oval", Vector3(0.085, 0.11, 0.085), 6, Vector3(0, 1.09, 0), Vector3(0, 45, 0), Color(0.32, 0.94, 0.88)],
			]
		"conductor_rod":
			# Salvaged brass-and-steel relay mast rod with dual tuning-fork prongs and amber core.
			return [
				["cyl", 0.028, 0.028, 1.48, 6, Vector3(0, 0.24, 0), Vector3.ZERO, DARK_STEEL],
				["cyl", 0.040, 0.040, 0.30, 6, Vector3(0, 0.02, 0), Vector3.ZERO, LEATHER],
				["cyl", 0.044, 0.044, 0.055, 6, Vector3(0, 0.55, 0), Vector3.ZERO, GOLD],
				["cyl", 0.044, 0.044, 0.055, 6, Vector3(0, 0.82, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.24, 0.052, 0.052), Vector3(0, 0.96, 0), Vector3.ZERO, DARK_STEEL],
				["box", Vector3(0.032, 0.21, 0.032), Vector3(-0.10, 1.06, 0), Vector3.ZERO, GOLD],
				["box", Vector3(0.032, 0.21, 0.032), Vector3(0.10, 1.06, 0), Vector3.ZERO, GOLD],
				["ball", 0.074, 6, Vector3(0, 1.07, 0), Vector3.ZERO, Color(1.0, 0.82, 0.32)],
			]
		"resonance_scepter":
			# Dark Architect alloy scepter with pale-steel halo ring cradling a floating crystal core.
			return [
				["cyl", 0.030, 0.030, 1.44, 6, Vector3(0, 0.22, 0), Vector3.ZERO, Color(0.28, 0.26, 0.32)],
				["cyl", 0.042, 0.036, 0.08, 6, Vector3(0, -0.46, 0), Vector3.ZERO, alloy],
				["cyl", 0.040, 0.040, 0.24, 6, Vector3(0, 0.02, 0), Vector3.ZERO, Color(0.22, 0.26, 0.38)],
				["cyl", 0.082, 0.032, 0.14, 6, Vector3(0, 0.92, 0), Vector3.ZERO, alloy],
				# Four-segment pale-steel Architect halo ring around the floating core
				["box", Vector3(0.25, 0.024, 0.024), Vector3(0, 1.18, 0), Vector3.ZERO, alloy],
				["box", Vector3(0.25, 0.024, 0.024), Vector3(0, 0.98, 0), Vector3.ZERO, alloy],
				["box", Vector3(0.024, 0.20, 0.024), Vector3(-0.12, 1.08, 0), Vector3.ZERO, alloy],
				["box", Vector3(0.024, 0.20, 0.024), Vector3(0.12, 1.08, 0), Vector3.ZERO, alloy],
				# Diamond-tilted pale-blue Architect conduit crystal core
				["box", Vector3(0.105, 0.105, 0.105), Vector3(0, 1.08, 0), Vector3(45, 0, 45), Color(0.58, 0.94, 1.0)],
			]
	return []


## Swaps the 3D weapon geometry under `WeapR` to match `weapon_id` while
## keeping TrailBase / TrailTip markers and WeaponTrail references intact.
## Works both while drawn and while sheathed (hip scabbard / back sling).
static func apply_weapon(fig: Node, weapon_id: String) -> bool:
	if fig == null or weapon_id == "":
		return false
	var parts := weapon_parts(weapon_id)
	if parts.is_empty():
		return false
	var weap_r := fig.find_child("WeapR", true, false) as Node3D
	if weap_r == null:
		return false
	if String(weap_r.get_meta("weapon_id", "")) == weapon_id:
		return true
	# Preserve TrailBase / TrailTip markers and any non-mesh helper nodes so
	# active WeaponTrail references never break on live equipment swaps.
	var to_remove: Array[Node] = []
	for ch in weap_r.get_children():
		if ch.name in ["TrailBase", "TrailTip", "TrailBase2", "TrailTip2"]:
			continue
		if ch is WeaponTrail:
			continue
		to_remove.append(ch)
	for ch in to_remove:
		weap_r.remove_child(ch)
		ch.queue_free()
	_add_parts(weap_r, parts)
	weap_r.set_meta("weapon_id", weapon_id)
	return true


static func _add_parts(parent: Node3D, parts: Array, origin := Vector3.ZERO) -> void:
	for p in parts:
		if String(p[0]) == "joint":
			var joint := Node3D.new()
			joint.name = p[1]
			joint.position = p[2] - origin
			parent.add_child(joint)
			_add_parts(joint, p[3], p[2])
			continue
		if String(p[0]) == "mark":
			# A named point (a weapon's base and tip, for its trail).
			var mark := Node3D.new()
			mark.name = p[1]
			mark.position = p[2] - origin
			parent.add_child(mark)
			continue
		if String(p[0]) == "sub":
			var group := Node3D.new()
			group.position = p[1] - origin
			group.rotation_degrees = p[2]
			parent.add_child(group)
			_add_parts(group, p[3])
			continue
		if String(p[0]) == "subj":
			# A group that FigureAnim can turn too (a held weapon's wrist).
			var wrist := Node3D.new()
			wrist.name = p[1]
			wrist.position = p[2] - origin
			wrist.rotation_degrees = p[3]
			parent.add_child(wrist)
			_add_parts(wrist, p[4])
			continue
		var mi := MeshInstance3D.new()
		var n: int = p.size()
		mi.mesh = _shape(p, Transform3D.IDENTITY)
		mi.position = p[n - 3] - origin
		mi.rotation_degrees = p[n - 2]
		mi.material_override = material(p[n - 1])
		parent.add_child(mi)


## One part's mesh: ["box", size], ["cyl", top_r, bottom_r, height, sides],
## ["ball", radius, sides] or ["oval", radii, sides], baked with an offset (for the torso, whose node
## can't move off the Body's centre).
static func _shape(p: Array, offset: Transform3D) -> Mesh:
	if String(p[0]) == "wyr_helm":
		return WyrGear.helm_mesh() if String(p[1]) == "dome" else WyrGear.helm_band_mesh()
	var prim: PrimitiveMesh
	match String(p[0]):
		"box":
			var b := BoxMesh.new()
			b.size = p[1]
			prim = b
		"cyl":
			var cy := CylinderMesh.new()
			cy.top_radius = p[1]
			cy.bottom_radius = p[2]
			cy.height = p[3]
			cy.radial_segments = p[4]
			cy.rings = 1
			prim = cy
		"oval":
			var o := SphereMesh.new()
			o.radius = 1.0
			o.height = 2.0
			o.radial_segments = p[2]
			o.rings = maxi(int(p[2]) / 2, 3)
			if offset == Transform3D.IDENTITY:
				offset = Transform3D(Basis.from_scale(p[1]), Vector3.ZERO)
			prim = o
		"ball":
			var s := SphereMesh.new()
			s.radius = p[1]
			s.height = float(p[1]) * 2.0
			s.radial_segments = p[2]
			s.rings = maxi(int(p[2]) / 2, 3)
			prim = s
	if offset == Transform3D.IDENTITY:
		return prim
	var st := SurfaceTool.new()
	st.create_from(prim, 0)
	var arrays := st.commit_to_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] = offset * verts[i]
	arrays[Mesh.ARRAY_VERTEX] = verts
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
