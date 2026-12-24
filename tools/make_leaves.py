"""Vẽ tấm lá dùng chung cho cây cỏ: textures/leaves.png (4x2 ô, mỗi ô 512).
Hàng trên: lá to, lá nhỏ, cành thông, cành tre. Hàng dưới: cỏ, tàu cau, tàu chuối, khóm lúa.
Gốc cành nằm giữa mép dưới của ô. Màu gần trắng để nhân với màu đỉnh trong shaders/leaf.gdshader.
Chạy: python tools/make_leaves.py"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELL = 512
SS = 3          # vẽ to gấp 3 rồi thu lại cho mượt mép
N = CELL * SS
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "textures", "leaves.png")


def tone(l, warm=0.0):
    """Độ sáng 0..1, warm > 0 ngả vàng, < 0 ngả lam."""
    r, g, b = l * (1 + 0.16 * warm), l, l * (1 - 0.42 * warm)
    return tuple(int(max(0, min(1, q)) * 255) for q in (r, g, b)) + (255,)


class Cell:
    def __init__(self, seed):
        self.im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)
        self.r = random.Random(seed)

    def leaf(self, x, y, a, l, w, lum, warm=0.0, bend=0.0, fat=0.45, rib=True, steps=12):
        """Một lá từ gốc (x, y), hướng a (0 = lên trên), dài l, nửa rộng w; toạ độ 0..1, y xuống dưới."""
        mid, L, R = [], [], []
        px, py, ang = x, y, a
        for i in range(steps + 1):
            t = i / steps
            ww = w * (math.sin(math.pi * t ** (math.log(0.5) / math.log(fat))) ** 0.85 if 0 < t < 1 else 0)
            nx, ny = math.cos(ang), math.sin(ang)
            mid.append((px * N, py * N))
            L.append(((px - nx * ww) * N, (py - ny * ww) * N))
            R.append(((px + nx * ww) * N, (py + ny * ww) * N))
            px += math.sin(ang) * l / steps
            py -= math.cos(ang) * l / steps
            ang += bend / steps
        lit = 1 if math.cos(a - 0.7) > 0 else -1      # nửa lá quay về phía nắng sáng hơn
        self.d.polygon(L + mid[::-1], fill=tone(lum * (1.0 if lit > 0 else 0.84), warm))
        self.d.polygon(R + mid[::-1], fill=tone(lum * (0.84 if lit > 0 else 1.0), warm))
        if rib:
            self.d.line(mid[:-1], fill=tone(min(1, lum * 1.16), warm + 0.2), width=max(2, int(w * N * 0.10)))

    def stem(self, pts, w, lum=0.42, warm=0.9):
        self.d.line([(p[0] * N, p[1] * N) for p in pts], fill=tone(lum, warm), width=max(2, int(w * N)), joint="curve")

    def done(self):
        return self.im.resize((CELL, CELL), Image.LANCZOS)


def spray(c, n, size, wide, spread):
    """Chùm lá xoè từ giữa ra: lá sau tối, lá trước sáng."""
    r = c.r
    for i in range(9):
        a = -2.2 + i * 0.55 + r.uniform(-0.1, 0.1)
        c.stem([(0.5, 0.98), (0.5 + math.sin(a) * 0.12, 0.62 - math.cos(a) * 0.06), (0.5 + math.sin(a) * 0.36, 0.52 - math.cos(a) * 0.36)], 0.010)
    for i in range(n):
        t = i / n
        a = i * 2.39996 + r.uniform(-0.25, 0.25)
        q = math.sqrt(r.random()) * spread
        if i % 3 == 0:
            q = spread * r.uniform(0.82, 1.0)      # mép ngoài lởm chởm lá
        x, y = 0.5 + math.sin(a) * q, 0.5 - math.cos(a) * q
        # lá chúc ra ngoài
        d = a + r.uniform(-0.75, 0.75)
        l = size * r.uniform(0.75, 1.2)
        x -= math.sin(d) * l * 0.5
        y += math.cos(d) * l * 0.5
        x = min(0.9, max(0.1, x))
        y = min(0.9, max(0.1, y))
        c.leaf(x, y, d, l, l * wide, 0.42 + 0.50 * t ** 0.8 + r.uniform(-0.07, 0.07), r.uniform(-0.15, 0.45), r.uniform(-0.5, 0.5))


def broad():
    c = Cell(1)
    spray(c, 84, 0.20, 0.24, 0.36)
    return c.done()


def small():
    c = Cell(2)
    spray(c, 240, 0.115, 0.25, 0.40)
    return c.done()


def pine():
    c = Cell(3)
    r = c.r

    def twig(x, y, a, l, need, lum):
        n = int(l * 210)
        ex, ey = x + math.sin(a) * l, y - math.cos(a) * l
        c.stem([(x, y), (ex, ey)], 0.009)
        for i in range(n):
            t = i / n
            s = -1 if i % 2 else 1
            px, py = x + math.sin(a) * l * t, y - math.cos(a) * l * t
            nl = need * (1.0 - 0.35 * t) * r.uniform(0.8, 1.15)
            c.leaf(px, py, a + s * r.uniform(0.5, 0.95), nl, 0.0052, lum * r.uniform(0.72, 1.1), r.uniform(-0.3, 0.25), -s * 0.25, rib=False, steps=4)
        c.leaf(ex, ey, a, need * 0.8, 0.006, lum, 0.2, rib=False, steps=4)

    for k in range(11, -1, -1):
        t = k / 11
        for s in (-1, 1):
            twig(0.5, 0.95 - t * 0.72, s * (1.05 - 0.35 * t), 0.44 * (1 - t) ** 0.8 + 0.06, 0.075, 0.55 + 0.3 * t)
    twig(0.5, 0.98, 0.0, 0.86, 0.075, 0.92)
    return c.done()


def bamboo():
    c = Cell(4)
    r = c.r
    for i in range(9):
        a = -1.0 + i * 0.25 + r.uniform(-0.08, 0.08)
        l = r.uniform(0.30, 0.44)
        x1, y1 = 0.5 + math.sin(a) * l, 0.95 - math.cos(a) * l * 1.05
        c.stem([(0.5, 0.98), (0.5 + math.sin(a) * l * 0.5, 0.95 - math.cos(a) * l * 0.62), (x1, y1)], 0.007, 0.62, 0.7)
        for j in range(3):
            t = 0.42 + j * 0.29
            bx, by = 0.5 + math.sin(a) * l * t, 0.95 - math.cos(a) * l * 1.05 * t
            for z in range(4):
                d = a + (z - 1.5) * 0.52 + r.uniform(-0.15, 0.15)
                c.leaf(bx, by, d, r.uniform(0.19, 0.28), 0.0165, r.uniform(0.55, 1.0), r.uniform(-0.1, 0.6), 0.5 * (1 if d > 0 else -1), 0.32)
    return c.done()


def grass():
    c = Cell(5)
    r = c.r
    n = 62
    for i in range(n):
        t = i / n
        x = 0.5 + r.gauss(0, 0.14)
        x = min(0.85, max(0.15, x))
        a = (x - 0.5) * 1.5 + r.uniform(-0.22, 0.22)
        h = r.uniform(0.42, 0.88) * (1.0 - abs(x - 0.5) * 0.9)
        c.leaf(x, 1.0, a * 0.6, h, r.uniform(0.008, 0.014), 0.46 + 0.5 * t, r.uniform(-0.2, 0.7), a * 1.1, 0.25, rib=False)
    return c.done()


def frond():
    c = Cell(6)
    r = c.r
    n = 34
    for i in range(n - 1, -1, -1):
        t = i / (n - 1)
        y = 0.88 - t * 0.68
        ln = 0.40 * math.sin(math.pi * (0.16 + 0.80 * t)) ** 0.7 + 0.03
        for s in (-1, 1):
            a = s * (1.22 - 0.72 * t) + r.uniform(-0.06, 0.06)
            c.leaf(0.5, y, a, ln * r.uniform(0.92, 1.06), 0.0125, r.uniform(0.62, 0.96) * (1.0 if s > 0 else 0.88), r.uniform(-0.1, 0.45), s * 0.35, 0.3)
    c.stem([(0.5, 1.0), (0.5, 0.18)], 0.016, 0.85, 0.9)
    return c.done()


def banana():
    c = Cell(7)
    r = c.r
    # phiến lá là nhiều dải ngang sát nhau, vài chỗ rách toác tới gần sống lá
    for s in (-1, 1):
        y = 0.94
        while y > 0.05:
            h = r.choice([0.035, 0.05, 0.075, 0.10])
            t = 1 - (y - h / 2 - 0.04) / 0.90
            w = 0.40 * math.sin(math.pi * min(0.97, max(0.04, 0.06 + 0.90 * t))) ** 0.55
            tear = r.random() < 0.5
            drop = r.uniform(-0.01, 0.02)
            for k in range(7):          # gân ngang
                y0 = y - h * k / 7
                y1 = y - h * (k + 1) / 7
                e = w * r.uniform(0.985, 1.0) - (0.025 * abs(k - 3) / 3 if tear else 0.0)
                rise = 0.10
                c.d.polygon([(0.5 * N, y0 * N + 1), ((0.5 + s * e) * N, (y0 - rise * e + drop) * N + 1), ((0.5 + s * e) * N, (y1 - rise * e + drop) * N), (0.5 * N, y1 * N)],
                            fill=tone((0.80 if s > 0 else 0.68) * r.uniform(0.9, 1.08), 0.1 + 0.25 * (e < 0.2)))
            y -= h + (r.uniform(0.006, 0.014) if tear else 0.0)
    c.stem([(0.5, 1.0), (0.5, 0.05)], 0.028, 1.0, 0.75)
    return c.done()


def rice():
    c = Cell(8)
    r = c.r
    for i in range(40):
        x = 0.5 + r.gauss(0, 0.11)
        a = (x - 0.5) * 1.6 + r.uniform(-0.2, 0.2)
        c.leaf(x, 1.0, a * 0.5, r.uniform(0.42, 0.74), 0.010, r.uniform(0.40, 0.72), 0.5, a * 1.3, 0.25, rib=False)
    for i in range(20):
        x = 0.5 + r.gauss(0, 0.10)
        a = (x - 0.5) * 1.8 + r.uniform(-0.25, 0.25)
        px, py, an = x, 1.0, a * 0.5
        turn = (1 if a > 0 else -1) * r.uniform(1.6, 2.4)
        h = r.uniform(0.66, 0.86)
        pts = []
        for k in range(26):         # thân lúa trĩu xuống ở ngọn
            t = k / 25
            pts.append((px, py))
            an += turn / 25 * (3.2 * t ** 2.4)
            px += math.sin(an) * h / 25
            py -= math.cos(an) * h / 25
        c.stem(pts, 0.005, 0.7, 0.8)
        for k in range(15, 26):
            for s in (-1, 1):
                q = pts[k]
                c.leaf(q[0], q[1], an * k / 25 + s * 0.55, 0.036, 0.0095, r.uniform(0.86, 1.0), 1.25, rib=False, steps=5)
    return c.done()


def main():
    sheet = Image.new("RGBA", (CELL * 4, CELL * 2), (0, 0, 0, 0))
    for i, f in enumerate([broad, small, pine, bamboo, grass, frond, banana, rice]):
        im = f()
        # loang màu lá ra vùng trong suốt để ảnh thu nhỏ không bị viền đen
        flat = im.copy()
        for rad in (2, 6, 18, 60):
            pm = Image.merge("RGBA", [Image.composite(ch, Image.new("L", im.size, 0), im.split()[3]) for ch in im.split()[:3]] + [im.split()[3]]).filter(ImageFilter.GaussianBlur(rad))
            a = np.asarray(pm).astype(float)
            al = a[..., 3:4] / 255.0
            rgb = np.where(al > 0.002, a[..., :3] / np.maximum(al, 0.002), 0)
            cur = np.asarray(flat).astype(float)
            hole = (cur[..., :3].sum(-1, keepdims=True) == 0) & (al > 0.002)
            cur[..., :3] = np.where(hole, np.clip(rgb, 0, 255), cur[..., :3])
            flat = Image.fromarray(cur.astype("uint8"), "RGBA")
        sheet.paste(flat, ((i % 4) * CELL, (i // 4) * CELL))
    sheet.save(OUT, optimize=True)
    print(OUT, os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
    main()
