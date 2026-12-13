class_name Face
extends Node
## A cutscene figure's face and idle life (NPCs and the party alike):
##
## - Expressions from the eyes, with small brows (and a mouth) that only
##   show when an expression needs them, so a neutral face looks as it
##   always did: neutral, happy, surprised, stern, sad, worried, stressed.
## - Blinking now and then.
## - Turning the head to look at someone or something (look_at_point).
## - When `idle`: glancing about and small fidgets now and then (shifting
##   weight, a hand to the gear, IdlePoses...), at random so a crowd isn't
##   in step.
##   Not while working, walking or playing another gesture.
##
## `subtle` (Wyr): every expression is faint, and the brows and mouth stay
## hidden, except when surprised or stressed.

const EXPRESSIONS := {
	# eyes [width, height, raise], brows [show, raise, tilt (+ = inner end
	# down)], mouth [show, width, height]
	"neutral": {"eyes": [1.0, 1.0, 0.0], "brows": [false, 0.0, 0.0], "mouth": [false, 0.0, 0.0]},
	"happy": {"eyes": [1.05, 0.45, 0.006], "brows": [false, 0.0, 0.0], "mouth": [true, 0.06, 0.014]},
	"surprised": {"eyes": [1.35, 1.5, 0.006], "brows": [true, 0.03, 0.0], "mouth": [true, 0.03, 0.035]},
	"stern": {"eyes": [1.0, 0.7, 0.0], "brows": [true, 0.0, 22.0], "mouth": [false, 0.0, 0.0]},
	"sad": {"eyes": [1.0, 0.75, -0.004], "brows": [true, 0.012, -18.0], "mouth": [false, 0.0, 0.0]},
	"worried": {"eyes": [1.08, 1.05, 0.0], "brows": [true, 0.016, -14.0], "mouth": [false, 0.0, 0.0]},
	"stressed": {"eyes": [1.15, 1.15, 0.0], "brows": [true, 0.02, -24.0], "mouth": [true, 0.05, 0.012]},
}
## What a subtle face (Wyr) shows fully.
const SUBTLE_FULL := ["surprised", "stressed"]
const SUBTLE_AMOUNT := 0.35

var fighter: Combatant
var subtle := false
var idle := true
## Never turns the head (someone lying down, out cold: Tamsin).
var still_head := false
## How far the head turns to look at something (degrees either way): less
## for someone who can't turn round (the wounded soldier, Thiago 5 Dec).
var max_turn := 65.0
## Eyes shut (and kept shut) until it's false again.
var eyes_closed := false
var expression := "neutral"
var head: Node3D
var eyes: Array[MeshInstance3D] = []
var brows: Array[MeshInstance3D] = []
var mouth: MeshInstance3D

# Per eye: [rest position, rest scale, which local axis is "up" (1 = y, 2 = z)].
var _eye_rest := []
# The face as shown now (eased towards the expression).
var _now := {"w": 1.0, "h": 1.0, "up": 0.0, "brow": 0.0, "brow_up": 0.0, "tilt": 0.0, "mw": 0.0, "mh": 0.0}
var _want := _now.duplicate()
var _blink := 0.0  # 0 open .. 1 shut
var _blink_in := 3.0
var _look := Vector2.ZERO  # head yaw, pitch (degrees) as shown
var _look_want := Vector2.ZERO
var _glance_in := 0.0
var _fidget_in := 0.0
var _rng := RandomNumberGenerator.new()


## Gives a figure a face (once it's built). Returns it.
static func attach(c: Combatant, is_subtle := false, is_idle := true) -> Face:
	var f := Face.new()
	f.name = "Face"
	f.fighter = c
	f.subtle = is_subtle
	f.idle = is_idle
	c.add_child(f)
	Actor._when_ready(c, f._find_parts)
	return f


## The figure's face, if it has one.
static func of(c: Node) -> Face:
	return c.get_node_or_null("Face") as Face if c else null


## Shows an expression (eased in over about a quarter of a second).
func show_expression(name_: String) -> void:
	var e: Dictionary = EXPRESSIONS.get(name_, EXPRESSIONS["neutral"])
	expression = name_ if EXPRESSIONS.has(name_) else "neutral"
	var k := 1.0
	var parts := true
	if subtle and not expression in SUBTLE_FULL:
		k = SUBTLE_AMOUNT
		parts = false
	var eye: Array = e["eyes"]
	var brow: Array = e["brows"]
	var m: Array = e["mouth"]
	_want["w"] = lerpf(1.0, eye[0], k)
	_want["h"] = lerpf(1.0, eye[1], k)
	_want["up"] = float(eye[2]) * k
	_want["brow"] = 1.0 if brow[0] and parts else 0.0
	_want["brow_up"] = float(brow[1])
	_want["tilt"] = float(brow[2])
	_want["mw"] = float(m[1]) if m[0] and parts else 0.0
	_want["mh"] = float(m[2]) if m[0] and parts else 0.0


