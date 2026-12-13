class_name IntroSets
extends RefCounted
## The opening cutscene's sets, one per shot, built in code from Props and
## Actor figures (low-poly, PS1 material, muted colours). Each builder
## returns the set's root; things the cutscene moves are named children
## (or kept in the set's metadata).

const SEED := 2026


static func _rng(n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + n
	return rng


# 1. Haidran from high above at night, a massive low-poly metropolis lit up.
static func city_lights() -> Node3D:
	var root := Node3D.new()
	root.name = "CityLights"
	var rng := _rng(101)
	# Broad night terrain & dark waterfront/basin so the metropolis sits inside a real world.
	Props.box(root, Vector3(1200, 1, 1200), Vector3(0, -0.6, 0), Color(0.075, 0.095, 0.145))
	Props.box(root, Vector3(620, 0.12, 540), Vector3(-20, 0.06, -90), Color(0.102, 0.128, 0.195), Vector3(0, -8.0, 0))
	# Wide river / harbor channel winding through the metropolis.
	var river_pts: Array[Vector3] = []
	for s in 16:
		var t := float(s) / 15.0
		var rx := lerpf(-260.0, 220.0, t) + sin(t * PI * 2.2) * 38.0
		var rz := lerpf(135.0, -295.0, t) + cos(t * PI * 1.6) * 26.0
		river_pts.append(Vector3(rx, 0.14, rz))
	for s in river_pts.size() - 1:
		var a: Vector3 = river_pts[s]
		var b: Vector3 = river_pts[s + 1]
		var mid := (a + b) * 0.5
		var seg_len := a.distance_to(b) + 3.0
		var yaw_deg := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		Props.box(root, Vector3(12.0, 0.08, seg_len), mid, Color(0.14, 0.25, 0.38), Vector3(0, yaw_deg, 0))

	var points: Array[Vector3] = []
	var colors: Array[Color] = []

	# Continuous low-poly metropolis grid with district zoning & skyline tiers.
	var grid_yaw := deg_to_rad(-14.0)
	var cos_y := cos(grid_yaw)
	var sin_y := sin(grid_yaw)
	var to_world := func(lx: float, ly: float, lz: float) -> Vector3:
		return Vector3(lx * cos_y - lz * sin_y, ly, lx * sin_y + lz * cos_y)

	var cores := [Vector2(-26.0, -78.0), Vector2(44.0, -118.0), Vector2(-68.0, -34.0), Vector2(18.0, -24.0)]
	var cell_w := 14.5
	var cell_d := 14.5
	var half_nx := 13
	var half_nz := 13

	for gx in range(-half_nx, half_nx + 1):
		for gz in range(-half_nz, half_nz + 1):
			var cx := gx * cell_w
			var cz := gz * cell_d
			var wpos: Vector3 = to_world.call(cx, 0.0, cz)
			# Keep river channel & banks clear of solid blocks (including rotated/offset sub-blocks).
			var on_river := false
			var w2 := Vector2(wpos.x, wpos.z)
			for s_i in river_pts.size() - 1:
				var p_a: Vector3 = river_pts[s_i]
				var p_b: Vector3 = river_pts[s_i + 1]
				var a2 := Vector2(p_a.x, p_a.z)
				var b2 := Vector2(p_b.x, p_b.z)
				var ab: Vector2 = b2 - a2
				var ab_len_sq: float = maxf(ab.length_squared(), 0.0001)
				var rel: Vector2 = w2 - a2
				var t_proj: float = clampf(rel.dot(ab) / ab_len_sq, 0.0, 1.0)
				var closest: Vector2 = a2 + ab * t_proj
				if w2.distance_to(closest) < 16.5:
					on_river = true
					break
			if on_river:
				continue

			# Compute proximity to metropolis centers for skyline height & density.
			var core_boost := 0.0
			for c2: Vector2 in cores:
				var d := Vector2(wpos.x, wpos.z).distance_to(c2)
				core_boost = maxf(core_boost, clampf(1.0 - d / 115.0, 0.0, 1.0))

			var edge_dist := maxf(absf(float(gx)) / float(half_nx), absf(float(gz)) / float(half_nz))
			if edge_dist > 0.85 and rng.randf() < (edge_dist - 0.85) * 3.5:
				continue

			var tier_roll := rng.randf() + core_boost * 0.55
			var sub_blocks := 2 if tier_roll > 0.85 else (1 if rng.randf() < 0.72 else 0)
			for sb in sub_blocks:
				var ox := rng.randf_range(-2.6, 2.6)
				var oz := rng.randf_range(-2.6, 2.6)
				var bw := rng.randf_range(4.2, 8.8)
				var bd := rng.randf_range(4.2, 8.8)
				var max_h := lerpf(3.2, 22.0, pow(core_boost, 1.35))
				var bh := rng.randf_range(1.6, max_h)
				var b_at: Vector3 = to_world.call(cx + ox, bh * 0.5 + 0.12, cz + oz)
				var near_water := false
				for rp: Vector3 in river_pts:
					if Vector2(b_at.x - rp.x, b_at.z - rp.z).length() < 13.5:
						near_water = true
						break
				if near_water:
					continue
				var b_col := Color(0.22, 0.26, 0.36).lightened(core_boost * 0.12 + rng.randf() * 0.06)
				Props.box(root, Vector3(bw, bh, bd), b_at, b_col, Vector3(0, rad_to_deg(grid_yaw) + rng.randf_range(-3.0, 3.0), 0))

				# Tall Architect towers get a stepped crown/spire and cool/warm glints.
				if bh > 11.5:
					var sh := rng.randf_range(2.2, 5.5)
					Props.box(root, Vector3(bw * 0.45, sh, bd * 0.45), b_at + Vector3(0, bh * 0.5 + sh * 0.5, 0), b_col.lightened(0.06))
					points.append(b_at + Vector3(0, bh * 0.5 + sh + 0.6, 0))
					colors.append(Color(0.55, 0.86, 1.0) if rng.randf() < 0.55 else Color(1.0, 0.86, 0.52))

				# Lit windows/rooftop accents on buildings.
				var win_count := 1 + int(bh / 5.0)
				for w_i in win_count:
					var wy := rng.randf_range(1.2, maxf(1.5, bh - 0.4))
					var wx := rng.randf_range(-bw * 0.48, bw * 0.48)
					var wz := rng.randf_range(-bd * 0.48, bd * 0.48)
					var w_pt: Vector3 = to_world.call(cx + ox + wx, wy + 0.12, cz + oz + wz)
					points.append(w_pt)
					colors.append(Color(1.0, 0.84, 0.48).lerp(Color(1.0, 0.96, 0.86), rng.randf() * 0.6))

			# Avenue streetlights along the grid streets (varied spacing & gaps so they read as streets).
			if rng.randf() < 0.78:
				var steps := 3
				for st in steps:
					if rng.randf() < 0.25:
						continue
					var along_t := (float(st) + rng.randf_range(0.15, 0.85)) / float(steps)
					var lx := cx - cell_w * 0.5 + along_t * cell_w
					var lz := cz + cell_d * 0.5 + rng.randf_range(-0.4, 0.4)
					var l_pt: Vector3 = to_world.call(lx, 0.45, lz)
					var l_on_water := false
					for rp: Vector3 in river_pts:
						if Vector2(l_pt.x - rp.x, l_pt.z - rp.z).length() < 8.5:
							l_on_water = true
							break
					if not l_on_water:
						points.append(l_pt)
						colors.append(Props.LAMP.lerp(Color(1.0, 0.88, 0.66), rng.randf() * 0.55))

	# Sweeping regional highways curving smoothly across the continent (no straight bead rulers).
	var highways := [
		[Vector3(-190, 0.42, 80), Vector3(-60, 0.42, -10), Vector3(55, 0.42, -110), Vector3(210, 0.42, -185)],
		[Vector3(-150, 0.42, -170), Vector3(-25, 0.42, -85), Vector3(30, 0.42, 15), Vector3(135, 0.42, 110)],
	]
	for h_pts: Array in highways:
		for seg in h_pts.size() - 1:
			var p0: Vector3 = h_pts[seg]
			var p1: Vector3 = h_pts[seg + 1]
			var dist := p0.distance_to(p1)
			var count := int(dist / 5.5)
			for k in count:
				if rng.randf() < 0.22:
					continue
				var t := float(k) / maxf(float(count), 1.0)
				var curve := sin(t * PI) * 8.5
				var pos := p0.lerp(p1, t) + Vector3(curve, 0.0, -curve * 0.45)
				pos.x += rng.randf_range(-0.9, 0.9)
				pos.z += rng.randf_range(-0.9, 0.9)
				points.append(pos)
				colors.append(Color(0.98, 0.78, 0.46))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var dot := BoxMesh.new()
	dot.size = Vector3(1.2, 0.55, 1.2)
	mm.mesh = dot
	mm.instance_count = points.size()
	for i in points.size():
		var rot_y := rng.randf_range(-0.35, 0.35)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, rot_y, 0)), points[i]))
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

	# Darken/blend outer map edges so the ground box boundary never shows a hard seam.
	var edge_col := Color(0.032, 0.044, 0.074)
	Props.box(root, Vector3(1400, 1.2, 220), Vector3(0, 0.12, -520), edge_col)
	Props.box(root, Vector3(1400, 1.2, 220), Vector3(0, 0.12, 460), edge_col)
	Props.box(root, Vector3(220, 1.2, 1200), Vector3(-560, 0.12, 30), edge_col)
	Props.box(root, Vector3(220, 1.2, 1200), Vector3(560, 0.12, 30), edge_col)

	# Low-poly volumetric-style night haze/fog blocks around the outer rim to hide any horizon edge.
	var fog_ring_r := 320.0
	var fog_count := 28
	for f_i in fog_count:
		var ang := TAU * float(f_i) / float(fog_count)
		var fx := cos(ang) * fog_ring_r
		var fz := sin(ang) * fog_ring_r - 55.0
		var f_col := Color(0.055, 0.075, 0.125, 0.42)
		var f_box := Props.box(root, Vector3(95.0, 28.0, 46.0), Vector3(fx, 13.5, fz), f_col,
				Vector3(0, rad_to_deg(-ang) + 90.0, 0))
		var f_mat := StandardMaterial3D.new()
		f_mat.albedo_color = f_col
		f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		f_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		f_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		f_box.material_override = f_mat
		f_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	root.set_meta("lights", points.size())
	return root

