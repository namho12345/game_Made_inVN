"""Sinh các màn chơi rồi chốt vào data/levels.json. Game chỉ đọc file đó, không bốc ngẫu nhiên lúc chơi.

    python tools/make_levels.py                 # sinh lại tất cả (giữ độ trâu đã chỉnh trong tools/levels_hp.json)
    python tools/make_levels.py --hp log.txt    # nhận độ trâu do bot tìm ra
    python tools/make_levels.py --anh xem.png   # kèm một tấm ảnh vẽ đường của mọi màn (cần Pillow)

Độ trâu của quái từng màn do bot chơi thử mà ra: xem tools/tune_levels.gd.
Toạ độ theo mặt phẳng logic 960x640. Đường luôn vào từ trái / phải / núi phía bắc / phía nam.
"""
import json
import math
import pathlib
import random
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "levels.json"
HP_FILE = ROOT / "tools" / "levels_hp.json"

REGIONS = [
    {"name": "Ruộng Bậc Thang", "theme": 0},
    {"name": "Rừng Tre", "theme": 1},
    {"name": "Núi Tuyết", "theme": 2},
    {"name": "Đầm Lầy", "theme": 3},
    {"name": "Núi Lửa", "theme": 4},
    {"name": "Rừng Già", "theme": 5},
]

