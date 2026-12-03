class_name SkyPopupCard
extends Control

## Reusable SkyPop 3D cartoon cloud-framed popup shell.
## - Respects OS Safe Area (notch/punch-hole/gesture bar) and viewport resize dynamically.
## - Uses 100% Container layout + auto ScrollContainer clamping so content never clips on short screens.
## - Sets MOUSE_FILTER_IGNORE on all decorative chrome and blocks bleed-through touches on dim backdrop.

signal closed

const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const CLOUD_TEX: Texture2D = preload("res://assets/ui/cloud_puff.svg")

const THEMES: Dictionary = {
	"VICTORY": {
		"card_bg": Color(0.08, 0.24, 0.48, 0.96),
		"card_border": Color("#FDE047"),
		"card_rim": Color("#FEF9C3"),
		"ribbon_bg": Color("#EA580C"),
		"ribbon_border": Color("#FDE047"),
		"title_col": Color("#FFFBEB"),
		"title_outline": Color("#9A3412"),
		"aura_col": Color(1.0, 0.84, 0.28, 0.55),
	},
	"DEFEAT": {
		"card_bg": Color(0.11, 0.17, 0.36, 0.96),
		"card_border": Color("#7DD3FC"),
		"card_rim": Color("#BAE6FD"),
		"ribbon_bg": Color("#BE123C"),
		"ribbon_border": Color("#FDA4AF"),
		"title_col": Color("#FFF1F2"),
		"title_outline": Color("#881337"),
		"aura_col": Color(0.45, 0.72, 1.0, 0.42),
	},
	"QUEST": {
		"card_bg": Color(0.10, 0.20, 0.44, 0.96),
		"card_border": Color("#A5B4FC"),
		"card_rim": Color("#E0E7FF"),
		"ribbon_bg": Color("#6D28D9"),
		"ribbon_border": Color("#E9D5FF"),
		"title_col": Color("#FEF08A"),
		"title_outline": Color("#3B0764"),
		"aura_col": Color(0.68, 0.52, 1.0, 0.46),
	},
	"SHOP": {
		"card_bg": Color(0.09, 0.22, 0.44, 0.96),
		"card_border": Color("#FCD34D"),
		"card_rim": Color("#FEF3C7"),
		"ribbon_bg": Color("#D97706"),
		"ribbon_border": Color("#FEF08A"),
		"title_col": Color("#FFFBEB"),
		"title_outline": Color("#78350F"),
		"aura_col": Color(1.0, 0.76, 0.25, 0.48),
	},
}

var _theme_id: String = "QUEST"
var _dim_rect: ColorRect
var _safe_margin: MarginContainer
var _center_box: CenterContainer
var _card_panel: PanelContainer
var _chrome_overlay: Control
var _header_bar: PanelContainer
var _header_row: HBoxContainer
var _title_label: Label
var _header_icon: TextureRect
var _close_btn: Button
var _scroll: ScrollContainer
var _body_vbox: VBoxContainer
var _footer_vbox: VBoxContainer
var _card_style: StyleBoxFlat
var _header_style: StyleBoxFlat
var _root_vb: VBoxContainer
var _sparkles: Array[Dictionary] = []
var _anim_time: float = 0.0
var _is_closing: bool = false
var _dismiss_on_dim: bool = false
var _allow_back_close: bool = false
var _preferred_body_h: float = 0.0
var _ui_scale: float = 1.0
var _scroll_dragging: bool = false
var _scroll_pointer_down: bool = false
var _scroll_touch_idx: int = -1
var _scroll_start_y: float = 0.0
var _scroll_last_y: float = 0.0
var _scroll_float_y: float = 0.0

var body_vbox: VBoxContainer:
	get:
		return _body_vbox

var footer_vbox: VBoxContainer:
	get:
		return _footer_vbox

var header_row: HBoxContainer:
	get:
		return _header_row

var card_panel: PanelContainer:
	get:
		return _card_panel

