class_name WorldTex
extends RefCounted
## Procedural PS1 low-res pixel textures and shared world/local-space materials
## for floors, walls, buildings, vehicles, grass tufts, and faceted rocks.
## Everything is generated once and cached statically (no external PNGs).

const WORLD_SHADER := preload("res://shaders/ps1_world.gdshader")
const FOLIAGE_SHADER := preload("res://shaders/ps1_foliage.gdshader")

const SURFACES := [
	"grass", "dirt", "stone", "fitted_stone", "rock", "wood", "metal", "asphalt",
	"rust", "hull", "concrete", "corrugated", "cloth", "moss",
]

static var _textures: Dictionary = {}
static var _materials: Dictionary = {}
static var _foliage_mat: ShaderMaterial = null
static var _grass_mesh: ArrayMesh = null
static var _rock_mesh: ArrayMesh = null
static var _snap_lines: float = 320.0


static func set_snap_lines(lines: float) -> void:
	_snap_lines = lines
	for m in _materials.values():
		(m as ShaderMaterial).set_shader_parameter("snap_lines", lines)
	if _foliage_mat != null:
		_foliage_mat.set_shader_parameter("snap_lines", lines)


## Shared textured PS1 material for a floor, wall, building, or vehicle.
## Set `local_space = true` on moving vehicles/sets so UVs never swim.
static func material(color: Color, surface: String, is_wall := false, floor_y := 0.0, local_space := false) -> ShaderMaterial:
	var kind := surface if surface in SURFACES else "stone"
	var ao := 0.28 if is_wall else 0.0
	var scale := _tex_scale(kind)
	var fy := snappedf(floor_y, 0.25)
	var key := "%s|%s|%d|%.2f|%d" % [color.to_html(), kind, 1 if is_wall else 0, fy, 1 if local_space else 0]
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = WORLD_SHADER
		m.set_shader_parameter("albedo", color)
		m.set_shader_parameter("tex", get_texture(kind))
		m.set_shader_parameter("tex_scale", scale)
		m.set_shader_parameter("snap_lines", _snap_lines)
		m.set_shader_parameter("ground_ao", ao)
		m.set_shader_parameter("floor_y", fy)
		m.set_shader_parameter("use_local", 1.0 if local_space else 0.0)
		_materials[key] = m
	return _materials[key] as ShaderMaterial


## Guesses an appropriate surface texture for a FieldRoom node.
static func surface_for_room(room_ground: String, room_name: String, sub_name: String, is_wall: bool, albedo: Color, fitted := false) -> String:
	var g := room_ground.to_lower()
	var rn := room_name.to_lower()
	var sn := sub_name.to_lower()
	var is_cut_stone := fitted or rn.contains("floor 2") or rn.contains("castle") or sn.contains("ruin")
	if is_wall:
		if g == "metal":
			return "rock" if albedo.r > albedo.b * 1.08 else "metal"
		if g == "wood":
			return "wood"
		if is_cut_stone:
			return "fitted_stone"
		if rn.contains("mine"):
			return "rock"
		if g == "grass" or g == "dirt":
			return "rock" if albedo.s < 0.16 else "stone"
		return "stone"
	if g in ["grass", "dirt", "stone", "wood", "metal"]:
		if g == "metal" and albedo.r > albedo.b * 1.08:
			return "rock"
		if g == "stone":
			if is_cut_stone:
				return "fitted_stone"
			if rn.contains("mine"):
				return "rock"
		return g
	return guess_surface(albedo)


## Picks a surface texture from a colour alone (for cutscene sets / Props).
static func guess_surface(c: Color) -> String:
	if c.g > c.r * 1.08 and c.g > c.b * 1.12:
		return "grass"
	if c.r > c.b * 1.18 and c.r - c.g < 0.14:
		return "dirt"
	if c.s < 0.1 and c.v < 0.30:
		return "asphalt"
	return "stone"


