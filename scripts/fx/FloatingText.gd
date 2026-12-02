class_name FloatingText
extends Node2D

var _label: Label = null

func setup(text: String, col: Color = UiTheme.GAME_TEXT_FILL, font_size: int = 40) -> void:
	_label = Label.new()
	_label.text = text
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(360.0, 72.0)
	_label.position = Vector2(-180.0, -36.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", font_size)
	var is_warm: bool = col.r >= 0.85 and col.g >= 0.70
	var out_col: Color = UiTheme.GAME_TEXT_OUTLINE if is_warm else col.darkened(0.62)
	var ext_col: Color = UiTheme.GAME_TEXT_EXTRUDE if is_warm else col.darkened(0.76)
	UiTheme.style_game_text(_label, col, out_col, 9, ext_col, Vector2i(0, 4))
	add_child(_label)

	scale = Vector2(0.45, 0.45)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector2(1.14, 1.14), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_SINE)
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 96.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "modulate:a", 0.0, 0.45).set_delay(0.32)
	tw.chain().tween_callback(queue_free)
