class_name CloudLogoTitle
extends Control

## Fluffy 3D billowy cloud wordmark for the Home screen ("SKYPOP"):
## - Sculpted arched cumulus cloud bed hugging the curved letters with gentle breathing puffs
## - Golden-yellow 3D cartoon curved letters ("SKYPOP") matching the Game Screen ArchedCartoonLabel style
## - Twinkling sparkles perched on the cloud peaks (100% MOUSE_FILTER_IGNORE, zero extra shaders)

const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const PUFF_DEFS: Array[Vector4] = [
	Vector4(-0.56, 26.0, 56.0, 0.2),
	Vector4(-0.44, -6.0, 74.0, 0.9),
	Vector4(-0.30, -24.0, 82.0, 1.6),
	Vector4(-0.14, -36.0, 92.0, 2.3),
	Vector4(0.02, -40.0, 96.0, 3.0),
	Vector4(0.18, -32.0, 88.0, 3.7),
	Vector4(0.33, -18.0, 80.0, 4.4),
	Vector4(0.47, 2.0, 70.0, 5.1),
	Vector4(0.57, 28.0, 52.0, 5.8),
	Vector4(-0.34, 34.0, 68.0, 1.1),
	Vector4(-0.12, 42.0, 78.0, 2.5),
	Vector4(0.12, 42.0, 78.0, 3.9),
	Vector4(0.35, 34.0, 66.0, 5.0),
]

@export var logo_text: String = "SKYPOP"
@export var font_size: int = 168
@export var arc_radius: float = 1050.0
@export var letter_spacing: float = 4.0

var _font: Font = null
var _time: float = 0.0
var _cached_text: String = ""
var _cached_font_size: int = -1
var _cached_letter_spacing: float = -1.0
var _cached_size: Vector2 = Vector2(-1.0, -1.0)
var _cached_draw_size: int = 168
var _cached_chars: PackedStringArray = PackedStringArray()
var _cached_widths: PackedFloat32Array = PackedFloat32Array()
var _cached_total_w: float = 0.0
var _sparkle_specs: Array[Dictionary] = [
	{"t": -0.44, "dy": -54.0, "sz": 34.0, "phase": 0.4},
	{"t": -0.06, "dy": -78.0, "sz": 42.0, "phase": 1.8},
	{"t": 0.34, "dy": -62.0, "sz": 32.0, "phase": 3.1},
	{"t": 0.48, "dy": 14.0, "sz": 26.0, "phase": 4.5},
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = UiTheme.get_cartoon_font()
	resized.connect(queue_redraw)
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _recompute_text_metrics(sz: Vector2) -> void:
	_cached_text = logo_text
	_cached_font_size = font_size
	_cached_letter_spacing = letter_spacing
	_cached_size = sz
	_cached_draw_size = font_size
	_cached_chars.clear()
	_cached_widths.clear()
	_cached_total_w = 0.0
	for i: int in range(logo_text.length()):
		var ch: String = logo_text.substr(i, 1)
		_cached_chars.append(ch)
		var ch_w: float = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _cached_draw_size).x
		_cached_widths.append(ch_w)
		_cached_total_w += ch_w
		if i < logo_text.length() - 1:
			_cached_total_w += letter_spacing

	var max_w: float = maxf(240.0, sz.x - 130.0)
	if _cached_total_w > max_w:
		var shrink: float = max_w / maxf(1.0, _cached_total_w)
		_cached_draw_size = maxi(48, int(floorf(float(_cached_draw_size) * shrink)))
		_cached_total_w = 0.0
		for i: int in range(_cached_chars.size()):
			var ch_w: float = _font.get_string_size(_cached_chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, _cached_draw_size).x
			_cached_widths[i] = ch_w
			_cached_total_w += ch_w
			if i < _cached_chars.size() - 1:
				_cached_total_w += letter_spacing

