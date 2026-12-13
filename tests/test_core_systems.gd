class_name TestCoreSystems
extends TestSuiteBase

const TEST_SAVE_PATH: String = "user://_unit_test_save.json"
const TEST_SAVE_TMP_PATH: String = "user://_unit_test_save.json.tmp"
const TEST_SAVE_BAD_PATH: String = "user://_unit_test_save.json.bad"

func run_all() -> void:
	var orig_save_path: String = SaveManager.save_path
	var orig_save_tmp_path: String = SaveManager.save_tmp_path
	var orig_data: Dictionary = SaveManager.data.duplicate(true)
	var orig_dirty: bool = SaveManager._dirty

	SaveManager.save_path = TEST_SAVE_PATH
	SaveManager.save_tmp_path = TEST_SAVE_TMP_PATH

	_test_save_manager_deep_merge_atomic_and_daily_reset()
	_test_save_manager_recovery_corrupt_and_quest_guards()
	_test_combo_system_rewards_and_caps()
	_test_procedural_audio_synth()
	_test_audio_manager_lifecycle()

	# Clean up isolated test files & restore SaveManager without ever touching real user://save_data.json
	for p: String in [TEST_SAVE_PATH, TEST_SAVE_TMP_PATH, TEST_SAVE_BAD_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = orig_save_path
	SaveManager.save_tmp_path = orig_save_tmp_path
	SaveManager.data = orig_data
	SaveManager._dirty = orig_dirty

func _test_save_manager_deep_merge_atomic_and_daily_reset() -> void:
	# 1. Deep-merge & type validation on partial/corrupt JSON
	var corrupt_payload: Dictionary = {
		"coins": "not_an_int",
		"unlocked_level": 7,
		"settings": {
			"bgm_enabled": "invalid_bool",
			"bgm_volume": 0.42,
		},
		"inventory": {
			"bomb": 9,
		},
		"level_stars": {
			"1": 3,
			"bad": "oops",
		},
		"skyfall_stars": {
			"5": 2,
		},
	}
	var f := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	assert_true(f != null, "Should open isolated test save path for fixture")
	if f != null:
		f.store_string(JSON.stringify(corrupt_payload))
		f.flush()
		f.close()

	SaveManager.data["coins"] = 100
	SaveManager.data["settings"]["bgm_enabled"] = true
	SaveManager.data["settings"]["sound_enabled"] = true
	SaveManager.data["inventory"]["rainbow"] = 3
	SaveManager.load_save()

	assert_eq(int(SaveManager.data["unlocked_level"]), 7, "Valid scalar unlocked_level should load")
	assert_eq(int(SaveManager.data["coins"]), 100, "Corrupt string coins must not overwrite default int")
	assert_eq(typeof(SaveManager.data["settings"]["bgm_enabled"]), TYPE_BOOL, "Corrupt bgm_enabled must remain bool")
	assert_true(SaveManager.data["settings"].has("sound_enabled"), "Deep-merge must preserve unspecified settings keys")
	assert_true(absf(float(SaveManager.data["settings"]["bgm_volume"]) - 0.42) < 0.001, "Valid nested float should merge")
	assert_eq(int(SaveManager.data["inventory"]["bomb"]), 9, "Valid nested inventory value should merge")
	assert_true(SaveManager.data["inventory"].has("rainbow"), "Deep-merge must preserve unspecified inventory keys")
	assert_eq(int(SaveManager.data["level_stars"].get("1", 0)), 3, "Valid level_stars entry should load")
	assert_true(not SaveManager.data["level_stars"].has("bad"), "Non-numeric level_stars entry must be ignored")
	assert_true(SaveManager.is_skyfall_cleared(5), "is_skyfall_cleared must return true for recorded skyfall stage")
	assert_true(not SaveManager.is_skyfall_cleared(99), "is_skyfall_cleared must return false for unplayed stage")

	# 2. Dirty flag in add_quest_progress + atomic flush_if_dirty
	SaveManager.refresh_daily_quests_if_needed()
	SaveManager._dirty = false
	SaveManager.add_quest_progress("pop_300", 12)
	assert_true(SaveManager._dirty, "add_quest_progress must mark SaveManager dirty instead of immediate write")
	SaveManager.flush_if_dirty()
	assert_true(not SaveManager._dirty, "flush_if_dirty must clear dirty flag")
	assert_true(not FileAccess.file_exists(TEST_SAVE_TMP_PATH), "Atomic save must not leave .tmp file behind")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "Atomic save must produce valid isolated save file")

	# 3. Daily quest reset when date rolls over
	SaveManager.data["daily_quests"]["last_reset_date"] = "2000-01-01"
	SaveManager.data["daily_quests"]["daily_chest_claimed"] = true
	var qs_before: Array = SaveManager.data["daily_quests"]["quests"]
	if not qs_before.is_empty():
		qs_before[0]["progress"] = 150
		qs_before[0]["claimed"] = true
	SaveManager.refresh_daily_quests_if_needed()
	var today: String = Time.get_date_string_from_system()
	assert_eq(str(SaveManager.data["daily_quests"]["last_reset_date"]), today, "Daily quests date must reset to today")
	assert_true(not bool(SaveManager.data["daily_quests"]["daily_chest_claimed"]), "Daily chest claimed flag must reset")
	var qs_after: Array = SaveManager.data["daily_quests"]["quests"]
	assert_eq(qs_after.size(), 3, "Daily quests must contain 3 quests after reset")
	assert_eq(int(qs_after[0]["progress"]), 0, "Quest progress must reset to 0 on new day")

