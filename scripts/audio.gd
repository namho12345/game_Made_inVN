extends Node
## Âm thanh tổng hợp hoàn toàn bằng code, không cần file âm thanh:
## - Hiệu ứng: dao động (sine/vuông/răng cưa/tam giác), nhiễu qua bộ lọc biquad,
##   FM cho tiếng kim loại/chuông, Karplus-Strong cho dây nỏ, formant cho tiếng kêu.
## - Nhạc nền: giai điệu ngũ cung tự sáng tác, tiếng gảy dây, trống nhẹ, vang.
## Tất cả tạo trên thread riêng khi mở game; âm nào chưa xong thì play() bỏ qua.
## Mỗi tên âm có thể có nhiều biến thể, play() chọn ngẫu nhiên.

const Data = preload("res://scripts/data.gd")

const RATE := 22050
const MUSIC_BPM := 88.0
const LP := 0
const HP := 1
const BP := 2

const NOTES := {
	"C2": 65.41, "D2": 73.42, "F2": 87.31, "G2": 98.0,
	"C4": 261.63, "D4": 293.66, "F4": 349.23, "G4": 392.0, "A4": 440.0,
	"C5": 523.25, "D5": 587.33,
}
## 8 ô nhịp × 8 móc đơn, "" là nghỉ. Thang ngũ cung Đô–Rê–Fa–Sol–La.
const MELODY := [
	"A4", "", "G4", "A4", "C5", "", "A4", "G4",
	"F4", "", "G4", "", "D4", "", "", "",
	"F4", "", "G4", "A4", "G4", "F4", "D4", "F4",
	"G4", "", "", "", "", "", "", "",
	"C5", "", "D5", "C5", "A4", "", "G4", "A4",
	"C5", "", "A4", "G4", "F4", "", "", "",
	"D4", "F4", "G4", "", "A4", "G4", "F4", "D4",
	"C4", "", "", "", "D4", "", "", "",
]
const ROOTS := ["C2", "F2", "D2", "G2", "C2", "F2", "D2", "C2"]

## Formant nguyên âm (Hz, độ lớn) cho tiếng kêu.
const V_A := [[780.0, 1.0], [1150.0, 0.6]]
const V_O := [[450.0, 1.0], [800.0, 0.6]]
const V_U := [[330.0, 1.0], [700.0, 0.5]]
const V_E := [[420.0, 1.0], [1950.0, 0.5]]

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var last_play := {}
var music_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
## khoá câu hô -> mảng AudioStream (null nếu chưa có file giọng)
var voices := {}
var _thread: Thread
var _rng := RandomNumberGenerator.new()
var _mbuf := PackedFloat32Array()


func _ready() -> void:
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -13.0
	add_child(music_player)
	voice_player = AudioStreamPlayer.new()
	voice_player.volume_db = 2.0
	add_child(voice_player)
	_load_voices()
	_thread = Thread.new()
	_thread.start(_worker)


## Chỉnh âm lượng (0 → 1) cho tiếng động + giọng nói, và nhạc nền.
func set_volumes(sfx_v: float, music_v: float) -> void:
	for q in [["Sfx", sfx_v], ["Music", music_v]]:
		var i := AudioServer.get_bus_index(q[0])
		if i < 0:
			i = AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, q[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(q[1], 0.0001)))
		AudioServer.set_bus_mute(i, q[1] <= 0.001)
	for p in players:
		p.bus = "Sfx"
	voice_player.bus = "Sfx"
	music_player.bus = "Music"


func _exit_tree() -> void:
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()


## gap: khoảng cách tối thiểu (giây) giữa hai lần phát cùng âm, tránh ồn khi dồn dập.
func play(name: String, gap := 0.04, pitch_var := 0.06, vol_db := 0.0) -> void:
	if not sounds.has(name):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_play.get(name, -10.0)) < gap:
		return
	last_play[name] = now
	var variants: Array = sounds[name]
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = variants[randi() % variants.size()]
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = -3.0 + vol_db
	p.play()


## Phát giọng câu hô (nếu có file). Câu mới cắt ngang câu cũ.
func speak(key: String, idx: int) -> void:
	var arr: Array = voices.get(key, [])
	if idx >= arr.size() or arr[idx] == null:
		return
	voice_player.stream = arr[idx]
	voice_player.play()


