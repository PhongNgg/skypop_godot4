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

static var _cached_play_orb_tex: ImageTexture = null
static var _cached_play_orb_muted_tex: ImageTexture = null

static func _get_play_orb_texture(muted: bool) -> ImageTexture:
	if muted:
		if _cached_play_orb_muted_tex == null:
			_cached_play_orb_muted_tex = _build_play_orb_texture(true)
		return _cached_play_orb_muted_tex
	if _cached_play_orb_tex == null:
		_cached_play_orb_tex = _build_play_orb_texture(false)
	return _cached_play_orb_tex

static func _build_play_orb_texture(muted: bool) -> ImageTexture:
	const SZ: int = 96
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	var cx: float = SZ * 0.5
	var cy: float = SZ * 0.485
	var rad: float = SZ * 0.465
	var inv_rad: float = 1.0 / rad
	var aa: float = 1.5 * inv_rad

	# Palette matching btn_play_orb.png (3D golden metallic ring + glossy amber-orange core)
	var c_outline: Color = Color("#334155") if muted else Color("#853B0C")
	var c_ring_top: Color = Color("#CBD5E1") if muted else Color("#FFF3A1")
	var c_ring_mid: Color = Color("#64748B") if muted else Color("#F7B733")
	var c_ring_bot: Color = Color("#334155") if muted else Color("#C97312")
	var c_groove_top: Color = Color("#1E293B") if muted else Color("#8C3408")
	var c_groove_bot: Color = Color("#334155") if muted else Color("#B84A0C")
	var c_core_top: Color = Color("#94A3B8") if muted else Color("#FFE159")
	var c_core_mid: Color = Color("#475569") if muted else Color("#FA9F1B")
	var c_core_bot: Color = Color("#334155") if muted else Color("#E46407")
	var c_rim_bounce: Color = Color("#94A3B8") if muted else Color("#FCD34D")
	var c_shadow: Color = Color(0.06, 0.09, 0.16, 0.34) if muted else Color(0.32, 0.14, 0.02, 0.34)

	var cos_s: float = cos(0.66)
	var sin_s: float = sin(0.66)

	for y: int in range(SZ):
		var dy: float = (float(y) + 0.5 - cy) * inv_rad
		var dy_sh: float = (float(y) + 0.5 - (cy + 2.8)) * inv_rad
		for x: int in range(SZ):
			var dx: float = (float(x) + 0.5 - cx) * inv_rad
			var r: float = sqrt(dx * dx + dy * dy)
			var r_sh: float = sqrt(dx * dx + dy_sh * dy_sh)

			var out_col := Color(0.0, 0.0, 0.0, 0.0)
			if r_sh < 1.03:
				var sh_a: float = clampf((1.03 - r_sh) / 0.18, 0.0, 1.0)
				out_col = Color(c_shadow.r, c_shadow.g, c_shadow.b, c_shadow.a * sh_a * sh_a)

			if r < 1.0 + aa:
				var cov: float = clampf((1.0 + aa * 0.5 - r) / aa, 0.0, 1.0)
				var t_y: float = clampf(dy * 0.5 + 0.5, 0.0, 1.0)
				var col: Color
				if r >= 0.955:
					col = c_outline
				elif r >= 0.815:
					# Outer 3D metallic gold bevel ring
					col = c_ring_top.lerp(c_ring_mid, clampf(t_y * 1.35, 0.0, 1.0))
					if t_y > 0.55:
						col = col.lerp(c_ring_bot, (t_y - 0.55) / 0.45)
					var ring_ridge: float = 1.0 - absf((r - 0.895) / 0.065)
					if ring_ridge > 0.0:
						var ridge_lit: float = clampf((0.65 - dy) * 0.55, 0.0, 1.0)
						col = col.lerp(Color("#FFFDF2"), ring_ridge * ridge_lit * (0.22 if muted else 0.42))
				elif r >= 0.745:
					# Recessed inner groove for 3D depth
					col = c_groove_top.lerp(c_groove_bot, t_y)
				else:
					# Glossy 3D spherical inner dome
					var core_t: float = clampf((dy + 0.745) / 1.49, 0.0, 1.0)
					col = c_core_top.lerp(c_core_mid, clampf(core_t * 1.4, 0.0, 1.0))
					if core_t > 0.52:
						col = col.lerp(c_core_bot, (core_t - 0.52) / 0.48)
					# Subtle radial darkening near the recessed rim
					var edge_f: float = clampf((r - 0.52) / 0.225, 0.0, 1.0)
					col = col.darkened(edge_f * edge_f * (0.20 if muted else 0.18))
					# Warm bounce light along lower inner rim
					if dy > 0.15 and r > 0.48:
						var bounce: float = clampf((r - 0.48) / 0.24, 0.0, 1.0) * clampf((dy - 0.15) / 0.55, 0.0, 1.0)
						col = col.lerp(c_rim_bounce, bounce * (0.16 if muted else 0.32))
					# Soft upper dome gloss sheen
					var ux: float = dx / 0.58
					var uy: float = (dy + 0.30) / 0.36
					var u_dist: float = ux * ux + uy * uy
					if u_dist < 1.0:
						var dome_g: float = pow(1.0 - u_dist, 1.5)
						col = col.lerp(Color("#FFFBEB"), dome_g * (0.14 if muted else 0.24))
					# Tilted top-left specular highlight oval (matching btn_play_orb.png)
					var sx0: float = dx + 0.31
					var sy0: float = dy + 0.37
					var rx: float = (sx0 * cos_s - sy0 * sin_s) / 0.21
					var ry: float = (sx0 * sin_s + sy0 * cos_s) / 0.095
					var s_dist: float = rx * rx + ry * ry
					if s_dist < 1.0:
						var spec: float = pow(1.0 - s_dist, 1.6)
						col = col.lerp(Color("#FFFFFF"), spec * (0.38 if muted else 0.72))

				# Smooth blend over soft drop shadow
				var out_a: float = cov + out_col.a * (1.0 - cov)
				if out_a > 0.001:
					var inv_a: float = 1.0 / out_a
					out_col = Color(
						(col.r * cov + out_col.r * out_col.a * (1.0 - cov)) * inv_a,
						(col.g * cov + out_col.g * out_col.a * (1.0 - cov)) * inv_a,
						(col.b * cov + out_col.b * out_col.a * (1.0 - cov)) * inv_a,
						out_a
					)

			img.set_pixel(x, y, out_col)

	return ImageTexture.create_from_image(img)

