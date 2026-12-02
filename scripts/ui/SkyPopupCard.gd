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
var _sparkles: Array[Dictionary] = []
var _anim_time: float = 0.0
var _is_closing: bool = false
var _dismiss_on_dim: bool = false
var _allow_back_close: bool = false
var _preferred_body_h: float = 0.0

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
	var sb_card := StyleBoxFlat.new()
	sb_card.bg_color = pal["card_bg"] as Color
	sb_card.border_color = pal["card_border"] as Color
	sb_card.set_border_width_all(5)
	sb_card.border_width_bottom = 11
	sb_card.set_corner_radius_all(36)
	sb_card.content_margin_left = 26
	sb_card.content_margin_right = 26
	sb_card.content_margin_top = 24
	sb_card.content_margin_bottom = 26
	sb_card.shadow_color = Color(0.01, 0.05, 0.16, 0.62)
	sb_card.shadow_size = 28
	sb_card.shadow_offset = Vector2(0, 12)
	_card_panel.add_theme_stylebox_override("panel", sb_card)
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

	var root_vb := VBoxContainer.new()
	root_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_theme_constant_override("separation", 18)
	_card_panel.add_child(root_vb)

	# 4. Glossy Ribbon Header Banner
	var header_outer := HBoxContainer.new()
	header_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_outer.add_theme_constant_override("separation", 12)
	header_outer.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(header_outer)

	_header_bar = PanelContainer.new()
	_header_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb_hdr := StyleBoxFlat.new()
	sb_hdr.bg_color = pal["ribbon_bg"] as Color
	sb_hdr.border_color = pal["ribbon_border"] as Color
	sb_hdr.set_border_width_all(3)
	sb_hdr.border_width_top = 4
	sb_hdr.border_width_bottom = 8
	sb_hdr.set_corner_radius_all(26)
	sb_hdr.content_margin_left = 20
	sb_hdr.content_margin_right = 20
	sb_hdr.content_margin_top = 10
	sb_hdr.content_margin_bottom = 12
	sb_hdr.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	sb_hdr.shadow_size = 10
	sb_hdr.shadow_offset = Vector2(0, 4)
	_header_bar.add_theme_stylebox_override("panel", sb_hdr)
	header_outer.add_child(_header_bar)

	_header_row = HBoxContainer.new()
	_header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_header_row.add_theme_constant_override("separation", 12)
	_header_bar.add_child(_header_row)

	if header_icon_tex != null:
		_header_icon = TextureRect.new()
		_header_icon.texture = header_icon_tex
		_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_header_icon.custom_minimum_size = Vector2(54.0, 54.0)
		_header_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_header_row.add_child(_header_icon)

	_title_label = Label.new()
	_title_label.text = title_text
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 36)
	UiTheme.style_cartoon_title(_title_label, pal["title_col"] as Color, pal["title_outline"] as Color, 8)
	_header_row.add_child(_title_label)

	if show_close_orb:
		_close_btn = Button.new()
		_close_btn.text = "✕"
		_close_btn.custom_minimum_size = Vector2(82.0, 82.0)
		_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_close_btn.add_theme_font_size_override("font_size", 36)
		UiTheme.style_top_orb(_close_btn, Color("#DC2626"), Color("#FECACA"), Color(0.95, 0.25, 0.25, 0.45), 41, 8)
		_close_btn.add_theme_font_override("font", UiTheme.get_cartoon_font())
		_close_btn.add_theme_color_override("font_color", Color("#FFFFFF"))
		_close_btn.add_theme_color_override("font_outline_color", Color("#7F1D1D"))
		_close_btn.add_theme_constant_override("outline_size", 6)
		UiTheme.attach_press_bounce(_close_btn)
		_close_btn.pressed.connect(func() -> void:
			EventBus.sfx_requested.emit("ui_click", 1.0)
			close_popup()
		)
		header_outer.add_child(_close_btn)

	# 5. Scrollable Body Container (prevents clipping on short/split screens)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = false
	root_vb.add_child(_scroll)

	_body_vbox = VBoxContainer.new()
	_body_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vbox.add_theme_constant_override("separation", 14)
	_scroll.add_child(_body_vbox)

	# 6. Footer CTA Area (stays anchored cleanly in Android Thumb Zone)
	_footer_vbox = VBoxContainer.new()
	_footer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_vbox.add_theme_constant_override("separation", 12)
	root_vb.add_child(_footer_vbox)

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

func _apply_safe_layout() -> void:
	if _safe_margin == null or _card_panel == null:
		return
	var layout := ViewportAdapter.compute(
		get_viewport_rect().size,
		DisplayServer.get_display_safe_area(),
		DisplayServer.window_get_size(),
		0
	)
	var m_top: int = int(ceilf(layout.safe_top + 20.0))
	var m_bot: int = int(ceilf(layout.safe_bottom + 24.0))
	var m_left: int = int(ceilf(maxf(24.0, layout.safe_left + 16.0)))
	var m_right: int = int(ceilf(maxf(24.0, layout.safe_right + 16.0)))
	_safe_margin.add_theme_constant_override("margin_top", m_top)
	_safe_margin.add_theme_constant_override("margin_bottom", m_bot)
	_safe_margin.add_theme_constant_override("margin_left", m_left)
	_safe_margin.add_theme_constant_override("margin_right", m_right)

	var avail_w: float = maxf(320.0, layout.viewport_size.x - float(m_left + m_right))
	var avail_h: float = maxf(420.0, layout.viewport_size.y - float(m_top + m_bot))
	var target_w: float = minf(layout.popup_width, avail_w)
	_card_panel.custom_minimum_size = Vector2(target_w, 0.0)

	# Clamp body scroll height cleanly so header + footer buttons never clip off-screen
	var max_body_h: float = clampf(avail_h - 360.0, 200.0, 780.0)
	if _preferred_body_h > 0.0:
		_scroll.custom_minimum_size = Vector2(0.0, minf(_preferred_body_h, max_body_h))
	else:
		_scroll.custom_minimum_size = Vector2(0.0, minf(260.0, max_body_h))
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
