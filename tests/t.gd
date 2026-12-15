class_name T

static var failures := 0
static var finished := false

# Last statement of every test; a script error aborts the test before it.
static func done() -> void:
	finished = true

static func eq(actual, expected, msg := "") -> void:
	if actual != expected:
		failures += 1
		printerr("FAIL %s: expected %s, got %s" % [msg, expected, actual])

static func ok(cond: bool, msg := "") -> void:
	if not cond:
		failures += 1
		printerr("FAIL %s" % msg)
