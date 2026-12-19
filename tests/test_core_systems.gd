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
	_test_ad_manager_interstitial_rules()
	_test_win_reward_coins()
	_test_remove_ads_and_billing_state_machine()
	_test_ui_theme_texture_invariants()

	# Clean up isolated test files & restore SaveManager without ever touching real user://save_data.json
	for p: String in [TEST_SAVE_PATH, TEST_SAVE_TMP_PATH, TEST_SAVE_BAD_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveManager.save_path = orig_save_path
	SaveManager.save_tmp_path = orig_save_tmp_path
	SaveManager.data = orig_data
	SaveManager._dirty = orig_dirty

func _test_win_reward_coins() -> void:
	# BOSS and TIMED modes never grant star coins on win
	assert_eq(GameManager.compute_win_reward_coins("TIMED", 3, 0, false), 0, "TIMED first clear must award 0 coins")
	assert_eq(GameManager.compute_win_reward_coins("TIMED", 1, 0, true), 0, "TIMED replay must award 0 coins")
	assert_eq(GameManager.compute_win_reward_coins("BOSS", 3, 0, false), 0, "BOSS first clear must award 0 coins")
	assert_eq(GameManager.compute_win_reward_coins("BOSS", 2, 0, true), 0, "BOSS replay must award 0 coins")

	# CLASSIC first clear tiers
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 1, 0, false), 15, "CLASSIC 1-star first clear")
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 2, 0, false), 25, "CLASSIC 2-star first clear")
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 3, 0, false), 40, "CLASSIC 3-star first clear")

	# CLASSIC replay without star upgrade
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 1, 3, true), 5, "CLASSIC 1-star replay")
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 2, 3, true), 8, "CLASSIC 2-star replay")
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 3, 3, true), 10, "CLASSIC 3-star replay")

	# CLASSIC replay WITH star upgrade pays difference when larger than replay tier
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 3, 1, true), 25, "CLASSIC 1->3 upgrade delta")
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 2, 1, true), 10, "CLASSIC 1->2 upgrade delta")
	assert_eq(GameManager.compute_win_reward_coins("CLASSIC", 3, 2, true), 15, "CLASSIC 2->3 upgrade delta")

	# SKY_FALL first clear, replay (no full-reward farm exploit), and upgrade delta
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 1, 0, false), 20, "SKY_FALL 1-star first clear")
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 2, 0, false), 30, "SKY_FALL 2-star first clear")
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 3, 0, false), 45, "SKY_FALL 3-star first clear")
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 1, 3, true), 6, "SKY_FALL 1-star replay")
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 2, 3, true), 9, "SKY_FALL 2-star replay")
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 3, 3, true), 12, "SKY_FALL 3-star replay")
	assert_eq(GameManager.compute_win_reward_coins("SKY_FALL", 3, 1, true), 25, "SKY_FALL 1->3 upgrade delta")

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


class _FakeInterstitialAd extends InterstitialAd:
	var show_calls: int = 0
	var destroy_calls: int = 0

	func _init() -> void:
		super(-999)

	func register_callbacks() -> void:
		pass

	func show() -> void:
		show_calls += 1

	func destroy() -> void:
		destroy_calls += 1


class _FakeAdView extends AdView:
	var hide_calls: int = 0
	var destroy_calls: int = 0

	func _init() -> void:
		pass

	func hide() -> void:
		hide_calls += 1

	func destroy() -> void:
		destroy_calls += 1


class _FakeBillingClient extends Node:
	signal connected
	signal disconnected
	signal connect_error(response_code: int, debug_message: String)
	signal query_product_details_response(response: Dictionary)
	signal query_purchases_response(response: Dictionary)
	signal on_purchase_updated(response: Dictionary)
	signal acknowledge_purchase_response(response: Dictionary)

	var ack_tokens: Array[String] = []
	var purchase_calls: int = 0
	var query_purchases_calls: int = 0
	var purchase_return: Dictionary = {"response_code": 0}

	func start_connection() -> void:
		pass

	func end_connection() -> void:
		pass

	func query_product_details(_product_list: PackedStringArray, _product_type: int) -> void:
		pass

	func query_purchases(_product_type: int, _include_suspended_subs: bool = false) -> void:
		query_purchases_calls += 1

	func purchase(_product_id: String, _purchase_option_id: String = "", _offer_id: String = "", _is_offer_personalized: bool = false) -> Dictionary:
		purchase_calls += 1
		return purchase_return

	func acknowledge_purchase(purchase_token: String) -> void:
		ack_tokens.append(purchase_token)


