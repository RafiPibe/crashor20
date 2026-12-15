extends RefCounted

func _main() -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	m._ready()  # SceneTree is not running yet inside the -s runner's _init, so no add_child
	return m

func _has_total(n: Node) -> bool:
	if n is Label and n.text.begins_with("Total"):
		return true
	for c in n.get_children():
		if _has_total(c):
			return true
	return false

func _drop(m: Node) -> void:
	m.free()

func test_encounter_loop() -> void:
	var m := _main()
	m.assign(0, 0)
	m.select(1)
	m.assign(1, 0)
	m.unassign(1)
	T.eq(m.assigned[0], 0, "die 0 on check 0")
	T.eq(m.assigned[1], -1, "die 1 back in hand")
	m.roll_all()
	if m.phase == m.Phase.RESULT:
		T.eq(m.run.encounters_cleared, 1, "cleared counted")
		m.assign(2, 0)
		T.eq(m.assigned[2], -1, "no assigning after roll")
		m.next_encounter()
		T.eq(m.phase, m.Phase.PLAN, "next starts plan")
	else:
		T.ok(m.run.is_down() or m.run.hp > 0, "state sane")
	_drop(m)
	T.done()

func test_fail_death_save_game_over_new_run() -> void:
	var m := _main()
	var hp: int = m.run.hp
	m.roll_all()  # nothing assigned: every check fails
	T.eq(m.run.hp, maxi(0, hp - 2 * m.enc.checks.size()), "damage per failed check")
	m.run.take_damage(99)
	m.phase = m.Phase.PLAN
	m.roll_all()
	T.eq(m.phase, m.Phase.DEATH_SAVE, "death save offered")
	m.rng.seed = 1
	m.do_death_save(0)
	T.ok(m.phase == m.Phase.RESULT or m.phase == m.Phase.OVER, "save resolved")
	if m.phase == m.Phase.RESULT:
		T.eq(m.run.hp, 1, "revived at 1")
		m.run.take_damage(99)
		m.phase = m.Phase.PLAN
		m.roll_all()
		T.eq(m.phase, m.Phase.OVER, "second down is game over")
	m.new_run()
	T.eq(m.run.hp, 10, "new run full hp")
	T.eq(m.phase, m.Phase.PLAN, "new run plans")
	_drop(m)
	T.done()

func test_death_save_display_clears() -> void:
	var m := _main()
	m.run.bag[0] = Die.from_faces([5, 5, 5])  # always crits, save always succeeds
	m.run.take_damage(99)
	m.roll_all()
	m.do_death_save(0)
	T.eq(m.save_rolls.size(), 3, "save rolls kept for the result screen")
	m.next_encounter()
	T.eq(m.save_rolls.size(), 0, "cleared on next encounter")
	T.eq(m.save_die, null, "die cleared on next encounter")
	m.save_rolls.append(5)
	m.save_die = m.run.bag[0]
	m.new_run()
	T.eq(m.save_rolls.size(), 0, "cleared on new run")
	T.eq(m.save_die, null, "die cleared on new run")
	_drop(m)
	T.done()

func test_killing_roll_shown() -> void:
	var m := _main()
	m.run.take_damage(99)
	m.roll_all()
	T.eq(m.phase, m.Phase.DEATH_SAVE, "death save phase")
	T.ok(_has_total(m._box), "results shown in death save")
	m.new_run()
	m.run.death_save_used = true
	m.run.take_damage(99)
	m.roll_all()
	T.eq(m.phase, m.Phase.OVER, "second down is game over")
	T.ok(_has_total(m._box), "results shown in game over")
	_drop(m)
	T.done()
