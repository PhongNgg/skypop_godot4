class_name BoosterGuideBanner
extends Control

## Non-blocking floating 3D cartoon guide banner for first-time power-up activation.
## Outer wrapper uses MOUSE_FILTER_IGNORE so players can aim & fire immediately while viewing the hint.

signal dismissed

const BUBBLE_BOMB_TEX: Texture2D = preload("res://assets/sprites/bubble_bomb.png")
const BUBBLE_RAINBOW_TEX: Texture2D = preload("res://assets/sprites/bubble_rainbow.png")
const BUBBLE_FIRE_TEX: Texture2D = preload("res://assets/sprites/bubble_fire.png")
const BUBBLE_LIGHTNING_TEX: Texture2D = preload("res://assets/sprites/bubble_lightning.png")
const IC_AIM: Texture2D = preload("res://assets/ui/ic_aim.svg")

var _booster_id: String = "bomb"
var _card: PanelContainer = null
var _card_style: StyleBoxFlat = null
var _orb: PanelContainer = null
var _orb_style: StyleBoxFlat = null
var _icon_rect: TextureRect = null
var _title_lbl: Label = null
var _desc_lbl: Label = null
var _cancel_lbl: Label = null
var _btn_got_it: Button = null
var _row: HBoxContainer = null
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
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var meta: Dictionary = _get_booster_meta(_booster_id)
	var border_col: Color = meta["border"] as Color
	var glow_col: Color = meta["glow"] as Color

	if _card == null:
		_card = PanelContainer.new()
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card_style = StyleBoxFlat.new()
		_card_style.bg_color = Color(0.06, 0.14, 0.30, 0.94)
		_card_style.set_border_width_all(3)
		_card_style.border_width_bottom = 7
		_card_style.set_corner_radius_all(28)
		_card_style.shadow_size = 18
		_card_style.shadow_offset = Vector2(0, 6)
		_card.add_theme_stylebox_override("panel", _card_style)
		add_child(_card)

		_row = HBoxContainer.new()
		_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.add_child(_row)

		_orb = PanelContainer.new()
		_orb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_orb_style = StyleBoxFlat.new()
		_orb_style.set_border_width_all(3)
		_orb.add_theme_stylebox_override("panel", _orb_style)
		_row.add_child(_orb)

		_icon_rect = TextureRect.new()
		_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_orb.add_child(_icon_rect)

		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		mid_vb.add_theme_constant_override("separation", 4)
		mid_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_row.add_child(mid_vb)

		var hdr_hb := HBoxContainer.new()
		hdr_hb.add_theme_constant_override("separation", 10)
		hdr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_vb.add_child(hdr_hb)

		_title_lbl = Label.new()
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_cartoon_title(_title_lbl, Color("#FEF08A"), Color("#0F172A"), 6)
		hdr_hb.add_child(_title_lbl)

		_cancel_lbl = Label.new()
		_cancel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cancel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		UiTheme.style_label(_cancel_lbl, Color("#BAE6FD"))
		hdr_hb.add_child(_cancel_lbl)

		_desc_lbl = Label.new()
		_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.style_label(_desc_lbl, Color("#F8FAFC"))
		mid_vb.add_child(_desc_lbl)

		_btn_got_it = Button.new()
		_btn_got_it.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiTheme.style_glossy_cta(_btn_got_it, Color("#10B981"), Color("#A7F3D0"), Color(0.16, 0.85, 0.58, 0.45), 22)
		UiTheme.attach_press_bounce(_btn_got_it)
		_btn_got_it.pressed.connect(func() -> void:
			EventBus.sfx_requested.emit("ui_click", 1.0)
			dismiss_banner(true)
		)
		_row.add_child(_btn_got_it)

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
	var s: float = layout.ui_scale
	var card_w: float = minf(layout.popup_width * 0.96, 940.0)
	card_w = minf(card_w, layout.viewport_size.x - 32.0)

	var pad_x: int = int(roundf(18.0 * s))
	var pad_y: int = int(roundf(14.0 * s))
	_card_style.content_margin_left = pad_x
	_card_style.content_margin_right = pad_x
	_card_style.content_margin_top = pad_y
	_card_style.content_margin_bottom = pad_y
	_row.add_theme_constant_override("separation", int(roundf(16.0 * s)))

	var orb_sz: float = 92.0 * s
	_orb.custom_minimum_size = Vector2(orb_sz, orb_sz)
	_orb_style.set_corner_radius_all(int(roundf(46.0 * s)))
	var orb_pad: int = int(roundf(12.0 * s))
	_orb_style.content_margin_left = orb_pad
	_orb_style.content_margin_right = orb_pad
	_orb_style.content_margin_top = orb_pad
	_orb_style.content_margin_bottom = orb_pad

	_title_lbl.add_theme_font_size_override("font_size", int(roundf(30.0 * s)))
	_cancel_lbl.add_theme_font_size_override("font_size", int(roundf(19.0 * s)))
	_desc_lbl.add_theme_font_size_override("font_size", int(roundf(24.0 * s)))
	_btn_got_it.custom_minimum_size = Vector2(150.0 * s, 74.0 * s)
	_btn_got_it.add_theme_font_size_override("font_size", int(roundf(24.0 * s)))

	var min_h: float = maxf(124.0 * s, _card.get_combined_minimum_size().y)
	_card.custom_minimum_size = Vector2(card_w, 0.0)
	_card.size = Vector2(card_w, min_h)
	_card.position = Vector2((layout.viewport_size.x - card_w) * 0.5, anchor_bottom_y - min_h)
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
