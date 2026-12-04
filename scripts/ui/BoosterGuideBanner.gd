class_name BoosterGuideBanner
extends Control

## Non-blocking floating 3D cartoon guide banner for first-time power-up activation.
## Uses a deterministic 2-row responsive Panel + MarginContainer matching dialog typography
## across all screen sizes (compact phones, 16:9, 20:9, 2K/QHD+, foldables, and tablets).

signal dismissed

const BUBBLE_BOMB_TEX: Texture2D = preload("res://assets/sprites/bubble_bomb.png")
const BUBBLE_RAINBOW_TEX: Texture2D = preload("res://assets/sprites/bubble_rainbow.png")
const BUBBLE_FIRE_TEX: Texture2D = preload("res://assets/sprites/bubble_fire.png")
const BUBBLE_LIGHTNING_TEX: Texture2D = preload("res://assets/sprites/bubble_lightning.png")
const IC_AIM: Texture2D = preload("res://assets/ui/ic_aim.svg")

var _booster_id: String = "bomb"
var _card: Panel = null
var _card_style: StyleBoxFlat = null
var _margin: MarginContainer = null
var _root_vb: VBoxContainer = null
var _top_row: HBoxContainer = null
var _bot_row: HBoxContainer = null
var _orb: PanelContainer = null
var _orb_style: StyleBoxFlat = null
var _icon_rect: TextureRect = null
var _text_vb: VBoxContainer = null
var _title_lbl: Label = null
var _desc_lbl: Label = null
var _cancel_lbl: Label = null
var _btn_got_it: Button = null
var _is_dismissing: bool = false

static func _get_booster_meta(booster_id: String) -> Dictionary:
	match booster_id.to_lower():
		"bomb":
			return {
				"icon": BUBBLE_BOMB_TEX,
				"title_key": "GUIDE_BOMB_TITLE",
				"desc_key": "GUIDE_BOMB_DESC",
				"border": Color("#FB923C"),
				"orb_bg": Color("#431407"),
				"glow": Color(0.98, 0.52, 0.20, 0.48),
				"can_cancel": true,
			}
		"rainbow":
			return {
				"icon": BUBBLE_RAINBOW_TEX,
				"title_key": "GUIDE_RAINBOW_TITLE",
				"desc_key": "GUIDE_RAINBOW_DESC",
				"border": Color("#F472B6"),
				"orb_bg": Color("#3B0764"),
				"glow": Color(0.94, 0.42, 0.88, 0.48),
				"can_cancel": true,
			}
		"fire":
			return {
				"icon": BUBBLE_FIRE_TEX,
				"title_key": "GUIDE_FIRE_TITLE",
				"desc_key": "GUIDE_FIRE_DESC",
				"border": Color("#F97316"),
				"orb_bg": Color("#431407"),
				"glow": Color(0.98, 0.48, 0.12, 0.50),
				"can_cancel": true,
			}
		"lightning":
			return {
				"icon": BUBBLE_LIGHTNING_TEX,
				"title_key": "GUIDE_LIGHTNING_TITLE",
				"desc_key": "GUIDE_LIGHTNING_DESC",
				"border": Color("#38BDF8"),
				"orb_bg": Color("#172554"),
				"glow": Color(0.22, 0.74, 0.98, 0.50),
				"can_cancel": true,
			}
		_:
			return {
				"icon": IC_AIM,
				"title_key": "GUIDE_AIM_TITLE",
				"desc_key": "GUIDE_AIM_DESC",
				"border": Color("#6EE7B7"),
				"orb_bg": Color("#064E3B"),
				"glow": Color(0.20, 0.88, 0.62, 0.48),
				"can_cancel": false,
			}

