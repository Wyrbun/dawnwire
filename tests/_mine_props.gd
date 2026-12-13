extends SceneTree
# The Coal Mines' props sit on something (Thiago, 6 Dec): a crate up off
# the floor stands on another crate; the rocks at the foot of the walls are
# sunk into the wall a little, never standing off it.
var fails := 0
func check(c, l):
	print(("OK   " if c else "FAIL ") + l)
	if not c: fails += 1

func _initialize():
	_run.call_deferred()

func _run():
	for name in ["mine_cave", "mine_passage", "mine_tunnel"]:
		for seed_try in 3:
			var room := (load("res://scenes/field/rooms/%s.tscn" % name) as PackedScene).instantiate() as Node3D
			root.add_child(room)
			await process_frame
			var crates: Array = room.find_children("Crate*", "", true, false)
			var floating: Array = []
			for c in crates:
				var p := (c as Node3D).global_position
				if p.y < 0.05:
					continue
				var under := crates.any(func(o): return o != c and absf((o as Node3D).global_position.y - (p.y - 0.8)) < 0.05 and Vector2((o as Node3D).global_position.x - p.x, (o as Node3D).global_position.z - p.z).length() < 0.35)
				if not under:
					floating.append(p)
			var off_wall: Array = []
			for r in room.find_children("WallRock*", "", true, false):
				var wall := r.get_parent() as CSGBox3D
				var out: Vector3 = wall.get_meta("out", Vector3.ZERO)
				var face := wall.global_position - out * (wall.size.z / 2.0)
				var half := (r as MeshInstance3D).get_aabb().size.x * absf((r as Node3D).scale.x) * 0.5
				# How far its back is from the wall's face (> 0: standing off it).
				var back_gap := ((r as Node3D).global_position - face).dot(-out) - half
				if back_gap > 0.0:
					off_wall.append(back_gap)
			if seed_try == 0 or not floating.is_empty() or not off_wall.is_empty():
				check(floating.is_empty(), "%s: no crate hanging in the air (%d crates)" % [name, crates.size()])
				check(off_wall.is_empty(), "%s: every rock at a wall's foot is in the wall %s" % [name, off_wall])
			room.queue_free()
			await process_frame
	print("FAILS: %d" % fails)
	quit()
