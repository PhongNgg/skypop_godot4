class_name UiTheme
extends RefCounted

## Đồng bộ giao diện toàn bộ Button, PanelContainer, Dock kính mờ và Label theo phong cách SkyPop 3D.

const SKY_FRAME_BORDER: Color = Color("#7DD3FC")
const SKY_FRAME_DEEP: Color = Color("#0369A1")
const SKY_FRAME_DARK: Color = Color("#0C4A6E")

static func make_button_style(bg: Color, border: Color, radius: int = 24, bottom_w: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.border_width_top = 4
	sb.border_width_bottom = bottom_w
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.02, 0.16, 0.34, 0.38)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func make_booster_orb_style(bg: Color, border: Color, glow_col: Color, radius: int = 26) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(5)
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = glow_col
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb

static func style_booster_orb(btn: Button, bg: Color, border: Color, glow_col: Color) -> void:
	btn.add_theme_stylebox_override("normal", make_booster_orb_style(bg, border, glow_col, 26))
	btn.add_theme_stylebox_override("hover", make_booster_orb_style(bg.lightened(0.14), border.lightened(0.15), glow_col, 26))
	btn.add_theme_stylebox_override("pressed", make_booster_orb_style(bg.darkened(0.14), border, glow_col, 26))
	btn.add_theme_stylebox_override("disabled", make_booster_orb_style(Color(0.16, 0.28, 0.44, 0.80), Color("#64748B"), Color(0, 0, 0, 0.2), 26))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

static func style_frosted_dock(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.36, 0.58, 0.88)
	sb.border_color = SKY_FRAME_BORDER
	sb.set_border_width_all(5)
	sb.border_width_bottom = 9
	sb.set_corner_radius_all(34)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0.02, 0.14, 0.30, 0.48)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0, 6)
	panel.add_theme_stylebox_override("panel", sb)

static func style_hud_counter_pill(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SKY_FRAME_DEEP
	sb.border_color = SKY_FRAME_BORDER
	sb.set_border_width_all(5)
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(34)
	sb.content_margin_left = 14
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0.02, 0.18, 0.36, 0.42)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", sb)

