extends Control

enum Phase { WAVE, WAVE_END, DEATH_SAVE, ROUND_END, OVER }

var run: RunState
var wave: Wave
var rng := RandomNumberGenerator.new()
var phase := Phase.WAVE
var selected: Array[int] = []
var save_die: Die
var save_rolls: Array[int] = []
var busy := false  # true only while a tween runs
const ROLL_TIME := 0.5

func _ready() -> void:
	rng.randomize()
	theme = Theme.new()
	theme.default_font = Ink.font()
	theme.default_font_size = Ink.px(12)
	_add(self, Ink.rect(Vector2.ZERO, Vector2(640, 360), Ink.DESK), Vector2.ZERO)
	_add(self, Ink.rect(Vector2(0, 292), Vector2(640, 68), Ink.STRAP), Vector2(0, 292))
	_add(self, Ink.rect(Vector2.ZERO, Vector2(640, 1), Ink.COVER), Vector2(0, 292))
	_add(self, Ink.rect(Vector2.ZERO, Vector2(592, 272), Color.BLACK), Vector2(28, 16))
	_add(self, Ink.rect(Vector2.ZERO, Vector2(592, 272), Ink.COVER_RIM), Vector2(24, 12))
	_add(self, Ink.rect(Vector2.ZERO, Vector2(588, 268), Ink.COVER), Vector2(26, 14))
	for r in [[32, 284, Ink.PAPER], [324, 284, Ink.PAPER], [312, 16, Ink.GUTTER], [319, 2, Ink.FOLD]]:
		_add(self, Ink.rect(Vector2.ZERO, Vector2(r[1], 256), r[2]), Vector2(r[0], 20))
	new_run()

func new_run() -> void:
	if busy:
		return
	run = RunState.new_run()
	_start_wave()

func _start_wave(flip := false) -> void:
	save_die = null
	save_rolls.clear()
	wave = run.start_wave(rng)
	selected.clear()
	phase = Phase.WAVE
	if flip and _animate():
		_flip()
	else:
		_refresh()

func toggle(i: int) -> void:
	if busy or phase != Phase.WAVE or i < 0 or i >= wave.hand.size():
		return
	if selected.has(i):
		selected.erase(i)
	else:
		selected.append(i)
	_refresh()

func throw_selected() -> void:
	if busy or phase != Phase.WAVE or wave.throw(selected, rng).is_empty():
		return
	selected.clear()
	if wave.is_over():
		run.finish_wave(wave)
		if run.can_death_save():
			phase = Phase.DEATH_SAVE
		elif run.is_dead():
			phase = Phase.OVER
		else:
			phase = Phase.WAVE_END
	_refresh()
	_land(true)

func reroll_selected() -> void:
	if busy or phase != Phase.WAVE or not wave.reroll(selected, rng):
		return
	selected.clear()
	_refresh()

func next() -> void:
	if busy:
		return
	if phase == Phase.WAVE_END:
		if run.round_complete():
			phase = Phase.ROUND_END
			_refresh()
		else:
			_start_wave(true)
	elif phase == Phase.ROUND_END:
		run.start_next_round()
		_start_wave(true)

func do_death_save(bag_index: int) -> void:
	if busy or phase != Phase.DEATH_SAVE or bag_index < 0 or bag_index >= run.bag.size():
		return
	save_die = run.bag[bag_index]
	save_rolls = run.death_save(save_die, rng)
	phase = Phase.OVER if run.is_dead() else Phase.WAVE_END
	_refresh()
	_land(false)

# --- motion ---

func _animate() -> bool:
	return is_inside_tree()

func _play(t: Tween) -> void:
	busy = true
	t.finished.connect(func(): busy = false)

