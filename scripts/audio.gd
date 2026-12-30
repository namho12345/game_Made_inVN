extends Node
## Âm thanh của game: tiếng động thu thật trong audio/sfx, nhạc nền trong audio/music, giọng hô trong audio/voice.
## - Mỗi tiếng có thể có nhiều biến thể: <tên>_0.ogg, <tên>_1.ogg… play() chọn ngẫu nhiên, không lặp lại tiếng vừa phát.
## - Muốn đổi tiếng nào chỉ cần thay file cùng tên. Nguồn và giấy phép ghi ở audio/NGUON.md.

const Data = preload("res://scripts/data.gd")
const Lang = preload("res://scripts/lang.gd")

const SFX_DIR := "res://audio/sfx/"
## r1..r5: nhạc riêng của vùng (số thứ tự từ 0). Vùng đầu dùng "battle".
const MUSIC := {
	"menu": "res://audio/music/menu.ogg", "battle": "res://audio/music/battle.ogg", "boss": "res://audio/music/boss.ogg",
	"r1": "res://audio/music/r1.ogg", "r2": "res://audio/music/r2.ogg", "r3": "res://audio/music/r3.ogg", "r4": "res://audio/music/r4.ogg", "r5": "res://audio/music/r5.ogg",
}
const MUSIC_DB := -17.0
const DUCK_DB := -28.0
const OFF_DB := -60.0

## Riêng của phần tiếng, để phát tiếng không làm đổi diễn biến ván chơi.
var rng := RandomNumberGenerator.new()
var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0
var last_play := {}
var _last_variant := {}
## tên bài -> máy phát; bài đang chọn to dần lên, bài kia nhỏ dần rồi dừng.
var music_players := {}
var _track := ""
var _duck_t := 0.0
var voice_player: AudioStreamPlayer
## Tiếng mưa kéo dài suốt ván ở màn mưa giông.
var _rain: AudioStreamPlayer
var _rain_on := false
const RAIN := "res://audio/music/rain.ogg"
const RAIN_DB := -13.0
## khoá câu hô -> mảng AudioStream (null nếu chưa có file giọng)
var voices := {}


func _ready() -> void:
	for i in 24:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	for name in MUSIC:
		var p := AudioStreamPlayer.new()
		var st: AudioStreamOggVorbis = load(MUSIC[name])
		st.loop = true
		p.stream = st
		p.volume_db = OFF_DB
		add_child(p)
		music_players[name] = p
	_rain = AudioStreamPlayer.new()
	_rain.stream = load(RAIN)
	_rain.stream.loop = true
	_rain.volume_db = OFF_DB
	add_child(_rain)
	voice_player = AudioStreamPlayer.new()
	voice_player.volume_db = 2.0
	add_child(voice_player)
	_load_sfx()
	load_voices()


func _load_sfx() -> void:
	for file in ResourceLoader.list_directory(SFX_DIR):
		if file.get_extension() != "ogg":
			continue
		var name := file.get_basename().rsplit("_", true, 1)[0]
		if not sounds.has(name):
			sounds[name] = []
		sounds[name].append(load(SFX_DIR + file))
	_job = WorkerThreadPool.add_task(_unpack.bind(sounds.duplicate(true)), false, "bung tieng dong")


## Tệp ogg mỗi lần phát phải dựng bộ giải nén, lâu gấp mấy chục lần tiếng đã bung sẵn, đánh đông là khựng.
## Nên lúc mở game, một luồng nền bung dần mọi tiếng động ra bộ nhớ; tiếng nào chưa bung xong thì cứ phát tệp ogg.
var _job := -1
var _quit := false

func _unpack(all: Dictionary) -> void:
	for name in all:
		for i in all[name].size():
			if _quit:
				return
			var w := unpacked(all[name][i])
			if w != null:
				_swap.call_deferred(name, i, w)


func _swap(name: String, i: int, w: AudioStream) -> void:
	if sounds.has(name):
		sounds[name][i] = w


static func unpacked(st: AudioStream) -> AudioStreamWAV:
	if not st is AudioStreamOggVorbis:
		return null
	var hz := int(st.packet_sequence.sampling_rate)
	var from := st.instantiate_playback()
	from.start(0.0)
	var pcm := from.mix_audio(AudioServer.get_mix_rate() / hz, int(st.get_length() * hz)).to_byte_array()   # mỗi mẫu là hai số thực: trái, phải
	if pcm.is_empty():
		return null
	var head := StreamPeerBuffer.new()
	head.put_data("RIFF".to_ascii_buffer())
	head.put_u32(36 + pcm.size())
	head.put_data("WAVEfmt ".to_ascii_buffer())
	head.put_u32(16)
	head.put_u16(3)   # số thực 32 bit
	head.put_u16(2)
	head.put_u32(hz)
	head.put_u32(hz * 8)
	head.put_u16(8)
	head.put_u16(32)
	head.put_data("data".to_ascii_buffer())
	head.put_u32(pcm.size())
	return AudioStreamWAV.load_from_buffer(head.data_array + pcm)


