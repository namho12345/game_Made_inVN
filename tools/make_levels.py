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
]

# (tên, mô tả, kiểu đường, tuỳ chọn). "made": k = bản đồ vẽ tay thứ k trong scripts/levels.gd
# Tuỳ chọn: flip lật ngang · seed đổi nếu dáng chưa đẹp · night đêm · gap giây nghỉ giữa hai đợt · lives số mạng · gold hệ số vàng · towers tháp được dùng
A, B, M, S = "archer", "barracks", "mage", "artillery"
LEVELS = [
    [
        ("Đầu Làng", "Một con đường đất chạy quanh ruộng lúa.", "ran", {"towers": [A, B], "waves": 5, "slots": 9}),
        ("Bờ Ruộng", "Đường làng uốn theo bờ ruộng, sói bắt đầu kéo tới.", "chu_s", {"towers": [A, B], "waves": 6, "slots": 10, "flip": 1}),
        ("Ngã Ba Đình", "Hai lối nhập một ở ngã ba đầu đình.", "chu_y", {"towers": [A, B, M], "waves": 6, "slots": 11}),
        ("Ao Sen", "Giặc từ trên đồi tràn xuống, vòng qua ao sen.", "tren_xuong", {"towers": [A, B, M], "waves": 7, "slots": 11}),
        ("Đồi Rơm", "Đường rẽ đôi ôm lấy đồi rơm rồi nhập lại.", "kim_cuong", {"waves": 7, "slots": 12}),
        ("Dốc Bậc Thang", "Đường tụt từng bậc theo ruộng lúa.", "bac_thang", {"waves": 8, "slots": 12, "flip": 1}),
        ("Xóm Trên", "Hai con dốc phía bắc đổ xuống cùng lúc.", "bac_tran", {"waves": 8, "slots": 12}),
        ("Canh Đêm", "Giặc lợi dụng đêm tối để tập kích.", "vong_cung", {"waves": 8, "slots": 12, "night": 1}),
        ("Đường Về Thành", "Giặc kẹp từ hai phía dồn vào cổng nam.", "gong_kim", {"waves": 9, "slots": 13}),
        {"made": 0},
    ],
    [
        ("Bìa Rừng", "Hai lối mòn chạy song song bên bìa rừng.", "song_hanh", {"waves": 8, "slots": 12}),
        ("Suối Cạn", "Con đường ngoằn ngoèo từ khe suối phía nam đi lên.", "nam_len", {"waves": 8, "slots": 12}),
        ("Cầu Tre", "Sông chắn ngang, giặc chỉ qua được hai cây cầu.", "hai_cau", {"waves": 9, "slots": 13}),
        ("Lối Mòn", "Thích khách men theo đường rừng, tới rất nhanh.", "ran", {"waves": 9, "slots": 11, "flip": 1, "gap": 9}),
        ("Ba Nhịp Cầu", "Một con đường ba lần vượt sông.", "ba_cau", {"waves": 9, "slots": 13}),
        ("Rừng Đêm", "Ba hướng dồn về giữa rừng, tối như mực.", "chu_thap", {"waves": 9, "slots": 13, "night": 1}),
        ("Bến Vắng", "Bến sông vắng người, kho vàng cũng cạn.", "hai_cau", {"waves": 9, "slots": 13, "flip": 1, "gold": 0.6, "seed": 5}),
        ("Khúc Quanh", "Đường vòng một cung lớn, giữa chừng có lối tắt.", "vong_cung", {"waves": 10, "slots": 13, "seed": 3}),
        ("Đường Thợ Săn", "Không có Máy Bắn Đá, phải trông vào nỏ và phép.", "ba_hang", {"waves": 10, "slots": 14, "towers": [A, B, M]}),
        {"made": 1},
    ],
    [
        ("Chân Núi", "Giặc từ hai đèo cao đổ xuống chân núi.", "bac_tran", {"waves": 10, "slots": 13, "flip": 1, "seed": 2}),
        ("Rừng Thông", "Hai lối nhập một giữa rừng thông.", "chu_y", {"waves": 10, "slots": 13, "flip": 1, "seed": 4}),
        ("Hồ Băng", "Đường ôm quanh hồ băng, quái giáp dày kéo tới.", "kim_cuong", {"waves": 10, "slots": 13, "flip": 1, "seed": 6}),
        ("Đèo Gió", "Giặc kéo tới dồn dập, gần như không kịp nghỉ.", "tren_xuong", {"waves": 11, "slots": 13, "flip": 1, "gap": 8, "seed": 2}),
        ("Gọng Kìm Tuyết", "Ba mũi giặc cùng chụm vào cổng nam.", "gong_kim", {"waves": 11, "slots": 14, "flip": 1, "seed": 7}),
        ("Đêm Trắng", "Đêm trên núi, ba lối chạy song song.", "ba_hang", {"waves": 11, "slots": 14, "flip": 1, "night": 1, "seed": 3}),
        ("Sườn Dốc", "Thành sắp vỡ: chỉ còn 8 mạng để giữ.", "bac_thang", {"waves": 11, "slots": 14, "lives": 8, "seed": 5}),
        ("Khe Lạnh", "Pha lê đóng băng, không dựng được Tháp Pha Lê.", "chu_thap", {"waves": 12, "slots": 14, "flip": 1, "towers": [A, B, S], "seed": 4}),
        ("Cửa Đèo", "Trận cuối trước đỉnh núi, trời đã tối.", "nam_len", {"waves": 12, "slots": 14, "flip": 1, "night": 1, "seed": 6}),
        {"made": 2},
    ],
    [
        {"made": 3},
    ],
    [
        {"made": 4},
    ],
]