# 2. A green field over the old world: wrecked cars, a machine, rubble, a road.
static func wreck_field() -> Node3D:
	var root := Node3D.new()
	root.name = "WreckField"
	var rng := _rng(2)
	Props.ground(root, Vector2(160, 120), Props.GRASS)
	Props.road(root, Vector3(-2, 0.05, 50), 110, 7.0, rng, 0.35)
	Props.grass(root, Vector3(0, 0, 0), Vector2(70, 50), 420, rng)
	for i in 14:
		var on_road := rng.randf() < 0.5
		var pos := Vector3(rng.randf_range(-4, 1) if on_road else rng.randf_range(-35, 35), 0, rng.randf_range(-30, 25))
		var tint := Props.RUST.lerp(Color(0.4, 0.42, 0.38), rng.randf() * 0.5)
		Props.car(root, pos, rng.randf() * 360.0, tint, rng)
	# A rusted excavator, long dead: tracks with properly aligned rollers, slew ring,
	# weathered engine deck, framed glass cab, pinned boom/stick with hydraulics, and scoop bucket.
	var dig := Props.node(root, Vector3(14, 0, -6), -30)
	var dig_body := Props.RUST.lerp(Color(0.58, 0.44, 0.22), 0.32)
	var dig_dark := dig_body.darkened(0.22)
	# Undercarriage tracks, side frames, drive sprockets & road rollers (axles along Z).
	for s: float in [-1.0, 1.0]:
		var tz := s * 1.26
		Props.tbox(dig, Vector3(3.9, 0.76, 0.82), Vector3(0, 0.38, tz), Color(0.16, 0.15, 0.15), "metal", Vector3.ZERO, false, true)
		Props.tbox(dig, Vector3(3.1, 0.36, 0.88), Vector3(0, 0.44, tz), Props.RUST_DARK, "rust", Vector3.ZERO, false, true)
		for wx: float in [-1.62, 1.62]:
			Props.cyl(dig, 0.36, 0.36, 0.86, Vector3(wx, 0.38, tz), Props.STEEL_DARK, Vector3(90, 0, 0), 8)
			Props.cyl(dig, 0.18, 0.18, 0.90, Vector3(wx, 0.38, tz), Props.STEEL, Vector3(90, 0, 0), 6)
		for rx: float in [-0.82, 0.0, 0.82]:
			Props.cyl(dig, 0.20, 0.20, 0.88, Vector3(rx, 0.22, tz), Props.STEEL_DARK, Vector3(90, 0, 0), 8)
		for g_i in 9:
			Props.box(dig, Vector3(0.20, 0.06, 0.86), Vector3(-1.6 + float(g_i) * 0.4, 0.78, tz), Color(0.22, 0.21, 0.21))
	# Cross axle & circular slew ring supporting the upper house.
	Props.tbox(dig, Vector3(1.8, 0.32, 2.1), Vector3(0, 0.48, 0), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
	Props.tcyl(dig, 0.92, 0.96, 0.30, Vector3(0, 0.82, 0), Props.STEEL_DARK, "metal", Vector3.ZERO, 10, true)
	# Upper house: main deck, stepped rear counterweight, engine cowl & exhaust stack.
	Props.tbox(dig, Vector3(3.15, 1.02, 2.52), Vector3(-0.12, 1.48, 0), dig_body, "rust", Vector3.ZERO, false, true)
	Props.tbox(dig, Vector3(3.26, 0.12, 2.64), Vector3(-0.12, 2.02, 0), dig_dark, "hull", Vector3.ZERO, false, true)
	Props.tbox(dig, Vector3(0.72, 0.92, 2.58), Vector3(-1.75, 1.46, 0), Props.RUST_DARK, "hull", Vector3.ZERO, false, true)
	Props.tbox(dig, Vector3(1.58, 0.32, 1.24), Vector3(-0.48, 2.22, -0.46), dig_dark, "corrugated", Vector3.ZERO, false, true)
	Props.cyl(dig, 0.10, 0.11, 1.05, Vector3(-1.05, 2.75, -0.78), Props.STEEL_DARK, Vector3(0, 0, 10), 6)
	# Side radiator grille slats on the engine side.
	for v_i in 4:
		Props.box(dig, Vector3(0.95, 0.08, 0.06), Vector3(-0.55, 1.28 + float(v_i) * 0.16, -1.28), Color(0.14, 0.13, 0.13))
	# Operator cab (front-left, +Z): lower body, visible recessed dark glass, corner pillars & roof.
	Props.tbox(dig, Vector3(1.56, 0.44, 1.18), Vector3(-0.02, 2.24, 0.72), dig_body, "rust", Vector3.ZERO, false, true)
	Props.box(dig, Vector3(1.42, 0.74, 1.04), Vector3(-0.02, 2.80, 0.72), Props.WINDOW)
	for cx: float in [-0.73, 0.69]:
		for cz: float in [0.18, 1.26]:
			Props.box(dig, Vector3(0.12, 0.80, 0.12), Vector3(cx, 2.82, cz), dig_dark)
	Props.tbox(dig, Vector3(0.14, 0.78, 1.14), Vector3(-0.74, 2.82, 0.72), dig_dark, "hull", Vector3.ZERO, false, true)
	Props.tbox(dig, Vector3(1.72, 0.14, 1.32), Vector3(-0.02, 3.26, 0.72), dig_dark, "hull", Vector3.ZERO, false, true)
	# Articulated boom & stick with solid steel hinge pins and anchored hydraulic rams.
	var arm_z := -0.36
	# Shoulder mount bracket on the front deck.
	Props.tbox(dig, Vector3(0.65, 0.62, 0.64), Vector3(1.05, 1.72, arm_z), dig_dark, "metal", Vector3.ZERO, false, true)
	Props.cyl(dig, 0.18, 0.18, 0.72, Vector3(1.05, 1.75, arm_z), Props.STEEL_DARK, Vector3(90, 0, 0), 8)
	# Main boom: shoulder (1.05, 1.75) -> elbow (3.85, 3.55).
	Props.tbox(dig, Vector3(3.48, 0.48, 0.46), Vector3(2.45, 2.65, arm_z), dig_body, "rust", Vector3(0, 0, 32.7), false, true)
	# Elbow knuckle collar & pin joining boom to stick cleanly.
	Props.cyl(dig, 0.24, 0.24, 0.58, Vector3(3.85, 3.55, arm_z), Props.STEEL_DARK, Vector3(90, 0, 0), 8)
	# Dipper stick: elbow (3.85, 3.55) -> wrist (5.35, 0.85), with upper crowd lug.
	Props.tbox(dig, Vector3(3.26, 0.38, 0.38), Vector3(4.60, 2.20, arm_z), dig_body.darkened(0.06), "rust", Vector3(0, 0, -61.0), false, true)
	Props.tbox(dig, Vector3(0.55, 0.32, 0.36), Vector3(3.62, 3.82, arm_z), dig_dark, "metal", Vector3(0, 0, -61.0), false, true)
	Props.cyl(dig, 0.16, 0.16, 0.52, Vector3(5.35, 0.85, arm_z), Props.STEEL_DARK, Vector3(90, 0, 0), 8)
	# Main lift hydraulic cylinder (deck bracket -> boom underside, properly aligned).
	Props.cyl(dig, 0.11, 0.11, 1.10, Vector3(1.75, 1.72, arm_z), Props.STEEL_DARK, Vector3(0, 0, -47.0), 6)
	Props.cyl(dig, 0.06, 0.06, 1.05, Vector3(2.38, 2.30, arm_z), Props.STEEL, Vector3(0, 0, -47.0), 6)
	# Stick crowd hydraulic cylinder (boom top -> stick upper lug).
	Props.cyl(dig, 0.09, 0.09, 0.95, Vector3(2.72, 3.22, arm_z), Props.STEEL_DARK, Vector3(0, 0, -53.0), 6)
	Props.cyl(dig, 0.05, 0.05, 0.85, Vector3(3.28, 3.64, arm_z), Props.STEEL, Vector3(0, 0, -53.0), 6)
	# Open-mouth low-poly scoop bucket resting on the ground, with side cheeks and 4 teeth.
	var bkt := Props.node(dig, Vector3(5.58, 0.44, arm_z), 0)
	bkt.rotation_degrees = Vector3(0, 0, -20)
	Props.tbox(bkt, Vector3(0.14, 0.82, 1.12), Vector3(-0.42, 0.08, 0), Props.RUST_DARK, "rust", Vector3(0, 0, 14), false, true)
	Props.tbox(bkt, Vector3(0.96, 0.12, 1.12), Vector3(0.06, -0.32, 0), Props.RUST_DARK, "rust", Vector3.ZERO, false, true)
	Props.tbox(bkt, Vector3(0.56, 0.12, 1.12), Vector3(-0.18, 0.44, 0), Props.RUST_DARK, "metal", Vector3(0, 0, -10), false, true)
	for bs: float in [-0.52, 0.52]:
		Props.tbox(bkt, Vector3(0.88, 0.74, 0.10), Vector3(-0.02, 0.04, bs), Props.RUST_DARK, "rust", Vector3.ZERO, false, true)
	for t_i in 4:
		Props.box(bkt, Vector3(0.32, 0.09, 0.11), Vector3(0.64, -0.32, -0.42 + float(t_i) * 0.28), Props.STEEL_DARK)
	# Leaning utility poles with cross-arms and insulators.
	for i in 6:
		var p := Vector3(9.0 + rng.randf_range(-1, 1), 0, 40 - i * 15)
		var rot := Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-14, 14))
		var pole := Props.node(root, p, 0)
		pole.rotation_degrees = rot
		Props.cyl(pole, 0.12, 0.16, 7.0, Vector3(0, 3.4, 0), Color(0.32, 0.25, 0.18), Vector3.ZERO, 6)
		Props.box(pole, Vector3(1.9, 0.14, 0.14), Vector3(0, 6.2, 0), Color(0.28, 0.22, 0.16))
		for ix: float in [-0.75, 0.75]:
			Props.cyl(pole, 0.06, 0.06, 0.16, Vector3(ix, 6.35, 0), Props.CONCRETE, Vector3.ZERO, 5)
	# Broken concrete highway curbs along the overgrown road.
	for c_i in 10:
		var cz := 36.0 - float(c_i) * 8.0
		Props.box(root, Vector3(0.32, 0.24, 3.2), Vector3(-5.8 + rng.randf_range(-0.2, 0.2), 0.12, cz), Props.CONCRETE_DARK, Vector3(0, rng.randf_range(-5, 5), 0))
	for i in 8:
		Props.rubble(root, Vector3(rng.randf_range(-40, 40), 0, rng.randf_range(-35, 20)), rng.randf_range(1.5, 3.5), 14, rng)
	# Stumps of buildings far off.
	for i in 5:
		Props.ruined_wall(root, Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-55, -40)), rng.randf_range(6, 14),
				rng.randf_range(4, 9), rng.randf_range(-20, 20), Props.CONCRETE_DARK, rng)
	return root


