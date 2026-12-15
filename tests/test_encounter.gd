extends RefCounted

func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func test_check_count_and_dc_range() -> void:
	var run := RunState.new_run()
	for s in 50:
		var e := Encounter.generate(run, _rng(s))
		T.ok(e.checks.size() >= 2 and e.checks.size() <= 3, "2-3 checks")
		var names := []
		for c in e.checks:
			T.ok(c["dc"] >= 6 and c["dc"] <= 16, "dc in range")
			T.ok(not names.has(c["name"]), "distinct check names")
			names.append(c["name"])
	T.done()

func test_hand_size() -> void:
	var run := RunState.new_run()
	var before := run.bag.duplicate()
	var e := Encounter.generate(run, _rng(1))
	T.eq(e.hand.size(), 5, "hand size 5")
	for d in e.hand:
		T.ok(run.bag.any(func(b): return is_same(b, d)), "die from bag")
		T.eq(e.hand.filter(func(h): return is_same(h, d)).size(), 1, "no die object twice")
	T.eq(run.bag, before, "bag not mutated")
	T.done()

func test_small_bag_draws_all() -> void:
	var run := RunState.new_run()
	run.bag = [Die.standard(6), Die.standard(6)]
	var e := Encounter.generate(run, _rng(1))
	T.eq(e.hand.size(), 2, "whole bag drawn")
	T.done()
