extends RefCounted
## Danh sách nhân vật: thân KayKit nào, giữ mảnh nào, đổi màu gì, đeo thêm gì.
## tools/bake_cast.gd đọc bảng này và đúc mỗi nhân vật thành một lưới duy nhất trong models/cast/.
## Sửa ở đây xong thì chạy lại công cụ đó.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Regalia = preload("res://scripts/view/regalia.gd")
const Dread = preload("res://scripts/view/dread.gd")

const GOLD := Color("#f0c04a")
const STEEL := Color("#c3ccd6")
const WOOD := Color("#7d5230")
const STRAW := Color("#ecd9a0")
const RED := Color("#c5362a")
const OGRE := Color("#5c6b3a")
const OGRE_OLD := Color("#4d5c45")
const IRON := Color("#6a6f7a")
## Đá núi lửa và ba độ nóng của dung nham (alpha càng nhỏ càng tự sáng).
const ROCK := Color("#3a3032")
const ROCK_TOP := Color("#6b5a56")
const LAVA := Color(1.0, 0.36, 0.05, 0.25)
## Hướng dùi trống theo trục của xương tay cầm (phải, trái): gần thẳng theo cẳng tay để chĩa tới trước mặt.
const STICK := [Vector3(0.62, 0.70, 0.35), Vector3(-0.68, 0.60, 0.40)]
const LAVA_HOT := Color(1.0, 0.62, 0.14, 0.1)
## Quái núi tuyết: da và vảy tê tê, băng (alpha nhỏ thì tự sáng), da và lông quỷ tuyết.
const SCALE_SKIN := Color("#c9925a")
const SCALE := Color("#b0622a")
const ICE := Color(0.24, 0.62, 0.92, 0.72)
const ICE_HOT := Color(0.50, 0.86, 1.0, 0.55)
const FROST_SKIN := Color("#3e5a86")
const YETI_SKIN := Color("#8fd0ea")
const YETI_FUR := Color("#7a5cc0")   # lông tím cho nổi trên nền tuyết
const WARDER_BULK := {"hips": Vector3(1.20, 1.0, 1.25), "spine": Vector3(1.30, 1.0, 1.30), "chest": Vector3(1.35, 1.0, 1.25), "upperarm": Vector3(1.0, 1.55, 1.55), "lowerarm": Vector3(1.0, 1.5, 1.5), "hand": Vector3(1.2, 1.4, 1.4), "upperleg": Vector3(1.3, 1.0, 1.35), "lowerleg": Vector3(1.35, 1.0, 1.35)}
const WARDER_DYE := [["Arm", 0.0, 1.0, FROST_SKIN], ["Arm", -1, -1, FROST_SKIN], ["", 0.0, 1.0, Color("#2b3450")], ["", -1, -1, Color("#4a556e")]]
const YETI_DYE := [["Arm", 0.0, 1.0, YETI_SKIN], ["Arm", -1, -1, YETI_SKIN], ["", 0.0, 1.0, Color("#4a3a86")], ["", -1, -1, Color("#4a3a86")]]

## Quái rừng già: da người chết, da trâu, vỏ cây, rêu, nhựa cây tự sáng.
const DEAD_SKIN := Color("#93ab94")
const HIDE := Color("#4d464c")
const HIDE_DARK := Color("#433d42")
const BARK := Color("#5e4731")
const BARK_TOP := Color("#8a7448")
const MOSS := Color("#6f8f3e")
const SAP := Color(0.55, 1.0, 0.26, 0.20)
const SAP_HOT := Color(0.70, 1.0, 0.18, 0.08)

## Dáng người: bộ KayKit gốc đầu to bằng nửa thân, ở đây thu đầu, kéo dài chân tay và thân khi đúc.
## Mỗi xương: co giãn theo trục riêng (y = dọc xương). Chiều cao tổng giữ như cũ. Sửa thì phải đúc lại TẤT CẢ, kể cả rig.
const HEAD := 0.56
const LEG := 1.75
const TRUNK := 1.16
const ARM := 1.22
const SLIM := 0.90
const BUILD := {"hips": Vector3(SLIM, 1.0, SLIM), "spine": Vector3(SLIM, TRUNK, SLIM), "chest": Vector3(SLIM, TRUNK, SLIM), "head": Vector3.ONE * HEAD,
	"upperarm.l": Vector3(SLIM, ARM, SLIM), "upperarm.r": Vector3(SLIM, ARM, SLIM), "lowerarm.l": Vector3(SLIM, ARM, SLIM), "lowerarm.r": Vector3(SLIM, ARM, SLIM),
	"upperleg.l": Vector3(SLIM, LEG, SLIM), "upperleg.r": Vector3(SLIM, LEG, SLIM), "lowerleg.l": Vector3(SLIM, LEG, SLIM), "lowerleg.r": Vector3(SLIM, LEG, SLIM)}