## Turns the head towards a point in the world (as far as a neck turns).
func look_at_point(p: Vector3) -> void:
	if not is_instance_valid(fighter) or not fighter.is_inside_tree() or still_head:
		return
	var local := fighter.global_transform.affine_inverse() * p
	var eye_h := 1.5 * fighter.scale.y
	var yaw := rad_to_deg(atan2(-local.x, -local.z))
	var flat := Vector2(local.x, local.z).length()
	var pitch := rad_to_deg(atan2(local.y - eye_h, maxf(flat, 0.1)))
	_look_want = Vector2(clampf(yaw, -max_turn, max_turn), clampf(pitch, -25.0, 20.0))
	_glance_in = _rng.randf_range(4.0, 8.0)  # hold it a while before glancing about


## Looks straight ahead again.
func look_ahead() -> void:
	_look_want = Vector2.ZERO


func _ready() -> void:
	_rng.seed = hash(fighter.name) + get_instance_id()
	_blink_in = _rng.randf_range(1.0, 4.0)
	_glance_in = _rng.randf_range(2.0, 6.0)
	_fidget_in = _rng.randf_range(3.0, 9.0)


## Where the head sits at rest, in the figure's part coordinates (it's on
## the Chest now, not the Body).
var _head_at := Vector3.ZERO


func _find_parts() -> void:
	var body := fighter.get_node_or_null("Body") as Node3D
	head = body.find_child("Head", true, false) as Node3D if body else null
	if head == null:
		return
	_head_at = Figure.rest_offset(body, head)
	# The eyes: small parts either side of the face's middle, at eye height,
	# on its front (in the figure's own part coordinates).
	var front_z := 0.0
	var muzzle: MeshInstance3D = null
	var fur := Color(-1, 0, 0)
	for child in head.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var at := _head_at + mi.position
		var box := mi.mesh.get_aabb()
		if fur.r < 0.0:
			fur = _albedo(mi)  # the skull comes first: the fur
		if absf(at.x) >= 0.05 and absf(at.x) <= 0.1 and at.y >= 0.635 and at.y <= 0.71 and at.z <= -0.155 \
				and box.size[box.get_longest_axis_index()] < 0.13:
			eyes.append(mi)
			var up := 2 if absf(mi.rotation_degrees.x) > 45.0 else 1
			_eye_rest.append([mi.position, mi.scale, up])
		elif absf(at.x) < 0.1 and at.y >= 0.49 and at.y <= 0.62 and box.size.x >= 0.09:
			# The muzzle (the biggest part out front; not the nose).
			var z := at.z + box.position.z
			if z < -0.17 and (muzzle == null or box.size.x * box.size.y > muzzle.mesh.get_aabb().size.x * muzzle.mesh.get_aabb().size.y):
				front_z = z
				muzzle = mi
	if eyes.is_empty():
		return
	var brow_color := _brow_color(fur)
	# Brows just above the eyes, a mouth low on the muzzle: hidden until
	# an expression needs them.
	for eye in eyes:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.065, 0.016, 0.02)
		b.mesh = bm
		b.material_override = Figure.material(brow_color)
		b.position = eye.position + Vector3(0, 0.045, -0.006)
		b.visible = false
		head.add_child(b)
		brows.append(b)
	mouth = MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(1, 1, 0.02)
	mouth.mesh = mm
	mouth.material_override = Figure.material(Color(0.18, 0.12, 0.12))
	var mouth_y := 0.535
	if muzzle:
		mouth_y = _head_at.y + muzzle.position.y - muzzle.mesh.get_aabb().size.y * 0.22
	else:
		front_z = -0.175  # a flat face (an owl's): just under the eyes
	mouth.position = Vector3(0, mouth_y - _head_at.y, front_z - 0.006)
	mouth.visible = false
	head.add_child(mouth)


static func _albedo(mi: MeshInstance3D) -> Color:
	if mi.material_override is ShaderMaterial:
		return (mi.material_override as ShaderMaterial).get_shader_parameter("albedo")
	return Color(0.5, 0.5, 0.5)