# Dice drop in, score fades in, then the stamp slams (if any). Out of tree: nothing to do.
func _land(dice: bool) -> void:
	if not _animate():
		return
	var stamp := _content.get_node_or_null("Stamp") as Stamp
	var lt := _content.get_node_or_null("LastThrow")
	var score := _content.get_node_or_null("LastScore") as Control
	if not stamp and not (dice and lt):
		return
	var t := create_tween()
	if stamp:
		stamp.modulate.a = 0
	if dice and lt:
		if score:
			score.modulate.a = 0
		var thrown: Array = wave.last_throw.dice
		for i in lt.get_child_count():
			var d := lt.get_child(i) as DieTile
			var final := d.text
			var faces: Array[int] = thrown[i].faces
			var y := d.position.y
			var r := d.rotation_degrees
			var delay := i * 0.08
			# Thrown up from the strap, tumbling, showing random faces until it settles.
			d.position.y = y + 110
			d.rotation_degrees = r - 540
			d.modulate.a = 0
			t.parallel().tween_property(d, "modulate:a", 1.0, 0.05).set_delay(delay)
			t.parallel().tween_property(d, "position:y", y, ROLL_TIME).set_delay(delay).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(d, "rotation_degrees", r, ROLL_TIME).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.parallel().tween_method(func(k: float):
				d.text = final if k >= 1.0 else str(faces[posmod(hash(int(k * 12) * 31 + i), faces.size())]),
				0.0, 1.0, ROLL_TIME).set_delay(delay)
			if thrown[i].is_crit(int(final)):
				t.parallel().tween_property(d, "scale", Vector2(1.25, 1.25), 0.06).set_delay(delay + ROLL_TIME)
				t.parallel().tween_property(d, "scale", Vector2.ONE, 0.1).set_delay(delay + ROLL_TIME + 0.06)
		if score:
			t.tween_property(score, "modulate:a", 1.0, 0.12)
	if stamp:
		t.tween_callback(stamp.slam)
		t.tween_interval(Stamp.SLAM_TIME)
	_play(t)

func _flip() -> void:
	var leaf := Node2D.new()
	var paper := Polygon2D.new()
	paper.polygon = PackedVector2Array([Vector2(0, 0), Vector2(284, 0), Vector2(284, 256), Vector2(0, 256)])
	paper.color = Ink.PAPER.darkened(0.08)
	var shade := Polygon2D.new()
	shade.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(0, 0), Vector2(0, 256), Vector2(-6, 256)])
	shade.color = Color(Ink.INK, 0.3)
	leaf.add_child(paper)
	leaf.add_child(shade)
	leaf.position = Vector2(320, 20)
	add_child(leaf)
	_leaf = leaf
	var set_s := func(s: float):
		if absf(s) < 0.002:
			s = 0.002  # degenerate polygon draws as an error
		paper.scale.x = s
		shade.position.x = 284 * s
		shade.scale.x = signf(s)
	var t := create_tween()
	t.tween_method(set_s, 1.0, 0.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.tween_callback(_refresh)
	t.tween_method(set_s, 0.0, -1.0, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():
		leaf.queue_free()
		_leaf = null)
	_play(t)

# --- display ---

var _leaf: Node2D

var _content: Control

func _add(parent: Node, n: Control, pos: Vector2, node_name := "") -> Control:
	n.position = pos
	if not n is BaseButton:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if node_name != "":
		n.name = node_name
	parent.add_child(n)
	return n

func _txt(text: String, pos: Vector2, size: int, color: Color, node_name := "") -> Label:
	return _add(_content, Ink.label(text, size, color), pos, node_name) as Label

func _roll_text(die: Die, v: int, long := true) -> String:
	if die.is_crit(v):
		return "%d crit" % v if long else "%s · crit ×2" % die.label()
	if die.is_fumble(v):
		return "%d fumble" % v if long else "%s · fumble" % die.label()
	return str(v) if long else die.label()

func _refresh() -> void:
	if _content:
		remove_child(_content)
		_content.queue_free()  # freed at once would hit the button mid-signal
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	if _leaf:
		move_child(_leaf, -1)
	var title := wave.encounter.title as String
	var sub := "Round %d · %s" % [run.round_num, wave.name + " of 3" if wave.name.begins_with("Wave") else wave.name]
	var flavor := wave.encounter.flavor as String
	if phase == Phase.ROUND_END:
		title = "Round %d complete" % run.round_num
		flavor = "Score %d\nGold %d" % [run.round_score, run.gold]
	elif phase == Phase.OVER:
		title = "Reached round %d" % run.round_num
		flavor = "Score %d" % run.round_score
	_txt(sub, Vector2(52, 36), 8, Ink.MUTED, "Header")
	_txt(title, Vector2(52, 48), 24, Ink.INK, "Title")
	var fl := _txt(flavor, Vector2(52, 80), 12, Ink.INK2, "Flavor")
	fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fl.custom_minimum_size.x = 244
	fl.size.x = 244
	if phase == Phase.WAVE or phase == Phase.WAVE_END or phase == Phase.DEATH_SAVE:
		_add_progress()
	_add_stats()
	_add_right_page()
	_add_stamp_and_save()
	_add_strap()

func _add_progress() -> void:
	_add(_content, Ink.rect(Vector2.ZERO, Vector2(244, 1), Ink.HAIRLINE), Vector2(52, 124))
	_txt("Difficulty", Vector2(52, 136), 8, Ink.MUTED)
	_txt("DC %d" % wave.dc, Vector2(52, 144), 32, Ink.WAX, "DC")
	_txt("Progress", Vector2(180, 136), 8, Ink.MUTED)
	var p := _txt(str(wave.progress), Vector2(180, 144), 32, Ink.INK, "Progress")
	var w := Ink.font().get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ink.px(32)).x
	_txt("/ %d" % wave.dc, Vector2(180 + w + 6, 158), 16, Ink.MUTED)
	var t := Tally.new()
	t.set_progress(wave.progress, wave.dc)
	_add(_content, t, Vector2(52, 186), "Tally")
	_add(_content, Ink.rect(Vector2.ZERO, Vector2(244, 1), Ink.HAIRLINE), Vector2(52, 216))

