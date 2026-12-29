"""Soạn và phối nhạc nền từng vùng và nhạc trùm, xuất audio/music/*.ogg (chơi lặp liền mạch).

    pip install tinysoundfont numpy scipy
    python tools/make_music.py <MuseScore_General.sf3> [tên bài ...]

Cần ffmpeg. Bộ nhạc cụ: https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/ (giấy phép MIT).
Giai điệu viết tay ở TUNES: mỗi nốt là (bậc trong thang âm, số phách), None = nghỉ. Thang ngũ cung nên bậc 5 = bậc 0 lên một quãng tám.
"""
import pathlib
import subprocess
import sys

import numpy as np
import tinysoundfont
from scipy.signal import butter, fftconvolve, lfilter

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "audio" / "music"

BAC = [0, 2, 5, 7, 9]      # điệu bắc: sáng
XUAN = [0, 2, 5, 7, 10]    # hơi xuân: thong thả
NAM = [0, 3, 5, 7, 10]     # điệu nam: buồn
OAN = [0, 4, 5, 7, 11]     # hơi oán: căng

KOTO, SHAKU, FLUTE, FIDDLE, HARP, STR, TREM, CHOIR, HORN, TROMBONE, BASS, PIZZ, TAIKO, TIMP, BELL, CELLO, PAN = \
    107, 77, 73, 110, 46, 48, 44, 52, 60, 57, 43, 45, 116, 47, 14, 42, 75