func _load_voices() -> void:
	var lines := Data.voice_lines()
	for key in lines:
		var arr := []
		for i in lines[key].size():
			var st: AudioStream = null
			for ext in ["wav", "ogg", "mp3"]:
				var path := "res://audio/voice/%s/%s_%d.%s" % [Data.VOICE_LANG, key, i, ext]
				if ResourceLoader.exists(path):
					st = load(path)
					break
			arr.append(st)
		voices[key] = arr


## Nhạc nhỏ lại khi có giọng nói.
func _process(_delta: float) -> void:
	var target := -24.0 if voice_player.playing else -13.0
	music_player.volume_db = move_toward(music_player.volume_db, target, 60.0 * _delta)


# ---------------------------------------------------------------- thread

func _worker() -> void:
	_rng.seed = 1972
	var built := _build_sfx()
	call_deferred("_on_sfx_ready", built)
	var music := _make_music()
	call_deferred("_on_music_ready", music)


func _on_sfx_ready(built: Dictionary) -> void:
	for name in built:
		var list: Array = []
		for b in built[name]:
			list.append(_wav(b, false))
		sounds[name] = list


func _on_music_ready(bytes: PackedByteArray) -> void:
	_thread.wait_to_finish()
	music_player.stream = _wav(bytes, true)
	music_player.play()


