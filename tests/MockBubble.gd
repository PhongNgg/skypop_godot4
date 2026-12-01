class_name MockBubble
extends RefCounted

var color_id: String = "BLUE"
var obstacle_type: String = ""

func _init(p_color: String, p_obs: String = "") -> void:
	color_id = p_color
	obstacle_type = p_obs
