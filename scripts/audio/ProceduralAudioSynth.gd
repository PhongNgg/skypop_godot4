class_name ProceduralAudioSynth
extends RefCounted

## Tổng hợp 100% hiệu ứng âm thanh (SFX) và nhạc nền (BGM) nguyên bản bằng toán học sóng âm.
## Không sử dụng bất kỳ tệp âm thanh hay bản ghi nào của bên thứ ba (0% rủi ro bản quyền).

const SAMPLE_RATE: int = 22050
const LOOP_HEAD_PAD_SAMPLES: int = 4
const TAIL_PAD_SAMPLES: int = 64

static func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var sample_count: int = samples.size()
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	if sample_count <= 0:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		return wav

	var head_pad: int = LOOP_HEAD_PAD_SAMPLES if loop else 0
	var total_samples: int = head_pad + sample_count + TAIL_PAD_SAMPLES
	var data: PackedByteArray = PackedByteArray()
	data.resize(total_samples * 2)
	for i: int in range(head_pad):
		data.encode_s16(i * 2, 0)
	for i: int in range(sample_count):
		var raw: float = samples[i]
		if is_nan(raw) or is_inf(raw):
			raw = 0.0
		var clamped: float = clampf(raw, -1.0, 1.0)
		var pcm: int = clampi(int(roundf(clamped * 32767.0)), -32768, 32767)
		data.encode_s16((head_pad + i) * 2, pcm)
	for i: int in range(head_pad + sample_count, total_samples):
		data.encode_s16(i * 2, 0)

	wav.data = data
	if loop and sample_count >= 2:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = head_pad
		wav.loop_end = head_pad + sample_count - 1
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		wav.loop_begin = 0
		wav.loop_end = 0
	return wav

static func _envelope(t: float, dur: float, attack: float = 0.008) -> float:
	if t < attack:
		return t / maxf(attack, 0.0001)
	return clampf(1.0 - (t - attack) / maxf(dur - attack, 0.0001), 0.0, 1.0)

static func generate_sfx_bank() -> Dictionary[String, AudioStreamWAV]:
	return {
		"shoot": _gen_sweep(310.0, 650.0, 0.085, 0.55, false),
		"bounce": _gen_sweep(540.0, 360.0, 0.055, 0.45, true),
		"pop": _gen_pop(),
		"drop": _gen_sweep(270.0, 540.0, 0.075, 0.45, false),
		"bomb": _gen_bomb(),
		"lightning": _gen_lightning(),
		"fire": _gen_fire(),
		"rainbow": _gen_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5]), 0.06, 0.48),
		"coin": _gen_arpeggio(PackedFloat32Array([783.99, 1046.5]), 0.065, 0.45),
		"swap": _gen_sweep(420.0, 580.0, 0.045, 0.35, false),
		"ui_click": _gen_sweep(680.0, 820.0, 0.035, 0.3, false),
		"win": _gen_arpeggio(PackedFloat32Array([523.25, 659.25, 783.99, 1046.5, 1318.5]), 0.09, 0.5),
		"lose": _gen_arpeggio(PackedFloat32Array([440.0, 392.0, 329.63]), 0.14, 0.45),
	}

static func _gen_sweep(f0: float, f1: float, dur: float, amp: float, triangle: bool) -> AudioStreamWAV:
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = t / dur
		var freq: float = lerpf(f0, f1, frac)
		phase += TAU * freq / float(SAMPLE_RATE)
		var wave: float = (2.0 / PI) * asin(sin(phase)) if triangle else sin(phase)
		buf[i] = wave * amp * pow(_envelope(t, dur, 0.005), 1.4)
	return _make_wav(buf)

static func _gen_pop() -> AudioStreamWAV:
	var dur: float = 0.095
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = t / dur
		var freq: float = lerpf(420.0, 960.0, pow(frac, 0.65))
		phase += TAU * freq / float(SAMPLE_RATE)
		var env: float = pow(_envelope(t, dur, 0.004), 1.8)
		buf[i] = (sin(phase) * 0.8 + sin(phase * 2.0) * 0.2) * 0.6 * env
	return _make_wav(buf)

static func _gen_bomb() -> AudioStreamWAV:
	var dur: float = 0.40
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261130
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = t / dur
		var sub_freq: float = lerpf(145.0, 34.0, pow(frac, 0.55))
		phase += TAU * sub_freq / float(SAMPLE_RATE)
		var noise: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.14)
		var env: float = pow(_envelope(t, dur, 0.006), 1.7)
		buf[i] = (sin(phase) * 0.65 + lp * 0.75) * 0.75 * env
	return _make_wav(buf)

