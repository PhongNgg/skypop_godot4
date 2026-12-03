class_name ViewportAdapter
extends RefCounted

## Computes adaptive layout metrics for any Android aspect ratio (16:9, 20:9, 21:9, Foldables, Tablets),
## respecting top notch/punch-hole, bottom gesture navigation bar, and AdMob Banner safe padding.

const PLAYFIELD_WIDTH: float = 1078.0 # 11 columns * 98px (HexGrid.EVEN_COLS * HexGrid.BUBBLE_DIAMETER)
const WALL_MARGIN: float = 49.0 # HexGrid.BUBBLE_DIAMETER * 0.5

var viewport_size: Vector2 = Vector2(1080.0, 1920.0)
var safe_top: float = 48.0
var safe_bottom: float = 24.0
var safe_left: float = 0.0
var safe_right: float = 0.0
var center_x: float = 540.0
var grid_origin_x: float = 1.0
var left_wall: float = 50.0
var right_wall: float = 1030.0
var top_wall: float = 336.0
var shooter_pos: Vector2 = Vector2(540.0, 1520.0)
var next_pos: Vector2 = Vector2(695.0, 1545.0)
var shape_center: Vector2 = Vector2(540.0, 660.0)
var launch_speed: float = 2200.0
var content_margin_x: float = 48.0
var ui_scale: float = 1.0
var popup_width: float = 994.0
var popup_max_height: float = 1400.0

static func compute(vp_size: Vector2, safe_area: Rect2i, win_size: Vector2i, banner_h: int) -> ViewportAdapter:
	var a := ViewportAdapter.new()
	a.viewport_size = Vector2(maxf(640.0, vp_size.x), maxf(960.0, vp_size.y))
	a.center_x = a.viewport_size.x * 0.5

	# Map OS DisplayServer safe area pixels into logical canvas coordinates
	var scale_x: float = a.viewport_size.x / float(maxi(1, win_size.x))
	var scale_y: float = a.viewport_size.y / float(maxi(1, win_size.y))
	a.safe_top = maxf(44.0, float(safe_area.position.y) * scale_y)
	var raw_bottom: int = maxi(0, win_size.y - (safe_area.position.y + safe_area.size.y))
	a.safe_bottom = maxf(20.0, float(raw_bottom) * scale_y)
	a.safe_left = maxf(0.0, float(safe_area.position.x) * scale_x)
	var raw_right: int = maxi(0, win_size.x - (safe_area.position.x + safe_area.size.x))
	a.safe_right = maxf(0.0, float(raw_right) * scale_x)

	# Center playable hex arena horizontally on wide/tablet/foldable screens
	a.grid_origin_x = a.center_x - (PLAYFIELD_WIDTH * 0.5)
	a.left_wall = a.grid_origin_x + WALL_MARGIN
	a.right_wall = a.grid_origin_x + PLAYFIELD_WIDTH - WALL_MARGIN
	# Reserve full space for TopBar + CloudBankHeader + mode sub-HUD bar so bubbles never go under HUD
	a.top_wall = a.safe_top + 292.0

	# Keep shooter comfortably above bottom power-up bar + AdMob Banner + gesture bar
	var bottom_reserved: float = a.safe_bottom + float(banner_h) + 186.0
	var shooter_y: float = clampf(a.viewport_size.y - bottom_reserved - 96.0, a.top_wall + 780.0, a.viewport_size.y - 240.0)
	a.shooter_pos = Vector2(a.center_x, shooter_y)
	a.next_pos = Vector2(a.center_x + 155.0, shooter_y + 24.0)
	a.shape_center = Vector2(a.center_x, lerpf(a.top_wall + 280.0, shooter_y - 280.0, 0.46))
	var flight_span: float = maxf(600.0, shooter_y - a.top_wall)
	a.launch_speed = clampf(flight_span / 0.52, 1950.0, 2900.0)

	# Adaptive UI scale and responsive popup metrics across phones, foldables, and tablets
	a.ui_scale = clampf(minf(a.viewport_size.x / 1080.0, a.viewport_size.y / 1920.0), 0.85, 1.30)
	var max_card_w: float = minf(1020.0, a.viewport_size.x - 56.0)
	a.content_margin_x = maxf(28.0, (a.viewport_size.x - max_card_w) * 0.5)
	if a.viewport_size.x <= 1200.0:
		a.popup_width = minf(a.viewport_size.x - 56.0, 1000.0)
	else:
		a.popup_width = minf(a.viewport_size.x * 0.78, 1080.0)
	a.popup_max_height = clampf((a.viewport_size.y - a.safe_top - a.safe_bottom) * 0.80, 680.0, 1680.0)
	return a
