extends RefCounted
## Hình dáng bốn trùm đứng hai chân: Chúa Quỷ Núi, Vua Xương, Hoả Thần, Mộc Tinh. Sói Tinh ở wolf.gd, Thuồng Luồng ở serpent.gd.
## Toạ độ theo trục của xương nó gắn vào, dáng người gốc KayKit (xem cast.gd). Chỉ dùng lúc đúc (tools/bake_cast.gd).
## Sửa xong nhớ đúc lại trùm rồi chạy thin_cast.gd.

const Kit = preload("res://scripts/view/mesh_kit.gd")
const Regalia = preload("res://scripts/view/regalia.gd")

const GOLD := Color("#f0c04a")
const BRONZE := Color("#dc9a40")
const STEEL := Color("#c3ccd6")
const IRON := Color("#6a6f7a")
const BLACK := Color("#4b5168")
const BONE := Color("#e2d3ab")
const HORN := Color("#2e2522")

const SKIN := Color("#5f7440")
const HAIR := Color("#1f1715")
const PAINT := Color("#b02a1c")
const TIGER := Color("#d8842c")
const EYE := Color(1.0, 0.42, 0.05, 0.05)

const SOUL := Color(0.50, 0.14, 0.95, 0.16)
const SOUL_HOT := Color(0.74, 0.36, 1.0, 0.05)
const SHROUD := Color("#34194f")

const ROCK := Color("#2f2628")
const ROCK_TOP := Color("#6a5450")
const OBSIDIAN := Color("#17131a")
const LAVA := Color(1.0, 0.34, 0.03, 0.12)
const LAVA_HOT := Color(1.0, 0.70, 0.16, 0.05)

const BARK := Color("#5e4731")
const BARK_TOP := Color("#8a7448")
const MOSS := Color("#5f8436")
const SAP := Color(0.55, 1.0, 0.26, 0.15)
const SAP_HOT := Color(0.62, 1.0, 0.10, 0.06)
const FLOWER := Color("#d8301f")


