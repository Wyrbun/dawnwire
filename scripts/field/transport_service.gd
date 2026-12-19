class_name TransportService
extends RefCounted
## Geldast Transport fast-travel system: whenever a dungeon is cleared and a
## new town is reached, a smaller salvaged tracked Frontier Crawler arrives
## there and adds that town to the route network, letting the party fast-travel
## with boarding, departure, and arrival animations.
##
## To add a future town, append one dictionary to TOWNS below and call
## spawn_stop() + play_arrival_if_pending() from that town's decor script.

const FLAG := "transport_unlocked"

const TOWNS := [
	{
		"id": "geldast",
		"name": "Geldast Town",
		"room": "res://scenes/field/rooms/geldast_town.tscn",
		"entry": "from_transport",
		"flag": "geldast_audience",
	},
	{
		"id": "hallingbough",
		"name": "Hallingbough Village",
		"room": "res://scenes/field/rooms/hallingbough_village.tscn",
		"entry": "from_transport",
		"flag": "transport_unlocked",
	},
	{
		"id": "eremerth",
		"name": "Eremerth Border Road",
		"room": "res://scenes/field/rooms/forest_border_gate.tscn",
		"entry": "from_transport",
		"flag": "won_forest_tahba",
	},
]

const DRIVER_LOOK := {
	"species": "dog", "outfit": "tunic", "build": "stout", "height": 1.04, "hat": "none",
	"cloth": Npc.KINGDOM_BLUE, "cloth2": Npc.KINGDOM_DARK,
	"fur": Color(0.54, 0.42, 0.30), "light": Color(0.84, 0.78, 0.68),
}

## Palette for the smaller salvaged Frontier Crawler (distinct from the huge
## olive troop bus in the Prologue).
const HULL_BLUE := Color(0.25, 0.36, 0.48)
const HULL_PATCH := Color(0.52, 0.30, 0.18)
const TARP_OCHRE := Color(0.64, 0.50, 0.24)
const TREAD_DARK := Color(0.14, 0.14, 0.16)

## Set right before f.go_to() when departing via Transport so the destination
## town plays the crawler arrival & disembark animation in field_enter().
static var pending_arrival := ""


static func unlocked_towns() -> Array:
	var out: Array = []
	for t in TOWNS:
		var req := String(t.get("flag", ""))
		if req == "" or FieldState.flag(req):
			out.append(t)
	return out


