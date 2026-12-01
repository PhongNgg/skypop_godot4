extends Node

var _sfx_bank: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer

func _ready() -> void:
	_sfx_bank = ProceduralAudioSynth.generate_sfx_bank()
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"BGM"
	_bgm_player.stream = ProceduralAudioSynth.generate_bgm_loop()
	add_child(_bgm_player)
	EventBus.settings_changed.connect(apply_settings)
	EventBus.sfx_requested.connect(play_sfx)
	EventBus.vibrate_requested.connect(vibrate)
	apply_settings()
	_bgm_player.play()

func apply_settings() -> void:
	var s: Dictionary = SaveManager.data["settings"]
	var master_idx := AudioServer.get_bus_index(&"Master")
	var bgm_idx := AudioServer.get_bus_index(&"BGM")
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	var sound_on: bool = bool(s.get("sound_enabled", true))
	var bgm_on: bool = bool(s.get("bgm_enabled", true))
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, not sound_on)
	if bgm_idx >= 0:
		var v_bgm: float = float(s.get("bgm_volume", 0.75))
		AudioServer.set_bus_mute(bgm_idx, (not sound_on) or (not bgm_on) or v_bgm <= 0.01)
		AudioServer.set_bus_volume_db(bgm_idx, linear_to_db(maxf(v_bgm, 0.01)))
	if sfx_idx >= 0:
		var v_sfx: float = float(s.get("sfx_volume", 1.0))
		AudioServer.set_bus_mute(sfx_idx, (not sound_on) or v_sfx <= 0.01)
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(maxf(v_sfx, 0.01)))

func play_sfx(name: String, pitch_scale: float = 1.0) -> void:
	if not SaveManager.is_sound_enabled():
		return
	if not _sfx_bank.has(name):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = _sfx_bank[name]
			p.pitch_scale = pitch_scale
			p.play()
			return
	_sfx_players[0].stream = _sfx_bank[name]
	_sfx_players[0].pitch_scale = pitch_scale
	_sfx_players[0].play()

func play_pop_combo(combo: int) -> void:
	var semitones: int = clampi(combo, 0, 12)
	play_sfx("pop", pow(2.0, float(semitones) / 12.0))

func vibrate(duration_ms: int = 40) -> void:
	if bool(SaveManager.data["settings"].get("vibration_enabled", true)):
		Input.vibrate_handheld(duration_ms)
