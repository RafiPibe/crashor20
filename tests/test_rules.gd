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
