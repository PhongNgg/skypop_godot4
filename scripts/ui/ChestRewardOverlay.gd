class_name ChestRewardOverlay
extends Control

## 3D-styled animated Treasure Chest Reward Overlay matching CompletedPopupOverlay:
## Phase 1 (0.45s): Midnight sky dim backdrop + golden starburst + bouncing chest_island.png + "Tap to Open"
## Phase 2 (0.70s): 3 accelerating wobble rotations + squash-and-stretch + golden flash + radial sparkles
## Phase 3 (1.20s): Glossy 3D gold-rimmed squircle loot cards arc outward + immediate SaveManager grant
## Phase 4 (~1.8s): Celebratory pulse + auto-advance fade-out + "Continue" CTA shortcut

signal finished

const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_only.png")
const COIN_TEX: Texture2D = preload("res://assets/sprites/icon_coin.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const BUBBLE_BOMB_TEX: Texture2D = preload("res://assets/sprites/bubble_bomb.png")
const BUBBLE_RAINBOW_TEX: Texture2D = preload("res://assets/sprites/bubble_rainbow.png")
const BUBBLE_FIRE_TEX: Texture2D = preload("res://assets/sprites/bubble_fire.png")
const BUBBLE_LIGHTNING_TEX: Texture2D = preload("res://assets/sprites/bubble_lightning.png")
const IC_AIM: Texture2D = preload("res://assets/ui/ic_aim.svg")

const CONFETTI_COLORS: Array[Color] = [
	Color("#FDE047"),
	Color("#38BDF8"),
	Color("#F472B6"),
	Color("#4ADE80"),
	Color("#FB923C"),
	Color("#C084FC"),
]

var _bg_rect: ColorRect = null
var _fx_canvas: Control = null
var _flash_rect: ColorRect = null
var _safe_margin: MarginContainer = null
var _dialog_panel: PanelContainer = null
var _dialog_fx: Control = null
var _ribbon_layer: Control = null
var _content_vb: VBoxContainer = null
var _header_lbl: CompletedPopupOverlay.CartoonHeadline = null
var _ribbon_arc_radius: float = 1320.0
var _chest_stage: Control = null
var _chest_aura: TextureRect = null
var _chest_icon: TextureRect = null
var _hint_lbl: Label = null
var _btn_open: Button = null
var _loot_stage: Control = null
var _btn_continue: Button = null

var _anim_time: float = 0.0
var _phase: int = 0 # 0: entrance, 1: ready_to_open, 2: opening, 3: revealed, 4: closing
var _rewards_granted: bool = false
var _finished_emitted: bool = false
var _loot_items: Array[Dictionary] = []
var _confetti: Array[Dictionary] = []
var _burst_particles: Array[Dictionary] = []
var _loot_cards: Array[Control] = []
var _entrance_tw: Tween = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_roll_weighted_loot()
	_build_ui()
	_init_ambient_confetti()
	get_viewport().size_changed.connect(_apply_safe_layout)
	_apply_safe_layout()
	_play_entrance_phase()

func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_layout):
		vp.size_changed.disconnect(_apply_safe_layout)

func _roll_weighted_loot() -> void:
	_loot_items.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var weights: Array = [
		["aim_line", 26],
		["bomb", 24],
		["fire", 20],
		["rainbow", 16],
		["lightning", 14],
	]
	var roll: int = rng.randi_range(0, 99)
	var accum: int = 0
	var picked: String = "aim_line"
	for entry: Array in weights:
		accum += int(entry[1])
		if roll < accum:
			picked = str(entry[0])
			break
	_loot_items.append({"type": "item", "id": picked, "amount": 1})

func _get_loot_texture(item_id: String) -> Texture2D:
	match item_id:
		"coins":
			return COIN_TEX
		"bomb":
			return BUBBLE_BOMB_TEX
		"rainbow":
			return BUBBLE_RAINBOW_TEX
		"fire":
			return BUBBLE_FIRE_TEX
		"lightning":
			return BUBBLE_LIGHTNING_TEX
		"aim_line":
			return IC_AIM
	return STAR_TEX

