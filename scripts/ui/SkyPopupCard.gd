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
		"card_bg": Color("#0369A1"),
		"card_border": Color("#7DD3FC"),
		"card_rim": Color("#BAE6FD"),
		"ribbon_bg": Color("#F59E0B"),
		"ribbon_border": Color("#FEF08A"),
		"title_col": Color("#FFFBEB"),
		"title_outline": Color("#9A3412"),
		"aura_col": Color(0.45, 0.88, 1.0, 0.42),
	},
	"DEFEAT": {
		"card_bg": Color("#075985"),
		"card_border": Color("#7DD3FC"),
		"card_rim": Color("#BAE6FD"),
		"ribbon_bg": Color("#E11D48"),
		"ribbon_border": Color("#FDA4AF"),
		"title_col": Color("#FFF1F2"),
		"title_outline": Color("#881337"),
		"aura_col": Color(0.45, 0.80, 1.0, 0.36),
	},
	"QUEST": {
		"card_bg": Color("#0369A1"),
		"card_border": Color("#7DD3FC"),
		"card_rim": Color("#BAE6FD"),
		"ribbon_bg": Color("#F59E0B"),
		"ribbon_border": Color("#FEF08A"),
		"title_col": Color("#FFFBEB"),
		"title_outline": Color("#9A3412"),
		"aura_col": Color(0.45, 0.88, 1.0, 0.40),
	},
	"SHOP": {
		"card_bg": Color("#0369A1"),
		"card_border": Color("#7DD3FC"),
		"card_rim": Color("#BAE6FD"),
		"ribbon_bg": Color("#F59E0B"),
		"ribbon_border": Color("#FEF08A"),
		"title_col": Color("#FFFBEB"),
		"title_outline": Color("#9A3412"),
		"aura_col": Color(0.45, 0.88, 1.0, 0.40),
	},
}

