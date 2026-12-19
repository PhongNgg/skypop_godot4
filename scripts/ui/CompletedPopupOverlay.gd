class_name CompletedPopupOverlay
extends Control

## Frameless full-screen celebratory End Popup matching the SkyPop reference:
## - Deep translucent midnight sky backdrop with drifting colorful confetti dots
## - Animated rainbow starburst fireworks with 4-point sparkling tips
## - Chunky orange-gold + sky-blue outlined cartoon typography ("Level 025" / "GREAT JOB!")
## - Radiant 3-star golden arc with sequential pop-in & white tip sparkles
## - Row of 4 glossy 3D squircle icon buttons (Home, Levels Grid, Replay, Next) + sleek Ad pill

const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const COIN_TEX: Texture2D = preload("res://assets/sprites/icon_coin.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_island.png")

const RAY_COLORS: Array[Color] = [
	Color("#F472B6"), # Pink
	Color("#C084FC"), # Purple
	Color("#38BDF8"), # Sky cyan
	Color("#4ADE80"), # Mint green
	Color("#FDE047"), # Sunny yellow
	Color("#FB923C"), # Warm orange
	Color("#F87171"), # Coral red
	Color("#60A5FA"), # Bright blue
]

var _won: bool = true
var _stars: int = 3
var _bg_rect: ColorRect
var _fx_canvas: Control
var _safe_margin: MarginContainer
var _dialog_panel: PanelContainer = null
var _content_vb: VBoxContainer
var _confetti: Array[Dictionary] = []
var _fireworks: Array[Dictionary] = []
var _star_nodes: Array[TextureRect] = []
var _star_sparkles: Array[TextureRect] = []
var _cta_buttons: Array[Button] = []
var _primary_next_btn: Button = null
var _ad_btn: Button = null
var _star_stage: Control = null
var _btn_row: HBoxContainer = null
var _anim_time: float = 0.0
var _is_closing: bool = false
var _action_locked: bool = false
var _ribbon_arc_radius: float = 1320.0

## Internal custom glossy squircle icon button (Home / Grid / Replay / Next)
class SquircleActionButton extends Button:
	var glyph_type: String = "next"
	var _icon_layer: Control

	func setup_squircle(p_glyph: String, bg_col: Color, border_col: Color, glow_col: Color, side_px: float = 152.0) -> void:
		glyph_type = p_glyph
		text = ""
		custom_minimum_size = Vector2(side_px, side_px)
		pivot_offset = Vector2(side_px * 0.5, side_px * 0.5)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

		var rad: int = int(roundf(side_px * 0.24))
		var mk := func(c_bg: Color, c_bd: Color, bot_w: int) -> StyleBoxFlat:
			var sb := StyleBoxFlat.new()
			sb.bg_color = c_bg
			sb.border_color = c_bd
			sb.set_border_width_all(6)
			sb.border_width_top = 6
			sb.border_width_bottom = bot_w
			sb.set_corner_radius_all(rad)
			sb.shadow_color = glow_col
			sb.shadow_size = 12
			sb.shadow_offset = Vector2(0, 6)
			return sb
		var frame_col: Color = UiTheme.SKY_FRAME_BORDER
		add_theme_stylebox_override("normal", mk.call(bg_col, frame_col, 11))
		add_theme_stylebox_override("hover", mk.call(bg_col.lightened(0.12), Color("#BAE6FD"), 11))
		add_theme_stylebox_override("pressed", mk.call(bg_col.darkened(0.14), Color("#38BDF8"), 6))
		add_theme_stylebox_override("disabled", mk.call(Color("#334155"), Color("#64748B"), 6))
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())

		_icon_layer = Control.new()
		_icon_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		_icon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_layer.draw.connect(_draw_glyph)
		add_child(_icon_layer)
		UiTheme.attach_press_bounce(self)

	func _draw_glyph() -> void:
		var sz: Vector2 = _icon_layer.size
		var k: float = maxf(0.6, minf(sz.x, sz.y) / 116.0)
		var c: Vector2 = sz * 0.5 + Vector2(0.0, -2.0 * k)
		# Glossy upper highlight bar matching 3D cartoon squircle
		_icon_layer.draw_rect(Rect2(Vector2(20.0 * k, 9.0 * k), Vector2(maxf(12.0, sz.x - 40.0 * k), 10.0 * k)), Color(1.0, 1.0, 1.0, 0.30), true)

		var col := Color(1.0, 1.0, 1.0, 0.45) if disabled else Color("#FFFFFF")
		match glyph_type:
			"home":
				var roof := PackedVector2Array([
					c + Vector2(-24.0, -1.0) * k,
					c + Vector2(0.0, -23.0) * k,
					c + Vector2(24.0, -1.0) * k,
				])
				_icon_layer.draw_polyline(roof, col, 6.8 * k, true)
				var walls := PackedVector2Array([
					c + Vector2(-17.0, -3.0) * k,
					c + Vector2(-17.0, 20.0) * k,
					c + Vector2(17.0, 20.0) * k,
					c + Vector2(17.0, -3.0) * k,
				])
				_icon_layer.draw_polyline(walls, col, 6.8 * k, true)
				_icon_layer.draw_rect(Rect2(c + Vector2(-6.0, 4.0) * k, Vector2(12.0, 16.0) * k), col, true)
			"grid":
				var sq: float = 16.0 * k
				var gap: float = 8.0 * k
				for gx: int in range(2):
					for gy: int in range(2):
						var ox: float = (-sq - gap * 0.5) if gx == 0 else (gap * 0.5)
						var oy: float = (-sq - gap * 0.5) if gy == 0 else (gap * 0.5)
						_icon_layer.draw_rect(Rect2(c + Vector2(ox, oy), Vector2(sq, sq)), col, true)
			"replay":
				var r: float = 19.5 * k
				var start_a: float = -PI * 0.08
				var end_a: float = PI * 1.52
				_icon_layer.draw_arc(c, r, start_a, end_a, 32, col, 6.8 * k, true)
				var tip: Vector2 = c + Vector2(cos(end_a), sin(end_a)) * r
				var fwd := Vector2(-sin(end_a), cos(end_a))
				var out := Vector2(cos(end_a), sin(end_a))
				var head := PackedVector2Array([
					tip + fwd * (12.5 * k),
					tip - fwd * (4.0 * k) + out * (10.5 * k),
					tip - fwd * (4.0 * k) - out * (10.5 * k),
				])
				_icon_layer.draw_colored_polygon(head, col)
			"next":
				var tri := PackedVector2Array([
					c + Vector2(-18.0, -19.0) * k,
					c + Vector2(11.0, 0.0) * k,
					c + Vector2(-18.0, 19.0) * k,
				])
				_icon_layer.draw_colored_polygon(tri, col)
				_icon_layer.draw_rect(Rect2(c + Vector2(14.0, -19.0) * k, Vector2(7.5, 38.0) * k), col, true)

