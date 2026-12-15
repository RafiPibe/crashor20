class_name Tally extends Control

var progress := 0
var dc := 0

static func marks(progress: int, dc: int) -> Dictionary:
	var unit := ceili(dc / 30.0)
	return {unit = unit, total = ceili(dc / float(unit)), inked = mini(progress, dc) / unit}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(244, 24)
	size = Vector2(244, 24)

func set_progress(p: int, d: int) -> void:
	progress = p
	dc = d
	queue_redraw()

func _draw() -> void:
	if dc <= 0:
		return
	var m := marks(progress, dc)
	for i in m.total:
		var col: Color = Ink.INK if i < m.inked else Ink.FAINT
		var x: float = (i / 5) * 40.0
		var k: int = i % 5
		if k < 4:
			draw_rect(Rect2(x + k * 5, 5, 2, 14), col)
		else:
			draw_line(Vector2(x - 1, 17), Vector2(x + 17, 7), col, 2.0)
	if m.unit > 1:
		var f := Ink.font()
		var t := "1 mark = %d" % m.unit
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, Ink.px(8)).x
		draw_string(f, Vector2(size.x - w, size.y + 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, Ink.px(8), Ink.MUTED)
