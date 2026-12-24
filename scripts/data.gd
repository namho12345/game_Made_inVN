extends RefCounted
## Dữ liệu cân bằng game và bố cục giao diện. Muốn cân bằng lại thì chỉnh số ở đây.

const W := 960.0
const H := 640.0

const START_LIVES := 20
const WAVE_GAP := 22.0
const RALLY_RANGE := 170.0
const SOLDIER_OFF := [Vector2(0, -17), Vector2(-15, 11), Vector2(15, 11)]
const SELL_RATE := 0.6

## Ba cấp đầu là mảng 3 phần tử; "branch" là hai hướng nâng cấp cuối (chọn một).
const TOWERS := {
	"archer": {
		"name": "Chòi Nỏ Tre", "desc": "Bắn nhanh, trúng cả quái bay",
		"cost": [75, 115, 170], "range": [140.0, 152.0, 165.0], "rate": [1.0, 0.88, 0.76],
		"dmg": [[4, 7], [7, 11], [11, 17]], "dtype": "phys",
		"branch": [
			{"name": "Nỏ Liên Châu", "desc": "Bắn 3 mục tiêu cùng lúc", "cost": 260, "range": 170.0, "rate": 0.72, "dmg": [12, 18], "shots": 3},
			{"name": "Nỏ Thần", "desc": "Rất xa, xuyên giáp, xuyên hàng", "cost": 250, "range": 250.0, "rate": 1.5, "dmg": [62, 92], "pierce": 0.7},
		],
	},
	"barracks": {
		"name": "Trại Lính", "desc": "3 lính giáo ra chặn đường quái",
		"cost": [70, 100, 140], "range": [0.0, 0.0, 0.0],
		"hp": [60.0, 105.0, 160.0], "dmg": [[3, 5], [5, 9], [9, 14]], "armor": [0.0, 0.15, 0.3],
		"branch": [
			{"name": "Cấm Vệ Quân", "desc": "Khiên lớn, rất khó gục", "cost": 220, "range": 0.0, "hp": 300.0, "dmg": [12, 18], "armor": 0.5},
			{"name": "Đội Cảm Tử", "desc": "Song đao, đánh cực đau", "cost": 230, "range": 0.0, "hp": 190.0, "dmg": [26, 38], "armor": 0.15},
		],
	},
	"mage": {
		"name": "Tháp Pha Lê", "desc": "Tia pha lê xuyên giáp",
		"cost": [100, 150, 220], "range": [120.0, 130.0, 140.0], "rate": [1.5, 1.4, 1.3],
		"dmg": [[10, 18], [20, 32], [36, 56]], "dtype": "magic",
		"branch": [
			{"name": "Tháp Băng", "desc": "Làm chậm cả nhóm quái", "cost": 270, "range": 150.0, "rate": 1.2, "dmg": [40, 60], "slow": 0.45, "slow_t": 2.2, "splash": 48.0},
			{"name": "Tháp Sấm", "desc": "Sét lan qua 4 con quái", "cost": 300, "range": 155.0, "rate": 1.4, "dmg": [58, 88], "chain": 4},
		],
	},
	"artillery": {
		"name": "Máy Bắn Đá", "desc": "Nổ lan, không bắn được quái bay",
		"cost": [120, 170, 240], "range": [150.0, 160.0, 175.0], "rate": [2.7, 2.5, 2.3],
		"dmg": [[12, 20], [22, 36], [36, 56]], "splash": [45.0, 52.0, 60.0], "dtype": "phys",
		"branch": [
			{"name": "Hỏa Công", "desc": "Cầu lửa, quái cháy thêm 4 giây", "cost": 290, "range": 185.0, "rate": 2.2, "dmg": [38, 58], "splash": 66.0, "burn": 16.0},
			{"name": "Thần Công", "desc": "Nổ rất rộng, làm quái choáng", "cost": 320, "range": 200.0, "rate": 2.6, "dmg": [66, 100], "splash": 80.0, "stun": 0.8},
		],
	},
}

