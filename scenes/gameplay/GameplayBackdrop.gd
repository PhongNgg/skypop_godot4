extends Node2D

const BG_SKY_ISLANDS: Texture2D = preload("res://assets/backgrounds/sky_islands_bg.png")
const BG_SUNSET_BAY: Texture2D = preload("res://assets/backgrounds/sunset_bay_bg.png")
const CLOUD_TEX: Texture2D = preload("res://assets/ui/cloud_puff.svg")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const GOD_RAYS_SHADER: Shader = preload("res://shaders/god_rays.gdshader")
const SHOCKWAVE_SHADER: Shader = preload("res://shaders/shockwave.gdshader")

var _time: float = 0.0
var _vp: Vector2 = Vector2(1080.0, 1920.0)
var _bg_rect: TextureRect
var _cloud_sprites: Array[Sprite2D] = []
var _cloud_speeds: PackedFloat32Array = PackedFloat32Array()
var _cloud_base_y: PackedFloat32Array = PackedFloat32Array()
var _sparkles: Array[Dictionary] = []
var _combo_fever: float = 0.0
var _fever_smooth: float = 0.0
var _flash_alpha: float = 0.0
var _bbc: BackBufferCopy
var _shock_rect: ColorRect
var _shock_tween: Tween = null
var _god_rays_rect: ColorRect

func _ready() -> void:
	var bid: String = GameManager.current_level_config.biome_id if GameManager.current_level_config != null else "sky_islands"
	_vp = get_viewport_rect().size
	get_viewport().size_changed.connect(_on_viewport_resized)

	# Lớp 1: Bầu trời mây ấm & đảo bay vẽ tay với hiệu ứng thở nhẹ tạo chiều sâu
	_bg_rect = TextureRect.new()
	_bg_rect.texture = BG_SUNSET_BAY if bid == "sunset_bay" else BG_SKY_ISLANDS
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.size = _vp + Vector2(28.0, 28.0)
	_bg_rect.position = Vector2(-14.0, -14.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_rect)

	# Lớp 2: Đám mây parallax trôi mượt theo nhiều tầng độ sâu
	for i: int in range(6):
		var sp := Sprite2D.new()
		sp.texture = CLOUD_TEX
		var depth: float = float(i) / 5.0
		var sc: float = lerpf(0.55, 1.38, depth)
		sp.scale = Vector2(sc, sc * 0.86)
		var tint: Color = Color(1.0, 0.94, 0.86, lerpf(0.18, 0.40, depth)) if bid == "sunset_bay" else Color(1.0, 0.98, 0.94, lerpf(0.18, 0.36, depth))
		sp.modulate = tint
		var base_y: float = lerpf(_vp.y * 0.14, _vp.y * 0.78, depth)
		sp.position = Vector2(randf_range(0.0, _vp.x), base_y)
		add_child(sp)
		_cloud_sprites.append(sp)
		_cloud_speeds.append(lerpf(10.0, 32.0, depth))
		_cloud_base_y.append(base_y)

	# Lớp 3: Tia nắng thể tích (God-rays) xiên ấm từ góc trên phải
	_god_rays_rect = ColorRect.new()
	_god_rays_rect.size = _vp
	_god_rays_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat_rays := ShaderMaterial.new()
	mat_rays.shader = GOD_RAYS_SHADER
	if bid == "sunset_bay":
		mat_rays.set_shader_parameter("ray_color", Color(1.0, 0.82, 0.52, 0.24))
	_god_rays_rect.material = mat_rays
	add_child(_god_rays_rect)

	# Lớp 4: Hạt bụi phép & ngôi sao lấp lánh bay lên (mơ mộng như ảnh mẫu)
	for i: int in range(28):
		_sparkles.append({
			"pos": Vector2(randf_range(36.0, _vp.x - 36.0), randf_range(100.0, _vp.y - 100.0)),
			"vy": randf_range(-28.0, -9.0),
			"vx": randf_range(-6.0, 6.0),
			"size": randf_range(10.0, 26.0),
			"phase": randf_range(0.0, TAU),
			"warm": i % 3 != 0,
			"is_star": i % 2 == 0,
		})

	# Lớp 5: Shockwave BackBufferCopy khi nổ Bom (tắt mặc định để tránh copy framebuffer 60fps trên GPU mobile)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_bbc.visible = false
	add_child(_bbc)
	_shock_rect = ColorRect.new()
	_shock_rect.size = _vp
	_shock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shock_rect.visible = false
	var mat_sw := ShaderMaterial.new()
	mat_sw.shader = SHOCKWAVE_SHADER
	_shock_rect.material = mat_sw
	add_child(_shock_rect)

	EventBus.fx_shockwave.connect(_on_shockwave)
	EventBus.fx_lightning_flash.connect(_on_lightning_flash)
	EventBus.fx_combo_fever.connect(func(active: bool) -> void: _combo_fever = 1.0 if active else 0.0)

