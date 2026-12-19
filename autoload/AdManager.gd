extends Node

## Quản lý Google AdMob 3 định dạng (Banner, Interstitial, Rewarded) qua Poing Studios Plugin v5.
## Tích hợp bộ quy tắc chống làm phiền: ân hạn 3 màn đầu, giãn cách 2-3 màn & >= 120s,
## bỏ qua Interstitial nếu người chơi vừa xem Rewarded Ad, và chế độ giả lập trên PC Editor.

signal rewarded_unavailable(placement: String)

# ID Google AdMob Production chính thức cho SkyPop: Cloud Islands (Android)
const ANDROID_APP_ID: String = "ca-app-pub-5728924803347821~1491904316"
const ANDROID_BANNER_ID: String = "ca-app-pub-5728924803347821/6253276400"
const ANDROID_INTERSTITIAL_ID: String = "ca-app-pub-5728924803347821/4712129875"
const ANDROID_REWARDED_ID: String = "ca-app-pub-5728924803347821/1939073983"

# Google AdMob Official Android Test IDs (used automatically in debug builds)
const TEST_ANDROID_BANNER_ID: String = "ca-app-pub-3940256099942544/6300978111"
const TEST_ANDROID_INTERSTITIAL_ID: String = "ca-app-pub-3940256099942544/1033173712"
const TEST_ANDROID_REWARDED_ID: String = "ca-app-pub-3940256099942544/5224354917"

const MIN_LEVEL_FOR_INTERSTITIAL: int = 4
const INTERSTITIAL_EVERY_N_LEVELS: int = 3
const INTERSTITIAL_COOLDOWN_SEC: float = 120.0
const INTERSTITIAL_MAX_CACHE_AGE_SEC: float = 3300.0
const BANNER_SAFE_HEIGHT_PX: int = 132

var _levels_since_interstitial: int = 0
var _last_interstitial_time_sec: float = -999.0
var _watched_rewarded_this_level: bool = false
var _banner_visible: bool = false
var _clock_override_sec: float = -1.0

var _is_android_runtime: bool = false
var _is_initialized: bool = false

# Poing AdMob v5 objects
var _init_listener: OnInitializationCompleteListener = null
var _ad_view: AdView = null
var _banner_listener: AdListener = null

var _interstitial_ad: InterstitialAd = null
var _interstitial_load_cb: InterstitialAdLoadCallback = null
var _interstitial_content_cb: FullScreenContentCallback = null
var _interstitial_loading: bool = false
var _interstitial_showing: bool = false
var _interstitial_showed_current: bool = false
var _interstitial_loaded_at_sec: float = -999.0
var _interstitial_retry_attempt: int = 0
var _interstitial_retry_pending: bool = false
var _pending_interstitial_cb: Callable = Callable()

var _rewarded_ad: RewardedAd = null
var _rewarded_load_cb: RewardedAdLoadCallback = null
var _rewarded_content_cb: FullScreenContentCallback = null
var _reward_listener: OnUserEarnedRewardListener = null
var _rewarded_loading: bool = false
var _earned_reward_flag: bool = false
var _pending_reward_cb: Callable = Callable()
var _pending_reward_unavailable_cb: Callable = Callable()
var _pending_reward_placement: String = ""

func _get_banner_unit_id() -> String:
	return TEST_ANDROID_BANNER_ID if OS.is_debug_build() else ANDROID_BANNER_ID

func _get_interstitial_unit_id() -> String:
	return TEST_ANDROID_INTERSTITIAL_ID if OS.is_debug_build() else ANDROID_INTERSTITIAL_ID

func _get_rewarded_unit_id() -> String:
	return TEST_ANDROID_REWARDED_ID if OS.is_debug_build() else ANDROID_REWARDED_ID


func _get_now_sec() -> float:
	if _clock_override_sec >= 0.0:
		return _clock_override_sec
	return Time.get_ticks_msec() / 1000.0


func _is_gameplay_reward_placement(placement: String) -> bool:
	return placement == "win_double_coins" or placement == "lose_extra" or placement.begins_with("booster_refill")