static func style_hud_bar_panel(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SKY_FRAME_DEEP
	sb.border_color = SKY_FRAME_BORDER
	sb.set_border_width_all(5)
	sb.border_width_bottom = 8
	sb.set_corner_radius_all(28)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.02, 0.16, 0.34, 0.42)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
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
	# Glossy rounded-square (squircle) button framed in bright sky-blue rim (matching UI kit reference)
	const SZ: int = 96
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(SZ * SZ * 4)
	var half: float = SZ * 0.5
	var out_half: float = 43.0
	var out_rad: float = 16.0
	var in_half: float = 36.5
	var in_rad: float = 12.5

	var c_frame_top: Color = Color("#94A3B8") if muted else Color("#BAE6FD")
	var c_frame_mid: Color = Color("#64748B") if muted else Color("#7DD3FC")
	var c_frame_bot: Color = Color("#334155") if muted else Color("#0284C7")
	var c_core_top: Color = Color("#94A3B8") if muted else Color("#FDE047")
	var c_core_mid: Color = Color("#475569") if muted else Color("#F59E0B")
	var c_core_bot: Color = Color("#334155") if muted else Color("#EA580C")
	var c_shadow: Color = Color(0.04, 0.10, 0.20, 0.34)

	for y: int in range(SZ):
		var py: float = float(y) + 0.5 - (half - 1.5)
		var py_sh: float = float(y) + 0.5 - (half + 2.5)
		for x: int in range(SZ):
			var px: float = float(x) + 0.5 - half
			var qx: float = absf(px) - (out_half - out_rad)
			var qy: float = absf(py) - (out_half - out_rad)
			var d_out: float = Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - out_rad

			var qys: float = absf(py_sh) - (out_half - out_rad)
			var d_sh: float = Vector2(maxf(qx, 0.0), maxf(qys, 0.0)).length() + minf(maxf(qx, qys), 0.0) - out_rad

			var out_col := Color(0.0, 0.0, 0.0, 0.0)
			if d_sh < 3.5:
				var sh_a: float = clampf((3.5 - d_sh) / 5.0, 0.0, 1.0)
				out_col = Color(c_shadow.r, c_shadow.g, c_shadow.b, c_shadow.a * sh_a * sh_a)

			if d_out < 1.2:
				var cov: float = clampf((0.8 - d_out) / 1.6, 0.0, 1.0)
				var ty: float = clampf((py + out_half) / (out_half * 2.0), 0.0, 1.0)

				var ix: float = absf(px) - (in_half - in_rad)
				var iy: float = absf(py + 1.0) - (in_half - in_rad)
				var d_in: float = Vector2(maxf(ix, 0.0), maxf(iy, 0.0)).length() + minf(maxf(ix, iy), 0.0) - in_rad

				var col: Color
				if d_in > 0.0:
					# Outer glossy sky-blue bevel frame
					col = c_frame_top.lerp(c_frame_mid, clampf(ty * 1.4, 0.0, 1.0))
					if ty > 0.62:
						col = col.lerp(c_frame_bot, (ty - 0.62) / 0.38)
				else:
					# Inner glossy 3D amber-gold (or muted slate) squircle core
					var core_t: float = clampf((py + in_half) / (in_half * 2.0), 0.0, 1.0)
					col = c_core_top.lerp(c_core_mid, clampf(core_t * 1.35, 0.0, 1.0))
					if core_t > 0.58:
						col = col.lerp(c_core_bot, (core_t - 0.58) / 0.42)
					# Crisp upper glossy pill sheen (matching reference icon buttons)
					if py < -6.0 and d_in < -3.5:
						var sheen_t: float = clampf((-6.0 - py) / 24.0, 0.0, 1.0)
						col = col.lerp(Color("#FFFDF5"), sheen_t * (0.20 if muted else 0.38))
					# Subtle inner bevel border
					if d_in > -2.5:
						col = col.darkened(0.14)

				var out_a: float = cov + out_col.a * (1.0 - cov)
				if out_a > 0.001:
					var inv_a: float = 1.0 / out_a
					out_col = Color(
						(col.r * cov + out_col.r * out_col.a * (1.0 - cov)) * inv_a,
						(col.g * cov + out_col.g * out_col.a * (1.0 - cov)) * inv_a,
						(col.b * cov + out_col.b * out_col.a * (1.0 - cov)) * inv_a,
						out_a
					)

			var off: int = (y * SZ + x) * 4
			bytes[off] = clampi(int(roundf(out_col.r * 255.0)), 0, 255)
			bytes[off + 1] = clampi(int(roundf(out_col.g * 255.0)), 0, 255)
			bytes[off + 2] = clampi(int(roundf(out_col.b * 255.0)), 0, 255)
			bytes[off + 3] = clampi(int(roundf(out_col.a * 255.0)), 0, 255)

	var img: Image = Image.create_from_data(SZ, SZ, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(img)

static func make_play_orb_style(muted: bool = false, pad: int = 19, tint: Color = Color.WHITE, press_shift: int = 0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = _get_play_orb_texture(muted)
	sb.modulate_color = tint
	sb.texture_margin_left = 24.0
	sb.texture_margin_right = 24.0
	sb.texture_margin_top = 24.0
	sb.texture_margin_bottom = 24.0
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

static var _glossy_pill_cache: Dictionary = {}

static func _get_glossy_pill_texture(bg_col: Color) -> ImageTexture:
	var key: String = bg_col.to_html(false)
	if _glossy_pill_cache.has(key):
		return _glossy_pill_cache[key] as ImageTexture
	const W: int = 256
	const H: int = 96
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(W * H * 4)
	var cx: float = W * 0.5
	var cy: float = 46.0
	var out_hx: float = W * 0.5 - 4.0
	var out_hy: float = 40.0
	var out_r: float = 26.0
	var in_hx: float = out_hx - 11.0
	var in_hy: float = 30.0
	var in_r: float = 18.0

	# Bright pastel sky-blue outer 3D rim matching reference PLAY button
	var c_fr_top := Color("#A5F3FC")
	var c_fr_mid := Color("#67E8F9")
	var c_fr_bot := Color("#0284C7")
	var c_top: Color = bg_col.lightened(0.22)
	var c_mid: Color = bg_col
	var c_bot: Color = bg_col.darkened(0.28)
	var c_shadow := Color(0.02, 0.14, 0.28, 0.36)

	for y: int in range(H):
		var py: float = float(y) + 0.5 - cy
		var py_sh: float = float(y) + 0.5 - (cy + 4.5)
		for x: int in range(W):
			var px: float = float(x) + 0.5 - cx
			var qx: float = absf(px) - (out_hx - out_r)
			var qy: float = absf(py) - (out_hy - out_r)
			var d_out: float = Vector2(maxf(qx, 0.0), maxf(qy, 0.0)).length() + minf(maxf(qx, qy), 0.0) - out_r

			var qys: float = absf(py_sh) - (out_hy - out_r)
			var d_sh: float = Vector2(maxf(qx, 0.0), maxf(qys, 0.0)).length() + minf(maxf(qx, qys), 0.0) - out_r

			var out_col := Color(0.0, 0.0, 0.0, 0.0)
			if d_sh < 4.0:
				var sh_a: float = clampf((4.0 - d_sh) / 6.0, 0.0, 1.0)
				out_col = Color(c_shadow.r, c_shadow.g, c_shadow.b, c_shadow.a * sh_a * sh_a)

			if d_out < 1.5:
				var cov: float = clampf((1.0 - d_out) / 2.0, 0.0, 1.0)
				var ty: float = clampf((py + out_hy) / (out_hy * 2.0), 0.0, 1.0)

				# Inner candy core shifted slightly up so bottom sky-blue rim looks thicker in 3D
				var ix: float = absf(px) - (in_hx - in_r)
				var iy: float = absf(py + 2.0) - (in_hy - in_r)
				var d_in: float = Vector2(maxf(ix, 0.0), maxf(iy, 0.0)).length() + minf(maxf(ix, iy), 0.0) - in_r

				var col: Color
				if d_in > 0.0:
					col = c_fr_top.lerp(c_fr_mid, clampf(ty * 1.3, 0.0, 1.0))
					if ty > 0.60:
						col = col.lerp(c_fr_bot, (ty - 0.60) / 0.40)
				else:
					var ct: float = clampf((py + 2.0 + in_hy) / (in_hy * 2.0), 0.0, 1.0)
					col = c_top.lerp(c_mid, smoothstep(0.0, 0.74, ct))
					col = col.lerp(c_bot, smoothstep(0.68, 1.0, ct))
					# Glossy upper half reflection band (smooth transition to avoid horizontal seams on stretch)
					var dome_mask: float = smoothstep(1.5, 5.5, -d_in) * (1.0 - smoothstep(0.18, 0.56, ct))
					col = col.lerp(Color("#FFFFFF"), dome_mask * 0.26)
					# Signature twin white specular highlights in top-left (strictly inside left margin < 47px)
					var s1x: float = (px + in_hx - 16.0) / 8.0
					var s1y: float = (py + 2.0 + in_hy - 6.5) / 3.8
					var d1: float = s1x * s1x + s1y * s1y
					if d1 < 1.0:
						col = col.lerp(Color("#FFFFF8"), pow(1.0 - d1, 1.2) * 0.90)
					var s2x: float = (px + in_hx - 28.0) / 3.0
					var s2y: float = (py + 2.0 + in_hy - 6.5) / 3.4
					var d2: float = s2x * s2x + s2y * s2y
					if d2 < 1.0:
						col = col.lerp(Color("#FFFFF8"), pow(1.0 - d2, 1.2) * 0.88)
					# Deep bottom bevel rim inside the candy core (smoothstep transition)
					var bevel_mask: float = smoothstep(-5.5, -1.0, d_in) * smoothstep(2.0, 12.0, py)
					col = col.lerp(col.darkened(0.22), bevel_mask)

				var out_a: float = cov + out_col.a * (1.0 - cov)
				if out_a > 0.001:
					var inv_a: float = 1.0 / out_a
					out_col = Color(
						(col.r * cov + out_col.r * out_col.a * (1.0 - cov)) * inv_a,
						(col.g * cov + out_col.g * out_col.a * (1.0 - cov)) * inv_a,
						(col.b * cov + out_col.b * out_col.a * (1.0 - cov)) * inv_a,
						out_a
					)
			var off: int = (y * W + x) * 4
			bytes[off] = clampi(int(roundf(out_col.r * 255.0)), 0, 255)
			bytes[off + 1] = clampi(int(roundf(out_col.g * 255.0)), 0, 255)
			bytes[off + 2] = clampi(int(roundf(out_col.b * 255.0)), 0, 255)
			bytes[off + 3] = clampi(int(roundf(out_col.a * 255.0)), 0, 255)

	var img: Image = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, bytes)
	var tex := ImageTexture.create_from_image(img)
	_glossy_pill_cache[key] = tex
	return tex

static func style_glossy_cta(btn: Button, bg: Color, _border: Color, _glow_col: Color = Color(0.02, 0.18, 0.38, 0.38), _radius: int = 28) -> void:
	var mk := func(tex_col: Color, tint: Color, shift_y: int) -> StyleBoxTexture:
		var sb := StyleBoxTexture.new()
		sb.texture = _get_glossy_pill_texture(tex_col)
		sb.modulate_color = tint
		sb.texture_margin_left = 47.0
		sb.texture_margin_right = 47.0
		sb.texture_margin_top = 34.0
		sb.texture_margin_bottom = 40.0
		sb.content_margin_left = 26
		sb.content_margin_right = 26
		sb.content_margin_top = 12 + shift_y
		sb.content_margin_bottom = maxi(6, 16 - shift_y)
		return sb
	btn.add_theme_stylebox_override("normal", mk.call(bg, Color.WHITE, 0))
	btn.add_theme_stylebox_override("hover", mk.call(bg, Color(1.08, 1.06, 1.04, 1.0), 0))
	btn.add_theme_stylebox_override("pressed", mk.call(bg, Color(0.90, 0.88, 0.88, 1.0), 3))
	btn.add_theme_stylebox_override("disabled", mk.call(Color("#64748B"), Color(0.92, 0.95, 1.0, 1.0), 0))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_override("font", get_cartoon_font())
	btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#F8FAFC"))
	btn.add_theme_color_override("font_disabled_color", Color("#F1F5F9"))
	btn.add_theme_color_override("font_outline_color", bg.darkened(0.45))
	btn.add_theme_constant_override("outline_size", 3)

static func style_inner_card(panel: PanelContainer, _bg: Color, _border: Color, radius: int = 24) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0284C7")
	sb.border_color = SKY_FRAME_BORDER
	sb.set_border_width_all(4)
	sb.border_width_bottom = 7
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_color = Color(0.02, 0.12, 0.28, 0.32)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	panel.add_theme_stylebox_override("panel", sb)

static var _striped_bar_cache: Dictionary = {}

static func _get_striped_bar_texture(fill_col: Color) -> ImageTexture:
	var key: String = fill_col.to_html(false)
	if _striped_bar_cache.has(key):
		return _striped_bar_cache[key] as ImageTexture
	const W: int = 128
	const H: int = 36
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(W * H * 4)
	var hi_col: Color = fill_col.lightened(0.24)
	var lo_col: Color = fill_col.darkened(0.16)
	var rad: float = H * 0.5
	for y: int in range(H):
		var ty: float = float(y) / float(H - 1)
		for x: int in range(W):
			# Diagonal candy/SkyPop stripes with glossy top highlight band
			var stripe_phase: float = fposmod(float(x + y) / 22.0, 1.0)
			var base: Color = hi_col if stripe_phase < 0.48 else fill_col
			if ty < 0.34:
				base = base.lerp(Color("#FFFFFF"), (0.34 - ty) * 0.95)
			elif ty > 0.72:
				base = base.lerp(lo_col, (ty - 0.72) / 0.28)
			# Rounded pill caps on left/right edges
			var alpha: float = 1.0
			if x < int(rad):
				var dx: float = rad - (float(x) + 0.5)
				var dy: float = (float(y) + 0.5) - rad
				var dist: float = sqrt(dx * dx + dy * dy)
				alpha = clampf(rad - dist + 0.5, 0.0, 1.0)
			elif x > W - 1 - int(rad):
				var dx2: float = (float(x) + 0.5) - (float(W) - rad)
				var dy2: float = (float(y) + 0.5) - rad
				var dist2: float = sqrt(dx2 * dx2 + dy2 * dy2)
				alpha = clampf(rad - dist2 + 0.5, 0.0, 1.0)
			var off: int = (y * W + x) * 4
			bytes[off] = clampi(int(roundf(base.r * 255.0)), 0, 255)
			bytes[off + 1] = clampi(int(roundf(base.g * 255.0)), 0, 255)
			bytes[off + 2] = clampi(int(roundf(base.b * 255.0)), 0, 255)
			bytes[off + 3] = clampi(int(roundf(alpha * 255.0)), 0, 255)
	var img: Image = Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, bytes)
	var tex := ImageTexture.create_from_image(img)
	_striped_bar_cache[key] = tex
	return tex