## Dựng món `name` vào k, trả về tên xương để gắn; "" nếu không phải đồ của trùm.
static func gear(k: Kit, name: String) -> String:
	var w := name.split(":")
	match w[0]:
		# ------------------------------------------------ Chúa Quỷ Núi: ông kẹ sừng trâu, khoác da cọp
		"d_ogre_head":
			k.push(Vector3(0, -0.16, 0.20), Vector3(-0.24, 0, 0), Vector3.ONE * 1.27)
			k.ball(Vector3(0, 0.56, -0.05), Vector3(0.45, 0.40, 0.46), SKIN, 16, 0.02, SKIN.lightened(0.08))
			k.ball(Vector3(0, 0.17, 0.13), Vector3(0.53, 0.27, 0.45), SKIN.darkened(0.10), 16, 0.02, SKIN)
			k.ball(Vector3(0, 0.02, 0.43), Vector3(0.24, 0.13, 0.15), SKIN.darkened(0.04), 11)   # cằm chẻ
			k.ball(Vector3(0, 0.275, 0.42), Vector3(0.38, 0.085, 0.18), Color("#2a0f0d"), 14)
			for i in 6:   # răng dưới
				var a := -0.60 + i * 0.24
				k.rod(Vector3(sin(a) * 0.36, 0.20, 0.10 + cos(a) * 0.475), Vector3(sin(a) * 0.36, 0.31, 0.11 + cos(a) * 0.485), 0.036, 0.012, BONE, 5)
			# mũi bè, khoen đồng
			k.ball(Vector3(0, 0.47, 0.44), Vector3(0.11, 0.12, 0.12), SKIN.lightened(0.05), 9)
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.085, 0.43, 0.47), Vector3(0.08, 0.065, 0.08), SKIN.lightened(0.02), 8)
			_hoop(k, Vector3(0, 0.375, 0.575), 0.085, 0.020, GOLD, Vector3(PI / 2.0, 0, 0))
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.33, 0.40, 0.29), Vector3(0.16, 0.14, 0.16), SKIN.lightened(0.03), 10)   # gò má
				k.ball(Vector3(s * 0.195, 0.565, 0.385), Vector3(0.145, 0.095, 0.06), Color("#1c1412"), 9)
				k.ball(Vector3(s * 0.195, 0.565, 0.425), Vector3(0.105, 0.066, 0.045), EYE, 9)
				k.ball(Vector3(s * 0.180, 0.565, 0.466), Vector3(0.022, 0.050, 0.012), Color("#1c1412"), 6)
				k.tube([Vector3(s * 0.03, 0.600, 0.455), Vector3(s * 0.20, 0.690, 0.420), Vector3(s * 0.42, 0.800, 0.22)], 0.078, 0.040, SKIN.darkened(0.30), 7)   # chân mày xếch
				# nanh dưới to, bịt đồng ở gốc
				var tusk := [Vector3(s * 0.27, 0.17, 0.47), Vector3(s * 0.37, 0.33, 0.61), Vector3(s * 0.37, 0.52, 0.64), Vector3(s * 0.33, 0.62, 0.62)]
				k.tube(tusk, 0.085, 0.008, BONE, 8)
				k.rod(tusk[0].lerp(tusk[1], 0.45), tusk[0].lerp(tusk[1], 0.72), 0.088, 0.082, GOLD, 9)
				# tai rách, đeo khoen
				k.tube([Vector3(s * 0.42, 0.52, -0.02), Vector3(s * 0.64, 0.58, -0.10), Vector3(s * 0.86, 0.72, -0.22)], 0.115, 0.012, SKIN.darkened(0.06), 7)
				_hoop(k, Vector3(s * 0.66, 0.44, -0.09), 0.085, 0.018, GOLD, Vector3(0, 0, PI / 2.0))
				# vệt sơn chiến
				for i in 2:
					k.tube([Vector3(s * (0.15 + i * 0.11), 0.465 - i * 0.015, 0.462 - i * 0.045), Vector3(s * (0.17 + i * 0.12), 0.40, 0.468 - i * 0.05), Vector3(s * (0.16 + i * 0.12), 0.335, 0.445 - i * 0.04)], 0.032, 0.012, PAINT, 5)
				# sừng trâu: xoè ngang rồi vểnh lên
				_horn(k, [Vector3(s * 0.28, 0.80, -0.02), Vector3(s * 0.60, 0.86, -0.08), Vector3(s * 0.92, 0.98, -0.06), Vector3(s * 1.12, 1.22, 0.04), Vector3(s * 1.12, 1.52, 0.18), Vector3(s * 0.98, 1.78, 0.28)], 0.185, HORN, BONE)
				k.rod(Vector3(s * 0.52, 0.843, -0.064), Vector3(s * 0.62, 0.867, -0.078), 0.176, 0.170, GOLD, 12)
				k.rod(Vector3(s * 0.84, 0.950, -0.064), Vector3(s * 0.90, 0.975, -0.060), 0.138, 0.133, GOLD, 12)
			# vòng trán đồng, giữa là mặt trời tám cánh
			k.lathe(Vector3(0, 0.745, -0.03), [[0.40, -0.04, BRONZE], [0.47, -0.02, BRONZE], [0.45, 0.075, BRONZE], [0.38, 0.09, BRONZE]], 18)
			k.push(Vector3(0, 0.80, 0.415), Vector3(PI / 2.0 - 0.35, 0, 0))
			Regalia._star(k, 0.0, 0.13, 8, GOLD, 0.05)
			k.pop()
			# bờm tóc dựng, rủ dài sau gáy
			for r in 5:
				for i in 5:
					var x := (i - 2) * 0.105
					var z := 0.16 - r * 0.15
					var y := 0.93 - pow(r - 1.0, 2.0) * 0.045 - absf(x) * 0.45
					var c := k.jit(HAIR if (i + r) % 4 else Color("#6e2a1c"), 0.10)
					k.tube([Vector3(x, y - 0.06, z), Vector3(x * 1.5, y + 0.22 - r * 0.035, z - 0.13), Vector3(x * 1.8, y + 0.14 - r * 0.13, z - 0.36), Vector3(x * 1.9, y - 0.12 - r * 0.14, z - 0.46)], 0.085, 0.008, c, 5, 0.5, 0.4)
			k.pop()
			return "head"
		"d_ogre_chest":
			# da cọp vắt hai vai, chuỗi sọ trước ngực
			for r in 3:
				for i in 20:
					var a := TAU * (i + 0.5 * (r % 2)) / 20.0
					var d := Vector3(sin(a), 0, cos(a) * 0.86)
					var f := Color("#241815") if (i + r) % 4 == 1 else (Color("#f0dcae") if r == 2 else TIGER)
					k.tube([d * (0.17 + r * 0.055) + Vector3(0, 0.28 - r * 0.045, 0), d * (0.315 + r * 0.055) + Vector3(0, 0.24 - r * 0.07, 0), d * (0.375 + r * 0.045) + Vector3(0, 0.05 - r * 0.075, 0)], 0.076, 0.008, k.jit(f, 0.08), 5)
			k.tube([Vector3(-0.32, 0.12, 0.20), Vector3(-0.18, -0.03, 0.40), Vector3(0, -0.09, 0.45), Vector3(0.18, -0.03, 0.40), Vector3(0.32, 0.12, 0.20)], 0.022, 0.022, Color("#3a251a"), 5)
			for i in 3:
				var a := (i - 1) * 0.50
				_skull(k, Vector3(sin(a) * 0.40, -0.10 + absf(a) * 0.16, cos(a) * 0.45), Vector3(0.05, a, 0), 0.145 if i == 1 else 0.115, Color(1.0, 0.42, 0.08, 0.3))
			for s: float in [-1.0, 1.0]:
				for i in 2:
					var o := Vector3(s * (0.115 + i * 0.13), 0.00 + i * 0.075, 0.435 - i * 0.085)
					k.rod(o, o + Vector3(s * 0.01, -0.13, 0.02), 0.030, 0.0, BONE, 6)
			return "chest"
		"d_ogre_belly":
			k.ball(Vector3(0, 0.13, 0.10), Vector3(0.35, 0.26, 0.28), SKIN.lightened(0.10), 16, 0.02)
			k.ball(Vector3(0, 0.12, 0.375), Vector3(0.028, 0.034, 0.02), SKIN.darkened(0.45), 7)
			k.lathe(Vector3(0, -0.10, 0.02), [[0.31, -0.07, HORN], [0.36, -0.06, HORN], [0.36, 0.07, HORN], [0.31, 0.08, HORN]], 18)
			for y in [-0.075, 0.055]:
				k.lathe(Vector3(0, -0.10 + y, 0.02), [[0.35, -0.012, GOLD], [0.374, 0.0, GOLD], [0.35, 0.012, GOLD]], 18)
			# mặt hổ phù bằng đồng trước bụng
			k.push(Vector3(0, -0.09, 0.37), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.155, -0.03, BRONZE], [0.165, 0.01, BRONZE], [0.13, 0.05, BRONZE], [0.0, 0.07, BRONZE]], 14)
			k.pop()
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(s * 0.058, -0.055, 0.430), Vector3(0.034, 0.028, 0.02), EYE, 7)
				k.tube([Vector3(s * 0.015, -0.03, 0.445), Vector3(s * 0.07, 0.005, 0.435), Vector3(s * 0.13, 0.045, 0.405)], 0.022, 0.006, GOLD, 5)
				k.rod(Vector3(s * 0.045, -0.125, 0.44), Vector3(s * 0.055, -0.195, 0.445), 0.020, 0.0, BONE, 5)
				k.tube([Vector3(s * 0.12, 0.02, 0.39), Vector3(s * 0.20, 0.07, 0.38), Vector3(s * 0.19, 0.14, 0.38)], 0.030, 0.004, GOLD, 5)
			k.ball(Vector3(0, -0.085, 0.45), Vector3(0.028, 0.030, 0.025), GOLD, 7)
			return "spine"
		"d_ogre_skirt":
			# váy da cọp: vạt cam có sọc đen, gấu rách
			var from := k.v.size()
			for i in 9:
				var a := TAU * (i + 0.5) / 9.0
				var low := -0.36 - 0.06 * (i % 3)
				Regalia._flap(k, a, 0.150, 0.175, 0.20, low, 0.34, 0.46, k.jit(TIGER, 0.07), Color("#f0dcae"))
				var d := Vector3(sin(a), 0, cos(a) * 0.95)
				var x := Vector3(cos(a), 0, -sin(a))
				for j in 3:
					var u := 0.18 + j * 0.24
					var m := d * (lerpf(0.34, 0.46, pow(u, 1.2)) + 0.034) + Vector3(0, lerpf(0.20, low, u), 0)
					var s := 1.0 if (i + j) % 2 else -1.0
					k.tri(m + x * s * 0.150 + Vector3(0, 0.030, 0) - d * 0.018, m + x * s * 0.150 - Vector3(0, 0.030, 0) - d * 0.018, m - x * s * 0.05 - Vector3(0, 0.035, 0), Color("#241815"), Vector3(0, m.y, 0))
			k.hang(from, 0.12, -0.45, 0.30)
			return "hips"
		"d_ogre_pad":
			# vai phải: sọ trâu; vai trái: mặt trống đồng có gai
			k.lathe(Vector3(0, 0.02, 0.02), [[0.13, 0.17, HORN], [0.175, 0.15, HORN], [0.17, 0.0, HORN], [0.12, -0.10, HORN], [0.0, -0.14, HORN]], 16)
			k.lathe(Vector3(0, 0.02, 0.02), [[0.17, 0.10, GOLD], [0.186, 0.11, GOLD], [0.186, 0.15, GOLD], [0.17, 0.16, GOLD]], 16)
			if w[1] == "r":
				k.push(Vector3(0, 0.05, 0.17), Vector3.ZERO, Vector3.ONE * 0.85)
				k.ball(Vector3(0, 0.03, 0.05), Vector3(0.115, 0.12, 0.075), BONE, 10)
				k.ball(Vector3(0, 0.17, 0.02), Vector3(0.070, 0.11, 0.055), BONE.darkened(0.06), 9)
				for s: float in [-1.0, 1.0]:
					k.ball(Vector3(s * 0.062, 0.075, 0.095), Vector3(0.034, 0.040, 0.026), Color("#1c1412"), 7)
					k.ball(Vector3(s * 0.025, 0.250, 0.055), Vector3(0.016, 0.022, 0.018), Color("#1c1412"), 6)
					_horn(k, [Vector3(s * 0.08, -0.02, 0.05), Vector3(s * 0.21, -0.04, 0.09), Vector3(s * 0.29, -0.01, 0.20), Vector3(s * 0.27, 0.02, 0.33)], 0.050, HORN, BONE)
				k.pop()
			else:
				k.push(Vector3(0, 0.02, 0.165), Vector3(PI / 2.0, 0, 0))
				k.lathe(Vector3.ZERO, [[0.165, -0.05, BRONZE], [0.180, 0.0, BRONZE], [0.150, 0.045, BRONZE], [0.0, 0.055, BRONZE]], 16)
				Regalia._star(k, 0.05, 0.135, 8, GOLD, 0.035)
				k.pop()
				for q in [[-0.12, 0.10], [0.0, 0.17], [0.12, 0.10], [-0.12, -0.08], [0.12, -0.08]]:
					k.rod(Vector3(q[0], q[1], 0.16), Vector3(q[0] * 1.7, q[1] * 1.6, 0.36), 0.045, 0.0, BONE, 6)
			return "upperarm." + w[1]
		"d_ogre_cuff":
			k.lathe(Vector3.ZERO, [[0.12, 0.0, GOLD], [0.168, 0.005, GOLD], [0.172, 0.035, GOLD], [0.155, 0.045, HORN], [0.165, 0.17, HORN], [0.185, 0.175, GOLD], [0.188, 0.21, GOLD], [0.12, 0.215, GOLD]], 14)
			for i in 5:
				var a := TAU * i / 5.0
				k.rod(Vector3(cos(a) * 0.15, 0.11, sin(a) * 0.15), Vector3(cos(a) * 0.235, 0.09, sin(a) * 0.235), 0.030, 0.0, STEEL, 6)
			return "lowerarm." + w[1]
		"d_ogre_boot":
			for i in 9:
				var a := TAU * i / 9.0
				var d := Vector3(sin(a), 0, cos(a))
				k.tube([d * 0.12 + Vector3(0, -0.03, 0), d * 0.185 + Vector3(0, 0.03, 0), d * 0.195 + Vector3(0, 0.13, 0)], 0.070, 0.008, k.jit(TIGER if i % 3 else Color("#241815"), 0.08), 5)
			return "lowerleg." + w[1]
		"d_ogre_club":
			# chuỳ gốc cây bịt sắt, đầu nở có gai thép, xích quấn cán
			var wood := Color("#5a3d29")
			k.lathe(Vector3.ZERO, [[0.0, -0.42, GOLD], [0.10, -0.40, GOLD], [0.105, -0.32, GOLD], [0.075, -0.28, wood], [0.075, 0.10, wood], [0.105, 0.45, wood], [0.17, 0.72, wood.lightened(0.05)]], 10)
			k.lathe(Vector3.ZERO, [[0.17, 0.70, IRON], [0.235, 0.74, IRON], [0.31, 0.92, IRON], [0.33, 1.14, IRON], [0.27, 1.36, IRON], [0.13, 1.46, IRON], [0.0, 1.48, IRON]], 9, true)
			for q in [[0.735, 0.225], [1.13, 0.335], [1.355, 0.272]]:
				k.lathe(Vector3(0, q[0], 0), [[q[1] - 0.03, -0.035, GOLD], [q[1] + 0.012, -0.028, GOLD], [q[1] + 0.012, 0.028, GOLD], [q[1] - 0.03, 0.035, GOLD]], 14)
			for j in 2:
				for i in 7:
					var a := TAU * (i + 0.5 * j) / 7.0
					var d := Vector3(cos(a), 0, sin(a))
					var y := 0.96 + j * 0.30
					k.rod(d * 0.28 + Vector3(0, y, 0), d * 0.52 + Vector3(0, y + 0.05, 0), 0.062, 0.0, STEEL, 7)
			k.rod(Vector3(0, 1.45, 0), Vector3(0, 1.78, 0), 0.085, 0.0, STEEL, 7)
			for i in 9:
				var a := i * 0.95
				_hoop(k, Vector3(cos(a) * 0.105, 0.30 + i * 0.045, sin(a) * 0.105), 0.040, 0.012, IRON, Vector3(0.5, -a, 0.6 * (1 if i % 2 else -1)))
			for i in 5:
				k.lathe(Vector3(0, -0.22 + i * 0.07, 0), [[0.07, -0.02, HORN], [0.090, 0.0, HORN], [0.07, 0.02, HORN]], 9)
			return "handslot.r"

		# ------------------------------------------------ Vua Xương: giáp đồng đen, mũ lông chim, lửa hồn tím
		"d_king_crown":
			k.lathe(Vector3(0, 0.70, 0), [[0.44, 0.0, GOLD.darkened(0.4)], [0.505, 0.0, GOLD], [0.485, 0.05, GOLD], [0.485, 0.13, GOLD], [0.525, 0.17, GOLD], [0.525, 0.21, GOLD], [0.46, 0.21, GOLD]], 24)
			k.lathe(Vector3(0, 0.70, 0), [[0.492, 0.055, BLACK], [0.500, 0.09, BLACK], [0.492, 0.125, BLACK]], 24)
			k.ball(Vector3(0, 0.80, -0.02), Vector3(0.45, 0.20, 0.45), Color("#23102f"), 14)
			# mũ lông chim bằng đồng: cánh giữa cao nhất, thấp dần ra hai bên
			for i in 9:
				var u := (i - 4) / 4.0
				var a := u * 1.25
				var d := Vector3(sin(a), 0, cos(a))
				var h := 0.78 - 0.36 * absf(u)
				var o := d * 0.47 + Vector3(0, 0.86, 0)
				_feather(k, o, o + Vector3(sin(a) * 0.20, h * 0.55, cos(a) * 0.02), o + Vector3(sin(a) * 0.42, h, -0.10 - 0.05 * absf(u)), 0.092, d, GOLD if i % 2 == 0 else BRONZE)
			k.push(Vector3(0, 0.83, 0.515), Vector3(PI / 2.0 - 0.05, 0, 0))
			Regalia._star(k, 0.0, 0.20, 12, GOLD, 0.05)
			k.ball(Vector3(0, 0.055, 0), Vector3(0.072, 0.05, 0.072), SOUL_HOT, 9)
			k.pop()
			# lửa hồn bốc sau lưng mũ
			for i in 9:
				var a := TAU * i / 9.0
				_flame(k, Vector3(sin(a) * 0.23, 0.93, cos(a) * 0.20 - 0.08), 0.52 + 0.20 * (i % 3), 0.125, 0.35 * (1.0 if i % 2 else -1.0), SOUL if i % 3 else SOUL_HOT)
			for s: float in [-1.0, 1.0]:
				_horn(k, [Vector3(s * 0.44, 0.74, -0.08), Vector3(s * 0.70, 0.72, -0.16), Vector3(s * 0.88, 0.90, -0.14), Vector3(s * 0.90, 1.18, 0.0)], 0.105, Color("#211a2a"), SOUL)
				k.rod(Vector3(s * 0.55, 0.733, -0.113), Vector3(s * 0.63, 0.727, -0.138), 0.106, 0.102, GOLD, 10)
				# ngọn lửa trong hốc mắt
				k.ball(Vector3(s * 0.185, 0.455, 0.355), Vector3(0.080, 0.080, 0.06), SOUL_HOT, 9)
			return "head"
		"d_king_chest":
			Regalia._shell(k, [[0.40, -0.20], [0.395, -0.10], [0.375, 0.02], [0.33, 0.11], [0.26, 0.19]], Color("#1d1826"))
			for j in 4:
				var q: Array = [[0.335, 0.125], [0.375, 0.05], [0.395, -0.03], [0.40, -0.11]][j]
				Regalia._ring_of_scales(k, q[1], q[0], 15, 0.115, BLACK, j)
			Regalia._shell(k, [[0.235, 0.17], [0.30, 0.165], [0.305, 0.20], [0.245, 0.24], [0.21, 0.235]], GOLD)
			# mặt trống đồng trước ngực, giữa là hồn cháy
			k.push(Vector3(0, 0.0, 0.385), Vector3(PI / 2.0 - 0.10, 0, 0))
			k.lathe(Vector3.ZERO, [[0.20, -0.06, BRONZE], [0.215, 0.0, BRONZE], [0.19, 0.035, GOLD], [0.165, 0.030, BRONZE], [0.155, 0.045, GOLD], [0.12, 0.030, OBSIDIAN], [0.0, 0.025, OBSIDIAN]], 22)
			Regalia._star(k, 0.03, 0.135, 12, SOUL, 0.03)
			k.ball(Vector3(0, 0.06, 0), Vector3(0.06, 0.05, 0.06), SOUL_HOT, 9)
			k.pop()
			# xương sườn ôm hai bên
			for s: float in [-1.0, 1.0]:
				for i in 3:
					var y := 0.02 - i * 0.075
					k.tube([Vector3(s * 0.40, y + 0.05, -0.06), Vector3(s * 0.41, y + 0.01, 0.16), Vector3(s * 0.31, y - 0.03, 0.31), Vector3(s * 0.21, y - 0.03, 0.385)], 0.034, 0.014, BONE, 6)
			return "chest"
		"d_king_cape":
			# áo choàng rách, gấu cháy tím, cổ lông
			var from := k.v.size()
			const N := 12
			var rows := [0.0, 0.16, 0.38, 0.62, 0.82, 0.93, 1.0]
			var p := func(i: int, u: float) -> Vector3:
				var x := (float(i) / N - 0.5) * 2.0
				var ridge := 1.0 if i % 2 else 0.0
				var end: float = 1.06 - [0.0, 0.20, 0.06, 0.26, 0.10, 0.17, 0.02, 0.22, 0.08, 0.28, 0.05, 0.16, 0.0][i]
				var half := lerpf(0.36, 0.74, pow(u, 0.8))
				return Vector3(x * half, 0.24 - 0.05 * x * x - u * end, -0.27 + 0.16 * x * x - 0.12 * minf(u * 5.0, 1.0) - 0.26 * u - ridge * (0.014 + 0.065 * u))
			for j in rows.size() - 1:
				for i in N:
					var c := SHROUD.lightened(0.08) if i % 2 else SHROUD.darkened(0.18)
					if j == rows.size() - 2:
						c = SOUL
					elif j == rows.size() - 3:
						c = c.lerp(Color("#8a3ac8"), 0.55)
					k.quad(p.call(i, rows[j]), p.call(i + 1, rows[j]), p.call(i + 1, rows[j + 1]), p.call(i, rows[j + 1]), c, Vector3(0, -0.2, 0.6))
			k.hang(from, 0.20, -0.82)
			for r in 2:
				for i in 18:
					var a := 0.70 + (TAU - 1.40) * (i + 0.5 * r) / 18.0
					var d := Vector3(sin(a), 0, cos(a) * 0.9)
					var f := Color("#2b2430") if (i + r) % 4 == 2 else Color("#d9d1c4")
					k.tube([d * (0.21 + r * 0.06) + Vector3(0, 0.24 - r * 0.03, 0), d * (0.34 + r * 0.07) + Vector3(0, 0.23 - r * 0.05, 0), d * (0.41 + r * 0.06) + Vector3(0, 0.09 - r * 0.06, 0)], 0.082, 0.014, k.jit(f, 0.06), 5)
			for s: float in [-1.0, 1.0]:
				_skull(k, Vector3(s * 0.235, 0.135, 0.315), Vector3(0, s * 0.45, 0), 0.085, SOUL_HOT)
			return "chest"
		"d_king_pad":
			for j in 3:
				var y := 0.115 + 0.075 * j
				var r := 0.225 - 0.022 * j
				k.lathe(Vector3(0, 0, 0.018), [[r - 0.06, y - 0.05, BLACK.darkened(0.35)], [r, y - 0.03, BLACK], [r + 0.014, y + 0.03, BLACK], [r + 0.030, y + 0.032, GOLD], [r + 0.030, y + 0.055, GOLD], [r - 0.03, y + 0.053, GOLD]], 16)
			k.ball(Vector3(0, 0.06, 0.025), Vector3(0.230, 0.15, 0.220), BLACK, 16)
			k.push(Vector3(0, 0.07, 0.225), Vector3(PI / 2.0 - 0.15, 0, 0))
			k.pop()
			_skull(k, Vector3(0, 0.12, 0.215), Vector3(-PI / 2.0 + 0.55, 0, PI), 0.135, SOUL_HOT)
			for x: float in [-1.0, 0.0, 1.0]:
				k.tube([Vector3(x * 0.13, -0.01, 0.17), Vector3(x * 0.20, -0.03, 0.31), Vector3(x * 0.24, 0.05, 0.46 if x == 0.0 else 0.40)], 0.052, 0.004, GOLD if x == 0.0 else BONE, 7)
			return "upperarm." + w[1]
		"d_king_sword":
			# gươm hai lưỡi răng cưa, rãnh giữa cháy lửa hồn
			k.rod(Vector3(0, -0.42, 0), Vector3(0, 0.25, 0), 0.052, 0.052, Color("#1f1428"), 8)
			for i in 6:
				k.lathe(Vector3(0, -0.32 + i * 0.1, 0), [[0.05, -0.02, GOLD], [0.066, 0.0, GOLD], [0.05, 0.02, GOLD]], 8)
			for x: float in [-1.0, 1.0]:
				_horn(k, [Vector3(0, 0.27, 0), Vector3(x * 0.20, 0.25, 0), Vector3(x * 0.36, 0.34, 0), Vector3(x * 0.40, 0.52, 0)], 0.080, GOLD, GOLD)
			_skull(k, Vector3(0, 0.30, 0.03), Vector3.ZERO, 0.135, SOUL_HOT)
			_skull(k, Vector3(0, 0.30, -0.03), Vector3(0, PI, 0), 0.135, SOUL_HOT)
			k.ball(Vector3(0, -0.47, 0), Vector3.ONE * 0.085, SOUL, 9)
			k.lathe(Vector3(0, -0.47, 0), [[0.05, 0.05, GOLD], [0.095, 0.0, GOLD], [0.05, -0.05, GOLD]], 8)
			var rows := [[0.36, 0.115], [0.62, 0.165], [0.70, 0.120], [1.02, 0.185], [1.10, 0.135], [1.44, 0.205], [1.54, 0.150], [1.78, 0.120], [2.12, 0.0]]
			for s: float in [-1.0, 1.0]:
				for x: float in [-1.0, 1.0]:
					for i in rows.size() - 1:
						var a: Array = rows[i]
						var b: Array = rows[i + 1]
						var c := Color("#5a6072") if x * s > 0.0 else Color("#777e93")
						var m0: float = a[1] * 0.62
						var m1: float = b[1] * 0.62
						var z1 := 0.048 if i < rows.size() - 2 else 0.003
						k.quad(Vector3(0, a[0], s * 0.055), Vector3(x * m0, a[0], s * 0.040), Vector3(x * maxf(m1, 0.001), b[0], s * z1 * 0.8), Vector3(0, b[0], s * z1), c, Vector3(0, 1, 0))
						k.quad(Vector3(x * m0, a[0], s * 0.040), Vector3(x * a[1], a[0], 0), Vector3(x * maxf(b[1], 0.002), b[0], 0), Vector3(x * maxf(m1, 0.001), b[0], s * z1 * 0.8), STEEL, Vector3(0, 1, 0))
				k.box(Vector3(0, 1.05, s * 0.054), Vector3(0.034, 1.20, 0.014), SOUL_HOT, 0.0)
				for i in 4:   # vết khắc toả ra hai bên rãnh
					for x: float in [-1.0, 1.0]:
						k.rod(Vector3(0, 0.62 + i * 0.27, s * 0.056), Vector3(x * 0.085, 0.72 + i * 0.27, s * 0.050), 0.013, 0.006, SOUL, 4)
			return "handslot.r"

		# ------------------------------------------------ Hoả Thần: vỏ đá nứt, lõi dung nham
		"d_fire_head":
			k.push(Vector3(0, -0.14, 0.20), Vector3(-0.26, 0, 0), Vector3.ONE * 1.18)
			k.ball(Vector3(0, 0.34, 0.03), Vector3(0.43, 0.42, 0.41), LAVA, 14)
			k.boulder(Vector3(0, 0.50, -0.05), Vector3(0.50, 0.38, 0.49), ROCK, ROCK_TOP, 9)
			k.boulder(Vector3(0, -0.05, 0.07), Vector3(0.47, 0.27, 0.45), ROCK, ROCK_TOP, 9)
			k.ball(Vector3(0, 0.265, 0.36), Vector3(0.31, 0.10, 0.13), LAVA_HOT, 12)
			for i in 6:   # răng trên, răng dưới so le
				var a := -0.70 + i * 0.28
				var d := Vector3(sin(a) * 0.43, 0, cos(a) * 0.43 + 0.05)
				k.rod(d + Vector3(0, 0.40, 0), d + Vector3(0, 0.24 - (0.06 if i == 1 or i == 4 else 0.0), 0.02), 0.062, 0.010, OBSIDIAN, 5)
				if i < 5:
					var e := Vector3(sin(a + 0.14) * 0.44, 0, cos(a + 0.14) * 0.44 + 0.06)
					k.rod(e + Vector3(0, 0.13, 0), e + Vector3(0, 0.27, 0.01), 0.052, 0.008, OBSIDIAN, 5)
			for s: float in [-1.0, 1.0]:
				k.push(Vector3(s * 0.205, 0.580, 0.455), Vector3(0, s * 0.30, s * 0.42))
				k.ball(Vector3.ZERO, Vector3(0.155, 0.072, 0.06), LAVA_HOT, 10)
				k.pop()
				k.tube([Vector3(s * 0.02, 0.610, 0.480), Vector3(s * 0.22, 0.725, 0.430), Vector3(s * 0.46, 0.86, 0.20)], 0.082, 0.040, ROCK.darkened(0.25), 6)
				k.boulder(Vector3(s * 0.36, 0.26, 0.22), Vector3(0.15, 0.24, 0.18), ROCK, ROCK_TOP, 7)
				# sừng đá đen, mút nung đỏ
				_horn(k, [Vector3(s * 0.36, 0.76, -0.06), Vector3(s * 0.70, 0.84, -0.06), Vector3(s * 0.98, 1.04, 0.06), Vector3(s * 1.02, 1.34, 0.26), Vector3(s * 0.90, 1.56, 0.46)], 0.180, OBSIDIAN, LAVA)
				_flame(k, Vector3(s * 0.26, -0.02, 0.34), -0.34, 0.10, s * 0.25, LAVA)
			_flame(k, Vector3(0, -0.02, 0.44), -0.48, 0.13, 0.12, LAVA_HOT)   # râu lửa
			for i in 6:   # bờm lửa từ trán ra gáy, ba hàng
				var z := 0.22 - i * 0.14
				_flame(k, Vector3(0, 0.84 - i * 0.035, z), 0.66 - i * 0.05, 0.17, 0.22 * (1.0 if i % 2 else -1.0), LAVA)
				_flame(k, Vector3(0, 0.84 - i * 0.035, z + 0.03), 0.42 - i * 0.03, 0.12, 0.10, LAVA_HOT)
				for s: float in [-1.0, 1.0]:
					_flame(k, Vector3(s * 0.17, 0.78 - i * 0.05, z - 0.04), 0.42 - i * 0.02, 0.125, s * 0.45, LAVA)
			k.pop()
			return "head"
		"d_fire_chest":
			k.ball(Vector3(0, 0.05, -0.02), Vector3(0.47, 0.36, 0.38), LAVA, 18)
			_crust(k, Vector3(0, 0.05, -0.02), Vector3(0.47, 0.36, 0.38), [[-0.62, 6], [0.05, 8], [0.72, 6]], 0.085, [[0.0, 0.42]])
			# lõi nung giữa ngực, vỏ đá nứt toả ra
			k.ball(Vector3(0, 0.05, 0.345), Vector3(0.135, 0.150, 0.075), LAVA_HOT, 12)
			for i in 7:
				var a := TAU * i / 7.0 + 0.2
				k.rod(Vector3(cos(a) * 0.145, 0.05 + sin(a) * 0.155, 0.40), Vector3(cos(a) * 0.27, 0.05 + sin(a) * 0.27, 0.335), 0.052, 0.020, OBSIDIAN, 5)
			for s: float in [-1.0, 1.0]:
				# hai vai là hai miệng núi lửa
				k.push(Vector3(s * 0.43, 0.17, -0.05), Vector3(0, 0, -s * 0.42))
				k.lathe(Vector3.ZERO, [[0.33, -0.20, ROCK], [0.30, 0.02, ROCK], [0.24, 0.16, ROCK.lightened(0.04)], [0.17, 0.30, ROCK_TOP], [0.125, 0.29, OBSIDIAN], [0.10, 0.20, LAVA]], 9, true)
				k.ball(Vector3(0, 0.20, 0), Vector3(0.125, 0.07, 0.125), LAVA_HOT, 9)
				_flame(k, Vector3(0, 0.22, 0), 0.40, 0.105, s * 0.22, LAVA)
				_flame(k, Vector3(0, 0.22, 0.03), 0.24, 0.07, -s * 0.16, LAVA_HOT)
				for i in 4:   # dung nham chảy xuống sườn
					var a := TAU * i / 4.0 + 0.7
					var d := Vector3(cos(a), 0, sin(a))
					k.tube([d * 0.165 + Vector3(0, 0.30, 0), d * 0.245 + Vector3(0, 0.17, 0), d * 0.310 + Vector3(0, 0.02, 0), d * 0.335 + Vector3(0, -0.12, 0)], 0.030, 0.014, LAVA, 5)
				for i in 3:
					var a := TAU * i / 3.0 + 0.3
					var d := Vector3(cos(a), 0, sin(a))
					k.rod(d * 0.24 + Vector3(0, 0.02, 0), d * 0.42 + Vector3(0, 0.26, 0), 0.075, 0.0, OBSIDIAN, 5)
				k.pop()
			for i in 4:   # gai lưng
				k.rod(Vector3(0, 0.32 - i * 0.14, -0.36), Vector3(0, 0.62 - i * 0.16, -0.70 + i * 0.03), 0.115, 0.0, OBSIDIAN, 6)
			return "chest"
		"d_fire_belly":
			k.ball(Vector3(0, 0.12, 0), Vector3(0.285, 0.27, 0.235), LAVA, 12)
			_crust(k, Vector3(0, 0.12, 0), Vector3(0.285, 0.27, 0.235), [[-0.45, 6], [0.35, 6]], 0.06, [])
			return "spine"
		"d_fire_hips":
			k.boulder(Vector3(0, -0.04, 0), Vector3(0.35, 0.27, 0.29), ROCK, ROCK_TOP, 9)
			for i in 9:   # váy phiến đá, khe đỏ
				var a := TAU * i / 9.0
				var d := Vector3(sin(a), 0, cos(a) * 0.88)
				k.rod(d * 0.29 + Vector3(0, 0.12, 0), d * 0.38 + Vector3(0, -0.26 - 0.07 * (i % 3), 0), 0.115, 0.030, ROCK.lightened(0.03 * (i % 2)), 5)
				var b := a + PI / 9.0
				var e := Vector3(sin(b), 0, cos(b) * 0.88)
				k.rod(e * 0.30 + Vector3(0, 0.06, 0), e * 0.335 + Vector3(0, -0.13, 0), 0.030, 0.010, LAVA, 5)
			return "hips"
		"d_fire_arm":
			k.ball(Vector3(0, 0.04, 0), Vector3(0.165, 0.16, 0.165), LAVA, 10)
			_crust(k, Vector3(0, 0.06, 0), Vector3(0.165, 0.17, 0.165), [[-0.5, 4], [0.45, 4]], 0.055, [])
			return "upperarm." + w[1]
		"d_fire_fore":
			k.lathe(Vector3.ZERO, [[0.12, -0.03, LAVA_HOT], [0.165, 0.06, LAVA], [0.20, 0.20, LAVA], [0.16, 0.30, LAVA_HOT]], 10)
			for j in 2:
				for i in 5:
					var a := TAU * (i + 0.5 * j) / 5.0
					var d := Vector3(cos(a), 0, sin(a))
					var r := 0.155 + j * 0.045
					k.push(d * r + Vector3(0, 0.05 + j * 0.155, 0), Vector3(0, -a + PI / 2.0, 0))
					_slab(k, 0.100 + j * 0.022, 0.085, 0.055)
					k.pop()
			for i in 3:
				k.rod(Vector3(0, 0.16 - i * 0.075, 0.19 - i * 0.015), Vector3(0, 0.05 - i * 0.10, 0.45 - i * 0.07), 0.080 - i * 0.012, 0.0, OBSIDIAN, 6)
			return "lowerarm." + w[1]
		"d_fire_fist":
			k.ball(Vector3(0, 0.0, 0), Vector3(0.235, 0.26, 0.235), LAVA, 12)
			_crust(k, Vector3(0, 0.0, 0), Vector3(0.235, 0.26, 0.235), [[-0.78, 4], [0.0, 5], [0.78, 4]], 0.065, [])
			for i in 4:   # đốt tay đỏ rực
				var a := TAU * i / 4.0 + 0.5
				k.rod(Vector3(cos(a) * 0.22, 0.13, sin(a) * 0.22), Vector3(cos(a) * 0.34, 0.24, sin(a) * 0.34), 0.070, 0.012, OBSIDIAN, 6)
			return "handslot." + w[1]
		"d_fire_thigh":
			k.ball(Vector3(0, 0.03, 0), Vector3(0.155, 0.15, 0.155), LAVA, 9)
			_crust(k, Vector3(0, 0.04, 0), Vector3(0.155, 0.16, 0.155), [[-0.45, 4], [0.45, 4]], 0.055, [])
			return "upperleg." + w[1]
		"d_fire_shin":
			k.lathe(Vector3.ZERO, [[0.10, -0.05, LAVA_HOT], [0.155, 0.03, LAVA], [0.19, 0.17, LAVA]], 10)
			for i in 5:
				var a := TAU * i / 5.0
				var d := Vector3(cos(a), 0, sin(a))
				k.push(d * 0.165 + Vector3(0, 0.095, 0), Vector3(0, -a + PI / 2.0, 0))
				_slab(k, 0.112, 0.125, 0.060)
				k.pop()
			k.rod(Vector3(0, 0.02, -0.17), Vector3(0, -0.08, -0.36), 0.075, 0.0, OBSIDIAN, 6)
			return "lowerleg." + w[1]
		"d_fire_foot":
			k.ball(Vector3(0, -0.02, 0.05), Vector3(0.23, 0.23, 0.085), ROCK, 9, 0.05, ROCK_TOP, true)
			for i in 3:
				k.rod(Vector3((i - 1) * 0.14, 0.12, 0.05), Vector3((i - 1) * 0.18, 0.34, 0.015), 0.085, 0.010, OBSIDIAN, 6)
				k.ball(Vector3((i - 1) * 0.14, 0.12, 0.085), Vector3(0.045, 0.03, 0.03), LAVA, 6)
			return "toes." + w[1]

		# ------------------------------------------------ Mộc Tinh: đồ thêm vào thân cây (cast.gd "wood_*"), cây gạo nở hoa đỏ, rễ đa rủ
		"d_wood_face":
			k.push(Vector3(0, -0.20, 0.13), Vector3(-0.06, 0, 0), Vector3.ONE * 1.14)
			# miệng hốc cây rộng, răng gỗ, nhựa sáng bên trong
			k.ball(Vector3(0, 0.235, 0.375), Vector3(0.30, 0.125, 0.13), SAP_HOT, 12)
			for i in 7:
				var a := -0.72 + i * 0.24
				var d := Vector3(sin(a) * 0.41, 0, cos(a) * 0.40 + 0.075)
				k.rod(d + Vector3(0, 0.36, 0), d + Vector3(0, 0.21 - 0.05 * (i % 2), 0.02), 0.055, 0.008, BARK_TOP.lightened(0.15), 5)
				k.rod(d + Vector3(0.05, 0.10, 0), d + Vector3(0.05, 0.22, 0.02), 0.045, 0.008, BARK_TOP, 5)
			for s: float in [-1.0, 1.0]:
				k.push(Vector3(s * 0.205, 0.600, 0.485), Vector3(0, s * 0.2, s * 0.40))
				k.ball(Vector3.ZERO, Vector3(0.150, 0.080, 0.060), SAP_HOT, 10)
				k.pop()
				k.tube([Vector3(s * 0.04, 0.655, 0.500), Vector3(s * 0.22, 0.775, 0.445), Vector3(s * 0.42, 0.92, 0.26), Vector3(s * 0.56, 1.08, 0.16)], 0.070, 0.016, BARK.darkened(0.35), 7)
				# gò má là hai u gỗ
				k.ball(Vector3(s * 0.33, 0.38, 0.30), Vector3(0.14, 0.13, 0.13), BARK.lightened(0.05), 9, 0.05)
			# tán lá dày thêm ba lớp, hoa gạo đỏ nở khắp
			for q in [[Vector3(0, 1.10, -0.10), 0.34], [Vector3(0.38, 1.02, -0.26), 0.27], [Vector3(-0.38, 1.02, -0.26), 0.27], [Vector3(0, 0.92, -0.44), 0.30], [Vector3(0.70, 1.78, 0.02), 0.27], [Vector3(-0.70, 1.78, 0.02), 0.27], [Vector3(1.02, 1.54, -0.10), 0.22], [Vector3(-1.02, 1.54, -0.10), 0.22], [Vector3(0.90, 1.20, 0.06), 0.20], [Vector3(-0.90, 1.20, 0.06), 0.20]]:
				_leaves(k, q[0], q[1])
			for i in 5:   # dây leo rủ từ tán xuống hai bên mặt
				for s: float in [-1.0, 1.0]:
					var o := Vector3(s * (0.48 + i * 0.13), 1.06 + i * 0.13, -0.10 + 0.05 * (i % 2))
					var l := 0.55 + 0.12 * (i % 3)
					k.tube([o, o + Vector3(s * 0.05, -l * 0.5, 0.03), o + Vector3(s * 0.03, -l, 0.0)], 0.026, 0.008, MOSS.darkened(0.15), 4, 1.0)
					for j in 3:
						k.ball(o + Vector3(s * 0.05, -l * (0.35 + j * 0.28), 0.03), Vector3(0.050, 0.030, 0.050), MOSS.lightened(0.12), 5, 0.0, Color(0, 0, 0, 0), true)
			k.pop()
			return "head"
		"d_wood_roots":
			# rễ đa rủ quanh vai, lụa đỏ quấn ngang thân
			for i in 16:
				var a := TAU * i / 16.0
				if absf(wrapf(a, -PI, PI)) < 0.55:
					continue
				var d := Vector3(sin(a), 0, cos(a) * 0.86)
				var l := 0.62 + 0.16 * (i % 3)
				k.tube([d * 0.36 + Vector3(0, 0.20, 0), d * 0.50 + Vector3(0, 0.02, 0), d * 0.53 + Vector3(0, -l * 0.5, 0), d * 0.50 + Vector3(0, -l, 0)], 0.040, 0.008, k.jit(BARK_TOP, 0.12), 5, 0.8, 0.35)
			k.tube([Vector3(-0.40, 0.22, 0.10), Vector3(-0.26, 0.10, 0.37), Vector3(0.02, -0.12, 0.43), Vector3(0.28, -0.28, 0.32), Vector3(0.38, -0.36, 0.04)], 0.055, 0.055, FLOWER.darkened(0.10), 6)
			k.ball(Vector3(-0.27, 0.10, 0.41), Vector3(0.08, 0.07, 0.05), FLOWER, 8)
			var from := k.v.size()
			for s in [0.0, 1.0]:
				Regalia._ribbon(k, [Vector3(-0.30 + s * 0.09, 0.08, 0.43), Vector3(-0.34 + s * 0.11, -0.16, 0.47), Vector3(-0.35 + s * 0.13, -0.42 - 0.08 * s, 0.48)], 0.045, 0.060, FLOWER.lightened(0.05 * s), GOLD)
			k.hang(from, 0.06, -0.50, 0.7)
			for s: float in [-1.0, 1.0]:   # hai u vai phủ rêu và cành khô chĩa lên
				_leaves(k, Vector3(s * 0.42, 0.42, -0.10), 0.22)
				for q in [[0.44, 0.30, 0.10, 0.60, 0.62, 0.16], [0.52, 0.22, -0.10, 0.80, 0.46, -0.16]]:
					k.tube([Vector3(s * q[0], q[1], q[2]), Vector3(s * (q[0] + q[3]) / 2.0, (q[1] + q[4]) / 2.0 + 0.03, (q[2] + q[5]) / 2.0), Vector3(s * q[3], q[4], q[5])], 0.070, 0.008, BARK.lightened(0.04), 6)
			return "chest"
		"d_wood_band":
			k.lathe(Vector3(0, 0.12, 0), [[0.15, -0.05, FLOWER.darkened(0.15)], [0.185, -0.03, FLOWER], [0.190, 0.03, FLOWER], [0.15, 0.05, FLOWER.darkened(0.15)]], 12)
			k.tube([Vector3(0, 0.12, 0.17), Vector3(0.04, 0.02, 0.30), Vector3(0.02, -0.02, 0.42)], 0.045, 0.012, FLOWER, 5, 0.8)
			return "upperarm." + w[1]
	return ""


