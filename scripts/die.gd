class_name Die extends RefCounted

var faces: Array[int] = []

static func standard(sides: int) -> Die:
	var d := Die.new()
	for i in range(1, sides + 1):
		d.faces.append(i)
	return d

static func from_faces(f: Array[int]) -> Die:
	var d := Die.new()
	d.faces = f.duplicate()
	return d

func roll(rng: RandomNumberGenerator) -> int:
	return faces[rng.randi_range(0, faces.size() - 1)]

func max_face() -> int:
	return faces.max()

func is_crit(value: int) -> bool:
	return value == max_face()

func is_fumble(value: int) -> bool:
	return value == 1

func label() -> String:
	return "d%d" % faces.size()