## Builds the smaller salvaged tracked Frontier Crawler (~5.4 m long, nose -Z,
## boarding door on the left -X side). All textured parts use local-space UVs
## so textures never swim while driving.
static func build_crawler(parent: Node3D) -> Node3D:
	var v := Props.node(parent)
	v.name = "FrontierCrawler"

	# --- Twin Caterpillar Treads (left & right, per Aurora's request) ---
	for s: float in [-1.0, 1.0]:
		var tx := s * 1.16
		# Lower & upper rubber/steel track runs.
		Props.tbox(v, Vector3(0.46, 0.14, 4.45), Vector3(tx, 0.08, 0.05), TREAD_DARK, "metal", Vector3.ZERO, false, true)
		Props.tbox(v, Vector3(0.46, 0.14, 4.25), Vector3(tx, 0.80, 0.05), TREAD_DARK, "metal", Vector3.ZERO, false, true)
		# Angled front & rear track ramps.
		Props.box(v, Vector3(0.46, 0.14, 0.62), Vector3(tx, 0.44, -2.28), TREAD_DARK, Vector3(48, 0, 0))
		Props.box(v, Vector3(0.46, 0.14, 0.62), Vector3(tx, 0.44, 2.38), TREAD_DARK, Vector3(-48, 0, 0))
		# Visible ribbed cleats along the upper & lower treads.
		for ci in 9:
			var cz := -1.85 + float(ci) * 0.47
			Props.box(v, Vector3(0.50, 0.05, 0.10), Vector3(tx, 0.88, cz), Props.STEEL_DARK)
			Props.box(v, Vector3(0.50, 0.05, 0.10), Vector3(tx, 0.03, cz), Props.STEEL_DARK)
		# Armored track suspension beam & 4 chunky road wheels + front/rear sprockets.
		Props.tbox(v, Vector3(0.32, 0.34, 4.10), Vector3(tx * 0.94, 0.46, 0.05), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
		for wz: float in [-1.55, -0.52, 0.52, 1.55]:
			Props.tcyl(v, 0.32, 0.32, 0.40, Vector3(tx, 0.44, wz), Props.STEEL, "metal", Vector3(0, 0, 90), 8, true)
			Props.cyl(v, 0.14, 0.14, 0.44, Vector3(tx, 0.44, wz), Props.RUST_DARK, Vector3(0, 0, 90), 6)
		for sz: float in [-2.18, 2.28]:
			Props.tcyl(v, 0.26, 0.26, 0.42, Vector3(tx, 0.56, sz), Props.STEEL_DARK.lightened(0.08), "metal", Vector3(0, 0, 90), 8, true)
		# Bolted corrugated steel mudguard/skirt above the treads.
		Props.tbox(v, Vector3(0.52, 0.12, 4.65), Vector3(tx, 1.00, 0.05), Props.STEEL_DARK, "corrugated", Vector3.ZERO, false, true)

	# --- Chassis & Salvaged Main Cabin ---
	Props.tbox(v, Vector3(2.15, 0.38, 4.95), Vector3(0.0, 0.86, 0.05), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
	# Main Royal Slate-Blue armored passenger box.
	Props.tbox(v, Vector3(2.18, 1.55, 3.65), Vector3(0.0, 1.80, 0.58), HULL_BLUE, "hull", Vector3.ZERO, false, true)
	# Salvaged rust-orange corrugated hood & bolted patch panels for the frontier scrap look.
	Props.tbox(v, Vector3(2.04, 0.88, 1.38), Vector3(0.0, 1.44, -1.92), HULL_PATCH, "corrugated", Vector3(10, 0, 0), false, true)
	Props.tbox(v, Vector3(0.08, 0.72, 1.45), Vector3(1.11, 1.48, 1.15), Props.RUST, "corrugated", Vector3.ZERO, false, true)
	Props.tbox(v, Vector3(0.08, 0.58, 1.10), Vector3(-1.11, 1.42, 1.55), TARP_OCHRE.darkened(0.15), "hull", Vector3.ZERO, false, true)
	# Sloped cab nose windshield + center mullion + armored roof cap.
	Props.tbox(v, Vector3(2.12, 0.78, 0.14), Vector3(0.0, 2.15, -1.26), HULL_BLUE.darkened(0.12), "hull", Vector3(-12, 0, 0), false, true)
	Props.box(v, Vector3(1.86, 0.60, 0.08), Vector3(0.0, 2.16, -1.32), Props.WINDOW, Vector3(-12, 0, 0))
	Props.box(v, Vector3(0.09, 0.64, 0.10), Vector3(0.0, 2.16, -1.34), Props.STEEL_DARK, Vector3(-12, 0, 0))
	Props.tbox(v, Vector3(2.26, 0.14, 3.78), Vector3(0.0, 2.62, 0.55), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)

	# --- Salvaged Roof Rack, Rolled Canvas Tarp & Supply Crates ---
	for rz: float in [-0.75, 0.55, 1.85]:
		Props.box(v, Vector3(2.05, 0.06, 0.08), Vector3(0.0, 2.74, rz), Props.STEEL_DARK)
	for rx: float in [-0.98, 0.98]:
		Props.box(v, Vector3(0.07, 0.18, 2.68), Vector3(rx, 2.80, 0.55), Props.STEEL_DARK)
	Props.tbox(v, Vector3(0.88, 0.52, 0.92), Vector3(-0.38, 2.96, 1.20), Props.CLOTH.darkened(0.15), "wood", Vector3(0, 6, 0), false, true)
	Props.tbox(v, Vector3(0.76, 0.42, 0.78), Vector3(0.46, 2.91, 1.32), Props.RUST_DARK, "wood", Vector3(0, -10, 0), false, true)
	Props.tcyl(v, 0.24, 0.24, 1.78, Vector3(0.0, 2.92, -0.10), TARP_OCHRE, "cloth", Vector3(0, 0, 90), 8, true)
	# Brass roof spotlight mounted above the cab.
	Props.cyl(v, 0.14, 0.16, 0.22, Vector3(-0.62, 2.80, -1.05), TARP_OCHRE.darkened(0.22), Vector3(90, 0, 0), 8)
	Props.glow(v, Vector3(0.20, 0.20, 0.05), Vector3(-0.62, 2.80, -1.17), Props.LAMP)

	# --- Front Bumper, Tow Hooks, Grille, Headlights & Rear Exhaust ---
	Props.tbox(v, Vector3(2.44, 0.26, 0.30), Vector3(0.0, 1.02, -2.64), Props.STEEL_DARK, "metal", Vector3.ZERO, false, true)
	Props.box(v, Vector3(1.10, 0.42, 0.10), Vector3(0.0, 1.36, -2.62), Color(0.12, 0.13, 0.15))
	for sx: float in [-0.78, 0.78]:
		Props.cyl(v, 0.16, 0.16, 0.14, Vector3(sx, 1.40, -2.60), Props.STEEL_DARK, Vector3(90, 0, 0), 8)
		Props.glow(v, Vector3(0.22, 0.22, 0.05), Vector3(sx, 1.40, -2.67), Props.LAMP)
		Props.box(v, Vector3(0.24, 0.14, 0.06), Vector3(sx, 1.24, 2.42), Color(0.65, 0.18, 0.14))
	# Vertical salvaged exhaust smokestack on the right flank.
	Props.tcyl(v, 0.09, 0.11, 2.15, Vector3(1.20, 2.08, -0.82), Props.RUST_DARK, "rust", Vector3.ZERO, 6, true)
	Props.cyl(v, 0.11, 0.09, 0.24, Vector3(1.24, 3.16, -0.82), Props.STEEL_DARK, Vector3(0, 0, -22), 6)

	# --- Side Windows & Left-Side Boarding Door (x = -1.10, z = -0.10) ---
	for wz: float in [0.95, 1.85]:
		for s: float in [-1.0, 1.0]:
			Props.box(v, Vector3(0.08, 0.62, 0.74), Vector3(s * 1.10, 2.10, wz), Props.STEEL_DARK)
			Props.box(v, Vector3(0.05, 0.48, 0.60), Vector3(s * 1.13, 2.10, wz), Props.WINDOW)
	Props.box(v, Vector3(0.08, 0.62, 0.74), Vector3(1.10, 2.10, -0.10), Props.STEEL_DARK)
	Props.box(v, Vector3(0.05, 0.48, 0.60), Vector3(1.13, 2.10, -0.10), Props.WINDOW)
	# Left-side boarding door with dark threshold & iron drop-step.
	Props.box(v, Vector3(0.08, 1.48, 0.96), Vector3(-1.10, 1.76, -0.10), Props.STEEL_DARK)
	Props.box(v, Vector3(0.05, 1.34, 0.82), Vector3(-1.13, 1.76, -0.10), Color(0.11, 0.10, 0.09))
	Props.box(v, Vector3(0.32, 0.08, 0.86), Vector3(-1.32, 0.68, -0.10), Props.STEEL_DARK)
	# Rear spare tread-link / cargo hatch.
	Props.tbox(v, Vector3(1.15, 1.25, 0.10), Vector3(0.0, 1.75, 2.42), HULL_BLUE.darkened(0.16), "hull", Vector3.ZERO, false, true)
	return v


## Spawns a parked Frontier Crawler with collision and its Driver NPC.
## `stop_cfg` provides town-specific positions & camera angles for departure/arrival.
static func spawn_stop(parent: Node3D, stop_cfg: Dictionary) -> Dictionary:
	var bus_pos: Vector3 = stop_cfg["bus_pos"]
	var bus_yaw_deg: float = float(stop_cfg["bus_yaw_deg"])
	var driver_pos: Vector3 = stop_cfg["driver_pos"]
	var driver_yaw_deg: float = float(stop_cfg["driver_yaw_deg"])
	var bus := build_crawler(parent)
	bus.name = "FastTravelTransport"
	bus.position = bus_pos
	bus.rotation_degrees.y = bus_yaw_deg
	var col := CSGBox3D.new()
	col.size = Vector3(2.9, 3.0, 5.8)
	col.position = bus_pos + Vector3(0.0, 1.5, 0.0)
	col.rotation_degrees.y = bus_yaw_deg
	col.use_collision = true
	col.visible = false
	parent.add_child(col)
	var driver := Npc.make(parent, DRIVER_LOOK, driver_pos, deg_to_rad(driver_yaw_deg))
	driver.display_name = "Transport Driver"
	driver.name = "TransportDriver"
	var stop := stop_cfg.duplicate()
	stop["bus"] = bus
	stop["driver"] = driver
	stop["collider"] = col
	attach_interactions(stop)
	return stop


## Makes both the Transport Driver and the Crawler's side boarding door
## interactable (`talkable` group) so the player can fast-travel from either.
static func attach_interactions(stop: Dictionary) -> void:
	var driver: Combatant = stop.get("driver", null)
	if driver != null and is_instance_valid(driver):
		driver.add_to_group("talkable")
		driver.set_meta("on_talk", func(f: FieldScene):
			await talk_to_driver(f, stop))
	var bus: Node3D = stop.get("bus", null)
	if bus != null and is_instance_valid(bus):
		var board := bus.get_node_or_null("CrawlerBoard") as Node3D
		if board == null:
			board = Node3D.new()
			board.name = "CrawlerBoard"
			board.position = Vector3(-1.60, 0.0, -0.10)
			bus.add_child(board)
		board.add_to_group("talkable")
		board.set_meta("examine", "Fast Travel")
		board.set_meta("on_talk", func(f: FieldScene):
			await talk_to_driver(f, stop))


static func _door_world(stop: Dictionary) -> Vector3:
	var bus: Node3D = stop["bus"]
	return bus.to_global(Vector3(-1.55, 0.0, -0.10))


static func talk_to_driver(f: FieldScene, stop: Dictionary) -> void:
	var driver: Combatant = stop["driver"]
	if driver != null and is_instance_valid(driver):
		f.face_toward(driver, f.leader.global_position)
	var current_town_id := String(stop["town_id"])
	var dests: Array = []
	for t in unlocked_towns():
		if String(t["id"]) != current_town_id:
			dests.append(t)
	if dests.is_empty():
		await f.say("Transport Driver", "Engines are warm, Keeper! Once you chart another town along the road, I can run you straight back and forth.", "soldier2", driver, "happy")
		return
	await f.say("Transport Driver", "Geldast Transport, ready to roll! Where can I take you, Keeper?", "soldier2", driver, "happy")
	var labels := PackedStringArray()
	for d in dests:
		labels.append("Travel to %s" % String(d["name"]))
	labels.append("Stay here")
	var pick: int = await f.talk_ui.choose(labels)
	if pick < 0 or pick >= dests.size():
		await f.say("Transport Driver", "No rush—I'll keep the engine idling right here.", "soldier2", driver)
		return
	var dest: Dictionary = dests[pick]
	await f.say("Transport Driver", "All aboard for %s! Treads are warmed up and ready." % String(dest["name"]), "soldier2", driver, "happy")
	Sfx.play("menu_confirm")
	await _play_departure(f, stop, dest)


## Boarding + crawler pulling out of town, then seamlessly transitioning to `dest`.
static func _play_departure(f: FieldScene, stop: Dictionary, dest: Dictionary) -> void:
	var bus: Node3D = stop["bus"]
	var driver: Combatant = stop["driver"]
	var col: CSGBox3D = stop.get("collider", null)
	var door := _door_world(stop)
	var door_y0 := Vector3(door.x, 0.0, door.z)
	await f.scene_begin(true, false)
	if col and is_instance_valid(col):
		col.use_collision = false
	f.camera.hold_shot(stop["cam_board_pos"], stop["cam_board_look"], 0.6)
	# 1. Driver climbs aboard first.
	var d_walk := Actor.walk(driver, door_y0, 0.55)
	await d_walk.finished
	Actor.fade(driver, 0.0, 0.22)
	await f.get_tree().create_timer(0.18).timeout
	driver.visible = false
	# 2. Party members walk up to the side step and board one after another.
	await f.walk_party_to(door_y0, bus.global_position, 2.8)
	for w in f.party:
		if w.figure:
			Actor.fade(w.figure, 0.0, 0.25)
		await f.get_tree().create_timer(0.12).timeout
	await f.get_tree().create_timer(0.22).timeout
	for w in f.party:
		w.visible = false
	# 3. Wide exit shot: crawler rumbles, swings onto the road, and drives out of town!
	f.camera.hold_shot(stop["cam_exit_pos"], stop["cam_exit_look"], 0.55)
	var bob := bus.create_tween().set_loops(8)
	bob.tween_property(bus, "position:y", 0.06, 0.14)
	bob.tween_property(bus, "position:y", 0.0, 0.14)
	var drive := bus.create_tween()
	if stop.has("depart_mid"):
		var mid: Vector3 = stop["depart_mid"]
		var mid_yaw: float = float(stop.get("depart_mid_yaw", stop["depart_yaw_deg"]))
		drive.tween_property(bus, "position", mid, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		drive.parallel().tween_property(bus, "rotation_degrees:y", mid_yaw, 0.95).set_trans(Tween.TRANS_SINE)
	drive.tween_property(bus, "position", stop["depart_end"], 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drive.parallel().tween_property(bus, "rotation_degrees:y", float(stop["depart_yaw_deg"]), 0.65).set_trans(Tween.TRANS_SINE)
	await drive.finished
	bob.kill()
	pending_arrival = String(dest["id"])
	await f.go_to(String(dest["room"]), String(dest["entry"]), true)


## Called in a town's field_enter(): if the party just arrived via Transport,
## drives the crawler in from the road and disembarks the driver & party.
static func play_arrival_if_pending(f: FieldScene, stop: Dictionary) -> bool:
	if stop.is_empty() or pending_arrival != String(stop.get("town_id", "")):
		return false
	pending_arrival = ""
	var bus: Node3D = stop["bus"]
	var driver: Combatant = stop["driver"]
	var col: CSGBox3D = stop.get("collider", null)
	var bus_pos: Vector3 = stop["bus_pos"]
	var bus_yaw_deg: float = float(stop["bus_yaw_deg"])
	var driver_pos: Vector3 = stop["driver_pos"]
	var driver_yaw_deg: float = float(stop["driver_yaw_deg"])

	await f.scene_begin(true, false)
	if col and is_instance_valid(col):
		col.use_collision = false
	for w in f.party:
		w.visible = false
	driver.visible = false
	bus.position = stop["arrive_from"]
	bus.rotation_degrees.y = float(stop.get("arrive_yaw_deg", bus_yaw_deg))
	f.camera.hold_shot(stop["cam_arrive_pos"], stop["cam_arrive_look"], 0.0)
	# 1. Crawler rolls into town along the road and parks at the stop.
	var bob := bus.create_tween().set_loops(7)
	bob.tween_property(bus, "position:y", 0.06, 0.14)
	bob.tween_property(bus, "position:y", 0.0, 0.14)
	var drive := bus.create_tween()
	if stop.has("arrive_mid"):
		var mid: Vector3 = stop["arrive_mid"]
		var start_pos: Vector3 = stop["arrive_from"]
		var start_yaw := deg_to_rad(float(stop.get("arrive_yaw_deg", bus_yaw_deg)))
		var end_yaw := deg_to_rad(bus_yaw_deg)
		# Leg 1: roll straight in through the gate to `arrive_mid` (XZ only so `bob` Y stays intact).
		drive.tween_method(func(t: float) -> void:
			bus.position.x = lerpf(start_pos.x, mid.x, t)
			bus.position.z = lerpf(start_pos.z, mid.z, t), 0.0, 1.0, 0.90).set_trans(Tween.TRANS_LINEAR)
		# Leg 2: smooth S-curve pull-over into `bus_pos`, turning with the curve tangent
		# and straightening back up to `bus_yaw_deg` as it parks.
		var p0 := Vector2(mid.x, mid.z)
		var p3 := Vector2(bus_pos.x, bus_pos.z)
		var handle := p0.distance_to(p3) * 0.36
		var fwd0 := Vector2(-sin(start_yaw), -cos(start_yaw))
		var fwd1 := Vector2(-sin(end_yaw), -cos(end_yaw))
		var p1 := p0 + fwd0 * handle
		var p2 := p3 - fwd1 * handle
		drive.tween_method(func(t: float) -> void:
			var u := 1.0 - t
			var pt := u * u * u * p0 + 3.0 * u * u * t * p1 + 3.0 * u * t * t * p2 + t * t * t * p3
			var tan_v := 3.0 * u * u * (p1 - p0) + 6.0 * u * t * (p2 - p1) + 3.0 * t * t * (p3 - p2)
			bus.position.x = pt.x
			bus.position.z = pt.y
			if tan_v.length_squared() > 0.0001:
				bus.rotation.y = atan2(-tan_v.x, -tan_v.y), 0.0, 1.0, 1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		var start_pos: Vector3 = stop["arrive_from"]
		drive.tween_method(func(t: float) -> void:
			bus.position.x = lerpf(start_pos.x, bus_pos.x, t)
			bus.position.z = lerpf(start_pos.z, bus_pos.z, t), 0.0, 1.0, 1.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await drive.finished
	bob.kill()
	bus.position = bus_pos
	bus.rotation_degrees.y = bus_yaw_deg
	if col and is_instance_valid(col):
		col.use_collision = true
	# 2. Driver steps out to his post.
	var door := _door_world(stop)
	var door_y0 := Vector3(door.x, 0.0, door.z)
	f.camera.hold_shot(stop["cam_board_pos"], stop["cam_board_look"], 0.55)
	driver.position = door_y0
	driver.visible = true
	Actor.fade(driver, 1.0, 0.25)
	var d_post := driver_pos - door_y0
	if d_post.length() > 0.05:
		await Actor.walk(driver, driver_pos, 0.55).finished
	var d_turn := driver.create_tween()
	d_turn.tween_property(driver, "rotation:y", driver.rotation.y + wrapf(deg_to_rad(driver_yaw_deg) - driver.rotation.y, -PI, PI), 0.28).set_trans(Tween.TRANS_SINE)
	await d_turn.finished
	# 3. Wyr & Estar step out onto the road.
	var exit_spot: Vector3 = stop["disembark_spot"]
	var exit_face: float = deg_to_rad(float(stop.get("disembark_yaw_deg", 0.0)))
	f.place_party(door_y0, exit_face)
	for w in f.party:
		w.visible = true
		if w.figure:
			Actor.fade(w.figure, 1.0, 0.28)
	await f.walk_party_to(exit_spot, exit_spot + Vector3(-sin(exit_face), 0.0, -cos(exit_face)) * 2.0, 2.4)
	await f.scene_end()
	return true
