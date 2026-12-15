class_name Stamp extends Control

const SLAM_TIME := 0.22

func _init() -> void:
	size = Vector2(216, 68)
	pivot_offset = size / 2
	rotation_degrees = -8
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func setup(text: String, color: Color) -> Stamp:
	for c in get_children():
		c.free()
	var fill := Ink.box(Color("#e9dcbfd9"), color, 4)
	var panel := Panel.new()
	panel.size = size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", fill)
	add_child(panel)
	var inner := Panel.new()
	inner.position = Vector2(8, 8)
	inner.size = size - Vector2(16, 16)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", Ink.box(Color(0, 0, 0, 0), color, 1))
	add_child(inner)
	var l := Ink.label(text, 40, color, true)
	l.name = "Text"
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(l)
	return self

func slam() -> void:
	modulate.a = 1
	scale = Vector2(1.4, 1.4)
	rotation_degrees = -10
	var t := create_tween().set_parallel()
	t.tween_property(self, "scale", Vector2.ONE, 0.12)
	t.tween_property(self, "rotation_degrees", -8.0, 0.12)
	t.chain().tween_property(self, "position:x", position.x + 2, 0.025)
	t.chain().tween_property(self, "position:x", position.x - 2, 0.05)
	t.chain().tween_property(self, "position:x", position.x, 0.025)
