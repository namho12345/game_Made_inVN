extends RefCounted
## Đồ của năm tướng: áo giáp, mũ nón, áo choàng, vũ khí. Mỗi món có ba bậc theo cấp tướng (số cuối trong tên món).
## Tên món dạng "tên:...:bậc"; toạ độ theo trục của xương nó gắn vào, dáng người gốc KayKit (xem cast.gd).
## Chỉ dùng lúc đúc (tools/bake_cast.gd). Sửa xong nhớ đúc lại tướng rồi chạy thin_cast.gd.

const Kit = preload("res://scripts/view/mesh_kit.gd")

const GOLD := Color("#f0c04a")
const STEEL := Color("#c3ccd6")
## Ba màu kim loại riêng của tướng, có ghi trong Kit.METAL.
const BRONZE := Color("#dc9a40")
const SILVER := Color("#d6dfee")
const GUNMETAL := Color("#4b5168")
const RED := Color("#d2382b")
const JADE := Color(0.30, 0.95, 0.80, 0.30)
const MOON := Color(0.78, 0.86, 1.0, 0.25)
const FROST := Color(0.45, 0.85, 1.0, 0.22)
const EMBER := Color(1.0, 0.22, 0.16, 0.30)
const HAIR := Color("#1d1614")


## Dựng món `name` vào k, trả về tên xương để gắn; "" nếu không phải đồ của tướng.
static func gear(k: Kit, name: String) -> String:
	var w := name.split(":")
	var t := int(w[-1])
	match w[0]:
		"t_vest":
			# áo giáp vảy che ngực: màu vảy, màu viền
			var c := Color(w[1])
			var e := Color(w[2])
			_shell(k, [[0.40, -0.20], [0.395, -0.10], [0.375, 0.02], [0.33, 0.11], [0.26, 0.19]], c.darkened(0.45))
			for j in 4:
				var q: Array = [[0.335, 0.125], [0.375, 0.05], [0.395, -0.03], [0.40, -0.11]][j]
				_ring_of_scales(k, q[1], q[0], 15, 0.115, c, j)
			_shell(k, [[0.235, 0.17], [0.30, 0.165], [0.305, 0.20], [0.245, 0.24], [0.21, 0.235]], e)
			return "chest"
		"t_belly":
			var c := Color(w[1])
			_shell(k, [[0.405, 0.02], [0.405, 0.30]], c.darkened(0.45))
			for j in 3:
				_ring_of_scales(k, 0.33 - j * 0.085, 0.405, 15, 0.12, c, j + 1)
			return "spine"
		"t_coat":
			# áo vải: thân áo trơn, hai vạt trước bắt chéo, cổ khác màu
			var c := Color(w[1])
			var e := Color(w[2])
			_shell(k, [[0.40, -0.20], [0.395, -0.08], [0.375, 0.03], [0.33, 0.12], [0.25, 0.20]], c)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.21, 0.22, 0.10), Vector3(s * 0.17, 0.14, 0.275), Vector3(s * 0.03, -0.01, 0.365), Vector3(-s * 0.10, -0.15, 0.375)], 0.034, 0.030, e, 6)
			k.tube([Vector3(-0.21, 0.22, 0.10), Vector3(-0.15, 0.24, -0.16), Vector3(0.15, 0.24, -0.16), Vector3(0.21, 0.22, 0.10)], 0.036, 0.036, e, 6)
			return "chest"
		"t_waist":
			_shell(k, [[0.405, 0.0], [0.41, 0.30]], Color(w[1]))
			return "spine"
		"t_belt":
			# đai bản to, khoá tròn trước bụng
			var c := Color(w[1])
			var e := Color(w[2])
			_shell(k, [[0.40, -0.035], [0.43, -0.03], [0.435, 0.0]], e)
			_shell(k, [[0.42, -0.005], [0.435, 0.06], [0.42, 0.125]], c)
			_shell(k, [[0.435, 0.12], [0.43, 0.15], [0.40, 0.155]], e)
			k.push(Vector3(0, 0.06, 0.40), Vector3(PI / 2.0, 0, 0))
			var r := 0.085 + 0.018 * t
			k.lathe(Vector3.ZERO, [[r, -0.03, e], [r + 0.012, 0.02, e], [r - 0.02, 0.05, e], [r - 0.03, 0.035, c.darkened(0.3)], [0.05, 0.045, c.darkened(0.3)], [0.045, 0.07, e], [0.0, 0.085, e]], 16)
			k.pop()
			for s: float in [-1.0, 1.0]:
				for i in 2:
					var a: float = s * (0.62 + i * 0.55)
					k.ball(Vector3(sin(a) * 0.435, 0.06, cos(a) * 0.41), Vector3.ONE * 0.034, e, 6)
			return "spine"
		"t_sash":
			# đai lụa thắt bên hông, hai dải thả dài
			var c := Color(w[1])
			var e := Color(w[2])
			_shell(k, [[0.40, -0.04], [0.435, 0.0], [0.43, 0.05], [0.44, 0.07], [0.43, 0.13], [0.40, 0.16]], c)
			k.ball(Vector3(0.13, 0.05, 0.42), Vector3(0.085, 0.075, 0.05), c.lightened(0.12), 8)
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(0.13 + s * 0.10, 0.075, 0.42), Vector3(0.09, 0.05, 0.035), c.lightened(0.06), 8)
			var from := k.v.size()
			for s in [0.0, 1.0]:
				_ribbon(k, [Vector3(0.10 + s * 0.09, 0.03, 0.435), Vector3(0.09 + s * 0.12, -0.20, 0.475), Vector3(0.10 + s * 0.13, -0.42 - 0.08 * s, 0.50)], 0.05, 0.065, c.lightened(0.05 * s), e)
			k.hang(from, 0.03, -0.55, 0.42)
			return "spine"
		"t_skirt":
			# vạt áo quanh hông: màu vải, màu viền, dài tới đâu, số vạt
			var c := Color(w[1])
			var e := Color(w[2])
			var low := -float(w[3])
			var n := int(w[4])
			var from := k.v.size()
			for i in n:
				var a := TAU * (i + 0.5) / n
				_flap(k, a, 0.385 * sin(PI / n) * 1.12, 0.52 * sin(PI / n) * 0.98, 0.24, low, 0.375, 0.485, c.lightened(0.05 * (i % 2)), e)
			k.hang(from, 0.12, low, 0.32)
			return "hips"
		"t_tassets":
			# giáp che đùi: mấy tấm vảy hai bên hông, trước sau để hở cho vạt vải
			var c := Color(w[1])
			var e := Color(w[2])
			for s: float in [-1.0, 1.0]:
				for i in 3:
					var a: float = s * (0.72 + i * 0.62)
					var d := Vector3(sin(a), 0, cos(a) * 0.96)
					k.push(d * 0.405 + Vector3(0, 0.20, 0), Vector3(-0.20, a, 0))
					k.box(Vector3(0, -0.15, -0.012), Vector3(0.24, 0.34, 0.02), c.darkened(0.45), 0.0)
					for j in 3 + mini(t - 1, 1):
						for x in 3:
							_scale(k, Vector3((x - 1) * 0.078 + (0.0 if j % 2 else 0.01), 0.02 - j * 0.082, 0.0), Vector3(0, 0, 1), 0.042, 0.115, c)
					k.box(Vector3(0, 0.03, 0.02), Vector3(0.26, 0.045, 0.045), e, 0.012)
					k.box(Vector3(0, -0.325, 0.008), Vector3(0.25, 0.035, 0.04), e, 0.01)
					k.pop()
			return "hips"
		"t_pad":
			# giáp vai: chỏm tròn, viền dày, bậc cao có thêm lớp và cánh vểnh. Trục y của xương chạy dọc tay, z hướng lên trời.
			var c := Color(w[2])
			var e := Color(w[3])
			for j in 1 + mini(t, 2):
				var y := 0.115 + 0.075 * j
				var r := 0.215 - 0.022 * j
				k.lathe(Vector3(0, 0, 0.018), [[r - 0.06, y - 0.05, c.darkened(0.35)], [r, y - 0.03, c.darkened(0.06 * j)], [r + 0.014, y + 0.03, c.darkened(0.06 * j)], [r + 0.030, y + 0.032, e], [r + 0.030, y + 0.060, e], [r - 0.03, y + 0.058, e]], 14)
			k.ball(Vector3(0, 0.07, 0.025), Vector3(0.215, 0.135, 0.205), c, 14)
			k.lathe(Vector3(0, 0.02, 0.018), [[0.0, 0.0, e], [0.205, -0.002, e], [0.222, 0.018, e], [0.205, 0.036, e]], 14)
			k.ball(Vector3(0, 0.09, 0.225), Vector3(0.05, 0.05, 0.035), e, 8)
			if t >= 3:   # cánh vểnh như đầu đao mái đình
				for x in [-0.09, 0.0, 0.09]:
					k.tube([Vector3(x, 0.10, 0.19), Vector3(x * 1.3, 0.22, 0.27), Vector3(x * 1.5, 0.30, 0.38 if x == 0.0 else 0.34)], 0.038, 0.006, e, 6)
			return "upperarm." + w[1]
		"t_cuff":
			# giáp cẳng tay
			var c := Color(w[2])
			var e := Color(w[3])
			k.lathe(Vector3.ZERO, [[0.10, 0.0, e], [0.165, 0.005, e], [0.170, 0.035, e], [0.150, 0.045, c], [0.160, 0.13, c.lightened(0.05)], [0.175, 0.185, c], [0.195, 0.19, e], [0.195, 0.225, e], [0.11, 0.23, e]], 14)
			for i in t:
				k.ball(Vector3(0, 0.075 + i * 0.045, 0.158 + i * 0.006), Vector3(0.036 - i * 0.004, 0.026, 0.024), e, 6)
			return "lowerarm." + w[1]
		"t_sleeve":
			# tay áo thụng
			var c := Color(w[2])
			var e := Color(w[3])
			k.lathe(Vector3.ZERO, [[0.12, -0.06, c], [0.145, 0.03, c], [0.19, 0.15, c], [0.235, 0.235, c.lightened(0.05)], [0.250, 0.24, e], [0.250, 0.275, e], [0.225, 0.277, e], [0.13, 0.12, c.darkened(0.5)]], 16)
			return "lowerarm." + w[1]
		"t_greave":
			# giáp ống chân
			var c := Color(w[2])
			var e := Color(w[3])
			k.lathe(Vector3(0, 0, 0.0), [[0.11, 0.0, e], [0.142, 0.0, e], [0.146, 0.022, e], [0.134, 0.028, c], [0.128, 0.10, c], [0.136, 0.106, e], [0.136, 0.128, e], [0.10, 0.13, e]], 14)
			k.ball(Vector3(0, 0.0, -0.115), Vector3(0.085, 0.05, 0.05), e, 8)
			return "lowerleg." + w[1]
		"t_cape":
			# áo choàng xếp nếp, viền gấu; bậc 3 có thêm một dải viền nữa. kiểu "xe": gấu xẻ đuôi én
			_cape(k, Color(w[1]), Color(w[2]), w[3] == "xe", t)
			return "chest"
		"t_medal":
			# gương đồng trước ngực, bậc cao to dần và có tia
			var c := Color(w[1])
			var e := Color(w[2])
			var r := 0.105 + 0.022 * t
			k.push(Vector3(0, 0.03, 0.385), Vector3(PI / 2.0 - 0.10, 0, 0))
			if t > 1:
				_star(k, 0.0, r * 1.45, 12, e, 0.03)
			k.lathe(Vector3.ZERO, [[r, -0.05, e], [r + 0.012, 0.012, e], [r - 0.012, 0.045, e], [r - 0.032, 0.026, c], [r * 0.45, 0.04, c], [r * 0.40, 0.062, e], [0.0, 0.082, e]], 18)
			k.pop()
			return "chest"

		# ------------------------------------------------ Vân Phong: đại đao, khăn đầu rìu đỏ
		"p_head":
			var d := RED.darkened(0.22)
			k.ball(Vector3(0, 0.78, 0.0), Vector3(0.575, 0.43, 0.615), d, 16)
			for i in 3:
				k.push(Vector3(0, 0.62 + i * 0.12, 0.0), Vector3(-0.14, 0, 0.09 * (1 if i % 2 else -1)))
				var r := 0.675 - 0.030 * i * i
				k.lathe(Vector3.ZERO, [[r - 0.07, -0.07, d], [r, -0.03, RED], [r + 0.012, 0.02, RED.lightened(0.06)], [r - 0.06, 0.07, d]], 18)
				k.pop()
			k.ball(Vector3(0, 1.28, -0.22), Vector3(0.21, 0.19, 0.21), HAIR, 10)
			k.lathe(Vector3(0, 1.16, -0.21), [[0.17, -0.05, GOLD], [0.225, 0.0, GOLD], [0.17, 0.05, GOLD]], 12)
			# hai đầu khăn vểnh như lưỡi rìu
			k.ball(Vector3(0.10, 0.80, 0.66), Vector3(0.11, 0.10, 0.08), RED.lightened(0.05), 8)
			for q in [[Vector3(0.10, 0.80, 0.68), Vector3(-0.22, 1.30, 0.68), Vector3(0.09, 1.42, 0.64)], [Vector3(0.10, 0.80, 0.68), Vector3(0.27, 1.34, 0.60), Vector3(0.56, 1.13, 0.56)]]:
				for z in [-1.0, 1.0]:
					var o := Vector3(0, 0, z * 0.02)
					k.tri(q[0] + o, q[1] + o, q[2] + o, RED.lightened(0.10) if z > 0.0 else d, q[0] - o * 9.0)
			# dải khăn sau gáy
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.07, 0.66, -0.60), Vector3(s * 0.20, 0.42, -0.86), Vector3(s * 0.28, 0.02, -1.00), Vector3(s * 0.24, -0.34, -1.02)], 0.095, 0.03, RED, 5, 1.0)
			if t >= 2:   # vành trán đồng
				k.push(Vector3(0, 0.60, 0.0), Vector3(-0.14, 0, 0))
				k.lathe(Vector3.ZERO, [[0.66, -0.055, GOLD], [0.705, -0.035, GOLD], [0.705, 0.02, GOLD], [0.66, 0.04, GOLD]], 20)
				k.pop()
				k.ball(Vector3(0, 0.66, 0.70), Vector3(0.12, 0.13, 0.06), GOLD, 9)
				k.ball(Vector3(0, 0.66, 0.75), Vector3(0.06, 0.07, 0.04), JADE, 8)
			if t >= 3:   # ngôi sao mặt trống đồng trên trán, hai dải khăn vàng dài sau gáy
				k.push(Vector3(0, 0.67, 0.685), Vector3(PI / 2.0 - 0.14, 0, 0))
				_star(k, 0.0, 0.27, 12, GOLD, 0.05)
				k.pop()
				for s: float in [-1.0, 1.0]:
					_ribbon(k, [Vector3(s * 0.12, 0.70, -0.62), Vector3(s * 0.34, 0.40, -0.90), Vector3(s * 0.44, -0.10, -1.06), Vector3(s * 0.46, -0.62, -1.10)], 0.075, 0.10, GOLD.darkened(0.04), RED, 1.0)
			return "head"
		"p_glaive":
			var pole := Color("#7a2a22")
			k.rod(Vector3(0, -1.15, 0), Vector3(0, 1.30, 0), 0.052, 0.048, pole, 9)
			for y in [-0.95, -0.30, 0.22, 0.90]:
				k.lathe(Vector3(0, y, 0), [[0.05, -0.04, GOLD], [0.066, -0.03, GOLD], [0.066, 0.03, GOLD], [0.05, 0.04, GOLD]], 9)
			k.lathe(Vector3(0, -1.15, 0), [[0.0, -0.20, GOLD], [0.05, -0.12, GOLD], [0.085, -0.03, GOLD], [0.06, 0.05, GOLD]], 9)
			# cổ đao loe như miệng rồng ngậm lưỡi
			k.lathe(Vector3(0, 1.24, 0), [[0.055, -0.08, GOLD], [0.12, -0.02, GOLD], [0.10, 0.05, GOLD], [0.15, 0.13, GOLD], [0.13, 0.18, GOLD], [0.0, 0.20, GOLD]], 10)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(0, 1.36, s * 0.05), Vector3(0.06, 1.46, s * 0.075), Vector3(0.10, 1.60, s * 0.06)], 0.035, 0.008, GOLD, 5)
			_tassel(k, Vector3(0, 1.16, 0), 0.30 + 0.05 * t, RED)
			var edge := [[-0.10, 1.40, 0.14], [-0.13, 1.72, 0.20], [-0.10, 2.08, 0.29], [0.02, 2.42, 0.37], [0.30, 2.80, 0.40]]
			_blade(k, edge, 0.042, SILVER, JADE if t >= 3 else Color(0.90, 0.97, 1.0, 0.80), 0.60)
			if t >= 2:   # móc sau sống đao
				k.tube([Vector3(-0.10, 1.66, 0), Vector3(-0.27, 1.76, 0), Vector3(-0.33, 1.95, 0)], 0.055, 0.008, SILVER, 6)
				k.tube([Vector3(-0.10, 1.86, 0), Vector3(-0.22, 1.98, 0), Vector3(-0.24, 2.14, 0)], 0.045, 0.008, SILVER, 6)
			if t >= 3:   # mây vàng chạm trên lưỡi
				for s: float in [-1.0, 1.0]:
					k.tube([Vector3(-0.05, 1.50, s * 0.05), Vector3(0.04, 1.68, s * 0.05), Vector3(-0.05, 1.86, s * 0.05), Vector3(0.05, 2.04, s * 0.05), Vector3(0.03, 2.22, s * 0.048), Vector3(0.16, 2.42, s * 0.04)], 0.022, 0.010, GOLD, 5)
			return "handslot.r"

		# ------------------------------------------------ Thu Nguyệt: nỏ, khăn vấn, trăng khuyết
		"n_head":
			var coil := Color("#3d3a9c")
			k.ball(Vector3(0, 0.86, -0.12), Vector3(0.50, 0.30, 0.46), HAIR, 14)
			# khăn vấn: một vòng nhung quấn quanh đầu, có vân xoắn
			for i in 22:
				var a := TAU * i / 22.0
				var b := TAU * (i + 1) / 22.0
				var y := 0.78 + 0.07 * cos(a)
				k.rod(Vector3(sin(a) * 0.52, y - 0.0, cos(a) * 0.52 - 0.02), Vector3(sin(b) * 0.52, 0.78 + 0.07 * cos(b), cos(b) * 0.52 - 0.02), 0.115, 0.115, coil if i % 2 else coil.lightened(0.13), 8)
			# trăng khuyết trên trán
			_crescent(k, Vector3(0, 0.92, 0.60), 0.155 + 0.02 * t, MOON if t >= 3 else GOLD, 0.0)
			# búi tóc, trâm
			k.ball(Vector3(0, 1.14, -0.26), Vector3(0.21, 0.18, 0.21), HAIR, 10)
			k.lathe(Vector3(0, 1.02, -0.25), [[0.17, -0.04, GOLD], [0.215, 0.0, GOLD], [0.17, 0.04, GOLD]], 12)
			for s: float in [-1.0, 1.0]:
				k.rod(Vector3(0, 1.14, -0.26), Vector3(s * 0.40, 1.24, -0.24), 0.02, 0.026, GOLD, 6)
				k.ball(Vector3(s * 0.42, 1.245, -0.24), Vector3.ONE * 0.062, Color("#ff8fb4"), 7)
				if t >= 2:   # tua ngọc rủ
					k.tube([Vector3(s * 0.42, 1.20, -0.24), Vector3(s * 0.45, 1.02, -0.22), Vector3(s * 0.45, 0.80, -0.20)], 0.018, 0.018, GOLD, 5, 0.4)
					k.ball(Vector3(s * 0.45, 0.78, -0.20), Vector3.ONE * 0.045, MOON, 6)
				k.tube([Vector3(s * 0.40, 0.70, 0.18), Vector3(s * 0.48, 0.42, 0.17), Vector3(s * 0.46, 0.10, 0.14), Vector3(s * 0.42, -0.12, 0.16)], 0.085, 0.02, HAIR, 6, 0.45)
			# tóc dài buộc dải hồng
			var back := 0.0 if t == 1 else 0.30   # có nón sau lưng thì tóc rủ phủ ngoài nón
			for q in [[0.0, 0.20, -0.85], [-0.13, 0.13, -0.68], [0.13, 0.13, -0.74]]:
				k.tube([Vector3(q[0] * 0.8, 0.92, -0.46), Vector3(q[0], 0.40, -0.70 - back * 0.7), Vector3(q[0] * 1.1, -0.20, -0.72 - back), Vector3(q[0] * 0.6, q[2], -0.78 - back)], q[1], 0.03, HAIR, 7, 1.0)
			k.lathe(Vector3(0, 0.05, -0.71 - back * 0.85), [[0.17, -0.05, Color("#e8527f")], [0.215, 0.0, Color("#e8527f")], [0.17, 0.05, Color("#e8527f")]], 10)
			return "head"
		"n_hat":
			# nón quai thao đeo sau lưng, quai tua hồng vắt qua vai
			var s0 := Color("#efdcae")
			k.push(Vector3(0, 0.0, -0.44), Vector3(-PI / 2.0 + 0.16, 0, 0))
			k.lathe(Vector3.ZERO, [[0.0, -0.02, s0.darkened(0.25)], [0.50, -0.02, s0.darkened(0.25)], [0.52, -0.05, s0.darkened(0.12)], [0.55, -0.045, GOLD if t >= 3 else s0.darkened(0.3)], [0.55, 0.055, GOLD if t >= 3 else s0.darkened(0.3)], [0.52, 0.06, s0], [0.30, 0.075, s0.lightened(0.05)], [0.29, 0.085, Color("#e8527f")], [0.25, 0.085, Color("#e8527f")], [0.24, 0.078, s0], [0.0, 0.085, s0.lightened(0.10)]], 26)
			for i in 16:
				var a := TAU * i / 16.0
				k.rod(Vector3(cos(a) * 0.05, 0.092, sin(a) * 0.05), Vector3(cos(a) * 0.52, 0.066, sin(a) * 0.52), 0.007, 0.009, s0.darkened(0.22), 4)
			k.pop()
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.30, 0.18, -0.36), Vector3(s * 0.27, 0.27, -0.08), Vector3(s * 0.20, 0.16, 0.28), Vector3(s * 0.12, 0.02, 0.38)], 0.026, 0.026, Color("#e8527f"), 5)
				_tassel(k, Vector3(s * 0.52, -0.02, -0.46), 0.42, Color("#ff8fb4"))
			return "chest"
		"n_quiver":
			k.rod(Vector3(0.24, -0.34, -0.40), Vector3(0.40, 0.24, -0.36), 0.085, 0.105, Color("#3a3590"), 9)
			for q in [0.05, 0.92]:
				var p := Vector3(0.24, -0.34, -0.40).lerp(Vector3(0.40, 0.24, -0.36), q)
				k.rod(p - Vector3(0.008, 0.028, 0), p + Vector3(0.008, 0.028, 0), 0.112, 0.114, GOLD, 9)
			for i in 5:
				var o := Vector3(cos(i * 1.257), 0.0, sin(i * 1.257)) * 0.055
				k.rod(Vector3(0.39, 0.20, -0.36) + o, Vector3(0.45, 0.42, -0.35) + o, 0.012, 0.012, Color("#8a5a34"), 4)
				k.rod(Vector3(0.435, 0.365, -0.35) + o, Vector3(0.465, 0.475, -0.35) + o, 0.036, 0.03, Color("#ff8fb4") if i % 2 else Color("#f6f9ff"), 5)
			return "chest"
		"n_bow":
			# nỏ thần: thân gỗ sơn, cánh cong chạm vàng, đầu cánh cuộn. Trục y chạy ra trước, z hướng lên trời.
			var lac := Color("#6d2030")
			k.push()   # dựng theo trục y rồi xoay cho mũi tên chĩa theo trục x của tay cầm, mặt nỏ hướng lên trục y
			k.xf = k.xf * Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(-0.06, 0.02, 0))
			k.box(Vector3(0, 0.28, 0.03), Vector3(0.10, 1.02, 0.13), lac, 0.025)
			k.box(Vector3(0, 0.28, 0.105), Vector3(0.055, 1.00, 0.03), GOLD, 0.0)
			k.box(Vector3(0, -0.28, -0.01), Vector3(0.12, 0.22, 0.20), lac.darkened(0.1), 0.03)
			k.rod(Vector3(0, 0.0, -0.02), Vector3(0, -0.05, -0.18), 0.04, 0.03, lac, 6)
			k.box(Vector3(0, 0.74, 0.04), Vector3(0.19, 0.13, 0.18), GOLD, 0.03)
			var wing := SILVER if t < 3 else GOLD
			for s: float in [-1.0, 1.0]:
				for j in t:   # bậc cao thêm lớp cánh
					var u := 1.0 - 0.17 * j
					k.tube([Vector3(s * 0.05, 0.76 - 0.07 * j, 0.04), Vector3(s * 0.32 * u, 0.80 - 0.07 * j, 0.04), Vector3(s * 0.58 * u, 0.62 - 0.05 * j, 0.04), Vector3(s * 0.72 * u, 0.36, 0.04)], 0.062 - 0.012 * j, 0.026, wing if j != 1 else SILVER, 7)
				k.tube([Vector3(s * 0.72, 0.36, 0.04), Vector3(s * 0.80, 0.34, 0.04), Vector3(s * 0.83, 0.43, 0.04), Vector3(s * 0.76, 0.46, 0.04)], 0.034, 0.012, GOLD, 6)
				k.rod(Vector3(s * 0.71, 0.36, 0.05), Vector3(0, 0.02, 0.11), 0.011, 0.011, MOON if t >= 3 else Color("#f4efe2"), 4)
			k.rod(Vector3(0, 0.02, 0.135), Vector3(0, 0.92, 0.135), 0.016, 0.016, Color("#8a5a34"), 5)
			k.rod(Vector3(0, 0.90, 0.135), Vector3(0, 1.10, 0.135), 0.05, 0.0, MOON if t >= 2 else SILVER, 6)
			if t >= 2:
				k.push(Vector3(0, 0.84, 0.05), Vector3(PI / 2.0, 0, 0))
				_crescent(k, Vector3.ZERO, 0.17, MOON if t >= 3 else GOLD, 0.0)
				k.pop()
			k.pop()
			return "handslot.r"

		# ------------------------------------------------ Thạch Sơn: chuỳ và khiên trống đồng
		"s_head":
			# mũ đồng úp như mặt trống: ngôi sao trên đỉnh, vành hoa văn, rèm gáy
			var b := BRONZE
			k.lathe(Vector3(0, 0.50, -0.02), [[0.58, -0.02, b.darkened(0.35)], [0.70, 0.0, b], [0.72, 0.05, b], [0.62, 0.09, b], [0.605, 0.16, Color("#3f8f78")], [0.60, 0.22, Color("#3f8f78")], [0.60, 0.24, b], [0.545, 0.40, b], [0.42, 0.52, b], [0.40, 0.55, GOLD], [0.34, 0.56, GOLD], [0.33, 0.53, Color("#7a4a1c")], [0.0, 0.56, Color("#7a4a1c")]], 22)
			k.push(Vector3(0, 1.055, -0.02))
			_star(k, 0.0, 0.31, 12, GOLD, 0.05)
			k.pop()
			for i in 14:
				var a := TAU * i / 14.0
				k.ball(Vector3(sin(a) * 0.61, 0.69, cos(a) * 0.61 - 0.02), Vector3.ONE * 0.036, GOLD, 6)
			k.lathe(Vector3(0, 1.06, -0.02), [[0.07, 0.04, GOLD], [0.09, 0.09, GOLD], [0.05, 0.14, GOLD], [0.0, 0.20 + 0.06 * t, GOLD]], 9)
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(s * 0.57, 0.33, 0.02), Vector3(0.08, 0.36, 0.34), b, 0.03)
				k.ball(Vector3(s * 0.62, 0.36, 0.02), Vector3(0.03, 0.08, 0.08), GOLD, 8)
			for i in 5:
				var a := PI - 0.96 + i * 0.48
				k.push(Vector3(sin(a) * 0.56, 0.32, cos(a) * 0.56), Vector3(0, a, 0))
				for j in 3:
					_scale(k, Vector3(0, 0.16 - j * 0.12, 0.02), Vector3(0, 0, 1), 0.15, 0.17, b)
				k.pop()
			# tấm trán hình thuyền cong hai đầu
			k.tube([Vector3(-0.36, 0.92, 0.50), Vector3(-0.22, 0.73, 0.62), Vector3(0, 0.66, 0.68), Vector3(0.22, 0.73, 0.62), Vector3(0.36, 0.92, 0.50)], 0.05, 0.05, GOLD, 6)
			k.ball(Vector3(0, 0.72, 0.66), Vector3(0.10, 0.10, 0.06), RED, 9)
			if t >= 2:   # chùm lông chim xoè sau mũ, bậc 3 thêm một tầng
				for i in 5 + 2 * (t - 1):
					var n := 5 + 2 * (t - 1)
					var a := (float(i) / (n - 1) - 0.5) * 2.1
					var len := (0.62 + 0.18 * (t - 1)) * (1.0 - 0.22 * absf(a))
					var o := Vector3(sin(a) * 0.36, 0.92, -0.40)
					_plume(k, [o, o + Vector3(sin(a) * len * 0.5, cos(a) * len * 0.6, -0.08), o + Vector3(sin(a) * len, cos(a) * len, -0.24)], 0.11, [Color("#f6ecd2"), Color("#c8402c"), Color("#3f8f78")][i % 3], Color("#5a3a20"))
			# râu quai nón
			for i in 7:
				var a := -0.72 + i * 0.24
				k.tube([Vector3(sin(a) * 0.44, 0.22, cos(a) * 0.46), Vector3(sin(a) * 0.40, 0.02, cos(a) * 0.52), Vector3(sin(a) * 0.20, -0.20, cos(a) * 0.48)], 0.115, 0.03, k.jit(Color("#33241b"), 0.08), 6, 0.3)
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.02, 0.27, 0.53), Vector3(s * 0.17, 0.25, 0.53), Vector3(s * 0.30, 0.12, 0.47)], 0.06, 0.02, Color("#3d2c21"), 6)
			return "head"
		"s_maul":
			# chuỳ: đầu chuỳ là một cái trống đồng nằm ngang, hai mặt có ngôi sao
			k.rod(Vector3(0, -0.45, 0), Vector3(0, 1.0, 0), 0.058, 0.058, Color("#5b2f1f"), 9)
			for i in 5:
				k.lathe(Vector3(0, -0.32 + i * 0.11, 0), [[0.055, -0.03, RED], [0.072, 0.0, RED], [0.055, 0.03, RED]], 8)
			k.ball(Vector3(0, -0.50, 0), Vector3.ONE * 0.095, GOLD, 9)
			k.push(Vector3(0, 1.10, 0), Vector3(0, 0, PI / 2.0))
			var r := 0.27 + 0.02 * t
			var v := Color("#3f8f78")
			k.lathe(Vector3.ZERO, [[0.0, -0.42, GOLD], [r * 0.80, -0.42, BRONZE.darkened(0.25)], [r, -0.40, GOLD], [r * 1.03, -0.32, GOLD], [r * 0.98, -0.30, BRONZE], [r * 0.80, -0.14, BRONZE], [r * 0.80, -0.06, v], [r * 0.80, 0.06, v], [r * 0.80, 0.14, BRONZE], [r * 0.98, 0.30, BRONZE], [r * 1.03, 0.32, GOLD], [r, 0.40, GOLD], [r * 0.80, 0.42, BRONZE.darkened(0.25)], [0.0, 0.42, BRONZE.darkened(0.25)]], 18)
			for s: float in [-1.0, 1.0]:
				k.push(Vector3(0, s * 0.42, 0), Vector3(0.0 if s > 0.0 else PI, 0, 0))
				_star(k, 0.0, r * 0.74, 12, Color(1.0, 0.72, 0.25, 0.35) if t >= 3 else GOLD, 0.05)
				k.pop()
			if t >= 2:   # núm nhọn quanh lưng chuỳ
				for i in 6:
					var a := TAU * i / 6.0 + 0.26
					var d := Vector3(cos(a), 0, sin(a))
					k.rod(d * r * 0.78, d * (r * 1.12 + 0.05 * (t - 1)), 0.075, 0.0 if t >= 3 else 0.02, GOLD, 6)
			k.pop()
			return "handslot.r"
		"s_shield":
			var br := BRONZE
			var v := Color("#3f8f78")
			k.push(Vector3(0, 0.05, 0.08), Vector3(PI / 2.0, 0, 0))
			k.lathe(Vector3.ZERO, [[0.0, -0.03, Color("#6b4322")], [0.66, -0.04, Color("#6b4322")], [0.76, 0.0, br.darkened(0.3)], [0.76, 0.07, GOLD], [0.70, 0.12, GOLD], [0.68, 0.09, v], [0.60, 0.10, v], [0.59, 0.13, br], [0.46, 0.14, br], [0.45, 0.11, v.darkened(0.15)], [0.38, 0.115, v.darkened(0.15)], [0.37, 0.15, GOLD], [0.33, 0.15, GOLD], [0.32, 0.12, Color("#7a4a1c")], [0.0, 0.13, Color("#7a4a1c")]], 28)
			k.push(Vector3(0, 0.13, 0))
			_star(k, 0.0, 0.30, 12, Color(1.0, 0.72, 0.25, 0.35) if t >= 3 else GOLD, 0.06)
			k.pop()
			for i in 16:   # vòng chim bay cách điệu
				var a := TAU * i / 16.0
				var d := Vector3(cos(a), 0, sin(a))
				var o := Vector3(-sin(a), 0, cos(a))
				k.tri(d * 0.565 + o * 0.075 + Vector3(0, 0.152, 0), d * 0.525 - o * 0.06 + Vector3(0, 0.152, 0), d * 0.485 + o * 0.03 + Vector3(0, 0.152, 0), GOLD, Vector3(0, -1, 0))
				if i % 2 == 0:
					k.ball(d * 0.645 + Vector3(0, 0.10, 0), Vector3(0.036, 0.03, 0.036), GOLD, 6)
			if t >= 2:   # gai quanh vành: khiên gai
				var n := 8 if t == 2 else 12
				for i in n:
					var a := TAU * (i + 0.5) / n
					var d := Vector3(cos(a), 0, sin(a))
					k.rod(d * 0.70 + Vector3(0, 0.05, 0), d * (0.88 + 0.02 * t) + Vector3(0, 0.09, 0), 0.07, 0.0, GOLD if t >= 3 else SILVER, 6)
			k.pop()
			return "handslot.l"

		# ------------------------------------------------ Bạch Vân: nón lá trắng, gậy trúc, mây và băng
		"b_head":
			var c := Color("#f6f9fd")
			var b := Color("#3f8fd0")
			k.lathe(Vector3(0, 0.62, -0.02), [[0.0, 0.10, Color("#8fa6bd")], [0.74, 0.0, Color("#8fa6bd")], [0.90, -0.06, b], [0.935, -0.035, GOLD if t >= 2 else b], [0.90, 0.0, GOLD if t >= 2 else b], [0.72, 0.17, c], [0.60, 0.29, c], [0.585, 0.315, b], [0.52, 0.375, b], [0.50, 0.385, c], [0.30, 0.58, c], [0.11, 0.78, c], [0.10, 0.80, GOLD], [0.0, 0.90, GOLD]], 24)
			for i in 12:
				var a := TAU * i / 12.0
				var d := Vector3(cos(a), 0, sin(a))
				k.rod(d * 0.885 + Vector3(0, 0.632, -0.02), d * 0.10 + Vector3(0, 1.415, -0.02), 0.011, 0.007, Color("#b9cbdd"), 4)
			k.ball(Vector3(0, 1.58, -0.02), Vector3.ONE * (0.085 + 0.015 * t), FROST, 9)
			if t >= 2:   # dải lụa rủ hai bên vành nón
				for s: float in [-1.0, 1.0]:
					_ribbon(k, [Vector3(s * 0.80, 0.62, 0.10), Vector3(s * 0.84, 0.25, 0.08), Vector3(s * 0.82, -0.20, 0.04), Vector3(s * 0.88, -0.55, -0.02)], 0.055, 0.075, b, GOLD, 0.9)
			if t >= 3:   # vành băng quanh chóp nón
				for i in 8:
					var a := TAU * i / 8.0
					var d := Vector3(cos(a), 0, sin(a))
					k.rod(d * 0.50 + Vector3(0, 0.97, -0.02), d * 0.66 + Vector3(0, 1.27 + 0.10 * (i % 2), -0.02), 0.07, 0.0, FROST, 5)
			# râu bạc: một khối liền, ngọn tách sợi
			var h := Color("#f3f6fa")
			k.ball(Vector3(0, 0.10, 0.42), Vector3(0.36, 0.20, 0.16), h, 16)
			k.push(Vector3(0, 0, 0.50), Vector3(-0.06, 0, 0), Vector3(1.0, 1.0, 0.42))
			var from := k.v.size()
			k.lathe(Vector3.ZERO, [[0.0, -0.74, h.darkened(0.10)], [0.12, -0.52, h.darkened(0.08)], [0.22, -0.32, h.darkened(0.05)], [0.30, -0.12, h], [0.335, 0.04, h], [0.30, 0.16, h]], 14)
			k.hang(from, 0.0, -0.74, 0.35)
			k.pop()
			for s: float in [-1.0, 1.0]:
				k.tube([Vector3(s * 0.02, 0.27, 0.57), Vector3(s * 0.18, 0.26, 0.60), Vector3(s * 0.33, 0.10, 0.60), Vector3(s * 0.40, -0.14, 0.56)], 0.085, 0.02, Color.WHITE, 6, 0.3)
				k.tube([Vector3(s * 0.09, 0.555, 0.50), Vector3(s * 0.22, 0.60, 0.48), Vector3(s * 0.34, 0.54, 0.42)], 0.045, 0.015, Color.WHITE, 5)
			return "head"
		"b_mantle":
			# áo choàng vai viền mây cuộn
			var c := Color("#2f7fc4")
			k.push(Vector3(0, 0.10, 0), Vector3.ZERO, Vector3(1.10, 1.0, 1.0))
			k.lathe(Vector3.ZERO, [[0.19, 0.22, GOLD], [0.25, 0.21, GOLD], [0.26, 0.17, c], [0.37, 0.07, c], [0.44, -0.05, c.lightened(0.10)], [0.455, -0.055, GOLD], [0.455, -0.085, GOLD], [0.38, -0.08, c.darkened(0.3)]], 22)
			k.pop()
			var n := 8 + 2 * t
			for i in n:
				var a := TAU * (i + 0.5) / n
				k.push(Vector3(sin(a) * 0.46, 0.0, cos(a) * 0.425), Vector3(0.12, a, 0))
				var w0 := Color("#f6f9fd")
				k.ball(Vector3(0, -0.02, 0), Vector3(0.085, 0.075, 0.04), w0, 8)
				for s: float in [-1.0, 1.0]:
					k.ball(Vector3(s * 0.085, -0.045, -0.005), Vector3(0.06, 0.05, 0.035), w0.darkened(0.03), 7)
				k.pop()
			if t >= 2:
				k.ball(Vector3(0, 0.10, 0.40), Vector3(0.075, 0.085, 0.05), GOLD, 9)
				k.ball(Vector3(0, 0.10, 0.44), Vector3(0.045, 0.055, 0.03), FROST, 8)
			return "chest"
		"b_staff":
			# gậy gốc trúc: thân có đốt, ngọn uốn vòng ôm viên băng
			var g := Color("#c9a45c")
			var y := -0.95
			for i in 6:
				k.rod(Vector3(0, y, 0), Vector3(0, y + 0.345, 0), 0.044, 0.040, g if i % 2 else g.lightened(0.10), 8)
				k.lathe(Vector3(0, y + 0.345, 0), [[0.038, -0.02, g.darkened(0.35)], [0.058, 0.0, g.darkened(0.35)], [0.038, 0.02, g.darkened(0.35)]], 8)
				y += 0.345
			k.tube([Vector3(0, 1.10, 0), Vector3(-0.12, 1.24, 0), Vector3(-0.23, 1.46, 0), Vector3(-0.17, 1.72, 0), Vector3(0.05, 1.84, 0), Vector3(0.25, 1.72, 0), Vector3(0.27, 1.52, 0), Vector3(0.16, 1.44, 0)], 0.055, 0.022, g, 8)
			k.lathe(Vector3(0, 1.06, 0), [[0.05, -0.05, GOLD], [0.085, -0.02, GOLD], [0.085, 0.04, GOLD], [0.05, 0.07, GOLD]], 10)
			var o := Vector3(0.02, 1.56, 0)
			k.ball(o, Vector3.ONE * (0.115 + 0.018 * t), FROST, 10)
			var tail := k.v.size()
			for s: float in [-1.0, 1.0]:
				_ribbon(k, [Vector3(s * 0.05, 1.03, 0.03), Vector3(s * 0.12, 0.84, 0.08), Vector3(s * 0.10, 0.60, 0.10)], 0.04, 0.05, Color("#3f8fd0"), GOLD, 0.5)
			for j in range(tail, k.v.size()):
				k.sheen[j].y *= 0.8
			if t >= 2:   # tinh thể băng quanh ngọn gậy
				var n := 2 + 2 * t
				for i in n:
					var a := TAU * i / n
					var d := Vector3(cos(a), 0.0, sin(a))
					k.rod(o + d * 0.24, o + d * (0.38 + 0.05 * (i % 2)) + Vector3(0, 0.16, 0), 0.05, 0.0, FROST, 5)
			return "handslot.r"
		"b_gourd":
			# bầu hồ lô bên hông
			k.push(Vector3(0.40, -0.02, 0.17), Vector3(0.0, 0.0, 0.18))
			k.ball(Vector3(0, -0.10, 0), Vector3(0.125, 0.12, 0.115), Color("#d98f3a"), 11)
			k.ball(Vector3(0, 0.06, 0), Vector3(0.080, 0.075, 0.075), Color("#e6a24a"), 10)
			k.rod(Vector3(0, 0.11, 0), Vector3(0, 0.19, 0), 0.028, 0.022, Color("#7a4a1c"), 6)
			k.lathe(Vector3(0, -0.005, 0), [[0.06, -0.02, RED], [0.085, 0.0, RED], [0.06, 0.02, RED]], 9)
			k.pop()
			return "hips"

		# ------------------------------------------------ Hắc Phong: nón đen, song đao, khăn đỏ
		"h_head":
			var d := Color("#1b1822")
			# khăn che nửa mặt, trùm kín gáy
			k.ball(Vector3(0, 0.74, -0.08), Vector3(0.555, 0.40, 0.54), d, 14)
			k.lathe(Vector3(0, 0.16, 0.0), [[0.42, -0.20, d], [0.555, -0.02, d], [0.565, 0.08, d.lightened(0.08)], [0.52, 0.14, d.lightened(0.14)]], 18)
			# nón đen vành thấp, viền đỏ
			k.push(Vector3(0, 0.12, -0.03), Vector3(-0.02, 0, 0.06))
			var lac := Color("#2a2533")
			var rim := EMBER if t >= 3 else RED
			k.lathe(Vector3(0, 0.62, -0.02), [[0.0, 0.10, Color("#120f16")], [0.70, 0.02, Color("#120f16")], [0.90, -0.05, RED.darkened(0.3)], [0.93, -0.025, rim], [0.90, 0.005, rim], [0.60, 0.20, lac], [0.585, 0.225, SILVER if t >= 2 else lac.darkened(0.3)], [0.52, 0.262, SILVER if t >= 2 else lac.darkened(0.3)], [0.50, 0.27, lac], [0.22, 0.45, lac.lightened(0.06)], [0.12, 0.54, RED], [0.0, 0.66, SILVER]], 22)
			for i in 10:
				var a := TAU * i / 10.0
				var q := Vector3(cos(a), 0, sin(a))
				k.rod(q * 0.885 + Vector3(0, 0.635, -0.02), q * 0.14 + Vector3(0, 1.145, -0.02), 0.012, 0.008, Color("#4a4258"), 4)
			if t >= 3:   # ba lưỡi thép trước nón
				for x in [-0.20, 0.0, 0.20]:
					k.rod(Vector3(x, 0.92 - absf(x) * 0.3, 0.42 - absf(x) * 0.15), Vector3(x * 1.7, 1.42 - absf(x) * 0.9, 0.62), 0.05, 0.0, SILVER, 5)
			k.pop()
			for s: float in [-1.0, 1.0]:
				if t >= 3:   # mắt rực đỏ
					k.ball(Vector3(s * 0.19, 0.46, 0.485), Vector3(0.085, 0.045, 0.035), Color(1.0, 0.30, 0.20, 0.0), 8)
			return "head"
		"h_scarf":
			# khăn quàng đỏ, hai đuôi bay dài sau lưng
			k.lathe(Vector3(0, 0.215, 0), [[0.24, -0.12, RED.darkened(0.25)], [0.36, -0.07, RED.darkened(0.1)], [0.40, 0.0, RED], [0.37, 0.05, RED.darkened(0.15)], [0.385, 0.08, RED.lightened(0.05)], [0.33, 0.14, RED], [0.22, 0.15, RED.darkened(0.25)]], 16)
			var l := 0.55 + 0.16 * t
			for s: float in [-1.0, 1.0]:
				_ribbon(k, [Vector3(s * 0.08, 0.30, -0.34), Vector3(s * 0.18, 0.12, -0.52), Vector3(s * 0.23, 0.12 - l * 0.55, -0.62), Vector3(s * 0.30, 0.12 - l * (1.0 if s > 0.0 else 0.82), -0.66)], 0.10, 0.13, RED if s > 0.0 else RED.darkened(0.12), EMBER if t >= 3 else Color("#7e1a18"), 1.0)
			return "chest"
		"h_blade":
			# song đao: lưỡi cong, sống có khía, bậc 3 rực đỏ
			k.rod(Vector3(0, -0.22, 0), Vector3(0, 0.14, 0), 0.044, 0.044, Color("#1b1822"), 8)
			for i in 4:
				k.lathe(Vector3(0, -0.16 + i * 0.085, 0), [[0.042, -0.02, RED], [0.056, 0.0, RED], [0.042, 0.02, RED]], 7)
			k.ball(Vector3(0, -0.25, 0), Vector3.ONE * 0.06, SILVER, 7)
			k.lathe(Vector3(0, 0.15, 0), [[0.0, 0.0, GOLD], [0.13, -0.01, GOLD], [0.165, 0.015, GOLD], [0.13, 0.04, GOLD], [0.0, 0.05, GOLD]], 12)
			_blade(k, [[-0.05, 0.18, 0.08], [-0.075, 0.55, 0.13], [-0.03, 0.95, 0.22], [0.12, 1.25, 0.32], [0.42, 1.50 + 0.04 * t, 0.44]], 0.032, GUNMETAL if t >= 2 else SILVER, EMBER if t >= 3 else Color(0.92, 0.97, 1.0, 0.80), 0.50)
			if t >= 2:
				for i in 3:
					k.rod(Vector3(-0.06, 0.52 + i * 0.16, 0), Vector3(-0.17 + i * 0.02, 0.64 + i * 0.16, 0), 0.034, 0.0, SILVER, 5)
			return "handslot." + w[1]
		"h_harness":
			# đai da chéo ngực cài phi tiêu
			for s in [-1.0, 1.0] if t >= 2 else [1.0]:
				k.tube([Vector3(s * 0.26, 0.20, 0.17), Vector3(s * 0.15, 0.08, 0.35), Vector3(-s * 0.08, -0.08, 0.405), Vector3(-s * 0.28, -0.20, 0.33)], 0.036, 0.036, Color("#6e2622"), 6)
				k.tube([Vector3(s * 0.26, 0.20, 0.17), Vector3(s * 0.24, 0.20, -0.16), Vector3(-s * 0.04, -0.04, -0.37), Vector3(-s * 0.28, -0.20, -0.30)], 0.036, 0.036, Color("#6e2622"), 6)
				for i in 3:
					var p := Vector3(s * 0.15, 0.08, 0.375).lerp(Vector3(-s * 0.10, -0.095, 0.43), i / 2.0)
					k.rod(p + Vector3(0, 0.04, 0.0), p - Vector3(0, 0.05, 0.0), 0.022, 0.008, SILVER, 5)
			return "chest"
	return ""


