class_name TestShooterColors
extends TestSuiteBase

const GAME_SCENE_SCRIPT_PATH: String = "res://scenes/gameplay/GameScene.gd"

func run_all() -> void:
	_test_single_remaining_color_more_than_two_bubbles()
	_test_single_remaining_color_one_two_and_obstacles()
	_test_single_remaining_color_no_redundant_bounce_when_already_matched()
	_test_multiple_remaining_colors_only_replaces_dead_slots()
	_test_empty_board_non_boss_is_noop()
	_test_boss_mode_includes_boss_core_color()
	_test_armed_special_preserved_and_no_bounce()
	_test_preserves_preview_positions_mid_animation()
	_test_preserves_preview_scales_on_color_refresh()
	_test_stone_only_board_fallback_safe()
	_test_auto_finish_last_bubble()
	_test_trigger_auto_finish_last_bubble_idempotent()
	_test_z_index_layering_order()
	_test_boss_core_wrong_color_resets_combo()
	_test_resolve_impact_restores_board_z_index()
	_test_boss_core_matching_color_increments_combo()
	_test_back_pressed_blocked_when_game_over()

func _make_scene(mode: String = "CLASSIC") -> Node2D:
	var script: Script = load(GAME_SCENE_SCRIPT_PATH) as Script
	var gs: Node2D = script.new() as Node2D
	gs.game_mode = mode
	var cols: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW", "PURPLE"]
	gs.available_colors = cols
	gs.grid.anchor_mode = "CORE" if mode in ["TIMED", "BOSS"] else "TOP"
	gs.grid.core_cell = Vector2i(5, 4)

	gs.current_bubble_preview = Bubble.new()
	gs.next_bubble_preview = Bubble.new()
	gs.queue_bubble_preview = Bubble.new()
	gs.add_child(gs.current_bubble_preview)
	gs.add_child(gs.next_bubble_preview)
	gs.add_child(gs.queue_bubble_preview)

	gs.current_bubble_preview.position = gs.shooter_pos
	gs.next_bubble_preview.position = gs.next_pos
	gs.queue_bubble_preview.position = gs.queue_pos
	gs.current_bubble_preview.setup(gs.current_color, "", "")
	gs.next_bubble_preview.setup(gs.next_color, "", "")
	gs.queue_bubble_preview.setup(gs.queued_color, "", "")
	gs.current_bubble_preview.scale = Vector2(0.94, 0.94)
	gs.next_bubble_preview.scale = Vector2(0.76, 0.76)
	gs.queue_bubble_preview.scale = Vector2(0.72, 0.72)
	return gs

func _put_bubble(gs: Node2D, cell: Vector2i, col: String, obs: String = "", boss_core: bool = false) -> Bubble:
	var b := Bubble.new()
	b.is_boss_core = boss_core
	b.grid_cell = cell
	b.setup(col, obs, "")
	gs.add_child(b)
	gs.grid.cells[cell] = b
	return b

func _teardown_scene(gs: Node2D) -> void:
	if gs == null:
		return
	for b_val in gs.grid.cells.values():
		var b: Bubble = b_val as Bubble
		if b != null:
			b.reset_for_pool()
	gs.grid.cells.clear()
	for prev: Bubble in [gs.current_bubble_preview, gs.next_bubble_preview, gs.queue_bubble_preview]:
		if prev != null:
			prev.reset_for_pool()
	gs.free()

func _test_single_remaining_color_more_than_two_bubbles() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	for c: int in range(4):
		_put_bubble(gs, Vector2i(c, 0), "YELLOW")
	gs.current_color = "RED"
	gs.next_color = "BLUE"
	gs.queued_color = "GREEN"
	gs.armed_special = ""

	gs.call("_refresh_dead_shooter_colors")

	assert_eq(gs.current_color, "YELLOW", "With >2 YELLOW bubbles as sole remaining color, current_color must switch to YELLOW")
	assert_eq(gs.next_color, "YELLOW", "With >2 YELLOW bubbles as sole remaining color, next_color must switch to YELLOW")
	assert_eq(gs.queued_color, "YELLOW", "With >2 YELLOW bubbles as sole remaining color, queued_color must switch to YELLOW")
	assert_eq(gs.current_bubble_preview.color_id, "YELLOW", "Current preview bubble must sync to YELLOW")
	assert_eq(gs.next_bubble_preview.color_id, "YELLOW", "Next preview bubble must sync to YELLOW")
	assert_eq(gs.queue_bubble_preview.color_id, "YELLOW", "Queue preview bubble must sync to YELLOW")
	assert_true(gs.current_bubble_preview._active_tween != null, "Switching current_color must trigger snap bounce feedback")
	_teardown_scene(gs)