# ---------------------------------------------------------------- hình học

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
        for _ in range(3000):
            c = (rng.randint(110, 850), rng.randint(130, 540))
            d, r = (c[0] + rng.randint(28, 62), c[1] + rng.randint(-14, 14)), rng.randint(30, 42)
            if min(road_dist(q, segs) for q in (c, d, ((c[0] + d[0]) / 2, (c[1] + d[1]) / 2))) > r + 52 and math.dist(c, gate[0]) > 170 and not (c[0] < 260 and c[1] > 480):
                water = [[list(c), list(d), float(r)]]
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
            if not 63 <= d <= 92 or wet(p) < 50 or math.dist(p, gate[0]) < 112 or any(math.dist(p, e) < 82 for e in entries):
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
          "waves": waves(rng, opt["waves"], glob_no, len(paths), opt.get("towers"))}
    if "gold" in opt:
        lv["poor"] = 1
    for k in ("night", "gap", "lives", "towers"):
        if k in opt:
            lv[k] = opt[k]
    return lv, cand


# ---------------------------------------------------------------- đợt quái

HP = {"goblin": 22, "wolf": 32, "orc": 120, "bat": 28, "shaman": 60, "assassin": 80, "shield": 240, "necro": 200, "ogre": 640}
GAP = {"goblin": 0.65, "wolf": 0.6, "orc": 1.4, "bat": 0.85, "shaman": 1.5, "assassin": 1.0, "shield": 1.6, "necro": 4.5, "ogre": 6.0}
FIRST = {"goblin": 0, "wolf": 1, "orc": 2, "bat": 3, "ogre": 4, "shaman": 5, "assassin": 10, "shield": 12, "necro": 14}
CAP = {"goblin": 26, "wolf": 22, "orc": 16, "bat": 18, "shaman": 9, "assassin": 16, "shield": 12, "necro": 5, "ogre": 5}
MIX = [["goblin"], ["goblin", "wolf"], ["orc", "goblin"], ["bat", "wolf"], ["shaman", "orc"], ["wolf", "goblin", "bat"], ["assassin", "goblin"],
       ["shield", "shaman"], ["necro", "orc"], ["ogre", "goblin"], ["shield", "bat"], ["assassin", "wolf"], ["orc", "shaman", "bat"], ["ogre", "assassin"], ["necro", "shield"]]


def waves(rng, n, no, n_paths, towers):
    new = [k for k, v in FIRST.items() if v == no]
    pool = [m for m in MIX if all(FIRST[k] <= no for k in m)]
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
        prev = mix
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
    if len({w["t"] for x in lv["waves"] for w in x} & {"bat"}) and "towers" in lv and not {"archer", "mage"} & set(lv["towers"]):
        err.append("có dơi mà không có tháp bắn được")
    return err


def picture(levels, path):
    from PIL import Image, ImageDraw
    w, h = 320, 214
    im = Image.new("RGB", (w * 5, (h + 16) * ((len(levels) + 4) // 5)), "#222")
    for i, lv in enumerate(levels):
        t = Image.new("RGB", (960, 640), ["#7d8547", "#5b7146", "#dfe6f0"][int(lv["id"][1]) - 1])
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
        x, y = lv["gate"][0]
        d.rectangle([x - 30, y - 30, x + 30, y + 30], fill="#b22")
        x, y = lv["hero"]
        d.ellipse([x - 14, y - 14, x + 14, y + 14], fill="#2a6")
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
                levels.append({"id": f"v{r + 1}_{n:02d}", "region": r, "made": row["made"]})
            else:
                lv, _ = build(*row, r, n, no)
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
