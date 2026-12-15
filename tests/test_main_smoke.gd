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

func _n(m: Node, n: String) -> Node:
	return m.find_child(n, true, false)

func test_wave_layout() -> void:
	var m := _main()
	T.eq(_n(m, "Title").text, "The Rotten Bridge", "title")
	T.eq(_n(m, "DC").text, "DC 20", "dc")
	T.eq(_n(m, "Progress").text, "0", "progress")
	T.eq(_n(m, "Hand").get_child_count(), 4, "hand")
	T.ok(_n(m, "Plate").texture != null, "plate")
	T.ok(_n(m, "Hint") != null, "hint")
	T.eq(_n(m, "Stamp"), null, "no stamp")
	m.free()
	T.done()

func test_throw_cap_button() -> void:
	var m := _main()
	_sel(m, 4)
	T.ok(_n(m, "ThrowButton").disabled, "4 selected disables")
	m.toggle(3)
	T.ok(not _n(m, "ThrowButton").disabled, "3 selected enables")
	m.free()
	T.done()

func test_after_throw() -> void:
	var m := _main(5)
	_sel(m, 1)
	m.throw_selected()
	T.eq(_n(m, "LastScore").text, "+10", "score")
	T.eq(_n(m, "Progress").text, "10", "progress")
	T.eq([_n(m, "Tally").progress, _n(m, "Tally").dc], [10, 20], "tally state")
	T.eq(_n(m, "LastThrow").get_child_count(), 1, "one rolled die")
	T.eq(_n(m, "DieLabel0").text, "d1 · crit ×2", "die label under the roll")
	m.free()
	T.done()

func test_short_hand() -> void:
	var m := _main(1, 5)
	_sel(m, 3)
	m.throw_selected()
	T.eq(_n(m, "Hand").get_child_count(), 2, "short hand")
	m.free()
	T.done()

func test_won_stamp() -> void:
	var m := _main()
	_sel(m, 2)
	m.throw_selected()
	T.eq(_n(m, "Stamp").find_child("Text", true, false).text, "Complete", "stamp")
	T.eq(_n(m, "Reward").text, "2 throws unused · +2 gold", "reward")
	T.eq(_n(m, "ThrowButton").text, "Turn", "seal")
	_n(m, "ThrowButton").pressed.emit()
	T.eq(_n(m, "Title").text, "The Drowned Door", "wave 2")
	m.free()
	T.done()

func test_lost_stamp() -> void:
	var m := _main(3)
	_lose_wave(m)
	T.eq(_n(m, "Stamp").find_child("Text", true, false).text, "Failed", "stamp")
	T.ok(_n(m, "Reward").text.begins_with("Short by"), "reward")
	m.free()
	T.done()

func test_death_save_tiles() -> void:
	var m := _main(3)
	m.run.hp = 1
	_lose_wave(m)
	T.eq(_n(m, "SaveDice").get_child_count(), 10, "all bag dice")
	_n(m, "SaveDice").get_child(9).pressed.emit()
	T.eq(m.save_die, m.run.bag[9], "picked die 9")
	m.free()
	T.done()

func test_round_end_and_over() -> void:
	var m := _main()
	for w in 3:
		while m.phase == m.Phase.WAVE:
			_sel(m, 3)
			m.throw_selected()
		m.next()
	T.eq(_n(m, "Title").text, "Round 1 complete", "round title")
	T.eq(_n(m, "ThrowButton").text, "Next", "seal")
	m.free()
	m = _main(3)
	m.run.death_save_used = true
	m.run.hp = 1
	_lose_wave(m)
	T.eq(_n(m, "Stamp").find_child("Text", true, false).text, "Fallen", "stamp")
	T.eq(_n(m, "ThrowButton").text, "Again", "seal")
	_n(m, "ThrowButton").pressed.emit()
	T.eq([m.phase, m.run.hp], [m.Phase.WAVE, 10], "new run")
	m.free()
	T.done()

func test_wave_end_dims_hand() -> void:
	var m := _main()
	_sel(m, 2)
	m.throw_selected()
	var h := _n(m, "Hand")
	T.ok(h != null, "hand present")
	T.ok(is_equal_approx(h.modulate.a, 0.35), "dimmed")
	T.ok(h.get_children().all(func(b): return b.disabled), "tiles disabled")
	T.eq(_n(m, "RerollButton"), null, "no reroll")
	m.free()
	T.done()

func test_busy_blocks_input() -> void:
	var m := _main()
	m.busy = true
	m.toggle(0)
	m.throw_selected()
	m.reroll_selected()
	m.next()
	m.do_death_save(0)
	T.eq(m.selected.size(), 0, "no selection")
	T.eq(m.wave.throws_left, 3, "throws kept")
	T.eq(m.wave.rerolls_left, 2, "rerolls kept")
	T.eq(m.phase, m.Phase.WAVE, "phase kept")
	T.eq(m.run.wave_index, 0, "wave kept")
	m.busy = false
	m.toggle(0)
	T.eq(m.selected.size(), 1, "toggle works when idle")
	m.free()
	T.done()

func test_out_of_tree_is_instant() -> void:
	var m := _main()
	_sel(m, 2)
	m.throw_selected()
	T.ok(not m.busy, "idle after throw")
	m.next()
	T.ok(not m.busy, "idle after next")
	T.eq(m.run.wave_index, 1, "advanced")
	m.free()
	T.done()
