extends Control

const IC_BGM_ON: Texture2D = preload("res://assets/ui/ic_bgm_on.svg")
const IC_BGM_OFF: Texture2D = preload("res://assets/ui/ic_bgm_off.svg")
const IC_SND_ON: Texture2D = preload("res://assets/ui/ic_sound_on.svg")
const IC_SND_OFF: Texture2D = preload("res://assets/ui/ic_sound_off.svg")
const CLOUD_TEX: Texture2D = preload("res://assets/ui/cloud_puff.svg")

const COIN_TEX: Texture2D = preload("res://assets/sprites/icon_coin.png")
const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_island.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const BUBBLE_BLUE: Texture2D = preload("res://assets/sprites/bubble_blue.png")
const BUBBLE_PINK: Texture2D = preload("res://assets/sprites/bubble_pink.png")
const BUBBLE_YELLOW: Texture2D = preload("res://assets/sprites/bubble_yellow.png")

const ISLAND_CLASSIC: Texture2D = preload("res://assets/sprites/island_classic.png")
const ISLAND_TIMED: Texture2D = preload("res://assets/sprites/island_timed.png")
const ISLAND_BOSS: Texture2D = preload("res://assets/sprites/island_boss.png")
const ISLAND_BLITZ: Texture2D = preload("res://assets/sprites/island_blitz.png")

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
@onready var foliage_left: TextureRect = $FoliageLeft
@onready var foliage_right: TextureRect = $FoliageRight
@onready var popup_host: CanvasLayer = $PopupHost

var _time: float = 0.0
var _quest_dot: Control = null
var _logo_holder: Control = null
var _island_items: Array[Dictionary] = []
var _path_curve: Curve2D = Curve2D.new()
var _clouds: Array[Dictionary] = []
var _sparkles: Array[Dictionary] = []

