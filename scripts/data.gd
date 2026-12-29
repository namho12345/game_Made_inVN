extends RefCounted
## Dữ liệu cân bằng game và bố cục giao diện. Muốn cân bằng lại thì chỉnh số ở đây.

const Lang = preload("res://scripts/lang.gd")

const W := 960.0
const H := 640.0

const START_LIVES := 20
const WAVE_GAP := 22.0
const RALLY_RANGE := 170.0
const SOLDIER_OFF := [Vector2(0, -17), Vector2(-15, 11), Vector2(15, 11)]
const SELL_RATE := 0.6

## Ba cấp đầu là mảng 3 phần tử; "branch" là hai hướng nâng cấp cuối (chọn một). "from": có từ vùng thứ mấy (tính từ 0), không ghi là có sẵn.
## haste, might: trụ trong tầm bắn nhanh hơn, trụ và quân trong tầm đánh mạnh hơn bao nhiêu phần. dps, sec: độc mất máu mỗi giây, kéo dài mấy giây.
const TOWERS := {
	"archer": {
		"name": "Chòi Nỏ Tre", "desc": "Bắn nhanh, bắn được quái bay",
		"cost": [75, 115, 170], "range": [140.0, 152.0, 165.0], "rate": [1.0, 0.88, 0.76],
		"dmg": [[4, 7], [7, 11], [11, 17]], "dtype": "phys",
		"branch": [
			{"name": "Nỏ Liên Châu", "desc": "Bắn 3 mục tiêu", "cost": 260, "range": 170.0, "rate": 0.72, "dmg": [12, 18], "shots": 3},
			{"name": "Nỏ Thần", "desc": "Tầm xa, xuyên giáp, xuyên mục tiêu", "cost": 250, "range": 250.0, "rate": 1.5, "dmg": [62, 92], "pierce": 0.7},
		],
	},
	"barracks": {
		"name": "Trại Lính", "desc": "3 lính chặn đường",
		"cost": [70, 100, 140], "range": [0.0, 0.0, 0.0],
		"hp": [60.0, 105.0, 160.0], "dmg": [[3, 5], [5, 9], [9, 14]], "armor": [0.0, 0.15, 0.3],
		"branch": [
			{"name": "Cấm Vệ Quân", "desc": "Nhiều máu, nhiều giáp", "cost": 220, "range": 0.0, "hp": 300.0, "dmg": [12, 18], "armor": 0.5},
			{"name": "Đội Cảm Tử", "desc": "Sát thương cao", "cost": 230, "range": 0.0, "hp": 190.0, "dmg": [26, 38], "armor": 0.15},
		],
	},
	"mage": {
		"name": "Tháp Pha Lê", "desc": "Sát thương phép, xuyên giáp",
		"cost": [100, 150, 220], "range": [120.0, 130.0, 140.0], "rate": [1.5, 1.4, 1.3],
		"dmg": [[10, 18], [20, 32], [36, 56]], "dtype": "magic",
		"branch": [
			{"name": "Tháp Băng", "desc": "Đánh lan, làm chậm", "cost": 270, "range": 150.0, "rate": 1.2, "dmg": [40, 60], "slow": 0.45, "slow_t": 2.2, "splash": 48.0},
			{"name": "Tháp Sấm", "desc": "Sét lan 4 mục tiêu", "cost": 300, "range": 155.0, "rate": 1.4, "dmg": [58, 88], "chain": 4},
		],
	},
	"artillery": {
		"name": "Máy Bắn Đá", "desc": "Đánh lan, không bắn được quái bay",
		"ground": true,
		"cost": [120, 170, 240], "range": [150.0, 160.0, 175.0], "rate": [2.7, 2.5, 2.3],
		"dmg": [[12, 20], [22, 36], [36, 56]], "splash": [45.0, 52.0, 60.0], "dtype": "phys",
		"branch": [
			{"name": "Hỏa Công", "desc": "Đánh lan, đốt 4 giây", "cost": 290, "range": 185.0, "rate": 2.2, "dmg": [38, 58], "splash": 66.0, "burn": 16.0},
			{"name": "Thần Công", "desc": "Đánh lan rộng, làm choáng", "cost": 320, "range": 200.0, "rate": 2.6, "dmg": [66, 100], "splash": 80.0, "stun": 0.8},
		],
	},
	"drum": {
		"name": "Trống Trận", "desc": "Trụ trong tầm bắn nhanh hơn", "from": 1,
		"cost": [90, 125, 180], "range": [125.0, 135.0, 145.0], "rate": [2.2, 2.1, 2.0],
		"dmg": [[2, 4], [4, 6], [6, 10]], "dtype": "true", "haste": [0.10, 0.14, 0.18],
		"branch": [
			{"name": "Trống Thúc Quân", "desc": "Trụ và quân đánh mạnh hơn", "cost": 250, "range": 155.0, "rate": 1.8, "dmg": [9, 13], "haste": 0.22, "might": 0.12},
			{"name": "Trống Đồng", "desc": "Làm choáng, làm chậm quái", "cost": 270, "range": 155.0, "rate": 2.6, "dmg": [18, 26], "haste": 0.18, "slow": 0.3, "slow_t": 1.3, "stun": 0.5},
		],
	},
	"poison": {
		"name": "Lò Thuốc Độc", "desc": "Độc xuyên giáp, chặn hồi máu", "from": 2,
		"cost": [105, 150, 215], "range": [130.0, 140.0, 150.0], "rate": [1.6, 1.5, 1.4],
		"dps": [6.0, 11.0, 19.0], "sec": [5.0, 5.0, 5.0], "dtype": "poison",
		"branch": [
			{"name": "Vạc Khói Độc", "desc": "Khói độc đọng trên đường", "cost": 280, "range": 160.0, "rate": 2.8, "dps": 24.0, "sec": 2.0, "cloud": 50.0, "cloud_t": 5.0},
			{"name": "Cổ Độc", "desc": "Độc mạnh, lây khi quái chết", "cost": 290, "range": 160.0, "rate": 1.5, "dps": 48.0, "sec": 6.0, "spread": 3},
		],
	},
	# dmg của Lò Chông là sát thương mỗi lần giẫm (nửa giây một lần), life: ụ chông nằm lại bao lâu
	"spike": {
		"name": "Lò Chông Tre", "desc": "Rải chông, trúng cả quái chui đất", "from": 1, "ground": true,
		"cost": [85, 125, 185], "range": [112.0, 120.0, 130.0], "rate": [3.0, 2.8, 2.6],
		"dmg": [[5, 8], [9, 14], [15, 23]], "splash": [32.0, 34.0, 37.0], "life": [4.5, 4.5, 4.5], "slow": [0.15, 0.18, 0.2], "dtype": "phys",
		"branch": [
			{"name": "Hố Chông", "desc": "Hố rộng, làm chậm nhiều", "cost": 270, "range": 138.0, "rate": 2.6, "dmg": [23, 33], "splash": 48.0, "life": 5.5, "slow": 0.45},
			{"name": "Chông Tẩm Độc", "desc": "Giẫm phải thì trúng độc", "cost": 280, "range": 145.0, "rate": 2.2, "dmg": [17, 25], "splash": 38.0, "life": 5.0, "slow": 0.2, "dps": 26.0, "sec": 4.0},
		],
	},
	# air: quái bay chịu gấp mấy lần
	"kite": {
		"name": "Nhà Diều Sáo", "desc": "Chuyên đánh quái bay, tầm xa", "from": 2,
		"cost": [90, 130, 190], "range": [172.0, 184.0, 196.0], "rate": [1.2, 1.1, 1.0],
		"dmg": [[7, 11], [13, 19], [21, 32]], "air": [2.5, 2.5, 2.5], "dtype": "phys",
		"branch": [
			{"name": "Diều Cánh Cắt", "desc": "Chém lan cả bầy", "cost": 270, "range": 208.0, "rate": 1.0, "dmg": [44, 62], "air": 2.5, "splash": 52.0},
			{"name": "Diều Sáo Ba", "desc": "Tiếng sáo làm chậm quái xung quanh", "cost": 260, "range": 212.0, "rate": 1.1, "dmg": [38, 54], "air": 2.3, "splash": 60.0, "slow": 0.35, "slow_t": 1.8},
		],
	},
	# push: đẩy lùi mấy bước (nửa thế với quái to, trùm thì không). wet, wet_t: quái ướt chịu thêm bao nhiêu phần sát thương, trong mấy giây
	"wheel": {
		"name": "Cọn Nước", "desc": "Đẩy lùi quái, quái ướt chịu thêm sát thương", "from": 1,
		"cost": [85, 120, 175], "range": [122.0, 131.0, 140.0], "rate": [2.0, 1.9, 1.8],
		"dmg": [[5, 9], [9, 15], [16, 24]], "splash": [30.0, 34.0, 38.0], "push": [10.0, 13.0, 16.0], "wet": [0.10, 0.13, 0.16], "wet_t": [3.0, 3.0, 3.0], "dtype": "water",
		"branch": [
			{"name": "Cọn Lũ", "desc": "Con nước cuốn cả đoàn quái lùi lại", "cost": 280, "range": 150.0, "rate": 3.6, "dmg": [32, 46], "splash": 34.0, "run": 95.0, "wet": 0.18, "wet_t": 3.0},
			{"name": "Cọn Sương", "desc": "Phun rộng, quái ướt chịu thêm 28% sát thương", "cost": 270, "range": 160.0, "rate": 1.6, "dmg": [22, 34], "splash": 62.0, "push": 12.0, "wet": 0.28, "wet_t": 3.5, "slow": 0.2, "slow_t": 1.6},
		],
	},
	# dps: mất máu mỗi giây lúc tia mới bám. ramp: bám đủ WARM giây thì mạnh gấp mấy lần. rate: nhịp chiếu
	"mirror": {
		"name": "Gương Đồng", "desc": "Tia nắng bám một con, chiếu càng lâu càng đau", "from": 3,
		"cost": [110, 155, 225], "range": [135.0, 145.0, 155.0], "rate": [0.25, 0.25, 0.25],
		"dps": [8.0, 15.0, 24.0], "ramp": [3.0, 3.2, 3.5], "dtype": "sun",
		"branch": [
			{"name": "Gương Mặt Trời", "desc": "Tia rất mạnh, chiếu đủ lâu thì quái bốc cháy", "cost": 320, "range": 170.0, "rate": 0.25, "dps": 36.0, "ramp": 4.5, "burn": 18.0},
			{"name": "Gương Mặt Trăng", "desc": "Ba tia cùng lúc, làm quái chậm", "cost": 300, "range": 165.0, "rate": 0.25, "dps": 23.0, "ramp": 3.0, "shots": 3, "slow": 0.22, "slow_t": 0.8},
		],
	},
}

