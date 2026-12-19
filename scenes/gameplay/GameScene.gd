extends Node2D

var layout: ViewportAdapter = null
var pod_center: Vector2 = Vector2(540.0, 1522.0)
var shooter_pos: Vector2 = Vector2(540.0, 1488.0)
var next_pos: Vector2 = Vector2(540.0, 1564.0)
var queue_pos: Vector2 = Vector2(768.0, 1522.0)

const TARGET_FLIGHT_TIME: float = 0.52 # seconds from shooter_pos.y to layout.top_wall
const MIN_LAUNCH_SPEED: float = 1950.0
const MAX_LAUNCH_SPEED: float = 2900.0
const COIN_CONTINUE_COST: int = 180
const IC_BACK: Texture2D = preload("res://assets/ui/ic_back.svg")
const IC_BGM_ON: Texture2D = preload("res://assets/ui/ic_bgm_on.svg")
const IC_BGM_OFF: Texture2D = preload("res://assets/ui/ic_bgm_off.svg")
const IC_SND_ON: Texture2D = preload("res://assets/ui/ic_sound_on.svg")
const IC_SND_OFF: Texture2D = preload("res://assets/ui/ic_sound_off.svg")
const IC_AIM: Texture2D = preload("res://assets/ui/ic_aim.svg")

const BUBBLE_BOMB_TEX: Texture2D = preload("res://assets/sprites/bubble_bomb.png")
const BUBBLE_RAINBOW_TEX: Texture2D = preload("res://assets/sprites/bubble_rainbow.png")
const BUBBLE_FIRE_TEX: Texture2D = preload("res://assets/sprites/bubble_fire.png")
const BUBBLE_LIGHTNING_TEX: Texture2D = preload("res://assets/sprites/bubble_lightning.png")
const LAUNCHER_POD_TEX: Texture2D = preload("res://assets/sprites/launcher_pod.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const STAR_TEX: Texture2D = preload("res://assets/sprites/star_gold.png")
const COIN_TEX: Texture2D = preload("res://assets/sprites/icon_coin.png")
const CHEST_TEX: Texture2D = preload("res://assets/sprites/chest_island.png")

const LIGHTNING_SHADER: Shader = preload("res://shaders/lightning_glow.gdshader")

var grid: HexGrid = HexGrid.new()
var combo: ComboSystem = ComboSystem.new()
var powerup_registry: PowerUpRegistry = PowerUpRegistry.new()
var _temp_burn_cells: Array[Vector2i] = []
var level_cfg: LevelConfig = null
var available_colors: Array[String] = ["RED", "BLUE", "GREEN", "YELLOW"]
var game_mode: String = "CLASSIC"
var is_shape_mode: bool = false
var time_left: float = 90.0
var base_spin_speed: float = 0.0
var angular_velocity: float = 0.0
var spin_mode: String = "STEADY"
var shape_name: String = ""
const SKYFALL_DANGER_ROW: int = 10
const SKYFALL_FREEZE_BONUS_SEC: float = 2.0
const SKYFALL_FREEZE_COOLDOWN: float = 2.5
const TIMED_BONUS_CAP: float = 15.0

var skyfall_interval: float = 14.0
var skyfall_timer: float = 14.0
var _skyfall_last_warn_sec: int = -1
var _skyfall_freeze_tint_timer: float = 0.0
var _skyfall_freeze_cd: float = 0.0
var _timed_bonus_total: float = 0.0
var _fire_hit_boss_core: bool = false
var _fire_burned_total: int = 0
var boss_shift_timer: float = 10.0
var boss_shift_interval: float = 10.0
var boss_max_hp: int = 10
var boss_hp: int = 10
var speed_combo_level: int = 1
var speed_combo_timer: float = 0.0
const SPEED_COMBO_WINDOW: float = 6.0
var shots_left: int = 50
var shots_used: int = 0
var score: int = 0
var star_shot_limits: PackedInt32Array = PackedInt32Array([25, 35, 50])
var aim_line_active: bool = false
var current_color: String = "BLUE"
var next_color: String = "RED"
var queued_color: String = "GREEN"
var armed_special: String = ""

var _is_aiming: bool = false
var _aim_touch_index: int = -1
var _is_swapping: bool = false
var _is_skyfall_shifting: bool = false
var _cached_audio_key: String = ""
var _cached_booster_key: String = ""
var _aim_dir: Vector2 = Vector2.UP
var _aim_points: PackedVector2Array = PackedVector2Array()
var _aim_target_world: Vector2 = Vector2.ZERO
var _has_aim_target: bool = false
var _flying_bubble: Bubble = null
var _flying_vel: Vector2 = Vector2.ZERO
var _flight_trail: Array[Dictionary] = []
var _trail_timer: float = 0.0
var _game_over: bool = false
var _elapsed_time: float = 0.0
var _visual_time: float = 0.0
var _pod_recoil: float = 0.0
var _muzzle_flash: float = 0.0
var _shake_intensity: float = 0.0
var _badge_labels: Dictionary = {}
var _pod_canvas: Node2D = null
var _aim_canvas: Node2D = null
var _aim_canvas_was_active: bool = false
var _reload_tween: Tween = null
var _star_meter_panel: PanelContainer = null
var _star_meter_icons: Array[TextureRect] = []
var _last_live_stars: int = 3

var _time_combo_panel: PanelContainer = null
var _time_combo_bar: ProgressBar = null

var _boss_hp_panel: PanelContainer = null
var _boss_hp_bar: ProgressBar = null
var _boss_wave_rings: Array[Dictionary] = []

var _skyfall_drop_panel: PanelContainer = null
var _skyfall_drop_bar: ProgressBar = null
var _star_meter_bar: ProgressBar = null
var _skyfall_drop_fill_sb: StyleBoxTexture = null

var _guide_banner: BoosterGuideBanner = null
var _guide_booster_id: String = ""
var _booster_ad_pending: bool = false
var _active_hint: Dictionary = {}
var _preview_cache_key: String = ""
var _preview_direct: Array[Vector2i] = []
var _preview_drops: Array[Vector2i] = []
var _preview_total: int = 0

# Cached Node References
@onready var bubble_pool: BubblePool = $BubblePool
@onready var board_pivot: Node2D = $BoardPivot
@onready var fx_layer: Node2D = $FxLayer
@onready var current_bubble_preview: Bubble = $ShooterLayer/CurrentPreview
@onready var next_bubble_preview: Bubble = $ShooterLayer/NextPreview
@onready var queue_bubble_preview: Bubble = $ShooterLayer/QueuePreview
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var top_cloud_bank: CloudBankHeader = $HudLayer/TopCloudBank
@onready var top_bar: Control = $HudLayer/TopBar
@onready var btn_back: Button = $HudLayer/TopBar/BtnBack
@onready var level_label: ArchedCartoonLabel = $HudLayer/TopBar/LevelLabel
@onready var score_label: ArchedCartoonLabel = $HudLayer/TopBar/ScoreLabel
@onready var shots_label: ArchedCartoonLabel = $HudLayer/TopBar/ShotsLabel
@onready var btn_bgm: Button = $HudLayer/TopBar/AudioColumn/BtnBgm
@onready var btn_sound: Button = $HudLayer/TopBar/AudioColumn/BtnSound
@onready var combo_label: Label = $HudLayer/ComboLabel
@onready var bottom_dock: PanelContainer = $HudLayer/BottomDock
@onready var bottom_panel: HBoxContainer = $HudLayer/BottomDock/BottomPowerups
@onready var btn_bomb: Button = $HudLayer/BottomDock/BottomPowerups/BtnBomb
@onready var btn_rainbow: Button = $HudLayer/BottomDock/BottomPowerups/BtnRainbow
@onready var btn_fire: Button = $HudLayer/BottomDock/BottomPowerups/BtnFire
@onready var btn_lightning: Button = $HudLayer/BottomDock/BottomPowerups/BtnLightning
@onready var btn_aim: Button = $HudLayer/BottomDock/BottomPowerups/BtnAim
@onready var popup_layer: CanvasLayer = $PopupLayer
var _booster_btn_pairs: Array = []
var _last_displayed_sec: int = -1

func _ready() -> void:
	_booster_btn_pairs = [[btn_bomb, "BOMB"], [btn_rainbow, "RAINBOW"], [btn_fire, "FIRE"], [btn_lightning, "LIGHTNING"]]
	AdManager.show_banner()
	EventBus.banner_height_changed.connect(_adjust_for_banner)
	EventBus.settings_changed.connect(_refresh_audio_buttons)
	EventBus.inventory_updated.connect(_refresh_powerup_buttons)
	get_viewport().size_changed.connect(_apply_adaptive_layout)

	# Dedicated Z-ordered drawing layers above GameplayBackdrop
	board_pivot.z_index = 1
	_pod_canvas = Node2D.new()
	_pod_canvas.z_index = 18
	_pod_canvas.draw.connect(_draw_pod_and_trail)
	add_child(_pod_canvas)

	if has_node("ShooterLayer"):
		($ShooterLayer as Node2D).z_index = 20

	_aim_canvas = Node2D.new()
	_aim_canvas.z_index = 36
	_aim_canvas.draw.connect(_draw_aim_and_flash)
	add_child(_aim_canvas)

	fx_layer.z_index = 40

	_build_star_meter_hud()
	_build_mode_specific_huds()
	_apply_ui_theme()
	layout = ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		AdManager.get_banner_safe_height()
	)
	_load_current_level()
	_apply_adaptive_layout()
	_refresh_hud()

func _exit_tree() -> void:
	SaveManager.flush_if_dirty()
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_adaptive_layout):
		vp.size_changed.disconnect(_apply_adaptive_layout)
	if EventBus.banner_height_changed.is_connected(_adjust_for_banner):
		EventBus.banner_height_changed.disconnect(_adjust_for_banner)
	if EventBus.settings_changed.is_connected(_refresh_audio_buttons):
		EventBus.settings_changed.disconnect(_refresh_audio_buttons)
	if EventBus.inventory_updated.is_connected(_refresh_powerup_buttons):
		EventBus.inventory_updated.disconnect(_refresh_powerup_buttons)

func _build_star_meter_hud() -> void:
	_star_meter_panel = PanelContainer.new()
	UiTheme.style_hud_bar_panel(_star_meter_panel)
	_star_meter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_meter_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_star_meter_panel.add_child(hb)

	var bar_holder := Control.new()
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_holder.custom_minimum_size = Vector2(220.0, 38.0)
	hb.add_child(bar_holder)

	_star_meter_bar = ProgressBar.new()
	_star_meter_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_star_meter_bar.offset_top = 5.0
	_star_meter_bar.offset_bottom = -5.0
	_star_meter_bar.max_value = 100.0
	_star_meter_bar.value = 100.0
	UiTheme.style_progress_bar(_star_meter_bar, Color("#EC4899"), Color("#082F49"), 14)
	bar_holder.add_child(_star_meter_bar)

	_star_meter_icons.clear()
	var star_anchors: Array[float] = [0.28, 0.62, 0.94]
	for i: int in range(3):
		var icon := TextureRect.new()
		icon.texture = STAR_TEX
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.anchor_left = star_anchors[i]
		icon.anchor_right = star_anchors[i]
		icon.anchor_top = 0.5
		icon.anchor_bottom = 0.5
		icon.offset_left = -19.0
		icon.offset_right = 19.0
		icon.offset_top = -19.0
		icon.offset_bottom = 19.0
		icon.pivot_offset = Vector2(19.0, 19.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_holder.add_child(icon)
		_star_meter_icons.append(icon)

	hud_layer.add_child(_star_meter_panel)

func _build_mode_specific_huds() -> void:
	# 1. TIME RUSH: Sky-Framed Striped Speed Combo Bar (clean bar, no text)
	_time_combo_panel = PanelContainer.new()
	UiTheme.style_hud_bar_panel(_time_combo_panel)
	_time_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_combo_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_time_combo_panel.visible = false

	_time_combo_bar = ProgressBar.new()
	_time_combo_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_combo_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time_combo_bar.custom_minimum_size = Vector2(0.0, 32.0)
	_time_combo_bar.max_value = SPEED_COMBO_WINDOW
	_time_combo_bar.value = 0.0
	UiTheme.style_progress_bar(_time_combo_bar, Color("#14B8A6"), Color("#082F49"), 16)
	_time_combo_panel.add_child(_time_combo_bar)
	hud_layer.add_child(_time_combo_panel)

	# 2. BOSS CORE: Sky-Framed Striped Boss HP Bar (clean bar, no text)
	_boss_hp_panel = PanelContainer.new()
	UiTheme.style_hud_bar_panel(_boss_hp_panel)
	_boss_hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_hp_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_hp_panel.visible = false

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_boss_hp_bar.custom_minimum_size = Vector2(0.0, 34.0)
	_boss_hp_bar.max_value = 10.0
	_boss_hp_bar.value = 10.0
	UiTheme.style_progress_bar(_boss_hp_bar, Color("#F43F5E"), Color("#082F49"), 17)
	_boss_hp_panel.add_child(_boss_hp_bar)
	hud_layer.add_child(_boss_hp_panel)

	# 3. SKY FALL: Sky-Framed Striped Arctic Drop Gauge Progress Bar (clean bar, no text)
	_skyfall_drop_panel = PanelContainer.new()
	UiTheme.style_hud_bar_panel(_skyfall_drop_panel)
	_skyfall_drop_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skyfall_drop_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_skyfall_drop_panel.visible = false

	_skyfall_drop_bar = ProgressBar.new()
	_skyfall_drop_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skyfall_drop_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skyfall_drop_bar.custom_minimum_size = Vector2(0.0, 32.0)
	_skyfall_drop_bar.max_value = 14.0
	_skyfall_drop_bar.value = 14.0
	UiTheme.style_progress_bar(_skyfall_drop_bar, Color("#FFFFFF"), Color("#082F49"), 16)
	_skyfall_drop_fill_sb = _skyfall_drop_bar.get_theme_stylebox("fill") as StyleBoxTexture
	if _skyfall_drop_fill_sb != null:
		_skyfall_drop_fill_sb.modulate_color = Color("#38BDF8")
	_skyfall_drop_panel.add_child(_skyfall_drop_bar)
	hud_layer.add_child(_skyfall_drop_panel)

func _attach_badge(btn: Button, key: String) -> void:
	var badge := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0F172A")
	sb.border_color = Color("#7DD3FC")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	badge.add_theme_stylebox_override("panel", sb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -38.0
	badge.offset_top = -34.0
	badge.offset_right = 4.0
	badge.offset_bottom = 4.0

	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 20)
	UiTheme.style_game_text(lbl, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 5, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 2))
	badge.add_child(lbl)
	btn.add_child(badge)
	_badge_labels[key] = lbl

func _apply_ui_theme() -> void:
	UiTheme.style_play_orb(btn_back, true, 26)
	btn_back.text = ""
	btn_back.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_back.expand_icon = true
	btn_back.pivot_offset = Vector2(64.0, 64.0)
	btn_bgm.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_bgm.expand_icon = true
	btn_sound.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_sound.expand_icon = true
	btn_bgm.pivot_offset = Vector2(58.0, 58.0)
	btn_sound.pivot_offset = Vector2(58.0, 58.0)
	UiTheme.attach_press_bounce(btn_back)
	UiTheme.attach_press_bounce(btn_bgm)
	UiTheme.attach_press_bounce(btn_sound)
	UiTheme.style_game_text(combo_label, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 9, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 4))
	UiTheme.style_frosted_dock(bottom_dock)

	UiTheme.style_booster_orb(btn_bomb, Color("#121D35"), Color("#7DD3FC"), Color(0.22, 0.74, 0.98, 0.45))
	UiTheme.style_booster_orb(btn_rainbow, Color("#2E1065"), Color("#F9A8D4"), Color(0.92, 0.42, 0.92, 0.45))
	UiTheme.style_booster_orb(btn_fire, Color("#431407"), Color("#FDBA74"), Color(0.98, 0.52, 0.16, 0.48))
	UiTheme.style_booster_orb(btn_lightning, Color("#172554"), Color("#FEF08A"), Color(0.98, 0.86, 0.25, 0.48))
	UiTheme.style_booster_orb(btn_aim, Color("#064E3B"), Color("#6EE7B7"), Color(0.20, 0.88, 0.62, 0.45))
	for st_name: String in ["normal", "hover", "pressed", "disabled"]:
		var sb_aim := btn_aim.get_theme_stylebox(st_name) as StyleBoxFlat
		if sb_aim != null:
			sb_aim.content_margin_left = 18
			sb_aim.content_margin_right = 18
			sb_aim.content_margin_top = 18
			sb_aim.content_margin_bottom = 18

	btn_back.icon = IC_BACK
	btn_back.expand_icon = true
	btn_bgm.expand_icon = true
	btn_sound.expand_icon = true

	var booster_defs: Array = [
		[btn_bomb, BUBBLE_BOMB_TEX, "bomb"],
		[btn_rainbow, BUBBLE_RAINBOW_TEX, "rainbow"],
		[btn_fire, BUBBLE_FIRE_TEX, "fire"],
		[btn_lightning, BUBBLE_LIGHTNING_TEX, "lightning"],
		[btn_aim, IC_AIM, "aim_line"],
	]
	for item: Array in booster_defs:
		var b: Button = item[0] as Button
		b.text = ""
		b.icon = item[1] as Texture2D
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		b.pivot_offset = Vector2(57.0, 57.0)
		_attach_badge(b, str(item[2]))