func _test_save_manager_recovery_corrupt_and_quest_guards() -> void:
	# (a) Recover save from .tmp when main save file is missing
	for p: String in [TEST_SAVE_PATH, TEST_SAVE_TMP_PATH, TEST_SAVE_BAD_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var f_tmp := FileAccess.open(TEST_SAVE_TMP_PATH, FileAccess.WRITE)
	assert_true(f_tmp != null, "Should create isolated .tmp fixture")
	if f_tmp != null:
		f_tmp.store_string(JSON.stringify({"coins": 777, "unlocked_level": 12}))
		f_tmp.flush()
		f_tmp.close()
	SaveManager.data["coins"] = 0
	SaveManager.data["unlocked_level"] = 1
	SaveManager.load_save()
	assert_eq(int(SaveManager.data["coins"]), 777, "load_save must recover coins from .tmp file")
	assert_eq(int(SaveManager.data["unlocked_level"]), 12, "load_save must recover unlocked_level from .tmp file")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "Recovery from .tmp must restore main save file")
	assert_true(not FileAccess.file_exists(TEST_SAVE_TMP_PATH), "Recovery from .tmp must clean up .tmp file")

	# (b) Rename corrupt JSON save file to .bad and recreate a clean save file
	var f_bad := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	assert_true(f_bad != null, "Should create corrupt JSON fixture")
	if f_bad != null:
		f_bad.store_string("{not_valid_json:::")
		f_bad.flush()
		f_bad.close()
	SaveManager.data["coins"] = 250
	SaveManager.load_save()
	assert_eq(int(SaveManager.data["coins"]), 250, "Corrupt JSON must preserve existing/default data")
	assert_true(FileAccess.file_exists(TEST_SAVE_BAD_PATH), "Corrupt JSON save must be backed up as .bad")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "Corrupt JSON recovery must write back a clean save file")

	# (b2) Corrupt main save + valid .tmp -> backup corrupt to .bad AND recover from .tmp
	for p: String in [TEST_SAVE_PATH, TEST_SAVE_TMP_PATH, TEST_SAVE_BAD_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	var f_corrupt := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	if f_corrupt != null:
		f_corrupt.store_string("{{{corrupt_main_save")
		f_corrupt.flush()
		f_corrupt.close()
	var f_good_tmp := FileAccess.open(TEST_SAVE_TMP_PATH, FileAccess.WRITE)
	if f_good_tmp != null:
		f_good_tmp.store_string(JSON.stringify({"coins": 915, "unlocked_level": 19}))
		f_good_tmp.flush()
		f_good_tmp.close()
	SaveManager.data["coins"] = 10
	SaveManager.data["unlocked_level"] = 1
	SaveManager.load_save()
	assert_true(FileAccess.file_exists(TEST_SAVE_BAD_PATH), "Corrupt main save must be backed up to .bad")
	assert_eq(int(SaveManager.data["coins"]), 915, "load_save must recover coins from .tmp when main save is corrupt")
	assert_eq(int(SaveManager.data["unlocked_level"]), 19, "load_save must recover unlocked_level from .tmp when main save is corrupt")
	assert_true(FileAccess.file_exists(TEST_SAVE_PATH), "Clean save file must be written after .tmp recovery")
	assert_true(not FileAccess.file_exists(TEST_SAVE_TMP_PATH), ".tmp file must be cleaned up after recovery save")

	# (c) Non-Dictionary entries in daily_quests.quests must be safely skipped without crashing
	SaveManager.refresh_daily_quests_if_needed()
	SaveManager.data["daily_quests"]["daily_chest_claimed"] = false
	SaveManager.data["daily_quests"]["quests"] = [
		{"id": "pop_300", "title_key": "QUEST_POP_300", "target": 10, "progress": 0, "reward_coins": 40, "reward_item": "", "claimed": false},
		"invalid_string_entry",
		12345,
		null,
	]
	SaveManager.add_quest_progress("pop_300", 10)
	assert_true(SaveManager.has_claimable_quest(), "has_claimable_quest must ignore non-Dict entries and find valid claimable quest")
	assert_true(not SaveManager.can_claim_daily_chest(), "can_claim_daily_chest must return false while valid quest is unclaimed")
	assert_true(SaveManager.claim_quest("pop_300"), "claim_quest must ignore non-Dict entries and claim valid quest")
	assert_true(SaveManager.can_claim_daily_chest(), "can_claim_daily_chest must ignore non-Dict entries when all valid quests are claimed")

	# (d) can_claim_daily_chest must return false when quests only has non-Dictionary entries
	SaveManager.data["daily_quests"]["daily_chest_claimed"] = false
	SaveManager.data["daily_quests"]["quests"] = ["not_a_dict", 42, null]
	assert_true(not SaveManager.can_claim_daily_chest(), "can_claim_daily_chest must return false when no valid Dictionary quests exist")

	# (e) Quest Dictionary missing progress/target keys must not crash
	SaveManager.refresh_daily_quests_if_needed()
	SaveManager.data["daily_quests"]["daily_chest_claimed"] = false
	SaveManager.data["daily_quests"]["quests"] = [
		{"id": "pop_300", "reward_coins": 25, "claimed": false},
	]
	assert_true(not SaveManager.has_claimable_quest(), "Quest missing progress/target must not crash has_claimable_quest")
	SaveManager.add_quest_progress("pop_300", 0)
	SaveManager.add_quest_progress("pop_300", -5)
	assert_true(not SaveManager.has_claimable_quest(), "Non-positive delta must not advance quest progress")
	SaveManager.add_quest_progress("pop_300", 1)
	assert_true(SaveManager.has_claimable_quest(), "Quest missing target defaults to 1 and becomes claimable after +1")
	assert_true(SaveManager.claim_quest("pop_300"), "claim_quest must succeed on quest missing original progress/target keys")

	# (f) spend_coins rejects 0 and negative amounts without changing balance
	SaveManager.data["coins"] = 300
	assert_true(not SaveManager.spend_coins(0), "spend_coins(0) must return false")
	assert_true(not SaveManager.spend_coins(-50), "spend_coins(-50) must return false")
	assert_eq(int(SaveManager.data["coins"]), 300, "Coins must remain unchanged after invalid spend_coins calls")

	# (g) load_save clamps negative/out-of-range numeric values safely
	var invalid_bounds_payload: Dictionary = {
		"coins": -50,
		"unlocked_level": 0,
		"timed_best_stage": -2,
		"boss_best_stage": 0,
		"skyfall_best_stage": -1,
		"timed_high_score": -100,
		"skyfall_high_score": -200,
		"settings": {
			"bgm_volume": 5.0,
			"sfx_volume": -0.5,
		},
		"inventory": {
			"bomb": -3,
			"rainbow": 2,
		},
		"level_stars": {
			"1": -2,
			"2": 5,
			"3": 2,
		},
		"skyfall_stars": {
			"1": -1,
			"2": 9,
			"3": 3,
		},
	}
	var f_bounds := FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	assert_true(f_bounds != null, "Should create isolated bounds test fixture")
	if f_bounds != null:
		f_bounds.store_string(JSON.stringify(invalid_bounds_payload))
		f_bounds.flush()
		f_bounds.close()
	SaveManager.load_save()
	assert_eq(int(SaveManager.data["coins"]), 0, "load_save must clamp negative coins to 0")
	assert_eq(int(SaveManager.data["unlocked_level"]), 1, "load_save must clamp unlocked_level < 1 to 1")
	assert_eq(int(SaveManager.data["timed_best_stage"]), 1, "load_save must clamp timed_best_stage < 1 to 1")
	assert_eq(int(SaveManager.data["boss_best_stage"]), 1, "load_save must clamp boss_best_stage < 1 to 1")
	assert_eq(int(SaveManager.data["skyfall_best_stage"]), 1, "load_save must clamp skyfall_best_stage < 1 to 1")
	assert_eq(int(SaveManager.data["timed_high_score"]), 0, "load_save must clamp negative timed_high_score to 0")
	assert_eq(int(SaveManager.data["skyfall_high_score"]), 0, "load_save must clamp negative skyfall_high_score to 0")
	assert_true(absf(float(SaveManager.data["settings"]["bgm_volume"]) - 1.0) < 0.001, "load_save must clamp bgm_volume > 1.0 to 1.0")
	assert_true(absf(float(SaveManager.data["settings"]["sfx_volume"]) - 0.0) < 0.001, "load_save must clamp sfx_volume < 0.0 to 0.0")
	assert_eq(int(SaveManager.data["inventory"]["bomb"]), 0, "load_save must clamp negative inventory.bomb to 0")
	assert_eq(int(SaveManager.data["inventory"]["rainbow"]), 2, "load_save must preserve valid positive inventory count")
	assert_eq(int(SaveManager.data["level_stars"]["1"]), 0, "load_save must clamp negative level_stars to 0")
	assert_eq(int(SaveManager.data["level_stars"]["2"]), 3, "load_save must clamp level_stars > 3 to 3")
	assert_eq(int(SaveManager.data["level_stars"]["3"]), 2, "load_save must preserve valid level_stars")
	assert_eq(int(SaveManager.data["skyfall_stars"]["1"]), 0, "load_save must clamp negative skyfall_stars to 0")
	assert_eq(int(SaveManager.data["skyfall_stars"]["2"]), 3, "load_save must clamp skyfall_stars > 3 to 3")
	assert_eq(int(SaveManager.data["skyfall_stars"]["3"]), 3, "load_save must preserve valid skyfall_stars")

func _test_combo_system_rewards_and_caps() -> void:
	var c := ComboSystem.new()
	c.reset()

	var valid_items: Array[String] = ["aim_line", "bomb", "fire", "rainbow", "lightning"]
	var inv_before: int = 0
	for k: String in valid_items:
		inv_before += SaveManager.get_item_count(k)

	# Pops 1..4 grant nothing
	for i: int in range(4):
		var r: String = c.register_pop(true)
		assert_eq(r, "", "Streak %d must not grant booster yet" % (i + 1))

	# Pop 5 grants 1 random booster in Classic/Sky Fall
	var earned: String = c.register_pop(true)
	assert_true(valid_items.has(earned), "Streak 5 must grant a valid booster")
	assert_true(c.reward_granted_this_level, "reward_granted_this_level must become true")

	var inv_after: int = 0
	for k: String in valid_items:
		inv_after += SaveManager.get_item_count(k)
	assert_eq(inv_after, inv_before + 1, "Inventory total must increase by exactly 1")

	# Subsequent streak pops & re-streaks in same level must not grant a second item
	assert_eq(c.register_pop(true), "", "Streak 6 must not grant a second booster")
	c.register_miss()
	assert_eq(c.streak, 0, "register_miss must reset streak to 0")
	for _j: int in range(6):
		assert_eq(c.register_pop(true), "", "Second streak in same level must stay capped at 1 item")

	# Timed / Boss mode (allow_booster_reward = false) never grants booster
	c.reset()
	for _k: int in range(7):
		assert_eq(c.register_pop(false), "", "Timed/Boss mode must never grant combo booster")
	assert_true(not c.reward_granted_this_level, "reward_granted_this_level must remain false when disabled")

func _test_procedural_audio_synth() -> void:
	var bank: Dictionary[String, AudioStreamWAV] = ProceduralAudioSynth.generate_sfx_bank()
	assert_true(bank.size() >= 8, "SFX bank must contain synthesized sound effects")
	for sfx_key: String in bank.keys():
		var any_wav: AudioStreamWAV = bank[sfx_key]
		assert_true(any_wav != null, "SFX '%s' stream must not be null" % sfx_key)
		assert_true(any_wav.data.size() > 0, "SFX '%s' PCM buffer must be non-empty" % sfx_key)
	for req_key: String in ["shoot", "bounce", "pop", "drop", "bomb", "lightning", "win", "lose"]:
		assert_true(bank.has(req_key), "SFX bank must include '%s'" % req_key)
		var wav: AudioStreamWAV = bank[req_key]
		assert_true(wav != null, "SFX '%s' stream must not be null" % req_key)
		assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS, "SFX '%s' must be 16-bit PCM" % req_key)
		assert_eq(wav.mix_rate, ProceduralAudioSynth.SAMPLE_RATE, "SFX '%s' must match SAMPLE_RATE" % req_key)
		assert_true(wav.data.size() > 0, "SFX '%s' PCM buffer must be non-empty" % req_key)
		assert_eq(wav.loop_mode, AudioStreamWAV.LOOP_DISABLED, "SFX '%s' must not loop" % req_key)

	var bgm: AudioStreamWAV = ProceduralAudioSynth.generate_bgm_loop()
	assert_true(bgm != null, "BGM stream must not be null")
	assert_eq(bgm.format, AudioStreamWAV.FORMAT_16_BITS, "BGM must be 16-bit PCM")
	assert_eq(bgm.mix_rate, ProceduralAudioSynth.SAMPLE_RATE, "BGM must match SAMPLE_RATE")
	assert_true(bgm.data.size() > 0, "BGM PCM buffer must be non-empty")
	assert_eq(bgm.loop_mode, AudioStreamWAV.LOOP_FORWARD, "BGM must use LOOP_FORWARD")
	assert_true(bgm.loop_begin >= ProceduralAudioSynth.LOOP_HEAD_PAD_SAMPLES, "BGM loop_begin must include head pad (>= 4)")
	assert_true(bgm.loop_end > bgm.loop_begin, "BGM loop_end must be greater than loop_begin")
	assert_true(bgm.loop_end + ProceduralAudioSynth.TAIL_PAD_SAMPLES <= (bgm.data.size() / 2), "BGM loop_end + 64 tail pad must fit in PCM buffer")

	# Verify phase/amplitude continuity at chord transitions (4.0s, 8.0s, 12.0s)
	for transition_sec: float in [4.0, 8.0, 12.0]:
		var sample_idx: int = bgm.loop_begin + int(roundf(transition_sec * float(ProceduralAudioSynth.SAMPLE_RATE)))
		var prev_s: int = bgm.data.decode_s16((sample_idx - 1) * 2)
		var curr_s: int = bgm.data.decode_s16(sample_idx * 2)
		var delta_norm: float = absf(float(curr_s - prev_s)) / 32767.0
		assert_true(delta_norm < 0.08, "BGM chord transition at %.1fs must be continuous (delta=%.4f)" % [transition_sec, delta_norm])

