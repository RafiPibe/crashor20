class_name DieTile extends Button

# Die silhouettes in unit coordinates: outline, then faint facet lines.
const SHAPES := {
	4: [[Vector2(0.5, 0.04), Vector2(0.96, 0.9), Vector2(0.04, 0.9)], []],
	6: [[Vector2(0.08, 0.08), Vector2(0.92, 0.08), Vector2(0.92, 0.92), Vector2(0.08, 0.92)], []],
	8: [[Vector2(0.5, 0.02), Vector2(0.96, 0.5), Vector2(0.5, 0.98), Vector2(0.04, 0.5)], []],
	10: [[Vector2(0.5, 0.02), Vector2(0.97, 0.44), Vector2(0.5, 0.98), Vector2(0.03, 0.44)],
		[[Vector2(0.03, 0.44), Vector2(0.5, 0.64), Vector2(0.97, 0.44)], [Vector2(0.5, 0.64), Vector2(0.5, 0.98)]]],
	12: [[Vector2(0.5, 0.03), Vector2(0.97, 0.38), Vector2(0.79, 0.95), Vector2(0.21, 0.95), Vector2(0.03, 0.38)], []],
	20: [[Vector2(0.5, 0.02), Vector2(0.94, 0.27), Vector2(0.94, 0.73), Vector2(0.5, 0.98), Vector2(0.06, 0.73), Vector2(0.06, 0.27)],
		[[Vector2(0.5, 0.02), Vector2(0.2, 0.73), Vector2(0.8, 0.73), Vector2(0.5, 0.02)]]],
}

var sides := 6
var selected := false
var lifted := false  # in the hand: draws a drop shadow below the shape

func setup(t: String, sel: bool, size_px := 40, sides_ := 6) -> DieTile:
	text = t
	selected = sel
	sides = 10 if sides_ == 100 else sides_
	size = Vector2(size_px, size_px)
	custom_minimum_size = size
	focus_mode = Control.FOCUS_NONE
	# The shape is drawn by a child behind the button, so the label stays on top.
	var pad := StyleBoxEmpty.new()
	pad.content_margin_top = size_px * 0.3 if sides == 4 else 0.0
	for n in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(n, pad)
	add_theme_font_override("font", Ink.font())
	# A rolled value reads large; a die name ("d20") stays small.
	add_theme_font_size_override("font_size", Ink.px(24 if t.is_valid_int() else 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		add_theme_color_override(c, Ink.INK)
	var shape := Control.new()
	shape.name = "Shape"
	shape.show_behind_parent = true
	shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shape.size = size
	shape.draw.connect(_draw_shape.bind(shape))
	add_child(shape)
	return self

func _points(unit: Array, off := Vector2.ZERO) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for p in unit:
		pts.append((p * size).round() + off)
	return pts

func _draw_shape(c: Control) -> void:
	var s: Array = SHAPES.get(sides, SHAPES[6])
	var outline := _points(s[0])
	if lifted:
		c.draw_colored_polygon(_points(s[0], Vector2(0, 4)), Color.BLACK)
	c.draw_colored_polygon(outline, Ink.FACE if selected else Ink.PAPER)
	var border := Ink.WAX if selected else Ink.INK
	for f in s[1]:
		c.draw_polyline(_points(f), Color(border, 0.3), 1.0)
	outline.append(outline[0])
	c.draw_polyline(outline, border, 2.0)