# ---------------------------------------------------------------- mảnh dùng chung

## Vỏ tròn ôm thân: prof = [[bán kính ngang, y], ...], bề sâu trước sau hẹp hơn bề ngang.
static func _shell(k: Kit, prof: Array, col: Color) -> void:
	k.push(Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 0.93))
	k.lathe(Vector3.ZERO, prof.map(func(q): return [q[0], q[1], col]), 22)
	k.pop()


## Một hàng vảy quanh thân ở cao độ y.
static func _ring_of_scales(k: Kit, y: float, r: float, n: int, l: float, col: Color, row: int) -> void:
	for i in n:
		var a := TAU * (i + 0.5 * (row % 2)) / n
		var d := Vector3(sin(a), 0, cos(a))
		_scale(k, Vector3(d.x * (r + 0.006), y, d.z * (r * 0.93 + 0.006)), d, r * PI / n * 1.06, l, col)


## Một vảy giáp hình lưỡi, đầu dưới tròn và nhô ra; giữ đúng màu gốc ở giữa cho còn ánh kim.
static func _scale(k: Kit, at: Vector3, out: Vector3, half: float, l: float, col: Color) -> void:
	var side := Vector3.UP.cross(out).normalized() * half
	var dn := Vector3(0, -l, 0)
	var rim := col.darkened(0.30)
	var m := at + dn * 0.42 + out * 0.034
	var p := [at - side, at + side, at + side + dn * 0.55 + out * 0.018, at + side * 0.55 + dn * 0.88 + out * 0.022, at - side * 0.55 + dn * 0.88 + out * 0.022, at - side + dn * 0.55 + out * 0.018]
	for i in 6:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % 6]
		var nm := (b - a).cross(m - a).normalized()
		if nm.dot(out) < 0.0:
			nm = -nm
		k._put(a, nm, col if i == 1 or i == 0 else rim)
		k._put(b, nm, col if i == 0 or i == 5 else rim)
		k._put(m, nm, col)


