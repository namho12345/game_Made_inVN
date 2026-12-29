extends RefCounted
const Data = preload("res://scripts/data.gd")

## Đợt quái của các màn trùm vẽ tay (các màn khác nằm trong data/levels.json, cùng cách viết). Mỗi đợt gồm nhiều nhóm:
## t = loại quái, n = số lượng, i = giãn cách (giây), d = trễ bắt đầu, p = ngả đường (mặc định 0; mảng = chia đều các ngả đó; -1 = chia đều mọi ngả).

const START_GOLD := [400, 500, 540, 560, 700, 740]
## Máu quái nhân thêm theo bản đồ, và mỗi đợt sau trâu thêm bao nhiêu.
const HP_MUL := [1.35, 1.6, 2.25, 3.0, 2.4, 1.9]
const HP_STEP := [0.055, 0.06, 0.06, 0.06, 0.06, 0.06]
## Thưởng vàng khi gọi mỗi đợt mới (từ đợt 2): gốc + bước × số đợt.
const BONUS := [48, 10]
## Gọi sớm: mỗi giây bỏ qua được bấy nhiêu vàng = gốc + bước × số đợt đã gọi (tính tới đợt cuối cùng trong ngoặc).
const EARLY := [1.0, 0.25, 12]
## Mã màn -> đợt cuối trâu thêm bao nhiêu phần (mức tăng dần từ giữa trận), do bot chơi thử mà ra. Mấy màn này vàng dồn về cuối,
## không có nó thì đợt cuối thành dễ nhất. Đổi lại nửa đầu trận nhẹ bớt DIP phần.
## Màn trùm thì không: trùm lọt là thua luôn, trâu thêm chút nữa là thành ăn may.
const SWELL := {
	"v3_09": 0.24, "v4_11": 0.1, "v4_12": 0.5, "v4_13": 0.6, "v4_14": 0.65,
	"v5_11": 0.38, "v5_12": 0.65, "v5_13": 0.1, "v5_14": 0.5,
}
const DIP := 0.1
## Mức Khó: cuối trận đã có hai tinh nhuệ nên chỉ lấy ngần này phần của SWELL; HARD là mã màn -> chỉnh thêm độ trâu cho các màn đều sức nhau.
const SWELL_HARD := 0.5
const HARD := {"v4_11": 0.92, "v4_12": 0.95, "v4_14": 1.1, "v4_01": 0.96, "v5_11": 0.95, "v5_12": 0.92, "v5_13": 0.92, "v5_14": 0.92,
	"v6_01": 0.92, "v6_02": 0.92, "v6_03": 0.92, "v6_04": 0.92, "v6_06": 0.92, "v6_07": 0.92, "v6_08": 0.92, "v6_09": 0.92, "v6_10": 0.95}
## Mức Khó: mã màn -> tinh nhuệ trâu gấp mấy lần con thường, màn không có tên thì theo Enemy.ELITE. Rừng Già toàn quái to xác hoặc chết đi sống lại,
## con trâu nhất đợt mà gấp 2,2 lần nữa thì không trụ nào hạ kịp. Đừng bù bằng HARD: HARD_HP × HARD dưới 1 là quái mức Khó yếu hơn mức Thường.
const ELITE_HP := {"v6_01": 1.2, "v6_02": 1.4, "v6_03": 1.5, "v6_04": 1.6, "v6_06": 1.1, "v6_07": 1.1, "v6_08": 1.2, "v6_09": 2.0, "v6_10": 1.3}
## Mức Khó: từ đợt thứ hai có tinh nhuệ, từ nửa trận trở đi mỗi đợt có hai.
const ELITE_FROM := 1

## Sói vụt qua tầm bắn trước khi trụ cấp thấp kịp hạ, nên mấy màn đầu nó chạy chậm lại: còn bấy nhiêu phần tốc độ
## cho tới hết màn thứ hai trong ngoặc, rồi nhanh dần, tới màn thứ ba thì đủ tốc độ. Mức Khó thì không.
const SWIFT := ["wolf"]
const CALM := [0.7, 10, 16]

