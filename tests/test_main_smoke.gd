extends RefCounted

func _main(face: int = 5, count: int = 10) -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	m._ready()  # SceneTree is not running yet inside the -s runner's _init, so no add_child
	m.run.bag.clear()
	for i in count:
		m.run.bag.append(Die.from_faces([face] as Array[int]))
	m.wave = m.run.start_wave(m.rng)
	return m

func _sel(m: Node, n: int) -> void:
	for i in n:
		m.toggle(i)

func _lose_wave(m: Node) -> void:
	for i in 3:
		m.toggle(0)
		m.throw_selected()

func test_win_wave_then_next() -> void:
	var m := _main()
	_sel(m, 2)
	m.throw_selected()
	T.eq(m.phase, m.Phase.WAVE_END, "wave won")
	T.eq(m.run.gold, 2, "gold for unused throws")
	m.next()
	T.eq(m.phase, m.Phase.WAVE, "next wave")
	T.eq(m.run.wave_index, 1, "wave index")
	T.eq(m.wave.dc, 30, "wave 2 dc")
	m.free()
	T.done()

func test_full_round_then_next_round() -> void:
	var m := _main()
	for w in 3:
		while m.phase == m.Phase.WAVE:
			_sel(m, 3)
			m.throw_selected()
		T.eq(m.phase, m.Phase.WAVE_END, "wave %d won" % w)
		m.next()
	T.eq(m.phase, m.Phase.ROUND_END, "round end")
	T.ok(m.run.round_score > 0, "round score")
	m.next()
	T.eq(m.phase, m.Phase.WAVE, "next round starts")
	T.eq(m.run.round_num, 2, "round 2")
	T.eq(m.wave.dc, 32, "round 2 dc")
	T.eq(m.run.round_score, 0, "score reset")
	m.free()
	T.done()

func test_death_save_continues_round() -> void:
	var m := _main(3)
	m.run.hp = 1
	_lose_wave(m)
	T.eq(m.phase, m.Phase.DEATH_SAVE, "down")
	m.do_death_save(0)
	T.eq(m.run.hp, 1, "revived")
	T.eq(m.phase, m.Phase.WAVE_END, "round continues")
	m.next()
	T.eq(m.run.wave_index, 1, "same round, next wave")
	m.free()
	T.done()

func test_second_down_is_game_over() -> void:
	var m := _main(3)
	m.run.death_save_used = true
	m.run.hp = 1
	_lose_wave(m)
	T.eq(m.phase, m.Phase.OVER, "game over")
	m.new_run()
	T.eq(m.run.round_num, 1, "round 1")
	T.eq(m.run.wave_index, 0, "wave 0")
	T.eq(m.run.hp, 10, "full hp")
	T.eq(m.phase, m.Phase.WAVE, "new run plays")
	m.free()
	T.done()

func test_invalid_actions_ignored() -> void:
	var m := _main()
	m.throw_selected()
	T.eq(m.wave.throws_left, 3, "empty throw ignored")
	m.reroll_selected()
	T.eq(m.wave.rerolls_left, 2, "empty reroll ignored")
	_sel(m, 4)
	m.throw_selected()
	T.eq(m.wave.throws_left, 3, "4-die throw ignored")
	m.toggle(99)
	m.toggle(-1)
	T.eq(m.selected.size(), 4, "out of range toggle ignored")
	m.reroll_selected()
	T.eq(m.wave.rerolls_left, 1, "reroll of 4 allowed")
	T.eq(m.selected.size(), 0, "selection cleared")
	m.free()
	T.done()

func test_death_save_display_clears() -> void:
	var m := _main(3)
	m.run.hp = 1
	_lose_wave(m)
	m.do_death_save(0)
	T.eq(m.save_rolls.size(), 3, "save rolls shown on wave end")
	m.next()
	T.eq(m.save_rolls.size(), 0, "cleared on next wave")
	T.eq(m.save_die, null, "die cleared on next wave")
	m.free()
	T.done()