func _test_single_remaining_color_one_two_and_obstacles() -> void:
	# Case A: 2 bubbles of the same color
	var gs2: Node2D = _make_scene("CLASSIC")
	_put_bubble(gs2, Vector2i(0, 0), "PURPLE")
	_put_bubble(gs2, Vector2i(1, 0), "PURPLE")
	gs2.current_color = "RED"
	gs2.next_color = "PURPLE"
	gs2.queued_color = "BLUE"
	gs2.call("_refresh_dead_shooter_colors")
	assert_eq(gs2.current_color, "PURPLE", "With 2 PURPLE bubbles left, current_color must switch to PURPLE")
	assert_eq(gs2.next_color, "PURPLE", "With 2 PURPLE bubbles left, next_color must stay PURPLE")
	assert_eq(gs2.queued_color, "PURPLE", "With 2 PURPLE bubbles left, queued_color must switch to PURPLE")
	_teardown_scene(gs2)

	# Case B: 1 colored bubble + STONE obstacles (STONE ignored by get_remaining_colors)
	var gs1: Node2D = _make_scene("SKY_FALL")
	_put_bubble(gs1, Vector2i(0, 0), "GREEN")
	_put_bubble(gs1, Vector2i(1, 0), "STONE", "STONE")
	_put_bubble(gs1, Vector2i(2, 0), "STONE", "STONE")
	gs1.current_color = "YELLOW"
	gs1.next_color = "RED"
	gs1.queued_color = "BLUE"
	gs1.call("_refresh_dead_shooter_colors")
	assert_eq(gs1.current_color, "GREEN", "With 1 GREEN + STONEs left, current_color must switch to GREEN")
	assert_eq(gs1.next_color, "GREEN", "With 1 GREEN + STONEs left, next_color must switch to GREEN")
	assert_eq(gs1.queued_color, "GREEN", "With 1 GREEN + STONEs left, queued_color must switch to GREEN")
	_teardown_scene(gs1)

	# Case C: ICE & LOCKED bubbles still count as matchable colors
	var gs_obs: Node2D = _make_scene("CLASSIC")
	_put_bubble(gs_obs, Vector2i(0, 0), "PINK", "ICE")
	_put_bubble(gs_obs, Vector2i(1, 0), "PINK", "LOCKED")
	_put_bubble(gs_obs, Vector2i(2, 0), "PINK", "")
	gs_obs.current_color = "BLUE"
	gs_obs.next_color = "RED"
	gs_obs.queued_color = "YELLOW"
	gs_obs.call("_refresh_dead_shooter_colors")
	assert_eq(gs_obs.current_color, "PINK", "ICE/LOCKED single color remaining must switch current_color to PINK")
	assert_eq(gs_obs.next_color, "PINK", "ICE/LOCKED single color remaining must switch next_color to PINK")
	assert_eq(gs_obs.queued_color, "PINK", "ICE/LOCKED single color remaining must switch queued_color to PINK")
	_teardown_scene(gs_obs)

func _test_single_remaining_color_no_redundant_bounce_when_already_matched() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	for c: int in range(3):
		_put_bubble(gs, Vector2i(c, 0), "BLUE")
	gs.current_color = "BLUE"
	gs.next_color = "BLUE"
	gs.queued_color = "BLUE"
	gs.current_bubble_preview._active_tween = null

	gs.call("_refresh_dead_shooter_colors")

	assert_eq(gs.current_color, "BLUE", "Already-matched current_color must remain BLUE")
	assert_eq(gs.next_color, "BLUE", "Already-matched next_color must remain BLUE")
	assert_eq(gs.queued_color, "BLUE", "Already-matched queued_color must remain BLUE")
	assert_true(gs.current_bubble_preview._active_tween == null, "No snap bounce should trigger when no slot changed")
	_teardown_scene(gs)