## Internal dual-layer cartoon text (supports straight or rainbow-curved arch)
class CartoonHeadline extends Control:
	var label_text: String = "GREAT JOB!"
	var font_size: int = 74
	var curved: bool = false
	var arc_radius: float = 1350.0
	var letter_spacing: float = 3.0
	var outline_color: Color = Color("#C33000")
	var shadow_color: Color = Color("#9E2200")
	var fill_color: Color = Color("#FFE600")
	var highlight_color: Color = Color("#FFF96B")
	var _font: Font = null

	func setup_text(
		p_text: String,
		p_size: int,
		p_fill: Color = Color("#FFE600"),
		p_hi: Color = Color("#FFF96B"),
		p_outline: Color = Color("#C33000"),
		p_shadow: Color = Color("#9E2200"),
		p_curved: bool = false,
		p_arc_radius: float = 1350.0
	) -> void:
		label_text = p_text
		font_size = p_size
		fill_color = p_fill
		highlight_color = p_hi
		outline_color = p_outline
		shadow_color = p_shadow
		curved = p_curved
		arc_radius = p_arc_radius
		_font = UiTheme.get_cartoon_font()
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0.0, float(font_size) * (1.55 if curved else 1.38))
		if not resized.is_connected(queue_redraw):
			resized.connect(queue_redraw)
		queue_redraw()

	func _draw() -> void:
		if _font == null:
			_font = UiTheme.get_cartoon_font()
		if _font == null or label_text.is_empty():
			return
		var sz: Vector2 = size
		var draw_size: int = font_size
		var txt_w: float = _font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size).x
		var max_w: float = maxf(120.0, sz.x * 0.92)
		if sz.x > 40.0 and txt_w > max_w:
			draw_size = maxi(32, int(floorf(float(draw_size) * (max_w / maxf(1.0, txt_w)))))
			txt_w = _font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size).x

		var out_sz: int = maxi(10, int(roundf(float(draw_size) * 0.18)))
		var ext_y: float = maxf(4.5, float(draw_size) * 0.08)

		if not curved:
			var ascent: float = _font.get_ascent(draw_size)
			var origin := Vector2((sz.x - txt_w) * 0.5, (sz.y + ascent * 0.72) * 0.5)
			_font.draw_string_outline(get_canvas_item(), origin + Vector2(0.0, ext_y), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, out_sz + 3, shadow_color)
			_font.draw_string(get_canvas_item(), origin + Vector2(0.0, ext_y), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, shadow_color)
			_font.draw_string_outline(get_canvas_item(), origin, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, out_sz, outline_color)
			_font.draw_string(get_canvas_item(), origin, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, fill_color)
			_font.draw_string(get_canvas_item(), origin + Vector2(0.0, -2.5), label_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.50))
			return

		# Curved upward rainbow arch rendering (character-by-character transform)
		var chars := PackedStringArray()
		var widths := PackedFloat32Array()
		var total_w: float = 0.0
		for i: int in range(label_text.length()):
			var ch: String = label_text.substr(i, 1)
			chars.append(ch)
			var ch_w: float = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size).x
			widths.append(ch_w)
			total_w += ch_w
			if i < label_text.length() - 1:
				total_w += letter_spacing

		# Re-fit if letter_spacing pushed width slightly past bounds
		if sz.x > 40.0 and total_w > max_w:
			var shrink: float = max_w / maxf(1.0, total_w)
			draw_size = maxi(32, int(floorf(float(draw_size) * shrink)))
			out_sz = maxi(10, int(roundf(float(draw_size) * 0.18)))
			ext_y = maxf(4.5, float(draw_size) * 0.08)
			total_w = 0.0
			for i: int in range(chars.size()):
				var ch_w: float = _font.get_string_size(chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size).x
				widths[i] = ch_w
				total_w += ch_w
				if i < chars.size() - 1:
					total_w += letter_spacing

		var ascent: float = _font.get_ascent(draw_size)
		var baseline_y: float = ascent * 0.36
		var safe_radius: float = maxf(total_w * 1.45, arc_radius)
		var max_theta: float = (total_w * 0.5) / safe_radius
		var arch_drop: float = safe_radius * (1.0 - cos(max_theta))
		var top_center_y: float = sz.y * 0.5 - arch_drop * 0.38
		var arc_center := Vector2(sz.x * 0.5, top_center_y + safe_radius)
		var cur_x: float = -total_w * 0.5

		for i: int in range(chars.size()):
			var ch: String = chars[i]
			var ch_w: float = widths[i]
			var char_mid_x: float = cur_x + ch_w * 0.5
			cur_x += ch_w + letter_spacing

			var theta: float = 0.0 if chars.size() <= 1 else (char_mid_x / safe_radius)
			var pos := Vector2(
				arc_center.x + safe_radius * sin(theta),
				arc_center.y - safe_radius * cos(theta)
			)
			var local_origin := Vector2(-ch_w * 0.5, baseline_y)
			draw_set_transform(pos, theta, Vector2.ONE)

			_font.draw_string_outline(get_canvas_item(), local_origin + Vector2(0.0, ext_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, out_sz + 3, shadow_color)
			_font.draw_string(get_canvas_item(), local_origin + Vector2(0.0, ext_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, shadow_color)
			_font.draw_string_outline(get_canvas_item(), local_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, out_sz, outline_color)
			_font.draw_string(get_canvas_item(), local_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, fill_color)
			_font.draw_string(get_canvas_item(), local_origin + Vector2(0.0, -2.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.50))

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func build(cfg: Dictionary) -> void:
	_won = bool(cfg.get("won", true))
	_stars = int(cfg.get("stars", 3))
	var level_title: String = str(cfg.get("level_title", "Level 001"))
	var headline_txt: String = str(cfg.get("headline", "GREAT JOB!"))
	var score_val: int = int(cfg.get("score", 0))
	var reward_coins: int = int(cfg.get("reward_coins", 0))
	var sub_info: String = str(cfg.get("sub_info", ""))
	var chest_icon: Texture2D = cfg.get("chest_icon", null) as Texture2D
	var chest_text: String = str(cfg.get("chest_text", ""))
	var ad_text: String = str(cfg.get("ad_text", ""))
	var ad_claimed_text: String = str(cfg.get("ad_claimed_text", ""))
	var coin_continue_text: String = str(cfg.get("coin_continue_text", ""))
	var coin_continue_enabled: bool = bool(cfg.get("coin_continue_enabled", false))
	var on_home: Callable = cfg.get("on_home", Callable()) as Callable
	var on_map: Callable = cfg.get("on_map", Callable()) as Callable
	var on_replay: Callable = cfg.get("on_replay", Callable()) as Callable
	var on_next: Callable = cfg.get("on_next", Callable()) as Callable
	var on_ad: Callable = cfg.get("on_ad", Callable()) as Callable
	var on_coin_continue: Callable = cfg.get("on_coin_continue", Callable()) as Callable

	var vp_init: Vector2 = Vector2(1080.0, 1920.0)
	if Engine.get_main_loop() is SceneTree:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree.root != null:
			vp_init = tree.root.get_visible_rect().size
	var layout := ViewportAdapter.compute(
		vp_init,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var s: float = layout.ui_scale
	var avail_w_init: float = maxf(360.0, layout.viewport_size.x - 48.0)

	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cta_buttons.clear()
	_primary_next_btn = null
	_ad_btn = null

	# 1. Deep midnight-indigo translucent backdrop (blocks touch bleed-through)
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.color = Color(0.06, 0.08, 0.16, 0.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_bg_rect)

	# 2. Full-screen procedural fireworks + drifting colorful confetti layer
	_fx_canvas = Control.new()
	_fx_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_canvas.draw.connect(_draw_celebration_fx)
	add_child(_fx_canvas)
	_init_particles()

	# 3. Safe-area MarginContainer -> CenterContainer -> Content VBox
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(center)

	# 3.5. Sky-Framed Striped Dialog Card with Arched 3D Ribbon Header (matching COMPLETE reference)
	_dialog_panel = PanelContainer.new()
	_dialog_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb_dlg := StyleBoxFlat.new()
	sb_dlg.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	var d_pad: int = int(ceilf(maxf(46.0, 52.0 * s)))
	sb_dlg.content_margin_left = d_pad
	sb_dlg.content_margin_right = d_pad
	sb_dlg.content_margin_top = int(roundf(14.0 * s))
	sb_dlg.content_margin_bottom = int(ceilf(maxf(48.0, 54.0 * s)))
	_dialog_panel.add_theme_stylebox_override("panel", sb_dlg)
	_dialog_panel.draw.connect(_draw_dialog_stripes)
	center.add_child(_dialog_panel)

	_content_vb = VBoxContainer.new()
	_content_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_content_vb.add_theme_constant_override("separation", int(roundf(22.0 * s)))
	_content_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_panel.add_child(_content_vb)

	# 4. Arched Hero Ribbon Title fully enclosed inside the wide 3D golden banner
	var banner_wrap := Control.new()
	banner_wrap.custom_minimum_size = Vector2(0.0, 114.0 * s)
	banner_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_wrap.clip_contents = false
	banner_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vb.add_child(banner_wrap)

	_ribbon_arc_radius = 1320.0 * s
	var banner_lbl := CartoonHeadline.new()
	banner_lbl.setup_text(
		headline_txt,
		int(roundf(94.0 * s)),
		Color("#FFFBEB") if _won else Color("#FFF1F2"),
		Color("#FFFFFF"),
		Color("#9A3412") if _won else Color("#881337"),
		Color("#6B1D00") if _won else Color("#4C0519"),
		true,
		_ribbon_arc_radius
	)
	banner_lbl.anchor_left = 0.0
	banner_lbl.anchor_right = 1.0
	banner_lbl.anchor_top = 0.5
	banner_lbl.anchor_bottom = 0.5
	banner_lbl.offset_left = -36.0 * s
	banner_lbl.offset_right = 36.0 * s
	banner_lbl.offset_top = -90.0 * s
	banner_lbl.offset_bottom = 62.0 * s
	banner_lbl.scale = Vector2(1.0, 1.12)
	banner_lbl.z_index = 2
	banner_lbl.resized.connect(func() -> void:
		banner_lbl.pivot_offset = banner_lbl.size * 0.5
	)
	banner_wrap.add_child(banner_lbl)

	# 4.5. Level subtitle badge ("Level 025" / "Boss #1")
	var lv_lbl := Label.new()
	lv_lbl.text = level_title
	lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv_lbl.add_theme_font_size_override("font_size", int(roundf(38.0 * s)))
	UiTheme.style_game_text(lv_lbl, Color("#BAE6FD"), Color("#0C4A6E"), 7, Color("#082F49"), Vector2i(0, 3))
	_content_vb.add_child(lv_lbl)

	# 5. Hero 3 Golden Stars Arc (740x260 * s; side 172 * s, center 216 * s, glow 680x320 * s)
	_star_stage = Control.new()
	_star_stage.custom_minimum_size = Vector2(minf(740.0 * s, avail_w_init), 260.0 * s)
	_star_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_star_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vb.add_child(_star_stage)

	var star_aura := TextureRect.new()
	star_aura.texture = GLOW_TEX
	star_aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star_aura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star_aura.set_anchors_preset(Control.PRESET_CENTER)
	star_aura.offset_left = -340.0 * s
	star_aura.offset_right = 340.0 * s
	star_aura.offset_top = -160.0 * s
	star_aura.offset_bottom = 160.0 * s
	star_aura.modulate = Color(1.0, 0.85, 0.30, 0.68) if _won else Color(0.38, 0.62, 0.96, 0.32)
	star_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_stage.add_child(star_aura)

	var stars_row := HBoxContainer.new()
	stars_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	stars_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stars_row.add_theme_constant_override("separation", int(roundf(22.0 * s)))
	stars_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_stage.add_child(stars_row)

	_star_nodes.clear()
	_star_sparkles.clear()
	for s_i: int in range(3):
		var sz: float = (216.0 if s_i == 1 else 172.0) * s
		var st_wrap := Control.new()
		st_wrap.custom_minimum_size = Vector2(sz, 248.0 * s)
		st_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stars_row.add_child(st_wrap)

		var st := TextureRect.new()
		st.texture = STAR_TEX
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.size = Vector2(sz, sz)
		st.position = Vector2(0.0, 0.0 if s_i == 1 else (50.0 * s))
		st.pivot_offset = Vector2(sz, sz) * 0.5
		st.rotation = -0.14 if s_i == 0 else (0.14 if s_i == 2 else 0.0)
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st_wrap.add_child(st)

		var earned: bool = _won and (s_i < _stars)
		if earned:
			st.scale = Vector2(0.01, 0.01)
			var tw_st: Tween = st.create_tween()
			tw_st.tween_property(st, "scale", Vector2.ONE, 0.38).set_delay(0.16 + float(s_i) * 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_star_nodes.append(st)

			# Crisp white 4-point star sparkle perched on the top-right tip
			var tip_sp := TextureRect.new()
			tip_sp.texture = SPARKLE_TEX
			tip_sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tip_sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var sp_sz: float = (58.0 if s_i == 1 else 46.0) * s
			tip_sp.size = Vector2(sp_sz, sp_sz)
			tip_sp.pivot_offset = Vector2(sp_sz, sp_sz) * 0.5
			tip_sp.position = st.position + Vector2(sz * 0.66, sz * 0.06)
			tip_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			st_wrap.add_child(tip_sp)
			_star_sparkles.append(tip_sp)
		else:
			st.modulate = Color(0.22, 0.56, 0.86, 0.72)

	# 7. Dual Sky-Framed Score & Coin Stat Pills (matching COMPLETE dialog reference)
	var coin_val_lbl: Label = null
	if _won:
		var stat_row := HBoxContainer.new()
		stat_row.alignment = BoxContainer.ALIGNMENT_CENTER
		stat_row.add_theme_constant_override("separation", int(roundf(20.0 * s)))
		stat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_vb.add_child(stat_row)

		var score_pill := PanelContainer.new()
		score_pill.custom_minimum_size = Vector2(210.0 * s, 80.0 * s)
		score_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_hud_counter_pill(score_pill)
		stat_row.add_child(score_pill)

		var sc_lbl := Label.new()
		sc_lbl.text = "%d" % score_val
		sc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sc_lbl.add_theme_font_size_override("font_size", int(roundf(40.0 * s)))
		sc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_game_text(sc_lbl, Color("#FFFBEB"), Color("#0C4A6E"), 7, Color("#082F49"), Vector2i(0, 3))
		score_pill.add_child(sc_lbl)

		if reward_coins > 0:
			var coin_pill_box := PanelContainer.new()
			coin_pill_box.custom_minimum_size = Vector2(210.0 * s, 80.0 * s)
			coin_pill_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UiTheme.style_hud_counter_pill(coin_pill_box)
			stat_row.add_child(coin_pill_box)

			var coin_grp := HBoxContainer.new()
			coin_grp.alignment = BoxContainer.ALIGNMENT_CENTER
			coin_grp.add_theme_constant_override("separation", int(roundf(10.0 * s)))
			coin_grp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			coin_pill_box.add_child(coin_grp)

			var coin_ic := TextureRect.new()
			coin_ic.texture = COIN_TEX
			coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			coin_ic.custom_minimum_size = Vector2(48.0 * s, 48.0 * s)
			coin_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			coin_grp.add_child(coin_ic)

			coin_val_lbl = Label.new()
			coin_val_lbl.text = "+%d" % reward_coins
			coin_val_lbl.add_theme_font_size_override("font_size", int(roundf(40.0 * s)))
			coin_val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UiTheme.style_game_text(coin_val_lbl, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 7, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))
			coin_grp.add_child(coin_val_lbl)

		if chest_icon != null and not chest_text.is_empty():
			var ch_row := HBoxContainer.new()
			ch_row.alignment = BoxContainer.ALIGNMENT_CENTER
			ch_row.add_theme_constant_override("separation", int(roundf(12.0 * s)))
			ch_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_content_vb.add_child(ch_row)

			var ch_ic := TextureRect.new()
			ch_ic.texture = CHEST_TEX
			ch_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ch_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ch_ic.custom_minimum_size = Vector2(48.0 * s, 48.0 * s)
			ch_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ch_row.add_child(ch_ic)

			var rw_ic := TextureRect.new()
			rw_ic.texture = chest_icon
			rw_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rw_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rw_ic.custom_minimum_size = Vector2(44.0 * s, 44.0 * s)
			rw_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ch_row.add_child(rw_ic)

			var ch_lbl := Label.new()
			ch_lbl.text = "%s +1" % chest_text
			ch_lbl.add_theme_font_size_override("font_size", int(roundf(30.0 * s)))
			ch_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UiTheme.style_game_text(ch_lbl, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 6, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 2))
			ch_row.add_child(ch_lbl)

	if not sub_info.is_empty():
		var sub_lbl := Label.new()
		sub_lbl.text = sub_info
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_size_override("font_size", int(roundf(32.0 * s)))
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_game_text(sub_lbl, Color("#FFFBEB"), UiTheme.GAME_TEXT_OUTLINE, 7, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))
		_content_vb.add_child(sub_lbl)

	# 8. Signature Row of Glossy Squircle Icon Buttons (152x152 * s, Next prominent at 168x168 * s)
	_btn_row = HBoxContainer.new()
	_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_btn_row.add_theme_constant_override("separation", int(roundf(26.0 * s)))
	_btn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_vb.add_child(_btn_row)

	var sq_side: float = 152.0 * s
	var sq_next_side: float = 168.0 * s

	var btn_home := SquircleActionButton.new()
	btn_home.setup_squircle("home", Color("#7C3AED"), Color("#DDD6FE"), Color(0.55, 0.30, 0.96, 0.45), sq_side)
	btn_home.pressed.connect(func() -> void:
		if _action_locked:
			return
		_action_locked = true
		EventBus.sfx_requested.emit("ui_click", 1.0)
		if on_home.is_valid():
			on_home.call()
	)
	_btn_row.add_child(btn_home)

	if on_map.is_valid():
		var btn_grid := SquircleActionButton.new()
		btn_grid.setup_squircle("grid", Color("#0EA5E9"), Color("#BAE6FD"), Color(0.14, 0.68, 0.98, 0.45), sq_side)
		btn_grid.pressed.connect(func() -> void:
			if _action_locked:
				return
			_action_locked = true
			EventBus.sfx_requested.emit("ui_click", 1.0)
			on_map.call()
		)
		_btn_row.add_child(btn_grid)

	var btn_replay := SquircleActionButton.new()
	btn_replay.setup_squircle("replay", Color("#EC4899"), Color("#FBCFE8"), Color(0.94, 0.28, 0.62, 0.45), sq_side)
	btn_replay.pressed.connect(func() -> void:
		if _action_locked:
			return
		_action_locked = true
		EventBus.sfx_requested.emit("ui_click", 1.0)
		if on_replay.is_valid():
			on_replay.call()
	)
	_btn_row.add_child(btn_replay)

	if _won:
		var btn_next := SquircleActionButton.new()
		btn_next.setup_squircle("next", Color("#F59E0B"), Color("#FEF08A"), Color(0.98, 0.68, 0.14, 0.55), sq_next_side)
		btn_next.pressed.connect(func() -> void:
			if _action_locked:
				return
			_action_locked = true
			EventBus.sfx_requested.emit("ui_click", 1.0)
			if on_next.is_valid():
				on_next.call()
		)
		_btn_row.add_child(btn_next)
		_primary_next_btn = btn_next

	# 9. Coin Continue Sink (Defeat) + Rewarded Ad Pill (minf(760 * s, avail_w * 0.90) x 112 * s, font 36 * s, icon 50 * s)
	var cta_w: float = minf(760.0 * s, avail_w_init * 0.90)
	var cta_h: float = 112.0 * s
	var cta_rad: int = int(roundf(52.0 * s))

	if not _won and not coin_continue_text.is_empty() and on_coin_continue.is_valid():
		var coin_cont_wrap := CenterContainer.new()
		coin_cont_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_vb.add_child(coin_cont_wrap)

		var btn_coin_cont := Button.new()
		btn_coin_cont.custom_minimum_size = Vector2(cta_w, cta_h)
		var coin_icon_w: int = int(roundf(50.0 * s))
		btn_coin_cont.add_theme_constant_override("icon_max_width", coin_icon_w)
		btn_coin_cont.text = coin_continue_text
		btn_coin_cont.icon = COIN_TEX
		btn_coin_cont.expand_icon = true
		btn_coin_cont.disabled = not coin_continue_enabled
		UiTheme.style_glossy_cta(btn_coin_cont, Color("#D97706"), Color("#FDE047"), Color(0.96, 0.68, 0.16, 0.44), cta_rad)
		_fit_cta_button_font(btn_coin_cont, cta_w, int(roundf(36.0 * s)), float(coin_icon_w))
		UiTheme.attach_press_bounce(btn_coin_cont)
		btn_coin_cont.pressed.connect(func() -> void:
			if _action_locked or btn_coin_cont.disabled:
				return
			EventBus.sfx_requested.emit("ui_click", 1.0)
			var ok: Variant = on_coin_continue.call()
			if typeof(ok) == TYPE_BOOL and ok:
				_action_locked = true
			elif typeof(ok) == TYPE_BOOL and not ok:
				btn_coin_cont.disabled = true
			else:
				_action_locked = true
		)
		coin_cont_wrap.add_child(btn_coin_cont)
		_cta_buttons.append(btn_coin_cont)

	if not ad_text.is_empty() and on_ad.is_valid():
		var ad_wrap := CenterContainer.new()
		ad_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content_vb.add_child(ad_wrap)

		var btn_ad := Button.new()
		btn_ad.custom_minimum_size = Vector2(cta_w, cta_h)
		var ad_icon_w: int = int(roundf(50.0 * s))
		btn_ad.add_theme_constant_override("icon_max_width", ad_icon_w)
		btn_ad.text = ad_text
		if _won:
			btn_ad.icon = COIN_TEX
			btn_ad.expand_icon = true
			UiTheme.style_glossy_cta(btn_ad, Color("#D97706"), Color("#FDE047"), Color(0.96, 0.68, 0.16, 0.42), cta_rad)
		else:
			UiTheme.style_glossy_cta(btn_ad, Color("#DB2777"), Color("#FBCFE8"), Color(0.94, 0.28, 0.62, 0.48), cta_rad)
		_fit_cta_button_font(btn_ad, cta_w, int(roundf(36.0 * s)), float(ad_icon_w) if btn_ad.icon != null else 0.0)
		UiTheme.attach_press_bounce(btn_ad)
		_ad_btn = btn_ad
		btn_ad.pressed.connect(func() -> void:
			if _action_locked or btn_ad.disabled:
				return
			set_ad_pending(true)
			EventBus.sfx_requested.emit("ui_click", 1.0)
			on_ad.call(btn_ad, coin_val_lbl, ad_claimed_text)
		)
		ad_wrap.add_child(btn_ad)
		_cta_buttons.append(btn_ad)

func _init_particles() -> void:
	_confetti.clear()
	_fireworks.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_msec() % 100000

	for i: int in range(56):
		_confetti.append({
			"rx": rng.randf_range(0.03, 0.97),
			"ry": rng.randf_range(0.03, 0.97),
			"r": rng.randf_range(3.0, 7.5),
			"vy": rng.randf_range(10.0, 32.0),
			"phase": rng.randf_range(0.0, TAU),
			"col": RAY_COLORS[i % RAY_COLORS.size()],
		})

	if _won:
		# 3 signature stylized starburst fireworks (top-left, top-right, behind headline)
		_fireworks = [
			{"rx": 0.21, "ry": 0.34, "rad": 118.0, "rays": 9, "rot": 0.18, "delay": 0.05},
			{"rx": 0.78, "ry": 0.35, "rad": 134.0, "rays": 10, "rot": -0.25, "delay": 0.22},
			{"rx": 0.50, "ry": 0.55, "rad": 122.0, "rays": 9, "rot": 0.42, "delay": 0.38},
		]

func _ready() -> void:
	get_viewport().size_changed.connect(_apply_safe_layout)
	_apply_safe_layout()
	_play_enter_animation()

func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_layout):
		vp.size_changed.disconnect(_apply_safe_layout)