static func _tex_scale(kind: String) -> float:
	match kind:
		"grass", "dirt", "asphalt", "moss":
			return 0.44
		"stone", "rock", "concrete":
			return 0.50
		"fitted_stone":
			return 0.40
		"wood", "metal", "hull":
			return 0.58
		"rust", "corrugated":
			return 0.64
		"cloth":
			return 0.72
		_:
			return 0.5


static func get_texture(kind: String) -> ImageTexture:
	if not _textures.has(kind):
		_textures[kind] = _build_texture(kind)
	return _textures[kind] as ImageTexture


## Shared crossed-quad pixel-art grass tuft mesh & material.
static func grass_mesh() -> ArrayMesh:
	if _grass_mesh != null:
		return _grass_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for angle_deg: float in [0.0, 60.0, 120.0]:
		var rad := deg_to_rad(angle_deg)
		var dx := cos(rad) * 0.28
		var dz := sin(rad) * 0.28
		var p0 := Vector3(-dx, 0.0, -dz)
		var p1 := Vector3(dx, 0.0, dz)
		var p2 := Vector3(dx, 0.52, dz)
		var p3 := Vector3(-dx, 0.52, -dz)
		var n := Vector3(0.0, 1.0, 0.0)
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(p0)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(p1)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p2)
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(p0)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p2)
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p3)
	_grass_mesh = st.commit()
	return _grass_mesh


static func grass_material() -> ShaderMaterial:
	if _foliage_mat == null:
		_foliage_mat = ShaderMaterial.new()
		_foliage_mat.shader = FOLIAGE_SHADER
		_foliage_mat.set_shader_parameter("tex", _build_grass_tuft_texture())
		_foliage_mat.set_shader_parameter("snap_lines", _snap_lines)
	return _foliage_mat


