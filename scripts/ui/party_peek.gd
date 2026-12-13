class_name PartyPeek
extends Control
## The party at a glance (Thiago, 6 Dec): standing still on the field a
## moment, a small box slides in at the top left with each member's name,
## Level and HP (a thin bar under it); moving again, it slides away. Not in
## scenes, menus or room changes.

## Seconds standing still before it shows.
const WAIT := 2.0
const SLIDE := 0.22
const BG := Color(0.05, 0.05, 0.07, 0.86)
const EDGE := Color(0.55, 0.5, 0.4, 0.85)
const NAME := Color(0.95, 0.85, 0.6)
const TEXT := Color(0.9, 0.88, 0.82)
const DIM := Color(0.62, 0.6, 0.56)
const HP_BAR := Color(0.55, 0.72, 0.45)
const HP_LOW := Color(0.8, 0.45, 0.3)

var field: FieldScene
## 0 hidden .. 1 shown.
var shown := 0.0
var _still := 0.0
## What's shown: [[name, level, hp, max hp], ...] (tests read it).
var rows: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Whether it should be showing now.
func wanted() -> bool:
	if field == null or field.leader == null or field.in_scene or field.changing:
		return false
	if field.get_tree().paused or field.leader.frozen:
		return false
	if field._banner and field._banner.modulate.a > 0.05:
		return false  # (the room's name is up there)
	return Vector2(field.leader.velocity.x, field.leader.velocity.z).length() < 0.3 and field.leader.swing_left <= 0.0


func _process(delta: float) -> void:
	if wanted():
		_still += delta
	else:
		_still = 0.0
	var want := 1.0 if _still >= WAIT else 0.0
	var was := shown
	shown = move_toward(shown, want, delta / SLIDE)
	if shown > 0.0:
		_read()
	if shown != was or shown > 0.0:
		queue_redraw()


func _read() -> void:
	rows.clear()
	if field._solo_walker != null and is_instance_valid(field._solo_walker):
		var sfig: Combatant = field._solo_walker.figure
		if sfig != null:
			var top: int = FieldState.max_hp(sfig, field.party.size())
			rows.append([sfig.display_name, PartyLevels.now(), top, top])
		return
	for i in field.party.size():
		var fig: Combatant = field.party[i].figure
		if fig == null:
			continue
		var top := FieldState.max_hp(fig, i)
		var hp := int(FieldState.hp[i]) if i < FieldState.hp.size() else -1
		hp = top if hp < 0 else mini(hp, top)
		var name := FieldState.member_name(i)
		rows.append([name if name != "" else fig.display_name, PartyLevels.now(), hp, top])


func _draw() -> void:
	if shown <= 0.0 or rows.is_empty():
		return
	var font := ThemeDB.fallback_font
	var fs := int(clampf(size.y * 0.02, 14.0, 22.0))
	var row_h := fs * 1.9
	var pad := fs * 0.7
	var w := fs * 15.0
	var h := pad * 2.0 + rows.size() * row_h
	var k := ease(shown, 0.4)
	var at := Vector2(22.0, lerpf(-h - 10.0, 22.0, k)).round()
	var box := Rect2(at, Vector2(w, h))
	draw_rect(box, Color(BG, BG.a * k))
	draw_rect(box, Color(EDGE, EDGE.a * k), false, 1.5)
	for r in rows.size():
		var row: Array = rows[r]
		var y := at.y + pad + r * row_h + fs
		var x := at.x + pad
		_text(font, Vector2(x, y), String(row[0]), fs, NAME, k)
		_text(font, Vector2(x + fs * 5.2, y), "Lv %d" % int(row[1]), int(fs * 0.85), DIM, k)
		var hp_text := "HP %d/%d" % [int(row[2]), int(row[3])]
		var tw := font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_text(font, Vector2(at.x + w - pad - tw, y), hp_text, fs, TEXT, k)
		# A thin bar under it.
		var share := clampf(float(row[2]) / maxf(float(row[3]), 1.0), 0.0, 1.0)
		var bar := Rect2(x, y + fs * 0.35, w - pad * 2.0, 3.0)
		draw_rect(bar, Color(0.2, 0.2, 0.22, k))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * share, bar.size.y)), Color(HP_LOW if share < 0.3 else HP_BAR, k))


func _text(font: Font, pos: Vector2, s: String, fs: int, col: Color, k: float) -> void:
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.03, 0.03, 0.04, k))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, col.a * k))
