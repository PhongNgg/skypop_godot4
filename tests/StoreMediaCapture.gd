extends Node

const SCENE_MODE_HUB := "res://scenes/main_menu/ModeHub.tscn"
const SCENE_MAIN_MENU := "res://scenes/main_menu/MainMenu.tscn"
const SCENE_GAME := "res://scenes/gameplay/GameScene.tscn"

const OUT_SCREENSHOT_DIR := "res://store_assets/raw_screenshots"

@onready var scene_host: Node = $SceneHost


func _ready() -> void:
	# Hide debug PerfOverlay and banner gap during store media capture
	if has_node("/root/PerfOverlay"):
		get_node("/root/PerfOverlay").visible = false
	SaveManager.data["remove_ads"] = true
	SaveManager.data["unlocked_level"] = maxi(8, int(SaveManager.data.get("unlocked_level", 1)))
	SaveManager.data["coins"] = maxi(1250, int(SaveManager.data.get("coins", 0)))
	for lv in range(1, 8):
		SaveManager.data["level_stars"][str(lv)] = 3 if (lv % 2 == 1) else 2
	AdManager.hide_banner()

	var abs_dir := ProjectSettings.globalize_path(OUT_SCREENSHOT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	call_deferred("_run_capture")


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _clear_host() -> void:
	for ch in scene_host.get_children():
		scene_host.remove_child(ch)
		ch.free()


func _mount(scene_path: String) -> Node:
	_clear_host()
	var packed := load(scene_path) as PackedScene
	var inst := packed.instantiate()
	scene_host.add_child(inst)
	return inst


func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var vp_tex := get_viewport().get_texture()
	if vp_tex == null:
		return
	var img := vp_tex.get_image()
	if img != null and not img.is_empty():
		var path := ProjectSettings.globalize_path(OUT_SCREENSHOT_DIR + "/" + filename)
		img.save_png(path)
		print("[StoreCapture] Saved screenshot: ", filename, " (", img.get_width(), "x", img.get_height(), ")")


func _prepare_classic(lv: int) -> void:
	GameManager.play_mode = "CLASSIC"
	GameManager.current_level_id = lv
	GameManager.current_level_config = GameManager.build_classic_level(lv)


func _prepare_skyfall(stage_id: int) -> void:
	GameManager.play_mode = "SKY_FALL"
	GameManager.skyfall_stage_id = stage_id
	GameManager.current_level_config = GameManager.build_skyfall_stage(stage_id)


func _prepare_timed(stage_id: int) -> void:
	GameManager.play_mode = "TIMED"
	GameManager.timed_stage_id = stage_id
	var cfg := LevelConfig.new()
	cfg.level_id = stage_id
	cfg.mode = "TIMED"
	cfg.shape_name = ShapeGenerator.get_shape_for_stage(stage_id)
	cfg.spin_mode = ShapeGenerator.get_spin_mode_for_stage(stage_id)
	cfg.time_limit = 85.0
	cfg.spin_speed = 0.22
	cfg.biome_id = "sunset_bay"
	cfg.star_thresholds = PackedInt32Array([1800, 3200, 4800])
	cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"])
	GameManager.current_level_config = cfg


func _prepare_boss(stage_id: int) -> void:
	GameManager.play_mode = "BOSS"
	GameManager.boss_stage_id = stage_id
	var cfg := LevelConfig.new()
	cfg.level_id = stage_id
	cfg.mode = "BOSS"
	cfg.shape_name = ShapeGenerator.get_shape_for_stage(stage_id + 1)
	cfg.spin_mode = "TORQUE"
	cfg.time_limit = 110.0
	cfg.spin_speed = 0.14
	cfg.boss_shift_interval = 9.0
	cfg.boss_max_hp = 10
	cfg.biome_id = "boss_storm"
	cfg.star_thresholds = PackedInt32Array([2400, 4200, 6000])
	cfg.available_colors = PackedStringArray(["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"])
	GameManager.current_level_config = cfg


func _aim_and_shoot(gs: Node, target_x_ratio: float, target_y_ratio: float, aim_frames: int, capture_name: String = "") -> void:
	var vp := get_viewport().get_visible_rect().size
	var start_pt := Vector2(vp.x * 0.5, vp.y * 0.36)
	var end_pt := Vector2(vp.x * target_x_ratio, vp.y * target_y_ratio)
	for i in range(aim_frames):
		var t := float(i) / float(maxi(1, aim_frames - 1))
		var pt := start_pt.lerp(end_pt, smoothstep(0.0, 1.0, t))
		if gs != null and gs.has_method("_update_aim"):
			gs.call("_update_aim", pt)
		await get_tree().process_frame
		if not capture_name.is_empty() and i == aim_frames - 3:
			await _save_shot(capture_name)
	if gs != null and gs.has_method("_fire_bubble"):
		gs.call("_fire_bubble")


func _run_capture() -> void:
	print("[StoreCapture] Starting 30s Store Media Capture (900 frames @ 30 FPS)...")

	# ---------------------------------------------------------
	# 1. Home Screen (ModeHub) — 3.5s (105 frames)
	# ---------------------------------------------------------
	_mount(SCENE_MODE_HUB)
	await _wait_frames(45)
	await _save_shot("01_home_islands.png")
	await _wait_frames(60)

	# ---------------------------------------------------------
	# 2. Level Select Map (MainMenu) — 3.5s (105 frames)
	# ---------------------------------------------------------
	GameManager.level_map_mode = "CLASSIC"
	var mm := _mount(SCENE_MAIN_MENU)
	await _wait_frames(15)
	var scroll := mm.get_node_or_null("MapScroll") as ScrollContainer
	var start_s: float = float(scroll.scroll_vertical) if scroll != null else 0.0
	var target_s: float = maxf(0.0, start_s - 520.0)
	for i in range(90):
		if scroll != null:
			var t := float(i) / 89.0
			scroll.scroll_vertical = int(roundf(lerpf(start_s, target_s, smoothstep(0.0, 1.0, t))))
		await get_tree().process_frame
		if i == 42:
			await _save_shot("02_level_map.png")

	# ---------------------------------------------------------
	# 3. Classic Mode Gameplay — 6.0s (180 frames)
	# ---------------------------------------------------------
	_prepare_classic(2)
	var gs_classic := _mount(SCENE_GAME)
	await _wait_frames(20)
	await _aim_and_shoot(gs_classic, 0.36, 0.30, 32, "03_classic_gameplay.png")
	await _wait_frames(32)
	await _aim_and_shoot(gs_classic, 0.64, 0.30, 26)
	await _wait_frames(32)
	await _aim_and_shoot(gs_classic, 0.50, 0.28, 22)
	await _wait_frames(16)

	# ---------------------------------------------------------
	# 4. Sky Fall Mode — 4.0s (120 frames)
	# ---------------------------------------------------------
	_prepare_skyfall(1)
	var gs_sf := _mount(SCENE_GAME)
	await _wait_frames(20)
	await _aim_and_shoot(gs_sf, 0.42, 0.32, 32, "04_skyfall_mode.png")
	await _wait_frames(34)
	await _aim_and_shoot(gs_sf, 0.62, 0.32, 22)
	await _wait_frames(12)

	# ---------------------------------------------------------
	# 5. Timed Spin Mode — 4.0s (120 frames)
	# ---------------------------------------------------------
	_prepare_timed(1)
	var gs_tm := _mount(SCENE_GAME)
	await _wait_frames(20)
	await _aim_and_shoot(gs_tm, 0.55, 0.36, 32, "05_timed_spin_mode.png")
	await _wait_frames(34)
	await _aim_and_shoot(gs_tm, 0.40, 0.36, 22)
	await _wait_frames(12)

	# ---------------------------------------------------------
	# 6. Boss Battle Mode — 4.0s (120 frames)
	# ---------------------------------------------------------
	_prepare_boss(1)
	var gs_boss := _mount(SCENE_GAME)
	await _wait_frames(20)
	await _aim_and_shoot(gs_boss, 0.50, 0.34, 32, "06_boss_battle.png")
	await _wait_frames(34)
	await _aim_and_shoot(gs_boss, 0.44, 0.34, 22)
	await _wait_frames(12)

	# ---------------------------------------------------------
	# 7. Completed Victory + 3 Stars Celebration — 5.0s (150 frames)
	# ---------------------------------------------------------
	_prepare_classic(2)
	var gs_win := _mount(SCENE_GAME)
	await _wait_frames(12)
	if gs_win != null and gs_win.has_method("_show_end_popup"):
		gs_win.set("score", 14850)
		gs_win.call("_show_end_popup", true, 3, 25)
	await _wait_frames(68)
	await _save_shot("07_victory_rewards.png")
	await _wait_frames(70)

	print("[StoreCapture] Finished! Quitting cleanly.")
	get_tree().quit(0)
