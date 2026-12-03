extends Control

signal level_selected(level_id: int)

const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_island.png")
const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const TREE_TEX: Texture2D = preload("res://assets/sprites/map_tree.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const CLOUD_TEX: Texture2D = preload("res://assets/ui/cloud_puff.svg")

const PEDESTAL_BLUE: Texture2D = preload("res://assets/sprites/pedestal_blue.png")
const PEDESTAL_PURPLE: Texture2D = preload("res://assets/sprites/pedestal_purple.png")
const PEDESTAL_PINK: Texture2D = preload("res://assets/sprites/pedestal_pink.png")
const PEDESTAL_CURRENT: Texture2D = preload("res://assets/sprites/pedestal_current.png")
const PEDESTAL_LOCKED: Texture2D = preload("res://assets/sprites/pedestal_locked.png")

var _map_height: float = 2800.0
var _max_visible_level: int = 15
var _playable_start_d: float = 0.0
var _playable_end_d: float = 0.0
var _last_center_x: float = -1.0
var _curve: Curve2D = Curve2D.new()
var _level_positions: Array[Vector2] = []
var _chest_nodes: Array[Dictionary] = []
var _tree_sprites: Array[Dictionary] = []
var _star_sprites: Array[Dictionary] = []
var _current_aura: Sprite2D = null
var _cliff_rocks: Array[Dictionary] = []
var _flowers: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []
var _cloud_puffs: Array[Dictionary] = []
var _time: float = 0.0

func _get_map_center_x() -> float:
	var eff_w: float = maxf(1080.0, size.x if size.x > 100.0 else get_viewport_rect().size.x)
	return eff_w * 0.5

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(_on_resized)
	_rebuild_stage_map()

func _on_resized() -> void:
	var cx: float = _get_map_center_x()
	if absf(cx - _last_center_x) > 2.0:
		_rebuild_stage_map()

func _rebuild_stage_map() -> void:
	for ch: Node in get_children():
		ch.queue_free()
	_current_aura = null
	var unlocked: int = int(SaveManager.data.get("unlocked_level", 1))
	_max_visible_level = maxi(16, unlocked + 8)
	_map_height = maxf(2800.0, float(_max_visible_level) * 230.0)
	var eff_w: float = maxf(1080.0, size.x if size.x > 100.0 else get_viewport_rect().size.x)
	custom_minimum_size = Vector2(eff_w, _map_height)
	_last_center_x = eff_w * 0.5
	_build_winding_curve()
	_build_decorations()
	_populate_nodes(unlocked)
	queue_redraw()

func _build_winding_curve() -> void:
	_curve.clear_points()
	var segs: int = maxi(7, _max_visible_level / 2)
	var bottom_edge_y: float = _map_height + 140.0
	var bottom_y: float = _map_height - 340.0
	var highest_node_y: float = maxf(220.0, GameManager.get_safe_top_inset() + 140.0)
	var top_edge_y: float = -140.0
	var center_x: float = _get_map_center_x()

	# 1. Bottom scenic tail extending below _map_height + 100 so bottom scroll has zero cut-off
	_curve.add_point(Vector2(center_x + 210.0, bottom_edge_y), Vector2.ZERO, Vector2(-35.0, -165.0))

	# 2. Playable winding S-curve from bottom_y up to highest_node_y
	var first_playable := Vector2(center_x + 100.0, bottom_y)
	var last_playable := Vector2(center_x - 80.0, highest_node_y)
	for i: int in range(segs + 1):
		var ratio: float = float(i) / float(segs)
		var y_pos: float = lerpf(bottom_y, highest_node_y, ratio)
		var x_pos: float
		if i == 0:
			x_pos = first_playable.x
		elif i == segs:
			x_pos = last_playable.x
		else:
			x_pos = (center_x - 270.0) if (i % 2 == 1) else (center_x + 270.0)
		var in_v := Vector2(0.0, 155.0)
		var out_v := Vector2(0.0, -155.0)
		_curve.add_point(Vector2(x_pos, y_pos), in_v, out_v)

	# 3. Top scenic continuation tail extending seamlessly past y = 0 to top_edge_y = -140.0
	_curve.add_point(Vector2(center_x + 135.0, top_edge_y), Vector2(0.0, 165.0), Vector2.ZERO)

	_playable_start_d = _curve.get_closest_offset(first_playable)
	_playable_end_d = _curve.get_closest_offset(last_playable)

func _build_decorations() -> void:
	_cliff_rocks.clear()
	_flowers.clear()
	_sparkles.clear()
	_cloud_puffs.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42429

	var pts: PackedVector2Array = _curve.get_baked_points()
	# Layered tapered rock pillars beneath the winding island for rich 3D floating cliff look
	for i: int in range(0, pts.size(), 3):
		var pt: Vector2 = pts[i]
		var depth_h: float = rng.randf_range(76.0, 148.0)
		var w_top: float = rng.randf_range(58.0, 102.0)
		var ox: float = rng.randf_range(-42.0, 42.0)
		var shade_mix: float = rng.randf_range(0.0, 1.0)
		_cliff_rocks.append({
			"pos": pt + Vector2(ox, 28.0),
			"w": w_top,
			"h": depth_h,
			"skew": rng.randf_range(-16.0, 16.0),
			"shade": shade_mix,
		})

	# Tiny wildflowers and grass tufts lining both sides of the winding island
	var flower_colors: Array[Color] = [
		Color("#FDE047"), Color("#F9A8D4"), Color("#FFFFFF"), Color("#C4B5FD"), Color("#FDBA74")
	]
	for i: int in range(2, pts.size() - 2, 2):
		if rng.randf() > 0.65:
			continue
		var p0: Vector2 = pts[i]
		var tangent: Vector2 = (pts[mini(pts.size() - 1, i + 1)] - pts[maxi(0, i - 1)]).normalized()
		var normal: Vector2 = Vector2(-tangent.y, tangent.x)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var dist: float = rng.randf_range(44.0, 74.0)
		_flowers.append({
			"pos": p0 + normal * side * dist,
			"r": rng.randf_range(4.0, 7.5),
			"col": flower_colors[rng.randi() % flower_colors.size()],
		})

	# Soft misty cloud puffs weaving around the floating island
	var map_w: float = _get_map_center_x() * 2.0
	var cloud_count: int = int(_map_height / 340.0)
	for i: int in range(cloud_count):
		_cloud_puffs.append({
			"x": rng.randf_range(40.0, map_w - 40.0),
			"y": rng.randf_range(-40.0, _map_height + 40.0),
			"scale": rng.randf_range(0.65, 1.35),
			"speed": rng.randf_range(8.0, 22.0) * (1.0 if i % 2 == 0 else -1.0),
			"alpha": rng.randf_range(0.18, 0.34),
		})

	# Ambient magical stardust sparkles
	for i: int in range(38):
		_sparkles.append({
			"pos": Vector2(rng.randf_range(60.0, map_w - 60.0), rng.randf_range(20.0, _map_height - 40.0)),
			"phase": rng.randf_range(0.0, TAU),
			"size": rng.randf_range(12.0, 26.0),
			"warm": i % 2 == 0,
		})

func _populate_nodes(unlocked: int) -> void:
	var total_len: float = _curve.get_baked_length()
	_level_positions.clear()
	_chest_nodes.clear()
	_tree_sprites.clear()
	_star_sprites.clear()

	# Place lush 3D fantasy trees along outer bends of the entire extended island
	var map_w: float = _get_map_center_x() * 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7711
	var tree_samples: int = maxi(10, _max_visible_level)
	for t_i: int in range(tree_samples):
		var ratio: float = (float(t_i) + 0.35) / float(tree_samples)
		var d: float = ratio * total_len
		var pos: Vector2 = _curve.sample_baked(d)
		var pos_next: Vector2 = _curve.sample_baked(minf(total_len, d + 12.0))
		var tangent: Vector2 = (pos_next - pos).normalized()
		var normal: Vector2 = Vector2(-tangent.y, tangent.x)
		var side: float = -1.0 if (t_i % 2 == 0) else 1.0
		var tree_pos: Vector2 = pos + normal * side * rng.randf_range(84.0, 114.0)
		tree_pos.x = clampf(tree_pos.x, 86.0, map_w - 86.0)
		var sp := Sprite2D.new()
		sp.texture = TREE_TEX
		var sc: float = rng.randf_range(0.42, 0.62)
		sp.scale = Vector2(sc * (-1.0 if side < 0.0 else 1.0), sc)
		sp.position = tree_pos + Vector2(0.0, -28.0)
		sp.offset = Vector2(0.0, -35.0)
		sp.z_index = 2
		add_child(sp)
		_tree_sprites.append({"node": sp, "phase": rng.randf_range(0.0, TAU)})

	# Level Pedestal Nodes + 3D Stars sampled strictly along the playable span [bottom_y -> highest_node_y]
	var completed_pedestals: Array[Texture2D] = [PEDESTAL_PINK, PEDESTAL_PURPLE, PEDESTAL_BLUE]
	var center_x: float = _get_map_center_x()
	for lv: int in range(1, _max_visible_level + 1):
		var ratio: float = float(lv - 1) / float(maxi(1, _max_visible_level - 1))
		var d_lv: float = lerpf(_playable_start_d, _playable_end_d, ratio)
		var pos: Vector2 = _curve.sample_baked(d_lv)
		_level_positions.append(pos)

		# Current level pulsing golden aura beneath pedestal
		if lv == unlocked:
			_current_aura = Sprite2D.new()
			_current_aura.texture = GLOW_TEX
			_current_aura.position = pos + Vector2(0.0, 2.0)
			_current_aura.scale = Vector2(2.2, 1.55)
			_current_aura.modulate = Color(1.0, 0.88, 0.42, 0.78)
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

		# Level number badge centered on the pedestal pad (matches Game Screen cartoon text style)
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

		if lv == unlocked:
			var tw: Tween = create_tween().set_loops()
			tw.tween_property(btn, "scale", Vector2(1.09, 1.09), 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(btn, "scale", Vector2.ONE, 0.62).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		# 3 Golden stars hovering in an arc above each level pedestal
		var stars_earned: int = SaveManager.get_level_stars(lv)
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
				if earned:
					_star_sprites.append({"node": sp, "base_sc": base_sc, "phase": float(lv) * 0.7 + float(s_i) * 0.9})

		# Floating Treasure Chest Island floating cleanly in the open sky pocket opposite the bend
		if lv == 5 or (lv >= 10 and lv % 5 == 0):
			var cx: float = (center_x + 295.0) if pos.x < center_x else (center_x - 295.0)
			var cpos := Vector2(cx, pos.y - 38.0)

			var aura := Sprite2D.new()
			aura.texture = GLOW_TEX
			aura.position = cpos + Vector2(0.0, -8.0)
			aura.scale = Vector2(2.45, 2.45)
			aura.modulate = Color(1.0, 0.92, 0.55, 0.76)
			aura.z_index = 4
			add_child(aura)

			var chest := Sprite2D.new()
			chest.texture = CHEST_TEX
			chest.scale = Vector2(0.84, 0.84)
			chest.position = cpos
			chest.z_index = 5
			add_child(chest)

			var sp_star := Sprite2D.new()
			sp_star.texture = SPARKLE_TEX
			sp_star.position = cpos + Vector2(68.0, -64.0)
			sp_star.scale = Vector2(0.65, 0.65)
			sp_star.z_index = 6
			add_child(sp_star)

			_chest_nodes.append({
				"chest": chest,
				"aura": aura,
				"spark": sp_star,
				"base_y": cpos.y,
				"phase": float(lv) * 0.85,
			})

func get_current_level_y() -> float:
	var idx: int = clampi(int(SaveManager.data.get("unlocked_level", 1)) - 1, 0, maxi(0, _level_positions.size() - 1))
	return _level_positions[idx].y if not _level_positions.is_empty() else _map_height * 0.7

func _process(delta: float) -> void:
	_time += delta

	for c: Dictionary in _chest_nodes:
		var phase: float = float(c["phase"])
		var bob: float = sin(_time * 2.3 + phase) * 10.0
		var chest: Sprite2D = c["chest"] as Sprite2D
		var aura: Sprite2D = c["aura"] as Sprite2D
		var spark: Sprite2D = c["spark"] as Sprite2D
		chest.position.y = float(c["base_y"]) + bob
		aura.position.y = float(c["base_y"]) - 8.0 + bob
		var pulse: float = 2.45 + 0.35 * sin(_time * 3.1 + phase)
		aura.scale = Vector2(pulse, pulse)
		aura.modulate.a = 0.52 + 0.25 * (sin(_time * 3.1 + phase) * 0.5 + 0.5)
		spark.position.y = float(c["base_y"]) - 64.0 + bob * 1.15
		var sp_sc: float = 0.35 + 0.45 * pow(sin(_time * 3.6 + phase) * 0.5 + 0.5, 2.0)
		spark.scale = Vector2(sp_sc, sp_sc)
		spark.rotation = _time * 0.8

	for t: Dictionary in _tree_sprites:
		var node: Sprite2D = t["node"] as Sprite2D
		node.rotation = sin(_time * 1.45 + float(t["phase"])) * 0.032

	for s: Dictionary in _star_sprites:
		var node: Sprite2D = s["node"] as Sprite2D
		var sc: float = float(s["base_sc"]) * (1.0 + 0.08 * sin(_time * 3.2 + float(s["phase"])))
		node.scale = Vector2(sc, sc)

	if _current_aura != null:
		var a_sc: float = 2.1 + 0.35 * sin(_time * 3.4)
		_current_aura.scale = Vector2(a_sc, a_sc * 0.72)
		_current_aura.modulate.a = 0.55 + 0.30 * (sin(_time * 3.4) * 0.5 + 0.5)

	for cp: Dictionary in _cloud_puffs:
		cp["x"] = float(cp["x"]) + float(cp["speed"]) * delta
		if float(cp["x"]) > 1280.0:
			cp["x"] = -200.0
		elif float(cp["x"]) < -200.0:
			cp["x"] = 1280.0

	queue_redraw()

func _draw() -> void:
	# 1. Soft clouds drifting behind the island path
	for cp: Dictionary in _cloud_puffs:
		var sc: float = float(cp["scale"])
		var sz := Vector2(360.0, 180.0) * sc
		var pos := Vector2(float(cp["x"]), float(cp["y"]))
		draw_texture_rect(CLOUD_TEX, Rect2(pos - sz * 0.5, sz), false, Color(1.0, 0.97, 0.94, float(cp["alpha"])))

	var pts: PackedVector2Array = _curve.get_baked_points()
	if pts.size() >= 2:
		# 2. Tapered 3D rocky stalactite cliffs underneath the island
		for r: Dictionary in _cliff_rocks:
			var p: Vector2 = r["pos"]
			var hw: float = float(r["w"]) * 0.5
			var hh: float = float(r["h"])
			var sk: float = float(r["skew"])
			var sh: float = float(r["shade"])
			var poly := PackedVector2Array([
				p + Vector2(-hw, 0.0),
				p + Vector2(hw, 0.0),
				p + Vector2(hw * 0.52 + sk, hh * 0.62),
				p + Vector2(sk * 1.1, hh),
				p + Vector2(-hw * 0.54 + sk * 0.6, hh * 0.68),
			])
			var rock_col := Color("#5C3A2E").lerp(Color("#7C4D3B"), sh)
			draw_colored_polygon(poly, rock_col)
			# Highlight left bevel facet on each rock pillar
			var facet := PackedVector2Array([
				p + Vector2(-hw, 0.0),
				p + Vector2(0.0, 0.0),
				p + Vector2(sk * 0.4, hh * 0.85),
				p + Vector2(-hw * 0.54 + sk * 0.6, hh * 0.68),
			])
			draw_colored_polygon(facet, rock_col.lightened(0.18))

		# 3. Continuous underside rock ledge & cool atmospheric mist shadow
		var deep_pts := PackedVector2Array()
		var ledge_pts := PackedVector2Array()
		var lip_pts := PackedVector2Array()
		for pt: Vector2 in pts:
			deep_pts.append(pt + Vector2(0.0, 56.0))
			ledge_pts.append(pt + Vector2(0.0, 34.0))
			lip_pts.append(pt + Vector2(0.0, 14.0))

		draw_polyline(deep_pts, Color(0.24, 0.16, 0.30, 0.45), 210.0, true)
		draw_polyline(ledge_pts, Color("#6D4234"), 198.0, true)
		draw_polyline(lip_pts, Color("#8D5B45"), 190.0, true)

		# 4. Lush layered emerald-to-sunlit-lime island grass deck
		draw_polyline(pts, Color("#15803D"), 194.0, true)
		draw_polyline(pts, Color("#22C55E"), 174.0, true)
		var sun_grass_pts := PackedVector2Array()
		for pt: Vector2 in pts:
			sun_grass_pts.append(pt + Vector2(-4.0, -5.0))
		draw_polyline(sun_grass_pts, Color("#86EFAC"), 134.0, true)

		# 5. Warm cobblestone winding road in the center with soft earth edge
		draw_polyline(pts, Color("#C69C6D"), 70.0, true)
		draw_polyline(pts, Color("#FDE68A"), 56.0, true)
		draw_polyline(pts, Color("#FEF9C3"), 32.0, true)

	# 6. Wildflowers dotted along the grass banks
	for f: Dictionary in _flowers:
		var pos: Vector2 = f["pos"]
		var rad: float = float(f["r"])
		draw_circle(pos + Vector2(1.5, 2.0), rad * 1.05, Color(0.08, 0.32, 0.14, 0.45))
		draw_circle(pos, rad, f["col"] as Color)
		draw_circle(pos, rad * 0.42, Color("#FEF08A"))

	# 7. Magical floating sparkles across the sky map
	for s: Dictionary in _sparkles:
		var tw: float = 0.25 + 0.75 * pow(sin(_time * 2.6 + float(s["phase"])) * 0.5 + 0.5, 1.8)
		var sz: float = float(s["size"]) * (0.8 + 0.3 * tw)
		var col: Color = Color(1.0, 0.96, 0.75, tw * 0.90) if bool(s["warm"]) else Color(0.76, 0.94, 1.0, tw * 0.82)
		var pos: Vector2 = s["pos"]
		draw_texture_rect(SPARKLE_TEX, Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, col)