static func _gen_lightning() -> AudioStreamWAV:
	var dur: float = 0.26
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 88421
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var freq: float = 220.0 + 980.0 * absf(sin(t * 95.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var sq: float = 1.0 if sin(phase) >= 0.0 else -1.0
		var crackle: float = rng.randf_range(-0.5, 0.5)
		var env: float = pow(_envelope(t, dur, 0.004), 1.3)
		buf[i] = (sq * 0.35 + crackle * 0.55) * 0.6 * env
	return _make_wav(buf)

static func _gen_fire() -> AudioStreamWAV:
	var dur: float = 0.30
	var count := int(dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77109
	var lp: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var frac: float = t / dur
		var cutoff: float = lerpf(0.28, 0.07, frac)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), cutoff)
		var env: float = sin(frac * PI)
		buf[i] = lp * 0.85 * env
	return _make_wav(buf)

static func _gen_arpeggio(freqs: PackedFloat32Array, note_dur: float, amp: float) -> AudioStreamWAV:
	var total_dur: float = float(freqs.size()) * note_dur + 0.08
	var count: int = int(total_dur * SAMPLE_RATE)
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	for n: int in range(freqs.size()):
		var start_idx: int = int(float(n) * note_dur * SAMPLE_RATE)
		var len_idx: int = int((note_dur + 0.07) * SAMPLE_RATE)
		var f: float = freqs[n]
		for j: int in range(len_idx):
			var idx: int = start_idx + j
			if idx >= count:
				break
			var t: float = float(j) / float(SAMPLE_RATE)
			var env: float = pow(_envelope(t, note_dur + 0.07, 0.005), 1.6)
			var s: float = (sin(TAU * f * t) * 0.78 + sin(TAU * f * 2.0 * t) * 0.22) * amp * env
			buf[idx] = clampf(buf[idx] + s, -1.0, 1.0)
	return _make_wav(buf)

static func generate_bgm_loop() -> AudioStreamWAV:
	# Vòng lặp nhạc nền 16 giây (96 BPM = 32 phách 0.5s) theo thang âm ngũ cung nguyên bản
	var step_dur: float = 0.5
	var steps: int = 32
	var total_dur: float = step_dur * float(steps)
	var count := int(total_dur * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)

	# Giai điệu marimba/kalimba êm dịu (Hz) — 0.0 là nghỉ
	var melody: Array[float] = [
		523.25, 0.0, 659.25, 783.99, 659.25, 0.0, 587.33, 523.25,
		440.00, 0.0, 523.25, 659.25, 587.33, 0.0, 440.00, 0.0,
		523.25, 587.33, 659.25, 783.99, 880.00, 0.0, 783.99, 659.25,
		587.33, 0.0, 659.25, 523.25, 523.25, 0.0, 0.0, 0.0
	]
	# Bass ấm 4 hợp âm (C3 - G2 - A2 - F2)
	var bass: Array[float] = [130.81, 98.00, 110.00, 87.31]
	var bass_phase: float = 0.0

	for s_idx: int in range(steps):
		var start_i: int = int(float(s_idx) * step_dur * SAMPLE_RATE)
		var step_len: int = int(step_dur * SAMPLE_RATE)
		var m_freq: float = melody[s_idx]
		var b_freq: float = bass[(s_idx >> 3) % bass.size()]

		for j in range(step_len):
			var idx := start_i + j
			if idx >= count:
				break
			var t_local: float = float(j) / float(SAMPLE_RATE)
			var t_global: float = float(idx) / float(SAMPLE_RATE)
			var sample: float = 0.0

			# Lớp bass nền êm (tích lũy pha liên tục tránh bước nhảy pha khi chuyển hợp âm)
			var bass_env: float = 0.55 + 0.45 * cos(TAU * t_global * 0.5)
			sample += sin(bass_phase) * 0.16 * bass_env
			bass_phase += TAU * b_freq / float(SAMPLE_RATE)
			if bass_phase >= TAU:
				bass_phase -= TAU

			# Lớp giai điệu marimba
			if m_freq > 0.0:
				var env_m: float = pow(_envelope(t_local, step_dur, 0.012), 2.1)
				sample += (sin(TAU * m_freq * t_local) * 0.8 + sin(TAU * m_freq * 2.0 * t_local) * 0.2) * 0.22 * env_m

			buf[idx] = clampf(sample, -0.95, 0.95)

	# Fade 5ms ở 2 đầu để vòng lặp nối liền không bị tiếng cụp
	var fade_samples := int(0.005 * SAMPLE_RATE)
	for k in range(fade_samples):
		var f_ratio: float = float(k) / float(fade_samples)
		buf[k] *= f_ratio
		buf[count - 1 - k] *= f_ratio

	return _make_wav(buf, true)