func _test_multiple_remaining_colors_only_replaces_dead_slots() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	_put_bubble(gs, Vector2i(0, 0), "RED")
	_put_bubble(gs, Vector2i(1, 0), "RED")
	_put_bubble(gs, Vector2i(2, 0), "BLUE")
	_put_bubble(gs, Vector2i(3, 0), "BLUE")
	_put_bubble(gs, Vector2i(4, 0), "BLUE")

	# Dead current & queued, alive next
	gs.current_color = "GREEN"
	gs.next_color = "RED"
	gs.queued_color = "YELLOW"
	gs.call("_refresh_dead_shooter_colors")

	var valid: Array[String] = ["RED", "BLUE"]
	assert_true(valid.has(gs.current_color), "Dead current_color must be replaced with an alive board color")
	assert_eq(gs.next_color, "RED", "Alive next_color must not be overwritten when >=2 colors remain")
	assert_true(valid.has(gs.queued_color), "Dead queued_color must be replaced with an alive board color")

	# All 3 alive -> nothing should change
	gs.current_color = "BLUE"
	gs.next_color = "RED"
	gs.queued_color = "BLUE"
	gs.current_bubble_preview._active_tween = null
	gs.call("_refresh_dead_shooter_colors")
	assert_eq(gs.current_color, "BLUE", "Alive current_color must stay unchanged")
	assert_eq(gs.next_color, "RED", "Alive next_color must stay unchanged")
	assert_eq(gs.queued_color, "BLUE", "Alive queued_color must stay unchanged")
	assert_true(gs.current_bubble_preview._active_tween == null, "No bounce when all slots are already alive")
	_teardown_scene(gs)

func _test_empty_board_non_boss_is_noop() -> void:
	for mode: String in ["CLASSIC", "SKY_FALL", "TIMED"]:
		var gs: Node2D = _make_scene(mode)
		if mode == "TIMED":
			_put_bubble(gs, gs.grid.core_cell, "CORE", "CORE", false)
		gs.current_color = "RED"
		gs.next_color = "BLUE"
		gs.queued_color = "GREEN"
		gs.current_bubble_preview._active_tween = null

		gs.call("_refresh_dead_shooter_colors")

		assert_eq(gs.current_color, "RED", "%s empty board must leave current_color untouched" % mode)
		assert_eq(gs.next_color, "BLUE", "%s empty board must leave next_color untouched" % mode)
		assert_eq(gs.queued_color, "GREEN", "%s empty board must leave queued_color untouched" % mode)
		assert_true(gs.current_bubble_preview._active_tween == null, "%s empty board must not bounce preview" % mode)
		_teardown_scene(gs)

func _test_boss_mode_includes_boss_core_color() -> void:
	# Case A: Armor (RED) + Boss Core (BLUE) => both are valid colors
	var gs_mix: Node2D = _make_scene("BOSS")
	_put_bubble(gs_mix, gs_mix.grid.core_cell, "BLUE", "CORE", true)
	_put_bubble(gs_mix, Vector2i(4, 4), "RED")
	_put_bubble(gs_mix, Vector2i(6, 4), "RED")
	_put_bubble(gs_mix, Vector2i(5, 3), "RED")

	var valid_mix: Array[String] = gs_mix.call("_get_valid_shooter_colors")
	assert_eq(valid_mix.size(), 2, "BOSS mode valid colors must include both armor RED and Boss Core BLUE")
	assert_true(valid_mix.has("RED") and valid_mix.has("BLUE"), "BOSS mode valid colors must contain RED and BLUE")

	gs_mix.current_color = "BLUE"
	gs_mix.next_color = "RED"
	gs_mix.queued_color = "GREEN"
	gs_mix.call("_refresh_dead_shooter_colors")
	assert_eq(gs_mix.current_color, "BLUE", "BOSS mode must keep alive Boss Core color in current_color")
	assert_eq(gs_mix.next_color, "RED", "BOSS mode must keep alive armor color in next_color")
	assert_true(valid_mix.has(gs_mix.queued_color), "BOSS mode must replace dead queued_color with valid color")
	_teardown_scene(gs_mix)

	# Case B: All armor cleared, ONLY Boss Core (PURPLE) remains (non_core_count == 0)
	var gs_core_only: Node2D = _make_scene("BOSS")
	_put_bubble(gs_core_only, gs_core_only.grid.core_cell, "PURPLE", "CORE", true)
	gs_core_only.current_color = "RED"
	gs_core_only.next_color = "BLUE"
	gs_core_only.queued_color = "GREEN"
	gs_core_only.call("_refresh_dead_shooter_colors")
	assert_eq(gs_core_only.current_color, "PURPLE", "BOSS core-only board must force current_color to Boss Core color")
	assert_eq(gs_core_only.next_color, "PURPLE", "BOSS core-only board must force next_color to Boss Core color")
	assert_eq(gs_core_only.queued_color, "PURPLE", "BOSS core-only board must force queued_color to Boss Core color")
	_teardown_scene(gs_core_only)

	# Case C: Armor + Boss Core share the exact same color (YELLOW) -> no duplicates, size == 1
	var gs_same: Node2D = _make_scene("BOSS")
	_put_bubble(gs_same, gs_same.grid.core_cell, "YELLOW", "CORE", true)
	_put_bubble(gs_same, Vector2i(4, 4), "YELLOW")
	_put_bubble(gs_same, Vector2i(6, 4), "YELLOW")
	var valid_same: Array[String] = gs_same.call("_get_valid_shooter_colors")
	assert_eq(valid_same.size(), 1, "BOSS mode must deduplicate shared armor/core color")
	gs_same.current_color = "RED"
	gs_same.next_color = "BLUE"
	gs_same.queued_color = "GREEN"
	gs_same.call("_refresh_dead_shooter_colors")
	assert_eq(gs_same.current_color, "YELLOW", "BOSS shared single color must force current_color to YELLOW")
	assert_eq(gs_same.next_color, "YELLOW", "BOSS shared single color must force next_color to YELLOW")
	assert_eq(gs_same.queued_color, "YELLOW", "BOSS shared single color must force queued_color to YELLOW")
	_teardown_scene(gs_same)