## Vạt áo rủ quanh hông, ở góc a. half0, half1: nửa bề ngang trên và dưới.
static func _flap(k: Kit, a: float, half0: float, half1: float, y0: float, y1: float, r0: float, r1: float, col: Color, trim: Color) -> void:
	var d := Vector3(sin(a), 0, cos(a))
	var x := Vector3(cos(a), 0, -sin(a))
	var steps := [0.0, 0.33, 0.66, 0.90, 1.0]
	for j in steps.size() - 1:
		var q := []
		for u: float in [steps[j], steps[j + 1]]:
			var c := d * lerpf(r0, r1, pow(u, 1.2)) + Vector3(0, lerpf(y0, y1, u), 0)
			c.z *= 0.95
			var h := lerpf(half0, half1, u)
			q.append([c - x * h - d * h * 0.16, c + d * 0.014, c + x * h - d * h * 0.16])
		var c2 := trim if j == steps.size() - 2 else col.darkened(0.05 * (2 - mini(j, 2)))
		for s: float in [1.0, -1.0]:
			var o: Vector3 = d * (0.012 if s > 0.0 else 0.0)
			var cc := c2 if s > 0.0 else c2.darkened(0.35)
			for i in 2:
				k.quad(q[0][i] + o, q[0][i + 1] + o, q[1][i + 1] + o, q[1][i] + o, cc, q[0][i] - d * s)


