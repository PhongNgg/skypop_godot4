extends Node

var play_mode: String = "CLASSIC"
var level_map_mode: String = "CLASSIC"
var timed_stage_id: int = 1
var boss_stage_id: int = 1
var skyfall_stage_id: int = 1
var current_level_id: int = 1
var current_level_config: LevelConfig = null

func _ready() -> void:
	# Handle Android back button & back swipe inside scenes instead of force-quitting
	get_tree().set_quit_on_go_back(false)

func get_safe_top_inset() -> float:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win_size: Vector2i = DisplayServer.window_get_size()
	if win_size.y <= 0:
		return 48.0
	var vp_h: float = get_viewport().get_visible_rect().size.y if get_viewport() != null else 1920.0
	var scale_y: float = maxf(960.0, vp_h) / float(win_size.y)
	return maxf(44.0, float(safe.position.y) * scale_y)

func get_biome_config(biome_id: String) -> BiomeConfig:
	var cfg := BiomeConfig.new()
	cfg.biome_id = biome_id
	if biome_id == "sunset_bay":
		cfg.sky_top = Color("#7C2D12")
		cfg.sky_mid = Color("#F97316")
		cfg.sky_bottom = Color("#FDE68A")
	elif biome_id == "boss_storm":
		cfg.sky_top = Color("#1E1B4B")
		cfg.sky_mid = Color("#4C1D95")
		cfg.sky_bottom = Color("#701A75")
	elif biome_id == "sky_fall":
		cfg.sky_top = Color("#082F49")
		cfg.sky_mid = Color("#0284C7")
		cfg.sky_bottom = Color("#BAE6FD")
	return cfg

func get_shop_powerups() -> Array[PowerUpConfig]:
	var defs: Array = [
		["aim_line", "SHOP_AIM_DESC", "PU_AIM", 150, Color("#059669"), Color("#6EE7B7")],
		["bomb", "SHOP_BOMB_DESC", "PU_BOMB", 220, Color("#1E293B"), Color("#94A3B8")],
		["fire", "SHOP_FIRE_DESC", "PU_FIRE", 260, Color("#9A3412"), Color("#FDBA74")],
		["rainbow", "SHOP_RAINBOW_DESC", "PU_RAINBOW", 280, Color("#7C3AED"), Color("#C4B5FD")],
		["lightning", "SHOP_LIGHTNING_DESC", "PU_LIGHTNING", 320, Color("#0284C7"), Color("#7DD3FC")],
	]
	var out: Array[PowerUpConfig] = []
	for d in defs:
		var res := PowerUpConfig.new()
		res.id = str(d[0])
		res.shop_desc_key = str(d[1])
		res.hud_key = str(d[2])
		res.coin_cost = int(d[3])
		res.bg_color = d[4]
		res.border_color = d[5]
		out.append(res)
	return out

func build_classic_level(level_id: int) -> LevelConfig:
	var lv: int = maxi(1, level_id)
	var cfg := LevelConfig.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = lv * 9157 + 421
	var all_cols: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"]
	var col_count: int = 4 if lv <= 4 else (5 if lv <= 14 else 6)
	var avail := PackedStringArray(all_cols.slice(0, col_count))
	var is_hard: bool = (lv % 5 == 0)
	var rows_count: int = mini(9, 4 + (lv / 3) + (1 if is_hard else 0))
	var grid_rows: Array = []
	var pattern: int = rng.randi_range(0, 2)

	for r in range(rows_count):
		var cols: int = HexGrid.max_cols(r)
		var row_arr: Array[String] = []
		for c in range(cols):
			if lv >= 3 and r >= rows_count - 2 and ((c + r) % 4 == 0) and rng.randf() < 0.35:
				row_arr.append(".")
				continue
			var color: String = avail[(r + c / 2 + lv) % avail.size()] if pattern == 0 else avail[rng.randi_range(0, avail.size() - 1)]
			if is_hard and r == rows_count - 1 and (c == 2 or c == cols - 3):
				row_arr.append("STONE")
			elif lv >= 6 and r >= 2 and rng.randf() < (0.12 if is_hard else 0.06):
				row_arr.append("ICE_" + color)
			elif lv >= 9 and r >= 3 and rng.randf() < 0.05:
				row_arr.append("LOCK_" + color)
			else:
				row_arr.append(color)
		grid_rows.append(row_arr)

	var rewards: Array[String] = ["bomb", "rainbow", "lightning", "fire"]
	var star3_shots: int = 25 + mini(10, (lv - 1) / 3) + (5 if is_hard else 0)
	var star2_shots: int = int(roundf(float(star3_shots) * 1.4))
	var star1_shots: int = star3_shots * 2

	cfg.level_id = lv
	cfg.mode = "CLASSIC"
	cfg.biome_id = "sky_islands"
	cfg.is_hard = is_hard
	cfg.star_shot_limits = PackedInt32Array([star3_shots, star2_shots, star1_shots])
	cfg.shots_limit = star1_shots
	cfg.star_thresholds = PackedInt32Array([1000 + lv * 180, 2200 + lv * 260, 3600 + lv * 340])
	cfg.available_colors = avail
	cfg.grid_rows = grid_rows
	cfg.chest_reward = rewards[(lv / 5) % rewards.size()] if is_hard else ""
	return cfg