func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.05, 0.08, 0.18, 0.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_bg_rect.gui_input.connect(_on_backdrop_input)
	add_child(_bg_rect)

	_fx_canvas = Control.new()
	_fx_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_canvas.draw.connect(_draw_fx)
	add_child(_fx_canvas)

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(center)

	_dialog_panel = PanelContainer.new()
	_dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb_dlg := StyleBoxFlat.new()
	sb_dlg.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sb_dlg.content_margin_left = 46
	sb_dlg.content_margin_right = 46
	sb_dlg.content_margin_top = 18
	sb_dlg.content_margin_bottom = 48
	_dialog_panel.add_theme_stylebox_override("panel", sb_dlg)
	_dialog_panel.draw.connect(_draw_dialog_chrome)
	_dialog_panel.resized.connect(func() -> void:
		if _ribbon_layer != null:
			_ribbon_layer.queue_redraw()
	)
	center.add_child(_dialog_panel)

	_dialog_fx = Control.new()
	_dialog_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialog_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_fx.draw.connect(_draw_dialog_fx)
	_dialog_panel.add_child(_dialog_fx)

	_ribbon_layer = Control.new()
	_ribbon_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ribbon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ribbon_layer.draw.connect(_draw_ribbon_layer)
	_dialog_panel.add_child(_ribbon_layer)

	_content_vb = VBoxContainer.new()
	_content_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_vb.add_theme_constant_override("separation", 20)
	_content_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_panel.add_child(_content_vb)

	var header_wrap := Control.new()
	header_wrap.custom_minimum_size = Vector2(0.0, 114.0)
	header_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_wrap.clip_contents = false
	header_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vb.add_child(header_wrap)

	_header_lbl = CompletedPopupOverlay.CartoonHeadline.new()
	_header_lbl.setup_text(
		tr("CHEST_OVERLAY_TITLE"),
		94,
		Color("#FFFBEB"),
		Color("#FFFFFF"),
		Color("#9A3412"),
		Color("#6B1D00"),
		true,
		_ribbon_arc_radius
	)
	_header_lbl.anchor_left = 0.0
	_header_lbl.anchor_right = 1.0
	_header_lbl.anchor_top = 0.5
	_header_lbl.anchor_bottom = 0.5
	_header_lbl.offset_left = -36.0
	_header_lbl.offset_right = 36.0
	_header_lbl.offset_top = -90.0
	_header_lbl.offset_bottom = 62.0
	_header_lbl.scale = Vector2(1.0, 1.12)
	_header_lbl.z_index = 2
	_header_lbl.resized.connect(func() -> void:
		_header_lbl.pivot_offset = _header_lbl.size * 0.5
	)
	header_wrap.add_child(_header_lbl)

	_chest_stage = Control.new()
	_chest_stage.custom_minimum_size = Vector2(400.0, 310.0)
	_chest_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chest_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_chest_stage.gui_input.connect(_on_backdrop_input)
	_content_vb.add_child(_chest_stage)

	_chest_aura = TextureRect.new()
	_chest_aura.texture = GLOW_TEX
	_chest_aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chest_aura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chest_aura.size = Vector2(400.0, 400.0)
	_chest_aura.position = Vector2(0.0, -45.0)
	_chest_aura.pivot_offset = Vector2(200.0, 200.0)
	_chest_aura.modulate = Color(1.0, 0.86, 0.30, 0.82)
	_chest_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest_stage.add_child(_chest_aura)

	_chest_icon = TextureRect.new()
	_chest_icon.texture = CHEST_TEX
	_chest_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_chest_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chest_icon.size = Vector2(290.0, 290.0)
	_chest_icon.position = Vector2(55.0, 10.0)
	_chest_icon.pivot_offset = Vector2(145.0, 165.0)
	_chest_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chest_stage.add_child(_chest_icon)

	_hint_lbl = Label.new()
	_hint_lbl.text = tr("CHEST_TAP_OPEN")
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.add_theme_font_size_override("font_size", 34)
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_game_text(_hint_lbl, Color("#FFFBEB"), Color("#9A3412"), 7, Color("#7C2D12"), Vector2i(0, 3))
	_content_vb.add_child(_hint_lbl)

	var open_center := CenterContainer.new()
	open_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vb.add_child(open_center)

	_btn_open = Button.new()
	_btn_open.custom_minimum_size = Vector2(360.0, 96.0)
	_btn_open.add_theme_font_size_override("font_size", 34)
	_btn_open.text = tr("QUEST_CHEST_CLAIM")
	UiTheme.style_glossy_cta(_btn_open, Color("#F59E0B"), Color("#FEF08A"), Color(1.0, 0.72, 0.14, 0.50), 32)
	UiTheme.attach_press_bounce(_btn_open)
	_btn_open.pressed.connect(func() -> void:
		if _phase == 0 or _phase == 1:
			_play_open_sequence()
	)
	open_center.add_child(_btn_open)

	_loot_stage = Control.new()
	_loot_stage.custom_minimum_size = Vector2(760.0, 236.0)
	_loot_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_loot_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loot_stage.visible = false
	_content_vb.add_child(_loot_stage)

	var cta_center := CenterContainer.new()
	cta_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vb.add_child(cta_center)

	_btn_continue = Button.new()
	_btn_continue.custom_minimum_size = Vector2(360.0, 96.0)
	_btn_continue.add_theme_font_size_override("font_size", 34)
	_btn_continue.text = tr("CHEST_CONTINUE")
	_btn_continue.visible = false
	UiTheme.style_glossy_cta(_btn_continue, Color("#10B981"), Color("#A7F3D0"), Color(0.16, 0.86, 0.58, 0.48), 32)
	UiTheme.attach_press_bounce(_btn_continue)
	_btn_continue.pressed.connect(func() -> void:
		EventBus.sfx_requested.emit("ui_click", 1.0)
		_finish_and_close()
	)
	cta_center.add_child(_btn_continue)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1.0, 0.96, 0.78, 0.0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

