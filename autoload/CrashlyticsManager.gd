extends Node

## Firebase Crashlytics wrapper for Android Google Play releases (GodotX Firebase / Android Plugin v2).
## Automatically logs gameplay breadcrumbs, custom keys (mode, level, RAM), and non-fatal errors.
## Safe no-op with console logging in PC Editor / Debug runs.

var _plugin: Object = null
var _enabled: bool = false

func _ready() -> void:
	for singleton_name: String in ["GodotXFirebaseCrashlytics", "FirebaseCrashlytics"]:
		if Engine.has_singleton(singleton_name):
			_plugin = Engine.get_singleton(singleton_name)
			_enabled = true
			break
	set_custom_key("app_version", str(ProjectSettings.get_setting("application/config/version", "1.0.0")))
	set_custom_key("device_locale", OS.get_locale_language())
	log_breadcrumb("app_started")

func log_breadcrumb(message: String) -> void:
	if _enabled and _plugin != null and _plugin.has_method("log"):
		_plugin.call("log", message)
	elif OS.is_debug_build():
		print("[Crashlytics] ", message)

func set_custom_key(key: String, value: String) -> void:
	if _enabled and _plugin != null and _plugin.has_method("setCustomKey"):
		_plugin.call("setCustomKey", key, value)

func record_non_fatal(tag: String, detail: String) -> void:
	var mem_mb: float = float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	set_custom_key("static_memory_mb", "%.1f" % mem_mb)
	log_breadcrumb("NON_FATAL [%s]: %s" % [tag, detail])
	if _enabled and _plugin != null and _plugin.has_method("recordException"):
		_plugin.call("recordException", tag, detail)
	else:
		push_warning("[Crashlytics Non-Fatal] %s: %s" % [tag, detail])

func set_gameplay_context(mode: String, stage_id: int) -> void:
	set_custom_key("game_mode", mode)
	set_custom_key("stage_id", str(stage_id))
	log_breadcrumb("enter_stage mode=%s stage=%d" % [mode, stage_id])

func force_test_crash() -> void:
	if not OS.is_debug_build():
		return
	if _enabled and _plugin != null and _plugin.has_method("crash"):
		_plugin.call("crash")
	else:
		print("[Crashlytics] Test crash simulated (Android plugin not attached on PC).")
