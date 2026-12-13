class_name ComboSystem
extends RefCounted

## Đếm chuỗi combo liên tiếp: ở Classic & Sky Fall, đạt 5 combo tặng ngẫu nhiên 1 vật phẩm (tối đa 1 lần/màn).

const COMBO_LOOT_WEIGHTS: Array = [
	["aim_line", 25],
	["bomb", 25],
	["fire", 20],
	["rainbow", 15],
	["lightning", 15],
]

var streak: int = 0
var reward_granted_this_level: bool = false

func reset() -> void:
	streak = 0
	reward_granted_this_level = false
	EventBus.combo_updated.emit(0)
	EventBus.fx_combo_fever.emit(false)

func _roll_random_booster() -> String:
	var roll: int = randi() % 100
	var accum: int = 0
	for entry: Array in COMBO_LOOT_WEIGHTS:
		accum += int(entry[1])
		if roll < accum:
			return str(entry[0])
	return "bomb"

func register_pop(allow_booster_reward: bool = true) -> String:
	streak += 1
	EventBus.combo_updated.emit(streak)
	EventBus.fx_combo_fever.emit(streak >= 5)
	if allow_booster_reward and not reward_granted_this_level and streak >= 5:
		reward_granted_this_level = true
		var picked: String = _roll_random_booster()
		SaveManager.add_item(picked, 1)
		EventBus.powerup_earned.emit(picked, 1)
		return picked
	return ""

func register_miss() -> void:
	streak = 0
	EventBus.combo_updated.emit(0)
	EventBus.fx_combo_fever.emit(false)
