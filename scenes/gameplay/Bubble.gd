class_name Bubble
extends Node2D

signal finished_lifecycle(bubble: Bubble)

const SHINE_SHADER: Shader = preload("res://shaders/bubble_shine.gdshader")
const GLOW_TEX: Texture2D = preload("res://assets/sprites/glow_soft.png")
const SPARKLE_TEX: Texture2D = preload("res://assets/sprites/sparkle_star.png")

const TEXTURES: Dictionary = {
	"RED": preload("res://assets/sprites/bubble_red.png"),
	"BLUE": preload("res://assets/sprites/bubble_blue.png"),
	"GREEN": preload("res://assets/sprites/bubble_green.png"),
	"YELLOW": preload("res://assets/sprites/bubble_yellow.png"),
	"PURPLE": preload("res://assets/sprites/bubble_purple.png"),
	"PINK": preload("res://assets/sprites/bubble_pink.png"),
	"STONE": preload("res://assets/sprites/bubble_stone.png"),
	"CORE": preload("res://assets/sprites/bubble_core.png"),
	"BOMB": preload("res://assets/sprites/bubble_bomb.png"),
	"RAINBOW": preload("res://assets/sprites/bubble_rainbow.png"),
	"FIRE": preload("res://assets/sprites/bubble_fire.png"),
	"LIGHTNING": preload("res://assets/sprites/bubble_lightning.png"),
}

const COLOR_PALETTE: Dictionary = {
	"RED": Color("#FF3B4E"),
	"BLUE": Color("#22B8FF"),
	"GREEN": Color("#2CE050"),
	"YELLOW": Color("#FFD61A"),
	"PURPLE": Color("#C242FF"),
	"PINK": Color("#FF64B4"),
	"STONE": Color("#64748B"),
	"CORE": Color("#38BDF8"),
	"BOMB": Color("#FF7A1A"),
	"RAINBOW": Color("#FEF08A"),
	"FIRE": Color("#FF6B1A"),
	"LIGHTNING": Color("#FFE047"),
}

const TARGET_VISUAL_DIAMETER: float = 110.0

const COLOR_BATCH_Z: Dictionary = {
	"RED": 1,
	"BLUE": 2,
	"GREEN": 3,
	"YELLOW": 4,
	"PURPLE": 5,
	"PINK": 6,
	"STONE": 7,
	"CORE": 8,
}

var color_id: String = "BLUE"
var obstacle_type: String = ""
var special_type: String = ""
var grid_cell: Vector2i = Vector2i(-1, -1)
var is_dropping: bool = false
var drop_vel: Vector2 = Vector2.ZERO
var _active_tween: Tween = null
var _ripple_tween: Tween = null
static var _shared_normal_mat: ShaderMaterial = null
static var _shared_special_mat: ShaderMaterial = null

var _sprite: Sprite2D = null
var _aura_sprite: Sprite2D = null
var _sparkle_sprite: Sprite2D = null
var _overlay: Node2D = null
var _flash_mat: ShaderMaterial = null
var _anim_time: float = 0.0
var _is_glowing_special: bool = false
var is_boss_core: bool = false
var boss_countdown_ratio: float = 1.0

static func _get_shared_material(is_special: bool) -> ShaderMaterial:
	if is_special:
		if _shared_special_mat == null:
			_shared_special_mat = ShaderMaterial.new()
			_shared_special_mat.shader = SHINE_SHADER
			_shared_special_mat.set_shader_parameter("glow_amount", 0.24)
			_shared_special_mat.set_shader_parameter("pulse_speed", 3.4)
			_shared_special_mat.set_shader_parameter("hit_flash", 0.0)
		return _shared_special_mat
	if _shared_normal_mat == null:
		_shared_normal_mat = ShaderMaterial.new()
		_shared_normal_mat.shader = SHINE_SHADER
		_shared_normal_mat.set_shader_parameter("glow_amount", 0.10)
		_shared_normal_mat.set_shader_parameter("pulse_speed", 1.35)
		_shared_normal_mat.set_shader_parameter("hit_flash", 0.0)
	return _shared_normal_mat

