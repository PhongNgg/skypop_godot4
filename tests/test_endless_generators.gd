class_name TestEndlessGenerators
extends TestSuiteBase

func run_all() -> void:
	var colors: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW"]
	for s: int in range(1, 17):
		var shape: String = ShapeGenerator.get_shape_for_stage(s)
		var cells: Array[Dictionary] = ShapeGenerator.generate_shape_cells(shape, colors, s)
		assert_true(cells.size() >= 10, "Shape %s at stage %d must spawn >= 10 bubbles" % [shape, s])
		var has_core: bool = false
		for item: Dictionary in cells:
			if str(item["obstacle"]) == "CORE":
				has_core = true
		assert_true(has_core, "Shape %s must include anchor CORE" % shape)
