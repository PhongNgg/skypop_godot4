class_name PopBurst
extends Node2D

const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")

var _color: Color = Color("#38BDF8")
var _t: float = 0.0
var _dur: float = 0.42
var _big: bool = false
var _droplets: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []

func start(p_color: Color, p_big: bool = false) -> void:
	_color = p_color
	_big = p_big
	_t = 0.0
	_dur = 0.52 if p_big else 0.40
	_droplets.clear()
	_sparks.clear()

	var count: int = 16 if p_big else 11
	for i: int in range(count):
		var ang: float = (TAU / float(count)) * float(i) + randf_range(-0.24, 0.24)
		_droplets.append({
			"dir": Vector2(cos(ang), sin(ang)),
			"spd": randf_range(190.0, 420.0 if p_big else 320.0),
			"r": randf_range(5.5, 12.5 if p_big else 9.5),
			"grav": randf_range(260.0, 440.0),
		})

	var sp_count: int = 8 if p_big else 5
	for i: int in range(sp_count):
		var ang: float = randf_range(0.0, TAU)
		_sparks.append({
			"dir": Vector2(cos(ang), sin(ang)),
			"spd": randf_range(110.0, 290.0),
			"size": randf_range(18.0, 38.0 if p_big else 26.0),
		})

func _process(delta: float) -> void:
	_t += delta
	if _t >= _dur:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var frac: float = clampf(_t / _dur, 0.0, 1.0)
	var ease_out: float = 1.0 - pow(1.0 - frac, 2.4)
	var inv: float = 1.0 - frac
	var scale_m: float = 1.45 if _big else 1.0

	# Soft radiant aura flash
	var glow_sz: float = lerpf(42.0, 155.0, ease_out) * scale_m
	draw_texture_rect(
		GLOW_TEX,
		Rect2(Vector2(-glow_sz, -glow_sz) * 0.5, Vector2(glow_sz, glow_sz)),
		false,
		Color(_color.r, _color.g, _color.b, inv * 0.72)
	)

	# Expanding luminous bubble shock ring
	draw_arc(
		Vector2.ZERO,
		lerpf(18.0, 82.0 * scale_m, ease_out),
		0.0, TAU, 32,
		Color(minf(1.0, _color.r + 0.35), minf(1.0, _color.g + 0.35), minf(1.0, _color.b + 0.35), inv * 0.92),
		6.5 * inv
	)

	# Crisp 4-point center starburst flash
	if frac < 0.52:
		var sf: float = 1.0 - (frac / 0.52)
		var star_sz: float = lerpf(88.0, 26.0, frac / 0.52) * scale_m
		draw_texture_rect(
			SPARKLE_TEX,
			Rect2(Vector2(-star_sz, -star_sz) * 0.5, Vector2(star_sz, star_sz)),
			false,
			Color(1.0, 0.99, 0.90, sf)
		)

	# Glossy flying jelly droplets with subtle gravity arc
	for d: Dictionary in _droplets:
		var dir: Vector2 = d["dir"] as Vector2
		var pos: Vector2 = dir * float(d["spd"]) * _t + Vector2(0.0, 0.5 * float(d["grav"]) * _t * _t)
		var rad: float = float(d["r"]) * (0.35 + 0.65 * inv)
		draw_circle(pos, rad, Color(_color.r, _color.g, _color.b, inv))
		draw_circle(pos - Vector2(rad * 0.3, rad * 0.3), rad * 0.42, Color(1.0, 1.0, 1.0, inv * 0.88))

	# Twinkling sparkle stars radiating outward
	for s: Dictionary in _sparks:
		var dir: Vector2 = s["dir"] as Vector2
		var pos: Vector2 = dir * float(s["spd"]) * ease_out * 0.55
		var sz: float = float(s["size"]) * inv
		draw_texture_rect(
			SPARKLE_TEX,
			Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)),
			false,
			Color(1.0, 0.98, 0.84, inv * 0.95)
		)