func _ready() -> void:
	if not EventBus.ads_removed_changed.is_connected(_on_ads_removed_changed):
		EventBus.ads_removed_changed.connect(_on_ads_removed_changed)
	_is_android_runtime = (OS.get_name() == "Android") and Engine.has_singleton("PoingGodotAdMob")
	if not _is_android_runtime:
		print("[AdManager] Running in mock/editor mode (Android AdMob Production IDs ready).")
		return

	_setup_callbacks()
	_init_listener = OnInitializationCompleteListener.new()
	_init_listener.on_initialization_complete = _on_mobile_ads_initialized
	MobileAds.initialize(_init_listener)


func _exit_tree() -> void:
	if has_node("/root/EventBus") and EventBus.ads_removed_changed.is_connected(_on_ads_removed_changed):
		EventBus.ads_removed_changed.disconnect(_on_ads_removed_changed)
	if has_node("/root/AudioManager"):
		AudioManager.set_ad_audio_paused(false)
	_destroy_interstitial()
	_destroy_rewarded()
	if _ad_view != null:
		_ad_view.destroy()
		_ad_view = null
	_interstitial_loading = false
	_interstitial_showing = false
	_interstitial_showed_current = false
	_interstitial_retry_pending = false
	_pending_interstitial_cb = Callable()
	_pending_reward_cb = Callable()
	_pending_reward_unavailable_cb = Callable()
	_pending_reward_placement = ""
	_earned_reward_flag = false


func _setup_callbacks() -> void:
	_banner_listener = AdListener.new()
	_banner_listener.on_ad_loaded = func() -> void:
		print("[AdManager] Banner loaded.")
		if is_ads_removed():
			if _ad_view != null:
				_ad_view.hide()
				_ad_view.destroy()
				_ad_view = null
			return
		if not _banner_visible and _ad_view != null:
			_ad_view.hide()
	_banner_listener.on_ad_failed_to_load = func(err: LoadAdError) -> void:
		print("[AdManager] Banner failed to load: ", err.message)

	_interstitial_load_cb = InterstitialAdLoadCallback.new()
	_interstitial_load_cb.on_ad_loaded = func(ad: InterstitialAd) -> void:
		_interstitial_loading = false
		if is_ads_removed():
			if ad != null:
				ad.destroy()
			_interstitial_ad = null
			_interstitial_loaded_at_sec = -999.0
			print("[AdManager] Interstitial discarded on load (remove_ads active).")
			return
		_interstitial_retry_attempt = 0
		_interstitial_loaded_at_sec = _get_now_sec()
		_interstitial_ad = ad
		_interstitial_ad.full_screen_content_callback = _interstitial_content_cb
		print("[AdManager] Interstitial loaded.")
	_interstitial_load_cb.on_ad_failed_to_load = func(err: LoadAdError) -> void:
		_interstitial_loading = false
		_interstitial_ad = null
		_interstitial_loaded_at_sec = -999.0
		var err_code: int = err.code if err != null else -1
		var err_domain: String = err.domain if err != null else ""
		var err_msg: String = err.message if err != null else "unknown"
		print("[AdManager] Interstitial failed to load: code=%d domain=%s message=%s unit_id=%s debug=%s" % [
			err_code, err_domain, err_msg, _get_interstitial_unit_id(), str(OS.is_debug_build())
		])
		_schedule_retry_interstitial()

	_interstitial_content_cb = FullScreenContentCallback.new()
	_interstitial_content_cb.on_ad_showed_full_screen_content = func() -> void:
		_interstitial_showed_current = true
		_levels_since_interstitial = 0
		_last_interstitial_time_sec = _get_now_sec()
		print("[AdManager] Interstitial showed full screen content.")
	_interstitial_content_cb.on_ad_dismissed_full_screen_content = func() -> void:
		if not _interstitial_showed_current:
			_levels_since_interstitial = 0
			_last_interstitial_time_sec = _get_now_sec()
		_interstitial_showing = false
		_interstitial_showed_current = false
		AudioManager.set_ad_audio_paused(false)
		_destroy_interstitial()
		_load_interstitial()
		_flush_interstitial_callback()
	_interstitial_content_cb.on_ad_failed_to_show_full_screen_content = func(err: AdError) -> void:
		var err_code: int = err.code if err != null else -1
		var err_domain: String = err.domain if err != null else ""
		var err_msg: String = err.message if err != null else "unknown"
		print("[AdManager] Interstitial failed to show: code=%d domain=%s message=%s" % [
			err_code, err_domain, err_msg
		])
		_interstitial_showing = false
		_interstitial_showed_current = false
		AudioManager.set_ad_audio_paused(false)
		_destroy_interstitial()
		_load_interstitial()
		_flush_interstitial_callback()

	_reward_listener = OnUserEarnedRewardListener.new()
	_reward_listener.on_user_earned_reward = func(item: RewardedItem) -> void:
		print("[AdManager] User earned reward: %d %s" % [item.amount, item.type])
		_earned_reward_flag = true
		_grant_pending_reward()

	_rewarded_load_cb = RewardedAdLoadCallback.new()
	_rewarded_load_cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_rewarded_loading = false
		_rewarded_ad = ad
		_rewarded_ad.full_screen_content_callback = _rewarded_content_cb
		print("[AdManager] Rewarded loaded.")
	_rewarded_load_cb.on_ad_failed_to_load = func(err: LoadAdError) -> void:
		_rewarded_loading = false
		_rewarded_ad = null
		print("[AdManager] Rewarded failed to load: ", err.message)
		_schedule_retry_rewarded()

	_rewarded_content_cb = FullScreenContentCallback.new()
	_rewarded_content_cb.on_ad_dismissed_full_screen_content = func() -> void:
		print("[AdManager] Rewarded ad dismissed (earned=%s)." % str(_earned_reward_flag))
		AudioManager.set_ad_audio_paused(false)
		if _earned_reward_flag:
			_grant_pending_reward()
		var old_ad: RewardedAd = _rewarded_ad
		_rewarded_ad = null
		_load_rewarded()
		# Delay destroying old_ad and clearing _pending_reward_cb so late on_user_earned_reward
		# callbacks arriving after dismiss on Android still fire and grant the reward.
		var tree: SceneTree = get_tree()
		if tree == null:
			if old_ad != null:
				old_ad.destroy()
			return
		var cb_snapshot: Callable = _pending_reward_cb
		tree.create_timer(0.6).timeout.connect(func() -> void:
			if old_ad != null:
				old_ad.destroy()
			if cb_snapshot.is_valid() and _pending_reward_cb == cb_snapshot:
				var unavail_cb := _pending_reward_unavailable_cb
				_pending_reward_cb = Callable()
				_pending_reward_unavailable_cb = Callable()
				_pending_reward_placement = ""
				_earned_reward_flag = false
				if unavail_cb.is_valid():
					unavail_cb.call()
		)
	_rewarded_content_cb.on_ad_failed_to_show_full_screen_content = func(err: AdError) -> void:
		print("[AdManager] Rewarded failed to show: ", err.message)
		AudioManager.set_ad_audio_paused(false)
		_earned_reward_flag = false
		_destroy_rewarded()
		_load_rewarded()
		_pending_reward_cb = Callable()
		var unavail_cb := _pending_reward_unavailable_cb
		var place := _pending_reward_placement
		_pending_reward_unavailable_cb = Callable()
		_pending_reward_placement = ""
		rewarded_unavailable.emit(place)
		if unavail_cb.is_valid():
			unavail_cb.call()


