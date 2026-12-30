extends RefCounted
## Hình nổi của biểu tượng chiêu và nút lệnh. icons.gd chụp mỗi hình một ô lúc mở game.
## Hình nằm quanh gốc trong ô vuông rộng khoảng 2, nhìn thẳng từ phía +Z. Màu có alpha < 1 là phần tự phát sáng.

const Kit = preload("res://scripts/view/mesh_kit.gd")

const STEEL := Color("#dfe5ec")
const IRON := Color("#6a6f7a")
const GOLD := Color("#f0c04a")
const WOOD := Color("#a8703c")
const WOOD_D := Color("#6b4322")
const BAMBOO := Color("#c9b35e")
const STRAW := Color("#d9b96a")
const BONE := Color("#f2ead8")
const DARK := Color("#2a1a10")
const RED := Color("#c8402c")
const CLAY := Color("#b5683f")
const LEAF := Color("#6fa83e")
const STONE := Color("#a39c90")
const CLOTH := Color("#e8dcc0")
const BRONZE := Color("#c79a4e")
const FIRE := Color(1.0, 0.42, 0.08, 0.30)
const EMBER := Color(1.0, 0.82, 0.30, 0.20)
const ICE := Color(0.62, 0.90, 1.0, 0.40)
const SPARK := Color(0.72, 0.92, 1.0, 0.18)
const VENOM := Color(0.50, 0.88, 0.20, 0.45)
const LIFE := Color(0.45, 0.95, 0.50, 0.40)
const HEX := Color(0.74, 0.46, 1.0, 0.35)
const WIND := Color(0.86, 0.96, 1.0, 0.45)
const WATER := Color(0.30, 0.74, 1.0, 0.5)
const FOAM := Color(0.88, 0.98, 1.0, 0.45)

const KEYS := ["meteor", "reinf_call", "horn", "herbs", "gale", "lava", "sky",
	"whirl", "cleave", "vigor", "rain", "pierce", "eagle", "quake", "thorns", "wall", "frost", "spring", "arc", "dash", "evade", "crit",
	"art_hail", "art_snipe", "art_flare", "art_salve", "art_net", "art_guard", "art_beam", "art_push", "art_hex", "art_salvo", "art_oil", "art_slam",
	"art_rush", "art_dread", "art_cheer", "art_fog", "art_melt", "art_spill", "art_field", "art_spring", "art_snare", "art_dive", "art_gust", "art_lull",
	"art_swarm", "art_scorch", "art_crowd", "art_vet", "art_fury", "art_fear", "art_wake", "art_bark", "art_freeze", "art_swirl",
	"art_geyser", "art_shower", "art_rinse", "art_glare", "art_lance", "art_focus",
	"up", "sell", "rally", "aim_first", "aim_strong", "aim_weak", "aim_air"]
## Màu mảng tròn lót dưới biểu tượng của từng chiêu tướng và chiêu trụ.
const DISC := {
	"whirl": "#1f5a5c", "cleave": "#2a4f6e", "vigor": "#2f6b4a", "rain": "#3a3f78", "pierce": "#5a3a6b", "eagle": "#7a5a1c", "quake": "#7a4420", "thorns": "#6b2f2a",
	"wall": "#4a5260", "frost": "#235a80", "spring": "#256a4c", "arc": "#3a3a86", "dash": "#6b2436", "evade": "#4a3a78", "crit": "#7a2020",
	"archer": "#5a4a22", "barracks": "#34506b", "mage": "#3f3578", "artillery": "#6e3f20", "drum": "#7a5418", "poison": "#33591f", "spike": "#5c4630", "kite": "#2c6076", "wheel": "#1f5f72", "mirror": "#8a5a18",
}