func _exit_tree() -> void:
	if _job >= 0:
		_quit = true
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


## Chỉnh âm lượng (0 → 1) cho tiếng động + giọng nói, và nhạc nền.
func set_volumes(sfx_v: float, music_v: float) -> void:
	for q in [["Sfx", sfx_v], ["Music", music_v]]:
		var i := AudioServer.get_bus_index(q[0])
		if i < 0:
			i = AudioServer.bus_count
			AudioServer.add_bus(i)
			AudioServer.set_bus_name(i, q[0])
			if q[0] == "Sfx":
				# đánh đông nhiều tiếng chồng nhau: chặn đỉnh để không bị rè
				var lim := AudioEffectHardLimiter.new()
				lim.ceiling_db = -1.5
				AudioServer.add_bus_effect(i, lim)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(q[1], 0.0001)))
		AudioServer.set_bus_mute(i, q[1] <= 0.001)
	for p in players:
		p.bus = "Sfx"
	voice_player.bus = "Sfx"
	_rain.bus = "Sfx"
	for name in music_players:
		music_players[name].bus = "Music"


## Tắt hoặc mở toàn bộ âm thanh, không đụng tới âm lượng đã chỉnh.
func set_mute(on: bool) -> void:
	AudioServer.set_bus_mute(0, on)


## gap: khoảng cách tối thiểu (giây) giữa hai lần phát cùng âm, tránh ồn khi dồn dập.
func play(name: String, gap := 0.04, pitch_var := 0.06, vol_db := 0.0) -> void:
	if not sounds.has(name):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_play.get(name, -10.0)) < gap:
		return
	last_play[name] = now
	var variants: Array = sounds[name]
	var v := rng.randi() % variants.size()
	if variants.size() > 1 and v == _last_variant.get(name, -1):
		v = (v + 1) % variants.size()
	_last_variant[name] = v
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = variants[v]
	p.pitch_scale = 1.0 + rng.randf_range(-pitch_var, pitch_var)
	p.volume_db = -3.0 + vol_db
	p.play()
	if name == "win" or name == "lose":
		_duck_t = p.stream.get_length()


## Chuyển bài nhạc nền (xem MUSIC); đang phát đúng bài đó thì thôi, chưa có bài đó thì phát bài đánh chung.
func play_music(name: String) -> void:
	if not music_players.has(name):
		name = "battle"
	if name == _track:
		return
	_track = name
	if not music_players[name].playing:
		music_players[name].play()


## Mưa to dần lên, nhỏ dần đi.
func rain(on: bool) -> void:
	_rain_on = on
	if on and not _rain.playing:
		_rain.play()


## Phát giọng câu hô (nếu có file), trả về độ dài tính bằng giây. Câu mới cắt ngang câu cũ.
func speak(key: String, idx: int) -> float:
	var arr: Array = voices.get(key, [])
	if idx >= arr.size() or arr[idx] == null:
		return 0.0
	voice_player.stream = arr[idx]
	voice_player.play()
	return arr[idx].get_length()


## Nạp giọng của ngôn ngữ đang dùng; gọi lại khi đổi ngôn ngữ.
func load_voices() -> void:
	voices = {}
	var lines := Data.voice_lines()
	for key in lines:
		var arr := []
		for i in lines[key].size():
			var st: AudioStream = null
			for ext in ["wav", "ogg", "mp3"]:
				var path := "res://audio/voice/%s/%s_%d.%s" % [Lang.now, key, i, ext]
				if ResourceLoader.exists(path):
					st = load(path)
					break
			arr.append(st)
		voices[key] = arr


## Nhạc nhỏ lại khi có giọng nói hoặc khúc thắng / thua, và hoà dần khi đổi bài.
func _process(delta: float) -> void:
	_duck_t = maxf(0.0, _duck_t - delta)
	if _rain.playing:
		_rain.volume_db = move_toward(_rain.volume_db, RAIN_DB if _rain_on else OFF_DB, 40.0 * delta)
		if not _rain_on and _rain.volume_db <= OFF_DB:
			_rain.stop()
	for name in music_players:
		var p: AudioStreamPlayer = music_players[name]
		if name == _track:
			var target := DUCK_DB if voice_player.playing or _duck_t > 0.0 else MUSIC_DB
			p.volume_db = move_toward(p.volume_db, target, 60.0 * delta)
		elif p.playing:
			p.volume_db = move_toward(p.volume_db, OFF_DB, 30.0 * delta)
			if p.volume_db <= OFF_DB:
				p.stop()