func _ensure_flash_material() -> ShaderMaterial:
	if _flash_mat == null:
		_flash_mat = ShaderMaterial.new()
		_flash_mat.shader = SHINE_SHADER
	_flash_mat.set_shader_parameter("glow_amount", 0.24 if _is_glowing_special else 0.10)
	_flash_mat.set_shader_parameter("pulse_speed", 3.4 if _is_glowing_special else 1.35)
	return _flash_mat

func _ensure_visuals() -> void:
	if _aura_sprite == null:
		_aura_sprite = Sprite2D.new()
		_aura_sprite.texture = GLOW_TEX
		_aura_sprite.visible = false
		_aura_sprite.z_index = -1
		add_child(_aura_sprite)

	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.material = _get_shared_material(false)
		add_child(_sprite)

	if _sparkle_sprite == null:
		_sparkle_sprite = Sprite2D.new()
		_sparkle_sprite.texture = SPARKLE_TEX
		_sparkle_sprite.visible = false
		_sparkle_sprite.z_index = 2
		add_child(_sparkle_sprite)

	if _overlay == null:
		_overlay = Node2D.new()
		_overlay.z_index = 3
		_overlay.visible = false
		_overlay.draw.connect(_draw_obstacle_overlay)
		add_child(_overlay)

func get_fx_color() -> Color:
	var key: String = special_type if not special_type.is_empty() else color_id
	return COLOR_PALETTE.get(key, Color("#38BDF8"))

func setup(p_color: String, p_obstacle: String = "", p_special: String = "") -> void:
	_ensure_visuals()
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if _ripple_tween != null and _ripple_tween.is_valid():
		_ripple_tween.kill()

	color_id = p_color
	obstacle_type = p_obstacle
	special_type = p_special
	is_dropping = false
	drop_vel = Vector2.ZERO
	rotation = 0.0
	scale = Vector2.ONE
	modulate = Color.WHITE
	_sprite.position = Vector2.ZERO
	_sprite.rotation = 0.0
	_anim_time = randf_range(0.0, TAU)

	var tex_key: String
	if not special_type.is_empty():
		tex_key = special_type
	elif is_boss_core and obstacle_type == "CORE":
		# Boss Core uses the vibrant glossy orb matching its active color instead of dark CORE texture
		tex_key = color_id if TEXTURES.has(color_id) else "BLUE"
	elif obstacle_type in ["STONE", "CORE"]:
		tex_key = obstacle_type
	else:
		tex_key = color_id
	var tex: Texture2D = TEXTURES.get(tex_key, TEXTURES["BLUE"]) as Texture2D
	_sprite.texture = tex
	var base_w: float = float(maxi(1, tex.get_width()))
	var s: float = TARGET_VISUAL_DIAMETER / base_w
	if special_type == "BOMB":
		s *= 1.08
	if is_boss_core and obstacle_type == "CORE":
		s *= 1.92
	_sprite.scale = Vector2(s, s)

	_is_glowing_special = (not special_type.is_empty()) or (obstacle_type == "CORE")
	_sprite.material = _get_shared_material(_is_glowing_special)
	if _is_glowing_special:
		z_index = 12
		var fx_c: Color = get_fx_color()
		if is_boss_core:
			_aura_sprite.visible = false
		else:
			_aura_sprite.visible = true
			_aura_sprite.modulate = Color(fx_c.r, fx_c.g, fx_c.b, 0.72)
			_aura_sprite.scale = Vector2(1.15, 1.15)
		_sparkle_sprite.visible = true
		_sparkle_sprite.position = Vector2(46.0, -52.0) if is_boss_core else Vector2(22.0, -24.0)
		_sparkle_sprite.scale = Vector2(0.85, 0.85) if is_boss_core else Vector2(0.55, 0.55)
		set_process(true)
	else:
		z_index = int(COLOR_BATCH_Z.get(tex_key, 1))
		_aura_sprite.visible = false
		_sparkle_sprite.visible = false
		set_process(false)

	var has_overlay: bool = obstacle_type in ["ICE", "LOCKED", "CORE"]
	if _overlay != null:
		_overlay.visible = has_overlay
		if has_overlay:
			_overlay.queue_redraw()