# (tên, mô tả, kiểu đường, tuỳ chọn). "made": k = bản đồ vẽ tay thứ k trong scripts/levels.gd
# Tuỳ chọn: flip lật ngang · seed đổi nếu dáng chưa đẹp · night đêm: số mồ hoang ven đường · storm mưa giông (chỉ màn đêm) · gap giây nghỉ giữa hai đợt · lives số mạng · gold hệ số vàng · fog sương mù, trụ nhìn gần hơn · towers tháp được dùng
# flood (ngả ngập, đổi sang ngả nào, tên ngả ngập, tên ngả thay) · erupt (mấy giây phun một lần, mấy tảng đá)
# id: số trong mã màn khi khác thứ tự. File lưu ghi sao theo mã, nên màn đã phát hành phải giữ mã cũ (hai màn trùm v4_01, v5_01).
A, B, M, S, D, P, C, K, W, G = "archer", "barracks", "mage", "artillery", "drum", "poison", "spike", "kite", "wheel", "mirror"
LEVELS = [
    [
        ("Đầu Làng", "Một con đường đất chạy quanh ruộng lúa.", "ran", {"towers": [A, B], "waves": 5, "slots": 9}),
        ("Bờ Ruộng", "Đường làng uốn theo bờ ruộng, sói bắt đầu kéo tới.", "chu_s", {"towers": [A, B], "waves": 6, "slots": 10, "flip": 1}),
        ("Ngã Ba Đình", "Hai lối nhập một ở ngã ba đầu đình.", "chu_y", {"towers": [A, B, M], "waves": 6, "slots": 11}),
        ("Ao Sen", "Đêm trăng, dơi từ trên đồi sà xuống ao sen.", "tren_xuong", {"towers": [A, B, M], "waves": 7, "slots": 11, "night": 2}),
        ("Đồi Rơm", "Đường rẽ đôi ôm lấy đồi rơm rồi nhập lại.", "kim_cuong", {"waves": 7, "slots": 12}),
        ("Dốc Bậc Thang", "Trời tối dần, đường tụt từng bậc theo ruộng lúa.", "bac_thang", {"waves": 8, "slots": 12, "flip": 1, "night": 2}),
        ("Xóm Trên", "Hai con dốc phía bắc đổ xuống cùng lúc.", "bac_tran", {"waves": 8, "slots": 12}),
        ("Canh Đêm", "Giặc lợi dụng đêm giông để tập kích.", "vong_cung", {"waves": 8, "slots": 12, "night": 2, "storm": 1}),
        ("Đường Về Thành", "Giặc kẹp từ hai phía dồn vào cổng nam.", "gong_kim", {"waves": 9, "slots": 13}),
        {"made": 0},
    ],
    [
        ("Bìa Rừng", "Hai lối mòn chạy song song bên bìa rừng.", "song_hanh", {"waves": 8, "slots": 12}),
        ("Suối Cạn", "Đêm xuống, giặc lần theo khe suối phía nam đi lên.", "nam_len", {"waves": 8, "slots": 12, "night": 2}),
        ("Cầu Tre", "Sông chắn ngang, giặc chỉ qua được hai cây cầu.", "hai_cau", {"waves": 9, "slots": 13}),
        ("Lối Mòn", "Thích khách lợi dụng đêm tối men theo đường rừng, tới rất nhanh.", "ran", {"waves": 9, "slots": 11, "flip": 1, "gap": 9, "night": 2}),
        ("Ba Nhịp Cầu", "Một con đường ba lần vượt sông.", "ba_cau", {"waves": 9, "slots": 13}),
        ("Rừng Đêm", "Ba hướng dồn về giữa rừng, tối như mực.", "chu_thap", {"waves": 9, "slots": 13, "night": 2}),
        ("Bến Vắng", "Bến sông vắng người, kho vàng cũng cạn.", "hai_cau", {"waves": 9, "slots": 13, "flip": 1, "gold": 0.6, "seed": 5}),
        ("Khúc Quanh", "Đêm mưa giông, đường vòng một cung lớn, giữa chừng có lối tắt.", "vong_cung", {"waves": 10, "slots": 13, "seed": 3, "night": 3, "storm": 1}),
        ("Đường Thợ Săn", "Không có Máy Bắn Đá, phải trông vào nỏ và phép.", "ba_hang", {"waves": 10, "slots": 14, "towers": [A, B, M, D, C, W]}),
        {"made": 1},
    ],
    [
        ("Chân Núi", "Giặc từ hai đèo cao đổ xuống chân núi.", "bac_tran", {"waves": 10, "slots": 13, "flip": 1, "seed": 2}),
        ("Rừng Thông", "Đêm lạnh, hai lối nhập một giữa rừng thông.", "chu_y", {"waves": 10, "slots": 13, "flip": 1, "seed": 4, "night": 3}),
        ("Hồ Băng", "Đường ôm quanh hồ băng, quái giáp dày kéo tới.", "kim_cuong", {"waves": 10, "slots": 13, "flip": 1, "seed": 6}),
        ("Đèo Gió", "Giặc kéo tới dồn dập suốt đêm, gần như không kịp nghỉ.", "tren_xuong", {"waves": 11, "slots": 13, "flip": 1, "gap": 8, "seed": 2, "night": 3}),
        ("Gọng Kìm Tuyết", "Ba mũi giặc cùng chụm vào cổng nam.", "gong_kim", {"waves": 11, "slots": 14, "flip": 1, "seed": 7}),
        ("Đêm Trắng", "Đêm trên núi, ba lối chạy song song.", "ba_hang", {"waves": 11, "slots": 14, "flip": 1, "night": 3, "seed": 3}),
        ("Sườn Dốc", "Thành sắp vỡ: chỉ còn 8 mạng để giữ.", "bac_thang", {"waves": 11, "slots": 14, "lives": 8, "seed": 5}),
        ("Khe Lạnh", "Pha lê đóng băng, không dựng được Tháp Pha Lê.", "chu_thap", {"waves": 12, "slots": 14, "flip": 1, "towers": [A, B, S, D, P, C, K, W], "seed": 4}),
        ("Cửa Đèo", "Trận cuối trước đỉnh núi, trời đã tối.", "nam_len", {"waves": 12, "slots": 14, "flip": 1, "night": 3, "seed": 6}),
        {"made": 2},
    ],
    [
        ("Rừng Đước", "Đường tách đôi quanh rừng đước. Nước lên thì mất ngả phía nam.", "kim_cuong", {"id": 11, "waves": 12, "slots": 14, "seed": 2, "flood": (1, 0, "ngả phía nam", "ngả phía bắc")}),
        ("Kênh Nước Đen", "Kênh rộng trong đêm, giặc phải qua hai cây cầu.", "hai_cau", {"id": 12, "waves": 12, "slots": 14, "seed": 8, "night": 3}),
        ("Bãi Sậy", "Ba lối qua bãi sậy, lối giữa hay ngập.", "ba_hang", {"id": 13, "waves": 12, "slots": 15, "seed": 2, "flood": (0, 1, "lối giữa", "ngả phía bắc")}),
        ("Đêm Nước Nổi", "Nước lên lúc nửa đêm, lối tắt ngập trước.", "vong_cung", {"id": 14, "waves": 13, "slots": 14, "seed": 5, "night": 3, "storm": 1, "flood": (2, 0, "lối tắt", "đường vòng")}),
        {"made": 3, "id": 1},
    ],
    [
        ("Đồng Tro", "Hai lối băng qua đồng tro, núi lửa bắt đầu ném đá.", "chu_y", {"id": 11, "waves": 12, "slots": 13, "seed": 4, "erupt": (34, 3)}),
        ("Khe Đá", "Nửa đêm, giặc từ khe núi phía bắc và cửa tây kéo xuống.", "tren_xuong", {"id": 12, "waves": 13, "slots": 14, "seed": 6, "night": 4, "erupt": (32, 3)}),
        ("Vách Đen", "Đường hẹp giữa vách đá, giặc tới dồn dập.", "nam_len", {"id": 13, "waves": 13, "slots": 14, "seed": 3, "gap": 9, "erupt": (30, 4)}),
        ("Sườn Lửa", "Đêm đỏ lửa, ba mũi giặc dồn xuống cổng nam, chỉ có 10 mạng.", "gong_kim", {"id": 14, "waves": 13, "slots": 15, "seed": 3, "lives": 10, "night": 3, "erupt": (28, 4)}),
        {"made": 4, "id": 1},
    ],
    [
        ("Cửa Rừng", "Xác chết dọc đường mòn cứ gục xuống lại bật dậy.", "song_hanh", {"waves": 12, "slots": 14, "seed": 3}),
        ("Đốm Lửa Xanh", "Nửa đêm, ma trơi lập lòe, vụt qua cả hàng lính.", "chu_thap", {"waves": 12, "slots": 14, "seed": 2, "night": 3}),
        ("Sương Đầu Suối", "Sương phủ kín ba nhịp cầu, trụ nhìn không xa.", "ba_cau", {"waves": 13, "slots": 14, "seed": 4, "fog": 1}),
        ("Lối Trâu Húc", "Trâu điên lao thẳng một mạch trong đêm, lính đứng chắn là văng.", "bac_thang", {"waves": 13, "slots": 14, "seed": 3, "flip": 1, "night": 3}),
        ("Miếu Bỏ Hoang", "Đêm mù sương, giặc qua hai cây cầu gỗ mục.", "hai_cau", {"waves": 13, "slots": 14, "seed": 3, "night": 3, "fog": 1}),
        ("Hẻm Rễ Cây", "Một lối độc đạo giữa rễ cây, giặc tới dồn dập.", "ran", {"waves": 13, "slots": 13, "seed": 6, "gap": 9}),
        ("Ngã Ba Cây Đa", "Sương dày, thành sứt mẻ chỉ còn 10 mạng.", "chu_y", {"waves": 13, "slots": 14, "seed": 7, "lives": 10, "fog": 1}),
        ("Rừng Mất Lối", "Đêm mưa giông, đường vòng một cung lớn, giữa chừng có lối tắt.", "vong_cung", {"waves": 14, "slots": 14, "seed": 9, "night": 4, "storm": 1}),
        ("Gốc Cây Ngàn Năm", "Ba mũi giặc dồn về cổng nam trong màn sương.", "gong_kim", {"waves": 14, "slots": 15, "seed": 5, "fog": 1}),
        {"made": 5},
    ],
]