## Trống không chồng lên nhau, mỗi trụ chỉ nhận cái mạnh nhất. Quái vừa bị trống làm choáng thì bấy nhiêu giây sau mới choáng vì trống được nữa.
const DRUM_DEAF := 5.0
## Độc: kháng phép chỉ cản được một nửa. Cổ Độc lây sang quái trong bán kính này, mỗi lần lây yếu còn bấy nhiêu.
const POISON_RES := 0.5
const SPREAD_R := 80.0
const SPREAD_KEEP := 0.7
## Vừa bị nước đẩy hoặc bị lũ cuốn thì bấy nhiêu giây sau mới bị lại, để nhiều cọn không ghim quái một chỗ.
const BRACE := 1.3
const BRACE_FLOOD := 4.5
## Gương Đồng: tia bám bao nhiêu giây thì mạnh hết cỡ.
const WARM := 4.0
## Sương mù: tầm của trụ còn bấy nhiêu phần.
const FOG := 0.88
## Quái sợ lửa thì cháy mất máu gấp mấy lần.
const DRY := 1.5

## look = mô hình 3D dùng để hiện, size = phóng to, up = độ cao điểm bị ngắm (mét), snd = bộ tiếng kêu.
const ENEMIES := {
	"goblin": {"name": "Lính Xương", "desc": "Yếu, đi đông", "hp": 22.0, "spd": 48.0, "armor": 0.0, "mres": 0.0, "gold": 5, "life": 1, "r": 9.0, "col": "#e8dcc4", "atk": [1, 3]},
	"orc": {"name": "Võ Sĩ Xương", "desc": "Có giáp, đi chậm", "hp": 75.0, "spd": 34.0, "armor": 0.45, "mres": 0.0, "gold": 12, "life": 1, "r": 12.0, "col": "#b9433c", "atk": [3, 6]},
	"wolf": {"name": "Sói Đêm", "desc": "Chạy rất nhanh", "hp": 32.0, "spd": 85.0, "armor": 0.0, "mres": 0.0, "gold": 7, "life": 1, "r": 10.0, "col": "#8d93a4", "atk": [2, 4]},
	"shaman": {"name": "Thầy Bùa", "desc": "Hồi máu, kháng phép", "hp": 45.0, "spd": 40.0, "armor": 0.0, "mres": 0.6, "gold": 11, "life": 1, "r": 10.0, "col": "#4fae62", "atk": [1, 2], "heal": 12.0},
	"bat": {"name": "Dơi Quỷ", "desc": "Quái bay", "hp": 19.0, "spd": 48.0, "armor": 0.0, "mres": 0.0, "gold": 8, "life": 1, "r": 9.0, "col": "#8a4a78", "atk": [0, 0], "flying": true},
	"assassin": {"name": "Thích Khách", "desc": "Nhanh, né 40% vật lý", "hp": 55.0, "spd": 64.0, "armor": 0.0, "mres": 0.0, "gold": 13, "life": 1, "r": 10.0, "col": "#4a4668", "atk": [5, 9], "dodge": 0.4, "snd": "shaman"},
	"shield": {"name": "Lính Khiên", "desc": "Giáp cao, yếu phép", "hp": 115.0, "spd": 31.0, "armor": 0.65, "mres": 0.0, "gold": 18, "life": 1, "r": 12.0, "col": "#5f86b4", "atk": [4, 8], "snd": "orc"},
	"necro": {"name": "Thầy Gọi Hồn", "desc": "Gọi Lính Xương", "hp": 120.0, "spd": 29.0, "armor": 0.0, "mres": 0.5, "gold": 22, "life": 2, "r": 11.0, "col": "#8a54c4", "atk": [3, 6], "summon": ["goblin", 2, 7.0], "snd": "shaman"},
	"ogre": {"name": "Quỷ Núi", "desc": "Nhiều máu, sát thương cao", "hp": 520.0, "spd": 23.0, "armor": 0.2, "mres": 0.1, "gold": 45, "life": 3, "r": 20.0, "col": "#7fae62", "atk": [18, 28], "big": true, "up": 0.95},
	"chief": {"name": "Chúa Quỷ Núi", "desc": "Trùm, làm choáng", "hp": 1700.0, "spd": 19.0, "armor": 0.25, "mres": 0.15, "gold": 120, "life": 10, "r": 26.0, "col": "#7fae62", "atk": [32, 48], "big": true, "boss": true, "size": 1.28, "up": 1.1, "stomp": 7.0, "snd": "ogre",
		"rage": {"k": "rocks", "every": 7.0, "n": 2, "r": 46.0, "dmg": 50.0, "stun": 1.2, "warn": 1.5, "col": "#ff6a4a"}},
	"wolfking": {"name": "Sói Tinh", "desc": "Trùm, gọi sói, tăng tốc cho quái", "hp": 2100.0, "spd": 30.0, "armor": 0.1, "mres": 0.25, "gold": 140, "life": 10, "r": 26.0, "col": "#8f2430", "atk": [30, 44], "big": true, "boss": true, "up": 0.9, "summon": ["wolf", 3, 10.0], "howl": true, "snd": "wolf",
		"rage": {"k": "charge", "every": 9.0, "len": 190.0, "dmg": 55.0, "stun": 1.0, "warn": 1.2, "col": "#ff4a3a"}},
	"king": {"name": "Vua Xương", "desc": "Trùm, gọi Võ Sĩ Xương", "hp": 3300.0, "spd": 18.0, "armor": 0.35, "mres": 0.35, "gold": 200, "life": 20, "r": 24.0, "col": "#8a54c4", "atk": [45, 65], "big": true, "boss": true, "up": 1.3, "summon": ["orc", 2, 9.0], "snd": "ogre",
		"rage": {"k": "raise", "r": 130.0, "kind": "goblin", "col": "#b45aff"}},
	"drowned": {"name": "Thuỷ Quỷ", "desc": "Tự hồi máu, không bị nước làm chậm", "hp": 92.0, "spd": 42.0, "armor": 0.1, "mres": 0.0, "gold": 13, "life": 1, "r": 11.0, "col": "#6fb8a0", "atk": [4, 7], "regen": 6.0, "wade": true, "snd": "goblin"},
	"imp": {"name": "Quỷ Lửa", "desc": "Miễn cháy, nổ khi chết", "hp": 62.0, "spd": 56.0, "armor": 0.0, "mres": 0.3, "gold": 11, "life": 1, "r": 10.0, "col": "#ff8a3a", "atk": [4, 7], "burst": [48.0, 20.0], "fireproof": true, "snd": "goblin"},
	"serpent": {"name": "Thuồng Luồng", "desc": "Trùm, làm choáng, gọi Thuỷ Quỷ", "hp": 3900.0, "spd": 21.0, "armor": 0.2, "mres": 0.3, "gold": 220, "life": 20, "r": 26.0, "col": "#4f9a86", "atk": [42, 60], "big": true, "boss": true, "up": 1.2, "regen": 14.0, "wade": true, "summon": ["drowned", 2, 10.0], "stomp": 10.0, "snd": "shaman",
		"rage": {"k": "venom", "every": 8.0, "n": 2, "r": 48.0, "dmg": 12.0, "last": 6.0, "warn": 1.3, "col": "#8fe04a"}},
	"golem": {"name": "Hoả Thần", "desc": "Trùm, làm choáng, gọi Quỷ Lửa", "hp": 5000.0, "spd": 17.0, "armor": 0.45, "mres": 0.25, "gold": 260, "life": 20, "r": 27.0, "col": "#ff7a2a", "atk": [55, 80], "big": true, "boss": true, "up": 1.35, "summon": ["imp", 3, 9.0], "stomp": 9.0, "fireproof": true, "snd": "ogre",
		"rage": {"k": "melt", "armor": 0.2, "heat": [66.0, 9.0], "every": 11.0, "r": 135.0, "dmg": 40.0, "stun": 1.6, "jam": 3.0, "warn": 1.7, "col": "#ff8a2a"}},
	# dig: [thấy quân cách bao xa thì chui, hồi chiêu]. freeze: [tầm, đóng băng mấy giây, hồi chiêu].
	# ward: [tầm che, phần sát thương đỡ thay, máu khiên]. split: [tách thành con gì, mấy con].
	"digger": {"name": "Tê Tê Tinh", "desc": "Chui đất qua hàng lính", "hp": 95.0, "spd": 46.0, "armor": 0.3, "mres": 0.0, "gold": 14, "life": 1, "r": 11.0, "col": "#c9743a", "atk": [5, 9], "dig": [62.0, 8.0], "snd": "wolf"},
	"witch": {"name": "Ma Tuyết", "desc": "Đóng băng trụ", "hp": 110.0, "spd": 34.0, "armor": 0.0, "mres": 0.35, "gold": 20, "life": 1, "r": 10.0, "col": "#6fb4ff", "atk": [3, 6], "up": 0.55, "freeze": [130.0, 3.5, 7.0], "snd": "shaman"},
	"warder": {"name": "Quỷ Khiên Băng", "desc": "Đỡ đòn cho quái phía sau", "hp": 170.0, "spd": 30.0, "armor": 0.2, "mres": 0.1, "gold": 22, "life": 1, "r": 13.0, "col": "#4a8ac0", "atk": [6, 10], "up": 0.55, "ward": [95.0, 0.7, 240.0], "snd": "orc"},
	"yeti": {"name": "Quỷ Hai Đầu", "desc": "Chết thì tách làm hai", "hp": 260.0, "spd": 32.0, "armor": 0.1, "mres": 0.0, "gold": 20, "life": 2, "r": 15.0, "col": "#8a6cd0", "atk": [10, 16], "up": 0.7, "split": ["yetling", 2], "snd": "orc"},
	"yetling": {"name": "Quỷ Một Đầu", "desc": "Tách ra từ Quỷ Hai Đầu", "hp": 75.0, "spd": 56.0, "armor": 0.0, "mres": 0.0, "gold": 3, "life": 1, "r": 10.0, "col": "#8a6cd0", "atk": [4, 8], "snd": "goblin"},
	# rise: [gục mấy giây thì dậy, còn mấy phần máu]. blink: [vụt tới bao xa, hồi chiêu].
	# ram: [thấy quân cách bao xa thì húc, sát thương, choáng, hồi chiêu]. dry: sợ lửa.
	"corpse": {"name": "Quỷ Nhập Tràng", "desc": "Gục rồi bật dậy một lần", "hp": 105.0, "spd": 33.0, "armor": 0.1, "mres": 0.2, "gold": 16, "life": 1, "r": 11.0, "col": "#8fae9a", "atk": [6, 10], "rise": [2.4, 0.5], "dry": true, "snd": "goblin"},
	"wisp": {"name": "Ma Trơi", "desc": "Vụt qua hàng lính", "hp": 58.0, "spd": 46.0, "armor": 0.0, "mres": 0.3, "gold": 13, "life": 1, "r": 9.0, "col": "#4ff0b0", "atk": [3, 6], "up": 0.75, "blink": [72.0, 6.0], "fireproof": true, "snd": "shaman"},
	"bull": {"name": "Trâu Điên", "desc": "Lao thẳng, húc văng lính", "hp": 270.0, "spd": 30.0, "armor": 0.25, "mres": 0.0, "gold": 24, "life": 2, "r": 15.0, "col": "#6b5a52", "atk": [12, 19], "up": 0.75, "ram": [95.0, 26.0, 1.1, 11.0], "snd": "orc"},
	"treant": {"name": "Mộc Tinh", "desc": "Trùm, rễ trói trụ, gọi Quỷ Nhập Tràng", "hp": 6200.0, "spd": 16.0, "armor": 0.4, "mres": 0.2, "gold": 280, "life": 20, "r": 27.0, "col": "#7ad04a", "atk": [55, 80], "big": true, "boss": true, "up": 1.35, "regen": 16.0, "summon": ["corpse", 2, 11.0], "dry": true, "snd": "ogre",
		"rage": {"k": "roots", "every": 12.0, "n": 3, "reach": 210.0, "r": 95.0, "dmg": 35.0, "stun": 1.4, "jam": 3.5, "warn": 1.6, "col": "#8fe04a"}},
}