## A brow colour that stands out from both the eyes and whatever is right
## behind the brows (a badger's black stripes): darker fur if that reads,
## otherwise lighter fur, otherwise a plain light or dark.
func _brow_color(fur: Color) -> Color:
	var against := [_albedo(eyes[0])]
	var spot := _head_at + eyes[0].position + Vector3(0, 0.045, 0)
	for child in head.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.mesh == null or eyes.has(mi):
			continue
		var box := mi.mesh.get_aabb()
		box.position += _head_at + mi.position
		if spot.x >= box.position.x and spot.x <= box.end.x and spot.y >= box.position.y and spot.y <= box.end.y \
				and box.position.z <= -0.12 and box.size[box.get_longest_axis_index()] < 0.3:
			against.append(_albedo(mi))  # a mark on the face (not the skull)
	var options := [fur.darkened(0.55), fur.lightened(0.45), Color(0.84, 0.8, 0.74), Color(0.2, 0.17, 0.15)]
	for c in options:
		var ok := true
		for a in against:
			if absf(Color(c).get_luminance() - Color(a).get_luminance()) < 0.22:
				ok = false
		if ok:
			return c
	return options[2]


func _process(delta: float) -> void:
	if not is_instance_valid(fighter) or eyes.is_empty():
		return
	if not is_instance_valid(eyes[0]) or not is_instance_valid(head):
		# Rebuilt (Npc.restyle): find the new face's parts.
		eyes.clear()
		brows.clear()
		mouth = null
		_eye_rest.clear()
		_find_parts()
		return
	var ease := 1.0 - exp(-delta * 12.0)
	for k in _want:
		_now[k] = lerpf(float(_now[k]), float(_want[k]), ease)
	_now["brow"] = _want["brow"]  # brows pop in and out (they're tiny)
	# Blinking.
	_blink_in -= delta
	if _blink_in <= 0.0:
		_blink = 1.0
		_blink_in = _rng.randf_range(2.5, 5.5)
	elif _blink > 0.0:
		_blink = maxf(_blink - delta / 0.14, 0.0)
	var shut := 1.0 if eyes_closed else (sin(_blink * PI) if _blink > 0.0 else 0.0)
	for i in eyes.size():
		var rest: Array = _eye_rest[i]
		var sc: Vector3 = rest[1]
		var h := float(_now["h"]) * (1.0 - shut * 0.88)
		sc.x *= float(_now["w"])
		if int(rest[2]) == 2:
			sc.z *= h
		else:
			sc.y *= h
		eyes[i].scale = sc
		eyes[i].position = Vector3(rest[0]) + Vector3(0, float(_now["up"]), 0)
	for b in brows:
		var side := signf(b.position.x)
		b.visible = float(_now["brow"]) > 0.5
		b.position.y = Vector3(_eye_rest[brows.find(b)][0]).y + 0.045 + float(_now["brow_up"])
		b.rotation_degrees.z = side * float(_now["tilt"])
	mouth.visible = float(_now["mw"]) > 0.01
	if mouth.visible:
		mouth.scale = Vector3(float(_now["mw"]), maxf(float(_now["mh"]), 0.005), 1.0)
	# The head turn, eased, on top of whatever the body is doing.
	if idle:
		_idle_life(delta)
	_look = _look.lerp(_look_want, 1.0 - exp(-delta * 5.0))
	if fighter.anim:
		fighter.anim.extra["Head"] = Vector3(-_look.y, _look.x, 0)


## Glances about and fidgets now and then, when not busy.
func _idle_life(delta: float) -> void:
	var busy := fighter.has_meta("busy") or (fighter.anim and (fighter.anim.speed_override > 0.05 or not fighter.anim._seq.is_empty()))
	_glance_in -= delta
	if _glance_in <= 0.0 and IdlePoses.lying(fighter):
		_glance_in = _rng.randf_range(3.0, 7.0)  # (lying down: no glancing about)
	if _glance_in <= 0.0:
		_glance_in = _rng.randf_range(3.0, 7.0)
		if _look_want != Vector2.ZERO and _rng.randf() < 0.6:
			_look_want = Vector2.ZERO
		else:
			var lim := minf(45.0, max_turn * 0.75)
			_look_want = Vector2(_rng.randf_range(-lim, lim), _rng.randf_range(-8.0, 6.0))
	_fidget_in -= delta
	if _fidget_in <= 0.0:
		_fidget_in = _rng.randf_range(5.0, 11.0)
		# Sitting or kneeling: only the hand ones; holding a broken arm, none
		# (it'd let go of it).
		if not busy and fighter.anim and not fighter.has_meta("holding_arm"):
			var low := fighter.has_meta("seated") or fighter.has_meta("kneeling")
			IdlePoses.play_random(fighter, _rng, low)