# ---------------------------------------------------------------- mảnh dùng chung

## Khoen tròn quanh trục Y, xoay theo euler.
static func _hoop(k: Kit, at: Vector3, r: float, thick: float, col: Color, euler := Vector3.ZERO) -> void:
	k.push(at, euler)
	k.lathe(Vector3.ZERO, [[r - thick, 0.0, col], [r, -thick, col], [r + thick, 0.0, col], [r, thick, col], [r - thick, 0.0, col]], 12)
	k.pop()


## Sừng cong thon dần, có ngấn ở gốc, khúc cuối khác màu.
static func _horn(k: Kit, pts: Array, r: float, col: Color, tip: Color) -> void:
	var n := pts.size() - 1
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var r0 := r * pow(1.0 - u0, 0.75)
		var r1 := r * pow(1.0 - u1, 0.75) if i < n - 1 else 0.004
		k.rod(pts[i], pts[i + 1], r0, r1, tip if i == n - 1 else col, 10)
		k.ball(pts[i], Vector3.ONE * r0 * 1.03, col, 8)
	for i in 3:
		var u := 0.25 + i * 0.27
		var a: Vector3 = pts[0].lerp(pts[1], u)
		var b: Vector3 = pts[0].lerp(pts[1], u + 0.10)
		var q := r * pow(1.0 - u / n, 0.75) * 1.07
		k.rod(a, b, q, q, col.lightened(0.10), 10)