static func style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color = Color("#082F49"), radius: int = 16) -> void:
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	var sb_bg := StyleBoxFlat.new()
	sb_bg.bg_color = bg_col
	sb_bg.border_color = SKY_FRAME_BORDER
	sb_bg.set_border_width_all(3)
	sb_bg.set_corner_radius_all(radius)
	var sb_fill := StyleBoxTexture.new()
	sb_fill.texture = _get_striped_bar_texture(fill_col)
	sb_fill.texture_margin_left = 20.0
	sb_fill.texture_margin_right = 20.0
	sb_fill.texture_margin_top = 4.0
	sb_fill.texture_margin_bottom = 4.0
	sb_fill.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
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

static func _make_rounded_rect_poly(rect: Rect2, radius: float, segs_per_corner: int = 6) -> PackedVector2Array:
	var r: float = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts := PackedVector2Array()
	var corners: Array[Array] = [
		[Vector2(rect.position.x + rect.size.x - r, rect.position.y + r), -PI * 0.5, 0.0],
		[Vector2(rect.position.x + rect.size.x - r, rect.position.y + rect.size.y - r), 0.0, PI * 0.5],
		[Vector2(rect.position.x + r, rect.position.y + rect.size.y - r), PI * 0.5, PI],
		[Vector2(rect.position.x + r, rect.position.y + r), PI, PI * 1.5],
	]
	for c_def: Array in corners:
		var c: Vector2 = c_def[0] as Vector2
		var a0: float = float(c_def[1])
		var a1: float = float(c_def[2])
		for i: int in range(segs_per_corner + 1):
			var a: float = lerpf(a0, a1, float(i) / float(segs_per_corner))
			pts.append(c + Vector2(cos(a) * r, sin(a) * r))
	return pts