func setup_booster(booster_id: String, layout: ViewportAdapter, anchor_bottom_y: float) -> void:
	_booster_id = booster_id.to_lower()
	_is_dismissing = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	if layout != null:
		size = layout.viewport_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var meta: Dictionary = _get_booster_meta(_booster_id)
	var border_col: Color = meta["border"] as Color
	var glow_col: Color = meta["glow"] as Color

	if _card == null:
		_card = Panel.new()
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_style = StyleBoxFlat.new()
		_card_style.bg_color = Color(0.06, 0.14, 0.30, 0.95)
		_card_style.set_border_width_all(4)
		_card_style.border_width_bottom = 9
		_card_style.set_corner_radius_all(32)
		_card_style.shadow_size = 22
		_card_style.shadow_offset = Vector2(0, 8)
		_card.add_theme_stylebox_override("panel", _card_style)
		add_child(_card)

		_margin = MarginContainer.new()
		_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(_margin)

		_root_vb = VBoxContainer.new()
		_root_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		_root_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_margin.add_child(_root_vb)

		# Row 1: Booster Orb + Title & Description
		_top_row = HBoxContainer.new()
		_top_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root_vb.add_child(_top_row)

		_orb = PanelContainer.new()
		_orb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_orb_style = StyleBoxFlat.new()
		_orb_style.set_border_width_all(4)
		_orb.add_theme_stylebox_override("panel", _orb_style)
		_top_row.add_child(_orb)

		_icon_rect = TextureRect.new()
		_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_orb.add_child(_icon_rect)

		_text_vb = VBoxContainer.new()
		_text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_text_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		_text_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top_row.add_child(_text_vb)

		_title_lbl = Label.new()
		_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_cartoon_title(_title_lbl, Color("#FEF08A"), Color("#0F172A"), 8)
		_text_vb.add_child(_title_lbl)

		_desc_lbl = Label.new()
		_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_game_text(_desc_lbl, Color("#F8FAFC"), Color("#0F172A"), 5, Color("#020617"), Vector2i(0, 2))
		_text_vb.add_child(_desc_lbl)

		# Row 2: Cancel hint (left) + Got It CTA (right)
		_bot_row = HBoxContainer.new()
		_bot_row.alignment = BoxContainer.ALIGNMENT_END
		_bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root_vb.add_child(_bot_row)

		_cancel_lbl = Label.new()
		_cancel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cancel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_cancel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_cancel_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_cancel_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiTheme.style_game_text(_cancel_lbl, Color("#BAE6FD"), Color("#0F172A"), 4, Color("#020617"), Vector2i(0, 2))
		_bot_row.add_child(_cancel_lbl)

		_btn_got_it = Button.new()
		_btn_got_it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiTheme.style_glossy_cta(_btn_got_it, Color("#10B981"), Color("#A7F3D0"), Color(0.16, 0.85, 0.58, 0.45), 26)
		UiTheme.attach_press_bounce(_btn_got_it)
		_btn_got_it.pressed.connect(func() -> void:
			dismiss_banner(true)
		)
		_bot_row.add_child(_btn_got_it)

	_card_style.border_color = border_col
	_card_style.shadow_color = glow_col
	_orb_style.bg_color = meta["orb_bg"] as Color
	_orb_style.border_color = border_col
	_icon_rect.texture = meta["icon"] as Texture2D
	_title_lbl.text = tr(str(meta["title_key"]))
	_desc_lbl.text = tr(str(meta["desc_key"]))
	_cancel_lbl.visible = bool(meta["can_cancel"])
	_cancel_lbl.text = "• %s" % tr("GUIDE_TAP_CANCEL")
	_btn_got_it.text = tr("GUIDE_GOT_IT")

	update_layout(layout, anchor_bottom_y)
	_play_pop_in()