# ---------------------------------------------------------------- hình học

PEAK = (765, 22)   # chân ngọn núi lửa ở hậu cảnh, xem view3d.gd


def dist_seg(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / max(1e-6, dx * dx + dy * dy)))
    return math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dy * t)


def segs_of(paths):
    out = []
    for q in paths:
        for a, b in zip(q, q[1:]):
            if (a, b) not in out:
                out.append((a, b))
    return out


def road_dist(p, segs):
    return min(dist_seg(p, a, b) for a, b in segs)


def chamfer(path, rng):
    """Vát góc cua cho đường uốn tự nhiên thay vì gập vuông."""
    out = [path[0]]
    for a, b, c in zip(path, path[1:], path[2:]):
        la, lb = math.dist(a, b), math.dist(b, c)
        k = min(rng.choice([44, 56, 70]), la * 0.4, lb * 0.4)
        if abs((b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0])) < 1e-3:
            continue
        out.append(tuple(round(b[i] + (a[i] - b[i]) / la * k) for i in (0, 1)))
        out.append(tuple(round(b[i] + (c[i] - b[i]) / lb * k) for i in (0, 1)))
    return out + [path[-1]]


# ---------------------------------------------------------------- các kiểu đường
# Mỗi hàm trả về (các ngả đường, cổng "phai" / "nam", x của sông hoặc None)

def _r(rng, a, b):
    return rng.randrange(a, b + 1, 5)


def ran(g):
    x = [_r(g, 150, 190), _r(g, 375, 415), _r(g, 600, 640), _r(g, 800, 830)]
    lo, hi = _r(g, 455, 490), _r(g, 125, 155)
    return [[(-40, lo), (x[0], lo), (x[0], hi), (x[1], hi), (x[1], lo), (x[2], lo), (x[2], hi + 50), (1000, hi + 50)]], "phai", None


def chu_s(g):
    y = _r(g, 115, 140)
    a, b = _r(g, 760, 810), _r(g, 170, 220)
    return [[(-40, y), (a, y), (a, y + 185), (b, y + 185), (b, y + 370), (1000, y + 370)]], "phai", None


def chu_y(g):
    x, y = _r(g, 260, 310), _r(g, 300, 325)
    x2, x3 = x + _r(g, 235, 260), x + _r(g, 440, 470)
    trunk = [(x, y), (x2, y), (x2, y + 170), (x3, y + 170), (x3, y - 60), (1000, y - 60)]
    return [[(-40, y - 185), (x, y - 185)] + trunk, [(-40, y + 190), (x, y + 190)] + trunk], "phai", None


def tren_xuong(g):
    c, a, b = _r(g, 460, 520), _r(g, 180, 220), _r(g, 750, 800)
    y = _r(g, 120, 140)
    main = [(a, y), (a, y + 175), (b, y + 175), (b, y + 345), (c, y + 345), (c, 665)]
    return [[(c, -210), (c, y)] + main, [(-40, y + 175), (a, y + 175)] + main[2:]], "nam", None


def kim_cuong(g):
    a, b, y = _r(g, 190, 230), _r(g, 640, 690), _r(g, 305, 330)
    end = [(b, y), (1000, y)]
    return [[(-40, y), (a, y), (a, y - 185), (b, y - 185)] + end, [(-40, y), (a, y), (a, y + 185), (b, y + 185)] + end], "phai", None


def bac_thang(g):
    x, y = _r(g, 210, 240), _r(g, 110, 125)
    s = _r(g, 235, 250)
    tail = [(x + s, y + 260), (x + 2 * s, y + 260), (x + 2 * s, y + 385), (1000, y + 385)]
    return [[(-40, y), (x, y), (x, y + 130), (x + s, y + 130)] + tail,
            [(x - 10, 850), (x - 10, y + 385), (x + s, y + 385)] + tail,
            [(x + 2 * s, -210), (x + 2 * s, y + 260)] + tail[2:]], "phai", None