static func make_play_orb_style(muted: bool = false, pad: int = 19, tint: Color = Color.WHITE, press_shift: int = 0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _get_play_orb_texture(muted)
	sb.modulate_color = tint
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad + press_shift
	sb.content_margin_bottom = maxi(4, pad - press_shift)
	return sb

static func style_play_orb(btn: Button, active: bool = true, pad: int = 19) -> void:
	var muted: bool = not active
	btn.add_theme_stylebox_override("normal", make_play_orb_style(muted, pad, Color.WHITE, 0))
	btn.add_theme_stylebox_override("hover", make_play_orb_style(muted, pad, Color(1.08, 1.06, 1.02, 1.0), 0))
	btn.add_theme_stylebox_override("pressed", make_play_orb_style(muted, pad, Color(0.88, 0.86, 0.84, 1.0), 2))
	btn.add_theme_stylebox_override("disabled", make_play_orb_style(true, pad, Color(0.85, 0.85, 0.88, 0.85), 0))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic_col: Color = Color("#FFFBEB") if active else Color("#E2E8F0")
	btn.add_theme_color_override("icon_normal_color", ic_col)
	btn.add_theme_color_override("icon_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("icon_pressed_color", Color("#FEF3C7") if active else Color("#CBD5E1"))
	btn.add_theme_color_override("icon_disabled_color", Color("#94A3B8"))

static func style_glossy_cta(btn: Button, bg: Color, border: Color, glow_col: Color = Color(0.0, 0.0, 0.0, 0.36), radius: int = 26) -> void:
	var mk := func(c_bg: Color, c_border: Color, bot_w: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = c_bg
		sb.border_color = c_border
		sb.set_border_width_all(3)
		sb.border_width_top = 4
		sb.border_width_bottom = bot_w
		sb.set_corner_radius_all(radius)
		sb.content_margin_left = 20
		sb.content_margin_right = 20
		sb.content_margin_top = 12
		sb.content_margin_bottom = 14
		sb.shadow_color = glow_col
		sb.shadow_size = 12
		sb.shadow_offset = Vector2(0, 5)
		return sb
	btn.add_theme_stylebox_override("normal", mk.call(bg, border, 9))
	btn.add_theme_stylebox_override("hover", mk.call(bg.lightened(0.10), border.lightened(0.12), 9))
	btn.add_theme_stylebox_override("pressed", mk.call(bg.darkened(0.14), border, 4))
	btn.add_theme_stylebox_override("disabled", mk.call(Color("#334155"), Color("#64748B"), 5))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_override("font", get_cartoon_font())
	btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#F1F5F9"))
	btn.add_theme_color_override("font_disabled_color", Color("#94A3B8"))
	btn.add_theme_color_override("font_outline_color", Color("#0F172A"))
	btn.add_theme_constant_override("outline_size", 6)

static func style_inner_card(panel: PanelContainer, bg: Color, border: Color, radius: int = 24) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.border_width_bottom = 6
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.02, 0.08, 0.22, 0.30)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", sb)

static func style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.06, 0.14, 0.30, 0.90), radius: int = 12) -> void:
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = bg_col
	sb_bg.border_color = Color(0.55, 0.80, 1.0, 0.35)
	sb_bg.set_border_width_all(2)
	sb_bg.set_corner_radius_all(radius)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = fill_col
	sb_fill.border_color = fill_col.lightened(0.35)
	sb_fill.border_width_top = 3
	sb_fill.set_corner_radius_all(maxi(2, radius - 2))
	bar.add_theme_stylebox_override("background", sb_bg)
	bar.add_theme_stylebox_override("fill", sb_fill)