func _apply_safe_layout() -> void:
	if _safe_margin == null or _content_vb == null:
		return
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var s: float = layout.ui_scale
	var m_top: int = int(ceilf(layout.safe_top + 24.0))
	var m_bot: int = int(ceilf(layout.safe_bottom + 28.0))
	var m_left: int = int(ceilf(maxf(24.0, layout.safe_left + 16.0)))
	var m_right: int = int(ceilf(maxf(24.0, layout.safe_right + 16.0)))
	_safe_margin.add_theme_constant_override("margin_top", m_top)
	_safe_margin.add_theme_constant_override("margin_bottom", m_bot)
	_safe_margin.add_theme_constant_override("margin_left", m_left)
	_safe_margin.add_theme_constant_override("margin_right", m_right)

	var avail_w: float = maxf(360.0, layout.viewport_size.x - float(m_left + m_right))
	var avail_h: float = maxf(640.0, layout.viewport_size.y - float(m_top + m_bot))
	var card_w: float = minf(920.0 * s, avail_w * 0.94)
	var side_pad: float = maxf(46.0, 52.0 * s)
	var inner_w: float = maxf(260.0, card_w - side_pad * 2.0)
	if _dialog_panel != null:
		_dialog_panel.custom_minimum_size = Vector2(card_w, 0.0)
		var dlg_sb: StyleBoxFlat = _dialog_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if dlg_sb != null:
			dlg_sb.content_margin_left = int(ceilf(side_pad))
			dlg_sb.content_margin_right = int(ceilf(side_pad))
			dlg_sb.content_margin_bottom = int(ceilf(maxf(48.0, 54.0 * s)))
	_content_vb.custom_minimum_size = Vector2(inner_w, 0.0)

	# Adapt vertical spacing dynamically across screen heights
	var sep_t: float = clampf((avail_h - 1720.0) / 560.0, 0.0, 1.0)
	var vb_sep: float = lerpf(20.0, 28.0, sep_t) * s
	_content_vb.add_theme_constant_override("separation", int(roundf(vb_sep)))

	if _star_stage != null:
		_star_stage.custom_minimum_size = Vector2(minf(640.0 * s, inner_w), 244.0 * s)

	var cta_w: float = minf(660.0 * s, inner_w - 16.0)
	var cta_h: float = 100.0 * s
	var cta_base_font: int = int(roundf(36.0 * s))
	var cta_icon_w: int = int(roundf(46.0 * s))
	for btn_cta: Button in _cta_buttons:
		if is_instance_valid(btn_cta):
			btn_cta.custom_minimum_size = Vector2(cta_w, cta_h)
			btn_cta.add_theme_constant_override("icon_max_width", cta_icon_w)
			_fit_cta_button_font(btn_cta, cta_w, cta_base_font, float(cta_icon_w) if btn_cta.icon != null else 0.0)