## Dải lụa dẹt chạy qua các điểm, đầu mút khác màu. soft > 0: phất theo gió.
static func _ribbon(k: Kit, pts: Array, w0: float, w1: float, col: Color, tip: Color, soft := 0.0) -> void:
	var from := k.v.size()
	var n := pts.size() - 1
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ha := Vector3(lerpf(w0, w1, float(i) / n), 0, 0)
		var hb := Vector3(lerpf(w0, w1, float(i + 1) / n), 0, 0)
		var out := (b - a).cross(Vector3.RIGHT).normalized() * 0.008
		for s: float in [1.0, -1.0]:
			var o: Vector3 = out * s
			if i == n - 1:   # đầu dải xẻ đuôi én, viền khác màu
				var m := a.lerp(b, 0.72)
				var hm := ha.lerp(hb, 0.72)
				k.quad(a - ha + o, a + ha + o, m + hm + o, m - hm + o, col, a - o * 9.0)
				var mid := m.lerp(b, 0.35)
				k.quad(m - hm + o, m + o, mid + o, b - hb + o, tip, a - o * 9.0)
				k.quad(m + o, m + hm + o, b + hb + o, mid + o, tip, a - o * 9.0)
			else:
				k.quad(a - ha + o, a + ha + o, b + hb + o, b - hb + o, col, a - o * 9.0)
	if soft > 0.0:
		var top: Vector3 = k.xf * pts[0]
		var end: Vector3 = k.xf * pts[n]
		for j in range(from, k.v.size()):
			k.sheen[j].y = soft * clampf(k.v[j].distance_to(top) / top.distance_to(end), 0.0, 1.0)