# mix: tăng giảm (dB) từng kênh: hai nhạc cụ dẫn, rải, nền, trầm, trống, timpani, chuông (cao nhất +8)
# trống: mỗi ký tự nửa phách. O = trống cái, o = nhẹ, x = tang trống, . = nghỉ
TUNES = {
    # Rừng Tre: sáo trúc và tranh, nhịp đi bộ
    "r1": {
        "bpm": 96, "root": 62, "scale": XUAN, "gain": 1.0, "mix": [0, 0, -6, -1, 4, 3, 0, 0],
        "lead": [(SHAKU, 12, 96), (FLUTE, 12, 78)], "arp": (KOTO, 0, 70), "pad": (STR, 0, 46), "bass": (PIZZ, -24, 78),
        "drum": ["O..o..x.", "O..o.xx."],
        "A": [[(4, 1.5), (3, .5), (2, 1), (3, 1)], [(4, 2), (6, 1), (5, 1)], [(4, 1), (3, 1), (2, .5), (1, .5), (2, 1)], [(0, 3), (None, 1)],
              [(2, 1.5), (3, .5), (4, 1), (6, 1)], [(7, 2), (6, 1), (5, 1)], [(4, 1), (6, .5), (4, .5), (3, 1), (2, 1)], [(3, 3), (None, 1)]],
        "B": [[(7, 1), (8, 1), (7, 1), (5, 1)], [(6, 2), (4, 2)], [(5, 1), (6, 1), (5, 1), (3, 1)], [(4, 3), (None, 1)],
              [(7, 1), (8, 1), (9, 1), (8, 1)], [(7, 1.5), (6, .5), (5, 2)], [(4, 1), (3, 1), (2, 1), (1, 1)], [(0, 3), (None, 1)]],
        "chord": [0, 3, 2, 0, 0, 3, 2, 3],
    },
    # Núi Tuyết: đàn nhị trên nền dây, thưa và lạnh
    "r2": {
        "bpm": 82, "root": 57, "scale": NAM, "gain": 1.0, "mix": [2, 0, 6, -2, -1, 3, 0, 6],
        "lead": [(FIDDLE, 12, 82), (SHAKU, 12, 92)], "arp": (HARP, 12, 62), "pad": (STR, 0, 58), "bass": (CELLO, -12, 66),
        "drum": ["O.......", "O.....o."], "bell": True,
        "A": [[(0, 2), (2, 1), (3, 1)], [(4, 3), (3, 1)], [(2, 1.5), (1, .5), (2, 1), (0, 1)], [(1, 3), (None, 1)],
              [(0, 2), (2, 1), (3, 1)], [(5, 3), (4, 1)], [(3, 1), (4, 1), (3, 1), (1, 1)], [(0, 4)]],
        "B": [[(5, 2), (6, 1), (7, 1)], [(6, 1.5), (5, .5), (4, 2)], [(5, 1), (4, 1), (3, 1), (4, 1)], [(3, 3), (None, 1)],
              [(5, 1), (6, 1), (7, 2)], [(8, 1.5), (7, .5), (6, 1), (5, 1)], [(4, 1), (3, 1), (1, 1), (2, 1)], [(0, 3), (None, 1)]],
        "chord": [0, 0, 2, 1, 0, 3, 2, 0],
    },
    # Đầm Lầy: đàn đáy trầm, sáo thở, trống lệch nhịp
    "r3": {
        "bpm": 88, "root": 52, "scale": NAM, "gain": 1.0, "mix": [6, 3, 2, 0, 5, 3, 0, 0],
        "lead": [(KOTO, 12, 92), (PAN, 24, 80)], "arp": (PIZZ, 12, 62), "pad": (CHOIR, 12, 44), "bass": (BASS, -12, 84),
        "drum": ["O..x.oo.", "O..x.o.x"],
        "A": [[(0, .5), (0, .5), (1, 1), (None, .5), (2, .5), (1, 1)], [(0, 1.5), (-1, .5), (0, 2)], [(2, .5), (2, .5), (3, 1), (None, .5), (4, .5), (3, 1)], [(2, 3), (None, 1)],
              [(0, .5), (0, .5), (1, 1), (None, .5), (2, .5), (3, 1)], [(4, 1.5), (3, .5), (2, 2)], [(3, 1), (2, 1), (1, 1), (-1, 1)], [(0, 3), (None, 1)]],
        "B": [[(3, 2), (4, 2)], [(5, 3), (4, 1)], [(3, 1), (2, 1), (3, 1), (1, 1)], [(2, 3), (None, 1)],
              [(3, 2), (5, 2)], [(6, 1.5), (5, .5), (4, 2)], [(3, 1), (1, 1), (2, 1), (-1, 1)], [(0, 3), (None, 1)]],
        "chord": [0, 0, 1, 2, 0, 3, 1, 0],
    },
    # Núi Lửa: kèn đồng, trống dồn
    "r4": {
        "bpm": 116, "root": 50, "scale": OAN, "gain": 1.0, "mix": [-2, 3, -4, 3, -5, 0, 0, 0],
        "lead": [(HORN, 12, 96), (KOTO, 12, 96)], "arp": (KOTO, 0, 66), "pad": (TREM, 0, 58), "bass": (TROMBONE, -12, 74),
        "drum": ["OxoOxoxo", "OxoOxoOO"],
        "A": [[(0, 1.5), (0, .5), (2, 1), (3, 1)], [(4, 1), (3, 1), (2, 2)], [(1, 1.5), (2, .5), (3, 1), (1, 1)], [(0, 3), (None, 1)],
              [(0, 1.5), (0, .5), (2, 1), (3, 1)], [(5, 1), (4, 1), (3, 2)], [(2, 1), (3, 1), (2, 1), (1, 1)], [(0, 3), (None, 1)]],
        "B": [[(5, 1), (5, .5), (4, .5), (5, 1), (6, 1)], [(7, 2), (5, 2)], [(4, 1), (4, .5), (3, .5), (4, 1), (5, 1)], [(3, 3), (None, 1)],
              [(5, 1), (5, .5), (6, .5), (7, 1), (8, 1)], [(7, 1), (6, 1), (5, 2)], [(4, 1), (3, 1), (2, 1), (1, 1)], [(0, 3), (None, 1)]],
        "chord": [0, 3, 2, 0, 0, 3, 2, 3],
    },
    # Rừng Già: sáo thở trên nền giọng ngân, chuông thưa, trống xa
    "r5": {
        "bpm": 80, "root": 55, "scale": NAM, "gain": 1.0, "mix": [2, 1, 0, 2, 2, 2, 0, 7],
        "lead": [(SHAKU, 12, 90), (FIDDLE, 0, 80)], "arp": (HARP, 0, 58), "pad": (CHOIR, 12, 52), "bass": (CELLO, -12, 72),
        "drum": ["O.....o.", "O...o.ox"], "bell": True,
        "A": [[(4, 3), (3, 1)], [(2, 1), (3, .5), (2, .5), (0, 2)], [(1, 2), (2, 1), (4, 1)], [(3, 3), (None, 1)],
              [(4, 2), (6, 1), (5, 1)], [(4, 1.5), (3, .5), (2, 2)], [(1, 1), (2, 1), (1, 1), (-1, 1)], [(0, 3), (None, 1)]],
        "B": [[(7, 2), (6, .5), (5, .5), (4, 1)], [(5, 3), (None, 1)], [(4, 1), (5, 1), (4, 1), (2, 1)], [(3, 3), (None, 1)],
              [(7, 1), (8, 1), (7, 1), (5, 1)], [(6, 2), (4, 2)], [(3, 1), (2, 1), (1, 1), (2, 1)], [(0, 4)]],
        "chord": [0, 2, 1, 3, 0, 2, 1, 0],
    },
    # Trùm: nhanh, trầm, dàn trống lớn
    "boss": {
        "bpm": 138, "root": 48, "scale": NAM, "gain": 1.05, "mix": [-8, 4, -5, 2, 4, -1, 0, 0],
        "lead": [(TROMBONE, 12, 100), (FIDDLE, 24, 92)], "arp": (KOTO, 12, 78), "pad": (TREM, 0, 72), "bass": (BASS, -12, 100),
        "drum": ["OooOooOx", "OooOoOOO"], "timp": True,
        "form": [("A", 0, 3), ("A", 1, 2), ("B", 1, 3), ("A", 0, 3), ("B", 0, 2), ("A", 1, 3)],
        "A": [[(0, .5), (0, .5), (0, 1), (1, 1), (0, 1)], [(2, 1), (1, 1), (0, 2)], [(0, .5), (0, .5), (0, 1), (3, 1), (2, 1)], [(1, 3), (None, 1)],
              [(0, .5), (0, .5), (0, 1), (1, 1), (0, 1)], [(4, 1), (3, 1), (2, 2)], [(3, 1), (2, 1), (1, 1), (-1, 1)], [(0, 3), (None, 1)]],
        "B": [[(5, 1.5), (4, .5), (5, 2)], [(6, 1), (5, 1), (4, 2)], [(3, 1.5), (4, .5), (5, 1), (3, 1)], [(4, 3), (None, 1)],
              [(5, 1.5), (6, .5), (7, 2)], [(6, 1), (5, 1), (4, 1), (3, 1)], [(2, 1), (3, 1), (2, 1), (1, 1)], [(0, 3), (None, 1)]],
        "chord": [0, 0, 3, 1, 0, 2, 3, 0],
    },
}
# Thứ tự khúc: (đoạn, nhạc cụ dẫn, dày tới đâu 0-3). Khúc đầu thưa để lúc lặp lại nghe có hơi thở.
FORM = [("A", None, 1), ("A", 0, 2), ("B", 1, 2), ("A", 0, 3), ("B", 1, 3), ("A", 0, 2)]