func _test_ad_manager_interstitial_rules() -> void:
	# Snapshot AdManager, SaveManager, and AudioManager state for clean restore
	var orig_remove_ads: bool = bool(SaveManager.data.get("remove_ads", false))
	var orig_unlocked_level: int = int(SaveManager.data.get("unlocked_level", 1))
	var orig_ad_paused: bool = AudioManager._ad_paused
	var orig_levels_since: int = AdManager._levels_since_interstitial
	var orig_last_time: float = AdManager._last_interstitial_time_sec
	var orig_watched_rewarded: bool = AdManager._watched_rewarded_this_level
	var orig_clock_override: float = AdManager._clock_override_sec
	var orig_is_android: bool = AdManager._is_android_runtime
	var orig_is_init: bool = AdManager._is_initialized
	var orig_interstitial_ad: InterstitialAd = AdManager._interstitial_ad
	var orig_interstitial_loading: bool = AdManager._interstitial_loading
	var orig_interstitial_showing: bool = AdManager._interstitial_showing
	var orig_interstitial_showed_current: bool = AdManager._interstitial_showed_current
	var orig_interstitial_loaded_at: float = AdManager._interstitial_loaded_at_sec
	var orig_interstitial_retry_attempt: int = AdManager._interstitial_retry_attempt
	var orig_interstitial_retry_pending: bool = AdManager._interstitial_retry_pending
	var orig_pending_interstitial_cb: Callable = AdManager._pending_interstitial_cb
	var orig_pending_reward_cb: Callable = AdManager._pending_reward_cb
	var orig_pending_reward_unavail_cb: Callable = AdManager._pending_reward_unavailable_cb
	var orig_pending_reward_placement: String = AdManager._pending_reward_placement
	var orig_earned_reward_flag: bool = AdManager._earned_reward_flag
	var orig_content_cb: FullScreenContentCallback = AdManager._interstitial_content_cb
	var orig_load_cb: InterstitialAdLoadCallback = AdManager._interstitial_load_cb

	if AdManager._interstitial_content_cb == null or AdManager._interstitial_load_cb == null:
		AdManager._setup_callbacks()

	var reset_ad_state := func(now_sec: float) -> void:
		SaveManager.data["remove_ads"] = false
		SaveManager.data["unlocked_level"] = 10
		AudioManager.set_ad_audio_paused(false)
		AdManager._clock_override_sec = now_sec
		AdManager._levels_since_interstitial = 0
		AdManager._last_interstitial_time_sec = -999.0
		AdManager._watched_rewarded_this_level = false
		AdManager._is_android_runtime = false
		AdManager._is_initialized = false
		AdManager._interstitial_ad = null
		AdManager._interstitial_loading = false
		AdManager._interstitial_showing = false
		AdManager._interstitial_showed_current = false
		AdManager._interstitial_loaded_at_sec = -999.0
		AdManager._interstitial_retry_attempt = 0
		AdManager._interstitial_retry_pending = false
		AdManager._pending_interstitial_cb = Callable()
		AdManager._pending_reward_cb = Callable()
		AdManager._pending_reward_unavailable_cb = Callable()
		AdManager._pending_reward_placement = ""
		AdManager._earned_reward_flag = false

	# 1. remove_ads = true -> always skip & call on_closed without incrementing counter
	reset_ad_state.call(500.0)
	SaveManager.data["remove_ads"] = true
	AdManager._levels_since_interstitial = 2
	var closed_count: Array[int] = [0]
	AdManager.try_show_interstitial(10, func() -> void: closed_count[0] += 1)
	assert_eq(closed_count[0], 1, "remove_ads=true must still call on_closed")
	assert_eq(AdManager._levels_since_interstitial, 2, "remove_ads=true must not mutate _levels_since_interstitial")

	# 2. Grace period (effective_level < 4) -> skip, do not increment counter
	reset_ad_state.call(500.0)
	closed_count[0] = 0
	for lv: int in [1, 2, 3]:
		AdManager.try_show_interstitial(lv, func() -> void: closed_count[0] += 1)
	assert_eq(closed_count[0], 3, "Grace levels 1..3 must call on_closed")
	assert_eq(AdManager._levels_since_interstitial, 0, "Grace levels < 4 must not increment _levels_since_interstitial")

	# 3. Reaching INTERSTITIAL_EVERY_N_LEVELS (3) + cooldown >= 120s -> show & call on_closed;
	#    when cooldown < 120s -> preserve counter so next call after cooldown shows.
	reset_ad_state.call(1000.0)
	AdManager._last_interstitial_time_sec = 950.0 # Only 50s elapsed (< 120s)
	closed_count[0] = 0
	AdManager.try_show_interstitial(5, func() -> void: closed_count[0] += 1)
	assert_eq(AdManager._levels_since_interstitial, 1, "Level 1 of 3 should increment counter to 1")
	AdManager.try_show_interstitial(6, func() -> void: closed_count[0] += 1)
	assert_eq(AdManager._levels_since_interstitial, 2, "Level 2 of 3 should increment counter to 2")
	AdManager.try_show_interstitial(7, func() -> void: closed_count[0] += 1)
	assert_eq(closed_count[0], 3, "Cooldown-blocked call must still invoke on_closed")
	assert_eq(AdManager._levels_since_interstitial, 3, "Cooldown < 120s must keep _levels_since_interstitial intact")
	assert_true(absf(AdManager._last_interstitial_time_sec - 950.0) < 0.001, "Cooldown-blocked call must not update _last_interstitial_time_sec")

	# Advance clock past 120s cooldown -> mock/editor interstitial now shows and resets counter & timer
	AdManager._clock_override_sec = 1075.0 # 125s since 950.0
	AdManager.try_show_interstitial(8, func() -> void: closed_count[0] += 1)
	assert_eq(closed_count[0], 4, "Eligible interstitial in mock/editor mode must call on_closed")
	assert_eq(AdManager._levels_since_interstitial, 0, "Shown interstitial must reset _levels_since_interstitial to 0")
	assert_true(absf(AdManager._last_interstitial_time_sec - 1075.0) < 0.001, "Shown interstitial must update _last_interstitial_time_sec")

	# 4. on_ad_failed_to_show_full_screen_content -> does NOT reset counter/cooldown,
	#    releases AudioManager._ad_paused = false, and calls on_closed.
	reset_ad_state.call(2000.0)
	AdManager._is_android_runtime = true
	AdManager._is_initialized = false # Prevent real loader call on desktop
	AdManager._levels_since_interstitial = 2
	AdManager._last_interstitial_time_sec = 1000.0
	var fake_fail_ad := _FakeInterstitialAd.new()
	AdManager._interstitial_load_cb.on_ad_loaded.call(fake_fail_ad)
	assert_true(absf(AdManager._interstitial_loaded_at_sec - 2000.0) < 0.001, "on_ad_loaded must record _interstitial_loaded_at_sec")
	closed_count[0] = 0
	AdManager.try_show_interstitial(6, func() -> void: closed_count[0] += 1)
	assert_eq(fake_fail_ad.show_calls, 1, "Android interstitial should invoke ad.show()")
	assert_true(AdManager._interstitial_showing, "_interstitial_showing must be true while ad is showing")
	assert_true(AudioManager._ad_paused, "AudioManager._ad_paused must be true while ad is showing")
	assert_eq(AdManager._levels_since_interstitial, 3, "Counter must NOT reset before on_ad_showed_full_screen_content")
	assert_true(absf(AdManager._last_interstitial_time_sec - 1000.0) < 0.001, "Cooldown must NOT reset before on_ad_showed_full_screen_content")
	assert_eq(closed_count[0], 0, "on_closed must wait until ad fails or dismisses")

	AdManager._interstitial_content_cb.on_ad_failed_to_show_full_screen_content.call(AdError.new(1, "test", "show_fail", null))
	assert_eq(AdManager._levels_since_interstitial, 3, "on_ad_failed_to_show must NOT reset _levels_since_interstitial")
	assert_true(absf(AdManager._last_interstitial_time_sec - 1000.0) < 0.001, "on_ad_failed_to_show must NOT reset _last_interstitial_time_sec")
	assert_true(not AudioManager._ad_paused, "on_ad_failed_to_show must release AudioManager._ad_paused")
	assert_true(not AdManager._interstitial_showing, "on_ad_failed_to_show must clear _interstitial_showing")
	assert_eq(fake_fail_ad.destroy_calls, 1, "on_ad_failed_to_show must destroy failed ad")
	assert_eq(closed_count[0], 1, "on_ad_failed_to_show must still call on_closed")

	# 5. on_ad_showed_full_screen_content -> resets counter & updates cooldown; dismiss cleans up & calls on_closed
	reset_ad_state.call(3000.0)
	AdManager._is_android_runtime = true
	AdManager._levels_since_interstitial = 2
	AdManager._last_interstitial_time_sec = 2000.0
	var fake_show_ad := _FakeInterstitialAd.new()
	AdManager._interstitial_load_cb.on_ad_loaded.call(fake_show_ad)
	closed_count[0] = 0
	AdManager.try_show_interstitial(7, func() -> void: closed_count[0] += 1)
	assert_eq(fake_show_ad.show_calls, 1, "Android interstitial should invoke ad.show()")
	AdManager._clock_override_sec = 3002.0
	AdManager._interstitial_content_cb.on_ad_showed_full_screen_content.call()
	assert_true(AdManager._interstitial_showed_current, "on_ad_showed must mark _interstitial_showed_current = true")
	assert_eq(AdManager._levels_since_interstitial, 0, "on_ad_showed must reset _levels_since_interstitial to 0")
	assert_true(absf(AdManager._last_interstitial_time_sec - 3002.0) < 0.001, "on_ad_showed must update _last_interstitial_time_sec")
	AdManager._interstitial_content_cb.on_ad_dismissed_full_screen_content.call()
	assert_true(not AdManager._interstitial_showing, "on_ad_dismissed must clear _interstitial_showing")
	assert_true(not AdManager._interstitial_showed_current, "on_ad_dismissed must clear _interstitial_showed_current")
	assert_true(not AudioManager._ad_paused, "on_ad_dismissed must release AudioManager._ad_paused")
	assert_eq(fake_show_ad.destroy_calls, 1, "on_ad_dismissed must destroy ad")
	assert_eq(closed_count[0], 1, "on_ad_dismissed must call on_closed")

	# 6. Preloaded ad expired (>= 3300s) -> destroy ad, do not show, do not reset counter/cooldown, call on_closed
	reset_ad_state.call(4000.0)
	AdManager._is_android_runtime = true
	AdManager._levels_since_interstitial = 2
	AdManager._last_interstitial_time_sec = 1000.0
	var fake_stale_ad := _FakeInterstitialAd.new()
	AdManager._interstitial_load_cb.on_ad_loaded.call(fake_stale_ad) # loaded at 4000.0
	AdManager._clock_override_sec = 4000.0 + AdManager.INTERSTITIAL_MAX_CACHE_AGE_SEC # 7300.0 (3300s age)
	closed_count[0] = 0
	AdManager.try_show_interstitial(9, func() -> void: closed_count[0] += 1)
	assert_eq(fake_stale_ad.show_calls, 0, "Expired cached ad must NOT call show()")
	assert_eq(fake_stale_ad.destroy_calls, 1, "Expired cached ad must be destroyed")
	assert_true(AdManager._interstitial_ad == null, "Expired cached ad reference must be cleared")
	assert_eq(AdManager._levels_since_interstitial, 3, "Expired cached ad must NOT reset _levels_since_interstitial")
	assert_true(absf(AdManager._last_interstitial_time_sec - 1000.0) < 0.001, "Expired cached ad must NOT reset _last_interstitial_time_sec")
	assert_eq(closed_count[0], 1, "Expired cached ad must still call on_closed")

	# 7. Rewarded Ad:
	#    (a) win_double_coins / lose_extra -> skips 1 interstitial without double-resetting cooldown on Next
	for gameplay_place: String in ["win_double_coins", "lose_extra"]:
		reset_ad_state.call(5000.0)
		AdManager._levels_since_interstitial = 2
		var reward_granted: Array[bool] = [false]
		AdManager._pending_reward_placement = gameplay_place
		AdManager._pending_reward_cb = func() -> void: reward_granted[0] = true
		AdManager._grant_pending_reward()
		assert_true(reward_granted[0], "Rewarded callback for %s must fire" % gameplay_place)
		assert_true(AdManager._watched_rewarded_this_level, "%s must set _watched_rewarded_this_level = true" % gameplay_place)
		assert_true(absf(AdManager._last_interstitial_time_sec - 5000.0) < 0.001, "%s must record reward time in _last_interstitial_time_sec" % gameplay_place)
		assert_eq(AdManager._levels_since_interstitial, 2, "%s must preserve accumulated _levels_since_interstitial" % gameplay_place)

		# Player clicks Next 15s later -> skips interstitial once, consumes flag, does NOT overwrite _last_interstitial_time_sec
		AdManager._clock_override_sec = 5015.0
		closed_count[0] = 0
		AdManager.try_show_interstitial(8, func() -> void: closed_count[0] += 1)
		assert_eq(closed_count[0], 1, "Post-rewarded try_show_interstitial must call on_closed")
		assert_true(not AdManager._watched_rewarded_this_level, "Post-rewarded try_show_interstitial must consume _watched_rewarded_this_level")
		assert_true(absf(AdManager._last_interstitial_time_sec - 5000.0) < 0.001, "Post-rewarded skip must NOT double-reset _last_interstitial_time_sec")
		assert_eq(AdManager._levels_since_interstitial, 2, "Post-rewarded skip must NOT wipe _levels_since_interstitial")

	#    (b) shop_free_coins -> does NOT clear accumulated _levels_since_interstitial or set _watched_rewarded_this_level
	reset_ad_state.call(6000.0)
	AdManager._levels_since_interstitial = 2
	AdManager._last_interstitial_time_sec = 5000.0
	var shop_rewarded: Array[bool] = [false]
	AdManager._pending_reward_placement = "shop_free_coins"
	AdManager._pending_reward_cb = func() -> void: shop_rewarded[0] = true
	AdManager._grant_pending_reward()
	assert_true(shop_rewarded[0], "shop_free_coins reward callback must fire")
	assert_eq(AdManager._levels_since_interstitial, 2, "shop_free_coins must NOT clear _levels_since_interstitial")
	assert_true(not AdManager._watched_rewarded_this_level, "shop_free_coins must NOT set _watched_rewarded_this_level")
	assert_true(absf(AdManager._last_interstitial_time_sec - 5000.0) < 0.001, "shop_free_coins must NOT alter _last_interstitial_time_sec")

	# Also verify mock/editor show_rewarded("shop_free_coins", ...) preserves counter and flag
	var shop_mock_rewarded: Array[bool] = [false]
	AdManager.show_rewarded("shop_free_coins", func() -> void: shop_mock_rewarded[0] = true)
	assert_true(shop_mock_rewarded[0], "Mock show_rewarded(shop_free_coins) must fire callback")
	assert_eq(AdManager._levels_since_interstitial, 2, "Mock shop_free_coins must NOT clear _levels_since_interstitial")
	assert_true(not AdManager._watched_rewarded_this_level, "Mock shop_free_coins must NOT set _watched_rewarded_this_level")

	# 8. Multi-mode: unlocked_level >= 4 combined with TIMED/BOSS/SKY_FALL stage 1 is eligible
	reset_ad_state.call(7000.0)
	SaveManager.data["unlocked_level"] = 4
	AdManager._levels_since_interstitial = 2
	AdManager._last_interstitial_time_sec = 6000.0
	var stage_1_effective: int = maxi(1, int(SaveManager.data.get("unlocked_level", 1)))
	assert_eq(stage_1_effective, 4, "Multi-mode stage 1 with unlocked_level=4 must compute effective_level=4")
	closed_count[0] = 0
	AdManager.try_show_interstitial(stage_1_effective, func() -> void: closed_count[0] += 1)
	assert_eq(closed_count[0], 1, "Multi-mode stage 1 with unlocked_level >= 4 must call on_closed")
	assert_eq(AdManager._levels_since_interstitial, 0, "Multi-mode stage 1 with unlocked_level >= 4 must be eligible and show interstitial")
	assert_true(absf(AdManager._last_interstitial_time_sec - 7000.0) < 0.001, "Multi-mode eligible interstitial must update _last_interstitial_time_sec")

	# 9. Re-entry guard when _interstitial_showing == true must NOT overwrite _pending_interstitial_cb
	reset_ad_state.call(8000.0)
	AdManager._is_android_runtime = true
	AdManager._levels_since_interstitial = 2
	AdManager._last_interstitial_time_sec = 7000.0
	var fake_reentry_ad := _FakeInterstitialAd.new()
	AdManager._interstitial_load_cb.on_ad_loaded.call(fake_reentry_ad)
	var first_cb_hits: Array[int] = [0]
	var second_cb_hits: Array[int] = [0]
	AdManager.try_show_interstitial(10, func() -> void: first_cb_hits[0] += 1)
	assert_true(AdManager._interstitial_showing, "First call must enter showing state")
	var saved_cb: Callable = AdManager._pending_interstitial_cb
	AdManager.try_show_interstitial(10, func() -> void: second_cb_hits[0] += 1)
	assert_true(AdManager._pending_interstitial_cb == saved_cb, "Re-entry call must NOT overwrite _pending_interstitial_cb")
	assert_eq(second_cb_hits[0], 0, "Re-entry call must NOT invoke second callback")
	assert_eq(fake_reentry_ad.show_calls, 1, "Re-entry call must NOT call show() again")
	AdManager._interstitial_content_cb.on_ad_dismissed_full_screen_content.call()
	assert_eq(first_cb_hits[0], 1, "Dismiss must fire the original _pending_interstitial_cb")
	assert_eq(second_cb_hits[0], 0, "Dismiss must never fire the ignored re-entry callback")

	# Restore AdManager, SaveManager, and AudioManager state cleanly
	SaveManager.data["remove_ads"] = orig_remove_ads
	SaveManager.data["unlocked_level"] = orig_unlocked_level
	AdManager._levels_since_interstitial = orig_levels_since
	AdManager._last_interstitial_time_sec = orig_last_time
	AdManager._watched_rewarded_this_level = orig_watched_rewarded
	AdManager._clock_override_sec = orig_clock_override
	AdManager._is_android_runtime = orig_is_android
	AdManager._is_initialized = orig_is_init
	AdManager._interstitial_ad = orig_interstitial_ad
	AdManager._interstitial_loading = orig_interstitial_loading
	AdManager._interstitial_showing = orig_interstitial_showing
	AdManager._interstitial_showed_current = orig_interstitial_showed_current
	AdManager._interstitial_loaded_at_sec = orig_interstitial_loaded_at
	AdManager._interstitial_retry_attempt = orig_interstitial_retry_attempt
	AdManager._interstitial_retry_pending = orig_interstitial_retry_pending
	AdManager._pending_interstitial_cb = orig_pending_interstitial_cb
	AdManager._pending_reward_cb = orig_pending_reward_cb
	AdManager._pending_reward_unavailable_cb = orig_pending_reward_unavail_cb
	AdManager._pending_reward_placement = orig_pending_reward_placement
	AdManager._earned_reward_flag = orig_earned_reward_flag
	AdManager._interstitial_content_cb = orig_content_cb
	AdManager._interstitial_load_cb = orig_load_cb
	AudioManager._ad_paused = orig_ad_paused
	AudioManager.apply_settings()


