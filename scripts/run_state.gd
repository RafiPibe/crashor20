class_name RunState extends RefCounted

const MAX_HP := 10
const FAIL_DAMAGE := 2

var hp: int = MAX_HP
var bag: Array[Die] = []
var death_save_used := false
var encounters_cleared := 0

static func new_run() -> RunState:
	var r := RunState.new()
	for s in [4, 6, 6, 8, 10, 12, 20, 20]:
		r.bag.append(Die.standard(s))
	return r

func take_damage(n: int) -> void:
	hp = maxi(0, hp - n)

func is_down() -> bool:
	return hp == 0

func can_death_save() -> bool:
	return is_down() and not death_save_used

func is_dead() -> bool:
	return is_down() and death_save_used

# Always rolls all 3 so the UI can show them, even after an early success.
func death_save(die: Die, rng: RandomNumberGenerator) -> Array[int]:
	assert(can_death_save())
	death_save_used = true
	var rolls: Array[int] = []
	for i in 3:
		rolls.append(die.roll(rng))
	for v in rolls:
		if die.is_crit(v):
			hp = 1
			break
	return rolls
