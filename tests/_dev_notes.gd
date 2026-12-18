extends SceneTree
## Verifies the dev-only F1 DevNoteOverlay helpers:
## - Downscaling to <= 960 px wide
## - Baking Box, Arrow, and Freehand red annotations onto an Image
## - Building the JSON state payload
## - Writing matching timestamped .png + .json files and cleaning up

var _fails := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK   ", msg)
	else:
		_fails += 1
		print("FAIL ", msg)


func _is_red(c: Color) -> bool:
	return c.r > 0.85 and c.g < 0.25 and c.b < 0.25


func _initialize() -> void:
	# 1. Downscale check
	var big := Image.create(1600, 900, false, Image.FORMAT_RGBA8)
	big.fill(Color(0.2, 0.25, 0.3, 1.0))
	var scaled := DevNoteOverlay.downscale_image(big, 960)
	check(scaled.get_width() == 960 and scaled.get_height() == 540,
		"downscales 1600x900 to 960x540 (%dx%d)" % [scaled.get_width(), scaled.get_height()])

	var small := Image.create(640, 360, false, Image.FORMAT_RGBA8)
	small.fill(Color(0.2, 0.25, 0.3, 1.0))
	var kept := DevNoteOverlay.downscale_image(small, 960)
	check(kept.get_width() == 640 and kept.get_height() == 360,
		"does not upscale smaller images (%dx%d)" % [kept.get_width(), kept.get_height()])

	# 2. Annotation baking (Box, Arrow, Freehand)
	var base := Image.create(400, 200, false, Image.FORMAT_RGBA8)
	base.fill(Color(0.15, 0.2, 0.25, 1.0))
	var empty_shapes: Array[Dictionary] = []
	var unbaked := DevNoteOverlay.bake_annotations(base, empty_shapes)
	check(not _is_red(unbaked.get_pixel(80, 40)), "empty annotations leave image untouched")

	var shapes: Array[Dictionary] = [
		{"type": "box", "a": Vector2(0.1, 0.1), "b": Vector2(0.4, 0.4)},
		{"type": "arrow", "a": Vector2(0.5, 0.5), "b": Vector2(0.8, 0.5)},
		{"type": "freehand", "points": [Vector2(0.1, 0.8), Vector2(0.25, 0.85), Vector2(0.4, 0.8)]},
	]
	var baked := DevNoteOverlay.bake_annotations(base, shapes)
	check(_is_red(baked.get_pixel(100, 20)), "Box top edge rasterized in bright red")
	check(_is_red(baked.get_pixel(240, 100)), "Arrow shaft rasterized in bright red")
	check(_is_red(baked.get_pixel(314, 100)), "Arrow head rasterized in bright red")
	check(_is_red(baked.get_pixel(100, 170)), "Freehand stroke rasterized in bright red")
	check(not _is_red(baked.get_pixel(200, 10)), "Unmarked corner remains untouched")

	# 3. Payload capture
	FieldState.new_game(FieldScene.PROLOGUE_PARTY, FieldScene.OUTSKIRTS, FieldScene.OUTSKIRTS_ENTRY)
	FieldState.tools = ["marble_bag", "winch_hook"]
	FieldState.tool = 1
	var payload := DevNoteOverlay.build_payload(self, "Test bug note", shapes.size(), "abc1234")
	check(String(payload.get("note", "")) == "Test bug note", "payload carries note text")
	check(bool(payload.get("processed", true)) == false, "payload sets processed = false")
	check(bool(payload.get("has_annotations", false)) == true and int(payload.get("annotation_count", 0)) == 3,
		"payload records has_annotations and count")
	check(String(payload.get("git_commit", "")) == "abc1234", "payload carries git_commit")
	check(String(payload.get("active_tool", "")) == "Winch-Hook", "payload records active tool (%s)" % String(payload.get("active_tool", "")))

	# 4. Save & cleanup in temporary user:// directory
	var test_dir := "user://_test_devnotes"
	var res := DevNoteOverlay.save_devnote(baked, payload, test_dir)
	check(bool(res.get("ok", false)), "save_devnote succeeds")
	var png_path := String(res.get("png_path", ""))
	var json_path := String(res.get("json_path", ""))
	check(FileAccess.file_exists(png_path) and FileAccess.file_exists(json_path), "matching .png and .json written")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	check(parsed is Dictionary and String((parsed as Dictionary).get("note", "")) == "Test bug note",
		"saved JSON parses cleanly")

	# Clean up temp files
	if FileAccess.file_exists(png_path):
		DirAccess.remove_absolute(png_path)
	if FileAccess.file_exists(json_path):
		DirAccess.remove_absolute(json_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_dir))

	print("FAILS: ", _fails)
	quit()