## look = mô hình 3D dùng để hiện, size = phóng to, up = độ cao điểm bị ngắm (mét), snd = bộ tiếng kêu.
const ENEMIES := {
	"goblin": {"name": "Lính Xương", "desc": "Yếu nhưng đông", "hp": 22.0, "spd": 48.0, "armor": 0.0, "mres": 0.0, "gold": 5, "life": 1, "r": 9.0, "col": "#e8dcc4", "atk": [1, 3]},
	"orc": {"name": "Võ Sĩ Xương", "desc": "Có giáp, đi chậm", "hp": 75.0, "spd": 34.0, "armor": 0.45, "mres": 0.0, "gold": 12, "life": 1, "r": 12.0, "col": "#b9433c", "atk": [3, 6]},
	"wolf": {"name": "Sói Đêm", "desc": "Chạy rất nhanh", "hp": 32.0, "spd": 85.0, "armor": 0.0, "mres": 0.0, "gold": 7, "life": 1, "r": 10.0, "col": "#8d93a4", "atk": [2, 4]},
	"shaman": {"name": "Thầy Bùa", "desc": "Hồi máu đồng bọn, kháng phép", "hp": 45.0, "spd": 40.0, "armor": 0.0, "mres": 0.6, "gold": 11, "life": 1, "r": 10.0, "col": "#4fae62", "atk": [1, 2], "heal": 12.0},
	"bat": {"name": "Dơi Quỷ", "desc": "Bay qua đầu lính", "hp": 28.0, "spd": 62.0, "armor": 0.0, "mres": 0.0, "gold": 8, "life": 1, "r": 9.0, "col": "#8a4a78", "atk": [0, 0], "flying": true},
	"assassin": {"name": "Thích Khách", "desc": "Nhanh, né 40% đòn thường", "hp": 55.0, "spd": 64.0, "armor": 0.0, "mres": 0.0, "gold": 13, "life": 1, "r": 10.0, "col": "#4a4668", "atk": [5, 9], "dodge": 0.4, "snd": "shaman"},
	"shield": {"name": "Lính Khiên", "desc": "Giáp rất dày, sợ phép", "hp": 115.0, "spd": 31.0, "armor": 0.65, "mres": 0.0, "gold": 18, "life": 1, "r": 12.0, "col": "#5f86b4", "atk": [4, 8], "snd": "orc"},
	"necro": {"name": "Thầy Gọi Hồn", "desc": "Liên tục gọi thêm Lính Xương", "hp": 120.0, "spd": 29.0, "armor": 0.0, "mres": 0.5, "gold": 22, "life": 2, "r": 11.0, "col": "#8a54c4", "atk": [3, 6], "summon": ["goblin", 2, 7.0], "snd": "shaman"},
	"ogre": {"name": "Quỷ Núi", "desc": "Trâu và đánh rất đau", "hp": 520.0, "spd": 23.0, "armor": 0.2, "mres": 0.1, "gold": 45, "life": 3, "r": 20.0, "col": "#7fae62", "atk": [18, 28], "big": true, "up": 0.95},
	"chief": {"name": "Chúa Quỷ Núi", "desc": "Trùm. Giậm chân làm lính choáng", "hp": 1700.0, "spd": 19.0, "armor": 0.25, "mres": 0.15, "gold": 120, "life": 10, "r": 26.0, "col": "#7fae62", "atk": [32, 48], "big": true, "boss": true, "look": "ogre", "size": 1.28, "up": 1.1, "stomp": 7.0, "snd": "ogre"},
	"wolfking": {"name": "Sói Tinh", "desc": "Trùm. Tru lên gọi bầy, cả lũ chạy nhanh hơn", "hp": 2100.0, "spd": 30.0, "armor": 0.1, "mres": 0.25, "gold": 140, "life": 10, "r": 26.0, "col": "#8f2430", "atk": [30, 44], "big": true, "boss": true, "up": 0.9, "summon": ["wolf", 3, 10.0], "howl": true, "snd": "wolf"},
	"king": {"name": "Vua Xương", "desc": "Trùm cuối. Gọi quân từ lòng đất", "hp": 3300.0, "spd": 18.0, "armor": 0.35, "mres": 0.35, "gold": 200, "life": 20, "r": 24.0, "col": "#8a54c4", "atk": [45, 65], "big": true, "boss": true, "up": 1.3, "summon": ["orc", 2, 9.0], "snd": "ogre"},
	"drowned": {"name": "Thuỷ Quỷ", "desc": "Tự lành vết thương, lội nước không chậm", "hp": 92.0, "spd": 42.0, "armor": 0.1, "mres": 0.0, "gold": 13, "life": 1, "r": 11.0, "col": "#6fb8a0", "atk": [4, 7], "regen": 6.0, "wade": true, "snd": "goblin"},
	"imp": {"name": "Quỷ Lửa", "desc": "Không sợ lửa. Gục thì nổ, làm bỏng lính", "hp": 62.0, "spd": 56.0, "armor": 0.0, "mres": 0.3, "gold": 11, "life": 1, "r": 10.0, "col": "#ff8a3a", "atk": [4, 7], "burst": [48.0, 20.0], "fireproof": true, "snd": "goblin"},
	"serpent": {"name": "Thuồng Luồng", "desc": "Trùm. Quẫy đuôi làm choáng, gọi Thuỷ Quỷ", "hp": 3900.0, "spd": 21.0, "armor": 0.2, "mres": 0.3, "gold": 220, "life": 20, "r": 26.0, "col": "#4f9a86", "atk": [42, 60], "big": true, "boss": true, "up": 1.2, "regen": 14.0, "wade": true, "summon": ["drowned", 2, 10.0], "stomp": 10.0, "snd": "shaman"},
	"golem": {"name": "Hoả Thần", "desc": "Trùm cuối. Giậm nát đất, gọi Quỷ Lửa", "hp": 5000.0, "spd": 17.0, "armor": 0.45, "mres": 0.25, "gold": 260, "life": 20, "r": 27.0, "col": "#ff7a2a", "atk": [55, 80], "big": true, "boss": true, "up": 1.35, "summon": ["imp", 3, 9.0], "stomp": 9.0, "fireproof": true, "snd": "ogre"},
}