## Lông chim bằng đồng: phiến dẹt có sống giữa, mặt quay theo out.
static func _feather(k: Kit, a: Vector3, m: Vector3, b: Vector3, half: float, out: Vector3, col: Color) -> void:
	var pts := [a, a.lerp(m, 0.6), m, m.lerp(b, 0.55), b]
	var wide := [0.45, 0.85, 1.0, 0.80, 0.0]
	for i in 4:
		var d: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var x := d.cross(out).normalized() * half
		for s: float in [1.0, -1.0]:
			for e: float in [1.0, -1.0]:
				var o := out * 0.030 * e
				k.quad(pts[i] + o, pts[i + 1] + (o if i < 3 else o * 0.1), pts[i + 1] + x * s * wide[i + 1], pts[i] + x * s * wide[i], col, pts[i] - o * 9.0)
	k.ball(m.lerp(b, 0.10) + out * 0.03, Vector3.ONE * half * 0.36, SOUL, 7)


## Lưỡi lửa uốn chữ S. h âm thì rủ xuống. lean: ngả sang bên.
static func _flame(k: Kit, at: Vector3, h: float, r: float, lean: float, col: Color) -> void:
	var pts := []
	for i in 6:
		var u := i / 5.0
		pts.append(at + Vector3(lean * h * u * u + sin(u * 5.0 + at.z * 9.0) * 0.035, h * u, -0.22 * absf(h) * u * u + 0.02 * sin(u * 7.0 + at.x * 7.0)))
	for i in 5:
		var u0 := i / 5.0
		var u1 := (i + 1) / 5.0
		var r0 := r * (0.72 + 1.1 * u0) * (1.0 - u0)
		var r1 := r * (0.72 + 1.1 * u1) * (1.0 - u1)
		k.rod(pts[i], pts[i + 1], r0, maxf(r1, 0.002), col, 7)