func _on_mobile_ads_initialized(_status: InitializationStatus) -> void:
	_is_initialized = true
	print("[AdManager] MobileAds initialized with App ID: ", ANDROID_APP_ID)
	_load_interstitial()
	_load_rewarded()
	if _banner_visible and not is_ads_removed():
		_ensure_and_show_banner()


func _ensure_and_show_banner() -> void:
	if not _is_android_runtime or not _is_initialized or is_ads_removed():
		return
	if _ad_view == null:
		var ad_size := AdSize.get_current_orientation_anchored_adaptive_banner_ad_size(AdSize.FULL_WIDTH)
		_ad_view = AdView.new(_get_banner_unit_id(), ad_size, AdPosition.BOTTOM)
		_ad_view.ad_listener = _banner_listener
		_ad_view.load_ad(AdRequest.new())
	else:
		_ad_view.show()


func _load_interstitial() -> void:
	if not _is_android_runtime or not _is_initialized or is_ads_removed():
		return
	if _interstitial_ad != null or _interstitial_loading:
		return
	if not Engine.has_singleton("PoingGodotAdMobInterstitialAd"):
		print("[AdManager] Interstitial load skipped: PoingGodotAdMobInterstitialAd singleton missing.")
		return
	_interstitial_loading = true
	InterstitialAdLoader.new().load(_get_interstitial_unit_id(), AdRequest.new(), _interstitial_load_cb)