func _test_armed_special_preserved_and_no_bounce() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	for c: int in range(3):
		_put_bubble(gs, Vector2i(c, 0), "GREEN")
	gs.current_color = "RED"
	gs.next_color = "BLUE"
	gs.queued_color = "YELLOW"
	gs.armed_special = "BOMB"
	gs.current_bubble_preview.setup("RED", "", "BOMB")
	gs.current_bubble_preview._active_tween = null

	gs.call("_refresh_dead_shooter_colors")

	assert_eq(gs.current_color, "GREEN", "Underlying current_color must still update while booster is armed")
	assert_eq(gs.next_color, "GREEN", "next_color must switch to GREEN while booster is armed")
	assert_eq(gs.queued_color, "GREEN", "queued_color must switch to GREEN while booster is armed")
	assert_eq(gs.current_bubble_preview.special_type, "BOMB", "Armed special booster must stay armed on preview")
	assert_true(gs.current_bubble_preview._active_tween == null, "Snap bounce must be skipped while armed_special is active")
	_teardown_scene(gs)

func _test_preserves_preview_positions_mid_animation() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	for c: int in range(3):
		_put_bubble(gs, Vector2i(c, 0), "RED")
	gs.current_color = "BLUE"
	gs.next_color = "GREEN"
	gs.queued_color = "YELLOW"

	var mid_cur := Vector2(540.0, 1525.0)
	var mid_next := Vector2(610.0, 1550.0)
	var mid_queue := Vector2(710.0, 1528.0)
	gs.current_bubble_preview.position = mid_cur
	gs.next_bubble_preview.position = mid_next
	gs.queue_bubble_preview.position = mid_queue

	gs.call("_refresh_dead_shooter_colors")

	assert_eq(gs.current_bubble_preview.position, mid_cur, "Color refresh must not clobber current preview position mid-tween")
	assert_eq(gs.next_bubble_preview.position, mid_next, "Color refresh must not clobber next preview position mid-tween")
	assert_eq(gs.queue_bubble_preview.position, mid_queue, "Color refresh must not clobber queue preview position mid-tween")
	_teardown_scene(gs)

func _test_preserves_preview_scales_on_color_refresh() -> void:
	# 1. Normal auto-switch must keep resting preview scales (0.94 / 0.76 / 0.72) instead of resetting to 1.0
	var gs: Node2D = _make_scene("CLASSIC")
	for c: int in range(3):
		_put_bubble(gs, Vector2i(c, 0), "YELLOW")
	gs.current_color = "YELLOW"
	gs.next_color = "RED"
	gs.queued_color = "BLUE"
	gs.call("_refresh_dead_shooter_colors")

	assert_eq(gs.current_bubble_preview.scale, Vector2(0.94, 0.94), "Current preview scale must stay 0.94 after color sync")
	assert_eq(gs.next_bubble_preview.scale, Vector2(0.76, 0.76), "Next preview scale must stay 0.76 after color sync")
	assert_eq(gs.queue_bubble_preview.scale, Vector2(0.72, 0.72), "Queue preview scale must stay 0.72 after color sync")
	_teardown_scene(gs)

	# 2. Mid-swap color refresh must preserve interpolated scales and skip snap bounce
	var gs_swap: Node2D = _make_scene("SKY_FALL")
	for c: int in range(3):
		_put_bubble(gs_swap, Vector2i(c, 0), "PURPLE")
	gs_swap.current_color = "RED"
	gs_swap.next_color = "BLUE"
	gs_swap.queued_color = "GREEN"
	gs_swap._is_swapping = true
	gs_swap.current_bubble_preview.scale = Vector2(0.85, 0.85)
	gs_swap.next_bubble_preview.scale = Vector2(0.85, 0.85)
	gs_swap.queue_bubble_preview.scale = Vector2(0.72, 0.72)
	gs_swap.current_bubble_preview._active_tween = null

	gs_swap.call("_refresh_dead_shooter_colors")

	assert_eq(gs_swap.current_color, "PURPLE", "Mid-swap refresh must still update current_color to PURPLE")
	assert_eq(gs_swap.current_bubble_preview.scale, Vector2(0.85, 0.85), "Mid-swap refresh must preserve current preview scale")
	assert_eq(gs_swap.next_bubble_preview.scale, Vector2(0.85, 0.85), "Mid-swap refresh must preserve next preview scale")
	assert_eq(gs_swap.queue_bubble_preview.scale, Vector2(0.72, 0.72), "Mid-swap refresh must preserve queue preview scale")
	assert_true(gs_swap.current_bubble_preview._active_tween == null, "Mid-swap refresh must not start conflicting snap bounce")
	_teardown_scene(gs_swap)

