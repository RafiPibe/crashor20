class_name Rules extends RefCounted

static func resolve(dice: Array[Die], rolls: Array[int], dc: int, modifier: int = 0) -> Dictionary:
	assert(dice.size() == rolls.size())
	var total := modifier
	var crits := 0
	var fumbled := false
	for i in dice.size():
		var crit := dice[i].is_crit(rolls[i])
		total += rolls[i] * (2 if crit else 1)
		crits += int(crit)
		fumbled = fumbled or dice[i].is_fumble(rolls[i])
	return {"total": total, "passed": total >= dc and not fumbled and dice.size() > 0, "fumbled": fumbled, "crits": crits}