func _fit_cta_button_font(btn: Button, btn_w: float, base_font_size: int, icon_w: float) -> void:
	var fnt: Font = btn.get_theme_font("font")
	if fnt == null:
		fnt = UiTheme.get_cartoon_font()
	var fit_size: int = maxi(18, base_font_size)
	if fnt != null and not btn.text.is_empty():
		var horiz_pad: float = 64.0 + (icon_w + 18.0 if icon_w > 0.0 else 0.0)
		var max_text_w: float = maxf(140.0, btn_w - horiz_pad)
		var measured_w: float = fnt.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fit_size).x
		if measured_w > max_text_w:
			fit_size = maxi(18, int(floorf(float(fit_size) * (max_text_w / maxf(1.0, measured_w)))))
			while fit_size > 18 and fnt.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fit_size).x > max_text_w:
				fit_size -= 1
	btn.add_theme_font_size_override("font_size", fit_size)

func _draw_dialog_stripes() -> void:
	if _dialog_panel == null:
		return
	var sz: Vector2 = _dialog_panel.size
	if sz.x < 40.0 or sz.y < 40.0:
		return
	_dialog_panel.draw_set_transform(Vector2(0.0, 36.0), 0.0, Vector2.ONE)
	UiTheme.draw_sky_dialog_frame(_dialog_panel, Vector2(sz.x, maxf(80.0, sz.y - 36.0)), not _won)
	_dialog_panel.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var rib_w: float = sz.x + 24.0
	var hw: float = rib_w * 0.5
	var r_arc: float = maxf(_ribbon_arc_radius, hw + 60.0)
	var sagitta: float = r_arc - sqrt(maxf(1.0, r_arc * r_arc - hw * hw))
	UiTheme.draw_dialog_ribbon_header(_dialog_panel, sz.x * 0.5, -10.0 + sagitta * 0.85, rib_w, 134.0, not _won, r_arc)