def bac_tran(g):
    a, b, y = _r(g, 170, 210), _r(g, 465, 505), _r(g, 430, 460)
    c = _r(g, 730, 770)
    return [[(a, -210), (a, y), (c, y), (c, y - 210), (1000, y - 210)], [(b, -210), (b, y), (c, y), (c, y - 210), (1000, y - 210)]], "phai", None


def vong_cung(g):
    y, c = _r(g, 135, 160), _r(g, 760, 800)
    d, y2 = _r(g, 320, 370), y + _r(g, 305, 325)
    end = [(c, y2), (d, y2), (d, 665)]
    m = d + _r(g, 170, 200)
    return [[(-40, y), (c, y)] + end, [(m, -210), (m, y), (c, y)] + end, [(-40, y), (m, y), (m, y2), (d, y2), (d, 665)]], "nam", None


def song_hanh(g):
    x, y = _r(g, 730, 780), _r(g, 300, 330)
    m = _r(g, 380, 440)
    end = [(x, y), (1000, y)]
    return [[(-40, y - 170), (x, y - 170)] + end, [(-40, y + 175), (x, y + 175)] + end, [(-40, y - 170), (m, y - 170), (m, y + 175), (x, y + 175)] + end], "phai", None


def nam_len(g):
    x = [_r(g, 200, 230), _r(g, 430, 465), _r(g, 670, 705)]
    hi, lo = _r(g, 145, 170), _r(g, 460, 485)
    main = [(x[0], hi), (x[1], hi), (x[1], lo), (x[2], lo), (x[2], hi + 40), (1000, hi + 40)]
    return [[(x[0], 850), (x[0], hi)] + main[1:], [(-40, hi), (x[0], hi)] + main[1:]], "phai", None


def hai_cau(g):
    x, y, r = _r(g, 700, 750), _r(g, 300, 330), _r(g, 395, 455)
    end = [(x, y), (1000, y)]
    return [[(-40, y - 175), (x, y - 175)] + end, [(-40, y + 170), (x, y + 170)] + end,
            [(-40, y - 175), (r - 190, y - 175), (r - 190, y + 170), (x, y + 170)] + end], "phai", r


def ba_cau(g):
    p, gate, _ = chu_s(g)
    return p, gate, _r(g, 450, 510)


def chu_thap(g):
    x, y = _r(g, 370, 420), _r(g, 300, 325)
    x2 = _r(g, 660, 700)
    up = g.choice([-150, 160])
    end = [(x, y), (x2, y), (x2, y + up), (1000, y + up)]
    return [[(-40, y)] + end, [(x, -210)] + end, [(x, 850)] + end], "phai", None


def ba_hang(g):
    a, b, y = _r(g, 170, 200), _r(g, 740, 775), _r(g, 305, 325)
    end = [(b, y), (1000, y)]
    st = [(-40, y), (a, y)]
    return [st + end, st + [(a, y - 190), (b, y - 190)] + end, st + [(a, y + 190), (b, y + 190)] + end], "phai", None


def gong_kim(g):
    c, y = _r(g, 460, 500), _r(g, 350, 380)
    l, r = c - _r(g, 215, 240), c + _r(g, 215, 240)
    end = [(c, y), (c, 665)]
    return [[(-40, y - 200), (l, y - 200), (l, y)] + end, [(1000, y - 170), (r, y - 170), (r, y)] + end, [(c, -210)] + end], "nam", None


# ---------------------------------------------------------------- dựng một màn