# 3. Two folk digging through a fallen apartment block; a hole down to a
# steel door.
static func dig_site() -> Node3D:
	var root := Node3D.new()
	root.name = "DigSite"
	var rng := _rng(3)
	Props.ground(root, Vector2(80, 80), Props.DIRT)
	Props.grass(root, Vector3(0, 0, 10), Vector2(40, 20), 120, rng)
	# The block: three storeys of broken walls, floors fallen in places.
	for level in 3:
		var y := level * 3.2
		Props.ruined_wall(root, Vector3(-1, y, -8), 16, 3.2 if level < 2 else 2.0, 0, Props.CONCRETE, rng)
		Props.ruined_wall(root, Vector3(-9, y, -3), 10, 3.2 if level < 2 else 1.4, 90, Props.CONCRETE, rng)
		if level < 2:
			Props.tbox(root, Vector3(10.0 - level * 3.0, 0.3, 6.0), Vector3(-4 + level, y + 3.2, -5), Props.CONCRETE_DARK, "concrete", Vector3(0, 0, rng.randf_range(-6, 6)))
	Props.tbox(root, Vector3(5, 0.3, 4), Vector3(4, 1.5, -5), Props.CONCRETE_DARK, "concrete", Vector3(0, 0, -24))
	Props.rubble(root, Vector3(2, 0, -2), 4.5, 60, rng)
	Props.rubble(root, Vector3(-6, 0, 1), 3.0, 30, rng)
	# The hole: a dark pit with dirt banked round it, and the door at the bottom.
	# (Each layer clearly above the one under it: the pit's top and the
	# hatch's plate were level, and flickered against each other. Thiago,
	# 23 Nov.)
	Props.box(root, Vector3(3.4, 0.2, 3.0), Vector3(1.5, -0.04, 2.4), Color(0.05, 0.04, 0.04))
	for i in 14:
		var a := TAU * float(i) / 14.0 + rng.randf_range(-0.12, 0.12)
		var rx := 1.5 + cos(a) * rng.randf_range(1.95, 2.28)
		var rz := 2.4 + sin(a) * rng.randf_range(1.72, 2.05)
		var sx := rng.randf_range(1.05, 1.55)
		var sy := rng.randf_range(0.55, 0.92)
		var sz := rng.randf_range(0.95, 1.40)
		var col := Props.DIRT.darkened(rng.randf_range(0.08, 0.22))
		Props.rock(root, Vector3(sx, sy, sz), Vector3(rx, sy * 0.22, rz), col,
				Vector3(rng.randf_range(-10, 10), rng.randf() * 360.0, rng.randf_range(-10, 10)), "dirt")
		if i % 2 == 0:
			var s2 := rng.randf_range(0.45, 0.78)
			Props.rock(root, Vector3(s2 * 1.1, s2 * 0.65, s2), Vector3(rx + cos(a) * 0.55, s2 * 0.22, rz + sin(a) * 0.55),
					Props.CONCRETE_DARK.lerp(Props.DIRT, 0.45), Vector3(rng.randf_range(-18, 18), rng.randf() * 360.0, rng.randf_range(-18, 18)), "rock")
	var door := Props.node(root, Vector3(1.5, -0.05, 2.4))
	Props.box(door, Vector3(2.25, 0.12, 1.85), Vector3(0, 0.08, 0), Props.STEEL_DARK)
	Props.box(door, Vector3(1.82, 0.14, 1.42), Vector3(0, 0.15, 0), Props.STEEL)
	for rx: float in [-0.78, 0.78]:
		for rz: float in [-0.58, 0.58]:
			Props.box(door, Vector3(0.12, 0.05, 0.12), Vector3(rx, 0.23, rz), Props.STEEL_DARK)
	Props.cyl(door, 0.34, 0.34, 0.08, Vector3(0, 0.26, 0), Props.STEEL_DARK, Vector3.ZERO, 8)
	Props.box(door, Vector3(0.72, 0.06, 0.08), Vector3(0, 0.32, 0), Props.STEEL_DARK)
	Props.box(door, Vector3(0.08, 0.05, 0.72), Vector3(0, 0.335, 0), Props.STEEL_DARK)
	# Exposed rusted rebar sticking out of the fallen apartment slabs.
	for r_i in 6:
		Props.box(root, Vector3(0.06, 0.06, 1.8), Vector3(-6.0 + float(r_i) * 2.1, 3.35, -3.2), Props.RUST_DARK, Vector3(rng.randf_range(-18, 12), rng.randf_range(-12, 12), 0))
	# Work lantern by the dig rim.
	Props.lantern(root, Vector3(-0.8, 0.0, 3.8), 1.4)
	# The diggers: a badger with a pickaxe breaking the rubble, a fox
	# shovelling it out of the hole and over her shoulder.
	var badger := Npc.make(root, {"species": "badger", "build": "stout", "height": 0.95, "outfit": "overalls",
			"cloth": Color(0.5, 0.42, 0.32), "cloth2": Color(0.55, 0.5, 0.42), "hat": "hard_hat", "tool": "pickaxe", "tool_belt": true},
			Vector3(3.7, 0, 2.6), deg_to_rad(90))
	var fox := Npc.make(root, {"species": "fox", "build": "slim", "height": 1.05, "outfit": "tunic",
			"cloth": Color(0.38, 0.42, 0.36), "cloth2": Color(0.5, 0.4, 0.3), "hat": "headscarf", "tool": "shovel"},
			Vector3(1.4, 0, 0.35), deg_to_rad(180))
	badger.name = "Badger"
	fox.name = "Fox"
	var dust := func():
		if is_instance_valid(root) and root.is_inside_tree():
			_puff(root, Vector3(2.7, 0.1, 2.6), Props.CONCRETE, 5)
	var toss := func():
		if is_instance_valid(root) and root.is_inside_tree():
			_toss(root, Vector3(0.9, 1.3, 0.6), Vector3(-0.8, 0.25, -0.3))
	Actor.loop_sequence(badger, Actor.DIG_PICK, 1.5, {0.62: dust})
	Actor.loop_sequence(fox, Actor.DIG_SHOVEL, 1.9, {1.0: toss}, 0.5)
	Props.box(root, Vector3(0.5, 0.3, 0.4), Vector3(-1.4, 0.15, 4.4), Props.CLOTH)
	Props.cyl(root, 0.2, 0.25, 0.5, Vector3(-1.9, 0.25, 4.0), Color(0.35, 0.25, 0.15))
	return root