## Câu hô theo ngôn ngữ đang dùng (lang.gd). File giọng: res://audio/voice/<ngôn ngữ>/<khoá>_<số thứ tự>.wav|ogg|mp3
## Bong bóng thoại lấy đúng câu ở đây, nên sửa câu nào thì phải tạo lại file giọng của câu đó bằng tools/make_voices.py.
static func voice_lines() -> Dictionary:
	return VOICE_LINES_EN if Lang.now == "en" else VOICE_LINES_VI

const VOICE_LINES_EN := {
	"archer_build": ["Crossbows strung!", "Bamboo post manned!"],
	"archer_select": ["Awaiting your mark!", "Sharp eyes, steady hands!", "Point, and we loose!"],
	"archer_upgrade": ["Heavier bolts!"],
	"barracks_build": ["Spears, to your posts!", "Camp is raised!"],
	"barracks_select": ["We hold this road!", "Spearmen standing by!", "None shall slip past!"],
	"barracks_upgrade": ["New armor, new spirit!"],
	"mage_build": ["The crystal awakens.", "Light has arrived."],
	"mage_select": ["Power of the sacred stone.", "The light shows the way.", "The crystal listens."],
	"mage_upgrade": ["The crystal burns brighter!"],
	"artillery_build": ["Load the stone! Pull the rope!", "Catapult in position!"],
	"artillery_select": ["Boulders ready!", "Show me where to strike!", "Ropes taut, awaiting orders!"],
	"artillery_upgrade": ["Bigger stones, harder hits!"],
	"hero_select": ["Van Phong, at your command!", "My blade is drawn!", "The general is here!"],
	"hero_move": ["Onward!", "Follow me!", "Understood!"],
	"hero_respawn": ["I have returned!"],
	"hero_levelup": ["I grow stronger!"],
	"hero_skill": ["Taste my blade!"],
	"nguyet_select": ["My crossbow is ready!", "Bolt is loaded!", "Where is the target?"],
	"nguyet_move": ["Moving now!", "Keep your distance!"],
	"nguyet_respawn": ["I stand again!"],
	"nguyet_levelup": ["My aim is steadier!"],
	"nguyet_skill": ["Arrows, rain down!"],
	"son_select": ["I stand firm here!", "This shield won't break!", "Let me stand in front!"],
	"son_move": ["Clear the way!", "Here I come!"],
	"son_respawn": ["Mountains don't fall!"],
	"son_levelup": ["My skin is stone!"],
	"son_skill": ["Shake, earth!"],
	"van_select": ["I am listening.", "Wind and cloud obey me.", "I am here, no haste."],
	"van_move": ["I am on my way.", "Follow the clouds."],
	"van_respawn": ["Clouds scatter, then gather."],
	"van_levelup": ["My magic grows."],
	"van_skill": ["Freeze them all!"],
	"hac_select": ["Hac Phong here!", "Name the enemy!", "The shadows await!"],
	"hac_move": ["Swift as wind!", "Going now!"],
	"hac_respawn": ["Not finished yet!"],
	"hac_levelup": ["My blades are sharper!"],
	"hac_skill": ["You won't see me coming!"],
	"reinf": ["Militia, reporting in!"],
	"wave": ["The enemy comes! Hold the walls!"],
}