## Đầu lâu nhỏ, mặt quay về +z.
static func _skull(k: Kit, at: Vector3, euler: Vector3, s: float, glow: Color) -> void:
	k.push(at, euler, Vector3.ONE * s)
	k.ball(Vector3(0, 0.12, -0.05), Vector3(0.62, 0.58, 0.62), BONE, 10)
	k.ball(Vector3(0, -0.36, 0.14), Vector3(0.40, 0.30, 0.38), BONE.darkened(0.06), 8)
	for x: float in [-1.0, 1.0]:
		k.ball(Vector3(x * 0.25, 0.02, 0.46), Vector3(0.18, 0.18, 0.14), Color("#1c1412"), 7)
		k.ball(Vector3(x * 0.25, 0.02, 0.55), Vector3(0.09, 0.09, 0.07), glow, 6)
	k.ball(Vector3(0, -0.20, 0.52), Vector3(0.07, 0.10, 0.05), Color("#1c1412"), 5)
	for i in 4:
		k.box(Vector3((i - 1.5) * 0.15, -0.46, 0.47), Vector3(0.10, 0.16, 0.08), BONE.lightened(0.10), 0.0)
	k.pop()


## Vỏ đá nứt bọc quanh một khối tròn: mỗi hàng = [vĩ độ, số tảng], giữa các tảng hở khe cho lõi sáng lọt ra.
## gaps: [[góc quanh trục, nửa bề rộng]] chỗ chừa trống ở hàng giữa. Góc 0 là mặt trước.
static func _crust(k: Kit, at: Vector3, r: Vector3, rows: Array, thick: float, gaps: Array) -> void:
	for j in rows.size():
		var lat: float = rows[j][0]
		var n: int = rows[j][1]
		for i in n:
			var a := TAU * (i + 0.5 * (j % 2)) / n + k.rnd(-0.05, 0.05)
			var skip := false
			for g in gaps:
				skip = skip or (absf(lat) < 0.3 and absf(wrapf(a - g[0], -PI, PI)) < g[1])
			if skip:
				continue
			var d := Vector3(sin(a) * cos(lat), sin(lat), cos(a) * cos(lat))
			var ring := maxf(r.x, r.z) * cos(lat)
			var half := ring * PI / n * 0.94
			var tall := r.y * (0.56 if rows.size() == 2 else 0.40)
			k.push(at + d * r, Vector3(-lat, a, 0) + Vector3(k.rnd(-0.08, 0.08), 0, k.rnd(-0.10, 0.10)))
			_slab(k, half, tall, thick)
			k.pop()


