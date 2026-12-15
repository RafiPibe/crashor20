class_name Rules extends RefCounted

# Crit doubles the die; fumble zeroes it and wins over crit.
static func score_die(die: Die, value: int) -> int:
	if die.is_fumble(value):
		return 0
	return value * (2 if die.is_crit(value) else 1)

static func score_throw(dice: Array[Die], rolls: Array[int]) -> int:
	assert(dice.size() == rolls.size())
	var total := 0
	for i in dice.size():
		total += score_die(dice[i], rolls[i])
	return total

static func shortfall_damage(dc: int, progress: int) -> int:
	return maxi(0, ceili((dc - progress) / 5.0))

# wave_index: 0 = wave 1, 1 = wave 2, 2 = boss
static func wave_dc(round_num: int, wave_index: int) -> int:
	var b := 20 + 12 * (round_num - 1)
	return [b, roundi(b * 1.5), b * 2][wave_index]
