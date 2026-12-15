extends RefCounted

func _bag(n: int, faces: Array[int] = []) -> Array[Die]:
	var out: Array[Die] = []
	for i in n:
		out.append(Die.from_faces(faces) if not faces.is_empty() else Die.standard(6))
	return out

func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r

func test_start_draws_four() -> void:
	var bag := _bag(10)
	var before := bag.duplicate()
	var w := Wave.start(bag, 20, "w", _rng())
	T.eq(w.hand.size(), 4, "hand")
	T.eq(w.draw_pile.size(), 6, "pile")
	T.eq(bag.size(), 10, "bag size")
	T.eq(bag, before, "bag order")
	T.done()

func test_small_bag() -> void:
	var w := Wave.start(_bag(3), 20, "w", _rng())
	T.eq(w.hand.size(), 3, "hand")
	T.eq(w.draw_pile.size(), 0, "pile")
	T.done()

func test_throw_scores_and_spends() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(10, [5] as Array[int]), 100, "w", rng)
	var r := w.throw([0, 1] as Array[int], rng)
	T.eq(r.score, 20, "score")
	T.eq(w.progress, 20, "progress")
	T.eq(w.throws_left, 2, "throws")
	T.eq(w.spent.size(), 2, "spent")
	T.eq(w.hand.size(), 4, "hand")
	T.eq(w.draw_pile.size(), 4, "pile")
	T.done()

func test_invalid_throws_change_nothing() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(10), 100, "w", rng)
	var bad: Array[Array] = [[] as Array[int], [0, 1, 2, 3] as Array[int], [0, 0] as Array[int], [9] as Array[int]]
	for idx in bad:
		T.eq(w.throw(idx as Array[int], rng), {}, "empty result")
	T.eq(w.progress, 0, "progress")
	T.eq(w.throws_left, 3, "throws")
	T.eq(w.hand.size(), 4, "hand")
	T.done()

func test_throw_cap() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(10), 100, "w", rng)
	T.eq(w.throw([0, 1, 2, 3] as Array[int], rng), {}, "4 dice refused")
	T.eq(w.throws_left, 3, "throws")
	T.ok(not w.throw([0, 1, 2] as Array[int], rng).is_empty(), "3 dice ok")
	T.eq(w.hand.size(), 4, "refilled")
	T.done()

func test_wins_on_first_throw() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(10, [5] as Array[int]), 20, "w", rng)
	w.throw([0, 1] as Array[int], rng)
	T.ok(w.is_won(), "won")
	T.ok(w.is_over(), "over")
	T.eq(w.gold(), 2, "gold")
	T.eq(w.damage(), 0, "damage")
	T.eq(w.throw([0] as Array[int], rng), {}, "no more throws")
	T.done()

func test_lose_after_three_throws() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(10, [3] as Array[int]), 100, "w", rng)
	for i in 3:
		w.throw([0] as Array[int], rng)
	T.eq(w.progress, 18, "progress")
	T.ok(w.is_over(), "over")
	T.ok(not w.is_won(), "not won")
	T.eq(w.damage(), 17, "damage")
	T.eq(w.gold(), 0, "gold")
	T.done()

func test_reroll_swaps_and_limits() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(10), 100, "w", rng)
	var old := w.hand[0]
	T.ok(w.reroll([0] as Array[int], rng), "first")
	T.ok(w.hand[0] != old, "swapped")
	T.ok(w.draw_pile.has(old), "old in pile")
	T.eq(w.rerolls_left, 1, "left")
	T.ok(w.reroll([0] as Array[int], rng), "second")
	T.ok(not w.reroll([0] as Array[int], rng), "third refused")
	T.done()

func test_reroll_empty_pile_keeps_die() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(3), 100, "w", rng)
	var before := w.hand.duplicate()
	T.ok(not w.reroll([0] as Array[int], rng), "refused")
	T.eq(w.hand, before, "unchanged")
	T.eq(w.rerolls_left, 2, "left")
	T.done()

func test_empty_hand_ends_wave() -> void:
	var rng := _rng()
	var w := Wave.start(_bag(2, [1] as Array[int]), 50, "w", rng)
	w.throw([0, 1] as Array[int], rng)
	T.ok(w.hand.is_empty(), "hand empty")
	T.ok(w.is_over(), "over")
	T.eq(w.throws_left, 2, "throws")
	T.eq(w.damage(), 10, "damage")
	T.eq(w.gold(), 0, "gold")
	T.done()
