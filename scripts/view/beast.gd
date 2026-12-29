extends RefCounted
## Số chung của bầy thú: cỡ, màu, nhịp đớp, khoảng lùi. Thân xác từng con: sói wolf.gd, dơi bat.gd, thuồng luồng serpent.gd, ma trơi wisp.gd.

const KINDS := {
	"wolf": {"scale": 0.92, "fur": Color("#6f7687"), "mane": Color("#454a5c"), "eye": Color(1.0, 0.75, 0.2, 0.1)},
	"wolfking": {"scale": 1.95, "fur": Color("#4c3f52"), "mane": Color("#8f2430"), "eye": Color(1.0, 0.25, 0.15, 0.1)},
	"serpent": {"scale": 1.55, "fur": Color("#3f7f70"), "mane": Color("#d9a53c"), "eye": Color(1.0, 0.7, 0.15, 0.0)},
	"bat": {"scale": 0.95, "fur": Color("#8b6fc0"), "mane": Color("#d873a8"), "eye": Color(1.0, 0.35, 0.2, 0.0)},
	"wisp": {"scale": 0.95},
}

## Đớp: há miệng chồm tới, ngoạm trúng đúng lúc Moves.BITE rồi rút về (giây).
const SNAP := 0.16
## Mõm dài hơn khoảng cách giao chiến, nên lúc đánh nhau thì lùi lại chừng này (đơn vị của con vật) kẻo đầu chui vào người ta.
const BACK := {"wolf": 0.18, "wolfking": 0.34, "serpent": 0.42, "bat": 0.0, "wisp": 0.0}