func _test_remove_ads_and_billing_state_machine() -> void:
	# Snapshot autoload state
	var orig_remove_ads: bool = bool(SaveManager.data.get("remove_ads", false))
	var orig_banner_visible: bool = AdManager._banner_visible
	var orig_ad_view: AdView = AdManager._ad_view
	var orig_interstitial_ad: InterstitialAd = AdManager._interstitial_ad
	var orig_interstitial_loading: bool = AdManager._interstitial_loading
	var orig_interstitial_retry_pending: bool = AdManager._interstitial_retry_pending
	var orig_interstitial_retry_attempt: int = AdManager._interstitial_retry_attempt
	var orig_load_cb: InterstitialAdLoadCallback = AdManager._interstitial_load_cb
	var orig_is_android_ad: bool = AdManager._is_android_runtime

	var orig_bm_client: Object = BillingManager._client
	var orig_bm_android: bool = BillingManager._is_android_runtime
	var orig_bm_mock: bool = BillingManager._is_mock_mode
	var orig_bm_ready: bool = BillingManager._store_ready
	var orig_bm_purchase_busy: bool = BillingManager._purchase_in_flight
	var orig_bm_restore_busy: bool = BillingManager._restore_in_flight
	var orig_bm_tokens: Dictionary = BillingManager._emitted_success_tokens.duplicate()
	var orig_bm_ack: Dictionary = BillingManager._pending_ack_tokens.duplicate()
	var orig_bm_prices: Dictionary = BillingManager._price_cache.duplicate()
	var orig_bm_release_override: int = BillingManager._is_release_override
	var orig_bm_last_sync_msec: int = BillingManager._last_sync_msec

	# 1. SaveManager helpers: persist & emit only on change
	SaveManager.data["remove_ads"] = false
	var ads_changed_events: Array[bool] = []
	var on_ads_changed := func(val: bool) -> void: ads_changed_events.append(val)
	EventBus.ads_removed_changed.connect(on_ads_changed)

	SaveManager.set_ads_removed(false)
	assert_eq(ads_changed_events.size(), 0, "set_ads_removed(false) when already false must not emit")
	SaveManager.set_ads_removed(true)
	assert_true(SaveManager.is_ads_removed(), "is_ads_removed() must return true after set_ads_removed(true)")
	assert_eq(ads_changed_events.size(), 1, "set_ads_removed(true) must emit ads_removed_changed once")
	assert_true(ads_changed_events[0], "Emitted value must be true")
	SaveManager.set_ads_removed(true)
	assert_eq(ads_changed_events.size(), 1, "Duplicate set_ads_removed(true) must not emit again")

	# Verify persistence across save/load
	SaveManager.data["remove_ads"] = false
	SaveManager.load_save()
	assert_true(SaveManager.is_ads_removed(), "remove_ads=true must persist across save/load")

	SaveManager.set_ads_removed(false)
	assert_true(not SaveManager.is_ads_removed(), "is_ads_removed() must return false after reset")
	EventBus.ads_removed_changed.disconnect(on_ads_changed)

	# 2. AdManager immediate teardown on remove_ads=true
	# (TestRunner invokes run_all inside SceneTree._initialize before autoload _ready() runs.)
	var had_ads_removed_conn: bool = EventBus.ads_removed_changed.is_connected(AdManager._on_ads_removed_changed)
	if not had_ads_removed_conn:
		EventBus.ads_removed_changed.connect(AdManager._on_ads_removed_changed)
	var banner_heights: Array[int] = []
	var on_banner_h := func(h: int) -> void: banner_heights.append(h)
	EventBus.banner_height_changed.connect(on_banner_h)

	var fake_banner := _FakeAdView.new()
	var fake_inter := _FakeInterstitialAd.new()
	AdManager._ad_view = fake_banner
	AdManager._banner_visible = true
	AdManager._interstitial_ad = fake_inter
	AdManager._interstitial_loading = true
	AdManager._interstitial_retry_pending = true
	AdManager._interstitial_retry_attempt = 3

	SaveManager.set_ads_removed(true)
	assert_eq(fake_banner.destroy_calls, 1, "AdManager must destroy active banner AdView on remove_ads")
	assert_true(AdManager._ad_view == null, "AdManager._ad_view must be null after teardown")
	assert_eq(fake_inter.destroy_calls, 1, "AdManager must destroy active interstitial on remove_ads")
	assert_true(AdManager._interstitial_ad == null, "AdManager._interstitial_ad must be null after teardown")
	assert_true(not AdManager._interstitial_loading, "_interstitial_loading must reset on remove_ads")
	assert_true(not AdManager._interstitial_retry_pending, "_interstitial_retry_pending must reset on remove_ads")
	assert_eq(AdManager._interstitial_retry_attempt, 0, "_interstitial_retry_attempt must reset on remove_ads")
	assert_eq(AdManager.get_banner_safe_height(), 0, "get_banner_safe_height() must be 0 when ads removed")
	assert_true(banner_heights.has(0), "banner_height_changed(0) must be emitted on remove_ads")
	EventBus.banner_height_changed.disconnect(on_banner_h)

	# 3. In-flight interstitial load race guard while is_ads_removed() == true
	if AdManager._interstitial_load_cb == null:
		AdManager._setup_callbacks()
	var race_ad := _FakeInterstitialAd.new()
	AdManager._interstitial_loading = true
	AdManager._interstitial_load_cb.on_ad_loaded.call(race_ad)
	assert_eq(race_ad.destroy_calls, 1, "In-flight loaded interstitial must be destroyed when remove_ads is active")
	assert_true(AdManager._interstitial_ad == null, "_interstitial_ad must remain null after race discard")
	assert_true(not AdManager._interstitial_loading, "_interstitial_loading must be false after race discard")

	# 4. Rewarded ads unaffected when remove_ads == true
	AdManager._is_android_runtime = false
	var rew_fired: Array[bool] = [false]
	AdManager.show_rewarded("shop_free_coins", func() -> void: rew_fired[0] = true)
	assert_true(rew_fired[0], "Rewarded ads must stay available when remove_ads is true")

	# 5. BillingManager state machine with injected fake client
	SaveManager.set_ads_removed(false)
	var fake_client := _FakeBillingClient.new()
	if BillingManager._client != null:
		BillingManager._disconnect_client_signals(BillingManager._client)
	BillingManager._client = fake_client
	BillingManager._is_android_runtime = true
	BillingManager._is_mock_mode = false
	BillingManager._store_ready = true
	BillingManager._purchase_in_flight = false
	BillingManager._restore_in_flight = false
	BillingManager._emitted_success_tokens.clear()
	BillingManager._pending_ack_tokens.clear()
	BillingManager._last_sync_msec = -1
	BillingManager._connect_client_signals(fake_client)

	var ok_hits: Array[String] = []
	var pending_hits: Array[String] = []
	var cancel_hits: Array[String] = []
	var fail_hits: Array[String] = []
	var restore_hits: Array[String] = []
	var on_ok := func(pid: String) -> void: ok_hits.append(pid)
	var on_pend := func(pid: String) -> void: pending_hits.append(pid)
	var on_cancel := func(pid: String) -> void: cancel_hits.append(pid)
	var on_fail := func(pid: String, reason: String) -> void: fail_hits.append(pid + ":" + reason)
	var on_restore := func(status: int, reason: String) -> void: restore_hits.append("%d:%s" % [status, reason])
	BillingManager.purchase_succeeded.connect(on_ok)
	BillingManager.purchase_pending.connect(on_pend)
	BillingManager.purchase_cancelled.connect(on_cancel)
	BillingManager.purchase_failed.connect(on_fail)
	BillingManager.restore_completed.connect(on_restore)

	# 5a. Product details v3.3.0 price parsing
	fake_client.query_product_details_response.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"product_details": [{
			"product_id": "remove_ads",
			"one_time_purchase_offer_details_list": [{"formatted_price": "$2.49"}]
		}]
	})
	assert_eq(BillingManager.get_formatted_price("remove_ads"), "$2.49", "Should parse formatted_price from v3.3.0 offer list")

	# 5b. PENDING does NOT grant remove_ads
	fake_client.on_purchase_updated.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": [{
			"product_ids": ["remove_ads"],
			"purchase_token": "tok_pending_1",
			"purchase_state": BillingClient.PurchaseState.PENDING,
			"is_acknowledged": false
		}]
	})
	assert_true(not SaveManager.is_ads_removed(), "PENDING purchase must NOT grant remove_ads")
	assert_eq(pending_hits.size(), 1, "PENDING purchase must emit purchase_pending")

	# 5c. CANCELLED & ERROR clear busy flag without granting
	BillingManager.purchase_remove_ads()
	assert_true(BillingManager.is_busy(), "purchase_remove_ads must set busy flag")
	fake_client.on_purchase_updated.emit({"response_code": BillingClient.BillingResponseCode.USER_CANCELED, "purchases": []})
	assert_true(not BillingManager.is_busy(), "USER_CANCELED must clear busy flag")
	assert_eq(cancel_hits.size(), 1, "USER_CANCELED must emit purchase_cancelled")
	assert_true(not SaveManager.is_ads_removed(), "USER_CANCELED must NOT grant remove_ads")

	BillingManager.purchase_remove_ads()
	fake_client.on_purchase_updated.emit({"response_code": BillingClient.BillingResponseCode.ERROR, "purchases": []})
	assert_true(not BillingManager.is_busy(), "ERROR must clear busy flag")
	assert_eq(fail_hits.size(), 1, "ERROR must emit purchase_failed")
	assert_true(not SaveManager.is_ads_removed(), "ERROR must NOT grant remove_ads")

	# 5d. PURCHASED (unacknowledged) -> grants remove_ads, acknowledges, emits once even on duplicate
	var purchased_payload: Dictionary = {
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": [{
			"product_ids": ["remove_ads"],
			"purchase_token": "tok_ok_1",
			"purchase_state": BillingClient.PurchaseState.PURCHASED,
			"is_acknowledged": false
		}]
	}
	fake_client.on_purchase_updated.emit(purchased_payload)
	fake_client.on_purchase_updated.emit(purchased_payload)
	assert_true(SaveManager.is_ads_removed(), "PURCHASED must grant remove_ads")
	assert_eq(fake_client.ack_tokens.size(), 1, "Unacknowledged PURCHASED must invoke acknowledge_purchase once while in-flight")
	assert_eq(fake_client.ack_tokens[0], "tok_ok_1", "Must acknowledge exact purchase token")
	assert_eq(ok_hits.size(), 1, "Duplicate callback for same token must emit purchase_succeeded only once")
	# Failed ack clears in-flight guard while keeping pending token for retry
	fake_client.acknowledge_purchase_response.emit({"response_code": BillingClient.BillingResponseCode.ERROR, "token": "tok_ok_1"})
	assert_true(BillingManager._pending_ack_tokens.has("tok_ok_1"), "Failed ack must retain token in _pending_ack_tokens")
	assert_true(not BillingManager._ack_in_flight_tokens.has("tok_ok_1"), "Failed ack must clear token from _ack_in_flight_tokens")
	fake_client.on_purchase_updated.emit(purchased_payload)
	assert_eq(fake_client.ack_tokens.size(), 2, "Retry after failed ack must invoke acknowledge_purchase again")
	fake_client.acknowledge_purchase_response.emit({"response_code": BillingClient.BillingResponseCode.OK, "token": "tok_ok_1"})
	assert_true(not BillingManager._pending_ack_tokens.has("tok_ok_1"), "OK ack must clear _pending_ack_tokens")
	assert_true(not BillingManager._ack_in_flight_tokens.has("tok_ok_1"), "OK ack must clear _ack_in_flight_tokens")

	# 5e. restore_purchases() with owned item -> grants remove_ads, emits RestoreResult.FOUND
	SaveManager.set_ads_removed(false)
	BillingManager.restore_purchases()
	assert_true(BillingManager.is_busy(), "restore_purchases must set busy flag")
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": [{
			"product_ids": ["remove_ads"],
			"purchase_token": "tok_restored_1",
			"purchase_state": BillingClient.PurchaseState.PURCHASED,
			"is_acknowledged": true
		}]
	})
	assert_true(not BillingManager.is_busy(), "query_purchases_response must clear busy flag")
	assert_true(SaveManager.is_ads_removed(), "Restore with owned item must grant remove_ads")
	assert_eq(restore_hits.size(), 1, "Restore must emit restore_completed")
	assert_eq(restore_hits[0], "%d:" % BillingManager.RestoreResult.FOUND, "Restore with owned item must emit FOUND")

	# 5f. restore_purchases() with empty list -> emits RestoreResult.EMPTY
	SaveManager.set_ads_removed(false)
	BillingManager.restore_purchases()
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": []
	})
	assert_eq(restore_hits.size(), 2, "Empty restore must emit restore_completed")
	assert_eq(restore_hits[1], "%d:" % BillingManager.RestoreResult.EMPTY, "Empty restore must emit EMPTY")

	# 5f2. restore_purchases() query error -> emits RestoreResult.ERROR:unavailable or ERROR:code_<n>
	SaveManager.set_ads_removed(false)
	BillingManager.restore_purchases()
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.SERVICE_UNAVAILABLE,
		"purchases": []
	})
	assert_true(not BillingManager.is_busy(), "Error restore must clear busy flag")
	assert_eq(restore_hits.size(), 3, "Error restore must emit restore_completed")
	assert_eq(restore_hits[2], "%d:unavailable" % BillingManager.RestoreResult.ERROR, "Service unavailable restore must emit ERROR:unavailable")

	BillingManager.restore_purchases()
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.ERROR,
		"purchases": []
	})
	assert_true(not BillingManager.is_busy(), "Generic error restore must clear busy flag")
	assert_eq(restore_hits.size(), 4, "Generic error restore must emit restore_completed")
	assert_eq(restore_hits[3], "%d:code_%d" % [BillingManager.RestoreResult.ERROR, BillingClient.BillingResponseCode.ERROR], "Generic error restore must emit ERROR:code_<n>")

	# 5f3. disconnect mid-restore -> resets flag and emits RestoreResult.ERROR:unavailable
	SaveManager.set_ads_removed(false)
	BillingManager.restore_purchases()
	assert_true(BillingManager.is_busy(), "restore_purchases must set busy flag before disconnect")
	fake_client.disconnected.emit()
	assert_true(not BillingManager.is_busy(), "Disconnect mid-restore must clear busy flag")
	assert_eq(restore_hits.size(), 5, "Disconnect mid-restore must emit restore_completed")
	assert_eq(restore_hits[4], "%d:unavailable" % BillingManager.RestoreResult.ERROR, "Disconnect mid-restore must emit ERROR:unavailable")

	# 5f4. silent auto-restore via sync_purchases_if_needed() -> guards, cooldown, and false->true FOUND only
	BillingManager._store_ready = true
	BillingManager._last_sync_msec = -1
	BillingManager._pending_ack_tokens.clear()
	SaveManager.set_ads_removed(false)
	var q_before: int = fake_client.query_purchases_calls
	BillingManager.sync_purchases_if_needed()
	assert_eq(fake_client.query_purchases_calls, q_before + 1, "sync_purchases_if_needed must invoke query_purchases")
	BillingManager.sync_purchases_if_needed()
	assert_eq(fake_client.query_purchases_calls, q_before + 1, "sync_purchases_if_needed must respect cooldown")
	BillingManager._last_sync_msec = -1
	BillingManager._purchase_in_flight = true
	BillingManager.sync_purchases_if_needed()
	assert_eq(fake_client.query_purchases_calls, q_before + 1, "sync_purchases_if_needed must skip while busy")
	BillingManager._purchase_in_flight = false
	SaveManager.set_ads_removed(true)
	BillingManager.sync_purchases_if_needed()
	assert_eq(fake_client.query_purchases_calls, q_before + 1, "sync_purchases_if_needed must skip when already owned and no pending ack")
	BillingManager._pending_ack_tokens["tok_pending_ack"] = true
	BillingManager.sync_purchases_if_needed()
	assert_eq(fake_client.query_purchases_calls, q_before + 2, "sync_purchases_if_needed must still sync when pending ack exists")
	BillingManager._pending_ack_tokens.clear()
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": [{
			"product_ids": ["remove_ads"],
			"purchase_token": "tok_already_owned_silent",
			"purchase_state": BillingClient.PurchaseState.PURCHASED,
			"is_acknowledged": true
		}]
	})
	assert_eq(restore_hits.size(), 5, "Silent query when already owned must NOT emit restore_completed")
	SaveManager.set_ads_removed(false)
	BillingManager._last_sync_msec = -1
	BillingManager._query_existing_purchases()
	assert_true(BillingManager._last_sync_msec >= 0, "_query_existing_purchases must stamp _last_sync_msec")
	var q_after_direct: int = fake_client.query_purchases_calls
	BillingManager.sync_purchases_if_needed()
	assert_eq(fake_client.query_purchases_calls, q_after_direct, "sync_purchases_if_needed must respect cooldown stamped by _query_existing_purchases")
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": []
	})
	assert_eq(restore_hits.size(), 5, "Silent empty query must NOT emit restore_completed")
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.NETWORK_ERROR,
		"purchases": []
	})
	assert_eq(restore_hits.size(), 5, "Silent error query must NOT emit restore_completed")
	fake_client.query_purchases_response.emit({
		"response_code": BillingClient.BillingResponseCode.OK,
		"purchases": [{
			"product_ids": ["remove_ads"],
			"purchase_token": "tok_silent_1",
			"purchase_state": BillingClient.PurchaseState.PURCHASED,
			"is_acknowledged": true
		}]
	})
	assert_true(SaveManager.is_ads_removed(), "Silent auto-restore must grant remove_ads")
	assert_eq(restore_hits.size(), 6, "Silent auto-restore transitioning false->true must emit restore_completed")
	assert_eq(restore_hits[5], "%d:" % BillingManager.RestoreResult.FOUND, "Silent auto-restore must emit FOUND")

	# 5g. Android release mode with missing singleton -> fails gracefully with unavailable
	BillingManager._disconnect_client_signals(fake_client)
	fake_client.free()
	BillingManager._client = null
	BillingManager._is_android_runtime = false
	BillingManager._is_mock_mode = false
	BillingManager._store_ready = false
	BillingManager._is_release_override = 1
	SaveManager.set_ads_removed(false)
	fail_hits.clear()
	BillingManager.purchase_remove_ads()
	assert_true(not SaveManager.is_ads_removed(), "Missing singleton on release must NOT grant free entitlement")
	assert_eq(fail_hits.size(), 1, "Missing singleton on release must emit purchase_failed")
	assert_eq(fail_hits[0], "remove_ads:unavailable", "Failure reason must be unavailable")

	BillingManager.purchase_succeeded.disconnect(on_ok)
	BillingManager.purchase_pending.disconnect(on_pend)
	BillingManager.purchase_cancelled.disconnect(on_cancel)
	BillingManager.purchase_failed.disconnect(on_fail)
	BillingManager.restore_completed.disconnect(on_restore)

	# Restore all autoload state cleanly
	BillingManager._client = orig_bm_client
	BillingManager._is_android_runtime = orig_bm_android
	BillingManager._is_mock_mode = orig_bm_mock
	BillingManager._store_ready = orig_bm_ready
	BillingManager._purchase_in_flight = orig_bm_purchase_busy
	BillingManager._restore_in_flight = orig_bm_restore_busy
	BillingManager._emitted_success_tokens = orig_bm_tokens
	BillingManager._pending_ack_tokens = orig_bm_ack
	BillingManager._price_cache = orig_bm_prices
	BillingManager._is_release_override = orig_bm_release_override
	BillingManager._last_sync_msec = orig_bm_last_sync_msec
	if BillingManager._client != null:
		BillingManager._connect_client_signals(BillingManager._client)

	AdManager._banner_visible = orig_banner_visible
	AdManager._ad_view = orig_ad_view
	AdManager._interstitial_ad = orig_interstitial_ad
	AdManager._interstitial_loading = orig_interstitial_loading
	AdManager._interstitial_retry_pending = orig_interstitial_retry_pending
	AdManager._interstitial_retry_attempt = orig_interstitial_retry_attempt
	AdManager._interstitial_load_cb = orig_load_cb
	AdManager._is_android_runtime = orig_is_android_ad
	SaveManager.data["remove_ads"] = orig_remove_ads
	if not had_ads_removed_conn and EventBus.ads_removed_changed.is_connected(AdManager._on_ads_removed_changed):
		EventBus.ads_removed_changed.disconnect(AdManager._on_ads_removed_changed)

