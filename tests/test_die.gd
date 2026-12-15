extends RefCounted

func test_standard_d6_faces() -> void:
	var d := Die.standard(6)
	T.eq(d.faces, [1, 2, 3, 4, 5, 6], "d6 faces")
	T.eq(d.label(), "d6", "d6 label")
	T.done()

func test_roll_only_returns_faces() -> void:
	var d := Die.from_faces([2, 3, 20])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 200:
		T.ok(d.roll(rng) in d.faces, "roll in faces")
	T.done()

func test_crit_uses_highest_face() -> void:
	var d := Die.from_faces([1, 20, 20])
	T.ok(d.is_crit(20), "20 crits")
	T.ok(not d.is_crit(1), "1 no crit")
	T.ok(Die.standard(4).is_crit(4), "d4 crits on 4")
	T.done()

func test_no_one_face_never_fumbles() -> void:
	var d := Die.from_faces([2, 3, 20])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 200:
		T.ok(not d.is_fumble(d.roll(rng)), "no fumble")
	T.done()