def build(name, desc, kind, opt, region, num, glob_no):
    rng = random.Random(f"{region}/{num}/{opt.get('seed', 1)}")
    raw, side, river = globals()[kind](rng)
    paths = []
    for q in raw:
        clean = [q[0]] + [b for a, b in zip(q, q[1:]) if a != b]
        paths.append(chamfer(clean, random.Random(7)))
    if len(paths) > 2 and glob_no < 9:
        paths = paths[:2]
    if opt.get("flip"):
        paths = [[(960 - x, y) for x, y in q] for q in paths]
        river = None if river is None else 960 - river
    segs = segs_of(paths)
    end = paths[0][-1]
    if side == "nam":
        gate = [[end[0], 600], 0]
    else:
        gate = [[925 if end[0] > 480 else 35, end[1]], 1 if end[0] > 480 else -1]
    water, bridges = [], []
    if river is not None:
        # sông chảy dọc, chỗ có cầu thì thẳng đứng cho khớp với mô hình cầu
        ys = sorted({a[1] for a, b in segs if a[1] == b[1] and min(a[0], b[0]) < river - 60 and max(a[0], b[0]) > river + 60})
        xs = [river + rng.randint(-14, 14) for _ in ys]
        bridges = [[x, y] for x, y in zip(xs, ys)]
        pts = [(xs[0] + rng.randint(-40, 40), -420)]
        for x, y in zip(xs, ys):
            pts += [(x, y - 50), (x, y + 50)]
        pts.append((xs[-1] + rng.randint(-40, 40), 920))
        water = [[list(a), list(b), 30.0 + 1.5 * i] for i, (a, b) in enumerate(zip(pts, pts[1:]))]
    else:
        # đầm lầy có nhiều vũng, nơi khác một ao
        for _ in range(3000 if region != 3 else 9000):
            c = (rng.randint(110, 850), rng.randint(130, 540))
            d, r = (c[0] + rng.randint(28, 62), c[1] + rng.randint(-14, 14)), rng.randint(30, 42)
            if any(dist_seg(c, a, b) < r + q + 75 for a, b, q in water):
                continue
            if min(road_dist(q, segs) for q in (c, d, ((c[0] + d[0]) / 2, (c[1] + d[1]) / 2))) > r + 52 and math.dist(c, gate[0]) > 170 and not (c[0] < 260 and c[1] > 480):
                water.append([list(c), list(d), float(r)])
                if len(water) == (3 if region == 3 else 1):
                    break

    def wet(p):
        return min([dist_seg(p, a, b) - r for a, b, r in water] or [1e9])

    entries = []
    for q in paths:
        a = q[0]
        entries.append((max(34, min(926, a[0])), max(84, min(520, a[1]))))
    cand = []
    for x in range(95, 871, 7):
        for y in range(92, 566, 7):
            p = (x, y)
            if (x < 290 and y > 520) or (x > 800 and y < 110) or (x < 300 and y < 100):
                continue
            d = road_dist(p, segs)
            if not 63 <= d <= 92 or wet(p) < 50 or region == 4 and math.dist(p, PEAK) < 135 or math.dist(p, gate[0]) < 112 or any(math.dist(p, e) < 82 for e in entries):
                continue
            cand.append(p)
    marks = []
    for a, b in segs:
        n = max(1, int(math.dist(a, b) / 18))
        marks += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    marks = [m for m in marks if 0 < m[0] < 960 and 40 < m[1] < 620]
    load = {m: 0 for m in marks}
    slots = []
    want = opt["slots"]
    while len(slots) < want:
        best, top = None, -1e9
        for p in cand:
            if any(math.dist(p, s) < 88 for s in slots):
                continue
            near = [m for m in marks if math.dist(p, m) < 130]
            v = sum(1.0 / (1 + load[m]) for m in near) + rng.random() * 2.5
            if v > top:
                best, top = p, v
        if best is None:
            break
        slots.append(best)
        for m in marks:
            if math.dist(best, m) < 130:
                load[m] += 1
    ford = None
    if "flood" in opt:
        # chỗ lội: giữa đoạn thẳng dài nhất chỉ mình ngả đó đi qua
        lane = opt["flood"][0]
        rest = segs_of([q for i, q in enumerate(paths) if i != lane])
        own = [(a, b) for a, b in zip(paths[lane], paths[lane][1:]) if road_dist(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), rest) > 90]
        a, b = max(own, key=lambda q: math.dist(*q))
        half = min(65 / math.dist(a, b), 0.35)
        ford = [[round(a[i] + (b[i] - a[i]) * (0.5 + s * half)) for i in (0, 1)] for s in (-1, 1)]
    # tướng đứng trên ngả chính, hơi quá nửa đường
    q, total = paths[0], 0
    lens = [math.dist(a, b) for a, b in zip(q, q[1:])]
    goal = sum(lens) * 0.55
    hero = q[0]
    for (a, b), l in zip(zip(q, q[1:]), lens):
        if total + l >= goal:
            k = (goal - total) / l
            hero = (round(a[0] + (b[0] - a[0]) * k), round(a[1] + (b[1] - a[1]) * k))
            break
        total += l
    gold = 280 + 11 * glob_no if glob_no < 10 else (380 + 12 * (glob_no - 9) if glob_no < 20 else 500 + 4 * (glob_no - 19))
    lv = {"id": f"v{region + 1}_{num:02d}", "name": name, "desc": desc, "paths": paths, "slots": slots, "hero": hero, "water": water,
          "gate": gate, "bridges": bridges, "gold": int(round(gold * opt.get("gold", 1.0) / 10) * 10),
          "waves": waves(rng, opt["waves"], glob_no, len(paths), "night" in opt, region)}
    if ford:
        lane, to, wet_name, dry_name = opt["flood"]
        lv["ford"] = ford
        lv["flood"] = {"lane": lane, "to": to, "waves": [w for w in range(3, opt["waves"] + 1) if w % 4 in (3, 0)], "name": wet_name, "alt": dry_name}
    if "erupt" in opt:
        lv["erupt"] = {"every": opt["erupt"][0], "n": opt["erupt"][1], "warn": 2.6, "r": 52, "dmg": [70, 9], "ally": 38}
    if "gold" in opt:
        lv["poor"] = 1
    if "fog" in opt:
        lv["fog"] = 1
    if "night" in opt:
        lv["night"] = 1
        if "storm" in opt:
            lv["storm"] = 1
        lv["graves"] = {"at": graves(opt["night"], paths, segs, slots, wet, gate[0], bridges, region),
                        "waves": [w for w in range(3, opt["waves"] - 1) if w % 3 == 0] + [opt["waves"]], "who": RISE[region]}
    for k in ("gap", "lives", "towers"):
        if k in opt:
            lv[k] = opt[k]
    return lv, cand


