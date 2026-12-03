extends Control

const IC_BACK: Texture2D = preload("res://assets/ui/ic_back.svg")
const IC_BGM_ON: Texture2D = preload("res://assets/ui/ic_bgm_on.svg")
const IC_BGM_OFF: Texture2D = preload("res://assets/ui/ic_bgm_off.svg")
const IC_SND_ON: Texture2D = preload("res://assets/ui/ic_sound_on.svg")
const IC_SND_OFF: Texture2D = preload("res://assets/ui/ic_sound_off.svg")
const PLAY_ORB_TEX: Texture2D = preload("res://assets/sprites/btn_play_orb.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const COIN_TEX: Texture2D = preload("res://assets/sprites/icon_coin.png")
const DRAG_THRESHOLD: float = 14.0

@onready var scroll: ScrollContainer = $MapScroll
@onready var stage_map: Control = $MapScroll/StageMapView
@onready var top_hud: Control = $UiOverlay/TopHud
@onready var btn_back: Button = $UiOverlay/TopHud/BtnBack
@onready var coin_pill: PanelContainer = $UiOverlay/TopHud/CoinPill
@onready var coin_icon: TextureRect = $UiOverlay/TopHud/CoinPill/CoinRow/CoinIcon
@onready var coins_label: Label = $UiOverlay/TopHud/CoinPill/CoinRow/CoinsLabel
@onready var btn_bgm: Button = $UiOverlay/TopHud/BtnBgm
@onready var btn_sound: Button = $UiOverlay/TopHud/BtnSound
@onready var btn_play: Button = $UiOverlay/BtnPlay
@onready var play_aura: TextureRect = $UiOverlay/PlayAura
@onready var foliage_left: TextureRect = $UiOverlay/FoliageLeft
@onready var foliage_right: TextureRect = $UiOverlay/FoliageRight

var _time: float = 0.0
var _pointer_down: bool = false
var _drag_touch_index: int = -1
var _is_dragging_map: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _last_drag_y: float = 0.0
var _scroll_y_float: float = 0.0
var _scroll_velocity: float = 0.0

func _ready() -> void:
	AdManager.show_banner()
	scroll.follow_focus = false
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if stage_map.has_signal("level_selected"):
		stage_map.connect("level_selected", _on_level_selected)
	EventBus.banner_height_changed.connect(_adjust_play_button)
	EventBus.coins_updated.connect(func(_c: int) -> void: _refresh_ui())
	EventBus.settings_changed.connect(_refresh_ui)
	get_viewport().size_changed.connect(_apply_adaptive_layout)
	_apply_adaptive_layout()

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
	UiTheme.style_game_text(coins_label, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 7, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))

	UiTheme.style_booster_orb(btn_back, Color("#1E293B"), Color("#94A3B8"), Color(0.35, 0.55, 0.85, 0.35))
	btn_back.icon = IC_BACK
	btn_back.text = ""
	for b: Button in [btn_back, btn_bgm, btn_sound]:
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
		UiTheme.attach_press_bounce(b)

	# Clean transparent style on Play Orb so only our 3D golden orb & glow are visible
	var empty_sb := StyleBoxEmpty.new()
	for st: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn_play.add_theme_stylebox_override(st, empty_sb)
	btn_play.icon = PLAY_ORB_TEX
	btn_play.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_play.expand_icon = true
	btn_play.text = ""
	btn_play.pivot_offset = Vector2(98.0, 98.0)

	play_aura.texture = GLOW_TEX
	play_aura.modulate = Color(1.0, 0.84, 0.35, 0.78)

	var tw_play: Tween = create_tween().set_loops()
	tw_play.tween_property(btn_play, "scale", Vector2(1.06, 1.06), 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw_play.tween_property(btn_play, "scale", Vector2.ONE, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_refresh_ui()
	call_deferred("_scroll_to_current_level")

func _process(delta: float) -> void:
	_time += delta
	# Gentle breathing aura behind Play Orb + subtle wind sway on corner foliage
	var aura_sc: float = 0.96 + 0.12 * sin(_time * 2.8)
	play_aura.scale = Vector2(aura_sc, aura_sc)
	play_aura.modulate.a = 0.56 + 0.24 * (sin(_time * 2.8) * 0.5 + 0.5)
	foliage_left.rotation = sin(_time * 1.15) * 0.028
	foliage_right.rotation = sin(_time * 1.15 + 1.4) * 0.028

	# Exponential inertia decay for smooth map scrolling
	if not _pointer_down and absf(_scroll_velocity) >= 12.0:
		var max_s: float = _get_max_scroll()
		_scroll_y_float = clampf(_scroll_y_float + _scroll_velocity * delta, 0.0, max_s)
		scroll.scroll_vertical = int(roundf(_scroll_y_float))
		if _scroll_y_float <= 0.0 or _scroll_y_float >= max_s:
			_scroll_velocity = 0.0
		else:
			_scroll_velocity *= exp(-8.0 * delta)
			if absf(_scroll_velocity) < 12.0:
				_scroll_velocity = 0.0

func _is_over_overlay_buttons(pos: Vector2) -> bool:
	for b: Button in [btn_back, btn_bgm, btn_sound, btn_play]:
		if b != null and b.visible and b.get_global_rect().has_point(pos):
			return true
	return false

func _get_max_scroll() -> float:
	var content_h: float = maxf(stage_map.size.y, stage_map.custom_minimum_size.y)
	return maxf(0.0, content_h - scroll.size.y)

func _begin_map_press(pos: Vector2, touch_idx: int) -> void:
	if not scroll.get_global_rect().has_point(pos) or _is_over_overlay_buttons(pos):
		return
	_pointer_down = true
	_drag_touch_index = touch_idx
	_is_dragging_map = false
	_drag_start_pos = pos
	_last_drag_y = pos.y
	_scroll_y_float = float(scroll.scroll_vertical)
	_scroll_velocity = 0.0

func _move_map_drag(pos: Vector2) -> void:
	if not _pointer_down:
		return
	if not _is_dragging_map:
		if absf(pos.y - _drag_start_pos.y) > DRAG_THRESHOLD:
			_is_dragging_map = true
			_last_drag_y = pos.y
			_scroll_y_float = float(scroll.scroll_vertical)
		else:
			return
	var dy: float = pos.y - _last_drag_y
	_last_drag_y = pos.y
	var max_s: float = _get_max_scroll()
	_scroll_y_float = clampf(_scroll_y_float - dy, 0.0, max_s)
	scroll.scroll_vertical = int(roundf(_scroll_y_float))
	var dt: float = maxf(0.004, get_process_delta_time())
	var inst_vel: float = -dy / dt
	_scroll_velocity = lerpf(_scroll_velocity, clampf(inst_vel, -4800.0, 4800.0), 0.55)
	get_viewport().set_input_as_handled()

func _end_map_press() -> void:
	if not _pointer_down:
		return
	_pointer_down = false
	_drag_touch_index = -1
	if _is_dragging_map:
		get_viewport().set_input_as_handled()
		call_deferred("_clear_dragging_flag")

func _clear_dragging_flag() -> void:
	_is_dragging_map = false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if not _pointer_down:
				_begin_map_press(touch.position, touch.index)
		elif _pointer_down and touch.index == _drag_touch_index:
			_end_map_press()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if _pointer_down and drag.index == _drag_touch_index:
			_move_map_drag(drag.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _drag_touch_index == -1:
				_begin_map_press(mb.position, -1)
			elif not mb.pressed and _drag_touch_index == -1:
				_end_map_press()
		elif mb.pressed and scroll.get_global_rect().has_point(mb.position):
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_scroll_y_float = clampf(float(scroll.scroll_vertical) - 96.0, 0.0, _get_max_scroll())
				scroll.scroll_vertical = int(roundf(_scroll_y_float))
				_scroll_velocity = 0.0
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_scroll_y_float = clampf(float(scroll.scroll_vertical) + 96.0, 0.0, _get_max_scroll())
				scroll.scroll_vertical = int(roundf(_scroll_y_float))
				_scroll_velocity = 0.0
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _pointer_down and _drag_touch_index == -1:
			_move_map_drag((event as InputEventMouseMotion).position)

func _on_level_selected(lv: int) -> void:
	if _is_dragging_map:
		return
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.start_level(lv)

func _apply_adaptive_layout() -> void:
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		AdManager.get_banner_safe_height()
	)
	top_hud.offset_top = layout.safe_top
	top_hud.offset_bottom = layout.safe_top + 86.0
	top_hud.offset_left = maxf(24.0, maxf(layout.safe_left + 16.0, layout.content_margin_x * 0.5))
	top_hud.offset_right = -maxf(24.0, maxf(layout.safe_right + 16.0, layout.content_margin_x * 0.5))

	var banner_h: float = float(AdManager.get_banner_safe_height())
	var pad: float = layout.safe_bottom + banner_h + 36.0
	btn_play.offset_bottom = -pad
	btn_play.offset_top = -pad - 196.0
	btn_play.offset_left = -98.0
	btn_play.offset_right = 98.0
	play_aura.offset_bottom = -pad + 54.0
	play_aura.offset_top = -pad - 250.0
	play_aura.offset_left = -152.0
	play_aura.offset_right = 152.0
	# Root decorative corner branches flush to the true bottom corners of the screen
	foliage_left.offset_bottom = 24.0
	foliage_left.offset_top = -376.0
	foliage_right.offset_bottom = 24.0
	foliage_right.offset_top = -376.0
	call_deferred("_clamp_scroll_bounds")

func _clamp_scroll_bounds() -> void:
	if scroll == null or stage_map == null:
		return
	var max_s: float = _get_max_scroll()
	_scroll_y_float = clampf(float(scroll.scroll_vertical), 0.0, max_s)
	scroll.scroll_vertical = int(roundf(_scroll_y_float))

func _scroll_to_current_level() -> void:
	await get_tree().process_frame
	var vp_h: float = scroll.size.y if scroll.size.y > 100.0 else get_viewport_rect().size.y
	var max_scroll: float = _get_max_scroll()
	var target_y: float = clampf(stage_map.get_current_level_y() - vp_h * 0.55, 0.0, max_scroll)
	_scroll_y_float = target_y
	scroll.scroll_vertical = int(roundf(target_y))

func _adjust_play_button(_banner_h: int) -> void:
	_apply_adaptive_layout()

func _refresh_ui() -> void:
	btn_back.text = ""
	coins_label.text = str(int(SaveManager.data.get("coins", 0)))
	var bgm_on: bool = SaveManager.is_bgm_enabled()
	var snd_on: bool = SaveManager.is_sound_enabled()
	btn_bgm.text = ""
	btn_sound.text = ""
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
	btn_play.text = ""

func _on_back_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	GameManager.go_to_mode_hub()

func _on_bgm_pressed() -> void:
	SaveManager.toggle_bgm()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_sound_pressed() -> void:
	SaveManager.toggle_all_sound()
	EventBus.sfx_requested.emit("ui_click", 1.0)

func _on_play_pressed() -> void:
	EventBus.sfx_requested.emit("ui_click", 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(btn_play, "scale", Vector2(0.88, 0.88), 0.06)
	tw.tween_property(btn_play, "scale", Vector2(1.06, 1.06), 0.08)
	tw.tween_callback(func() -> void:
		GameManager.start_level(int(SaveManager.data.get("unlocked_level", 1)))
	)