func _draw() -> void:
	if _font == null:
		_font = UiTheme.get_cartoon_font()
	if _font == null or logo_text.is_empty():
		return

	var sz: Vector2 = size
	if sz.x < 40.0 or sz.y < 40.0:
		return

	# Measure and auto-fit curved text cleanly inside control width (cached)
	if _cached_text != logo_text or _cached_font_size != font_size or not is_equal_approx(_cached_letter_spacing, letter_spacing) or not _cached_size.is_equal_approx(sz):
		_recompute_text_metrics(sz)

	var draw_size: int = _cached_draw_size
	var chars: PackedStringArray = _cached_chars
	var widths: PackedFloat32Array = _cached_widths
	var total_w: float = _cached_total_w

	var safe_radius: float = maxf(total_w * 1.45, arc_radius)
	var max_theta: float = (total_w * 0.5) / safe_radius
	var arch_drop: float = safe_radius * (1.0 - cos(max_theta))
	var top_center_y: float = sz.y * 0.52 - arch_drop * 0.35
	var arc_center := Vector2(sz.x * 0.5, top_center_y + safe_radius)

	# 1. Billowy Cumulus Cloud Cushion hugging the curved wordmark
	var cloud_span: float = total_w + 96.0
	var cloud_scale: float = clampf(float(draw_size) / 168.0, 0.55, 1.15)

	# Pass 1A: Soft atmospheric blue sky shadow under the cloud
	for p: Vector4 in PUFF_DEFS:
		var breath: float = 1.0 + 0.03 * sin(_time * 1.9 + p.w)
		var theta_p: float = (p.x * cloud_span) / safe_radius
		var pos_p := Vector2(
			arc_center.x + safe_radius * sin(theta_p),
			arc_center.y - safe_radius * cos(theta_p) + p.y * cloud_scale
		)
		var rad: float = p.z * cloud_scale * breath
		draw_circle(pos_p + Vector2(0.0, 16.0 * cloud_scale), rad * 1.05, Color(0.06, 0.26, 0.56, 0.24))

	# Pass 1B: Cool sky-blue fluffy cloud underside rim
	for p: Vector4 in PUFF_DEFS:
		var breath: float = 1.0 + 0.03 * sin(_time * 1.9 + p.w)
		var theta_p: float = (p.x * cloud_span) / safe_radius
		var pos_p := Vector2(
			arc_center.x + safe_radius * sin(theta_p),
			arc_center.y - safe_radius * cos(theta_p) + p.y * cloud_scale
		)
		var rad: float = p.z * cloud_scale * breath
		draw_circle(pos_p + Vector2(0.0, 7.0 * cloud_scale), rad * 1.02, Color(0.73, 0.89, 1.0, 0.94))

	# Pass 1C: Sunlit snowy-white cumulus cloud body
	for p: Vector4 in PUFF_DEFS:
		var breath: float = 1.0 + 0.03 * sin(_time * 1.9 + p.w)
		var theta_p: float = (p.x * cloud_span) / safe_radius
		var pos_p := Vector2(
			arc_center.x + safe_radius * sin(theta_p),
			arc_center.y - safe_radius * cos(theta_p) + p.y * cloud_scale
		)
		var rad: float = p.z * cloud_scale * breath
		draw_circle(pos_p, rad * 0.96, Color(0.985, 0.996, 1.0, 0.98))

	# Pass 1D: Small drifting mini-wisps flanking left & right
	for side: float in [-1.0, 1.0]:
		var drift: float = sin(_time * 1.6 + side) * 6.0
		var wx: float = sz.x * 0.5 + side * (cloud_span * 0.5 + 48.0) + drift
		var wy: float = top_center_y + arch_drop + 16.0 + cos(_time * 1.4 + side) * 4.0
		draw_circle(Vector2(wx, wy + 5.0), 22.0 * cloud_scale, Color(0.73, 0.89, 1.0, 0.72))
		draw_circle(Vector2(wx, wy), 20.0 * cloud_scale, Color(0.99, 0.996, 1.0, 0.92))
		draw_circle(Vector2(wx + side * 24.0 * cloud_scale, wy + 8.0), 13.0 * cloud_scale, Color(0.99, 0.996, 1.0, 0.84))

	# 2. Sunny Golden-Yellow Curved Cartoon Letters ("SKYPOP") matching Game Screen style
	var ascent: float = _font.get_ascent(draw_size)
	var baseline_y: float = ascent * 0.36
	var out_sz: int = maxi(14, int(roundf(float(draw_size) * 0.16)))
	var ext_y: float = maxf(6.0, float(draw_size) * 0.072)
	var cur_x: float = -total_w * 0.5

	for i: int in range(chars.size()):
		var ch: String = chars[i]
		var ch_w: float = widths[i]
		var char_mid_x: float = cur_x + ch_w * 0.5
		cur_x += ch_w + letter_spacing

		var theta: float = 0.0 if chars.size() <= 1 else (char_mid_x / safe_radius)
		var wave_bob: float = sin(_time * 2.2 + float(i) * 0.65) * 3.5
		var pos := Vector2(
			arc_center.x + safe_radius * sin(theta),
			arc_center.y - safe_radius * cos(theta) + wave_bob
		)
		var local_origin := Vector2(-ch_w * 0.5, baseline_y)
		draw_set_transform(pos, theta, Vector2.ONE)

		# 2A. Deep 3D downward burnt-orange extrusion
		_font.draw_string_outline(get_canvas_item(), local_origin + Vector2(0.0, ext_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, out_sz + 4, UiTheme.GAME_TEXT_EXTRUDE)
		_font.draw_string(get_canvas_item(), local_origin + Vector2(0.0, ext_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, UiTheme.GAME_TEXT_EXTRUDE)

		# 2B. Crisp warm burnt-orange outer outline
		_font.draw_string_outline(get_canvas_item(), local_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, out_sz, UiTheme.GAME_TEXT_OUTLINE)

		# 2C. Sunny yellow main fill + upper bright lemon-yellow gloss
		_font.draw_string(get_canvas_item(), local_origin, ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, UiTheme.GAME_TEXT_FILL)
		_font.draw_string(get_canvas_item(), local_origin + Vector2(0.0, -3.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, draw_size, Color(UiTheme.GAME_TEXT_HIGHLIGHT.r, UiTheme.GAME_TEXT_HIGHLIGHT.g, UiTheme.GAME_TEXT_HIGHLIGHT.b, 0.52))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Twinkling sky sparkles perched around the fluffy cloud peaks
	for sp: Dictionary in _sparkle_specs:
		var tw: float = 0.35 + 0.65 * pow(sin(_time * 3.1 + float(sp["phase"])) * 0.5 + 0.5, 1.8)
		var s_sz: float = float(sp["sz"]) * cloud_scale * (0.76 + 0.32 * tw)
		var theta_s: float = (float(sp["t"]) * cloud_span) / safe_radius
		var s_pos := Vector2(
			arc_center.x + safe_radius * sin(theta_s),
			arc_center.y - safe_radius * cos(theta_s) + float(sp["dy"]) * cloud_scale
		)
		draw_texture_rect(
			SPARKLE_TEX,
			Rect2(s_pos - Vector2(s_sz, s_sz) * 0.5, Vector2(s_sz, s_sz)),
			false,
			Color(1.0, 0.98, 0.86, 0.92 * tw)
		)
