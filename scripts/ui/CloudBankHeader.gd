class_name CloudBankHeader
extends Control

## Draws a seamless, billowy fluffy white cloud layer behind the gameplay TopBar HUD.

@export var cloud_base_color: Color = Color(0.988, 0.996, 1.0, 1.0)
@export var cloud_underside_color: Color = Color(0.792, 0.902, 1.0, 0.98)
@export var cloud_shadow_color: Color = Color(0.11, 0.28, 0.56, 0.24)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	queue_redraw()

func _draw() -> void:
	var w: float = maxf(640.0, size.x)
	var h: float = maxf(140.0, size.y)
	var width_scale: float = clampf(w / 1080.0, 0.78, 1.35)
	var shadow_pad: float = 14.0

	# Keep all cloud puffs + drop shadow strictly inside size.y so they never overlap gameplay bubbles
	# Each spec = Vector3(normalized_x, wave_lift_from_bottom, base_radius)
	var puff_specs: Array[Vector3] = [
		Vector3(0.00, 18.0, 62.0),
		Vector3(0.11, 8.0, 58.0),
		Vector3(0.23, 5.0, 62.0),
		Vector3(0.36, 2.0, 66.0),
		Vector3(0.50, 0.0, 70.0),
		Vector3(0.64, 2.0, 66.0),
		Vector3(0.77, 5.0, 62.0),
		Vector3(0.89, 8.0, 58.0),
		Vector3(1.00, 18.0, 62.0),
	]
	var max_puff_r: float = 70.0 * width_scale
	var body_h: float = maxf(64.0, h - shadow_pad - max_puff_r * 0.72)

	# Pass 1: Soft drop shadow cast onto sky (stays within size.y)
	draw_rect(Rect2(0.0, 0.0, w, body_h + 10.0), cloud_shadow_color, true)
	for spec: Vector3 in puff_specs:
		var r: float = spec.z * width_scale
		var cx: float = spec.x * w
		var cy: float = h - spec.y - r
		draw_circle(Vector2(cx, cy), r, cloud_shadow_color)

	# Pass 2: Soft sky-blue cloud underside rim
	draw_rect(Rect2(0.0, 0.0, w, body_h + 5.0), cloud_underside_color, true)
	for spec: Vector3 in puff_specs:
		var r: float = spec.z * width_scale
		var cx: float = spec.x * w
		var cy: float = h - 7.0 - spec.y - r
		draw_circle(Vector2(cx, cy), r, cloud_underside_color)

	# Pass 3: Main fluffy pure-white cloud body
	draw_rect(Rect2(0.0, 0.0, w, body_h), cloud_base_color, true)
	for spec: Vector3 in puff_specs:
		var r: float = spec.z * width_scale * 0.96
		var cx: float = spec.x * w
		var cy: float = h - shadow_pad - spec.y - r
		draw_circle(Vector2(cx, cy), r, cloud_base_color)