static func compute_classic_stars(shots_used: int, limits: PackedInt32Array) -> int:
	if limits.size() >= 3:
		if shots_used <= limits[0]:
			return 3
		if shots_used <= limits[1]:
			return 2
	return 1

func start_level(level_id: int) -> void:
	play_mode = "CLASSIC"
	current_level_id = maxi(1, level_id)
	current_level_config = build_classic_level(current_level_id)
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func start_timed_mode(stage_id: int = 1) -> void:
	play_mode = "TIMED"
	timed_stage_id = maxi(1, stage_id)
	var cfg := LevelConfig.new()
	cfg.level_id = timed_stage_id
	cfg.mode = "TIMED"
	cfg.shape_name = ShapeGenerator.get_shape_for_stage(timed_stage_id)
	cfg.spin_mode = ShapeGenerator.get_spin_mode_for_stage(timed_stage_id)
	cfg.time_limit = maxf(48.0, 90.0 - float(mini(timed_stage_id - 1, 10)) * 3.5)
	cfg.spin_speed = minf(0.46, 0.15 + float(timed_stage_id - 1) * 0.025)
	cfg.biome_id = "sunset_bay"
	cfg.star_thresholds = PackedInt32Array([1800 + timed_stage_id * 150, 3200 + timed_stage_id * 220, 4800 + timed_stage_id * 300])
	if timed_stage_id <= 2:
		cfg.available_colors = PackedStringArray(["GREEN", "YELLOW", "PURPLE"])
	elif timed_stage_id <= 5:
		cfg.available_colors = PackedStringArray(["GREEN", "YELLOW", "PURPLE", "BLUE"])
	elif timed_stage_id <= 9:
		cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"])
	else:
		cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"])
	current_level_config = cfg
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func start_boss_mode(stage_id: int = 1) -> void:
	play_mode = "BOSS"
	boss_stage_id = maxi(1, stage_id)
	var cfg := LevelConfig.new()
	cfg.level_id = boss_stage_id
	cfg.mode = "BOSS"
	cfg.shape_name = ShapeGenerator.get_shape_for_stage(boss_stage_id + 1)
	cfg.spin_mode = "TORQUE"
	cfg.time_limit = 110.0
	cfg.spin_speed = 0.14
	cfg.boss_shift_interval = maxf(6.5, 11.0 - float(boss_stage_id - 1) * 0.5)
	cfg.boss_max_hp = 10 + (boss_stage_id - 1) * 2
	cfg.biome_id = "boss_storm"
	cfg.star_thresholds = PackedInt32Array([2400, 4200, 6000])
	cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"])
	current_level_config = cfg
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func build_skyfall_stage(stage_id: int) -> LevelConfig:
	var st: int = maxi(1, stage_id)
	var cfg := LevelConfig.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = st * 6311 + 907
	var all_cols: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"]
	var col_count: int = 4 if st <= 2 else (5 if st <= 6 else 6)
	var avail := PackedStringArray(all_cols.slice(0, col_count))
	var rows_count: int = mini(6, 4 + ((st - 1) / 3))
	var grid_rows: Array = []

	for r in range(rows_count):
		var cols: int = HexGrid.max_cols(r, 0)
		var row_arr: Array[String] = []
		var c: int = 0
		while c < cols:
			var color: String = avail[rng.randi_range(0, avail.size() - 1)]
			var run_len: int = mini(cols - c, rng.randi_range(1, 2))
			for _k in range(run_len):
				row_arr.append(color)
				c += 1
		grid_rows.append(row_arr)

	cfg.level_id = st
	cfg.mode = "SKY_FALL"
	cfg.biome_id = "sky_fall"
	cfg.shots_limit = 999
	cfg.star_thresholds = PackedInt32Array([2200 + st * 220, 4200 + st * 320, 6600 + st * 440])
	cfg.available_colors = avail
	cfg.grid_rows = grid_rows
	return cfg

func start_skyfall_mode(stage_id: int = 1) -> void:
	play_mode = "SKY_FALL"
	skyfall_stage_id = maxi(1, stage_id)
	current_level_config = build_skyfall_stage(skyfall_stage_id)
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func go_to_mode_hub() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu/ModeHub.tscn")

func go_to_level_map(mode: String = "CLASSIC") -> void:
	level_map_mode = mode
	play_mode = mode
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
