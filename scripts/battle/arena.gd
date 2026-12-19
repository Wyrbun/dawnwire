@tool
class_name Arena
extends Node3D
## A battlefield: its floor shape, edges, obstacles and starting spots.
##
## Each arena is its own scene in scenes/arenas/. Open one to move the rocks
## (ArenaObstacle children) and the PartySpawn / EnemySpawn markers around.
## The floor redraws as you change the shape and size in the Inspector.

enum Shape { RECTANGLE, CIRCLE }

@export var shape: Shape = Shape.RECTANGLE:
	set(value):
		shape = value
		_rebuild_floor()
## Rectangle: width (X) and depth (Z) in meters. Circle: X is the diameter.
@export var size: Vector2 = Vector2(16, 14):
	set(value):
		size = value
		_rebuild_floor()
@export var floor_color: Color = Color(0.32, 0.36, 0.33):
	set(value):
		floor_color = value
		_rebuild_floor()
## Rectangle: which edges are a lethal drop (marked by a glowing death wall
## lined with skulls). Fighters pushed over one fall out of the fight;
## walking into one asks for a Parry-like save. The other edges are walls.
@export_flags("North (-Z)", "East (+X)", "South (+Z)", "West (-X)") var lethal_sides: int = 0:
	set(value):
		lethal_sides = value
		_rebuild_floor()
## Circle: the whole rim is a lethal drop.
@export var lethal_rim := false:
	set(value):
		lethal_rim = value
		_rebuild_floor()
## Where the fight is: the floor's texture, what stands round it, the sky
## and light (see ArenaScenery.SETTINGS: plaza, forest, pass, cave, ruins,
## colosseum, cliff, canyon, yard). "none": a plain floor over the void.
@export_enum("none", "plaza", "forest", "pass", "cave", "ruins", "colosseum", "cliff", "canyon", "yard") var setting: String = "none":
	set(value):
		setting = value
		_rebuild_floor()

var scenery: ArenaScenery = null

## Rocks only block sight where they're this solid (1 = their full size).
## A bit under 1 means an attack that just grazes a rock still gets through.
const SIGHT_SHRINK := 0.85
## How far ahead walkers look for obstacles to go around.
const LOOK_AHEAD := 1.2
const EDGE_WIDTH := 0.25
const DEATH_RED := Color(1.0, 0.18, 0.15)
## lethal_sides bits, in the order of the rectangle's sides.
const SIDE_NORTH := 1
const SIDE_EAST := 2
const SIDE_SOUTH := 4
const SIDE_WEST := 8

var _floor: MeshInstance3D = null
## Death-wall skulls drift slowly along their edges: [{node, from, dir, length, offset}].
var _edge_skulls: Array[Dictionary] = []
## Non-lethal escape-zone spans along lethal rectangular edges: [{side, min, max}].
var safe_spans: Array[Dictionary] = []
## Persists hidden state for the procedural floor mesh across _rebuild_floor()
## (used by field fights so the room's own floor shows without z-fighting).
var hide_floor := false:
	set(value):
		hide_floor = value
		if _floor != null and is_instance_valid(_floor):
			_floor.visible = not hide_floor


func _in_safe_span(side: int, coord: float) -> bool:
	for sp in safe_spans:
		if int(sp.get("side", 0)) == side:
			if coord >= float(sp.get("min", 0.0)) and coord <= float(sp.get("max", 0.0)):
				return true
	return false
## The drop edges' stone lips (the scenery recolours them).
var _lip_materials: Array[StandardMaterial3D] = []


## Recolours the stone lips along the drops (see ArenaScenery).
func tint_edges(color: Color) -> void:
	for m in _lip_materials:
		m.albedo_color = color
const SKULL_DRIFT_SPEED := 0.35  # meters per second


func _ready() -> void:
	_rebuild_floor()


func obstacles() -> Array[ArenaObstacle]:
	var list: Array[ArenaObstacle] = []
	for child in get_children():
		if child is ArenaObstacle and not child.broken:
			list.append(child)
	return list


## Rectangle sides that have crumbled away: bit -> meters lost (the Cliff).
var _insets := {}


## A lethal side breaks away: the drop moves `meters` further in.
func crumble(side: int, meters: float) -> void:
	_insets[side] = float(_insets.get(side, 0.0)) + meters
	_rebuild_floor()


## [min x, max x, min z, max z] of the standing floor (rectangle).
func _bounds() -> Array:
	var hx := size.x / 2.0
	var hz := size.y / 2.0
	return [-hx + float(_insets.get(SIDE_WEST, 0.0)), hx - float(_insets.get(SIDE_EAST, 0.0)),
			-hz + float(_insets.get(SIDE_NORTH, 0.0)), hz - float(_insets.get(SIDE_SOUTH, 0.0))]