# 4. A town built from the old world's wreckage: a plane for houses, cars for
# shops, a great crane lifting a platform up to a half-ruined building.
static func scrap_city() -> Node3D:
	var root := Node3D.new()
	root.name = "ScrapCity"
	var rng := _rng(4)
	Props.ground(root, Vector2(90, 90), Color(0.36, 0.32, 0.26))
	Props.road(root, Vector3(0, 0.05, 30), 60, 6.0, rng, 0.1)
	# The plane, broken in two, its halves made into houses.
	for half in 2:
		var p := Props.node(root, Vector3(-10 - half * 2.0, 0, -2 - half * 9.0), 15 + half * 10)
		Props.tcyl(p, 1.8, 1.8, 8.0, Vector3(0, 1.9, 0), Color(0.62, 0.62, 0.6), "hull", Vector3(90, 0, 0), 10, true)
		for r_k in 4:
			Props.cyl(p, 1.84, 1.84, 0.12, Vector3(0, 1.9, -3.0 + float(r_k) * 2.0), Color(0.45, 0.46, 0.45), Vector3(90, 0, 0), 10)
		for k in 5:
			Props.box(p, Vector3(0.08, 0.48, 0.54), Vector3(1.75, 2.3, -3.0 + k * 1.4), Props.STEEL_DARK)
			Props.glow(p, Vector3(0.1, 0.38, 0.42), Vector3(1.79, 2.3, -3.0 + k * 1.4), Props.LAMP.darkened(0.2))
		Props.tbox(p, Vector3(0.12, 1.6, 0.9), Vector3(1.8, 1.4, 1.5 if half == 0 else -1.5), Color(0.3, 0.22, 0.14), "wood", Vector3.ZERO, false, true)
		if half == 0:
			Props.tcyl(p, 0.2, 1.8, 2.6, Vector3(0, 1.9, -5.3), Color(0.62, 0.62, 0.6), "hull", Vector3(-90, 0, 0), 10, true)
			Props.tbox(p, Vector3(9.0, 0.25, 2.4), Vector3(-4.5, 1.2, 0.5), Color(0.55, 0.56, 0.55), "hull", Vector3(0, 12, -6), false, true)
		Props.tbox(p, Vector3(4.2, 0.12, 2.0), Vector3(2.6, 3.0, 0), Props.CLOTH, "cloth", Vector3(0, 0, -18), false, true)
		Props.cyl(p, 0.14, 0.14, 1.6, Vector3(-0.4, 4.1, -1.5), Props.RUST_DARK, Vector3.ZERO, 6)
		Props.box(p, Vector3(0.6, 0.24, 1.0), Vector3(2.1, 0.12, 1.5 if half == 0 else -1.5), Color(0.36, 0.27, 0.18))
	# Cars as shop fronts along the road, awnings over them, goods out front.
	for i in 5:
		var z := 14.0 - i * 6.0
		var shop := Props.car(root, Vector3(5.5, 0, z), 90, Props.RUST.lerp(Props.OLIVE, rng.randf()), rng, false)
		Props.box(root, Vector3(2.4, 0.08, 4.4), Vector3(4.6, 2.3, z), [Props.CLOTH, Color(0.45, 0.32, 0.3), Color(0.35, 0.4, 0.35)][i % 3], Vector3(0, 0, 12))
		Props.box(root, Vector3(0.1, 2.3, 0.1), Vector3(3.5, 1.15, z - 2.1), Color(0.3, 0.22, 0.14))
		Props.box(root, Vector3(0.1, 2.3, 0.1), Vector3(3.5, 1.15, z + 2.1), Color(0.3, 0.22, 0.14))
		for k in 3:
			Props.box(root, Vector3(0.5, 0.5, 0.5), Vector3(3.3, 0.25, z - 1.2 + k * 1.0), Color(0.42, 0.32, 0.2), Vector3(0, rng.randf() * 40.0, 0))
		Props.lantern(root, Vector3(3.2, 0, z + 2.6), 2.2)
		shop.name = "Shop%d" % i
	# The half-ruined two-storey building, lit inside, with concrete slabs, window frames & scrap patches.
	var b := Props.node(root, Vector3(8, 0, -16))
	Props.tbox(b, Vector3(10, 3.2, 7), Vector3(0, 1.6, 0), Props.CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(b, Vector3(10.3, 0.24, 7.3), Vector3(0, 3.22, 0), Props.CONCRETE_DARK, "concrete")
	Props.tbox(b, Vector3(6, 3.0, 7), Vector3(-2, 4.7, 0), Props.CONCRETE, "concrete", Vector3.ZERO, true)
	Props.tbox(b, Vector3(6.3, 0.24, 7.3), Vector3(-2, 6.24, 0), Props.CONCRETE_DARK, "concrete")
	Props.tbox(b, Vector3(2.2, 1.3, 0.1), Vector3(1.6, 4.5, 3.54), Props.RUST, "corrugated", Vector3(0, 0, -4))
	Props.ruined_wall(b, Vector3(3.5, 3.2, 3.4), 4.0, 2.0, 0, Props.CONCRETE, rng)
	for k in 4:
		var wx := -3.5 + k * 2.2
		Props.box(b, Vector3(1.18, 1.18, 0.12), Vector3(wx, 1.8, 3.49), Props.STEEL_DARK)
		Props.glow(b, Vector3(0.98, 0.98, 0.08), Vector3(wx, 1.8, 3.55), Props.LAMP.darkened(0.15))
	for k in 2:
		var wx := -3.5 + k * 2.2
		Props.box(b, Vector3(1.18, 1.18, 0.12), Vector3(wx, 4.9, 3.49), Props.STEEL_DARK)
		Props.glow(b, Vector3(0.98, 0.98, 0.08), Vector3(wx, 4.9, 3.55), Props.LAMP.darkened(0.25))
	Props.rubble(root, Vector3(12, 3.2, -13), 1.5, 10, rng)
	# The crane: a lattice tower, its arm, a cable and the hanging platform.
	var cr := Props.node(root, Vector3(-1, 0, -12))
	var crane_col := Color(0.62, 0.52, 0.25)
	for corner in [Vector3(-0.7, 0, -0.7), Vector3(0.7, 0, -0.7), Vector3(-0.7, 0, 0.7), Vector3(0.7, 0, 0.7)]:
		Props.box(cr, Vector3(0.18, 16, 0.18), corner + Vector3(0, 8, 0), crane_col)
	for k in 8:
		Props.box(cr, Vector3(1.6, 0.12, 0.12), Vector3(0, 1 + k * 2.0, 0.7), crane_col, Vector3(0, 0, 40 if k % 2 == 0 else -40))
		Props.box(cr, Vector3(0.12, 0.12, 1.6), Vector3(0.7, 2 + k * 2.0, 0), crane_col, Vector3(40 if k % 2 == 0 else -40, 0, 0))
	Props.box(cr, Vector3(14, 0.5, 0.9), Vector3(5.5, 16.2, 0), crane_col)
	Props.box(cr, Vector3(1.6, 1.4, 1.6), Vector3(0, 16.9, 0), crane_col.darkened(0.2))
	Props.box(cr, Vector3(2.5, 1.2, 1.2), Vector3(-2.5, 15.6, 0), Props.CONCRETE_DARK)
	Props.cyl(cr, 0.34, 0.34, 0.7, Vector3(0.0, 16.25, 0.0), Props.STEEL_DARK, Vector3(0, 0, 90), 8)
	Props.box(cr, Vector3(0.06, 9.0, 0.06), Vector3(9.0, 11.5, 0), Props.STEEL_DARK)
	Props.box(cr, Vector3(0.45, 0.32, 0.45), Vector3(9.0, 8.1, 0), Props.STEEL_DARK)
	var plat := Props.node(cr, Vector3(9.0, 7.0, 0))
	plat.name = "Platform"
	Props.box(plat, Vector3(2.6, 0.2, 2.2), Vector3.ZERO, Color(0.4, 0.3, 0.2))
	for s in [-1.0, 1.0]:
		Props.box(plat, Vector3(2.6, 0.08, 0.06), Vector3(0, 0.8, s * 1.1), Props.STEEL)
		Props.box(plat, Vector3(0.06, 0.8, 0.06), Vector3(-1.3, 0.4, s * 1.1), Props.STEEL)
		Props.box(plat, Vector3(0.06, 0.8, 0.06), Vector3(1.3, 0.4, s * 1.1), Props.STEEL)
	Npc.make(plat, {"species": "otter", "outfit": "vest", "hat": "goggles", "cloth": Color(0.4, 0.34, 0.28), "cloth2": Color(0.55, 0.5, 0.42)},
			Vector3(0.3, 0.1, 0), deg_to_rad(80))
	# Townsfolk about the street (a child among them), and a couple
	# standing at the shops.
	var walkers: Array = []
	for i in 6:
		var keep := {"child": true, "tool": "none"} if i == 2 else {"child": false}
		if i == 4:
			keep["tool"] = "basket"
		var who := Npc.make(root, Npc.random_look(400 + i, keep), Vector3(rng.randf_range(-1.5, 2.0), 0, 18 - i * 6.0), 0.0)
		walkers.append(who)
	root.set_meta("walkers", walkers)
	for i in 3:
		Npc.make(root, Npc.random_look(450 + i, {"child": false, "outfit": "apron" if i == 0 else Npc.OUTFITS[(i * 3) % 7]}),
				Vector3(3.0, 0, 13.0 - i * 6.0), deg_to_rad(-90))
	Props.lantern(root, Vector3(-4, 0, 6), 2.6)
	Props.lantern(root, Vector3(-4, 0, -6), 2.6)
	return root


# 5. Two armies charging: foot soldiers, and riders on bikes with lamp-posts
# for lances.
static func armies() -> Node3D:
	var root := Node3D.new()
	root.name = "Armies"
	var rng := _rng(5)
	Props.ground(root, Vector2(140, 80), Color(0.4, 0.37, 0.27))
	Props.grass(root, Vector3(0, 0, 0), Vector2(100, 40), 220, rng)
	for i in 6:
		Props.rubble(root, Vector3(rng.randf_range(-50, 50), 0, rng.randf_range(-30, -12)), 2.5, 12, rng)
	var sides := {
		-1: ["goblin_fighter", "kobold_archer", "goblin_fighter", "ogre_warrior", "kobold_archer", "goblin_fighter"],
		1: ["bandit_arcanist", "orc_shaman", "ogre_warrior", "orc_shaman", "bandit_arcanist", "ogre_warrior"],
	}
	var movers: Array = []
	for side in [-1, 1]:
		var facing := deg_to_rad(-90.0) if side == -1 else deg_to_rad(90.0)  # towards the middle
		var list: Array = sides[side]
		for i in list.size():
			var z := -6.0 + i * 2.4
			var who := Actor.make(root, "res://scenes/characters/%s.tscn" % list[i], Vector3(side * rng.randf_range(40, 44), 0, z), facing)
			movers.append([who, 4.6 + rng.randf_range(-0.3, 0.3)])
		# Riders on bikes with lamp-post lances, out in front.
		for i in 3:
			var bike := Props.node(root, Vector3(side * 54.0, 0, -4.0 + i * 4.5), 90.0 * -side)
			bike.rotation.y = facing
			Props.cyl(bike, 0.42, 0.42, 0.12, Vector3(0, 0.42, -0.75), Color(0.1, 0.1, 0.11), Vector3(0, 0, 90), 10)
			Props.cyl(bike, 0.42, 0.42, 0.12, Vector3(0, 0.42, 0.75), Color(0.1, 0.1, 0.11), Vector3(0, 0, 90), 10)
			Props.box(bike, Vector3(0.12, 0.12, 1.5), Vector3(0, 0.75, 0), Props.RUST, Vector3(-8, 0, 0))
			Props.box(bike, Vector3(0.1, 0.6, 0.1), Vector3(0, 0.75, -0.7), Props.STEEL_DARK, Vector3(20, 0, 0))
			Props.box(bike, Vector3(0.62, 0.06, 0.06), Vector3(0, 1.05, -0.8), Props.STEEL_DARK)
			Props.box(bike, Vector3(0.24, 0.12, 0.52), Vector3(0, 0.88, 0.22), Color(0.2, 0.15, 0.12))
			Props.cyl(bike, 0.1, 0.1, 0.16, Vector3(0, 0.96, -0.86), Props.LAMP.darkened(0.25), Vector3(90, 0, 0), 6)
			Props.cyl(bike, 0.04, 0.05, 0.72, Vector3(-0.16, 0.42, 0.52), Props.STEEL, Vector3(82, 0, 0), 6)
			var rider_scene: String = ["goblin_fighter", "kobold_archer", "goblin_fighter"][i] if side == -1 else ["bandit_arcanist", "orc_shaman", "bandit_arcanist"][i]
			var rider := Actor.make(bike, "res://scenes/characters/%s.tscn" % rider_scene, Vector3(0, 0.55, 0.15), 0.0)
			rider.scale = Vector3.ONE * 0.92
			# The lamp-post: a long pole couched under the arm, its lamp out front.
			Props.cyl(bike, 0.07, 0.09, 4.6, Vector3(0.35, 1.45, -1.6), Props.STEEL_DARK, Vector3(-84, 0, 0), 6)
			Props.box(bike, Vector3(0.35, 0.25, 0.5), Vector3(0.35, 1.7, -3.9), Props.STEEL_DARK)
			Props.glow(bike, Vector3(0.25, 0.12, 0.4), Vector3(0.35, 1.6, -3.9), Props.LAMP.darkened(0.4))
			movers.append([bike, 7.0 + rng.randf_range(-0.4, 0.4)])
	root.set_meta("movers", movers)
	return root


# 6. Three treasure hunters prying open a ruined elevator; one keeps watch.
static func elevator() -> Node3D:
	var root := Node3D.new()
	root.name = "Elevator"
	var rng := _rng(6)
	Props.box(root, Vector3(24, 0.4, 18), Vector3(0, -0.2, 0), Props.CONCRETE_DARK)
	Props.box(root, Vector3(24, 8, 0.6), Vector3(0, 4, -5), Props.CONCRETE)
	Props.ruined_wall(root, Vector3(-10, 0, 0), 10, 6, 90, Props.CONCRETE, rng, false)
	# The elevator: a steel frame, the doors pried a hand apart, the dark shaft.
	var e := Props.node(root, Vector3(0, 0, -4.68))
	Props.box(e, Vector3(3.4, 3.4, 0.3), Vector3(0, 1.7, 0), Props.STEEL_DARK)
	Props.box(e, Vector3(2.6, 2.8, 0.32), Vector3(0, 1.4, 0.02), Color(0.02, 0.02, 0.03))
	var left := Props.box(e, Vector3(1.15, 2.8, 0.12), Vector3(-0.78, 1.4, 0.22), Props.STEEL)
	var right := Props.box(e, Vector3(1.15, 2.8, 0.12), Vector3(0.78, 1.4, 0.22), Props.STEEL)
	left.name = "DoorL"
	right.name = "DoorR"
	Props.box(e, Vector3(1.25, 0.32, 0.12), Vector3(0, 3.1, 0.2), Props.STEEL_DARK)
	Props.glow(e, Vector3(0.5, 0.12, 0.05), Vector3(0, 3.1, 0.27), Color(0.55, 0.2, 0.15))
	# Call button plate on the right jamb and overhead steel lintel beam.
	Props.box(e, Vector3(0.22, 0.38, 0.06), Vector3(1.92, 1.35, 0.18), Props.STEEL_DARK)
	Props.glow(e, Vector3(0.06, 0.06, 0.04), Vector3(1.92, 1.42, 0.22), Color(0.85, 0.45, 0.18))
	Props.box(root, Vector3(24.0, 0.45, 0.55), Vector3(0, 6.2, -3.5), Props.STEEL_DARK)
	# Cables hanging from the broken ceiling, rubble, their lantern.
	for i in 5:
		Props.box(root, Vector3(0.05, rng.randf_range(1.5, 3.5), 0.05), Vector3(rng.randf_range(-6, 6), 6.5, rng.randf_range(-4, 2)), Color(0.1, 0.1, 0.1), Vector3(0, 0, rng.randf_range(-15, 15)))
	Props.rubble(root, Vector3(-5, 0, -2), 3.0, 30, rng)
	Props.rubble(root, Vector3(6, 0, -3), 2.0, 16, rng)
	Props.box(root, Vector3(0.3, 0.4, 0.3), Vector3(2.4, 0.2, -2.6), Color(0.3, 0.22, 0.14))
	Props.glow(root, Vector3(0.2, 0.22, 0.2), Vector3(2.4, 0.55, -2.6), Props.LAMP)
	Props.light(root, Vector3(2.4, 1.0, -2.4), Props.LAMP, 2.2, 9.0)
	# The trio: the same treasure hunters the party meets in the mine. Two
	# work crowbars into the gap and haul the doors apart; they shudder
	# and creep a little wider with each pull.
	var rat := Actor.make(root, "res://scenes/characters/goblin_fighter.tscn", Vector3(-0.85, 0, -3.75), deg_to_rad(-48))
	var arc := Actor.make(root, "res://scenes/characters/bandit_arcanist.tscn", Vector3(0.55, 0, -3.6), deg_to_rad(40))
	var kob := Actor.make(root, "res://scenes/characters/kobold_archer.tscn", Vector3(3.5, 0, -0.5), deg_to_rad(150))
	rat.name = "Ratkin"
	arc.name = "Arcanist"
	Actor.hold(rat, Actor.CROWBAR)
	Actor.hold(arc, Actor.CROWBAR)
	var budge := func():
		if is_instance_valid(left) and left.is_inside_tree():
			_budge(left, right)
	Actor.loop_sequence(rat, Actor.pry(-1.0), 2.3, {0.95: budge})
	Actor.loop_sequence(arc, Actor.pry(1.0), 2.3, {}, 0.12)
	root.set_meta("doors", [left, right])
	root.set_meta("guard", kob)
	return root


static func _bus(parent: Node3D) -> Node3D:
	var bus := Props.node(parent)
	bus.name = "Bus"
	var body := Props.OLIVE
	# Main armoured hull with local-space riveted plate texture so it never swims while driving.
	Props.tbox(bus, Vector3(2.7, 2.25, 9.8), Vector3(0, 2.15, 0.08), body, "hull", Vector3.ZERO, false, true)
	# Sloped armoured nose & roof fairing so the silhouette isn't a plain brick.
	Props.tbox(bus, Vector3(2.62, 1.05, 0.65), Vector3(0, 1.65, -4.92), body.darkened(0.08), "hull", Vector3(16, 0, 0), false, true)
	Props.tbox(bus, Vector3(2.78, 0.22, 10.1), Vector3(0, 3.36, 0), body.darkened(0.22), "metal", Vector3.ZERO, false, true)
	Props.tbox(bus, Vector3(2.35, 0.18, 8.6), Vector3(0, 3.52, 0.35), body.darkened(0.28), "corrugated", Vector3.ZERO, false, true)
	# Framed side windows with recessed dark glass and steel sills.
	for k in 7:
		var wz := -3.9 + float(k) * 1.3
		for s: float in [-1.0, 1.0]:
			if s < 0.0 and absf(wz) < 0.8:
				continue
			Props.box(bus, Vector3(0.08, 0.92, 1.12), Vector3(s * 1.35, 2.6, wz), Props.STEEL_DARK)
			Props.box(bus, Vector3(0.05, 0.76, 0.96), Vector3(s * 1.38, 2.6, wz), Props.WINDOW)
	# Split front windshield with center mullion, radiator grille, headlights & tail-lights.
	Props.box(bus, Vector3(2.44, 1.02, 0.08), Vector3(0, 2.62, -4.96), Props.STEEL_DARK)
	Props.box(bus, Vector3(2.28, 0.86, 0.06), Vector3(0, 2.62, -5.00), Props.WINDOW)
	Props.box(bus, Vector3(0.10, 0.96, 0.10), Vector3(0, 2.62, -5.01), body.darkened(0.2))
	Props.box(bus, Vector3(1.25, 0.42, 0.10), Vector3(0, 1.58, -5.12), Color(0.14, 0.14, 0.15))
	for sx: float in [-0.9, 0.9]:
		Props.box(bus, Vector3(0.42, 0.26, 0.08), Vector3(sx, 1.6, -5.06), Props.STEEL_DARK)
		Props.glow(bus, Vector3(0.32, 0.18, 0.05), Vector3(sx, 1.6, -5.11), Props.LAMP)
		Props.box(bus, Vector3(0.28, 0.18, 0.06), Vector3(sx, 1.55, 5.00), Color(0.55, 0.16, 0.14))
		# Side mirrors on front struts.
		Props.box(bus, Vector3(0.22, 0.04, 0.04), Vector3(sx * 1.62, 2.7, -4.7), Props.STEEL_DARK)
		Props.box(bus, Vector3(0.08, 0.34, 0.14), Vector3(sx * 1.72, 2.58, -4.7), Props.STEEL_DARK)
	# Side entry door (middle of left side) with frame & grab handle.
	Props.box(bus, Vector3(0.09, 2.02, 1.12), Vector3(-1.36, 2.05, 0.0), Props.STEEL_DARK)
	Props.box(bus, Vector3(0.06, 1.88, 0.98), Vector3(-1.39, 2.05, 0.0), Color(0.1, 0.09, 0.08))
	# Rear hatch door.
	Props.tbox(bus, Vector3(1.1, 1.8, 0.08), Vector3(0, 2.0, 4.99), body.darkened(0.18), "hull", Vector3.ZERO, false, true)
	# Bolted side armour skirts, heavy front bumper with tow shackles, exhaust stack & roof rack gear.
	Props.tbox(bus, Vector3(2.84, 0.72, 3.2), Vector3(0, 1.45, -3.0), body.darkened(0.12), "rust", Vector3.ZERO, false, true)
	Props.tbox(bus, Vector3(2.86, 0.26, 0.36), Vector3(0, 1.12, -5.22), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
	Props.cyl(bus, 0.09, 0.09, 2.2, Vector3(1.42, 2.75, 4.4), Props.STEEL_DARK, Vector3.ZERO, 6)
	for rs: float in [-1.0, 1.0]:
		Props.box(bus, Vector3(0.08, 0.16, 7.6), Vector3(rs * 1.18, 3.62, 0.6), Props.STEEL_DARK)
	Props.tbox(bus, Vector3(1.6, 0.3, 3.0), Vector3(0, 3.74, 1.5), Color(0.15, 0.15, 0.16), "metal", Vector3.ZERO, false, true)
	Props.tbox(bus, Vector3(1.4, 0.42, 1.6), Vector3(0, 3.78, -1.4), Props.CLOTH.darkened(0.1), "cloth", Vector3.ZERO, false, true)
	# The treads: armoured track skirts, track blocks, plates, and road wheels with hubs.
	for s: float in [-1.0, 1.0]:
		Props.tbox(bus, Vector3(0.76, 0.26, 9.7), Vector3(s * 1.12, 1.04, 0), body.darkened(0.24), "hull", Vector3.ZERO, false, true)
		Props.tbox(bus, Vector3(0.7, 0.96, 9.6), Vector3(s * 1.1, 0.48, 0), Color(0.13, 0.13, 0.14), "metal", Vector3.ZERO, false, true)
		for k in 16:
			Props.box(bus, Vector3(0.74, 0.08, 0.32), Vector3(s * 1.1, 1.00, -4.6 + float(k) * 0.62), Color(0.2, 0.2, 0.21))
		for k in 5:
			var wz := -3.6 + float(k) * 1.8
			Props.cyl(bus, 0.35, 0.35, 0.72, Vector3(s * 1.1, 0.5, wz), Props.STEEL_DARK, Vector3(0, 0, 90), 8)
			Props.cyl(bus, 0.15, 0.15, 0.76, Vector3(s * 1.1, 0.5, wz), Props.STEEL, Vector3(0, 0, 90), 6)
	return bus

# 7. The tread bus on a broken highway.
static func highway() -> Node3D:
	var root := Node3D.new()
	root.name = "Highway"
	var rng := _rng(7)
	Props.ground(root, Vector2(200, 200), Props.GRASS_DARK, -6.0)
	Props.grass(root, Vector3(20, -6, 0), Vector2(40, 120), 200, rng)
	# The raised road on pillars, slabs missing, rails bent.
	Props.road(root, Vector3(0, 0, 70), 150, 9.0, rng, 0.06)
	for i in 10:
		var z := 60.0 - i * 14.0
		Props.box(root, Vector3(1.6, 6.0, 1.6), Vector3(-2.5, -3.1, z), Props.CONCRETE_DARK)
		Props.box(root, Vector3(1.6, 6.0, 1.6), Vector3(2.5, -3.1, z), Props.CONCRETE_DARK)
		Props.box(root, Vector3(7.4, 0.55, 1.9), Vector3(0.0, -0.32, z), Props.CONCRETE)
	# Leaning old highway sign gantry.
	var gantry := Props.node(root, Vector3(0, 0, 12.0), 0)
	gantry.rotation_degrees = Vector3(0, 0, -4.5)
	for gs: float in [-4.8, 4.8]:
		Props.box(gantry, Vector3(0.28, 6.2, 0.28), Vector3(gs, 3.1, 0), Props.RUST_DARK)
	Props.box(gantry, Vector3(10.0, 0.35, 0.28), Vector3(0, 5.9, 0), Props.RUST_DARK)
	Props.box(gantry, Vector3(4.2, 1.25, 0.1), Vector3(-1.4, 5.65, 0.18), Color(0.22, 0.34, 0.26))
	for i in 30:
		if rng.randf() < 0.3:
			continue
		var z := 68.0 - i * 5.0
		Props.box(root, Vector3(0.15, 0.6, 4.6), Vector3(4.6, 0.4, z), Props.STEEL, Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-15, 15)))
	for i in 4:
		Props.car(root, Vector3(-3.0 + rng.randf_range(-0.5, 0.5), 0.1, 40 - i * 30.0), rng.randf_range(-30, 30), Props.RUST, rng)
	var bus := _bus(root)
	bus.position = Vector3(0, 0.1, 55)
	return root