func _test_stone_only_board_fallback_safe() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	_put_bubble(gs, Vector2i(0, 0), "STONE", "STONE")
	_put_bubble(gs, Vector2i(1, 0), "STONE", "STONE")

	var valid: Array[String] = gs.call("_get_valid_shooter_colors")
	assert_eq(valid.size(), gs.available_colors.size(), "Stone-only board must fall back to available_colors")
	var picked: String = str(gs.call("_pick_next_color"))
	assert_true(gs.available_colors.has(picked), "_pick_next_color on stone-only board must return a valid available color")
	_teardown_scene(gs)

func _test_auto_finish_last_bubble() -> void:
	# 1. CLASSIC, stars == 3 or 2, 1 normal bubble -> false
	var gs_high_stars: Node2D = _make_scene("CLASSIC")
	gs_high_stars.star_shot_limits = PackedInt32Array([20, 30, 40])
	gs_high_stars.shots_left = 15
	_put_bubble(gs_high_stars, Vector2i(0, 0), "RED")

	gs_high_stars.shots_used = 15 # 3 stars
	assert_true(not bool(gs_high_stars.call("_can_auto_finish_last_bubble")), "CLASSIC stars==3 with 1 normal bubble must return false")
	gs_high_stars.shots_used = 25 # 2 stars
	assert_true(not bool(gs_high_stars.call("_can_auto_finish_last_bubble")), "CLASSIC stars==2 with 1 normal bubble must return false")

	# 2. CLASSIC, stars == 1, shots_left >= 1, 1 normal bubble -> true
	gs_high_stars.shots_used = 35 # 1 star
	gs_high_stars.shots_left = 1
	assert_true(bool(gs_high_stars.call("_can_auto_finish_last_bubble")), "CLASSIC stars==1, shots_left>=1, 1 normal bubble must return true")

	# 3. CLASSIC, stars == 1, shots_left == 0, 1 normal bubble -> false
	gs_high_stars.shots_left = 0
	assert_true(not bool(gs_high_stars.call("_can_auto_finish_last_bubble")), "CLASSIC stars==1, shots_left==0 must return false")
	_teardown_scene(gs_high_stars)

	# 4. CLASSIC, stars == 1, shots_left >= 1, 2 same-color bubbles -> false
	var gs_two: Node2D = _make_scene("CLASSIC")
	gs_two.star_shot_limits = PackedInt32Array([20, 30, 40])
	gs_two.shots_used = 35
	gs_two.shots_left = 5
	_put_bubble(gs_two, Vector2i(0, 0), "BLUE")
	_put_bubble(gs_two, Vector2i(1, 0), "BLUE")
	assert_true(not bool(gs_two.call("_can_auto_finish_last_bubble")), "CLASSIC stars==1 with 2 same-color bubbles must return false")
	_teardown_scene(gs_two)

	# 5. CLASSIC, stars == 1, shots_left >= 1, 1 normal + 1 STONE, or 1 ICE / 1 LOCKED -> false
	var gs_stone: Node2D = _make_scene("CLASSIC")
	gs_stone.star_shot_limits = PackedInt32Array([20, 30, 40])
	gs_stone.shots_used = 35
	gs_stone.shots_left = 5
	_put_bubble(gs_stone, Vector2i(0, 0), "GREEN")
	_put_bubble(gs_stone, Vector2i(1, 0), "STONE", "STONE")
	assert_true(not bool(gs_stone.call("_can_auto_finish_last_bubble")), "CLASSIC with 1 normal + 1 STONE must return false")
	_teardown_scene(gs_stone)

	for obs_type: String in ["ICE", "LOCKED"]:
		var gs_obs: Node2D = _make_scene("CLASSIC")
		gs_obs.star_shot_limits = PackedInt32Array([20, 30, 40])
		gs_obs.shots_used = 35
		gs_obs.shots_left = 5
		_put_bubble(gs_obs, Vector2i(0, 0), "YELLOW", obs_type)
		assert_true(not bool(gs_obs.call("_can_auto_finish_last_bubble")), "CLASSIC with 1 %s bubble must return false" % obs_type)
		_teardown_scene(gs_obs)

	# 6. Non-CLASSIC modes (BOSS, TIMED, SKY_FALL) -> false
	for mode: String in ["BOSS", "TIMED", "SKY_FALL"]:
		var gs_mode: Node2D = _make_scene(mode)
		gs_mode.star_shot_limits = PackedInt32Array([20, 30, 40])
		gs_mode.shots_used = 35
		gs_mode.shots_left = 5
		if mode in ["BOSS", "TIMED"]:
			_put_bubble(gs_mode, gs_mode.grid.core_cell, "CORE", "CORE", mode == "BOSS")
		_put_bubble(gs_mode, Vector2i(0, 0), "RED")
		assert_true(not bool(gs_mode.call("_can_auto_finish_last_bubble")), "%s mode must never trigger auto-finish" % mode)
		_teardown_scene(gs_mode)

