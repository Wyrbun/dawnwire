class_name FieldRoom
extends Node3D
## One room (loading area) of the field. Build it in the editor:
##
## - Floors, walls, steps: CSG shapes (CSGBox3D...) with Use Collision on.
##   Give each a StandardMaterial3D in a muted colour: at start-up it's
##   swapped for the PS1 material of the same colour (the wobble).
##   Shapes in the "no_ps1" group keep their own material.
## - Stairs: draw the steps without collision and lay a ramp with
##   collision over them (CSG, invisible: in the "ramp" group, hidden at
##   start-up), so the party walks up smoothly.
## - Walls: put them in the "wall" group. A wall on the camera's side of
##   the room is hidden while it is (cutaway, so it never covers the
##   party); it still blocks the way. Which side a wall is on: from the
##   room's centre (the root's origin) to the wall's centre, or its "out"
##   metadata (a Vector3 pointing away from the floor) if it has one.
## - Entries: Marker3D nodes under an "Entries" node, where the party
##   arrives (the leader on it, facing the marker's -Z, followers lined up
##   behind it: leave about 3 m of floor behind each entry).
## - Doors: FieldDoor nodes (see field_door.gd).
## - Enemies: FieldEnemy nodes under an "Enemies" node (see field_enemy.gd).
## - Fights: battle_area is the floor they use. Pillars, crates and the like
##   in the "obstacle" group are round obstacles in the fight. Doors are
##   the ways to escape.
## - The camera's set angle for the room: camera_yaw / pitch / distance.
##   Entering the room (or the reset key) puts the camera back to it.

## Shown when you enter (later: the menu's location line).
@export var room_name := ""
## The room's own name, under the area's in the field menu ("Terminal Room").
@export var sub_name := ""
## A dungeon room (the mine, the Ruins): Wyr has their sword out and can
## swing it. Outside dungeons (the camp) it stays sheathed, for talking to
## people.
@export var dungeon := true
## The camera's angle on entering: yaw in degrees (0 looks toward -Z),
## pitch down from level, distance in metres.
@export var camera_yaw := 0.0
@export_range(15.0, 75.0) var camera_pitch := 40.0
@export_range(4.0, 18.0) var camera_distance := 10.0
## The room's music (a track in res://audio/music, no extension; "" for
## none) and its ground (footsteps: "grass", "dirt", "stone", "wood",
## "metal").
@export var music := ""
@export var ground := "stone"
## Background (beyond the walls) and the light.
@export var background := Color(0.07, 0.07, 0.09)
@export var ambient := Color(0.6, 0.6, 0.66)
@export var ambient_energy := 0.55
## How strong the overhead light is (lower: a dark room, lit by its lamps).
@export var sun_energy := 0.8
## The part of the floor a fight here uses (x, z, width, depth): flat
## ground only (fights don't climb yet). Fighters outside it at the start
## are moved in.
@export var battle_area := Rect2(-6, -6, 12, 12)
## Open-area dynamic circular battle arena radius for a solo fighter.
## 0 keeps the fixed battle_area rectangle (indoor rooms).
@export var open_battle_radius := 0.0
const OPEN_RADIUS_PER_ALLY := 1.5
const OPEN_RAYS := 16
const OPEN_SHIFT_PASSES := 6


func _ready() -> void:
	var enemies_node := get_node_or_null("Enemies")
	var decor_node := get_node_or_null("Decor")
	var fitted_stone := decor_node is Mine2Decor or decor_node is CastleDecor
	for node in find_children("*", "GeometryInstance3D", true, false):
		if enemies_node and enemies_node.is_ancestor_of(node):
			continue  # the enemies' figures have their own materials
		if node.is_in_group("ramp"):
			(node as GeometryInstance3D).visible = false
			continue
		if node.is_in_group("no_ps1"):
			continue
		var mat: Material = null
		if node is CSGShape3D:
			mat = node.get("material")
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh and (node as MeshInstance3D).mesh.get_surface_count() > 0:
			mat = (node as MeshInstance3D).get_surface_override_material(0)
		if mat is StandardMaterial3D:
			var col := (mat as StandardMaterial3D).albedo_color
			var is_wall := node.is_in_group("wall")
			var surf := WorldTex.surface_for_room(ground, room_name, sub_name, is_wall, col, fitted_stone)
			var floor_y := 0.0
			if is_wall and node is CSGBox3D:
				var cb := node as CSGBox3D
				floor_y = cb.global_position.y - cb.size.y * 0.5
			var ps1 := WorldTex.material(col, surf, is_wall, floor_y)
			if node is CSGShape3D:
				node.set("material", ps1)
			else:
				(node as MeshInstance3D).set_surface_override_material(0, ps1)


