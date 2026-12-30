# Nguồn âm thanh

Tiếng động trong `sfx/` được phối lại (cắt, lọc, chồng lớp, thêm độ vang) từ các bộ thu âm **CC0** trên OpenGameArt.org.
CC0 cho dùng tự do, kể cả thương mại, không bắt buộc ghi nguồn.

| Bộ | Tác giả |
|---|---|
| [Medieval sound effects - Weapon Textures](https://opengameart.org/content/medieval-sound-effects-weapon-textures), [Weapon Impacts](https://opengameart.org/content/medieval-sound-effects-weapon-impacts) | Ben Jaszczak & Brian Nelson |
| [80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx), [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx), [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx), [#2](https://opengameart.org/content/100-cc0-sfx-2), [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx), [75 CC0 breaking / falling / hit](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx), [25 CC0 bang / firework](https://opengameart.org/content/25-cc0-bang-firework-sfx) | rubberduck |
| [RPG Sound Pack](https://opengameart.org/content/rpg-sound-pack) | artisticdude |
| [Thwack Sounds](https://opengameart.org/content/thwack-sounds) | AntumDeluge |
| [War Horns](https://opengameart.org/content/war-horns) | Eldritch Grim |

Nhạc trong `music/` và các khúc nhạc hiệu (tù và, lên cấp, thắng, thua…) soạn riêng cho game trên thang ngũ cung,
chơi bằng nhạc cụ thu mẫu của MuseScore_General (Frank Wen, Michael Cowgill, S. Christian Collins – giấy phép MIT).
Nhạc từng vùng (`r1`…`r5`) và nhạc trùm (`boss`) do `tools/make_music.py` soạn và phối.

Tiếng nước (`splash_*`) tổng hợp bằng `tools/make_splash.py`, tiếng mưa và tiếng sấm (`rain`, `thunder_*`) bằng `tools/make_storm.py`, không lấy từ bộ thu âm nào.

Giọng hô tiếng Việt và tiếng Anh trong `voice/vi/`, `voice/en/` là **giọng máy đọc**, tạo bằng [Supertonic 3](https://huggingface.co/Supertone/supertonic-3)
(Supertone, giấy phép OpenRAIL-M, hãng không giữ quyền với âm thanh tạo ra) qua `tools/make_voices.py`.
