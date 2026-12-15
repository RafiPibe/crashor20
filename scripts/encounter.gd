class_name Encounter extends RefCounted

const HAND_SIZE := 5
const CHECKS := [
	["Pick the lock", "DEX"], ["Force the door", "STR"], ["Spot the trap", "WIS"],
	["Recall the rune", "INT"], ["Bluff the guard", "CHA"], ["Endure the poison", "CON"],
]

var checks: Array[Dictionary] = []
var hand: Array[Die] = []

# Fisher-Yates with the injected rng so results depend only on the seed.
static func _shuffled(src: Array, rng: RandomNumberGenerator) -> Array:
	var a := src.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
	return a

static func generate(run: RunState, rng: RandomNumberGenerator) -> Encounter:
	var e := Encounter.new()
	var picks := _shuffled(CHECKS, rng)
	for i in rng.randi_range(2, 3):
		e.checks.append({"name": picks[i][0], "stat": picks[i][1], "dc": rng.randi_range(6, 16)})
	for d in _shuffled(run.bag, rng).slice(0, HAND_SIZE):
		e.hand.append(d)
	return e
