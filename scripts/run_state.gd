class_name RunState extends RefCounted

const MAX_HP := 10
const FAIL_DAMAGE := 2
const WAVE_NAMES := ["Wave 1", "Wave 2", "Boss"]

var hp: int = MAX_HP
var bag: Array[Die] = []
var death_save_used := false
var encounters_cleared := 0
var gold := 0
var round_num := 1
var wave_index := 0
var round_score := 0

static func new_run() -> RunState:
	var r := RunState.new()
	for s in [4, 4, 6, 6, 6, 8, 8, 10, 12, 20]:
		r.bag.append(Die.standard(s))
	return r

func start_wave(rng: RandomNumberGenerator) -> Wave:
	return Wave.start(bag, Rules.wave_dc(round_num, wave_index), WAVE_NAMES[wave_index], rng)

func finish_wave(w: Wave) -> void:
	assert(w.is_over())
	take_damage(w.damage())
	gold += w.gold()
	round_score += w.progress
	wave_index += 1

func round_complete() -> bool:
	return wave_index == WAVE_NAMES.size()

func start_next_round() -> void:
	assert(round_complete())
	round_num += 1
	wave_index = 0
	round_score = 0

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
