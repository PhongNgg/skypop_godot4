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
var _mode: String = "CLASSIC"
var _biome_id: String = "sky_islands"
var _bg_rect: TextureRect
var _atmosphere_overlay: ColorRect
var _cloud_sprites: Array[Sprite2D] = []
var _cloud_speeds: PackedFloat32Array = PackedFloat32Array()
var _cloud_base_y: PackedFloat32Array = PackedFloat32Array()
var _sparkles: Array[Dictionary] = []
var _combo_fever: float = 0.0
var _fever_smooth: float = 0.0
var _flash_alpha: float = 0.0
var _storm_timer: float = 4.8
var _storm_flash_alpha: float = 0.0
var _storm_bolt_pts: PackedVector2Array = PackedVector2Array()
var _bbc: BackBufferCopy
var _shock_rect: ColorRect
var _shock_tween: Tween = null
var _god_rays_rect: ColorRect
var _ambient_fx_layer: Node2D
var _screen_fx_layer: Node2D
var _screen_fx_was_active: bool = false

func _ready() -> void:
	if GameManager.current_level_config != null:
		_biome_id = GameManager.current_level_config.biome_id
		_mode = GameManager.current_level_config.mode
	else:
		_biome_id = "sky_islands"
		_mode = GameManager.play_mode
	var vp: Viewport = get_viewport()
	if vp != null:
		_vp = get_viewport_rect().size
		vp.size_changed.connect(_on_viewport_resized)

	# Layer 1: Mode-differentiated sky backdrop
	_bg_rect = TextureRect.new()
	_bg_rect.texture = BG_SUNSET_BAY if (_biome_id == "sunset_bay" or _mode == "TIMED") else BG_SKY_ISLANDS
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_rect.size = _vp + Vector2(28.0, 28.0)
	_bg_rect.position = Vector2(-14.0, -14.0)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _mode == "SKY_FALL" or _biome_id == "sky_fall":
		_bg_rect.modulate = Color(0.76, 0.94, 1.0, 1.0)
	else:
		_bg_rect.modulate = Color.WHITE
	add_child(_bg_rect)

	# Atmospheric tint veil for Arctic Sky Fall (kept completely clear for Classic/Timed/Boss)
	_atmosphere_overlay = ColorRect.new()
	_atmosphere_overlay.size = _vp
	_atmosphere_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _mode == "SKY_FALL" or _biome_id == "sky_fall":
		_atmosphere_overlay.color = Color(0.62, 0.90, 1.0, 0.16)
		_atmosphere_overlay.visible = true
	else:
		_atmosphere_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
		_atmosphere_overlay.visible = false
	add_child(_atmosphere_overlay)

	# Layer 2: Multi-depth parallax clouds (faster drift in SKY_FALL)
	var cloud_speed_mult: float = 2.35 if _mode == "SKY_FALL" else (1.35 if _mode == "BOSS" else 1.0)
	for i: int in range(6):
		var sp := Sprite2D.new()
		sp.texture = CLOUD_TEX
		var depth: float = float(i) / 5.0
		var sc: float = lerpf(0.55, 1.38, depth)
		sp.scale = Vector2(sc, sc * 0.86)
		var tint: Color
		if _mode == "SKY_FALL" or _biome_id == "sky_fall":
			tint = Color(0.84, 0.97, 1.0, lerpf(0.24, 0.48, depth))
		elif _mode == "TIMED" or _biome_id == "sunset_bay":
			tint = Color(1.0, 0.92, 0.80, lerpf(0.20, 0.42, depth))
		else:
			tint = Color(1.0, 0.98, 0.94, lerpf(0.18, 0.36, depth))
		sp.modulate = tint
		var base_y: float = lerpf(_vp.y * 0.14, _vp.y * 0.78, depth)
		sp.position = Vector2(randf_range(0.0, _vp.x), base_y)
		add_child(sp)
		_cloud_sprites.append(sp)
		_cloud_speeds.append(lerpf(10.0, 32.0, depth) * cloud_speed_mult)
		_cloud_base_y.append(base_y)

	# Layer 3: Volumetric God-rays tinted per mode
	_god_rays_rect = ColorRect.new()
	_god_rays_rect.size = _vp
	_god_rays_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat_rays := ShaderMaterial.new()
	mat_rays.shader = GOD_RAYS_SHADER
	if _mode == "SKY_FALL" or _biome_id == "sky_fall":
		mat_rays.set_shader_parameter("ray_color", Color(0.72, 0.95, 1.0, 0.25))
	elif _mode == "TIMED" or _biome_id == "sunset_bay":
		mat_rays.set_shader_parameter("ray_color", Color(1.0, 0.80, 0.48, 0.26))
	_god_rays_rect.material = mat_rays
	add_child(_god_rays_rect)

	# Layer 4: Ambient particles & distant storm lightning above backdrop/god-rays
	_ambient_fx_layer = Node2D.new()
	_ambient_fx_layer.draw.connect(_draw_ambient_fx)
	add_child(_ambient_fx_layer)

	var is_skyfall: bool = (_mode == "SKY_FALL" or _biome_id == "sky_fall")
	for i: int in range(28):
		_sparkles.append({
			"pos": Vector2(randf_range(36.0, _vp.x - 36.0), randf_range(100.0, _vp.y - 100.0)),
			"vy": randf_range(26.0, 62.0) if is_skyfall else randf_range(-28.0, -9.0),
			"vx": randf_range(-14.0, 14.0) if is_skyfall else randf_range(-6.0, 6.0),
			"size": randf_range(10.0, 26.0),
			"phase": randf_range(0.0, TAU),
			"warm": (not is_skyfall) and (i % 3 != 0),
			"is_star": i % 2 == 0,
		})

	# Layer 5: Shockwave BackBufferCopy (enabled only during active shockwaves)
	_bbc = BackBufferCopy.new()
	_bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_bbc.z_index = 50
	_bbc.visible = false
	add_child(_bbc)
	_shock_rect = ColorRect.new()
	_shock_rect.size = _vp
	_shock_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shock_rect.z_index = 50
	_shock_rect.visible = false
	var mat_sw := ShaderMaterial.new()
	mat_sw.shader = SHOCKWAVE_SHADER
	_shock_rect.material = mat_sw
	add_child(_shock_rect)

	# Layer 6: Combo Fever screen border & Lightning flash above gameplay board
	_screen_fx_layer = Node2D.new()
	_screen_fx_layer.z_index = 50
	_screen_fx_layer.draw.connect(_draw_screen_fx)
	add_child(_screen_fx_layer)

	EventBus.fx_shockwave.connect(_on_shockwave)
	EventBus.fx_lightning_flash.connect(_on_lightning_flash)
	EventBus.fx_combo_fever.connect(_on_combo_fever)