func _on_viewport_resized() -> void:
	_vp = get_viewport_rect().size
	if _bg_rect != null:
		_bg_rect.size = _vp + Vector2(28.0, 28.0)
	if _god_rays_rect != null:
		_god_rays_rect.size = _vp
	if _shock_rect != null:
		_shock_rect.size = _vp
	queue_redraw()

func _on_shockwave(screen_uv: Vector2) -> void:
	if _shock_tween != null and _shock_tween.is_valid():
		_shock_tween.kill()
	_bbc.visible = true
	_shock_rect.visible = true
	var mat: ShaderMaterial = _shock_rect.material as ShaderMaterial
	mat.set_shader_parameter("center", screen_uv)
	mat.set_shader_parameter("radius", 0.02)
	_shock_tween = create_tween()
	_shock_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("radius", v), 0.02, 0.58, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_shock_tween.tween_callback(func() -> void:
		_shock_rect.visible = false
		_bbc.visible = false
	)

func _on_lightning_flash() -> void:
	_flash_alpha = 0.62

func _process(delta: float) -> void:
	_time += delta
	_fever_smooth = lerpf(_fever_smooth, _combo_fever, clampf(delta * 4.0, 0.0, 1.0))

	if _bg_rect != null:
		# Trôi nhẹ nhàng tạo cảm giác đảo nổi giữa bầu trời
		_bg_rect.position = Vector2(-14.0 + sin(_time * 0.25) * 6.0, -14.0 + cos(_time * 0.32) * 5.0)

	for i: int in range(_cloud_sprites.size()):
		var sp: Sprite2D = _cloud_sprites[i]
		sp.position.x += _cloud_speeds[i] * delta
		sp.position.y = _cloud_base_y[i] + sin(_time * 0.55 + float(i) * 1.3) * 8.0
		if sp.position.x > _vp.x + 260.0:
			sp.position.x = -260.0

	var speed_mult: float = 1.0 + _fever_smooth * 1.1
	for s: Dictionary in _sparkles:
		var pos: Vector2 = s["pos"]
		pos.y += float(s["vy"]) * speed_mult * delta
		pos.x += (float(s["vx"]) + sin(_time * 1.2 + float(s["phase"])) * 7.0) * delta
		if pos.y < 60.0:
			pos.y = _vp.y - 60.0
			pos.x = randf_range(36.0, _vp.x - 36.0)
		s["pos"] = pos

	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.8)
	queue_redraw()

func _draw() -> void:
	# Bụi sao phép thuật lấp lánh (vàng ấm & xanh ánh trăng)
	for s: Dictionary in _sparkles:
		var twinkle: float = 0.30 + 0.70 * pow(sin(_time * 2.4 + float(s["phase"])) * 0.5 + 0.5, 1.6)
		var sz: float = float(s["size"]) * (0.85 + 0.30 * twinkle)
		var pos: Vector2 = s["pos"]
		var col: Color
		if _fever_smooth > 0.2:
			col = Color(1.0, 0.92, 0.55, twinkle * 0.92)
		elif bool(s["warm"]):
			col = Color(1.0, 0.96, 0.78, twinkle * 0.80)
		else:
			col = Color(0.75, 0.94, 1.0, twinkle * 0.75)

		if bool(s["is_star"]):
			draw_texture_rect(SPARKLE_TEX, Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, col)
		else:
			draw_texture_rect(GLOW_TEX, Rect2(pos - Vector2(sz, sz) * 0.45, Vector2(sz, sz) * 0.9), false, col)

	# Hào quang Combo Fever rực rỡ quanh mép màn hình
	if _fever_smooth > 0.02:
		var pulse: float = 0.22 + 0.14 * sin(_time * 6.5)
		var a: float = _fever_smooth * pulse
		draw_rect(Rect2(8.0, 8.0, _vp.x - 16.0, _vp.y - 16.0), Color(1.0, 0.78, 0.24, a), false, 18.0)
		draw_rect(Rect2(20.0, 20.0, _vp.x - 40.0, _vp.y - 40.0), Color(1.0, 0.95, 0.65, a * 0.55), false, 6.0)

	# Chớp sáng khi tia sét đánh ngang
	if _flash_alpha > 0.01:
		draw_rect(Rect2(0.0, 0.0, _vp.x, _vp.y), Color(0.82, 0.96, 1.0, _flash_alpha))