## Shared flat-shaded faceted low-poly rock mesh (replaces cube rubble).
static func rock_mesh() -> ArrayMesh:
	if _rock_mesh != null:
		return _rock_mesh
	var verts: Array[Vector3] = [
		Vector3(0.0, 0.52, 0.05),
		Vector3(0.46, 0.16, 0.24),
		Vector3(0.28, 0.22, -0.44),
		Vector3(-0.38, 0.19, -0.34),
		Vector3(-0.48, 0.14, 0.28),
		Vector3(0.04, 0.18, 0.48),
		Vector3(0.34, -0.34, 0.18),
		Vector3(0.18, -0.32, -0.36),
		Vector3(-0.32, -0.36, -0.22),
		Vector3(-0.36, -0.34, 0.24),
		Vector3(0.02, -0.46, 0.0),
	]
	var tris: Array[Vector3i] = [
		Vector3i(0, 1, 5), Vector3i(0, 2, 1), Vector3i(0, 3, 2), Vector3i(0, 4, 3), Vector3i(0, 5, 4),
		Vector3i(1, 2, 6), Vector3i(2, 7, 6), Vector3i(2, 3, 7), Vector3i(3, 8, 7),
		Vector3i(3, 4, 8), Vector3i(4, 9, 8), Vector3i(4, 5, 9), Vector3i(5, 6, 9), Vector3i(5, 1, 6),
		Vector3i(10, 6, 7), Vector3i(10, 7, 8), Vector3i(10, 8, 9), Vector3i(10, 9, 6),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri: Vector3i in tris:
		var a: Vector3 = verts[tri.x]
		var b: Vector3 = verts[tri.y]
		var c: Vector3 = verts[tri.z]
		var n := (c - a).cross(b - a).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(a)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(b)
		st.set_normal(n)
		st.set_uv(Vector2(0.5, 1.0))
		st.add_vertex(c)
	_rock_mesh = st.commit()
	return _rock_mesh


static func _build_texture(kind: String) -> ImageTexture:
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) ^ 0x51A7
	for y in sz:
		for x in sz:
			var v := 0.94
			match kind:
				"grass":
					var n := rng.randf_range(-0.11, 0.10)
					var blade := 0.07 if ((x * 3 + y) % 7 == 0 and y % 4 < 2) else 0.0
					var clump := -0.06 if ((x / 4 + y / 4) % 3 == 0 and rng.randf() < 0.45) else 0.0
					v = clampf(0.95 + n + blade + clump, 0.72, 1.12)
				"dirt":
					var n := rng.randf_range(-0.10, 0.09)
					var peb := 0.12 if rng.randf() < 0.04 else (-0.12 if rng.randf() < 0.05 else 0.0)
					var streak := -0.04 if (y % 6 == 0 or y % 6 == 1) else 0.02
					v = clampf(0.94 + n + peb + streak, 0.70, 1.12)
				"fitted_stone":
					var frow := y / 16
					var fox := (x + (frow % 2) * 16) % 32
					var foy := y % 16
					var fseam := foy == 0 or fox == 0
					var fbevel := foy == 1 or fox == 1
					var ftone := float(((frow * 11 + ((x + (frow % 2) * 16) / 32) * 23) % 5) - 2) * 0.014
					var fgrain := rng.randf_range(-0.018, 0.018)
					if fseam:
						v = 0.80 + rng.randf_range(-0.015, 0.015)
					elif fbevel:
						v = clampf(1.01 + ftone + fgrain, 0.90, 1.06)
					else:
						v = clampf(0.96 + ftone + fgrain, 0.88, 1.04)
				"stone":
					var row := y / 8
					var ox := (x + (row % 2) * 8) % 16
					var oy := y % 8
					var mortar := oy == 0 or ox == 0
					var block_rng := float(((row * 17 + ((x + (row % 2) * 8) / 16) * 31) % 9) - 4) * 0.025
					var grain := rng.randf_range(-0.05, 0.05)
					if mortar:
						v = 0.66 + rng.randf_range(-0.04, 0.04)
					elif oy == 1 or ox == 1:
						v = clampf(1.02 + block_rng + grain, 0.78, 1.14)
					else:
						v = clampf(0.94 + block_rng + grain, 0.74, 1.10)
				"rock":
					var band := sin(float(y) * 0.55 + sin(float(x) * 0.35) * 1.4) * 0.08
					var crack := -0.20 if ((x + y * 2) % 19 == 0 and rng.randf() < 0.55) else 0.0
					var grit := rng.randf_range(-0.09, 0.09)
					v = clampf(0.92 + band + crack + grit, 0.64, 1.12)
				"concrete":
					var seam_y := (y % 16) == 0
					var seam_x := (x % 16) == 0 and (y / 16) % 2 == 0
					var tie_hole := (x % 16 == 4 or x % 16 == 12) and (y % 16 == 8)
					var pit := rng.randf_range(-0.08, 0.07)
					var stain := -0.06 if (y % 16 < 3 and rng.randf() < 0.5) else 0.0
					if seam_y or seam_x:
						v = 0.70 + rng.randf_range(-0.03, 0.03)
					elif tie_hole:
						v = 0.58
					else:
						v = clampf(0.95 + pit + stain, 0.70, 1.10)
				"wood":
					var plank := y / 8
					var py := y % 8
					var plank_tone := float(((plank * 13) % 5) - 2) * 0.03
					var grain := sin(float(x) * 0.35 + float(plank) * 2.1) * 0.04 + rng.randf_range(-0.04, 0.04)
					if py == 0:
						v = 0.68
					elif (x == 3 or x == 28) and py == 4:
						v = 0.62
					else:
						v = clampf(0.95 + plank_tone + grain, 0.72, 1.10)
				"metal":
					var px := x % 16
					var py := y % 16
					var seam := px == 0 or py == 0
					var rivet := (px == 2 or px == 13) and (py == 2 or py == 13)
					var brush := rng.randf_range(-0.035, 0.035) + (0.02 if y % 2 == 0 else -0.02)
					if seam:
						v = 0.68
					elif rivet:
						v = 0.72
					elif px == 1 or py == 1:
						v = 1.06 + brush
					else:
						v = clampf(0.94 + brush, 0.76, 1.10)
				"hull":
					var px := x % 16
					var py := y % 16
					var seam := px == 0 or py == 0
					var rivet := (px == 2 or px == 14) and (py % 4 == 2)
					var panel_shift := 0.035 if ((x / 16 + y / 16) % 2 == 0) else -0.035
					var grime := -0.08 if (py >= 13 and rng.randf() < 0.6) else rng.randf_range(-0.04, 0.04)
					if seam:
						v = 0.62
					elif rivet:
						v = 0.70
					elif px == 1 or py == 1:
						v = clampf(1.07 + panel_shift, 0.85, 1.14)
					else:
						v = clampf(0.95 + panel_shift + grime, 0.72, 1.12)
				"rust":
					var px := x % 16
					var py := y % 16
					var seam := px == 0 or py == 0
					var flake := rng.randf_range(-0.15, 0.13)
					var streak := -0.10 if ((x * 5 + y / 3) % 11 == 0) else 0.0
					if seam:
						v = 0.56
					else:
						v = clampf(0.92 + flake + streak, 0.58, 1.12)
				"corrugated":
					var rib := x % 4
					var seam := y == 0 or y == 16
					var wear := rng.randf_range(-0.05, 0.05)
					if seam:
						v = 0.64
					elif rib == 0:
						v = clampf(0.76 + wear, 0.64, 0.90)
					elif rib == 1:
						v = clampf(0.92 + wear, 0.80, 1.04)
					elif rib == 2:
						v = clampf(1.08 + wear, 0.94, 1.16)
					else:
						v = clampf(0.90 + wear, 0.78, 1.02)
				"cloth":
					var weave := 0.04 if ((x + y) % 2 == 0) else -0.04
					var fold := sin(float(x) * 0.4 + float(y) * 0.15) * 0.06
					var stitch := -0.14 if (y == 1 or y == 30) and (x % 3 != 0) else 0.0
					v = clampf(0.95 + weave + fold + stitch + rng.randf_range(-0.03, 0.03), 0.70, 1.12)
				"asphalt":
					var speck := rng.randf_range(-0.11, 0.11)
					var patch := -0.05 if ((x / 8 + y / 8) % 2 == 0) else 0.03
					v = clampf(0.94 + speck + patch, 0.72, 1.12)
				"moss":
					# Organic tufted moss & hanging vine dappling (no brick/stone mortar seams).
					var wave := sin(float(x) * 0.45 + sin(float(y) * 0.35) * 1.6) * 0.09
					var tuft := 0.10 if ((x * 5 + y * 3) % 11 == 0 or (x + y * 7) % 13 == 0) else 0.0
					var pore := -0.14 if ((x * 7 + y * 11) % 17 == 0 and rng.randf() < 0.65) else 0.0
					var grain := rng.randf_range(-0.10, 0.10)
					v = clampf(0.90 + wave + tuft + pore + grain, 0.62, 1.14)
			var c := Color(v, v, v)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _build_grass_tuft_texture() -> ImageTexture:
	var sz := 16
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	# Five crisp pixel-art grass blades fanning upward from the base.
	var blades: Array = [
		[2, 5, 15, 7],
		[5, 4, 15, 4],
		[8, 8, 15, 2],
		[11, 12, 15, 5],
		[13, 14, 15, 8],
	]
	for b: Array in blades:
		var x0 := int(b[0])
		var x1 := int(b[1])
		var y0 := int(b[2])
		var y1 := int(b[3])
		var steps := maxi(y0 - y1, 1)
		for s in range(steps + 1):
			var t := float(s) / float(steps)
			var px := clampi(int(round(lerpf(float(x0), float(x1), t))), 0, sz - 1)
			var py := clampi(y0 - s, 0, sz - 1)
			var shade := lerpf(0.70, 1.14, t)
			var col := Color(shade, shade, shade, 1.0)
			img.set_pixel(px, py, col)
			if t < 0.65 and px + 1 < sz:
				img.set_pixel(px + 1, py, Color(shade * 0.9, shade * 0.9, shade * 0.9, 1.0))
	return ImageTexture.create_from_image(img)