## Luật đổi màu: [mảnh ("" = mọi mảnh), sắc độ từ, đến (hoặc -1,-1 = vùng xám), màu mới (null = giữ nguyên, vd da mặt)], luật đầu tiên khớp thì dùng.
## Số thứ năm (nếu có): độ ánh kim.
const CAST := {
	"soldier_0": {"base": "Rogue", "scale": 0.45, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["", 0.38, 0.58, Color("#a5502e")], ["", -1, -1, Color("#8a6a48")]], "gear": ["hat", "spear", "rattan"]},
	"soldier_1": {"base": "Rogue", "scale": 0.46, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg", "Rogue_Cape"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["Cape", 0.0, 1.0, Color("#8f2a20")], ["", 0.38, 0.58, Color("#b8352a")], ["", -1, -1, Color("#d0a146")]], "gear": ["maloi:#a8342a:#7a4a28", "spear", "shield_red", "shoulder:r:#c5362a:#f0c04a", "shoulder:l:#c5362a:#f0c04a"]},
	"soldier_2": {"base": "Knight", "scale": 0.47, "parts": ["Knight_Arm", "Knight_Body", "Knight_Head", "Knight_Leg", "Knight_Cape"],
		"dye": [["Leg", -1, -1, Color("#5a4030")], ["Arm", -1, -1, Color("#a83a2c")], ["Head", 0.08, 0.12, Color("#1c1512")], ["Head", 0.05, 0.08, null], ["Head", 0.4, 0.7, Color("#1c1512")], ["Cape", 0.0, 1.0, Color("#a02a20")], ["", 0.9, 1.0, Color("#c5362a")], ["", -1, -1, Color("#c08f3e"), 0.6]], "gear": ["maloi:#a8342a:#f0c04a", "spear", "shield_red"]},
	"soldier_3": {"base": "Knight", "scale": 0.52, "parts": ["Knight_Arm", "Knight_Body", "Knight_Head", "Knight_Leg", "Knight_Cape"],
		"dye": [["Leg", -1, -1, Color("#3c5068")], ["Head", 0.08, 0.12, Color("#1c1512")], ["Head", 0.05, 0.08, null], ["Head", 0.4, 0.7, Color("#1c1512")], ["Cape", 0.0, 1.0, Color("#1f5f94")], ["", 0.9, 1.0, Color("#2f7fc0")], ["", -1, -1, Color("#9fb4c8"), 0.6]], "gear": ["maloi:#2a5f8c:#dfe5ec", "spear_long", "shield_tower"]},
	"soldier_4": {"base": "Barbarian", "scale": 0.48, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#2a1d18")], ["", 0.5, 0.7, Color("#7a2230")], ["", -1, -1, Color("#6b4a38")]], "gear": ["topknot", "headband", "sabre_r", "sabre_l"]},
	"reinf": {"base": "Barbarian", "scale": 0.45, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg", "1H_Axe$"],
		"dye": [["1H_Axe", 0.5, 0.7, Color("#8b98a5")], ["Head", -1, -1, Color("#3a2a20")], ["", 0.5, 0.7, Color("#5f8a3c")], ["", -1, -1, Color("#8c7a55")]], "gear": ["hat", "rattan"]},
	# Tướng: "gear" là đồ chung cả ba bậc, số bậc thay vào chỗ "%"; "more" là đồ thêm từ bậc 2, bậc 3 (xem suit()).
	"hero": {"base": "Knight", "scale": 0.60, "parts": ["Knight_Arm", "Knight_Body", "Knight_Head", "Knight_Leg"],
		"dye": [["Head", 0.08, 0.12, Color("#1c1512")], ["Head", 0.05, 0.08, null], ["Head", 0.4, 0.7, Color("#1c1512")], ["Head", -1, -1, Color("#1c1512")], ["Leg", -1, -1, Color("#2b3140")], ["Leg", 0.0, 1.0, Color("#3a2a2a")], ["", 0.0, 1.0, Color("#15808a")], ["", -1, -1, Color("#15808a")]],
		"gear": ["p_head:%", "p_glaive:%", "t_vest:#dc9a40:#f0c04a:%", "t_belly:#dc9a40:%", "t_belt:#8f1f1c:#f0c04a:%", "t_skirt:#15808a:#f0c04a:0.30:7:%", "t_cape:#d2382b:#f0c04a:tron:%", "t_pad:r:#15808a:#f0c04a:%", "t_pad:l:#15808a:#f0c04a:%", "t_cuff:r:#8f1f1c:#f0c04a:%", "t_cuff:l:#8f1f1c:#f0c04a:%"],
		"more": [["t_medal:#c3ccd6:#f0c04a:%", "t_tassets:#dc9a40:#f0c04a:%"], ["t_greave:r:#dc9a40:#f0c04a:%", "t_greave:l:#dc9a40:#f0c04a:%"]]},
	"hero_nguyet": {"base": "Rogue", "scale": 0.57, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#33263f")], ["Head", -1, -1, Color("#1d1614")], ["Leg", 0.0, 0.047, Color("#4a4590")], ["Leg", 0.047, 0.056, Color("#e4e8fb")], ["Arm", 0.0, 0.2, Color("#f3c7a2")], ["", 0.38, 0.62, Color("#e4e8fb")], ["Body", 0.0, 1.0, Color("#e4e8fb")], ["", -1, -1, Color("#c9cfe8")]],
		"gear": ["n_head:%", "n_bow:%", "t_coat:#e4e8fb:#e8527f:%", "t_waist:#e4e8fb:%", "t_sash:#e8527f:#f0c04a:%", "t_skirt:#4a48b4:#d6dfee:0.42:4:%", "n_quiver:%", "t_cuff:r:#4a48b4:#d6dfee:%", "t_cuff:l:#4a48b4:#d6dfee:%"],
		"more": [["n_hat:%", "t_pad:r:#4a48b4:#d6dfee:%", "t_pad:l:#4a48b4:#d6dfee:%"], ["t_medal:#d6dfee:#f0c04a:1", "t_greave:r:#4a48b4:#d6dfee:%", "t_greave:l:#4a48b4:#d6dfee:%"]]},
	"hero_son": {"base": "Barbarian", "scale": 0.70, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.12, 1.0, 1.12), "spine": Vector3(1.18, 1.0, 1.16), "chest": Vector3(1.20, 1.0, 1.14), "upperarm": Vector3(1.0, 1.25, 1.25), "lowerarm": Vector3(1.0, 1.25, 1.25), "hand": Vector3(1.1, 1.15, 1.15), "upperleg": Vector3(1.15, 1.0, 1.15), "lowerleg": Vector3(1.18, 1.0, 1.18)},
		"dye": [["Head", -1, -1, Color("#33241b")], ["Body", 0.0, 1.0, Color("#8c2a22")], ["Leg", 0.0, 1.0, Color("#5b3324")], ["", 0.5, 0.7, Color("#8c2a22")], ["", -1, -1, Color("#5b3324")]],
		"gear": ["s_head:%", "s_maul:%", "s_shield:%", "t_vest:#dc9a40:#f0c04a:%", "t_belly:#dc9a40:%", "t_belt:#2f7d68:#f0c04a:%", "t_skirt:#8c2a22:#f0c04a:0.27:7:%", "t_tassets:#dc9a40:#f0c04a:%", "t_pad:r:#dc9a40:#f0c04a:%", "t_pad:l:#dc9a40:#f0c04a:%", "t_cuff:r:#8c2a22:#dc9a40:%", "t_cuff:l:#8c2a22:#dc9a40:%"],
		"more": [["t_medal:#2f7d68:#f0c04a:%", "t_greave:r:#dc9a40:#f0c04a:%", "t_greave:l:#dc9a40:#f0c04a:%"], ["t_cape:#2f7d68:#f0c04a:tron:%"]]},
	"hero_van": {"base": "Mage", "scale": 0.58, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg"],
		"dye": [["Head", -1, -1, Color("#eef3f9")], ["Head", 0.0, 1.0, null], ["Leg", 0.0, 1.0, Color("#3b6fa8")], ["Leg", -1, -1, Color("#3b6fa8")], ["", 0.62, 0.8, Color("#eef3fa")], ["", 0.45, 0.62, Color("#eef3fa")], ["Body", 0.0, 1.0, Color("#eef3fa")], ["", -1, -1, Color("#d5e2ef")]],
		"gear": ["b_head:%", "b_staff:%", "t_coat:#eef3fa:#3f8fd0:%", "t_waist:#eef3fa:%", "b_mantle:%", "t_sash:#2f7fc4:#f0c04a:%", "t_skirt:#eef3fa:#3f8fd0:0.50:6:%", "t_sleeve:r:#eef3fa:#3f8fd0:%", "t_sleeve:l:#eef3fa:#3f8fd0:%", "b_gourd:%"],
		"more": [["t_cape:#7fc0ea:#f6f9fd:tron:%"], ["t_pad:r:#2f7fc4:#f0c04a:2", "t_pad:l:#2f7fc4:#f0c04a:2"]]},
	"hero_hac": {"base": "Rogue", "scale": 0.56, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["Head", -1, -1, Color("#1a1518")], ["Leg", 0.0, 1.0, Color("#262230")], ["Leg", -1, -1, Color("#4b4660")], ["Arm", 0.0, 0.2, Color("#332d44")], ["", 0.38, 0.62, Color("#332d44")], ["Body", 0.0, 1.0, Color("#332d44")], ["", -1, -1, Color("#4b4660")]],
		"gear": ["h_head:%", "h_scarf:%", "h_blade:r:%", "h_blade:l:%", "t_coat:#332d44:#d2382b:%", "t_waist:#332d44:%", "h_harness:%", "t_belt:#8f1f1c:#d6dfee:%", "t_skirt:#332d44:#d2382b:0.32:6:%", "t_cuff:r:#4b5168:#d2382b:%", "t_cuff:l:#4b5168:#d2382b:%"],
		"more": [["t_pad:r:#4b5168:#d2382b:%", "t_pad:l:#4b5168:#d2382b:%"], ["t_cape:#262230:#d2382b:xe:%", "t_greave:r:#4b5168:#d2382b:%", "t_greave:l:#4b5168:#d2382b:%"]]},
	"bowman": {"base": "Rogue", "scale": 0.40, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg", "2H_Crossbow"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["Crossbow", -1, -1, Color("#8a8f98")], ["", 0.38, 0.58, Color("#3f7a4a")]], "gear": ["hat"]},
	# người trong tháp: pháp sư theo cấp tháp, người nạp đá, người kéo tời, người châm ngòi
	"wizard": {"base": "Mage", "scale": 0.42, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#6fdcff")], ["Cape", 0.0, 1.0, Color("#27488f")], ["Head", -1, -1, Color("#dfe4ea")], ["", 0.62, 0.8, Color("#3a68c0")], ["", 0.45, 0.62, Color("#d8b45a")]], "gear": ["turban:#2f59ad:#6fdcff", "beard"]},
	"wizard_gold": {"base": "Mage", "scale": 0.43, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#7fe6ff")], ["Cape", 0.0, 1.0, Color("#b3372a")], ["Head", -1, -1, Color("#eef1f5")], ["", 0.62, 0.8, Color("#c8452f")], ["", 0.45, 0.62, Color("#f0c04a")]], "gear": ["turban:#e0b048:#c8452f", "beard", "shoulder:r:#b3372a:#f0c04a", "shoulder:l:#b3372a:#f0c04a"]},
	"wizard_ice": {"base": "Mage", "scale": 0.44, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#d6f6ff")], ["Cape", 0.0, 1.0, Color("#cfe9f8")], ["Head", -1, -1, Color("#f4f8fc")], ["", 0.62, 0.8, Color("#8cc8ea")], ["", 0.45, 0.62, Color("#e9f6ff")]], "gear": ["turban:#dcedf6:#8fdcff", "beard"]},
	"wizard_storm": {"base": "Mage", "scale": 0.44, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#d08aff")], ["Cape", 0.0, 1.0, Color("#3b2468")], ["Head", -1, -1, Color("#c9c2d8")], ["", 0.62, 0.8, Color("#6a3cc0")], ["", 0.45, 0.62, Color("#e0b048")]], "gear": ["turban:#55309a:#d08aff", "beard", "shoulder:r:#3b2468:#c9b8e8", "shoulder:l:#3b2468:#c9b8e8"]},
	"loader": {"base": "Barbarian", "scale": 0.42, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#2a1d18")], ["", 0.5, 0.7, Color("#b5722c")], ["", -1, -1, Color("#7d6248")]], "gear": ["headband"]},
	"winder": {"base": "Rogue", "scale": 0.40, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["", 0.38, 0.58, Color("#8a4a2c")]], "gear": ["hat"]},
	"gunner": {"base": "Rogue", "scale": 0.40, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["", 0.38, 0.58, Color("#a02a20")], ["", -1, -1, Color("#c9a050")]], "gear": ["maloi:#5a3320:#6a6f7a", "torch"]},
	# người đánh trống, đôi giã trống đồng, thầy thuốc và thầy độc
	"drummer": {"base": "Barbarian", "scale": 0.42, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#2a1d18")], ["", 0.5, 0.7, Color("#c23a2a")], ["", -1, -1, Color("#5d4234")]], "gear": ["topknot", "headband", "drumstick_r", "drumstick_l", "apron:#c23a2a:#f0c04a"]},
	"drummer_war": {"base": "Barbarian", "scale": 0.45, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#2a1d18")], ["", 0.5, 0.7, Color("#8c1d16")], ["", -1, -1, Color("#6a2a20")]], "gear": ["maloi:#a8342a:#f0c04a", "drumstick_r", "drumstick_l", "shoulder:r:#b3261c:#f0c04a", "shoulder:l:#b3261c:#f0c04a", "mirror", "apron:#e0b048:#f0c04a"]},
	"pounder": {"base": "Barbarian", "scale": 0.42, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#231815")], ["", 0.5, 0.7, Color("#3f7f70")], ["", -1, -1, Color("#7a5a34")]], "gear": ["topknot", "feather_crown", "pestle", "skirt:x:#c98a3a:#4f8a76", "bracer:r:#b98a42:#f0c04a", "bracer:l:#b98a42:#f0c04a"]},
	"herbalist": {"base": "Mage", "scale": 0.42, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg"],
		"dye": [["Head", -1, -1, Color("#e4e6ea")], ["", 0.62, 0.8, Color("#5f8a3c")], ["", 0.45, 0.62, Color("#d8c48a")]], "gear": ["turban:#6b4322:#c9a050", "beard", "ladle"]},
	"poisoner": {"base": "Mage", "scale": 0.44, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape"],
		"dye": [["Cape", 0.0, 1.0, Color("#4c2c5e")], ["Head", -1, -1, Color("#2a2430")], ["", 0.62, 0.8, Color("#5b3a72")], ["", 0.45, 0.62, Color("#8fd23a")]], "gear": ["turban:#3a2148:#9be84a", "veil", "ladle", "shoulder:r:#4c2c5e:#9be84a", "shoulder:l:#4c2c5e:#9be84a"]},

	"goblin": {"base": "Skeleton_Minion", "scale": 0.40, "parts": ["Skeleton_Minion"], "props": [["Skeleton_Blade", "handslot.r"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#ffc21a")], ["Cloak", 0.0, 1.0, Color("#5f8a4a")], ["", 0.0, 0.055, Color("#4f7a3c")]], "gear": []},
	"orc": {"base": "Skeleton_Warrior", "scale": 0.48, "parts": ["Skeleton_Warrior"], "props": [["Skeleton_Axe", "handslot.r"], ["Skeleton_Shield_Small_A", "handslot.l"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#ff4a2a")]], "gear": []},
	"shield": {"base": "Skeleton_Warrior", "scale": 0.50, "parts": ["Skeleton_Warrior"], "props": [["Skeleton_Blade", "handslot.r"], ["Skeleton_Shield_Large_A", "handslot.l"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#ff4a2a")], ["", 0.9, 1.0, Color("#35608f")], ["Cloak", 0.0, 1.0, Color("#35608f")], ["Shield", -1, -1, Color("#7f93aa")], ["Helmet", -1, -1, Color("#7f93aa")]], "gear": []},
	"shaman": {"base": "Skeleton_Mage", "scale": 0.45, "parts": ["Skeleton_Mage"], "props": [["Skeleton_Staff", "handslot.r"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#7dff6a")], ["", 0.88, 1.0, Color("#3f9a52")]], "gear": ["orb_green"]},
	"necro": {"base": "Skeleton_Mage", "scale": 0.55, "parts": ["Skeleton_Mage"], "props": [["Skeleton_Staff", "handslot.r"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#d070ff")], ["", 0.88, 1.0, Color("#5a2f8a")], ["", 0.0, 0.055, Color("#3a2450")]], "gear": ["orb_purple", "shoulder:r:#4a2f66:#c9b8e8", "shoulder:l:#4a2f66:#c9b8e8"]},
	"assassin": {"base": "Skeleton_Rogue", "scale": 0.44, "parts": ["Skeleton_Rogue"], "props": [["Skeleton_Blade", "handslot.r"], ["Skeleton_Blade", "handslot.l"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#ff3a3a")], ["", 0.88, 1.0, Color("#33304a")]], "gear": []},
	"ogre": {"base": "Barbarian", "scale": 0.92, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.30, 1.0, 1.35), "spine": Vector3(1.45, 1.0, 1.55), "chest": Vector3(1.42, 1.0, 1.40), "upperarm": Vector3(1.0, 1.75, 1.75), "lowerarm": Vector3(1.0, 1.65, 1.65), "wrist": Vector3(1.0, 1.5, 1.5), "hand": Vector3(1.25, 1.45, 1.45), "upperleg": Vector3(1.40, 1.0, 1.45), "lowerleg": Vector3(1.40, 1.0, 1.40), "foot": Vector3(1.35, 1.0, 1.25), "toes": Vector3(1.35, 1.0, 1.15)},
		"dye": [["Arm", 0.5, 0.7, OGRE], ["Arm", -1, -1, OGRE], ["", 0.5, 0.7, Color("#4a3426")], ["", -1, -1, Color("#4b3d33")]], "gear": ["ogre_head", "belly", "club"]},
	"chief": {"base": "Barbarian", "scale": 0.92, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.35, 1.0, 1.40), "spine": Vector3(1.50, 1.0, 1.60), "chest": Vector3(1.55, 1.0, 1.45), "upperarm": Vector3(1.0, 1.9, 1.9), "lowerarm": Vector3(1.0, 1.8, 1.8), "wrist": Vector3(1.0, 1.6, 1.6), "hand": Vector3(1.25, 1.5, 1.5), "upperleg": Vector3(1.45, 1.0, 1.5), "lowerleg": Vector3(1.50, 1.0, 1.45), "foot": Vector3(1.4, 1.0, 1.25), "toes": Vector3(1.4, 1.0, 1.15)},
		"dye": [["Arm", 0.0, 1.0, Dread.SKIN], ["Arm", -1, -1, Dread.SKIN], ["", 0.0, 1.0, Color("#4a2a20")], ["", -1, -1, Color("#3b2b25")]],
		"gear": ["d_ogre_head", "d_ogre_chest", "d_ogre_belly", "d_ogre_skirt", "d_ogre_pad:r", "d_ogre_pad:l", "d_ogre_cuff:r", "d_ogre_cuff:l", "d_ogre_boot:r", "d_ogre_boot:l", "d_ogre_club"]},
	"king": {"base": "Skeleton_Warrior", "scale": 0.92, "parts": ["Skeleton_Warrior_Arm", "Skeleton_Warrior_Body", "Skeleton_Warrior_Head", "Skeleton_Warrior_Jaw", "Skeleton_Warrior_Leg", "Skeleton_Warrior_Eyes", "Skeleton_Warrior_Cloak"],
		"bulk": {"chest": Vector3(1.22, 1.0, 1.15), "spine": Vector3(1.10, 1.0, 1.10), "head": Vector3(1.18, 1.18, 1.18), "upperarm": Vector3(1.0, 1.25, 1.25), "lowerarm": Vector3(1.0, 1.2, 1.2), "lowerleg": Vector3(1.15, 1.0, 1.15)},
		"dye": [["Eyes", 0.0, 1.0, Dread.SOUL_HOT], ["", 0.9, 1.0, Color("#34194f")], ["Cloak", 0.0, 1.0, Color("#34194f")]],
		"gear": ["d_king_crown", "d_king_chest", "d_king_cape", "d_king_pad:r", "d_king_pad:l", "d_king_sword", "t_belly:#4b5168:3", "t_belt:#34194f:#f0c04a:3", "t_skirt:#34194f:#f0c04a:0.42:5:3", "t_tassets:#4b5168:#f0c04a:3", "t_cuff:r:#4b5168:#f0c04a:3", "t_cuff:l:#4b5168:#f0c04a:3", "t_greave:r:#4b5168:#f0c04a:3", "t_greave:l:#4b5168:#f0c04a:3"]},
	"drowned": {"base": "Skeleton_Rogue", "scale": 0.47, "parts": ["Skeleton_Rogue"], "props": [["Skeleton_Axe", "handslot.r"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#7dffe0")], ["Axe", -1, -1, Color("#5f7a72")], ["", 0.88, 1.0, Color("#2f5f52")], ["", 0.056, 0.2, Color("#86bfa6")], ["", -1, -1, Color("#86bfa6")]], "gear": ["weeds"]},
	"imp": {"base": "Skeleton_Minion", "scale": 0.43, "parts": ["Skeleton_Minion"],
		"dye": [["Cloak", 0.0, 1.0, Color("#e0521a")], ["", -1, -1, Color("#40302e")], ["", 0.0, 0.3, Color("#40302e")]], "gear": ["flame_head", "ember_club"]},
	"golem": {"base": "Barbarian", "scale": 1.0, "parts": [], "dye": [],
		"gear": ["d_fire_head", "d_fire_chest", "d_fire_belly", "d_fire_hips", "d_fire_arm:r", "d_fire_arm:l", "d_fire_fore:r", "d_fire_fore:l", "d_fire_fist:r", "d_fire_fist:l", "d_fire_thigh:r", "d_fire_thigh:l", "d_fire_shin:r", "d_fire_shin:l", "d_fire_foot:r", "d_fire_foot:l"]},
	# quái núi tuyết: Tê Tê Tinh đào đất, Ma Tuyết đóng băng trụ, Quỷ Khiên Băng (và lúc khiên đã vỡ), Quỷ Hai Đầu tách đôi
	"digger": {"base": "Barbarian", "scale": 0.60, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.20, 1.0, 1.25), "spine": Vector3(1.30, 1.0, 1.40), "chest": Vector3(1.25, 1.0, 1.30), "upperarm": Vector3(1.0, 1.45, 1.45), "lowerarm": Vector3(1.0, 1.55, 1.55), "hand": Vector3(1.2, 1.4, 1.4), "upperleg": Vector3(1.25, 1.0, 1.3), "lowerleg": Vector3(1.25, 1.0, 1.25)},
		"dye": [["Arm", 0.0, 1.0, SCALE_SKIN], ["Arm", -1, -1, SCALE_SKIN], ["", 0.0, 1.0, SCALE_SKIN], ["", -1, -1, Color("#8a5a34")]],
		"gear": ["tete_head", "tete_back", "tete_tail", "tete_claw_r", "tete_claw_l", "tete_arm:r", "tete_arm:l"]},
	"witch": {"base": "Rogue", "scale": 0.54, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head"],
		"dye": [["Head", 0.0, 0.054, Color("#17131f")], ["Head", 0.054, 0.2, Color("#c4e2f4")], ["Head", -1, -1, Color("#17131f")], ["", 0.054, 0.12, Color("#c4e2f4")], ["", 0.0, 1.0, Color("#2b52b8")], ["", -1, -1, Color("#e6f3fb")]],
		"gear": ["snow_hair", "ice_crown", "snow_gown", "mantle:#e6f3fb:#7fd6ff", "ice_staff"]},
	"warder": {"base": "Barbarian", "scale": 0.62, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"], "bulk": WARDER_BULK,
		"dye": WARDER_DYE, "gear": ["frost_head", "frost_fur", "ice_pad:r", "ice_pad:l", "ice_wall", "ice_mace"]},
	"warder_bare": {"base": "Barbarian", "scale": 0.62, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"], "bulk": WARDER_BULK,
		"dye": WARDER_DYE, "gear": ["frost_head", "frost_fur", "ice_pad:r", "ice_pad:l", "ice_stub", "ice_mace"]},
	"yeti": {"base": "Barbarian", "scale": 0.80, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.30, 1.0, 1.35), "spine": Vector3(1.50, 1.0, 1.45), "chest": Vector3(1.60, 1.0, 1.40), "upperarm": Vector3(1.0, 1.9, 1.9), "lowerarm": Vector3(1.0, 2.0, 2.0), "wrist": Vector3(1.0, 1.7, 1.7), "hand": Vector3(1.4, 1.7, 1.7), "upperleg": Vector3(1.45, 1.0, 1.5), "lowerleg": Vector3(1.55, 1.0, 1.5), "foot": Vector3(1.4, 1.0, 1.25), "toes": Vector3(1.4, 1.0, 1.15)},
		"dye": YETI_DYE, "gear": ["yeti_head_a", "yeti_head_b", "yeti_fur", "yeti_belly", "yeti_arm:r", "yeti_arm:l", "yeti_leg:r", "yeti_leg:l"]},
	"yetling": {"base": "Barbarian", "scale": 0.52, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.20, 1.0, 1.25), "spine": Vector3(1.25, 1.0, 1.25), "chest": Vector3(1.25, 1.0, 1.20), "upperarm": Vector3(1.0, 1.6, 1.6), "lowerarm": Vector3(1.0, 1.8, 1.8), "hand": Vector3(1.3, 1.6, 1.6), "upperleg": Vector3(1.3, 1.0, 1.35), "lowerleg": Vector3(1.4, 1.0, 1.35)},
		"dye": YETI_DYE, "gear": ["yeti_head", "yeti_fur", "yeti_belly", "yeti_arm:r", "yeti_arm:l", "yeti_leg:r", "yeti_leg:l"]},
	# quái rừng già: Quỷ Nhập Tràng quấn khăn liệm, Trâu Điên đầu trâu mình người, Mộc Tinh là gốc cây sống
	"corpse": {"base": "Rogue", "scale": 0.50, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Leg"],
		"bulk": {"spine": Vector3(0.90, 1.0, 0.88), "chest": Vector3(0.95, 1.0, 0.92), "upperarm": Vector3(1.0, 0.82, 0.82), "lowerarm": Vector3(1.0, 0.82, 0.82), "hand": Vector3(1.15, 1.1, 1.1)},
		"dye": [["Arm", 0.0, 1.0, DEAD_SKIN], ["Arm", -1, -1, DEAD_SKIN], ["", 0.0, 0.3, Color("#6f6a58")], ["", 0.3, 1.0, Color("#cfc8b2")], ["", -1, -1, Color("#a59d86")]], "gear": ["corpse_head", "corpse_wrap", "corpse_skirt", "corpse_claw:r", "corpse_claw:l"]},
	"bull": {"base": "Barbarian", "scale": 0.64, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Leg"],
		"bulk": {"hips": Vector3(1.10, 1.0, 1.20), "spine": Vector3(1.30, 1.0, 1.35), "chest": Vector3(1.50, 1.0, 1.45), "upperarm": Vector3(1.0, 1.65, 1.65), "lowerarm": Vector3(1.0, 1.50, 1.50), "hand": Vector3(1.25, 1.45, 1.45), "upperleg": Vector3(1.30, 1.0, 1.35), "lowerleg": Vector3(1.20, 1.0, 1.20)},
		"dye": [["Arm", 0.0, 1.0, HIDE], ["Arm", -1, -1, HIDE], ["", 0.5, 0.7, Color("#7a2f22")], ["", -1, -1, HIDE_DARK], ["", 0.0, 1.0, HIDE_DARK]], "gear": ["bull_head", "bull_mane", "bull_rope", "bull_hoof:r", "bull_hoof:l", "bracer:r:#6b4322:#b98a42", "bracer:l:#6b4322:#b98a42"]},
	"treant": {"base": "Barbarian", "scale": 1.12, "parts": [], "dye": [],
		"gear": ["wood_head", "d_wood_face", "wood_chest", "d_wood_roots", "d_wood_band:r", "d_wood_band:l", "wood_belly", "wood_hips", "wood_arm:r", "wood_arm:l", "wood_fore:r", "wood_fore:l", "wood_fist:r", "wood_fist:l", "wood_thigh:r", "wood_thigh:l", "wood_shin:r", "wood_shin:l", "wood_foot:r", "wood_foot:l"]},
}

## Tên động tác trong game → tên gốc của KayKit, có lặp hay không.
## Số thứ ba (nếu có): bỏ từng này giây đầu, vd "aim" mở đầu bằng cú nâng nỏ, để nguyên thì lặp lại là hạ nỏ xuống.
const ANIMS := {
	"idle": ["Idle", true], "ready": ["2H_Melee_Idle", true], "walk": ["Walking_A", true], "walk_c": ["Walking_C", true], "walk_s": ["Walking_D_Skeletons", true],
	"run": ["Running_A", true], "chop": ["1H_Melee_Attack_Chop", false], "slice": ["1H_Melee_Attack_Slice_Diagonal", false], "slice_h": ["1H_Melee_Attack_Slice_Horizontal", false],
	"stab": ["1H_Melee_Attack_Stab", false], "chop2": ["2H_Melee_Attack_Chop", false], "slice2": ["2H_Melee_Attack_Slice", false], "spin2": ["2H_Melee_Attack_Spin", false],
	"dual": ["Dualwield_Melee_Attack_Slice", false], "shoot": ["2H_Ranged_Shoot", false], "aim": ["2H_Ranged_Aiming", true, 0.3], "cast": ["Spellcast_Raise", false], "zap": ["Spellcast_Shoot", false],
	"death_a": ["Death_A", false], "death_b": ["Death_B", false], "death_s": ["Death_C_Skeletons", false], "rise": ["Skeletons_Awaken_Floor", false],
	"cheer": ["Cheer", true], "hit": ["Hit_A", false], "dodge": ["Dodge_Left", false], "land": ["Jump_Land", false],
	"hit_b": ["Hit_B", false], "block": ["Block_Hit", false], "jump_chop": ["1H_Melee_Attack_Jump_Chop", false], "stab2": ["2H_Melee_Attack_Stab", false],
	"dual_chop": ["Dualwield_Melee_Attack_Chop", false], "dual_stab": ["Dualwield_Melee_Attack_Stab", false], "kick": ["Unarmed_Melee_Attack_Kick", false],
	"pickup": ["PickUp", false], "place": ["Interact", false], "throw": ["Throw", false], "chant": ["Spellcasting", true],
	"getup": ["Lie_StandUp", false], "idle_b": ["Idle_B", true], "idle_c": ["Idle_Combat", true], "taunt": ["Taunt", true],
}


## Vẽ thêm một món đồ. Trả về tên xương gắn vào; hình nằm trong hệ toạ độ của xương đó.
## Tướng có ba bộ đồ theo cấp: "hero", "hero_2", "hero_3". Trả về tên gốc, dùng để tra động tác, cỡ người.
static func base(k: String) -> String:
	return k.trim_suffix("_2").trim_suffix("_3") if k.begins_with("hero") else k


## Danh sách đồ của một bộ, bậc 1 tới 3.
static func suit(spec: Dictionary, tier: int) -> Array:
	var out: Array = spec.gear.duplicate()
	for i in tier - 1:
		out.append_array(spec.more[i])
	return out.map(func(g): return g.replace("%", str(tier)))


static func gear(k: Kit, name: String) -> String:
	var own := Regalia.gear(k, name)
	if own == "":
		own = Dread.gear(k, name)
	if own != "":
		return own
	# món dùng chung nhiều người ghi dạng "tên:...:màu chính:màu viền"
	var word := name.split(":")
	var c1 := Color(word[-2]) if word.size() > 2 else GOLD
	var c2 := Color(word[-1]) if word.size() > 2 else GOLD
	match word[0]:
		"hat":
			# nón lá: lá trắng ngà, vành tre mảnh từ chóp xuống, quai vải
			k.lathe(Vector3(0, 0.60, -0.02), [[0.0, 0.10, WOOD], [0.70, 0.0, STRAW.darkened(0.35)], [0.80, -0.05, STRAW.darkened(0.22)], [0.82, -0.01, STRAW.darkened(0.10)], [0.0, 0.86, STRAW.lightened(0.10)]], 20)
			for i in 9:
				var t := i / 9.0
				k.lathe(Vector3(0, 0.60 + t * 0.87, -0.02), [[0.832 * (1.0 - t) + 0.006, -0.012, STRAW.darkened(0.30)], [0.832 * (1.0 - t) - 0.010, 0.012, STRAW.darkened(0.30)]], 20)
			for i in 14:
				var a := TAU * i / 14.0
				var d := Vector3(cos(a), 0, sin(a))
				k.rod(d * 0.825 + Vector3(0, 0.60, -0.02), d * 0.06 + Vector3(0, 1.405, -0.02), 0.010, 0.006, STRAW.darkened(0.16), 4)
			_strap(k, Color("#a8485a"))
			return "head"
		"maloi":
			# nón ma lôi: đan bằng cật tre, chóp cao vuốt nhọn, vành loe. c1 = màu nẹp vành và quai, c2 = màu chóp
			var w := Color("#c79f55")
			var prof := [[0.90, -0.02], [0.71, 0.18], [0.54, 0.40], [0.31, 0.66], [0.12, 0.96]]
			k.lathe(Vector3(0, 0.65, -0.02), [[0.0, 0.10, WOOD], [0.70, 0.0, w.darkened(0.45)], [0.88, -0.06, w.darkened(0.30)], [0.90, -0.02, w.darkened(0.12)], [0.71, 0.18, w], [0.54, 0.40, w], [0.31, 0.66, w.lightened(0.08)], [0.12, 0.96, w.lightened(0.10)], [0.0, 1.04, w]], 20)
			for turn in [-1.0, 1.0]:   # nan đan chéo hai chiều
				for i in 9:
					var pts := []
					for j in prof.size():
						var a: float = TAU * i / 9.0 + turn * j * 0.30
						pts.append(Vector3(cos(a) * prof[j][0], 0.656 + prof[j][1], sin(a) * prof[j][0] - 0.02))
					k.tube(pts, 0.015, 0.009, w.darkened(0.30) if turn > 0.0 else w.lightened(0.22), 4)
			k.lathe(Vector3(0, 0.65, -0.02), [[0.87, -0.065, c1], [0.925, -0.03, c1], [0.87, 0.022, c1]], 20)
			k.lathe(Vector3(0, 1.05, -0.02), [[0.545, -0.03, c1], [0.555, 0.0, c1], [0.505, 0.03, c1]], 16)
			k.lathe(Vector3(0, 1.57, -0.02), [[0.135, 0.0, c2], [0.11, 0.08, c2], [0.05, 0.20, c2], [0.0, 0.32, c2]], 10)
			_strap(k, c1)
			return "head"
		"axe_scarf":
			# khăn đầu rìu: vải đỏ quấn trùm tóc, hai đầu khăn vểnh trước trán như lưỡi rìu, búi tó sau đỉnh đầu
			var d := RED.darkened(0.12)
			k.ball(Vector3(0, 0.78, 0.0), Vector3(0.575, 0.43, 0.625), d, 16)
			for i in 3:
				k.push(Vector3(0, 0.62 + i * 0.12, 0.0), Vector3(-0.14, 0, 0.09 * (1 if i % 2 else -1)))
				var r := 0.675 - 0.030 * i * i
				k.lathe(Vector3.ZERO, [[r - 0.07, -0.07, d.darkened(0.2)], [r, -0.03, RED], [r + 0.012, 0.02, RED.lightened(0.05)], [r - 0.06, 0.07, d]], 18)
				k.pop()
			k.ball(Vector3(0, 1.28, -0.22), Vector3(0.21, 0.19, 0.21), Color("#1c1512"), 10)
			k.lathe(Vector3(0, 1.16, -0.21), [[0.17, -0.04, d], [0.20, 0.0, RED], [0.17, 0.04, d]], 12)
			k.ball(Vector3(0.10, 0.76, 0.67), Vector3(0.11, 0.10, 0.08), RED.lightened(0.05), 8)
			for q in [[Vector3(0.10, 0.76, 0.69), Vector3(-0.20, 1.20, 0.70), Vector3(0.08, 1.32, 0.66)], [Vector3(0.10, 0.76, 0.69), Vector3(0.26, 1.26, 0.62), Vector3(0.52, 1.08, 0.58)]]:
				for z in [-1.0, 1.0]:
					var o := Vector3(0, 0, z * 0.018)
					k.tri(q[0] + o, q[1] + o, q[2] + o, RED.lightened(0.08) if z > 0.0 else d, q[0] - o * 9.0)
			return "head"
		"hair_bun":
			var hair := Color("#231a2c")
			k.ball(Vector3(0, 0.86, -0.20), Vector3(0.44, 0.30, 0.40), hair, 12)
			k.ball(Vector3(0, 1.18, -0.22), Vector3(0.19, 0.17, 0.19), hair, 10)
			k.lathe(Vector3(0, 1.06, -0.21), [[0.16, -0.03, GOLD], [0.20, 0.0, GOLD], [0.16, 0.04, GOLD]], 12)
			k.rod(Vector3(-0.34, 1.16, -0.22), Vector3(0.34, 1.22, -0.22), 0.022, 0.022, GOLD, 6)
			k.ball(Vector3(0.36, 1.22, -0.22), Vector3.ONE * 0.06, Color("#ff9ab8"), 7)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.40, 0.72, 0.16), Vector3(s * 0.47, 0.45, 0.14), Vector3(s * 0.43, 0.18, 0.10)], 0.075, 0.02, hair, 6, 0.45)
			k.tube([Vector3(0, 0.95, -0.48), Vector3(0, 0.45, -0.66), Vector3(0, -0.10, -0.62), Vector3(0.04, -0.45, -0.66)], 0.16, 0.03, hair, 8, 1.0)
			return "head"
		"sash", "sash_blue", "sash_red":
			var c: Color = {"sash": Color("#e0567a"), "sash_blue": Color("#3f86c4"), "sash_red": RED}[name]
			k.lathe(Vector3(0, -0.12, 0), [[0.37, -0.07, c.darkened(0.15)], [0.41, 0.0, c], [0.38, 0.09, c.lightened(0.08)]], 16)
			var from := k.v.size()
			k.box(Vector3(0.05, -0.36, 0.36), Vector3(0.13, 0.42, 0.04), c, 0.01)
			k.hang(from, -0.15, -0.57, 0.4)   # trước bụng, mềm quá thì lún vào đùi
			k.ball(Vector3(0.05, -0.12, 0.40), Vector3(0.09, 0.09, 0.06), GOLD, 8)
			return "chest"
		"helm_buffalo":
			# mũ đồng gắn cặp sừng trâu
			var br := Color("#c58a3c")
			k.lathe(Vector3(0, 0.50, -0.02), [[0.60, 0.0, br.darkened(0.25)], [0.65, 0.05, br], [0.62, 0.14, br], [0.60, 0.30, br.lightened(0.06)], [0.46, 0.50, br], [0.20, 0.63, br], [0.0, 0.68, GOLD]], 18)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.46, 0.80, 0.0), Vector3(s * 0.84, 0.80, -0.04), Vector3(s * 1.10, 0.98, -0.06), Vector3(s * 1.12, 1.26, -0.02), Vector3(s * 0.92, 1.48, 0.04)], 0.13, 0.02, Color("#4a4340"), 8)
				k.lathe(Vector3(s * 0.50, 0.80, 0.0), [[0.0, -0.13, br], [0.13, -0.10, br.darkened(0.2)], [0.13, 0.10, br.darkened(0.2)], [0.0, 0.13, br]], 10)
				k.box(Vector3(s * 0.56, 0.34, 0.0), Vector3(0.08, 0.36, 0.36), br, 0.03)
			for i in 5:   # rèm giáp che gáy
				var a := PI - 0.96 + i * 0.48
				k.push(Vector3(sin(a) * 0.55, 0.36, cos(a) * 0.55), Vector3(0, a, 0))
				k.box(Vector3.ZERO, Vector3(0.27, 0.40, 0.06), br.darkened(0.08 * (i % 2)), 0.02)
				k.pop()
			for i in 7:
				var a := -0.6 + i * 0.2
				k.tube([Vector3(a * 0.42, 0.20, 0.44), Vector3(a * 0.44, 0.02, 0.50), Vector3(a * 0.30, -0.16, 0.44)], 0.07, 0.02, k.jit(Color("#3a2c22"), 0.1), 5, 0.35)
			return "head"
		"maul":
			k.rod(Vector3(0, -0.45, 0), Vector3(0, 0.95, 0), 0.055, 0.055, WOOD, 8)
			k.box(Vector3(0, 1.08, 0), Vector3(0.78, 0.44, 0.44), Color("#8d96a3"), 0.05)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.37, 1.08, 0), Vector3(0.10, 0.52, 0.52), GOLD, 0.03)
			k.ball(Vector3(0, -0.48, 0), Vector3.ONE * 0.08, GOLD, 8)
			return "handslot.r"
		"drum_shield":
			# khiên mặt trống đồng: ngôi sao giữa, các vành hoa văn
			var br := Color("#b9833c")
			k.push(Vector3(0, 0.05, 0.08), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.0, -0.03, WOOD], [0.66, -0.04, WOOD], [0.74, 0.0, br.darkened(0.3)], [0.72, 0.09, br], [0.62, 0.12, br.lightened(0.1)], [0.60, 0.09, br.darkened(0.3)], [0.46, 0.10, br], [0.44, 0.13, br.lightened(0.15)], [0.36, 0.13, br.lightened(0.15)], [0.34, 0.10, br.darkened(0.25)], [0.0, 0.12, br]], 26)
			for i in 12:
				var a := TAU * i / 12.0
				var d := Vector3(cos(a), 0, sin(a))
				var o := Vector3(-sin(a), 0, cos(a)) * 0.055
				k.tri(Vector3(0, 0.17, 0) + o, d * 0.31 + Vector3(0, 0.13, 0), Vector3(0, 0.17, 0) - o, GOLD, Vector3(0, -1, 0))
				k.ball(d * 0.53 + Vector3(0, 0.11, 0), Vector3(0.035, 0.03, 0.035), GOLD, 6)
			k.ball(Vector3(0, 0.15, 0), Vector3(0.10, 0.07, 0.10), GOLD, 10)
			k.pop()
			return "handslot.l"
		"hat_white":
			var w := Color("#f3f7fc")
			k.lathe(Vector3(0, 0.60, -0.02), [[0.0, 0.10, WOOD], [0.72, 0.0, Color("#9fb4c8")], [0.84, -0.05, Color("#c4d3e2")], [0.86, -0.01, w.darkened(0.06)], [0.58, 0.26, w], [0.32, 0.52, w], [0.12, 0.72, w], [0.0, 0.82, Color("#8fdcff")]], 22)
			for y in [0.05, 0.27]:
				var r := lerpf(0.82, 0.58, y / 0.26)
				k.lathe(Vector3(0, 0.60 + y, -0.02), [[r + 0.015, 0.0, Color("#5fa8d8")], [r - 0.03, 0.04, Color("#5fa8d8")]], 22)
			k.ball(Vector3(0, 1.46, -0.02), Vector3.ONE * 0.09, Color(0.6, 0.9, 1.0, 0.3), 8)
			for i in 5:
				var a := -0.36 + i * 0.18
				k.tube([Vector3(a, 0.22, 0.45), Vector3(a * 0.9, -0.02, 0.52), Vector3(a * 0.4, -0.34, 0.46)], 0.075, 0.02, k.jit(Color("#eef3f9"), 0.05), 5, 0.4)
			return "head"
		"beard":
			for i in 7:
				var a := -0.42 + i * 0.14
				k.tube([Vector3(a, 0.24, 0.44), Vector3(a * 0.85, -0.06, 0.54), Vector3(a * 0.35, -0.50, 0.50)], 0.085, 0.02, k.jit(Color("#eef1f5"), 0.05), 5, 0.4)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.03, 0.30, 0.54), Vector3(s * 0.20, 0.26, 0.54), Vector3(s * 0.34, 0.12, 0.48)], 0.05, 0.015, Color("#f6f8fb"), 5)
			return "head"
		"torch":
			k.rod(Vector3(0, -0.35, 0), Vector3(0, 0.95, 0), 0.045, 0.045, WOOD, 7)
			k.rod(Vector3(0, 0.88, 0), Vector3(0, 1.08, 0), 0.085, 0.10, Color("#4a3426"), 7)
			for i in 5:
				var a := TAU * i / 5.0
				k.rod(Vector3(cos(a) * 0.05, 1.05, sin(a) * 0.05), Vector3(cos(a) * 0.02, 1.42, sin(a) * 0.02), 0.09, 0.0, Color(1.0, 0.42, 0.06, 0.15), 5)
			k.rod(Vector3(0, 1.05, 0), Vector3(0, 1.60, 0), 0.10, 0.0, Color(1.0, 0.78, 0.22, 0.1), 6)
			return "handslot.r"
		"drumstick_r", "drumstick_l":
			# dùi trống chĩa tới trước, đầu bọc vải đỏ
			var d: Vector3 = STICK[0 if name == "drumstick_r" else 1].normalized()
			k.rod(d * -0.16, d * 0.62, 0.045, 0.055, Color("#d9b27a"), 7)
			k.ball(d * 0.68, Vector3.ONE * 0.13, RED, 9)
			k.rod(d * 0.50, d * 0.55, 0.075, 0.075, GOLD, 9)
			return "handslot.r" if name == "drumstick_r" else "handslot.l"
		"pestle":
			# chày giã trống đồng: cây sào dài cầm dọc, đầu dưới bọc da
			k.rod(Vector3(0, -0.36, 0), Vector3(0, 1.25, 0), 0.055, 0.045, Color("#a8763f"), 8)
			k.lathe(Vector3(0, -0.44, 0), [[0.0, -0.10, Color("#d8bd8a")], [0.11, -0.07, Color("#d8bd8a")], [0.12, 0.08, Color("#d8bd8a")], [0.07, 0.13, RED], [0.05, 0.16, RED]], 10)
			for i in 6:   # túm lông ở đầu trên
				var a := TAU * i / 6.0
				k.tube([Vector3(0, 1.22, 0), Vector3(cos(a) * 0.12, 1.16, sin(a) * 0.12), Vector3(cos(a) * 0.13, 0.92, sin(a) * 0.13)], 0.05, 0.012, RED if i % 2 else Color("#f3ead2"), 4, 0.55)
			return "handslot.r"
		"ladle":
			# muôi khuấy, cầm tay trái, chúc xuống nồi
			k.rod(Vector3(0, -0.95, 0), Vector3(0, 0.45, 0), 0.04, 0.04, WOOD, 7)
			k.ball(Vector3(0, -1.0, 0), Vector3(0.13, 0.09, 0.13), WOOD.darkened(0.15), 9)
			k.ball(Vector3(0, 0.47, 0), Vector3.ONE * 0.06, GOLD, 7)
			return "handslot.l"
		"feather_crown":
			# mũ lông chim của người Đông Sơn
			k.lathe(Vector3(0, 0.62, 0.0), [[0.555, -0.10, Color("#b98a42")], [0.60, -0.06, GOLD], [0.60, 0.06, GOLD], [0.555, 0.10, Color("#b98a42")]], 18)
			for i in 15:
				var a := -2.05 + i * 4.1 / 14.0   # chừa phía trước mặt
				var d := Vector3(sin(a + PI), 0, cos(a + PI))
				var up := 0.92 + 0.42 * cos(a * 0.75)
				var c: Color = [Color("#f6efdc"), Color("#4f8a76"), Color("#c8402c")][i % 3]
				var b := d * 0.52 + Vector3(0, 0.66, 0)
				var t := d * 0.86 + Vector3(0, 0.66 + up, 0)
				var o := Vector3(d.z, 0, -d.x) * 0.10
				var m := b.lerp(t, 0.62)
				for s in [1.0, -1.0]:
					k.quad(b - o * 0.35, m - o, m + o, b + o * 0.35, c, b + d * s)
					k.tri(m - o, t, m + o, c.lightened(0.12), b + d * s)
				k.rod(b, t, 0.018, 0.008, c.darkened(0.35), 4)
			k.ball(Vector3(0, 0.64, 0.59), Vector3(0.11, 0.11, 0.05), RED, 9)
			return "head"
		"turban":
			# khăn đóng quấn nhiều vòng
			k.ball(Vector3(0, 0.80, -0.06), Vector3(0.50, 0.30, 0.50), c1.darkened(0.25), 14)
			for i in 4:
				var y := 0.62 + i * 0.105
				var r := 0.60 - 0.030 * i * i
				k.push(Vector3(0, y, -0.03), Vector3(-0.12, 0, 0.05 * (1 if i % 2 else -1)))
				k.lathe(Vector3.ZERO, [[r - 0.07, -0.06, c1.darkened(0.2)], [r, -0.03, c1], [r + 0.01, 0.02, c1.lightened(0.05)], [r - 0.06, 0.07, c1.darkened(0.12)]], 18)
				k.pop()
			k.ball(Vector3(0, 0.74, 0.55), Vector3(0.10, 0.12, 0.06), c2, 9)
			return "head"
		"veil":
			# khăn bịt mũi miệng cho khỏi hít khói độc
			var d := Color("#3a2148")
			k.lathe(Vector3(0, 0.24, 0.0), [[0.46, -0.20, d], [0.565, -0.02, d], [0.56, 0.10, d.lightened(0.10)], [0.52, 0.13, Color("#9be84a")]], 18)
			return "head"
		"mask":
			var d := Color("#1d1920")
			k.ball(Vector3(0, 0.78, -0.08), Vector3(0.55, 0.36, 0.54), d, 14)
			k.lathe(Vector3(0, 0.24, 0.0), [[0.50, -0.14, d], [0.565, 0.0, d], [0.56, 0.10, d.lightened(0.08)], [0.52, 0.13, d]], 18)
			k.lathe(Vector3(0, 0.66, -0.01), [[0.57, -0.055, RED], [0.60, 0.0, RED], [0.57, 0.055, RED]], 18)
			k.box(Vector3(0, 0.67, 0.57), Vector3(0.26, 0.12, 0.05), STEEL, 0.02)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.06, 0.66, -0.55), Vector3(s * 0.20, 0.56, -0.82), Vector3(s * 0.26, 0.30, -1.0)], 0.08, 0.02, RED, 5, 1.0)
			return "head"
		"scarf":
			k.lathe(Vector3(0, 0.36, 0), [[0.30, -0.08, RED.darkened(0.2)], [0.40, 0.0, RED], [0.36, 0.10, RED], [0.24, 0.12, RED.darkened(0.2)]], 14)
			k.tube([Vector3(0.12, 0.36, -0.30), Vector3(0.22, 0.12, -0.58), Vector3(0.18, -0.20, -0.72)], 0.13, 0.03, RED, 6, 1.0)
			return "chest"
		"weeds":
			for i in 11:
				var a := TAU * i / 11.0
				var d := Vector3(cos(a), 0, sin(a))
				var c := k.jit(Color("#4f7a3e"), 0.16)
				var l := 0.55 if d.z < 0.3 else 0.22
				k.tube([d * 0.12 + Vector3(0, 1.05, 0), d * 0.52 + Vector3(0, 0.88, 0), d * 0.62 + Vector3(0, 0.88 - l, 0)], 0.075, 0.02, c, 5, 0.65 if d.z < 0.3 else 0.3, 0.5)
			k.ball(Vector3(0.25, 1.0, 0.2), Vector3(0.12, 0.05, 0.12), Color("#e8a0b8"), 8)
			return "head"
		"flame_head":
			for i in 13:
				var a := i * 2.4
				var r := 0.10 + 0.034 * i
				var b := Vector3(cos(a) * r, 0.92 - r * 0.35, sin(a) * r)
				var h := 0.62 - r * 0.6
				k.tube([b, b * 1.1 + Vector3(0, h * 0.5, -0.05), b * 0.8 + Vector3(0, h, -0.16)], 0.13, 0.01, Color(1.0, 0.42, 0.06, 0.15) if i % 2 else Color(1.0, 0.75, 0.2, 0.1), 5)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.17, 0.46, 0.44), Vector3(0.09, 0.07, 0.05), Color(1.0, 0.85, 0.3, 0.0), 7)
			return "head"
		"ember_club":
			k.rod(Vector3(0, -0.2, 0), Vector3(0, 0.62, 0), 0.05, 0.07, Color("#2c2322"), 7)
			k.ball(Vector3(0, 0.74, 0), Vector3(0.16, 0.22, 0.16), Color(1.0, 0.45, 0.08, 0.15), 8, 0.1)
			return "handslot.r"
		"lava_head":
			# đầu tảng đá nhỏ thụt giữa hai vai; khe miệng là lõi lửa lộ ra giữa sọ và hàm, răng đá chìa xuống
			k.push(Vector3(0, -0.22, 0.14), Vector3(0.08, 0, 0), Vector3.ONE * 1.12)
			k.ball(Vector3(0, 0.35, 0.06), Vector3(0.36, 0.10, 0.37), LAVA, 10)
			k.boulder(Vector3(0, 0.40, -0.04), Vector3(0.52, 0.50, 0.50), ROCK, ROCK_TOP, 8)
			k.boulder(Vector3(0, 0.02, 0.08), Vector3(0.46, 0.29, 0.44), ROCK, ROCK_TOP, 8)
			for i in 5:
				var a := -0.72 + i * 0.36
				k.rod(Vector3(sin(a) * 0.42, 0.46, cos(a) * 0.40), Vector3(sin(a) * 0.43, 0.27 - (0.07 if i % 4 == 0 else 0.0), cos(a) * 0.43), 0.075, 0.015, ROCK_TOP, 5)
			for s in [-1.0, 1.0]:
				k.push(Vector3(s * 0.20, 0.58, 0.43), Vector3(0, 0, s * 0.38))
				k.box(Vector3(0, 0.0, 0), Vector3(0.20, 0.07, 0.10), LAVA_HOT, 0.02)
				k.box(Vector3(0, 0.085, 0.02), Vector3(0.30, 0.10, 0.16), ROCK.darkened(0.25), 0.02)
				k.pop()
				k.tube([Vector3(s * 0.38, 0.72, -0.04), Vector3(s * 0.70, 0.84, 0.0), Vector3(s * 0.88, 1.10, 0.12), Vector3(s * 0.80, 1.36, 0.28)], 0.16, 0.015, Color("#1f181a"), 7)
			for i in 5:
				# bờm lửa chạy từ trán ra gáy
				var z := 0.18 - i * 0.14
				k.tube([Vector3(0, 0.84 - i * 0.03, z), Vector3(0, 1.08 - i * 0.04, z - 0.07), Vector3(0.05 * (i % 3 - 1), 1.30 - i * 0.06, z - 0.22)], 0.12, 0.01, LAVA if i % 2 else LAVA_HOT, 6)
			k.pop()
			return "head"
		"lava_chest":
			k.boulder(Vector3(0, -0.16, 0.02), Vector3(0.47, 0.50, 0.37), ROCK, ROCK_TOP, 10)
			k.boulder(Vector3(0, 0.02, -0.22), Vector3(0.38, 0.42, 0.28), ROCK, ROCK_TOP, 8)
			for s in [-1.0, 1.0]:
				k.boulder(Vector3(s * 0.36, 0.08, -0.03), Vector3(0.27, 0.33, 0.30), ROCK, ROCK_TOP, 8)
				k.boulder(Vector3(s * 0.19, -0.05, 0.20), Vector3(0.21, 0.25, 0.19), ROCK, ROCK_TOP, 7)
				for i in 2:
					k.rod(Vector3(s * (0.30 + i * 0.16), 0.32 - i * 0.03, -0.10), Vector3(s * (0.40 + i * 0.26), 0.66 - i * 0.12, -0.20), 0.09, 0.0, Color("#1f181a"), 6)
				# khe nứt: đường gãy khúc chạy từ lõi ra
				k.tube([Vector3(s * 0.03, 0.06, 0.405), Vector3(s * 0.13, 0.16, 0.42), Vector3(s * 0.20, 0.13, 0.42), Vector3(s * 0.32, 0.22, 0.345)], 0.024, 0.008, LAVA, 5)
				k.tube([Vector3(s * 0.03, -0.02, 0.40), Vector3(s * 0.12, -0.08, 0.41), Vector3(s * 0.26, -0.05, 0.375)], 0.022, 0.008, LAVA, 5)
			k.ball(Vector3(0, 0.03, 0.34), Vector3(0.10, 0.14, 0.10), LAVA_HOT, 6, 0.0, Color(0, 0, 0, 0), true)
			for i in 3:
				k.rod(Vector3(0, 0.34 - i * 0.16, -0.40), Vector3(0, 0.56 - i * 0.18, -0.66 - i * 0.02), 0.10, 0.0, Color("#1f181a"), 6)
			return "chest"
		"lava_belly":
			k.ball(Vector3(0, 0.12, 0), Vector3(0.25, 0.26, 0.20), LAVA, 10)
			for i in 6:
				var a := TAU * i / 6.0 + 0.3
				k.boulder(Vector3(sin(a) * 0.19, -0.02 + 0.03 * (i % 2), cos(a) * 0.17), Vector3(0.145, 0.23, 0.13), ROCK, ROCK_TOP, 6)
			return "spine"
		"lava_hips":
			k.boulder(Vector3(0, -0.02, 0), Vector3(0.33, 0.24, 0.27), ROCK, ROCK_TOP, 9)
			for i in 5:
				var a := -0.8 + i * 0.4
				k.boulder(Vector3(sin(a) * 0.25, 0.10, cos(a) * 0.21), Vector3(0.09, -0.24, 0.07), ROCK.lightened(0.05), ROCK.darkened(0.2), 5)
			return "hips"
		"lava_arm":
			k.ball(Vector3(0, 0.03, 0), Vector3(0.15, 0.13, 0.15), LAVA, 8)
			k.boulder(Vector3(0, 0.05, 0), Vector3(0.19, 0.20, 0.19), ROCK, ROCK_TOP, 7)
			return "upperarm." + word[1]
		"lava_fore":
			k.ball(Vector3(0, 0.0, 0), Vector3(0.12, 0.11, 0.12), LAVA_HOT, 8)
			k.boulder(Vector3(0, 0.05, 0), Vector3(0.23, 0.24, 0.23), ROCK, ROCK_TOP, 8)
			k.rod(Vector3(0, 0.10, 0.18), Vector3(0, 0.0, 0.40), 0.07, 0.0, Color("#1f181a"), 6)
			return "lowerarm." + word[1]
		"lava_thigh":
			k.ball(Vector3(0, 0.02, 0), Vector3(0.13, 0.09, 0.13), LAVA, 8)
			k.boulder(Vector3(0, 0.02, 0), Vector3(0.18, 0.18, 0.18), ROCK, ROCK_TOP, 7)
			return "upperleg." + word[1]
		"lava_shin":
			k.ball(Vector3(0, 0.0, 0), Vector3(0.105, 0.035, 0.105), LAVA, 8)
			k.boulder(Vector3(0, 0.165, 0), Vector3(0.23, -0.16, 0.23), ROCK, ROCK_TOP, 8)
			return "lowerleg." + word[1]
		"lava_foot":
			k.ball(Vector3(0, -0.02, 0.05), Vector3(0.21, 0.22, 0.075), ROCK, 8, 0.05, ROCK_TOP, true)
			for i in 3:
				k.ball(Vector3((i - 1) * 0.13, 0.17, 0.035), Vector3(0.07, 0.08, 0.055), ROCK.darkened(0.2), 6, 0.0, ROCK, true)
			return "toes." + word[1]
		"lava_fist_r", "lava_fist_l":
			k.boulder(Vector3(0, -0.24, 0), Vector3(0.24, 0.46, 0.24), ROCK, ROCK_TOP, 8)
			for i in 4:
				var a := TAU * i / 4.0 + 0.5
				k.tube([Vector3(cos(a) * 0.24, -0.16, sin(a) * 0.24), Vector3(cos(a + 0.25) * 0.245, -0.02, sin(a + 0.25) * 0.245), Vector3(cos(a) * 0.20, 0.12, sin(a) * 0.20)], 0.026, 0.008, LAVA, 5)
			return "handslot.r" if name == "lava_fist_r" else "handslot.l"
		"headband":
			k.lathe(Vector3(0, 0.60, 0.0), [[0.555, -0.07, RED], [0.585, 0.0, RED], [0.555, 0.07, RED]], 18)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.05, 0.6, -0.55), Vector3(s * 0.16, 0.45, -0.75), Vector3(s * 0.2, 0.2, -0.85)], 0.07, 0.02, RED, 5, 1.0)
			return "head"
		"spear", "spear_long":
			var l := 1.75 if name == "spear" else 2.1
			k.rod(Vector3(0, -0.85, 0), Vector3(0, l, 0), 0.045, 0.04, WOOD, 7)
			k.rod(Vector3(0, l - 0.10, 0), Vector3(0, l, 0), 0.075, 0.06, GOLD, 8)
			k.push(Vector3(0, l, 0), Vector3.ZERO, Vector3(1, 1, 0.35))
			k.lathe(Vector3.ZERO, [[0.05, 0.0, STEEL], [0.15, 0.16, STEEL], [0.09, 0.40, STEEL.lightened(0.2)], [0.0, 0.58, Color.WHITE]], 8)
			k.pop()
			for i in 6:
				var a := TAU * i / 6.0
				k.tube([Vector3(0, l - 0.08, 0), Vector3(cos(a) * 0.13, l - 0.2, sin(a) * 0.13), Vector3(cos(a) * 0.1, l - 0.38, sin(a) * 0.1)], 0.04, 0.01, RED if name == "spear" else Color("#2f7fc0"), 4, 0.55)
			return "handslot.r"
		"glaive":
			k.rod(Vector3(0, -1.15, 0), Vector3(0, 1.30, 0), 0.055, 0.05, Color("#5a3824"), 8)
			k.ball(Vector3(0, -1.2, 0), Vector3(0.08, 0.13, 0.08), Color("#b98a42"), 8)
			k.lathe(Vector3(0, 1.26, 0), [[0.06, -0.06, Color("#b98a42")], [0.13, 0.0, Color("#b98a42")], [0.13, 0.08, Color("#b98a42")], [0.06, 0.16, Color("#b98a42")]], 10)
			var edge := [[-0.08, 1.38, 0.10], [-0.10, 1.72, 0.15], [-0.07, 2.08, 0.22], [0.02, 2.42, 0.29], [0.26, 2.78, 0.33]]
			for s in [-1.0, 1.0]:
				for i in edge.size() - 1:
					var a: Array = edge[i]
					var b: Array = edge[i + 1]
					var o := Vector3(0, 0, s * 0.035)
					k.quad(Vector3(a[0], a[1], 0) + o, Vector3(lerpf(a[0], a[2], 0.55), a[1], 0) + o, Vector3(lerpf(b[0], b[2], 0.55), b[1], 0) + o, Vector3(b[0], b[1], 0) + o, STEEL, Vector3(0.1, 1.9, 0))
					k.quad(Vector3(lerpf(a[0], a[2], 0.55), a[1], 0) + o, Vector3(a[2], a[1], 0), Vector3(b[2], b[1], 0), Vector3(lerpf(b[0], b[2], 0.55), b[1], 0) + o, Color(0.86, 0.95, 1.0, 0.86), Vector3(0.1, 1.9, 0))
			return "handslot.r"
		"sabre_r", "sabre_l":
			k.rod(Vector3(0, -0.2, 0), Vector3(0, 0.14, 0), 0.045, 0.045, Color("#3a1a14"), 7)
			k.lathe(Vector3(0, 0.15, 0), [[0.0, 0.0, GOLD], [0.15, 0.0, GOLD], [0.15, 0.04, GOLD], [0.0, 0.05, GOLD]], 10)
			var pts := [[-0.05, 0.18, 0.07], [-0.06, 0.6, 0.12], [0.02, 1.0, 0.22], [0.28, 1.36, 0.29]]
			for s in [-1.0, 1.0]:
				for i in 3:
					var a: Array = pts[i]
					var b: Array = pts[i + 1]
					var o := Vector3(0, 0, s * 0.028)
					k.quad(Vector3(a[0], a[1], 0) + o, Vector3(a[2], a[1], 0), Vector3(b[2], b[1], 0), Vector3(b[0], b[1], 0) + o, STEEL.lightened(0.15), Vector3(0.05, 0.7, 0))
			return "handslot.r" if name == "sabre_r" else "handslot.l"
		"rattan", "shield_red":
			var a := Color("#b98a45") if name == "rattan" else Color("#b5352a")
			k.push(Vector3(0, 0, 0.05), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.0, -0.02, WOOD], [0.44, -0.03, WOOD], [0.50, 0.0, a.darkened(0.25) if name == "rattan" else GOLD], [0.46, 0.05, a.darkened(0.25) if name == "rattan" else GOLD], [0.40, 0.08, a], [0.28, 0.13, a.lightened(0.08)],
				[0.27, 0.15, a.darkened(0.2)], [0.14, 0.18, a.lightened(0.1)], [0.13, 0.20, GOLD], [0.0, 0.27, GOLD]], 18)
			k.pop()
			return "handslot.l"
		"shield_tower":
			k.push(Vector3(0, 0.05, 0.10))
			k.box(Vector3.ZERO, Vector3(0.80, 1.28, 0.09), Color("#e0b04a"), 0.05)
			k.box(Vector3(0, 0, 0.03), Vector3(0.68, 1.16, 0.09), Color("#24659e"), 0.04)
			k.push(Vector3(0, 0.1, 0.08), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.24, 0.0, GOLD], [0.20, 0.05, GOLD], [0.16, 0.03, Color("#24659e")], [0.07, 0.04, GOLD], [0.0, 0.10, GOLD]], 14)
			k.pop()
			k.pop()
			return "handslot.l"
		"shoulder":
			# giáp vai ba lớp ôm bắp tay, xoè ra ngoài. Trục y của xương bắp tay chạy dọc tay, z hướng lên trời.
			for i in 3:
				var y := 0.11 - i * 0.075
				var r := 0.165 + i * 0.012
				k.lathe(Vector3(0, y, 0.015), [[r - 0.05, -0.05, c1], [r, -0.01, c1], [r + 0.022, 0.07, c1.lightened(0.05)], [r + 0.032, 0.072, c2], [r + 0.03, 0.10, c2], [r - 0.02, 0.095, c2]], 14)
			return "upperarm." + word[1]
		"bracer":
			k.lathe(Vector3.ZERO, [[0.12, 0.02, c2], [0.165, 0.025, c2], [0.165, 0.055, c2], [0.15, 0.06, c1], [0.165, 0.17, c1], [0.185, 0.175, c2], [0.185, 0.205, c2], [0.12, 0.215, c2]], 12)
			return "lowerarm." + word[1]
		"skirt":
			# giáp váy: tám tấm che quanh hông, mỗi tấm ba hàng vảy; chừa phía trước cho vạt vải
			for i in range(1, 9):
				if word[1] == "cape" and (i == 4 or i == 5):
					continue   # áo choàng đã che, để lại thì tấm giáp đâm thủng vải
				var a := TAU * i / 9.0
				k.push(Vector3(sin(a) * 0.335, 0.17, cos(a) * 0.325), Vector3(-0.24, a, 0))
				for j in 3:
					k.box(Vector3(0, -0.05 - j * 0.105, 0.012 * (2 - j)), Vector3(0.225, 0.125, 0.035), c1.darkened(0.09 * j), 0.012)
				k.box(Vector3(0, -0.325, 0.0), Vector3(0.235, 0.035, 0.05), c2, 0.01)
				k.pop()
			return "hips"
		"apron":
			var from := k.v.size()
			for j in 4:
				k.box(Vector3(0, 0.08 - j * 0.12, 0.385 + j * 0.008), Vector3(0.17 + j * 0.012, 0.125, 0.03), c1, 0.0)
			k.box(Vector3(0, -0.36, 0.412), Vector3(0.225, 0.045, 0.045), c2, 0.01)
			k.hang(from, 0.14, -0.38, 0.35)
			return "hips"
		"mirror":
			# hộ tâm kính: gương đồng trước ngực
			k.push(Vector3(0, 0.02, 0.345), Vector3(PI / 2.0 - 0.12, 0, 0))
			k.lathe(Vector3.ZERO, [[0.10, -0.04, GOLD], [0.165, 0.0, GOLD], [0.16, 0.035, GOLD], [0.125, 0.045, GOLD], [0.115, 0.025, STEEL], [0.05, 0.05, STEEL], [0.045, 0.06, RED], [0.0, 0.08, RED]], 18)
			k.pop()
			return "chest"
		"mantle":
			# vân kiên: tấm choàng vai tua cánh mây
			k.push(Vector3(0, 0.10, 0), Vector3.ZERO, Vector3(1.08, 1.0, 0.98))
			k.lathe(Vector3.ZERO, [[0.20, 0.20, c2], [0.25, 0.19, c2], [0.26, 0.16, c1], [0.37, 0.06, c1], [0.43, -0.04, c1.lightened(0.08)], [0.445, -0.045, c2], [0.445, -0.075, c2], [0.38, -0.07, c2]], 20)
			for i in 10:
				var a := TAU * i / 10.0
				k.ball(Vector3(sin(a) * 0.425, -0.08, cos(a) * 0.425), Vector3(0.06, 0.075, 0.03 if absf(cos(a)) > 0.7 else 0.05), c1.lightened(0.1), 7)
			k.pop()
			return "chest"
		"topknot":
			var hair := Color("#231815")
			k.ball(Vector3(0, 0.72, -0.10), Vector3(0.52, 0.36, 0.50), hair, 14)
			k.lathe(Vector3(0, 1.05, -0.16), [[0.11, 0.0, RED], [0.12, 0.05, RED], [0.09, 0.07, RED]], 10)
			k.ball(Vector3(0, 1.21, -0.17), Vector3(0.16, 0.15, 0.16), hair, 10)
			return "head"
		"quiver":
			k.rod(Vector3(-0.20, -0.30, -0.44), Vector3(0.12, 0.26, -0.44), 0.085, 0.105, Color("#5a3f7a"), 9)
			k.rod(Vector3(0.09, 0.21, -0.44), Vector3(0.12, 0.26, -0.44), 0.115, 0.118, GOLD, 9)
			for i in 5:
				var o := Vector3(cos(i * 1.257), 0.0, sin(i * 1.257)) * 0.055
				k.rod(Vector3(0.10, 0.22, -0.44) + o, Vector3(0.21, 0.42, -0.44) + o, 0.012, 0.012, WOOD, 4)
				k.rod(Vector3(0.18, 0.365, -0.44) + o, Vector3(0.235, 0.465, -0.44) + o, 0.035, 0.03, Color("#ff9ab8") if i % 2 else Color("#f3f7fc"), 5)
			return "chest"
		"orb_green", "orb_purple":
			var c := Color(0.35, 1.0, 0.45, 0.15) if name == "orb_green" else Color(0.75, 0.4, 1.0, 0.15)
			k.ball(Vector3(0, 1.42, 0), Vector3.ONE * 0.17, c, 9)
			return "handslot.r"
		"ogre_head", "chief_head":
			# đầu quỷ: sọ thấp, hàm dưới bạnh, nanh mọc từ hàm dưới lên. Đặt thấp và chồm ra trước cho ra dáng gù.
			var old := name == "chief_head"
			var skin := OGRE_OLD if old else OGRE
			var ivory := Color("#d9c9a0")
			k.push(Vector3(0, -0.20, 0.16), Vector3(0.10, 0, 0), Vector3.ONE * 1.25)
			k.ball(Vector3(0, 0.56, -0.04), Vector3(0.46, 0.40, 0.46), skin, 14, 0.03, skin.lightened(0.06))
			k.ball(Vector3(0, 0.24, 0.12), Vector3(0.52, 0.27, 0.44), skin.darkened(0.06), 14, 0.03, skin)
			k.ball(Vector3(0, 0.30, 0.40), Vector3(0.36, 0.055, 0.17), Color("#2a1512"), 12)
			k.ball(Vector3(0, 0.46, 0.44), Vector3(0.13, 0.11, 0.12), skin.lightened(0.05), 9)
			for s in [-1.0, 1.0]:
				k.push(Vector3(s * 0.19, 0.645, 0.39), Vector3(0, 0, s * 0.42))
				k.ball(Vector3.ZERO, Vector3(0.23, 0.075, 0.13), skin.darkened(0.25), 9)
				k.pop()
				k.ball(Vector3(s * 0.19, 0.555, 0.415), Vector3(0.075, 0.05, 0.035), Color(1.0, 0.30, 0.08, 0.2) if old else Color(1.0, 0.62, 0.12, 0.25), 8)
				k.tube([Vector3(s * 0.27, 0.24, 0.46), Vector3(s * 0.34, 0.38, 0.58), Vector3(s * 0.33, 0.54 if old else 0.48, 0.60)], 0.075 if old else 0.06, 0.012, ivory, 7)
				k.ball(Vector3(s * 0.10, 0.30, 0.555), Vector3(0.035, 0.05, 0.03), ivory, 6)
				k.tube([Vector3(s * 0.42, 0.55, -0.02), Vector3(s * 0.62, 0.60, -0.10), Vector3(s * 0.80, 0.70, -0.20)], 0.12, 0.015, skin.darkened(0.08), 7)
			if old:
				for s in [-1.0, 1.0]:
					k.tube([Vector3(s * 0.32, 0.80, 0.02), Vector3(s * 0.62, 0.92, 0.04), Vector3(s * 0.86, 1.14, 0.14), Vector3(s * 0.84, 1.42, 0.30)], 0.15, 0.02, Color("#8a7a5c"), 9)
					k.rod(Vector3(s * 0.52, 0.86, 0.03), Vector3(s * 0.60, 0.91, 0.04), 0.155, 0.150, GOLD, 9)
					# vệt sơn đỏ dưới mắt
					k.box(Vector3(s * 0.27, 0.44, 0.475), Vector3(0.035, 0.16, 0.03), Color("#8f2318"), 0.0)
				k.lathe(Vector3(0, 0.76, -0.03), [[0.40, -0.03, IRON], [0.45, 0.0, IRON], [0.43, 0.09, IRON], [0.36, 0.10, IRON]], 14)
			for i in 7:
				var z := 0.26 - i * 0.12
				k.tube([Vector3(0, 0.88 - absf(z) * 0.22, z), Vector3(0.03 * (i % 3 - 1), 1.10 - absf(z) * 0.25, z - 0.06), Vector3(0, 1.16 - absf(z) * 0.4, z - 0.20)], 0.085, 0.01, k.jit(Color("#231b19"), 0.1), 5)
			k.pop()
			return "head"
		"belly":
			k.ball(Vector3(0, 0.12, 0.10), Vector3(0.34, 0.25, 0.27), Color("#66543f"), 14, 0.02)
			k.lathe(Vector3(0, -0.10, 0.02), [[0.30, -0.05, Color("#2c1d16")], [0.345, -0.04, Color("#2c1d16")], [0.345, 0.06, Color("#2c1d16")], [0.30, 0.07, Color("#2c1d16")]], 16)
			k.ball(Vector3(0, -0.09, 0.36), Vector3(0.10, 0.09, 0.05), IRON, 9)
			return "spine"
		"fur_mantle":
			var fur := Color("#4a3a30")
			for r in 3:
				for i in 18:
					var a := TAU * (i + 0.5 * (r % 2)) / 18.0
					var d := Vector3(sin(a), 0, cos(a) * 0.85)
					var f := k.jit(fur.lightened(0.05 * (2 - r)), 0.10)
					k.tube([d * (0.17 + r * 0.055) + Vector3(0, 0.27 - r * 0.045, 0), d * (0.30 + r * 0.055) + Vector3(0, 0.23 - r * 0.07, 0), d * (0.36 + r * 0.045) + Vector3(0, 0.06 - r * 0.07, 0)], 0.075, 0.008, f, 5)
			# dây chuyền nanh thú
			for i in 7:
				var a := -0.75 + i * 0.25
				var o := Vector3(sin(a) * 0.36, 0.02 - cos(a) * 0.16, cos(a) * 0.38)
				k.rod(o, o + Vector3(0, -0.12, 0.02), 0.028, 0.0, Color("#d9c9a0"), 5)
			return "chest"
		"spike_pad":
			k.lathe(Vector3(0, 0.02, 0.02), [[0.13, 0.16, IRON.darkened(0.3)], [0.165, 0.14, IRON], [0.16, 0.0, IRON], [0.11, -0.10, IRON], [0.0, -0.14, IRON.lightened(0.1)]], 14)
			k.lathe(Vector3(0, 0.02, 0.02), [[0.165, 0.10, GOLD], [0.18, 0.11, GOLD], [0.18, 0.15, GOLD], [0.165, 0.16, GOLD]], 14)
			for q in [[0.0, -0.10, 0.03], [0.02, -0.02, 0.13], [0.0, 0.07, 0.155]]:
				k.rod(Vector3(0, q[1] * 0.8 + 0.02, q[2] * 0.8 + 0.02), Vector3(0, q[1] * 2.0 + 0.02, q[2] * 1.9 + 0.03), 0.045, 0.0, Color("#d9c9a0"), 6)
			return "upperarm." + word[1]
		"club", "iron_club":
			# chuỳ gỗ thon dần về cán, đai sắt, gai xếp hàng
			var big := name == "iron_club"
			var wood := Color("#4c3324")
			k.lathe(Vector3.ZERO, [[0.0, -0.38, wood], [0.085, -0.36, wood], [0.075, -0.28, wood], [0.07, 0.10, wood], [0.10, 0.45, wood.lightened(0.04)], [0.20, 0.85, wood.lightened(0.06)], [0.245, 1.15, wood.lightened(0.08)], [0.20, 1.34, wood.lightened(0.04)], [0.0, 1.40, wood.lightened(0.1)]], 9, true)
			for y in [0.58, 0.88, 1.20]:
				var r := lerpf(0.10, 0.25, clampf((y - 0.45) / 0.72, 0.0, 1.0)) + 0.012
				k.lathe(Vector3(0, y, 0), [[r - 0.03, -0.045, IRON], [r + 0.012, -0.04, IRON], [r + 0.018, 0.04, IRON], [r - 0.03, 0.045, IRON]], 12)
				for i in (6 if y > 0.6 else 0):
					var a := TAU * (i + (0.5 if y > 1.0 else 0.0)) / 6.0
					var d := Vector3(cos(a), 0, sin(a))
					k.rod(Vector3(0, y, 0) + d * (r - 0.02), Vector3(0, y + 0.02, 0) + d * (r + (0.19 if big else 0.12)), 0.05, 0.0, STEEL if big else IRON, 6)
			if big:
				k.lathe(Vector3(0, 1.24, 0), [[0.27, 0.0, IRON], [0.25, 0.14, IRON], [0.12, 0.22, IRON], [0.0, 0.24, IRON]], 12)
				k.rod(Vector3(0, 1.44, 0), Vector3(0, 1.72, 0), 0.07, 0.0, STEEL, 6)
			for i in 5:
				k.lathe(Vector3(0, -0.22 + i * 0.07, 0), [[0.07, -0.02, Color("#2c1d16")], [0.088, 0.0, Color("#2c1d16")], [0.07, 0.02, Color("#2c1d16")]], 8)
			return "handslot.r"
		"crown":
			k.lathe(Vector3(0, 0.72, 0), [[0.44, 0.0, GOLD.darkened(0.4)], [0.49, 0.0, GOLD], [0.47, 0.05, GOLD], [0.50, 0.17, GOLD], [0.52, 0.20, GOLD], [0.47, 0.20, GOLD.darkened(0.3)], [0.43, 0.03, GOLD.darkened(0.4)]], 20)
			# vòm nhung và hai nẹp vàng bắt chéo: nhìn từ trên xuống không thành cái lỗ
			k.ball(Vector3(0, 0.84, 0), Vector3(0.455, 0.27, 0.455), Color("#6b2f9e"), 16, 0.0, Color("#8a48c0"))
			for q in [Vector3(1, 0, 0.4), Vector3(-0.4, 0, 1)]:
				var e: Vector3 = q.normalized() * 0.47
				k.tube([e + Vector3(0, 0.88, 0), e * 0.72 + Vector3(0, 1.06, 0), Vector3(0, 1.13, 0), -e * 0.72 + Vector3(0, 1.06, 0), -e + Vector3(0, 0.88, 0)], 0.035, 0.035, GOLD, 6)
			k.ball(Vector3(0, 1.18, 0), Vector3.ONE * 0.075, GOLD, 8)
			for i in 7:
				# mũi nhọn dẹt, mũi giữa trán cao nhất
				var a := TAU * i / 7.0
				var d := Vector3(sin(a), 0, cos(a))
				var h := 0.52 if i == 0 else (0.34 if i % 2 else 0.26)
				var side := Vector3(cos(a), 0, -sin(a)) * 0.12
				var foot := d * 0.505 + Vector3(0, 0.90, 0)
				var tip := d * 0.60 + Vector3(0, 0.90 + h, 0)
				k.rod(foot - side, tip, 0.045, 0.012, GOLD, 5)
				k.rod(foot + side, tip, 0.045, 0.012, GOLD, 5)
				k.rod(foot, tip, 0.075, 0.012, GOLD, 5)
				k.ball(d * 0.48 + Vector3(0, 0.815, 0), Vector3.ONE * (0.075 if i == 0 else 0.05), Color(0.95, 0.12, 0.25, 0.35) if i % 2 == 0 else Color(0.55, 0.25, 0.95, 0.35), 7)
			return "head"
		"king_cape":
			var c := Color("#351a5c")
			for i in 5:
				var x0 := -0.42 + i * 0.168
				var x1 := x0 + 0.168
				var z0 := -0.30 - 0.05 * (i % 2)
				var z1 := -0.30 - 0.05 * ((i + 1) % 2)
				for q in [[0.30, -0.45, 1.0, 1.25, 0.0, 0.22], [-0.45, -0.88, 1.25, 1.5, 0.22, 0.32]]:
					k.quad(Vector3(x0 * q[2], q[0], z0 - q[4]), Vector3(x1 * q[2], q[0], z1 - q[4]), Vector3(x1 * q[3], q[1], z1 - q[5]), Vector3(x0 * q[3], q[1], z0 - q[5]), c.lightened(0.08 * (i % 2)), Vector3(0, 0, 0.5))
			k.hang(0, 0.30, -0.88)
			# cổ lông rủ trên hai vai, hở trước ngực cho thấy mặt, cài hai khuy vàng
			for r in 2:
				for i in 17:
					var a := 0.62 + (TAU - 1.24) * (i + 0.5 * r) / 17.0
					var d := Vector3(sin(a), 0, cos(a) * 0.9)
					var f := Color("#2b2430") if (i + r) % 5 == 2 else Color("#cfc6b8")
					k.tube([d * (0.20 + r * 0.06) + Vector3(0, 0.21 - r * 0.03, 0), d * (0.31 + r * 0.07) + Vector3(0, 0.19 - r * 0.05, 0), d * (0.37 + r * 0.06) + Vector3(0, 0.07 - r * 0.06, 0)], 0.075, 0.02, f, 5)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.20, 0.10, 0.31), Vector3(0.07, 0.07, 0.04), GOLD, 8)
			k.tube([Vector3(-0.20, 0.09, 0.33), Vector3(0, 0.02, 0.37), Vector3(0.20, 0.09, 0.33)], 0.018, 0.018, GOLD, 5)
			return "chest"
		"greatsword":
			k.rod(Vector3(0, -0.4, 0), Vector3(0, 0.25, 0), 0.05, 0.05, Color("#1f1428"), 7)
			for i in 6:
				k.lathe(Vector3(0, -0.32 + i * 0.1, 0), [[0.05, -0.02, GOLD.darkened(0.35)], [0.064, 0.0, GOLD.darkened(0.35)], [0.05, 0.02, GOLD.darkened(0.35)]], 7)
			for x in [-1.0, 1.0]:
				k.tube([Vector3(0, 0.27, 0), Vector3(x * 0.20, 0.28, 0), Vector3(x * 0.36, 0.42, 0)], 0.07, 0.02, GOLD, 7)
			k.ball(Vector3(0, 0.30, 0), Vector3(0.11, 0.11, 0.09), Color(0.95, 0.12, 0.25, 0.35), 8)
			k.ball(Vector3(0, -0.45, 0), Vector3.ONE * 0.085, GOLD, 8)
			for s in [-1.0, 1.0]:
				for x in [-1.0, 1.0]:
					# lưỡi có gờ giữa, thắt nhẹ rồi loe ra trước khi nhọn
					var steel := Color("#7d8494") if x * s > 0.0 else Color("#9aa2b2")
					var rows := [[0.36, 0.13], [0.70, 0.115], [1.45, 0.155], [1.95, 0.0]]
					for i in 3:
						var a: Array = rows[i]
						var b: Array = rows[i + 1]
						k.quad(Vector3(0, a[0], s * 0.045), Vector3(x * a[1], a[0], 0), Vector3(x * maxf(b[1], 0.002), b[0], 0), Vector3(0, b[0], s * (0.045 if i < 2 else 0.002)), steel, Vector3(0, 1, 0))
				k.box(Vector3(0, 0.88, s * 0.046), Vector3(0.028, 0.85, 0.014), Color(0.55, 0.25, 0.95, 0.35), 0.0)
			return "handslot.r"
		"tete_head":
			# đầu tê tê: thuôn dài về trước, chúc xuống, vảy xếp từ trán ra gáy
			k.push(Vector3(0, -0.16, 0.16), Vector3(0.30, 0, 0), Vector3.ONE * 1.25)
			k.ball(Vector3(0, 0.42, 0.0), Vector3(0.38, 0.36, 0.44), SCALE_SKIN, 12)
			k.tube([Vector3(0, 0.40, 0.20), Vector3(0, 0.30, 0.55), Vector3(0, 0.17, 0.92)], 0.30, 0.10, SCALE_SKIN, 10)
			k.ball(Vector3(0, 0.17, 0.95), Vector3(0.115, 0.09, 0.09), Color("#4a2c22"), 8)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.235, 0.46, 0.40), Vector3(0.075, 0.085, 0.07), Color(1.0, 0.80, 0.15, 0.15), 8)
				k.ball(Vector3(s * 0.38, 0.40, 0.02), Vector3(0.06, 0.13, 0.12), SCALE_SKIN.darkened(0.2), 7)
			for r in 5:
				for i in range(-2, 3):
					if r == 0 and absi(i) == 2:
						continue
					var z := 0.42 - r * 0.20
					var a := i * 0.52 + (0.26 if r % 2 else 0.0)
					var up := Vector3(sin(a), cos(a), 0)
					var y := 0.46 + (0.0 if r else -0.02)
					_plate(k, Vector3(0, y, z) + up * Vector3(0.32, 0.33, 0).length() * (0.78 if r == 0 else 0.86), (Vector3(0, 0, -1) + up * 0.35).normalized(), up, 0.17, 0.30, SCALE)
			for r in 3:   # gáy
				for i in range(-2, 3):
					var a := i * 0.55
					var d := Vector3(sin(a), 0.0, -cos(a))
					_plate(k, Vector3(0, 0.62 - r * 0.20, 0.0) + d * Vector3(0.38, 0, 0.44).length() * 0.80, (Vector3(0, -1, 0) + d * 0.3).normalized(), d, 0.17, 0.30, SCALE)
			k.pop()
			return "head"
		"tete_back":
			# mai vảy phủ lưng, vai: hàng trên đè hàng dưới
			for r in 6:
				var n := 7 - (r % 2)
				for i in n:
					var a := PI + (i - (n - 1) / 2.0) * 0.40
					var out := Vector3(sin(a), 0.0, cos(a))
					var y := 0.36 - r * 0.125
					var w := 0.36 + 0.05 * sin(r / 5.0 * PI)
					_plate(k, Vector3(out.x * w * 1.08, y, out.z * w), (Vector3(0, -1, 0) + out * 0.42).normalized(), out, 0.155, 0.31, SCALE)
			k.ball(Vector3(0, -0.02, 0.17), Vector3(0.27, 0.32, 0.18), SCALE_SKIN.lightened(0.18), 12)
			return "chest"
		"tete_tail":
			# đuôi to, bè, chấm gần đất
			var pts := [Vector3(0, 0.02, -0.20), Vector3(0, -0.12, -0.48), Vector3(0, -0.30, -0.78), Vector3(0, -0.40, -1.10), Vector3(0, -0.38, -1.42)]
			k.push(Vector3.ZERO, Vector3.ZERO, Vector3(1.35, 1.0, 1.0))
			k.tube(pts, 0.24, 0.05, SCALE_SKIN.darkened(0.1), 9)
			k.pop()
			for r in 9:
				var u := r / 9.0 * 4.0
				var o: Vector3 = pts[int(u)].lerp(pts[int(u) + 1], u - int(u))
				var go: Vector3 = (pts[int(u) + 1] - pts[int(u)]).normalized()
				var rr := lerpf(0.25, 0.07, r / 9.0)
				for i in range(-1, 2):
					var a := i * 0.95 + (0.0 if r % 2 else 0.0)
					var up := Vector3(sin(a) * 1.3, cos(a), 0).normalized()
					_plate(k, o + Vector3(sin(a) * rr * 1.35, cos(a) * rr, 0), (go + up * 0.25).normalized(), up, 0.16 * (1.0 - r * 0.06), 0.27, SCALE)
			return "hips"
		"tete_claw_r", "tete_claw_l":
			for i in 3:
				var x := (i - 1) * 0.11
				k.tube([Vector3(x, 0.02, 0.05), Vector3(x * 1.5, 0.26, 0.13), Vector3(x * 1.7, 0.50, 0.05), Vector3(x * 1.6, 0.66, -0.12)], 0.075, 0.012, Color("#efe2c4"), 7)
			return "handslot.r" if name == "tete_claw_r" else "handslot.l"
		"tete_arm":
			for r in 3:
				for i in 3:
					var a := (i - 1) * 0.75
					var out := Vector3(sin(a), 0, cos(a))
					_plate(k, Vector3(0, 0.02 + r * 0.10, 0) + out * 0.125, (Vector3(0, 1, 0) + out * 0.4).normalized(), out, 0.115, 0.20, SCALE)
			return "upperarm." + word[1]
		"snow_hair":
			# tóc đen xoã dài tới hông, hai lọn trước ngực
			var hair := Color("#17131f")
			k.ball(Vector3(0, 0.66, -0.10), Vector3(0.56, 0.44, 0.52), hair, 14)
			for i in 9:
				var a := PI + (i - 4) * 0.30
				var d := Vector3(sin(a), 0, cos(a))
				k.tube([d * 0.42 + Vector3(0, 0.72, -0.06), d * 0.60 + Vector3(0, 0.25, -0.04), d * 0.66 + Vector3(0, -0.45, -0.06), d * 0.60 + Vector3(0, -1.25 - 0.12 * (i % 2), -0.12)], 0.17, 0.03, k.jit(hair, 0.05), 6, 0.85, 0.15)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.44, 0.74, 0.20), Vector3(s * 0.52, 0.30, 0.30), Vector3(s * 0.46, -0.45, 0.34)], 0.10, 0.02, hair, 6, 0.4)
			return "head"
		"ice_crown":
			k.lathe(Vector3(0, 0.90, -0.04), [[0.44, -0.06, ICE], [0.52, 0.0, ICE_HOT], [0.47, 0.08, ICE]], 16)
			for i in 9:
				var a := TAU * i / 9.0
				var d := Vector3(sin(a), 0, cos(a))
				var h := [0.95, 0.60, 0.42, 0.62, 0.42, 0.42, 0.62, 0.42, 0.60][i] as float
				k.rod(d * 0.46 + Vector3(0, 0.90, -0.04), d * 0.62 + Vector3(0, 0.95 + h, -0.04), 0.105, 0.0, ICE_HOT if i % 2 else ICE, 5)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.19, 0.44, 0.475), Vector3(0.075, 0.06, 0.04), Color(0.45, 0.95, 1.0, 0.0), 8)
			return "head"
		"snow_gown":
			# váy dài phủ đất, không thấy chân: lướt đi như ma
			var blue := Color("#2b52b8")
			k.lathe(Vector3.ZERO, [[0.27, 0.20, Color("#7fd6ff")], [0.30, 0.08, Color("#e6f3fb")], [0.34, -0.08, blue], [0.40, -0.34, blue], [0.49, -0.62, blue.darkened(0.08)], [0.60, -0.83, blue.darkened(0.12)], [0.64, -0.90, Color("#e6f3fb")], [0.62, -0.95, Color("#e6f3fb")], [0.20, -0.90, blue.darkened(0.4)]], 22)
			for i in 11:   # nếp váy và băng nhọn quanh gấu
				var a := TAU * i / 11.0
				var d := Vector3(sin(a), 0, cos(a))
				k.tube([d * 0.31 + Vector3(0, -0.02, 0), d * 0.42 + Vector3(0, -0.36, 0), d * 0.62 + Vector3(0, -0.86, 0)], 0.03, 0.055, Color("#5f8fe8") if i % 2 else Color("#dff0fb"), 5)
				k.rod(d * 0.60 + Vector3(0, -0.92, 0), d * 0.74 + Vector3(0, -0.70, 0), 0.05, 0.0, ICE_HOT, 5)
			var from := k.v.size()
			k.box(Vector3(0, -0.24, 0.40), Vector3(0.15, 0.62, 0.03), Color("#7fd6ff"), 0.0)
			k.hang(from, 0.05, -0.55, 0.2)
			return "hips"
		"ice_staff":
			k.rod(Vector3(0, -0.75, 0), Vector3(0, 1.15, 0), 0.04, 0.05, Color("#dbeaf6"), 7)
			for i in 6:
				var a := TAU * i / 6.0
				var d := Vector3(cos(a), 0, sin(a))
				k.rod(Vector3(0, 1.22, 0) + d * 0.03, Vector3(0, 1.42 + 0.12 * (i % 2), 0) + d * 0.34, 0.07, 0.0, ICE if i % 2 else ICE_HOT, 5)
			k.rod(Vector3(0, 1.10, 0), Vector3(0, 1.85, 0), 0.13, 0.0, ICE_HOT, 6)
			k.ball(Vector3(0, 1.22, 0), Vector3.ONE * 0.13, ICE_HOT, 8)
			return "handslot.r"
		"frost_head":
			# đầu quỷ băng: mặt xanh sẫm, sừng và bờm là băng
			k.push(Vector3(0, -0.14, 0.10), Vector3(0.06, 0, 0), Vector3.ONE * 1.18)
			k.ball(Vector3(0, 0.50, -0.02), Vector3(0.44, 0.44, 0.46), FROST_SKIN, 14, 0.03, FROST_SKIN.lightened(0.08))
			k.ball(Vector3(0, 0.20, 0.10), Vector3(0.44, 0.24, 0.40), FROST_SKIN.darkened(0.10), 12, 0.03)
			k.ball(Vector3(0, 0.40, 0.44), Vector3(0.11, 0.10, 0.10), FROST_SKIN.lightened(0.06), 8)
			k.ball(Vector3(0, 0.22, 0.40), Vector3(0.30, 0.045, 0.13), Color("#141c30"), 10)
			for s in [-1.0, 1.0]:
				k.push(Vector3(s * 0.18, 0.60, 0.40), Vector3(0, 0, s * 0.40))
				k.ball(Vector3.ZERO, Vector3(0.21, 0.07, 0.12), FROST_SKIN.darkened(0.3), 8)
				k.pop()
				k.ball(Vector3(s * 0.18, 0.50, 0.42), Vector3(0.08, 0.055, 0.04), Color(0.55, 1.0, 1.0, 0.0), 8)
				k.tube([Vector3(s * 0.22, 0.18, 0.44), Vector3(s * 0.28, 0.30, 0.54), Vector3(s * 0.27, 0.42, 0.54)], 0.055, 0.01, Color("#e8f4fb"), 6)
				k.tube([Vector3(s * 0.34, 0.74, 0.0), Vector3(s * 0.68, 0.84, 0.02), Vector3(s * 0.86, 1.14, 0.06)], 0.14, 0.01, ICE, 6)
			for i in 6:
				var z := 0.30 - i * 0.15
				k.rod(Vector3(0, 0.86 - absf(z) * 0.3, z), Vector3(0.05 * (i % 3 - 1), 1.34 - absf(z) * 0.5, z - 0.16), 0.11, 0.0, ICE if i % 2 else ICE_HOT, 5)
			k.pop()
			return "head"
		"frost_fur":
			var fur := Color("#6d7690")
			for r in 3:
				for i in 16:
					var a := TAU * (i + 0.5 * (r % 2)) / 16.0
					var d := Vector3(sin(a), 0, cos(a) * 0.85)
					k.tube([d * (0.18 + r * 0.055) + Vector3(0, 0.27 - r * 0.045, 0), d * (0.31 + r * 0.055) + Vector3(0, 0.23 - r * 0.07, 0), d * (0.37 + r * 0.045) + Vector3(0, 0.05 - r * 0.07, 0)], 0.08, 0.008, k.jit(fur.lightened(0.10 * (2 - r)), 0.10), 5)
			return "chest"
		"ice_pad":
			for q in [[0.0, 0.02, 0.10, 0.34], [0.05, -0.05, 0.06, 0.28], [-0.05, 0.09, 0.06, 0.26]]:
				k.rod(Vector3(q[0], q[1], q[2] * 0.4), Vector3(q[0] * 2.2, q[1] - 0.08, q[2] + q[3]), 0.10, 0.0, ICE, 5)
			return "upperarm." + word[1]
		"ice_wall":
			# tảng băng cao gần bằng người, dựng thẳng trước ngực (gắn vào ngực chứ không vào tay, kẻo vung chuỳ là khiên nằm ngang)
			k.push(Vector3(0.14, -0.10, 0.62))
			for q in [[-0.42, 0.28, 1.30, 0.14], [-0.14, 0.32, 1.66, 0.18], [0.17, 0.32, 1.50, 0.18], [0.45, 0.28, 1.16, 0.13]]:
				var h: float = q[2]
				k.push(Vector3(q[0], -0.92, -absf(q[0]) * 0.30), Vector3(0, q[0] * 0.75, 0))
				k.box(Vector3(0, h * 0.42, 0), Vector3(q[1], h * 0.84, q[3]), ICE, 0.05)
				k.rod(Vector3(0, h * 0.80, 0), Vector3(q[0] * 0.18, h * 1.12, 0), q[1] * 0.52, 0.0, ICE_HOT, 4)
				k.box(Vector3(q[1] * 0.10, h * 0.46, q[3] * 0.5), Vector3(0.05, h * 0.50, 0.03), Color(0.92, 0.99, 1.0, 0.45), 0.0)
				k.pop()
			for i in 4:
				k.rod(Vector3(-0.36 + i * 0.24, -0.70 + 0.35 * (i % 2), 0.06), Vector3(-0.42 + i * 0.28, -0.52 + 0.35 * (i % 2), 0.26), 0.09, 0.0, ICE_HOT, 5)
			k.pop()
			return "chest"
		"ice_stub":
			# khiên đã vỡ: còn cái đai và ít mảnh băng
			k.box(Vector3(-0.05, 0.05, 0.10), Vector3(0.42, 0.10, 0.08), Color("#4a556e"), 0.02)
			for i in 3:
				k.rod(Vector3(-0.18 + i * 0.13, 0.05, 0.12), Vector3(-0.24 + i * 0.18, 0.30 - 0.08 * (i % 2), 0.16), 0.08, 0.0, ICE, 4)
			return "handslot.l"
		"ice_mace":
			k.rod(Vector3(0, -0.30, 0), Vector3(0, 0.66, 0), 0.05, 0.05, Color("#2b3450"), 7)
			k.ball(Vector3(0, 0.78, 0), Vector3(0.18, 0.20, 0.18), ICE, 7, 0.08, ICE_HOT, true)
			for i in 6:
				var a := TAU * i / 6.0
				k.rod(Vector3(cos(a) * 0.12, 0.78, sin(a) * 0.12), Vector3(cos(a) * 0.34, 0.80 + 0.05 * (i % 2), sin(a) * 0.34), 0.06, 0.0, ICE_HOT, 5)
			return "handslot.r"
		"yeti_head", "yeti_head_a", "yeti_head_b":
			# con hai đầu: đầu phải theo xương đầu, đầu trái gắn vào ngực nên hai đầu lắc lư khác nhau
			match name:
				"yeti_head":
					_yeti_head(k, Transform3D(Basis.from_euler(Vector3(0.08, 0, 0)).scaled(Vector3.ONE * 1.35), Vector3(0, -0.16, 0.12)), 1.0)
				"yeti_head_a":
					_yeti_head(k, Transform3D(Basis.from_euler(Vector3(0.06, -0.24, 0.24)).scaled(Vector3.ONE * 1.18), Vector3(-0.62, -0.16, 0.14)), 1.0)
				_:
					_yeti_head(k, Transform3D(Basis.from_scale(Vector3(0.70, 0.90, 0.78)) * Basis.from_euler(Vector3(0.14, 0.26, -0.28)).scaled(Vector3.ONE * 0.66), Vector3(0.25, 0.20, 0.08)), -1.0)   # bù phần ngực đã đắp to
			return "chest" if name == "yeti_head_b" else "head"
		"yeti_fur":
			for r in 4:
				for i in 18:
					var a := TAU * (i + 0.5 * (r % 2)) / 18.0
					var d := Vector3(sin(a), 0, cos(a) * 0.85)
					var front := d.z > 0.35 and r > 1
					if front:
						continue
					k.tube([d * (0.16 + r * 0.06) + Vector3(0, 0.30 - r * 0.07, 0), d * (0.34 + r * 0.045) + Vector3(0, 0.25 - r * 0.11, 0), d * (0.41 + r * 0.035) + Vector3(0, 0.02 - r * 0.12, 0)], 0.10, 0.008, k.jit(YETI_FUR.darkened(0.06 * (3 - r)), 0.06), 3)
			return "chest"
		"yeti_belly":
			k.ball(Vector3(0, 0.14, 0.07), Vector3(0.29, 0.26, 0.24), YETI_SKIN.lightened(0.14), 12, 0.02)
			for r in 2:
				for i in 16:
					var a := TAU * (i + 0.5 * r) / 16.0
					var d := Vector3(sin(a), 0, cos(a))
					k.tube([d * 0.26 + Vector3(0, 0.02 - r * 0.08, 0), d * 0.36 + Vector3(0, -0.06 - r * 0.09, 0), d * 0.38 + Vector3(0, -0.24 - r * 0.10, 0)], 0.085, 0.008, k.jit(YETI_FUR.darkened(0.08 * (1 - r)), 0.07), 3)
			return "spine"
		"yeti_arm":
			# lông tua tủa quanh cẳng tay, để hở bàn tay xanh có vuốt
			for r in 3:
				for i in 8:
					var a := TAU * (i + 0.5 * (r % 2)) / 8.0
					var d := Vector3(sin(a), 0, cos(a))
					k.tube([d * 0.10 + Vector3(0, -0.04 + r * 0.08, 0), d * 0.19 + Vector3(0, 0.04 + r * 0.08, 0), d * 0.21 + Vector3(0, 0.17 + r * 0.08, 0)], 0.065, 0.006, k.jit(YETI_FUR.darkened(0.05 * r), 0.07), 3)
			return "lowerarm." + word[1]
		"yeti_leg":
			for r in 2:
				for i in 8:
					var a := TAU * (i + 0.5 * r) / 8.0
					var d := Vector3(sin(a), 0, cos(a))
					k.tube([d * 0.11 + Vector3(0, 0.02 + r * 0.07, 0), d * 0.17 + Vector3(0, 0.07 + r * 0.07, 0), d * 0.19 + Vector3(0, 0.15 + r * 0.06, 0)], 0.06, 0.006, k.jit(YETI_FUR, 0.07), 3)
			return "lowerleg." + word[1]
		"corpse_head":
			# mặt hóp, hốc mắt sâu có đốm xanh, tóc dài rũ, khăn tang trắng buộc ngang trán
			k.push(Vector3(0, -0.02, 0.04), Vector3(0.06, 0, 0), Vector3.ONE * 1.02)
			k.ball(Vector3(0, 0.56, -0.04), Vector3(0.43, 0.44, 0.44), DEAD_SKIN, 14, 0.02, DEAD_SKIN.lightened(0.08))
			k.ball(Vector3(0, 0.22, 0.10), Vector3(0.29, 0.24, 0.30), DEAD_SKIN.darkened(0.08), 12, 0.02, DEAD_SKIN)
			k.ball(Vector3(0, 0.40, 0.39), Vector3(0.055, 0.085, 0.07), DEAD_SKIN.darkened(0.04), 7)
			k.ball(Vector3(0, 0.215, 0.365), Vector3(0.125, 0.075, 0.05), Color("#1d1a1c"), 9)
			for i in 4:
				k.box(Vector3(-0.07 + i * 0.047, 0.262, 0.402), Vector3(0.032, 0.036, 0.02), Color("#d9d2b0"), 0.0)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.165, 0.50, 0.345), Vector3(0.105, 0.085, 0.07), Color("#22282a"), 9)
				k.ball(Vector3(s * 0.165, 0.50, 0.402), Vector3(0.042, 0.036, 0.022), Color(0.50, 1.0, 0.70, 0.05), 7)
				k.ball(Vector3(s * 0.25, 0.30, 0.25), Vector3(0.05, 0.09, 0.07), DEAD_SKIN.darkened(0.25), 7)
			k.lathe(Vector3(0, 0.70, -0.03), [[0.425, -0.075, Color("#d8d2c0")], [0.462, -0.05, Color("#f0ebdc")], [0.450, 0.055, Color("#f0ebdc")], [0.40, 0.075, Color("#d8d2c0")]], 18)
			for s in [-1.0, 1.0]:   # hai đuôi khăn thả sau lưng
				k.tube([Vector3(s * 0.05, 0.70, -0.46), Vector3(s * 0.15, 0.48, -0.60), Vector3(s * 0.12, 0.10, -0.62), Vector3(s * 0.20, -0.26, -0.58)], 0.075, 0.035, Color("#ece6d6"), 5, 1.0)
			for i in 15:
				var a := PI * 0.42 + i * PI * 1.16 / 14.0
				var d := Vector3(sin(a), 0, cos(a))
				var hair: Color = k.jit(Color("#17181c"), 0.10)
				k.tube([Vector3(0, 1.00, -0.05) + d * 0.10, d * 0.43 + Vector3(0, 0.78, -0.04), d * 0.48 + Vector3(0, 0.36, -0.04), d * 0.42 + Vector3(0, -0.02 - 0.14 * (i % 3), -0.05)], 0.105, 0.012, hair, 5, 0.6, 0.35)
			k.ball(Vector3(0, 0.80, -0.06), Vector3(0.435, 0.24, 0.43), Color("#17181c"), 12)
			k.pop()
			return "head"
		"corpse_wrap":
			var cloth := Color("#ddd6c2")
			for i in 4:   # dây liệm quấn chéo ngực
				k.push(Vector3(0, 0.16 - i * 0.125, 0.01), Vector3(0, 0, 0.16 if i % 2 else -0.14))
				k.lathe(Vector3.ZERO, [[0.27, -0.040, cloth.darkened(0.2)], [0.325, -0.030, k.jit(cloth, 0.06)], [0.325, 0.030, k.jit(cloth, 0.06)], [0.27, 0.040, cloth.darkened(0.2)]], 14)
				k.pop()
			for q in [[0.20, 0.10, 0.29, -0.40], [-0.12, -0.05, 0.32, -0.46], [-0.26, 0.14, -0.20, -0.50]]:
				k.tube([Vector3(q[0], q[1], q[2]), Vector3(q[0] * 1.25, q[1] - 0.18, q[2] * 1.18), Vector3(q[0] * 1.15, q[3], q[2] * 1.15)], 0.050, 0.030, cloth, 4, 0.9)
			return "chest"
		"corpse_skirt":
			for i in 13:
				var a := TAU * i / 13.0
				var d := Vector3(sin(a), 0, cos(a) * 0.9)
				k.tube([d * 0.24 + Vector3(0, 0.10, 0), d * 0.31 + Vector3(0, -0.12, 0), d * 0.33 + Vector3(0, -0.34 - 0.10 * (i % 3), 0)], 0.085, 0.045, k.jit(Color("#c8c0a8"), 0.10), 4, 0.8, 0.2)
			k.lathe(Vector3(0, 0.08, 0), [[0.24, -0.04, Color("#8a8068")], [0.285, 0.0, Color("#a89d80")], [0.24, 0.04, Color("#8a8068")]], 14)
			return "hips"
		"corpse_claw":
			for i in 4:
				k.rod(Vector3(-0.09 + i * 0.06, 0.0, 0.02), Vector3(-0.12 + i * 0.08, 0.03, 0.26), 0.026, 0.0, Color("#2b2a26"), 5)
			return "handslot." + word[1]
		"bull_head":
			# đầu trâu: mõm dài, khuyên đồng, sừng cong hình bán nguyệt ngả ra sau
			var horn := Color("#2f2a2c")
			k.push(Vector3(0, -0.16, 0.14), Vector3(0.16, 0, 0), Vector3.ONE * 1.18)
			k.ball(Vector3(0, 0.56, -0.06), Vector3(0.38, 0.38, 0.40), HIDE, 13, 0.02, HIDE.lightened(0.08))
			k.ball(Vector3(0, 0.40, 0.26), Vector3(0.28, 0.27, 0.36), HIDE.lightened(0.03), 12, 0.02, HIDE.lightened(0.10))
			k.ball(Vector3(0, 0.29, 0.52), Vector3(0.245, 0.19, 0.17), Color("#8a7a78"), 12, 0.0, Color("#a39290"))
			k.ball(Vector3(0, 0.17, 0.40), Vector3(0.19, 0.09, 0.20), HIDE.darkened(0.2), 9)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.10, 0.325, 0.665), Vector3(0.048, 0.036, 0.03), Color("#1c1517"), 7)
				k.push(Vector3(s * 0.26, 0.60, 0.235), Vector3(0, s * 0.5, s * 0.25))
				k.ball(Vector3.ZERO, Vector3(0.075, 0.050, 0.045), Color(1.0, 0.25, 0.10, 0.12), 8)
				k.ball(Vector3(0, 0.065, 0.0), Vector3(0.13, 0.045, 0.08), HIDE.darkened(0.25), 8)
				k.pop()
				k.ball(Vector3(s * 0.52, 0.52, -0.08), Vector3(0.19, 0.075, 0.09), HIDE.darkened(0.08), 8)
				k.tube([Vector3(s * 0.20, 0.82, -0.04), Vector3(s * 0.54, 0.86, -0.10), Vector3(s * 0.88, 1.00, -0.16), Vector3(s * 1.02, 1.28, -0.16), Vector3(s * 0.88, 1.56, -0.06)], 0.145, 0.018, horn, 9)
				for j in 3:
					k.rod(Vector3(s * (0.36 + j * 0.13), 0.838 + j * 0.022, -0.068 - j * 0.02), Vector3(s * (0.40 + j * 0.13), 0.845 + j * 0.024, -0.075 - j * 0.02), 0.145 - j * 0.012, 0.143 - j * 0.012, horn.lightened(0.16), 9)
			for i in 9:   # khuyên mũi
				var a := TAU * i / 9.0
				var b := TAU * (i + 1) / 9.0
				k.rod(Vector3(sin(a) * 0.09, 0.20 + cos(a) * 0.09, 0.69), Vector3(sin(b) * 0.09, 0.20 + cos(b) * 0.09, 0.69), 0.020, 0.020, GOLD, 6)
			for i in 7:   # chỏm lông trán
				k.tube([Vector3((i - 3) * 0.06, 0.92, 0.10), Vector3((i - 3) * 0.085, 0.92, 0.28), Vector3((i - 3) * 0.075, 0.72 - 0.03 * (i % 2), 0.36)], 0.060, 0.010, k.jit(Color("#2a2226"), 0.1), 5)
			k.pop()
			return "head"
		"bull_mane":
			for r in 3:
				for i in 13:
					var a := PI * 0.36 + i * PI * 1.28 / 12.0
					var d := Vector3(sin(a), 0, cos(a) * 0.85)
					k.tube([d * (0.15 + r * 0.05) + Vector3(0, 0.30 - r * 0.05, 0), d * (0.28 + r * 0.045) + Vector3(0, 0.24 - r * 0.08, 0), d * (0.33 + r * 0.04) + Vector3(0, 0.04 - r * 0.08, 0)], 0.080, 0.008, k.jit(Color("#2f272b"), 0.12), 4)
			return "chest"
		"bull_rope":
			# dây chão thắt ngang hông, đứt mấy khúc
			for i in 3:
				k.lathe(Vector3(0, -0.06 + i * 0.075, 0.03), [[0.30, -0.035, Color("#9a7c48")], [0.345, 0.0, Color("#c0a062")], [0.30, 0.035, Color("#9a7c48")]], 15)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.10, -0.02, 0.36), Vector3(s * 0.16, -0.22, 0.44), Vector3(s * 0.11, -0.44, 0.42)], 0.040, 0.034, Color("#b39356"), 6, 0.7)
			return "spine"
		"bull_hoof":
			k.lathe(Vector3(0, -0.04, 0.03), [[0.16, 0.0, Color("#241d20")], [0.205, 0.03, Color("#241d20")], [0.15, 0.20, Color("#3a3034")], [0.0, 0.22, HIDE]], 9)
			return "toes." + word[1]
		"wood_head":
			# gốc cây có mặt: trán vỏ sần, mắt nhựa cây, râu rêu, hai cành mọc như gạc
			k.push(Vector3(0, -0.20, 0.13), Vector3(-0.06, 0, 0), Vector3.ONE * 1.14)
			k.ball(Vector3(0, 0.36, 0.05), Vector3(0.32, 0.12, 0.33), SAP, 10)
			k.boulder(Vector3(0, 0.40, -0.04), Vector3(0.47, 0.56, 0.45), BARK, BARK_TOP, 9)
			k.boulder(Vector3(0, 0.02, 0.07), Vector3(0.41, 0.29, 0.41), BARK.darkened(0.08), BARK, 9)
			for i in 9:   # thớ vỏ dọc
				var a := TAU * i / 9.0 + 0.2
				k.tube([Vector3(sin(a) * 0.43, 0.02, cos(a) * 0.42), Vector3(sin(a) * 0.47, 0.48, cos(a) * 0.44), Vector3(sin(a) * 0.33, 0.92, cos(a) * 0.30)], 0.070, 0.035, k.jit(BARK.darkened(0.12), 0.12), 5)
			k.tube([Vector3(0, 0.55, 0.42), Vector3(0.01, 0.48, 0.55), Vector3(-0.02, 0.41, 0.62)], 0.070, 0.036, BARK_TOP, 7)   # mũi là khúc cành gãy
			for s in [-1.0, 1.0]:
				var w := [Vector3(s * 0.26, 0.82, -0.06), Vector3(s * 0.54, 1.08, -0.10), Vector3(s * 0.72, 1.40, -0.04), Vector3(s * 0.68, 1.74, 0.08)]
				k.tube(w, 0.135, 0.030, BARK, 7)
				for q in [[1, Vector3(s * 0.90, 1.16, 0.06)], [2, Vector3(s * 1.04, 1.52, -0.12)], [2, Vector3(s * 0.46, 1.62, 0.10)]]:
					k.tube([w[q[0]], (w[q[0]] + q[1]) / 2.0 + Vector3(0, 0.03, 0), q[1]], 0.065, 0.018, BARK.lightened(0.06), 5)
					_tuft(k, q[1], 0.19)
				_tuft(k, w[3], 0.24)
			for i in 7:   # râu rêu
				var x := (i - 3) * 0.105
				k.tube([Vector3(x, 0.06, 0.42 - absf(x) * 0.35), Vector3(x * 1.05, -0.18, 0.49 - absf(x) * 0.3), Vector3(x * 0.8, -0.46 + absf(x) * 0.7, 0.44)], 0.078, 0.012, k.jit(MOSS, 0.12), 5, 0.6)
			for i in 6:
				_tuft(k, Vector3(sin(i * 1.05) * 0.26, 0.98, cos(i * 1.05) * 0.24 - 0.05), 0.20)
			k.pop()
			return "head"
		"wood_chest":
			k.boulder(Vector3(0, -0.18, 0.0), Vector3(0.44, 0.54, 0.34), BARK, BARK_TOP, 11)
			for i in 12:
				var a := TAU * i / 12.0
				k.tube([Vector3(sin(a) * 0.34, -0.22, cos(a) * 0.29), Vector3(sin(a) * 0.45, 0.06, cos(a) * 0.36), Vector3(sin(a) * 0.30, 0.34, cos(a) * 0.24)], 0.080, 0.050, k.jit(BARK.darkened(0.05), 0.12), 5)
			for s in [-1.0, 1.0]:
				k.boulder(Vector3(s * 0.36, 0.08, -0.02), Vector3(0.25, 0.30, 0.27), BARK, MOSS, 8)
				k.tube([Vector3(s * 0.34, 0.30, -0.14), Vector3(s * 0.50, 0.52, -0.22), Vector3(s * 0.46, 0.76, -0.30)], 0.085, 0.015, BARK, 6)
				_tuft(k, Vector3(s * 0.48, 0.70, -0.28), 0.17)
				for i in 3:   # nấm phát sáng trên vai
					var p := Vector3(s * (0.36 + i * 0.09), 0.34 - i * 0.05, 0.12 - i * 0.03)
					k.rod(p - Vector3(0, 0.06, 0), p + Vector3(0, 0.05, 0), 0.022, 0.018, Color("#d8cfae"), 5)
					k.lathe(p + Vector3(0, 0.04, 0), [[0.085, 0.0, Color("#c98a5a")], [0.075, 0.035, Color(1.0, 0.66, 0.35, 0.5)], [0.0, 0.075, Color(1.0, 0.80, 0.50, 0.4)]], 9)
			# hốc cây giữa ngực, trong có nhựa sáng
			k.push(Vector3(0, 0.05, 0.375), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.17, -0.02, BARK_TOP], [0.155, 0.045, BARK_TOP], [0.115, 0.03, BARK.darkened(0.4)], [0.0, 0.0, SAP_HOT]], 11)
			k.pop()
			for q in [[0.10, 0.20, 0.36], [-0.12, -0.10, 0.36], [0.16, -0.08, 0.35]]:
				k.tube([Vector3(q[0] * 0.8, q[1] * 0.6 + 0.04, 0.39), Vector3(q[0] * 1.6, q[1] * 1.1 + 0.02, 0.385), Vector3(q[0] * 2.2, q[1] * 1.4, 0.32)], 0.020, 0.007, SAP, 5)
			return "chest"
		"wood_belly":
			k.ball(Vector3(0, 0.12, 0), Vector3(0.22, 0.26, 0.18), SAP, 9)
			for i in 9:
				var a := TAU * i / 9.0
				k.tube([Vector3(sin(a) * 0.23, -0.10, cos(a) * 0.20), Vector3(sin(a + 0.35) * 0.27, 0.12, cos(a + 0.35) * 0.23), Vector3(sin(a + 0.7) * 0.25, 0.34, cos(a + 0.7) * 0.22)], 0.088, 0.075, k.jit(BARK, 0.12), 6)
			return "spine"
		"wood_hips":
			k.boulder(Vector3(0, -0.04, 0), Vector3(0.32, 0.26, 0.26), BARK, BARK_TOP, 9)
			for i in 11:
				var a := TAU * i / 11.0
				var d := Vector3(sin(a), 0, cos(a) * 0.85)
				k.tube([d * 0.28 + Vector3(0, 0.08, 0), d * 0.35 + Vector3(0, -0.12, 0), d * 0.34 + Vector3(0, -0.30 - 0.08 * (i % 3), 0)], 0.062, 0.012, k.jit(MOSS if i % 2 else BARK.lightened(0.05), 0.12), 5, 0.5, 0.3)
			return "hips"
		"wood_arm":
			_limb(k, 0.0, 0.26, 0.135, 0.115, 5)
			_tuft(k, Vector3(0, 0.08, -0.15), 0.13)
			return "upperarm." + word[1]
		"wood_fore":
			_limb(k, -0.02, 0.30, 0.125, 0.175, 6)
			k.tube([Vector3(0, 0.10, 0.14), Vector3(0, 0.02, 0.30), Vector3(0.03, 0.06, 0.42)], 0.060, 0.012, BARK, 5)
			_tuft(k, Vector3(0.03, 0.06, 0.42), 0.12)
			return "lowerarm." + word[1]
		"wood_fist":
			k.boulder(Vector3(0, -0.20, 0), Vector3(0.21, 0.38, 0.21), BARK, BARK_TOP, 8)
			for i in 5:   # ngón tay là rễ
				var a := TAU * i / 5.0 + 0.3
				var d := Vector3(cos(a), 0, sin(a))
				k.tube([d * 0.16 + Vector3(0, 0.08, 0), d * 0.27 + Vector3(0, 0.26, 0), d * 0.19 + Vector3(0, 0.46, 0)], 0.075, 0.012, k.jit(BARK.lightened(0.06), 0.1), 6)
			k.lathe(Vector3(0, 0.0, 0), [[0.205, -0.03, SAP], [0.225, 0.0, SAP], [0.205, 0.03, SAP]], 9)
			return "handslot." + word[1]
		"wood_thigh":
			_limb(k, -0.02, 0.24, 0.150, 0.130, 6)
			return "upperleg." + word[1]
		"wood_shin":
			_limb(k, -0.02, 0.22, 0.140, 0.195, 7)
			k.lathe(Vector3(0, 0.02, 0), [[0.13, -0.03, MOSS], [0.185, 0.02, MOSS], [0.14, 0.08, MOSS.darkened(0.1)]], 9)
			return "lowerleg." + word[1]
		"wood_foot":
			k.ball(Vector3(0, -0.02, 0.04), Vector3(0.20, 0.22, 0.08), BARK, 8, 0.05, BARK_TOP, true)
			for i in 4:
				k.tube([Vector3((i - 1.5) * 0.09, 0.08, 0.05), Vector3((i - 1.5) * 0.15, 0.22, 0.05), Vector3((i - 1.5) * 0.19, 0.38, 0.015)], 0.065, 0.012, k.jit(BARK.darkened(0.08), 0.1), 6)
			return "toes." + word[1]
	push_error("Chưa có món đồ: " + name)
	return "head"


