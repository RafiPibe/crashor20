extends RefCounted

func test_damage_clamps_at_zero() -> void:
	var r := RunState.new_run()
	r.take_damage(15)
	T.eq(r.hp, 0, "hp clamps at 0")
	T.ok(r.is_down(), "down at 0")
	T.done()

func test_death_save_success_revives() -> void:
	var r := RunState.new_run()
	r.take_damage(15)
	var rolls := r.death_save(Die.from_faces([5, 5, 5]), RandomNumberGenerator.new())
	T.eq(rolls.size(), 3, "three rolls")
	T.eq(r.hp, 1, "revived at 1")
	T.ok(r.death_save_used, "save used")
	T.ok(not r.is_dead(), "not dead")
	T.done()

func test_death_save_failure_kills() -> void:
	var seed_found := -1
	for s in 101:
		var probe := RandomNumberGenerator.new()
		probe.seed = s
		if probe.randi_range(0, 1) == 0 and probe.randi_range(0, 1) == 0 and probe.randi_range(0, 1) == 0:
			seed_found = s
			break
	T.ok(seed_found >= 0, "found a seed")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_found
	var r := RunState.new_run()
	r.take_damage(15)
	T.eq(r.death_save(Die.from_faces([1, 2]), rng), [1, 1, 1], "all ones")
	T.eq(r.hp, 0, "still 0")
	T.ok(r.is_dead(), "dead")
	T.done()

func test_death_save_once_per_run() -> void:
	var r := RunState.new_run()
	r.take_damage(15)
	r.death_save(Die.from_faces([5, 5, 5]), RandomNumberGenerator.new())
	r.take_damage(5)
	T.ok(not r.can_death_save(), "no second save")
	T.ok(r.is_dead(), "dead")
	T.done()

func test_starting_bag() -> void:
	var r := RunState.new_run()
	var labels: Array[String] = []
	for d in r.bag:
		labels.append(d.label())
	T.eq(labels, ["d4", "d4", "d6", "d6", "d6", "d8", "d8", "d10", "d12", "d20"] as Array[String], "labels")
	T.ok(not is_same(r.bag[0], r.bag[1]), "distinct objects")
	T.ok(not is_same(r.bag[2], r.bag[3]), "distinct objects")
	T.done()

func test_start_wave_uses_round_dc() -> void:
	var r := RunState.new_run()
	var w := r.start_wave(RandomNumberGenerator.new())
	T.eq(w.dc, 20, "wave 1 dc")
	T.eq(w.name, "Wave 1", "wave 1 name")
	r.wave_index = 2
	r.round_num = 2
	w = r.start_wave(RandomNumberGenerator.new())
	T.eq(w.dc, 64, "round 2 boss dc")
	T.eq(w.name, "Boss", "boss name")
	T.done()

func test_encounters() -> void:
	var r := RunState.new_run()
	var titles := ["The Rotten Bridge", "The Drowned Door", "The Warden"]
	for i in 3:
		r.wave_index = i
		var e: Dictionary = r.start_wave(RandomNumberGenerator.new()).encounter
		T.eq(e.title, titles[i], "title %d" % i)
		T.ok(ResourceLoader.exists(e.plate), "plate %d" % i)
	T.done()

func _fixed_bag(r: RunState, face: int) -> void:
	r.bag.clear()
	for i in 10:
		r.bag.append(Die.from_faces([face] as Array[int]))

func test_finish_won_wave() -> void:
	var r := RunState.new_run()
	_fixed_bag(r, 5)
	var rng := RandomNumberGenerator.new()
	var w := r.start_wave(rng)
	w.throw([0, 1] as Array[int], rng)
	T.ok(w.is_won(), "won")
	r.finish_wave(w)
	T.eq(r.gold, 2, "gold")
	T.eq(r.round_score, 20, "score")
	T.eq(r.hp, 10, "hp")
	T.eq(r.wave_index, 1, "next wave")
	T.done()

func test_finish_lost_wave() -> void:
	var r := RunState.new_run()
	_fixed_bag(r, 3)
	var rng := RandomNumberGenerator.new()
	var w := r.start_wave(rng)
	for i in 3:
		w.throw([0] as Array[int], rng)
	T.eq(w.progress, 18, "progress")
	r.finish_wave(w)
	T.eq(r.hp, 9, "hp")
	T.eq(r.gold, 0, "gold")
	T.eq(r.round_score, 18, "score")
	T.done()

func test_round_rollover() -> void:
	var r := RunState.new_run()
	_fixed_bag(r, 5)
	var rng := RandomNumberGenerator.new()
	for i in 3:
		var w := r.start_wave(rng)
		for j in 5:
			if w.is_over():
				break
			w.throw([j] as Array[int], rng)
		r.finish_wave(w)
	T.ok(r.round_complete(), "round complete")
	var g := r.gold
	r.start_next_round()
	T.eq(r.round_num, 2, "round 2")
	T.eq(r.wave_index, 0, "wave reset")
	T.eq(r.round_score, 0, "score reset")
	T.eq(r.gold, g, "gold kept")
	T.done()
