"""Tạo giọng hô tiếng Việt và tiếng Anh cho game, chạy hoàn toàn trên máy (không gửi gì lên mạng, trừ lần đầu tải model).

    pip install supertonic soundfile        # cần có ffmpeg trong PATH
    python tools/make_voices.py vi          # làm lại hết giọng tiếng Việt
    python tools/make_voices.py en hero     # tiếng Anh, chỉ làm các câu có khoá bắt đầu bằng "hero"

Câu đọc lấy thẳng từ VOICE_LINES_VI, VOICE_LINES_EN trong scripts/data.gd nên giọng luôn khớp với bong bóng thoại.
Kết quả: audio/voice/<ngôn ngữ>/<khoá>_<số>.ogg
"""
import pathlib
import re
import subprocess
import sys
import tempfile

import numpy as np
import soundfile as sf
from supertonic import TTS

ROOT = pathlib.Path(__file__).resolve().parent.parent
RATE = 44100
LOUDNESS = -13.0  # LUFS, ngang với các tiếng khác trong game

# nhóm -> giọng, tốc độ đọc, cao độ (1 = giữ nguyên), kiểu hậu kỳ
CAST = {
    "hero": ("M1", 1.0, 1.0, "hall"),
    "nguyet": ("F1", 1.05, 1.0, "near"),
    "son": ("M5", 0.95, 0.92, "hall"),
    "van": ("M4", 0.92, 1.0, "magic"),
    "hac": ("M3", 1.12, 1.0, "near"),
    "archer": ("M1", 1.12, 1.09, "near"),
    "barracks": ("M2", 1.05, 1.0, "army"),
    "artillery": ("M5", 1.0, 0.97, "near"),
    "mage": ("F3", 0.95, 1.0, "magic"),
    "reinf": ("M2", 1.0, 1.0, "army"),
    "wave": ("M1", 1.0, 1.0, "far"),
}
# mỗi câu đã thử 4 hạt giống và chọn bản đọc rõ nhất: "khoá_số" -> hạt giống (không ghi = 1)
SEEDS_VI = {
    "archer_build_0": 3, "archer_build_1": 4, "archer_select_0": 2, "archer_upgrade_0": 3,
    "barracks_build_0": 3, "barracks_build_1": 4, "barracks_select_0": 2, "barracks_select_1": 2,
    "artillery_build_1": 2, "artillery_select_0": 3,
    "artillery_select_1": 2, "artillery_select_2": 3, "hero_select_0": 4,
    "hac_select_0": 3, "nguyet_select_1": 2, "nguyet_levelup_0": 2, "son_select_1": 3,
    "son_move_1": 2, "son_levelup_0": 3, "son_skill_0": 2, "van_move_0": 2,
    "van_levelup_0": 2, "nguyet_select_0": 2, "son_select_0": 2,
    "van_select_0": 2, "hac_select_1": 3, "hac_move_0": 2, "hac_levelup_0": 2,
}
SEEDS_EN = {
    "archer_build_0": 4, "archer_select_2": 4, "barracks_select_0": 2, "mage_select_2": 2,
    "artillery_select_0": 2, "hero_move_1": 3, "hero_skill_0": 4, "nguyet_move_0": 4, "nguyet_skill_0": 4,
    "son_move_0": 3, "son_skill_0": 4, "van_move_0": 2, "van_skill_0": 2, "hac_move_0": 4, "hac_skill_0": 3,
    "archer_build_1": 3, "archer_upgrade_0": 4, "mage_build_1": 2, "mage_upgrade_0": 3,
    "artillery_select_1": 2, "hero_select_1": 4, "nguyet_move_1": 4, "van_select_0": 4, "van_move_1": 2,
    "hac_select_0": 2, "hac_move_1": 2, "reinf_0": 3, "archer_select_0": 3, "mage_select_0": 4,
    "artillery_build_0": 2, "artillery_select_2": 3, "hero_select_2": 2, "hero_respawn_0": 3,
    "nguyet_select_1": 4, "nguyet_respawn_0": 3, "son_respawn_0": 3, "van_respawn_0": 4, "hac_select_1": 3,
    "hac_respawn_0": 2, "wave_0": 3, "archer_select_1": 3, "mage_select_1": 2, "artillery_build_1": 4,
    "artillery_upgrade_0": 3, "hero_move_0": 2, "hero_levelup_0": 4, "nguyet_select_2": 3,
    "nguyet_levelup_0": 3, "son_levelup_0": 4, "van_select_2": 3, "hac_select_2": 2,
}
# tên riêng đọc theo kiểu Anh thì sai: viết lại cho máy đọc gần đúng, bong bóng thoại vẫn hiện tên thật
SAY_EN = {"Van Phong": "Vun Fong", "Hac Phong": "Hahk Fong"}
# (tiếng Việt) máy hay đọc lệch dấu từ đứng đầu câu: đọc kèm một câu mồi rồi cắt bỏ phần mồi
LEAD = "Tất cả nghe đây. "
LED = {
    "archer_build_0", "archer_build_1", "archer_upgrade_0",
    "artillery_select_0", "artillery_select_1", "artillery_select_2", "artillery_upgrade_0",
    "mage_select_0", "van_move_0",
}

TRIM = ("silenceremove=start_periods=1:start_threshold=-55dB,areverse,"
        "silenceremove=start_periods=1:start_threshold=-55dB,areverse,highpass=f=90")