const VOICE_LINES_VI := {
	"archer_build": ["Nỏ đã lên dây!", "Chòi nỏ sẵn sàng!"],
	"archer_select": ["Chờ lệnh bắn!", "Nhắm đâu trúng đó!"],
	"archer_upgrade": ["Nỏ mạnh hơn rồi!"],
	"barracks_build": ["Anh em, vào vị trí!", "Trại lính đã dựng!"],
	"barracks_select": ["Lính giáo nghe lệnh!", "Không cho giặc qua!"],
	"mage_select": ["Pha lê chờ lệnh."],
	"artillery_build": ["Nạp đá, kéo dây!", "Máy bắn đá vào vị trí!"],
	"artillery_select": ["Đá tảng sẵn sàng!", "Chỉ chỗ cho ta nện!", "Căng dây chờ lệnh!"],
	"artillery_upgrade": ["Đá to hơn, nện mạnh hơn!"],
	"hero_select": ["Vân Phong nghe lệnh!", "Tướng quân có mặt!"],
	"hero_move": ["Tiến lên!", "Theo ta!", "Ta đi ngay!"],
	"hero_respawn": ["Ta đã trở lại!"],
	"hero_skill": ["Xem đao của ta!"],
	"nguyet_select": ["Nỏ của ta sẵn sàng!", "Tên đã lắp sẵn!", "Mục tiêu ở đâu?"],
	"nguyet_move": ["Ta đi ngay!", "Giữ khoảng cách!"],
	"nguyet_respawn": ["Ta lại đứng dậy!"],
	"nguyet_levelup": ["Ta bắn chuẩn hơn rồi!"],
	"nguyet_skill": ["Mưa tên, trút xuống!"],
	"son_select": ["Ta đứng vững ở đây!", "Khiên này không vỡ!", "Để ta đứng chắn!"],
	"son_move": ["Tránh đường!", "Ta tới đây!"],
	"son_levelup": ["Da ta cứng như đá!"],
	"son_skill": ["Đất rung lên!"],
	"van_select": ["Ta đang nghe đây.", "Ta đây, chớ vội."],
	"van_move": ["Ta đi đây."],
	"van_levelup": ["Phép ta mạnh thêm."],
	"van_skill": ["Đóng băng tất cả!"],
	"hac_select": ["Hắc Phong đây!", "Chỉ tên kẻ địch!"],
	"hac_move": ["Nhanh như gió!", "Đi ngay!"],
	"hac_respawn": ["Chưa xong đâu!"],
	"hac_levelup": ["Lưỡi dao bén hơn rồi!"],
	"hac_skill": ["Không kịp thấy ta đâu!"],
	"reinf": ["Dân quân tới đây!"],
	"wave": ["Giặc tới! Giữ thành!"],
}