func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.disconnect(_on_viewport_resized)
	if _shock_tween != null and _shock_tween.is_valid():
		_shock_tween.kill()
	if EventBus.fx_shockwave.is_connected(_on_shockwave):
		EventBus.fx_shockwave.disconnect(_on_shockwave)
	if EventBus.fx_lightning_flash.is_connected(_on_lightning_flash):
		EventBus.fx_lightning_flash.disconnect(_on_lightning_flash)
	if EventBus.fx_combo_fever.is_connected(_on_combo_fever):
		EventBus.fx_combo_fever.disconnect(_on_combo_fever)

func _on_combo_fever(active: bool) -> void:
	_combo_fever = 1.0 if active else 0.0

func _on_viewport_resized() -> void:
	_vp = get_viewport_rect().size
	if _bg_rect != null:
		_bg_rect.size = _vp + Vector2(28.0, 28.0)
	if _atmosphere_overlay != null:
		_atmosphere_overlay.size = _vp
	if _god_rays_rect != null:
		_god_rays_rect.size = _vp
	if _shock_rect != null:
		_shock_rect.size = _vp
	if _ambient_fx_layer != null:
		_ambient_fx_layer.queue_redraw()
	if _screen_fx_layer != null:
		_screen_fx_layer.queue_redraw()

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

func _spawn_distant_storm_flash() -> void:
	_storm_flash_alpha = 0.28
	_storm_bolt_pts.clear()
	var bx: float = randf_range(_vp.x * 0.16, _vp.x * 0.84)
	var by: float = 80.0
	_storm_bolt_pts.append(Vector2(bx, by))
	for _seg: int in range(6):
		bx += randf_range(-46.0, 46.0)
		by += randf_range(65.0, 115.0)
		_storm_bolt_pts.append(Vector2(bx, by))

