class_name TestSuiteBase
extends RefCounted

var passed: int = 0
var failed: int = 0
var errors: PackedStringArray = PackedStringArray()

func assert_true(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		errors.append("FAIL: " + msg)

func assert_eq(actual: Variant, expected: Variant, msg: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		errors.append("FAIL: %s (expected=%s, got=%s)" % [msg, str(expected), str(actual)])