func _test_ui_theme_texture_invariants() -> void:
	# 1. style_glossy_cta invariants (9-slice margins cover rounded corners, fit small buttons, opaque disabled)
	var btn := Button.new()
	UiTheme.style_glossy_cta(btn, Color("#D97706"), Color("#FDE047"))
	var sb_n: StyleBoxTexture = btn.get_theme_stylebox("normal") as StyleBoxTexture
	var sb_d: StyleBoxTexture = btn.get_theme_stylebox("disabled") as StyleBoxTexture
	assert_true(sb_n != null and sb_n.texture != null, "style_glossy_cta normal must be StyleBoxTexture")
	assert_true(sb_d != null and sb_d.texture != null, "style_glossy_cta disabled must be StyleBoxTexture")
	var tex_w: float = float(sb_n.texture.get_width())
	var tex_h: float = float(sb_n.texture.get_height())
	assert_true(sb_n.texture_margin_left >= 26.0 and sb_n.texture_margin_right >= 26.0, "glossy CTA horizontal margins must cover outer corner radius (26)")
	assert_true(sb_n.texture_margin_top >= 26.0 and sb_n.texture_margin_bottom >= 26.0, "glossy CTA vertical margins must cover outer corner radius (26)")
	assert_true(sb_n.texture_margin_top + sb_n.texture_margin_bottom < tex_h, "glossy CTA top+bottom margins must be < tex_h")
	assert_true(sb_n.texture_margin_top + sb_n.texture_margin_bottom < 78.0, "glossy CTA top+bottom margins must be < 78px for compact buttons (s=0.85)")
	assert_true(sb_n.texture_margin_left + sb_n.texture_margin_right < tex_w, "glossy CTA left+right margins must be < tex_w")
	assert_true(sb_n.texture_margin_left + sb_n.texture_margin_right < 96.0, "glossy CTA left+right margins must be < 96px for close_btn")
	assert_true(is_equal_approx(sb_d.modulate_color.a, 1.0), "glossy CTA disabled modulate alpha must be 1.0")
	btn.free()

	# 2. style_progress_bar invariants (cap margins >= cap radius 18px on H=36)
	var bar := ProgressBar.new()
	UiTheme.style_progress_bar(bar, Color("#F59E0B"))
	var sb_fill: StyleBoxTexture = bar.get_theme_stylebox("fill") as StyleBoxTexture
	assert_true(sb_fill != null and sb_fill.texture != null, "style_progress_bar fill must be StyleBoxTexture")
	var bar_rad: float = float(sb_fill.texture.get_height()) * 0.5
	assert_true(sb_fill.texture_margin_left >= bar_rad, "progress bar margin_left must be >= cap radius")
	assert_true(sb_fill.texture_margin_right >= bar_rad, "progress bar margin_right must be >= cap radius")
	bar.free()

	# 3. make_play_orb_style invariants (margins cover corner radius without exceeding texture size)
	var orb_sb: StyleBoxTexture = UiTheme.make_play_orb_style(false, 19)
	assert_true(orb_sb.texture != null, "make_play_orb_style must have texture")
	var orb_sz: float = float(orb_sb.texture.get_width())
	assert_true(orb_sb.texture_margin_left >= 24.0 and orb_sb.texture_margin_right >= 24.0, "play orb margins must cover corner radius")
	assert_true(orb_sb.texture_margin_left + orb_sb.texture_margin_right < orb_sz, "play orb horizontal margins must be < texture width")
	assert_true(orb_sb.texture_margin_top + orb_sb.texture_margin_bottom < orb_sz, "play orb vertical margins must be < texture height")
