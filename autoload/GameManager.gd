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

func _classic_cluster_size(board: Array, start: Vector2i, col: String) -> int:
	var visited: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var cnt: int = 0
	var rows_n: int = board.size()
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		cnt += 1
		for nb: Vector2i in HexGrid.get_neighbors(cur):
			if visited.has(nb) or nb.y < 0 or nb.y >= rows_n:
				continue
			var r_arr: Array = board[nb.y]
			if nb.x >= 0 and nb.x < r_arr.size() and str(r_arr[nb.x]) == col:
				visited[nb] = true
				queue.append(nb)
	return cnt

func _generate_clustered_board(
	rows_count: int,
	avail: PackedStringArray,
	rng: RandomNumberGenerator,
	max_cluster: int,
	pair_chance: float,
	max_singleton_ratio: float
) -> Array:
	var base_colors: Array = []
	for r: int in range(rows_count):
		var cols: int = HexGrid.max_cols(r)
		var row_c: Array[String] = []
		for _c: int in range(cols):
			row_c.append("")
		base_colors.append(row_c)

	for r: int in range(rows_count):
		var cols: int = HexGrid.max_cols(r)
		for c: int in range(cols):
			var cell := Vector2i(c, r)
			var nb_cols: Array[String] = []
			for nb: Vector2i in HexGrid.get_neighbors(cell):
				if nb.y >= 0 and nb.y < rows_count and nb.x >= 0 and nb.x < (base_colors[nb.y] as Array).size():
					var nc: String = str((base_colors[nb.y] as Array)[nb.x])
					if not nc.is_empty() and not nb_cols.has(nc):
						nb_cols.append(nc)

			var safe_pair_cols: Array[String] = []
			var fresh_cols: Array[String] = []
			for cand_col: String in avail:
				(base_colors[r] as Array)[c] = cand_col
				var sz: int = _classic_cluster_size(base_colors, cell, cand_col)
				if nb_cols.has(cand_col):
					if sz <= max_cluster:
						safe_pair_cols.append(cand_col)
				else:
					fresh_cols.append(cand_col)
			(base_colors[r] as Array)[c] = ""

			var chosen: String = avail[rng.randi_range(0, avail.size() - 1)]
			if not safe_pair_cols.is_empty() and rng.randf() < pair_chance:
				chosen = safe_pair_cols[rng.randi_range(0, safe_pair_cols.size() - 1)]
			elif not fresh_cols.is_empty():
				chosen = fresh_cols[rng.randi_range(0, fresh_cols.size() - 1)]
			elif not safe_pair_cols.is_empty():
				chosen = safe_pair_cols[rng.randi_range(0, safe_pair_cols.size() - 1)]
			(base_colors[r] as Array)[c] = chosen

	# Singleton ceiling pass: eliminate random RNG spikes above max_singleton_ratio while preserving max_cluster
	var total_cells: int = 0
	var singletons: Array[Vector2i] = []
	for r: int in range(rows_count):
		var row_c: Array = base_colors[r]
		for c: int in range(row_c.size()):
			total_cells += 1
			var cell := Vector2i(c, r)
			if _classic_cluster_size(base_colors, cell, str(row_c[c])) == 1:
				singletons.append(cell)
	var max_sgl: int = int(floorf(float(total_cells) * max_singleton_ratio))
	if singletons.size() > max_sgl:
		for i: int in range(singletons.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: Vector2i = singletons[i]
			singletons[i] = singletons[j]
			singletons[j] = tmp
		var cur_sgl: int = singletons.size()
		for scell: Vector2i in singletons:
			if cur_sgl <= max_sgl:
				break
			var orig_col: String = str((base_colors[scell.y] as Array)[scell.x])
			if _classic_cluster_size(base_colors, scell, orig_col) != 1:
				continue
			for nb: Vector2i in HexGrid.get_neighbors(scell):
				if nb.y < 0 or nb.y >= rows_count or nb.x < 0 or nb.x >= (base_colors[nb.y] as Array).size():
					continue
				var nb_col: String = str((base_colors[nb.y] as Array)[nb.x])
				if nb_col == orig_col:
					continue
				(base_colors[scell.y] as Array)[scell.x] = nb_col
				if _classic_cluster_size(base_colors, scell, nb_col) <= max_cluster:
					cur_sgl -= 1
					break
				(base_colors[scell.y] as Array)[scell.x] = orig_col
	return base_colors

func _shuffle_cells(cells: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i: int in range(cells.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = cells[i]
		cells[i] = cells[j]
		cells[j] = tmp

func build_classic_level(level_id: int) -> LevelConfig:
	var lv: int = maxi(1, level_id)
	var cfg := LevelConfig.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = lv * 9157 + 421
	var all_cols: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"]

	# Playliner 5/10-level Sawtooth Curve: FTUE (1-4), Mini-Hard (5), then [RELIEF, FLOW, MEDIUM, TENSION, HARD/SUPER_HARD]
	var wave_pos: int = (lv - 1) % 5 # 0:+1 Relief, 1:+2 Flow, 2:+3 Medium, 3:+4 Tension, 4:+5 Hard/SuperHard
	var tier: int = (lv - 1) / 5
	var is_hard: bool = (lv % 5 == 0)
	var is_super_hard: bool = (lv % 10 == 0)

	var wave_role: String = "FTUE"
	var col_count: int = 4
	var rows_count: int = 4
	var max_cluster: int = 3
	var pair_chance: float = 0.74
	var max_sgl_ratio: float = 0.16
	var wave_sh_mult: float = 0.72
	var stone_target: int = 0
	var ice_target: int = 0
	var lock_target: int = 0

	if lv <= 4:
		wave_role = "FTUE"
		col_count = 4
		rows_count = 4 if lv <= 2 else 5
		max_cluster = 3
		pair_chance = 0.76 - float(lv - 1) * 0.03
		max_sgl_ratio = 0.14 + float(lv - 1) * 0.02
		wave_sh_mult = 0.72 - float(lv - 1) * 0.01
	elif lv == 5:
		# Gentle first Hard milestone (FTUE graduation, avoids sudden +61% cliff)
		wave_role = "HARD"
		col_count = 5
		rows_count = 6
		max_cluster = 2
		pair_chance = 0.62
		max_sgl_ratio = 0.22
		wave_sh_mult = 0.64
		stone_target = 2
	else:
		var base_cols: int = 5 if tier <= 2 else 6
		var base_rows: int = mini(9, 6 + (tier - 1))
		match wave_pos:
			0: # RELIEF (+1 after Hard/Super Hard): clear -25%..-35% breather valley!
				wave_role = "RELIEF"
				col_count = maxi(4, base_cols - 1)
				rows_count = clampi(base_rows - 1, 5, 7)
				max_cluster = 3 if lv <= 16 else 2
				pair_chance = 0.78
				max_sgl_ratio = 0.14
				wave_sh_mult = 0.78
				ice_target = clampi(3 + (tier - 1) / 2, 3, 5)
				lock_target = clampi(2 + (tier - 2) / 2, 2, 3) if lv >= 9 else 0
			1: # FLOW (+2): steady mastery rhythm
				wave_role = "FLOW"
				col_count = base_cols
				rows_count = clampi(base_rows, 6, 8)
				max_cluster = 2
				pair_chance = 0.66
				max_sgl_ratio = 0.20
				wave_sh_mult = 0.72
				ice_target = clampi(3 + tier / 2, 3, 7)
				lock_target = clampi(2 + (tier - 1) / 2, 2, 4) if lv >= 9 else 0
			2: # MEDIUM (+3): moderate escalation
				wave_role = "MEDIUM"
				col_count = base_cols
				rows_count = clampi(base_rows, 6, 9)
				max_cluster = 2
				pair_chance = 0.58
				max_sgl_ratio = 0.24
				wave_sh_mult = 0.68
				ice_target = clampi(4 + tier / 2, 4, 8)
				lock_target = clampi(2 + tier / 2, 2, 5) if lv >= 9 else 0
			3: # TENSION (+4): pre-peak pressure
				wave_role = "TENSION"
				col_count = base_cols
				rows_count = clampi(base_rows + 1, 7, 9)
				max_cluster = 2
				pair_chance = 0.52
				max_sgl_ratio = 0.27
				wave_sh_mult = 0.65
				ice_target = clampi(4 + (tier + 1) / 2, 4, 9)
				lock_target = clampi(3 + tier / 2, 2, 6) if lv >= 9 else 0
			_: # HARD (15, 25...) / SUPER_HARD (10, 20, 30...)
				wave_role = "SUPER_HARD" if is_super_hard else "HARD"
				col_count = 6 if (lv >= 15) else 5
				rows_count = mini(10, base_rows + (2 if is_super_hard else 1))
				max_cluster = 2
				pair_chance = 0.42 if is_super_hard else 0.46
				max_sgl_ratio = 0.30 if is_super_hard else 0.28
				wave_sh_mult = 0.58 if is_super_hard else 0.61
				stone_target = 3 if (lv >= 15) else 2
				ice_target = clampi((6 if is_super_hard else 5) + tier, 6, 12)
				lock_target = clampi((4 if is_super_hard else 3) + tier, 3, 8) if lv >= 9 else 0

	var avail := PackedStringArray(all_cols.slice(0, col_count))
	var base_colors: Array = _generate_clustered_board(rows_count, avail, rng, max_cluster, pair_chance, max_sgl_ratio)

	# Pass 2: carve clean structural cutouts on bottom rows (guaranteed connected to row 0)
	var grid_rows: Array = []
	var total_bubbles: int = 0
	for r: int in range(rows_count):
		var row_c: Array = base_colors[r]
		var cols: int = row_c.size()
		var row_arr: Array[String] = []
		for c: int in range(cols):
			if lv >= 3 and r >= rows_count - 2 and ((c + r + lv) % 4 == 0) and rng.randf() < 0.35:
				row_arr.append(".")
				continue
			row_arr.append(str(row_c[c]))
			total_bubbles += 1
		grid_rows.append(row_arr)

	# Pass 3: deterministic guaranteed placement for STONE, ICE (Lv 6+), and LOCKED (Lv 9+)
	var stone_row: int = maxi(1, rows_count / 2)
	var occupied_special: Dictionary = {}
	var placed_stones: int = 0
	if stone_target > 0:
		var s_cols: int = (grid_rows[stone_row] as Array).size()
		var stone_cols: Array[int] = [2, s_cols - 3, s_cols / 2]
		for sc: int in stone_cols:
			if placed_stones >= stone_target:
				break
			if sc >= 0 and sc < s_cols and str((grid_rows[stone_row] as Array)[sc]) != ".":
				(grid_rows[stone_row] as Array)[sc] = "STONE"
				occupied_special[Vector2i(sc, stone_row)] = true
				placed_stones += 1

	var eligible: Array[Vector2i] = []
	for r: int in range(2, rows_count):
		var row_arr: Array = grid_rows[r]
		for c: int in range(row_arr.size()):
			var pos := Vector2i(c, r)
			if str(row_arr[c]) != "." and not occupied_special.has(pos):
				eligible.append(pos)
	_shuffle_cells(eligible, rng)

	var pick_idx: int = 0
	var shield_count: int = 0
	for _k: int in range(ice_target):
		if pick_idx >= eligible.size():
			break
		var p: Vector2i = eligible[pick_idx]
		pick_idx += 1
		(grid_rows[p.y] as Array)[p.x] = "ICE_" + str((grid_rows[p.y] as Array)[p.x])
		shield_count += 1
	for _k: int in range(lock_target):
		if pick_idx >= eligible.size():
			break
		var p: Vector2i = eligible[pick_idx]
		pick_idx += 1
		(grid_rows[p.y] as Array)[p.x] = "LOCK_" + str((grid_rows[p.y] as Array)[p.x])
		shield_count += 1

	# Shot budget scales directly with board work & Playliner archetype (Hard/Super Hard strictly tighter than Relief!)
	var color_pad: float = 0.0 if col_count <= 4 else (0.03 if col_count == 5 else 0.06)
	var effective_work: float = float(total_bubbles) + float(shield_count) * 0.45 + float(placed_stones) * 0.50
	var star1_shots: int = maxi(26, int(roundf(effective_work * (wave_sh_mult + color_pad))))
	var star2_shots: int = mini(star1_shots - 4, int(roundf(float(star1_shots) * 0.80)))
	var star3_shots: int = mini(star2_shots - 4, int(roundf(float(star1_shots) * 0.60)))

	var rewards: Array[String] = ["bomb", "rainbow", "lightning", "fire"]
	cfg.level_id = lv
	cfg.mode = "CLASSIC"
	cfg.biome_id = "sky_islands"
	cfg.is_hard = is_hard
	cfg.is_super_hard = is_super_hard
	cfg.wave_role = wave_role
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

static func compute_win_reward_coins(mode: String, stars: int, prev_stars: int, was_cleared: bool) -> int:
	if mode == "TIMED" or mode == "BOSS":
		return 0
	var clamped_stars: int = clampi(stars, 1, 3)
	var clamped_prev: int = clampi(prev_stars, 0, 3)
	var first_clear_tiers: Array[int]
	var replay_tiers: Array[int]
	if mode == "SKY_FALL":
		first_clear_tiers = [0, 20, 30, 45]
		replay_tiers = [0, 6, 9, 12]
	else:
		first_clear_tiers = [0, 15, 25, 40]
		replay_tiers = [0, 5, 8, 10]
	if not was_cleared:
		return first_clear_tiers[clamped_stars]
	var replay_reward: int = replay_tiers[clamped_stars]
	if clamped_stars > clamped_prev:
		var upgrade_delta: int = first_clear_tiers[clamped_stars] - first_clear_tiers[clamped_prev]
		return maxi(replay_reward, upgrade_delta)
	return replay_reward

func start_level(level_id: int) -> void:
	play_mode = "CLASSIC"
	current_level_id = maxi(1, level_id)
	current_level_config = build_classic_level(current_level_id)
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func build_timed_stage(stage_id: int = 1) -> LevelConfig:
	var st: int = maxi(1, stage_id)
	var cfg := LevelConfig.new()
	cfg.level_id = st
	cfg.mode = "TIMED"
	cfg.shape_name = ShapeGenerator.get_shape_for_stage(st)
	cfg.spin_mode = ShapeGenerator.get_spin_mode_for_stage(st)
	cfg.biome_id = "sunset_bay"
	var cols_arr: Array[String]
	if st <= 2:
		cols_arr = ["RED", "BLUE", "GREEN", "YELLOW"]
	elif st <= 6:
		cols_arr = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"]
	else:
		cols_arr = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"]
	cfg.available_colors = PackedStringArray(cols_arr)

	var metrics: Dictionary = ShapeGenerator.count_shape_metrics(cfg.shape_name, cols_arr, st, false)
	var shape_total: int = int(metrics.get("total", 48))
	var shape_shields: int = int(metrics.get("shields", 0))
	var shape_time_adj: float = (float(shape_total) - 48.0) * 0.45
	cfg.time_limit = clampf(maxf(42.0, 72.0 - float(st - 1) * 2.5) + shape_time_adj, 38.0, 82.0)
	cfg.spin_speed = minf(0.62, 0.22 + float(st - 1) * 0.035)

	var col_f: float = 0.40 if cols_arr.size() <= 4 else (0.45 if cols_arr.size() == 5 else 0.50)
	var star3_shots: int = maxi(15, int(roundf(float(shape_total) * col_f + float(shape_shields) * 0.5)))
	var star2_shots: int = maxi(star3_shots + 4, int(roundf(float(star3_shots) * 1.38)))
	var star1_shots: int = maxi(star2_shots + 6, int(roundf(float(star3_shots) * 1.90)))
	cfg.star_shot_limits = PackedInt32Array([star3_shots, star2_shots, star1_shots])
	cfg.shots_limit = 999
	cfg.star_thresholds = PackedInt32Array([1800, 3200, 4800])
	return cfg

func start_timed_mode(stage_id: int = 1) -> void:
	play_mode = "TIMED"
	timed_stage_id = maxi(1, stage_id)
	current_level_config = build_timed_stage(timed_stage_id)
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func build_boss_stage(stage_id: int = 1) -> LevelConfig:
	var st: int = maxi(1, stage_id)
	var cfg := LevelConfig.new()
	cfg.level_id = st
	cfg.mode = "BOSS"
	cfg.shape_name = ShapeGenerator.get_shape_for_stage(st + 1)
	cfg.spin_mode = "TORQUE"
	cfg.time_limit = maxf(60.0, 85.0 - float(st - 1) * 2.5)
	cfg.spin_speed = minf(0.46, 0.22 + float(st - 1) * 0.025)
	cfg.boss_shift_interval = maxf(5.0, 9.0 - float(st - 1) * 0.45)
	cfg.boss_max_hp = mini(26, 8 + (st - 1) * 2)
	cfg.biome_id = "boss_storm"
	if st <= 3:
		cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"])
	else:
		cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"])

	var per_hp: float = 2.2 if cfg.available_colors.size() <= 5 else 2.5
	var star3_shots: int = int(roundf(10.0 + float(cfg.boss_max_hp) * per_hp))
	var star2_shots: int = maxi(star3_shots + 6, int(roundf(float(star3_shots) * 1.36)))
	var star1_shots: int = maxi(star2_shots + 8, int(roundf(float(star3_shots) * 1.85)))
	cfg.star_shot_limits = PackedInt32Array([star3_shots, star2_shots, star1_shots])
	cfg.shots_limit = 999
	cfg.star_thresholds = PackedInt32Array([2400, 4200, 6000])
	return cfg

func start_boss_mode(stage_id: int = 1) -> void:
	play_mode = "BOSS"
	boss_stage_id = maxi(1, stage_id)
	current_level_config = build_boss_stage(boss_stage_id)
	CrashlyticsManager.set_gameplay_context(play_mode, current_level_config.level_id if current_level_config != null else 1)
	AdManager.on_level_started()
	get_tree().change_scene_to_file("res://scenes/gameplay/GameScene.tscn")

func build_skyfall_stage(stage_id: int) -> LevelConfig:
	var st: int = maxi(1, stage_id)
	var cfg := LevelConfig.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = st * 6311 + 907
	var all_cols: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE", "PINK"]

	# Playliner 5/10-stage Sawtooth Curve for Sky Fall (Chest stages 5, 10, 15, 20 are true Hard/Super Hard peaks!)
	var wave_pos: int = (st - 1) % 5 # 0:+1 Relief, 1:+2 Flow, 2:+3 Medium, 3:+4 Tension, 4:+5 Hard/SuperHard
	var tier: int = (st - 1) / 5
	var is_hard: bool = (st % 5 == 0)
	var is_super_hard: bool = (st % 10 == 0)

	var wave_role: String = "FTUE"
	var col_count: int = 4
	var rows_count: int = 4
	var max_cluster: int = 3
	var pair_chance: float = 0.74
	var max_sgl_ratio: float = 0.14
	var sf_interval: float = 14.0
	var sf_ice: int = 0
	var sf_lock: int = 0
	var sf_stone: int = 0

	if st <= 4:
		wave_role = "FTUE"
		col_count = 4 if st <= 3 else 5
		rows_count = 4 if st <= 3 else 5
		max_cluster = 3
		pair_chance = 0.76 - float(st - 1) * 0.03
		max_sgl_ratio = 0.14 + float(st - 1) * 0.02
		sf_interval = 14.5 - float(st - 1) * 0.5
	elif st == 5:
		wave_role = "HARD"
		col_count = 5
		rows_count = 5
		max_cluster = 2
		pair_chance = 0.56
		max_sgl_ratio = 0.22
		sf_interval = 10.8
	else:
		var base_cols: int = 5 if tier <= 1 else 6
		var base_int: float = maxf(8.5, 12.0 - float(tier - 1) * 0.85)
		match wave_pos:
			0: # RELIEF (+1: St 6, 11, 16, 21...): clear breather valley!
				wave_role = "RELIEF"
				col_count = maxi(4, base_cols - 1)
				rows_count = 4 if st <= 11 else 5
				max_cluster = 3 if st <= 11 else 2
				pair_chance = 0.78
				max_sgl_ratio = 0.14
				sf_interval = minf(13.5, base_int + 2.0)
				sf_ice = clampi(2 + (tier - 1) / 2, 2, 3)
				sf_lock = 2 if st >= 10 else 0
			1: # FLOW (+2)
				wave_role = "FLOW"
				col_count = base_cols
				rows_count = 5
				max_cluster = 2
				pair_chance = 0.66
				max_sgl_ratio = 0.18
				sf_interval = base_int + 0.8
				sf_ice = clampi(2 + tier / 2, 2, 4)
				sf_lock = clampi(2 + (tier - 1) / 2, 2, 3) if st >= 10 else 0
			2: # MEDIUM (+3)
				wave_role = "MEDIUM"
				col_count = base_cols
				rows_count = 5 if st <= 13 else 6
				max_cluster = 2
				pair_chance = 0.58
				max_sgl_ratio = 0.22
				sf_interval = base_int
				sf_ice = clampi(3 + tier / 2, 3, 5)
				sf_lock = clampi(2 + tier / 2, 2, 3) if st >= 10 else 0
			3: # TENSION (+4)
				wave_role = "TENSION"
				col_count = base_cols
				rows_count = 6
				max_cluster = 2
				pair_chance = 0.52
				max_sgl_ratio = 0.25
				sf_interval = maxf(7.5, base_int - 0.7)
				sf_ice = clampi(3 + (tier + 1) / 2, 3, 6)
				sf_lock = clampi(2 + tier / 2, 2, 4) if st >= 10 else 0
			_: # HARD (15, 25...) / SUPER_HARD (10, 20, 30...)
				wave_role = "SUPER_HARD" if is_super_hard else "HARD"
				col_count = 6 if (st >= 10) else 5
				rows_count = 6
				max_cluster = 2
				pair_chance = 0.42 if is_super_hard else 0.46
				max_sgl_ratio = 0.28 if is_super_hard else 0.26
				sf_interval = maxf(6.5 if is_super_hard else 7.2, base_int - (2.0 if is_super_hard else 1.4))
				sf_ice = clampi((4 if is_super_hard else 3) + tier, 4, 7)
				sf_lock = clampi((3 if is_super_hard else 2) + tier / 2, 2, 5) if st >= 10 else 0
				sf_stone = 2 if is_super_hard else 0

	var avail := PackedStringArray(all_cols.slice(0, col_count))
	var grid_rows: Array = _generate_clustered_board(rows_count, avail, rng, max_cluster, pair_chance, max_sgl_ratio)
	var total_bubbles: int = 0
	for r: int in range(rows_count):
		total_bubbles += (grid_rows[r] as Array).size()

	# Place optional STONE anchors on Super Hard Sky Fall stages (row 2, cuttable from above)
	var occupied_sf: Dictionary = {}
	if sf_stone > 0 and rows_count >= 4:
		var s_row: int = 2
		var s_cols: int = (grid_rows[s_row] as Array).size()
		for sc: int in [2, s_cols - 3]:
			if sc >= 0 and sc < s_cols:
				(grid_rows[s_row] as Array)[sc] = "STONE"
				occupied_sf[Vector2i(sc, s_row)] = true

	var sf_eligible: Array[Vector2i] = []
	for r: int in range(2, rows_count):
		for c: int in range((grid_rows[r] as Array).size()):
			var pos := Vector2i(c, r)
			if not occupied_sf.has(pos):
				sf_eligible.append(pos)
	_shuffle_cells(sf_eligible, rng)

	var sf_pick: int = 0
	var shield_count: int = 0
	for _k: int in range(sf_ice):
		if sf_pick >= sf_eligible.size():
			break
		var p: Vector2i = sf_eligible[sf_pick]
		sf_pick += 1
		(grid_rows[p.y] as Array)[p.x] = "ICE_" + str((grid_rows[p.y] as Array)[p.x])
		shield_count += 1
	for _k: int in range(sf_lock):
		if sf_pick >= sf_eligible.size():
			break
		var p: Vector2i = sf_eligible[sf_pick]
		sf_pick += 1
		(grid_rows[p.y] as Array)[p.x] = "LOCK_" + str((grid_rows[p.y] as Array)[p.x])
		shield_count += 1

	var col_f: float = 0.40 if col_count <= 4 else (0.44 if col_count == 5 else 0.48)
	var star3_shots: int = maxi(16, int(roundf(float(total_bubbles) * col_f + float(shield_count) * 0.50)))
	var star2_shots: int = maxi(star3_shots + 5, int(roundf(float(star3_shots) * 1.38)))
	var star1_shots: int = maxi(star2_shots + 8, int(roundf(float(star3_shots) * 1.90)))

	cfg.level_id = st
	cfg.mode = "SKY_FALL"
	cfg.biome_id = "sky_fall"
	cfg.is_hard = is_hard
	cfg.is_super_hard = is_super_hard
	cfg.wave_role = wave_role
	cfg.skyfall_interval = sf_interval
	cfg.shots_limit = 999
	cfg.star_shot_limits = PackedInt32Array([star3_shots, star2_shots, star1_shots])
	cfg.star_thresholds = PackedInt32Array([2200, 4200, 6600])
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
