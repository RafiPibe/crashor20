extends Control

enum Phase { WAVE, WAVE_END, DEATH_SAVE, ROUND_END, OVER }

var run: RunState
var wave: Wave
var rng := RandomNumberGenerator.new()
var phase := Phase.WAVE
var selected: Array[int] = []
var save_die: Die
var save_rolls: Array[int] = []
var _box: VBoxContainer

func _ready() -> void:
	rng.randomize()
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + s, 24)
	add_child(margin)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	margin.add_child(_box)
	new_run()

func new_run() -> void:
	run = RunState.new_run()
	_start_wave()

func _start_wave() -> void:
	save_die = null
	save_rolls.clear()
	wave = run.start_wave(rng)
	selected.clear()
	phase = Phase.WAVE
	_refresh()

func toggle(i: int) -> void:
	if phase != Phase.WAVE or i < 0 or i >= wave.hand.size():
		return
	if selected.has(i):
		selected.erase(i)
	else:
		selected.append(i)
	_refresh()

func throw_selected() -> void:
	if phase != Phase.WAVE or wave.throw(selected, rng).is_empty():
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

func reroll_selected() -> void:
	if phase != Phase.WAVE or not wave.reroll(selected, rng):
		return
	selected.clear()
	_refresh()

func next() -> void:
	if phase == Phase.WAVE_END:
		if run.round_complete():
			phase = Phase.ROUND_END
			_refresh()
		else:
			_start_wave()
	elif phase == Phase.ROUND_END:
		run.start_next_round()
		_start_wave()

func do_death_save(bag_index: int) -> void:
	if phase != Phase.DEATH_SAVE or bag_index < 0 or bag_index >= run.bag.size():
		return
	save_die = run.bag[bag_index]
	save_rolls = run.death_save(save_die, rng)
	phase = Phase.OVER if run.is_dead() else Phase.WAVE_END
	_refresh()

# --- display ---

func _label(text: String, size := 22) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l

func _button(text: String, cb: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(110, 52)
	b.pressed.connect(cb)
	return b

func _roll_text(die: Die, v: int) -> String:
	var tag := " CRIT" if die.is_crit(v) else (" FUMBLE" if die.is_fumble(v) else "")
	return "%s: %d%s" % [die.label(), v, tag]

func _refresh() -> void:
	for c in _box.get_children():
		c.queue_free()
		_box.remove_child(c)
	_box.add_child(_label("Round %d · %s · DC %d     Progress %d / %d     Throws %d · Rerolls %d     HP %d/%d     Gold %d" % [
		run.round_num, wave.name, wave.dc, wave.progress, wave.dc, wave.throws_left, wave.rerolls_left, run.hp, RunState.MAX_HP, run.gold], 24))
	_add_last_throw()
	match phase:
		Phase.WAVE:
			_box.add_child(_label("Bag: %d left" % wave.draw_pile.size()))
			_add_hand()
		Phase.WAVE_END:
			_box.add_child(_label("Wave %s. Damage taken: %d. Gold earned: %d." % [
				"WON" if wave.is_won() else "LOST", wave.damage(), wave.gold()], 28))
			_add_save_result()
			_box.add_child(_button("Next", next))
		Phase.DEATH_SAVE:
			_box.add_child(_label("Lost the wave by %d - took %d damage. You are down. Sudden death: pick a die, roll 3x, any max face revives you at 1 HP." % [wave.dc - wave.progress, wave.damage()]))
			var row := HBoxContainer.new()
			for i in run.bag.size():
				row.add_child(_button(run.bag[i].label(), do_death_save.bind(i)))
			_box.add_child(row)
		Phase.ROUND_END:
			_box.add_child(_label("Round %d complete. Round score: %d. Gold: %d." % [run.round_num, run.round_score, run.gold], 28))
			_box.add_child(_button("Next round", next))
		Phase.OVER:
			_box.add_child(_label("GAME OVER", 40))
			_box.add_child(_label("Reached round %d. Round score: %d." % [run.round_num, run.round_score]))
			_add_save_result()
			_box.add_child(_button("New run", new_run))

func _add_last_throw() -> void:
	var t := wave.last_throw
	if t.is_empty():
		return
	var parts: Array[String] = []
	for i in t.dice.size():
		parts.append(_roll_text(t.dice[i], t.rolls[i]))
	_box.add_child(_label("Last throw: %s  =  %d" % [", ".join(parts), t.score]))

func _add_hand() -> void:
	_box.add_child(_label("Hand (select 1-5 dice)"))
	var hand := HBoxContainer.new()
	for i in wave.hand.size():
		var picked := selected.has(i)
		var b := _button(("[%s]" if picked else "%s") % wave.hand[i].label(), toggle.bind(i))
		hand.add_child(b)
	_box.add_child(hand)
	var row := HBoxContainer.new()
	row.add_child(_button("Throw", throw_selected, selected.is_empty() or selected.size() > Wave.MAX_THROW or wave.throws_left == 0))
	row.add_child(_button("Reroll", reroll_selected, selected.is_empty() or wave.rerolls_left == 0 or wave.draw_pile.is_empty()))
	_box.add_child(row)

func _add_save_result() -> void:
	if save_rolls.is_empty() or save_die == null:
		return
	var parts: Array[String] = []
	for v in save_rolls:
		parts.append(_roll_text(save_die, v))
	_box.add_child(_label("Death save (%s): %s" % [save_die.label(), ", ".join(parts)]))
