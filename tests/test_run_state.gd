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