# 8. Inside the bus: soldiers on the benches, and at the back, Wyr and the
# two soldiers who go with them.
## Inside the bus: seats (on the benches, facing the aisle) and standing
## spots (by the grab poles, [position, facing]).
const POLES := [-3.4, -1.0, 1.4]
## The way out: a door in the middle of the left side.
const DOOR_Z := 0.0
const DOOR_OUT := Vector3(-1.35, 0, 0.0)
const SEATED := [Vector3(-1.02, 0, -4.4), Vector3(-1.02, 0, -3.3), Vector3(-1.02, 0, -2.2), Vector3(-1.02, 0, -1.1),
		Vector3(-1.02, 0, 1.1), Vector3(-1.02, 0, 2.2), Vector3(1.02, 0, -4.4), Vector3(1.02, 0, -2.3),
		Vector3(1.02, 0, 0.2), Vector3(1.02, 0, 2.2)]
const STANDING := [[Vector3(0.6, 0, -3.1), 0.0], [Vector3(0.6, 0, -0.7), PI], [Vector3(0.6, 0, 1.1), 0.0]]


## A hand strap hanging from a bar under the roof, where a standing
## soldier's raised right hand is (Thiago, 23 Nov: holding on to something).
static func _strap(root: Node3D, at: Vector3, yaw: float, soldier: Combatant = null) -> void:
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var hand := at + right * 0.34 + Vector3(0, 0, -0.02 if yaw == 0.0 else 0.02)
	Props.box(root, Vector3(0.05, 0.05, 1.2), Vector3(hand.x, 2.36, hand.z), Props.STEEL)
	# The strap hangs from the bar down to wherever this soldier's fist
	# really is (they're not all the same height; a fixed strap left the
	# shorter ones reaching for air. Thiago, 23 Nov).
	var strap := Props.node(root, Vector3(hand.x, 0, hand.z))
	var grip := 2.08
	var dark := Color(0.2, 0.18, 0.16)
	var band := Props.box(strap, Vector3(0.025, 1.0, 0.025), Vector3.ZERO, dark)
	Props.box(strap, Vector3(0.12, 0.03, 0.04), Vector3(0, 0, 0), dark).name = "Loop"
	Props.box(strap, Vector3(0.03, 0.1, 0.04), Vector3(-0.05, 0.04, 0), dark).name = "SideL"
	Props.box(strap, Vector3(0.03, 0.1, 0.04), Vector3(0.05, 0.04, 0), dark).name = "SideR"
	var place := func(top: float):
		# The loop's bar sits in the fist, a little under its top.
		var y := clampf(top - 0.07, 1.2, 2.2)
		strap.position.y = y
		band.position.y = (2.36 - y) * 0.5
		band.scale.y = 2.36 - y
		if is_instance_valid(soldier):
			var arm := soldier.find_child("ArmR", true, false) as Node3D
			if arm:
				var fist := _fist(arm, root)
				strap.position.x = fist.x
				strap.position.z = fist.z
	place.call(grip)
	if soldier:
		var measure := func():
			for f in 3:
				if not soldier.is_inside_tree():
					return
				await soldier.get_tree().process_frame
			var arm := soldier.find_child("ArmR", true, false) as Node3D
			if arm:
				place.call(_fist(arm, root).y)
		var go := func():
			if soldier.is_inside_tree():
				measure.call()
			else:
				soldier.tree_entered.connect(measure, CONNECT_ONE_SHOT)
		Actor._when_ready(soldier, go)