## Áo choàng xếp nếp sau lưng.
static func _cape(k: Kit, col: Color, trim: Color, torn: bool, t: int) -> void:
	const N := 10
	var rows := [0.0, 0.18, 0.42, 0.68, 0.86, 0.93, 1.0] if t >= 2 else [0.0, 0.22, 0.52, 0.80, 0.93, 1.0]
	var from := k.v.size()
	var p := func(i: int, u: float) -> Vector3:
		var x := (float(i) / N - 0.5) * 2.0
		var ridge := 1.0 if i % 2 else 0.0
		var end := 0.90 - (0.16 * ridge if torn else 0.0)
		var half := lerpf(0.30, 0.56, pow(u, 0.8))
		var y := 0.22 - 0.03 * x * x - u * end * (1.0 if not torn else 1.0)
		return Vector3(x * half, y, -0.27 + 0.10 * x * x - 0.10 * minf(u * 5.0, 1.0) - 0.20 * u - ridge * (0.012 + 0.055 * u))
	for j in rows.size() - 1:
		for i in N:
			var c := col.lightened(0.07) if i % 2 else col.darkened(0.10)
			if j == rows.size() - 2 or (t >= 3 and j == rows.size() - 4):
				c = trim
			k.quad(p.call(i, rows[j]), p.call(i + 1, rows[j]), p.call(i + 1, rows[j + 1]), p.call(i, rows[j + 1]), c, Vector3(0, -0.2, 0.6))
	k.hang(from, 0.20, -0.68)
	# hai khuy cài và dải buộc trước ngực
	for s: float in [-1.0, 1.0]:
		k.tube([Vector3(s * 0.29, 0.20, -0.18), Vector3(s * 0.27, 0.25, 0.02), Vector3(s * 0.20, 0.17, 0.25)], 0.05, 0.04, col.darkened(0.05), 6)
		k.ball(Vector3(s * 0.20, 0.155, 0.29), Vector3(0.062, 0.062, 0.04), GOLD, 9)