## Where a group starts and which way it faces. Fighters stand side by
## side around the marker, facing the other group's marker.
func spawn_points(enemy_side: bool, count: int) -> Array[Transform3D]:
	var own := _marker_position("EnemySpawn" if enemy_side else "PartySpawn", enemy_side)
	var other := _marker_position("PartySpawn" if enemy_side else "EnemySpawn", not enemy_side)
	var facing := (other - own)
	facing.y = 0.0
	facing = facing.normalized()
	var side := facing.cross(Vector3.UP)
	var spacing := 2.2
	var result: Array[Transform3D] = []
	for i in count:
		var offset := (i - (count - 1) / 2.0) * spacing
		var pos := own + side * offset
		var facing_basis := Basis.looking_at(facing, Vector3.UP)  # -Z points along facing
		result.append(Transform3D(facing_basis, pos))
	return result


## Pushes a fighter back inside the edges and out of every obstacle.
## lethal_open: lethal edges and holes don't hold it back (forced moves and
## the steered fighter's walking; the battle then checks lethal_at).
func keep_inside(fighter: Node3D, body_radius: float, lethal_open: bool = false) -> void:
	var p := fighter.global_position
	for obstacle in obstacles():
		if lethal_open and obstacle.is_lethal():
			continue
		var offset := p - obstacle.global_position
		offset.y = 0.0
		var min_distance := obstacle.radius + body_radius
		if offset.length() < min_distance:
			var out := offset.normalized() if offset.length() > 0.001 else Vector3.RIGHT
			p = obstacle.global_position + out * min_distance
			p.y = fighter.global_position.y
	if shape == Shape.CIRCLE:
		var flat := Vector3(p.x, 0.0, p.z)
		var limit := size.x / 2.0 - body_radius
		if flat.length() > limit and not (lethal_open and lethal_rim):
			flat = flat.normalized() * limit
			p.x = flat.x
			p.z = flat.z
	else:
		var b := _bounds()
		var open := lethal_sides if lethal_open else 0
		var open_w := (open & SIDE_WEST) != 0 and not _in_safe_span(SIDE_WEST, p.z)
		var open_e := (open & SIDE_EAST) != 0 and not _in_safe_span(SIDE_EAST, p.z)
		var open_n := (open & SIDE_NORTH) != 0 and not _in_safe_span(SIDE_NORTH, p.x)
		var open_s := (open & SIDE_SOUTH) != 0 and not _in_safe_span(SIDE_SOUTH, p.x)
		p.x = clampf(p.x, -INF if open_w else b[0] + body_radius, INF if open_e else b[1] - body_radius)
		p.z = clampf(p.z, -INF if open_n else b[2] + body_radius, INF if open_s else b[3] - body_radius)
	fighter.global_position = p


## True if a point is over a lethal drop: in a hole, or past a lethal edge.
func lethal_at(point: Vector3) -> bool:
	var p := point - global_position
	for obstacle in obstacles():
		if obstacle.is_lethal() and Vector2(point.x - obstacle.global_position.x, point.z - obstacle.global_position.z).length() < obstacle.radius:
			return true
	if shape == Shape.CIRCLE:
		return lethal_rim and Vector2(p.x, p.z).length() > size.x / 2.0
	var b := _bounds()
	return ((lethal_sides & SIDE_EAST) != 0 and p.x > b[1] and not _in_safe_span(SIDE_EAST, p.z)) \
			or ((lethal_sides & SIDE_WEST) != 0 and p.x < b[0] and not _in_safe_span(SIDE_WEST, p.z)) \
			or ((lethal_sides & SIDE_SOUTH) != 0 and p.z > b[3] and not _in_safe_span(SIDE_SOUTH, p.x)) \
			or ((lethal_sides & SIDE_NORTH) != 0 and p.z < b[2] and not _in_safe_span(SIDE_NORTH, p.x))


## Which way is back to safety from a point at (or over) a lethal drop.
func inward(point: Vector3) -> Vector3:
	for obstacle in obstacles():
		if obstacle.is_lethal():
			var off := Vector3(point.x - obstacle.global_position.x, 0.0, point.z - obstacle.global_position.z)
			if off.length() < obstacle.radius + 1.0:
				return off.normalized() if off.length() > 0.01 else Vector3.BACK
	var p := point - global_position
	p.y = 0.0
	if shape == Shape.CIRCLE:
		return -p.normalized() if p.length() > 0.01 else Vector3.BACK
	# The nearest side.
	var b := _bounds()
	var gaps := {Vector3.LEFT: b[1] - p.x, Vector3.RIGHT: p.x - b[0], Vector3.FORWARD: b[3] - p.z, Vector3.BACK: p.z - b[2]}
	var best := Vector3.BACK
	var best_gap := INF
	for dir in gaps:
		if gaps[dir] < best_gap:
			best_gap = gaps[dir]
			best = dir
	return best