func _init_ambient_confetti() -> void:
	_confetti.clear()
	for i: int in range(48):
		_confetti.append({
			"rx": randf_range(0.04, 0.96),
			"ry": randf_range(0.04, 0.96),
			"r": randf_range(3.5, 7.5),
			"vy": randf_range(14.0, 36.0),
			"phase": randf_range(0.0, TAU),
			"col": CONFETTI_COLORS[i % CONFETTI_COLORS.size()],
		})

func _apply_safe_layout() -> void:
	if _safe_margin == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = vp
	var layout := ViewportAdapter.compute(
		vp,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var s: float = layout.ui_scale
	var m_l: int = int(ceilf(maxf(24.0, layout.safe_left + 16.0)))
	var m_r: int = int(ceilf(maxf(24.0, layout.safe_right + 16.0)))
	_safe_margin.add_theme_constant_override("margin_top", int(ceilf(layout.safe_top + 24.0)))
	_safe_margin.add_theme_constant_override("margin_bottom", int(ceilf(layout.safe_bottom + 28.0)))
	_safe_margin.add_theme_constant_override("margin_left", m_l)
	_safe_margin.add_theme_constant_override("margin_right", m_r)
	var avail_w: float = maxf(320.0, layout.viewport_size.x - float(m_l + m_r))
	var card_w: float = minf(900.0 * s, avail_w * 0.94)
	var side_pad: float = maxf(38.0, 46.0 * s)
	var inner_w: float = maxf(260.0, card_w - side_pad * 2.0)
	if _dialog_panel != null:
		_dialog_panel.custom_minimum_size = Vector2(card_w, 0.0)
		var dlg_sb: StyleBoxFlat = _dialog_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if dlg_sb != null:
			dlg_sb.content_margin_left = int(ceilf(side_pad))
			dlg_sb.content_margin_right = int(ceilf(side_pad))
			dlg_sb.content_margin_bottom = int(ceilf(maxf(44.0, 50.0 * s)))
	if _content_vb != null:
		_content_vb.custom_minimum_size = Vector2(inner_w, 0.0)
	_ribbon_arc_radius = 1320.0 * s
	if _header_lbl != null:
		_header_lbl.font_size = int(roundf(94.0 * s))
		_header_lbl.arc_radius = _ribbon_arc_radius
		_header_lbl.offset_left = -36.0 * s
		_header_lbl.offset_right = 36.0 * s
		_header_lbl.offset_top = -90.0 * s
		_header_lbl.offset_bottom = 62.0 * s
		_header_lbl.queue_redraw()
	if _hint_lbl != null:
		_hint_lbl.add_theme_font_size_override("font_size", int(roundf(34.0 * s)))
	var cta_w: float = minf(420.0 * s, inner_w - 16.0)
	var cta_h: float = 102.0 * s
	if _btn_open != null:
		_btn_open.custom_minimum_size = Vector2(cta_w, cta_h)
		_btn_open.add_theme_font_size_override("font_size", int(roundf(36.0 * s)))
	if _btn_continue != null:
		_btn_continue.custom_minimum_size = Vector2(cta_w, cta_h)
		_btn_continue.add_theme_font_size_override("font_size", int(roundf(36.0 * s)))
	if _loot_stage != null:
		_loot_stage.custom_minimum_size.x = inner_w
	if _ribbon_layer != null:
		_ribbon_layer.queue_redraw()

func _draw_dialog_chrome() -> void:
	if _dialog_panel == null:
		return
	var sz: Vector2 = _dialog_panel.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	# 1. Dialog sky-framed striped background (static; redrawn only on resize)
	_dialog_panel.draw_set_transform(Vector2(0.0, 32.0), 0.0, Vector2.ONE)
	UiTheme.draw_sky_dialog_frame(_dialog_panel, Vector2(sz.x, maxf(80.0, sz.y - 32.0)), false)
	_dialog_panel.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_ribbon_layer() -> void:
	if _ribbon_layer == null or _dialog_panel == null:
		return
	var sz: Vector2 = _dialog_panel.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	# 2. Arched 3D golden ribbon header drawn above _dialog_fx and below _content_vb
	var origin_offset: Vector2 = -_ribbon_layer.position
	var rib_w: float = sz.x + 24.0
	var hw: float = rib_w * 0.5
	var r_arc: float = maxf(_ribbon_arc_radius, hw + 60.0)
	var sagitta: float = r_arc - sqrt(maxf(1.0, r_arc * r_arc - hw * hw))
	UiTheme.draw_dialog_ribbon_header(_ribbon_layer, origin_offset.x + sz.x * 0.5, origin_offset.y - 10.0 + sagitta * 0.85, rib_w, 134.0, false, r_arc)

func _draw_dialog_fx() -> void:
	if _dialog_fx == null:
		return
	var sz: Vector2 = _dialog_fx.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	var inner_rect := Rect2(Vector2.ZERO, sz)
	var chest_c: Vector2 = Vector2(sz.x * 0.5, sz.y * 0.36)
	if _chest_icon != null and is_instance_valid(_chest_icon):
		chest_c = _chest_icon.get_global_rect().get_center() - _dialog_fx.global_position

	# Pass 1 (untextured): starburst rays + confetti dots
	var ray_cnt: int = 16
	var max_ray_r: float = minf(sz.x * 0.46, sz.y * 0.44)
	var pulse_r: float = 0.94 + 0.08 * sin(_anim_time * 3.0)
	var base_r: float = max_ray_r * (1.06 if _phase >= 3 else 0.88) * pulse_r
	for i: int in range(ray_cnt):
		var ang: float = _anim_time * (0.65 if _phase >= 3 else 0.40) + float(i) * (TAU / float(ray_cnt))
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var r_len: float = base_r * (1.0 if (i % 2 == 0) else 0.72)
		var tip: Vector2 = chest_c + dir * r_len
		tip.x = clampf(tip.x, 8.0, sz.x - 8.0)
		tip.y = clampf(tip.y, 8.0, sz.y - 8.0)
		var half_w: float = 20.0 if (i % 2 == 0) else 13.0
		var tri := PackedVector2Array([
			chest_c + dir * 18.0,
			tip + perp * half_w,
			tip - perp * half_w,
		])
		var ray_col: Color
		if _phase >= 3:
			var cc: Color = CONFETTI_COLORS[i % CONFETTI_COLORS.size()]
			ray_col = Color(cc.r, cc.g, cc.b, 0.30 if (i % 2 == 0) else 0.20)
		else:
			ray_col = Color(1.0, 0.90, 0.36, 0.24 if (i % 2 == 0) else 0.14)
		_dialog_fx.draw_colored_polygon(tri, ray_col)

	var cf_cnt: int = mini(22, _confetti.size())
	var sp_positions := PackedVector2Array()
	var sp_sizes := PackedFloat32Array()
	var sp_alphas := PackedFloat32Array()
	for idx: int in range(cf_cnt):
		var cf: Dictionary = _confetti[idx]
		var cx: float = float(cf["rx"]) * sz.x + sin(_anim_time * 1.6 + float(cf["phase"])) * 8.0
		var cy: float = fposmod(float(cf["ry"]) * sz.y + _anim_time * float(cf["vy"]) * 0.65, sz.y)
		var col: Color = cf["col"] as Color
		var twk: float = 0.45 + 0.55 * (sin(_anim_time * 3.4 + float(cf["phase"])) * 0.5 + 0.5)
		if idx % 3 == 0:
			sp_positions.append(Vector2(cx, cy))
			sp_sizes.append((18.0 if _phase >= 3 else 13.0) * (0.75 + 0.35 * twk))
			sp_alphas.append(0.78 * twk)
		else:
			var rad: float = float(cf["r"]) * (1.05 if _phase >= 3 else 0.80)
			_dialog_fx.draw_circle(Vector2(cx, cy), rad, Color(col.r, col.g, col.b, 0.68 * twk))

	# Pass 2 (GLOW_TEX): warm chest halo + non-star burst particles
	var halo_sz: float = minf(sz.x * 0.62, 360.0) * (1.04 + 0.08 * sin(_anim_time * 3.6))
	_dialog_fx.draw_texture_rect(
		GLOW_TEX,
		Rect2(chest_c - Vector2(halo_sz, halo_sz) * 0.5, Vector2(halo_sz, halo_sz)),
		false,
		Color(1.0, 0.92, 0.45, 0.52 if _phase >= 3 else 0.36)
	)
	for bp: Dictionary in _burst_particles:
		if bool(bp["is_star"]):
			continue
		var lpos: Vector2 = (bp["pos"] as Vector2) - _dialog_fx.global_position
		if not inner_rect.has_point(lpos):
			continue
		var frac: float = clampf(float(bp["life"]) / maxf(0.01, float(bp["max_life"])), 0.0, 1.0)
		var p_sz: float = float(bp["size"]) * (0.45 + 0.55 * frac)
		var col: Color = bp["col"] as Color
		_dialog_fx.draw_texture_rect(
			GLOW_TEX,
			Rect2(lpos - Vector2(p_sz, p_sz) * 0.5, Vector2(p_sz, p_sz)),
			false,
			Color(col.r, col.g, col.b, frac)
		)

	# Pass 3 (SPARKLE_TEX): twinkling dialog sparkles + star burst particles
	for i: int in range(sp_positions.size()):
		var sp_s: float = sp_sizes[i]
		_dialog_fx.draw_texture_rect(
			SPARKLE_TEX,
			Rect2(sp_positions[i] - Vector2(sp_s, sp_s) * 0.5, Vector2(sp_s, sp_s)),
			false,
			Color(1.0, 0.98, 0.82, sp_alphas[i])
		)
	for bp: Dictionary in _burst_particles:
		if not bool(bp["is_star"]):
			continue
		var lpos: Vector2 = (bp["pos"] as Vector2) - _dialog_fx.global_position
		if not inner_rect.has_point(lpos):
			continue
		var frac: float = clampf(float(bp["life"]) / maxf(0.01, float(bp["max_life"])), 0.0, 1.0)
		var p_sz: float = float(bp["size"]) * (0.45 + 0.55 * frac)
		var col: Color = bp["col"] as Color
		_dialog_fx.draw_texture_rect(
			SPARKLE_TEX,
			Rect2(lpos - Vector2(p_sz, p_sz) * 0.5, Vector2(p_sz, p_sz)),
			false,
			Color(col.r, col.g, col.b, frac)
		)

func _play_entrance_phase() -> void:
	_phase = 0
	var tw_bg: Tween = create_tween()
	tw_bg.tween_property(_bg_rect, "color:a", 0.88, 0.40).set_trans(Tween.TRANS_SINE)

	_header_lbl.modulate.a = 0.0
	_hint_lbl.modulate.a = 0.0
	_chest_icon.position = Vector2(55.0, -240.0)
	_chest_icon.scale = Vector2(0.75, 1.18)

	_entrance_tw = create_tween()
	_entrance_tw.set_parallel(true)
	_entrance_tw.tween_property(_chest_icon, "position:y", 10.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_entrance_tw.tween_property(_chest_icon, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_entrance_tw.tween_property(_header_lbl, "modulate:a", 1.0, 0.30)
	_entrance_tw.tween_property(_hint_lbl, "modulate:a", 1.0, 0.35).set_delay(0.15)
	_entrance_tw.chain().tween_callback(func() -> void:
		if _phase == 0:
			_phase = 1
	)

func _on_backdrop_input(event: InputEvent) -> void:
	var tapped: bool = false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tapped = true
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		tapped = true
	if not tapped:
		return
	if _phase == 0 or _phase == 1:
		_play_open_sequence()

func _play_open_sequence() -> void:
	if _phase >= 2:
		return
	if _phase == 0:
		if _entrance_tw != null and _entrance_tw.is_valid():
			_entrance_tw.kill()
		_entrance_tw = null
		_chest_icon.position.y = 10.0
		_chest_icon.scale = Vector2.ONE
		_header_lbl.modulate.a = 1.0
	_phase = 2
	_hint_lbl.visible = false
	if _btn_open != null:
		_btn_open.visible = false
	EventBus.sfx_requested.emit("swap", 1.15)

	# 3 accelerating wobble rotations + squash-and-stretch anticipation (0.70s total)
	var tw: Tween = create_tween()
	tw.tween_property(_chest_icon, "rotation", -0.13, 0.11).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_chest_icon, "scale", Vector2(1.12, 0.92), 0.11)
	tw.tween_property(_chest_icon, "rotation", 0.15, 0.10).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_chest_icon, "scale", Vector2(1.18, 0.90), 0.10)
	tw.tween_property(_chest_icon, "rotation", -0.18, 0.09).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_chest_icon, "scale", Vector2(1.25, 0.86), 0.09)
	tw.tween_property(_chest_icon, "rotation", 0.16, 0.08).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_chest_icon, "rotation", -0.12, 0.07).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_chest_icon, "rotation", 0.0, 0.09).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_chest_icon, "scale", Vector2(0.86, 1.24), 0.09)
	tw.tween_property(_chest_icon, "scale", Vector2(1.20, 1.20), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_trigger_loot_reveal)