## Cutaway: a wall is hidden when its outward side faces the camera more
## than this (1: straight at it; lower hides walls at a slant too: winding
## caves).
const CUTAWAY_FACING := 0.3
@export_range(-0.5, 1.0) var cutaway_facing := CUTAWAY_FACING


## Hides the walls on the camera's side (see "Walls" above).
const CUT_GIVE := 0.14


## (Thiago, 5 Dec: walls far from the party popped in and out as the camera
## turned.) A wall on the camera's side only goes when it's in the way: it
## stands between the camera and the party (`focus`), or close to them
## (NEAR metres). And it fades rather than pops (FADE_SPEED a second).
const NEAR := 4.5
## How far round the party the floor is kept in view (metres).
const AROUND := 3.0
const FADE_SPEED := 4.0


func cut_away(camera_position: Vector3, focus := Vector3.INF, delta := -1.0) -> void:
	if delta < 0.0:
		delta = get_process_delta_time() if is_inside_tree() else 0.016
	for node in get_tree().get_nodes_in_group("wall"):
		if not is_ancestor_of(node):
			continue
		var wall := node as GeometryInstance3D
		# Which way is "out": the wall's own "out" (metadata: winding caves,
		# where the room's centre says little), else away from the centre.
		var out: Vector3 = wall.get_meta("out", wall.global_position - global_position)
		out.y = 0.0
		var to_camera := camera_position - wall.global_position
		to_camera.y = 0.0
		if out.length() < 0.01 or to_camera.length() < 0.01:
			continue
		# With some give either side of the line (Thiago, 23 Nov): a wall
		# that's hidden waits until it's clearly back in front to show.
		var facing := out.normalized().dot(to_camera.normalized())
		var shown := not wall.has_meta("cut")
		var faces := facing >= cutaway_facing + CUT_GIVE if shown else facing >= cutaway_facing - CUT_GIVE
		var cut := faces and (focus == Vector3.INF or _in_the_way(wall, out.normalized(), camera_position, focus, 0.0 if shown else 0.6))
		if cut:
			wall.set_meta("cut", true)
		else:
			wall.remove_meta("cut")
		# Fade toward it (supports both StandardMaterial3D and PS1 Bayer-dither ShaderMaterial).
		var want := 1.0 if cut else 0.0
		var cur := float(wall.get_meta("_cut_val", wall.transparency))
		var now := move_toward(cur, want, FADE_SPEED * delta)
		_apply_cut_fade(wall, now, true)

	# Overhead structures ("canopy"): elevated balconies, girders, and doorway lintels
	# dither away when the party walks underneath them or they block the camera's sightline.
	if focus != Vector3.INF:
		for cnode in get_tree().get_nodes_in_group("canopy"):
			if not is_ancestor_of(cnode) or not (cnode is Node3D):
				continue
			var canopy := cnode as Node3D
			var shown := not canopy.has_meta("cut")
			var cut := _canopy_in_the_way(canopy, camera_position, focus, 0.0 if shown else 0.65)
			if cut:
				canopy.set_meta("cut", true)
			else:
				canopy.remove_meta("cut")
			var want := 0.88 if cut else 0.0
			var cur := float(canopy.get_meta("_cut_val", 0.0))
			var now := move_toward(cur, want, FADE_SPEED * delta)
			canopy.set_meta("_cut_val", now)
			if canopy is GeometryInstance3D:
				_apply_cut_fade(canopy as GeometryInstance3D, now, false)
			else:
				for ch in canopy.find_children("*", "GeometryInstance3D", true, false):
					_apply_cut_fade(ch as GeometryInstance3D, now, false)