func _play_enter_animation() -> void:
	var tw_bg: Tween = _bg_rect.create_tween()
	tw_bg.tween_property(_bg_rect, "color:a", 0.78, 0.22).set_trans(Tween.TRANS_SINE)

	var target: Control = _dialog_panel if _dialog_panel != null else _content_vb
	target.modulate.a = 0.0
	target.scale = Vector2(0.84, 0.84)
	call_deferred("_sync_pivot")
	var tw: Tween = target.create_tween()
	tw.set_parallel(true)
	tw.tween_property(target, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_SINE)

func _sync_pivot() -> void:
	var target: Control = _dialog_panel if _dialog_panel != null else _content_vb
	if target != null:
		target.pivot_offset = target.size * 0.5

func set_ad_pending(pending: bool, keep_disabled: bool = false) -> void:
	_action_locked = pending
	if _ad_btn != null and is_instance_valid(_ad_btn):
		_ad_btn.disabled = pending or keep_disabled

func close_overlay() -> void:
	if _is_closing:
		return
	_is_closing = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _bg_rect != null:
		_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _dialog_panel != null:
		_dialog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_pivot()
	var target: Control = _dialog_panel if _dialog_panel != null else _content_vb
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_bg_rect, "color:a", 0.0, 0.16)
	tw.tween_property(target, "scale", Vector2(0.88, 0.88), 0.16)
	tw.tween_property(_content_vb, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(queue_free)

func _process(delta: float) -> void:
	_anim_time += delta
	for i: int in range(_star_sparkles.size()):
		var sp: TextureRect = _star_sparkles[i]
		var tw: float = 0.55 + 0.45 * sin(_anim_time * 4.2 + float(i) * 1.4)
		sp.scale = Vector2(tw, tw)
		sp.rotation = _anim_time * 0.9 + float(i)
	if _primary_next_btn != null and is_instance_valid(_primary_next_btn) and not _primary_next_btn.is_pressed():
		var bounce_tw: Tween = _primary_next_btn.get_meta("_press_bounce_tw", null) as Tween
		if bounce_tw == null or not bounce_tw.is_valid():
			var pulse_n: float = 1.0 + 0.035 * sin(_anim_time * 3.8)
			_primary_next_btn.pivot_offset = _primary_next_btn.size * 0.5
			_primary_next_btn.scale = Vector2(pulse_n, pulse_n)
	if _fx_canvas != null:
		_fx_canvas.queue_redraw()

func _draw_celebration_fx() -> void:
	var sz: Vector2 = _fx_canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# 1. Drifting colorful confetti dots across the midnight backdrop
	for c: Dictionary in _confetti:
		var x: float = float(c["rx"]) * sz.x + sin(_anim_time * 1.1 + float(c["phase"])) * 10.0
		var y: float = fposmod(float(c["ry"]) * sz.y + _anim_time * float(c["vy"]), sz.y)
		var r: float = float(c["r"])
		var col: Color = c["col"] as Color
		var a: float = 0.55 + 0.40 * (sin(_anim_time * 2.4 + float(c["phase"])) * 0.5 + 0.5)
		_fx_canvas.draw_circle(Vector2(x, y), r, Color(col.r, col.g, col.b, a))

	# 2. Animated rainbow starburst fireworks: Pass 1 all tapered rays (untextured), Pass 2 all 4-point star tips (SPARKLE_TEX)
	var tip_positions := PackedVector2Array()
	var tip_sizes := PackedFloat32Array()
	var tip_alphas := PackedFloat32Array()
	for fw_idx: int in range(_fireworks.size()):
		var fw: Dictionary = _fireworks[fw_idx]
		var local_t: float = maxf(0.0, _anim_time - float(fw["delay"]))
		var burst_p: float = clampf(local_t / 0.42, 0.0, 1.0)
		var ease_p: float = 1.0 - pow(1.0 - burst_p, 3.0)
		if ease_p <= 0.02:
			continue
		var breath: float = 0.95 + 0.07 * sin(_anim_time * 2.6 + float(fw_idx) * 1.7)
		var center := Vector2(float(fw["rx"]) * sz.x, float(fw["ry"]) * sz.y)
		var base_rad: float = float(fw["rad"]) * ease_p * breath
		var ray_count: int = int(fw["rays"])
		var base_rot: float = float(fw["rot"])

		for r_i: int in range(ray_count):
			var ang: float = base_rot + float(r_i) * (TAU / float(ray_count))
			var dir := Vector2(cos(ang), sin(ang))
			var perp := Vector2(-dir.y, dir.x)
			var len_m: float = 1.0 if (r_i % 2 == 0) else 0.78
			var r_inner: float = 18.0 * ease_p
			var r_outer: float = base_rad * len_m
			var half_w: float = 6.5 if (r_i % 2 == 0) else 5.0
			var p_in: Vector2 = center + dir * r_inner
			var p_out: Vector2 = center + dir * r_outer
			var tri := PackedVector2Array([
				p_in,
				p_out + perp * half_w,
				p_out - perp * half_w,
			])
			var r_col: Color = RAY_COLORS[(r_i + fw_idx * 2) % RAY_COLORS.size()]
			_fx_canvas.draw_colored_polygon(tri, Color(r_col.r, r_col.g, r_col.b, 0.88 * ease_p))

			tip_positions.append(p_out)
			tip_sizes.append((18.0 if (r_i % 2 == 0) else 13.0) * ease_p)
			tip_alphas.append(0.92 * ease_p)

	for t_i: int in range(tip_positions.size()):
		var tip_s: float = tip_sizes[t_i]
		_fx_canvas.draw_texture_rect(
			SPARKLE_TEX,
			Rect2(tip_positions[t_i] - Vector2(tip_s, tip_s) * 0.5, Vector2(tip_s, tip_s)),
			false,
			Color(1.0, 1.0, 0.96, tip_alphas[t_i])
		)