## Lưỡi đao cong: pts = [[x sống, y, x lưỡi], ...]. Giữa có gờ, mép lưỡi khác màu bắt đầu từ phần `cut` bề rộng.
static func _blade(k: Kit, pts: Array, thick: float, steel: Color, edge: Color, cut: float) -> void:
	var n := pts.size() - 1
	for s: float in [-1.0, 1.0]:
		for i in n:
			var a: Array = pts[i]
			var b: Array = pts[i + 1]
			var za := thick * s
			var zb: float = (thick * s) if i < n - 1 else 0.002 * s
			var am := lerpf(a[0], a[2], cut)
			var bm := lerpf(b[0], b[2], cut)
			var inside := Vector3(am, a[1], 0)
			k.quad(Vector3(a[0], a[1], za * 0.55), Vector3(am, a[1], za), Vector3(bm, b[1], zb), Vector3(b[0], b[1], zb * 0.55), steel, inside)
			k.quad(Vector3(am, a[1], za), Vector3(a[2], a[1], 0), Vector3(b[2], b[1], 0), Vector3(bm, b[1], zb), edge, inside)
	for i in n:   # sống đao
		var a: Array = pts[i]
		var b: Array = pts[i + 1]
		var zb := thick * 0.55 if i < n - 1 else 0.001
		k.quad(Vector3(a[0], a[1], -thick * 0.55), Vector3(a[0], a[1], thick * 0.55), Vector3(b[0], b[1], zb), Vector3(b[0], b[1], -zb), steel, Vector3(a[2], a[1], 0))