## Applies cutaway fade `amount` (0 = solid, 1 = gone) to a GeometryInstance3D,
## driving `fade` on PS1 ShaderMaterials (duplicated once per node) and
## `transparency` on standard materials.
func _apply_cut_fade(geom: GeometryInstance3D, amount: float, hide_at_full: bool) -> void:
	geom.set_meta("_cut_val", amount)
	var smat: ShaderMaterial = null
	if geom.has_meta("_cut_smat"):
		smat = geom.get_meta("_cut_smat") as ShaderMaterial
	elif not geom.has_meta("_cut_checked"):
		geom.set_meta("_cut_checked", true)
		var m: Material = geom.material_override
		if m == null and geom is MeshInstance3D:
			var mi := geom as MeshInstance3D
			if mi.mesh and mi.mesh.get_surface_count() > 0:
				m = mi.get_active_material(0)
		if m is ShaderMaterial:
			smat = (m as ShaderMaterial).duplicate() as ShaderMaterial
			geom.material_override = smat
			geom.set_meta("_cut_smat", smat)
	if smat != null:
		smat.set_shader_parameter("fade", 1.0 - amount)
	else:
		geom.transparency = amount
	if hide_at_full:
		geom.visible = amount < 0.99


## World-space AABB for a canopy node (single mesh or container of meshes).
func _canopy_aabb(node: Node3D) -> AABB:
	if node is VisualInstance3D:
		var vi := node as VisualInstance3D
		return vi.global_transform * vi.get_aabb()
	var box := AABB()
	var has := false
	for ch in node.find_children("*", "VisualInstance3D", true, false):
		var vi := ch as VisualInstance3D
		var wb := vi.global_transform * vi.get_aabb()
		box = wb if not has else box.merge(wb)
		has = true
	return box


## Whether an overhead structure ("canopy") sits above the party or between them
## and the camera. Stays solid whenever the party is standing on top of it.
func _canopy_in_the_way(canopy: Node3D, camera_position: Vector3, focus: Vector3, slack: float) -> bool:
	var box := _canopy_aabb(canopy)
	if box.size.length_squared() < 0.001:
		return false
	# Only fade when the party is genuinely below this structure (never while standing on it).
	var min_y := (float(canopy.get_meta("canopy_min_y")) + global_position.y) if canopy.has_meta("canopy_min_y") else box.position.y
	if focus.y >= min_y - 0.55:
		return false
	# 1. Party is directly underneath its horizontal footprint.
	var pad := 1.15 + slack
	if focus.x >= box.position.x - pad and focus.x <= box.end.x + pad 			and focus.z >= box.position.z - pad and focus.z <= box.end.z + pad:
		return true
	# 2. Sightline from the party (feet or head) to the camera passes through the structure.
	var grown := box.grow(0.35 + slack)
	if grown.intersects_segment(focus + Vector3(0.0, 0.35, 0.0), camera_position) != null:
		return true
	if grown.intersects_segment(focus + Vector3(0.0, 1.45, 0.0), camera_position) != null:
		return true
	return false


## Whether a wall hides the party: they're close to it, or the line from
## them up to the camera passes through it (`slack` metres more, to hold).
func _in_the_way(wall: GeometryInstance3D, out: Vector3, camera_position: Vector3, focus: Vector3, slack: float) -> bool:
	var size := Vector3(4.0, 3.0, 0.5)
	if wall is CSGBox3D:
		size = (wall as CSGBox3D).size
	elif wall is MeshInstance3D and (wall as MeshInstance3D).mesh is BoxMesh:
		size = ((wall as MeshInstance3D).mesh as BoxMesh).size
	# (Along its length: some walls run along their x, some along their z.)
	var along := wall.global_basis.x.normalized() if size.x >= size.z else wall.global_basis.z.normalized()
	var rel := focus - wall.global_position
	var half := maxf(size.x, size.z) / 2.0
	# Close to it (on its inside), along its length.
	var off := clampf(rel.dot(along), -half, half)
	var nearest := wall.global_position + along * off
	var flat := Vector2(focus.x - nearest.x, focus.z - nearest.z).length()
	if flat <= NEAR + slack and rel.dot(out) < 0.5:
		return true
	# The line to the camera from them (feet and head), and from the floor a
	# few metres either side of them and in front, through it.
	var to_cam := camera_position - focus
	to_cam.y = 0.0
	var fwd := to_cam.normalized() if to_cam.length() > 0.01 else Vector3.BACK
	var right := Vector3(-fwd.z, 0, fwd.x)
	var points := [focus + Vector3(0, 0.3, 0), focus + Vector3(0, 1.5, 0),
			focus + right * AROUND + Vector3(0, 0.3, 0), focus - right * AROUND + Vector3(0, 0.3, 0), focus + fwd * AROUND + Vector3(0, 0.3, 0)]
	for p in points:
		var from: Vector3 = p
		var d := camera_position - from
		var across := d.dot(out)
		if absf(across) < 0.001:
			continue
		var t := (wall.global_position - from).dot(out) / across
		if t <= 0.0 or t >= 1.0:
			continue
		var hit := from + d * t
		var top := wall.global_position.y + size.y / 2.0
		if absf((hit - wall.global_position).dot(along)) <= half + 0.8 + slack and hit.y <= top + 0.3 + slack:
			return true
	return false