## Một phiến đá nứt dựng đứng, mặt ngoài quay về +z, mép vát, hình sáu cạnh méo.
static func _slab(k: Kit, half: float, tall: float, thick: float) -> void:
	var lo := []
	var hi := []
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0 + k.rnd(-0.14, 0.14)
		var e := Vector3(cos(a) * half * 1.08, sin(a) * tall * 1.08, 0) * k.rnd(0.92, 1.05)
		lo.append(e - Vector3(0, 0, thick * 0.9 + absf(e.x) * 0.35))
		hi.append(e * 0.80 + Vector3(0, 0, thick * k.rnd(0.6, 1.0) - absf(e.x) * 0.20))
	var top := Vector3(k.rnd(-0.2, 0.2) * half, k.rnd(-0.1, 0.3) * tall, thick * 1.15)
	var inside := Vector3(0, 0, -thick * 3.0)
	for i in 6:
		var j := (i + 1) % 6
		var up := clampf(0.5 + 0.5 * (hi[i].y + hi[j].y) / (2.0 * tall), 0.0, 1.0)
		k.tri(hi[i], hi[j], top, k.jit(ROCK.lerp(ROCK_TOP, 0.25 + 0.75 * up), 0.10), inside)
		k.quad(lo[i], lo[j], hi[j], hi[i], k.jit(ROCK.lerp(ROCK_TOP, 0.45 * up), 0.08), inside)


