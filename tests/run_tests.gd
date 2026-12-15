extends SceneTree

# Counts engine-reported script errors (code under test raising) that would otherwise not fail a test.
class ErrLog extends Logger:
	var count := 0
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtraces: Array) -> void:
		count += 1


func _init() -> void:
	var total := 0
	var aborted := 0
	var errlog := ErrLog.new()
	OS.add_logger(errlog)
	var dir := DirAccess.open("res://tests")
	for f in dir.get_files():
		if not (f.begins_with("test_") and f.ends_with(".gd")):
			continue
		var script = load("res://tests/" + f)
		var inst = script.new() if script != null and script.can_instantiate() else null
		if inst == null:
			aborted += 1
			printerr("LOAD FAIL %s" % f)
			continue
		for m in inst.get_method_list():
			if m.name.begins_with("test_"):
				total += 1
				T.finished = false
				var before := errlog.count
				inst.call(m.name)
				if errlog.count > before:
					aborted += 1
					printerr("ENGINE ERROR in %s.%s (%d)" % [f, m.name, errlog.count - before])
				elif not T.finished:
					aborted += 1
					printerr("ABORTED %s.%s (missing T.done())" % [f, m.name])
	var bad: int = T.failures + aborted
	print("%d tests, %d failures (%d assertion, %d aborted/errored/load)" % [total, bad, T.failures, aborted])
	quit(1 if bad > 0 else 0)
