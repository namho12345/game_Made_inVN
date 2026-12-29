"""Tổng hợp tiếng nước (Cọn Nước): audio/sfx/splash_0..2.ogg. Cần numpy, scipy, ffmpeg.

    python tools/make_splash.py
"""
import pathlib
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "audio" / "sfx"


def splash(seed):
    rng = np.random.default_rng(seed)
    n = int(0.75 * RATE)
    t = np.arange(n) / RATE
    noise = rng.normal(size=n)
    # nước ập xuống: nhiễu trầm rồi loãng dần thành bụi nước bổng
    low = sosfilt(butter(2, [260, 1300], "band", fs=RATE, output="sos"), noise) * np.exp(-t / 0.10) * np.minimum(1, t / 0.012)
    high = sosfilt(butter(2, [1800, 7500], "band", fs=RATE, output="sos"), noise) * np.exp(-t / 0.19) * np.minimum(1, t / 0.03) * 0.55
    # giọt rơi, bong bóng: âm ngắn vuốt cao dần
    drops = np.zeros(n)
    for _ in range(26):
        at = 0.04 + rng.random() ** 1.4 * 0.5
        f0, d = rng.uniform(420, 1500), rng.uniform(0.018, 0.05)
        u = np.clip(t - at, 0, None)
        drops += (t > at) * np.sin(2 * np.pi * (f0 * u + f0 * rng.uniform(3, 9) * u * u)) * np.exp(-u / d) * rng.uniform(0.03, 0.10)
    x = low * 1.3 + high + drops
    x *= np.minimum(1, (n - np.arange(n)) / (0.06 * RATE))
    return x / np.abs(x).max() * 0.7


for i in range(3):
    data = splash(11 + i).astype(np.float32).tobytes()
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(OUT / f"splash_{i}.ogg")], input=data, check=True)
print("ok")
