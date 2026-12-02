class_name UiTheme
extends RefCounted

## Đồng bộ giao diện toàn bộ Button, PanelContainer, Dock kính mờ và Label theo phong cách SkyPop 3D.

static func make_button_style(bg: Color, border: Color, radius: int = 22) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func make_booster_orb_style(bg: Color, border: Color, glow_col: Color, radius: int = 57) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = glow_col
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 2)
	return sb

static func style_booster_orb(btn: Button, bg: Color, border: Color, glow_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", make_booster_orb_style(bg, border, glow_col, 57))
	btn.add_theme_stylebox_override("hover", make_booster_orb_style(bg.lightened(0.14), border.lightened(0.15), glow_col, 57))
	btn.add_theme_stylebox_override("pressed", make_booster_orb_style(bg.darkened(0.15), border, glow_col, 57))
	btn.add_theme_stylebox_override("disabled", make_booster_orb_style(Color(0.15, 0.20, 0.30, 0.72), Color("#475569"), Color(0, 0, 0, 0.2), 57))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

static func style_frosted_dock(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.14, 0.29, 0.72)
	sb.border_color = Color(0.62, 0.84, 1.0, 0.42)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(42)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.02, 0.05, 0.14, 0.50)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 6)
	panel.add_theme_stylebox_override("panel", sb)

static func style_button(btn: Button, bg: Color = Color("#0284C7"), border: Color = Color("#7DD3FC"), radius: int = 22) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(bg, border, radius))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.12), border, radius))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.15), border, radius))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color("#334155"), Color("#475569"), radius))
	btn.add_theme_color_override("font_color", Color("#F8FAFC"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#E2E8F0"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	btn.add_theme_color_override("font_outline_color", Color("#0F172A"))
	btn.add_theme_constant_override("outline_size", 4)

static func style_panel(panel: PanelContainer, bg: Color = Color(0.07, 0.11, 0.24, 0.94), border: Color = Color("#7DD3FC")) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(32)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 34
	sb.content_margin_bottom = 34
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	sb.shadow_size = 24
	panel.add_theme_stylebox_override("panel", sb)

static func style_label(lbl: Label, col: Color = Color("#F8FAFC")) -> void:
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#0F172A"))
	lbl.add_theme_constant_override("outline_size", 5)

static func animate_popup_enter(panel: Control) -> void:
	panel.pivot_offset = panel.custom_minimum_size * 0.5
	panel.scale = Vector2(0.76, 0.76)
	panel.modulate.a = 0.0
	var tw: Tween = panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_SINE)

const CARTOON_FONT_FILE: FontFile = preload("res://assets/fonts/InterDisplay-Black.otf")
static var _cached_cartoon_font: FontVariation = null

static func get_cartoon_font() -> FontVariation:
	if _cached_cartoon_font == null:
		_cached_cartoon_font = FontVariation.new()
		_cached_cartoon_font.base_font = CARTOON_FONT_FILE
		_cached_cartoon_font.variation_embolden = 0.22
	return _cached_cartoon_font

static func make_top_orb_style(bg: Color, border: Color, glow_col: Color, radius: int = 44, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	sb.shadow_color = glow_col
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func style_top_orb(btn: Button, bg: Color, border: Color, glow_col: Color, radius: int = 44, pad: int = 12) -> void:
	btn.add_theme_stylebox_override("normal", make_top_orb_style(bg, border, glow_col, radius, pad))
	btn.add_theme_stylebox_override("hover", make_top_orb_style(bg.lightened(0.14), border.lightened(0.15), glow_col, radius, pad))
	btn.add_theme_stylebox_override("pressed", make_top_orb_style(bg.darkened(0.15), border, glow_col, radius, pad))
	btn.add_theme_stylebox_override("disabled", make_top_orb_style(Color(0.15, 0.20, 0.30, 0.72), Color("#475569"), Color(0, 0, 0, 0.2), radius, pad))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
