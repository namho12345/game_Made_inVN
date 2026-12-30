"""Tạo tiếng mưa và tiếng sấm bằng tính toán (không lấy từ đâu cả):
   python tools/make_storm.py     → audio/music/rain.ogg (lặp liền mạch), audio/sfx/thunder_0..2.ogg. Cần numpy, scipy, ffmpeg."""
import os, subprocess
import numpy as np
from scipy import signal
SR = 44100
HERE = os.path.join(os.path.dirname(__file__), "..", "audio")


def band(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def low(x, hz, order=2):
    return signal.sosfilt(signal.butter(order, hz, "low", fs=SR, output="sos"), x)


def save(name, x, quality):
    raw = np.clip(x, -1, 1)
    raw = (raw * 32767).astype("<i2").tobytes()
    ch = "2" if x.ndim == 2 else "1"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", ch, "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", quality, os.path.join(HERE, name)], input=raw, check=True)


def rain(sec=14, fade=2):
    out = []
    for side in range(2):
        rng = np.random.default_rng(40 + side)
        n = (sec + fade) * SR
        x = band(rng.standard_normal(n), 500, 7000) * 0.55 + band(rng.standard_normal(n), 120, 500) * 0.5
        x *= 1 + 0.18 * low(rng.standard_normal(n), 0.8) / low(rng.standard_normal(n), 0.8).std()   # cơn gió đẩy mưa dày thưa
        drops = np.zeros(n)
        for at in rng.integers(0, n - 2000, sec * 55):   # giọt to lộp độp
            m = 900
            t = np.arange(m) / SR
            drops[at:at + m] += np.sin(2 * np.pi * rng.uniform(900, 2600) * t) * np.exp(-t * rng.uniform(180, 420)) * rng.uniform(0.2, 1.0)
        x = x / x.std() * 0.085 + drops * 0.06
        f = fade * SR
        k = np.sqrt(np.linspace(0, 1, f))
        x[:f] = x[:f] * k + x[-f:] * k[::-1]   # đuôi gối lên đầu cho liền
        out.append(x[:-f])
    save("music/rain.ogg", np.stack(out, 1), "2")


def thunder(i):
    rng = np.random.default_rng(70 + i)
    n = int(SR * 3.6)
    t = np.arange(n) / SR
    crack = band(rng.standard_normal(n), 300, 5000) * np.exp(-t * 16) * 0.8
    for at in rng.uniform(0.02, 0.35, 5):   # tiếng xé
        crack += band(rng.standard_normal(n), 700, 6000) * np.exp(-np.maximum(t - at, 0) * 38) * (t > at) * rng.uniform(0.3, 0.7)
    env = np.zeros(n)
    for at in [0.05, *rng.uniform(0.2, 1.9, 5)]:   # sấm rền từng đợt
        env += np.where(t > at, (1 - np.exp(-(t - at) * 25)) * np.exp(-(t - at) * rng.uniform(1.6, 3.2)), 0) * rng.uniform(0.5, 1.0)
    roll = low(rng.standard_normal(n), 170, 3)
    x = crack * 0.30 + roll / roll.std() * env * 0.20 + band(rng.standard_normal(n), 170, 700) * env * 0.10
    x *= np.minimum(1, (t[-1] - t) / 0.5)
    save(f"sfx/thunder_{i}.ogg", np.tanh(x / np.abs(x).max() * 1.6) * 0.8, "3")


rain()
for i in range(3):
    thunder(i)