func sync_board_z_index() -> void:
	if _is_glowing_special:
		z_index = 12
	else:
		var key: String = obstacle_type if obstacle_type in ["STONE", "CORE"] else color_id
		z_index = int(COLOR_BATCH_Z.get(key, 1))

func reset_for_pool() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if _ripple_tween != null and _ripple_tween.is_valid():
		_ripple_tween.kill()
	visible = false
	set_process(false)
	z_index = 0
	is_dropping = false
	_is_glowing_special = false
	is_boss_core = false
	boss_countdown_ratio = 1.0
	drop_vel = Vector2.ZERO
	grid_cell = Vector2i(-1, -1)
	rotation = 0.0
	scale = Vector2.ONE
	modulate = Color.WHITE
	if _sprite != null:
		_sprite.position = Vector2.ZERO
		_sprite.rotation = 0.0
		_sprite.material = _get_shared_material(false)
	if _aura_sprite != null:
		_aura_sprite.visible = false
	if _sparkle_sprite != null:
		_sparkle_sprite.visible = false
	if _overlay != null:
		_overlay.visible = false

func _process(delta: float) -> void:
	if is_dropping:
		drop_vel.y += 1850.0 * delta
		position += drop_vel * delta
		rotation += 4.6 * delta
		if position.y > get_viewport_rect().size.y + 180.0:
			is_dropping = false
			set_process(false)
			finished_lifecycle.emit(self)
		return

	if _is_glowing_special:
		_anim_time += delta
		if _aura_sprite.visible:
			var base_aura: float = 1.80 if is_boss_core else 1.05
			var pulse: float = base_aura + 0.22 * sin(_anim_time * 4.2)
			_aura_sprite.scale = Vector2(pulse, pulse)
			var base_a: float = 0.32 if is_boss_core else 0.48
			var amp_a: float = 0.20 if is_boss_core else 0.32
			_aura_sprite.modulate.a = base_a + amp_a * (sin(_anim_time * 4.2) * 0.5 + 0.5)
		var sp_sc: float = (0.55 if is_boss_core else 0.35) + 0.40 * pow(sin(_anim_time * 5.0) * 0.5 + 0.5, 1.8)
		_sparkle_sprite.scale = Vector2(sp_sc, sp_sc)
		_sparkle_sprite.rotation = _anim_time * 1.4
		if special_type == "RAINBOW":
			_sprite.rotation += delta * 1.65
		elif special_type == "FIRE":
			_sprite.rotation = sin(_anim_time * 6.0) * 0.14
		if is_boss_core and _overlay != null:
			_overlay.queue_redraw()

func start_drop() -> void:
	is_dropping = true
	z_index = 34
	set_process(true)
	drop_vel = Vector2(randf_range(-190.0, 190.0), randf_range(-340.0, -140.0))

func play_spawn_pop_in(delay: float, dur: float = 0.24) -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	scale = Vector2(0.01, 0.01)
	_active_tween = create_tween()
	_active_tween.tween_property(self, "scale", Vector2.ONE, dur).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func play_launch_stretch() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	scale = Vector2(0.86, 1.14)
	_active_tween = create_tween()
	_active_tween.tween_property(self, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_SINE)

