"""Vẽ hai tấm chất liệu cho giao diện: giấy dó (ui/paper.png) và vân gỗ khắc (ui/wood.png).
Cả hai lặp liền mép và để màu gần trắng: màu thật do scripts/woodcut.gd nhân vào.
Chạy ở thư mục gốc: python tools/make_ui.py
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

rng = np.random.default_rng(12)


def noise(h, w, sx, sy):
    """Nhiễu mềm lặp liền mép, hạt to cỡ sx × sy điểm ảnh, trung bình 0, lệch chuẩn 1."""
    f = np.fft.fft2(rng.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None] * sy
    fx = np.fft.fftfreq(w)[None, :] * sx
    n = np.fft.ifft2(f * np.exp(-(fx**2 + fy**2) * 6.0)).real
    return (n - n.mean()) / n.std()


def strands(size, count, length, width, bend):
    """Sợi vỏ dó: nét cong mảnh, vẽ lặp qua mép."""
    k = 2
    im = Image.new("L", (size * k, size * k), 0)
    d = ImageDraw.Draw(im)
    for _ in range(count):
        p = rng.random(2) * size
        a = rng.random() * 6.283
        turn = rng.normal(0, bend)
        pts = [p.copy()]
        for _ in range(int(rng.uniform(0.4, 1.0) * length / 4)):
            a += turn + rng.normal(0, 0.10)
            p = p + 4 * np.array([np.cos(a), np.sin(a)])
            pts.append(p.copy())
        ink = int(rng.uniform(70, 255))
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                d.line([((q[0] + ox) * k, (q[1] + oy) * k) for q in pts], fill=ink, width=width)
    return np.asarray(im.resize((size, size), Image.LANCZOS)) / 255.0


def paper(size=768):
    v = 0.945 + 0.018 * noise(size, size, 130, 130) + 0.010 * noise(size, size, 26, 26) + 0.012 * noise(size, size, 2.2, 2.2)
    v += 0.008 * np.sin(np.arange(size) * 2 * np.pi * 96 / size)[None, :]            # vết liềm seo giấy
    v -= 0.105 * strands(size, 210, 90, 2, 0.05)
    v += 0.050 * strands(size, 240, 70, 2, 0.06)
    v -= 0.16 * strands(size, 60, 14, 3, 0.2)                                         # mẩu vỏ dó sót lại
    r = v + 0.004
    b = v - 0.012 - 0.012 * noise(size, size, 90, 90)
    img = np.stack([r, v, b], -1)
    spark = (rng.random((size, size)) > 0.9982).astype(float)                         # vụn điệp lấp lánh
    spark = np.asarray(Image.fromarray((spark * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(0.7))) / 255.0
    img += spark[..., None] * 0.35
    Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).save("ui/paper.png", optimize=True)


def wood(w=1024, h=512):
    """Vân gỗ kiểu ván khắc: rãnh mảnh chạy dọc thớ, lượn quanh mắt gỗ."""
    y, x = np.mgrid[0:h, 0:w].astype(float)
    lane = y / h * 34 + 0.55 * noise(h, w, 420, 60) + 0.10 * noise(h, w, 160, 14)
    for _ in range(5):
        cx, cy, s = rng.random() * w, rng.random() * h, rng.uniform(16, 30)
        dx = (x - cx + w / 2) % w - w / 2
        dy = (y - cy + h / 2) % h - h / 2
        lane -= np.sign(dy) * 1.5 * np.exp(-((dx / (s * 3.4)) ** 2 + (dy / s) ** 2)) * (1 - np.exp(-(dy / 5.0) ** 2))
    f = lane - np.floor(lane)
    thick = np.clip(0.13 + 0.07 * noise(h, w, 240, 9), 0.02, 0.32)                    # rãnh lúc đậm lúc đứt
    cut = np.clip((thick - np.abs(f - 0.5)) / 0.05, 0, 1)
    tone = (np.sin(np.floor(lane) * 12.9898) * 43758.5453) % 1.0                      # mỗi thớ một sắc
    v = 0.90 + 0.07 * (tone - 0.5) + 0.02 * noise(h, w, 260, 5) + 0.012 * noise(h, w, 3, 2) - 0.27 * cut
    img = np.stack([v, v - 0.02 * cut, v - 0.05 * cut], -1)
    Image.fromarray((np.clip(img, 0, 1) * 255).astype("uint8")).save("ui/wood.png", optimize=True)


paper()
wood()