func _test_trigger_auto_finish_last_bubble_idempotent() -> void:
	var orig_path: String = SaveManager.save_path
	var orig_tmp: String = SaveManager.save_tmp_path
	var orig_data: Dictionary = SaveManager.data.duplicate(true)
	var orig_dirty: bool = SaveManager._dirty
	SaveManager.save_path = "user://_unit_test_auto_finish_save.json"
	SaveManager.save_tmp_path = "user://_unit_test_auto_finish_save.json.tmp"

	var gs: Node2D = _make_scene("CLASSIC")
	gs.board_pivot = Node2D.new()
	gs.fx_layer = Node2D.new()
	gs.level_label = ArchedCartoonLabel.new()
	gs.shots_label = ArchedCartoonLabel.new()
	gs.score_label = ArchedCartoonLabel.new()
	gs.combo_label = Label.new()
	gs.btn_bgm = Button.new()
	gs.btn_sound = Button.new()
	gs.btn_bomb = Button.new()
	gs.btn_rainbow = Button.new()
	gs.btn_fire = Button.new()
	gs.btn_lightning = Button.new()
	gs.btn_aim = Button.new()
	for n: Node in [gs.board_pivot, gs.fx_layer, gs.level_label, gs.shots_label, gs.score_label, gs.combo_label, gs.btn_bgm, gs.btn_sound, gs.btn_bomb, gs.btn_rainbow, gs.btn_fire, gs.btn_lightning, gs.btn_aim]:
		gs.add_child(n)

	gs.star_shot_limits = PackedInt32Array([20, 30, 40])
	gs.shots_used = 35
	gs.shots_left = 3
	gs.score = 0
	var last_b: Bubble = _put_bubble(gs, Vector2i(0, 0), "RED")
	assert_true(bool(gs.call("_can_auto_finish_last_bubble")), "Precondition: _can_auto_finish_last_bubble must be true before triggering")

	gs.call("_trigger_auto_finish_last_bubble")
	assert_true(bool(gs._game_over), "_trigger_auto_finish_last_bubble must set _game_over == true immediately")
	assert_eq(gs.grid.non_core_count(), 0, "_trigger_auto_finish_last_bubble must clear the last bubble so non_core_count() == 0")

	var score_after_trigger: int = int(gs.score)
	var fx_after_trigger: int = gs.fx_layer.get_child_count()
	gs.call("_check_end_state")
	assert_true(bool(gs._game_over), "Second _check_end_state() must keep _game_over == true")
	assert_eq(int(gs.score), score_after_trigger, "Second _check_end_state() must not re-trigger win flow or add bonus score")
	assert_eq(gs.fx_layer.get_child_count(), fx_after_trigger, "Second _check_end_state() must not re-trigger auto-finish FX")
	assert_true(not bool(gs.call("_can_auto_finish_last_bubble")), "_can_auto_finish_last_bubble must be false after trigger")

	last_b.reset_for_pool()
	_teardown_scene(gs)

	SaveManager.save_path = orig_path
	SaveManager.save_tmp_path = orig_tmp
	SaveManager.data = orig_data
	SaveManager._dirty = orig_dirty
	for p: String in ["user://_unit_test_auto_finish_save.json", "user://_unit_test_auto_finish_save.json.tmp"]:
		var abs_p: String = ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			DirAccess.remove_absolute(abs_p)

