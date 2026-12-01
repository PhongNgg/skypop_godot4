class_name ComboSystem
extends RefCounted

## Đếm chuỗi combo liên tiếp: đạt 5 combo tặng 1 Bom, đạt 7 combo tặng 1 Bóng Lửa.

var streak: int = 0

func register_pop() -> String:
	streak += 1
	EventBus.combo_updated.emit(streak)
	EventBus.fx_combo_fever.emit(streak >= 5)
	if streak == 5:
		SaveManager.add_quest_progress("combo_5", 1)
		SaveManager.add_item("bomb", 1)
		EventBus.powerup_earned.emit("bomb", 1)
		return "bomb"
	elif streak == 7:
		SaveManager.add_item("fire", 1)
		EventBus.powerup_earned.emit("fire", 1)
		streak = 0
		EventBus.fx_combo_fever.emit(false)
		return "fire"
	return ""

func register_miss() -> void:
	streak = 0
	EventBus.combo_updated.emit(0)
	EventBus.fx_combo_fever.emit(false)
