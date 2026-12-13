extends Control

const TARGET_SCENE: String = "res://scenes/main_menu/ModeHub.tscn"
const MIN_SPLASH_DURATION: float = 0.75

@onready var sky_backdrop: TextureRect = $SkyBackdrop
@onready var progress_container: VBoxContainer = $ProgressContainer
@onready var loading_label: Label = $ProgressContainer/LoadingHeader/LoadingLabel
@onready var percent_label: Label = $ProgressContainer/LoadingHeader/PercentLabel
@onready var bar_panel: PanelContainer = $ProgressContainer/BarPanel
@onready var progress_bar: ProgressBar = $ProgressContainer/BarPanel/ProgressBar

var _elapsed: float = 0.0
var _display_progress: float = 0.0
var _stage: int = 0
var _stage_progress: float = 0.0
var _loaded_scene: PackedScene = null
var _transitioning: bool = false


func _ready() -> void:
	AdManager.hide_banner()
	get_viewport().size_changed.connect(_apply_adaptive_layout)

	_apply_theme()
	_apply_adaptive_layout()

	# Fade in sky backdrop gently over matching solid sky color for a seamless boot transition
	sky_backdrop.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(sky_backdrop, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE)

	_update_progress_ui(0.0)


func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_adaptive_layout):
		vp.size_changed.disconnect(_apply_adaptive_layout)


func _apply_theme() -> void:
	loading_label.text = tr("SPLASH_LOADING")
	UiTheme.style_game_text(loading_label, UiTheme.GAME_TEXT_FILL, UiTheme.GAME_TEXT_OUTLINE, 6, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))
	UiTheme.style_game_text(percent_label, Color("#FEF08A"), UiTheme.GAME_TEXT_OUTLINE, 6, UiTheme.GAME_TEXT_EXTRUDE, Vector2i(0, 3))
	UiTheme.style_hud_bar_panel(bar_panel)
	progress_bar.min_value = 0.0
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0
	UiTheme.style_progress_bar(progress_bar, Color("#22C55E"), Color("#082F49"), 18)


func _apply_adaptive_layout() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var layout: ViewportAdapter = ViewportAdapter.compute(vp, DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), 0)
	var usable_h: float = maxf(640.0, vp.y - layout.safe_top - layout.safe_bottom)

	# Center loading ProgressBar cleanly on screen (no icons)
	var bar_w: float = clampf(vp.x * 0.74, 300.0, 740.0)
	var bar_h: float = clampf(vp.y * 0.032, 34.0, 56.0)
	var font_sz: int = clampi(int(roundf(bar_w * 0.052)), 22, 36)
	loading_label.add_theme_font_size_override("font_size", font_sz)
	percent_label.add_theme_font_size_override("font_size", font_sz)
	progress_bar.custom_minimum_size = Vector2(0.0, bar_h)

	var bar_y: float = layout.safe_top + usable_h * 0.50
	progress_container.offset_left = -bar_w * 0.5
	progress_container.offset_right = bar_w * 0.5
	progress_container.offset_top = bar_y - 54.0
	progress_container.offset_bottom = bar_y + bar_h + 64.0


func _process(delta: float) -> void:
	if _transitioning:
		return

	_elapsed += delta

	# Staged main-thread prewarm & scene load (100% GLES/Android-safe, avoids threaded GL texture races)
	if _stage == 0 and _elapsed >= 0.08:
		UiTheme._get_play_orb_texture(false)
		UiTheme._get_play_orb_texture(true)
		_stage = 1
		_stage_progress = 0.25
	elif _stage == 1 and _elapsed >= 0.18:
		UiTheme._get_glossy_pill_texture(Color("#10B981"))
		UiTheme._get_glossy_pill_texture(Color("#F59E0B"))
		_stage = 2
		_stage_progress = 0.45
	elif _stage == 2 and _elapsed >= 0.28:
		AudioManager.ensure_bgm_ready()
		_stage = 3
		_stage_progress = 0.70
	elif _stage == 3 and _elapsed >= 0.42:
		_loaded_scene = ResourceLoader.load(TARGET_SCENE) as PackedScene
		_stage = 4
		_stage_progress = 1.0

	var time_ratio: float = clampf(_elapsed / MIN_SPLASH_DURATION, 0.0, 1.0)
	var target_ratio: float = minf(maxf(_stage_progress, time_ratio * 0.28), time_ratio if _stage < 4 else 1.0)
	_display_progress = move_toward(_display_progress, target_ratio, delta * 2.0)
	_update_progress_ui(_display_progress)

	if _stage >= 4 and _display_progress >= 0.995 and _elapsed >= MIN_SPLASH_DURATION:
		_transition_to_main()


func _update_progress_ui(ratio: float) -> void:
	var pct: float = clampf(ratio * 100.0, 0.0, 100.0)
	progress_bar.value = pct
	percent_label.text = "%d%%" % int(roundf(pct))


func _transition_to_main() -> void:
	if _transitioning:
		return
	_transitioning = true
	_update_progress_ui(1.0)
	var packed: PackedScene = _loaded_scene
	var tw: Tween = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if packed != null:
			get_tree().change_scene_to_packed(packed)
		else:
			get_tree().change_scene_to_file(TARGET_SCENE)
	)