func _adjust_for_banner(_banner_h: int) -> void:
	if popup_layer != null and popup_layer.get_child_count() > 0:
		return
	_apply_adaptive_layout()

func _apply_adaptive_layout() -> void:
	layout = ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		AdManager.get_banner_safe_height()
	)
	var top_margin_l: float = maxf(20.0, maxf(layout.safe_left + 14.0, layout.content_margin_x * 0.5))
	var top_margin_r: float = maxf(20.0, maxf(layout.safe_right + 14.0, layout.content_margin_x * 0.5))
	var hud_w: float = maxf(320.0, layout.viewport_size.x - top_margin_l - top_margin_r)
	var hud_s: float = clampf(hud_w / 1024.0, 0.56, 1.12)
	var back_sz: float = clampf(floorf(116.0 * hud_s), 72.0, 122.0)
	var aud_sz: float = clampf(floorf(78.0 * hud_s), 60.0, 84.0)
	var top_sep: int = maxi(6, int(roundf(10.0 * hud_s)))
	var aud_sep: int = maxi(6, int(roundf(8.0 * hud_s)))
	var top_h: float = maxf(back_sz, aud_sz * 2.0 + float(aud_sep)) + 4.0

	btn_back.custom_minimum_size = Vector2(back_sz, back_sz)
	btn_back.pivot_offset = Vector2(back_sz * 0.5, back_sz * 0.5)
	btn_bgm.custom_minimum_size = Vector2(aud_sz, aud_sz)
	btn_bgm.pivot_offset = Vector2(aud_sz * 0.5, aud_sz * 0.5)
	btn_bgm.size_flags_horizontal = Control.SIZE_SHRINK_END
	btn_sound.custom_minimum_size = Vector2(aud_sz, aud_sz)
	btn_sound.pivot_offset = Vector2(aud_sz * 0.5, aud_sz * 0.5)
	btn_sound.size_flags_horizontal = Control.SIZE_SHRINK_END
	UiTheme.style_play_orb(btn_back, true, maxi(14, int(roundf(back_sz * 0.20))))
	UiTheme.style_play_orb(btn_bgm, SaveManager.is_bgm_enabled(), maxi(10, int(roundf(aud_sz * 0.20))))
	UiTheme.style_play_orb(btn_sound, SaveManager.is_sound_enabled(), maxi(10, int(roundf(aud_sz * 0.20))))
	top_bar.add_theme_constant_override("separation", top_sep)
	var aud_box: BoxContainer = btn_bgm.get_parent() as BoxContainer
	if aud_box != null:
		aud_box.add_theme_constant_override("separation", aud_sep)
		# Match BtnBack width so the 3 center HUD labels sit dead-center horizontally
		aud_box.custom_minimum_size = Vector2(back_sz, aud_sz * 2.0 + float(aud_sep))
	for hud_lbl: ArchedCartoonLabel in [level_label, score_label, shots_label]:
		if hud_lbl != null:
			hud_lbl.custom_minimum_size = Vector2(0.0, top_h)
			hud_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hud_lbl.size_flags_vertical = Control.SIZE_FILL

	top_cloud_bank.offset_top = 0.0
	top_cloud_bank.offset_bottom = layout.safe_top + top_h + 26.0
	top_cloud_bank.offset_left = 0.0
	top_cloud_bank.offset_right = 0.0
	top_bar.offset_top = layout.safe_top
	top_bar.offset_bottom = layout.safe_top + top_h
	top_bar.offset_left = top_margin_l
	top_bar.offset_right = -top_margin_r
	var bar_top_y: float = layout.safe_top + top_h + 14.0
	var combo_top: float = bar_top_y + 58.0
	combo_label.offset_top = combo_top
	combo_label.offset_bottom = combo_top + 48.0
	if _star_meter_panel != null:
		var meter_w: float = minf(560.0, layout.viewport_size.x - 120.0)
		var meter_margin: float = (layout.viewport_size.x - meter_w) * 0.5
		_star_meter_panel.offset_top = bar_top_y
		_star_meter_panel.offset_bottom = bar_top_y + 46.0
		_star_meter_panel.offset_left = meter_margin
		_star_meter_panel.offset_right = -meter_margin
	if _time_combo_panel != null:
		var tw_w: float = minf(680.0, layout.viewport_size.x - 96.0)
		var tw_m: float = (layout.viewport_size.x - tw_w) * 0.5
		_time_combo_panel.offset_top = bar_top_y
		_time_combo_panel.offset_bottom = bar_top_y + 50.0
		_time_combo_panel.offset_left = tw_m
		_time_combo_panel.offset_right = -tw_m
	if _boss_hp_panel != null:
		var bh_w: float = minf(760.0, layout.viewport_size.x - 72.0)
		var bh_m: float = (layout.viewport_size.x - bh_w) * 0.5
		_boss_hp_panel.offset_top = bar_top_y
		_boss_hp_panel.offset_bottom = bar_top_y + 56.0
		_boss_hp_panel.offset_left = bh_m
		_boss_hp_panel.offset_right = -bh_m
		_boss_hp_panel.pivot_offset = Vector2(bh_w * 0.5, 28.0)
	if _skyfall_drop_panel != null:
		var sf_w: float = minf(680.0, layout.viewport_size.x - 96.0)
		var sf_m: float = (layout.viewport_size.x - sf_w) * 0.5
		_skyfall_drop_panel.offset_top = bar_top_y
		_skyfall_drop_panel.offset_bottom = bar_top_y + 50.0
		_skyfall_drop_panel.offset_left = sf_m
		_skyfall_drop_panel.offset_right = -sf_m
		_skyfall_drop_panel.pivot_offset = Vector2(sf_w * 0.5, 25.0)

	var pad_bot: float = layout.safe_bottom + float(AdManager.get_banner_safe_height()) + 18.0
	var dock_h: float = 142.0
	var dock_w: float = minf(740.0, layout.viewport_size.x - 40.0)
	var dock_margin: float = (layout.viewport_size.x - dock_w) * 0.5
	bottom_dock.offset_bottom = -pad_bot
	bottom_dock.offset_top = -pad_bot - dock_h
	bottom_dock.offset_left = dock_margin
	bottom_dock.offset_right = -dock_margin

	# Position metallic dual-bubble launcher pod cleanly right above the frosted booster dock
	var dock_top_y: float = layout.viewport_size.y - pad_bot - dock_h
	var pod_y: float = minf(layout.shooter_pos.y + 8.0, dock_top_y - 122.0)
	pod_center = Vector2(layout.center_x, pod_y)
	shooter_pos = pod_center + Vector2(0.0, -34.0)
	next_pos = pod_center + Vector2(0.0, 42.0)
	queue_pos = pod_center + Vector2(228.0, 0.0)

	if is_shape_mode:
		board_pivot.position = layout.shape_center
	else:
		grid.local_origin = Vector2(layout.grid_origin_x, layout.top_wall)
		for cell: Vector2i in grid.cells.keys():
			var b: Bubble = grid.cells[cell] as Bubble
			b.position = grid.cell_to_local(cell)
	if _guide_banner != null and is_instance_valid(_guide_banner):
		_guide_banner.update_layout(layout, _get_guide_banner_bottom_y())
	if not _is_swapping:
		_update_shooter_previews()
	_redraw_overlays()

func _get_guide_banner_bottom_y() -> float:
	if layout == null:
		return pod_center.y - 110.0
	var pad_bot: float = layout.safe_bottom + float(AdManager.get_banner_safe_height()) + 18.0
	var dock_top_y: float = layout.viewport_size.y - pad_bot - 142.0
	return minf(pod_center.y - 110.0, dock_top_y - 16.0)

func _load_current_level() -> void:
	level_cfg = GameManager.current_level_config
	if level_cfg == null:
		level_cfg = GameManager.build_classic_level(GameManager.current_level_id)
		GameManager.current_level_config = level_cfg

	game_mode = level_cfg.mode
	is_shape_mode = game_mode in ["TIMED", "BOSS"]
	star_shot_limits = level_cfg.star_shot_limits
	shots_used = 0
	_last_live_stars = 3
	_timed_bonus_total = 0.0
	_skyfall_freeze_cd = 0.0
	_fire_hit_boss_core = false
	_fire_burned_total = 0
	_is_skyfall_shifting = false
	_cached_audio_key = ""
	_cached_booster_key = ""
	combo.reset()
	grid.row_parity_offset = 0
	available_colors.clear()
	for c: String in level_cfg.available_colors:
		available_colors.append(c)

	if is_shape_mode:
		grid.anchor_mode = "CORE"
		grid.core_cell = ShapeGenerator.CENTER_CELL
		grid.core_anchor_radius = 2 if game_mode == "BOSS" else 1
		board_pivot.position = layout.shape_center
		board_pivot.rotation = 0.0
		board_pivot.scale = Vector2.ONE
		grid.local_origin = Vector2.ZERO
		grid.local_origin = -grid.cell_to_local(ShapeGenerator.CENTER_CELL)
		time_left = level_cfg.time_limit
		base_spin_speed = level_cfg.spin_speed
		angular_velocity = base_spin_speed
		spin_mode = level_cfg.spin_mode
		boss_shift_interval = level_cfg.boss_shift_interval
		boss_shift_timer = boss_shift_interval
		boss_max_hp = level_cfg.boss_max_hp
		boss_hp = boss_max_hp
		speed_combo_level = 1
		speed_combo_timer = 0.0
		shots_left = 999
		var stage_seed: int = GameManager.timed_stage_id if game_mode == "TIMED" else GameManager.boss_stage_id
		_spawn_shape_wave(level_cfg.shape_name, stage_seed)
	else:
		grid.anchor_mode = "TOP"
		grid.core_anchor_radius = 1
		board_pivot.position = Vector2.ZERO
		board_pivot.rotation = 0.0
		board_pivot.scale = Vector2.ONE
		grid.local_origin = Vector2(layout.grid_origin_x, layout.top_wall)
		if game_mode == "SKY_FALL":
			skyfall_interval = maxf(6.5, level_cfg.skyfall_interval)
			skyfall_timer = skyfall_interval
			_skyfall_last_warn_sec = -1
			_skyfall_freeze_tint_timer = 0.0
			shots_left = 999
		else:
			shots_left = level_cfg.shots_limit
		for r: int in range(level_cfg.grid_rows.size()):
			var row_arr: Array = level_cfg.grid_rows[r]
			for c: int in range(mini(row_arr.size(), HexGrid.max_cols(r, grid.row_parity_offset))):
				var token: String = str(row_arr[c])
				if token.is_empty() or token == ".":
					continue
				var obs: String = ""
				var col: String = token
				if token == "STONE":
					obs = "STONE"
				elif token.begins_with("ICE_"):
					obs = "ICE"
					col = token.substr(4)
				elif token.begins_with("LOCK_"):
					obs = "LOCKED"
					col = token.substr(5)
				var nb: Bubble = _spawn_grid_bubble(Vector2i(c, r), col, obs)
				# Staggered pop-in cascade when level starts
				nb.play_spawn_pop_in(float(r) * 0.032 + float(c) * 0.010, 0.24)

	current_color = _pick_next_color()
	next_color = _pick_next_color()
	queued_color = _pick_next_color()
	_update_shooter_previews()

func _spawn_shape_wave(p_shape: String, stage_seed: int) -> void:
	for b: Bubble in grid.cells.values():
		bubble_pool.release(b)
	grid.cells.clear()
	shape_name = p_shape
	var items: Array[Dictionary]
	if game_mode == "BOSS":
		items = ShapeGenerator.generate_boss_shape_cells(shape_name, available_colors, stage_seed)
	else:
		items = ShapeGenerator.generate_shape_cells(shape_name, available_colors, stage_seed)
	var idx: int = 0
	for item: Dictionary in items:
		var col: String = str(item["color"])
		var obs: String = str(item["obstacle"])
		if obs == "CORE" and game_mode == "BOSS":
			col = available_colors[randi() % available_colors.size()]
		var nb: Bubble = _spawn_grid_bubble(item["cell"] as Vector2i, col, obs)
		if obs == "CORE" and game_mode == "BOSS":
			nb.is_boss_core = true
			nb.boss_countdown_ratio = 1.0
			nb.setup(col, "CORE", "")
		nb.play_spawn_pop_in(float(idx) * 0.008, 0.22)
		idx += 1

func _spawn_grid_bubble(cell: Vector2i, col: String, obs: String = "") -> Bubble:
	var b: Bubble = bubble_pool.acquire(board_pivot)
	b.position = grid.cell_to_local(cell)
	b.grid_cell = cell
	b.setup(col, obs, "")
	grid.cells[cell] = b
	return b

func _get_valid_shooter_colors() -> Array[String]:
	var rem: Array[String] = grid.get_remaining_colors()
	if game_mode == "BOSS" and grid.cells.has(grid.core_cell):
		var core_b: Bubble = grid.cells[grid.core_cell] as Bubble
		if not core_b.color_id.is_empty() and not rem.has(core_b.color_id):
			rem.append(core_b.color_id)
	if rem.is_empty():
		return available_colors.duplicate()
	return rem

func _pick_next_color() -> String:
	if game_mode == "BOSS" and grid.cells.has(grid.core_cell):
		var core_b: Bubble = grid.cells[grid.core_cell] as Bubble
		if not core_b.color_id.is_empty() and randf() < 0.30:
			return core_b.color_id
	var rem: Array[String] = _get_valid_shooter_colors()
	return rem[randi() % rem.size()]

func _refresh_dead_shooter_colors() -> void:
	if game_mode != "BOSS" and grid.non_core_count() == 0:
		return
	var valid: Array[String] = _get_valid_shooter_colors()
	if valid.is_empty():
		return
	var prev_current: String = current_color
	var changed: bool = false
	if valid.size() == 1:
		var only_color: String = valid[0]
		if current_color != only_color:
			current_color = only_color
			changed = true
		if next_color != only_color:
			next_color = only_color
			changed = true
		if queued_color != only_color:
			queued_color = only_color
			changed = true
	else:
		if not valid.has(current_color):
			current_color = _pick_next_color()
			changed = true
		if not valid.has(next_color):
			next_color = _pick_next_color()
			changed = true
		if not valid.has(queued_color):
			queued_color = _pick_next_color()
			changed = true
	if changed:
		_sync_shooter_preview_colors()
		if current_color != prev_current and armed_special.is_empty() and not _is_swapping:
			current_bubble_preview.play_snap_bounce(Vector2(0.94, 0.94))

func _sync_shooter_preview_colors() -> void:
	var s_cur: Vector2 = current_bubble_preview.scale
	var s_next: Vector2 = next_bubble_preview.scale
	var s_queue: Vector2 = queue_bubble_preview.scale
	current_bubble_preview.setup(current_color, "", armed_special)
	next_bubble_preview.setup(next_color, "", "")
	queue_bubble_preview.setup(queued_color, "", "")
	current_bubble_preview.z_index = 4
	next_bubble_preview.z_index = 1
	queue_bubble_preview.z_index = 1
	current_bubble_preview.scale = s_cur
	next_bubble_preview.scale = s_next
	queue_bubble_preview.scale = s_queue

func _update_shooter_previews() -> void:
	if _reload_tween != null and _reload_tween.is_valid():
		_reload_tween.kill()
	current_bubble_preview.position = shooter_pos
	next_bubble_preview.position = next_pos
	queue_bubble_preview.position = queue_pos
	_sync_shooter_preview_colors()
	current_bubble_preview.scale = Vector2(0.94, 0.94)
	next_bubble_preview.scale = Vector2(0.76, 0.76)
	queue_bubble_preview.scale = Vector2(0.72, 0.72)