func _test_audio_manager_lifecycle() -> void:
	var orig_paused: bool = AudioManager._app_paused
	var orig_unfocused: bool = AudioManager._app_unfocused
	var orig_ad_paused: bool = AudioManager._ad_paused

	AudioManager._app_paused = false
	AudioManager._app_unfocused = false
	AudioManager._ad_paused = false

	AudioManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	AudioManager.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(AudioManager._app_paused, "PAUSED notification must set _app_paused = true")
	assert_true(AudioManager._app_unfocused, "FOCUS_OUT notification must set _app_unfocused = true")

	AudioManager.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_true(not AudioManager._app_unfocused, "FOCUS_IN must clear _app_unfocused")
	assert_true(AudioManager._app_paused, "FOCUS_IN alone must NOT clear _app_paused while app is still paused")

	AudioManager.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_true(not AudioManager._app_paused, "RESUMED must clear _app_paused so playback can resume")
	assert_true(not AudioManager._app_unfocused, "_app_unfocused must remain false after RESUMED")

	AudioManager.ensure_bgm_ready()
	var bgm_first: AudioStreamWAV = AudioManager._bgm_stream
	assert_true(bgm_first != null, "ensure_bgm_ready() must synthesize non-null _bgm_stream")
	AudioManager.ensure_bgm_ready()
	assert_true(AudioManager._bgm_stream == bgm_first, "ensure_bgm_ready() must be idempotent and keep the same _bgm_stream instance")

	AudioManager._app_paused = orig_paused
	AudioManager._app_unfocused = orig_unfocused
	AudioManager._ad_paused = orig_ad_paused
	AudioManager.apply_settings()
