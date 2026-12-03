class_name TestViewportAdapter
extends TestSuiteBase

func run_all() -> void:
	var profiles: Array[Dictionary] = [
		{"name": "Phone_16_9", "vp": Vector2(1080, 1920), "win": Vector2i(1080, 1920)},
		{"name": "Phone_20_9", "vp": Vector2(1080, 2400), "win": Vector2i(1080, 2400)},
		{"name": "Foldable", "vp": Vector2(1812, 2176), "win": Vector2i(1812, 2176)},
		{"name": "Tablet", "vp": Vector2(1600, 2560), "win": Vector2i(1600, 2560)},
	]
	for p: Dictionary in profiles:
		var vp: Vector2 = p["vp"]
		var win: Vector2i = p["win"]
		var safe := Rect2i(0, 72, win.x, win.y - 120)
		var a := ViewportAdapter.compute(vp, safe, win, 132)
		assert_true(a.left_wall > 0.0 and a.right_wall < vp.x, "%s walls must stay inside viewport" % p["name"])
		assert_true(a.shooter_pos.y > a.top_wall + 500.0 and a.shooter_pos.y < vp.y - 200.0, "%s shooter must stay in thumb zone" % p["name"])
		assert_true(a.launch_speed >= 1950.0 and a.launch_speed <= 2900.0, "%s adaptive launch speed must stay bounded" % p["name"])
		assert_true(a.popup_width <= 840.0 and a.popup_width <= vp.x - 64.0, "%s popup width must stay clamped" % p["name"])