# méo rất nhẹ: méo nhiều thì mất dấu thanh, nghe không ra chữ
GRIT = "volume=3dB,asoftclip=type=tanh,equalizer=f=2600:t=q:w=1.2:g=3"
COMP = "acompressor=threshold=-20dB:ratio=3:attack=4:release=90"
ARMY = ("asplit=3[a][b][c];[b]asetrate={r}*0.97,aresample={r},adelay=14,volume=0.24[b2];"
        "[c]asetrate={r}*1.03,aresample={r},adelay=23,volume=0.2[c2];"
        "[a][b2][c2]amix=inputs=3:normalize=0:duration=longest").format(r=RATE)
FX = {
    "near": f"{GRIT},{COMP}",
    "hall": f"{GRIT},{COMP},apad=pad_dur=0.25,aecho=0.9:0.5:90|170:0.07|0.03",
    "far": f"{GRIT},{COMP},apad=pad_dur=0.45,aecho=0.9:0.6:140|280:0.25|0.13",
    "army": f"{ARMY},{GRIT},{COMP},apad=pad_dur=0.25,aecho=0.9:0.5:90|170:0.07|0.03",
    "magic": f"{COMP},apad=pad_dur=0.6,aecho=0.9:0.7:110|210|330:0.28|0.18|0.10",
}


def read_lines(lang: str) -> dict:
    text = (ROOT / "scripts" / "data.gd").read_text(encoding="utf-8")
    body = text[text.index("const VOICE_LINES_" + lang.upper()):]
    body = body[:body.index("\n}")]
    return {k: re.findall(r'"([^"]+)"', v) for k, v in re.findall(r'"(\w+)": \[(.*?)\]', body)}


def speak(tts, lang: str, name: str, text: str, style, speed: float, seed: int, led: bool):
    np.random.seed(seed)
    wav, _ = tts.synthesize((LEAD if led else "") + text, voice_style=style, lang=lang, total_steps=12, speed=speed)
    x = wav[0]
    if not led:
        return x
    # cắt ở cuối quãng lặng dài nhất nằm trong 0,4 - 2,6 giây đầu
    n = tts.sample_rate // 100
    env = np.array([np.abs(x[i:i + n]).max() for i in range(0, len(x) - n, n)])
    best, start = (0, 0), None
    for i in range(40, min(260, len(env))):
        if env[i] < 0.02:
            start = i if start is None else start
            best = max(best, (i - start, start))
        else:
            start = None
    if best[0] < 8:
        raise RuntimeError(f"{name}: không tìm thấy chỗ nghỉ sau câu mồi")
    return x[(best[1] + best[0] - 3) * n:]


def ffmpeg(*args) -> str:
    r = subprocess.run(["ffmpeg", "-y", "-hide_banner", *map(str, args)], capture_output=True, text=True,
                       encoding="utf-8", errors="replace")
    if r.returncode:
        raise RuntimeError(r.stderr[-800:])
    return r.stderr


def finish(raw, dst, pitch: float, fx: str, tmp) -> None:
    """Hậu kỳ rồi chỉnh về cùng một độ to."""
    shift = "" if pitch == 1.0 else f",asetrate={RATE}*{pitch},aresample={RATE}"
    mid = tmp / "mid.wav"
    ffmpeg("-i", raw, "-filter_complex", f"aresample={RATE},{TRIM}{shift},{FX[fx]}", "-ar", RATE, "-ac", 1, mid)
    # đệm thêm im lặng để đo được cả câu ngắn hơn 0,4 giây
    log = ffmpeg("-i", mid, "-af", "apad=pad_dur=1,ebur128", "-f", "null", "-")
    gain = LOUDNESS - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", log)[-1])
    ffmpeg("-i", mid, "-af", f"volume={gain:.2f}dB,alimiter=limit=0.8:level=false",
           "-ar", RATE, "-c:a", "libvorbis", "-q:a", 5, dst)


def main() -> None:
    if len(sys.argv) < 2 or sys.argv[1] not in ("vi", "en"):
        sys.exit("Cách chạy: python tools/make_voices.py vi|en [đầu khoá...]")
    lang, only = sys.argv[1], tuple(sys.argv[2:])
    out = ROOT / "audio" / "voice" / lang
    out.mkdir(parents=True, exist_ok=True)
    seeds = SEEDS_VI if lang == "vi" else SEEDS_EN
    tts = TTS(model="supertonic-3")
    count = 0
    with tempfile.TemporaryDirectory() as d:
        tmp = pathlib.Path(d)
        for key, texts in read_lines(lang).items():
            if only and not key.startswith(only):
                continue
            voice, speed, pitch, fx = CAST[key.split("_")[0]]
            style = tts.get_voice_style(voice)
            for i, text in enumerate(texts):
                name = f"{key}_{i}"
                if lang == "en":
                    for who, say in SAY_EN.items():
                        text = text.replace(who, say)
                wav = speak(tts, lang, name, text, style, speed, seeds.get(name, 1), lang == "vi" and name in LED)
                sf.write(tmp / "raw.wav", wav, tts.sample_rate)
                finish(tmp / "raw.wav", out / f"{name}.ogg", pitch, fx, tmp)
                count += 1
    print(f"Đã tạo {count} file giọng trong {out}")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