var _theme_id: String = "QUEST"
var _dim_rect: ColorRect
var _safe_margin: MarginContainer
var _center_box: CenterContainer
var _card_panel: PanelContainer
var _header_layer: Control
var _header_bar: PanelContainer
var _header_row: HBoxContainer
var _title_banner: CompletedPopupOverlay.CartoonHeadline
var _title_text: String = ""
var _header_icon: TextureRect
var _close_btn: Button
var _scroll: ScrollContainer
var _body_vbox: VBoxContainer
var _footer_vbox: VBoxContainer
var _card_style: StyleBoxFlat
var _header_style: StyleBoxFlat
var _root_vb: VBoxContainer
var _sparkles: Array[Dictionary] = []
var _sparkle_layer: Node2D
var _sparkle_nodes: Array[TextureRect] = []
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

	# 3. Main SkyPop 3D glossy sky-framed dialog card (drawn directly on _card_panel so content_margin insets all children cleanly inside the blue body)
	_card_panel = PanelContainer.new()
	_card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_panel.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	_card_style = StyleBoxFlat.new()
	_card_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	_card_style.content_margin_left = 48
	_card_style.content_margin_right = 48
	_card_style.content_margin_top = 12
	_card_style.content_margin_bottom = 46
	_card_panel.add_theme_stylebox_override("panel", _card_style)
	_card_panel.draw.connect(_draw_card_chrome)
	_center_box.add_child(_card_panel)

	_sparkles = [
		{"rx": 0.05, "ry": 0.03, "sz": 30.0, "phase": 0.2},
		{"rx": 0.94, "ry": 0.04, "sz": 26.0, "phase": 1.7},
	]
	_sparkle_layer = Node2D.new()
	_sparkle_layer.z_index = 4
	_card_panel.add_child(_sparkle_layer)
	_sparkle_nodes.clear()
	for sp: Dictionary in _sparkles:
		var sp_node := TextureRect.new()
		sp_node.texture = SPARKLE_TEX
		sp_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var base_sz: float = float(sp["sz"])
		sp_node.size = Vector2(base_sz, base_sz)
		sp_node.pivot_offset = Vector2(base_sz * 0.5, base_sz * 0.5)
		sp_node.modulate = Color(1.0, 0.97, 0.76, 0.90)
		_sparkle_layer.add_child(sp_node)
		_sparkle_nodes.append(sp_node)

	_root_vb = VBoxContainer.new()
	_root_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vb.add_theme_constant_override("separation", 20)
	_card_panel.add_child(_root_vb)

	# 4. Arched Ribbon Header Row with Curved Title + Glossy Game-Styled Close Button
	_title_text = title_text.to_upper()
	_header_layer = Control.new()
	_header_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_layer.custom_minimum_size = Vector2(0.0, 126.0)
	_root_vb.add_child(_header_layer)

	_title_banner = CompletedPopupOverlay.CartoonHeadline.new()
	_title_banner.anchor_left = 0.0
	_title_banner.anchor_right = 1.0
	_title_banner.anchor_top = 0.5
	_title_banner.anchor_bottom = 0.5
	_title_banner.offset_left = -24.0
	_title_banner.offset_right = 24.0
	_title_banner.offset_top = -86.0
	_title_banner.offset_bottom = 50.0
	_title_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_banner.setup_text(
		_title_text,
		80,
		Color("#FFFFFF"),
		Color("#FFFBEB"),
		pal["title_outline"] as Color,
		Color("#5B1E06"),
		true,
		2150.0
	)
	_header_layer.add_child(_title_banner)

	# Keep lightweight _header_row for backwards compatibility if any caller inspects header_row
	_header_row = HBoxContainer.new()
	_header_row.visible = false
	_header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_layer.add_child(_header_row)

	if show_close_orb:
		_close_btn = Button.new()
		_close_btn.text = "X"
		_close_btn.z_index = 5
		_close_btn.custom_minimum_size = Vector2(112.0, 112.0)
		_close_btn.size = Vector2(112.0, 112.0)
		_close_btn.add_theme_font_size_override("font_size", 54)
		UiTheme.style_glossy_cta(_close_btn, Color("#F43F5E"), Color("#FDA4AF"), Color(0.95, 0.22, 0.36, 0.50), 34)
		_close_btn.add_theme_font_override("font", UiTheme.get_cartoon_font())
		_close_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
		_close_btn.add_theme_color_override("font_outline_color", Color("#881337"))
		_close_btn.add_theme_constant_override("outline_size", 9)
		UiTheme.attach_press_bounce(_close_btn)
		_close_btn.pressed.connect(func() -> void:
			EventBus.sfx_requested.emit("ui_click", 1.0)
			close_popup()
		)
		_header_layer.add_child(_close_btn)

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

func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_layout):
		vp.size_changed.disconnect(_apply_safe_layout)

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
	var s: float = clampf(maxf(layout.ui_scale, minf(layout.viewport_size.x / 1080.0, layout.viewport_size.y / 1920.0)), 0.85, 1.35)
	_ui_scale = s

	var close_top_pad: float = (72.0 * s) if _close_btn != null else 0.0
	var m_top: int = int(ceilf(layout.safe_top + 18.0 + close_top_pad))
	var m_bot: int = int(ceilf(layout.safe_bottom + 22.0))
	var m_left: int = int(ceilf(maxf(24.0, layout.safe_left + 16.0)))
	var m_right: int = int(ceilf(maxf(24.0, layout.safe_right + 16.0)))
	_safe_margin.add_theme_constant_override("margin_top", m_top)
	_safe_margin.add_theme_constant_override("margin_bottom", m_bot)
	_safe_margin.add_theme_constant_override("margin_left", m_left)
	_safe_margin.add_theme_constant_override("margin_right", m_right)

	if _card_style != null:
		var side_pad: int = int(ceilf(maxf(44.0, 50.0 * s)))
		var bot_pad: int = int(ceilf(maxf(46.0, 52.0 * s)))
		_card_style.content_margin_left = side_pad
		_card_style.content_margin_right = side_pad
		_card_style.content_margin_top = int(roundf(14.0 * s))
		_card_style.content_margin_bottom = bot_pad

	if _header_layer != null:
		_header_layer.custom_minimum_size = Vector2(0.0, 118.0 * s)
	if _title_banner != null:
		_title_banner.font_size = int(roundf(80.0 * s))
		_title_banner.arc_radius = 2150.0 * s
		_title_banner.offset_left = -24.0 * s
		_title_banner.offset_right = 24.0 * s
		_title_banner.offset_top = -86.0 * s
		_title_banner.offset_bottom = 50.0 * s
		_title_banner.queue_redraw()
	if _close_btn != null:
		var close_sz: float = clampf(112.0 * s, 96.0, 144.0)
		_close_btn.custom_minimum_size = Vector2(close_sz, close_sz)
		_close_btn.size = Vector2(close_sz, close_sz)
		_close_btn.pivot_offset = Vector2(close_sz * 0.5, close_sz * 0.5)
		_close_btn.add_theme_font_size_override("font_size", int(roundf(close_sz * 0.48)))
		UiTheme.style_glossy_cta(_close_btn, Color("#F43F5E"), Color("#FDA4AF"), Color(0.95, 0.22, 0.36, 0.50), int(roundf(close_sz * 0.30)))
		_close_btn.add_theme_font_override("font", UiTheme.get_cartoon_font())
		_close_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
		_close_btn.add_theme_color_override("font_outline_color", Color("#881337"))
		_close_btn.add_theme_constant_override("outline_size", int(roundf(9.0 * s)))
		call_deferred("_position_close_button")

	if _footer_vbox != null:
		for ch: Node in _footer_vbox.get_children():
			if ch is Button:
				var fbtn: Button = ch as Button
				fbtn.custom_minimum_size.y = maxf(fbtn.custom_minimum_size.y, 118.0 * s)
				fbtn.add_theme_font_size_override("font_size", int(roundf(42.0 * s)))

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
	_position_sparkles()
	_card_panel.queue_redraw()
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
	_position_sparkles()
	_position_close_button()