func _unhandled_input(event: InputEvent) -> void:
	if _game_over or _flying_bubble != null or _is_swapping or _is_skyfall_shifting:
		return
	if popup_layer != null and popup_layer.get_child_count() > 0:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			# Ignore secondary fingers while an aim gesture is already active
			if _aim_touch_index != -1:
				return
			# Tap anywhere on the circular launcher pod to swap top & bottom bubbles
			if touch.position.distance_to(pod_center) < 104.0:
				_swap_bubbles()
				return
			if touch.position.y < pod_center.y - 36.0 and touch.position.y > layout.top_wall - 40.0:
				_dismiss_guide_and_hint(true)
				_aim_touch_index = touch.index
				_is_aiming = true
				_update_aim(touch.position)
		elif _is_aiming and touch.index == _aim_touch_index:
			_aim_touch_index = -1
			_is_aiming = false
			if touch.position.y >= pod_center.y - 20.0:
				_aim_points.clear()
				_has_aim_target = false
				_clear_blast_preview()
				_redraw_overlays()
			else:
				_fire_bubble()
	elif event is InputEventScreenDrag and _is_aiming:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _aim_touch_index:
			_update_aim(drag.position)

func _find_closest_hit_cell(world_pos: Vector2, hit_radius: float = AimCalculator.HIT_RADIUS) -> Vector2i:
	var eff_r: float = hit_radius * board_pivot.scale.x
	var best_cell := Vector2i(-999, -999)
	var best_d2: float = eff_r * eff_r
	var boss_r: float = AimCalculator.BOSS_HIT_RADIUS * board_pivot.scale.x
	var boss_r2: float = boss_r * boss_r
	var hit_boss_core: bool = false
	for cell: Vector2i in grid.cells.keys():
		var b_ref: Bubble = grid.cells[cell] as Bubble
		var cw: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
		var d2: float = world_pos.distance_squared_to(cw)
		if b_ref.obstacle_type == "CORE" and b_ref.is_boss_core:
			if d2 <= boss_r2:
				hit_boss_core = true
		elif d2 <= best_d2:
			best_d2 = d2
			best_cell = cell
	# Armor bubbles always intercept first; once pierced, direct hit lands on the giant Boss Core!
	if best_cell.x != -999:
		return best_cell
	if hit_boss_core:
		return grid.core_cell
	return Vector2i(-999, -999)

func _clear_blast_preview() -> void:
	_preview_cache_key = ""
	_preview_direct.clear()
	_preview_drops.clear()
	_preview_total = 0

func _dismiss_guide_and_hint(mark_seen: bool) -> void:
	if mark_seen and not _guide_booster_id.is_empty():
		SaveManager.mark_booster_guide_seen(_guide_booster_id)
	_guide_booster_id = ""
	_active_hint.clear()
	if _guide_banner != null and is_instance_valid(_guide_banner):
		_guide_banner.dismiss_banner(false)
	_guide_banner = null

func _refresh_live_blast_preview(snap_cell: Vector2i, has_impact: bool) -> void:
	if armed_special.is_empty() or _aim_points.size() < 2:
		_clear_blast_preview()
		return
	var rot_bucket: int = int(roundf(board_pivot.rotation * 40.0)) if is_shape_mode else 0
	var key: String
	if armed_special == "FIRE":
		var ang_q: int = int(roundf(rad_to_deg(_aim_dir.angle()) / 1.5))
		key = "FIRE:%d:%d:%d" % [ang_q, grid.cells.size(), rot_bucket]
	else:
		key = "%s:%d:%d:%d:%d" % [armed_special, snap_cell.x, snap_cell.y, grid.cells.size(), rot_bucket]
	if key == _preview_cache_key:
		return
	_preview_cache_key = key
	var prev: Dictionary = PowerUpPreviewer.compute_preview(
		armed_special,
		_aim_points,
		snap_cell,
		has_impact,
		grid,
		board_pivot,
		powerup_registry
	)
	_preview_direct = prev["direct"]
	_preview_drops = prev["drops"]
	_preview_total = int(prev["total"])

func _update_aim(target_pos: Vector2) -> void:
	var dir: Vector2 = (target_pos - shooter_pos).normalized()
	if dir.y > -0.21:
		dir.y = -0.21
		dir = dir.normalized()
	_aim_dir = dir
	var bounces: int = 3 if aim_line_active else 1
	var is_fire: bool = (armed_special == "FIRE")
	_aim_points = AimCalculator.compute_trajectory(shooter_pos, _aim_dir, grid, board_pivot, layout.left_wall, layout.right_wall, layout.top_wall, bounces, is_fire)
	if _aim_points.size() >= 2:
		var end_world: Vector2 = _aim_points[_aim_points.size() - 1]
		if is_fire:
			_refresh_live_blast_preview(Vector2i(-999, -999), true)
			if not _preview_direct.is_empty():
				_aim_target_world = board_pivot.to_global(grid.cell_to_local(_preview_direct[_preview_direct.size() / 2]))
			else:
				_aim_target_world = end_world
			_has_aim_target = true
		else:
			var hit_cell: Vector2i = _find_closest_hit_cell(end_world, 91.0)
			if game_mode == "BOSS" and hit_cell == grid.core_cell:
				_aim_target_world = board_pivot.to_global(grid.cell_to_local(grid.core_cell))
				_clear_blast_preview()
				_has_aim_target = true
			else:
				var match_col: String = "" if not armed_special.is_empty() else current_color
				var snap_cell: Vector2i = grid.find_nearest_empty_cell(board_pivot.to_local(end_world), hit_cell, match_col)
				if snap_cell.x != -999:
					_aim_target_world = board_pivot.to_global(grid.cell_to_local(snap_cell))
					if not armed_special.is_empty():
						_refresh_live_blast_preview(snap_cell, true)
					else:
						_clear_blast_preview()
					_has_aim_target = true
				else:
					_has_aim_target = false
					_clear_blast_preview()
	else:
		_has_aim_target = false
		_clear_blast_preview()
	_redraw_overlays()

func _swap_bubbles() -> void:
	if not armed_special.is_empty() or _is_swapping:
		return
	if _reload_tween != null and _reload_tween.is_valid():
		_reload_tween.kill()
	_is_swapping = true
	EventBus.sfx_requested.emit("swap", 1.0)
	var radius: float = 38.0
	var tw: Tween = create_tween()
	tw.tween_method(func(t: float) -> void:
		var ang_top: float = -PI * 0.5 + t * PI
		var ang_bot: float = PI * 0.5 + t * PI
		current_bubble_preview.position = pod_center + Vector2(cos(ang_top) * radius * 0.85, sin(ang_top) * radius + 4.0)
		next_bubble_preview.position = pod_center + Vector2(cos(ang_bot) * radius * 0.85, sin(ang_bot) * radius + 4.0)
		var sc_a: float = lerpf(0.94, 0.76, t)
		var sc_b: float = lerpf(0.76, 0.94, t)
		current_bubble_preview.scale = Vector2(sc_a, sc_a)
		next_bubble_preview.scale = Vector2(sc_b, sc_b)
	, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		var tmp: String = current_color
		current_color = next_color
		next_color = tmp
		_is_swapping = false
		_update_shooter_previews()
	)

func _get_adaptive_launch_speed() -> float:
	var top_w: float = layout.top_wall if layout != null else 340.0
	var flight_span: float = maxf(600.0, shooter_pos.y - top_w)
	return clampf(flight_span / TARGET_FLIGHT_TIME, MIN_LAUNCH_SPEED, MAX_LAUNCH_SPEED)

func _has_unlimited_shots() -> bool:
	return is_shape_mode or game_mode == "SKY_FALL"

func _get_skyfall_danger_y() -> float:
	var fixed_row_y: float = grid.local_origin.y + float(SKYFALL_DANGER_ROW) * HexGrid.ROW_STEP_Y + 38.0
	return minf(pod_center.y - 165.0, fixed_row_y)

func _is_skyfall_danger_breached() -> bool:
	if game_mode != "SKY_FALL":
		return false
	var danger_y: float = _get_skyfall_danger_y()
	for b: Bubble in grid.cells.values():
		if b.global_position.y + 38.0 >= danger_y:
			return true
	return false