func _wav(bytes: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = bytes.size() / 2
	return w


# ---------------------------------------------------------------- khối DSP

func _buf(dur: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(maxi(1, int(dur * RATE)))
	return b


func _env(i: int, n: int, attack: float, curve: float) -> float:
	return minf(1.0, float(i) / (maxf(attack, 0.0005) * RATE)) * pow(1.0 - float(i) / n, curve)


## Dao động với tần số trượt hàm mũ f0→f1 và rung (vibrato).
func _osc(dur: float, f0: float, f1: float, wave := "sine", vol := 1.0, attack := 0.005, curve := 2.0,
		vib_hz := 0.0, vib_amt := 0.0) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	var w := ["sine", "square", "saw", "tri"].find(wave)
	var phase := 0.0
	for i in n:
		var f := f0 * pow(f1 / f0, float(i) / n)
		if vib_amt > 0.0:
			f *= 1.0 + vib_amt * sin(TAU * vib_hz * i / RATE)
		phase += f / RATE
		var fr := phase - floorf(phase)
		var s: float
		if w == 0:
			s = sin(phase * TAU)
		elif w == 1:
			s = 1.0 if fr < 0.5 else -1.0
		elif w == 2:
			s = fr * 2.0 - 1.0
		else:
			s = absf(fr * 4.0 - 2.0) - 1.0
		out[i] = s * _env(i, n, attack, curve) * vol
	return out


func _noise(dur: float, vol := 1.0, attack := 0.002, curve := 2.0) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	for i in n:
		out[i] = _rng.randf_range(-1.0, 1.0) * _env(i, n, attack, curve) * vol
	return out


## Bộ lọc biquad (RBJ), tần số cắt trượt hàm mũ f0→f1. BP có đỉnh 0 dB.
func _biquad(a: PackedFloat32Array, type: int, f0: float, f1: float, q := 0.8) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(a.size())
	var n := a.size()
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in n:
		if i % 32 == 0:
			var f := clampf(f0 * pow(f1 / f0, float(i) / n), 20.0, RATE * 0.45)
			var w := TAU * f / RATE
			var cw := cos(w)
			var alpha := sin(w) / (2.0 * q)
			var a0 := 1.0 + alpha
			if type == LP:
				b0 = (1.0 - cw) / 2.0
				b1 = 1.0 - cw
				b2 = b0
			elif type == HP:
				b0 = (1.0 + cw) / 2.0
				b1 = -(1.0 + cw)
				b2 = b0
			else:
				b0 = alpha
				b1 = 0.0
				b2 = -alpha
			a1 = -2.0 * cw / a0
			a2 = (1.0 - alpha) / a0
			b0 /= a0
			b1 /= a0
			b2 /= a0
		var x := a[i]
		var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = x
		y2 = y1
		y1 = y
		out[i] = y
	return out


## FM: tiếng kim loại, chuông, xu. ratio lẻ (1.41, 2.76…) cho âm sắc kim loại.
func _fm(dur: float, fc: float, ratio: float, index: float, vol := 1.0, curve := 2.5, attack := 0.001) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	for i in n:
		var t := float(i) / RATE
		var e := _env(i, n, attack, curve)
		out[i] = sin(TAU * fc * t + index * e * sin(TAU * fc * ratio * t)) * e * vol
	return out


## Kim loại va chạm (tổng hợp modal): xung gõ sắc + 5 mode rung lệch bội,
## mỗi mode tắt dần riêng và có phách nhẹ như lưỡi thép thật. bright < 1 làm tiếng tối hơn.
func _metal(dur: float, f: float, bright := 1.0) -> PackedFloat32Array:
	var ratios := [1.0, 2.32, 4.25, 6.63, 9.38]
	var amps := [1.0, 0.8, 0.6, 0.4, 0.25]
	var decays := [4.0, 6.5, 9.0, 13.0, 18.0]
	var out := _buf(dur)
	var n := out.size()
	for m in ratios.size():
		var fm: float = f * ratios[m] * _rng.randf_range(0.99, 1.01)
		var fb := fm * _rng.randf_range(1.002, 1.006)
		var amp: float = amps[m] * pow(bright, m)
		var dcy: float = decays[m]
		var ph := _rng.randf() * TAU
		for i in n:
			var t := float(i) / RATE
			out[i] += (sin(TAU * fm * t + ph) + 0.5 * sin(TAU * fb * t)) * exp(-t * dcy) * amp
	var hit := _biquad(_noise(0.012, 1.0, 0.0003, 2.0), HP, 2500.0, 2500.0, 0.7)
	return _mix(out, hit, 0.0, 2.5)


## Dây gảy Karplus-Strong (dây nỏ).
func _pluck(f: float, dur: float, vol := 1.0) -> PackedFloat32Array:
	var period := maxi(2, int(RATE / f))
	var ring := PackedFloat32Array()
	ring.resize(period)
	for i in period:
		ring[i] = _rng.randf_range(-1.0, 1.0)
	var out := _buf(dur)
	var n := out.size()
	var idx := 0
	for i in n:
		var s := ring[idx]
		ring[idx] = (s + ring[(idx + 1) % period]) * 0.497
		out[i] = s * vol * pow(1.0 - float(i) / n, 0.6)
		idx = (idx + 1) % period
	return out


## Tiếng kêu: sóng răng cưa (dây thanh) qua các formant nguyên âm, rough = độ khàn.
func _voice(dur: float, f0: float, f1: float, formants: Array, rough := 0.0, vib := 0.03, curve := 1.2) -> PackedFloat32Array:
	var src := _osc(dur, f0, f1, "saw", 1.0, 0.015, 0.0, 6.5, vib)
	if rough > 0.0:
		src = _mix(src, _noise(dur, rough, 0.01, 0.0), 0.0)
	var out := _buf(dur)
	for fm in formants:
		out = _mix(out, _biquad(src, BP, fm[0], fm[0] * 0.85, 5.0), 0.0, fm[1])
	var n := out.size()
	for i in n:
		out[i] *= _env(i, n, 0.02, curve)
	return out


## Lạo xạo: nhiều xung nhỏ ngẫu nhiên (đá vụn, giáp rơi).
func _clicks(dur: float, count: int, freq: float) -> PackedFloat32Array:
	var out := _buf(dur)
	var n := out.size()
	for c in count:
		var at := _rng.randi_range(0, maxi(0, n - 60))
		var amp := _rng.randf_range(0.3, 1.0) * pow(1.0 - float(at) / n, 1.5)
		for j in 40:
			if at + j < n:
				out[at + j] += _rng.randf_range(-1.0, 1.0) * amp * (1.0 - j / 40.0)
	return _biquad(out, BP, freq, freq, 1.2)


func _mix(a: PackedFloat32Array, b: PackedFloat32Array, at: float, gain := 1.0) -> PackedFloat32Array:
	var o := int(at * RATE)
	var out := a.duplicate()
	if out.size() < o + b.size():
		out.resize(o + b.size())
	for i in b.size():
		out[o + i] += b[i] * gain
	return out


func _horn(f: float, dur: float) -> PackedFloat32Array:
	var h := _osc(dur, f, f, "saw", 1.0, 0.05, 0.6, 5.0, 0.008)
	h = _biquad(h, LP, 1500.0, 900.0, 0.7)
	return _mix(h, _osc(dur, f * 0.5, f * 0.5, "sine", 0.35, 0.05, 0.6), 0.0)


func _knock(pitch := 1.0) -> PackedFloat32Array:
	var k := _biquad(_noise(0.05, 1.0, 0.001, 3.0), BP, 1300.0 * pitch, 1100.0 * pitch, 1.5)
	return _mix(k, _osc(0.07, 240.0 * pitch, 180.0 * pitch, "sine", 0.6, 0.001, 3.0), 0.0)


func _thud(dur := 0.08, f := 110.0) -> PackedFloat32Array:
	var t := _biquad(_noise(dur, 1.0, 0.001, 2.5), LP, 900.0, 250.0, 0.7)
	return _mix(t, _osc(dur, f, f * 0.55, "sine", 0.8, 0.001, 2.0), 0.0)


func _whoosh(dur: float, f0: float, f1: float, attack := 0.03) -> PackedFloat32Array:
	return _biquad(_noise(dur, 1.0, attack, 1.5), BP, f0, f1, 1.4)


func _bells(freqs: Array, step: float, tail := 0.5) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in freqs.size():
		var b := _fm(step + tail, freqs[i], 2.0, 1.2, 1.0, 2.2)
		out = _mix(out, _mix(b, _osc(step + tail, freqs[i], freqs[i], "sine", 0.6, 0.002, 2.0), 0.0), i * step)
	return out


## Chuẩn hoá về đỉnh `peak`, làm mờ đuôi chống tiếng "tách", đổi sang PCM 16-bit.
func _fin(a: PackedFloat32Array, peak: float) -> PackedByteArray:
	var m := 0.0001
	for v in a:
		m = maxf(m, absf(v))
	var g := peak / m
	var n := a.size()
	var fade := mini(200, n)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v := a[i] * g
		if i >= n - fade:
			v *= float(n - i) / fade
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	return bytes


# ---------------------------------------------------------------- danh sách hiệu ứng

func _build_sfx() -> Dictionary:
	var S := {}

	# --- Tháp ---
	S["arrow"] = []  # dây nỏ bật + tên vút
	for v in 3:
		var a := _pluck(145.0 + v * 20.0, 0.15, 0.8)
		a = _mix(a, _biquad(_noise(0.015, 1.0), HP, 3000.0, 3000.0, 0.7), 0.0, 0.5)
		a = _mix(a, _whoosh(0.22, 2800.0, 900.0), 0.02, 0.45)
		S["arrow"].append(_fin(a, 0.5))
	S["hit_flesh"] = []
	for v in 3:
		S["hit_flesh"].append(_fin(_thud(0.08, 100.0 + v * 15.0), 0.45))
	S["hit_armor"] = []
	for v in 2:
		var a := _fm(0.16, 2400.0 + v * 350.0, 2.76, 2.5, 1.0, 3.0)
		S["hit_armor"].append(_fin(_mix(a, _biquad(_noise(0.015), HP, 4000.0, 4000.0), 0.0, 0.5), 0.35))
	var cast := _fm(0.35, 880.0, 2.0, 1.5, 0.6, 1.8, 0.02)
	cast = _mix(cast, _osc(0.3, 660.0, 1320.0, "sine", 0.5, 0.02, 1.5), 0.0)
	for k in 4:
		cast = _mix(cast, _fm(0.12, _rng.randf_range(2500, 4200), 3.1, 1.5, 0.3, 3.0), k * 0.05)
	S["mage_cast"] = [_fin(cast, 0.4)]
	S["crystal_hit"] = []
	for v in 2:
		var a := _fm(0.3, 2100.0 + v * 250.0, 3.1, 3.0, 1.0, 3.0)
		a = _mix(a, _fm(0.25, 3300.0, 2.2, 2.0, 0.6, 3.0), 0.01)
		a = _mix(a, _biquad(_noise(0.04, 1.0, 0.001, 3.0), HP, 5000.0, 5000.0), 0.0, 0.4)
		S["crystal_hit"].append(_fin(a, 0.38))
	var cat := _biquad(_osc(0.28, 95.0, 70.0, "saw", 1.0, 0.02, 0.5, 23.0, 0.08), BP, 700.0, 500.0, 3.0)
	cat = _mix(cat, _thud(0.14, 90.0), 0.2, 1.2)
	cat = _mix(cat, _whoosh(0.35, 900.0, 300.0), 0.22, 0.8)
	S["catapult"] = [_fin(cat, 0.5)]
	S["boom"] = []
	for v in 2:
		var a := _biquad(_noise(0.7, 1.0, 0.002, 1.8), LP, 500.0, 90.0, 0.7)
		a = _mix(a, _osc(0.55, 75.0 - v * 8.0, 32.0, "sine", 0.9, 0.002, 1.6), 0.0)
		a = _mix(a, _clicks(0.45, 14, 2500.0), 0.05, 0.6)
		S["boom"].append(_fin(a, 0.75))

	# --- Kỹ năng ---
	var fall := _biquad(_noise(0.75, 1.0, 0.55, 0.3), BP, 1400.0, 220.0, 2.0)
	S["meteor_fall"] = [_fin(_mix(fall, _osc(0.75, 200.0, 90.0, "sine", 0.4, 0.5, 0.3), 0.0), 0.45)]
	var mb := _biquad(_noise(1.3, 1.0, 0.002, 1.6), LP, 600.0, 60.0, 0.7)
	mb = _mix(mb, _osc(1.1, 60.0, 25.0, "sine", 1.0, 0.002, 1.3), 0.0)
	mb = _mix(mb, _clicks(1.0, 30, 2200.0), 0.05, 0.7)
	S["meteor_boom"] = [_fin(mb, 0.9)]
	var march := PackedFloat32Array()
	for k in 3:
		march = _mix(march, _thud(0.15, 140.0), k * 0.16)
	S["march"] = [_fin(_mix(march, _horn(392.0, 0.4), 0.3, 0.5), 0.5)]

	# --- Quái: tiếng gục ---
	S["die_goblin"] = []
	for v in 2:
		S["die_goblin"].append(_fin(_voice(0.22, 620.0 + v * 90.0, 380.0, [[1000.0, 1.0], [2400.0, 0.6]], 0.1, 0.05, 1.5), 0.4))
	S["die_orc"] = [_fin(_voice(0.42, 120.0, 72.0, V_O, 0.35, 0.04, 1.3), 0.5)]
	var yelp := _osc(0.12, 1100.0, 600.0, "tri", 1.0, 0.003, 1.2, 30.0, 0.02)
	S["die_wolf"] = [_fin(_mix(yelp, _osc(0.16, 900.0, 430.0, "tri", 1.0, 0.003, 1.2, 30.0, 0.02), 0.14), 0.4)]
	var poof := _whoosh(0.35, 2600.0, 350.0, 0.005)
	poof = _mix(poof, _osc(0.3, 500.0, 120.0, "sine", 0.5, 0.005, 1.5), 0.0)
	for k in 3:
		poof = _mix(poof, _fm(0.15, _rng.randf_range(2600, 3800), 2.4, 1.0, 0.3, 3.0), 0.05 + k * 0.07)
	S["die_shaman"] = [_fin(poof, 0.42)]
	var scr := PackedFloat32Array()
	for k in 3:
		scr = _mix(scr, _osc(0.05, 3800.0, 5200.0, "sine", 1.0, 0.002, 1.0), k * 0.06)
	S["die_bat"] = [_fin(_mix(scr, _biquad(_noise(0.18, 0.3), HP, 4000.0, 4000.0), 0.0), 0.28)]
	var og := _voice(1.1, 85.0, 45.0, V_O, 0.5, 0.05, 1.0)
	S["die_ogre"] = [_fin(_mix(og, _mix(_thud(0.4, 70.0), _clicks(0.4, 10, 1500.0), 0.02, 0.5), 0.8, 1.5), 0.8)]
	var roar := _voice(1.3, 95.0, 70.0, V_A, 0.7, 0.06, 0.8)
	S["roar"] = [_fin(_mix(roar, _biquad(_noise(1.3, 0.6, 0.2, 1.0), LP, 300.0, 150.0), 0.0), 0.7)]
	S["stomp"] = [_fin(_mix(_osc(0.18, 60.0, 38.0, "sine", 1.0, 0.002, 2.0), _biquad(_noise(0.15), LP, 300.0, 200.0), 0.0, 0.6), 0.55)]

	# --- Quái: đòn đánh ---
	S["atk_stab"] = [_fin(_mix(_biquad(_noise(0.03), HP, 3000.0, 3000.0), _thud(0.06, 130.0), 0.01, 0.8), 0.3)]
	S["atk_axe"] = [_fin(_mix(_whoosh(0.12, 500.0, 1500.0), _fm(0.22, 900.0, 1.41, 3.0, 1.0, 3.0), 0.1, 1.2), 0.42)]
	S["atk_bite"] = [_fin(_mix(_biquad(_noise(0.05, 1.0, 0.001, 3.0), BP, 2800.0, 2000.0, 1.5), _voice(0.15, 140.0, 110.0, V_O, 0.7), 0.0, 0.8), 0.4)]
	S["atk_smash"] = [_fin(_mix(_biquad(_noise(0.4, 1.0, 0.002, 1.8), LP, 400.0, 100.0), _osc(0.35, 70.0, 35.0, "sine", 1.0, 0.002, 1.8), 0.0), 0.6)]

	# --- Phe ta ---
	S["swing"] = []
	for v in 2:
		S["swing"].append(_fin(_whoosh(0.12, 700.0 + v * 150.0, 1900.0), 0.25))
	S["clash"] = []  # kiếm/giáo chạm nhau: keng chính + nhịp chạm phụ
	for v in 5:
		var f := _rng.randf_range(520.0, 780.0)
		var a := _metal(0.6, f, _rng.randf_range(0.85, 1.0))
		a = _mix(a, _metal(0.3, f * _rng.randf_range(1.08, 1.18), 0.8), _rng.randf_range(0.025, 0.05), 0.45)
		S["clash"].append(_fin(a, 0.55))
	S["clash_heavy"] = []  # đại đao của Vân Phong: vung gió rồi keng trầm, ngân dài
	for v in 3:
		var f := _rng.randf_range(360.0, 450.0)
		var a := _mix(_whoosh(0.14, 500.0, 2400.0, 0.04), _metal(0.95, f, 0.95), 0.08, 1.6)
		a = _mix(a, _metal(0.4, f * 1.5, 0.8), 0.11, 0.4)
		S["clash_heavy"].append(_fin(a, 0.62))
	S["scrape"] = []  # lưỡi kiếm miết vào nhau
	for v in 2:
		var sc := _biquad(_noise(0.28, 1.0, 0.02, 1.2), BP, 3200.0, 1400.0, 3.0)
		S["scrape"].append(_fin(_mix(_metal(0.45, _rng.randf_range(600.0, 700.0), 0.9), sc, 0.0, 1.8), 0.45))
	S["shield_block"] = []  # vũ khí quái bổ vào khiên / giáp lính
	for v in 3:
		var a := _mix(_metal(0.3, _rng.randf_range(280.0, 360.0), 0.6), _thud(0.08, 120.0), 0.0, 0.7)
		S["shield_block"].append(_fin(a, 0.45))
	S["hero_slash"] = [_fin(_whoosh(0.2, 400.0, 2200.0, 0.05), 0.4)]
	var clatter := PackedFloat32Array()
	for k in 3:
		clatter = _mix(clatter, _fm(0.1, _rng.randf_range(1800, 2600), 2.76, 2.0, 0.5, 3.0), k * 0.07)
	S["soldier_die"] = [_fin(_mix(_voice(0.35, 160.0, 95.0, V_U, 0.2, 0.04, 1.4), clatter, 0.15), 0.45)]
	var hd := _voice(0.8, 180.0, 80.0, V_A, 0.2, 0.05, 1.1)
	S["hero_die"] = [_fin(_mix(_mix(hd, clatter, 0.4), _thud(0.2, 90.0), 0.6), 0.55)]
	S["hero_ack"] = [_fin(_mix(_voice(0.2, 190.0, 240.0, V_A, 0.15, 0.03, 1.6), _biquad(_noise(0.08, 0.3), HP, 2000.0, 2000.0), 0.0), 0.4)]
	S["respawn"] = [_fin(_mix(_osc(0.18, 520.0, 780.0, "sine", 1.0, 0.01, 1.5), _fm(0.3, 1560.0, 2.0, 1.0, 0.4, 2.5), 0.1), 0.25)]
	S["hero_respawn"] = [_fin(_bells([523.25, 587.33, 698.46, 783.99, 1046.5], 0.07, 0.6), 0.4)]
	var lv := _bells([392.0, 440.0, 523.25, 587.33, 698.46, 783.99], 0.06, 0.5)
	S["levelup"] = [_fin(_mix(lv, _biquad(_noise(0.5, 0.2, 0.2, 1.5), HP, 6000.0, 6000.0), 0.2), 0.45)]
	S["poof"] = [_fin(_whoosh(0.25, 1800.0, 400.0, 0.005), 0.28)]
	S["heal"] = [_fin(_mix(_fm(0.6, 1046.5, 2.0, 1.0, 1.0, 2.0, 0.01), _fm(0.6, 1568.0, 2.0, 0.6, 0.6, 2.2, 0.01), 0.06), 0.28)]

	# --- Xây dựng & tiền ---
	var build := PackedFloat32Array()
	for k in 3:
		build = _mix(build, _knock(1.0 + k * 0.05), k * 0.13)
	S["build"] = [_fin(_mix(build, _thud(0.15, 120.0), 0.42, 1.2), 0.55)]
	var upg := _mix(_knock(), _knock(1.08), 0.12)
	S["upgrade"] = [_fin(_mix(upg, _bells([659.25, 783.99, 987.77, 1318.5], 0.07, 0.4), 0.25), 0.5)]
	var sell := PackedFloat32Array()
	for k in 6:
		sell = _mix(sell, _fm(0.18, _rng.randf_range(2300, 3100), 2.4, 1.5, 1.0, 2.5), _rng.randf_range(0.0, 0.3))
	S["sell"] = [_fin(sell, 0.4)]
	S["coin"] = [_fin(_mix(_fm(0.12, 2600.0, 2.4, 1.2), _fm(0.15, 3200.0, 2.4, 1.0), 0.05), 0.22)]

	# --- Giao diện ---
	S["menu_open"] = [_fin(_mix(_biquad(_noise(0.03), BP, 900.0, 900.0, 2.0), _osc(0.04, 520.0, 440.0, "sine", 0.7, 0.001, 2.0), 0.0), 0.3)]
	S["hover"] = [_fin(_biquad(_noise(0.015), BP, 2400.0, 2400.0, 2.0), 0.1)]
	S["select"] = [_fin(_osc(0.035, 1500.0, 1100.0, "sine", 1.0, 0.001, 2.0), 0.22)]
	var den := _biquad(_osc(0.12, 190.0, 170.0, "square", 1.0, 0.002, 1.2), LP, 900.0, 900.0)
	S["denied"] = [_fin(_mix(den, _biquad(_osc(0.14, 150.0, 140.0, "square", 1.0, 0.002, 1.2), LP, 800.0, 800.0), 0.1), 0.32)]
	var flap := _biquad(_noise(0.4, 1.0, 0.01, 0.8), BP, 1400.0, 1400.0, 1.0)
	for i in flap.size():
		flap[i] *= absf(sin(float(i) / RATE * PI * 8.0))
	S["flag"] = [_fin(flap, 0.3)]
	S["tick"] = [_fin(_knock(1.6), 0.2)]
	S["horn"] = [_fin(_mix(_horn(220.0, 0.5), _horn(293.66, 1.0), 0.45), 0.55)]
	var bell := _fm(1.6, 330.0, 1.4, 3.5, 1.0, 1.3)
	S["bell"] = [_fin(_mix(_mix(bell, _fm(1.6, 660.0, 2.0, 1.2, 0.5, 1.6), 0.0), _thud(0.2, 80.0), 0.0, 0.6), 0.5)]
	# Chiêu của nhánh nâng cấp và của trùm
	S["ice"] = []
	for i in 2:
		S["ice"].append(_fin(_mix(_bells([2093.0 * (1.0 + i * 0.06), 2637.0, 3136.0], 0.03, 0.35), _biquad(_noise(0.22, 0.5, 0.002, 2.5), HP, 5000.0, 7000.0), 0.0), 0.3))
	S["zap"] = []
	for i in 3:
		var crackle := _mix(_biquad(_noise(0.32, 1.0, 0.001, 2.2), BP, 3400.0 - i * 400.0, 900.0, 0.7), _clicks(0.3, 16, 4200.0), 0.0, 0.9)
		S["zap"].append(_fin(_mix(crackle, _osc(0.3, 160.0, 55.0, "saw", 0.6, 0.002, 2.2), 0.01, 0.7), 0.5))
	var gun := _mix(_biquad(_noise(0.7, 1.0, 0.001, 2.2), LP, 1500.0, 160.0), _osc(0.5, 120.0, 34.0, "sine", 1.3, 0.001, 2.0), 0.0)
	S["cannon"] = [_fin(_mix(gun, _biquad(_noise(0.05, 1.0, 0.001, 3.0), HP, 2500.0, 2500.0), 0.0, 0.7), 0.8)]
	var hw := _mix(_voice(1.5, 300.0, 520.0, V_U, 0.08, 0.035, 0.7), _voice(1.3, 420.0, 340.0, V_O, 0.06, 0.04, 0.9), 0.35, 0.6)
	S["howl"] = [_fin(hw, 0.6)]
	S["summon"] = [_fin(_mix(_mix(_osc(0.7, 90.0, 210.0, "saw", 0.5, 0.2, 1.0), _biquad(_noise(0.7, 0.8, 0.3, 1.0), BP, 300.0, 1500.0, 1.2), 0.0), _bells([311.1, 370.0, 466.2], 0.09, 0.5), 0.1, 0.5), 0.4)]
	var win := PackedFloat32Array()
	var fan := [392.0, 523.25, 659.25, 783.99]
	for k in fan.size():
		win = _mix(win, _horn(fan[k], 0.22), k * 0.14)
	win = _mix(win, _horn(1046.5 * 0.5, 1.2), 0.6)
	S["win"] = [_fin(_mix(win, _bells([1046.5, 1318.5, 1568.0], 0.08, 1.0), 0.6, 0.5), 0.55)]
	var lose := PackedFloat32Array()
	var down := [392.0, 349.23, 311.13, 261.63]
	for k in down.size():
		lose = _mix(lose, _horn(down[k] * 0.5, 0.5), k * 0.35)
	S["lose"] = [_fin(_mix(lose, _thud(0.5, 60.0), 1.4, 1.2), 0.55)]
	return S


# ---------------------------------------------------------------- nhạc nền

func _m_pluck(at: int, f: float, dur: float, vol: float) -> void:
	var period := maxi(2, int(RATE / f))
	var buf := PackedFloat32Array()
	buf.resize(period)
	for i in period:
		buf[i] = _rng.randf_range(-1.0, 1.0)
	for i in period:
		buf[i] = (buf[i] + buf[(i + 1) % period]) * 0.5
	var size := _mbuf.size()
	var idx := 0
	for i in int(dur * RATE):
		var s := buf[idx]
		buf[idx] = (s + buf[(idx + 1) % period]) * 0.4985
		_mbuf[(at + i) % size] += s * vol
		idx = (idx + 1) % period


func _m_tone(at: int, f: float, dur: float, vol: float) -> void:
	var size := _mbuf.size()
	for i in int(dur * RATE):
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.02) * exp(-t * 3.0 / dur)
		_mbuf[(at + i) % size] += (sin(TAU * f * t) + 0.3 * sin(TAU * 2.0 * f * t)) * env * vol


func _m_drum(at: int, f0: float, f1: float, dur: float, vol: float) -> void:
	var size := _mbuf.size()
	var phase := 0.0
	for i in int(dur * RATE):
		var k := float(i) / (dur * RATE)
		phase += lerpf(f0, f1, k) / RATE
		_mbuf[(at + i) % size] += sin(phase * TAU) * pow(1.0 - k, 2.5) * vol


func _m_shaker(at: int, dur: float, vol: float) -> void:
	var size := _mbuf.size()
	var prev := 0.0
	for i in int(dur * RATE):
		var k := float(i) / (dur * RATE)
		var nz := _rng.randf_range(-1.0, 1.0)
		_mbuf[(at + i) % size] += (nz - prev) * 0.5 * pow(1.0 - k, 2.0) * vol
		prev = nz


func _make_music() -> PackedByteArray:
	var step_n := int(60.0 / MUSIC_BPM / 2.0 * RATE)
	_mbuf = PackedFloat32Array()
	_mbuf.resize(step_n * MELODY.size())
	for s in MELODY.size():
		var bar := int(s / 8.0)
		var beat := s % 8
		var at := s * step_n
		var root: float = NOTES[ROOTS[bar]]
		if beat == 0 or beat == 4:
			_m_tone(at, root, 1.4, 0.3)
			_m_drum(at, 120.0 if beat == 0 else 95.0, 55.0, 0.25, 0.3 if beat == 0 else 0.16)
		if beat == 2 or beat == 6:
			_m_pluck(at, root * (3.0 if beat == 2 else 4.0), 0.9, 0.1)
		if beat % 2 == 1:
			_m_shaker(at, 0.035, 0.08)
		var note: String = MELODY[s]
		if note != "":
			_m_pluck(at, NOTES[note], 1.8, 0.34)
	var size := _mbuf.size()
	var d := step_n * 3
	for i in size:
		_mbuf[i] += _mbuf[(i - d + size) % size] * 0.25
	var peak := 0.001
	for v in _mbuf:
		peak = maxf(peak, absf(v))
	var g := 0.8 / peak
	var bytes := PackedByteArray()
	bytes.resize(size * 2)
	for i in size:
		bytes.encode_s16(i * 2, int(clampf(_mbuf[i] * g, -1.0, 1.0) * 32000.0))
	return bytes