func _test_z_index_layering_order() -> void:
	var gs_scene: PackedScene = load("res://scenes/gameplay/GameScene.tscn") as PackedScene
	var gs_inst: Node2D = gs_scene.instantiate() as Node2D
	var shooter_layer: Node2D = gs_inst.get_node("ShooterLayer") as Node2D
	var fx_layer: Node2D = gs_inst.get_node("FxLayer") as Node2D
	assert_eq(shooter_layer.z_index, 20, "ShooterLayer z_index must be 20")
	assert_eq(fx_layer.z_index, 40, "FxLayer z_index must be 40")
	gs_inst.free()

	# Verify max bubble effective z_index on BoardPivot (1 + 12 + 3 = 16) and dropping bubble z_index (34)
	var b_spec := Bubble.new()
	b_spec.setup("RED", "ICE", "BOMB")
	var max_board_bubble_z: int = 1 + b_spec.z_index + 3
	b_spec.start_drop()
	var drop_z: int = b_spec.z_index
	assert_eq(drop_z, 34, "Dropping bubble z_index must be 34")
	b_spec.reset_for_pool()
	b_spec.free()

	# Verify GameplayBackdrop screen FX / shockwave z_index == 50
	var bd_scene: PackedScene = load("res://scenes/gameplay/GameplayBackdrop.tscn") as PackedScene
	var bd: Node2D = bd_scene.instantiate() as Node2D
	bd.call("_ready")
	var bbc_z: int = (bd.get("_bbc") as Node2D).z_index
	var shock_z: int = (bd.get("_shock_rect") as Control).z_index
	var screen_fx_z: int = (bd.get("_screen_fx_layer") as Node2D).z_index
	bd.call("_exit_tree")
	bd.free()

	assert_eq(bbc_z, 50, "GameplayBackdrop _bbc z_index must be 50")
	assert_eq(shock_z, 50, "GameplayBackdrop _shock_rect z_index must be 50")
	assert_eq(screen_fx_z, 50, "GameplayBackdrop _screen_fx_layer z_index must be 50")

	var pod_z: int = 18
	var flying_z: int = 32
	var aim_z: int = 36
	assert_true(max_board_bubble_z < pod_z, "Max board bubble z (%d) must be < _pod_canvas (%d)" % [max_board_bubble_z, pod_z])
	assert_true(pod_z < 20, "_pod_canvas (%d) must be < ShooterLayer (20)" % pod_z)
	assert_true(20 < flying_z and flying_z < drop_z and drop_z < aim_z, "ShooterLayer < flying < dropping < _aim_canvas")
	assert_true(aim_z < 40, "_aim_canvas (%d) must be < FxLayer (40)" % aim_z)
	assert_true(40 < screen_fx_z, "FxLayer (40) must be < GameplayBackdrop screen FX (%d)" % screen_fx_z)

func _test_boss_core_wrong_color_resets_combo() -> void:
	var gs: Node2D = _make_scene("BOSS")
	gs.board_pivot = Node2D.new()
	gs.fx_layer = Node2D.new()
	gs.level_label = ArchedCartoonLabel.new()
	gs.shots_label = ArchedCartoonLabel.new()
	gs.score_label = ArchedCartoonLabel.new()
	gs.combo_label = Label.new()
	gs.btn_bgm = Button.new()
	gs.btn_sound = Button.new()
	gs.btn_bomb = Button.new()
	gs.btn_rainbow = Button.new()
	gs.btn_fire = Button.new()
	gs.btn_lightning = Button.new()
	gs.btn_aim = Button.new()
	for n: Node in [gs.board_pivot, gs.fx_layer, gs.level_label, gs.shots_label, gs.score_label, gs.combo_label, gs.btn_bgm, gs.btn_sound, gs.btn_bomb, gs.btn_rainbow, gs.btn_fire, gs.btn_lightning, gs.btn_aim]:
		gs.add_child(n)

	gs.boss_hp = 5
	gs.boss_max_hp = 5
	_put_bubble(gs, gs.grid.core_cell, "RED", "CORE", true)
	gs.combo.streak = 3

	var wrong_b := Bubble.new()
	wrong_b.setup("BLUE", "", "")
	gs.add_child(wrong_b)

	gs.call("_damage_boss_core", wrong_b)
	assert_eq(int(gs.boss_hp), 5, "Wrong-color shot onto Boss Core must deal 0 damage")
	assert_eq(int(gs.combo.streak), 0, "Wrong-color shot onto Boss Core must call combo.register_miss() and reset streak")

	wrong_b.reset_for_pool()
	_teardown_scene(gs)