func _fire_bubble() -> void:
	if _is_skyfall_shifting:
		return
	_aim_points.clear()
	_has_aim_target = false
	_clear_blast_preview()
	_dismiss_guide_and_hint(true)
	_redraw_overlays()
	if not _has_unlimited_shots() and shots_left <= 0:
		return
	if not _has_unlimited_shots():
		shots_left -= 1
	shots_used += 1
	EventBus.sfx_requested.emit("shoot", 1.0)
	_pod_recoil = 1.0
	_muzzle_flash = 1.0

	var fired_special: String = armed_special
	_fire_hit_boss_core = false
	_fire_burned_total = 0
	if not fired_special.is_empty():
		var consumed_id: String = fired_special.to_lower()
		SaveManager.mark_booster_guide_seen(consumed_id, false)
		if not SaveManager.consume_item(consumed_id, true):
			fired_special = ""
		armed_special = ""
		_refresh_powerup_buttons()

	_flying_bubble = bubble_pool.acquire(self)
	_flying_bubble.position = shooter_pos
	_flying_bubble.setup(current_color, "", fired_special)
	_flying_bubble.z_index = 32
	_flying_bubble.play_launch_stretch()

	_flying_vel = _aim_dir * _get_adaptive_launch_speed()
	current_color = next_color
	next_color = queued_color
	queued_color = _pick_next_color()
	_update_shooter_previews()

	# Smooth reload slide + pop-in animation on the launcher pod
	current_bubble_preview.position = next_pos
	next_bubble_preview.position = queue_pos
	queue_bubble_preview.scale = Vector2(0.1, 0.1)
	if _reload_tween != null and _reload_tween.is_valid():
		_reload_tween.kill()
	_reload_tween = create_tween()
	_reload_tween.set_parallel(true)
	_reload_tween.tween_property(current_bubble_preview, "position", shooter_pos, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_reload_tween.tween_property(next_bubble_preview, "position", next_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_reload_tween.tween_property(queue_bubble_preview, "scale", Vector2(0.72, 0.72), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	_refresh_hud()

func _trigger_shake(amount: float) -> void:
	_shake_intensity = maxf(_shake_intensity, amount)

func _spawn_floating_text(world_pos: Vector2, text: String, col: Color = Color("#FEF08A"), font_size: int = 38) -> void:
	var ft := FloatingText.new()
	ft.position = world_pos
	fx_layer.add_child(ft)
	ft.setup(text, col, font_size)

func _ripple_neighbors(center_cell: Vector2i, impact_world: Vector2) -> void:
	var parity_off: int = 0 if grid.anchor_mode == "CORE" else grid.row_parity_offset
	for cell: Vector2i in grid.cells.keys():
		if cell == center_cell:
			continue
		var dist_hex: int = HexGrid.hex_distance(center_cell, cell, parity_off)
		if dist_hex <= 2:
			var nb: Bubble = grid.cells[cell] as Bubble
			var nb_world: Vector2 = board_pivot.to_global(nb.position)
			var push: Vector2 = nb_world - impact_world
			if push.length_squared() > 1.0:
				nb.play_ripple(push, 10.5 if dist_hex == 1 else 5.0)

func _process(delta: float) -> void:
	_visual_time += delta

	# Smooth pod recoil & muzzle flash decay
	if _pod_recoil > 0.0:
		_pod_recoil = maxf(0.0, _pod_recoil - delta * 6.5)
	if _muzzle_flash > 0.0:
		_muzzle_flash = maxf(0.0, _muzzle_flash - delta * 5.2)

	# Smooth camera screen shake
	if _shake_intensity > 0.2:
		_shake_intensity = lerpf(_shake_intensity, 0.0, clampf(delta * 14.0, 0.0, 1.0))
		position = Vector2(randf_range(-_shake_intensity, _shake_intensity), randf_range(-_shake_intensity, _shake_intensity))
	elif position != Vector2.ZERO:
		position = Vector2.ZERO

	# Update flight trail particles
	var i: int = _flight_trail.size() - 1
	while i >= 0:
		_flight_trail[i]["life"] = float(_flight_trail[i]["life"]) - delta
		if float(_flight_trail[i]["life"]) <= 0.0:
			_flight_trail.remove_at(i)
		i -= 1

	# Update Boss shift expanding energy wave rings
	var r_i: int = _boss_wave_rings.size() - 1
	while r_i >= 0:
		_boss_wave_rings[r_i]["t"] = float(_boss_wave_rings[r_i]["t"]) + delta
		if float(_boss_wave_rings[r_i]["t"]) >= float(_boss_wave_rings[r_i]["dur"]):
			_boss_wave_rings.remove_at(r_i)
		r_i -= 1

	# Pulse armed booster button subtly
	for pair: Array in _booster_btn_pairs:
		var btn: Button = pair[0] as Button
		if armed_special == str(pair[1]):
			var s: float = 1.06 + 0.06 * sin(_visual_time * 7.0)
			btn.scale = Vector2(s, s)
		else:
			btn.scale = btn.scale.lerp(Vector2.ONE, clampf(delta * 10.0, 0.0, 1.0))

	var guide_paused: bool = (_guide_banner != null and is_instance_valid(_guide_banner))

	if not _game_over and is_shape_mode:
		if not guide_paused:
			_elapsed_time += delta
			if spin_mode == "PENDULUM":
				var pend_freq: float = clampf(0.85 + absf(base_spin_speed) * 1.45, 0.95, 1.85)
				board_pivot.rotation = sin(_elapsed_time * pend_freq) * 1.45
			else:
				angular_velocity = lerpf(angular_velocity, base_spin_speed, delta * 1.6)
				board_pivot.rotation += angular_velocity * delta

		if game_mode == "TIMED":
			if not guide_paused and speed_combo_timer > 0.0:
				speed_combo_timer = maxf(0.0, speed_combo_timer - delta)
				if speed_combo_timer <= 0.0 and speed_combo_level > 1:
					speed_combo_level = 1
					_refresh_mode_huds()
			if _time_combo_bar != null:
				_time_combo_bar.value = speed_combo_timer
		elif game_mode == "BOSS":
			if not guide_paused:
				boss_shift_timer -= delta
			if grid.cells.has(grid.core_cell):
				var cb: Bubble = grid.cells[grid.core_cell] as Bubble
				cb.boss_countdown_ratio = clampf(boss_shift_timer / maxf(0.1, boss_shift_interval), 0.0, 1.0)
			if not guide_paused and boss_shift_timer <= 0.0 and _flying_bubble == null:
				boss_shift_timer = boss_shift_interval
				_trigger_boss_core_shift()

		if not guide_paused:
			time_left = maxf(0.0, time_left - delta)
		var time_sec: int = int(ceilf(time_left))
		if time_sec != _last_displayed_sec:
			_last_displayed_sec = time_sec
			shots_label.set_hud_values(_extract_hud_title(tr("UI_TIME")), "%ds" % time_sec)
			shots_label.set_warning_state(time_sec <= 10)
		if _is_aiming:
			var bounces: int = 3 if aim_line_active else 1
			var is_fire_shape: bool = (armed_special == "FIRE")
			_aim_points = AimCalculator.compute_trajectory(shooter_pos, _aim_dir, grid, board_pivot, layout.left_wall, layout.right_wall, layout.top_wall, bounces, is_fire_shape)
			if _aim_points.size() >= 2:
				var end_world: Vector2 = _aim_points[_aim_points.size() - 1]
				if is_fire_shape:
					_refresh_live_blast_preview(Vector2i(-999, -999), true)
					_aim_target_world = board_pivot.to_global(grid.cell_to_local(_preview_direct[_preview_direct.size() / 2])) if not _preview_direct.is_empty() else end_world
					_has_aim_target = true
				else:
					var hit_cell_aim: Vector2i = _find_closest_hit_cell(end_world, 91.0)
					if game_mode == "BOSS" and hit_cell_aim == grid.core_cell:
						_aim_target_world = board_pivot.to_global(grid.cell_to_local(grid.core_cell))
						_clear_blast_preview()
						_has_aim_target = true
					else:
						var match_col_aim: String = "" if not armed_special.is_empty() else current_color
						var snap_cell_aim: Vector2i = grid.find_nearest_empty_cell(board_pivot.to_local(end_world), hit_cell_aim, match_col_aim)
						if snap_cell_aim.x != -999:
							_aim_target_world = board_pivot.to_global(grid.cell_to_local(snap_cell_aim))
							if not armed_special.is_empty():
								_refresh_live_blast_preview(snap_cell_aim, true)
							_has_aim_target = true
						else:
							_has_aim_target = false
							_clear_blast_preview()
		if time_left <= 0.0 and _flying_bubble == null:
			_game_over = true
			SaveManager.flush_if_dirty()
			EventBus.sfx_requested.emit("lose", 1.0)
			_show_end_popup(false, 0, 0)
			return
	elif not _game_over and game_mode == "SKY_FALL" and popup_layer.get_child_count() == 0:
		if _skyfall_freeze_tint_timer > 0.0:
			_skyfall_freeze_tint_timer = maxf(0.0, _skyfall_freeze_tint_timer - delta)
		if _skyfall_freeze_cd > 0.0:
			_skyfall_freeze_cd = maxf(0.0, _skyfall_freeze_cd - delta)
		if not guide_paused:
			skyfall_timer = maxf(0.0, skyfall_timer - delta)
		if not guide_paused and skyfall_timer > 0.0 and skyfall_timer <= 2.0:
			board_pivot.position = Vector2(sin(_visual_time * 44.0) * 4.5, 0.0)
			var warn_sec: int = int(ceilf(skyfall_timer))
			if warn_sec != _skyfall_last_warn_sec:
				_skyfall_last_warn_sec = warn_sec
				EventBus.sfx_requested.emit("ui_click", 1.35)
		else:
			_skyfall_last_warn_sec = -1
			if board_pivot.position != Vector2.ZERO:
				board_pivot.position = Vector2.ZERO
		var drop_sec: int = maxi(0, int(ceilf(skyfall_timer)))
		if drop_sec != _last_displayed_sec:
			_last_displayed_sec = drop_sec
			shots_label.set_hud_values(tr("UI_SKYFALL_DROP"), "%ds" % drop_sec)
			shots_label.set_warning_state(drop_sec <= 3)
		_refresh_mode_huds()
		if not guide_paused and skyfall_timer <= 0.0 and _flying_bubble == null:
			_trigger_skyfall_row_shift()
			if _game_over:
				return

	if _pod_canvas != null:
		_pod_canvas.queue_redraw()
	if _aim_canvas != null:
		var aim_active: bool = _is_aiming or _muzzle_flash > 0.02 or not _boss_wave_rings.is_empty() or game_mode == "SKY_FALL" or bool(_active_hint.get("valid", false))
		if aim_active or _aim_canvas_was_active:
			_aim_canvas.queue_redraw()
			_aim_canvas_was_active = aim_active

	if _flying_bubble == null:
		return
	_step_flying_bubble(delta)

func _step_flying_bubble(delta: float) -> void:
	# Spawn glossy flight trail particles behind moving bubble
	_trail_timer += delta
	if _trail_timer >= 0.016:
		_trail_timer = 0.0
		var tc: Color = _flying_bubble.get_fx_color()
		if _flying_bubble.special_type == "RAINBOW":
			tc = Color.from_hsv(fmod(_visual_time * 2.4, 1.0), 0.85, 1.0)
		_flight_trail.append({
			"pos": _flying_bubble.position + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
			"color": tc,
			"life": 0.24,
			"max_life": 0.24,
			"rad": 22.0 if _flying_bubble.special_type == "FIRE" else 14.0,
		})

	# Sub-stepped movement scaled by adaptive velocity so fast bubbles never tunnel past thin edges
	var speed: float = _flying_vel.length()
	var sub_steps: int = clampi(int(ceilf(speed / 750.0)), 3, 5)
	var step_dt: float = delta / float(sub_steps)
	for _s: int in range(sub_steps):
		var prev_pos: Vector2 = _flying_bubble.position
		var pos: Vector2 = prev_pos + _flying_vel * step_dt
		if pos.x <= layout.left_wall:
			pos.x = layout.left_wall
			_flying_vel.x = absf(_flying_vel.x)
			EventBus.sfx_requested.emit("bounce", 1.0)
		elif pos.x >= layout.right_wall:
			pos.x = layout.right_wall
			_flying_vel.x = -absf(_flying_vel.x)
			EventBus.sfx_requested.emit("bounce", 1.0)
		_flying_bubble.position = pos

		if _flying_bubble.special_type == "FIRE":
			var scale_x: float = board_pivot.scale.x
			if game_mode == "BOSS" and not _fire_hit_boss_core and grid.cells.has(grid.core_cell):
				var boss_w: Vector2 = board_pivot.to_global(grid.cell_to_local(grid.core_cell))
				var boss_r: float = AimCalculator.BOSS_HIT_RADIUS * scale_x
				if pos.distance_squared_to(boss_w) <= boss_r * boss_r:
					_fire_hit_boss_core = true
					_apply_boss_core_damage(2, true, pos)
					if _game_over:
						_flying_bubble.play_pop_and_recycle()
						_flying_bubble = null
						return
			_temp_burn_cells.clear()
			var fire_r: float = PowerUpPreviewer.FIRE_PIERCE_RADIUS * scale_x
			var fire_r2: float = fire_r * fire_r
			for cell: Vector2i in grid.cells.keys():
				var gb: Bubble = grid.cells[cell] as Bubble
				if gb.obstacle_type == "CORE":
					continue
				var cw: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
				if pos.distance_squared_to(cw) <= fire_r2:
					_temp_burn_cells.append(cell)
			var burned_cnt: int = 0
			for cell: Vector2i in _temp_burn_cells:
				if _pop_cell(cell, 120, true):
					burned_cnt += 1
			if burned_cnt > 0:
				_fire_burned_total += burned_cnt
				SaveManager.add_quest_progress("pop_300", burned_cnt)
				_trigger_shake(10.0)
				EventBus.sfx_requested.emit("fire", 1.0)
			if pos.y <= layout.top_wall:
				var fire_burned_cnt: int = _fire_burned_total
				_flying_bubble.play_pop_and_recycle()
				_flying_bubble = null
				var fire_dropped: int = _drop_orphans()
				_refresh_dead_shooter_colors()
				if game_mode == "SKY_FALL" and (fire_burned_cnt >= 5 or fire_dropped >= 2):
					_grant_skyfall_freeze_bonus(Vector2(layout.center_x, layout.top_wall + 120.0))
				_check_end_state()
				return
			continue

		var hit_cell: Vector2i = _find_closest_hit_cell(pos, AimCalculator.HIT_RADIUS)
		if hit_cell.x != -999:
			# Use the pre-penetration position for accurate front-face neighbor snapping
			_resolve_impact(hit_cell, prev_pos.lerp(pos, 0.35))
			return

		if pos.y <= layout.top_wall:
			if is_shape_mode:
				# In rotating CORE modes, bounce off the top ceiling instead of snapping into mid-air
				pos.y = layout.top_wall
				_flying_vel.y = absf(_flying_vel.y)
				_flying_bubble.position = pos
				EventBus.sfx_requested.emit("bounce", 1.0)
			else:
				_resolve_impact(Vector2i(-999, -999), pos)
				return
		elif is_shape_mode and pos.y > pod_center.y + 120.0:
			# Missed shot bounced past the rotating shape cleanly recycles
			_flying_bubble.play_pop_and_recycle()
			_flying_bubble = null
			combo.register_miss()
			_refresh_hud()
			return

func _trigger_boss_core_shift() -> void:
	if not grid.cells.has(grid.core_cell):
		return
	var core_b: Bubble = grid.cells[grid.core_cell] as Bubble
	var other_cols: Array[String] = []
	for col_c: String in available_colors:
		if col_c != core_b.color_id:
			other_cols.append(col_c)
	var new_col: String = other_cols[randi() % other_cols.size()] if not other_cols.is_empty() else available_colors[randi() % available_colors.size()]
	var alt_col: String = new_col
	if available_colors.size() >= 2:
		for col_c: String in available_colors:
			if col_c != new_col:
				alt_col = col_c
				break
	core_b.is_boss_core = true
	core_b.boss_countdown_ratio = 1.0
	core_b.setup(new_col, "CORE", "")
	core_b.play_boss_hit_flash()

	# Reverse Boss rotation on every phase shift so players must re-track exposed lanes
	base_spin_speed = -base_spin_speed

	# Dramatic Boss shift feedback: strong screen shake + expanding energy wave rings + shockwave
	_trigger_shake(18.0)
	var boss_world: Vector2 = board_pivot.to_global(core_b.position)
	var wave_col: Color = core_b.get_fx_color()
	_boss_wave_rings.append({"pos": boss_world, "t": 0.0, "dur": 0.55, "col": Color("#FB7185"), "max_r": 520.0})
	_boss_wave_rings.append({"pos": boss_world, "t": -0.09, "dur": 0.55, "col": wave_col, "max_r": 460.0})
	EventBus.sfx_requested.emit("bomb", 1.15)
	_spawn_floating_text(boss_world + Vector2(0.0, -110.0), tr("BOSS_SHIFT_FX"), Color("#FB7185"), 44)

	# Regrow 3..5 Boss armor bubbles, prioritizing sealing breached holes on inner ring dist==2 with mixed colors
	var regrow_target: int = 3 if GameManager.boss_stage_id <= 3 else (4 if GameManager.boss_stage_id <= 7 else 5)
	var ring2_holes: Array[Vector2i] = []
	var outer_holes: Array[Vector2i] = []
	var seen_holes: Dictionary = {}
	for r: int in range(0, 10):
		for c: int in range(HexGrid.max_cols(r)):
			var cand := Vector2i(c, r)
			if grid.cells.has(cand):
				continue
			if HexGrid.hex_distance(cand, grid.core_cell) == 2:
				ring2_holes.append(cand)
				seen_holes[cand] = true
	for cell: Vector2i in grid.cells.keys():
		if cell == grid.core_cell:
			continue
		for n: Vector2i in grid.get_cell_neighbors(cell):
			if grid.cells.has(n) or seen_holes.has(n):
				continue
			var hd: int = HexGrid.hex_distance(n, grid.core_cell)
			if hd >= 3 and hd <= 4:
				outer_holes.append(n)
				seen_holes[n] = true
	ring2_holes.shuffle()
	outer_holes.shuffle()

	var spawned_cnt: int = 0
	for hole_list: Array[Vector2i] in [ring2_holes, outer_holes]:
		for hcell: Vector2i in hole_list:
			if spawned_cnt >= regrow_target:
				break
			var pick_col: String = new_col if (spawned_cnt % 2 == 0) else alt_col
			var nb: Bubble = _spawn_grid_bubble(hcell, pick_col, "")
			nb.play_snap_bounce()
			spawned_cnt += 1
		if spawned_cnt >= regrow_target:
			break
	_refresh_dead_shooter_colors()

func _apply_boss_core_damage(dmg: int, is_crit: bool, hit_world: Vector2) -> void:
	if not grid.cells.has(grid.core_cell) or _game_over:
		return
	var core_b: Bubble = grid.cells[grid.core_cell] as Bubble
	boss_hp = maxi(0, boss_hp - dmg)
	score += dmg * 350

	var boss_world: Vector2 = board_pivot.to_global(core_b.position)
	var burst := PopBurst.new()
	burst.position = hit_world
	burst.start(Color("#FEF08A") if is_crit else Color("#FB7185"), true)
	fx_layer.add_child(burst)

	core_b.play_boss_hit_flash()
	_trigger_shake(16.0 if is_crit else 10.0)
	_boss_wave_rings.append({"pos": boss_world, "t": 0.0, "dur": 0.35, "col": Color("#FEF08A") if is_crit else Color("#FB7185"), "max_r": 290.0})
	EventBus.sfx_requested.emit("bomb" if is_crit else "pop", 1.25 if is_crit else 0.95)
	_spawn_floating_text(
		boss_world + Vector2(0.0, -70.0),
		(tr("BOSS_CRIT_DMG") % dmg) if is_crit else (tr("BOSS_HIT_DMG") % dmg),
		Color("#FEF08A") if is_crit else Color("#FCA5A5"),
		48 if is_crit else 40
	)
	if _boss_hp_panel != null:
		var tw_hp: Tween = create_tween()
		tw_hp.tween_property(_boss_hp_panel, "scale", Vector2(1.08, 1.08), 0.06)
		tw_hp.tween_property(_boss_hp_panel, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)

	_refresh_hud()
	if boss_hp <= 0:
		_trigger_boss_defeated()

func _damage_boss_core(b: Bubble) -> void:
	if not grid.cells.has(grid.core_cell):
		b.play_pop_and_recycle()
		return
	var core_b: Bubble = grid.cells[grid.core_cell] as Bubble
	var is_booster: bool = not b.special_type.is_empty()
	var is_match: bool = (b.color_id == core_b.color_id)
	if not is_booster and not is_match:
		# Wrong color: harmless deflect with zero damage and no text popup
		var burst := PopBurst.new()
		burst.position = b.position
		burst.start(Color("#94A3B8"), false)
		fx_layer.add_child(burst)
		core_b.play_snap_bounce()
		_trigger_shake(6.0)
		EventBus.sfx_requested.emit("bounce", 0.72)
		combo.register_miss()
		b.play_pop_and_recycle()
		_refresh_hud()
		return
	if is_match and not is_booster:
		combo.register_pop(false)
	var dmg: int = 2 if is_booster else 1
	var hit_world: Vector2 = b.position
	b.play_pop_and_recycle()
	_apply_boss_core_damage(dmg, is_booster, hit_world)

func _trigger_boss_defeated() -> void:
	if _game_over:
		return
	var boss_world: Vector2 = board_pivot.position
	EventBus.fx_shockwave.emit(boss_world / layout.viewport_size)
	_trigger_shake(22.0)
	for i: int in range(6):
		var ang: float = float(i) * (TAU / 6.0)
		var burst := PopBurst.new()
		burst.position = boss_world + Vector2(cos(ang), sin(ang)) * 75.0
		burst.start(Color("#FEF08A") if i % 2 == 0 else Color("#F472B6"), true)
		fx_layer.add_child(burst)
	# Drop all remaining armor bubbles dramatically as victory celebration
	for cell: Vector2i in grid.cells.keys().duplicate():
		if cell == grid.core_cell:
			continue
		var ab: Bubble = grid.cells[cell] as Bubble
		grid.cells.erase(cell)
		var gp: Vector2 = ab.global_position
		ab.reparent(self, false)
		ab.position = gp
		ab.start_drop()
		score += 120
	_check_end_state()

func _resolve_impact(hit_cell: Vector2i = Vector2i(-999, -999), snap_world_pos: Vector2 = Vector2.ZERO) -> void:
	var b: Bubble = _flying_bubble
	_flying_bubble = null

	# In BOSS mode, direct hit onto the giant Boss Core deals HP damage instead of sticking
	if game_mode == "BOSS" and hit_cell == grid.core_cell:
		_damage_boss_core(b)
		return

	var ref_world: Vector2 = snap_world_pos if snap_world_pos != Vector2.ZERO else b.position
	var local_pos: Vector2 = board_pivot.to_local(ref_world)

	if is_shape_mode:
		var r_vec: Vector2 = b.position - board_pivot.position
		var torque: float = r_vec.cross(_flying_vel.normalized()) * 0.0042
		angular_velocity = clampf(angular_velocity - torque, -1.65, 1.65)

	b.reparent(board_pivot, false)
	b.sync_board_z_index()
	b.scale = Vector2.ONE
	var match_col: String = "" if not b.special_type.is_empty() else b.color_id
	var target_cell: Vector2i = grid.find_nearest_empty_cell(local_pos, hit_cell, match_col)
	if target_cell.x == -999 or grid.cells.has(target_cell) or (grid.anchor_mode == "CORE" and target_cell == grid.core_cell):
		b.play_pop_and_recycle()
		_refresh_hud()
		_check_end_state()
		return
	b.position = grid.cell_to_local(target_cell)
	b.grid_cell = target_cell
	grid.cells[target_cell] = b
	b.play_snap_bounce()
	var impact_world: Vector2 = board_pivot.to_global(b.position)
	_ripple_neighbors(target_cell, impact_world)

	var popped_count: int = 0
	var unlocked_count: int = 0
	var earned_pts: int = 0
	var mult: int = speed_combo_level if game_mode == "TIMED" else 1
	var strategy: PowerUpStrategy = powerup_registry.get_strategy(b.special_type)
	if strategy != null:
		var affected: Array[Vector2i] = strategy.resolve_cells(grid, target_cell)
		if b.special_type == "LIGHTNING":
			_spawn_lightning_beam(target_cell, affected, impact_world.y)
			EventBus.fx_lightning_flash.emit()
			_trigger_shake(14.0)
		elif b.special_type == "BOMB":
			EventBus.fx_shockwave.emit(impact_world / layout.viewport_size)
			_trigger_shake(18.0)
		else:
			_trigger_shake(10.0)
		for c: Vector2i in affected:
			if _pop_cell(c, strategy.get_points_per_bubble(), true):
				popped_count += 1
				earned_pts += strategy.get_points_per_bubble()
		EventBus.sfx_requested.emit(strategy.get_sfx_name(), 1.0)
		if strategy.get_vibrate_ms() > 0:
			EventBus.vibrate_requested.emit(strategy.get_vibrate_ms())
	else:
		var cluster: Array[Vector2i] = grid.get_color_cluster(target_cell, b.color_id)
		if cluster.size() >= 3:
			var is_big_cluster: bool = cluster.size() >= 5
			for c: Vector2i in cluster:
				if not grid.cells.has(c):
					continue
				var cb: Bubble = grid.cells[c] as Bubble
				if cb.obstacle_type == "ICE" or cb.obstacle_type == "LOCKED":
					_shatter_shield_cell(c)
					unlocked_count += 1
					earned_pts += 40
				else:
					if _pop_cell(c, 100, is_big_cluster):
						popped_count += 1
						earned_pts += 100
			if is_big_cluster:
				_trigger_shake(9.0)
			if game_mode == "TIMED":
				speed_combo_level = mini(5, speed_combo_level + 1)
				speed_combo_timer = SPEED_COMBO_WINDOW
				score += (speed_combo_level - 1) * 80
				if spin_mode == "REVERSE_ON_POP":
					base_spin_speed = -base_spin_speed
			var allow_combo_gift: bool = game_mode in ["CLASSIC", "SKY_FALL"]
			var earned: String = combo.register_pop(allow_combo_gift)
			if combo.streak == 5:
				SaveManager.add_quest_progress("combo_5_x3", 1)
			var pitch: float = pow(2.0, float(clampi(combo.streak, 0, 12)) / 12.0)
			EventBus.sfx_requested.emit("pop", pitch)
			if combo.streak >= 2:
				_spawn_floating_text(impact_world + Vector2(0.0, -48.0), "COMBO x%d!" % combo.streak, Color("#FDE047"), 44)
			if not earned.is_empty():
				EventBus.sfx_requested.emit("coin", 1.0)
		else:
			combo.register_miss()

	if popped_count > 0 or unlocked_count > 0:
		earned_pts *= mult
		_spawn_floating_text(impact_world, "+%d" % earned_pts, Color("#FFFFFF"), 36)
		if popped_count > 0:
			SaveManager.add_quest_progress("pop_300", popped_count)
		var dropped_cnt: int = _drop_orphans()
		_refresh_dead_shooter_colors()
		if game_mode == "SKY_FALL" and (popped_count >= 5 or dropped_cnt >= 2):
			_grant_skyfall_freeze_bonus(impact_world + Vector2(0.0, -56.0))

	_refresh_hud()
	_check_end_state()

func _shatter_shield_cell(cell: Vector2i) -> void:
	if not grid.cells.has(cell):
		return
	var nb: Bubble = grid.cells[cell] as Bubble
	var was_ice: bool = (nb.obstacle_type == "ICE")
	nb.setup(nb.color_id, "", "")
	nb.play_snap_bounce()
	var mult: int = speed_combo_level if game_mode == "TIMED" else 1
	score += 40 * mult
	var burst := PopBurst.new()
	burst.position = nb.global_position
	burst.start(Color("#BAE6FD") if was_ice else Color("#CBD5E1"), false)
	fx_layer.add_child(burst)

func _pop_cell(cell: Vector2i, pts: int, big_fx: bool = false) -> bool:
	if not grid.cells.has(cell):
		return false
	var b: Bubble = grid.cells[cell] as Bubble
	if b.obstacle_type == "CORE":
		return false
	grid.cells.erase(cell)
	var mult: int = speed_combo_level if game_mode == "TIMED" else 1
	score += pts * mult
	var burst := PopBurst.new()
	burst.position = b.global_position
	burst.start(b.get_fx_color(), big_fx)
	fx_layer.add_child(burst)
	b.play_pop_and_recycle()
	return true

func _drop_orphans() -> int:
	var orphans: Array[Vector2i] = grid.get_floating_cells()
	if orphans.is_empty():
		return 0
	var avg_pos: Vector2 = Vector2.ZERO
	for c: Vector2i in orphans:
		var b: Bubble = grid.cells[c] as Bubble
		grid.cells.erase(c)
		var gp: Vector2 = b.global_position
		avg_pos += gp
		b.reparent(self, false)
		b.position = gp
		b.start_drop()
		score += 200
	avg_pos /= float(orphans.size())
	_spawn_floating_text(avg_pos, "+%d" % (orphans.size() * 200), Color("#7DD3FC"), 40)
	EventBus.sfx_requested.emit("drop", 1.0)
	if game_mode == "TIMED" and orphans.size() >= 3 and _timed_bonus_total < TIMED_BONUS_CAP:
		var bonus_s: float = minf(2.0 if orphans.size() < 6 else 3.0, TIMED_BONUS_CAP - _timed_bonus_total)
		if bonus_s >= 1.0:
			time_left += bonus_s
			_timed_bonus_total += bonus_s
			_spawn_floating_text(avg_pos + Vector2(0.0, -56.0), "+%ds" % int(roundf(bonus_s)), Color("#6EE7B7"), 56)
			var tw_t: Tween = create_tween()
			shots_label.pivot_offset = shots_label.size * 0.5
			tw_t.tween_property(shots_label, "scale", Vector2(1.22, 1.22), 0.08)
			tw_t.tween_property(shots_label, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
	SaveManager.add_quest_progress("drop_80", orphans.size())
	return orphans.size()

func _grant_skyfall_freeze_bonus(fx_pos: Vector2) -> void:
	if _skyfall_freeze_cd > 0.0:
		return
	_skyfall_freeze_cd = SKYFALL_FREEZE_COOLDOWN
	skyfall_timer = minf(skyfall_interval, skyfall_timer + SKYFALL_FREEZE_BONUS_SEC)
	_skyfall_freeze_tint_timer = 0.95
	_spawn_floating_text(fx_pos, tr("SKYFALL_FREEZE_BONUS"), Color("#67E8F9"), 46)
	if _skyfall_drop_panel != null:
		var tw_f: Tween = create_tween()
		tw_f.tween_property(_skyfall_drop_panel, "scale", Vector2(1.07, 1.07), 0.08).set_trans(Tween.TRANS_BACK)
		tw_f.tween_property(_skyfall_drop_panel, "scale", Vector2.ONE, 0.14)
	_refresh_mode_huds()

func _trigger_skyfall_row_shift() -> void:
	if _game_over or _is_skyfall_shifting:
		return
	_is_skyfall_shifting = true
	_is_aiming = false
	_aim_touch_index = -1
	_aim_points.clear()
	_has_aim_target = false
	_clear_blast_preview()
	board_pivot.position = Vector2.ZERO
	_skyfall_last_warn_sec = -1

	# 1. Toggle row parity offset so shifted hex rows maintain exact staggered coordinates and neighbors
	grid.row_parity_offset = (grid.row_parity_offset + 1) % 2

	# 2. Shift every existing cell down by 1 row
	var shifted_cells: Dictionary = {}
	for cell: Vector2i in grid.cells.keys():
		var b: Bubble = grid.cells[cell] as Bubble
		var next_cell := Vector2i(cell.x, cell.y + 1)
		b.grid_cell = next_cell
		shifted_cells[next_cell] = b
	grid.cells = shifted_cells

	# 3. Spawn a fresh top row at row = 0 with zero instant floating orphans
	var palette: Array[String] = grid.get_remaining_colors()
	if palette.size() < 2:
		palette = available_colors.duplicate()
	var cols0: int = HexGrid.max_cols(0, grid.row_parity_offset)
	var gap_col: int = (randi() % cols0) if (cols0 > 4 and randf() < 0.25) else -1
	var c: int = 0
	while c < cols0:
		if c == gap_col:
			c += 1
			continue
		var col_pick: String = palette[randi() % palette.size()]
		var run_len: int = mini(cols0 - c, 2 if randf() < 0.55 else 1)
		for _k: int in range(run_len):
			if c == gap_col:
				break
			var cell0 := Vector2i(c, 0)
			var nb: Bubble = _spawn_grid_bubble(cell0, col_pick, "")
			nb.position = grid.cell_to_local(cell0) - Vector2(0.0, HexGrid.ROW_STEP_Y)
			c += 1

	# Guarantee leaving gap_col did not create any instant floating orphan
	if gap_col >= 0 and not grid.get_floating_cells().is_empty():
		var fill_cell := Vector2i(gap_col, 0)
		var fill_col: String = palette[randi() % palette.size()]
		var fb: Bubble = _spawn_grid_bubble(fill_cell, fill_col, "")
		fb.position = grid.cell_to_local(fill_cell) - Vector2(0.0, HexGrid.ROW_STEP_Y)

	# 4. Animate all shifted and newly spawned bubbles sliding down smoothly over 0.26s
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	for cell: Vector2i in grid.cells.keys():
		var b_anim: Bubble = grid.cells[cell] as Bubble
		var target_pos: Vector2 = grid.cell_to_local(cell)
		tw.tween_property(b_anim, "position", target_pos, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		_is_skyfall_shifting = false
		if not _game_over and _is_skyfall_danger_breached():
			_game_over = true
			SaveManager.flush_if_dirty()
			EventBus.sfx_requested.emit("lose", 1.0)
			_show_end_popup(false, 0, 0)
	)

	# 5. Reset drop timer and refresh HUD
	skyfall_timer = skyfall_interval
	EventBus.sfx_requested.emit("swap", 0.85)
	_refresh_dead_shooter_colors()
	_refresh_hud()

func _clear_skyfall_bottom_rows(rows_to_clear: int) -> void:
	var max_r: int = -1
	for cell: Vector2i in grid.cells.keys():
		if cell.y > max_r:
			max_r = cell.y
	if max_r < 0:
		return
	var eff_rows: int = maxi(2, rows_to_clear)
	var min_clear_row: int = maxi(1, max_r - eff_rows + 1)
	var danger_y: float = _get_skyfall_danger_y()
	var to_remove: Array[Vector2i] = []
	for cell: Vector2i in grid.cells.keys():
		var b: Bubble = grid.cells[cell] as Bubble
		if cell.y >= min_clear_row or (b != null and b.global_position.y + 38.0 >= danger_y):
			to_remove.append(cell)
	for cell: Vector2i in to_remove:
		_pop_cell(cell, 50, true)
	_drop_orphans()
	skyfall_timer = skyfall_interval
	board_pivot.position = Vector2.ZERO
	_refresh_dead_shooter_colors()
	_check_end_state()

static var _shared_lightning_mat: ShaderMaterial = null

static func _get_shared_lightning_material() -> ShaderMaterial:
	if _shared_lightning_mat == null:
		_shared_lightning_mat = ShaderMaterial.new()
		_shared_lightning_mat.shader = LIGHTNING_SHADER
	return _shared_lightning_mat

func _spawn_lightning_beam(target_cell: Vector2i, affected: Array[Vector2i], y_pos: float) -> void:
	var line := Line2D.new()
	line.width = 28.0
	line.default_color = Color("#FEF08A")
	line.material = _get_shared_lightning_material()
	if is_shape_mode:
		var local_y: float = grid.cell_to_local(target_cell).y
		var min_x: float = grid.cell_to_local(target_cell).x
		var max_x: float = min_x
		for c: Vector2i in affected:
			if c.y == target_cell.y:
				var cx: float = grid.cell_to_local(c).x
				min_x = minf(min_x, cx)
				max_x = maxf(max_x, cx)
		min_x -= HexGrid.BUBBLE_DIAMETER * 0.75
		max_x += HexGrid.BUBBLE_DIAMETER * 0.75
		var p_start: Vector2 = board_pivot.to_global(Vector2(min_x, local_y))
		var p_end: Vector2 = board_pivot.to_global(Vector2(max_x, local_y))
		var dir: Vector2 = p_end - p_start
		var perp: Vector2 = dir.normalized().orthogonal() if dir.length_squared() > 1.0 else Vector2.DOWN
		for i: int in range(15):
			var t: float = float(i) / 14.0
			line.add_point(p_start.lerp(p_end, t) + perp * randf_range(-24.0, 24.0))
	else:
		for i: int in range(15):
			line.add_point(Vector2(layout.grid_origin_x + 40.0 + float(i) * 72.0, y_pos + randf_range(-24.0, 24.0)))
	fx_layer.add_child(line)
	var tw: Tween = create_tween()
	tw.tween_property(line, "width", 4.0, 0.28)
	tw.parallel().tween_property(line, "modulate:a", 0.0, 0.28)
	tw.tween_callback(line.queue_free)

func _reset_aim_and_guides() -> void:
	_aim_touch_index = -1
	_is_aiming = false
	_aim_points.clear()
	_has_aim_target = false
	_clear_blast_preview()
	_dismiss_guide_and_hint(false)
	_redraw_overlays()

func _can_auto_finish_last_bubble() -> bool:
	if _game_over or _flying_bubble != null or _is_skyfall_shifting:
		return false
	if game_mode != "CLASSIC":
		return false
	if shots_left < 1:
		return false
	if GameManager.compute_classic_stars(shots_used, star_shot_limits) > 1:
		return false
	if grid.non_core_count() != 1 or grid.get_remaining_colors().size() != 1:
		return false
	for cell: Vector2i in grid.cells.keys():
		var b: Bubble = grid.cells[cell] as Bubble
		if b == null or b.obstacle_type == "CORE":
			continue
		return b.obstacle_type.is_empty()
	return false

func _trigger_auto_finish_last_bubble() -> void:
	_game_over = true
	if btn_back != null:
		btn_back.disabled = true
	_reset_aim_and_guides()

	var last_cell := Vector2i(-999, -999)
	for cell: Vector2i in grid.cells.keys():
		var b: Bubble = grid.cells[cell] as Bubble
		if b != null and b.obstacle_type != "CORE":
			last_cell = cell
			break
	if last_cell.x != -999:
		var pop_world: Vector2 = board_pivot.to_global(grid.cell_to_local(last_cell))
		if _pop_cell(last_cell, 100, true):
			SaveManager.add_quest_progress("pop_300", 1)
		EventBus.sfx_requested.emit("pop", 1.15)
		_spawn_floating_text(pop_world, tr("FX_FINAL_CLEAR"), Color("#FDE047"), 46)
		_refresh_hud()

	var tw: Tween = create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(_handle_level_win)

func _handle_level_win() -> void:
	_game_over = true
	if is_shape_mode:
		score += int(time_left) * 40
	elif game_mode == "SKY_FALL":
		score += int(skyfall_timer) * 60
	else:
		score += shots_left * 150
	var stars: int = GameManager.compute_classic_stars(shots_used, star_shot_limits)
	var reward_coins: int = 0
	var was_cleared: bool = false
	if game_mode == "CLASSIC":
		was_cleared = SaveManager.is_level_cleared(GameManager.current_level_id)
		var prev_stars: int = SaveManager.get_level_stars(GameManager.current_level_id)
		reward_coins = GameManager.compute_win_reward_coins(game_mode, stars, prev_stars, was_cleared)
		SaveManager.record_level_win(GameManager.current_level_id, stars, false)
	elif game_mode == "SKY_FALL":
		was_cleared = SaveManager.is_skyfall_cleared(GameManager.skyfall_stage_id)
		var prev_stars: int = SaveManager.get_skyfall_stars(GameManager.skyfall_stage_id)
		reward_coins = GameManager.compute_win_reward_coins(game_mode, stars, prev_stars, was_cleared)
		SaveManager.record_skyfall_stage(GameManager.skyfall_stage_id, score, stars, false)
	elif game_mode == "TIMED":
		SaveManager.record_timed_stage(GameManager.timed_stage_id, score, false)
	elif game_mode == "BOSS":
		SaveManager.record_boss_stage(GameManager.boss_stage_id, false)
	if reward_coins > 0:
		SaveManager.add_coins(reward_coins, false)
	SaveManager.save_now()
	var is_reward_stage: bool = false
	var cleared_lv: int = GameManager.current_level_id
	if game_mode == "CLASSIC":
		cleared_lv = GameManager.current_level_id
		is_reward_stage = (not was_cleared) and ((not level_cfg.chest_reward.is_empty()) or (cleared_lv % 5 == 0))
	elif game_mode == "SKY_FALL":
		cleared_lv = GameManager.skyfall_stage_id
		is_reward_stage = (not was_cleared) and (cleared_lv % 5 == 0)
	elif game_mode == "TIMED":
		cleared_lv = GameManager.timed_stage_id
		is_reward_stage = false
	elif game_mode == "BOSS":
		cleared_lv = GameManager.boss_stage_id
		is_reward_stage = false
	if is_reward_stage:
		_reset_aim_and_guides()
		AdManager.hide_banner()
		EventBus.sfx_requested.emit("win", 1.0)
		var chest_overlay := ChestRewardOverlay.new()
		var mode_ref: String = game_mode
		var effective_level: int = maxi(cleared_lv, int(SaveManager.data.get("unlocked_level", 1)))
		chest_overlay.finished.connect(func() -> void:
			AdManager.try_show_interstitial(effective_level, func() -> void:
				if mode_ref == "SKY_FALL":
					GameManager.start_skyfall_mode(cleared_lv + 1)
				elif mode_ref == "TIMED":
					GameManager.start_timed_mode(cleared_lv + 1)
				elif mode_ref == "BOSS":
					GameManager.start_boss_mode(cleared_lv + 1)
				else:
					GameManager.start_level(cleared_lv + 1)
			)
		)
		popup_layer.add_child(chest_overlay)
		return
	EventBus.sfx_requested.emit("win", 1.0)
	_show_end_popup(true, stars, reward_coins)

func _check_end_state() -> void:
	if _game_over:
		return
	var won_now: bool = (boss_hp <= 0) if game_mode == "BOSS" else (grid.non_core_count() == 0)
	if won_now:
		_handle_level_win()
	elif _can_auto_finish_last_bubble():
		_trigger_auto_finish_last_bubble()
	elif game_mode == "SKY_FALL" and _is_skyfall_danger_breached():
		_game_over = true
		SaveManager.flush_if_dirty()
		EventBus.sfx_requested.emit("lose", 1.0)
		_show_end_popup(false, 0, 0)
	elif game_mode == "CLASSIC" and shots_left <= 0:
		_game_over = true
		SaveManager.flush_if_dirty()
		EventBus.sfx_requested.emit("lose", 1.0)
		_show_end_popup(false, 0, 0)

func _get_booster_icon(pid: String) -> Texture2D:
	match pid:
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

func _show_end_popup(won: bool, stars: int, reward_coins: int) -> void:
	SaveManager.flush_if_dirty()
	_reset_aim_and_guides()
	AdManager.hide_banner()

	var lv_title: String
	if game_mode == "TIMED":
		lv_title = tr("UI_TIMED_SHORT") % GameManager.timed_stage_id
	elif game_mode == "BOSS":
		lv_title = tr("UI_BOSS_SHORT") % GameManager.boss_stage_id
	elif game_mode == "SKY_FALL":
		lv_title = tr("UI_SKYFALL_SHORT") % GameManager.skyfall_stage_id
	else:
		lv_title = "Level %03d" % GameManager.current_level_id

	var headline_txt: String
	if won:
		headline_txt = tr("WIN_GREAT_JOB")
	elif game_mode == "SKY_FALL":
		headline_txt = tr("LOSE_SKYFALL_TITLE")
	else:
		headline_txt = tr("LOSE_TIME_TITLE") if is_shape_mode else tr("LOSE_TITLE")

	var sub_txt: String = ""
	if not won:
		if game_mode == "SKY_FALL":
			sub_txt = tr("LOSE_SKYFALL_INFO")
		else:
			sub_txt = tr("LOSE_TIME_INFO") if is_shape_mode else tr("LOSE_INFO")

	var overlay := CompletedPopupOverlay.new()
	var mode_ref: String = game_mode
	var lv_ref: int = GameManager.timed_stage_id if mode_ref == "TIMED" else (GameManager.boss_stage_id if mode_ref == "BOSS" else (GameManager.skyfall_stage_id if mode_ref == "SKY_FALL" else GameManager.current_level_id))
	var effective_level: int = maxi(lv_ref, int(SaveManager.data.get("unlocked_level", 1)))
	var map_mode_ref: String = "SKY_FALL" if mode_ref == "SKY_FALL" else "CLASSIC"

	var on_home := func() -> void:
		AdManager.try_show_interstitial(effective_level, func() -> void:
			GameManager.go_to_mode_hub()
		)

	var on_map := Callable() if is_shape_mode else (func() -> void:
		AdManager.try_show_interstitial(effective_level, func() -> void:
			GameManager.go_to_level_map(map_mode_ref)
		)
	)

	var on_replay := func() -> void:
		AdManager.try_show_interstitial(effective_level, func() -> void:
			if mode_ref == "TIMED":
				GameManager.start_timed_mode(lv_ref)
			elif mode_ref == "BOSS":
				GameManager.start_boss_mode(lv_ref)
			elif mode_ref == "SKY_FALL":
				GameManager.start_skyfall_mode(lv_ref)
			else:
				GameManager.start_level(lv_ref)
		)

	var on_next := func() -> void:
		AdManager.try_show_interstitial(effective_level, func() -> void:
			if mode_ref == "TIMED":
				GameManager.start_timed_mode(lv_ref + 1)
			elif mode_ref == "BOSS":
				GameManager.start_boss_mode(lv_ref + 1)
			elif mode_ref == "SKY_FALL":
				GameManager.start_skyfall_mode(lv_ref + 1)
			else:
				GameManager.start_level(lv_ref + 1)
		)

	var apply_continue_grant := func(timed_bonus_sec: float) -> void:
		_game_over = false
		AdManager.show_banner()
		if is_shape_mode:
			time_left += timed_bonus_sec
		elif game_mode == "SKY_FALL":
			_clear_skyfall_bottom_rows(2)
		else:
			shots_left += 5
		_refresh_hud()
		if game_mode == "CLASSIC":
			_check_end_state()
		if is_instance_valid(overlay):
			if _game_over:
				overlay.queue_free()
			else:
				overlay.close_overlay()

	var on_coin_continue := func() -> bool:
		if SaveManager.spend_coins(COIN_CONTINUE_COST):
			EventBus.sfx_requested.emit("coin", 1.0)
			apply_continue_grant.call(15.0)
			return true
		return false

	var on_ad := func(btn_ad: Button, coin_lbl: Label, claimed_txt: String) -> void:
		var on_ad_unavailable := func() -> void:
			if is_instance_valid(overlay):
				overlay.set_ad_pending(false, false)
			elif is_instance_valid(btn_ad):
				btn_ad.disabled = false
		if won:
			AdManager.show_rewarded("win_double_coins", func() -> void:
				SaveManager.add_coins(reward_coins)
				EventBus.sfx_requested.emit("coin", 1.0)
				if is_instance_valid(overlay):
					overlay.set_ad_pending(false, true)
				if is_instance_valid(btn_ad):
					btn_ad.disabled = true
					btn_ad.text = claimed_txt
				if is_instance_valid(coin_lbl):
					coin_lbl.text = "+%d" % (reward_coins * 2)
					coin_lbl.pivot_offset = coin_lbl.size * 0.5
					var tw_c: Tween = coin_lbl.create_tween()
					tw_c.tween_property(coin_lbl, "scale", Vector2(1.26, 1.26), 0.10).set_trans(Tween.TRANS_BACK)
					tw_c.tween_property(coin_lbl, "scale", Vector2.ONE, 0.16)
			, on_ad_unavailable)
		else:
			AdManager.show_rewarded("lose_extra", func() -> void:
				if is_instance_valid(overlay) and _game_over:
					apply_continue_grant.call(20.0)
			, on_ad_unavailable)

	var lose_ad_label: String = tr("LOSE_AD_SKYFALL") if game_mode == "SKY_FALL" else (tr("LOSE_AD_TIME") if is_shape_mode else tr("LOSE_AD_EXTRA"))
	var lose_coin_label: String = (tr("LOSE_COIN_SKYFALL") % COIN_CONTINUE_COST) if game_mode == "SKY_FALL" else ((tr("LOSE_COIN_TIME") % COIN_CONTINUE_COST) if is_shape_mode else (tr("LOSE_COIN_SHOTS") % COIN_CONTINUE_COST))
	overlay.build({
		"won": won,
		"stars": stars,
		"level_title": lv_title,
		"headline": headline_txt,
		"score": score,
		"reward_coins": reward_coins,
		"sub_info": sub_txt,
		"chest_icon": null,
		"chest_text": "",
		"ad_text": ((tr("WIN_AD_X2") % reward_coins) if reward_coins > 0 else "") if won else lose_ad_label,
		"ad_claimed_text": tr("WIN_AD_CLAIMED"),
		"coin_continue_text": "" if won else lose_coin_label,
		"coin_continue_enabled": int(SaveManager.data.get("coins", 0)) >= COIN_CONTINUE_COST,
		"on_home": on_home,
		"on_map": on_map,
		"on_replay": on_replay,
		"on_next": on_next,
		"on_ad": on_ad,
		"on_coin_continue": on_coin_continue,
	})
	popup_layer.add_child(overlay)

func _trigger_first_time_booster_guide(pid: String) -> void:
	_dismiss_guide_and_hint(false)
	_guide_booster_id = pid
	_guide_banner = BoosterGuideBanner.new()
	hud_layer.add_child(_guide_banner)
	_guide_banner.setup_booster(pid, layout, _get_guide_banner_bottom_y())
	_guide_banner.dismissed.connect(func() -> void:
		EventBus.sfx_requested.emit("ui_click", 1.0)
		SaveManager.mark_booster_guide_seen(pid)
		_guide_booster_id = ""
		_guide_banner = null
		_active_hint.clear()
		_redraw_overlays()
	)

	if pid == "aim_line":
		var sample_dir: Vector2 = Vector2.UP.rotated(deg_to_rad(38.0))
		var sample_pts: PackedVector2Array = AimCalculator.compute_trajectory(
			shooter_pos,
			sample_dir,
			grid,
			board_pivot,
			layout.left_wall,
			layout.right_wall,
			layout.top_wall,
			3,
			false
		)
		_active_hint = {
			"valid": sample_pts.size() >= 2,
			"special": "AIM_LINE",
			"dir": sample_dir,
			"aim_points": sample_pts,
			"target_world": sample_pts[sample_pts.size() - 1] if sample_pts.size() >= 2 else shooter_pos,
			"direct": [] as Array[Vector2i],
			"drops": [] as Array[Vector2i],
			"total": 0,
		}
	else:
		var hint_res: Dictionary = PowerUpPreviewer.find_best_hint_shot(
			pid.to_upper(),
			shooter_pos,
			grid,
			board_pivot,
			layout,
			3 if aim_line_active else 1,
			powerup_registry
		)
		hint_res["special"] = pid.to_upper()
		_active_hint = hint_res
	_redraw_overlays()

static func get_booster_ad_refill_amount(pid: String) -> int:
	return 1 if pid == "lightning" else 2

func _get_powerup_button(pid: String) -> Button:
	match pid:
		"bomb":
			return btn_bomb
		"rainbow":
			return btn_rainbow
		"fire":
			return btn_fire
		"lightning":
			return btn_lightning
		"aim_line":
			return btn_aim
	return null

func _get_booster_name(pid: String) -> String:
	match pid:
		"aim_line":
			return tr("SHOP_NAME_AIM")
		"bomb":
			return tr("SHOP_NAME_BOMB")
		"fire":
			return tr("SHOP_NAME_FIRE")
		"rainbow":
			return tr("SHOP_NAME_RAINBOW")
		"lightning":
			return tr("SHOP_NAME_LIGHTNING")
	return pid.capitalize()

func _show_booster_refill_popup(pid: String) -> void:
	if popup_layer == null or popup_layer.get_child_count() > 0 or _booster_ad_pending:
		return
	_reset_aim_and_guides()

	var s: float = layout.ui_scale if layout != null else 1.0
	var grant_amount: int = get_booster_ad_refill_amount(pid)
	var item_name: String = _get_booster_name(pid)
	var item_icon: Texture2D = _get_booster_icon(pid)

	var popup := SkyPopupCard.new()
	popup.setup("SHOP", tr("BOOSTER_EMPTY_TITLE"), item_icon, true, true)
	popup.set_preferred_body_height(460.0)
	popup.closed.connect(func() -> void:
		if not _game_over:
			AdManager.show_banner()
	)
	popup_layer.add_child(popup)
	AdManager.hide_banner()

	var body: VBoxContainer = popup.body_vbox
	var footer: VBoxContainer = popup.footer_vbox
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", int(roundf(28.0 * s)))

	var icon_wrap := CenterContainer.new()
	icon_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(icon_wrap)

	var orb := PanelContainer.new()
	var orb_sz: float = 152.0 * s
	orb.custom_minimum_size = Vector2(orb_sz, orb_sz)
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_orb := StyleBoxFlat.new()
	sb_orb.bg_color = Color("#0369A1")
	sb_orb.border_color = UiTheme.SKY_FRAME_BORDER
	sb_orb.set_border_width_all(5)
	sb_orb.set_corner_radius_all(int(roundf(36.0 * s)))
	var o_pad: int = int(roundf(22.0 * s))
	sb_orb.content_margin_left = o_pad
	sb_orb.content_margin_right = o_pad
	sb_orb.content_margin_top = o_pad
	sb_orb.content_margin_bottom = o_pad
	orb.add_theme_stylebox_override("panel", sb_orb)
	icon_wrap.add_child(orb)

	var ic := TextureRect.new()
	ic.texture = item_icon
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.add_child(ic)

	var msg_lbl := Label.new()
	msg_lbl.text = tr("BOOSTER_EMPTY_MSG") % [item_name, grant_amount]
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.add_theme_font_size_override("font_size", int(roundf(34.0 * s)))
	msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_label(msg_lbl, Color("#F8FAFC"))
	body.add_child(msg_lbl)

	var btn_ad := Button.new()
	btn_ad.custom_minimum_size = Vector2(0.0, 112.0 * s)
	btn_ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_ad.add_theme_font_size_override("font_size", int(roundf(38.0 * s)))
	btn_ad.text = tr("BOOSTER_EMPTY_AD_BTN") % grant_amount
	UiTheme.style_glossy_cta(btn_ad, Color("#DB2777"), Color("#FBCFE8"), Color(0.92, 0.28, 0.62, 0.46), int(roundf(28.0 * s)))
	UiTheme.attach_press_bounce(btn_ad)
	btn_ad.pressed.connect(func() -> void:
		if btn_ad.disabled:
			return
		btn_ad.disabled = true
		popup.close_popup()
		_request_booster_reward_ad(pid)
	)
	footer.add_child(btn_ad)

	var btn_cancel := Button.new()
	btn_cancel.custom_minimum_size = Vector2(0.0, 92.0 * s)
	btn_cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cancel.add_theme_font_size_override("font_size", int(roundf(32.0 * s)))
	btn_cancel.text = tr("BOOSTER_EMPTY_CANCEL")
	UiTheme.style_glossy_cta(btn_cancel, Color("#334155"), Color("#94A3B8"), Color(0.0, 0.0, 0.0, 0.24), int(roundf(24.0 * s)))
	UiTheme.attach_press_bounce(btn_cancel)
	btn_cancel.pressed.connect(func() -> void:
		EventBus.sfx_requested.emit("ui_click", 0.92)
		popup.close_popup()
	)
	footer.add_child(btn_cancel)

func _request_booster_reward_ad(pid: String) -> void:
	if _booster_ad_pending:
		return
	_booster_ad_pending = true
	EventBus.sfx_requested.emit("ui_click", 1.0)
	var target_pid: String = pid
	var grant_amount: int = get_booster_ad_refill_amount(target_pid)
	var release_pending := func() -> void:
		_booster_ad_pending = false
	AdManager.show_rewarded("booster_refill_" + target_pid, func() -> void:
		release_pending.call()
		SaveManager.add_item(target_pid, grant_amount, true)
		EventBus.sfx_requested.emit("coin", 1.0)
		if is_instance_valid(self):
			_refresh_powerup_buttons()
			var target_btn: Button = _get_powerup_button(target_pid)
			var pop_pos: Vector2 = (target_btn.global_position + target_btn.size * 0.5) if target_btn != null else (layout.viewport_size * 0.5 if layout != null else Vector2(540.0, 960.0))
			_spawn_floating_text(pop_pos, "+%d" % grant_amount, Color("#FDE047"), 42)
	, release_pending)

func _on_powerup_pressed(pid: String) -> void:
	if _game_over or _flying_bubble != null or _is_swapping or _is_skyfall_shifting:
		return
	if pid == "aim_line":
		if aim_line_active:
			return
		if SaveManager.get_item_count("aim_line") <= 0:
			_show_booster_refill_popup("aim_line")
			return
		if SaveManager.consume_item("aim_line"):
			aim_line_active = true
			EventBus.sfx_requested.emit("ui_click", 1.0)
			_refresh_powerup_buttons()
			if not SaveManager.has_seen_booster_guide("aim_line"):
				_trigger_first_time_booster_guide("aim_line")
		return

	var upper_pid: String = pid.to_upper()
	if armed_special == upper_pid:
		# Safe cancel-before-fire: disarm without deducting inventory
		armed_special = ""
		_clear_blast_preview()
		_dismiss_guide_and_hint(false)
		EventBus.sfx_requested.emit("ui_click", 0.92)
		_update_shooter_previews()
		_refresh_powerup_buttons()
		_redraw_overlays()
		return

	if SaveManager.get_item_count(pid) <= 0:
		_show_booster_refill_popup(pid)
		return

	armed_special = upper_pid
	_clear_blast_preview()
	_dismiss_guide_and_hint(false)
	EventBus.sfx_requested.emit("ui_click", 1.0)
	_update_shooter_previews()
	current_bubble_preview.play_snap_bounce(Vector2(0.94, 0.94))
	_refresh_powerup_buttons()
	if not SaveManager.has_seen_booster_guide(pid):
		_trigger_first_time_booster_guide(pid)
	_redraw_overlays()

func _on_bgm_pressed() -> void:
	SaveManager.toggle_bgm()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_sound_pressed() -> void:
	SaveManager.toggle_all_sound()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _game_over:
			return
		if popup_layer != null and popup_layer.get_child_count() > 0:
			for child: Node in popup_layer.get_children():
				if child is SkyPopupCard or child is ChestRewardOverlay or child is CompletedPopupOverlay:
					return
		_on_back_pressed()

func _on_back_pressed() -> void:
	if _game_over:
		return
	EventBus.sfx_requested.emit("ui_click", 1.0)
	if game_mode == "CLASSIC" or game_mode == "SKY_FALL":
		GameManager.go_to_level_map(game_mode)
	else:
		GameManager.go_to_mode_hub()

func _refresh_audio_buttons() -> void:
	var bgm_on: bool = SaveManager.is_bgm_enabled()
	var snd_on: bool = SaveManager.is_sound_enabled()
	var pad_bgm: int = maxi(12, int(roundf(btn_bgm.custom_minimum_size.x * 0.20)))
	var pad_snd: int = maxi(12, int(roundf(btn_sound.custom_minimum_size.x * 0.20)))
	var key: String = "%s_%s_%d_%d" % [str(bgm_on), str(snd_on), pad_bgm, pad_snd]
	if key == _cached_audio_key:
		return
	_cached_audio_key = key
	btn_bgm.text = ""
	btn_sound.text = ""
	btn_bgm.icon = IC_BGM_ON if bgm_on else IC_BGM_OFF
	btn_sound.icon = IC_SND_ON if snd_on else IC_SND_OFF
	UiTheme.style_play_orb(btn_bgm, bgm_on, pad_bgm)
	UiTheme.style_play_orb(btn_sound, snd_on, pad_snd)

func _refresh_powerup_buttons() -> void:
	var counts: Dictionary = {
		"bomb": SaveManager.get_item_count("bomb"),
		"rainbow": SaveManager.get_item_count("rainbow"),
		"fire": SaveManager.get_item_count("fire"),
		"lightning": SaveManager.get_item_count("lightning"),
		"aim_line": SaveManager.get_item_count("aim_line"),
	}
	for key: String in counts.keys():
		if _badge_labels.has(key):
			var lbl: Label = _badge_labels[key] as Label
			if key == "aim_line" and aim_line_active:
				lbl.text = "ON"
			elif armed_special == key.to_upper():
				lbl.text = "ON"
			else:
				lbl.text = str(counts[key])
	if armed_special != _cached_booster_key:
		_cached_booster_key = armed_special
		UiTheme.style_booster_orb(
			btn_bomb,
			Color("#121D35"),
			Color("#FDE047") if armed_special == "BOMB" else Color("#7DD3FC"),
			Color(0.98, 0.84, 0.22, 0.72) if armed_special == "BOMB" else Color(0.22, 0.74, 0.98, 0.45)
		)
		UiTheme.style_booster_orb(
			btn_rainbow,
			Color("#2E1065"),
			Color("#FDE047") if armed_special == "RAINBOW" else Color("#F9A8D4"),
			Color(0.98, 0.84, 0.22, 0.72) if armed_special == "RAINBOW" else Color(0.92, 0.42, 0.92, 0.45)
		)
		UiTheme.style_booster_orb(
			btn_fire,
			Color("#431407"),
			Color("#FDE047") if armed_special == "FIRE" else Color("#FDBA74"),
			Color(0.98, 0.84, 0.22, 0.72) if armed_special == "FIRE" else Color(0.98, 0.52, 0.16, 0.48)
		)
		UiTheme.style_booster_orb(
			btn_lightning,
			Color("#172554"),
			Color("#FDE047") if armed_special == "LIGHTNING" else Color("#FEF08A"),
			Color(0.98, 0.84, 0.22, 0.72) if armed_special == "LIGHTNING" else Color(0.98, 0.86, 0.25, 0.48)
		)
	btn_bomb.modulate.a = 1.0 if int(counts["bomb"]) > 0 else 0.55
	btn_rainbow.modulate.a = 1.0 if int(counts["rainbow"]) > 0 else 0.55
	btn_fire.modulate.a = 1.0 if int(counts["fire"]) > 0 else 0.55
	btn_lightning.modulate.a = 1.0 if int(counts["lightning"]) > 0 else 0.55
	btn_aim.modulate.a = 1.0 if (int(counts["aim_line"]) > 0 or aim_line_active) else 0.55

func _extract_hud_title(raw_fmt: String) -> String:
	var cleaned: String = raw_fmt.replace("%ds", "").replace("%d", "").replace("#", "").replace(":", "").strip_edges()
	return cleaned.to_upper()

func _refresh_hud() -> void:
	var time_sec: int = int(ceilf(time_left))
	if game_mode == "TIMED":
		level_label.set_hud_values(_extract_hud_title(tr("UI_TIMED_SHORT")), str(GameManager.timed_stage_id))
		shots_label.set_hud_values(_extract_hud_title(tr("UI_TIME")), "%ds" % time_sec)
		shots_label.set_warning_state(time_sec <= 10)
	elif game_mode == "BOSS":
		level_label.set_hud_values(_extract_hud_title(tr("UI_BOSS_SHORT")), str(GameManager.boss_stage_id))
		shots_label.set_hud_values(_extract_hud_title(tr("UI_TIME")), "%ds" % time_sec)
		shots_label.set_warning_state(time_sec <= 10)
	elif game_mode == "SKY_FALL":
		var drop_sec: int = maxi(0, int(ceilf(skyfall_timer)))
		level_label.set_hud_values(tr("UI_SKYFALL_TITLE"), str(GameManager.skyfall_stage_id))
		shots_label.set_hud_values(tr("UI_SKYFALL_DROP"), "%ds" % drop_sec)
		shots_label.set_warning_state(drop_sec <= 3)
	else:
		level_label.set_hud_values(_extract_hud_title(tr("UI_LEVEL")), str(GameManager.current_level_id))
		shots_label.set_hud_values(_extract_hud_title(tr("UI_SHOTS")), str(shots_left))
		shots_label.set_warning_state(shots_left <= 5)
	_refresh_star_meter()
	_refresh_mode_huds()
	score_label.set_hud_values(_extract_hud_title(tr("UI_SCORE")), str(score))
	combo_label.text = (tr("UI_COMBO") % combo.streak) if combo.streak >= 2 else ""
	_refresh_audio_buttons()
	_refresh_powerup_buttons()

func _refresh_mode_huds() -> void:
	if _time_combo_panel != null:
		_time_combo_panel.visible = (game_mode == "TIMED")
		if game_mode == "TIMED":
			_time_combo_bar.value = speed_combo_timer

	if _boss_hp_panel != null:
		_boss_hp_panel.visible = (game_mode == "BOSS")
		if game_mode == "BOSS":
			_boss_hp_bar.max_value = float(maxi(1, boss_max_hp))
			_boss_hp_bar.value = float(boss_hp)

	if _skyfall_drop_panel != null:
		_skyfall_drop_panel.visible = (game_mode == "SKY_FALL")
		if game_mode == "SKY_FALL":
			_skyfall_drop_bar.max_value = maxf(1.0, skyfall_interval)
			_skyfall_drop_bar.value = clampf(skyfall_timer, 0.0, skyfall_interval)
			if _skyfall_drop_fill_sb != null:
				if _skyfall_freeze_tint_timer > 0.0:
					_skyfall_drop_fill_sb.modulate_color = Color("#67E8F9")
				elif skyfall_timer <= 3.0:
					_skyfall_drop_fill_sb.modulate_color = Color("#FB7185")
				else:
					_skyfall_drop_fill_sb.modulate_color = Color("#38BDF8")

func _refresh_star_meter() -> void:
	if _star_meter_panel == null:
		return
	var show_meter: bool = (game_mode == "CLASSIC")
	_star_meter_panel.visible = show_meter
	if not show_meter:
		return
	var cur_stars: int = GameManager.compute_classic_stars(shots_used, star_shot_limits)
	for i: int in range(_star_meter_icons.size()):
		var ic: TextureRect = _star_meter_icons[i]
		var active: bool = (i < cur_stars)
		ic.modulate = Color.WHITE if active else Color(0.24, 0.28, 0.40, 0.55)
		if cur_stars < _last_live_stars and i == cur_stars:
			var tw: Tween = create_tween()
			tw.tween_property(ic, "scale", Vector2(0.70, 0.70), 0.14).set_trans(Tween.TRANS_BACK)
			tw.tween_property(ic, "scale", Vector2.ONE, 0.12)
	_last_live_stars = cur_stars
	if _star_meter_bar != null and star_shot_limits.size() >= 3:
		var lim3: float = maxf(1.0, float(star_shot_limits[0]))
		var lim2: float = maxf(lim3 + 1.0, float(star_shot_limits[1]))
		var lim1: float = maxf(lim2 + 1.0, float(star_shot_limits[2]))
		# Linear remaining-shots bar matching compute_classic_stars(shots_used, star_shot_limits)
		_star_meter_bar.max_value = lim1
		_star_meter_bar.value = clampf(lim1 - float(shots_used), 0.0, lim1)
		# Position the 3 star markers at the exact threshold ratios on the bar
		var anchors: Array[float] = [
			0.06,
			clampf((lim1 - lim2) / lim1, 0.06, 0.94),
			clampf((lim1 - lim3) / lim1, 0.06, 0.94),
		]
		for i: int in range(mini(_star_meter_icons.size(), 3)):
			var ic: TextureRect = _star_meter_icons[i]
			ic.anchor_left = anchors[i]
			ic.anchor_right = anchors[i]

func _redraw_overlays() -> void:
	if _pod_canvas != null:
		_pod_canvas.queue_redraw()
	if _aim_canvas != null:
		_aim_canvas.queue_redraw()

func _draw_pod_and_trail() -> void:
	# 0. Visible luminous playfield bounce rails on wide screens (Tablets / Foldables where vp.x > PLAYFIELD_WIDTH)
	if layout != null and layout.viewport_size.x > ViewportAdapter.PLAYFIELD_WIDTH + 16.0:
		var left_edge: float = layout.grid_origin_x
		var right_edge: float = layout.grid_origin_x + ViewportAdapter.PLAYFIELD_WIDTH
		var rail_top: float = layout.top_wall - 8.0
		var rail_bot: float = pod_center.y + 44.0
		for rx: float in [left_edge, right_edge]:
			_pod_canvas.draw_line(Vector2(rx, rail_top), Vector2(rx, rail_bot), Color(0.49, 0.83, 0.99, 0.18), 16.0, true)
			_pod_canvas.draw_line(Vector2(rx, rail_top), Vector2(rx, rail_bot), Color(0.90, 0.97, 1.0, 0.56), 3.5, true)
			_pod_canvas.draw_circle(Vector2(rx, rail_top), 5.5, Color(0.94, 0.98, 1.0, 0.72))
			_pod_canvas.draw_circle(Vector2(rx, rail_bot), 5.5, Color(0.94, 0.98, 1.0, 0.72))

	# 1. Flight trail particles behind launched bubble (batched: GLOW_TEX first, then circles)
	for tr_p: Dictionary in _flight_trail:
		var frac: float = clampf(float(tr_p["life"]) / maxf(0.01, float(tr_p["max_life"])), 0.0, 1.0)
		var col: Color = tr_p["color"] as Color
		var rad: float = float(tr_p["rad"]) * frac
		var pos: Vector2 = tr_p["pos"] as Vector2
		_pod_canvas.draw_texture_rect(
			GLOW_TEX,
			Rect2(pos - Vector2(rad * 2.2, rad * 2.2), Vector2(rad * 4.4, rad * 4.4)),
			false,
			Color(col.r, col.g, col.b, frac * 0.65)
		)
	for tr_p: Dictionary in _flight_trail:
		var frac: float = clampf(float(tr_p["life"]) / maxf(0.01, float(tr_p["max_life"])), 0.0, 1.0)
		var rad: float = float(tr_p["rad"]) * frac
		var pos: Vector2 = tr_p["pos"] as Vector2
		_pod_canvas.draw_circle(pos, rad * 0.45, Color(1.0, 0.99, 0.95, frac * 0.85))

	# 2. Glowing cyan aura + 3D metallic dual-bubble Launcher Pod
	var recoil_vec: Vector2 = -_aim_dir * (_pod_recoil * 14.0)
	var pod_draw_center: Vector2 = pod_center + recoil_vec
	var aura_pulse: float = 270.0 + 28.0 * sin(_visual_time * 3.0)
	_pod_canvas.draw_texture_rect(
		GLOW_TEX,
		Rect2(pod_draw_center - Vector2(aura_pulse, aura_pulse) * 0.5, Vector2(aura_pulse, aura_pulse)),
		false,
		Color(0.35, 0.86, 1.0, 0.48 + 0.16 * (sin(_visual_time * 3.0) * 0.5 + 0.5))
	)
	_pod_canvas.draw_texture_rect(
		LAUNCHER_POD_TEX,
		Rect2(pod_draw_center - Vector2(128.0, 115.0), Vector2(440.0, 230.0)),
		false
	)

func _draw_aim_and_flash() -> void:
	# Glowing pulsing red Danger Line in SKY_FALL mode
	if game_mode == "SKY_FALL" and layout != null:
		var danger_y: float = _get_skyfall_danger_y()
		var lx: float = layout.grid_origin_x + 10.0
		var rx: float = layout.grid_origin_x + ViewportAdapter.PLAYFIELD_WIDTH - 10.0
		var lowest_y: float = -10000.0
		for b_chk: Bubble in grid.cells.values():
			lowest_y = maxf(lowest_y, b_chk.global_position.y + 38.0)
		var dist_to_danger: float = (danger_y - lowest_y) if lowest_y > -5000.0 else 999.0
		var near_factor: float = clampf(1.0 - (dist_to_danger / 180.0), 0.0, 1.0) if dist_to_danger < 180.0 else 0.0
		var pulse_freq: float = lerpf(3.2, 12.0, near_factor)
		var pulse: float = 0.5 + 0.5 * sin(_visual_time * pulse_freq)
		var glow_w: float = lerpf(12.0, 26.0, near_factor) * (0.85 + 0.30 * pulse)
		var core_w: float = lerpf(3.5, 7.0, near_factor)
		var glow_a: float = lerpf(0.24, 0.62, near_factor) * (0.70 + 0.30 * pulse)
		var core_a: float = lerpf(0.68, 0.98, near_factor) * (0.82 + 0.18 * pulse)
		_aim_canvas.draw_line(Vector2(lx, danger_y), Vector2(rx, danger_y), Color(1.0, 0.16, 0.26, glow_a), glow_w, true)
		_aim_canvas.draw_line(Vector2(lx, danger_y), Vector2(rx, danger_y), Color(1.0, 0.45, 0.52, core_a), core_w, true)
		_aim_canvas.draw_line(Vector2(lx, danger_y), Vector2(rx, danger_y), Color(1.0, 0.92, 0.94, core_a * 0.72), 1.6, true)

	# Boss Core expanding energy shock rings when Boss shifts color or takes damage
	for wr: Dictionary in _boss_wave_rings:
		var t: float = float(wr["t"])
		if t < 0.0:
			continue
		var frac: float = clampf(t / maxf(0.01, float(wr["dur"])), 0.0, 1.0)
		var inv: float = 1.0 - frac
		var rad: float = lerpf(92.0, float(wr["max_r"]), 1.0 - pow(inv, 2.0))
		var col: Color = wr["col"] as Color
		var wpos: Vector2 = wr["pos"] as Vector2
		_aim_canvas.draw_arc(wpos, rad, 0.0, TAU, 48, Color(col.r, col.g, col.b, inv * 0.45), 22.0 * inv, true)
		_aim_canvas.draw_arc(wpos, rad, 0.0, TAU, 48, Color(1.0, 0.96, 0.92, inv * 0.92), 8.0 * inv, true)

	# Muzzle flash glow when shooting
	if _muzzle_flash > 0.02:
		var mf_sz: float = lerpf(160.0, 72.0, _muzzle_flash)
		_aim_canvas.draw_texture_rect(
			SPARKLE_TEX,
			Rect2(shooter_pos - Vector2(mf_sz, mf_sz) * 0.5, Vector2(mf_sz, mf_sz)),
			false,
			Color(0.82, 0.96, 1.0, _muzzle_flash * 0.92)
		)

	# 3. Animated marching glowing aiming dots + glowing arrowhead + hex landing preview
	if _aim_points.size() >= 2:
		var aim_col: Color = current_bubble_preview.get_fx_color()
		var seg_spacing: float = 34.0
		var march_offset: float = fmod(_visual_time * 95.0, seg_spacing)
		var accum: float = 0.0
		var next_dot_d: float = 42.0 + march_offset
		var total_dist: float = 0.0
		for k: int in range(_aim_points.size() - 1):
			total_dist += _aim_points[k].distance_to(_aim_points[k + 1])

		var dot_positions: PackedVector2Array = PackedVector2Array()
		var dot_radii: PackedFloat32Array = PackedFloat32Array()
		var dot_alphas: PackedFloat32Array = PackedFloat32Array()
		for k: int in range(_aim_points.size() - 1):
			var a: Vector2 = _aim_points[k]
			var b: Vector2 = _aim_points[k + 1]
			var seg_len: float = a.distance_to(b)
			if seg_len < 0.01:
				continue
			while next_dot_d <= accum + seg_len and next_dot_d < total_dist - 36.0:
				var t: float = (next_dot_d - accum) / seg_len
				var p: Vector2 = a.lerp(b, t)
				var prog: float = clampf(next_dot_d / maxf(1.0, total_dist), 0.0, 1.0)
				dot_positions.append(p)
				dot_radii.append(lerpf(7.6, 5.4, prog))
				dot_alphas.append(lerpf(0.96, 0.62, prog))
				next_dot_d += seg_spacing
			accum += seg_len

		# Pass 1: batched GLOW_TEX halos
		for di: int in range(dot_positions.size()):
			var p: Vector2 = dot_positions[di]
			var dot_r: float = dot_radii[di]
			var alpha: float = dot_alphas[di]
			_aim_canvas.draw_texture_rect(
				GLOW_TEX,
				Rect2(p - Vector2(dot_r * 3.4, dot_r * 3.4), Vector2(dot_r * 6.8, dot_r * 6.8)),
				false,
				Color(aim_col.r, aim_col.g, aim_col.b, alpha * 0.62)
			)
		# Pass 2: crisp inner white dots
		for di: int in range(dot_positions.size()):
			_aim_canvas.draw_circle(dot_positions[di], dot_radii[di], Color(1.0, 0.99, 0.94, dot_alphas[di]))

		# Highlight wall bounce contact points on left/right playfield edges
		if layout != null:
			var left_edge: float = layout.grid_origin_x
			var right_edge: float = layout.grid_origin_x + ViewportAdapter.PLAYFIELD_WIDTH
			for k: int in range(1, _aim_points.size() - 1):
				var bp: Vector2 = _aim_points[k]
				var is_left_bounce: bool = absf(bp.x - layout.left_wall) <= 1.5
				var is_right_bounce: bool = absf(bp.x - layout.right_wall) <= 1.5
				if is_left_bounce or is_right_bounce:
					var wx: float = left_edge if is_left_bounce else right_edge
					var wpt := Vector2(wx, bp.y)
					_aim_canvas.draw_texture_rect(
						GLOW_TEX,
						Rect2(wpt - Vector2(36.0, 56.0), Vector2(72.0, 112.0)),
						false,
						Color(aim_col.r, aim_col.g, aim_col.b, 0.65)
					)
					_aim_canvas.draw_line(Vector2(wx, bp.y - 26.0), Vector2(wx, bp.y + 26.0), Color(1.0, 0.99, 0.95, 0.92), 5.0, true)

		# Luminous arrowhead at the tip of trajectory
		var tip: Vector2 = _aim_points[_aim_points.size() - 1]
		var prev_pt: Vector2 = _aim_points[_aim_points.size() - 2]
		var tip_dir: Vector2 = (tip - prev_pt).normalized()
		if tip_dir.length_squared() > 0.1:
			var perp: Vector2 = Vector2(-tip_dir.y, tip_dir.x)
			var arrow_poly := PackedVector2Array([
				tip + tip_dir * 10.0,
				tip - tip_dir * 22.0 + perp * 16.0,
				tip - tip_dir * 13.0,
				tip - tip_dir * 22.0 - perp * 16.0,
			])
			_aim_canvas.draw_colored_polygon(arrow_poly, Color(1.0, 0.99, 0.94, 0.96))

		# Glowing landing cell halo preview
		if _has_aim_target:
			var pulse_r: float = 38.0 + 4.0 * sin(_visual_time * 7.0)
			_aim_canvas.draw_texture_rect(
				GLOW_TEX,
				Rect2(_aim_target_world - Vector2(72.0, 72.0), Vector2(144.0, 144.0)),
				false,
				Color(aim_col.r, aim_col.g, aim_col.b, 0.62)
			)
			_aim_canvas.draw_arc(_aim_target_world, pulse_r, 0.0, TAU, 32, Color(1.0, 0.99, 0.92, 0.88), 4.2, true)
			_aim_canvas.draw_circle(_aim_target_world, 28.0, Color(aim_col.r, aim_col.g, aim_col.b, 0.30))

		# Live Blast & Cascading Drop Highlights while aiming an armed special booster
		if not armed_special.is_empty():
			_draw_blast_highlights(armed_special, _aim_points, _aim_target_world, _preview_direct, _preview_drops, _preview_total)

	# 4. First-Time Auto-Hint Trajectory + Blast Highlight (before player touches to aim)
	if not _is_aiming and bool(_active_hint.get("valid", false)):
		_draw_auto_hint_overlay()

func _get_booster_highlight_colors(special_type: String) -> Array[Color]:
	match special_type:
		"BOMB":
			return [Color("#FB923C"), Color("#EF4444")]
		"RAINBOW":
			var c_hsv: Color = Color.from_hsv(fmod(_visual_time * 0.6, 1.0), 0.85, 1.0)
			return [c_hsv, Color("#FFFFFF")]
		"FIRE":
			return [Color("#F97316"), Color("#FDE047")]
		"LIGHTNING":
			return [Color("#38BDF8"), Color("#FEF08A")]
	return [Color("#6EE7B7"), Color("#FEF08A")]

func _draw_auto_hint_overlay() -> void:
	var pts: PackedVector2Array = _active_hint.get("aim_points", PackedVector2Array())
	var sp_type: String = str(_active_hint.get("special", ""))
	var cols: Array[Color] = _get_booster_highlight_colors(sp_type)
	var main_col: Color = cols[0]
	var pulse: float = 0.65 + 0.35 * sin(_visual_time * 5.8)

	# Pulsing golden/cyan dashed trajectory along hint aim_points
	if pts.size() >= 2:
		var dash_step: float = 36.0
		var march: float = fmod(_visual_time * 84.0, dash_step)
		for k: int in range(pts.size() - 1):
			var a: Vector2 = pts[k]
			var b: Vector2 = pts[k + 1]
			var seg_len: float = a.distance_to(b)
			if seg_len < 1.0:
				continue
			var dir_seg: Vector2 = (b - a) / seg_len
			var d: float = march
			while d + 16.0 <= seg_len:
				var p0: Vector2 = a + dir_seg * d
				var p1: Vector2 = a + dir_seg * (d + 16.0)
				_aim_canvas.draw_line(p0, p1, Color(main_col.r, main_col.g, main_col.b, 0.42 * pulse), 10.0, true)
				_aim_canvas.draw_line(p0, p1, Color(1.0, 0.97, 0.72, 0.92 * pulse), 4.2, true)
				d += dash_step

	# Animated directional chevron near shooter_pos pointing along hint dir
	var hint_dir: Vector2 = _active_hint.get("dir", Vector2.UP) as Vector2
	if hint_dir.length_squared() > 0.1:
		var chev_offset: float = 82.0 + 14.0 * sin(_visual_time * 6.2)
		var chev_pos: Vector2 = shooter_pos + hint_dir.normalized() * chev_offset
		var perp: Vector2 = Vector2(-hint_dir.y, hint_dir.x).normalized()
		var chev_poly := PackedVector2Array([
			chev_pos + hint_dir * 20.0,
			chev_pos - hint_dir * 12.0 + perp * 20.0,
			chev_pos - hint_dir * 3.0,
			chev_pos - hint_dir * 12.0 - perp * 20.0,
		])
		_aim_canvas.draw_colored_polygon(chev_poly, Color(1.0, 0.94, 0.48, 0.95))

	# Pulsing target reticle at target_world
	var target_w: Vector2 = _active_hint.get("target_world", shooter_pos) as Vector2
	var ret_r: float = 46.0 + 6.0 * sin(_visual_time * 6.5)
	_aim_canvas.draw_arc(target_w, ret_r, 0.0, TAU, 36, Color(1.0, 0.95, 0.55, 0.90), 4.5, true)
	for tick_i: int in range(4):
		var ang: float = _visual_time * 1.4 + float(tick_i) * (PI * 0.5)
		var t_dir := Vector2(cos(ang), sin(ang))
		_aim_canvas.draw_line(target_w + t_dir * (ret_r - 10.0), target_w + t_dir * (ret_r + 12.0), Color("#FEF08A"), 4.0, true)

	if sp_type != "AIM_LINE":
		var direct_arr: Array[Vector2i] = _active_hint.get("direct", [] as Array[Vector2i])
		var drops_arr: Array[Vector2i] = _active_hint.get("drops", [] as Array[Vector2i])
		var tot_cnt: int = int(_active_hint.get("total", 0))
		_draw_blast_highlights(sp_type, pts, target_w, direct_arr, drops_arr, tot_cnt)

func _draw_blast_highlights(
	special_type: String,
	pts: PackedVector2Array,
	target_world: Vector2,
	direct: Array[Vector2i],
	drops: Array[Vector2i],
	total: int
) -> void:
	var cols: Array[Color] = _get_booster_highlight_colors(special_type)
	var main_col: Color = cols[0]
	var accent_col: Color = cols[1]
	var sc_board: float = board_pivot.scale.x

	# Booster-specific area beam overlays (FIRE beam / LIGHTNING row bar)
	if special_type == "FIRE" and pts.size() >= 2:
		for k: int in range(pts.size() - 1):
			_aim_canvas.draw_line(pts[k], pts[k + 1], Color(main_col.r, main_col.g, main_col.b, 0.18), 96.0, true)
			_aim_canvas.draw_line(pts[k], pts[k + 1], Color(accent_col.r, accent_col.g, accent_col.b, 0.30), 32.0, true)
	elif special_type == "LIGHTNING" and layout != null and not direct.is_empty():
		var p0: Vector2
		var p1: Vector2
		if is_shape_mode:
			var first_local: Vector2 = grid.cell_to_local(direct[0])
			var local_y: float = first_local.y
			var min_x: float = first_local.x
			var max_x: float = first_local.x
			for c: Vector2i in direct:
				if c.y == direct[0].y:
					var cx: float = grid.cell_to_local(c).x
					min_x = minf(min_x, cx)
					max_x = maxf(max_x, cx)
			min_x -= HexGrid.BUBBLE_DIAMETER * 0.75
			max_x += HexGrid.BUBBLE_DIAMETER * 0.75
			p0 = board_pivot.to_global(Vector2(min_x, local_y))
			p1 = board_pivot.to_global(Vector2(max_x, local_y))
		else:
			var row_y: float = board_pivot.to_global(grid.cell_to_local(direct[0])).y
			var lx: float = layout.grid_origin_x + 8.0
			var rx: float = layout.grid_origin_x + ViewportAdapter.PLAYFIELD_WIDTH - 8.0
			p0 = Vector2(lx, row_y)
			p1 = Vector2(rx, row_y)
		_aim_canvas.draw_line(p0, p1, Color(main_col.r, main_col.g, main_col.b, 0.20), 68.0, true)
		_aim_canvas.draw_line(p0, p1, Color(accent_col.r, accent_col.g, accent_col.b, 0.55), 5.0, true)

	# Direct blast cell highlights
	var ring_r: float = (44.0 + 3.5 * sin(_visual_time * 8.0)) * sc_board
	for cell: Vector2i in direct:
		if not grid.cells.has(cell):
			continue
		var cw: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
		_aim_canvas.draw_circle(cw, ring_r * 0.92, Color(main_col.r, main_col.g, main_col.b, 0.24))
		_aim_canvas.draw_arc(cw, ring_r, 0.0, TAU, 28, Color(accent_col.r, accent_col.g, accent_col.b, 0.92), 5.5, true)

	# Bonus cascading drop cell highlights
	var drop_r: float = (42.0 + 2.5 * cos(_visual_time * 7.0)) * sc_board
	for cell: Vector2i in drops:
		if not grid.cells.has(cell):
			continue
		var cw_d: Vector2 = board_pivot.to_global(grid.cell_to_local(cell))
		_aim_canvas.draw_circle(cw_d, drop_r * 0.85, Color(0.55, 0.90, 1.0, 0.16))
		_aim_canvas.draw_arc(cw_d, drop_r, 0.0, TAU, 24, Color(0.75, 0.95, 1.0, 0.85), 3.5, true)

	# High-contrast "+N" predicted total pill badge near impact
	if total > 0:
		var font: Font = UiTheme.get_cartoon_font()
		if font != null:
			var label_str: String = "+%d" % total
			var f_sz: int = 32
			var txt_sz: Vector2 = font.get_string_size(label_str, HORIZONTAL_ALIGNMENT_LEFT, -1.0, f_sz)
			var pill_w: float = maxf(94.0, txt_sz.x + 34.0)
			var pill_h: float = 48.0
			var badge_center: Vector2 = target_world + Vector2(0.0, -68.0)
			if layout != null:
				badge_center.x = clampf(badge_center.x, layout.left_wall + pill_w * 0.5, layout.right_wall - pill_w * 0.5)
				badge_center.y = maxf(layout.top_wall + pill_h * 0.5 + 6.0, badge_center.y)
			var pill_rect := Rect2(badge_center - Vector2(pill_w * 0.5, pill_h * 0.5), Vector2(pill_w, pill_h))
			_aim_canvas.draw_rect(pill_rect, Color(0.05, 0.11, 0.24, 0.90), true)
			_aim_canvas.draw_rect(pill_rect, Color("#FDE047"), false, 3.0)
			var ascent: float = font.get_ascent(f_sz)
			var txt_pos := Vector2(badge_center.x - txt_sz.x * 0.5, badge_center.y + ascent * 0.36)
			font.draw_string_outline(_aim_canvas.get_canvas_item(), txt_pos, label_str, HORIZONTAL_ALIGNMENT_LEFT, -1.0, f_sz, 7, Color("#78350F"))
			font.draw_string(_aim_canvas.get_canvas_item(), txt_pos, label_str, HORIZONTAL_ALIGNMENT_LEFT, -1.0, f_sz, Color("#FEF08A"))
