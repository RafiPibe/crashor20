extends Control

enum Phase { PLAN, RESULT, DEATH_SAVE, OVER }

var run: RunState
var enc: Encounter
var rng := RandomNumberGenerator.new()
var phase := Phase.PLAN
var selected := -1            # hand index of the selected die
var assigned: Array[int] = [] # per hand die: check index, or -1 = in hand
var results: Array = []       # per check: {dice, rolls, res}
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
	_box.add_theme_constant_override("separation", 16)
	margin.add_child(_box)
	new_run()

func new_run() -> void:
	run = RunState.new_run()
	_start_encounter()

func next_encounter() -> void:
	if phase != Phase.RESULT or run.is_down():
		return
	_start_encounter()

func _start_encounter() -> void:
	enc = Encounter.generate(run, rng)
	assigned.clear()
	assigned.resize(enc.hand.size())
	assigned.fill(-1)
	results.clear()
	save_die = null
	save_rolls.clear()
	selected = -1
	phase = Phase.PLAN
	_refresh()

func select(die_index: int) -> void:
	if phase != Phase.PLAN or assigned[die_index] != -1:
		return
	selected = -1 if selected == die_index else die_index
	_refresh()

func assign(die_index: int, check_index: int) -> void:
	if phase != Phase.PLAN or die_index < 0 or die_index >= assigned.size() or check_index < 0 or check_index >= enc.checks.size() or assigned[die_index] != -1:
		return
	assigned[die_index] = check_index
	selected = -1
	_refresh()

func unassign(die_index: int) -> void:
	if phase != Phase.PLAN:
		return
	assigned[die_index] = -1
	_refresh()

func roll_all() -> void:
	if phase != Phase.PLAN:
		return
	results.clear()
	for c in enc.checks.size():
		var dice: Array[Die] = []
		var rolls: Array[int] = []
		for i in enc.hand.size():
			if assigned[i] == c:
				dice.append(enc.hand[i])
				rolls.append(enc.hand[i].roll(rng))
		var res := Rules.resolve(dice, rolls, enc.checks[c].dc)
		if not res.passed:
			run.take_damage(RunState.FAIL_DAMAGE)
		results.append({"dice": dice, "rolls": rolls, "res": res})
	if run.can_death_save():
		phase = Phase.DEATH_SAVE
	elif run.is_dead():
		phase = Phase.OVER
	else:
		run.encounters_cleared += 1
		phase = Phase.RESULT
	_refresh()

func do_death_save(bag_index: int) -> void:
	if phase != Phase.DEATH_SAVE:
		return
	save_die = run.bag[bag_index]
	save_rolls = run.death_save(save_die, rng)
	if run.is_dead():
		phase = Phase.OVER
	else:
		run.encounters_cleared += 1
		phase = Phase.RESULT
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
	b.custom_minimum_size = Vector2(90, 48)
	b.pressed.connect(cb)
	return b

func _roll_text(die: Die, v: int) -> String:
	var tag := " CRIT" if die.is_crit(v) else (" FUMBLE" if die.is_fumble(v) else "")
	return "%s: %d%s" % [die.label(), v, tag]

func _refresh() -> void:
	for c in _box.get_children():
		c.queue_free()
		_box.remove_child(c)
	_box.add_child(_label("HP %d/%d     Survived: %d" % [run.hp, RunState.MAX_HP, run.encounters_cleared], 28))
	var checks := HBoxContainer.new()
	checks.add_theme_constant_override("separation", 16)
	for c in enc.checks.size():
		checks.add_child(_check_panel(c))
	_box.add_child(checks)
	if phase == Phase.OVER:
		_box.add_child(_label("GAME OVER", 40))
		_box.add_child(_label("Survived: %d" % run.encounters_cleared))
		_add_save_result()
		_box.add_child(_button("New run", new_run))
		return
	if phase == Phase.DEATH_SAVE:
		_box.add_child(_label("You are down. Sudden death: pick a die, roll 3x, any max face revives you at 1 HP."))
		var row := HBoxContainer.new()
		for i in run.bag.size():
			row.add_child(_button(run.bag[i].label(), do_death_save.bind(i)))
		_box.add_child(row)
		return
	_box.add_child(_label("Hand (click a die, then a check)"))
	var hand := HBoxContainer.new()
	for i in enc.hand.size():
		if assigned[i] == -1:
			var b := _button(enc.hand[i].label() + (" *" if i == selected else ""), select.bind(i), phase != Phase.PLAN)
			hand.add_child(b)
	_box.add_child(hand)
	if phase == Phase.PLAN:
		_box.add_child(_button("Roll", roll_all))
	else:
		_add_save_result()
		_box.add_child(_button("Next", next_encounter))

func _add_save_result() -> void:
	if save_rolls.is_empty() or save_die == null:
		return
	var parts: Array[String] = []
	for v in save_rolls:
		parts.append(_roll_text(save_die, v))
	_box.add_child(_label("Death save (%s): %s" % [save_die.label(), ", ".join(parts)]))

func _check_panel(c: int) -> Control:
	var chk: Dictionary = enc.checks[c]
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(340, 200)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(_label("%s (%s)  DC %d" % [chk.name, chk.stat, chk.dc]))
	if phase == Phase.PLAN:
		for i in enc.hand.size():
			if assigned[i] == c:
				v.add_child(_button(enc.hand[i].label() + "  (remove)", unassign.bind(i)))
		v.add_child(_button("Assign selected", assign.bind(selected, c), selected == -1))
	elif results.size() > c:
		var r: Dictionary = results[c]
		for i in r.dice.size():
			v.add_child(_label(_roll_text(r.dice[i], r.rolls[i])))
		var verdict := "PASS" if r.res.passed else ("FAIL (fumble)" if r.res.fumbled else "FAIL")
		v.add_child(_label("Total %d - %s" % [r.res.total, verdict]))
	return p