## Khúc tay chân Mộc Tinh: mấy thớ gỗ xoắn quanh nhau dọc theo xương, từ y0 tới y1.
static func _limb(k: Kit, y0: float, y1: float, r0: float, r1: float, n: int) -> void:
	k.rod(Vector3(0, y0, 0), Vector3(0, y1, 0), r0 * 0.85, r1 * 0.85, BARK.darkened(0.25), 8)
	for i in n:
		var a := TAU * i / n
		var pts := []
		for j in 4:
			var u := j / 3.0
			var b := a + u * 1.1
			pts.append(Vector3(cos(b), 0, sin(b)) * lerpf(r0, r1, u) + Vector3(0, lerpf(y0, y1, u), 0))
		k.tube(pts, r0 * 0.42, r1 * 0.42, k.jit(BARK if i % 3 else BARK_TOP, 0.12), 5)


## Chùm lá đầu cành.
static func _tuft(k: Kit, at: Vector3, r: float) -> void:
	for i in 3:
		var a := i * 2.2 + at.x * 5.0
		k.ball(at + Vector3(cos(a), 0.25 * (i % 2), sin(a)) * r * 0.55, Vector3(r, r * 0.72, r) * k.rnd(0.68, 0.90), k.jit(MOSS.darkened(0.12), 0.12), 7, 0.16, MOSS.lightened(0.16), true)


