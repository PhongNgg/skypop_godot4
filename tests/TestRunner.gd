extends SceneTree

## Run headlessly from CLI:
##   godot --headless -s res://tests/TestRunner.gd

func _initialize() -> void:
	var suites: Array[TestSuiteBase] = [
		TestHexGrid.new(),
		TestPowerUpStrategies.new(),
		TestEndlessGenerators.new(),
		TestViewportAdapter.new(),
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