static func build(k: Kit, id: String) -> void:
	match id:
		"meteor", "lava":
			k.push(Vector3(-0.22, -0.26, 0))
			k.ball(Vector3.ZERO, Vector3.ONE * 0.50, Color("#5a2412"), 9, 0.10, Color(1.0, 0.50, 0.14, 0.35), true)
			for q in [[0.15, 0.30, 0.42], [-0.22, 0.02, 0.46], [0.12, -0.22, 0.43]]:
				k.ball(Vector3(q[0], q[1], q[2]) * 0.92, Vector3(0.12, 0.09, 0.06), EMBER, 6)
			k.pop()
			for q in [[0.10, 0.16, 0.95, 0.92, 0.26], [-0.10, 0.34, 0.42, 0.98, 0.17], [0.30, -0.04, 0.98, 0.38, 0.17]]:
				k.rod(Vector3(q[0], q[1], -0.15), Vector3(q[2], q[3], -0.2), q[4], 0.0, FIRE, 8, EMBER)
			k.rod(Vector3(0.04, 0.10, 0.05), Vector3(0.72, 0.70, 0.0), 0.17, 0.0, EMBER, 8)
		"sky":
			for q in [[-0.42, 0.42, 0.36], [0.0, 0.58, 0.44], [0.44, 0.42, 0.36]]:
				k.ball(Vector3(q[0], q[1], 0), Vector3(q[2], q[2] * 0.86, 0.3), Color("#5d6b8a"), 10)
			_zap(k, Vector3(0.20, 0.30, 0.3), Vector3(-0.22, -0.95, 0.3))
			_zap(k, Vector3(-0.38, 0.22, 0.2), Vector3(-0.62, -0.42, 0.2))
		"reinf_call":
			for s in [-1.0, 1.0]:
				_spear(k, Vector3(s * 0.62, -0.92, -0.1), Vector3(-s * 0.50, 0.92, -0.1))
			_round_shield(k, 0.52, Color("#a8803e"), RED)
		"horn":
			_horn(k)
			for i in 3:
				var a := 0.25 + i * 0.42
				k.rod(Vector3(0.74, 0.36, 0.2) + Vector3(cos(a), sin(a), 0) * 0.30, Vector3(0.62, 0.36, 0.2) + Vector3(cos(a), sin(a), 0) * 0.62, 0.035, 0.05, EMBER, 6)
		"herbs":
			_bowl(k, Vector3(0, -0.52, 0), 0.62, CLAY)
			for q in [[-0.34, 0.34, 0.7], [0.0, 0.62, 0.0], [0.36, 0.36, -0.7]]:
				_leaf(k, Vector3(q[0] * 0.4, -0.12, 0.05), Vector3(q[0] * 1.6, q[1], 0.12), 0.24, LEAF.lightened(0.08))
			_plus(k, Vector3(0.52, -0.48, 0.60), 0.21, LIFE)
		"gale":
			for q in [[0.42, 0.30, 1.0], [0.0, 0.40, 1.15], [-0.42, 0.26, 0.85]]:
				_gust(k, Vector3(-0.95, q[0], 0), q[2], q[1])
			for q in [[-0.55, 0.72], [0.55, -0.66], [0.72, 0.10]]:
				_flake(k, Vector3(q[0], q[1], 0.2), 0.20)
		"whirl":
			for i in 3:
				k.push(Vector3.ZERO, Vector3(0, 0, TAU * i / 3.0))
				_crescent(k, 0.80, 0.40, 1.55, STEEL)
				k.pop()
			k.ball(Vector3.ZERO, Vector3(0.20, 0.20, 0.16), GOLD, 10)
		"cleave":
			k.push(Vector3(0.10, 0.05, 0), Vector3(0, 0, -0.5))
			_crescent(k, 0.92, 0.42, 2.5, STEEL)
			k.pop()
			k.push(Vector3(-0.12, -0.10, -0.1), Vector3(0, 0, -0.5))
			_crescent(k, 0.70, 0.18, 2.2, WIND)
			k.pop()
		"vigor":
			_shield(k, Color("#2f9a86"))
			_plus(k, Vector3(0, 0.02, 0.24), 0.36, Color(1.0, 1.0, 0.92, 0.6))
		"rain", "art_hail":
			for q in [[-0.52, 0.10, 0.0], [0.04, -0.16, 0.18], [0.58, 0.14, 0.0]]:
				_arrow(k, Vector3(q[0] + 0.24, q[1] + 0.82, q[2]), Vector3(q[0] - 0.10, q[1] - 0.66, q[2]), 1.0, STEEL if id == "rain" else Color("#c3ccd6"), Color("#7f8cff") if id == "rain" else RED)
		"pierce":
			_plate(k, Vector3(0.30, 0.0, 0))
			_arrow(k, Vector3(-0.98, -0.36, 0.30), Vector3(0.98, 0.34, 0.30), 1.2, STEEL, Color("#7f8cff"))
		"eagle":
			_eye(k, Color("#f3b13a"))
		"quake":
			_hammer(k, Vector3(0.0, 0.28, 0.1))
			for s in [-1.0, 1.0]:
				k.boulder(Vector3(s * 0.52, -0.92, 0), Vector3(0.30, 0.42, 0.24), Color("#7a5a40"), Color("#c09a6a"), 6)
				k.rod(Vector3(s * 0.20, -0.55, 0.2), Vector3(s * 0.80, -0.20, 0.2), 0.06, 0.0, FIRE, 5)
		"thorns":
			for i in 8:
				var d := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0)
				k.rod(d * 0.55, d * 0.98, 0.13, 0.0, STEEL, 6)
			_round_shield(k, 0.62, Color("#8a4a2c"), GOLD)
		"wall":
			for r in 4:
				for i in 3 + r % 2:
					var w := 0.50
					k.box(Vector3((i - (1.0 if r % 2 == 0 else 1.5)) * w, -0.62 + r * 0.32, 0), Vector3(w - 0.04, 0.29, 0.34), k.jit(Color("#b08a62"), 0.12), 0.03)
			for i in 3:
				k.box(Vector3((i - 1) * 0.62, 0.70, 0), Vector3(0.34, 0.30, 0.36), k.jit(Color("#c49a6c"), 0.08), 0.04)
		"frost":
			_flake(k, Vector3.ZERO, 0.92)
			k.ball(Vector3.ZERO, Vector3(0.17, 0.17, 0.14), SPARK, 8)
		"spring":
			_drop(k, Vector3(0, -0.10, 0), 0.62, Color(0.30, 0.82, 0.80, 0.55))
			_plus(k, Vector3(0, -0.22, 0.60), 0.26, Color(1.0, 1.0, 1.0, 0.4))
		"arc":
			var q := [Vector3(-0.72, -0.50, 0), Vector3(-0.05, 0.56, 0), Vector3(0.76, -0.22, 0)]
			_zap(k, q[0], q[1])
			_zap(k, q[1], q[2])
			for p in q:
				k.ball(p, Vector3.ONE * 0.22, ICE, 10)
		"dash":
			k.push(Vector3(0.12, 0, 0.1), Vector3(0, 0, -PI / 2.0))
			_dagger(k, 0.92, STEEL)
			k.pop()
			for i in 3:
				k.rod(Vector3(-0.15 - 0.10 * (i % 2), 0.36 - i * 0.36, -0.1), Vector3(-0.98, 0.36 - i * 0.36, -0.1), 0.07, 0.0, Color(1.0, 0.42, 0.42, 0.35), 6)
		"evade":
			for i in 3:
				var c := [Color(0.62, 0.50, 0.95, 0.75), Color(0.74, 0.64, 1.0, 0.65), Color("#efe6ff")][i] as Color
				_man(k, Vector3(-0.46 + i * 0.44, 0, -0.3 + i * 0.25), c)
		"crit":
			_target(k, 0.80, RED)
			k.push(Vector3(0.10, 0.12, 0.30), Vector3(0.35, 0, 0.75))
			_dagger(k, 0.85, STEEL)
			k.pop()
		"art_snipe":
			_target(k, 0.78, Color("#c8402c"))
			_arrow(k, Vector3(0.98, 0.92, 0.75), Vector3(0.02, 0.02, 0.12), 1.35, STEEL, GOLD)
		"art_flare":
			_arrow(k, Vector3(-0.90, -0.86, 0), Vector3(0.42, 0.42, 0), 1.35, IRON, RED)
			_flame(k, Vector3(0.36, 0.14, 0.12), 0.82)
		"art_salve":
			_leaf(k, Vector3(-0.62, -0.62, 0), Vector3(0.55, 0.62, 0.05), 0.46, Color("#5f9a3a"))
			_plus(k, Vector3(0.44, -0.44, 0.35), 0.30, LIFE)
		"art_net":
			for i in 5:
				var x := -0.72 + i * 0.36
				k.tube([Vector3(x * 0.55, 0.78, 0), Vector3(x, 0.05, 0.22), Vector3(x * 1.12, -0.70, 0)], 0.035, 0.035, STRAW, 5)
				var y := 0.62 - i * 0.32
				var w := lerpf(0.46, 0.86, i / 4.0)
				k.tube([Vector3(-w, y, 0.02), Vector3(0, y - 0.10, 0.24), Vector3(w, y, 0.02)], 0.035, 0.035, STRAW.darkened(0.1), 5)
				k.ball(Vector3(x * 1.12, -0.76, 0), Vector3.ONE * 0.10, IRON, 7)
		"art_guard":
			_round_shield(k, 0.86, Color("#c39a4e"), WOOD_D)
			for r in [0.34, 0.56]:
				_hoop(k, r, 0.03, Color("#8a6430"), 0.14)
		"art_beam":
			_crystal(k, Vector3(-0.42, -0.36, 0), 0.62, Color(0.40, 0.82, 1.0, 0.55))
			k.rod(Vector3(-0.30, -0.24, 0.1), Vector3(0.96, 0.92, 0.1), 0.10, 0.20, SPARK, 8)
			k.rod(Vector3(-0.30, -0.24, 0.2), Vector3(0.96, 0.92, 0.2), 0.04, 0.09, Color(1, 1, 1, 0.1), 6)
		"art_push", "art_gust":
			for q in [[0.44, 0.24, 0.95], [-0.02, 0.36, 1.05], [-0.46, 0.22, 0.80]]:
				_gust(k, Vector3(-0.92, q[0], 0), q[2], q[1])
			if id == "art_gust":
				_bat(k, Vector3(0.46, 0.60, 0.25), 0.62)
			else:
				k.rod(Vector3(0.36, -0.30, 0.3), Vector3(0.95, -0.30, 0.3), 0.26, 0.0, GOLD, 4)
		"art_hex":
			_shield(k, Color("#6a5a86"))
			_zap(k, Vector3(0.18, 0.86, 0.34), Vector3(-0.10, -0.80, 0.34), HEX)
		"art_salvo":
			for q in [[-0.44, -0.40, 0.42], [0.46, -0.46, 0.38], [0.02, 0.36, 0.44]]:
				k.push(Vector3(q[0], q[1], 0))
				k.ball(Vector3.ZERO, Vector3.ONE * q[2], Color("#77726a"), 8, 0.09, Color("#c4beb2"), true)
				k.pop()
		"art_oil":
			_jar(k, Vector3(-0.10, -0.86, 0), 0.52, CLAY)
			_flame(k, Vector3(-0.10, 0.20, 0.05), 0.76)
			k.ball(Vector3(0.40, -0.74, 0.25), Vector3(0.50, 0.16, 0.20), Color("#2c2018"), 9)
		"art_slam":
			k.boulder(Vector3(0.0, -0.40, 0), Vector3(0.72, 1.20, 0.50), Color("#6f675c"), Color("#c2b9a8"), 7)
			for s in [-1.0, 1.0]:
				k.rod(Vector3(s * 0.30, -0.62, 0.35), Vector3(s * 0.98, -0.30, 0.35), 0.10, 0.0, EMBER, 5)
				k.rod(Vector3(s * 0.20, -0.70, 0.35), Vector3(s * 0.72, -0.86, 0.35), 0.10, 0.0, FIRE, 5)
		"art_rush":
			_drum(k, Vector3(-0.14, -0.26, 0), 0.60)
			for i in 2:
				_chevron(k, Vector3(0.62, 0.16 + i * 0.42, 0.35), 0.30, EMBER)
		"art_dread":
			_drum(k, Vector3(0, -0.36, 0), 0.60)
			_skull(k, Vector3(0, 0.42, 0.10), 0.46)
		"art_cheer":
			_drum(k, Vector3(-0.12, -0.28, 0), 0.60)
			_heart(k, Vector3(0.42, 0.44, 0.25), 0.40)
		"art_fog":
			_skull(k, Vector3(0, 0.16, 0.15), 0.62)
			for q in [[-0.60, -0.50, 0.34], [0.0, -0.64, 0.42], [0.60, -0.50, 0.34], [-0.76, -0.10, 0.20], [0.76, -0.06, 0.22]]:
				k.ball(Vector3(q[0], q[1], 0.05), Vector3.ONE * q[2], VENOM, 9, 0.08)
		"art_melt":
			_plate(k, Vector3(0, 0.12, 0))
			for q in [[-0.34, -0.50, 0.17], [0.06, -0.72, 0.22], [0.40, -0.46, 0.15]]:
				_drop(k, Vector3(q[0], q[1], 0.30), q[2], VENOM)
			k.ball(Vector3(0.02, 0.0, 0.26), Vector3(0.42, 0.22, 0.10), VENOM, 9, 0.12)
		"art_spill":
			for i in 7:
				var d := Vector3(cos(TAU * i / 7.0 + 0.3), sin(TAU * i / 7.0 + 0.3), 0)
				k.rod(d * 0.30, d * 0.78, 0.14, 0.03, VENOM, 7)
				k.ball(d * 0.84, Vector3.ONE * (0.10 + 0.04 * (i % 2)), VENOM, 7)
			k.ball(Vector3.ZERO, Vector3.ONE * 0.44, Color(0.62, 0.95, 0.28, 0.35), 10, 0.06)
		"art_field":
			for q in [[-0.56, -0.58, 0.2, 0.9], [0.56, -0.58, 0.2, 0.9], [0.0, -0.42, 0.4, 1.35], [-0.30, -0.30, -0.1, 0.9], [0.32, -0.30, -0.1, 0.9]]:
				_stake(k, Vector3(q[0], q[1], q[2]), Vector3(q[0] * 1.25, q[1] + q[3], q[2]), 0.12)
			k.ball(Vector3(0, -0.66, 0), Vector3(0.92, 0.20, 0.4), Color("#7a5a3a"), 11, 0.05, Color("#a07c50"))
		"art_spring":
			for i in 5:
				var a := PI * (0.14 + 0.18 * i)
				_stake(k, Vector3(cos(a) * 0.24, -0.62, 0.1), Vector3(cos(a) * 0.92, -0.62 + sin(a) * 1.45, 0.1), 0.11)
			k.ball(Vector3(0, -0.70, 0.1), Vector3(0.62, 0.20, 0.34), Color("#7a5a3a"), 11, 0.08, Color("#b08a58"))
		"art_snare":
			k.push(Vector3(0, -0.24, 0))
			_hoop(k, 0.56, 0.075, STRAW, 0.0)
			k.pop()
			k.tube([Vector3(0, 0.32, 0), Vector3(0.08, 0.62, 0.0), Vector3(-0.04, 0.98, 0)], 0.075, 0.075, STRAW, 7)
			k.ball(Vector3(0, 0.34, 0.06), Vector3(0.15, 0.17, 0.14), STRAW.darkened(0.2), 9)
			for i in 4:
				var a := i * TAU / 4.0 + 0.7
				k.rod(Vector3(cos(a) * 0.56, -0.24 + sin(a) * 0.56, 0) * 0.94, Vector3(cos(a) * 0.56, -0.24 + sin(a) * 0.56, 0.12), 0.09, 0.09, STRAW.darkened(0.28), 7)
		"art_dive":
			k.push(Vector3(0.02, -0.02, 0), Vector3(0.25, 0, 2.35))
			_kite(k, 0.92, RED)
			k.pop()
			for q in [[0.30, 0.86], [0.66, 0.52]]:
				k.rod(Vector3(q[0], q[1], -0.2), Vector3(q[0] + 0.30, q[1] + 0.34, -0.2), 0.07, 0.0, EMBER, 6)
		"art_lull":
			k.push(Vector3(-0.10, -0.20, 0), Vector3(0, 0, 0.62))
			k.rod(Vector3(-0.90, 0, 0), Vector3(0.86, 0, 0), 0.15, 0.15, BAMBOO, 12)
			for x in [-0.86, -0.30, 0.34, 0.82]:
				k.rod(Vector3(x - 0.03, 0, 0), Vector3(x + 0.03, 0, 0), 0.18, 0.18, BAMBOO.darkened(0.25), 12)
			for i in 4:
				k.ball(Vector3(-0.12 + i * 0.21, 0.03, 0.145), Vector3(0.05, 0.05, 0.03), DARK, 8)
			k.pop()
			for q in [[-0.50, 0.36, 0.30], [-0.06, 0.74, 0.22]]:
				_note(k, Vector3(q[0], q[1], 0.2), q[2])
		"art_swarm":
			for q in [[-0.50, 0.30, 0.30], [0.12, -0.52, 0.36], [0.40, 0.40, 0.26]]:
				var at := Vector3(q[0], q[1], 0.1)
				k.rod(at, at + Vector3(q[2] * 1.9, q[2] * 1.9, -0.2), q[2] * 0.85, 0.0, FIRE, 8, EMBER)
				k.push(at)
				k.ball(Vector3.ZERO, Vector3.ONE * q[2], Color("#5a2412"), 8, 0.09, Color(1.0, 0.50, 0.14, 0.35), true)
				k.pop()
		"art_scorch":
			k.ball(Vector3(0, -0.70, 0), Vector3(0.95, 0.20, 0.42), Color("#2c1a12"), 11, 0.07, Color(1.0, 0.40, 0.10, 0.4))
			for q in [[-0.54, -0.62, 0.80], [0.0, -0.66, 1.30], [0.54, -0.62, 0.90]]:
				_flame(k, Vector3(q[0], q[1], 0.15), q[2])
		"art_crowd":
			for q in [[-0.60, 0.10, -0.3, "#7f9ac0"], [0.60, 0.10, -0.3, "#7f9ac0"], [0.0, -0.10, 0.2, "#e6c34a"]]:
				_man(k, Vector3(q[0], q[1], q[2]), Color(q[3]))
		"art_vet":
			k.push(Vector3(0, -0.12, 0))
			_round_shield(k, 0.72, Color("#a8803e"), RED)
			k.pop()
			for i in 2:
				_chevron(k, Vector3(0, 0.62 + i * 0.30, 0.3), 0.34, EMBER)
		"art_fury":
			k.push(Vector3(-0.14, -0.14, 0), Vector3.ZERO, Vector3.ONE * 0.86)
			_horn(k)
			k.pop()
			for i in 2:
				_chevron(k, Vector3(0.66, 0.30 + i * 0.36, 0.45), 0.28, EMBER)
		"art_fear":
			_skull(k, Vector3(-0.26, -0.06, 0.10), 0.66)
			for i in 3:
				var pts := []
				for j in 6:
					var a := -0.7 + j * 0.28
					pts.append(Vector3(-0.26, -0.06, 0.1) + Vector3(cos(a), sin(a), 0) * (0.78 + i * 0.20))
				k.tube(pts, 0.05, 0.05, HEX, 6)
		"art_wake":
			for i in 8:
				var d := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0)
				k.rod(d * 0.66, d * 0.98, 0.07, 0.02, EMBER, 6)
			_heart(k, Vector3(0, 0, 0.1), 0.62)
		"art_bark":
			_shield(k, Color("#7a5230"))
			_leaf(k, Vector3(-0.34, -0.42, 0.30), Vector3(0.34, 0.46, 0.34), 0.30, LEAF.lightened(0.08))
		"art_freeze":
			for q in [[-0.44, -0.24, 0.42], [0.46, -0.30, 0.38], [0.0, 0.06, 0.66]]:
				_crystal(k, Vector3(q[0], q[1], 0.0), q[2], ICE)
		"art_swirl":
			k.push(Vector3.ZERO, Vector3(0, PI, 0))
			for q in [[0.40, 0.28, 0.95], [-0.36, 0.30, 1.0]]:
				_gust(k, Vector3(-0.92, q[0], 0), q[2], q[1])
			k.pop()
			k.rod(Vector3(-0.30, 0.02, 0.35), Vector3(-0.98, 0.02, 0.35), 0.30, 0.0, GOLD, 4)
			k.rod(Vector3(0.55, 0.02, 0.35), Vector3(-0.30, 0.02, 0.35), 0.10, 0.10, GOLD, 6)
		"art_geyser":
			k.lathe(Vector3(0, -0.92, 0), [[0.30, 0.0, WATER], [0.20, 0.55, WATER], [0.22, 1.10, FOAM], [0.0, 1.30, FOAM]], 12)
			for i in 6:
				var a := PI * (0.02 + 0.192 * i)
				k.tube([Vector3(cos(a) * 0.12, 0.20, 0.1), Vector3(cos(a) * 0.55, 0.42 + sin(a) * 0.48, 0.1), Vector3(cos(a) * 0.92, 0.02 + sin(a) * 0.62, 0.1)], 0.11, 0.03, WATER if i % 2 else FOAM, 6)
			k.ball(Vector3(0, -0.84, 0.05), Vector3(0.78, 0.15, 0.32), FOAM, 11, 0.08)
		"art_shower":
			for q in [[-0.46, 0.40, 0.34], [0.02, 0.56, 0.44], [0.50, 0.40, 0.32], [0.0, 0.32, 0.36]]:
				k.ball(Vector3(q[0], q[1], 0), Vector3(q[2] * 1.15, q[2] * 0.85, q[2]), Color("#c9d8e4"), 10, 0.05, Color("#f2f8fc"))
			for q in [[-0.52, -0.18], [0.0, -0.30], [0.52, -0.18], [-0.26, -0.70], [0.28, -0.72]]:
				_drop(k, Vector3(q[0], q[1], 0.12), 0.17, WATER)
		"art_rinse":
			_drop(k, Vector3(0, -0.14, 0), 0.60, WATER)
			for s in [-1.0, 1.0]:   # vạch chéo gạt bỏ phép
				k.rod(Vector3(-0.72, s * 0.72, 0.62), Vector3(0.72, -s * 0.72, 0.62), 0.075, 0.075, HEX, 8)
		"art_glare":
			for i in 12:
				var d := Vector3(cos(TAU * i / 12.0), sin(TAU * i / 12.0), 0)
				k.rod(d * 0.52, d * (0.98 if i % 2 == 0 else 0.78), 0.085, 0.0, EMBER if i % 2 == 0 else GOLD, 6)
			_round_shield(k, 0.50, Color("#d59a35"), GOLD)
			k.ball(Vector3(0, 0, 0.18), Vector3(0.28, 0.28, 0.10), Color(1.0, 0.96, 0.70, 0.1), 12)
		"art_lance":
			_plate(k, Vector3(0.14, -0.08, 0))
			k.rod(Vector3(-0.98, -0.74, 0.30), Vector3(0.98, 0.72, 0.30), 0.15, 0.09, EMBER, 9)
			k.rod(Vector3(-0.98, -0.74, 0.42), Vector3(0.98, 0.72, 0.42), 0.06, 0.03, Color(1.0, 1.0, 0.86, 0.05), 7)
		"art_focus":
			k.push(Vector3(0, -0.40, 0), Vector3(-0.35, 0, 0))
			_round_shield(k, 0.52, Color("#d59a35"), GOLD)
			k.pop()
			for x in [-0.44, 0.0, 0.44]:
				k.rod(Vector3(x, 0.98, 0.1), Vector3(x * 0.25, -0.26, 0.34), 0.11, 0.045, EMBER, 7)
			k.ball(Vector3(0, -0.30, 0.38), Vector3.ONE * 0.18, Color(1.0, 0.98, 0.80, 0.05), 10)
		"up":
			k.push(Vector3(0, 0.08, 0))
			_arrow_up(k, Color(0.40, 0.88, 0.36, 0.85))
			k.pop()
		"sell":
			for q in [[-0.34, -0.42, 0.0], [0.38, -0.34, -0.1], [0.02, 0.24, 0.2]]:
				_coin(k, Vector3(q[0], q[1], q[2]), 0.50)
		"rally":
			k.rod(Vector3(-0.42, -0.95, 0), Vector3(-0.42, 0.92, 0), 0.07, 0.055, WOOD, 8)
			k.ball(Vector3(-0.42, 0.95, 0), Vector3.ONE * 0.11, GOLD, 9)
			for q in [[0.44, Color("#e6c34a")], [0.33, Color("#2f7fd0")], [0.20, RED]]:
				k.box(Vector3(0.12, 0.36, (0.46 - q[0]) * 0.5), Vector3(q[0] * 2.3, q[0] * 2.1, 0.06), q[1], 0.01)
		"aim_first", "aim_strong", "aim_weak", "aim_air":
			_hoop(k, 0.78, 0.06, GOLD, 0.0)
			for i in 4:
				var d := Vector3(cos(PI / 2.0 * i), sin(PI / 2.0 * i), 0)
				k.rod(d * 0.62, d * 0.98, 0.055, 0.055, GOLD, 6)
			match id:
				"aim_first":
					k.box(Vector3(0, -0.20, 0.1), Vector3(0.62, 0.42, 0.24), Color("#b58a5e"), 0.03)
					k.box(Vector3(0, -0.26, 0.23), Vector3(0.22, 0.30, 0.04), DARK, 0.01)
					k.push(Vector3(0, 0, 0.1))
					k.tile_roof(0.02, 0.36, Vector2(0.48, 0.30), Vector2(0.18, 0.03), Color("#b04a30"), 0.08, 0.16)
					k.pop()
				"aim_strong":
					_skull(k, Vector3(0, 0, 0.1), 0.50)
				"aim_weak":
					_skull(k, Vector3(0, 0, 0.1), 0.27)
				"aim_air":
					_bat(k, Vector3(0, 0, 0.15), 0.66)