func play_snap_bounce(base_scale: Vector2 = Vector2.ONE) -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_property(self, "scale", Vector2(base_scale.x * 1.20, base_scale.y * 0.84), 0.055).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "scale", Vector2(base_scale.x * 0.95, base_scale.y * 1.06), 0.06).set_trans(Tween.TRANS_SINE)
	_active_tween.tween_property(self, "scale", base_scale, 0.10).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func play_ripple(push_dir: Vector2, strength: float = 8.0) -> void:
	if _sprite == null:
		return
	if _ripple_tween != null and _ripple_tween.is_valid():
		_ripple_tween.kill()
	var offset: Vector2 = push_dir.normalized() * strength
	_ripple_tween = create_tween()
	_ripple_tween.tween_property(_sprite, "position", offset, 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ripple_tween.tween_property(_sprite, "position", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func play_boss_hit_flash() -> void:
	if _sprite != null:
		var fmat: ShaderMaterial = _ensure_flash_material()
		fmat.set_shader_parameter("hit_flash", 0.95)
		_sprite.material = fmat
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_property(self, "scale", Vector2(1.16, 0.86), 0.055)
	_active_tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if _sprite != null and _flash_mat != null:
		_active_tween.parallel().tween_method(func(v: float) -> void: _flash_mat.set_shader_parameter("hit_flash", v), 0.95, 0.0, 0.22)
		_active_tween.chain().tween_callback(func() -> void:
			if _sprite != null:
				_sprite.material = _get_shared_material(_is_glowing_special)
		)

func play_pop_and_recycle() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if _sprite != null:
		var fmat: ShaderMaterial = _ensure_flash_material()
		fmat.set_shader_parameter("hit_flash", 0.85)
		_sprite.material = fmat
	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(self, "scale", Vector2(1.42, 1.42), 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(self, "modulate:a", 0.0, 0.13)
	_active_tween.chain().tween_callback(func() -> void: finished_lifecycle.emit(self))

func _draw_obstacle_overlay() -> void:
	if _overlay == null:
		return
	if obstacle_type == "ICE":
		# Crisp frosted hexagon ice casing drawn ABOVE the bubble sprite
		var hex_pts := PackedVector2Array()
		for i: int in range(6):
			var a: float = float(i) * (TAU / 6.0) - PI * 0.5
			hex_pts.append(Vector2(cos(a), sin(a)) * 52.0)
		_overlay.draw_colored_polygon(hex_pts, Color(0.76, 0.95, 1.0, 0.42))
		# Glossy upper frost facet
		var facet := PackedVector2Array([
			hex_pts[5], hex_pts[0], hex_pts[1], Vector2(18.0, -4.0), Vector2(-24.0, 6.0)
		])
		_overlay.draw_colored_polygon(facet, Color(1.0, 1.0, 1.0, 0.28))
		# Diagonal frost sheen & crack lines so ICE stands out on every bubble color
		_overlay.draw_line(Vector2(-26.0, -14.0), Vector2(10.0, -34.0), Color(1.0, 1.0, 1.0, 0.78), 4.5, true)
		_overlay.draw_line(Vector2(-16.0, 24.0), Vector2(26.0, -6.0), Color(0.88, 0.98, 1.0, 0.65), 3.2, true)
		_overlay.draw_line(Vector2(4.0, 10.0), Vector2(24.0, 22.0), Color(0.88, 0.98, 1.0, 0.58), 2.6, true)
		# Dark ice-blue contrast rim + bright frost edge
		hex_pts.append(hex_pts[0])
		_overlay.draw_polyline(hex_pts, Color(0.03, 0.45, 0.72, 0.85), 9.0, true)
		_overlay.draw_polyline(hex_pts, Color(0.92, 0.99, 1.0, 0.98), 4.6, true)
	elif obstacle_type == "LOCKED":
		# High-contrast steel chains + central padlock drawn ABOVE the bubble sprite
		_overlay.draw_arc(Vector2.ZERO, 45.0, 0.0, TAU, 28, Color("#0F172A"), 10.0, true)
		_overlay.draw_arc(Vector2.ZERO, 45.0, 0.0, TAU, 28, Color("#CBD5E1"), 5.2, true)
		# Diagonal chains with dark outline
		_overlay.draw_line(Vector2(-30.0, -30.0), Vector2(30.0, 30.0), Color("#0F172A"), 11.0, true)
		_overlay.draw_line(Vector2(30.0, -30.0), Vector2(-30.0, 30.0), Color("#0F172A"), 11.0, true)
		_overlay.draw_line(Vector2(-30.0, -30.0), Vector2(30.0, 30.0), Color("#E2E8F0"), 5.5, true)
		_overlay.draw_line(Vector2(30.0, -30.0), Vector2(-30.0, 30.0), Color("#E2E8F0"), 5.5, true)
		# Center padlock shackle + body + keyhole
		_overlay.draw_arc(Vector2(0.0, -10.0), 10.0, PI, TAU, 16, Color("#0F172A"), 7.5, true)
		_overlay.draw_arc(Vector2(0.0, -10.0), 10.0, PI, TAU, 16, Color("#F8FAFC"), 3.8, true)
		var lock_body := Rect2(Vector2(-15.0, -8.0), Vector2(30.0, 24.0))
		_overlay.draw_rect(lock_body.grow(2.5), Color("#0F172A"), true)
		_overlay.draw_rect(lock_body, Color("#F59E0B"), true)
		_overlay.draw_rect(Rect2(Vector2(-12.0, -5.0), Vector2(24.0, 6.0)), Color("#FEF08A"), true)
		_overlay.draw_circle(Vector2(0.0, 3.0), 4.0, Color("#1E293B"))
		_overlay.draw_line(Vector2(0.0, 4.0), Vector2(0.0, 11.0), Color("#1E293B"), 3.2, true)
	elif obstacle_type == "CORE":
		if is_boss_core:
			# Giant Boss Core: luminous inner emblem + matching halo + red countdown ring ABOVE sprite
			var cc: Color = COLOR_PALETTE.get(color_id, Color("#38BDF8"))
			_overlay.draw_arc(Vector2.ZERO, 48.0, 0.0, TAU, 36, Color(1.0, 0.99, 0.92, 0.72), 5.5, true)
			_overlay.draw_circle(Vector2.ZERO, 20.0, Color(1.0, 0.99, 0.92, 0.85))
			_overlay.draw_circle(Vector2.ZERO, 11.0, cc.lightened(0.45))
			_overlay.draw_arc(Vector2.ZERO, 96.0, 0.0, TAU, 48, Color(cc.r, cc.g, cc.b, 0.45), 14.0, true)
			_overlay.draw_arc(Vector2.ZERO, 92.0, 0.0, TAU, 48, cc.lightened(0.28), 6.0, true)
			_overlay.draw_arc(Vector2.ZERO, 112.0, 0.0, TAU, 48, Color(0.18, 0.04, 0.08, 0.70), 12.0, true)
			var ratio: float = clampf(boss_countdown_ratio, 0.0, 1.0)
			if ratio > 0.01:
				var warn_pulse: float = (0.65 + 0.35 * sin(_anim_time * 16.0)) if ratio < 0.28 else 1.0
				var red_glow := Color(1.0, 0.18, 0.24, 0.45 * warn_pulse)
				var red_core := Color(1.0, 0.32, 0.28, 0.98 * warn_pulse)
				_overlay.draw_arc(Vector2.ZERO, 112.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 48, red_glow, 18.0, true)
				_overlay.draw_arc(Vector2.ZERO, 112.0, -PI * 0.5, -PI * 0.5 + TAU * ratio, 48, red_core, 9.0, true)
		elif COLOR_PALETTE.has(color_id):
			var cc: Color = COLOR_PALETTE[color_id]
			_overlay.draw_arc(Vector2.ZERO, 51.0, 0.0, TAU, 32, Color(cc.r, cc.g, cc.b, 0.45), 9.0)
			_overlay.draw_arc(Vector2.ZERO, 48.0, 0.0, TAU, 32, cc.lightened(0.25), 4.5)