func _destroy_interstitial() -> void:
	if _interstitial_ad != null:
		_interstitial_ad.destroy()
		_interstitial_ad = null
	_interstitial_loaded_at_sec = -999.0


func _flush_interstitial_callback() -> void:
	var cb := _pending_interstitial_cb
	_pending_interstitial_cb = Callable()
	if cb.is_valid():
		cb.call()


func _load_rewarded() -> void:
	if not _is_android_runtime or not _is_initialized:
		return
	if _rewarded_ad != null or _rewarded_loading:
		return
	_rewarded_loading = true
	RewardedAdLoader.new().load(_get_rewarded_unit_id(), AdRequest.new(), _rewarded_load_cb)


func _destroy_rewarded() -> void:
	if _rewarded_ad != null:
		_rewarded_ad.destroy()
		_rewarded_ad = null


func _grant_pending_reward() -> void:
	if not _pending_reward_cb.is_valid():
		return
	var placement: String = _pending_reward_placement
	if _is_gameplay_reward_placement(placement):
		_watched_rewarded_this_level = true
		_last_interstitial_time_sec = _get_now_sec()
	var cb := _pending_reward_cb
	_pending_reward_cb = Callable()
	_pending_reward_unavailable_cb = Callable()
	_pending_reward_placement = ""
	_earned_reward_flag = false
	print("[AdManager] Granting rewarded callback (placement=%s)." % placement)
	cb.call()


func _schedule_retry_rewarded() -> void:
	if not _is_android_runtime or not _is_initialized:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	tree.create_timer(5.0).timeout.connect(func() -> void:
		_load_rewarded()
	)


func _schedule_retry_interstitial() -> void:
	if not _is_android_runtime or not _is_initialized or is_ads_removed():
		return
	if _interstitial_retry_pending:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var delay_sec: float = minf(8.0 * pow(2.0, float(_interstitial_retry_attempt)), 60.0)
	_interstitial_retry_attempt = mini(_interstitial_retry_attempt + 1, 10)
	_interstitial_retry_pending = true
	print("[AdManager] Scheduling interstitial retry #%d in %.0fs." % [_interstitial_retry_attempt, delay_sec])
	tree.create_timer(delay_sec).timeout.connect(func() -> void:
		_interstitial_retry_pending = false
		_load_interstitial()
	)


func _on_ads_removed_changed(removed: bool) -> void:
	if removed:
		apply_ads_removed()


func apply_ads_removed() -> void:
	hide_banner()
	if _ad_view != null:
		_ad_view.destroy()
		_ad_view = null
	_destroy_interstitial()
	_interstitial_loading = false
	_interstitial_retry_pending = false
	_interstitial_retry_attempt = 0
	EventBus.banner_height_changed.emit(0)
	print("[AdManager] Applied remove_ads: banner and interstitial torn down.")


func is_ads_removed() -> bool:
	return bool(SaveManager.data.get("remove_ads", false))


func get_banner_safe_height() -> int:
	return BANNER_SAFE_HEIGHT_PX if (_banner_visible and not is_ads_removed()) else 0


func show_banner() -> void:
	if is_ads_removed():
		hide_banner()
		return
	_banner_visible = true
	EventBus.banner_height_changed.emit(BANNER_SAFE_HEIGHT_PX)
	_ensure_and_show_banner()


func hide_banner() -> void:
	_banner_visible = false
	EventBus.banner_height_changed.emit(0)
	if _ad_view != null:
		_ad_view.hide()


func on_level_started() -> void:
	_watched_rewarded_this_level = false