static func _draw_aa_polygon(canvas: Control, pts: PackedVector2Array, col: Color, aa_width: float = 1.6) -> void:
	if pts.size() < 3:
		return
	canvas.draw_colored_polygon(pts, col)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	var edge_col: Color = col if col.a >= 0.99 else Color(col.r, col.g, col.b, col.a * 0.5)
	canvas.draw_polyline(closed, edge_col, aa_width, true)

static func _draw_aa_gradient_polygon(canvas: Control, pts: PackedVector2Array, cols: PackedColorArray, aa_width: float = 1.6) -> void:
	if pts.size() < 3 or cols.size() != pts.size():
		return
	canvas.draw_polygon(pts, cols)
	var closed_pts := PackedVector2Array(pts)
	closed_pts.append(pts[0])
	var closed_cols := PackedColorArray(cols)
	closed_cols.append(cols[0])
	canvas.draw_polyline_colors(closed_pts, closed_cols, aa_width, true)

static func _draw_aa_circle(canvas: Control, center: Vector2, radius: float, col: Color, segs: int = 28, aa_width: float = 1.8) -> void:
	var pts := PackedVector2Array()
	pts.resize(segs)
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts[i] = center + Vector2(cos(a) * radius, sin(a) * radius)
	_draw_aa_polygon(canvas, pts, col, aa_width)