## The top of a raised arm (its fist), in the given node's space.
static func _fist(arm: Node3D, space: Node3D) -> Vector3:
	var best := Vector3(0, -99, 0)
	for m in arm.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var box: AABB = mi.global_transform * mi.get_aabb()
		if box.end.y > best.y:
			best = Vector3(box.get_center().x, box.end.y, box.get_center().z)
	return space.to_local(best)


static func bus_inside() -> Node3D:
	var root := Node3D.new()
	root.name = "BusInside"
	var rng := _rng(8)
	var hull := Color(0.3, 0.31, 0.24)
	# Local-space textured floor, ceiling, walls, and structural ribs (sway-safe!).
	Props.tbox(root, Vector3(2.8, 0.2, 11.0), Vector3(0, -0.1, 0), Color(0.24, 0.22, 0.19), "metal", Vector3.ZERO, false, true)
	Props.tbox(root, Vector3(2.8, 0.2, 11.0), Vector3(0, 2.5, 0), hull.darkened(0.25), "hull", Vector3.ZERO, false, true)
	# Structural hull ribs arching across walls and ceiling every 1.3 m.
	for r_k in 8:
		var rz := -4.65 + float(r_k) * 1.3
		Props.box(root, Vector3(2.76, 0.09, 0.10), Vector3(0, 2.38, rz), hull.darkened(0.32))
		for s: float in [-1.0, 1.0]:
			if s < 0.0 and absf(rz - DOOR_Z) < 0.7:
				continue
			Props.box(root, Vector3(0.08, 2.38, 0.10), Vector3(s * 1.38, 1.2, rz), hull.darkened(0.28))
	# Rear bulkhead wall & front cab header (leaving aisle clear for the Captain).
	Props.tbox(root, Vector3(2.8, 2.5, 0.16), Vector3(0, 1.25, 5.45), hull.darkened(0.15), "hull", Vector3.ZERO, false, true)
	Props.box(root, Vector3(1.5, 0.72, 0.06), Vector3(0, 1.65, 5.36), Props.STEEL_DARK)
	Props.glow(root, Vector3(1.36, 0.58, 0.04), Vector3(0, 1.65, 5.34), Color(0.52, 0.56, 0.52))
	for s: float in [-1.0, 1.0]:
		Props.tbox(root, Vector3(0.2, 2.6, 11.0), Vector3(s * 1.5, 1.2, 0), hull, "hull", Vector3.ZERO, false, true)
		# Lower bolted kick-plate & upper luggage rail.
		Props.tbox(root, Vector3(0.04, 0.55, 10.6), Vector3(s * 1.39, 0.28, 0), hull.darkened(0.22), "metal", Vector3.ZERO, false, true)
		Props.box(root, Vector3(0.05, 0.05, 10.4), Vector3(s * 1.34, 2.15, 0), Props.STEEL_DARK)
		for k in 7:
			var wz := -4.0 + k * 1.3
			if s < 0.0 and absf(wz - DOOR_Z) < 0.8:
				continue  # the door's there
			Props.box(root, Vector3(0.08, 0.88, 1.08), Vector3(s * 1.38, 1.6, wz), hull.darkened(0.34))
			Props.glow(root, Vector3(0.05, 0.74, 0.94), Vector3(s * 1.36, 1.6, wz), Color(0.56, 0.6, 0.56))
		# Wooden slat benches with steel frames and backrest planks.
		var bench_col := Color(0.34, 0.25, 0.16)
		if s > 0.0:
			Props.tbox(root, Vector3(0.62, 0.10, 7.4), Vector3(s * 1.05, 0.42, -1.0), bench_col, "wood", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.56, 0.34, 7.3), Vector3(s * 1.08, 0.20, -1.0), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.06, 0.34, 7.3), Vector3(s * 1.34, 0.82, -1.0), bench_col.darkened(0.1), "wood", Vector3.ZERO, false, true)
		else:
			Props.tbox(root, Vector3(0.62, 0.10, 4.15), Vector3(s * 1.05, 0.42, -2.625), bench_col, "wood", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.56, 0.34, 4.08), Vector3(s * 1.08, 0.20, -2.625), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.06, 0.34, 4.08), Vector3(s * 1.34, 0.82, -2.625), bench_col.darkened(0.1), "wood", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.62, 0.10, 2.15), Vector3(s * 1.05, 0.42, 1.625), bench_col, "wood", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.56, 0.34, 2.08), Vector3(s * 1.08, 0.20, 1.625), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
			Props.tbox(root, Vector3(0.06, 0.34, 2.08), Vector3(s * 1.34, 0.82, 1.625), bench_col.darkened(0.1), "wood", Vector3.ZERO, false, true)
	# The door in the middle of the left side: open, daylight outside.
	Props.glow(root, Vector3(0.06, 2.1, 1.0), Vector3(-1.39, 1.05, DOOR_Z), Color(0.82, 0.84, 0.78))
	for dz in [-0.55, 0.55]:
		Props.box(root, Vector3(0.12, 2.2, 0.1), Vector3(-1.36, 1.1, DOOR_Z + dz), hull.darkened(0.3))
	Props.box(root, Vector3(0.12, 0.1, 1.2), Vector3(-1.36, 2.2, DOOR_Z), hull.darkened(0.3))
	# Grab poles down the right of the aisle, overhead ceiling rail, and dim ceiling lamps.
	for z: float in POLES:
		Props.cyl(root, 0.04, 0.04, 2.42, Vector3(0.62, 1.21, z), Props.STEEL, Vector3.ZERO, 6)
	Props.box(root, Vector3(0.04, 0.04, 9.6), Vector3(0.62, 2.38, 0.0), Props.STEEL)
	for lz: float in [-3.2, 0.4, 3.6]:
		Props.box(root, Vector3(0.55, 0.06, 0.24), Vector3(0, 2.38, lz), Props.STEEL_DARK)
		Props.glow(root, Vector3(0.42, 0.04, 0.16), Vector3(0, 2.35, lz), Color(0.95, 0.88, 0.72))
	# The soldiers: most seated on the benches facing the aisle, a few
	# standing by the poles holding on. The aisle stays clear (x -0.45 to
	# 0.3) for the Captain and for everyone getting off.
	var extras: Array[Combatant] = []
	var i := 0
	for spot in SEATED:
		var at: Vector3 = spot
		var k := Npc.make(root, Npc.soldier_look(50 + i), at, deg_to_rad(-90.0) if at.x < 0 else deg_to_rad(90.0))
		k.name = "Soldier%d" % i
		Actor.sit(k)
		extras.append(k)
		i += 1
	for spot in STANDING:
		var k := Npc.make(root, Npc.soldier_look(50 + i), spot[0], spot[1])
		k.name = "Soldier%d" % i
		Actor.hold_pole(k)
		_strap(root, spot[0], spot[1], k)
		extras.append(k)
		i += 1
	root.set_meta("extras", extras)
	# At the back: Wyr, Albert and Merlowe.
	var wyr := Actor.make(root, "res://scenes/characters/knight.tscn", Vector3(0, 0, 3.6), 0.0)
	var albert := Npc.make(root, Cast.ALBERT, Vector3(-0.85, 0, 4.2), deg_to_rad(30))
	var merlowe := Npc.make(root, Cast.MERLOWE, Vector3(0.85, 0, 4.1), deg_to_rad(-30))
	wyr.name = "Wyr"
	Actor.sheathe(wyr)  # a crowded bus: nobody wants a sword in the eye
	albert.name = "Albert"
	merlowe.name = "Merlowe"
	# The Captain, out of sight at the front until he steps in.
	var captain := Npc.make(root, Cast.CAPTAIN, Vector3(-0.08, 0, -5.2), PI)
	captain.name = "Captain"
	captain.visible = false
	Props.light(root, Vector3(0, 2.2, 0), Color(0.9, 0.85, 0.75), 0.8, 8.0)
	Props.light(root, Vector3(0, 2.2, 3.8), Color(0.9, 0.85, 0.75), 0.8, 5.0)
	return root


