class_name Wave extends RefCounted

const HAND_SIZE := 4
const MAX_THROW := 3
const THROWS := 3
const REROLLS := 2

var dc: int
var name: String
var hand: Array[Die] = []
var draw_pile: Array[Die] = []
var spent: Array[Die] = []
var throws_left := THROWS
var rerolls_left := REROLLS
var progress := 0
var last_throw: Dictionary = {}
var encounter: Dictionary = {}

static func start(bag: Array[Die], dc_: int, name_: String, rng: RandomNumberGenerator) -> Wave:
	var w := Wave.new()
	w.dc = dc_
	w.name = name_
	w.draw_pile = bag.duplicate()
	for i in range(w.draw_pile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := w.draw_pile[i]
		w.draw_pile[i] = w.draw_pile[j]
		w.draw_pile[j] = tmp
	w._refill()
	return w

func _refill() -> void:
	while hand.size() < HAND_SIZE and not draw_pile.is_empty():
		hand.append(draw_pile.pop_back())

func _valid(indices: Array[int]) -> bool:
	for i in indices:
		if i < 0 or i >= hand.size() or indices.count(i) > 1:
			return false
	return not indices.is_empty()

func throw(indices: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	if is_over() or throws_left <= 0 or indices.size() > MAX_THROW or not _valid(indices):
		return {}
	var dice: Array[Die] = []
	var rolls: Array[int] = []
	for i in indices:
		dice.append(hand[i])
		rolls.append(hand[i].roll(rng))
	var score := Rules.score_throw(dice, rolls)
	progress += score
	throws_left -= 1
	for d in dice:
		hand.erase(d)
		spent.append(d)
	_refill()
	last_throw = {"dice": dice, "rolls": rolls, "score": score}
	return last_throw

func reroll(indices: Array[int], _rng: RandomNumberGenerator) -> bool:
	if is_over() or rerolls_left <= 0 or draw_pile.is_empty() or not _valid(indices):
		return false
	rerolls_left -= 1
	for i in indices:
		var old := hand[i]
		hand[i] = draw_pile.pop_back()
		draw_pile.push_front(old)
	return true

func is_won() -> bool:
	return progress >= dc

func is_over() -> bool:
	return is_won() or throws_left == 0 or hand.is_empty()

func damage() -> int:
	return Rules.shortfall_damage(dc, progress) if is_over() else 0

func gold() -> int:
	return throws_left if is_won() else 0
