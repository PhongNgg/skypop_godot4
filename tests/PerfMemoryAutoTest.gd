extends Node

const SCENE_MODE_HUB := "res://scenes/main_menu/ModeHub.tscn"
const SCENE_MAIN_MENU := "res://scenes/main_menu/MainMenu.tscn"
const SCENE_GAME := "res://scenes/gameplay/GameScene.tscn"

const LEAK_CYCLES := 5
const SETTLE_FRAMES := 3
const PERF_FRAMES := 90

const MAX_RAM_DELTA_MB := 8.0
const MIN_AVG_FPS := 52.0
const MAX_DRAW_CALLS := 200

@onready var scene_host: Node = $SceneHost
@onready var report_panel: PanelContainer = $ReportLayer/ReportPanel
@onready var report_label: Label = $ReportLayer/ReportPanel/ReportLabel

var _lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_style_report_ui()
	_log("=== SkyPop Perf & Memory Auto-Test ===")
	call_deferred("_run_all_tests")


func _style_report_ui() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.88)
	sb.border_color = Color(0.45, 0.78, 1.0, 0.65)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 14.0
	sb.content_margin_bottom = 14.0
	report_panel.add_theme_stylebox_override("panel", sb)
	report_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	report_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	report_label.add_theme_font_size_override("font_size", 24)
	report_label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))


func _log(msg: String) -> void:
	_lines.append(msg)
	report_label.text = "\n".join(_lines)
	print("[PerfAutoTest] " + msg)


func _wait_frames(count: int) -> void:
	for _i in range(count):
		await get_tree().process_frame


func _get_static_ram_mb() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)


func _get_orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _get_draw_calls() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _clear_scene_host() -> void:
	var children := scene_host.get_children()
	for child in children:
		scene_host.remove_child(child)
		child.free()


func _mount_scene(scene_path: String) -> Node:
	_clear_scene_host()
	if scene_path == SCENE_GAME:
		GameManager.play_mode = "CLASSIC"
		GameManager.current_level_id = 1
		GameManager.current_level_config = GameManager.build_classic_level(1)
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Failed to load scene: " + scene_path)
		return null
	var inst := packed.instantiate()
	scene_host.add_child(inst)
	return inst