## Quai nón từ hai bên vành xuống cằm.
static func _strap(k: Kit, col: Color) -> void:
	for s in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.60, 0.62, 0.04), Vector3(s * 0.575, 0.24, 0.14), Vector3(s * 0.30, -0.06, 0.34), Vector3(0.0, -0.10, 0.42)], 0.026, 0.026, col, 5)


## Một phiến vảy hình thoi có gờ giữa. go: hướng mũi vảy chĩa tới, out: hướng ra ngoài thân.
static func _plate(k: Kit, at: Vector3, go: Vector3, out: Vector3, half: float, l: float, col: Color) -> void:
	var side := go.cross(out).normalized() * half
	var c := k.jit(col, 0.12)
	var up := out.normalized() * half * 0.34
	var top := at - go * l * 0.35
	var tip := at + go * l * 0.65
	var mid := at + up
	var under := at - out
	k.tri(top, at + side, mid, c.lightened(0.10), under)
	k.tri(top, at - side, mid, c.lightened(0.04), under)
	k.tri(tip, at + side, mid, c, under)
	k.tri(tip, at - side, mid, c.darkened(0.14), under)


## Đầu quỷ tuyết: mặt xanh, lông trắng tua quanh, sừng cong, miệng có nanh. s đổi bên lệch của mái lông.
static func _yeti_head(k: Kit, x: Transform3D, s: float) -> void:
	k._stack.push_back(k.xf)
	k.xf = k.xf * x
	k.ball(Vector3(0, 0.44, -0.06), Vector3(0.44, 0.44, 0.42), YETI_FUR, 12, 0.04)
	k.ball(Vector3(0, 0.40, 0.14), Vector3(0.36, 0.36, 0.32), YETI_SKIN, 12)
	k.ball(Vector3(0, 0.22, 0.24), Vector3(0.30, 0.18, 0.25), YETI_SKIN.lightened(0.10), 10)
	k.ball(Vector3(0, 0.21, 0.42), Vector3(0.21, 0.07, 0.10), Color("#10182c"), 9)
	k.ball(Vector3(0, 0.39, 0.46), Vector3(0.09, 0.07, 0.06), Color("#1b3a72"), 7)
	for q in [-1.0, 1.0]:
		k.ball(Vector3(q * 0.155, 0.50, 0.405), Vector3(0.085, 0.085, 0.06), Color(1.0, 0.86, 0.25, 0.1), 8)
		k.ball(Vector3(q * 0.155, 0.49, 0.462), Vector3(0.03, 0.045, 0.02), Color("#10182c"), 6)
		k.rod(Vector3(q * 0.10, 0.17, 0.48), Vector3(q * 0.11, 0.31, 0.51), 0.035, 0.0, Color.WHITE, 5)
		k.tube([Vector3(q * 0.28, 0.72, 0.0), Vector3(q * 0.52, 0.88, 0.04), Vector3(q * 0.56, 1.12, 0.16)], 0.10, 0.012, Color("#f3e6c4"), 7)
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector3(sin(a), cos(a), 0)
		k.tube([d * 0.33 + Vector3(0, 0.42, 0.18), d * 0.47 + Vector3(0, 0.42, 0.14), d * 0.60 + Vector3(0.04 * s, 0.40, -0.02)], 0.085, 0.006, k.jit(YETI_FUR, 0.06), 3)
	for i in 12:   # lông gáy
		var a := (i % 4 - 1.5) * 0.55
		var y := 0.72 - (i / 4) * 0.22
		var d := Vector3(sin(a), 0, -cos(a))
		k.tube([d * 0.34 + Vector3(0, y, -0.06), d * 0.50 + Vector3(0, y - 0.06, -0.06), d * 0.50 + Vector3(0, y - 0.26, -0.06)], 0.13, 0.008, k.jit(YETI_FUR, 0.06), 3)
	for i in 6:
		k.tube([Vector3((i - 2.5) * 0.09, 0.80, 0.22), Vector3((i - 2.5) * 0.10 + 0.05 * s, 0.92, 0.30), Vector3((i - 2.5) * 0.11 + 0.10 * s, 0.76, 0.42)], 0.07, 0.008, k.jit(YETI_FUR, 0.05), 3)
	k.xf = k._stack.pop_back()
