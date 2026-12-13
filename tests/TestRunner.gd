extends SceneTree

## Run headlessly from CLI:
##   godot --headless -s res://tests/TestRunner.gd

func _initialize() -> void:
	var core_suite: TestSuiteBase = load("res://tests/test_core_systems.gd").new()
	var shooter_suite: TestSuiteBase = load("res://tests/test_shooter_colors.gd").new()
	var suites: Array[TestSuiteBase] = [
		TestHexGrid.new(),
		TestPowerUpStrategies.new(),
		TestEndlessGenerators.new(),
		TestViewportAdapter.new(),
		core_suite,
		shooter_suite,
	]
	var total_pass: int = 0
	var total_fail: int = 0
	print("=== SkyPop Godot 4 Unit Test Suite ===")
	for s: TestSuiteBase in suites:
		s.call("run_all")
		total_pass += s.passed
		total_fail += s.failed
		for err: String in s.errors:
			printerr(err)
	print("PASSED: %d | FAILED: %d" % [total_pass, total_fail])
	quit(0 if total_fail == 0 else 1)