func setup(
	theme_id: String,
	title_text: String,
	header_icon_tex: Texture2D = null,
	show_close_orb: bool = true,
	dismiss_on_dim: bool = false
) -> void:
	_theme_id = theme_id if THEMES.has(theme_id) else "QUEST"
	_dismiss_on_dim = dismiss_on_dim
	_allow_back_close = show_close_orb or dismiss_on_dim
	var pal: Dictionary = THEMES[_theme_id]

	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	# 1. Dim backdrop that blocks all touch bleed-through to underlying scene
	_dim_rect = ColorRect.new()
	_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim_rect.color = Color(0.03, 0.07, 0.18, 0.0)
	_dim_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	if _dismiss_on_dim:
		_dim_rect.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
				close_popup()
			elif ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
				close_popup()
		)
	add_child(_dim_rect)

	# 2. Safe-area MarginContainer -> CenterContainer
	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_margin)

	_center_box = CenterContainer.new()
	_center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_margin.add_child(_center_box)

	# 3. Main SkyPop 3D glossy card
	_card_panel = PanelContainer.new()
	_card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = pal["card_bg"] as Color
	_card_style.border_color = pal["card_border"] as Color
	_card_style.set_border_width_all(5)
	_card_style.border_width_bottom = 12
	_card_style.set_corner_radius_all(38)
	_card_style.content_margin_left = 30
	_card_style.content_margin_right = 30
	_card_style.content_margin_top = 28
	_card_style.content_margin_bottom = 28
	_card_style.shadow_color = Color(0.01, 0.05, 0.16, 0.62)
	_card_style.shadow_size = 28
	_card_style.shadow_offset = Vector2(0, 12)
	_card_panel.add_theme_stylebox_override("panel", _card_style)
	_center_box.add_child(_card_panel)

	# Decorative SkyPop clouds, top gloss highlight & animated twinkling stars (MOUSE_FILTER_IGNORE)
	_chrome_overlay = Control.new()
	_chrome_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chrome_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chrome_overlay.z_index = 0
	_chrome_overlay.draw.connect(_draw_card_chrome)
	_card_panel.add_child(_chrome_overlay)

	_sparkles = [
		{"rx": 0.05, "ry": 0.03, "sz": 34.0, "phase": 0.2},
		{"rx": 0.94, "ry": 0.04, "sz": 30.0, "phase": 1.7},
		{"rx": 0.03, "ry": 0.88, "sz": 24.0, "phase": 3.1},
		{"rx": 0.96, "ry": 0.84, "sz": 26.0, "phase": 4.4},
	]

	_root_vb = VBoxContainer.new()
	_root_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vb.add_theme_constant_override("separation", 20)
	_card_panel.add_child(_root_vb)

	# 4. Glossy Ribbon Header Banner
	var header_outer := HBoxContainer.new()
	header_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_outer.add_theme_constant_override("separation", 14)
	header_outer.alignment = BoxContainer.ALIGNMENT_CENTER
	_root_vb.add_child(header_outer)

	_header_bar = PanelContainer.new()
	_header_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_style = StyleBoxFlat.new()
	_header_style.bg_color = pal["ribbon_bg"] as Color
	_header_style.border_color = pal["ribbon_border"] as Color
	_header_style.set_border_width_all(3)
	_header_style.border_width_top = 4
	_header_style.border_width_bottom = 9
	_header_style.set_corner_radius_all(28)
	_header_style.content_margin_left = 22
	_header_style.content_margin_right = 22
	_header_style.content_margin_top = 12
	_header_style.content_margin_bottom = 14
	_header_style.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	_header_style.shadow_size = 10
	_header_style.shadow_offset = Vector2(0, 4)
	_header_bar.add_theme_stylebox_override("panel", _header_style)
	header_outer.add_child(_header_bar)

	_header_row = HBoxContainer.new()
	_header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_header_row.add_theme_constant_override("separation", 14)
	_header_bar.add_child(_header_row)

	if header_icon_tex != null:
		_header_icon = TextureRect.new()
		_header_icon.texture = header_icon_tex
		_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_header_icon.custom_minimum_size = Vector2(76.0, 76.0)
		_header_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_header_row.add_child(_header_icon)

	_title_label = Label.new()
	_title_label.text = title_text
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 50)
	UiTheme.style_cartoon_title(_title_label, pal["title_col"] as Color, pal["title_outline"] as Color, 8)
	_header_row.add_child(_title_label)

	if show_close_orb:
		_close_btn = Button.new()
		_close_btn.text = "✕"
		_close_btn.custom_minimum_size = Vector2(98.0, 98.0)
		_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_close_btn.add_theme_font_size_override("font_size", 44)
		UiTheme.style_top_orb(_close_btn, Color("#DC2626"), Color("#FECACA"), Color(0.95, 0.25, 0.25, 0.45), 49, 8)
		_close_btn.add_theme_font_override("font", UiTheme.get_cartoon_font())
		_close_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
		_close_btn.add_theme_color_override("font_outline_color", Color("#7F1D1D"))
		_close_btn.add_theme_constant_override("outline_size", 7)
		UiTheme.attach_press_bounce(_close_btn)
		_close_btn.pressed.connect(func() -> void:
			EventBus.sfx_requested.emit("ui_click", 1.0)
			close_popup()
		)
		header_outer.add_child(_close_btn)

	# 5. Scrollable Body Container (prevents clipping on short/split screens)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = false
	_root_vb.add_child(_scroll)

	_body_vbox = VBoxContainer.new()
	_body_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vbox.add_theme_constant_override("separation", 18)
	_body_vbox.minimum_size_changed.connect(func() -> void: call_deferred("_apply_safe_layout"))
	_scroll.add_child(_body_vbox)

	# 6. Footer CTA Area (stays anchored cleanly in Android Thumb Zone)
	_footer_vbox = VBoxContainer.new()
	_footer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_vbox.add_theme_constant_override("separation", 14)
	_footer_vbox.child_entered_tree.connect(func(_n: Node) -> void: call_deferred("_apply_safe_layout"))
	_root_vb.add_child(_footer_vbox)