func _pips(x: int, total: int, left: int) -> void:
	for i in total:
		var p := Panel.new()
		p.size = Vector2(8, 8)
		p.add_theme_stylebox_override("panel", Ink.box(Ink.INK) if i < left else Ink.box(Color(0, 0, 0, 0), Ink.MUTED, 1))
		_add(_content, p, Vector2(x + i * 12, 242))

func _add_stats() -> void:
	for s in [["Throws", 52], ["Rerolls", 116], ["Health", 180], ["Gold", 244]]:
		_txt(s[0], Vector2(s[1], 228), 8, Ink.MUTED)
	_pips(52, Wave.THROWS, wave.throws_left)
	_pips(116, Wave.REROLLS, wave.rerolls_left)
	var heart := [[0, 1, 1, 0, 1, 1, 0], [1, 1, 1, 1, 1, 1, 1], [1, 1, 1, 1, 1, 1, 1], [0, 1, 1, 1, 1, 1, 0], [0, 0, 1, 1, 1, 0, 0], [0, 0, 0, 1, 0, 0, 0]]
	for y in heart.size():
		for x in 7:
			if heart[y][x] == 1:
				_add(_content, Ink.rect(Vector2.ZERO, Vector2(1, 1), Ink.HEALTH), Vector2(180 + x, 243 + y))
	_txt("%d/%d" % [run.hp, RunState.MAX_HP], Vector2(192, 240), 12, Ink.INK)
	var coin := Panel.new()
	coin.size = Vector2(8, 8)
	var cs := Ink.box(Ink.COIN)
	cs.set_corner_radius_all(4)
	coin.add_theme_stylebox_override("panel", cs)
	_add(_content, coin, Vector2(244, 242))
	_txt(str(run.gold), Vector2(256, 240), 12, Ink.INK)

func _add_right_page() -> void:
	_txt(wave.encounter.caption as String, Vector2(344, 36), 8, Ink.MUTED, "Caption")
	_add(_content, Ink.rect(Vector2.ZERO, Vector2(244, 124), Ink.INK), Vector2(344, 48))
	var plate := TextureRect.new()
	plate.texture = load(wave.encounter.plate as String)
	plate.size = Vector2(236, 116)
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_add(_content, plate, Vector2(348, 52), "Plate")
	if phase == Phase.DEATH_SAVE:
		var h := _txt("Sudden death. Pick a die and roll it 3 times. Any max face revives you at 1 health.", Vector2(344, 184), 12, Ink.INK2, "Hint")
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.custom_minimum_size.x = 244
		h.size.x = 244
		return
	var t := wave.last_throw
	if t.is_empty():
		if phase == Phase.WAVE:
			_txt("Pick up to %d dice and throw." % Wave.MAX_THROW, Vector2(344, 200), 12, Ink.INK2, "Hint")
	else:
		_txt("Last throw", Vector2(344, 184), 8, Ink.MUTED)
		var lt := _add(_content, Control.new(), Vector2(344, 200), "LastThrow")
		for i in t.dice.size():
			var d := DieTile.new().setup(str(t.rolls[i]), t.dice[i].is_crit(t.rolls[i]), 32)
			d.pivot_offset = Vector2(16, 16)
			d.rotation_degrees = -6 if i % 2 == 0 else 8
			_add(lt, d, Vector2(i * 48, 0))
			var crit: bool = t.dice[i].is_crit(t.rolls[i])
			_txt(_roll_text(t.dice[i], t.rolls[i], false), Vector2(344 + i * 48, 244), 8, Ink.WAX if crit else Ink.MUTED, "DieLabel%d" % i)
		_txt("+%d" % t.score, Vector2(504, 200), 32, Ink.INK, "LastScore")
		_txt("added to progress", Vector2(504, 236), 8, Ink.MUTED)
	if _outcome_text() != "":
		_txt(_outcome_text(), Vector2(344, 262), 12, Ink.COIN if wave.is_won() else Ink.HEALTH, "Reward")