## The entry marker with this name (or the first one, or null).
func entry(entry_name: String) -> Marker3D:
	var entries := get_node_or_null("Entries")
	if entries == null:
		return null
	var found := entries.get_node_or_null(entry_name) as Marker3D
	if found == null and entries.get_child_count() > 0:
		found = entries.get_child(0) as Marker3D
	return found


func enemies() -> Array[FieldEnemy]:
	var list: Array[FieldEnemy] = []
	for node in find_children("*", "CharacterBody3D", true, false):
		if node is FieldEnemy:
			list.append(node as FieldEnemy)
	return list


## Every enemy back where it started, unaware (escaping a fight, later).
func reset_enemies() -> void:
	for enemy in enemies():
		if not enemy.gone:
			enemy.reset()


## The fight's obstacles: [[position, radius], ...] (CSG boxes and
## cylinders in the "obstacle" group, and every other solid box standing in
## the fight's area: pillars, shelves, bars, gates).
## Radius of an open-area battle circle, scaled for party size.
func open_battle_radius_for(party_size: int) -> float:
	if open_battle_radius <= 0.0:
		return 0.0
	return open_battle_radius + float(maxi(party_size - 1, 0)) * OPEN_RADIUS_PER_ALLY


## Resolves a circular battle arena around `anchor` (room/world space),
## pushing the centre away from nearby walls/bounds into open space.
func resolve_open_arena(anchor: Vector3, radius: float, must_include: Array = []) -> Dictionary:
	var center := Vector3(anchor.x, anchor.y, anchor.z)
	var world := get_world_3d()
	if world == null or radius <= 0.0:
		return {"center": center, "radius": radius}
	var space := world.direct_space_state
	var probe_y := center.y + 0.85
	for _pass in OPEN_SHIFT_PASSES:
		var push := Vector3.ZERO
		var hits := 0
		for i in OPEN_RAYS:
			var ang := TAU * float(i) / float(OPEN_RAYS)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var from := Vector3(center.x, probe_y, center.z)
			var to := from + dir * (radius + 0.5)
			var q := PhysicsRayQueryParameters3D.create(from, to, 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				continue
			var d := from.distance_to(Vector3(hit["position"]))
			if d < radius:
				push -= dir * (radius - d)
				hits += 1
		if hits == 0:
			break
		var step := push / float(hits) * 0.9
		var max_step := radius * 0.6
		if step.length() > max_step:
			step = step.normalized() * max_step
		center.x += step.x
		center.z += step.z
		# Keep required combatants reasonably inside the shifted circle.
		for pt in must_include:
			var flat := Vector3(center.x - float(pt.x), 0.0, center.z - float(pt.z))
			var max_off := maxf(radius - 1.5, 2.0)
			if flat.length() > max_off:
				flat = flat.normalized() * max_off
				center.x = float(pt.x) + flat.x
				center.z = float(pt.z) + flat.z
	return {"center": center, "radius": radius}


func battle_obstacles(custom_area: Rect2 = Rect2(), circle_center := Vector3.ZERO, circle_radius := 0.0, floor_y := NAN) -> Array:
	var list: Array = []
	var has_floor_filter := not is_nan(floor_y)
	for node in get_tree().get_nodes_in_group("obstacle"):
		if not is_ancestor_of(node) or not node is Node3D:
			continue
		var n3 := node as Node3D
		var r := 0.6
		var half_h := 1.0
		if node is CSGBox3D:
			var box := (node as CSGBox3D).size
			r = maxf(box.x, box.z) * 0.62
			half_h = (n3.global_basis.y * box.y).length() * 0.5
		elif node is CSGCylinder3D:
			var cyl := node as CSGCylinder3D
			r = cyl.radius
			half_h = (n3.global_basis.y * cyl.height).length() * 0.5
		if has_floor_filter:
			var top_y := n3.global_position.y + half_h
			var bot_y := n3.global_position.y - half_h
			if top_y <= floor_y + 0.05 or bot_y >= floor_y + 2.2:
				continue
		list.append([Vector3(n3.global_position.x, floor_y if has_floor_filter else n3.global_position.y, n3.global_position.z), r])
	# (Thiago, 8 Dec: shelves and bars could be run through in fights; no
	# room had tagged anything.) Every solid box standing in the fight's
	# area counts too, walls and floors aside: a long one (a shelf, a run of
	# bars) becomes a row of small circles along it.
	var area := (custom_area if custom_area.has_area() else battle_area).grow(0.2)
	for node in find_children("*", "CSGBox3D", true, false):
		var box := node as CSGBox3D
		# (Hidden boxes count: rooms' Decor keeps its colliders invisible.)
		if not box.use_collision or box.is_in_group("obstacle") or box.get_parent() is CSGShape3D:
			continue
		var label := String(box.name)
		if label.begins_with("Wall") or label.begins_with("Floor") or label.begins_with("Ceiling") or label.begins_with("Ramp") \
				or label.begins_with("Step") or label.begins_with("Ledge"):
			continue
		var basis := box.global_basis
		var along_x := basis.x * box.size.x
		var along_z := basis.z * box.size.z
		along_x.y = 0.0
		along_z.y = 0.0
		var tall := (basis.y * box.size.y).length()
		if tall < 0.5 or minf(along_x.length(), along_z.length()) > 4.0:
			continue  # (a kerb, or something room-sized)
		if has_floor_filter:
			var box_top := box.global_position.y + tall * 0.5
			var box_bot := box.global_position.y - tall * 0.5
			if box_top <= floor_y + 0.05 or box_bot >= floor_y + 2.2:
				continue
		var long := along_x if along_x.length() >= along_z.length() else along_z
		var short := minf(along_x.length(), along_z.length())
		var r := maxf(short / 2.0 + 0.05, 0.15)
		var length := long.length()
		var count := maxi(1, int(ceil(maxf(length - 2.0 * r, 0.0) / (r * 1.4))) + 1)
		for k in count:
			var at := box.global_position
			if count > 1:
				at += long.normalized() * lerpf(-length / 2.0 + r, length / 2.0 - r, float(k) / float(count - 1))
			var here := to_local(at)
			if circle_radius > 0.0:
				var flat_d := Vector2(at.x - circle_center.x, at.z - circle_center.z).length()
				if flat_d <= circle_radius + 0.5 and absf(at.y - circle_center.y) < 2.2:
					list.append([Vector3(at.x, circle_center.y, at.z), r])
			elif area.has_point(Vector2(here.x, here.z)):
				var out_y := floor_y if has_floor_filter else global_position.y
				list.append([Vector3(at.x, out_y, at.z), r])
	return list


## Ways to escape a fight, one per door: {pos (the doorway's middle),
## inward (into the room, across the doorway), width (the doorway's, from
## the door's box: its X size), inside (where the party stands after
## escaping), facing, label}.
func exits() -> Array:
	var list: Array = []
	var middle := Vector3(battle_area.get_center().x, 0.0, battle_area.get_center().y) + global_position
	for door in doors():
		var at := door.global_position
		at.y = 0.0
		# Across the doorway: the door's Z axis, whichever way faces the room.
		var inward := door.global_basis.z
		inward.y = 0.0
		inward = inward.normalized() if inward.length() > 0.01 else Vector3.FORWARD
		if inward.dot(middle - at) < 0.0:
			inward = -inward
		var width := 2.4
		for child in door.get_children():
			if child is CollisionShape3D and (child as CollisionShape3D).shape is BoxShape3D:
				width = ((child as CollisionShape3D).shape as BoxShape3D).size.x * door.global_basis.x.length()
		list.append({"pos": at, "inward": inward, "width": width, "inside": at + inward * 2.2,
				"facing": atan2(-inward.x, -inward.z), "label": door.label})
	return list


func doors() -> Array[FieldDoor]:
	var list: Array[FieldDoor] = []
	for node in find_children("*", "Area3D", true, false):
		if node is FieldDoor:
			list.append(node as FieldDoor)
	return list