## Chiêu của người chơi, mỗi ván mang theo tối đa MAX_SPELLS chiêu. r: bán kính, 0 là bấm một cái dùng ngay. from: mở từ màn thứ mấy.
const ABIL := {
	"meteor": {"name": "Thiên Thạch", "desc": "Trúng mọi quái trong vòng, cả quái bay và quái chui đất", "cd": 40.0, "r": 78.0, "from": 1, "col": "#7a2a16"},
	"reinf": {"name": "Dân Quân", "desc": "Gọi 2 dân quân trong 15 giây", "cd": 20.0, "r": 30.0, "from": 1, "col": "#2f4f7a"},
	"horn": {"name": "Tù Và", "desc": "Trụ, tướng và lính đánh nhanh thêm 40% trong 8 giây", "cd": 45.0, "r": 0.0, "from": 3, "col": "#8a5a1c", "sec": 8.0, "val": 0.4},
	"herbs": {"name": "Thuốc Nam", "desc": "Tướng và lính trong vòng hồi 60% máu", "cd": 28.0, "r": 85.0, "from": 5, "col": "#2f6b3a", "val": 0.6},
	"gale": {"name": "Gió Bấc", "desc": "Quái trong vòng chậm 55% trong 5 giây, cả quái bay", "cd": 32.0, "r": 95.0, "from": 7, "col": "#2c6076", "sec": 5.0, "val": 0.55},
}
## Mỗi ván mang theo nhiều nhất bấy nhiêu loại nhà, bấy nhiêu chiêu.
const MAX_HOUSES := 5
const MAX_SPELLS := 3

# Bố cục giao diện (khung 960×640)
const BTN_SOUND := Vector2(834, 30)
const BTN_SPEED := Vector2(882, 30)
const BTN_PAUSE := Vector2(930, 30)