func _run_all_tests() -> void:
	await _wait_frames(3)

	# ---------------------------------------------------------
	# Step 0: Warmup + Baseline
	# ---------------------------------------------------------
	_log("Warmup: ModeHub -> MainMenu -> GameScene -> Clear...")
	_mount_scene(SCENE_MODE_HUB)
	await _wait_frames(SETTLE_FRAMES)
	_mount_scene(SCENE_MAIN_MENU)
	await _wait_frames(SETTLE_FRAMES)
	_mount_scene(SCENE_GAME)
	await _wait_frames(SETTLE_FRAMES)
	_clear_scene_host()
	await _wait_frames(6)

	var base_ram_mb: float = _get_static_ram_mb()
	var base_orphans: int = _get_orphan_count()
	_log("Baseline: RAM=%.2f MB | Orphans=%d" % [base_ram_mb, base_orphans])

	# ---------------------------------------------------------
	# Test 1: Memory Leak & Orphan Nodes (5 cycles)
	# ---------------------------------------------------------
	_log("Running Test 1: Memory & Orphans (%d cycles)..." % LEAK_CYCLES)
	for cycle in range(1, LEAK_CYCLES + 1):
		_mount_scene(SCENE_MODE_HUB)
		await _wait_frames(SETTLE_FRAMES)
		_mount_scene(SCENE_MAIN_MENU)
		await _wait_frames(SETTLE_FRAMES)
		_mount_scene(SCENE_GAME)
		await _wait_frames(SETTLE_FRAMES)
		_clear_scene_host()
		await _wait_frames(4)

	var end_ram_mb: float = _get_static_ram_mb()
	var end_orphans: int = _get_orphan_count()
	var ram_delta_mb: float = end_ram_mb - base_ram_mb
	var orphan_delta: int = end_orphans - base_orphans

	if orphan_delta > 0:
		print("[PerfAutoTest] Detected orphan leak (delta=%d). Dumping orphan nodes:" % orphan_delta)
		print_orphan_nodes()

	var test1_pass := (orphan_delta == 0) and (ram_delta_mb <= MAX_RAM_DELTA_MB)
	_log("[%s] Test 1 (Leak/Orphan): orphan_delta=%d (req 0), ram_delta=%+.2f MB (req <= %.1f MB)" % [
		"PASS" if test1_pass else "FAIL",
		orphan_delta,
		ram_delta_mb,
		MAX_RAM_DELTA_MB,
	])

	# ---------------------------------------------------------
	# Test 2: Level Screen (MainMenu) Scroll FPS & Draw Calls (90 frames)
	# ---------------------------------------------------------
	# Temporarily disable VSync during benchmark so OS/driver 30Hz power-saving VSync
	# does not mask true frame throughput; restored right after Test 3.
	var prev_vsync := DisplayServer.window_get_vsync_mode()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

	_log("Running Test 2: MainMenu scroll (%d frames)..." % PERF_FRAMES)
	var main_menu := _mount_scene(SCENE_MAIN_MENU)
	await _wait_frames(5)

	var scroll_node := main_menu.get_node_or_null("MapScroll") as ScrollContainer if main_menu != null else null
	var max_scroll: float = 0.0
	if main_menu != null and main_menu.has_method("_get_max_scroll"):
		max_scroll = float(main_menu.call("_get_max_scroll"))
	elif scroll_node != null and scroll_node.get_child_count() > 0:
		var content := scroll_node.get_child(0) as Control
		if content != null:
			max_scroll = maxf(0.0, content.size.y - scroll_node.size.y)

	var t2_max_draws: int = 0
	var t2_start_usec: int = Time.get_ticks_usec()
	for i in range(PERF_FRAMES):
		if scroll_node != null and max_scroll > 0.0:
			var phase: float = float(i) / float(maxi(1, PERF_FRAMES - 1))
			var wave: float = 0.5 - 0.5 * cos(phase * TAU * 2.0)
			var target_y: float = wave * max_scroll
			scroll_node.scroll_vertical = int(roundf(target_y))
		await get_tree().process_frame
		t2_max_draws = maxi(t2_max_draws, _get_draw_calls())

	var t2_elapsed_sec: float = maxf(0.001, float(Time.get_ticks_usec() - t2_start_usec) / 1_000_000.0)
	var t2_avg_fps: float = float(PERF_FRAMES) / t2_elapsed_sec
	var test2_pass := (t2_avg_fps >= MIN_AVG_FPS) and (t2_max_draws <= MAX_DRAW_CALLS)
	_log("[%s] Test 2 (MainMenu Scroll): avg_fps=%.1f (req >= %.0f), max_draws=%d (req <= %d)" % [
		"PASS" if test2_pass else "FAIL",
		t2_avg_fps,
		MIN_AVG_FPS,
		t2_max_draws,
		MAX_DRAW_CALLS,
	])

	_clear_scene_host()
	await _wait_frames(3)

	# ---------------------------------------------------------
	# Test 3: Gameplay (GameScene Classic) FPS & Draw Calls (90 frames)
	# ---------------------------------------------------------
	_log("Running Test 3: GameScene Classic (%d frames)..." % PERF_FRAMES)
	_mount_scene(SCENE_GAME)
	await _wait_frames(5)

	var t3_max_draws: int = 0
	var t3_start_usec: int = Time.get_ticks_usec()
	for _i in range(PERF_FRAMES):
		await get_tree().process_frame
		t3_max_draws = maxi(t3_max_draws, _get_draw_calls())

	var t3_elapsed_sec: float = maxf(0.001, float(Time.get_ticks_usec() - t3_start_usec) / 1_000_000.0)
	var t3_avg_fps: float = float(PERF_FRAMES) / t3_elapsed_sec
	var test3_pass := (t3_avg_fps >= MIN_AVG_FPS) and (t3_max_draws <= MAX_DRAW_CALLS)
	_log("[%s] Test 3 (GameScene Classic): avg_fps=%.1f (req >= %.0f), max_draws=%d (req <= %d)" % [
		"PASS" if test3_pass else "FAIL",
		t3_avg_fps,
		MIN_AVG_FPS,
		t3_max_draws,
		MAX_DRAW_CALLS,
	])

	_clear_scene_host()
	DisplayServer.window_set_vsync_mode(prev_vsync)
	await _wait_frames(3)

	# ---------------------------------------------------------
	# Summary
	# ---------------------------------------------------------
	var all_passed := test1_pass and test2_pass and test3_pass
	_log("======================================")
	_log("FINAL RESULT: %s" % ("PASSED" if all_passed else "FAILED"))
	report_label.add_theme_color_override(
		"font_color",
		Color(0.35, 0.96, 0.52, 1.0) if all_passed else Color(1.0, 0.36, 0.36, 1.0)
	)

	var user_args := OS.get_cmdline_user_args()
	if user_args.has("--auto-quit") or DisplayServer.get_name() == "headless":
		await _wait_frames(2)
		get_tree().quit(0 if all_passed else 1)
