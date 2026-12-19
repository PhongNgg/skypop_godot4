extends Control

const IC_BGM_ON: Texture2D = preload("res://assets/ui/ic_bgm_on.svg")
const IC_BGM_OFF: Texture2D = preload("res://assets/ui/ic_bgm_off.svg")
const IC_SND_ON: Texture2D = preload("res://assets/ui/ic_sound_on.svg")
const IC_SND_OFF: Texture2D = preload("res://assets/ui/ic_sound_off.svg")
const CLOUD_TEX: Texture2D = preload("res://assets/ui/cloud_puff.svg")

const COIN_TEX: Texture2D = preload("res://assets/sprites/icon_coin.png")
const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_island.png")
const SHOP_CHEST_TEX: Texture2D = preload("res://assets/sprites/icon_shop_chest.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const BUBBLE_BLUE: Texture2D = preload("res://assets/sprites/bubble_blue.png")
const BUBBLE_PINK: Texture2D = preload("res://assets/sprites/bubble_pink.png")
const BUBBLE_YELLOW: Texture2D = preload("res://assets/sprites/bubble_yellow.png")
const BUBBLE_BOMB_TEX: Texture2D = preload("res://assets/sprites/bubble_bomb.png")
const BUBBLE_RAINBOW_TEX: Texture2D = preload("res://assets/sprites/bubble_rainbow.png")
const BUBBLE_FIRE_TEX: Texture2D = preload("res://assets/sprites/bubble_fire.png")
const BUBBLE_LIGHTNING_TEX: Texture2D = preload("res://assets/sprites/bubble_lightning.png")
const IC_AIM: Texture2D = preload("res://assets/ui/ic_aim.svg")
const IC_NO_ADS: Texture2D = preload("res://assets/ui/ic_no_ads.svg")
const SHOP_ICON_POP_SHADER: Shader = preload("res://shaders/shop_icon_pop.gdshader")

const ISLAND_CLASSIC: Texture2D = preload("res://assets/sprites/island_classic.png")
const ISLAND_TIMED: Texture2D = preload("res://assets/sprites/island_timed.png")
const ISLAND_BOSS: Texture2D = preload("res://assets/sprites/island_boss.png")
const ISLAND_SKYFALL: Texture2D = preload("res://assets/sprites/island_blitz.png")

@onready var sky_canvas: Control = $SkyCanvas
@onready var islands_layer: Control = $IslandsLayer
@onready var hero_logo: Control = $HeroLogo
@onready var top_hud: HBoxContainer = $TopHud
@onready var coin_pill: PanelContainer = $TopHud/CoinPill
@onready var coin_icon: TextureRect = $TopHud/CoinPill/CoinRow/CoinIcon
@onready var coins_label: Label = $TopHud/CoinPill/CoinRow/CoinsLabel
@onready var btn_quest: Button = $TopHud/BtnQuest
@onready var btn_shop: Button = $TopHud/BtnShop
@onready var btn_bgm: Button = $TopHud/BtnBgm
@onready var btn_sound: Button = $TopHud/BtnSound
@onready var popup_host: CanvasLayer = $PopupHost

var _time: float = 0.0
var _quest_dot: Control = null
var _logo_holder: Control = null
var _island_items: Array[Dictionary] = []
var _path_curve: Curve2D = Curve2D.new()
var _clouds: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []

## Concave (smile-arc) 3D cartoon label wrapping snugly along the front rim of each floating island
class CurvedIslandLabel extends Control:
	var mode_text: String = ""
	var stat_text: String = ""
	var font_size: int = 34
	var arc_radius: float = 240.0
	var _font: Font = null

	func setup_arc(p_mode: String, p_stat: String, p_font_size: int, p_arc_radius: float) -> void:
		mode_text = p_mode
		stat_text = p_stat
		font_size = p_font_size
		arc_radius = p_arc_radius
		_font = UiTheme.get_cartoon_font()
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		queue_redraw()

	func set_values(p_mode: String, p_stat: String) -> void:
		if not p_mode.is_empty():
			mode_text = p_mode
		stat_text = p_stat
		queue_redraw()

	func _draw() -> void:
		if _font == null:
			_font = UiTheme.get_cartoon_font()
		if _font == null:
			return
		var full_txt: String = mode_text if stat_text.is_empty() else ("%s %s" % [mode_text, stat_text])
		if full_txt.is_empty():
			return
		var mode_len: int = mode_text.length()

		var draw_sz: int = font_size
		var max_w: float = maxf(140.0, size.x * 0.94)
		var total_w: float = _font.get_string_size(full_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_sz).x
		if total_w > max_w:
			draw_sz = maxi(28, int(floorf(float(draw_sz) * (max_w / maxf(1.0, total_w)))))

		var char_ws: Array[float] = []
		var total_adv: float = 0.0
		var tracking: float = 1.5
		for i: int in range(full_txt.length()):
			var cw: float = _font.get_string_size(full_txt[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_sz).x
			char_ws.append(cw)
			total_adv += cw + tracking
		total_adv = maxf(1.0, total_adv - tracking)

		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.62
		var r: float = maxf(arc_radius, total_adv * 0.62)
		var out_sz: int = maxi(8, int(roundf(float(draw_sz) * 0.24)))
		var ascent: float = _font.get_ascent(draw_sz)
		var cursor: float = -total_adv * 0.5

		for i: int in range(full_txt.length()):
			var ch: String = full_txt[i]
			var cw: float = char_ws[i]
			var mid_x: float = cursor + cw * 0.5
			cursor += cw + tracking
			if ch == " ":
				continue
			# Concave smile-arc wrapping around the bottom rim of the floating island
			var ang: float = -mid_x / r
			var px: float = cx + r * sin(mid_x / r)
			var py: float = cy - r * (1.0 - cos(ang))
			var fill_col: Color = UiTheme.GAME_TEXT_FILL if i < mode_len else Color("#FFFBEB")

			draw_set_transform(Vector2(px, py), ang, Vector2.ONE)
			var org := Vector2(-cw * 0.5, ascent * 0.35)
			_font.draw_string_outline(get_canvas_item(), org + Vector2(0.0, 4.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_sz, out_sz + 3, UiTheme.GAME_TEXT_EXTRUDE)
			_font.draw_string_outline(get_canvas_item(), org, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_sz, out_sz, UiTheme.GAME_TEXT_OUTLINE)
			_font.draw_string(get_canvas_item(), org, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_sz, fill_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

var _last_back_press_ms: int = 0
var _is_launching: bool = false
var _island_intro_played: bool = false
var _cached_audio_key: String = ""
var _island_labels_initialized: bool = false
var _logo_base_pos: Vector2 = Vector2.ZERO

func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if popup_host != null:
		for child: Node in popup_host.get_children():
			if child is SkyPopupCard:
				# SkyPopupCard handles its own NOTIFICATION_WM_GO_BACK_REQUEST to close itself
				return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_back_press_ms <= 2000:
		get_tree().quit()
	else:
		_last_back_press_ms = now_ms

func _ready() -> void:
	AdManager.show_banner()
	EventBus.banner_height_changed.connect(_adjust_for_banner)
	EventBus.coins_updated.connect(_on_coins_updated)
	EventBus.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_apply_adaptive_layout)

	sky_canvas.draw.connect(_draw_sky_and_path)
	_init_ambient_sky()
	_build_hero_logo()
	_build_mode_islands()
	_apply_theme()
	_apply_adaptive_layout()
	_refresh_ui()

func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_adaptive_layout):
		vp.size_changed.disconnect(_apply_adaptive_layout)
	if EventBus.banner_height_changed.is_connected(_adjust_for_banner):
		EventBus.banner_height_changed.disconnect(_adjust_for_banner)
	if EventBus.coins_updated.is_connected(_on_coins_updated):
		EventBus.coins_updated.disconnect(_on_coins_updated)
	if EventBus.settings_changed.is_connected(_refresh_ui):
		EventBus.settings_changed.disconnect(_refresh_ui)

func _on_coins_updated(_c: int) -> void:
	_refresh_ui()

func _init_ambient_sky() -> void:
	_clouds.clear()
	_sparkles.clear()
	for i: int in range(6):
		_clouds.append({
			"x": randf_range(0.0, 1080.0),
			"y": randf_range(260.0, 1650.0),
			"scale": randf_range(0.65, 1.35),
			"speed": randf_range(10.0, 26.0) * (1.0 if i % 2 == 0 else -1.0),
			"alpha": randf_range(0.16, 0.30),
		})
	for i: int in range(28):
		_sparkles.append({
			"pos": Vector2(randf_range(40.0, 1040.0), randf_range(180.0, 1780.0)),
			"vy": randf_range(-20.0, -7.0),
			"size": randf_range(12.0, 26.0),
			"phase": randf_range(0.0, TAU),
			"warm": i % 2 == 0,
		})

func _build_hero_logo() -> void:
	_logo_holder = Control.new()
	_logo_holder.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_logo_holder.custom_minimum_size = Vector2(980.0, 260.0)
	_logo_holder.size = Vector2(980.0, 260.0)
	_logo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_logo.add_child(_logo_holder)

	# Soft radiant sky-sunlight aura behind the fluffy cloud logo
	var glow := TextureRect.new()
	glow.texture = GLOW_TEX
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.modulate = Color(0.85, 0.95, 1.0, 0.62)
	glow.position = Vector2(90.0, -32.0)
	glow.size = Vector2(800.0, 320.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.add_child(glow)

	# 2x size curved fluffy billowy cloud wordmark ("SKYPOP")
	var cloud_title := CloudLogoTitle.new()
	cloud_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	cloud_title.logo_text = "SKYPOP"
	cloud_title.font_size = 168
	cloud_title.arc_radius = 1050.0
	_logo_holder.add_child(cloud_title)

	# Decorative glossy bubbles floating playfully beside the cloud logo
	for b_def: Array in [
		[BUBBLE_BLUE, Vector2(46.0, 62.0), 54.0],
		[BUBBLE_PINK, Vector2(862.0, 40.0), 50.0],
		[BUBBLE_YELLOW, Vector2(898.0, 114.0), 36.0],
	]:
		var b_ic := TextureRect.new()
		b_ic.texture = b_def[0] as Texture2D
		b_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sz: float = float(b_def[2])
		b_ic.position = b_def[1] as Vector2
		b_ic.size = Vector2(sz, sz)
		b_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_logo_holder.add_child(b_ic)

func _build_mode_islands() -> void:
	_island_items.clear()
	var defs: Array[Dictionary] = [
		{
			"id": "CLASSIC",
			"title": "CLASSIC",
			"tex": ISLAND_CLASSIC,
			"size": 360.0,
			"glow": Color(0.28, 0.88, 1.0, 0.65),
			"pill_bg": Color("#0369A1"),
			"pill_border": Color("#7DD3FC"),
			"phase": 0.0,
			"callback": _on_classic_pressed,
		},
		{
			"id": "TIMED",
			"title": "TIME",
			"tex": ISLAND_TIMED,
			"size": 324.0,
			"glow": Color(0.24, 0.94, 0.78, 0.62),
			"pill_bg": Color("#0F766E"),
			"pill_border": Color("#5EEAD4"),
			"phase": 1.6,
			"callback": _on_timed_pressed,
		},
		{
			"id": "BOSS",
			"title": "BOSS",
			"tex": ISLAND_BOSS,
			"size": 318.0,
			"glow": Color(0.95, 0.42, 0.96, 0.62),
			"pill_bg": Color("#9D174D"),
			"pill_border": Color("#F9A8D4"),
			"phase": 3.1,
			"callback": _on_boss_pressed,
		},
		{
			"id": "SKY_FALL",
			"title": tr("UI_SKYFALL_TITLE"),
			"tex": ISLAND_SKYFALL,
			"size": 312.0,
			"glow": Color(0.38, 0.90, 1.0, 0.68),
			"pill_bg": Color("#0369A1"),
			"pill_border": Color("#67E8F9"),
			"phase": 4.5,
			"callback": _on_skyfall_pressed,
		},
	]

	for idx: int in range(defs.size()):
		var d: Dictionary = defs[idx]
		var sz: float = float(d["size"])

		var holder := Control.new()
		holder.size = Vector2(sz, sz + 44.0)
		holder.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		islands_layer.add_child(holder)

		# Soft glowing aura behind the floating island
		var aura := TextureRect.new()
		aura.texture = GLOW_TEX
		aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		aura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		aura.size = Vector2(sz * 1.18, sz * 1.18)
		aura.position = Vector2(-sz * 0.09, -sz * 0.09)
		aura.pivot_offset = aura.size * 0.5
		aura.modulate = d["glow"] as Color
		aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(aura)

		# Interactive 3D Floating Island Button
		var btn := TextureButton.new()
		btn.texture_normal = d["tex"] as Texture2D
		btn.ignore_texture_size = true
		btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		btn.size = Vector2(sz, sz)
		btn.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
		var cb: Callable = d["callback"] as Callable
		btn.pressed.connect(func() -> void:
			_bounce_and_launch(holder, cb)
		)
		holder.add_child(btn)

		# Twinkling sparkle star near the island top-right
		var spark := TextureRect.new()
		spark.texture = SPARKLE_TEX
		spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spark.size = Vector2(46.0, 46.0)
		spark.pivot_offset = Vector2(23.0, 23.0)
		spark.position = Vector2(sz * 0.76, sz * 0.08)
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(spark)

		# Large curved 3D mode title wrapping directly around the front rim of the floating island
		var arc_lbl := CurvedIslandLabel.new()
		arc_lbl.size = Vector2(sz * 1.24, 130.0)
		arc_lbl.position = Vector2(-sz * 0.12, sz * 0.49)
		arc_lbl.setup_arc(str(d["title"]), "", 52 if sz >= 340.0 else 48, sz * 0.76)
		holder.add_child(arc_lbl)

		# Entrance pop-in animation is triggered in _apply_adaptive_layout() with target Vector2(isl_s, isl_s)
		holder.scale = Vector2(0.01, 0.01)

		_island_items.append({
			"id": str(d["id"]),
			"holder": holder,
			"aura": aura,
			"spark": spark,
			"arc_lbl": arc_lbl,
			"size": sz,
			"phase": float(d["phase"]),
			"base_pos": Vector2.ZERO,
			"target_scale": Vector2.ONE,
			"intro_tw": null,
		})

func _bounce_and_launch(holder: Control, cb: Callable) -> void:
	if _is_launching:
		return
	_is_launching = true
	var base_s: Vector2 = holder.scale
	for item: Dictionary in _island_items:
		if item["holder"] == holder:
			var intro_tw: Tween = item.get("intro_tw", null) as Tween
			if intro_tw != null and intro_tw.is_valid():
				intro_tw.kill()
			base_s = item.get("target_scale", holder.scale) as Vector2
			break
	var tw: Tween = create_tween()
	tw.tween_property(holder, "scale", base_s * 0.90, 0.06)
	tw.tween_property(holder, "scale", base_s * 1.07, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(cb)

func _apply_theme() -> void:
	# Sky-framed glossy counter pill in TopHud (matching UI kit style)
	UiTheme.style_hud_counter_pill(coin_pill)
	coin_icon.texture = COIN_TEX
	UiTheme.style_game_text(coins_label, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 7, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))

	# Sleek circular 3D icon-only top buttons synced with Level Screen Play Orb style
	UiTheme.style_play_orb(btn_quest, true, 24)
	UiTheme.style_play_orb(btn_shop, true, 24)
	btn_quest.text = ""
	btn_shop.text = ""
	btn_bgm.text = ""
	btn_sound.text = ""
	btn_quest.icon = STAR_TEX
	btn_shop.icon = CHEST_TEX
	for b: Button in [btn_quest, btn_shop, btn_bgm, btn_sound]:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		b.pivot_offset = Vector2(64.0, 64.0)
		UiTheme.attach_press_bounce(b)

	# Small pulsing red/gold notification dot on Quest button when claimable
	_quest_dot = Panel.new()
	var sb_dot := StyleBoxFlat.new()
	sb_dot.bg_color = Color("#EF4444")
	sb_dot.border_color = Color("#FEF08A")
	sb_dot.set_border_width_all(3)
	sb_dot.set_corner_radius_all(12)
	_quest_dot.add_theme_stylebox_override("panel", sb_dot)
	_quest_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_dot.size = Vector2(28.0, 28.0)
	_quest_dot.position = Vector2(98.0, -2.0)
	_quest_dot.pivot_offset = Vector2(14.0, 14.0)
	btn_quest.add_child(_quest_dot)

func _adjust_for_banner(_banner_h: int) -> void:
	_apply_adaptive_layout()

func _apply_adaptive_layout() -> void:
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		AdManager.get_banner_safe_height()
	)
	var vp: Vector2 = layout.viewport_size
	var banner_h: float = float(AdManager.get_banner_safe_height())

	var left_m: float = maxf(20.0, maxf(layout.safe_left + 14.0, layout.content_margin_x * 0.5))
	var right_m: float = maxf(20.0, maxf(layout.safe_right + 14.0, layout.content_margin_x * 0.5))
	var hud_w: float = maxf(320.0, vp.x - left_m - right_m)
	var hud_s: float = clampf(hud_w / 1024.0, 0.56, 1.12)
	var sep: int = maxi(6, int(roundf(12.0 * hud_s)))
	var pill_w: float = clampf(188.0 * hud_s, 128.0, 210.0)
	var btn_sz: float = clampf(floorf(minf(128.0 * hud_s, (hud_w - pill_w - float(sep * 5)) / 4.0)), 64.0, 128.0)
	var pad_q: int = maxi(12, int(roundf(btn_sz * 0.18)))
	var pad_a: int = maxi(14, int(roundf(btn_sz * 0.20)))

	top_hud.add_theme_constant_override("separation", sep)
	for b: Button in [btn_quest, btn_shop, btn_bgm, btn_sound]:
		b.custom_minimum_size = Vector2(btn_sz, btn_sz)
		b.pivot_offset = Vector2(btn_sz * 0.5, btn_sz * 0.5)
	UiTheme.style_play_orb(btn_quest, true, pad_q)
	UiTheme.style_play_orb(btn_shop, true, pad_q)
	_cached_audio_key = ""
	UiTheme.style_play_orb(btn_bgm, SaveManager.is_bgm_enabled(), pad_a)
	UiTheme.style_play_orb(btn_sound, SaveManager.is_sound_enabled(), pad_a)
	if _quest_dot != null:
		var dot_sz: float = clampf(btn_sz * 0.22, 18.0, 28.0)
		_quest_dot.size = Vector2(dot_sz, dot_sz)
		_quest_dot.position = Vector2(btn_sz - dot_sz + 2.0, -2.0)
		_quest_dot.pivot_offset = Vector2(dot_sz * 0.5, dot_sz * 0.5)

	var pill_h: float = clampf(btn_sz * 0.68, 54.0, 86.0)
	coin_pill.custom_minimum_size = Vector2(pill_w, pill_h)
	var ic_sz: float = clampf(pill_h * 0.64, 32.0, 54.0)
	coin_icon.custom_minimum_size = Vector2(ic_sz, ic_sz)
	coins_label.add_theme_font_size_override("font_size", maxi(22, int(roundf(34.0 * hud_s))))
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coins_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	top_hud.offset_top = layout.safe_top
	top_hud.offset_bottom = layout.safe_top + btn_sz + 4.0
	top_hud.offset_left = left_m
	top_hud.offset_right = -right_m

	# Push SkyPop hero logo cleanly below TopHud with comfortable breathing room
	var logo_gap: float = clampf(vp.y * 0.024, 38.0, 60.0)
	var logo_h: float = clampf(vp.y * 0.115, 185.0, 226.0)
	hero_logo.offset_top = top_hud.offset_bottom + logo_gap
	hero_logo.offset_bottom = hero_logo.offset_top + logo_h
	if _logo_holder != null:
		var logo_s: float = clampf(vp.x / 1080.0, 0.72, 1.04)
		_logo_holder.size = Vector2(980.0, 260.0)
		_logo_holder.pivot_offset = Vector2(490.0, 130.0)
		_logo_holder.scale = Vector2(logo_s, logo_s)
		_logo_base_pos = Vector2(vp.x * 0.5 - 490.0, logo_h * 0.5 - 130.0)
		_logo_holder.position = _logo_base_pos

	# Arrange the 4 floating mode islands along a balanced S-curve between logo and bottom safe zone
	var top_y: float = hero_logo.offset_bottom + clampf(vp.y * 0.052, 86.0, 126.0)
	var bot_y: float = vp.y - (layout.safe_bottom + banner_h + clampf(vp.y * 0.112, 186.0, 236.0))
	var span_y: float = maxf(500.0, bot_y - top_y)
	var spread_x: float = clampf(vp.x * 0.225, 168.0, 248.0)
	var cx: float = vp.x * 0.5
	var isl_s: float = clampf(minf(vp.x / 1080.0, span_y / 760.0), 0.76, 1.04)

	# Winding S-curve centers: Classic (bottom-left) -> Time (mid-right) -> Boss (upper-left) -> Sky Fall (top-right)
	var centers: Array[Vector2] = [
		Vector2(cx - spread_x * 0.94, top_y + span_y * 1.00),
		Vector2(cx + spread_x * 1.00, top_y + span_y * 0.667),
		Vector2(cx - spread_x * 1.00, top_y + span_y * 0.333),
		Vector2(cx + spread_x * 0.92, top_y + span_y * 0.00),
	]

	_path_curve.clear_points()
	var tangents: Array[Array] = [
		[Vector2.ZERO, Vector2(180.0, -40.0)],
		[Vector2(40.0, 160.0), Vector2(-60.0, -160.0)],
		[Vector2(-40.0, 160.0), Vector2(60.0, -160.0)],
		[Vector2(-180.0, 40.0), Vector2.ZERO],
	]
	for i: int in range(centers.size()):
		var pt: Vector2 = centers[i]
		_path_curve.add_point(pt, tangents[i][0] as Vector2, tangents[i][1] as Vector2)

		if i < _island_items.size():
			var item: Dictionary = _island_items[i]
			var sz: float = float(item["size"])
			var base_pos: Vector2 = pt - Vector2(sz * 0.5, sz * 0.5)
			item["base_pos"] = base_pos
			var holder: Control = item["holder"] as Control
			holder.pivot_offset = Vector2(sz * 0.5, sz * 0.5)
			holder.position = base_pos
			var target_s := Vector2(isl_s, isl_s)
			item["target_scale"] = target_s
			var prev_tw: Tween = item.get("intro_tw", null) as Tween
			if prev_tw != null and prev_tw.is_valid():
				prev_tw.kill()
			if not _island_intro_played:
				holder.scale = Vector2(0.01, 0.01)
				var tw_in: Tween = create_tween()
				tw_in.tween_property(holder, "scale", target_s, 0.36).set_delay(0.08 + float(i) * 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				item["intro_tw"] = tw_in
			else:
				holder.scale = target_s
	_island_intro_played = true

	sky_canvas.queue_redraw()

func _process(delta: float) -> void:
	_time += delta

	# Gentle float on title
	if _logo_holder != null:
		_logo_holder.position.y = _logo_base_pos.y + sin(_time * 1.8) * 6.0

	# Independent floating bob, aura breathing & star twinkle on each mode island
	for item: Dictionary in _island_items:
		var ph: float = float(item["phase"])
		var bob: float = sin(_time * 2.1 + ph) * 11.0
		var holder: Control = item["holder"] as Control
		var base_pos: Vector2 = item["base_pos"] as Vector2
		holder.position = base_pos + Vector2(0.0, bob)

		var aura: TextureRect = item["aura"] as TextureRect
		var a_sc: float = 0.96 + 0.10 * sin(_time * 2.6 + ph)
		aura.scale = Vector2(a_sc, a_sc)

		var spark: TextureRect = item["spark"] as TextureRect
		var s_sc: float = 0.45 + 0.55 * pow(sin(_time * 3.4 + ph) * 0.5 + 0.5, 2.0)
		spark.scale = Vector2(s_sc, s_sc)
		spark.rotation = _time * 0.8 + ph

	if _quest_dot != null and _quest_dot.visible:
		var q_sc: float = 0.9 + 0.25 * (sin(_time * 6.0) * 0.5 + 0.5)
		_quest_dot.scale = Vector2(q_sc, q_sc)

	var vp: Vector2 = get_viewport_rect().size
	for cp: Dictionary in _clouds:
		cp["x"] = float(cp["x"]) + float(cp["speed"]) * delta
		if float(cp["x"]) > vp.x + 260.0:
			cp["x"] = -260.0
		elif float(cp["x"]) < -260.0:
			cp["x"] = vp.x + 260.0

	for s: Dictionary in _sparkles:
		var p: Vector2 = s["pos"] as Vector2
		p.y += float(s["vy"]) * delta
		if p.y < 140.0:
			p.y = vp.y - 100.0
			p.x = randf_range(40.0, vp.x - 40.0)
		s["pos"] = p

	sky_canvas.queue_redraw()

func _draw_sky_and_path() -> void:
	# 1. Soft clouds drifting lazily behind the floating islands
	for cp: Dictionary in _clouds:
		var sz := Vector2(360.0, 180.0) * float(cp["scale"])
		var pos := Vector2(float(cp["x"]), float(cp["y"]))
		sky_canvas.draw_texture_rect(CLOUD_TEX, Rect2(pos - sz * 0.5, sz), false, Color(1.0, 0.97, 0.94, float(cp["alpha"])))

	# 2. Luminous winding stardust trail connecting all 4 floating mode islands
	var total_len: float = _path_curve.get_baked_length()
	if total_len > 10.0:
		var pts: PackedVector2Array = _path_curve.get_baked_points()
		if pts.size() >= 2:
			sky_canvas.draw_polyline(pts, Color(0.85, 0.96, 1.0, 0.16), 24.0, true)
			sky_canvas.draw_polyline(pts, Color(1.0, 0.97, 0.84, 0.28), 8.0, true)

		var spacing: float = 34.0
		var march: float = fmod(_time * 42.0, spacing)
		var d: float = march
		var stardust_pts := PackedVector2Array()
		var stardust_shimmers := PackedFloat32Array()
		while d < total_len:
			stardust_pts.append(_path_curve.sample_baked(d))
			stardust_shimmers.append(0.55 + 0.45 * sin(_time * 3.5 + d * 0.04))
			d += spacing
		for idx: int in range(stardust_pts.size()):
			var p: Vector2 = stardust_pts[idx]
			sky_canvas.draw_texture_rect(
				GLOW_TEX,
				Rect2(p - Vector2(20.0, 20.0), Vector2(40.0, 40.0)),
				false,
				Color(1.0, 0.94, 0.72, 0.48 * stardust_shimmers[idx])
			)
		for idx: int in range(stardust_pts.size()):
			sky_canvas.draw_circle(stardust_pts[idx], 5.5, Color(1.0, 0.99, 0.92, 0.88 * stardust_shimmers[idx]))

	# 3. Ambient golden & cyan sparkles floating across the sky
	for s: Dictionary in _sparkles:
		var tw: float = 0.25 + 0.75 * pow(sin(_time * 2.5 + float(s["phase"])) * 0.5 + 0.5, 1.8)
		var sz: float = float(s["size"]) * (0.8 + 0.3 * tw)
		var col: Color = Color(1.0, 0.96, 0.76, tw * 0.88) if bool(s["warm"]) else Color(0.76, 0.94, 1.0, tw * 0.80)
		var pos: Vector2 = s["pos"] as Vector2
		sky_canvas.draw_texture_rect(SPARKLE_TEX, Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, col)

func _refresh_ui() -> void:
	coins_label.text = str(int(SaveManager.data.get("coins", 0)))
	if _quest_dot != null:
		_quest_dot.visible = SaveManager.has_claimable_quest()

	var bgm_on: bool = SaveManager.is_bgm_enabled()
	var snd_on: bool = SaveManager.is_sound_enabled()
	var pad_bgm: int = maxi(12, int(roundf(btn_bgm.custom_minimum_size.x * 0.20)))
	var pad_snd: int = maxi(12, int(roundf(btn_sound.custom_minimum_size.x * 0.20)))
	var audio_key: String = "%s_%s_%d_%d" % [str(bgm_on), str(snd_on), pad_bgm, pad_snd]
	if audio_key != _cached_audio_key:
		_cached_audio_key = audio_key
		btn_bgm.icon = IC_BGM_ON if bgm_on else IC_BGM_OFF
		btn_sound.icon = IC_SND_ON if snd_on else IC_SND_OFF
		UiTheme.style_play_orb(btn_bgm, bgm_on, pad_bgm)
		UiTheme.style_play_orb(btn_sound, snd_on, pad_snd)

	if not _island_labels_initialized:
		_island_labels_initialized = true
		for item: Dictionary in _island_items:
			var arc_lbl: CurvedIslandLabel = item["arc_lbl"] as CurvedIslandLabel
			match str(item["id"]):
				"CLASSIC":
					arc_lbl.set_values("CLASSIC", "")
				"TIMED":
					arc_lbl.set_values("TIME", "")
				"BOSS":
					arc_lbl.set_values("BOSS", "")
				"SKY_FALL":
					arc_lbl.set_values(tr("UI_SKYFALL_TITLE"), "")

func _on_bgm_pressed() -> void:
	SaveManager.toggle_bgm()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_sound_pressed() -> void:
	SaveManager.toggle_all_sound()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_classic_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.go_to_level_map("CLASSIC")

func _on_timed_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_timed_mode(int(SaveManager.data.get("timed_best_stage", 1)))

func _on_boss_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_boss_mode(int(SaveManager.data.get("boss_best_stage", 1)))

func _on_skyfall_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.go_to_level_map("SKY_FALL")

func _on_quest_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_open_daily_quests_popup()

func _on_shop_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_open_shop_popup()

func _get_item_icon(item_id: String) -> Texture2D:
	match item_id:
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

func _make_coin_balance_strip(initial_coins: int, s: float = 1.0, min_h: float = 92.0, font_px: float = 44.0) -> Dictionary:
	var strip := PanelContainer.new()
	strip.custom_minimum_size = Vector2(0.0, min_h * s)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_inner_card(strip, Color(0.06, 0.14, 0.30, 0.90), Color("#FDE047"), int(roundf(24.0 * s)))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(roundf(14.0 * s)))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(row)

	var ic := TextureRect.new()
	ic.texture = COIN_TEX
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(58.0 * s, 58.0 * s)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(ic)

	var val_lbl := Label.new()
	val_lbl.text = str(initial_coins)
	val_lbl.add_theme_font_size_override("font_size", int(roundf(font_px * s)))
	val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_cartoon_title(val_lbl, Color("#FEF08A"), Color("#78350F"), 7)
	row.add_child(val_lbl)

	return {"panel": strip, "label": val_lbl}

func _style_quest_card_panel(panel: PanelContainer, bg: Color, border: Color, s: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(int(roundf(28.0 * s)))
	var pad: int = int(roundf(20.0 * s))
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = Color(0.02, 0.08, 0.22, 0.34)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", sb)

func _open_quest_popup() -> void:
	_open_daily_quests_popup()

func _open_daily_quests_popup() -> void:
	if popup_host.get_child_count() > 0:
		return
	SaveManager.refresh_daily_quests_if_needed()
	AdManager.hide_banner()

	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var s: float = layout.ui_scale

	var popup := SkyPopupCard.new()
	popup.setup("QUEST", tr("QUEST_TITLE"), STAR_TEX, true, true)
	popup.set_preferred_body_height(980.0)
	popup.closed.connect(func() -> void: AdManager.show_banner())
	popup_host.add_child(popup)

	var body: VBoxContainer = popup.body_vbox
	var footer: VBoxContainer = popup.footer_vbox

	# Top summary bar: live coin pill + completed counter
	var quests: Array = SaveManager.data["daily_quests"].get("quests", [])
	var top_strip := HBoxContainer.new()
	top_strip.add_theme_constant_override("separation", int(roundf(16.0 * s)))
	top_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(top_strip)

	var bal_info: Dictionary = _make_coin_balance_strip(int(SaveManager.data.get("coins", 0)), s, 92.0, 44.0)
	var bal_panel: PanelContainer = bal_info["panel"] as PanelContainer
	var bal_lbl: Label = bal_info["label"] as Label
	bal_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_strip.add_child(bal_panel)

	var prog_pill := PanelContainer.new()
	prog_pill.custom_minimum_size = Vector2(0.0, 92.0 * s)
	prog_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_inner_card(prog_pill, Color(0.14, 0.10, 0.34, 0.90), Color("#C4B5FD"), int(roundf(24.0 * s)))
	top_strip.add_child(prog_pill)

	var prog_row := HBoxContainer.new()
	prog_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_row.add_theme_constant_override("separation", int(roundf(12.0 * s)))
	prog_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_pill.add_child(prog_row)

	var p_ic := TextureRect.new()
	p_ic.texture = CHEST_TEX
	p_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_ic.custom_minimum_size = Vector2(58.0 * s, 58.0 * s)
	p_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_row.add_child(p_ic)

	var claimed_cnt_lbl := Label.new()
	claimed_cnt_lbl.add_theme_font_size_override("font_size", int(roundf(44.0 * s)))
	claimed_cnt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_cartoon_title(claimed_cnt_lbl, Color("#E9D5FF"), Color("#3B0764"), 7)
	prog_row.add_child(claimed_cnt_lbl)

	var chest_refresher: Dictionary = {"fn": Callable()}
	var update_summary := func() -> void:
		var done_n: int = 0
		for q_it in quests:
			if q_it is Dictionary and bool(q_it.get("claimed", false)):
				done_n += 1
		claimed_cnt_lbl.text = "%d / %d" % [done_n, quests.size()]
		bal_lbl.text = str(int(SaveManager.data.get("coins", 0)))
		var fn: Callable = chest_refresher["fn"] as Callable
		if fn.is_valid():
			fn.call()
	update_summary.call()

	# Quest cards
	for q in quests:
		if not (q is Dictionary):
			continue
		var qid: String = str(q.get("id", ""))
		var prog: int = int(q.get("progress", 0))
		var target: int = maxi(1, int(q.get("target", 1)))
		var is_claimed: bool = bool(q.get("claimed", false))
		var is_ready: bool = (not is_claimed) and (prog >= target)
		var rw_coins: int = int(q.get("reward_coins", 0))
		var rw_item: String = str(q.get("reward_item", ""))

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0.0, 176.0 * s)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var card_bg: Color = Color("#0284C7") if is_ready else (Color("#0C4A6E") if is_claimed else Color("#0284C7"))
		var card_bd: Color = Color("#6EE7B7") if is_ready else (Color("#64748B") if is_claimed else UiTheme.SKY_FRAME_BORDER)
		_style_quest_card_panel(card, card_bg, card_bd, s)
		body.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", int(roundf(18.0 * s)))
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)

		# Left icon squircle (108x108 * s)
		var ic_badge := PanelContainer.new()
		ic_badge.custom_minimum_size = Vector2(108.0 * s, 108.0 * s)
		ic_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb_ic := StyleBoxFlat.new()
		sb_ic.bg_color = Color("#0369A1")
		sb_ic.border_color = UiTheme.SKY_FRAME_BORDER if not is_claimed else Color("#64748B")
		sb_ic.set_border_width_all(4)
		sb_ic.set_corner_radius_all(int(roundf(28.0 * s)))
		var ic_pad: int = int(roundf(14.0 * s))
		sb_ic.content_margin_left = ic_pad
		sb_ic.content_margin_right = ic_pad
		sb_ic.content_margin_top = ic_pad
		sb_ic.content_margin_bottom = ic_pad
		ic_badge.add_theme_stylebox_override("panel", sb_ic)
		row.add_child(ic_badge)

		var q_ic := TextureRect.new()
		q_ic.texture = BUBBLE_BLUE if qid.begins_with("pop") else (BUBBLE_YELLOW if qid.begins_with("drop") else STAR_TEX)
		q_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		q_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		q_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic_badge.add_child(q_ic)

		# Middle info + progress bar + reward chips
		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mid_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		mid_vb.add_theme_constant_override("separation", int(roundf(10.0 * s)))
		mid_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(mid_vb)

		var lbl := Label.new()
		lbl.text = tr(str(q.get("title_key", q.get("title", ""))))
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", int(roundf(33.0 * s)))
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_label(lbl, Color("#FFFFFF") if not is_claimed else Color("#94A3B8"))
		mid_vb.add_child(lbl)

		var bar_wrap := Control.new()
		bar_wrap.custom_minimum_size = Vector2(0.0, 42.0 * s)
		bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_vb.add_child(bar_wrap)

		var bar := ProgressBar.new()
		bar.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.max_value = float(target)
		bar.value = float(mini(prog, target))
		UiTheme.style_progress_bar(bar, Color("#10B981") if (is_ready or is_claimed) else Color("#38BDF8"), Color(0.05, 0.11, 0.24, 0.94), int(roundf(20.0 * s)))
		bar_wrap.add_child(bar)

		var bar_lbl := Label.new()
		bar_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar_lbl.text = "%d / %d" % [mini(prog, target), target]
		bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar_lbl.add_theme_font_size_override("font_size", int(roundf(26.0 * s)))
		bar_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_cartoon_title(bar_lbl, Color("#F8FAFC"), Color("#0F172A"), 5)
		bar_wrap.add_child(bar_lbl)

		var rw_row := HBoxContainer.new()
		rw_row.add_theme_constant_override("separation", int(roundf(10.0 * s)))
		rw_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_vb.add_child(rw_row)

		var rw_coin_ic := TextureRect.new()
		rw_coin_ic.texture = COIN_TEX
		rw_coin_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rw_coin_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rw_coin_ic.custom_minimum_size = Vector2(40.0 * s, 40.0 * s)
		rw_coin_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rw_row.add_child(rw_coin_ic)

		var rw_coin_lbl := Label.new()
		rw_coin_lbl.text = "+%d" % rw_coins
		rw_coin_lbl.add_theme_font_size_override("font_size", int(roundf(30.0 * s)))
		rw_coin_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_cartoon_title(rw_coin_lbl, Color("#FEF08A"), Color("#78350F"), 5)
		rw_row.add_child(rw_coin_lbl)

		if not rw_item.is_empty():
			var rw_it_ic := TextureRect.new()
			rw_it_ic.texture = _get_item_icon(rw_item)
			rw_it_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rw_it_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rw_it_ic.custom_minimum_size = Vector2(42.0 * s, 42.0 * s)
			rw_it_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rw_row.add_child(rw_it_ic)

			var rw_it_lbl := Label.new()
			rw_it_lbl.text = "+1"
			rw_it_lbl.add_theme_font_size_override("font_size", int(roundf(30.0 * s)))
			rw_it_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UiTheme.style_cartoon_title(rw_it_lbl, Color("#7DD3FC"), Color("#0C4A6E"), 5)
			rw_row.add_child(rw_it_lbl)

		# Right action button (260x114 * s generous responsive thumb target, MOUSE_FILTER_PASS)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(260.0 * s, 114.0 * s)
		btn.pivot_offset = Vector2(130.0 * s, 57.0 * s)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.add_theme_font_size_override("font_size", int(roundf(34.0 * s)))
		row.add_child(btn)
		if is_claimed:
			btn.text = tr("QUEST_CLAIMED")
			btn.disabled = true
			UiTheme.style_glossy_cta(btn, Color("#334155"), Color("#64748B"), Color(0, 0, 0, 0.20), int(roundf(24.0 * s)))
		elif is_ready:
			btn.text = tr("QUEST_CLAIM") % rw_coins
			UiTheme.style_glossy_cta(btn, Color("#10B981"), Color("#A7F3D0"), Color(0.16, 0.85, 0.58, 0.48), int(roundf(24.0 * s)))
			var btn_pulse_holder: Dictionary = {"tw": null}
			var start_btn_pulse := func() -> void:
				var prev_tw: Tween = btn_pulse_holder["tw"] as Tween
				if prev_tw != null and prev_tw.is_valid():
					prev_tw.kill()
				if not is_instance_valid(btn) or not btn.is_inside_tree() or btn.disabled or btn.is_pressed():
					return
				btn.scale = Vector2.ONE
				var tw_p: Tween = btn.create_tween().set_loops()
				tw_p.tween_property(btn, "scale", Vector2(1.05, 1.05), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tw_p.tween_property(btn, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				btn_pulse_holder["tw"] = tw_p
			start_btn_pulse.call()
			btn.button_down.connect(func() -> void:
				var cur_tw: Tween = btn_pulse_holder["tw"] as Tween
				if cur_tw != null and cur_tw.is_valid():
					cur_tw.kill()
			)
			btn.button_up.connect(func() -> void:
				var resume_pulse := func() -> void:
					if not is_instance_valid(btn) or not btn.is_inside_tree() or btn.disabled or btn.is_pressed():
						return
					var prev_tw: Tween = btn_pulse_holder["tw"] as Tween
					if prev_tw != null and prev_tw.is_valid():
						prev_tw.kill()
					var delay_tw: Tween = btn.create_tween()
					delay_tw.tween_interval(0.12)
					delay_tw.tween_callback(start_btn_pulse)
					btn_pulse_holder["tw"] = delay_tw
				resume_pulse.call_deferred()
			)
			UiTheme.attach_press_bounce(btn)
			btn.pressed.connect(func() -> void:
				if popup.is_scroll_dragging():
					return
				if SaveManager.claim_quest(qid):
					var cur_tw: Tween = btn_pulse_holder["tw"] as Tween
					if cur_tw != null and cur_tw.is_valid():
						cur_tw.kill()
					btn.scale = Vector2.ONE
					EventBus.sfx_requested.emit("coin", 1.0)
					btn.text = tr("QUEST_CLAIMED")
					btn.disabled = true
					_style_quest_card_panel(card, Color(0.08, 0.14, 0.26, 0.78), Color("#64748B"), s)
					update_summary.call()
					bal_lbl.pivot_offset = bal_lbl.size * 0.5
					var tw_b: Tween = bal_lbl.create_tween()
					tw_b.tween_property(bal_lbl, "scale", Vector2(1.24, 1.24), 0.10).set_trans(Tween.TRANS_BACK)
					tw_b.tween_property(bal_lbl, "scale", Vector2.ONE, 0.15)
					_refresh_ui()
			)
		else:
			btn.text = tr("QUEST_IN_PROGRESS")
			btn.disabled = true
			UiTheme.style_glossy_cta(btn, Color("#334155"), Color("#64748B"), Color(0, 0, 0, 0.20), int(roundf(24.0 * s)))

	# Daily Bonus Chest (3/3) Milestone Row
	var chest_card := PanelContainer.new()
	chest_card.custom_minimum_size = Vector2(0.0, 176.0 * s)
	chest_card.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(chest_card)

	var chest_row := HBoxContainer.new()
	chest_row.add_theme_constant_override("separation", int(roundf(18.0 * s)))
	chest_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chest_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_card.add_child(chest_row)

	var chest_badge := PanelContainer.new()
	chest_badge.custom_minimum_size = Vector2(108.0 * s, 108.0 * s)
	chest_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chest_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_cbadge := StyleBoxFlat.new()
	sb_cbadge.bg_color = Color(0.32, 0.16, 0.04, 0.94)
	sb_cbadge.border_color = Color("#FDE047")
	sb_cbadge.set_border_width_all(4)
	sb_cbadge.set_corner_radius_all(int(roundf(54.0 * s)))
	var c_pad: int = int(roundf(12.0 * s))
	sb_cbadge.content_margin_left = c_pad
	sb_cbadge.content_margin_right = c_pad
	sb_cbadge.content_margin_top = c_pad
	sb_cbadge.content_margin_bottom = c_pad
	chest_badge.add_theme_stylebox_override("panel", sb_cbadge)
	chest_row.add_child(chest_badge)

	var chest_ic := TextureRect.new()
	chest_ic.texture = CHEST_TEX
	chest_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	chest_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chest_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_badge.add_child(chest_ic)

	var chest_mid := VBoxContainer.new()
	chest_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chest_mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chest_mid.alignment = BoxContainer.ALIGNMENT_CENTER
	chest_mid.add_theme_constant_override("separation", int(roundf(8.0 * s)))
	chest_mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_row.add_child(chest_mid)

	var chest_title := Label.new()
	chest_title.text = tr("QUEST_CHEST_TITLE")
	chest_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chest_title.add_theme_font_size_override("font_size", int(roundf(32.0 * s)))
	chest_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_cartoon_title(chest_title, Color("#FEF08A"), Color("#78350F"), 6)
	chest_mid.add_child(chest_title)

	var chest_rw_lbl := Label.new()
	chest_rw_lbl.text = tr("QUEST_CHEST_REWARD")
	chest_rw_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chest_rw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chest_rw_lbl.add_theme_font_size_override("font_size", int(roundf(26.0 * s)))
	chest_rw_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(chest_rw_lbl, Color("#FDE68A"))
	chest_mid.add_child(chest_rw_lbl)

	var chest_btn := Button.new()
	chest_btn.custom_minimum_size = Vector2(260.0 * s, 114.0 * s)
	chest_btn.pivot_offset = Vector2(130.0 * s, 57.0 * s)
	chest_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chest_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	chest_btn.add_theme_font_size_override("font_size", int(roundf(34.0 * s)))
	var chest_pulse_holder: Dictionary = {"tw": null}
	var start_chest_pulse := func() -> void:
		var prev_tw: Tween = chest_pulse_holder["tw"] as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()
		if not is_instance_valid(chest_btn) or not chest_btn.is_inside_tree() or chest_btn.disabled or chest_btn.is_pressed() or not SaveManager.can_claim_daily_chest():
			return
		chest_btn.scale = Vector2.ONE
		var tw_cp: Tween = chest_btn.create_tween().set_loops()
		tw_cp.tween_property(chest_btn, "scale", Vector2(1.05, 1.05), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw_cp.tween_property(chest_btn, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		chest_pulse_holder["tw"] = tw_cp
	chest_btn.button_down.connect(func() -> void:
		var cur_tw: Tween = chest_pulse_holder["tw"] as Tween
		if cur_tw != null and cur_tw.is_valid():
			cur_tw.kill()
	)
	chest_btn.button_up.connect(func() -> void:
		var resume_chest_pulse := func() -> void:
			if not is_instance_valid(chest_btn) or not chest_btn.is_inside_tree() or chest_btn.disabled or chest_btn.is_pressed() or not SaveManager.can_claim_daily_chest():
				return
			var prev_tw: Tween = chest_pulse_holder["tw"] as Tween
			if prev_tw != null and prev_tw.is_valid():
				prev_tw.kill()
			var delay_tw: Tween = chest_btn.create_tween()
			delay_tw.tween_interval(0.12)
			delay_tw.tween_callback(start_chest_pulse)
			chest_pulse_holder["tw"] = delay_tw
		resume_chest_pulse.call_deferred()
	)
	UiTheme.attach_press_bounce(chest_btn)
	chest_row.add_child(chest_btn)
	var refresh_chest_row := func() -> void:
		var old_tw: Tween = chest_pulse_holder["tw"] as Tween
		if old_tw != null and old_tw.is_valid():
			old_tw.kill()
		chest_btn.scale = Vector2.ONE
		var chest_done: bool = bool(SaveManager.data["daily_quests"].get("daily_chest_claimed", false))
		var chest_ready: bool = SaveManager.can_claim_daily_chest()
		var done_cnt: int = 0
		for q_it in quests:
			if q_it is Dictionary and bool(q_it.get("claimed", false)):
				done_cnt += 1
		if chest_done:
			chest_btn.text = tr("QUEST_CLAIMED")
			chest_btn.disabled = true
			UiTheme.style_glossy_cta(chest_btn, Color("#334155"), Color("#64748B"), Color(0, 0, 0, 0.20), int(roundf(24.0 * s)))
			_style_quest_card_panel(chest_card, Color(0.10, 0.14, 0.26, 0.80), Color("#64748B"), s)
		elif chest_ready:
			chest_btn.text = tr("QUEST_CHEST_CLAIM")
			chest_btn.disabled = false
			UiTheme.style_glossy_cta(chest_btn, Color("#D97706"), Color("#FEF08A"), Color(0.98, 0.72, 0.18, 0.50), int(roundf(24.0 * s)))
			_style_quest_card_panel(chest_card, Color(0.28, 0.15, 0.04, 0.94), Color("#FDE047"), s)
			start_chest_pulse.call()
		else:
			chest_btn.text = "%d / %d" % [done_cnt, quests.size()]
			chest_btn.disabled = true
			UiTheme.style_glossy_cta(chest_btn, Color("#334155"), Color("#64748B"), Color(0, 0, 0, 0.20), int(roundf(24.0 * s)))
			_style_quest_card_panel(chest_card, Color(0.16, 0.11, 0.08, 0.88), Color("#F59E0B"), s)
	chest_refresher["fn"] = refresh_chest_row

	chest_btn.pressed.connect(func() -> void:
		if popup.is_scroll_dragging():
			return
		var loot: Dictionary = SaveManager.claim_daily_chest()
		if not loot.is_empty():
			EventBus.sfx_requested.emit("win", 1.0)
			var granted_item: String = str(loot.get("item", ""))
			var item_key: String = "SHOP_NAME_AIM" if granted_item == "aim_line" else ("SHOP_NAME_%s" % granted_item.to_upper())
			var item_label: String = tr(item_key)
			chest_rw_lbl.text = "+%d  •  +1 %s!" % [int(loot.get("coins", 80)), item_label]
			update_summary.call()
			bal_lbl.pivot_offset = bal_lbl.size * 0.5
			var tw_cb: Tween = bal_lbl.create_tween()
			tw_cb.tween_property(bal_lbl, "scale", Vector2(1.28, 1.28), 0.10).set_trans(Tween.TRANS_BACK)
			tw_cb.tween_property(bal_lbl, "scale", Vector2.ONE, 0.16)
			_refresh_ui()
	)
	refresh_chest_row.call()

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0.0, 118.0 * s)
	close_btn.add_theme_font_size_override("font_size", int(roundf(42.0 * s)))
	close_btn.text = tr("UI_CLOSE")
	UiTheme.style_glossy_cta(close_btn, Color("#0284C7"), Color("#7DD3FC"), Color(0.14, 0.64, 0.96, 0.42), int(roundf(28.0 * s)))
	UiTheme.attach_press_bounce(close_btn)
	close_btn.pressed.connect(func() -> void:
		EventBus.sfx_requested.emit("ui_click", 1.0)
		popup.close_popup()
	)
	footer.add_child(close_btn)

func _get_shop_item_texts(item_id: String) -> Array[String]:
	match item_id:
		"aim_line":
			return [tr("SHOP_NAME_AIM"), tr("SHOP_SUB_AIM")]
		"bomb":
			return [tr("SHOP_NAME_BOMB"), tr("SHOP_SUB_BOMB")]
		"fire":
			return [tr("SHOP_NAME_FIRE"), tr("SHOP_SUB_FIRE")]
		"rainbow":
			return [tr("SHOP_NAME_RAINBOW"), tr("SHOP_SUB_RAINBOW")]
		"lightning":
			return [tr("SHOP_NAME_LIGHTNING"), tr("SHOP_SUB_LIGHTNING")]
	return [item_id.capitalize(), ""]

func _spawn_shop_buy_feedback(host_card: Control, s: float) -> void:
	var fb := Label.new()
	fb.text = "+1"
	fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fb.add_theme_font_size_override("font_size", int(roundf(40.0 * s)))
	fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_game_text(fb, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 8, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))
	fb.size = Vector2(120.0 * s, 54.0 * s)
	fb.position = Vector2((host_card.size.x - 120.0 * s) * 0.5, host_card.size.y * 0.28)
	fb.z_index = 10
	host_card.add_child(fb)
	var tw: Tween = fb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fb, "position:y", fb.position.y - 68.0 * s, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(fb, "modulate:a", 0.0, 0.55).set_delay(0.12)
	tw.chain().tween_callback(fb.queue_free)

func _show_iap_success_popup(s: float) -> void:
	if not is_instance_valid(popup_host) or popup_host.has_node("IapSuccessPopup"):
		return
	var ok_popup := SkyPopupCard.new()
	ok_popup.name = "IapSuccessPopup"
	ok_popup.z_index = 40
	ok_popup.setup("SHOP", tr("IAP_SUCCESS_TITLE"), IC_NO_ADS, true, true)
	ok_popup.set_preferred_body_height(340.0)
	popup_host.add_child(ok_popup)

	var body: VBoxContainer = ok_popup.body_vbox
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", int(roundf(20.0 * s)))

	var icon_wrap := CenterContainer.new()
	icon_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(icon_wrap)

	var icon := TextureRect.new()
	var ic_sz: float = 148.0 * s
	icon.texture = IC_NO_ADS
	icon.custom_minimum_size = Vector2(ic_sz, ic_sz)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = SHOP_ICON_POP_SHADER
	mat.set_shader_parameter("glow_color", Color(1.0, 0.92, 0.52, 0.52))
	mat.set_shader_parameter("outline_uv", 0.015)
	mat.set_shader_parameter("shadow_offset_uv", Vector2(0.0, 0.036))
	icon.material = mat
	icon_wrap.add_child(icon)

	var msg_lbl := Label.new()
	msg_lbl.text = tr("IAP_SUCCESS")
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.add_theme_font_size_override("font_size", int(roundf(34.0 * s)))
	msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(msg_lbl, Color("#E2E8F0"))
	body.add_child(msg_lbl)

	var ok_btn := Button.new()
	ok_btn.custom_minimum_size = Vector2(0.0, 112.0 * s)
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_btn.add_theme_font_size_override("font_size", int(roundf(40.0 * s)))
	ok_btn.text = tr("IAP_SUCCESS_OK")
	UiTheme.style_glossy_cta(ok_btn, Color("#16A34A"), Color("#86EFAC"), Color(0.13, 0.77, 0.37, 0.44), int(roundf(26.0 * s)))
	UiTheme.attach_press_bounce(ok_btn)
	ok_btn.pressed.connect(func() -> void:
		EventBus.sfx_requested.emit("ui_click", 1.0)
		ok_popup.close_popup()
	)
	ok_popup.footer_vbox.add_child(ok_btn)

func _spawn_iap_feedback(host: Control, message: String, fill_color: Color, s: float) -> void:
	if not is_instance_valid(host):
		return
	var toast := PanelContainer.new()
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 20
	var sb_t := StyleBoxFlat.new()
	sb_t.bg_color = Color(0.05, 0.12, 0.24, 0.94)
	sb_t.border_color = fill_color
	sb_t.set_border_width_all(3)
	sb_t.set_corner_radius_all(int(roundf(20.0 * s)))
	var t_pad_x: int = int(roundf(22.0 * s))
	var t_pad_y: int = int(roundf(12.0 * s))
	sb_t.content_margin_left = t_pad_x
	sb_t.content_margin_right = t_pad_x
	sb_t.content_margin_top = t_pad_y
	sb_t.content_margin_bottom = t_pad_y
	sb_t.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb_t.shadow_size = 10
	sb_t.shadow_offset = Vector2(0, 4)
	toast.add_theme_stylebox_override("panel", sb_t)

	var lbl := Label.new()
	lbl.text = message
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", int(roundf(28.0 * s)))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(lbl, fill_color)
	toast.add_child(lbl)

	toast.custom_minimum_size = Vector2(maxf(host.size.x - 32.0 * s, 320.0 * s), 0.0)
	toast.position = Vector2(16.0 * s, maxf(16.0 * s, host.size.y * 0.22))
	host.add_child(toast)

	toast.modulate.a = 0.0
	var tw: Tween = toast.create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.16)
	tw.tween_interval(1.9)
	tw.set_parallel(true)
	tw.tween_property(toast, "position:y", toast.position.y - 42.0 * s, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(toast, "modulate:a", 0.0, 0.45)
	tw.chain().tween_callback(toast.queue_free)

func _open_shop_popup() -> void:
	if popup_host.get_child_count() > 0:
		return
	AdManager.hide_banner()

	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var s: float = layout.ui_scale

	var popup := SkyPopupCard.new()
	popup.setup("SHOP", tr("SHOP_TITLE"), SHOP_CHEST_TEX, true, true)
	popup.set_preferred_body_height(1060.0)
	popup.closed.connect(func() -> void: AdManager.show_banner())
	popup_host.add_child(popup)

	var body: VBoxContainer = popup.body_vbox
	var footer: VBoxContainer = popup.footer_vbox

	# Top Live Coin Balance Banner (height 96px * s, 58x58 coin icon, 46px cartoon balance)
	var bal_info: Dictionary = _make_coin_balance_strip(int(SaveManager.data.get("coins", 0)), s, 96.0, 46.0)
	var bal_panel: PanelContainer = bal_info["panel"] as PanelContainer
	var bal_lbl: Label = bal_info["label"] as Label
	body.add_child(bal_panel)

	var shop_item_title_sz: int = int(roundf(32.0 * s))
	var shop_item_sub_sz: int = int(roundf(24.0 * s))
	var shop_btn_h: float = 112.0 * s
	var shop_btn_font_sz: int = int(roundf(40.0 * s))

	# Full-Width Non-Consumable Remove Ads Hero Card (above the 2-column booster grid)
	var iap_card := PanelContainer.new()
	iap_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iap_card.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb_iap := StyleBoxFlat.new()
	sb_iap.bg_color = Color("#0369A1")
	sb_iap.border_color = Color("#FDE047")
	sb_iap.set_border_width_all(5)
	sb_iap.border_width_bottom = 9
	sb_iap.set_corner_radius_all(int(roundf(28.0 * s)))
	var iap_pad: int = int(roundf(20.0 * s))
	sb_iap.content_margin_left = iap_pad
	sb_iap.content_margin_right = iap_pad
	sb_iap.content_margin_top = int(roundf(18.0 * s))
	sb_iap.content_margin_bottom = iap_pad
	sb_iap.shadow_color = Color(0.02, 0.14, 0.30, 0.42)
	sb_iap.shadow_size = 12
	sb_iap.shadow_offset = Vector2(0, 5)
	iap_card.add_theme_stylebox_override("panel", sb_iap)
	body.add_child(iap_card)

	var iap_vb := VBoxContainer.new()
	iap_vb.add_theme_constant_override("separation", int(roundf(14.0 * s)))
	iap_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iap_card.add_child(iap_vb)

	var iap_top := HBoxContainer.new()
	iap_top.add_theme_constant_override("separation", int(roundf(18.0 * s)))
	iap_top.alignment = BoxContainer.ALIGNMENT_CENTER
	iap_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iap_vb.add_child(iap_top)

	var iap_icon := TextureRect.new()
	var iap_ic_sz: float = 112.0 * s
	iap_icon.texture = IC_NO_ADS
	iap_icon.custom_minimum_size = Vector2(iap_ic_sz, iap_ic_sz)
	iap_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	iap_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	iap_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	iap_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var iap_mat := ShaderMaterial.new()
	iap_mat.shader = SHOP_ICON_POP_SHADER
	iap_mat.set_shader_parameter("glow_color", Color(1.0, 0.92, 0.52, 0.46))
	iap_mat.set_shader_parameter("outline_uv", 0.015)
	iap_mat.set_shader_parameter("shadow_offset_uv", Vector2(0.0, 0.036))
	iap_icon.material = iap_mat
	iap_top.add_child(iap_icon)

	var iap_text_vb := VBoxContainer.new()
	iap_text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iap_text_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	iap_text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	iap_text_vb.add_theme_constant_override("separation", int(roundf(6.0 * s)))
	iap_text_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iap_top.add_child(iap_text_vb)

	var iap_title_lbl := Label.new()
	iap_title_lbl.text = tr("IAP_REMOVE_ADS_TITLE")
	iap_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	iap_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iap_title_lbl.add_theme_font_size_override("font_size", shop_item_title_sz)
	iap_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_cartoon_title(iap_title_lbl, Color("#FEF08A"), Color("#0F172A"), 6)
	iap_text_vb.add_child(iap_title_lbl)

	var iap_desc_lbl := Label.new()
	iap_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	iap_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iap_desc_lbl.add_theme_font_size_override("font_size", shop_item_sub_sz)
	iap_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(iap_desc_lbl, Color("#E2E8F0"))
	iap_text_vb.add_child(iap_desc_lbl)

	var btn_remove_ads := Button.new()
	btn_remove_ads.custom_minimum_size = Vector2(0.0, shop_btn_h)
	btn_remove_ads.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_remove_ads.mouse_filter = Control.MOUSE_FILTER_PASS
	btn_remove_ads.add_theme_font_size_override("font_size", shop_btn_font_sz)
	UiTheme.attach_press_bounce(btn_remove_ads)
	iap_vb.add_child(btn_remove_ads)

	var refresh_iap_state := func() -> void:
		if not is_instance_valid(iap_card) or not is_instance_valid(btn_remove_ads) or not is_instance_valid(iap_desc_lbl):
			return
		var owned: bool = SaveManager.is_ads_removed()
		iap_card.visible = not owned
		if owned:
			return
		var store_ready: bool = BillingManager.is_store_ready()
		var busy: bool = BillingManager.is_busy()
		iap_desc_lbl.text = tr("IAP_REMOVE_ADS_DESC")
		var price: String = BillingManager.get_formatted_price(BillingManager.PRODUCT_REMOVE_ADS)
		if price.is_empty():
			btn_remove_ads.text = tr("IAP_REMOVE_ADS_BTN_FALLBACK")
		else:
			btn_remove_ads.text = tr("IAP_REMOVE_ADS_BTN") % price
		btn_remove_ads.disabled = busy or not store_ready
		if btn_remove_ads.disabled:
			UiTheme.style_glossy_cta(btn_remove_ads, Color("#334155"), Color("#64748B"), Color(0.0, 0.0, 0.0, 0.22), int(roundf(24.0 * s)))
		else:
			UiTheme.style_glossy_cta(btn_remove_ads, Color("#D97706"), Color("#FDE047"), Color(0.96, 0.68, 0.16, 0.45), int(roundf(24.0 * s)))

	btn_remove_ads.pressed.connect(func() -> void:
		if popup.is_scroll_dragging() or btn_remove_ads.disabled:
			return
		EventBus.sfx_requested.emit("ui_click", 1.0)
		BillingManager.purchase_remove_ads()
		refresh_iap_state.call()
	)

	var on_iap_ready_changed := func(_ready: bool) -> void:
		refresh_iap_state.call()
	var on_iap_price_updated := func(pid: String, _price: String) -> void:
		if pid == BillingManager.PRODUCT_REMOVE_ADS:
			refresh_iap_state.call()
	var on_iap_ads_removed_changed := func(_removed: bool) -> void:
		refresh_iap_state.call()
	var on_iap_succeeded := func(_pid: String) -> void:
		refresh_iap_state.call()
		EventBus.sfx_requested.emit("coin", 1.15)
		_show_iap_success_popup(s)
	var on_iap_pending := func(_pid: String) -> void:
		refresh_iap_state.call()
		_spawn_iap_feedback(popup, tr("IAP_PENDING"), Color("#FEF08A"), s)
	var on_iap_cancelled := func(_pid: String) -> void:
		refresh_iap_state.call()
		_spawn_iap_feedback(popup, tr("IAP_CANCELLED"), Color("#CBD5E1"), s)
	var on_iap_failed := func(_pid: String, reason: String) -> void:
		refresh_iap_state.call()
		var msg_key: String = "IAP_ERROR_UNAVAILABLE" if reason == "unavailable" else "IAP_ERROR_FAILED"
		_spawn_iap_feedback(popup, tr(msg_key), Color("#FCA5A5"), s)
	var on_iap_restore_completed := func(status: int, reason: String) -> void:
		refresh_iap_state.call()
		match status:
			BillingManager.RestoreResult.FOUND:
				EventBus.sfx_requested.emit("coin", 1.1)
				_spawn_iap_feedback(popup, tr("IAP_RESTORE_OK"), Color("#86EFAC"), s)
			BillingManager.RestoreResult.EMPTY:
				_spawn_iap_feedback(popup, tr("IAP_RESTORE_EMPTY"), Color("#CBD5E1"), s)
			BillingManager.RestoreResult.ERROR:
				var msg_key: String = "IAP_ERROR_UNAVAILABLE" if reason == "unavailable" else "IAP_ERROR_FAILED"
				_spawn_iap_feedback(popup, tr(msg_key), Color("#FCA5A5"), s)

	BillingManager.store_ready_changed.connect(on_iap_ready_changed)
	BillingManager.product_price_updated.connect(on_iap_price_updated)
	EventBus.ads_removed_changed.connect(on_iap_ads_removed_changed)
	BillingManager.purchase_succeeded.connect(on_iap_succeeded)
	BillingManager.purchase_pending.connect(on_iap_pending)
	BillingManager.purchase_cancelled.connect(on_iap_cancelled)
	BillingManager.purchase_failed.connect(on_iap_failed)
	BillingManager.restore_completed.connect(on_iap_restore_completed)

	var cleanup_iap_signals := func() -> void:
		if BillingManager.store_ready_changed.is_connected(on_iap_ready_changed):
			BillingManager.store_ready_changed.disconnect(on_iap_ready_changed)
		if BillingManager.product_price_updated.is_connected(on_iap_price_updated):
			BillingManager.product_price_updated.disconnect(on_iap_price_updated)
		if EventBus.ads_removed_changed.is_connected(on_iap_ads_removed_changed):
			EventBus.ads_removed_changed.disconnect(on_iap_ads_removed_changed)
		if BillingManager.purchase_succeeded.is_connected(on_iap_succeeded):
			BillingManager.purchase_succeeded.disconnect(on_iap_succeeded)
		if BillingManager.purchase_pending.is_connected(on_iap_pending):
			BillingManager.purchase_pending.disconnect(on_iap_pending)
		if BillingManager.purchase_cancelled.is_connected(on_iap_cancelled):
			BillingManager.purchase_cancelled.disconnect(on_iap_cancelled)
		if BillingManager.purchase_failed.is_connected(on_iap_failed):
			BillingManager.purchase_failed.disconnect(on_iap_failed)
		if BillingManager.restore_completed.is_connected(on_iap_restore_completed):
			BillingManager.restore_completed.disconnect(on_iap_restore_completed)

	popup.closed.connect(cleanup_iap_signals)
	popup.tree_exiting.connect(cleanup_iap_signals)
	refresh_iap_state.call()
	BillingManager.sync_purchases_if_needed()

	# 2-Column Tactile Storefront Grid (switches to 1-column only on ultra-narrow viewports < 700px)
	var grid := GridContainer.new()
	grid.columns = 1 if layout.viewport_size.x < 700.0 else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", int(roundf(20.0 * s)))
	grid.add_theme_constant_override("v_separation", int(roundf(20.0 * s)))
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(grid)

	var buy_entries: Array[Dictionary] = []
	var refresh_shop_state := func() -> void:
		var cur_coins: int = int(SaveManager.data.get("coins", 0))
		bal_lbl.text = str(cur_coins)
		for entry: Dictionary in buy_entries:
			var b: Button = entry["btn"] as Button
			var cost: int = int(entry["cost"])
			var owned_lbl: Label = entry["owned_lbl"] as Label
			var cfg_ref: PowerUpConfig = entry["cfg"] as PowerUpConfig
			var cnt: int = SaveManager.get_item_count(cfg_ref.id)
			owned_lbl.text = "x%d" % cnt
			var affordable: bool = cur_coins >= cost
			b.disabled = not affordable
			if affordable:
				UiTheme.style_glossy_cta(b, Color("#D97706"), Color("#FDE047"), Color(0.96, 0.68, 0.16, 0.45), int(roundf(24.0 * s)))
			else:
				UiTheme.style_glossy_cta(b, Color("#334155"), Color("#64748B"), Color(0.0, 0.0, 0.0, 0.22), int(roundf(24.0 * s)))

	var shared_icon_mat := ShaderMaterial.new()
	shared_icon_mat.shader = SHOP_ICON_POP_SHADER
	var catalog: Array[PowerUpConfig] = GameManager.get_shop_powerups()
	for cfg: PowerUpConfig in catalog:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0.0, 330.0 * s)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var sb_c := StyleBoxFlat.new()
		sb_c.bg_color = Color("#0284C7")
		sb_c.border_color = UiTheme.SKY_FRAME_BORDER
		sb_c.set_border_width_all(5)
		sb_c.border_width_bottom = 9
		sb_c.set_corner_radius_all(int(roundf(28.0 * s)))
		var c_pad: int = int(roundf(18.0 * s))
		sb_c.content_margin_left = c_pad
		sb_c.content_margin_right = c_pad
		sb_c.content_margin_top = int(roundf(16.0 * s))
		sb_c.content_margin_bottom = c_pad
		sb_c.shadow_color = Color(0.02, 0.14, 0.30, 0.36)
		sb_c.shadow_size = 10
		sb_c.shadow_offset = Vector2(0, 5)
		card.add_theme_stylebox_override("panel", sb_c)
		grid.add_child(card)

		var card_vb := VBoxContainer.new()
		card_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		card_vb.add_theme_constant_override("separation", int(roundf(10.0 * s)))
		card_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(card_vb)

		# Hero stage with top-right Owned Pill Badge + frameless glowing Icon
		var hero_stage := Control.new()
		hero_stage.custom_minimum_size = Vector2(0.0, 152.0 * s)
		hero_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vb.add_child(hero_stage)

		var ic_sz: float = 148.0 * s
		var item_ic := TextureRect.new()
		item_ic.texture = _get_item_icon(cfg.id)
		item_ic.set_anchors_preset(Control.PRESET_CENTER)
		item_ic.custom_minimum_size = Vector2(ic_sz, ic_sz)
		item_ic.offset_left = -ic_sz * 0.5
		item_ic.offset_right = ic_sz * 0.5
		item_ic.offset_top = -ic_sz * 0.5 + 4.0 * s
		item_ic.offset_bottom = ic_sz * 0.5 + 4.0 * s
		item_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_ic.material = shared_icon_mat
		hero_stage.add_child(item_ic)

		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.offset_left = -82.0 * s
		badge.offset_top = 0.0
		badge.offset_right = 0.0
		badge.offset_bottom = 44.0 * s
		var sb_bdg := StyleBoxFlat.new()
		sb_bdg.bg_color = Color("#0C4A6E")
		sb_bdg.border_color = UiTheme.SKY_FRAME_BORDER
		sb_bdg.set_border_width_all(3)
		sb_bdg.set_corner_radius_all(int(roundf(22.0 * s)))
		sb_bdg.content_margin_left = int(roundf(12.0 * s))
		sb_bdg.content_margin_right = int(roundf(12.0 * s))
		sb_bdg.content_margin_top = 2
		sb_bdg.content_margin_bottom = 2
		badge.add_theme_stylebox_override("panel", sb_bdg)
		hero_stage.add_child(badge)

		var owned_lbl := Label.new()
		owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		owned_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		owned_lbl.add_theme_font_size_override("font_size", int(roundf(28.0 * s)))
		owned_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_cartoon_title(owned_lbl, Color("#FEF08A"), Color("#78350F"), 5)
		badge.add_child(owned_lbl)

		# Item Name & Short Benefit
		var texts: Array[String] = _get_shop_item_texts(cfg.id)
		var name_lbl := Label.new()
		name_lbl.text = texts[0]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", shop_item_title_sz)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_cartoon_title(name_lbl, Color("#FFFFFF"), Color("#0F172A"), 6)
		card_vb.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = texts[1]
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sub_lbl.add_theme_font_size_override("font_size", shop_item_sub_sz)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_label(sub_lbl, Color("#E2E8F0"))
		card_vb.add_child(sub_lbl)

		# Full-Width Bottom Buy CTA Button (height 112px * s, COIN_TEX 44x44, price 40px)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, shop_btn_h)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		btn.add_theme_font_size_override("font_size", shop_btn_font_sz)
		btn.add_theme_constant_override("icon_max_width", int(roundf(44.0 * s)))
		btn.text = "%d" % cfg.coin_cost
		btn.icon = COIN_TEX
		btn.expand_icon = true
		UiTheme.style_glossy_cta(btn, Color("#D97706"), Color("#FDE047"), Color(0.96, 0.68, 0.16, 0.45), int(roundf(24.0 * s)))
		UiTheme.attach_press_bounce(btn)
		btn.pressed.connect(func() -> void:
			if popup.is_scroll_dragging():
				return
			if SaveManager.spend_coins(cfg.coin_cost, false):
				SaveManager.add_item(cfg.id, 1, true)
				EventBus.sfx_requested.emit("coin", 1.0)
				refresh_shop_state.call()
				_spawn_shop_buy_feedback(card, s)
				badge.pivot_offset = badge.size * 0.5
				var tw_own: Tween = badge.create_tween()
				tw_own.tween_property(badge, "scale", Vector2(1.30, 1.30), 0.09).set_trans(Tween.TRANS_BACK)
				tw_own.tween_property(badge, "scale", Vector2.ONE, 0.14)
				_refresh_ui()
		)
		card_vb.add_child(btn)

		buy_entries.append({
			"btn": btn,
			"cost": cfg.coin_cost,
			"owned_lbl": owned_lbl,
			"cfg": cfg,
		})

	refresh_shop_state.call()

	var btn_ad := Button.new()
	btn_ad.custom_minimum_size = Vector2(0.0, 118.0 * s)
	btn_ad.add_theme_font_size_override("font_size", int(roundf(40.0 * s)))
	btn_ad.add_theme_constant_override("icon_max_width", int(roundf(48.0 * s)))
	btn_ad.text = tr("SHOP_FREE_AD")
	btn_ad.icon = COIN_TEX
	btn_ad.expand_icon = true
	UiTheme.style_glossy_cta(btn_ad, Color("#DB2777"), Color("#FBCFE8"), Color(0.92, 0.28, 0.62, 0.46), int(roundf(28.0 * s)))
	UiTheme.attach_press_bounce(btn_ad)
	btn_ad.pressed.connect(func() -> void:
		if btn_ad.disabled:
			return
		btn_ad.disabled = true
		EventBus.sfx_requested.emit("ui_click", 1.0)
		var unlock_ad_btn := func() -> void:
			if is_instance_valid(btn_ad):
				btn_ad.disabled = false
		AdManager.show_rewarded("shop_free_coins", func() -> void:
			unlock_ad_btn.call()
			SaveManager.add_coins(60)
			EventBus.sfx_requested.emit("coin", 1.0)
			if is_instance_valid(self):
				_refresh_ui()
			if is_instance_valid(bal_lbl):
				refresh_shop_state.call()
				bal_lbl.pivot_offset = bal_lbl.size * 0.5
				var tw_b: Tween = bal_lbl.create_tween()
				tw_b.tween_property(bal_lbl, "scale", Vector2(1.26, 1.26), 0.10).set_trans(Tween.TRANS_BACK)
				tw_b.tween_property(bal_lbl, "scale", Vector2.ONE, 0.15)
		, unlock_ad_btn)
	)
	footer.add_child(btn_ad)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0.0, 118.0 * s)
	close_btn.add_theme_font_size_override("font_size", int(roundf(42.0 * s)))
	close_btn.text = tr("UI_CLOSE")
	UiTheme.style_glossy_cta(close_btn, Color("#0284C7"), Color("#7DD3FC"), Color(0.14, 0.64, 0.96, 0.42), int(roundf(28.0 * s)))
	UiTheme.attach_press_bounce(close_btn)
	close_btn.pressed.connect(func() -> void:
		EventBus.sfx_requested.emit("ui_click", 1.0)
		popup.close_popup()
	)
	footer.add_child(close_btn)
