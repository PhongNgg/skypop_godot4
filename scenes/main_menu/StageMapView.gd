extends Control

signal level_selected(level_id: int)

const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_only.png")
const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const TREE_TEX: Texture2D = preload("res://assets/sprites/map_tree.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const CLOUD_TEX: Texture2D = preload("res://assets/ui/cloud_puff.svg")

const ISLAND_MAP_BASE: Texture2D = preload("res://assets/sprites/island_map_base.png")

const PEDESTAL_BLUE: Texture2D = preload("res://assets/sprites/pedestal_blue.png")
const PEDESTAL_PURPLE: Texture2D = preload("res://assets/sprites/pedestal_purple.png")
const PEDESTAL_PINK: Texture2D = preload("res://assets/sprites/pedestal_pink.png")
const PEDESTAL_CURRENT: Texture2D = preload("res://assets/sprites/pedestal_current.png")
const PEDESTAL_LOCKED: Texture2D = preload("res://assets/sprites/pedestal_locked.png")

var _map_height: float = 3000.0
var _map_width: float = 1080.0
var _max_visible_level: int = 16
var _playable_start_d: float = 0.0
var _playable_end_d: float = 0.0
var _last_center_x: float = -1.0
var _curve: Curve2D = Curve2D.new()
var _island_anchors: Array[Dictionary] = []
var _level_positions: Array[Vector2] = []
var _chest_anchors: Array[Dictionary] = []
var _island_nodes: Array[Dictionary] = []
var _main_islands: Array[Dictionary] = []
var _level_buttons: Array[Dictionary] = []
var _all_star_sprites: Array[Dictionary] = []
var _chest_nodes: Array[Dictionary] = []
var _star_sprites: Array[Dictionary] = []
var _cloud_sprites: Array[Dictionary] = []
var _sparkle_sprites: Array[Dictionary] = []
var _ribbon_mesh: ArrayMesh = null
var _current_aura: Sprite2D = null
var _current_btn_tween: Tween = null
var _parent_scroll: ScrollContainer = null
var _time: float = 0.0

func _get_map_center_x() -> float:
	var eff_w: float = maxf(1080.0, size.x if size.x > 100.0 else get_viewport_rect().size.x)
	return eff_w * 0.5

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z_index = 10
	_parent_scroll = get_parent() as ScrollContainer
	_curve.bake_interval = 12.0
	resized.connect(_on_resized)
	_rebuild_stage_map()

func _on_resized() -> void:
	var cx: float = _get_map_center_x()
	if absf(cx - _last_center_x) > 2.0:
		_rebuild_stage_map()

func _is_skyfall_map() -> bool:
	return GameManager.level_map_mode == "SKY_FALL"

func _get_unlocked_stage() -> int:
	if _is_skyfall_map():
		return maxi(1, int(SaveManager.data.get("skyfall_best_stage", 1)))
	return maxi(1, int(SaveManager.data.get("unlocked_level", 1)))

func _rebuild_stage_map() -> void:
	if _current_btn_tween != null and _current_btn_tween.is_valid():
		_current_btn_tween.kill()
	_current_btn_tween = null
	for ch: Node in get_children():
		remove_child(ch)
		ch.queue_free()
	_current_aura = null
	var unlocked: int = _get_unlocked_stage()
	_max_visible_level = maxi(16, unlocked + 8)
	_map_height = maxf(3000.0, float(_max_visible_level) * 235.0)
	var eff_w: float = maxf(1080.0, size.x if size.x > 100.0 else get_viewport_rect().size.x)
	_map_width = eff_w
	custom_minimum_size = Vector2(eff_w, _map_height)
	_last_center_x = eff_w * 0.5
	_build_winding_curve()
	_compute_level_and_chest_anchors()
	_build_ribbon_mesh()
	_build_sky_islands_and_ambient()
	_populate_nodes(unlocked)
	_update_culling_and_anim(0.0)
	queue_redraw()

func _build_winding_curve() -> void:
	_curve.clear_points()
	_island_anchors.clear()
	var bottom_edge_y: float = _map_height + 160.0
	var bottom_y: float = _map_height - 320.0
	var highest_node_y: float = maxf(230.0, GameManager.get_safe_top_inset() + 150.0)
	var top_edge_y: float = -160.0
	var center_x: float = _get_map_center_x()
	var spread_x: float = minf(145.0, _map_width * 0.135)

	# Place floating islands first, then route the ribbon horizontally across each island's grassy deck
	var island_count: int = maxi(6, int(roundf((bottom_y - highest_node_y) / 450.0)) + 1)
	var dy_step: float = (bottom_y - highest_node_y) / float(maxi(1, island_count - 1))
	var hx: float = minf(165.0, _map_width * 0.155)
	var hy: float = minf(34.0, dy_step * 0.08)

	# Bottom scenic tail entering from below the first island
	var first_x: float = center_x - spread_x * 0.75
	_curve.add_point(
		Vector2(first_x - 160.0, bottom_edge_y),
		Vector2.ZERO,
		Vector2(80.0, -140.0)
	)

	var first_playable := Vector2(first_x, bottom_y)
	var last_playable := Vector2(center_x, highest_node_y)

	for i: int in range(island_count):
		var ratio: float = float(i) / float(maxi(1, island_count - 1))
		var y_pos: float = lerpf(bottom_y, highest_node_y, ratio)
		var is_left: bool = (i % 2 == 0)
		var x_pos: float
		if i == 0:
			x_pos = first_x
		else:
			x_pos = (center_x - spread_x) if is_left else (center_x + spread_x)
		var pt := Vector2(x_pos, y_pos)
		if i == island_count - 1:
			last_playable = pt

		# Horizontal tangent across each island plateau so the road rests flat on top of the grass
		var dir_x: float = 1.0 if is_left else -1.0
		var in_v := Vector2(-dir_x * hx, hy)
		var out_v := Vector2(dir_x * hx, -hy)
		_curve.add_point(pt, in_v, out_v)

		_island_anchors.append({
			"road_pt": pt,
			"scale": 0.96 if (i % 2 == 0) else 0.90,
			"flip": not is_left,
		})

	# Top scenic continuation tail curving smoothly past y = 0
	var last_left: bool = ((island_count - 1) % 2 == 0)
	var top_dir: float = 1.0 if last_left else -1.0
	_curve.add_point(
		Vector2(center_x + top_dir * spread_x * 0.9, top_edge_y),
		Vector2(-top_dir * 90.0, 120.0),
		Vector2.ZERO
	)

	_playable_start_d = _curve.get_closest_offset(first_playable)
	_playable_end_d = _curve.get_closest_offset(last_playable)

func _compute_level_and_chest_anchors() -> void:
	_level_positions.clear()
	_chest_anchors.clear()
	var center_x: float = _get_map_center_x()
	for lv: int in range(1, _max_visible_level + 1):
		var ratio: float = float(lv - 1) / float(maxi(1, _max_visible_level - 1))
		var d_lv: float = lerpf(_playable_start_d, _playable_end_d, ratio)
		var pos: Vector2 = _curve.sample_baked(d_lv)
		_level_positions.append(pos)

		# Reward chest right beside every milestone reward level (5, 10, 15, ...)
		if lv % 5 == 0:
			var side: float = 1.0 if pos.x <= center_x else -1.0
			var chest_x: float = clampf(pos.x + side * 158.0, 108.0, _map_width - 108.0)
			if absf(chest_x - pos.x) < 124.0:
				chest_x = clampf(pos.x - side * 158.0, 108.0, _map_width - 108.0)
			_chest_anchors.append({
				"lv": lv,
				"level_pos": pos,
				"chest_pos": Vector2(chest_x, pos.y - 10.0),
			})

func _build_sky_islands_and_ambient() -> void:
	_island_nodes.clear()
	_main_islands.clear()
	_cloud_sprites.clear()
	_sparkle_sprites.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = 51923
	var map_w: float = _map_width
	var center_x: float = _get_map_center_x()

	# 1. Soft drifting clouds behind the floating islands (matching Home Screen sky)
	var cloud_tex_sz: Vector2 = CLOUD_TEX.get_size()
	var cloud_base_sc := Vector2(360.0 / maxf(1.0, cloud_tex_sz.x), 180.0 / maxf(1.0, cloud_tex_sz.y))
	var cloud_count: int = int(_map_height / 320.0)
	for i: int in range(cloud_count):
		var cx: float = rng.randf_range(40.0, map_w - 40.0)
		var cy: float = rng.randf_range(-40.0, _map_height + 40.0)
		var sc: float = rng.randf_range(0.65, 1.35)
		var sp := Sprite2D.new()
		sp.texture = CLOUD_TEX
		sp.position = Vector2(cx, cy)
		sp.scale = cloud_base_sc * sc
		sp.modulate = Color(1.0, 0.98, 0.95, rng.randf_range(0.18, 0.34))
		sp.z_index = -3
		add_child(sp)
		_cloud_sprites.append({
			"node": sp,
			"x": cx,
			"y": cy,
			"speed": rng.randf_range(8.0, 22.0) * (1.0 if i % 2 == 0 else -1.0),
		})

	# 2. Clean flat-top 3D islands anchored directly under each horizontal road crossing
	var island_tint: Color = Color(0.84, 0.96, 1.0, 1.0) if _is_skyfall_map() else Color.WHITE
	for idx_i: int in range(_island_anchors.size()):
		var anc: Dictionary = _island_anchors[idx_i]
		var rpt: Vector2 = anc["road_pt"] as Vector2
		var sc: float = float(anc["scale"])
		var flip_h: bool = bool(anc["flip"])
		# Offset +36*sc downward so the flat grass plateau aligns directly beneath the road surface
		var ipos := Vector2(rpt.x, rpt.y + 36.0 * sc)

		var isl := Sprite2D.new()
		isl.texture = ISLAND_MAP_BASE
		isl.position = ipos
		isl.scale = Vector2(sc, sc)
		isl.flip_h = flip_h
		isl.modulate = island_tint
		isl.z_index = -1
		add_child(isl)
		_main_islands.append({"node": isl, "y": ipos.y})

		# Secondary smaller decorative clean island floating on the distant opposite edge
		if idx_i % 2 == 1:
			var side_dir: float = 1.0 if rpt.x < center_x else -1.0
			var side_x: float = clampf(center_x + side_dir * rng.randf_range(355.0, 445.0), 108.0, map_w - 108.0)
			var side_pos := Vector2(side_x, rpt.y - rng.randf_range(110.0, 175.0))
			var s_sc: float = rng.randf_range(0.46, 0.56)

			var s_isl := Sprite2D.new()
			s_isl.texture = ISLAND_MAP_BASE
			s_isl.position = side_pos
			s_isl.scale = Vector2(s_sc, s_sc)
			s_isl.flip_h = not flip_h
			s_isl.modulate = Color(island_tint.r * 0.95, island_tint.g * 0.98, island_tint.b, 0.92)
			s_isl.z_index = -2
			add_child(s_isl)

			# Add 1-2 lush 3D trees perched on the grassy deck of each small side island
			var t_main := Sprite2D.new()
			t_main.texture = TREE_TEX
			t_main.position = Vector2(-36.0 if not flip_h else 36.0, -48.0)
			t_main.offset = Vector2(0.0, -42.0)
			t_main.scale = Vector2(0.76 * (-1.0 if flip_h else 1.0), 0.76)
			s_isl.add_child(t_main)

			if idx_i % 4 == 1:
				var t_sub := Sprite2D.new()
				t_sub.texture = TREE_TEX
				t_sub.position = Vector2(44.0 if not flip_h else -44.0, -38.0)
				t_sub.offset = Vector2(0.0, -42.0)
				t_sub.scale = Vector2(0.54 * (1.0 if flip_h else -1.0), 0.54)
				s_isl.add_child(t_sub)

			_island_nodes.append({
				"island": s_isl,
				"base_y": side_pos.y,
				"phase": rng.randf_range(0.0, TAU),
				"amp": 4.0,
			})

	# 3. Ambient magical stardust sparkles
	var spark_tex_w: float = maxf(1.0, SPARKLE_TEX.get_size().x)
	for i: int in range(34):
		var spos := Vector2(rng.randf_range(50.0, map_w - 50.0), rng.randf_range(20.0, _map_height - 40.0))
		var base_sz: float = rng.randf_range(12.0, 24.0)
		var warm: bool = (i % 2 == 0)
		var sp := Sprite2D.new()
		sp.texture = SPARKLE_TEX
		sp.position = spos
		var base_sc: float = base_sz / spark_tex_w
		sp.scale = Vector2(base_sc, base_sc)
		sp.modulate = Color(1.0, 0.96, 0.75, 0.78) if warm else Color(0.76, 0.94, 1.0, 0.72)
		sp.z_index = 7
		add_child(sp)
		_sparkle_sprites.append({
			"node": sp,
			"y": spos.y,
			"phase": rng.randf_range(0.0, TAU),
			"base_sc": base_sc,
			"max_alpha": 0.88 if warm else 0.80,
		})

func _populate_nodes(unlocked: int) -> void:
	_level_buttons.clear()
	_all_star_sprites.clear()
	_chest_nodes.clear()
	_star_sprites.clear()

	# 1. Level Pedestal Nodes + 3D Stars sitting cleanly on the floating ribbon path
	var completed_pedestals: Array[Texture2D] = [PEDESTAL_PINK, PEDESTAL_PURPLE, PEDESTAL_BLUE]
	for lv: int in range(1, _max_visible_level + 1):
		var pos: Vector2 = _level_positions[lv - 1]

		if lv == unlocked:
			_current_aura = Sprite2D.new()
			_current_aura.texture = GLOW_TEX
			_current_aura.position = pos + Vector2(0.0, 2.0)
			_current_aura.scale = Vector2(2.2, 1.55)
			_current_aura.modulate = Color(1.0, 0.88, 0.42, 0.82)
			_current_aura.z_index = 3
			add_child(_current_aura)

		var ped_tex: Texture2D
		if lv < unlocked:
			ped_tex = completed_pedestals[(lv - 1) % completed_pedestals.size()]
		elif lv == unlocked:
			ped_tex = PEDESTAL_CURRENT
		else:
			ped_tex = PEDESTAL_LOCKED

		var btn := TextureButton.new()
		btn.texture_normal = ped_tex
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.custom_minimum_size = Vector2(158.0, 114.0)
		btn.size = Vector2(158.0, 114.0)
		btn.position = pos - Vector2(79.0, 57.0)
		btn.pivot_offset = Vector2(79.0, 57.0)
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.z_index = 4
		if lv > unlocked:
			btn.disabled = true
			btn.modulate = Color(0.86, 0.90, 0.96, 0.92)
		else:
			btn.pressed.connect(func() -> void:
				level_selected.emit(lv)
			)
		add_child(btn)

		var lbl := Label.new()
		lbl.text = "%d" % lv
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.size = Vector2(158.0, 86.0)
		lbl.position = Vector2(0.0, 6.0)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 36 if lv == unlocked else 32)
		if lv <= unlocked:
			UiTheme.style_game_text(lbl, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 8, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))
		else:
			UiTheme.style_game_text(lbl, Color("#CBD5E1"), Color("#334155"), 6, Color("#1E293B"), Vector2i(0, 2))
		btn.add_child(lbl)
		_level_buttons.append({"node": btn, "y": pos.y})

		if lv == unlocked:
			_current_btn_tween = create_tween().set_loops()
			_current_btn_tween.tween_property(btn, "scale", Vector2(1.09, 1.09), 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_current_btn_tween.tween_property(btn, "scale", Vector2.ONE, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		var stars_earned: int = SaveManager.get_skyfall_stars(lv) if _is_skyfall_map() else SaveManager.get_level_stars(lv)
		var show_stars: bool = lv <= unlocked
		if show_stars:
			for s_i: int in range(3):
				var sp := Sprite2D.new()
				sp.texture = STAR_TEX
				var earned: bool = s_i < stars_earned
				var base_sc: float = 0.34 if s_i == 1 else 0.28
				sp.scale = Vector2(base_sc, base_sc)
				var offset_x: float = (float(s_i) - 1.0) * 38.0
				var offset_y: float = -54.0 - (10.0 if s_i == 1 else 0.0)
				sp.position = pos + Vector2(offset_x, offset_y)
				sp.rotation = -0.18 if s_i == 0 else (0.18 if s_i == 2 else 0.0)
				sp.modulate = Color.WHITE if earned else Color(0.18, 0.22, 0.34, 0.55)
				sp.z_index = 6
				add_child(sp)
				_all_star_sprites.append({"node": sp, "y": sp.position.y})
				if earned:
					_star_sprites.append({"node": sp, "y": sp.position.y, "base_sc": base_sc, "phase": float(lv) * 0.7 + float(s_i) * 0.9})

	# 2. Reward Treasure Chests perched right beside their milestone reward levels (5, 10, 15, ...)
	for ca: Dictionary in _chest_anchors:
		var lv: int = int(ca["lv"])
		var cpos: Vector2 = ca["chest_pos"] as Vector2
		var cleared: bool = lv < unlocked

		var aura := Sprite2D.new()
		aura.texture = GLOW_TEX
		aura.position = cpos + Vector2(0.0, -6.0)
		aura.scale = Vector2(1.85, 1.85)
		aura.modulate = Color(1.0, 0.92, 0.55, 0.32 if cleared else 0.72)
		aura.z_index = 4
		add_child(aura)

		var chest := Sprite2D.new()
		chest.texture = CHEST_TEX
		chest.scale = Vector2(0.76, 0.76)
		chest.position = cpos
		chest.modulate = Color(0.84, 0.88, 0.92, 0.85) if cleared else Color.WHITE
		chest.z_index = 5
		add_child(chest)

		var sp_star := Sprite2D.new()
		sp_star.texture = SPARKLE_TEX
		sp_star.position = cpos + Vector2(46.0, -48.0)
		sp_star.scale = Vector2(0.55, 0.55)
		sp_star.visible = not cleared
		sp_star.z_index = 6
		add_child(sp_star)

		_chest_nodes.append({
			"chest": chest,
			"aura": aura,
			"spark": sp_star,
			"base_y": cpos.y,
			"phase": float(lv) * 0.85,
			"cleared": cleared,
		})

func get_current_level_y() -> float:
	var idx: int = clampi(_get_unlocked_stage() - 1, 0, maxi(0, _level_positions.size() - 1))
	return _level_positions[idx].y if not _level_positions.is_empty() else _map_height * 0.7

func _process(delta: float) -> void:
	_update_culling_and_anim(delta)


func _update_culling_and_anim(delta: float) -> void:
	_time += delta

	var vis_top: float = -340.0
	var vis_bottom: float = _map_height + 340.0
	if _parent_scroll != null:
		vis_top = float(_parent_scroll.scroll_vertical) - 340.0
		vis_bottom = vis_top + maxf(1080.0, _parent_scroll.size.y) + 680.0

	for mi: Dictionary in _main_islands:
		var my: float = float(mi["y"])
		(mi["node"] as Sprite2D).visible = (my >= vis_top and my <= vis_bottom)

	for lb: Dictionary in _level_buttons:
		var ly: float = float(lb["y"])
		(lb["node"] as Control).visible = (ly >= vis_top and ly <= vis_bottom)

	for st: Dictionary in _all_star_sprites:
		var sty: float = float(st["y"])
		(st["node"] as Sprite2D).visible = (sty >= vis_top and sty <= vis_bottom)

	for isl_d: Dictionary in _island_nodes:
		var base_y: float = float(isl_d["base_y"])
		var isl_sp: Sprite2D = isl_d["island"] as Sprite2D
		var in_view: bool = (base_y >= vis_top and base_y <= vis_bottom)
		isl_sp.visible = in_view
		if not in_view:
			continue
		var phase: float = float(isl_d["phase"])
		var bob: float = sin(_time * 1.65 + phase) * float(isl_d["amp"])
		isl_sp.position.y = base_y + bob

	for c: Dictionary in _chest_nodes:
		var base_y: float = float(c["base_y"])
		var chest: Sprite2D = c["chest"] as Sprite2D
		var aura: Sprite2D = c["aura"] as Sprite2D
		var spark: Sprite2D = c["spark"] as Sprite2D
		var cleared: bool = bool(c["cleared"])
		var in_view: bool = (base_y >= vis_top and base_y <= vis_bottom)
		chest.visible = in_view
		aura.visible = in_view
		spark.visible = in_view and (not cleared)
		if not in_view:
			continue
		var phase: float = float(c["phase"])
		var bob: float = sin(_time * 2.3 + phase) * (4.0 if cleared else 8.0)
		chest.position.y = base_y + bob
		aura.position.y = base_y - 6.0 + bob
		if not cleared:
			var s_pulse: float = sin(_time * 3.1 + phase)
			var pulse: float = 1.85 + 0.28 * s_pulse
			aura.scale = Vector2(pulse, pulse)
			aura.modulate.a = 0.48 + 0.26 * (s_pulse * 0.5 + 0.5)
			spark.position.y = base_y - 48.0 + bob * 1.15
			var sp_s: float = sin(_time * 3.6 + phase) * 0.5 + 0.5
			var sp_sc: float = 0.30 + 0.42 * sp_s * sp_s
			spark.scale = Vector2(sp_sc, sp_sc)
			spark.rotation = _time * 0.8

	for s: Dictionary in _star_sprites:
		var sy: float = float(s["y"])
		if sy < vis_top or sy > vis_bottom:
			continue
		var node: Sprite2D = s["node"] as Sprite2D
		var sc: float = float(s["base_sc"]) * (1.0 + 0.08 * sin(_time * 3.2 + float(s["phase"])))
		node.scale = Vector2(sc, sc)

	if _current_aura != null:
		var ay: float = _current_aura.position.y
		var aura_vis: bool = (ay >= vis_top and ay <= vis_bottom)
		_current_aura.visible = aura_vis
		if aura_vis:
			var s_a: float = sin(_time * 3.4)
			var a_sc: float = 2.15 + 0.32 * s_a
			_current_aura.scale = Vector2(a_sc, a_sc * 0.70)
			_current_aura.modulate.a = 0.55 + 0.30 * (s_a * 0.5 + 0.5)

	var wrap_max_x: float = _map_width + 200.0
	for cp: Dictionary in _cloud_sprites:
		var nx: float = float(cp["x"]) + float(cp["speed"]) * delta
		if nx > wrap_max_x:
			nx = -200.0
		elif nx < -200.0:
			nx = wrap_max_x
		cp["x"] = nx
		var cy: float = float(cp["y"])
		var cnode: Sprite2D = cp["node"] as Sprite2D
		var in_view: bool = (cy >= vis_top and cy <= vis_bottom)
		cnode.visible = in_view
		if in_view:
			cnode.position.x = nx

	for sp_d: Dictionary in _sparkle_sprites:
		var spy: float = float(sp_d["y"])
		var node: Sprite2D = sp_d["node"] as Sprite2D
		var in_view: bool = (spy >= vis_top and spy <= vis_bottom)
		node.visible = in_view
		if not in_view:
			continue
		var wave: float = sin(_time * 2.6 + float(sp_d["phase"])) * 0.5 + 0.5
		var tw: float = 0.25 + 0.75 * wave * wave
		var sc: float = float(sp_d["base_sc"]) * (0.8 + 0.3 * tw)
		node.scale = Vector2(sc, sc)
		node.modulate.a = tw * float(sp_d["max_alpha"])


func _append_ribbon_strip(verts: PackedVector2Array, cols: PackedColorArray, pts: PackedVector2Array, normals: Array[Vector2], start_idx: int, end_idx: int, half_w: float, offset: Vector2, col: Color) -> void:
	for j: int in range(start_idx, end_idx):
		var a0: Vector2 = pts[j] + offset - normals[j] * half_w
		var a1: Vector2 = pts[j] + offset + normals[j] * half_w
		var b0: Vector2 = pts[j + 1] + offset - normals[j + 1] * half_w
		var b1: Vector2 = pts[j + 1] + offset + normals[j + 1] * half_w
		verts.append(a0)
		verts.append(a1)
		verts.append(b1)
		verts.append(a0)
		verts.append(b1)
		verts.append(b0)
		for _k: int in range(6):
			cols.append(col)


func _append_circle_tris(verts: PackedVector2Array, cols: PackedColorArray, center: Vector2, radius: float, col: Color, segs: int = 12) -> void:
	for s_i: int in range(segs):
		var a0: float = float(s_i) * TAU / float(segs)
		var a1: float = float(s_i + 1) * TAU / float(segs)
		verts.append(center)
		verts.append(center + Vector2(cos(a0), sin(a0)) * radius)
		verts.append(center + Vector2(cos(a1), sin(a1)) * radius)
		cols.append(col)
		cols.append(col)
		cols.append(col)


func _build_ribbon_mesh() -> void:
	var verts := PackedVector2Array()
	var cols := PackedColorArray()

	var pts: PackedVector2Array = _curve.get_baked_points()
	if pts.size() >= 2:
		var normals: Array[Vector2] = []
		normals.resize(pts.size())
		for i: int in range(pts.size()):
			var p_prev: Vector2 = pts[maxi(0, i - 1)]
			var p_next: Vector2 = pts[mini(pts.size() - 1, i + 1)]
			var tang: Vector2 = (p_next - p_prev).normalized()
			normals[i] = Vector2(-tang.y, tang.x)

		var skyfall: bool = _is_skyfall_map()
		var stripe_col: Color = Color("#38BDF8") if skyfall else Color("#FB923C")
		var rim_col: Color = Color("#0284C7") if skyfall else Color("#C2410C")
		var cream_col: Color = Color("#F0F9FF") if skyfall else Color("#FFFBEB")

		# 1. Soft drop shadow & extruded 3D underside edge beneath the floating ribbon
		_append_ribbon_strip(verts, cols, pts, normals, 0, pts.size() - 1, 26.0, Vector2(0.0, 12.0), Color(0.10, 0.22, 0.38, 0.28))
		_append_ribbon_strip(verts, cols, pts, normals, 0, pts.size() - 1, 24.0, Vector2(0.0, 5.0), rim_col)

		# 2. Alternating orange/cream (or sky-blue/white) striped ribbon segments
		var tile_step: int = 3
		var tile_idx: int = 0
		var idx: int = 0
		while idx < pts.size() - 1:
			var end_idx: int = mini(pts.size() - 1, idx + tile_step)
			_append_ribbon_strip(verts, cols, pts, normals, idx, end_idx, 21.0, Vector2.ZERO, stripe_col if (tile_idx % 2 == 0) else cream_col)
			tile_idx += 1
			idx = end_idx

		# 3. Crisp top glossy specular highlight along the floating ribbon
		var gloss_pts := PackedVector2Array()
		gloss_pts.resize(pts.size())
		for i: int in range(pts.size()):
			gloss_pts[i] = pts[i] - normals[i] * 8.0
		_append_ribbon_strip(verts, cols, gloss_pts, normals, 0, gloss_pts.size() - 1, 3.0, Vector2.ZERO, Color(1.0, 1.0, 1.0, 0.38))

	# 4. Golden stepping-dot bridge linking each reward level directly to its adjacent chest
	for ca: Dictionary in _chest_anchors:
		var a: Vector2 = ca["level_pos"] as Vector2
		var b: Vector2 = ca["chest_pos"] as Vector2
		var dir: Vector2 = (b - a).normalized()
		var p_start: Vector2 = a + dir * 74.0
		var p_end: Vector2 = b - dir * 56.0
		if p_start.distance_to(p_end) > 8.0:
			for step_i: int in range(3):
				var t: float = float(step_i + 1) / 4.0
				var dp: Vector2 = p_start.lerp(p_end, t)
				_append_circle_tris(verts, cols, dp + Vector2(0.0, 2.0), 6.5, Color(0.55, 0.25, 0.04, 0.45), 10)
				_append_circle_tris(verts, cols, dp, 5.5, Color("#FDE047"), 10)
				_append_circle_tris(verts, cols, dp, 2.5, Color("#FFFBEB"), 8)

	if verts.is_empty():
		_ribbon_mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_ribbon_mesh = mesh


func _draw() -> void:
	# Batched ribbon path + stepping dots drawn in 1 single draw call
	if _ribbon_mesh != null:
		draw_mesh(_ribbon_mesh, null)
