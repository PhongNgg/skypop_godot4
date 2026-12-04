class_name ArchedCartoonLabel
extends Control

## Backgroundless rainbow-arched 3D yellow cartoon HUD label (title + value stacked vertically).

@export var title_text: String = "LEVEL":
	set(v):
		if title_text != v:
			title_text = v
			queue_redraw()

@export var value_text: String = "1":
	set(v):
		if value_text != v:
			value_text = v
			queue_redraw()

@export var title_font_size: int = 34:
	set(v):
		title_font_size = v
		queue_redraw()

@export var value_font_size: int = 58:
	set(v):
		value_font_size = v
		queue_redraw()

@export var title_arc_radius: float = 185.0
@export var value_arc_radius: float = 265.0
@export var letter_spacing: float = 2.5

@export var fill_color: Color = Color("#FFE600"):
	set(v):
		if fill_color != v:
			fill_color = v
			queue_redraw()

@export var highlight_color: Color = Color("#FFF96B")
@export var outline_color: Color = Color("#C33000")
@export var extrude_color: Color = Color("#9E2200")

var _font: Font = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UiTheme.get_cartoon_font()
	resized.connect(queue_redraw)
	queue_redraw()

func set_hud_values(new_title: String, new_value: String) -> void:
	var changed: bool = (title_text != new_title) or (value_text != new_value)
	title_text = new_title
	value_text = new_value
	if changed:
		queue_redraw()

func set_warning_state(is_warning: bool) -> void:
	var target_fill: Color = Color("#FF9E7D") if is_warning else Color("#FFE600")
	var target_hi: Color = Color("#FFD6C2") if is_warning else Color("#FFF96B")
	if fill_color != target_fill or highlight_color != target_hi:
		fill_color = target_fill
		highlight_color = target_hi
		queue_redraw()

func _draw() -> void:
	if _font == null:
		_font = UiTheme.get_cartoon_font()
	if _font == null:
		return

	var cx: float = size.x * 0.5
	var eff_title_sz: int = mini(title_font_size, maxi(14, int(roundf(size.y * 0.27))))
	var eff_value_sz: int = mini(value_font_size, maxi(18, int(roundf(size.y * 0.44))))
	var title_ext: float = maxf(2.0, float(eff_title_sz) * 0.13)
	var value_ext: float = maxf(2.5, float(eff_value_sz) * 0.10)
	var title_h: float = float(eff_title_sz) * 0.78
	var value_h: float = float(eff_value_sz) * 0.78
	var gap_y: float = clampf(size.y * 0.08, 6.0, 14.0)
	var total_h: float = title_h + gap_y + value_h + value_ext
	var top_y: float = (size.y - total_h) * 0.5
	var title_y: float = top_y + title_h * 0.5
	var value_y: float = top_y + title_h + gap_y + value_h * 0.5

	if not title_text.is_empty():
		_draw_arched_text(title_text, Vector2(cx, title_y), eff_title_sz, maxf(140.0, title_arc_radius), maxi(4, int(roundf(float(eff_title_sz) * 0.26))), title_ext)
	if not value_text.is_empty():
		_draw_arched_text(value_text, Vector2(cx, value_y), eff_value_sz, maxf(180.0, value_arc_radius), maxi(5, int(roundf(float(eff_value_sz) * 0.20))), value_ext)

func _draw_arched_text(txt: String, center: Vector2, font_size: int, arc_radius: float, outline_sz: int, extrude_y: float) -> void:
	var draw_size: int = font_size
	var chars: PackedStringArray = PackedStringArray()
	var widths: PackedFloat32Array = PackedFloat32Array()
	var total_w: float = 0.0

	for i: int in range(txt.length()):
		var ch: String = txt.substr(i, 1)
		chars.append(ch)
		var ch_w: float = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size).x
		widths.append(ch_w)
		total_w += ch_w
		if i < txt.length() - 1:
			total_w += letter_spacing

	var max_w: float = maxf(48.0, size.x - 10.0)
	if size.x > 24.0 and total_w > max_w:
		var ratio: float = max_w / maxf(1.0, total_w)
		draw_size = maxi(14, int(floorf(float(draw_size) * ratio)))
		outline_sz = maxi(3, int(roundf(float(outline_sz) * ratio)))
		total_w = 0.0
		for i: int in range(chars.size()):
			var ch_w: float = _font.get_string_size(chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size).x
			widths[i] = ch_w
			total_w += ch_w
			if i < chars.size() - 1:
				total_w += letter_spacing

	var ascent: float = _font.get_ascent(draw_size)
	var baseline_y: float = ascent * 0.36
	var safe_radius: float = maxf(120.0, arc_radius)
	var arc_center := Vector2(center.x, center.y + safe_radius)
	var cur_x: float = -total_w * 0.5

	for i: int in range(chars.size()):
		var ch: String = chars[i]
		var ch_w: float = widths[i]
		var char_mid_x: float = cur_x + ch_w * 0.5
		cur_x += ch_w + letter_spacing

		var theta: float = 0.0 if chars.size() <= 1 else (char_mid_x / safe_radius)
		var pos := Vector2(
			arc_center.x + safe_radius * sin(theta),
			arc_center.y - safe_radius * cos(theta)
		)
		var local_origin := Vector2(-ch_w * 0.5, baseline_y)

		draw_set_transform(pos, theta, Vector2.ONE)

		# 1. Deep 3D downward burnt-orange extrusion
		_font.draw_string_outline(get_canvas_item(), local_origin + Vector2(0.0, extrude_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, outline_sz + 2, extrude_color)
		_font.draw_string(get_canvas_item(), local_origin + Vector2(0.0, extrude_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, extrude_color)

		# 2. Crisp warm burnt-orange outer outline
		_font.draw_string_outline(get_canvas_item(), local_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, outline_sz, outline_color)

		# 3. Sunny yellow main fill + subtle bright lemon-yellow upper gloss
		_font.draw_string(get_canvas_item(), local_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, fill_color)
		_font.draw_string(get_canvas_item(), local_origin + Vector2(0.0, -1.5), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, Color(highlight_color.r, highlight_color.g, highlight_color.b, 0.42))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