## Ngôi sao mặt trống, nằm ngang, giữa nhô cao h.
static func _star(k: Kit, y: float, r: float, n: int, col: Color, h: float) -> void:
	for i in n:
		var a := TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		var b := a + PI / n
		var c := a - PI / n
		var top := Vector3(0, y + h, 0)
		k.tri(top, d * r + Vector3(0, y + h * 0.3, 0), Vector3(cos(b), 0, sin(b)) * r * 0.42 + Vector3(0, y + 0.006, 0), col, Vector3(0, y - 1.0, 0))
		k.tri(top, d * r + Vector3(0, y + h * 0.3, 0), Vector3(cos(c), 0, sin(c)) * r * 0.42 + Vector3(0, y + 0.006, 0), col, Vector3(0, y - 1.0, 0))


## Trăng khuyết dựng đứng, mặt quay về +z, hai mũi chĩa lên.
static func _crescent(k: Kit, at: Vector3, r: float, col: Color, turn: float) -> void:
	const N := 12
	for i in N:
		var a0 := lerpf(-0.55, PI + 0.55, float(i) / N)
		var a1 := lerpf(-0.55, PI + 0.55, float(i + 1) / N)
		var q := []
		for a: float in [a0, a1]:
			var w := sin((a + 0.55) / (PI + 1.10) * PI)
			var d := Vector3(-cos(a + turn), -sin(a + turn), 0)
			q.append([at + d * r, at + d * r * (1.0 - 0.62 * w), at + d * r * (1.0 - 0.31 * w)])
		for s: float in [1.0, -1.0]:
			var o := Vector3(0, 0, 0.035 * s)
			k.quad(q[0][0], q[1][0], q[1][2] + o, q[0][2] + o, col, at - o * 9.0)
			k.quad(q[0][2] + o, q[1][2] + o, q[1][1], q[0][1], col, at - o * 9.0)


