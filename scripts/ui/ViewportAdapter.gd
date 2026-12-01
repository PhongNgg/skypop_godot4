class_name ViewportAdapter
extends RefCounted

## Computes adaptive layout metrics for any Android aspect ratio (16:9, 20:9, 21:9, Foldables, Tablets),
## respecting top notch/punch-hole, bottom gesture navigation bar, and AdMob Banner safe padding.

const PLAYFIELD_WIDTH: float = 968.0 # 11 columns * 88px
const WALL_MARGIN: float = 44.0

var viewport_size: Vector2 = Vector2(1080.0, 1920.0)
var safe_top: float = 48.0
var safe_bottom: float = 24.0
var center_x: float = 540.0
var grid_origin_x: float = 56.0
var left_wall: float = 100.0
var right_wall: float = 980.0
var top_wall: float = 210.0
var shooter_pos: Vector2 = Vector2(540.0, 1520.0)
var next_pos: Vector2 = Vector2(695.0, 1545.0)
var shape_center: Vector2 = Vector2(540.0, 660.0)
var content_margin_x: float = 48.0
var popup_width: float = 780.0

static func compute(vp_size: Vector2, safe_area: Rect2i, win_size: Vector2i, banner_h: int) -> ViewportAdapter:
	var a := ViewportAdapter.new()
	a.viewport_size = Vector2(maxf(640.0, vp_size.x), maxf(960.0, vp_size.y))
	a.center_x = a.viewport_size.x * 0.5

	# Map OS DisplayServer safe area pixels into logical canvas coordinates
	var scale_y: float = a.viewport_size.y / float(maxi(1, win_size.y))
	a.safe_top = maxf(44.0, float(safe_area.position.y) * scale_y)
	var raw_bottom: int = maxi(0, win_size.y - (safe_area.position.y + safe_area.size.y))
	a.safe_bottom = maxf(20.0, float(raw_bottom) * scale_y)

	# Center playable hex arena horizontally on wide/tablet/foldable screens
	a.grid_origin_x = a.center_x - (PLAYFIELD_WIDTH * 0.5)
	a.left_wall = a.grid_origin_x + WALL_MARGIN
	a.right_wall = a.grid_origin_x + PLAYFIELD_WIDTH - WALL_MARGIN
	a.top_wall = a.safe_top + 156.0

	# Keep shooter comfortably above bottom power-up bar + AdMob Banner + gesture bar
	var bottom_reserved: float = a.safe_bottom + float(banner_h) + 186.0
	var shooter_y: float = clampf(a.viewport_size.y - bottom_reserved - 96.0, a.top_wall + 780.0, a.viewport_size.y - 240.0)
	a.shooter_pos = Vector2(a.center_x, shooter_y)
	a.next_pos = Vector2(a.center_x + 155.0, shooter_y + 24.0)
	a.shape_center = Vector2(a.center_x, lerpf(a.top_wall + 240.0, shooter_y - 280.0, 0.42))

	# Clamp card/popup width cleanly on tablets & foldables
	var max_card_w: float = minf(920.0, a.viewport_size.x - 72.0)
	a.content_margin_x = maxf(36.0, (a.viewport_size.x - max_card_w) * 0.5)
	a.popup_width = minf(840.0, a.viewport_size.x - 64.0)
	return a