# --- Little effects ----------------------------------------------------------

## A puff of grit where a pickaxe lands.
static func _puff(parent: Node3D, at: Vector3, color: Color, count: int) -> void:
	for i in count:
		var bit := Props.box(parent, Vector3(0.08, 0.08, 0.08), at, color.lightened(randf() * 0.2), Vector3(randf() * 90, randf() * 90, 0))
		var to := at + Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 0.6), randf_range(-0.4, 0.4))
		var t := bit.create_tween()
		t.tween_property(bit, "position", to, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(bit, "position:y", 0.07, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)  # (resting just above the ground, not in it: no flicker)
		t.tween_property(bit, "scale", Vector3.ZERO, 0.4)
		t.tween_callback(bit.queue_free)


## A shovelful of dirt thrown in an arc onto a heap.
static func _toss(parent: Node3D, from: Vector3, to: Vector3) -> void:
	for i in 6:
		var bit := Props.box(parent, Vector3(0.1, 0.07, 0.1), from, Props.DIRT.darkened(randf() * 0.2), Vector3(0, randf() * 90, 0))
		var land := to + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		var mid := from.lerp(land, 0.5) + Vector3(0, 1.0, 0)
		var t := bit.create_tween()
		t.tween_method(func(k: float):
			bit.position = from.lerp(mid, k).lerp(mid.lerp(land, k), k), 0.0, 1.0, 0.55 + randf() * 0.15)
		t.tween_interval(1.2)
		t.tween_property(bit, "scale", Vector3.ZERO, 0.4)
		t.tween_callback(bit.queue_free)


## The elevator doors shudder under the crowbars and give a little (never
## all the way).
static func _budge(left: Node3D, right: Node3D) -> void:
	var gap := right.position.x - left.position.x
	var wider := minf(gap + 0.035, 1.56 + 0.32)  # closed: 1.56 apart
	for door in [left, right]:
		var base := -wider / 2.0 if door == left else wider / 2.0
		var t: Tween = (door as Node3D).create_tween()
		t.tween_property(door, "position:x", base + (0.025 if door == left else -0.025), 0.06)
		t.tween_property(door, "position:x", base - (0.02 if door == left else -0.02), 0.06)
		t.tween_property(door, "position:x", base, 0.08)
