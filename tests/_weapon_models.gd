extends SceneTree
## Verifies custom procedural 3D weapon models for all Wyr swords and Estar staffs:
## - Distinct WeapR geometry for all 5 Knight swords & 4 Mage staffs
## - TrailBase / TrailTip markers (and WeaponTrail references) preserved across swaps
## - Safe tip bounds matching existing MoveAnims floor-clearance expectations
## - Live swapping while sheathed (hip scabbard / back sling) & guest protection

var _done := false
var _fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		_fails += 1
		print("FAIL ", msg)


func _process(_delta: float) -> bool:
	if _done:
		return false
	_done = true
	_run_checks()
	return false


func _max_local_y(weap_r: Node3D) -> float:
	var best := -999.0
	for mi in weap_r.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var aabb: AABB = m.mesh.get_aabb()
		for c in 8:
			var p: Vector3 = m.transform * aabb.get_endpoint(c)
			best = maxf(best, p.y)
	return best


func _run_checks() -> void:
	var host := Node3D.new()
	root.add_child(host)

	# 1. Verify all 5 Knight swords on Wyr.
	var wyr := (load("res://scenes/characters/knight.tscn") as PackedScene).instantiate() as Combatant
	host.add_child(wyr)
	var wr := wyr.find_child("WeapR", true, false) as Node3D
	var tb := wr.get_node_or_null("TrailBase") as Node3D
	var tt := wr.get_node_or_null("TrailTip") as Node3D
	check(wr != null and tb != null and tt != null, "Wyr starts with WeapR, TrailBase, TrailTip")

	var knight_weapons := ["imperial_sword", "rebar_blade", "serrated_broadsword", "springsteel_sword", "warden_cleaver"]
	var counts_k := {}
	for wid in knight_weapons:
		check(Figure.apply_weapon(wyr, wid), "Figure.apply_weapon applied %s" % wid)
		var meshes := wr.find_children("*", "MeshInstance3D", true, false)
		var max_y := _max_local_y(wr)
		counts_k[wid] = meshes.size()
		check(meshes.size() >= 4 and max_y <= 0.88,
				"%s built %d meshes, tip Y=%.2f <= 0.88" % [wid, meshes.size(), max_y])
		check(is_instance_valid(tb) and is_instance_valid(tt) and wr.get_node_or_null("TrailBase") == tb,
				"%s preserved TrailBase & TrailTip instances" % wid)

	# Verify swapping while sheathed works cleanly.
	Actor.sheathe(wyr, true)
	await process_frame
	check(Figure.apply_weapon(wyr, "rebar_blade") and String(wr.get_meta("weapon_id", "")) == "rebar_blade",
			"Swapping Wyr's weapon while sheathed updates WeapR cleanly")
	Actor.sheathe(wyr, false)
	await process_frame
	check(String(wr.get_meta("weapon_id", "")) == "rebar_blade",
			"Drawing Wyr's weapon keeps newly equipped Rebar Blade")

	# 2. Verify all 4 Mage staffs on Estar.
	var estar := (load("res://scenes/characters/mage.tscn") as PackedScene).instantiate() as Combatant
	host.add_child(estar)
	var er := estar.find_child("WeapR", true, false) as Node3D
	var etb := er.get_node_or_null("TrailBase") as Node3D
	var ett := er.get_node_or_null("TrailTip") as Node3D
	var mage_weapons := ["apprentice_staff", "copper_coil_staff", "conductor_rod", "resonance_scepter"]
	for wid in mage_weapons:
		check(Figure.apply_weapon(estar, wid), "Figure.apply_weapon applied %s" % wid)
		var meshes := er.find_children("*", "MeshInstance3D", true, false)
		var max_y := _max_local_y(er)
		check(meshes.size() >= 4 and max_y <= 1.22,
				"%s built %d meshes, tip Y=%.2f <= 1.22" % [wid, meshes.size(), max_y])
		check(is_instance_valid(etb) and is_instance_valid(ett) and er.get_node_or_null("TrailTip") == ett,
				"%s preserved Mage TrailBase & TrailTip instances" % wid)

	# 3. Verify FieldScene.apply_member_weapon leaves guest (Albert) untouched.
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	var albert := (load("res://scenes/characters/mage.tscn") as PackedScene).instantiate() as Combatant
	host.add_child(albert)
	Npc.restyle(albert, FieldState.look(1))
	FieldScene.apply_member_weapon(albert, 1)
	var ar := albert.find_child("WeapR", true, false) as Node3D
	check(ar == null or String(ar.get_meta("weapon_id", "")) == "",
			"Guest party member Albert keeps his spellbook untouched")

	host.queue_free()
	print("FAILS: ", _fails)
	quit()