func set_preferred_body_height(pref_h: float) -> void:
	_preferred_body_h = pref_h
	_apply_safe_layout()

func _ready() -> void:
	get_viewport().size_changed.connect(_apply_safe_layout)
	_apply_safe_layout()
	_play_enter_animation()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _allow_back_close and not _is_closing:
		EventBus.sfx_requested.emit("ui_click", 1.0)
		close_popup()

func _unhandled_input(event: InputEvent) -> void:
	if _allow_back_close and not _is_closing and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		EventBus.sfx_requested.emit("ui_click", 1.0)
		close_popup()

func get_ui_scale() -> float:
	return _ui_scale

func is_scroll_dragging() -> bool:
	return _scroll_dragging

func _input(event: InputEvent) -> void:
	if _is_closing or _scroll == null or not _scroll.visible:
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event as InputEventScreenTouch
		if t.pressed and not _scroll_pointer_down and _scroll.get_global_rect().has_point(t.position):
			_scroll_pointer_down = true
			_scroll_touch_idx = t.index
			_scroll_dragging = false
			_scroll_start_y = t.position.y
			_scroll_last_y = t.position.y
			_scroll_float_y = float(_scroll.scroll_vertical)
		elif not t.pressed and _scroll_pointer_down and t.index == _scroll_touch_idx:
			_scroll_pointer_down = false
			_scroll_touch_idx = -1
			if _scroll_dragging:
				get_viewport().set_input_as_handled()
				call_deferred("_reset_scroll_drag")
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event as InputEventScreenDrag
		if _scroll_pointer_down and d.index == _scroll_touch_idx:
			_step_body_scroll(d.position.y)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _scroll_touch_idx == -1 and _scroll.get_global_rect().has_point(mb.position):
				_scroll_pointer_down = true
				_scroll_dragging = false
				_scroll_start_y = mb.position.y
				_scroll_last_y = mb.position.y
				_scroll_float_y = float(_scroll.scroll_vertical)
			elif not mb.pressed and _scroll_touch_idx == -1 and _scroll_pointer_down:
				_scroll_pointer_down = false
				if _scroll_dragging:
					get_viewport().set_input_as_handled()
					call_deferred("_reset_scroll_drag")
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if _scroll_pointer_down and _scroll_touch_idx == -1:
			_step_body_scroll((event as InputEventMouseMotion).position.y)