const WAVES := [
	[
		[{"t": "goblin", "n": 8, "i": 1.1, "d": 0.0}],
		[{"t": "goblin", "n": 10, "i": 0.9, "d": 0.0}, {"t": "wolf", "n": 4, "i": 1.2, "d": 6.0, "p": 1}],
		[{"t": "orc", "n": 5, "i": 2.0, "d": 0.0}, {"t": "goblin", "n": 10, "i": 0.8, "d": 3.0, "p": [0, 1]}],
		[{"t": "goblin", "n": 10, "i": 0.8, "d": 0.0, "p": 2}, {"t": "wolf", "n": 8, "i": 0.8, "d": 4.0, "p": [0, 1]}],
		[{"t": "shaman", "n": 5, "i": 1.6, "d": 0.0}, {"t": "orc", "n": 6, "i": 1.8, "d": 2.0, "p": [0, 1]}, {"t": "goblin", "n": 12, "i": 0.6, "d": 5.0, "p": 2}],
		[{"t": "wolf", "n": 14, "i": 0.55, "d": 0.0, "p": -1}, {"t": "goblin", "n": 12, "i": 0.7, "d": 5.0, "p": [0, 2]}],
		[{"t": "orc", "n": 12, "i": 1.2, "d": 0.0, "p": -1}, {"t": "shaman", "n": 7, "i": 1.4, "d": 4.0, "p": [0, 1]}],
		[{"t": "goblin", "n": 25, "i": 0.4, "d": 0.0, "p": -1}, {"t": "wolf", "n": 10, "i": 0.8, "d": 3.0, "p": 2}, {"t": "ogre", "n": 1, "i": 1.0, "d": 10.0}],
		[{"t": "orc", "n": 14, "i": 1.0, "d": 0.0, "p": -1}, {"t": "wolf", "n": 16, "i": 0.5, "d": 3.0, "p": [1, 3]}, {"t": "shaman", "n": 8, "i": 1.1, "d": 6.0, "p": [0, 1, 2]}],
		[{"t": "goblin", "n": 20, "i": 0.5, "d": 0.0, "p": -1}, {"t": "orc", "n": 10, "i": 1.2, "d": 4.0, "p": [0, 2]}, {"t": "chief", "n": 1, "i": 1.0, "d": 9.0}, {"t": "wolf", "n": 8, "i": 0.8, "d": 12.0, "p": -1}],
	],
	[
		[{"t": "goblin", "n": 12, "i": 0.8, "d": 0.0}],
		[{"t": "wolf", "n": 8, "i": 0.8, "d": 0.0}, {"t": "goblin", "n": 10, "i": 0.7, "d": 4.0, "p": 1}],
		[{"t": "assassin", "n": 5, "i": 1.6, "d": 0.0}, {"t": "goblin", "n": 14, "i": 0.6, "d": 3.0, "p": [0, 1]}],
		[{"t": "shield", "n": 4, "i": 2.2, "d": 0.0}, {"t": "orc", "n": 6, "i": 1.5, "d": 4.0, "p": [0, 1]}],
		[{"t": "bat", "n": 14, "i": 0.8, "d": 0.0, "p": 2}, {"t": "assassin", "n": 6, "i": 1.3, "d": 5.0, "p": [0, 1]}],
		[{"t": "necro", "n": 2, "i": 6.0, "d": 0.0, "p": [0, 1]}, {"t": "orc", "n": 8, "i": 1.4, "d": 2.0, "p": 2}],
		[{"t": "wolf", "n": 20, "i": 0.45, "d": 0.0, "p": -1}, {"t": "shaman", "n": 6, "i": 1.4, "d": 4.0}],
		[{"t": "shield", "n": 8, "i": 1.6, "d": 0.0, "p": [0, 1]}, {"t": "bat", "n": 12, "i": 0.8, "d": 4.0, "p": 2}, {"t": "shaman", "n": 5, "i": 1.5, "d": 6.0, "p": [0, 1]}],
		[{"t": "ogre", "n": 2, "i": 8.0, "d": 0.0, "p": [0, 1]}, {"t": "assassin", "n": 10, "i": 1.0, "d": 3.0, "p": -1}],
		[{"t": "necro", "n": 4, "i": 4.0, "d": 0.0, "p": [0, 1]}, {"t": "goblin", "n": 24, "i": 0.4, "d": 2.0, "p": -1}, {"t": "bat", "n": 12, "i": 0.8, "d": 8.0, "p": -1}],
		[{"t": "shield", "n": 10, "i": 1.3, "d": 0.0, "p": -1}, {"t": "orc", "n": 12, "i": 1.0, "d": 3.0, "p": [0, 1]}, {"t": "wolf", "n": 14, "i": 0.5, "d": 10.0, "p": 2}],
		[{"t": "wolf", "n": 16, "i": 0.6, "d": 0.0, "p": -1}, {"t": "wolfking", "n": 1, "i": 1.0, "d": 6.0}, {"t": "assassin", "n": 10, "i": 1.0, "d": 9.0, "p": -1}, {"t": "shaman", "n": 6, "i": 1.5, "d": 12.0, "p": [0, 1]}],
	],
	[
		[{"t": "goblin", "n": 14, "i": 0.8, "d": 0.0}],
		[{"t": "goblin", "n": 10, "i": 0.8, "d": 0.0, "p": 1}, {"t": "orc", "n": 4, "i": 2.0, "d": 4.0}],
		[{"t": "wolf", "n": 12, "i": 0.7, "d": 0.0, "p": [0, 1]}, {"t": "goblin", "n": 10, "i": 0.7, "d": 4.0}],
		[{"t": "bat", "n": 14, "i": 0.8, "d": 0.0, "p": 1}, {"t": "digger", "n": 5, "i": 1.6, "d": 3.0, "p": 2}],
		[{"t": "orc", "n": 12, "i": 1.2, "d": 0.0, "p": [0, 2]}, {"t": "witch", "n": 2, "i": 5.0, "d": 4.0, "p": [0, 1]}],
		[{"t": "assassin", "n": 12, "i": 0.9, "d": 0.0, "p": [0, 1, 2]}, {"t": "yeti", "n": 2, "i": 5.0, "d": 4.0, "p": 3}],
		[{"t": "necro", "n": 3, "i": 5.0, "d": 0.0}, {"t": "warder", "n": 2, "i": 4.0, "d": 2.0, "p": [1, 2]}, {"t": "orc", "n": 6, "i": 1.5, "d": 4.0, "p": [1, 2]}],
		[{"t": "ogre", "n": 2, "i": 6.0, "d": 0.0, "p": [0, 1]}, {"t": "bat", "n": 16, "i": 0.7, "d": 4.0, "p": -1}],
		[{"t": "wolf", "n": 24, "i": 0.4, "d": 0.0, "p": -1}, {"t": "digger", "n": 8, "i": 1.2, "d": 4.0, "p": [0, 3]}],
		[{"t": "shield", "n": 12, "i": 1.2, "d": 0.0, "p": -1}, {"t": "witch", "n": 3, "i": 5.0, "d": 4.0, "p": [0, 1, 2]}],
		[{"t": "assassin", "n": 16, "i": 0.7, "d": 0.0, "p": -1}, {"t": "bat", "n": 16, "i": 0.7, "d": 5.0, "p": -1}, {"t": "yeti", "n": 4, "i": 3.0, "d": 6.0, "p": [0, 2]}],
		[{"t": "ogre", "n": 4, "i": 5.0, "d": 0.0, "p": -1}, {"t": "witch", "n": 3, "i": 5.0, "d": 3.0, "p": [0, 1, 3]}, {"t": "goblin", "n": 24, "i": 0.4, "d": 8.0, "p": -1}],
		[{"t": "warder", "n": 4, "i": 3.0, "d": 0.0, "p": -1}, {"t": "shield", "n": 8, "i": 1.4, "d": 1.0, "p": -1}, {"t": "necro", "n": 5, "i": 3.5, "d": 3.0, "p": [0, 1, 2]}, {"t": "wolf", "n": 20, "i": 0.5, "d": 10.0, "p": -1}],
		[{"t": "orc", "n": 14, "i": 1.0, "d": 0.0, "p": -1}, {"t": "king", "n": 1, "i": 1.0, "d": 6.0}, {"t": "yeti", "n": 3, "i": 4.0, "d": 8.0, "p": [0, 2]}, {"t": "assassin", "n": 12, "i": 1.0, "d": 10.0, "p": [1, 3]}, {"t": "bat", "n": 14, "i": 0.8, "d": 14.0, "p": -1}],
	],
	[
		[{"t": "goblin", "n": 14, "i": 0.8, "d": 0.0}],
		[{"t": "goblin", "n": 12, "i": 0.7, "d": 0.0, "p": 1}, {"t": "drowned", "n": 4, "i": 1.8, "d": 4.0}],
		[{"t": "drowned", "n": 6, "i": 1.5, "d": 0.0, "p": [0, 1]}, {"t": "wolf", "n": 8, "i": 0.7, "d": 4.0, "p": 2}],
		[{"t": "wolf", "n": 12, "i": 0.8, "d": 0.0, "p": 2}, {"t": "orc", "n": 8, "i": 1.3, "d": 3.0, "p": 1}],
		[{"t": "assassin", "n": 10, "i": 1.0, "d": 0.0, "p": 1}, {"t": "shaman", "n": 5, "i": 1.5, "d": 3.0, "p": 2}],
		[{"t": "necro", "n": 3, "i": 5.0, "d": 0.0, "p": [0, 2]}, {"t": "drowned", "n": 8, "i": 1.2, "d": 2.0, "p": 3}],
		[{"t": "shield", "n": 8, "i": 1.5, "d": 0.0, "p": [1, 2]}, {"t": "drowned", "n": 8, "i": 1.2, "d": 4.0, "p": 1}],
		[{"t": "ogre", "n": 2, "i": 6.0, "d": 0.0, "p": [1, 2]}, {"t": "wolf", "n": 14, "i": 0.7, "d": 4.0, "p": -1}],
		[{"t": "wolf", "n": 24, "i": 0.4, "d": 0.0, "p": -1}, {"t": "drowned", "n": 10, "i": 1.0, "d": 4.0, "p": [1, 3]}],
		[{"t": "shield", "n": 12, "i": 1.2, "d": 0.0, "p": [0, 1, 2]}, {"t": "necro", "n": 3, "i": 5.0, "d": 4.0, "p": 1}],
		[{"t": "drowned", "n": 18, "i": 0.7, "d": 0.0, "p": -1}, {"t": "shaman", "n": 8, "i": 1.3, "d": 4.0, "p": [0, 2]}],
		[{"t": "assassin", "n": 16, "i": 0.7, "d": 0.0, "p": -1}, {"t": "ogre", "n": 3, "i": 5.0, "d": 4.0, "p": [1, 2]}, {"t": "drowned", "n": 8, "i": 1.0, "d": 8.0, "p": -1}],
		[{"t": "orc", "n": 16, "i": 0.9, "d": 0.0, "p": -1}, {"t": "necro", "n": 4, "i": 4.0, "d": 4.0, "p": [0, 1, 2]}, {"t": "drowned", "n": 12, "i": 0.9, "d": 9.0, "p": [1, 3]}],
		[{"t": "drowned", "n": 16, "i": 0.9, "d": 0.0, "p": -1}, {"t": "serpent", "n": 1, "i": 1.0, "d": 6.0, "p": 2}, {"t": "assassin", "n": 10, "i": 1.0, "d": 10.0, "p": [1, 3]}, {"t": "shaman", "n": 6, "i": 1.5, "d": 14.0, "p": [0, 2]}],
	],
	[
		[{"t": "goblin", "n": 16, "i": 0.75, "d": 0.0}],
		[{"t": "imp", "n": 8, "i": 1.1, "d": 0.0, "p": 1}, {"t": "goblin", "n": 12, "i": 0.7, "d": 3.0}],
		[{"t": "orc", "n": 8, "i": 1.4, "d": 0.0, "p": [0, 1]}, {"t": "imp", "n": 8, "i": 1.0, "d": 4.0, "p": 2}],
		[{"t": "goblin", "n": 16, "i": 0.6, "d": 0.0, "p": 3}, {"t": "wolf", "n": 12, "i": 0.6, "d": 4.0, "p": [0, 1]}],
		[{"t": "shield", "n": 7, "i": 1.6, "d": 0.0}, {"t": "imp", "n": 12, "i": 0.8, "d": 3.0, "p": [1, 2]}],
		[{"t": "assassin", "n": 12, "i": 0.9, "d": 0.0, "p": [0, 1, 2]}, {"t": "shaman", "n": 6, "i": 1.5, "d": 4.0, "p": 1}],
		[{"t": "ogre", "n": 2, "i": 6.0, "d": 0.0, "p": [0, 1]}, {"t": "imp", "n": 14, "i": 0.7, "d": 3.0, "p": [2, 3]}],
		[{"t": "necro", "n": 4, "i": 4.5, "d": 0.0, "p": [0, 1]}, {"t": "orc", "n": 12, "i": 1.1, "d": 3.0, "p": [0, 2]}],
		[{"t": "wolf", "n": 26, "i": 0.4, "d": 0.0, "p": -1}, {"t": "imp", "n": 8, "i": 1.0, "d": 5.0, "p": -1}],
		[{"t": "shield", "n": 12, "i": 1.2, "d": 0.0, "p": [0, 1, 2]}, {"t": "imp", "n": 14, "i": 0.7, "d": 5.0, "p": 3}],
		[{"t": "assassin", "n": 18, "i": 0.7, "d": 0.0, "p": -1}, {"t": "necro", "n": 3, "i": 5.0, "d": 3.0, "p": [0, 1]}],
		[{"t": "ogre", "n": 4, "i": 5.0, "d": 0.0, "p": [0, 1, 2]}, {"t": "shaman", "n": 8, "i": 1.3, "d": 3.0, "p": [0, 1]}, {"t": "imp", "n": 14, "i": 0.7, "d": 8.0, "p": -1}],
		[{"t": "orc", "n": 18, "i": 0.8, "d": 0.0, "p": -1}, {"t": "wolf", "n": 18, "i": 0.6, "d": 5.0, "p": -1}],
		[{"t": "shield", "n": 14, "i": 1.0, "d": 0.0, "p": -1}, {"t": "necro", "n": 5, "i": 3.5, "d": 3.0, "p": [0, 1, 2]}, {"t": "wolf", "n": 20, "i": 0.5, "d": 10.0, "p": -1}],
		[{"t": "imp", "n": 18, "i": 0.7, "d": 0.0, "p": -1}, {"t": "golem", "n": 1, "i": 1.0, "d": 6.0}, {"t": "ogre", "n": 2, "i": 8.0, "d": 14.0, "p": [1, 2]}, {"t": "assassin", "n": 12, "i": 1.0, "d": 12.0, "p": [1, 3]}],
	],
	[
		[{"t": "goblin", "n": 18, "i": 0.7, "d": 0.0}],
		[{"t": "corpse", "n": 7, "i": 1.3, "d": 0.0, "p": 1}, {"t": "goblin", "n": 12, "i": 0.7, "d": 3.0}],
		[{"t": "wisp", "n": 10, "i": 0.9, "d": 0.0, "p": 2}, {"t": "wolf", "n": 10, "i": 0.6, "d": 4.0, "p": [0, 1]}],
		[{"t": "bull", "n": 4, "i": 3.0, "d": 0.0, "p": [0, 3]}, {"t": "corpse", "n": 8, "i": 1.2, "d": 3.0, "p": 1}],
		[{"t": "bat", "n": 16, "i": 0.7, "d": 0.0, "p": 3}, {"t": "shaman", "n": 6, "i": 1.4, "d": 3.0, "p": [0, 2]}],
		[{"t": "corpse", "n": 12, "i": 1.0, "d": 0.0, "p": [0, 1, 2]}, {"t": "wisp", "n": 10, "i": 0.8, "d": 5.0, "p": 3}],
		[{"t": "shield", "n": 9, "i": 1.4, "d": 0.0, "p": [0, 1]}, {"t": "bull", "n": 4, "i": 2.8, "d": 4.0, "p": 2}, {"t": "bat", "n": 10, "i": 0.8, "d": 7.0, "p": [1, 3]}],
		[{"t": "necro", "n": 4, "i": 4.5, "d": 0.0, "p": [0, 2]}, {"t": "corpse", "n": 12, "i": 1.0, "d": 3.0, "p": [1, 3]}],
		[{"t": "wolf", "n": 24, "i": 0.4, "d": 0.0, "p": -1}, {"t": "wisp", "n": 14, "i": 0.7, "d": 4.0, "p": -1}, {"t": "bat", "n": 10, "i": 0.8, "d": 8.0, "p": -1}],
		[{"t": "ogre", "n": 3, "i": 5.0, "d": 0.0, "p": [0, 1, 2]}, {"t": "bull", "n": 6, "i": 2.4, "d": 4.0, "p": [1, 3]}],
		[{"t": "assassin", "n": 16, "i": 0.7, "d": 0.0, "p": -1}, {"t": "shaman", "n": 8, "i": 1.3, "d": 3.0, "p": [0, 2]}, {"t": "bat", "n": 14, "i": 0.8, "d": 6.0, "p": -1}],
		[{"t": "bull", "n": 8, "i": 2.0, "d": 0.0, "p": -1}, {"t": "corpse", "n": 14, "i": 0.9, "d": 4.0, "p": -1}],
		[{"t": "shield", "n": 12, "i": 1.1, "d": 0.0, "p": -1}, {"t": "necro", "n": 4, "i": 4.0, "d": 3.0, "p": [0, 1, 2]}, {"t": "wisp", "n": 14, "i": 0.7, "d": 8.0, "p": -1}],
		[{"t": "ogre", "n": 4, "i": 4.5, "d": 0.0, "p": -1}, {"t": "bull", "n": 6, "i": 2.2, "d": 4.0, "p": [0, 2]}, {"t": "corpse", "n": 14, "i": 0.9, "d": 9.0, "p": -1}],
		[{"t": "corpse", "n": 14, "i": 0.9, "d": 0.0, "p": -1}, {"t": "treant", "n": 1, "i": 1.0, "d": 6.0}, {"t": "bull", "n": 5, "i": 2.6, "d": 12.0, "p": [1, 3]}, {"t": "wisp", "n": 14, "i": 0.8, "d": 16.0, "p": [2, 3]}],
	],
]