func _position_sparkles() -> void:
	if _card_panel == null or _sparkle_nodes.is_empty():
		return
	var sz: Vector2 = _card_panel.size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	for i: int in range(mini(_sparkles.size(), _sparkle_nodes.size())):
		var sp: Dictionary = _sparkles[i]
		var node: TextureRect = _sparkle_nodes[i]
		var base_sz: float = float(sp["sz"])
		node.position = Vector2(sz.x * float(sp["rx"]) - base_sz * 0.5, sz.y * float(sp["ry"]) - base_sz * 0.5)


func _position_close_button() -> void:
	if _close_btn == null or _header_layer == null:
		return
	var s: float = _ui_scale
	var close_sz: float = _close_btn.size.x
	var hw: float = _header_layer.size.x
	if hw > 10.0:
		# Float above the top-right corner of the ribbon so even long localized titles (e.g. Vietnamese) never overlap
		_close_btn.position = Vector2(hw - close_sz + 46.0 * s, -close_sz * 0.72)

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
	for i: int in range(mini(_sparkles.size(), _sparkle_nodes.size())):
		var sp: Dictionary = _sparkles[i]
		var node: TextureRect = _sparkle_nodes[i]
		var tw: float = 0.30 + 0.70 * pow(sin(_anim_time * 3.0 + float(sp["phase"])) * 0.5 + 0.5, 2.0)
		var sc: float = 0.72 + 0.36 * tw
		node.scale = Vector2(sc, sc)
		node.modulate.a = tw * 0.90

func _draw_card_chrome() -> void:
	var sz: Vector2 = _card_panel.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	var is_defeat: bool = (_theme_id == "DEFEAT")
	# 1. Thick pastel sky-blue 3D frame + deep striped ocean-blue body (shifted down 26px so ribbon straddles top rim)
	_card_panel.draw_set_transform(Vector2(0.0, 26.0), 0.0, Vector2.ONE)
	UiTheme.draw_sky_dialog_frame(_card_panel, Vector2(sz.x, maxf(80.0, sz.y - 26.0)), is_defeat)
	_card_panel.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 2. Full-width Arched 3D Golden-Orange Ribbon Banner straddling the top edge of the dialog frame
	var ui_s: float = _ui_scale
	var rib_w: float = sz.x * 1.04
	var rib_h: float = 122.0 * ui_s
	UiTheme.draw_dialog_ribbon_header(_card_panel, sz.x * 0.5, -8.0 * ui_s, rib_w, rib_h, is_defeat)