static func _draw_vertical_gradient_rounded_rect(canvas: Control, rect: Rect2, radius: float, segs_per_corner: int, col_top: Color, col_bot: Color) -> void:
	var pts: PackedVector2Array = _make_rounded_rect_poly(rect, radius, segs_per_corner)
	var cols := PackedColorArray()
	cols.resize(pts.size())
	var h: float = maxf(1.0, rect.size.y)
	for i: int in range(pts.size()):
		var t: float = clampf((pts[i].y - rect.position.y) / h, 0.0, 1.0)
		cols[i] = col_top.lerp(col_bot, t)
	_draw_aa_gradient_polygon(canvas, pts, cols, 1.6)

static func draw_sky_dialog_frame(canvas: Control, sz: Vector2, is_defeat: bool = false) -> void:
	if sz.x < 60.0 or sz.y < 60.0:
		return
	var r_out: float = 42.0
	var rim_w: float = 20.0
	var groove_w: float = 5.0

	# 1. Soft drop shadow beneath the whole dialog frame
	_draw_aa_polygon(canvas, _make_rounded_rect_poly(Rect2(Vector2(0.0, 12.0), sz), r_out, 10), Color(0.01, 0.08, 0.22, 0.42), 1.6)

	# 2. Thick pastel sky-blue 3D outer frame (bottom darker bevel -> smooth vertical gradient)
	_draw_aa_polygon(canvas, _make_rounded_rect_poly(Rect2(Vector2.ZERO, sz), r_out, 10), Color("#38BDF8"), 1.6)
	_draw_vertical_gradient_rounded_rect(canvas, Rect2(Vector2.ZERO, Vector2(sz.x, sz.y - 8.0)), r_out, 10, Color("#BAE6FD"), Color("#7DD3FC"))

	# 3. Crisp recessed inner ocean-blue bevel border
	var groove_rect := Rect2(Vector2(rim_w, rim_w), sz - Vector2(rim_w * 2.0, rim_w * 2.0 + 4.0))
	_draw_aa_polygon(canvas, _make_rounded_rect_poly(groove_rect, r_out - rim_w * 0.65, 10), Color("#0284C7"), 1.6)

	# 4. Deep ocean-blue dialog interior (smooth per-vertex vertical gradient, no hard bands)
	var in_rect := Rect2(groove_rect.position + Vector2(groove_w, groove_w), groove_rect.size - Vector2(groove_w * 2.0, groove_w * 2.0))
	var in_r: float = maxf(14.0, r_out - rim_w - 4.0)
	var bg_bot: Color = Color("#0369A1") if not is_defeat else Color("#075985")
	var bg_top: Color = Color("#0B3B8C") if not is_defeat else Color("#1E2952")
	_draw_vertical_gradient_rounded_rect(canvas, in_rect, in_r, 10, bg_top, bg_bot)

	# 5. Crisp diagonal sky-blue stripes clipped neatly inside the inner dialog rect (with AA edges)
	var x0_lim: float = in_rect.position.x + 8.0
	var x1_lim: float = in_rect.position.x + in_rect.size.x - 8.0
	var y0_lim: float = in_rect.position.y + 8.0
	var y1_lim: float = in_rect.position.y + in_rect.size.y - 8.0
	var span_h: float = maxf(1.0, y1_lim - y0_lim)
	var stripe_col := Color(0.28, 0.78, 1.0, 0.13)
	var step: float = 68.0
	var sw: float = 30.0
	var x_off: float = -span_h
	while x_off < (x1_lim - x0_lim):
		var a: float = x0_lim + x_off
		var b: float = a + sw
		var c: float = b + span_h * 0.62
		var d: float = a + span_h * 0.62
		var poly := PackedVector2Array([
			Vector2(clampf(a, x0_lim, x1_lim), y0_lim),
			Vector2(clampf(b, x0_lim, x1_lim), y0_lim),
			Vector2(clampf(c, x0_lim, x1_lim), y1_lim),
			Vector2(clampf(d, x0_lim, x1_lim), y1_lim),
		])
		_draw_aa_polygon(canvas, poly, stripe_col, 1.6)
		x_off += step