## Chế độ Vô tận: hết các đợt có sẵn thì dùng lại nửa sau của màn, mỗi đợt một đông hơn, cứ 5 đợt lại có trùm.
const ENDLESS_BOSS := ["chief", "wolfking", "king", "serpent", "golem", "treant"]
const ENDLESS_CAP := 30   # một nhóm không đông hơn số này, kẻo giật hình

## Đợt thêm thứ k (từ 0) của chế độ Vô tận; base là các đợt có sẵn của màn.
static func more(base: Array, k: int) -> Array:
	var half: int = base.size() / 2
	var out := []
	for g in base[half + k % (base.size() - half)]:
		if Data.ENEMIES[g.t].get("boss", false):
			continue
		var q: Dictionary = g.duplicate()
		q.n = maxi(g.n, mini(ceili(g.n * (1.0 + 0.06 * (k + 1))), ENDLESS_CAP))
		out.append(q)
	if k % 5 == 4:
		out.append({"t": ENDLESS_BOSS[(k / 5) % ENDLESS_BOSS.size()], "n": 1 + k / 25, "i": 8.0, "d": 6.0})
	return out


## Quái đợt idx (từ 0) trong n đợt trâu hơn hay nhẹ hơn mấy lần so với độ trâu chung của màn.
static func swell(map: Dictionary, idx: int, n: int, hard := false) -> float:
	if not SWELL.has(map.id):
		return 1.0
	var u := clampf(idx / maxf(n - 1.0, 1.0), 0.0, 1.0)
	return lerpf(1.0 - DIP * smoothstep(0.0, 0.2, u), 1.0 + float(SWELL[map.id]) * (SWELL_HARD if hard else 1.0), smoothstep(0.55, 1.0, u))