# ------------------------------------------------------------ các món dùng chung

static func _arrow(k: Kit, a: Vector3, b: Vector3, s: float, tip: Color, feather: Color) -> void:
	var d := (b - a).normalized()
	var o := d.cross(Vector3(0, 0, 1)).normalized()
	k.rod(a, b - d * 0.24 * s, 0.045 * s, 0.045 * s, WOOD, 8)
	k.rod(b - d * 0.34 * s, b, 0.15 * s, 0.0, tip, 4)
	for e in [-1.0, 1.0]:
		k.quad(a + d * 0.02, a + d * 0.34 * s, a + d * 0.22 * s + o * e * 0.17 * s, a - d * 0.10 * s + o * e * 0.17 * s, feather, a - Vector3(0, 0, 3))


## Tù và sừng trâu cong, miệng loe quay sang phải.
static func _horn(k: Kit) -> void:
	var pts := [Vector3(-0.86, 0.42, 0), Vector3(-0.72, 0.02, 0.04), Vector3(-0.38, -0.32, 0.08), Vector3(0.06, -0.38, 0.12), Vector3(0.44, -0.16, 0.18), Vector3(0.66, 0.20, 0.26)]
	k.tube(pts, 0.07, 0.36, Color("#4a3a30"), 12)
	for q in [[1, 0.13], [3, 0.25]]:
		var d: Vector3 = (pts[q[0] + 1] - pts[q[0] - 1]).normalized() * 0.055
		k.rod(pts[q[0]] - d, pts[q[0]] + d, q[1] + 0.03, q[1] + 0.05, GOLD, 12)
	k.rod(pts[5] - Vector3(0.05, 0.08, 0.02), pts[5] + Vector3(0.05, 0.08, 0.02), 0.38, 0.42, GOLD, 14)
	k.tube([pts[1], Vector3(-0.42, 0.44, 0.10), Vector3(0.10, 0.36, 0.14), pts[4]], 0.03, 0.03, RED, 6)


