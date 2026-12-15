class_name DieTile extends Button

func setup(t: String, selected: bool, size_px := 40) -> DieTile:
	text = t
	size = Vector2(size_px, size_px)
	custom_minimum_size = size
	focus_mode = Control.FOCUS_NONE
	var s := Ink.box(Ink.FACE, Ink.WAX, 2) if selected else Ink.box(Ink.PAPER, Ink.INK, 2)
	for n in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(n, s if n != "focus" else StyleBoxEmpty.new())
	add_theme_font_override("font", Ink.font())
	# A rolled value reads large; a die name ("d20") stays small.
	add_theme_font_size_override("font_size", Ink.px(24 if t.is_valid_int() else 12))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		add_theme_color_override(c, Ink.INK)
	return self