func _step_body_scroll(cur_y: float) -> void:
	var max_s: float = maxf(0.0, _body_vbox.size.y - _scroll.size.y)
	if max_s <= 2.0:
		return
	if not _scroll_dragging:
		if absf(cur_y - _scroll_start_y) > 14.0:
			_scroll_dragging = true
			_scroll_last_y = cur_y
			_scroll_float_y = float(_scroll.scroll_vertical)
		else:
			return
	var dy: float = cur_y - _scroll_last_y
	_scroll_last_y = cur_y
	_scroll_float_y = clampf(_scroll_float_y - dy, 0.0, max_s)
	_scroll.scroll_vertical = int(roundf(_scroll_float_y))
	get_viewport().set_input_as_handled()

func _reset_scroll_drag() -> void:
	_scroll_dragging = false

func _apply_safe_layout() -> void:
	if _safe_margin == null or _card_panel == null:
		return
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var s: float = layout.ui_scale
	_ui_scale = s

	var m_top: int = int(ceilf(layout.safe_top + 18.0))
	var m_bot: int = int(ceilf(layout.safe_bottom + 22.0))
	var m_left: int = int(ceilf(maxf(24.0, layout.safe_left + 16.0)))
	var m_right: int = int(ceilf(maxf(24.0, layout.safe_right + 16.0)))
	_safe_margin.add_theme_constant_override("margin_top", m_top)
	_safe_margin.add_theme_constant_override("margin_bottom", m_bot)
	_safe_margin.add_theme_constant_override("margin_left", m_left)
	_safe_margin.add_theme_constant_override("margin_right", m_right)

	if _card_style != null:
		_card_style.content_margin_left = int(roundf(30.0 * s))
		_card_style.content_margin_right = int(roundf(30.0 * s))
		_card_style.content_margin_top = int(roundf(28.0 * s))
		_card_style.content_margin_bottom = int(roundf(28.0 * s))

	if _header_icon != null:
		_header_icon.custom_minimum_size = Vector2(76.0 * s, 76.0 * s)
	if _title_label != null:
		_title_label.add_theme_font_size_override("font_size", int(roundf(50.0 * s)))
		_title_label.add_theme_constant_override("outline_size", 8)
	if _close_btn != null:
		var close_sz: float = 98.0 * s
		_close_btn.custom_minimum_size = Vector2(close_sz, close_sz)
		_close_btn.add_theme_font_size_override("font_size", int(roundf(44.0 * s)))

	if _footer_vbox != null:
		for ch: Node in _footer_vbox.get_children():
			if ch is Button:
				var fbtn: Button = ch as Button
				fbtn.custom_minimum_size.y = maxf(fbtn.custom_minimum_size.y, 104.0 * s)
				fbtn.add_theme_font_size_override("font_size", int(roundf(38.0 * s)))

	var avail_w: float = maxf(320.0, layout.viewport_size.x - float(m_left + m_right))
	var avail_h: float = maxf(480.0, layout.viewport_size.y - float(m_top + m_bot))
	var target_w: float = minf(layout.popup_width, avail_w)
	_card_panel.custom_minimum_size = Vector2(target_w, 0.0)

	var footer_extra: float = float(maxi(0, _footer_vbox.get_child_count() - 1)) * (112.0 * s)
	var max_body_h: float = clampf(minf(avail_h, layout.popup_max_height) - 320.0 * s - footer_extra, 420.0, 1320.0)
	if _preferred_body_h > 0.0:
		_scroll.custom_minimum_size = Vector2(0.0, minf(_preferred_body_h * s, max_body_h))
	else:
		var content_h: float = maxf(420.0 * s, _body_vbox.get_combined_minimum_size().y)
		_scroll.custom_minimum_size = Vector2(0.0, minf(content_h, max_body_h))
	call_deferred("_sync_card_pivot")