static func _spear(k: Kit, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	k.rod(a, b - d * 0.3, 0.05, 0.045, BAMBOO, 8)
	k.rod(b - d * 0.36, b - d * 0.26, 0.09, 0.09, RED, 8)
	k.rod(b - d * 0.26, b - d * 0.12, 0.05, 0.13, STEEL, 4)
	k.rod(b - d * 0.12, b + d * 0.12, 0.13, 0.0, STEEL, 4)


static func _flat(k: Kit, at: Vector3) -> void:
	k.push(at, Vector3(PI / 2.0, 0, 0))   # trục Y của hình tiện quay về phía người xem


static func _round_shield(k: Kit, r: float, col: Color, trim: Color) -> void:
	_flat(k, Vector3.ZERO)
	k.lathe(Vector3.ZERO, [[0.0, -0.04, col], [r, -0.04, trim], [r * 1.02, 0.05, trim], [r * 0.90, 0.10, trim], [r * 0.86, 0.08, col], [r * 0.40, 0.18, col.lightened(0.10)], [r * 0.26, 0.19, trim], [r * 0.18, 0.28, GOLD], [0.0, 0.32, GOLD]], 26)
	k.pop()


static func _shield(k: Kit, col: Color) -> void:
	var out := [Vector2(-0.70, 0.66), Vector2(0, 0.84), Vector2(0.70, 0.66), Vector2(0.62, -0.10), Vector2(0.34, -0.60), Vector2(0, -0.92), Vector2(-0.34, -0.60), Vector2(-0.62, -0.10)]
	_slab(k, out, GOLD, 0.10, 0.0)
	_slab(k, out.map(func(p): return p * 0.84), col, 0.10, 0.12)


## Tấm phẳng có bề dày, viền theo danh sách điểm.
static func _slab(k: Kit, out: Array, col: Color, thick: float, z: float) -> void:
	var mid := Vector3(0, 0, z)
	var n := out.size()
	for i in n:
		var a: Vector2 = out[i]
		var b: Vector2 = out[(i + 1) % n]
		var fa := Vector3(a.x, a.y, z + thick * 0.55)
		var fb := Vector3(b.x, b.y, z + thick * 0.55)
		k.tri(mid + Vector3(0, 0, thick), fa, fb, col, mid - Vector3(0, 0, 3))
		k.quad(fa, fb, fb - Vector3(0, 0, thick), fa - Vector3(0, 0, thick), col.darkened(0.25), mid)


static func _hoop(k: Kit, r: float, w: float, col: Color, z: float) -> void:
	var pts := []
	for i in 25:
		pts.append(Vector3(cos(TAU * i / 24.0) * r, sin(TAU * i / 24.0) * r, z))
	k.tube(pts, w, w, col, 7)


static func _crescent(k: Kit, R: float, r: float, span: float, col: Color) -> void:
	var n := 12
	for i in n:
		var q := []
		for j in [i, i + 1]:
			var t: float = float(j) / n
			var a: float = lerpf(-span / 2.0, span / 2.0, t)
			var w: float = sin(PI * clampf(t * 0.92 + 0.02, 0.0, 1.0))
			q.append([Vector3(cos(a), sin(a), 0) * R, Vector3(cos(a), sin(a), 0) * lerpf(R, r, w * 0.75)])
		for s in [-1.0, 1.0]:
			var m0: Vector3 = (q[0][0] + q[0][1]) / 2.0 + Vector3(0, 0, s * 0.08)
			var m1: Vector3 = (q[1][0] + q[1][1]) / 2.0 + Vector3(0, 0, s * 0.08)
			k.quad(q[0][0], q[1][0], m1, m0, col, Vector3(0, 0, -s * 4.0))
			k.quad(q[0][1], q[1][1], m1, m0, col if col.a < 1.0 else col.darkened(0.22), Vector3(0, 0, -s * 4.0))


static func _dagger(k: Kit, L: float, col: Color) -> void:
	k.rod(Vector3(0, -L * 0.10, 0), Vector3(0, L * 0.70, 0), 0.15, 0.13, col, 4)
	k.rod(Vector3(0, L * 0.70, 0), Vector3(0, L, 0), 0.13, 0.0, col, 4)
	k.box(Vector3(0, -L * 0.14, 0), Vector3(0.50, 0.10, 0.18), GOLD, 0.03)
	k.rod(Vector3(0, -L * 0.62, 0), Vector3(0, -L * 0.18, 0), 0.08, 0.08, RED.darkened(0.25), 8)
	k.ball(Vector3(0, -L * 0.66, 0), Vector3.ONE * 0.12, GOLD, 8)


static func _hammer(k: Kit, at: Vector3) -> void:
	k.push(at, Vector3(0, 0, 0))
	k.rod(Vector3(0, -0.72, 0), Vector3(0, 0.40, 0), 0.08, 0.08, WOOD, 8)
	k.box(Vector3(0, 0.30, 0), Vector3(1.16, 0.52, 0.50), STEEL.darkened(0.15), 0.08)
	for s in [-1.0, 1.0]:
		k.box(Vector3(s * 0.46, 0.30, 0), Vector3(0.12, 0.58, 0.56), GOLD, 0.03)
	k.pop()


static func _plus(k: Kit, at: Vector3, r: float, col: Color) -> void:
	k.box(at, Vector3(r * 2.0, r * 0.66, r * 0.4), col, 0.03)
	k.box(at, Vector3(r * 0.66, r * 2.0, r * 0.4), col, 0.03)


static func _leaf(k: Kit, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var o := (b - a).cross(Vector3(0, 0, 1)).normalized()
	var n := 7
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var p0 := a.lerp(b, t0) + Vector3(0, 0, sin(t0 * PI) * 0.16)
		var p1 := a.lerp(b, t1) + Vector3(0, 0, sin(t1 * PI) * 0.16)
		for s in [-1.0, 1.0]:
			var e0: Vector3 = a.lerp(b, t0) + o * s * w * pow(sin(t0 * PI), 0.8)
			var e1: Vector3 = a.lerp(b, t1) + o * s * w * pow(sin(t1 * PI), 0.8)
			k.quad(p0, p1, e1, e0, col if s > 0.0 else col.darkened(0.16), a - Vector3(0, 0, 4))
	k.tube([a - (b - a) * 0.10, a.lerp(b, 0.5) + Vector3(0, 0, 0.17), b], 0.035, 0.01, col.lightened(0.3), 5)


static func _bowl(k: Kit, at: Vector3, r: float, col: Color) -> void:
	k.lathe(at, [[0.0, -0.32, col.darkened(0.2)], [r * 0.45, -0.32, col.darkened(0.2)], [r * 0.80, -0.10, col], [r, 0.26, col.lightened(0.05)], [r * 1.04, 0.32, col.lightened(0.15)], [r * 0.90, 0.30, col.darkened(0.2)], [0.0, 0.22, Color("#3f6b2a")]], 20)


static func _gust(k: Kit, at: Vector3, L: float, curl: float) -> void:
	var pts := [at, at + Vector3(L * 0.6, 0.05, 0.05), at + Vector3(L, 0.0, 0.08)]
	var c := at + Vector3(L + 0.10, curl * 0.62, 0.08)
	for i in 7:
		var a := -PI / 2.0 + i * 0.66
		var r := curl * 0.62 * (1.0 - i * 0.085)
		pts.append(c + Vector3(cos(a) * r, sin(a) * r, 0))
	k.tube(pts, 0.035, 0.075, WIND, 7)


static func _flake(k: Kit, at: Vector3, r: float) -> void:
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		var d := Vector3(cos(a), sin(a), 0)
		k.rod(at, at + d * r, r * 0.095, r * 0.06, ICE, 6)
		for s in [-1.0, 1.0]:
			for t in [0.48, 0.74]:
				k.rod(at + d * r * t, at + d * r * t + d.rotated(Vector3(0, 0, 1), s * 0.95) * r * 0.30, r * 0.07, r * 0.03, ICE, 5)


static func _zap(k: Kit, a: Vector3, b: Vector3, col := SPARK) -> void:
	var o := (b - a).cross(Vector3(0, 0, 1)).normalized() * 0.16
	var p := [a, a.lerp(b, 0.36) + o, a.lerp(b, 0.52) - o * 0.7, a.lerp(b, 0.74) + o * 0.6, b]
	k.tube(p, 0.10, 0.045, col, 6)


static func _drop(k: Kit, at: Vector3, r: float, col: Color) -> void:
	k.lathe(at, [[0.0, -r, col], [r * 0.62, -r * 0.78, col], [r * 0.94, -r * 0.22, col], [r * 0.80, r * 0.34, col], [r * 0.40, r * 1.02, col], [0.0, r * 1.70, col]], 14)


static func _flame(k: Kit, at: Vector3, h: float) -> void:
	for q in [[0.0, 1.0, 0.34], [-0.26, 0.66, 0.24], [0.26, 0.70, 0.24]]:
		var o := at + Vector3(q[0] * h, 0, 0)
		k.lathe(o, [[0.0, -h * 0.30, FIRE], [q[2] * h, -h * 0.06, FIRE], [q[2] * h * 0.72, h * 0.30 * q[1], FIRE], [0.0, h * q[1], FIRE]], 9)
	k.lathe(at + Vector3(0, -h * 0.05, h * 0.24), [[0.0, -h * 0.20, EMBER], [h * 0.20, 0.0, EMBER], [0.0, h * 0.55, EMBER]], 9)


static func _crystal(k: Kit, at: Vector3, r: float, col: Color) -> void:
	k.push(at, Vector3(0, 0.3, -0.75))
	k.lathe(Vector3.ZERO, [[0.0, -r, col], [r * 0.52, -r * 0.15, col], [r * 0.46, r * 0.35, col], [0.0, r * 1.05, Color(0.85, 0.97, 1.0, 0.35)]], 6, true)
	k.pop()


static func _target(k: Kit, r: float, col: Color) -> void:
	_flat(k, Vector3.ZERO)
	k.lathe(Vector3.ZERO, [[r, -0.05, col], [r, 0.06, col], [r * 0.74, 0.07, col], [r * 0.74, 0.075, CLOTH], [r * 0.48, 0.08, CLOTH], [r * 0.48, 0.085, col], [r * 0.22, 0.09, col], [r * 0.22, 0.095, GOLD], [0.0, 0.10, GOLD]], 28)
	k.pop()


static func _plate(k: Kit, at: Vector3) -> void:
	k.push(at)
	_slab(k, [Vector2(-0.62, 0.62), Vector2(-0.24, 0.52), Vector2(0.24, 0.52), Vector2(0.62, 0.62), Vector2(0.54, 0.0), Vector2(0.42, -0.62), Vector2(-0.42, -0.62), Vector2(-0.54, 0.0)], Color("#8f98a8"), 0.22, 0.0)
	for y in [-0.42, -0.14, 0.14]:
		k.box(Vector3(0, y, 0.18), Vector3(0.88, 0.055, 0.10), IRON.darkened(0.2), 0.01)
	k.pop()


static func _eye(k: Kit, iris: Color) -> void:
	var out := []
	for i in 9:
		var t := i / 8.0
		out.append(Vector2(lerpf(-0.96, 0.96, t), sin(t * PI) * 0.56))
	for i in range(7, 0, -1):
		var t := i / 8.0
		out.append(Vector2(lerpf(-0.96, 0.96, t), -sin(t * PI) * 0.56))
	_slab(k, out, WOOD_D, 0.10, -0.06)
	_slab(k, out.map(func(p): return p * 0.86), Color("#fbf4e2"), 0.10, 0.05)
	k.ball(Vector3(0, 0, 0.14), Vector3(0.38, 0.38, 0.16), iris, 16)
	k.ball(Vector3(0, 0, 0.27), Vector3(0.18, 0.20, 0.08), DARK, 12)
	k.ball(Vector3(0.10, 0.12, 0.34), Vector3(0.06, 0.06, 0.03), Color(1, 1, 1, 0.1), 7)


static func _man(k: Kit, at: Vector3, col: Color) -> void:
	k.lathe(at + Vector3(0, -0.72, 0), [[0.0, 0.0, col], [0.30, 0.0, col], [0.22, 0.55, col], [0.28, 0.80, col], [0.10, 0.95, col], [0.0, 0.96, col]], 11)
	k.ball(at + Vector3(0, 0.44, 0), Vector3.ONE * 0.24, col, 11)


static func _jar(k: Kit, at: Vector3, r: float, col: Color) -> void:
	k.lathe(at, [[0.0, 0.0, col.darkened(0.3)], [r * 0.62, 0.0, col.darkened(0.3)], [r, r * 0.80, col], [r * 0.90, r * 1.35, col.lightened(0.08)], [r * 0.50, r * 1.80, col], [r * 0.62, r * 2.0, col.lightened(0.18)], [0.0, r * 1.95, DARK]], 18)
	k.lathe(at, [[r * 0.98, r * 0.92, GOLD], [r * 1.02, r * 1.02, GOLD], [r * 0.95, r * 1.12, GOLD]], 18)


static func _drum(k: Kit, at: Vector3, r: float) -> void:
	k.push(at, Vector3(0.95, 0, 0))
	k.lathe(Vector3.ZERO, [[0.0, -r * 0.70, WOOD_D], [r * 0.86, -r * 0.70, WOOD_D], [r * 1.08, 0.0, RED], [r * 0.92, r * 0.62, RED.darkened(0.1)], [r * 0.98, r * 0.66, GOLD], [r * 0.94, r * 0.76, GOLD], [r * 0.90, r * 0.76, Color("#efdfb6")], [r * 0.34, r * 0.77, Color("#efdfb6")], [r * 0.32, r * 0.775, RED], [0.0, r * 0.78, RED]], 24)
	for i in 14:
		var a := TAU * i / 14.0
		k.ball(Vector3(cos(a) * r * 0.99, r * 0.56, sin(a) * r * 0.99), Vector3.ONE * 0.045, GOLD, 6)
	k.pop()


static func _skull(k: Kit, at: Vector3, r: float) -> void:
	k.ball(at + Vector3(0, r * 0.16, 0), Vector3(r * 0.92, r * 0.84, r * 0.80), BONE, 14)
	k.box(at + Vector3(0, -r * 0.62, r * 0.18), Vector3(r * 0.92, r * 0.46, r * 0.80), BONE.darkened(0.06), r * 0.12)
	for s in [-1.0, 1.0]:
		k.ball(at + Vector3(s * r * 0.36, r * 0.04, r * 0.66), Vector3(r * 0.25, r * 0.27, r * 0.18), DARK, 10)
	k.rod(at + Vector3(0, -r * 0.34, r * 0.70), at + Vector3(0, -r * 0.14, r * 0.78), r * 0.11, 0.0, DARK, 3)
	for i in 3:
		k.box(at + Vector3((i - 1) * r * 0.25, -r * 0.70, r * 0.60), Vector3(r * 0.05, r * 0.28, r * 0.05), DARK, 0.0)


static func _heart(k: Kit, at: Vector3, r: float) -> void:
	var out := []
	for i in 22:
		var t := TAU * i / 22.0
		out.append(Vector2(16.0 * pow(sin(t), 3.0), 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) / 16.0 * r)
	k.push(at)
	_slab(k, out, Color("#e8394a"), 0.30, 0.0)
	k.pop()


static func _chevron(k: Kit, at: Vector3, r: float, col: Color) -> void:
	for s in [-1.0, 1.0]:
		k.rod(at + Vector3(s * r, -r * 0.55, 0), at + Vector3(0, r * 0.35, 0), 0.09, 0.09, col, 7)


static func _stake(k: Kit, a: Vector3, b: Vector3, r: float) -> void:
	var d := (b - a).normalized()
	var cut := b - d * r * 3.2
	k.rod(a, cut, r, r * 0.92, BAMBOO, 9)
	k.rod(cut, b, r * 0.92, 0.0, Color("#f0e6b4"), 9)
	var m := a.lerp(cut, 0.62)
	k.rod(m - d * 0.02, m + d * 0.02, r * 1.14, r * 1.14, BAMBOO.darkened(0.3), 9)


static func _kite(k: Kit, s: float, col: Color) -> void:
	_slab(k, [Vector2(0, 0.95) * s, Vector2(0.78, 0.20) * s, Vector2(0, -0.72) * s, Vector2(-0.78, 0.20) * s], col, 0.06, 0.0)
	_slab(k, [Vector2(0, 0.62) * s, Vector2(0.44, 0.18) * s, Vector2(0, -0.36) * s, Vector2(-0.44, 0.18) * s], GOLD, 0.05, 0.07)
	k.rod(Vector3(-0.84, 0.20, 0.13) * s, Vector3(0.84, 0.20, 0.13) * s, 0.03, 0.03, BAMBOO, 6)
	k.rod(Vector3(0, -0.76, 0.13) * s, Vector3(0, 1.0, 0.13) * s, 0.03, 0.03, BAMBOO, 6)


static func _bat(k: Kit, at: Vector3, s: float) -> void:
	var c := Color("#8a4a78")
	k.push(at, Vector3.ZERO, Vector3.ONE * s)
	for e in [-1.0, 1.0]:
		var out := [Vector2(0.10 * e, 0.18), Vector2(0.52 * e, 0.62), Vector2(1.05 * e, 0.30), Vector2(0.86 * e, 0.02), Vector2(0.62 * e, 0.10), Vector2(0.44 * e, -0.20), Vector2(0.10 * e, -0.18)]
		for i in range(1, out.size() - 1):
			k.tri(Vector3(out[0].x, out[0].y, 0), Vector3(out[i].x, out[i].y, 0.05), Vector3(out[i + 1].x, out[i + 1].y, 0.05), c if i % 2 else c.darkened(0.14), Vector3(0, 0, -4))
		k.rod(Vector3(0.10 * e, 0.24, 0.05), Vector3(0.16 * e, 0.52, 0.05), 0.08, 0.0, c, 5)
	k.ball(Vector3(0, 0.02, 0.05), Vector3(0.22, 0.32, 0.20), c.lightened(0.12), 10)
	for e in [-1.0, 1.0]:
		k.ball(Vector3(0.08 * e, 0.12, 0.24), Vector3.ONE * 0.05, EMBER, 6)
	k.pop()


static func _note(k: Kit, at: Vector3, s: float) -> void:
	k.ball(at, Vector3(0.38, 0.30, 0.20) * s, EMBER, 9)
	k.rod(at + Vector3(0.30, 0, 0) * s, at + Vector3(0.30, 1.2, 0) * s, 0.08 * s, 0.08 * s, EMBER, 6)
	k.rod(at + Vector3(0.30, 1.2, 0) * s, at + Vector3(0.80, 0.80, 0) * s, 0.12 * s, 0.03 * s, EMBER, 6)


static func _arrow_up(k: Kit, col: Color) -> void:
	_slab(k, [Vector2(0, 0.86), Vector2(0.78, 0.02), Vector2(0.34, 0.02), Vector2(0.34, -0.86), Vector2(-0.34, -0.86), Vector2(-0.34, 0.02), Vector2(-0.78, 0.02)], GOLD, 0.12, 0.0)
	_slab(k, [Vector2(0, 0.66), Vector2(0.50, 0.12), Vector2(0.22, 0.12), Vector2(0.22, -0.72), Vector2(-0.22, -0.72), Vector2(-0.22, 0.12), Vector2(-0.50, 0.12)], col, 0.12, 0.13)


static func _coin(k: Kit, at: Vector3, r: float) -> void:
	_flat(k, at)
	k.lathe(Vector3.ZERO, [[0.0, -0.05, GOLD], [r, -0.05, GOLD], [r, 0.08, GOLD], [r * 0.86, 0.09, GOLD], [r * 0.82, 0.05, Color("#d9a22e")], [0.0, 0.05, Color("#d9a22e")]], 22)
	k.box(Vector3(0, 0.05, 0), Vector3(r * 0.52, 0.05, r * 0.52), DARK, 0.01)
	for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
		k.box(Vector3(q[0] * r * 0.30, 0.07, q[1] * r * 0.30), Vector3(r * (0.08 if q[0] else 0.68), 0.06, r * (0.68 if q[0] else 0.08)), GOLD, 0.01)
	k.pop()