func update_layout(layout: ViewportAdapter, anchor_bottom_y: float) -> void:
	if _card == null or layout == null:
		return
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	position = Vector2.ZERO
	size = layout.viewport_size

	# Scale consistently with CompletedPopupOverlay / ChestRewardOverlay / SkyPopupCard across all resolutions (including 2K/QHD+)
	var vp: Vector2 = layout.viewport_size
	var s: float = clampf(maxf(layout.ui_scale, minf(vp.x / 1080.0, vp.y / 1920.0)), 0.85, 1.35)
	var card_w: float = minf(layout.popup_width, vp.x - 36.0)
	card_w = clampf(card_w, minf(vp.x - 24.0, 560.0 * s), 1040.0 * s)

	var pad_x: int = int(roundf(28.0 * s))
	var pad_y: int = int(roundf(22.0 * s))
	_margin.add_theme_constant_override("margin_left", pad_x)
	_margin.add_theme_constant_override("margin_right", pad_x)
	_margin.add_theme_constant_override("margin_top", pad_y)
	_margin.add_theme_constant_override("margin_bottom", pad_y + 6)

	var row_sep: float = 16.0 * s
	var top_sep: float = 22.0 * s
	var bot_sep: float = 16.0 * s
	var text_sep: float = 8.0 * s
	_root_vb.add_theme_constant_override("separation", int(roundf(row_sep)))
	_top_row.add_theme_constant_override("separation", int(roundf(top_sep)))
	_bot_row.add_theme_constant_override("separation", int(roundf(bot_sep)))
	_text_vb.add_theme_constant_override("separation", int(roundf(text_sep)))

	var orb_sz: float = 114.0 * s
	_orb.custom_minimum_size = Vector2(orb_sz, orb_sz)
	_orb_style.set_corner_radius_all(int(roundf(orb_sz * 0.5)))
	var orb_pad: int = int(roundf(14.0 * s))
	_orb_style.content_margin_left = orb_pad
	_orb_style.content_margin_right = orb_pad
	_orb_style.content_margin_top = orb_pad
	_orb_style.content_margin_bottom = orb_pad

	# Match dialog font scale: Title 42*s, Body 32*s, Hint 26*s, CTA Button 36*s
	var title_fs: int = int(roundf(42.0 * s))
	var desc_fs: int = int(roundf(32.0 * s))
	var cancel_fs: int = int(roundf(26.0 * s))
	var btn_fs: int = int(roundf(36.0 * s))
	_title_lbl.add_theme_font_size_override("font_size", title_fs)
	_desc_lbl.add_theme_font_size_override("font_size", desc_fs)
	_cancel_lbl.add_theme_font_size_override("font_size", cancel_fs)
	_btn_got_it.add_theme_font_size_override("font_size", btn_fs)

	var btn_w: float = clampf(224.0 * s, 180.0, card_w * 0.42)
	var btn_h: float = 86.0 * s
	_btn_got_it.custom_minimum_size = Vector2(btn_w, btn_h)

	# Compute exact wrapped height deterministically against actual available column widths
	var inner_w: float = maxf(260.0, card_w - float(pad_x * 2))
	var text_w: float = maxf(180.0, inner_w - orb_sz - top_sep)
	var measure_font: Font = _desc_lbl.get_theme_default_font() if _desc_lbl.get_theme_default_font() != null else ThemeDB.fallback_font

	var title_h: float = float(title_fs) * 1.32
	var desc_h: float = float(desc_fs) * 2.4
	var cancel_h: float = 0.0
	if measure_font != null:
		if not _title_lbl.text.is_empty():
			title_h = measure_font.get_multiline_string_size(_title_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, text_w, title_fs).y + 6.0 * s
		if not _desc_lbl.text.is_empty():
			desc_h = measure_font.get_multiline_string_size(_desc_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, text_w, desc_fs).y + 12.0 * s
		if _cancel_lbl.visible and not _cancel_lbl.text.is_empty():
			var cancel_w: float = maxf(140.0, inner_w - btn_w - bot_sep)
			cancel_h = measure_font.get_multiline_string_size(_cancel_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, cancel_w, cancel_fs).y + 8.0 * s

	var top_h: float = maxf(orb_sz, title_h + text_sep + desc_h)
	var bot_h: float = maxf(btn_h, cancel_h)
	var needed_h: float = top_h + row_sep + bot_h + float(pad_y * 2 + 12)
	var max_allowed_h: float = maxf(260.0 * s, anchor_bottom_y - (layout.safe_top + 160.0))
	var card_h: float = clampf(needed_h, 224.0 * s, max_allowed_h)

	_card.size = Vector2(card_w, card_h)
	_card.position = Vector2((vp.x - card_w) * 0.5, anchor_bottom_y - card_h)
	_card.pivot_offset = _card.size * 0.5

func _play_pop_in() -> void:
	if _card == null:
		return
	_card.modulate.a = 0.0
	_card.scale = Vector2(0.85, 0.85)
	var tw: Tween = _card.create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)

func dismiss_banner(emit_sig: bool = false) -> void:
	if _is_dismissing:
		return
	_is_dismissing = true
	if emit_sig:
		dismissed.emit()
	if _card == null or not is_inside_tree():
		queue_free()
		return
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_card, "modulate:a", 0.0, 0.14)
	tw.tween_property(_card, "scale", Vector2(0.92, 0.92), 0.14)
	tw.chain().tween_callback(queue_free)
