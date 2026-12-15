extends SceneTree

func _init() -> void:
	var total := 0
	var load_errors := 0
	var dir := DirAccess.open("res://tests")
	for f in dir.get_files():
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script = load("res://tests/" + f)
		var inst = script.new() if script != null and script.can_instantiate() else null
		if inst == null:
			load_errors += 1
			printerr("LOAD FAIL %s" % f)
			continue
		for m in inst.get_method_list():
			if m.name.begins_with("test_"):
				total += 1
				T.finished = false
				inst.call(m.name)
				if not T.finished:
					load_errors += 1
					printerr("ABORTED %s.%s (script error or missing T.done())" % [f, m.name])
	var bad: int = T.failures + load_errors
	print("%d tests, %d failures" % [total, bad])
	quit(1 if bad > 0 else 0)
