extends CanvasLayer

const UPDATE_INTERVAL := 0.25

const COLOR_OK := Color(0.35, 0.96, 0.52, 1.0)
const COLOR_WARN := Color(1.0, 0.85, 0.28, 1.0)
const COLOR_CRIT := Color(1.0, 0.34, 0.34, 1.0)

var _panel: PanelContainer = null
var _label: Label = null
var _accum: float = 0.0


func _ready() -> void:
	layer = 120
	if not OS.is_debug_build():
		set_process(false)
		set_process_unhandled_key_input(false)
		visible = false
		return

	_build_ui()
	_refresh_metrics()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "PerfPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_panel.position = Vector2(12.0, 12.0)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.78)
	sb.border_color = Color(1.0, 1.0, 1.0, 0.18)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	_panel.add_theme_stylebox_override("panel", sb)

	_label = Label.new()
	_label.name = "PerfLabel"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", COLOR_OK)
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	_label.add_theme_constant_override("outline_size", 3)

	_panel.add_child(_label)
	add_child(_panel)
	_apply_safe_position()


func _apply_safe_position() -> void:
	if _panel == null:
		return
	var safe := DisplayServer.get_display_safe_area()
	var win_size := DisplayServer.window_get_size()
	var vp_size := get_viewport().get_visible_rect().size
	var top_inset := 12.0
	var left_inset := 12.0
	if win_size.y > 0 and vp_size.y > 0.0 and safe.size.y > 0:
		var scale_y := vp_size.y / float(win_size.y)
		var scale_x := vp_size.x / float(win_size.x)
		top_inset = maxf(12.0, float(safe.position.y) * scale_y + 8.0)
		left_inset = maxf(12.0, float(safe.position.x) * scale_x + 8.0)
	_panel.position = Vector2(left_inset, top_inset)


func _process(delta: float) -> void:
	if not visible or _label == null:
		return
	_accum += delta
	if _accum >= UPDATE_INTERVAL:
		_accum = 0.0
		_refresh_metrics()


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev := event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	if key_ev.keycode == KEY_F9:
		visible = not visible
		if visible:
			_accum = 0.0
			_refresh_metrics()
		get_viewport().set_input_as_handled()
	elif key_ev.keycode == KEY_F10:
		print("[PerfOverlay] === Orphan Nodes Dump (count=%d) ===" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
		print_orphan_nodes()
		get_viewport().set_input_as_handled()


func _refresh_metrics() -> void:
	var fps: float = Performance.get_monitor(Performance.TIME_FPS)
	var cpu_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var ram_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var color := COLOR_OK
	if fps < 50.0 or draw_calls > 200 or orphans > 0:
		color = COLOR_CRIT
	elif fps < 56.0 or draw_calls > 140 or cpu_ms > 12.0:
		color = COLOR_WARN

	_label.add_theme_color_override("font_color", color)
	_label.text = (
		"FPS: %.0f | CPU: %.2f ms\n" % [fps, cpu_ms]
		+ "Draw: %d | Nodes: %d | Orphan: %d\n" % [draw_calls, nodes, orphans]
		+ "RAM: %.1f MB | VRAM: %.1f MB\n" % [ram_mb, vram_mb]
		+ "[F9] Toggle  [F10] Orphans"
	)