## Ngôn ngữ câu hô: "en" hoặc "vi". File giọng: res://audio/voice/<ngôn ngữ>/<khoá>_<số thứ tự>.wav|ogg|mp3
## Bong bóng thoại lấy đúng câu ở đây, nên sửa câu nào thì phải tạo lại file giọng của câu đó:
## tiếng Việt bằng tools/make_voices_vi.py, tiếng Anh bằng tools/make_voices.ps1.
const VOICE_LANG := "vi"

static func voice_lines() -> Dictionary:
	return VOICE_LINES_EN if VOICE_LANG == "en" else VOICE_LINES_VI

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
	"hero_select": ["Vân Phong, at your command!", "My blade is drawn!", "The general is here!"],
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
	"hac_select": ["Hắc Phong here!", "Name the enemy!", "The shadows await!"],
	"hac_move": ["Swift as wind!", "Going now!"],
	"hac_respawn": ["Not finished yet!"],
	"hac_levelup": ["My blades are sharper!"],
	"hac_skill": ["You won't see me coming!"],
	"reinf": ["Militia, reporting in!"],
	"wave": ["The enemy comes! Hold the walls!"],
}

const VOICE_LINES_VI := {
	"archer_build": ["Nỏ đã lên dây!", "Chòi nỏ sẵn sàng!"],
	"archer_select": ["Chờ lệnh bắn!", "Mắt tinh, tên chuẩn!", "Nhắm đâu trúng đó!"],
	"archer_upgrade": ["Nỏ mạnh hơn rồi!"],
	"barracks_build": ["Anh em, vào vị trí!", "Trại lính đã dựng!"],
	"barracks_select": ["Giữ vững con đường!", "Lính giáo nghe lệnh!", "Không cho giặc qua!"],
	"barracks_upgrade": ["Giáp mới, khí thế mới!"],
	"mage_build": ["Pha lê đã thức tỉnh.", "Ánh sáng đã tới."],
	"mage_select": ["Sức mạnh đá thiêng!", "Ánh sáng dẫn lối.", "Pha lê chờ lệnh."],
	"mage_upgrade": ["Pha lê sáng rực!"],
	"artillery_build": ["Nạp đá, kéo dây!", "Máy bắn đá vào vị trí!"],
	"artillery_select": ["Đá tảng sẵn sàng!", "Chỉ chỗ cho ta nện!", "Căng dây chờ lệnh!"],
	"artillery_upgrade": ["Đá to hơn, nện mạnh hơn!"],
	"hero_select": ["Vân Phong nghe lệnh!", "Đao đã tuốt khỏi vỏ!", "Tướng quân có mặt!"],
	"hero_move": ["Tiến lên!", "Theo ta!", "Ta đi ngay!"],
	"hero_respawn": ["Ta đã trở lại!"],
	"hero_levelup": ["Sức mạnh dâng trào!"],
	"hero_skill": ["Xem đao của ta!"],
	"nguyet_select": ["Nỏ của ta sẵn sàng!", "Tên đã lắp sẵn!", "Mục tiêu ở đâu?"],
	"nguyet_move": ["Ta đi ngay!", "Giữ khoảng cách!"],
	"nguyet_respawn": ["Ta lại đứng dậy!"],
	"nguyet_levelup": ["Ta bắn chuẩn hơn rồi!"],
	"nguyet_skill": ["Mưa tên, trút xuống!"],
	"son_select": ["Ta đứng vững ở đây!", "Khiên này không vỡ!", "Để ta đứng chắn!"],
	"son_move": ["Tránh đường!", "Ta tới đây!"],
	"son_respawn": ["Núi đá không đổ!"],
	"son_levelup": ["Da ta cứng như đá!"],
	"son_skill": ["Đất rung lên!"],
	"van_select": ["Ta đang nghe đây.", "Gió mây nghe ta.", "Ta đây, chớ vội."],
	"van_move": ["Ta đi đây.", "Theo làn mây."],
	"van_respawn": ["Mây tan rồi mây lại tụ."],
	"van_levelup": ["Phép ta mạnh thêm."],
	"van_skill": ["Đóng băng tất cả!"],
	"hac_select": ["Hắc Phong đây!", "Chỉ tên kẻ địch!", "Bóng tối chờ lệnh!"],
	"hac_move": ["Nhanh như gió!", "Đi ngay!"],
	"hac_respawn": ["Chưa xong đâu!"],
	"hac_levelup": ["Lưỡi dao bén hơn rồi!"],
	"hac_skill": ["Không kịp thấy ta đâu!"],
	"reinf": ["Dân quân tới đây!"],
	"wave": ["Giặc tới! Giữ thành!"],
}

const ABIL := {
	"meteor": {"cd": 40.0, "r": 60.0},
	"reinf": {"cd": 20.0, "r": 30.0},
}

# Bố cục giao diện (khung 960×640)
const BTN_SOUND := Vector2(834, 30)
const BTN_SPEED := Vector2(882, 30)
const BTN_PAUSE := Vector2(930, 30)
