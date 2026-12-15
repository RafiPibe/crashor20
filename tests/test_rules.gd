extends RefCounted

func _dice(sides: Array[int]) -> Array[Die]:
	var out: Array[Die] = []
	for s in sides:
		out.append(Die.standard(s))
	return out

func test_sum_meets_dc() -> void:
	var r := Rules.resolve(_dice([6, 6]), [3, 4], 7)
	T.eq(r.total, 7, "total")
	T.ok(r.passed, "passed")
	T.done()

func test_crit_doubles_that_die() -> void:
	var r := Rules.resolve(_dice([6, 4]), [6, 2], 1)
	T.eq(r.total, 14, "total")
	T.eq(r.crits, 1, "crits")
	T.done()

func test_fumble_auto_fails() -> void:
	var r := Rules.resolve(_dice([20, 20]), [20, 1], 5)
	T.ok(r.fumbled, "fumbled")
	T.ok(not r.passed, "not passed")
	T.eq(r.total, 41, "total still counted")
	T.done()

func test_no_dice_fails() -> void:
	var r := Rules.resolve([], [], 1)
	T.eq(r.total, 0, "total")
	T.ok(not r.passed, "not passed")
	T.done()

func test_modifier_added() -> void:
	var r := Rules.resolve(_dice([6]), [3], 1, 2)
	T.eq(r.total, 5, "total")
	T.done()

func test_score_die() -> void:
	var d6 := Die.standard(6)
	T.eq(Rules.score_die(d6, 4), 4, "plain")
	T.eq(Rules.score_die(d6, 6), 12, "crit doubles")
	T.eq(Rules.score_die(d6, 1), 0, "fumble zero")
	T.eq(Rules.score_die(Die.from_faces([1, 1] as Array[int]), 1), 0, "fumble wins over crit")
	var odd := Die.from_faces([2, 3, 20] as Array[int])
	T.eq(Rules.score_die(odd, 20), 40, "custom crit")
	T.eq(Rules.score_die(odd, 2), 2, "custom plain")
	T.done()

func test_score_throw() -> void:
	T.eq(Rules.score_throw(_dice([6, 4, 20]), [6, 1, 7] as Array[int]), 19, "mixed")
	T.eq(Rules.score_throw(_dice([]), [] as Array[int]), 0, "empty")
	T.done()

func test_shortfall_damage() -> void:
	T.eq(Rules.shortfall_damage(20, 20), 0, "met")
	T.eq(Rules.shortfall_damage(20, 25), 0, "over")
	T.eq(Rules.shortfall_damage(20, 17), 1, "3 short")
	T.eq(Rules.shortfall_damage(20, 15), 1, "5 short")
	T.eq(Rules.shortfall_damage(20, 14), 2, "6 short")
	T.eq(Rules.shortfall_damage(40, 0), 8, "40 short")
	T.done()

func test_wave_dc() -> void:
	T.eq(Rules.wave_dc(1, 0), 20, "r1w1")
	T.eq(Rules.wave_dc(1, 1), 30, "r1w2")
	T.eq(Rules.wave_dc(1, 2), 40, "r1boss")
	T.eq(Rules.wave_dc(2, 0), 32, "r2w1")
	T.eq(Rules.wave_dc(2, 1), 48, "r2w2")
	T.eq(Rules.wave_dc(2, 2), 64, "r2boss")
	T.done()
