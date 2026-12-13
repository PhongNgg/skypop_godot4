class_name PopBurst
extends Node2D

const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")

var _color: Color = Color("#38BDF8")
var _t: float = 0.0
var _dur: float = 0.42
var _big: bool = false
var _drop_dirs: PackedVector2Array = PackedVector2Array()
var _drop_spds: PackedFloat32Array = PackedFloat32Array()
var _drop_rads: PackedFloat32Array = PackedFloat32Array()
var _drop_gravs: PackedFloat32Array = PackedFloat32Array()
var _spark_dirs: PackedVector2Array = PackedVector2Array()
var _spark_spds: PackedFloat32Array = PackedFloat32Array()
var _spark_sizes: PackedFloat32Array = PackedFloat32Array()

func start(p_color: Color, p_big: bool = false) -> void:
	_color = p_color
	_big = p_big
	_t = 0.0
	_dur = 0.52 if p_big else 0.40

	var count: int = 16 if p_big else 11
	_drop_dirs.resize(count)
	_drop_spds.resize(count)
	_drop_rads.resize(count)
	_drop_gravs.resize(count)
	for i: int in range(count):
		var ang: float = (TAU / float(count)) * float(i) + randf_range(-0.24, 0.24)
		_drop_dirs[i] = Vector2(cos(ang), sin(ang))
		_drop_spds[i] = randf_range(190.0, 420.0 if p_big else 320.0)
		_drop_rads[i] = randf_range(5.5, 12.5 if p_big else 9.5)
		_drop_gravs[i] = randf_range(260.0, 440.0)

	var sp_count: int = 8 if p_big else 5
	_spark_dirs.resize(sp_count)
	_spark_spds.resize(sp_count)
	_spark_sizes.resize(sp_count)
	for i: int in range(sp_count):
		var ang: float = randf_range(0.0, TAU)
		_spark_dirs[i] = Vector2(cos(ang), sin(ang))
		_spark_spds[i] = randf_range(110.0, 290.0)
		_spark_sizes[i] = randf_range(18.0, 38.0 if p_big else 26.0)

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
	var half_t2: float = 0.5 * _t * _t
	var drop_col := Color(_color.r, _color.g, _color.b, inv)
	var hi_col := Color(1.0, 1.0, 1.0, inv * 0.88)
	var rad_mul: float = 0.35 + 0.65 * inv
	for i: int in range(_drop_dirs.size()):
		var pos: Vector2 = _drop_dirs[i] * (_drop_spds[i] * _t) + Vector2(0.0, _drop_gravs[i] * half_t2)
		var rad: float = _drop_rads[i] * rad_mul
		draw_circle(pos, rad, drop_col)
		draw_circle(pos - Vector2(rad * 0.3, rad * 0.3), rad * 0.42, hi_col)

	# Twinkling sparkle stars radiating outward
	var spark_col := Color(1.0, 0.98, 0.84, inv * 0.95)
	var spark_travel: float = ease_out * 0.55
	for i: int in range(_spark_dirs.size()):
		var pos: Vector2 = _spark_dirs[i] * (_spark_spds[i] * spark_travel)
		var sz: float = _spark_sizes[i] * inv
		draw_texture_rect(
			SPARKLE_TEX,
			Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)),
			false,
			spark_col
		)