func _outcome_text() -> String:
	if phase != Phase.WAVE_END:
		return ""
	if wave.is_won():
		return "%d throw%s unused · +%d gold" % [wave.throws_left, "" if wave.throws_left == 1 else "s", wave.gold()]
	return "Short by %d · −%d health" % [wave.dc - wave.progress, wave.damage()]

func _add_stamp_and_save() -> void:
	var s: Array = []
	match phase:
		Phase.WAVE_END: s = ["Complete", Ink.WAX] if wave.is_won() else ["Failed", Ink.HEALTH]
		Phase.DEATH_SAVE: s = ["Down", Ink.HEALTH]
		Phase.OVER: s = ["Fallen", Ink.HEALTH]
	if not s.is_empty():
		_add(_content, Stamp.new().setup(s[0], s[1]), Vector2(66, 140), "Stamp")
	if not save_rolls.is_empty() and save_die != null:
		var parts: Array[String] = []
		for v in save_rolls:
			parts.append(_roll_text(save_die, v))
		_txt("Death save %s: %s" % [save_die.label(), ", ".join(parts)], Vector2(52, 260), 8, Ink.INK2, "SaveResult")

func _add_strap() -> void:
	if phase == Phase.DEATH_SAVE:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_add(_content, row, Vector2(66, 304), "SaveDice")
		for i in run.bag.size():
			var b := DieTile.new().setup(run.bag[i].label(), false)
			b.pressed.connect(do_death_save.bind(i))
			row.add_child(b)
		return
	var seal_text := "Throw"
	match phase:
		Phase.WAVE_END: seal_text = "Turn"
		Phase.ROUND_END: seal_text = "Next"
		Phase.OVER: seal_text = "Again"
	var seal := SealButton.new()
	seal.text = seal_text
	if phase == Phase.WAVE:
		seal.disabled = selected.is_empty() or selected.size() > Wave.MAX_THROW or wave.throws_left == 0
		seal.pressed.connect(throw_selected)
	else:
		seal.pressed.connect(new_run if phase == Phase.OVER else next)
	_add(_content, seal, Vector2(456, 296), "ThrowButton")
	if phase != Phase.WAVE and phase != Phase.WAVE_END:
		return
	var n := wave.hand.size()
	var x := 270 - int((n * 52 - 12) / 2.0)
	for i in n:
		if selected.has(i):
			_add(_content, Ink.rect(Vector2.ZERO, Vector2(40, 40), Color.BLACK), Vector2(x + i * 52, 304))
	var hand := HBoxContainer.new()
	hand.add_theme_constant_override("separation", 12)
	hand.custom_minimum_size = Vector2(0, 44)
	_add(_content, hand, Vector2(x, 300), "Hand")
	hand.modulate.a = 1.0 if phase == Phase.WAVE else 0.35
	for i in n:
		var up := selected.has(i)
		var b := DieTile.new().setup(wave.hand[i].label(), up)
		b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if up else Control.SIZE_SHRINK_END
		b.disabled = phase != Phase.WAVE
		b.pressed.connect(toggle.bind(i))
		hand.add_child(b)
	_txt("%d in bag" % wave.draw_pile.size(), Vector2(x + n * 52, 318), 8, Ink.MUTED)
	if phase != Phase.WAVE:
		return
	var rr := Button.new()
	rr.text = "Reroll"
	rr.flat = true
	rr.focus_mode = Control.FOCUS_NONE
	rr.disabled = selected.is_empty() or wave.rerolls_left == 0 or wave.draw_pile.is_empty()
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		rr.add_theme_color_override(c, Ink.HAIRLINE)
	rr.pressed.connect(reroll_selected)
	_add(_content, rr, Vector2(528, 318), "RerollButton")
	var w := Ink.font().get_string_size("Reroll", HORIZONTAL_ALIGNMENT_LEFT, -1, Ink.px(12)).x
	_add(rr, Ink.rect(Vector2.ZERO, Vector2(w, 1), Ink.HAIRLINE), Vector2(8, 22))
