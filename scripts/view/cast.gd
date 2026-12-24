extends RefCounted
## Danh sách nhân vật: thân KayKit nào, giữ mảnh nào, đổi màu gì, đeo thêm gì.
## tools/bake_cast.gd đọc bảng này và đúc mỗi nhân vật thành một lưới duy nhất trong models/cast/.
## Sửa ở đây xong thì chạy lại công cụ đó.

const Kit = preload("res://scripts/view/mesh_kit.gd")

const GOLD := Color("#f0c04a")
const STEEL := Color("#c3ccd6")
const WOOD := Color("#7d5230")
const STRAW := Color("#f3cf74")
const RED := Color("#c5362a")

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
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["Cape", 0.0, 1.0, Color("#8f2a20")], ["", 0.38, 0.58, Color("#b8352a")], ["", -1, -1, Color("#d0a146")]], "gear": ["hat_gold", "spear", "shield_red", "shoulder:r:#c5362a:#f0c04a", "shoulder:l:#c5362a:#f0c04a"]},
	"soldier_2": {"base": "Knight", "scale": 0.47, "parts": ["Knight_Arm", "Knight_Body", "Knight_Head", "Knight_Leg", "Knight_Cape"],
		"dye": [["Leg", -1, -1, Color("#5a4030")], ["Arm", -1, -1, Color("#a83a2c")], ["Head", 0.08, 0.12, Color("#1c1512")], ["Head", 0.05, 0.08, null], ["Head", 0.4, 0.7, Color("#1c1512")], ["Cape", 0.0, 1.0, Color("#a02a20")], ["", 0.9, 1.0, Color("#c5362a")], ["", -1, -1, Color("#c08f3e"), 0.6]], "gear": ["helm_gold", "spear", "shield_red"]},
	"soldier_3": {"base": "Knight", "scale": 0.52, "parts": ["Knight_Arm", "Knight_Body", "Knight_Head", "Knight_Leg", "Knight_Cape"],
		"dye": [["Leg", -1, -1, Color("#3c5068")], ["Head", 0.08, 0.12, Color("#1c1512")], ["Head", 0.05, 0.08, null], ["Head", 0.4, 0.7, Color("#1c1512")], ["Cape", 0.0, 1.0, Color("#1f5f94")], ["", 0.9, 1.0, Color("#2f7fc0")], ["", -1, -1, Color("#9fb4c8"), 0.6]], "gear": ["helm_blue", "spear_long", "shield_tower"]},
	"soldier_4": {"base": "Barbarian", "scale": 0.48, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#2a1d18")], ["", 0.5, 0.7, Color("#7a2230")], ["", -1, -1, Color("#6b4a38")]], "gear": ["topknot", "headband", "sabre_r", "sabre_l"]},
	"reinf": {"base": "Barbarian", "scale": 0.45, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg", "1H_Axe$"],
		"dye": [["1H_Axe", 0.5, 0.7, Color("#8b98a5")], ["Head", -1, -1, Color("#3a2a20")], ["", 0.5, 0.7, Color("#5f8a3c")], ["", -1, -1, Color("#8c7a55")]], "gear": ["hat", "rattan"]},
	"hero": {"base": "Knight", "scale": 0.60, "parts": ["Knight_Arm", "Knight_Body", "Knight_Head", "Knight_Leg", "Knight_Cape"],
		"dye": [["Leg", -1, -1, Color("#4a3b3a")], ["Head", 0.08, 0.12, Color("#1c1512")], ["Head", 0.05, 0.08, null], ["Head", 0.4, 0.7, Color("#1c1512")], ["Cape", 0.0, 1.0, Color("#d03427")], ["", 0.9, 1.0, Color("#f0b53a")], ["", 0.0, 0.08, Color("#8a5a28")], ["Body", -1, -1, Color("#1f9a94"), 0.5], ["", -1, -1, Color("#1f9a94")]], "gear": ["helm_hero", "glaive", "shoulder:r:#1f9a94:#f0c04a", "shoulder:l:#1f9a94:#f0c04a", "bracer:r:#f0c04a:#c5362a", "bracer:l:#f0c04a:#c5362a", "skirt:cape:#1f9a94:#f0c04a", "apron:#c5362a:#f0c04a", "mirror"]},
	"hero_nguyet": {"base": "Rogue", "scale": 0.57, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg", "Rogue_Cape", "2H_Crossbow"],
		"dye": [["Head", 0.0, 0.054, Color("#33263f")], ["Leg", 0.0, 0.047, Color("#4a4590")], ["Leg", 0.047, 0.056, Color("#c9cfe8")], ["Crossbow", -1, -1, Color("#d9b04a")], ["Cape", 0.0, 1.0, Color("#dfe4fb")], ["Head", -1, -1, Color("#231a2c")], ["", 0.38, 0.62, Color("#5a5fc4")], ["", -1, -1, Color("#c9cfe8")]], "gear": ["hair_bun", "sash", "shoulder:r:#c9cfe8:#f0c04a", "shoulder:l:#c9cfe8:#f0c04a", "quiver"]},
	"hero_son": {"base": "Barbarian", "scale": 0.72, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#3a2c22")], ["", 0.5, 0.7, Color("#a8452a")], ["", -1, -1, Color("#6e5a44")]], "gear": ["helm_horn", "maul", "drum_shield", "shoulder:r:#c58a3c:#f0c04a", "shoulder:l:#c58a3c:#f0c04a", "skirt:#c58a3c:#7a3320", "apron:#7a2a1c:#f0c04a"]},
	"hero_van": {"base": "Mage", "scale": 0.58, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#8fdcff")], ["Cape", 0.0, 1.0, Color("#7fb6e0")], ["Head", -1, -1, Color("#e9eef6")], ["", 0.62, 0.8, Color("#e4edf7")], ["", 0.45, 0.62, Color("#5fa8d8")], ["", -1, -1, Color("#a9c6dd")]], "gear": ["hat_white", "sash_blue", "mantle:#3f86c4:#f0c04a"]},
	"hero_hac": {"base": "Rogue", "scale": 0.56, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["Head", -1, -1, Color("#1a1518")], ["", 0.38, 0.62, Color("#4a4466")], ["", 0.0, 0.08, Color("#4c3a3a")], ["", -1, -1, Color("#8a8298")]], "gear": ["mask", "scarf", "sabre_r", "sabre_l", "sash_red", "bracer:r:#c3ccd6:#c5362a", "bracer:l:#c3ccd6:#c5362a", "shoulder:r:#4a4560:#c5362a", "shoulder:l:#4a4560:#c5362a"]},
	"bowman": {"base": "Rogue", "scale": 0.40, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg", "2H_Crossbow"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["Crossbow", -1, -1, Color("#8a8f98")], ["", 0.38, 0.58, Color("#3f7a4a")]], "gear": ["hat"]},
	# người trong tháp: pháp sư theo cấp tháp, người nạp đá, người kéo tời, người châm ngòi
	"wizard": {"base": "Mage", "scale": 0.42, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "Mage_Hat", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#6fdcff")], ["Cape", 0.0, 1.0, Color("#27488f")], ["Hat", 0.0, 1.0, Color("#2f59ad")], ["Hat", -1, -1, Color("#2f59ad")], ["Head", -1, -1, Color("#dfe4ea")], ["", 0.62, 0.8, Color("#3a68c0")], ["", 0.45, 0.62, Color("#d8b45a")]], "gear": ["beard"]},
	"wizard_gold": {"base": "Mage", "scale": 0.43, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "Mage_Hat", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#7fe6ff")], ["Cape", 0.0, 1.0, Color("#b3372a")], ["Hat", 0.0, 1.0, Color("#e0b048")], ["Hat", -1, -1, Color("#e0b048")], ["Head", -1, -1, Color("#eef1f5")], ["", 0.62, 0.8, Color("#c8452f")], ["", 0.45, 0.62, Color("#f0c04a")]], "gear": ["beard", "shoulder:r:#b3372a:#f0c04a", "shoulder:l:#b3372a:#f0c04a"]},
	"wizard_ice": {"base": "Mage", "scale": 0.44, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "Mage_Hat", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#d6f6ff")], ["Cape", 0.0, 1.0, Color("#cfe9f8")], ["Hat", 0.0, 1.0, Color("#eaf6fd")], ["Hat", -1, -1, Color("#eaf6fd")], ["Head", -1, -1, Color("#f4f8fc")], ["", 0.62, 0.8, Color("#8cc8ea")], ["", 0.45, 0.62, Color("#e9f6ff")]], "gear": ["beard"]},
	"wizard_storm": {"base": "Mage", "scale": 0.44, "parts": ["Mage_Arm", "Mage_Body", "Mage_Head", "Mage_Leg", "Mage_Cape", "Mage_Hat", "2H_Staff"],
		"dye": [["Staff", 0.15, 0.62, Color("#d08aff")], ["Cape", 0.0, 1.0, Color("#3b2468")], ["Hat", 0.0, 1.0, Color("#55309a")], ["Hat", -1, -1, Color("#55309a")], ["Head", -1, -1, Color("#c9c2d8")], ["", 0.62, 0.8, Color("#6a3cc0")], ["", 0.45, 0.62, Color("#e0b048")]], "gear": ["beard", "shoulder:r:#3b2468:#c9b8e8", "shoulder:l:#3b2468:#c9b8e8"]},
	"loader": {"base": "Barbarian", "scale": 0.42, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", -1, -1, Color("#2a1d18")], ["", 0.5, 0.7, Color("#b5722c")], ["", -1, -1, Color("#7d6248")]], "gear": ["headband"]},
	"winder": {"base": "Rogue", "scale": 0.40, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["", 0.38, 0.58, Color("#8a4a2c")]], "gear": ["hat"]},
	"gunner": {"base": "Rogue", "scale": 0.40, "parts": ["Rogue_Arm", "Rogue_Body", "Rogue_Head", "Rogue_Leg"],
		"dye": [["Head", 0.0, 0.054, Color("#2a1d18")], ["", 0.38, 0.58, Color("#a02a20")], ["", -1, -1, Color("#c9a050")]], "gear": ["hat_gold", "torch"]},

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
	"ogre": {"base": "Barbarian", "scale": 0.92, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["Head", 0.03, 0.16, Color("#4f7a3e")], ["Arm", 0.5, 0.7, Color("#4f7a3e")], ["Arm", -1, -1, Color("#4f7a3e")], ["", 0.5, 0.7, Color("#7a4a2a")], ["Head", -1, -1, Color("#2c2320")], ["", -1, -1, Color("#5f4a3a")]], "gear": ["ogre_face", "club"]},
	"king": {"base": "Skeleton_Warrior", "scale": 0.92, "parts": ["Skeleton_Warrior_Arm", "Skeleton_Warrior_Body", "Skeleton_Warrior_Head", "Skeleton_Warrior_Jaw", "Skeleton_Warrior_Leg", "Skeleton_Warrior_Eyes", "Skeleton_Warrior_Cloak"],
		"dye": [["Eyes", 0.0, 1.0, Color("#ff3a6a")], ["", 0.9, 1.0, Color("#5a2f8a")], ["Cloak", 0.0, 1.0, Color("#5a2f8a")]], "gear": ["crown", "greatsword", "king_cape", "shoulder:r:#d9a53c:#5a2f8a", "shoulder:l:#d9a53c:#5a2f8a"]},
	"drowned": {"base": "Skeleton_Rogue", "scale": 0.47, "parts": ["Skeleton_Rogue"], "props": [["Skeleton_Axe", "handslot.r"]],
		"dye": [["Eyes", 0.0, 1.0, Color("#7dffe0")], ["Axe", -1, -1, Color("#5f7a72")], ["", 0.88, 1.0, Color("#2f5f52")], ["", 0.056, 0.2, Color("#86bfa6")], ["", -1, -1, Color("#86bfa6")]], "gear": ["weeds"]},
	"imp": {"base": "Skeleton_Minion", "scale": 0.43, "parts": ["Skeleton_Minion"],
		"dye": [["Cloak", 0.0, 1.0, Color("#e0521a")], ["", -1, -1, Color("#40302e")], ["", 0.0, 0.3, Color("#40302e")]], "gear": ["flame_head", "ember_club"]},
	"golem": {"base": "Barbarian", "scale": 1.0, "parts": ["Barbarian_Arm", "Barbarian_Body", "Barbarian_Head", "Barbarian_Leg"],
		"dye": [["", 0.0, 1.0, Color("#3a3133")], ["", -1, -1, Color("#4a4042")]], "gear": ["lava_head", "lava_chest", "lava_fist_r", "lava_fist_l"]},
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
static func gear(k: Kit, name: String) -> String:
	# món dùng chung nhiều người ghi dạng "tên:...:màu chính:màu viền"
	var word := name.split(":")
	var c1 := Color(word[-2]) if word.size() > 2 else GOLD
	var c2 := Color(word[-1]) if word.size() > 2 else GOLD
	match word[0]:
		"hat", "hat_gold":
			var top := Color("#a8342a") if name == "hat_gold" else STRAW
			k.lathe(Vector3(0, 0.60, -0.02), [[0.0, 0.10, WOOD], [0.70, 0.0, STRAW.darkened(0.35)], [0.80, -0.05, STRAW.darkened(0.2)], [0.82, -0.01, top.darkened(0.12)], [0.58, 0.27, top],
				[0.34, 0.54, top.lightened(0.06)], [0.13, 0.76, top.lightened(0.1)], [0.0, 0.88, GOLD if name == "hat_gold" else STRAW.lightened(0.15)]], 20)
			for i in 4:
				var y := 0.0 + i * 0.19
				var r := lerpf(0.82, 0.22, float(i) / 3.4)
				k.lathe(Vector3(0, 0.60 + y, -0.02), [[r + 0.014, 0.0, (GOLD if name == "hat_gold" else STRAW.darkened(0.32))], [r - 0.03, 0.04, (GOLD if name == "hat_gold" else STRAW.darkened(0.32))]], 20)
			# nan nón chạy từ chóp xuống vành
			for i in 16:
				var a := TAU * i / 16.0
				var d := Vector3(cos(a), 0, sin(a))
				var rib := GOLD.darkened(0.25) if name == "hat_gold" else STRAW.darkened(0.20)
				k.tube([d * 0.12 + Vector3(0, 1.365, -0.02), d * 0.345 + Vector3(0, 1.145, -0.02), d * 0.585 + Vector3(0, 0.875, -0.02), d * 0.815 + Vector3(0, 0.60, -0.02)], 0.011, 0.015, rib, 4)
			if name == "hat_gold":
				k.rod(Vector3(0, 1.44, -0.02), Vector3(0, 1.66, -0.06), 0.03, 0.02, GOLD, 6)
				k.ball(Vector3(0, 1.62, -0.10), Vector3(0.10, 0.13, 0.12), RED, 8)
			return "head"
		"helm_gold", "helm_blue", "helm_hero":
			c1 = {"helm_gold": Color("#d9a53c"), "helm_blue": Color("#a9bfd6"), "helm_hero": Color("#f2c24a")}[name]
			c2 = {"helm_gold": Color("#b5352a"), "helm_blue": Color("#2f7fc0"), "helm_hero": Color("#1f8f8a")}[name]
			k.lathe(Vector3(0, 0.48, -0.03), [[0.62, 0.04, c1.darkened(0.2)], [0.66, 0.10, c1], [0.60, 0.16, c1], [0.60, 0.34, c2], [0.50, 0.54, c2], [0.32, 0.70, c1], [0.14, 0.78, c1], [0.10, 0.90, c1], [0.0, 1.0, c1.lightened(0.2)]], 18)
			for s in [-1.0, 1.0]:
				k.box(Vector3(s * 0.57, 0.36, -0.05), Vector3(0.09, 0.42, 0.42), c1, 0.03)
				if name == "helm_hero":
					k.tube([Vector3(s * 0.2, 0.86, 0.5), Vector3(s * 0.42, 1.02, 0.5), Vector3(s * 0.52, 1.26, 0.40)], 0.05, 0.012, GOLD, 6)
			k.box(Vector3(0, 0.36, -0.52), Vector3(0.86, 0.42, 0.09), c2.darkened(0.1), 0.03)
			k.ball(Vector3(0, 0.74, 0.55), Vector3(0.10, 0.12, 0.06), Color("#e8402f"), 8)
			var h := 0.62 if name == "helm_hero" else 0.36
			for i in 7:
				var a := -0.5 + i * 0.16
				k.tube([Vector3(0, 1.42, -0.03), Vector3(sin(a) * 0.12, 1.42 + h * 0.7, -0.12), Vector3(sin(a) * 0.34, 1.42 + h * 0.75, -0.42), Vector3(sin(a) * 0.4, 1.42 + h * 0.1, -0.72)], 0.06, 0.012, k.jit(RED if name != "helm_blue" else Color("#f0f4f8"), 0.12), 5, 1.0 if name == "helm_hero" else 0.8, 0.15)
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
		"helm_horn":
			var br := Color("#c58a3c")
			k.lathe(Vector3(0, 0.50, -0.02), [[0.60, 0.0, br.darkened(0.25)], [0.65, 0.05, br], [0.62, 0.14, br], [0.60, 0.30, br.lightened(0.06)], [0.46, 0.50, br], [0.20, 0.63, br], [0.0, 0.68, GOLD]], 18)
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.50, 0.72, 0.0), Vector3(s * 0.80, 0.80, 0.04), Vector3(s * 0.94, 1.06, 0.10), Vector3(s * 0.86, 1.32, 0.16)], 0.12, 0.02, Color("#f0e2bd"), 8)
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
			var st := Color("#352d30")
			k.boulder(Vector3(0, 0.42, -0.05), Vector3(0.62, 0.74, 0.58), st, Color("#5d4d4b"), 9)
			for s in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.21, 0.52, 0.50), Vector3(0.12, 0.07, 0.07), Color(1.0, 0.75, 0.2, 0.0), 8)
				k.tube([Vector3(s * 0.42, 0.95, 0.0), Vector3(s * 0.78, 1.15, 0.05), Vector3(s * 0.84, 1.55, 0.12)], 0.17, 0.02, Color("#241d20"), 7)
			k.box(Vector3(0, 0.22, 0.52), Vector3(0.46, 0.07, 0.08), Color(1.0, 0.5, 0.1, 0.0), 0.02)
			for i in 9:
				var a := i * 2.4
				k.tube([Vector3(cos(a) * 0.2, 1.0, sin(a) * 0.2 - 0.05), Vector3(cos(a) * 0.24, 1.32, sin(a) * 0.24 - 0.12), Vector3(cos(a) * 0.12, 1.62, sin(a) * 0.12 - 0.25)], 0.13, 0.01, Color(1.0, 0.4, 0.05, 0.15) if i % 2 else Color(1.0, 0.72, 0.2, 0.1), 5)
			return "head"
		"lava_chest":
			var st := Color("#352d30")
			for q in [[0.0, 0.12, 0.30, 0.34], [-0.30, 0.30, 0.10, 0.30], [0.30, 0.30, 0.10, 0.30], [0.0, 0.28, -0.32, 0.36], [0.0, -0.18, 0.28, 0.24]]:
				k.boulder(Vector3(q[0], q[1] - q[3] * 0.6, q[2]), Vector3.ONE * q[3], st, Color("#5d4d4b"), 7)
			for i in 7:
				var a := TAU * i / 7.0
				k.rod(Vector3(cos(a) * 0.12, 0.10, 0.50), Vector3(cos(a) * 0.30, 0.10 + sin(a) * 0.26, 0.50), 0.045, 0.012, Color(1.0, 0.5, 0.1, 0.0), 5)
			k.ball(Vector3(0, 0.10, 0.52), Vector3(0.15, 0.15, 0.10), Color(1.0, 0.8, 0.25, 0.0), 9)
			for s in [-1.0, 1.0]:
				for i in 3:
					k.rod(Vector3(s * (0.36 + i * 0.09), 0.42 - i * 0.05, -0.05), Vector3(s * (0.52 + i * 0.13), 0.80 - i * 0.12, -0.12), 0.11, 0.0, Color("#241d20"), 6)
			return "chest"
		"lava_fist_r", "lava_fist_l":
			k.boulder(Vector3(0, -0.24, 0), Vector3(0.30, 0.50, 0.30), Color("#352d30"), Color("#5d4d4b"), 8)
			for i in 4:
				var a := TAU * i / 4.0 + 0.5
				k.ball(Vector3(cos(a) * 0.25, 0.02, sin(a) * 0.25), Vector3(0.07, 0.14, 0.07), Color(1.0, 0.48, 0.08, 0.05), 6)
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
			k.rod(Vector3(0, -1.15, 0), Vector3(0, 1.30, 0), 0.055, 0.05, Color("#7c2018"), 8)
			k.ball(Vector3(0, -1.2, 0), Vector3(0.08, 0.13, 0.08), GOLD, 8)
			k.lathe(Vector3(0, 1.26, 0), [[0.06, -0.06, GOLD], [0.13, 0.0, GOLD], [0.13, 0.08, GOLD], [0.06, 0.16, GOLD]], 10)
			var edge := [[-0.06, 1.38, 0.16], [-0.10, 1.70, 0.30], [-0.06, 2.05, 0.40], [0.10, 2.34, 0.44], [0.40, 2.62, 0.42]]
			for s in [-1.0, 1.0]:
				for i in edge.size() - 1:
					var a: Array = edge[i]
					var b: Array = edge[i + 1]
					var o := Vector3(0, 0, s * 0.035)
					k.quad(Vector3(a[0], a[1], 0) + o, Vector3(a[2] * 0.55, a[1] - 0.01, 0) + o, Vector3(lerpf(b[0], b[2], 0.55), b[1], 0) + o, Vector3(b[0], b[1], 0) + o, STEEL, Vector3(0.1, 1.9, 0))
					k.quad(Vector3(a[2] * 0.55, a[1] - 0.01, 0) + o, Vector3(a[2], a[1], 0), Vector3(b[2], b[1], 0), Vector3(lerpf(b[0], b[2], 0.55), b[1], 0) + o, Color(0.86, 0.95, 1.0, 0.86), Vector3(0.1, 1.9, 0))
			k.tube([Vector3(-0.05, 1.62, 0), Vector3(-0.24, 1.72, 0), Vector3(-0.28, 1.95, 0)], 0.05, 0.01, GOLD, 5)
			for i in 6:
				var a := TAU * i / 6.0
				k.tube([Vector3(0, 1.22, 0), Vector3(cos(a) * 0.15, 1.08, sin(a) * 0.15), Vector3(cos(a) * 0.12, 0.86, sin(a) * 0.12)], 0.045, 0.01, RED, 4, 0.55)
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
		"ogre_face":
			var ivory := Color("#f0e2bd")
			for s in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.36, 0.78, 0.06), Vector3(s * 0.68, 0.98, 0.10), Vector3(s * 0.78, 1.30, 0.16), Vector3(s * 0.62, 1.52, 0.22)], 0.14, 0.02, ivory, 8)
				k.rod(Vector3(s * 0.17, 0.16, 0.50), Vector3(s * 0.21, 0.42, 0.58), 0.055, 0.008, ivory, 6)
				k.ball(Vector3(s * 0.19, 0.44, 0.475), Vector3(0.075, 0.06, 0.03), Color(1.0, 0.72, 0.15, 0.2), 7)
			k.box(Vector3(0, 0.55, 0.46), Vector3(0.62, 0.10, 0.12), Color("#2c2320"), 0.03)
			for i in 9:
				var a := -0.5 + i * 0.125
				k.tube([Vector3(a * 0.7, 0.98, 0.1), Vector3(a, 1.18, -0.1), Vector3(a * 1.3, 1.1, -0.42)], 0.08, 0.01, k.jit(Color("#2c2320"), 0.1), 5)
			return "head"
		"club":
			k.rod(Vector3(0, -0.35, 0), Vector3(0, 0.55, 0), 0.075, 0.11, WOOD, 9)
			k.ball(Vector3(0, 0.98, 0), Vector3(0.27, 0.52, 0.27), Color("#6b4424"), 11, 0.05)
			for i in 14:
				var a := i * 2.4
				var y := 0.66 + (i % 5) * 0.15
				var d := Vector3(cos(a), 0, sin(a))
				k.rod(Vector3(0, y, 0) + d * 0.22, Vector3(0, y, 0) + d * 0.42, 0.06, 0.0, Color("#b9bcc4"), 5)
			k.lathe(Vector3(0, 0.55, 0), [[0.17, -0.03, Color("#6a6f7a")], [0.21, 0.0, Color("#6a6f7a")], [0.21, 0.07, Color("#6a6f7a")], [0.17, 0.1, Color("#6a6f7a")]], 10)
			return "handslot.r"
		"crown":
			k.lathe(Vector3(0, 0.74, 0), [[0.46, 0.0, GOLD.darkened(0.3)], [0.50, 0.0, GOLD], [0.53, 0.20, GOLD], [0.47, 0.20, GOLD.darkened(0.3)], [0.44, 0.0, GOLD.darkened(0.4)]], 18)
			k.lathe(Vector3(0, 0.80, 0), [[0.49, 0.0, Color("#5a2f8a")], [0.47, 0.14, Color("#6a3a9e")], [0.30, 0.27, Color("#6a3a9e")], [0.0, 0.32, Color("#7a48b0")]], 16)
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector3(cos(a), 0, sin(a)) * 0.51 + Vector3(0, 0.92, 0)
				k.rod(d, d * Vector3(1.12, 1, 1.12) + Vector3(0, 0.30 if i % 2 else 0.44, 0), 0.09, 0.0, GOLD, 5)
				k.ball(d + Vector3(cos(a), 0, sin(a)) * 0.02 - Vector3(0, 0.07, 0), Vector3.ONE * 0.06, Color(0.8, 0.35, 1.0, 0.3) if i % 2 else Color(1.0, 0.3, 0.25, 0.4), 6)
			return "head"
		"king_cape":
			var c := Color("#4a2378")
			for i in 5:
				var x0 := -0.42 + i * 0.168
				var x1 := x0 + 0.168
				var z0 := -0.30 - 0.05 * (i % 2)
				var z1 := -0.30 - 0.05 * ((i + 1) % 2)
				for q in [[0.30, -0.45, 1.0, 1.25, 0.0, 0.22], [-0.45, -0.88, 1.25, 1.5, 0.22, 0.32]]:
					k.quad(Vector3(x0 * q[2], q[0], z0 - q[4]), Vector3(x1 * q[2], q[0], z1 - q[4]), Vector3(x1 * q[3], q[1], z1 - q[5]), Vector3(x0 * q[3], q[1], z0 - q[5]), c.lightened(0.08 * (i % 2)), Vector3(0, 0, 0.5))
			k.hang(0, 0.30, -0.88)
			k.lathe(Vector3(0, 0.36, 0), [[0.40, -0.06, Color("#efe6d2")], [0.50, 0.0, Color("#efe6d2")], [0.42, 0.10, Color("#efe6d2")], [0.28, 0.10, Color("#d8ccb0")]], 14)
			return "chest"
		"greatsword":
			k.rod(Vector3(0, -0.4, 0), Vector3(0, 0.25, 0), 0.06, 0.06, Color("#2a1836"), 7)
			k.box(Vector3(0, 0.28, 0), Vector3(0.62, 0.11, 0.13), GOLD, 0.03)
			k.ball(Vector3(0, -0.45, 0), Vector3.ONE * 0.10, Color(0.75, 0.4, 1.0, 0.2), 7)
			for s in [-1.0, 1.0]:
				for x in [-1.0, 1.0]:
					var blade := Color("#8f8aa8")
					k.quad(Vector3(0, 0.32, s * 0.045), Vector3(x * 0.17, 0.32, 0), Vector3(x * 0.20, 1.65, 0), Vector3(0, 1.65, s * 0.045), blade, Vector3(0, 1, 0))
					k.tri(Vector3(0, 1.65, s * 0.045), Vector3(x * 0.20, 1.65, 0), Vector3(0, 2.1, 0), blade.lightened(0.2), Vector3(0, 1, 0))
				k.box(Vector3(0, 0.95, s * 0.04), Vector3(0.05, 1.1, 0.02), Color(0.75, 0.4, 1.0, 0.2), 0.0)
			return "handslot.r"
	push_error("Chưa có món đồ: " + name)
	return "head"