## Chùm lá nhiều sắc, điểm hoa gạo đỏ.
static func _leaves(k: Kit, at: Vector3, r: float) -> void:
	for i in 6:
		var a := i * 2.4 + at.x * 3.0
		var o := Vector3(cos(a) * 0.62, 0.18 + 0.40 * (i % 3) - 0.35, sin(a) * 0.62) * r
		var c := MOSS.darkened(0.22) if i % 3 == 0 else (MOSS if i % 3 == 1 else MOSS.lightened(0.10))
		k.ball(at + o, Vector3(r, r * 0.72, r) * k.rnd(0.50, 0.66), k.jit(c, 0.10), 8, 0.14, c.lightened(0.22), true)
	for i in 5:
		var a := i * 1.9 + at.x * 7.0 + 0.6
		var d := Vector3(cos(a) * 0.86, 0.45 + 0.28 * (i % 2), sin(a) * 0.86 + 0.15).normalized()
		_flower(k, at + d * Vector3(r * 1.12, r * 0.98, r * 1.12), d, 0.075)


## Hoa gạo: năm cánh đỏ dày, nhị vàng.
static func _flower(k: Kit, at: Vector3, out: Vector3, r: float) -> void:
	var x := out.cross(Vector3.FORWARD if absf(out.z) < 0.9 else Vector3.RIGHT).normalized()
	var y := out.cross(x)
	for i in 5:
		var a := TAU * i / 5.0
		var d := x * cos(a) + y * sin(a)
		var e := x * cos(a + PI / 2.0) + y * sin(a + PI / 2.0)
		var tip := at + d * r + out * r * 0.45
		var mid := at + d * r * 0.55 + out * r * 0.10
		for s: float in [1.0, -1.0]:
			k.tri(at, mid + e * r * 0.42 * s, tip, FLOWER if s > 0.0 else FLOWER.lightened(0.10), at - out)
	k.ball(at + out * r * 0.25, Vector3.ONE * r * 0.26, GOLD, 5)