## True if the arena has any lethal edge or hole.
func has_drops() -> bool:
	if lethal_sides != 0 or lethal_rim:
		return true
	for obstacle in obstacles():
		if obstacle.is_lethal():
			return true
	return false


## Bends a walking direction around obstacles in the way, so fighters slide
## around rocks and the pit instead of getting stuck on them.
func steer(from: Vector3, direction: Vector3, body_radius: float) -> Vector3:
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return direction
	direction = direction.normalized()
	for obstacle in obstacles():
		var to_center := obstacle.global_position - from
		to_center.y = 0.0
		var clearance := obstacle.radius + body_radius + 0.1
		var ahead := to_center.dot(direction)
		if ahead <= 0.0 or ahead > clearance + LOOK_AHEAD:
			continue
		var sideways := (to_center - direction * ahead).length()
		if sideways >= clearance:
			continue
		# Heading into it: walk along its edge, on the side we're already leaning to.
		var tangent := Vector3.UP.cross(to_center).normalized()
		if tangent.dot(direction) < 0.0:
			tangent = -tangent
		return tangent
	return direction


## False if a rock stands between two points (pits don't block sight).
func has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for obstacle in obstacles():
		if not obstacle.blocks_sight():
			continue
		var c := Vector2(obstacle.global_position.x, obstacle.global_position.z)
		var ab := b - a
		var t := 0.0 if ab.length_squared() < 0.0001 else clampf((c - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if (a + ab * t).distance_to(c) < obstacle.radius * SIGHT_SHRINK:
			return false
	return true


## A rough size, used to place the camera.
## True if a fighter of this size can stand here: inside the arena's edge
## and not inside a rock. (For AI path checks; keep_inside does the pushing.)
func walkable(point: Vector3, body_radius: float) -> bool:
	for obstacle in obstacles():
		var off := point - obstacle.global_position
		off.y = 0.0
		if off.length() < obstacle.radius + body_radius:
			return false
	if shape == Shape.CIRCLE:
		return Vector2(point.x, point.z).length() <= size.x / 2.0 - body_radius
	var b := _bounds()
	return point.x >= b[0] + body_radius and point.x <= b[1] - body_radius \
			and point.z >= b[2] + body_radius and point.z <= b[3] - body_radius


func extent() -> float:
	return maxf(size.x, size.y) / 2.0


func _marker_position(marker_name: String, enemy_side: bool) -> Vector3:
	var marker := get_node_or_null(marker_name) as Node3D
	if marker:
		return marker.global_position
	# No marker: start on opposite sides of the arena.
	var depth := (size.y if shape == Shape.RECTANGLE else size.x) / 2.0
	return Vector3(0, 0, -depth * 0.5 if enemy_side else depth * 0.5)


func _rebuild_floor() -> void:
	if not is_inside_tree():
		return
	if _floor:
		_floor.queue_free()
	_floor = MeshInstance3D.new()
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = floor_color
	var edge_material := StandardMaterial3D.new()
	edge_material.albedo_color = floor_color.darkened(0.55)
	floor_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	edge_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var ground := PackedVector3Array()
	var edge := PackedVector3Array()
	if shape == Shape.CIRCLE:
		var r := size.x / 2.0
		var segments := 72
		for i in segments:
			var a0 := TAU * i / segments
			var a1 := TAU * (i + 1) / segments
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			ground.append_array([Vector3.ZERO, d0 * r, d1 * r])
			var lift := Vector3(0, 0.055, 0)
			if not lethal_rim:
				edge.append_array([d0 * (r - EDGE_WIDTH) + lift, d0 * r + lift, d1 * r + lift,
						d0 * (r - EDGE_WIDTH) + lift, d1 * r + lift, d1 * (r - EDGE_WIDTH) + lift])
	else:
		var b := _bounds()
		var x0: float = b[0]
		var x1: float = b[1]
		var z0: float = b[2]
		var z1: float = b[3]
		ground.append_array([Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(x1, 0, z1),
				Vector3(x0, 0, z0), Vector3(x1, 0, z1), Vector3(x0, 0, z1)])
		var outer := [Vector3(x0, 0.055, z0), Vector3(x1, 0.055, z0), Vector3(x1, 0.055, z1), Vector3(x0, 0.055, z1)]
		var w := EDGE_WIDTH
		var inner := [Vector3(x0 + w, 0.055, z0 + w), Vector3(x1 - w, 0.055, z0 + w),
				Vector3(x1 - w, 0.055, z1 - w), Vector3(x0 + w, 0.055, z1 - w)]
		for i in 4:
			if lethal_sides & (1 << i):
				continue  # a drop: drawn as a death wall instead (below)
			var j := (i + 1) % 4
			edge.append_array([outer[i], outer[j], inner[j], outer[i], inner[j], inner[i]])

	var mesh := ArrayMesh.new()
	for part in [[ground, floor_material], [edge, edge_material]]:
		var verts: PackedVector3Array = part[0]
		if verts.is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		normals.fill(Vector3.UP)
		arrays[Mesh.ARRAY_NORMAL] = normals
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[1])
	_floor.mesh = mesh
	_floor.visible = not hide_floor
	add_child(_floor)
	_add_death_walls()
	if scenery:
		scenery.queue_free()
		scenery = null
	if setting != "none" and setting != "":
		scenery = ArenaScenery.build(self, setting)


## The floor's mesh (the scenery textures it).
func get_floor_mesh() -> MeshInstance3D:
	return _floor


## Lethal edges: a broken stone lip along the drop and, just inside it, a
## thin line glowing deep red (as if from far below), so it reads at a
## glance as "don't go past here" without looking painted on.
func _add_death_walls() -> void:
	var paths: Array = []  # each: [from, to] along a lethal edge
	if shape == Shape.CIRCLE:
		if lethal_rim:
			var r := size.x / 2.0
			for i in 72:
				var a0 := TAU * i / 72.0
				var a1 := TAU * (i + 1) / 72.0
				paths.append([Vector3(cos(a0), 0, sin(a0)) * r, Vector3(cos(a1), 0, sin(a1)) * r])
	else:
		var b := _bounds()
		var corners := [Vector3(b[0], 0, b[2]), Vector3(b[1], 0, b[2]), Vector3(b[1], 0, b[3]), Vector3(b[0], 0, b[3])]
		for i in 4:
			if lethal_sides & (1 << i):
				paths.append([corners[i], corners[(i + 1) % 4]])
	if paths.is_empty():
		return
	var strip := PackedVector3Array()
	_edge_skulls.clear()
	_lip_materials.clear()
	for path in paths:
		var a: Vector3 = path[0]
		var b: Vector3 = path[1]
		var along := (b - a)
		var length := along.length()
		var inward_dir := Vector3.UP.cross(along.normalized())  # sides run clockwise seen from above: left is inside
		if inward_dir.dot(-((a + b) / 2.0)) < 0.0:
			inward_dir = -inward_dir
		var w := 0.18
		var lift := Vector3(0, 0.068, 0)
		var a_in := a + inward_dir * 0.15
		var b_in := b + inward_dir * 0.15
		strip.append_array([a_in + lift, b_in + lift, b_in + inward_dir * w + lift,
				a_in + lift, b_in + inward_dir * w + lift, a_in + inward_dir * w + lift])
		# the lip: stones along the very edge, some missing
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector2i(roundi(a.x * 10.0), roundi(a.z * 10.0)))
		var lip_mat := StandardMaterial3D.new()
		lip_mat.vertex_color_use_as_albedo = true
		lip_mat.albedo_color = floor_color.darkened(0.15)
		_lip_materials.append(lip_mat)
		var stones := maxi(int(length / 0.45), 1)
		for k in stones:
			if rng.randf() < 0.25:
				continue
			var r := rng.randf_range(0.1, 0.24)
			var stone := MeshInstance3D.new()
			stone.mesh = ArenaObstacle.boulder_mesh(r, r * rng.randf_range(0.7, 1.2), rng)
			stone.material_override = lip_mat
			stone.position = a + along.normalized() * ((k + rng.randf()) * length / stones) + inward_dir * rng.randf_range(0.0, 0.25)
			stone.rotation.y = rng.randf() * TAU
			_floor.add_child(stone)
	var wall := MeshInstance3D.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = strip
	var wall_mesh := ArrayMesh.new()
	wall_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = DEATH_RED.darkened(0.35)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall_mesh.surface_set_material(0, glow)
	wall.mesh = wall_mesh
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floor.add_child(wall)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _edge_skulls.is_empty():
		return
	for entry in _edge_skulls:
		var skull: Node3D = entry["node"]
		if not is_instance_valid(skull):
			continue
		entry["offset"] = fmod(float(entry["offset"]) + SKULL_DRIFT_SPEED * delta, float(entry["length"]))
		skull.position = (entry["from"] as Vector3) + (entry["dir"] as Vector3) * float(entry["offset"]) + Vector3(0, 0.080, 0)
