extends RefCounted

func test_tally_marks() -> void:
	T.eq(Tally.marks(14, 30), {unit = 1, total = 30, inked = 14}, "14/30")
	T.eq(Tally.marks(40, 30).inked, 30, "capped")
	T.eq(Tally.marks(10, 64), {unit = 3, total = 22, inked = 3}, "10/64")
	T.eq(Tally.marks(0, 20).inked, 0, "zero")
	T.done()

func test_tally_fits() -> void:
	for dc in [20, 30, 32, 48, 64, 200]:
		T.ok(ceili(Tally.marks(0, dc).total / 5.0) * 40 <= 244 + 18, "fits dc %d" % dc)
	var t := Tally.new()
	t.set_progress(5, 30)
	T.eq([t.progress, t.dc], [5, 30], "stored")
	t.free()
	T.done()

func test_font() -> void:
	var f := Ink.font() as FontFile
	T.eq(f.antialiasing, TextServer.FONT_ANTIALIASING_NONE, "no aa")
	T.eq([Ink.px(8), Ink.px(12), Ink.px(16), Ink.px(24), Ink.px(32), Ink.px(40)], [11, 11, 22, 22, 33, 44], "crisp sizes")
	T.done()

func test_stamp() -> void:
	var s := Stamp.new().setup("Complete", Ink.WAX)
	T.eq(s.size, Vector2(216, 68), "stamp size")
	T.eq(s.get_node("Text").text, "Complete", "stamp text")
	s.free()
	T.done()

func test_die_tile() -> void:
	var d := DieTile.new().setup("d20", true)
	T.eq(d.text, "d20", "tile text")
	T.eq(d.size, Vector2(40, 40), "tile size")
	d.free()
	T.done()

func test_die_shapes() -> void:
	for n in [4, 6, 8, 10, 12, 20]:
		var d := DieTile.new().setup("d%d" % n, false, 40, n)
		T.ok(DieTile.SHAPES.has(d.sides), "shape for d%d" % n)
		d.free()
	var pct := DieTile.new().setup("d100", false, 40, 100)
	T.eq(pct.sides, 10, "d100 drawn as a d10")
	pct.free()
	var d4 := DieTile.new().setup("d4", false, 40, 4)
	T.ok(d4.get_theme_stylebox("normal").content_margin_top > 0, "d4 label sits low in the triangle")
	d4.free()
	T.done()

func test_seal_disabled() -> void:
	var b := SealButton.new()
	var sb := b.get_theme_stylebox("normal") as StyleBoxFlat
	T.ok(sb != null and sb.bg_color == Ink.WAX, "seal wax bg under text")
	b.disabled = true
	b.sync_dim()
	T.ok(is_equal_approx(b.modulate.a, 0.35), "dim")
	b.disabled = false
	b.sync_dim()
	T.eq(b.modulate.a, 1.0, "undim")
	b.free()
	T.done()
