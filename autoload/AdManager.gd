extends Node

## Quản lý Google AdMob 3 định dạng (Banner, Interstitial, Rewarded) qua Poing Studios Plugin.
## Tích hợp bộ quy tắc chống làm phiền: ân hạn 3 màn đầu, giãn cách 2-3 màn & >= 120s,
## bỏ qua Interstitial nếu người chơi vừa xem Rewarded Ad, và chế độ giả lập trên PC Editor.

# ID thử nghiệm chính thức của Google AdMob (THAY BẰNG ID THẬT TRƯỚC KHI XUẤT BẢN PRODUCTION)
const ANDROID_BANNER_TEST_ID: String = "ca-app-pub-3940256099942544/9214589741"
const ANDROID_INTERSTITIAL_TEST_ID: String = "ca-app-pub-3940256099942544/1033173712"
const ANDROID_REWARDED_TEST_ID: String = "ca-app-pub-3940256099942544/5224354917"

const MIN_LEVEL_FOR_INTERSTITIAL: int = 4
const INTERSTITIAL_EVERY_N_LEVELS: int = 3
const INTERSTITIAL_COOLDOWN_SEC: float = 120.0
const BANNER_SAFE_HEIGHT_PX: int = 132

var _levels_since_interstitial: int = 0
var _last_interstitial_time_sec: float = -999.0
var _watched_rewarded_this_level: bool = false
var _banner_visible: bool = false
var _admob_plugin: Object = null

func _ready() -> void:
	if Engine.has_singleton("PoingGodotAdMob"):
		_admob_plugin = Engine.get_singleton("PoingGodotAdMob")
		# Khi cài Poing Studios AdMob Plugin v2, gọi initialize() + UMP consent tại đây.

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

func hide_banner() -> void:
	_banner_visible = false
	EventBus.banner_height_changed.emit(0)

func on_level_started() -> void:
	_watched_rewarded_this_level = false

func try_show_interstitial(current_level: int, on_closed: Callable) -> void:
	if is_ads_removed():
		on_closed.call()
		return
	if current_level < MIN_LEVEL_FOR_INTERSTITIAL:
		on_closed.call()
		return
	if _watched_rewarded_this_level:
		# Tôn trọng người chơi vừa xem quảng cáo thưởng: bỏ qua Interstitial
		reset_interstitial_timer()
		on_closed.call()
		return

	_levels_since_interstitial += 1
	var now_sec: float = Time.get_ticks_msec() / 1000.0
	var cooldown_ok: bool = (now_sec - _last_interstitial_time_sec) >= INTERSTITIAL_COOLDOWN_SEC
	if _levels_since_interstitial >= INTERSTITIAL_EVERY_N_LEVELS and cooldown_ok:
		_levels_since_interstitial = 0
		_last_interstitial_time_sec = now_sec
		# Chế độ PC Editor giả lập hoàn tất ngay; trên Android thật gọi plugin Interstitial
		on_closed.call()
	else:
		on_closed.call()

func reset_interstitial_timer() -> void:
	_last_interstitial_time_sec = Time.get_ticks_msec() / 1000.0
	_levels_since_interstitial = 0

func is_rewarded_ready() -> bool:
	return true

func show_rewarded(placement: String, on_rewarded: Callable) -> void:
	_watched_rewarded_this_level = true
	reset_interstitial_timer()
	print("[AdManager] Rewarded ad completed (mock/test) at placement: ", placement)
	on_rewarded.call()
