extends Node

const SAVE_PATH: String = "user://save_data.json"

var data: Dictionary = {
	"unlocked_level": 1,
	"timed_best_stage": 1,
	"timed_high_score": 0,
	"boss_best_stage": 1,
	"skyfall_best_stage": 1,
	"skyfall_high_score": 0,
	"coins": 250,
	"remove_ads": false,
	"language": "auto",
	"level_stars": {},
	"inventory": {
		"bomb": 2,
		"rainbow": 2,
		"fire": 1,
		"lightning": 1,
		"aim_line": 2
	},
	"daily_quests": {
		"last_reset_date": "",
		"quests": []
	},
	"settings": {
		"bgm_enabled": true,
		"sound_enabled": true,
		"bgm_volume": 0.75,
		"sfx_volume": 1.0,
		"vibration_enabled": true
	}
}

func _ready() -> void:
	load_save()
	apply_language()
	_ensure_daily_quests()

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_now()
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for key in parsed.keys():
			if str(key) == "blitz_high_score":
				continue
			data[key] = parsed[key]

func save_now() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "	"))

func apply_language() -> void:
	var sys_lang: String = OS.get_locale_language().to_lower()
	TranslationServer.set_locale("vi" if sys_lang == "vi" else "en")

func is_bgm_enabled() -> bool:
	return bool(data["settings"].get("bgm_enabled", true))

func is_sound_enabled() -> bool:
	return bool(data["settings"].get("sound_enabled", true))

func toggle_bgm() -> bool:
	var next_val: bool = not is_bgm_enabled()
	data["settings"]["bgm_enabled"] = next_val
	save_now()
	EventBus.settings_changed.emit()
	return next_val

func toggle_all_sound() -> bool:
	var next_val: bool = not is_sound_enabled()
	data["settings"]["sound_enabled"] = next_val
	save_now()
	EventBus.settings_changed.emit()
	return next_val

func add_coins(amount: int) -> void:
	data["coins"] = max(0, int(data["coins"]) + amount)
	save_now()
	EventBus.coins_updated.emit(int(data["coins"]))

func spend_coins(amount: int) -> bool:
	if int(data["coins"]) < amount:
		return false
	add_coins(-amount)
	return true

func get_item_count(item_id: String) -> int:
	return int(data["inventory"].get(item_id, 0))

func add_item(item_id: String, amount: int) -> void:
	var inv: Dictionary = data["inventory"]
	inv[item_id] = maxi(0, int(inv.get(item_id, 0)) + amount)
	save_now()
	EventBus.inventory_updated.emit()

func consume_item(item_id: String) -> bool:
	if get_item_count(item_id) <= 0:
		return false
	add_item(item_id, -1)
	return true

func record_level_win(level_id: int, stars: int) -> void:
	var key := str(level_id)
	var prev_stars: int = int(data["level_stars"].get(key, 0))
	data["level_stars"][key] = max(prev_stars, stars)
	if level_id >= int(data["unlocked_level"]):
		data["unlocked_level"] = level_id + 1
	save_now()

func get_level_stars(level_id: int) -> int:
	return int(data["level_stars"].get(str(level_id), 0))

func _ensure_daily_quests() -> void:
	var today: String = Time.get_date_string_from_system()
	var dq: Dictionary = data["daily_quests"]
	if str(dq.get("last_reset_date", "")) != today or dq.get("quests", []).is_empty():
		dq["last_reset_date"] = today
		dq["quests"] = [
			{"id": "pop_100", "title_key": "QUEST_POP_100", "target": 100, "progress": 0, "reward_coins": 80, "reward_item": "", "claimed": false},
			{"id": "drop_20", "title_key": "QUEST_DROP_20", "target": 20, "progress": 0, "reward_coins": 60, "reward_item": "bomb", "claimed": false},
			{"id": "combo_5", "title_key": "QUEST_COMBO_5", "target": 1, "progress": 0, "reward_coins": 100, "reward_item": "rainbow", "claimed": false}
		]
		save_now()

func add_quest_progress(quest_id: String, delta: int) -> void:
	var quests: Array = data["daily_quests"].get("quests", [])
	var changed := false
	for q in quests:
		if str(q.get("id", "")) == quest_id and not bool(q.get("claimed", false)):
			q["progress"] = min(int(q["target"]), int(q["progress"]) + delta)
			changed = true
	if changed:
		save_now()

func claim_quest(quest_id: String) -> bool:
	var quests: Array = data["daily_quests"].get("quests", [])
	for q in quests:
		if str(q.get("id", "")) == quest_id and not bool(q.get("claimed", false)) and int(q["progress"]) >= int(q["target"]):
			q["claimed"] = true
			add_coins(int(q.get("reward_coins", 0)))
			var item_id: String = str(q.get("reward_item", ""))
			if not item_id.is_empty():
				add_item(item_id, 1)
			save_now()
			return true
	return false

func has_claimable_quest() -> bool:
	for q in data["daily_quests"].get("quests", []):
		if not bool(q.get("claimed", false)) and int(q["progress"]) >= int(q["target"]):
			return true
	return false

func record_timed_stage(stage_id: int, new_score: int) -> void:
	if stage_id >= int(data.get("timed_best_stage", 1)):
		data["timed_best_stage"] = stage_id + 1
	if new_score > int(data.get("timed_high_score", 0)):
		data["timed_high_score"] = new_score
	save_now()

func record_boss_stage(stage_id: int) -> void:
	if stage_id >= int(data.get("boss_best_stage", 1)):
		data["boss_best_stage"] = stage_id + 1
	save_now()

func record_skyfall_stage(stage_id: int, new_score: int) -> void:
	if stage_id >= int(data.get("skyfall_best_stage", 1)):
		data["skyfall_best_stage"] = stage_id + 1
	if new_score > int(data.get("skyfall_high_score", 0)):
		data["skyfall_high_score"] = new_score
	save_now()
