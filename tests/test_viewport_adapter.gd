class_name TestViewportAdapter
extends TestSuiteBase

func run_all() -> void:
	var profiles: Array[Dictionary] = [
		{"name": "Phone_16_9", "vp": Vector2(1080, 1920), "win": Vector2i(1080, 1920)},
		{"name": "Phone_20_9", "vp": Vector2(1080, 2400), "win": Vector2i(1080, 2400)},
		{"name": "Phone_21_9", "vp": Vector2(1080, 2520), "win": Vector2i(1080, 2520)},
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
		assert_true(a.ui_scale >= 0.85 and a.ui_scale <= 1.30, "%s ui_scale must stay in [0.85, 1.30]" % p["name"])
		if vp.x <= 1200.0:
			assert_true(a.popup_width >= 950.0 and a.popup_width <= 1000.0 and a.popup_width <= vp.x - 56.0, "%s phone popup_width must fill ~92%% width cleanly" % p["name"])
		else:
			assert_true(a.popup_width <= 1080.0 and a.popup_width <= vp.x * 0.78 + 0.01, "%s tablet/foldable popup_width must stay capped" % p["name"])
		assert_true(a.popup_max_height >= 680.0 and a.popup_max_height <= 1680.0, "%s popup_max_height must stay bounded" % p["name"])

	# Verify BoosterGuideBanner stays compact (2-row responsive card, never inflates tall from 0-width autowrap)
	var lay_phone := ViewportAdapter.compute(Vector2(1080, 1920), Rect2i(0, 48, 1080, 1840), Vector2i(1080, 1920), 0)
	for bid: String in ["bomb", "rainbow", "fire", "lightning", "aim_line"]:
		var banner := BoosterGuideBanner.new()
		banner.setup_booster(bid, lay_phone, 1390.0)
		assert_true(banner._card.size.y >= 220.0 and banner._card.size.y <= 380.0, "BoosterGuideBanner(%s) height must be compact (got %.1f)" % [bid, banner._card.size.y])
		assert_true(banner._card.position.y >= lay_phone.top_wall and absf((banner._card.position.y + banner._card.size.y) - 1390.0) <= 1.0, "BoosterGuideBanner(%s) must sit right above launcher pod (got y=%.1f)" % [bid, banner._card.position.y])
		banner.free()