func _spawn_radial_sparkles() -> void:
	_burst_particles.clear()
	var center: Vector2 = _chest_icon.get_global_rect().get_center()
	for i: int in range(28):
		var ang: float = (TAU * float(i) / 28.0) + randf_range(-0.1, 0.1)
		var spd: float = randf_range(260.0, 680.0)
		_burst_particles.append({
			"pos": center,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"life": randf_range(0.65, 1.15),
			"max_life": 1.15,
			"size": randf_range(24.0, 52.0),
			"col": CONFETTI_COLORS[i % CONFETTI_COLORS.size()],
			"is_star": i % 2 == 0,
		})

func _grant_loot_immediately() -> void:
	if _rewards_granted:
		return
	_rewards_granted = true
	for entry: Dictionary in _loot_items:
		var kind: String = str(entry.get("type", ""))
		var amt: int = int(entry.get("amount", 1))
		if kind == "coins":
			SaveManager.add_coins(amt)
		else:
			SaveManager.add_item(str(entry.get("id", "aim_line")), amt)

func _make_loot_squircle_card(entry: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(210.0, 224.0)
	card.size = Vector2(210.0, 224.0)
	card.pivot_offset = Vector2(105.0, 112.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var is_coin: bool = str(entry.get("type", "")) == "coins"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.24, 0.48, 0.96) if not is_coin else Color(0.26, 0.16, 0.04, 0.96)
	sb.border_color = Color("#FDE047")
	sb.set_border_width_all(4)
	sb.border_width_bottom = 10
	sb.set_corner_radius_all(34)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 18
	sb.content_margin_bottom = 16
	sb.shadow_color = Color(1.0, 0.78, 0.18, 0.46)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 6)
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var ic_wrap := Control.new()
	ic_wrap.custom_minimum_size = Vector2(118.0, 118.0)
	ic_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(ic_wrap)

	var glow := TextureRect.new()
	glow.texture = GLOW_TEX
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.modulate = Color(1.0, 0.90, 0.42, 0.65)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic_wrap.add_child(glow)

	var ic := TextureRect.new()
	ic.texture = _get_loot_texture(str(entry.get("id", "")))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(11.0, 11.0)
	ic.size = Vector2(96.0, 96.0)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic_wrap.add_child(ic)

	var amt_lbl := Label.new()
	amt_lbl.text = "+%d" % int(entry.get("amount", 1))
	amt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amt_lbl.add_theme_font_size_override("font_size", 42)
	amt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_game_text(amt_lbl, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 9, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 4))
	vb.add_child(amt_lbl)

	return card

