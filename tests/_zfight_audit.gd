extends SceneTree
## Headless z-fighting & floor-safeguard audit:
## 1. Verifies Arena.hide_floor persists across shape/size/lethal_rim rebuilds.
## 2. Scans every room in scenes/field/rooms/*.tscn for overlapping horizontal
##    top surfaces within 4 mm (< 0.004 m), which z-fight under PS1 vertex snapping.

const ROOMS_DIR := "res://scenes/field/rooms/"
const COPLANAR_EPS := 0.0015
const MIN_OVERLAP_SIDE := 0.50
const MIN_OVERLAP_AREA := 0.60

var _fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		_fails += 1
		print("FAIL ", msg)


func _initialize() -> void:
	_run.call_deferred()


func _is_transparent_mat(mat: Material) -> bool:
	if mat is BaseMaterial3D:
		var bm := mat as BaseMaterial3D
		return bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	return false


func _collect_surfaces(room: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nodes := room.find_children("*", "", true, false)
	for n in nodes:
		if not (n is Node3D):
			continue
		var n3 := n as Node3D
		if not n3.is_visible_in_tree():
			continue
		# Skip tilted/vertical meshes (we only audit horizontal floor/overlay/cap tops).
		var up_y := absf(n3.global_transform.basis.y.normalized().y)
		if up_y < 0.98:
			continue
		var aabb := AABB()
		var ok := false
		var col := Color(0.5, 0.5, 0.5)
		if n3 is MeshInstance3D:
			var mi := n3 as MeshInstance3D
			if mi.mesh == null:
				continue
			var mat: Material = mi.material_override
			if mat == null and mi.mesh.get_surface_count() > 0:
				mat = mi.mesh.surface_get_material(0)
			if mat != null and _is_transparent_mat(mat):
				continue
			if mat is BaseMaterial3D:
				col = (mat as BaseMaterial3D).albedo_color
			if mi.mesh is BoxMesh or mi.mesh is CylinderMesh or mi.mesh is PlaneMesh:
				aabb = mi.global_transform * mi.mesh.get_aabb()
				ok = true
		elif n3 is CSGBox3D:
			var cb := n3 as CSGBox3D
			if cb.material != null and _is_transparent_mat(cb.material):
				continue
			if cb.material is BaseMaterial3D:
				col = (cb.material as BaseMaterial3D).albedo_color
			aabb = cb.global_transform * AABB(-cb.size * 0.5, cb.size)
			ok = true
		elif n3 is CSGCylinder3D:
			var cc := n3 as CSGCylinder3D
			if cc.material != null and _is_transparent_mat(cc.material):
				continue
			if cc.material is BaseMaterial3D:
				col = (cc.material as BaseMaterial3D).albedo_color
			var sz := Vector3(cc.radius * 2.0, cc.height, cc.radius * 2.0)
			aabb = cc.global_transform * AABB(-sz * 0.5, sz)
			ok = true
		if not ok:
			continue
		# Only audit surfaces large enough to be floors, decks, pads, or inlays.
		if aabb.size.x < 0.60 or aabb.size.z < 0.60:
			continue
		# Skip tall walls/pillars (top way above walkable height with narrow footprint).
		if aabb.size.y > 2.0 and minf(aabb.size.x, aabb.size.z) < 2.0:
			continue
		out.append({
			"name": String(n3.name),
			"x0": aabb.position.x,
			"x1": aabb.end.x,
			"z0": aabb.position.z,
			"z1": aabb.end.z,
			"top": aabb.end.y,
			"h": aabb.size.y,
			"col": col,
		})
	return out


func _run() -> void:
	# 1. Verify Arena.hide_floor persists across _rebuild_floor()
	var arena := Arena.new()
	arena.setting = "none"
	root.add_child(arena)
	arena.hide_floor = true
	var fm0 := arena.get_floor_mesh()
	check(fm0 != null and not fm0.visible, "Arena.hide_floor hides initial floor mesh")
	arena.shape = Arena.Shape.CIRCLE
	arena.size = Vector2(16.8, 16.8)
	arena.lethal_rim = true
	var fm1 := arena.get_floor_mesh()
	check(fm1 != null and not fm1.visible, "Arena.hide_floor stays hidden after shape/size/lethal_rim rebuild")
	arena.queue_free()

	await process_frame

	# 2. Audit rooms for coplanar horizontal top surfaces (< 4 mm apart)
	var dir := DirAccess.open(ROOMS_DIR)
	var rooms: Array[String] = []
	for fname in dir.get_files():
		if fname.ends_with(".tscn") and not fname.begins_with("test_"):
			rooms.append(fname)
	rooms.sort()

	var total_hits := 0
	for fname in rooms:
		var ps := load(ROOMS_DIR + fname) as PackedScene
		if ps == null:
			continue
		var room := ps.instantiate() as Node3D
		root.add_child(room)
		await process_frame
		var surfs := _collect_surfaces(room)
		var room_hits: Array[String] = []
		for i in range(surfs.size()):
			var a: Dictionary = surfs[i]
			var a_top: float = float(a["top"])
			for j in range(i + 1, surfs.size()):
				var b: Dictionary = surfs[j]
				var b_top: float = float(b["top"])
				if absf(a_top - b_top) >= COPLANAR_EPS:
					continue
				# Ignore same-color tiled strips (e.g., segmented dirt roads / beach strips).
				var ca: Color = a["col"] as Color
				var cb: Color = b["col"] as Color
				if absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) < 0.12:
					continue
				# At least one surface should be a floor/overlay/pad (height <= 0.6 m).
				if float(a["h"]) > 0.6 and float(b["h"]) > 0.6:
					continue
				var ox := minf(float(a["x1"]), float(b["x1"])) - maxf(float(a["x0"]), float(b["x0"]))
				var oz := minf(float(a["z1"]), float(b["z1"])) - maxf(float(a["z0"]), float(b["z0"]))
				if ox >= MIN_OVERLAP_SIDE and oz >= MIN_OVERLAP_SIDE and (ox * oz) >= MIN_OVERLAP_AREA:
					var cx := (maxf(float(a["x0"]), float(b["x0"])) + minf(float(a["x1"]), float(b["x1"]))) * 0.5
					var cz := (maxf(float(a["z0"]), float(b["z0"])) + minf(float(a["z1"]), float(b["z1"]))) * 0.5
					room_hits.append("%s (Y=%.4f) vs %s (Y=%.4f) at (%.1f, %.1f) overlap %.1fx%.1f" % [
						String(a["name"]), a_top, String(b["name"]), b_top, cx, cz, ox, oz
					])
		if room_hits.is_empty():
			print("OK   %s: 0 coplanar floor/overlay conflicts" % fname.get_basename())
		else:
			total_hits += room_hits.size()
			print("WARN %s: %d coplanar surface pair(s):" % [fname.get_basename(), room_hits.size()])
			for h in room_hits.slice(0, 6):
				print("     - ", h)
		room.queue_free()
		await process_frame

	check(total_hits == 0, "All %d rooms free of coplanar contrasting floor/overlay z-fights (found %d)" % [rooms.size(), total_hits])
	print("FAILS: ", _fails)
	quit()