func _ready() -> void:
	AdManager.show_banner()
	EventBus.banner_height_changed.connect(_adjust_for_banner)
	EventBus.coins_updated.connect(func(_c: int) -> void: _refresh_ui())
	EventBus.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_apply_adaptive_layout)

	sky_canvas.draw.connect(_draw_sky_and_path)
	_init_ambient_sky()
	_build_hero_logo()
	_build_mode_islands()
	_apply_theme()
	_apply_adaptive_layout()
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
	_logo_holder.set_anchors_preset(Control.PRESET_CENTER)
	_logo_holder.custom_minimum_size = Vector2(540.0, 118.0)
	_logo_holder.offset_left = -270.0
	_logo_holder.offset_right = 270.0
	_logo_holder.offset_top = -59.0
	_logo_holder.offset_bottom = 59.0
	_logo_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_logo.add_child(_logo_holder)

	# Soft radiant aura behind the title
	var glow := TextureRect.new()
	glow.texture = GLOW_TEX
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glow.modulate = Color(1.0, 0.88, 0.45, 0.52)
	glow.position = Vector2(40.0, -45.0)
	glow.size = Vector2(460.0, 200.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.add_child(glow)

	# Decorative glossy bubbles tucked beside the logo
	for b_def: Array in [
		[BUBBLE_BLUE, Vector2(34.0, 24.0), 46.0],
		[BUBBLE_PINK, Vector2(464.0, 16.0), 42.0],
		[BUBBLE_YELLOW, Vector2(490.0, 62.0), 30.0],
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

	# Bold chunky 3D-extruded title ("SKYPOP" only, zero unnecessary subtitle)
	var shadow_lbl := Label.new()
	shadow_lbl.text = "SKYPOP"
	shadow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shadow_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shadow_lbl.size = Vector2(540.0, 118.0)
	shadow_lbl.position = Vector2(0.0, 8.0)
	shadow_lbl.add_theme_font_size_override("font_size", 82)
	shadow_lbl.add_theme_color_override("font_color", Color("#0F172A"))
	shadow_lbl.add_theme_color_override("font_outline_color", Color("#0F172A"))
	shadow_lbl.add_theme_constant_override("outline_size", 18)
	shadow_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.add_child(shadow_lbl)

	var main_lbl := Label.new()
	main_lbl.text = "SKYPOP"
	main_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	main_lbl.size = Vector2(540.0, 118.0)
	main_lbl.add_theme_font_size_override("font_size", 82)
	main_lbl.add_theme_color_override("font_color", Color("#FEF08A"))
	main_lbl.add_theme_color_override("font_outline_color", Color("#0369A1"))
	main_lbl.add_theme_constant_override("outline_size", 14)
	main_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_holder.add_child(main_lbl)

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
			"id": "BLITZ",
			"title": "BLITZ",
			"tex": ISLAND_BLITZ,
			"size": 312.0,
			"glow": Color(1.0, 0.74, 0.24, 0.66),
			"pill_bg": Color("#C2410C"),
			"pill_border": Color("#FDE047"),
			"phase": 4.5,
			"callback": _on_blitz_pressed,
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

		# Compact glossy floating pill badge at the foot of the island (mode name + minimal stat only)
		var pill := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = d["pill_bg"] as Color
		sb.border_color = d["pill_border"] as Color
		sb.set_border_width_all(3)
		sb.border_width_bottom = 6
		sb.set_corner_radius_all(24)
		sb.content_margin_left = 18
		sb.content_margin_right = 18
		sb.content_margin_top = 6
		sb.content_margin_bottom = 8
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 4)
		pill.add_theme_stylebox_override("panel", sb)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.custom_minimum_size = Vector2(188.0, 50.0)
		pill.position = Vector2((sz - 188.0) * 0.5, sz - 24.0)
		holder.add_child(pill)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(row)

		var name_lbl := Label.new()
		name_lbl.text = str(d["title"])
		name_lbl.add_theme_font_size_override("font_size", 26)
		UiTheme.style_label(name_lbl, Color("#FFFFFF"))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(name_lbl)

		var stat_lbl := Label.new()
		stat_lbl.add_theme_font_size_override("font_size", 24)
		UiTheme.style_label(stat_lbl, Color("#FEF08A"))
		stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(stat_lbl)

		# Entrance pop-in animation
		holder.scale = Vector2(0.01, 0.01)
		var tw: Tween = create_tween()
		tw.tween_property(holder, "scale", Vector2.ONE, 0.36).set_delay(0.08 + float(idx) * 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		_island_items.append({
			"id": str(d["id"]),
			"holder": holder,
			"aura": aura,
			"spark": spark,
			"stat_lbl": stat_lbl,
			"size": sz,
			"phase": float(d["phase"]),
			"base_pos": Vector2.ZERO,
		})

func _bounce_and_launch(holder: Control, cb: Callable) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(holder, "scale", Vector2(0.90, 0.90), 0.06)
	tw.tween_property(holder, "scale", Vector2(1.07, 1.07), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(cb)

func _apply_theme() -> void:
	# Frosted glass coin pill (icon + number only, no "Coins:" text)
	var sb_coin := StyleBoxFlat.new()
	sb_coin.bg_color = Color(0.07, 0.13, 0.28, 0.78)
	sb_coin.border_color = Color("#FDE047")
	sb_coin.set_border_width_all(3)
	sb_coin.set_corner_radius_all(38)
	sb_coin.content_margin_left = 14
	sb_coin.content_margin_right = 22
	sb_coin.content_margin_top = 6
	sb_coin.content_margin_bottom = 6
	sb_coin.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb_coin.shadow_size = 10
	coin_pill.add_theme_stylebox_override("panel", sb_coin)
	coin_icon.texture = COIN_TEX
	UiTheme.style_label(coins_label, Color("#FEF08A"))

	# Sleek circular 3D icon-only top buttons (no redundant text)
	UiTheme.style_booster_orb(btn_quest, Color("#4C1D95"), Color("#E9D5FF"), Color(0.75, 0.42, 0.98, 0.45))
	UiTheme.style_booster_orb(btn_shop, Color("#9A3412"), Color("#FDE047"), Color(0.98, 0.64, 0.18, 0.48))
	btn_quest.text = ""
	btn_shop.text = ""
	btn_bgm.text = ""
	btn_sound.text = ""
	btn_quest.icon = STAR_TEX
	btn_shop.icon = CHEST_TEX
	for b: Button in [btn_quest, btn_shop, btn_bgm, btn_sound]:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		b.pivot_offset = Vector2(43.0, 43.0)

	# Small pulsing red/gold notification dot on Quest button when claimable
	_quest_dot = Panel.new()
	var sb_dot := StyleBoxFlat.new()
	sb_dot.bg_color = Color("#EF4444")
	sb_dot.border_color = Color("#FEF08A")
	sb_dot.set_border_width_all(3)
	sb_dot.set_corner_radius_all(12)
	_quest_dot.add_theme_stylebox_override("panel", sb_dot)
	_quest_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quest_dot.size = Vector2(24.0, 24.0)
	_quest_dot.position = Vector2(62.0, -2.0)
	_quest_dot.pivot_offset = Vector2(12.0, 12.0)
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

	top_hud.offset_top = layout.safe_top
	top_hud.offset_bottom = layout.safe_top + 88.0
	top_hud.offset_left = maxf(24.0, maxf(layout.safe_left + 16.0, layout.content_margin_x * 0.5))
	top_hud.offset_right = -maxf(24.0, maxf(layout.safe_right + 16.0, layout.content_margin_x * 0.5))

	hero_logo.offset_top = layout.safe_top + 96.0
	hero_logo.offset_bottom = layout.safe_top + 214.0

	var bot_foliage: float = layout.safe_bottom + banner_h
	foliage_left.offset_bottom = -bot_foliage + 20.0
	foliage_left.offset_top = -bot_foliage - 340.0
	foliage_right.offset_bottom = -bot_foliage + 20.0
	foliage_right.offset_top = -bot_foliage - 340.0

	# Arrange the 4 floating mode islands along a graceful S-curve from bottom-left up to top-right
	var top_y: float = hero_logo.offset_bottom + 145.0
	var bot_y: float = vp.y - (layout.safe_bottom + banner_h + 230.0)
	var span_y: float = maxf(680.0, bot_y - top_y)
	var spread_x: float = minf(225.0, vp.x * 0.215)
	var cx: float = vp.x * 0.5

	# Winding S-curve centers: Classic (bottom-left) -> Time (mid-right) -> Boss (upper-left) -> Blitz (top-right)
	var centers: Array[Vector2] = [
		Vector2(cx - spread_x * 0.92, top_y + span_y * 0.98),
		Vector2(cx + spread_x * 1.00, top_y + span_y * 0.64),
		Vector2(cx - spread_x * 1.00, top_y + span_y * 0.31),
		Vector2(cx + spread_x * 0.90, top_y + span_y * 0.00),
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
			holder.position = base_pos

	sky_canvas.queue_redraw()

func _process(delta: float) -> void:
	_time += delta

	# Gentle float on title & wind sway on corner botanicals
	if _logo_holder != null:
		_logo_holder.offset_top = -59.0 + sin(_time * 1.8) * 6.0
		_logo_holder.offset_bottom = 59.0 + sin(_time * 1.8) * 6.0
	foliage_left.rotation = sin(_time * 1.1) * 0.028
	foliage_right.rotation = sin(_time * 1.1 + 1.5) * 0.028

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
		while d < total_len:
			var p: Vector2 = _path_curve.sample_baked(d)
			var shimmer: float = 0.55 + 0.45 * sin(_time * 3.5 + d * 0.04)
			sky_canvas.draw_texture_rect(
				GLOW_TEX,
				Rect2(p - Vector2(20.0, 20.0), Vector2(40.0, 40.0)),
				false,
				Color(1.0, 0.94, 0.72, 0.48 * shimmer)
			)
			sky_canvas.draw_circle(p, 5.5, Color(1.0, 0.99, 0.92, 0.88 * shimmer))
			d += spacing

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
	btn_bgm.icon = IC_BGM_ON if bgm_on else IC_BGM_OFF
	btn_sound.icon = IC_SND_ON if snd_on else IC_SND_OFF
	UiTheme.style_booster_orb(
		btn_bgm,
		Color("#0369A1") if bgm_on else Color("#334155"),
		Color("#7DD3FC") if bgm_on else Color("#94A3B8"),
		Color(0.22, 0.74, 0.98, 0.42) if bgm_on else Color(0, 0, 0, 0.22)
	)
	UiTheme.style_booster_orb(
		btn_sound,
		Color("#047857") if snd_on else Color("#991B1B"),
		Color("#6EE7B7") if snd_on else Color("#FCA5A5"),
		Color(0.20, 0.88, 0.62, 0.42) if snd_on else Color(0.95, 0.28, 0.28, 0.35)
	)

	var lv: int = int(SaveManager.data.get("unlocked_level", 1))
	var t_lv: int = int(SaveManager.data.get("timed_best_stage", 1))
	var b_lv: int = int(SaveManager.data.get("boss_best_stage", 1))
	var blitz_best: int = int(SaveManager.data.get("blitz_high_score", 0))

	for item: Dictionary in _island_items:
		var lbl: Label = item["stat_lbl"] as Label
		match str(item["id"]):
			"CLASSIC":
				lbl.text = "%d" % lv
			"TIMED":
				lbl.text = "#%d" % t_lv
			"BOSS":
				lbl.text = "#%d" % b_lv
			"BLITZ":
				lbl.text = ("%d" % blitz_best) if blitz_best > 0 else "120s"

func _on_bgm_pressed() -> void:
	SaveManager.toggle_bgm()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_sound_pressed() -> void:
	SaveManager.toggle_all_sound()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_classic_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.go_to_level_map()

func _on_timed_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_timed_mode(int(SaveManager.data.get("timed_best_stage", 1)))

func _on_boss_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_boss_mode(int(SaveManager.data.get("boss_best_stage", 1)))

func _on_blitz_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_blitz_mode()

func _on_quest_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_open_daily_quests_popup()

func _on_shop_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_open_shop_popup()

func _open_daily_quests_popup() -> void:
	AdManager.hide_banner()
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.14, 0.58)
	popup_host.add_child(dim)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_host.add_child(center_wrap)

	var panel := PanelContainer.new()
	UiTheme.style_panel(panel)
	panel.custom_minimum_size = Vector2(layout.popup_width, 620.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	panel.add_child(vb)

	var title := Label.new()
	title.text = tr("QUEST_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	UiTheme.style_label(title, Color("#FEF08A"))
	vb.add_child(title)

	for q in SaveManager.data["daily_quests"].get("quests", []):
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 26)
		var q_title: String = tr(str(q.get("title_key", q.get("title", ""))))
		lbl.text = "%s (%d/%d)" % [q_title, int(q["progress"]), int(q["target"])]
		UiTheme.style_label(lbl)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(200, 68)
		btn.add_theme_font_size_override("font_size", 24)
		var qid := str(q["id"])
		if bool(q["claimed"]):
			btn.text = tr("QUEST_CLAIMED")
			btn.disabled = true
			UiTheme.style_button(btn, Color("#334155"), Color("#475569"), 16)
		elif int(q["progress"]) >= int(q["target"]):
			btn.text = tr("QUEST_CLAIM") % int(q["reward_coins"])
			UiTheme.style_button(btn, Color("#059669"), Color("#6EE7B7"), 16)
			btn.pressed.connect(func():
				if SaveManager.claim_quest(qid):
					EventBus.sfx_requested.emit("coin", 1.0)
					btn.text = tr("QUEST_CLAIMED")
					btn.disabled = true
					_refresh_ui()
			)
		else:
			btn.text = tr("QUEST_IN_PROGRESS")
			btn.disabled = true
			UiTheme.style_button(btn, Color("#334155"), Color("#475569"), 16)
		row.add_child(btn)
		vb.add_child(row)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 80)
	close_btn.add_theme_font_size_override("font_size", 30)
	close_btn.text = tr("UI_CLOSE")
	UiTheme.style_button(close_btn, Color("#0284C7"), Color("#7DD3FC"), 20)
	close_btn.pressed.connect(func():
		dim.queue_free()
		center_wrap.queue_free()
		AdManager.show_banner()
	)
	vb.add_child(close_btn)
	center_wrap.add_child(panel)
	UiTheme.animate_popup_enter(panel)

func _open_shop_popup() -> void:
	AdManager.hide_banner()
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.14, 0.58)
	popup_host.add_child(dim)

	var center_wrap := CenterContainer.new()
	center_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup_host.add_child(center_wrap)

	var panel := PanelContainer.new()
	UiTheme.style_panel(panel)
	panel.custom_minimum_size = Vector2(layout.popup_width, 680.0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var title := Label.new()
	title.text = tr("SHOP_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	UiTheme.style_label(title, Color("#FEF08A"))
	vb.add_child(title)

	var catalog: Array[PowerUpConfig] = GameManager.get_shop_powerups()
	for cfg: PowerUpConfig in catalog:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.text = tr(cfg.shop_desc_key) % SaveManager.get_item_count(cfg.id)
		UiTheme.style_label(lbl)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(210, 66)
		btn.add_theme_font_size_override("font_size", 24)
		btn.text = tr("SHOP_BUY") % cfg.coin_cost
		UiTheme.style_button(btn, Color("#D97706"), Color("#FDE047"), 16)
		btn.pressed.connect(func() -> void:
			if SaveManager.spend_coins(cfg.coin_cost):
				SaveManager.add_item(cfg.id, 1)
				EventBus.sfx_requested.emit("coin", 1.0)
				lbl.text = tr(cfg.shop_desc_key) % SaveManager.get_item_count(cfg.id)
				_refresh_ui()
		)
		row.add_child(btn)
		vb.add_child(row)

	var btn_ad := Button.new()
	btn_ad.custom_minimum_size = Vector2(0, 78)
	btn_ad.add_theme_font_size_override("font_size", 28)
	btn_ad.text = tr("SHOP_FREE_AD")
	UiTheme.style_button(btn_ad, Color("#DB2777"), Color("#F9A8D4"), 20)
	btn_ad.pressed.connect(func():
		AdManager.show_rewarded("shop_free_coins", func():
			SaveManager.add_coins(60)
			EventBus.sfx_requested.emit("coin", 1.0)
			_refresh_ui()
		)
	)
	vb.add_child(btn_ad)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 80)
	close_btn.add_theme_font_size_override("font_size", 30)
	close_btn.text = tr("UI_CLOSE")
	UiTheme.style_button(close_btn, Color("#0284C7"), Color("#7DD3FC"), 20)
	close_btn.pressed.connect(func():
		dim.queue_free()
		center_wrap.queue_free()
		AdManager.show_banner()
	)
	vb.add_child(close_btn)
	center_wrap.add_child(panel)
	UiTheme.animate_popup_enter(panel)
