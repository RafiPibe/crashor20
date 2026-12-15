class_name Ink

const DESK := Color("#17110d")
const COVER := Color("#3a2418")
const COVER_RIM := Color("#24150e")
const STRAP := Color("#21150e")
const PAPER := Color("#e9dcbf")
const GUTTER := Color("#d6c59e")
const FOLD := Color("#b8a47c")
const HAIRLINE := Color("#c9b791")
const INK := Color("#2b1d14")
const INK2 := Color("#6b5442")
const MUTED := Color("#9a8468")
const FAINT := Color("#cbb98f")
const FACE := Color("#f4ecd8")
const WAX := Color("#a3302a")
const WAX_RIM := Color("#6e1f1b")
const HEALTH := Color("#8a4a3a")
const COIN := Color("#b08a2a")

static var _font: FontFile

# Micro 5 is drawn on an 11px grid: only multiples of 11 render crisp.
static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/Micro5-Regular.ttf")
		_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	return _font

# Maps the spec's design sizes (8/12/16/24/32/40) to the font's crisp sizes.
static func px(design: int) -> int:
	if design <= 12:
		return 11
	if design <= 24:
		return 22
	return 33 if design <= 32 else 44

static func label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", px(size))
	l.add_theme_color_override("font_color", color)
	return l

static func rect(pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	return r

static func box(fill: Color, border: Color = Color(0, 0, 0, 0), width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	return s