func _test_resolve_impact_restores_board_z_index() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	gs.board_pivot = Node2D.new()
	gs.board_pivot.z_index = 1
	gs.fx_layer = Node2D.new()
	gs.level_label = ArchedCartoonLabel.new()
	gs.shots_label = ArchedCartoonLabel.new()
	gs.score_label = ArchedCartoonLabel.new()
	gs.combo_label = Label.new()
	gs.btn_bgm = Button.new()
	gs.btn_sound = Button.new()
	gs.btn_bomb = Button.new()
	gs.btn_rainbow = Button.new()
	gs.btn_fire = Button.new()
	gs.btn_lightning = Button.new()
	gs.btn_aim = Button.new()
	for n: Node in [gs.board_pivot, gs.fx_layer, gs.level_label, gs.shots_label, gs.score_label, gs.combo_label, gs.btn_bgm, gs.btn_sound, gs.btn_bomb, gs.btn_rainbow, gs.btn_fire, gs.btn_lightning, gs.btn_aim]:
		gs.add_child(n)
	gs.layout = ViewportAdapter.compute(Vector2(1080.0, 1920.0), Rect2i(0, 0, 1080, 1920), Vector2i(1080, 1920), 0.0)
	gs.shots_left = 10

	var anchor_b: Bubble = _put_bubble(gs, Vector2i(3, 0), "RED")
	anchor_b.reparent(gs.board_pivot, false)
	anchor_b.position = gs.grid.cell_to_local(Vector2i(3, 0))

	var flying := Bubble.new()
	flying.setup("BLUE", "", "")
	flying.z_index = 32
	gs.add_child(flying)
	var target_world: Vector2 = gs.board_pivot.to_global(gs.grid.cell_to_local(Vector2i(3, 1)))
	flying.position = target_world
	gs._flying_bubble = flying

	gs.call("_resolve_impact", Vector2i(3, 0), target_world)

	assert_true(flying.get_parent() == gs.board_pivot, "Snapped bubble must be reparented to board_pivot")
	assert_true(flying.z_index <= 12, "Snapped bubble z_index (%d) must be restored to <= 12" % flying.z_index)
	assert_true(gs.board_pivot.z_index + flying.z_index < 32, "Effective board bubble z (%d) must be < flying z (32)" % (gs.board_pivot.z_index + flying.z_index))
	_teardown_scene(gs)

func _test_boss_core_matching_color_increments_combo() -> void:
	var gs: Node2D = _make_scene("BOSS")
	gs.board_pivot = Node2D.new()
	gs.fx_layer = Node2D.new()
	gs.level_label = ArchedCartoonLabel.new()
	gs.shots_label = ArchedCartoonLabel.new()
	gs.score_label = ArchedCartoonLabel.new()
	gs.combo_label = Label.new()
	gs.btn_bgm = Button.new()
	gs.btn_sound = Button.new()
	gs.btn_bomb = Button.new()
	gs.btn_rainbow = Button.new()
	gs.btn_fire = Button.new()
	gs.btn_lightning = Button.new()
	gs.btn_aim = Button.new()
	for n: Node in [gs.board_pivot, gs.fx_layer, gs.level_label, gs.shots_label, gs.score_label, gs.combo_label, gs.btn_bgm, gs.btn_sound, gs.btn_bomb, gs.btn_rainbow, gs.btn_fire, gs.btn_lightning, gs.btn_aim]:
		gs.add_child(n)

	gs.boss_hp = 5
	gs.boss_max_hp = 5
	_put_bubble(gs, gs.grid.core_cell, "RED", "CORE", true)
	gs.combo.streak = 2

	var match_b := Bubble.new()
	match_b.setup("RED", "", "")
	gs.add_child(match_b)

	gs.call("_damage_boss_core", match_b)
	assert_eq(int(gs.boss_hp), 4, "Matching-color shot onto Boss Core must deal 1 damage")
	assert_eq(int(gs.combo.streak), 3, "Matching-color shot onto Boss Core must increment combo.streak")

	match_b.reset_for_pool()
	_teardown_scene(gs)

func _test_back_pressed_blocked_when_game_over() -> void:
	var gs: Node2D = _make_scene("CLASSIC")
	gs.btn_back = Button.new()
	gs.add_child(gs.btn_back)
	gs._game_over = true

	var sfx_fired: Array[bool] = [false]
	var cb: Callable = func(_name: String, _pitch: float) -> void:
		sfx_fired[0] = true
	EventBus.sfx_requested.connect(cb)
	gs.call("_on_back_pressed")
	EventBus.sfx_requested.disconnect(cb)

	assert_true(not sfx_fired[0], "_on_back_pressed must return early without emitting SFX or changing scene when _game_over == true")
	_teardown_scene(gs)
