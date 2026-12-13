extends Node

const SFX_POOL_SIZE: int = 8
const MIN_PITCH_SCALE: float = 0.5
const MAX_PITCH_SCALE: float = 2.0

var _sfx_bank: Dictionary[String, AudioStreamWAV] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_steal_index: int = 0
var _sfx_last_play_ms: Dictionary[String, int] = {}
var _bgm_stream: AudioStreamWAV = null
var _bgm_player: AudioStreamPlayer = null
var _app_paused: bool = false
var _app_unfocused: bool = false
var _ad_paused: bool = false
var _is_dummy_audio: bool = false

func _ready() -> void:
	_is_dummy_audio = (AudioServer.get_driver_name() == "Dummy")
	_sfx_bank = ProceduralAudioSynth.generate_sfx_bank()
	for _i: int in range(SFX_POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"BGM"
	add_child(_bgm_player)
	EventBus.settings_changed.connect(apply_settings)
	EventBus.sfx_requested.connect(play_sfx)
	EventBus.vibrate_requested.connect(vibrate)
	_apply_settings_internal(false)

func ensure_bgm_ready() -> void:
	if _bgm_stream != null:
		return
	_bgm_stream = ProceduralAudioSynth.generate_bgm_loop()
	if _bgm_player != null:
		_bgm_player.stream = _bgm_stream
	apply_settings()

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_app_paused = true
			if _bgm_player != null:
				_bgm_player.stream_paused = true
			_stop_all_sfx()
		NOTIFICATION_APPLICATION_RESUMED:
			_app_paused = false
			apply_settings()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_app_unfocused = true
			if _bgm_player != null:
				_bgm_player.stream_paused = true
			_stop_all_sfx()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_app_unfocused = false
			apply_settings()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_stop_all_audio()

func _exit_tree() -> void:
	_stop_all_audio()
	if _bgm_player != null:
		_bgm_player.stream_paused = false
		_bgm_player.stop()
		_bgm_player.stream = null
	for p: AudioStreamPlayer in _sfx_players:
		if p != null:
			p.stream_paused = false
			p.stop()
			p.stream = null
	_bgm_stream = null
	_sfx_bank.clear()
	_sfx_last_play_ms.clear()

func set_ad_audio_paused(paused: bool) -> void:
	if _ad_paused == paused:
		return
	_ad_paused = paused
	if _ad_paused:
		if _bgm_player != null:
			_bgm_player.stream_paused = true
		_stop_all_sfx()
	else:
		apply_settings()

func _stop_all_sfx() -> void:
	for p: AudioStreamPlayer in _sfx_players:
		if p != null:
			p.stream_paused = false
			p.stop()

func _stop_all_audio() -> void:
	_stop_all_sfx()
	if _bgm_player != null:
		_bgm_player.stream_paused = false
		_bgm_player.stop()

func apply_settings() -> void:
	_apply_settings_internal(true)

func _apply_settings_internal(allow_lazy_bgm: bool) -> void:
	var s: Dictionary = SaveManager.data.get("settings", {}) as Dictionary
	var master_idx: int = AudioServer.get_bus_index(&"Master")
	var bgm_idx: int = AudioServer.get_bus_index(&"BGM")
	var sfx_idx: int = AudioServer.get_bus_index(&"SFX")
	var sound_on: bool = bool(s.get("sound_enabled", true))
	var bgm_on: bool = bool(s.get("bgm_enabled", true))
	var v_bgm: float = float(s.get("bgm_volume", 0.75))
	var v_sfx: float = float(s.get("sfx_volume", 1.0))
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, not sound_on)
	if bgm_idx >= 0:
		AudioServer.set_bus_mute(bgm_idx, (not sound_on) or (not bgm_on) or v_bgm <= 0.01)
		AudioServer.set_bus_volume_db(bgm_idx, linear_to_db(maxf(v_bgm, 0.01)))
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, (not sound_on) or v_sfx <= 0.01)
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(maxf(v_sfx, 0.01)))
	if not sound_on:
		_stop_all_sfx()
	if _bgm_player != null:
		var bgm_active: bool = (not _is_dummy_audio) and sound_on and bgm_on and v_bgm > 0.01 and (not _app_paused) and (not _app_unfocused) and (not _ad_paused)
		if bgm_active and _bgm_stream == null:
			if allow_lazy_bgm:
				ensure_bgm_ready()
			return
		_bgm_player.stream_paused = not bgm_active
		if bgm_active and not _bgm_player.playing:
			_bgm_player.play()

func play_sfx(sfx_name: String, pitch_scale: float = 1.0) -> void:
	if _is_dummy_audio or _app_paused or _app_unfocused or _ad_paused or not SaveManager.is_sound_enabled():
		return
	if _sfx_players.is_empty():
		return
	var wav: AudioStreamWAV = _sfx_bank.get(sfx_name, null) as AudioStreamWAV
	if wav == null:
		return

	var now_ms: int = Time.get_ticks_msec()
	var min_interval_ms: int = 25
	match sfx_name:
		"fire":
			min_interval_ms = 60
		"bounce":
			min_interval_ms = 40
		"pop":
			min_interval_ms = 18
	var last_ms: int = int(_sfx_last_play_ms.get(sfx_name, -100000))
	if now_ms - last_ms < min_interval_ms:
		return
	_sfx_last_play_ms[sfx_name] = now_ms

	var safe_pitch: float = 1.0
	if not is_nan(pitch_scale) and not is_inf(pitch_scale):
		safe_pitch = clampf(pitch_scale, MIN_PITCH_SCALE, MAX_PITCH_SCALE)

	var target: AudioStreamPlayer = null
	var fallback_free: AudioStreamPlayer = null
	for p: AudioStreamPlayer in _sfx_players:
		if not p.playing:
			if p.stream == wav:
				target = p
				break
			if fallback_free == null:
				fallback_free = p
	if target == null:
		target = fallback_free
	if target == null:
		target = _sfx_players[_sfx_steal_index]
		_sfx_steal_index = (_sfx_steal_index + 1) % _sfx_players.size()
		target.stop()

	if target.stream != wav:
		target.stream = wav
	target.pitch_scale = safe_pitch
	target.play()

func play_pop_combo(combo: int) -> void:
	var semitones: int = clampi(combo, 0, 12)
	play_sfx("pop", pow(2.0, float(semitones) / 12.0))

func vibrate(duration_ms: int = 40) -> void:
	var s: Dictionary = SaveManager.data.get("settings", {}) as Dictionary
	if bool(s.get("vibration_enabled", true)):
		Input.vibrate_handheld(maxi(1, duration_ms))