static func draw_dialog_ribbon_header(canvas: Control, center_x: float, top_y: float, width: float, height: float, is_defeat: bool = false, arc_radius: float = 0.0) -> void:
	var hw: float = width * 0.5
	var c_curl: Color = Color("#9F1239") if is_defeat else Color("#C2410C")
	var c_bot: Color = Color("#BE123C") if is_defeat else Color("#EA580C")
	var c_mid: Color = Color("#E11D48") if is_defeat else Color("#F59E0B")
	var c_top: Color = Color("#FB7185") if is_defeat else Color("#FDE047")

	# Exact circular arc lift matching CartoonHeadline(curved=true, arc_radius)
	var use_circle: bool = arc_radius > hw + 40.0
	var edge_h: float = sqrt(maxf(1.0, arc_radius * arc_radius - hw * hw)) if use_circle else 0.0
	var calc_lift := func(dx: float, scale_k: float) -> float:
		if use_circle:
			var clamped_dx: float = clampf(dx, -hw, hw)
			var y_arc: float = sqrt(maxf(1.0, arc_radius * arc_radius - clamped_dx * clamped_dx)) - edge_h
			return y_arc * scale_k
		var t: float = clampf((dx + hw) / maxf(1.0, width), 0.0, 1.0)
		return sin(t * PI) * 16.0 * scale_k

	const N: int = 32
	# 1. Soft drop shadow cast onto the top of the dialog body
	var sh_pts := PackedVector2Array()
	for i: int in range(N + 1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw, hw, t)
		sh_pts.append(Vector2(center_x + dx, top_y + 10.0 - calc_lift.call(dx, 1.0)))
	for i: int in range(N, -1, -1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw * 0.94, hw * 0.94, t)
		sh_pts.append(Vector2(center_x + dx, top_y + height + 12.0 - calc_lift.call(dx, 0.94)))
	_draw_aa_polygon(canvas, sh_pts, Color(0.02, 0.08, 0.22, 0.36), 1.8)

	# 2. Left & right 3D curled ribbon ears at both ends (anti-aliased circles)
	_draw_aa_circle(canvas, Vector2(center_x - hw + 8.0, top_y + 20.0), 18.0, c_curl, 28, 1.8)
	_draw_aa_circle(canvas, Vector2(center_x + hw - 8.0, top_y + 20.0), 18.0, c_curl, 28, 1.8)

	# 3. Main curved 3D ribbon body (dark bottom rim -> bright mid -> smooth sunlit top gradient)
	var body_pts := PackedVector2Array()
	for i: int in range(N + 1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw, hw, t)
		body_pts.append(Vector2(center_x + dx, top_y - calc_lift.call(dx, 1.0)))
	for i: int in range(N, -1, -1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw * 0.93, hw * 0.93, t)
		body_pts.append(Vector2(center_x + dx, top_y + height - calc_lift.call(dx, 0.96)))
	_draw_aa_polygon(canvas, body_pts, c_bot, 1.8)

	var mid_pts := PackedVector2Array()
	for i: int in range(N + 1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw + 4.0, hw - 4.0, t)
		mid_pts.append(Vector2(center_x + dx, top_y + 2.0 - calc_lift.call(dx, 1.0)))
	for i: int in range(N, -1, -1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw * 0.93 + 4.0, hw * 0.93 - 4.0, t)
		mid_pts.append(Vector2(center_x + dx, top_y + height - 9.0 - calc_lift.call(dx, 0.96)))
	_draw_aa_polygon(canvas, mid_pts, c_mid, 1.8)

	# Smooth top highlight gradient aligned flush with mid_pts ends (no corner notch or hard cut)
	var top_hw_bot: float = lerpf(hw - 4.0, hw * 0.93 - 4.0, 0.52)
	var top_pts := PackedVector2Array()
	var top_cols := PackedColorArray()
	for i: int in range(N + 1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-hw + 4.0, hw - 4.0, t)
		top_pts.append(Vector2(center_x + dx, top_y + 2.0 - calc_lift.call(dx, 1.0)))
		top_cols.append(c_top)
	for i: int in range(N, -1, -1):
		var t: float = float(i) / float(N)
		var dx: float = lerpf(-top_hw_bot, top_hw_bot, t)
		top_pts.append(Vector2(center_x + dx, top_y + height * 0.52 - calc_lift.call(dx, 0.98)))
		top_cols.append(c_mid)
	_draw_aa_gradient_polygon(canvas, top_pts, top_cols, 1.6)

	# 4. Crisp glossy specular shine following the exact arc crest of the ribbon
	var shine_pts := PackedVector2Array()
	for i: int in range(20):
		var t: float = lerpf(0.16, 0.74, float(i) / 19.0)
		var dx: float = lerpf(-hw, hw, t)
		shine_pts.append(Vector2(center_x + dx, top_y + 9.0 - calc_lift.call(dx, 1.0)))
	canvas.draw_polyline(shine_pts, Color(1.0, 0.99, 0.92, 0.62), 6.0, true)

static func attach_press_bounce(btn: BaseButton) -> void:
	btn.button_down.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		if btn.has_meta("_press_bounce_tw"):
			var old_tw: Tween = btn.get_meta("_press_bounce_tw") as Tween
			if old_tw != null and old_tw.is_valid():
				old_tw.kill()
		var tw: Tween = btn.create_tween()
		btn.set_meta("_press_bounce_tw", tw)
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.button_up.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		if btn.has_meta("_press_bounce_tw"):
			var old_tw: Tween = btn.get_meta("_press_bounce_tw") as Tween
			if old_tw != null and old_tw.is_valid():
				old_tw.kill()
		var tw: Tween = btn.create_tween()
		btn.set_meta("_press_bounce_tw", tw)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