const GAME_TEXT_FILL: Color = Color("#FFE600")
const GAME_TEXT_HIGHLIGHT: Color = Color("#FFF96B")
const GAME_TEXT_OUTLINE: Color = Color("#C33000")
const GAME_TEXT_EXTRUDE: Color = Color("#9E2200")

static func style_game_text(
	lbl: Label,
	fill_col: Color = GAME_TEXT_FILL,
	outline_col: Color = GAME_TEXT_OUTLINE,
	outline_sz: int = 8,
	extrude_col: Color = GAME_TEXT_EXTRUDE,
	shadow_offset: Vector2i = Vector2i(0, 4)
) -> void:
	lbl.add_theme_font_override("font", get_cartoon_font())
	lbl.add_theme_color_override("font_color", fill_col)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("outline_size", outline_sz)
	lbl.add_theme_color_override("font_shadow_color", extrude_col)
	lbl.add_theme_constant_override("shadow_offset_x", shadow_offset.x)
	lbl.add_theme_constant_override("shadow_offset_y", shadow_offset.y)
	lbl.add_theme_constant_override("shadow_outline_size", maxi(4, outline_sz))

static func style_cartoon_title(lbl: Label, fill_col: Color = Color("#FEF08A"), outline_col: Color = Color("#0F172A"), outline_sz: int = 9) -> void:
	lbl.add_theme_font_override("font", get_cartoon_font())
	lbl.add_theme_color_override("font_color", fill_col)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("outline_size", outline_sz)

static func attach_press_bounce(btn: BaseButton) -> void:
	btn.button_down.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