func _play_enter_animation() -> void:
	var tw_dim: Tween = _dim_rect.create_tween()
	tw_dim.tween_property(_dim_rect, "color:a", 0.64, 0.22).set_trans(Tween.TRANS_SINE)

	_card_panel.scale = Vector2(0.80, 0.80)
	_card_panel.modulate.a = 0.0
	call_deferred("_sync_card_pivot")
	var tw: Tween = _card_panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card_panel, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card_panel, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE)

func _sync_card_pivot() -> void:
	if _card_panel != null:
		_card_panel.pivot_offset = _card_panel.size * 0.5

func close_popup() -> void:
	if _is_closing:
		return
	_is_closing = true
	_sync_card_pivot()
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_dim_rect, "color:a", 0.0, 0.16)
	tw.tween_property(_card_panel, "scale", Vector2(0.86, 0.86), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_card_panel, "modulate:a", 0.0, 0.14)
	tw.chain().tween_callback(func() -> void:
		closed.emit()
		queue_free()
	)

func _process(delta: float) -> void:
	_anim_time += delta
	if _chrome_overlay != null:
		_chrome_overlay.queue_redraw()

func _draw_card_chrome() -> void:
	var pal: Dictionary = THEMES[_theme_id]
	var sz: Vector2 = _chrome_overlay.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# 1. Soft radiant sky/gold aura behind top of card
	var aura_col: Color = pal["aura_col"] as Color
	var pulse: float = 0.88 + 0.12 * sin(_anim_time * 2.4)
	var aura_w: float = sz.x * 0.96
	var aura_h: float = 280.0
	_chrome_overlay.draw_texture_rect(
		GLOW_TEX,
		Rect2(Vector2((sz.x - aura_w) * 0.5, -120.0), Vector2(aura_w, aura_h)),
		false,
		Color(aura_col.r, aura_col.g, aura_col.b, aura_col.a * pulse)
	)

	# 2. Decorative fluffy cloud puffs peeking at top-left & top-right corners (SkyPop motif)
	var cloud_tint := Color(0.95, 0.98, 1.0, 0.34)
	_chrome_overlay.draw_texture_rect(CLOUD_TEX, Rect2(Vector2(-48.0, -34.0), Vector2(210.0, 105.0)), false, cloud_tint)
	_chrome_overlay.draw_texture_rect(CLOUD_TEX, Rect2(Vector2(sz.x - 162.0, -30.0), Vector2(210.0, 105.0)), false, cloud_tint)

	# 3. Glossy inner top highlight bar (3D cartoon specular sheen)
	var rim_col: Color = pal["card_rim"] as Color
	_chrome_overlay.draw_rect(Rect2(Vector2(36.0, 9.0), Vector2(sz.x - 72.0, 7.0)), Color(rim_col.r, rim_col.g, rim_col.b, 0.32), true)

	# 4. Twinkling golden sparkles on the card corners
	for sp: Dictionary in _sparkles:
		var tw: float = 0.30 + 0.70 * pow(sin(_anim_time * 3.0 + float(sp["phase"])) * 0.5 + 0.5, 2.0)
		var s: float = float(sp["sz"]) * (0.72 + 0.36 * tw)
		var pos := Vector2(sz.x * float(sp["rx"]), sz.y * float(sp["ry"]))
		_chrome_overlay.draw_texture_rect(
			SPARKLE_TEX,
			Rect2(pos - Vector2(s, s) * 0.5, Vector2(s, s)),
			false,
			Color(1.0, 0.97, 0.76, tw * 0.90)
		)
