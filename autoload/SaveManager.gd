extends Node

const SAVE_PATH: String = "user://save_data.json"

var data: Dictionary = {
	"unlocked_level": 1,
	"timed_best_stage": 1,
	"timed_high_score": 0,
	"boss_best_stage": 1,
	"skyfall_best_stage": 1,
	"skyfall_high_score": 0,
	"coins": 100,
	"remove_ads": false,
	"language": "auto",
	"level_stars": {},
	"skyfall_stars": {},
	"inventory": {
		"bomb": 1,
		"rainbow": 1,
		"fire": 0,
		"lightning": 0,
		"aim_line": 1
	},
	"seen_booster_guides": {
		"bomb": false,
		"rainbow": false,
		"fire": false,
		"lightning": false,
		"aim_line": false
	},
	"daily_quests": {
		"last_reset_date": "",
		"daily_chest_claimed": false,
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
	_ensure_seen_booster_guides()
	if not (data.get("skyfall_stars", null) is Dictionary):
		data["skyfall_stars"] = {}

func _ensure_seen_booster_guides() -> void:
	if not (data.get("seen_booster_guides", null) is Dictionary):
		data["seen_booster_guides"] = {}
	var sg: Dictionary = data["seen_booster_guides"]
	for bid: String in ["bomb", "rainbow", "fire", "lightning", "aim_line"]:
		if not sg.has(bid):
			sg[bid] = false

func has_seen_booster_guide(booster_id: String) -> bool:
	_ensure_seen_booster_guides()
	var sg: Dictionary = data["seen_booster_guides"]
	return bool(sg.get(booster_id, false))

func mark_booster_guide_seen(booster_id: String) -> void:
	_ensure_seen_booster_guides()
	var sg: Dictionary = data["seen_booster_guides"]
	if not bool(sg.get(booster_id, false)):
		sg[booster_id] = true
		save_now()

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

func is_level_cleared(level_id: int) -> bool:
	return data["level_stars"].has(str(level_id))

func get_level_stars(level_id: int) -> int:
	return int(data["level_stars"].get(str(level_id), 0))

func get_skyfall_stars(stage_id: int) -> int:
	if not (data.get("skyfall_stars", null) is Dictionary):
		data["skyfall_stars"] = {}
	return int(data["skyfall_stars"].get(str(stage_id), 0))

func _ensure_daily_quests() -> void:
	var today: String = Time.get_date_string_from_system()
	var dq: Dictionary = data["daily_quests"]
	if not dq.has("daily_chest_claimed"):
		dq["daily_chest_claimed"] = false
	var cur_quests: Array = dq.get("quests", [])
	var needs_schema_migration: bool = cur_quests.is_empty() or str(cur_quests[0].get("id", "")) != "pop_300"
	if str(dq.get("last_reset_date", "")) != today or needs_schema_migration:
		dq["last_reset_date"] = today
		dq["daily_chest_claimed"] = false
		dq["quests"] = [
			{"id": "pop_300", "title_key": "QUEST_POP_300", "target": 300, "progress": 0, "reward_coins": 40, "reward_item": "", "claimed": false},
			{"id": "drop_80", "title_key": "QUEST_DROP_80", "target": 80, "progress": 0, "reward_coins": 60, "reward_item": "", "claimed": false},
			{"id": "combo_5_x3", "title_key": "QUEST_COMBO_5_X3", "target": 3, "progress": 0, "reward_coins": 90, "reward_item": "", "claimed": false}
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

func can_claim_daily_chest() -> bool:
	var dq: Dictionary = data["daily_quests"]
	if bool(dq.get("daily_chest_claimed", false)):
		return false
	var quests: Array = dq.get("quests", [])
	if quests.is_empty():
		return false
	for q in quests:
		if not bool(q.get("claimed", false)):
			return false
	return true

func claim_daily_chest() -> Dictionary:
	if not can_claim_daily_chest():
		return {}
	data["daily_quests"]["daily_chest_claimed"] = true
	var weighted: Array = [
		["aim_line", 30],
		["bomb", 25],
		["fire", 20],
		["rainbow", 15],
		["lightning", 10],
	]
	var roll: int = randi() % 100
	var accum: int = 0
	var picked_item: String = "aim_line"
	for entry: Array in weighted:
		accum += int(entry[1])
		if roll < accum:
			picked_item = str(entry[0])
			break
	add_coins(80)
	add_item(picked_item, 1)
	save_now()
	return {"coins": 80, "item": picked_item}

func has_claimable_quest() -> bool:
	for q in data["daily_quests"].get("quests", []):
		if not bool(q.get("claimed", false)) and int(q["progress"]) >= int(q["target"]):
			return true
	return can_claim_daily_chest()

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

func record_skyfall_stage(stage_id: int, new_score: int, stars: int = 0) -> void:
	if not (data.get("skyfall_stars", null) is Dictionary):
		data["skyfall_stars"] = {}
	if stars > 0:
		var key := str(stage_id)
		var prev_stars: int = int(data["skyfall_stars"].get(key, 0))
		data["skyfall_stars"][key] = max(prev_stars, stars)
	if stage_id >= int(data.get("skyfall_best_stage", 1)):
		data["skyfall_best_stage"] = stage_id + 1
	if new_score > int(data.get("skyfall_high_score", 0)):
		data["skyfall_high_score"] = new_score
	save_now()