## Quái loại kind ở màn này chạy bằng mấy phần tốc độ gốc.
static func calm(map: Dictionary, kind: String, mode: String) -> float:
	if mode == "hard" or not kind in SWIFT:
		return 1.0
	return remap(clampi(map.num, CALM[1], CALM[2]), CALM[1], CALM[2], CALM[0], 1.0)


## Thưởng gọi sớm khi còn sec giây và đã gọi wave đợt.
static func early(sec: float, wave: int) -> int:
	return ceili(maxf(sec, 0.0) * (EARLY[0] + EARLY[1] * mini(wave, EARLY[2])))


## Mức Khó: loại quái làm tinh nhuệ ở đợt idx và số con, rỗng nếu đợt đó không có. Chọn loại trâu nhất, trừ trùm.
static func elites(waves: Array, idx: int) -> Array:
	if idx < ELITE_FROM:
		return []
	var best := ""
	for g in waves[idx]:
		var q: Dictionary = Data.ENEMIES[g.t]
		if not q.get("boss", false) and (best == "" or q.hp > Data.ENEMIES[best].hp):
			best = g.t
	return [] if best == "" else [best, 1 if idx * 2 < waves.size() else 2]


## Tổng hợp một đợt thành [[loại, số lượng], ...] để xem trước.
static func summary(map: Dictionary, idx: int) -> Array:
	var out := []
	for g in map.waves[idx]:
		var hit := false
		for o in out:
			if o[0] == g.t:
				o[1] += g.n
				hit = true
		if not hit:
			out.append([g.t, g.n])
	return out


## Các ngả đường mà nhóm quái g đi: p là một số, một mảng, hoặc -1 = mọi ngả.
static func lanes(g: Dictionary, n_paths: int) -> Array:
	var p = g.get("p", 0)
	return p if p is Array else ([p] if p >= 0 else range(n_paths))


## Các ngả đường có quái đi trong đợt idx.
## detour: {ngả bị ngập: ngả đi thay}.
static func entries(map: Dictionary, idx: int, n_paths: int, detour := {}) -> Array:
	var out := []
	for g in map.waves[idx]:
		for q in lanes(g, n_paths):
			var k: int = detour.get(q, q)
			if not out.has(k):
				out.append(k)
	return out