# Mỗi mồ mở ra thì mấy con này chui lên, theo vùng.
RISE = [["goblin"] * 2, ["goblin"] * 3, ["goblin", "goblin", "orc"], ["goblin", "drowned", "goblin"], ["goblin", "orc", "goblin"], ["corpse", "goblin", "corpse"]]


def graves(n, paths, segs, slots, wet, gate, bridges, region):
    """Chỗ mồ hoang: sát mép đường, từ 22% tới 58% quãng đường tới thành, cách xa nhau, chia đều các ngả, không đè ô tháp."""
    lanes = []
    for q in paths:
        total = sum(math.dist(a, b) for a, b in zip(q, q[1:]))
        run, spots = 0, []
        for a, b in zip(q, q[1:]):
            l = math.dist(a, b)
            for i in range(int(l // 8)):
                u = (run + i * 8) / total
                x, y = a[0] + (b[0] - a[0]) * i * 8 / l, a[1] + (b[1] - a[1]) * i * 8 / l
                for s in (-1, 1):
                    p = (round(x - (b[1] - a[1]) / l * 53 * s), round(y + (b[0] - a[0]) / l * 53 * s))
                    if not (0.22 < u < 0.58 and 60 < p[0] < 900 and 90 < p[1] < 560):
                        continue
                    if not 50 <= road_dist(p, segs) <= 56 or wet(p) < 26 or math.dist(p, gate) < 170 or min(math.dist(p, t) for t in slots) < 54:
                        continue
                    if any(abs(p[0] - t[0]) < 46 and -96 < p[1] - t[1] < 0 for t in slots):   # nằm sau lưng trụ thì không thấy
                        continue
                    if any(abs(p[0] - c[0]) < 90 and abs(p[1] - c[1]) < 80 for c in bridges) or region == 4 and math.dist(p, PEAK) < 135:
                        continue
                    spots.append((abs(u - 0.42), p))
            run += l
        lanes.append([p for _, p in sorted(spots)])
    out = []
    for far in (190, 140, 100, 70):
        for k in range(n * len(lanes)):
            if len(out) < n:
                p = next((p for p in lanes[k % len(lanes)] if all(math.dist(p, t) > far for t in out)), None)
                if p:
                    out.append(p)
    return out


# ---------------------------------------------------------------- đợt quái

HP = {"goblin": 22, "wolf": 32, "orc": 120, "bat": 28, "shaman": 60, "assassin": 80, "shield": 240, "necro": 200, "ogre": 640,
      "drowned": 110, "imp": 75, "digger": 110, "witch": 230, "warder": 420, "yeti": 480, "corpse": 150, "wisp": 75, "bull": 300}
GAP = {"goblin": 0.65, "wolf": 0.6, "orc": 1.4, "bat": 0.85, "shaman": 1.5, "assassin": 1.0, "shield": 1.6, "necro": 4.5, "ogre": 6.0,
       "drowned": 1.2, "imp": 0.95, "digger": 1.2, "witch": 5.0, "warder": 4.0, "yeti": 3.2, "corpse": 1.2, "wisp": 1.0, "bull": 2.6}
FIRST = {"goblin": 0, "wolf": 1, "orc": 2, "bat": 3, "ogre": 4, "shaman": 5, "assassin": 10, "shield": 12, "necro": 14,
         "drowned": 30, "imp": 35, "digger": 15, "witch": 20, "warder": 22, "yeti": 24, "corpse": 40, "wisp": 41, "bull": 43}
CAP = {"goblin": 26, "wolf": 22, "orc": 16, "bat": 18, "shaman": 9, "assassin": 16, "shield": 12, "necro": 5, "ogre": 5,
       "drowned": 18, "imp": 18, "digger": 10, "witch": 4, "warder": 4, "yeti": 6, "corpse": 16, "wisp": 16, "bull": 8}
MIX = [["goblin"], ["goblin", "wolf"], ["orc", "goblin"], ["bat", "wolf"], ["shaman", "orc"], ["wolf", "goblin", "bat"], ["assassin", "goblin"],
       ["shield", "shaman"], ["necro", "orc"], ["ogre", "goblin"], ["shield", "bat"], ["assassin", "wolf"], ["orc", "shaman", "bat"], ["ogre", "assassin"], ["necro", "shield"],
       ["digger", "goblin"], ["digger", "bat"], ["witch", "orc"], ["witch", "wolf", "digger"], ["warder", "assassin"], ["warder", "shaman", "orc"], ["yeti", "wolf"], ["yeti", "witch"]]
# đợt cuối của vùng núi tuyết thay nhau dùng quái mới
LAST = [["ogre", "witch", "assassin"], ["ogre", "warder", "assassin"], ["yeti", "warder", "digger"], ["yeti", "witch", "shield"]]

# đầm lầy và núi lửa: quái băng tuyết ở lại vùng tuyết, quái của vùng ra thường xuyên
AWAY = {"witch", "warder", "yeti"}
HOME = {3: [["drowned", "goblin"], ["drowned", "wolf"], ["drowned", "bat"], ["shield", "drowned"], ["necro", "drowned"], ["digger", "drowned"], ["ogre", "drowned"]],
        4: [["imp", "goblin"], ["imp", "orc"], ["imp", "bat"], ["shield", "imp"], ["necro", "imp"], ["digger", "imp"], ["ogre", "imp", "wolf"]],
        5: [["corpse", "goblin"], ["corpse", "shaman"], ["wisp", "corpse"], ["wisp", "bat"], ["wisp", "assassin"], ["bull", "corpse"], ["bull", "wisp"], ["bull", "wolf"], ["shield", "wisp"], ["necro", "corpse"], ["ogre", "wisp"]]}
HOME_LAST = {3: [["ogre", "drowned", "assassin"], ["ogre", "shield", "drowned"]], 4: [["ogre", "imp", "assassin"], ["ogre", "shield", "imp"]],
             5: [["ogre", "wisp", "corpse"], ["bull", "shield", "corpse"]]}


# Dơi chỉ ra ban đêm. Màn ngày bốc trúng dơi thì quái của vùng đó thế chỗ, không thì sói, yêu tinh.
DAY = {3: ["drowned"], 4: ["imp"], 5: ["wisp", "corpse"]}


def by_day(mix, no, region):
    who = next(k for k in DAY.get(region, []) + ["wolf", "goblin", "orc"] if k not in mix and FIRST[k] <= no)
    return [who if k == "bat" else k for k in mix]


def swarm(groups, budget, u, n_paths, rng):
    """Thêm một đàn dơi vào đợt của màn đêm."""
    c = max(4, min(CAP["bat"] - 4, round(budget * 0.25 / HP["bat"])))
    g = {"t": "bat", "n": c, "i": round(GAP["bat"] * (1.15 - 0.25 * u), 2), "d": rng.choice([4.0, 6.0, 8.0])}
    if n_paths > 1:
        g["p"] = -1 if u > 0.6 else rng.randrange(n_paths)
    groups.append({k: v for k, v in g.items() if k != "p" or v})


def waves(rng, n, no, n_paths, night, region):
    dark = random.Random(f"doi {no}")   # đàn dơi bốc số riêng, kẻo các đợt sẵn có bị xáo hết
    new = [k for k, v in FIRST.items() if v == no]
    pool = [m for m in MIX if all(FIRST[k] <= no for k in m)]
    if region in HOME:
        pool = [m for m in pool if len(m) > 1 and not AWAY & set(m)] + [m for m in HOME[region] if all(FIRST[k] <= no for k in m)]
    first, last = 150 + 7 * no, 620 + 125 * no
    out, prev = [], None
    for w in range(n):
        u = w / (n - 1)
        budget = first * (last / first) ** (u ** 0.85)
        if w == 0:
            mix = ["goblin"]
        elif new and w == 1:
            mix = new + ["goblin"] if new != ["goblin"] else ["goblin"]
        else:
            cost = [m for m in pool if m != prev and all(HP[k] * 1.5 < budget for k in m)] or [["goblin"]]
            # càng về cuối càng hay ra quái khó
            hard = [sum(FIRST[k] for k in m) / len(m) + 1 for m in cost]
            mix = rng.choices(cost, [h ** (0.2 + 1.2 * u) for h in hard])[0]
        if w == n - 1 and no >= 4:
            mix = ["ogre", "shield" if no >= 12 else "orc", "goblin" if no < 15 else "assassin"]
            tuyet = [m for m in LAST if all(FIRST[k] <= no for k in m)]
            if tuyet:
                mix = tuyet[no % len(tuyet)]
            if region in HOME_LAST:
                mix = HOME_LAST[region][no % 2]
        prev = mix
        if not night and "bat" in mix:
            mix = by_day(mix, no, region)
        share = [1.0, 0.7, 0.55][:len(mix)]
        groups = []
        for j, k in enumerate(mix):
            c = max(1, min(CAP[k], round(budget * share[j] / sum(share) / HP[k])))
            if k == "goblin" and c < 5:
                c = 5
            g = {"t": k, "n": c, "i": round(GAP[k] * rng.uniform(0.85, 1.15) * (1.15 - 0.25 * u), 2), "d": [0.0, 3.0, 7.0][j] + (rng.choice([0, 1.0, 2.0]) if j else 0)}
            if n_paths > 1:
                full = list(range(n_paths))
                if w == 0:
                    p = 0
                elif w == 1 and j == 0:
                    p = 1
                elif u > 0.6 and rng.random() < 0.6:
                    p = -1
                else:
                    p = sorted(rng.sample(full, min(n_paths, rng.choice([1, 2]))))
                    p = p[0] if len(p) == 1 else p
                if p:
                    g["p"] = p
            groups.append(g)
        # đêm: cứ cách một đợt lại có dơi, kể cả đợt cuối
        if night and w > 1 and (n - 1 - w) % 2 == 0 and "bat" not in mix:
            swarm(groups, budget, u, n_paths, dark)
        out.append(groups)
    return out


# ---------------------------------------------------------------- kiểm tra và ghi

def check(lv):
    err = []
    segs = segs_of(lv["paths"])
    if len(segs) > 40:
        err.append(f"{len(segs)} đoạn đường > 40")
    if len(lv["water"]) > 8:
        err.append("quá 8 đoạn nước")
    s = lv["slots"]
    if len(s) > 20 or len(s) < 8:
        err.append(f"{len(s)} ô tháp")
    if sum(math.dist(a, b) for a, b in zip(lv["paths"][0], lv["paths"][0][1:])) < 850:
        err.append("ngả chính quá ngắn")
    for a, b, r in lv["water"]:
        if not lv["bridges"] and road_dist(a, segs) < r + 40:
            err.append("nước tràn lên đường")
    if "graves" in lv and len(lv["graves"]["at"]) < 2:
        err.append(f"chỉ đặt được {len(lv['graves']['at'])} mồ")
    if lv["id"][1] == "5" and road_dist(PEAK, segs) < 125:
        err.append("đường chạy vào chân núi lửa")
    if any(w["t"] == "bat" for x in lv["waves"] for w in x) != ("night" in lv):
        err.append("dơi phải ra ban đêm, và chỉ ban đêm")
    if len({w["t"] for x in lv["waves"] for w in x} & {"bat"}) and "towers" in lv and not {"archer", "mage"} & set(lv["towers"]):
        err.append("có dơi mà không có tháp bắn được")
    return err


def picture(levels, path):
    from PIL import Image, ImageDraw
    w, h = 320, 214
    im = Image.new("RGB", (w * 5, (h + 16) * ((len(levels) + 4) // 5)), "#222")
    for i, lv in enumerate(levels):
        t = Image.new("RGB", (960, 640), ["#7d8547", "#5b7146", "#dfe6f0", "#5a6a48", "#4a3a38", "#35503f"][int(lv["id"][1]) - 1])
        d = ImageDraw.Draw(t)
        for a, b, r in lv["water"]:
            d.line([tuple(a), tuple(b)], fill="#4a90a0", width=int(r * 2))
            for q in (a, b):
                d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill="#4a90a0")
        for q in lv["paths"]:
            d.line(q, fill="#c49a62", width=72, joint="curve")
        for b in lv["bridges"]:
            d.rectangle([b[0] - 54, b[1] - 40, b[0] + 54, b[1] + 40], fill="#7a4a20")
        for s in lv["slots"]:
            d.ellipse([s[0] - 27, s[1] - 27, s[0] + 27, s[1] + 27], fill="#444", outline="#fff")
        for x, y in lv.get("graves", {"at": []})["at"]:
            d.rectangle([x - 14, y - 14, x + 14, y + 14], fill="#7f3", outline="#000")
        x, y = lv["gate"][0]
        d.rectangle([x - 30, y - 30, x + 30, y + 30], fill="#b22")
        x, y = lv["hero"]
        d.ellipse([x - 14, y - 14, x + 14, y + 14], fill="#2a6")
        for q in ([lv["ford"]] if "ford" in lv else []):
            d.line([tuple(q[0]), tuple(q[1])], fill="#2f6a80", width=60)
        im.paste(t.resize((w - 6, h - 4)), ((i % 5) * w, (i // 5) * (h + 16) + 14))
        ImageDraw.Draw(im).text(((i % 5) * w + 4, (i // 5) * (h + 16)), f"{lv['id']} {len(lv['paths'])} nga {len(lv['slots'])} o {len(lv['waves'])} dot", fill="#fff")
    im.save(path)


def main():
    hp = json.loads(HP_FILE.read_text(encoding="utf-8")) if HP_FILE.exists() else {}
    if "--hp" in sys.argv:
        # nhận kết quả của tune_levels.gd
        for f in sys.argv[sys.argv.index("--hp") + 1:]:
            for line in pathlib.Path(f).read_text(encoding="utf-8", errors="replace").splitlines():
                if line.startswith("HP "):
                    hp[line.split()[1]] = float(line.split()[2])
        HP_FILE.write_text(json.dumps(dict(sorted(hp.items())), indent=1) + "\n", encoding="utf-8", newline="\n")
    levels, bad, no = [], 0, 0
    for r, rows in enumerate(LEVELS):
        for n, row in enumerate(rows, 1):
            if isinstance(row, dict):
                levels.append({"id": f"v{r + 1}_{row.get('id', n):02d}", "region": r, "made": row["made"]})
            else:
                lv, _ = build(*row, r, row[3].get("id", n), no)
                lv["region"] = r
                # bot xây tháp giỏi hơn người mới, nên các màn đầu có trần để không quá sức
                lv["hp"] = min(hp.get(lv["id"], round(0.8 + 0.02 * no, 2)), round(1.3 + 0.07 * no, 2))
                for e in check(lv):
                    print(lv["id"], e)
                    bad += 1
                levels.append(lv)
            no += 1
    OUT.parent.mkdir(exist_ok=True)
    rows = ",\n".join(json.dumps(x, ensure_ascii=False, separators=(",", ":")) for x in levels)
    OUT.write_text('{"regions":' + json.dumps(REGIONS, ensure_ascii=False) + ',\n"levels":[\n' + rows + "\n]}\n", encoding="utf-8", newline="\n")
    print(f"Đã ghi {len(levels)} màn vào {OUT}, {bad} lỗi")
    if "--anh" in sys.argv:
        picture([x for x in levels if "paths" in x], sys.argv[sys.argv.index("--anh") + 1])
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