def pitch(t, deg):
    n = len(t["scale"])
    return t["root"] + t["scale"][deg % n] + 12 * (deg // n)


def score(name, t):
    """[(giây, 'on'|'off'|'bend', kênh, nốt, lực)], tổng số giây"""
    rng = np.random.default_rng(sum(map(ord, name)))
    beat = 60.0 / t["bpm"]
    ev = []

    def note(at, dur, ch, key, vel, loose=0.008):
        a = max(0.0, at + rng.normal(0, loose))
        ev.append((a, "on", ch, key, int(np.clip(vel + rng.normal(0, 4), 20, 122))))
        ev.append((a + dur, "off", ch, key, 0))

    bar = 0
    for part, who, full in t.get("form", FORM):
        for i, phrase in enumerate(t[part]):
            at = (bar + i) * 4 * beat
            ch = t["chord"][i]
            tones = [ch, ch + 2, ch + 3, ch + 5, ch + 7]
            if who is not None:
                prog, up, vel = t["lead"][who]
                p = 0.0
                for deg, dur in phrase:
                    if deg is not None:
                        key = pitch(t, deg) + up
                        if dur >= 1.5 and rng.random() < 0.45:   # nốt láy trước nốt ngân
                            note(at + p * beat - 0.07, 0.07, who, pitch(t, deg + 1) + up, vel - 18, 0.002)
                        note(at + p * beat, dur * beat * 0.94, who, key, vel + (6 if p == 0 else 0))
                        if dur >= 2:
                            ev.append((at + p * beat, "rung", who, 0, dur * beat))
                    p += dur
            prog, up, vel = t["arp"]
            steps = [0, 2, 1, 3, 2, 4, 3, 1] if full >= 2 else [0, None, 2, None, 3, None, 1, None]
            for k, s in enumerate(steps):
                if s is not None:
                    note(at + k * beat / 2, beat * 0.9, 2, pitch(t, tones[s]) + up, vel + (8 if k % 4 == 0 else -4) + full * 3)
            prog, up, vel = t["pad"]
            for d in (tones[0], tones[1], tones[3]):
                note(at, 4 * beat * 0.98, 3, pitch(t, d) + up, vel + full * 5)
            prog, up, vel = t["bass"]
            for k, d in ([(0, 0), (2, 0)] if full < 2 else [(0, 0), (1.5, 0), (2, 2), (3, 0)]):
                note(at + k * beat, beat * 0.9, 4, pitch(t, ch + d) + up, vel)
            pat = t["drum"][1 if i % 4 == 3 else 0]
            for k, c in enumerate(pat):
                if c == "." or (full < 2 and c != "O") or (full < 3 and c == "x"):
                    continue
                note(at + k * beat / 2, 0.4, 5, {"O": 45, "o": 52, "x": 64}[c], {"O": 104, "o": 74, "x": 62}[c] + (full - 2) * 6)
            if t.get("timp") and i % 2 == 1 and full >= 2:
                for k in range(4):
                    note(at + (3 + k / 4) * beat, 0.2, 6, pitch(t, 0) - 12, 60 + k * 12)
            if t.get("bell") and i % 2 == 0:
                note(at + 2 * beat, 2.5, 7, pitch(t, tones[2]) + 24, 44)
        bar += len(t[part])
    return sorted(ev, key=lambda e: (e[0], e[1] != "off")), bar * 4 * beat


def render(font, name, t, only=None):
    syn = tinysoundfont.Synth(gain=-6, samplerate=RATE)
    sf = syn.sfload(str(font))
    progs = [t["lead"][0][0], t["lead"][1][0], t["arp"][0], t["pad"][0], t["bass"][0], TAIKO, TIMP, BELL]
    pans = [58, 72, 88, 64, 60, 52, 44, 96]
    for ch, (p, pan) in enumerate(zip(progs, pans)):
        syn.program_select(ch, sf, 0, p)
        syn.control_change(ch, 10, pan)
        syn.control_change(ch, 7, int(80 * 10 ** (t["mix"][ch] / 40)))
    ev, total = score(name, t)
    if only is not None:   # nghe riêng một nhạc cụ
        ev = [e for e in ev if e[2] == only]
    n = int(total * RATE)
    tail = int(5.0 * RATE)
    # rung nốt ngân: bẻ cao độ 5,5 lần mỗi giây, bắt đầu sau một phần ba nốt
    more = []
    for at, kind, ch, _k, dur in ev:
        if kind == "rung":
            for s in np.arange(dur * 0.33, dur * 0.92, 0.02):
                more.append((at + s, "bend", ch, 8192 + int(620 * np.sin(2 * np.pi * 5.5 * s) * min(1.0, (s - dur * 0.33) * 4)), 0))
            more.append((at + dur * 0.93, "bend", ch, 8192, 0))
    ev = sorted([e for e in ev if e[1] != "rung"] + more, key=lambda e: (e[0], e[1] != "off"))
    out, pos = [], 0
    for at, kind, ch, key, vel in ev + [((n + tail) / RATE, "end", 0, 0, 0)]:
        to = min(int(at * RATE), n + tail)
        if to > pos:
            out.append(np.frombuffer(bytes(syn.generate(to - pos)), np.float32).copy())
            pos = to
        if kind == "on":
            syn.noteon(ch, key, vel)
        elif kind == "off":
            syn.noteoff(ch, key)
        elif kind == "bend":
            syn.pitchbend(ch, key)
    x = np.concatenate(out).reshape(-1, 2).astype(np.float64)
    # vang: nhiễu tắt dần, lọc bớt bổng
    rng = np.random.default_rng(5)
    m = int(2.2 * RATE)
    ir = rng.normal(size=(m, 2)) * np.exp(-np.arange(m) / (0.42 * RATE))[:, None]
    ir[: int(0.018 * RATE)] = 0
    b, a = butter(2, [220 / (RATE / 2), 4200 / (RATE / 2)], "band")
    ir = lfilter(b, a, ir, axis=0)
    ir /= np.sqrt((ir ** 2).sum(axis=0))
    wet = np.stack([fftconvolve(x[:, c], ir[:, c]) for c in (0, 1)], axis=1)[: n + tail]
    x = x + wet * 0.30
    b, a = butter(2, 32 / (RATE / 2), "high")
    x = lfilter(b, a, x, axis=0)
    loop = x[:n].copy()
    loop[:tail] += x[n: n + tail]   # đuôi vang gối lên đầu bài nên chỗ lặp không hụt
    return loop


def finish(name, x, gain):
    """Ép nhẹ rồi chuẩn độ to bằng hai bài cũ, ghi ogg."""
    rms = np.sqrt((x ** 2).mean())
    x = np.tanh(x / rms * 0.16 * gain) * 0.86 / np.tanh(1.0)
    x *= min(1.0, 0.86 / np.abs(x).max())
    p = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-b:a", "128k", str(OUT / (name + ".ogg"))],
                       input=x.astype(np.float32).tobytes(), check=True)
    print("%s %.1fs rms=%.3f dinh=%.2f" % (name, len(x) / RATE, np.sqrt((x ** 2).mean()), np.abs(x).max()))


if __name__ == "__main__":
    font = pathlib.Path(sys.argv[1])
    for name in sys.argv[2:] or TUNES:
        finish(name, render(font, name, TUNES[name]), TUNES[name]["gain"])