func _process(delta: float) -> void:
	_time += delta
	_fever_smooth = lerpf(_fever_smooth, _combo_fever, clampf(delta * 4.0, 0.0, 1.0))

	if _bg_rect != null:
		_bg_rect.position = Vector2(-14.0 + sin(_time * 0.25) * 6.0, -14.0 + cos(_time * 0.32) * 5.0)

	for i: int in range(_cloud_sprites.size()):
		var sp: Sprite2D = _cloud_sprites[i]
		sp.position.x += _cloud_speeds[i] * delta
		sp.position.y = _cloud_base_y[i] + sin(_time * 0.55 + float(i) * 1.3) * 8.0
		if sp.position.x > _vp.x + 260.0:
			sp.position.x = -260.0

	var is_skyfall: bool = (_mode == "SKY_FALL" or _biome_id == "sky_fall")
	var speed_mult: float = 1.0 + _fever_smooth * 1.1
	for s: Dictionary in _sparkles:
		var pos: Vector2 = s["pos"]
		pos.y += float(s["vy"]) * speed_mult * delta
		pos.x += (float(s["vx"]) + sin(_time * 1.2 + float(s["phase"])) * 7.0) * delta
		if is_skyfall:
			if pos.y > _vp.y - 60.0:
				pos.y = 60.0
				pos.x = randf_range(36.0, _vp.x - 36.0)
		else:
			if pos.y < 60.0:
				pos.y = _vp.y - 60.0
				pos.x = randf_range(36.0, _vp.x - 36.0)
		s["pos"] = pos

	# Periodic subtle storm lightning in BOSS mode
	if _mode == "BOSS" or _biome_id == "boss_storm":
		_storm_timer -= delta
		if _storm_timer <= 0.0:
			_storm_timer = randf_range(5.2, 8.8)
			_spawn_distant_storm_flash()
	if _storm_flash_alpha > 0.0:
		_storm_flash_alpha = maxf(0.0, _storm_flash_alpha - delta * 1.65)

	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.8)
	if _ambient_fx_layer != null:
		_ambient_fx_layer.queue_redraw()
	var screen_fx_active: bool = (_fever_smooth > 0.02) or (_flash_alpha > 0.01)
	if screen_fx_active or _screen_fx_was_active:
		if _screen_fx_layer != null:
			_screen_fx_layer.queue_redraw()
		_screen_fx_was_active = screen_fx_active

func _draw_ambient_fx() -> void:
	var is_boss: bool = (_mode == "BOSS" or _biome_id == "boss_storm")
	# Two texture-batched passes (all SPARKLE_TEX then all GLOW_TEX) -> 2 draw calls instead of 28
	for pass_star: bool in [true, false]:
		var tex: Texture2D = SPARKLE_TEX if pass_star else GLOW_TEX
		var sz_mul: float = 1.0 if pass_star else 0.9
		for s: Dictionary in _sparkles:
			if bool(s["is_star"]) != pass_star:
				continue
			var twinkle: float = 0.30 + 0.70 * pow(sin(_time * 2.4 + float(s["phase"])) * 0.5 + 0.5, 1.6)
			var sz: float = float(s["size"]) * (0.85 + 0.30 * twinkle) * sz_mul
			var pos: Vector2 = s["pos"]
			var col: Color
			if _fever_smooth > 0.2:
				col = Color(1.0, 0.92, 0.55, twinkle * 0.92)
			elif is_boss:
				col = Color(0.88, 0.68, 1.0, twinkle * 0.78)
			elif bool(s["warm"]):
				col = Color(1.0, 0.96, 0.78, twinkle * 0.80)
			else:
				col = Color(0.76, 0.96, 1.0, twinkle * 0.82)
			_ambient_fx_layer.draw_texture_rect(tex, Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), false, col)

	# Distant procedural storm lightning bolt in BOSS mode (crisp bolt without full-screen purple veil)
	if _storm_flash_alpha > 0.01 and _storm_bolt_pts.size() >= 2:
		_ambient_fx_layer.draw_polyline(_storm_bolt_pts, Color(0.76, 0.58, 1.0, _storm_flash_alpha * 0.85), 8.0, true)
		_ambient_fx_layer.draw_polyline(_storm_bolt_pts, Color(0.98, 0.95, 1.0, minf(1.0, _storm_flash_alpha * 2.2)), 2.5, true)

func _draw_screen_fx() -> void:
	# Combo Fever screen border glow
	if _fever_smooth > 0.02:
		var pulse: float = 0.22 + 0.14 * sin(_time * 6.5)
		var a: float = _fever_smooth * pulse
		_screen_fx_layer.draw_rect(Rect2(8.0, 8.0, _vp.x - 16.0, _vp.y - 16.0), Color(1.0, 0.78, 0.24, a), false, 18.0)
		_screen_fx_layer.draw_rect(Rect2(20.0, 20.0, _vp.x - 40.0, _vp.y - 40.0), Color(1.0, 0.95, 0.65, a * 0.55), false, 6.0)

	# Lightning power-up flash
	if _flash_alpha > 0.01:
		_screen_fx_layer.draw_rect(Rect2(0.0, 0.0, _vp.x, _vp.y), Color(0.82, 0.96, 1.0, _flash_alpha))
