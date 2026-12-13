extends Node

const SAVE_PATH: String = "user://save_data.json"
const SAVE_TMP_PATH: String = "user://save_data.json.tmp"

var save_path: String = SAVE_PATH
var save_tmp_path: String = SAVE_TMP_PATH
var _dirty: bool = false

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

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_CLOSE_REQUEST:
		flush_if_dirty()

func flush_if_dirty() -> void:
	if _dirty:
		save_now()

func _is_number(v: Variant) -> bool:
	return v is int or v is float

func _merge_typed_dict(dst: Dictionary, src: Dictionary) -> void:
	for k in dst.keys():
		if not src.has(k):
			continue
		var def_val: Variant = dst[k]
		var src_val: Variant = src[k]
		if def_val is Dictionary:
			if src_val is Dictionary:
				_merge_typed_dict(def_val, src_val)
		elif def_val is Array:
			if src_val is Array:
				dst[k] = src_val.duplicate(true)
		elif def_val is bool:
			if src_val is bool:
				dst[k] = src_val
		elif def_val is int:
			if _is_number(src_val):
				dst[k] = int(src_val)
		elif def_val is float:
			if _is_number(src_val):
				dst[k] = float(src_val)
		elif def_val is String:
			if src_val is String:
				dst[k] = src_val

func _merge_int_map(dst: Dictionary, src: Variant) -> void:
	if not (src is Dictionary):
		return
	var src_dict: Dictionary = src
	for k in src_dict.keys():
		var v: Variant = src_dict[k]
		if _is_number(v):
			dst[str(k)] = int(v)

func load_save() -> void:
	var source_path: String = save_path
	var recovered_from_tmp: bool = false
	if not FileAccess.file_exists(save_path):
		if FileAccess.file_exists(save_tmp_path):
			source_path = save_tmp_path
			recovered_from_tmp = true
		else:
			save_now()
			return
	var file := FileAccess.open(source_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		var parsed_dict: Dictionary = parsed
		# Merge scalar keys and fixed-schema nested dictionaries with type validation
		for key in data.keys():
			if not parsed_dict.has(key):
				continue
			if key == "level_stars" or key == "skyfall_stars":
				var target_map: Dictionary = {}
				_merge_int_map(target_map, parsed_dict[key])
				data[key] = target_map
			elif data[key] is Dictionary:
				if parsed_dict[key] is Dictionary:
					_merge_typed_dict(data[key], parsed_dict[key])
			elif data[key] is bool:
				if parsed_dict[key] is bool:
					data[key] = parsed_dict[key]
			elif data[key] is int:
				if _is_number(parsed_dict[key]):
					data[key] = int(parsed_dict[key])
			elif data[key] is float:
				if _is_number(parsed_dict[key]):
					data[key] = float(parsed_dict[key])
			elif data[key] is String:
				if parsed_dict[key] is String:
					data[key] = parsed_dict[key]
		if recovered_from_tmp:
			save_now()
	else:
		var abs_src: String = ProjectSettings.globalize_path(source_path)
		var abs_bad: String = ProjectSettings.globalize_path(save_path + ".bad")
		if FileAccess.file_exists(save_path + ".bad"):
			DirAccess.remove_absolute(abs_bad)
		DirAccess.rename_absolute(abs_src, abs_bad)
	_ensure_seen_booster_guides()
	if not (data.get("skyfall_stars", null) is Dictionary):
		data["skyfall_stars"] = {}
	if not (data.get("level_stars", null) is Dictionary):
		data["level_stars"] = {}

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
	_dirty = false
	var payload: String = JSON.stringify(data, "	")
	var tmp_file := FileAccess.open(save_tmp_path, FileAccess.WRITE)
	if tmp_file != null:
		tmp_file.store_string(payload)
		tmp_file.flush()
		tmp_file.close()
		var abs_tmp: String = ProjectSettings.globalize_path(save_tmp_path)
		var abs_dst: String = ProjectSettings.globalize_path(save_path)
		var err: Error = DirAccess.rename_absolute(abs_tmp, abs_dst)
		if err == OK:
			return
		DirAccess.remove_absolute(abs_tmp)
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(payload)
		file.flush()
		file.close()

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

func is_skyfall_cleared(stage_id: int) -> bool:
	if not (data.get("skyfall_stars", null) is Dictionary):
		data["skyfall_stars"] = {}
	return data["skyfall_stars"].has(str(stage_id)) or stage_id < int(data.get("skyfall_best_stage", 1))

func refresh_daily_quests_if_needed() -> void:
	_ensure_daily_quests()

func _ensure_daily_quests() -> void:
	var today: String = Time.get_date_string_from_system()
	if not (data.get("daily_quests", null) is Dictionary):
		data["daily_quests"] = {"last_reset_date": "", "daily_chest_claimed": false, "quests": []}
	var dq: Dictionary = data["daily_quests"]
	if not dq.has("daily_chest_claimed"):
		dq["daily_chest_claimed"] = false
	var cur_quests: Variant = dq.get("quests", [])
	var needs_schema_migration: bool = not (cur_quests is Array) or (cur_quests as Array).is_empty() or not ((cur_quests as Array)[0] is Dictionary) or str(((cur_quests as Array)[0] as Dictionary).get("id", "")) != "pop_300"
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
	_ensure_daily_quests()
	var quests: Array = data["daily_quests"].get("quests", [])
	var changed := false
	for q in quests:
		if not (q is Dictionary):
			continue
		if str(q.get("id", "")) == quest_id and not bool(q.get("claimed", false)):
			var prev_p: int = int(q["progress"])
			var next_p: int = min(int(q["target"]), prev_p + delta)
			if next_p != prev_p:
				q["progress"] = next_p
				changed = true
	if changed:
		_dirty = true

func claim_quest(quest_id: String) -> bool:
	_ensure_daily_quests()
	var quests: Array = data["daily_quests"].get("quests", [])
	for q in quests:
		if not (q is Dictionary):
			continue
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
	_ensure_daily_quests()
	var dq: Dictionary = data["daily_quests"]
	if bool(dq.get("daily_chest_claimed", false)):
		return false
	var quests: Array = dq.get("quests", [])
	if quests.is_empty():
		return false
	for q in quests:
		if not (q is Dictionary):
			continue
		if not bool(q.get("claimed", false)):
			return false
	return true

func claim_daily_chest() -> Dictionary:
	_ensure_daily_quests()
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
	_ensure_daily_quests()
	for q in data["daily_quests"].get("quests", []):
		if not (q is Dictionary):
			continue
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