func _trigger_loot_reveal() -> void:
	_phase = 3
	_grant_loot_immediately()
	EventBus.sfx_requested.emit("win", 1.0)
	_spawn_radial_sparkles()

	# Golden flash burst
	_flash_rect.color.a = 0.78
	var tw_fl: Tween = create_tween()
	tw_fl.tween_property(_flash_rect, "color:a", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_header_lbl.label_text = tr("CHEST_CONGRATS")
	_header_lbl.queue_redraw()
	_header_lbl.pivot_offset = _header_lbl.size * 0.5
	_header_lbl.scale = Vector2(0.75, 0.84)
	var tw_hdr: Tween = create_tween()
	tw_hdr.tween_property(_header_lbl, "scale", Vector2(1.0, 1.12), 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var tw_ch: Tween = create_tween()
	tw_ch.tween_property(_chest_icon, "scale", Vector2(0.92, 0.92), 0.24).set_trans(Tween.TRANS_BACK)

	_loot_stage.visible = true
	_btn_continue.visible = true
	_btn_continue.modulate.a = 0.0
	var tw_btn: Tween = create_tween()
	tw_btn.tween_property(_btn_continue, "modulate:a", 1.0, 0.35).set_delay(0.45)

	# Spawn squircle loot cards arcing outward from the chest center into a centered horizontal row
	_loot_cards.clear()
	var count: int = _loot_items.size()
	var stage_w: float = maxf(300.0, _loot_stage.custom_minimum_size.x)
	var gap: float = clampf(stage_w * 0.03, 14.0, 26.0)
	var card_w: float = minf(210.0, floorf((stage_w - gap * float(maxi(0, count - 1))) / float(maxi(1, count))))
	var card_sc: float = clampf(card_w / 210.0, 0.68, 1.0)
	var eff_w: float = 210.0 * card_sc
	var total_w: float = float(count) * eff_w + float(maxi(0, count - 1)) * gap
	var start_x: float = (stage_w - total_w) * 0.5
	var origin_local := Vector2((stage_w - 210.0) * 0.5, -180.0)

	for i: int in range(count):
		var card: Control = _make_loot_squircle_card(_loot_items[i])
		var slot_center_x: float = start_x + float(i) * (eff_w + gap) + eff_w * 0.5
		var target_pos := Vector2(slot_center_x - 105.0, 12.0)
		card.position = origin_local
		card.scale = Vector2(0.15, 0.15)
		_loot_stage.add_child(card)
		_loot_cards.append(card)

		var delay: float = float(i) * 0.14
		var peak_y: float = -245.0
		var tw_c: Tween = card.create_tween()
		tw_c.tween_method(func(t: float) -> void:
			var x_val: float = lerpf(origin_local.x, target_pos.x, t)
			var arc_h: float = sin(t * PI) * -95.0
			var y_val: float = lerpf(origin_local.y, target_pos.y, t) + arc_h + (1.0 - t) * (peak_y - origin_local.y) * 0.25
			card.position = Vector2(x_val, y_val)
		, 0.0, 1.0, 0.56).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw_c.parallel().tween_property(card, "scale", Vector2(card_sc, card_sc), 0.56).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Celebratory pulse after reveal (wait for player to tap Continue — no auto-close)
	var tw_pulse: Tween = create_tween()
	tw_pulse.tween_interval(1.10)
	tw_pulse.tween_callback(func() -> void:
		for c_node: Control in _loot_cards:
			if is_instance_valid(c_node):
				var tw_p: Tween = c_node.create_tween()
				tw_p.tween_property(c_node, "scale", Vector2(card_sc * 1.08, card_sc * 1.08), 0.14).set_trans(Tween.TRANS_SINE)
				tw_p.tween_property(c_node, "scale", Vector2(card_sc, card_sc), 0.18).set_trans(Tween.TRANS_BACK)
	)

func _finish_and_close() -> void:
	if _phase == 4:
		return
	_phase = 4
	_grant_loot_immediately()
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func() -> void:
		if not _finished_emitted:
			_finished_emitted = true
			finished.emit()
		queue_free()
	)

func _process(delta: float) -> void:
	_anim_time += delta

	if _phase == 1:
		var hint_sc: float = 1.0 + 0.06 * sin(_anim_time * 5.2)
		_hint_lbl.pivot_offset = _hint_lbl.size * 0.5
		_hint_lbl.scale = Vector2(hint_sc, hint_sc)
		_chest_icon.position.y = 10.0 + sin(_anim_time * 3.2) * 8.0
		if _btn_open != null and _btn_open.visible and not _btn_open.is_pressed():
			var bounce_tw: Tween = _btn_open.get_meta("_press_bounce_tw", null) as Tween
			if bounce_tw == null or not bounce_tw.is_valid():
				var b_sc: float = 1.0 + 0.035 * sin(_anim_time * 4.2)
				_btn_open.pivot_offset = _btn_open.size * 0.5
				_btn_open.scale = Vector2(b_sc, b_sc)

	if _chest_aura != null:
		var a_sc: float = 1.0 + 0.12 * sin(_anim_time * 3.0)
		_chest_aura.scale = Vector2(a_sc, a_sc)
		_chest_aura.rotation = _anim_time * 0.35

	var p_i: int = _burst_particles.size() - 1
	while p_i >= 0:
		var bp: Dictionary = _burst_particles[p_i]
		bp["life"] = float(bp["life"]) - delta
		if float(bp["life"]) <= 0.0:
			_burst_particles.remove_at(p_i)
		else:
			var vel: Vector2 = bp["vel"] as Vector2
			vel.y += 420.0 * delta
			bp["vel"] = vel
			bp["pos"] = (bp["pos"] as Vector2) + vel * delta
		p_i -= 1

	if _fx_canvas != null:
		_fx_canvas.queue_redraw()
	if _dialog_fx != null:
		_dialog_fx.queue_redraw()

func _draw_fx() -> void:
	var sz: Vector2 = _fx_canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# 1. Drifting midnight sky confetti
	for c: Dictionary in _confetti:
		var x: float = float(c["rx"]) * sz.x + sin(_anim_time * 1.3 + float(c["phase"])) * 12.0
		var y: float = fposmod(float(c["ry"]) * sz.y + _anim_time * float(c["vy"]), sz.y)
		var r: float = float(c["r"])
		var col: Color = c["col"] as Color
		var a: float = 0.50 + 0.42 * (sin(_anim_time * 2.6 + float(c["phase"])) * 0.5 + 0.5)
		_fx_canvas.draw_circle(Vector2(x, y), r, Color(col.r, col.g, col.b, a))

	# 2. Rotating golden starburst rays behind the Treasure Chest
	var chest_center: Vector2 = _chest_icon.get_global_rect().get_center() if _chest_icon != null else (sz * 0.5)
	var ray_cnt: int = 12
	var base_r: float = 310.0 if _phase >= 3 else 240.0
	for i: int in range(ray_cnt):
		var ang: float = _anim_time * 0.55 + float(i) * (TAU / float(ray_cnt))
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var r_len: float = base_r * (1.0 if (i % 2 == 0) else 0.74)
		var tri := PackedVector2Array([
			chest_center + dir * 24.0,
			chest_center + dir * r_len + perp * 22.0,
			chest_center + dir * r_len - perp * 22.0,
		])
		var ray_col: Color = Color(1.0, 0.88, 0.34, 0.22 if _phase < 3 else 0.32)
		_fx_canvas.draw_colored_polygon(tri, ray_col)

	# 3. Radial sparkle star shower burst upon opening (batched by texture: GLOW_TEX then SPARKLE_TEX)
	for bp: Dictionary in _burst_particles:
		if bool(bp["is_star"]):
			continue
		var frac: float = clampf(float(bp["life"]) / maxf(0.01, float(bp["max_life"])), 0.0, 1.0)
		var pos: Vector2 = bp["pos"] as Vector2
		var p_sz: float = float(bp["size"]) * (0.45 + 0.55 * frac)
		var col: Color = bp["col"] as Color
		_fx_canvas.draw_texture_rect(
			GLOW_TEX,
			Rect2(pos - Vector2(p_sz, p_sz) * 0.5, Vector2(p_sz, p_sz)),
			false,
			Color(col.r, col.g, col.b, frac)
		)
	for bp: Dictionary in _burst_particles:
		if not bool(bp["is_star"]):
			continue
		var frac: float = clampf(float(bp["life"]) / maxf(0.01, float(bp["max_life"])), 0.0, 1.0)
		var pos: Vector2 = bp["pos"] as Vector2
		var p_sz: float = float(bp["size"]) * (0.45 + 0.55 * frac)
		var col: Color = bp["col"] as Color
		_fx_canvas.draw_texture_rect(
			SPARKLE_TEX,
			Rect2(pos - Vector2(p_sz, p_sz) * 0.5, Vector2(p_sz, p_sz)),
			false,
			Color(col.r, col.g, col.b, frac)
		)
