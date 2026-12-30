extends SceneTree
## Kiểm tra âm thanh: đối chiếu tên âm được gọi trong code với file có thật, câu thoại nào cũng phải có
## file giọng, nhạc nền phải phát được.
##   godot --headless --path . --script res://tests/audio_check.gd

const USED := ["arrow", "hit_flesh", "hit_armor", "mage_cast", "crystal_hit", "catapult", "boom",
	"meteor_fall", "meteor_boom", "march", "die_goblin", "die_orc", "die_wolf", "die_shaman", "die_bat",
	"die_ogre", "roar", "stomp", "atk_stab", "atk_axe", "atk_bite", "atk_smash", "swing", "clash",
	"hero_slash", "clash_heavy", "scrape", "shield_block", "soldier_die", "hero_die", "hero_ack", "respawn", "hero_respawn", "levelup", "poof",
	"heal", "build", "upgrade", "sell", "coin", "menu_open", "hover", "select", "denied", "flag", "tick",
	"horn", "bell", "win", "lose", "ice", "zap", "cannon", "howl", "summon"]

var game
var start := 0
var errors := preload("res://tests/error_count.gd").new()


func _initialize() -> void:
	OS.add_logger(errors)
	load("res://scripts/save.gd").enabled = false
	load("res://scripts/lang.gd").machine = "vi"
	start = Time.get_ticks_msec()
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)


## Luồng nền phải bung hết tiếng động ra bộ nhớ (audio.gd), kẻo mỗi lần phát lại phải giải nén.
func _unpacked(list: Array) -> bool:
	return list.all(func(st): return st is AudioStreamWAV and st.get_length() > 0.02)


func _process(_delta: float) -> bool:
	# phải đứng đầu: lỗi script ở dưới cắt ngang hàm thì vẫn hết giờ được
	if Time.get_ticks_msec() - start > (10000 if errors.n > 0 else 60000):
		print("AUDIO_TIMEOUT")
		quit(1)
		return true
	var s = game.sfx
	if s != null and game.menus != null and not game.loading and s._track != "" and s.sounds.values().all(_unpacked):
		var missing := USED.filter(func(n): return not s.sounds.has(n))
		for key in s.voices:
			for i in s.voices[key].size():
				if s.voices[key][i] == null:
					missing.append("voice/%s_%d" % [key, i])
		var files := 0
		for n in s.sounds:
			files += s.sounds[n].size()
		var music_ok: bool = s.music_players.menu.playing
		s.play_music("battle")
		music_ok = music_ok and s.music_players.battle.playing
		print("AUDIO_READY ms=%d sounds=%d files=%d music=%s missing=%s" % [
			Time.get_ticks_msec() - start, s.sounds.size(), files, music_ok, missing])
		for n in USED:
			s.play(n, 0.0)
		quit(0 if missing.is_empty() and music_ok and errors.n == 0 else 1)
		return true
	return false