## Lông chim dẹt có sống giữa.
static func _plume(k: Kit, pts: Array, half: float, col: Color, tip: Color) -> void:
	var n := pts.size() - 1
	var dir: Vector3 = (pts[n] - pts[0]).normalized()
	var side := dir.cross(Vector3.BACK).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	var up := side.cross(dir).normalized()
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var w0 := half * (0.30 + 0.70 * sin(PI * minf(u0 * 0.75 + 0.18, 1.0)))
		var w1 := half * (0.30 + 0.70 * sin(PI * minf(u1 * 0.75 + 0.18, 1.0))) if i < n - 1 else 0.0
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var c := tip if i == n - 1 else col
		for s: float in [1.0, -1.0]:
			for x: float in [1.0, -1.0]:
				k.quad(a + up * 0.018 * s, b + up * 0.012 * s, b + side * w1 * x, a + side * w0 * x, c.lightened(0.08) if x > 0.0 else c, a - up * s)
	k.tube(pts, 0.022, 0.008, col.darkened(0.35), 5)


## Tua chỉ rủ xuống.
static func _tassel(k: Kit, at: Vector3, l: float, col: Color) -> void:
	k.ball(at, Vector3(0.05, 0.05, 0.05), GOLD, 7)
	for i in 6:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		k.tube([at + d * 0.02, at + d * 0.050 - Vector3(0, l * 0.45, 0), at + d * 0.058 - Vector3(0, l, 0)], 0.044, 0.030, col if i % 2 else col.lightened(0.10), 4, 0.6)
