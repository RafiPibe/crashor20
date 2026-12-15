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

static var _regular: FontFile
static var _bold: FontVariation

static func font(bold := false) -> Font:
	if _regular == null:
		_regular = load("res://assets/fonts/PixelifySans.ttf")
		_regular.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		_bold = FontVariation.new()
		_bold.base_font = _regular
		_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	return _bold if bold else _regular

static func label(text: String, size: int, color: Color, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(bold))
	l.add_theme_font_size_override("font_size", size)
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
