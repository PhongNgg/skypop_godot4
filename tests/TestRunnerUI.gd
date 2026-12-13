extends Control

@onready var output_label: Label = $OutputLabel

func _ready() -> void:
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
	var lines: PackedStringArray = PackedStringArray(["=== SkyPop Unit Tests ==="])
	for s: TestSuiteBase in suites:
		s.call("run_all")
		total_pass += s.passed
		total_fail += s.failed
		for err: String in s.errors:
			lines.append(err)
	lines.append("PASSED: %d  |  FAILED: %d" % [total_pass, total_fail])
	output_label.text = "\n".join(lines)
