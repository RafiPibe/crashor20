class_name SealButton extends Button

func _init() -> void:
	size = Vector2(56, 56)
	custom_minimum_size = size
	focus_mode = Control.FOCUS_NONE
	for n in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(n, StyleBoxEmpty.new())
	add_theme_font_override("font", Ink.font(true))
	add_theme_font_size_override("font_size", 12)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		add_theme_color_override(c, Ink.FACE)

# BaseButton has no disabled-changed hook; every state change redraws, so dim there.
func sync_dim() -> void:
	modulate.a = 0.35 if disabled else 1.0

func _draw() -> void:
	sync_dim()
	var c := size / 2
	draw_circle(c, 28, Ink.WAX)
	draw_arc(c, 27, 0, TAU, 48, Ink.WAX_RIM, 1.0)
	draw_arc(c, 23, 0, TAU, 48, Ink.WAX_RIM, 1.0)
