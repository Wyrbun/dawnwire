class_name Props
extends RefCounted
## Low-poly building blocks for cutscene sets, in the PS1 material (the
## figures' wobble): boxes, cylinders, balls, and ready-made pieces (cars,
## rubble, grass, road slabs, ruined walls, lights). Colours are muted.

const RUST := Color(0.46, 0.27, 0.17)
const RUST_DARK := Color(0.3, 0.19, 0.13)
const CONCRETE := Color(0.5, 0.49, 0.46)
const CONCRETE_DARK := Color(0.34, 0.33, 0.31)
const ASPHALT := Color(0.24, 0.24, 0.25)
const GRASS := Color(0.3, 0.36, 0.25)
const GRASS_DARK := Color(0.23, 0.29, 0.2)
const DIRT := Color(0.34, 0.29, 0.23)
const STEEL := Color(0.42, 0.45, 0.5)
const STEEL_DARK := Color(0.2, 0.22, 0.26)
const WINDOW := Color(0.08, 0.09, 0.11)
const OLIVE := Color(0.36, 0.38, 0.27)
const CLOTH := Color(0.55, 0.42, 0.3)
const LAMP := Color(1.0, 0.78, 0.45)


static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _put(parent, mesh, pos, color, rot)


static func cyl(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color,
		rot := Vector3.ZERO, sides := 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return _put(parent, mesh, pos, color, rot)


static func ball(parent: Node3D, radius: float, pos: Vector3, color: Color, sides := 6) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = maxi(sides / 2, 3)
	return _put(parent, mesh, pos, color, Vector3.ZERO)


## Something that glows (unlit), e.g. a window at night or a lamp.
static func glow(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func light(parent: Node3D, pos: Vector3, color: Color, energy := 1.5, reach := 6.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	parent.add_child(l)
	return l


static func tbox(parent: Node3D, size: Vector3, pos: Vector3, color: Color, surface: String,
		rot := Vector3.ZERO, is_wall := false, local_space := false) -> MeshInstance3D:
	var mi := box(parent, size, pos, color, rot)
	var fy := pos.y - size.y * 0.5 if is_wall else 0.0
	mi.material_override = WorldTex.material(color, surface, is_wall, fy, local_space)
	return mi


static func tcyl(parent: Node3D, top: float, bottom: float, height: float, pos: Vector3, color: Color,
		surface: String, rot := Vector3.ZERO, sides := 8, local_space := false) -> MeshInstance3D:
	var mi := cyl(parent, top, bottom, height, pos, color, rot, sides)
	mi.material_override = WorldTex.material(color, surface, false, 0.0, local_space)
	return mi


## A faceted low-poly rock/dirt boulder (replaces blocky rock cubes).
static func rock(parent: Node3D, size: Vector3, pos: Vector3, color: Color,
		rot := Vector3.ZERO, surface := "rock", local_space := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = WorldTex.rock_mesh()
	mi.material_override = WorldTex.material(color, surface, false, pos.y, local_space)
	mi.scale = size
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## A low-poly iron minecart: steel chassis, bumpers, axles & flanged wheels,
## open-topped ribbed hopper tub, and heaped faceted coal when loaded.
static func minecart(parent: Node3D, pos: Vector3, yaw_deg: float, loaded := true,
		rng: RandomNumberGenerator = null) -> Node3D:
	var cart := node(parent, pos, yaw_deg)
	var coal_col := Color(0.10, 0.10, 0.11)
	# Underframe chassis, longitudinal rails, and front/rear bumpers with coupling loops.
	tbox(cart, Vector3(0.92, 0.10, 1.48), Vector3(0, 0.30, 0), STEEL_DARK, "metal", Vector3.ZERO, false, true)
	for bz: float in [-0.76, 0.76]:
		box(cart, Vector3(0.98, 0.12, 0.08), Vector3(0, 0.30, bz), RUST_DARK)
		box(cart, Vector3(0.16, 0.06, 0.14), Vector3(0, 0.28, bz + signf(bz) * 0.08), STEEL_DARK)
	# Open-topped hopper tub: bottom floor, 4 walls, rolled top rim, and side ribs.
	tbox(cart, Vector3(0.96, 0.08, 1.36), Vector3(0, 0.38, 0), Color(0.16, 0.14, 0.13), "metal", Vector3.ZERO, false, true)
	for sx: float in [-1.0, 1.0]:
		# Slightly flared side plates + top lip + 3 reinforcement ribs.
		tbox(cart, Vector3(0.08, 0.56, 1.38), Vector3(sx * 0.49, 0.66, 0), RUST, "rust", Vector3(0, 0, sx * -6.0), false, true)
		box(cart, Vector3(0.11, 0.07, 1.46), Vector3(sx * 0.53, 0.94, 0), RUST_DARK)
		for rz: float in [-0.46, 0.0, 0.46]:
			box(cart, Vector3(0.05, 0.56, 0.07), Vector3(sx * 0.53, 0.66, rz), RUST_DARK, Vector3(0, 0, sx * -6.0))
	for sz: float in [-1.0, 1.0]:
		tbox(cart, Vector3(1.02, 0.56, 0.08), Vector3(0, 0.66, sz * 0.68), RUST.darkened(0.06), "rust", Vector3(sz * 6.0, 0, 0), false, true)
		box(cart, Vector3(1.12, 0.07, 0.11), Vector3(0, 0.94, sz * 0.72), RUST_DARK)
	# Axles, flanged iron wheels, and hubcaps.
	for wz: float in [-0.46, 0.46]:
		cyl(cart, 0.05, 0.05, 1.08, Vector3(0, 0.18, wz), STEEL_DARK, Vector3(0, 0, 90), 6)
		for wx: float in [-0.49, 0.49]:
			cyl(cart, 0.19, 0.19, 0.09, Vector3(wx, 0.19, wz), STEEL_DARK, Vector3(0, 0, 90), 8)
			cyl(cart, 0.22, 0.22, 0.03, Vector3(wx - signf(wx) * 0.04, 0.19, wz), Color(0.16, 0.16, 0.17), Vector3(0, 0, 90), 8)
			cyl(cart, 0.08, 0.08, 0.11, Vector3(wx, 0.19, wz), STEEL, Vector3(0, 0, 90), 6)
	# Coal fill: heaped faceted chunks when loaded, or a couple of scraps on the bed when empty.
	if loaded:
		rock(cart, Vector3(0.84, 0.46, 1.18), Vector3(0, 0.80, 0), coal_col, Vector3(0, 12, 0), "rock", true)
		var lump_spots := [
			Vector3(-0.22, 0.98, -0.32), Vector3(0.20, 1.02, -0.10),
			Vector3(-0.14, 1.04, 0.24), Vector3(0.22, 0.96, 0.36), Vector3(0.0, 1.08, -0.02),
		]
		for i in lump_spots.size():
			var jx := rng.randf_range(-0.06, 0.06) if rng else 0.0
			var jz := rng.randf_range(-0.06, 0.06) if rng else 0.0
			var rot := Vector3(rng.randf_range(0, 40), rng.randf_range(0, 180), rng.randf_range(0, 40)) if rng else Vector3(15 * i, 37 * i, 10 * i)
			rock(cart, Vector3(0.32, 0.24, 0.30), lump_spots[i] + Vector3(jx, 0, jz), coal_col.lightened(0.02 * (i % 2)), rot, "rock", true)
	else:
		rock(cart, Vector3(0.24, 0.16, 0.22), Vector3(-0.18, 0.48, -0.22), coal_col, Vector3(12, 30, 8), "rock", true)
		rock(cart, Vector3(0.20, 0.14, 0.24), Vector3(0.16, 0.47, 0.26), coal_col, Vector3(-8, 75, 14), "rock", true)
	return cart


static func _put(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Figure.material(color)
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


static func node(parent: Node3D, pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	return n


# --- Pieces ------------------------------------------------------------------

static func ground(parent: Node3D, size: Vector2, color: Color, y := 0.0) -> void:
	var mi := box(parent, Vector3(size.x, 0.4, size.y), Vector3(0, y - 0.2, 0), color)
	mi.material_override = WorldTex.material(color, WorldTex.guess_surface(color), false, y)


## An old car, rusted: layered low-poly body, sloped cabin, grille, bumpers,
## wheel arches, hubcaps (some wheels missing when wrecked), tipped a little.
static func car(parent: Node3D, pos: Vector3, yaw: float, color: Color, rng: RandomNumberGenerator, wrecked := true) -> Node3D:
	var c := node(parent, pos, yaw)
	if wrecked:
		c.rotation_degrees.x = rng.randf_range(-4, 4)
		c.rotation_degrees.z = rng.randf_range(-6, 6)
	var surf := "rust" if wrecked else "hull"
	# Lower chassis & upper beltline.
	tbox(c, Vector3(1.82, 0.48, 3.96), Vector3(0, 0.56, 0), color, surf, Vector3.ZERO, false, true)
	tbox(c, Vector3(1.72, 0.14, 3.76), Vector3(0, 0.84, 0.02), color.lightened(0.04), surf, Vector3.ZERO, false, true)
	# Hood ridge & trunk deck detail.
	tbox(c, Vector3(1.18, 0.07, 1.05), Vector3(0, 0.90, 1.25), color.darkened(0.06), surf, Vector3(-3, 0, 0), false, true)
	# Tapered cabin roof & sloped front/rear glass pillars.
	tbox(c, Vector3(1.52, 0.12, 1.66), Vector3(0, 1.34, 0.15), color.darkened(0.08), surf, Vector3.ZERO, false, true)
	tbox(c, Vector3(1.56, 0.42, 1.56), Vector3(0, 1.10, 0.15), color.darkened(0.14), surf, Vector3.ZERO, false, true)
	box(c, Vector3(1.59, 0.34, 1.34), Vector3(0, 1.11, 0.15), WINDOW)
	box(c, Vector3(1.42, 0.44, 0.08), Vector3(0, 1.11, 1.03), WINDOW, Vector3(-24, 0, 0))
	box(c, Vector3(1.42, 0.42, 0.08), Vector3(0, 1.11, -0.73), WINDOW, Vector3(22, 0, 0))
	# Center door pillars so side glass isn't one blank bar.
	for sx: float in [-0.80, 0.80]:
		box(c, Vector3(0.05, 0.42, 0.12), Vector3(sx, 1.11, 0.15), color.darkened(0.16))
	# Front & rear bumpers, radiator grille, headlights & tail-lights.
	box(c, Vector3(1.88, 0.16, 0.24), Vector3(0, 0.42, 2.04), STEEL_DARK)
	box(c, Vector3(1.86, 0.16, 0.24), Vector3(0, 0.42, -2.04), STEEL_DARK)
	box(c, Vector3(1.12, 0.24, 0.08), Vector3(0, 0.64, 1.98), Color(0.14, 0.14, 0.15))
	for sx: float in [-0.68, 0.68]:
		box(c, Vector3(0.26, 0.16, 0.06), Vector3(sx, 0.66, 1.98), Color(0.55, 0.54, 0.48))
		box(c, Vector3(0.24, 0.14, 0.06), Vector3(sx, 0.66, -1.98), Color(0.45, 0.16, 0.14))
	# Wheel arches, tyres, and steel hubcaps.
	for wx: float in [-0.86, 0.86]:
		for wz: float in [-1.28, 1.28]:
			box(c, Vector3(0.12, 0.14, 0.78), Vector3(wx * 1.04, 0.72, wz), color.darkened(0.22))
			if wrecked and rng.randf() < 0.3:
				continue
			cyl(c, 0.34, 0.34, 0.24, Vector3(wx, 0.34, wz), Color(0.12, 0.12, 0.13), Vector3(0, 0, 90), 8)
			cyl(c, 0.16, 0.16, 0.26, Vector3(wx, 0.34, wz), STEEL_DARK, Vector3(0, 0, 90), 6)
	return c


static func rubble(parent: Node3D, center: Vector3, radius: float, count: int, rng: RandomNumberGenerator,
		colors := [CONCRETE, CONCRETE_DARK, RUST_DARK]) -> void:
	var rock_m := WorldTex.rock_mesh()
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * radius
		var s := rng.randf_range(0.22, 0.72) * (1.0 - r / radius * 0.5)
		var col: Color = colors[rng.randi() % colors.size()]
		var mi := MeshInstance3D.new()
		mi.mesh = rock_m
		mi.material_override = WorldTex.material(col, "rock", false, center.y)
		mi.scale = Vector3(s * rng.randf_range(0.85, 1.55), s * rng.randf_range(0.55, 1.05), s * rng.randf_range(0.85, 1.55))
		mi.position = center + Vector3(cos(a) * r, s * 0.24, sin(a) * r)
		mi.rotation_degrees = Vector3(rng.randf_range(-25, 25), rng.randf() * 360.0, rng.randf_range(-25, 25))
		parent.add_child(mi)


static func grass(parent: Node3D, center: Vector3, size: Vector2, count: int, rng: RandomNumberGenerator) -> void:
	if count <= 0:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = WorldTex.grass_mesh()
	mm.instance_count = count
	for i in count:
		var p := center + Vector3(rng.randf_range(-size.x, size.x) * 0.5, 0.0, rng.randf_range(-size.y, size.y) * 0.5)
		var sx := rng.randf_range(0.75, 1.35)
		var sy := rng.randf_range(0.65, 1.30)
		var rot := Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), rng.randf() * TAU, rng.randf_range(-0.08, 0.08)))
		mm.set_instance_transform(i, Transform3D(rot.scaled(Vector3(sx, sy, sx)), p))
		var col := GRASS.lerp(GRASS_DARK, rng.randf()).lightened(rng.randf_range(0.0, 0.14))
		mm.set_instance_color(i, col)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = WorldTex.grass_material()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


## A stretch of cracked road along Z: slabs, some tipped or missing.
## Pass `walkable = true` on playable fields so slabs sit flush with the ground
## (keeping cracked edges & yaw jitter without feet sinking or capsules snagging).
static func road(parent: Node3D, start: Vector3, length: float, width: float, rng: RandomNumberGenerator,
		missing := 0.15, walkable := false) -> void:
	var slab := 3.0
	var n := int(length / slab)
	for i in n:
		if rng.randf() < missing:
			continue
		var z := start.z - i * slab - slab / 2.0
		var r_col := ASPHALT.lightened(rng.randf_range(0, 0.06))
		var sx := start.x + rng.randf_range(-0.2, 0.2)
		var h := 0.024 if walkable else 0.2
		var sy := (start.y + 0.004 + float(i % 2) * 0.003) if walkable else (start.y + rng.randf_range(-0.05, 0.08))
		var yaw := rng.randf_range(-2.5, 2.5) if walkable else rng.randf_range(-3, 3)
		var rot := Vector3(0.0, yaw, 0.0) if walkable else Vector3(rng.randf_range(-3, 3), yaw, rng.randf_range(-3, 3))
		var slab_mi := box(parent, Vector3(width * rng.randf_range(0.85, 1.0), h, slab * 0.95),
				Vector3(sx, sy, z), r_col, rot)
		slab_mi.material_override = WorldTex.material(r_col, "asphalt", false, start.y)
		if rng.randf() < 0.5:
			var dash_y := (sy + h * 0.5 + 0.004) if walkable else (start.y + 0.11)
			var dash_h := 0.008 if walkable else 0.03
			box(parent, Vector3(0.15, dash_h, slab * 0.4), Vector3(sx, dash_y, z), Color(0.6, 0.56, 0.4),
					Vector3(0.0, yaw, 0.0) if walkable else Vector3.ZERO)


## A ruined wall along X with window holes and a broken top.
static func ruined_wall(parent: Node3D, pos: Vector3, width: float, height: float, yaw: float,
		color: Color, rng: RandomNumberGenerator, windows := true) -> Node3D:
	var w := node(parent, pos, yaw)
	var cols := int(width / 1.6)
	for i in cols:
		var x := -width / 2.0 + 0.8 + i * 1.6
		var h := height * rng.randf_range(0.55, 1.0) if rng.randf() < 0.5 else height
		var w_mat := WorldTex.material(color, "stone", true, pos.y)
		if windows:
			# Pillar between windows, a sill and a lintel.
			box(w, Vector3(0.5, h, 0.4), Vector3(x - 0.55, h / 2.0, 0), color).material_override = w_mat
			box(w, Vector3(1.1, 0.9, 0.4), Vector3(x + 0.25, 0.45, 0), color).material_override = w_mat
			if h > 2.4:
				box(w, Vector3(1.1, h - 2.2, 0.4), Vector3(x + 0.25, 2.2 + (h - 2.2) / 2.0, 0), color).material_override = w_mat
		else:
			box(w, Vector3(1.6, h, 0.4), Vector3(x, h / 2.0, 0), color).material_override = w_mat
	return w


## A wooden lamp: post, glowing lantern, light.
static func lantern(parent: Node3D, pos: Vector3, height := 2.4) -> void:
	box(parent, Vector3(0.12, height, 0.12), pos + Vector3(0, height / 2.0, 0), Color(0.3, 0.22, 0.14))
	glow(parent, Vector3(0.22, 0.28, 0.22), pos + Vector3(0, height + 0.1, 0), LAMP)
	light(parent, pos + Vector3(0, height, 0), LAMP, 1.2, 5.0)