func try_show_interstitial(current_level: int, on_closed: Callable) -> void:
	if _interstitial_showing:
		print("[AdManager] WARNING: Interstitial skipped (reason=showing, level=%d)." % current_level)
		return
	if is_ads_removed():
		print("[AdManager] Interstitial skipped (reason=remove_ads, level=%d)." % current_level)
		if on_closed.is_valid():
			on_closed.call()
		return
	if current_level < MIN_LEVEL_FOR_INTERSTITIAL:
		print("[AdManager] Interstitial skipped (reason=grace_level, level=%d < %d)." % [current_level, MIN_LEVEL_FOR_INTERSTITIAL])
		if on_closed.is_valid():
			on_closed.call()
		return
	if _watched_rewarded_this_level:
		# Tôn trọng người chơi vừa xem quảng cáo thưởng: tiêu thụ cờ & bỏ qua Interstitial lần này
		_watched_rewarded_this_level = false
		print("[AdManager] Interstitial skipped (reason=watched_rewarded, level=%d)." % current_level)
		if on_closed.is_valid():
			on_closed.call()
		return

	_levels_since_interstitial += 1
	var now_sec: float = _get_now_sec()
	var elapsed_sec: float = now_sec - _last_interstitial_time_sec
	if _levels_since_interstitial < INTERSTITIAL_EVERY_N_LEVELS:
		print("[AdManager] Interstitial skipped (reason=wait_levels, levels=%d/%d, level=%d)." % [
			_levels_since_interstitial, INTERSTITIAL_EVERY_N_LEVELS, current_level
		])
		if on_closed.is_valid():
			on_closed.call()
		return
	if elapsed_sec < INTERSTITIAL_COOLDOWN_SEC:
		print("[AdManager] Interstitial skipped (reason=wait_cooldown, elapsed=%.1fs/%.0fs, levels=%d, level=%d)." % [
			elapsed_sec, INTERSTITIAL_COOLDOWN_SEC, _levels_since_interstitial, current_level
		])
		if on_closed.is_valid():
			on_closed.call()
		return

	if not _is_android_runtime:
		print("[AdManager] Interstitial shown (mock/editor) (reason=mock_editor, level=%d, levels=%d, elapsed=%.1fs)." % [
			current_level, _levels_since_interstitial, elapsed_sec
		])
		_levels_since_interstitial = 0
		_last_interstitial_time_sec = now_sec
		if on_closed.is_valid():
			on_closed.call()
		return

	if _interstitial_ad == null:
		print("[AdManager] Interstitial skipped (reason=not_ready, level=%d, loading=%s)." % [
			current_level, str(_interstitial_loading)
		])
		_load_interstitial()
		if on_closed.is_valid():
			on_closed.call()
		return

	var cache_age_sec: float = now_sec - _interstitial_loaded_at_sec
	if cache_age_sec >= INTERSTITIAL_MAX_CACHE_AGE_SEC:
		print("[AdManager] Interstitial skipped (reason=expired_cache, age=%.1fs/%.0fs, level=%d)." % [
			cache_age_sec, INTERSTITIAL_MAX_CACHE_AGE_SEC, current_level
		])
		_destroy_interstitial()
		_load_interstitial()
		if on_closed.is_valid():
			on_closed.call()
		return

	print("[AdManager] Showing Android Interstitial (level=%d, levels=%d, elapsed=%.1fs, cache_age=%.1fs)." % [
		current_level, _levels_since_interstitial, elapsed_sec, cache_age_sec
	])
	_interstitial_showing = true
	_interstitial_showed_current = false
	_pending_interstitial_cb = on_closed
	AudioManager.set_ad_audio_paused(true)
	_interstitial_ad.show()


func reset_interstitial_timer() -> void:
	_last_interstitial_time_sec = _get_now_sec()
	_levels_since_interstitial = 0


func is_rewarded_ready() -> bool:
	if _is_android_runtime:
		return _rewarded_ad != null
	return true


func show_rewarded(placement: String, on_rewarded: Callable, on_unavailable: Callable = Callable()) -> void:
	if _is_android_runtime:
		if _rewarded_ad != null:
			_earned_reward_flag = false
			_pending_reward_cb = on_rewarded
			_pending_reward_unavailable_cb = on_unavailable
			_pending_reward_placement = placement
			print("[AdManager] Showing Android Rewarded ad at placement: ", placement)
			AudioManager.set_ad_audio_paused(true)
			_rewarded_ad.show(_reward_listener)
			return
		_load_rewarded()
		print("[AdManager] Rewarded ad not ready yet at placement: ", placement)
		EventBus.sfx_requested.emit("ui_click", 0.75)
		rewarded_unavailable.emit(placement)
		if on_unavailable.is_valid():
			on_unavailable.call()
		return

	if _is_gameplay_reward_placement(placement):
		_watched_rewarded_this_level = true
		_last_interstitial_time_sec = _get_now_sec()
	print("[AdManager] Rewarded ad completed (mock/editor) at placement: ", placement)
	if on_rewarded.is_valid():
		on_rewarded.call()
