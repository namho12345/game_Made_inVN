# Thành Lũy Cuối Cùng (Godot 4)

Game thủ thành 3D góc nhìn nghiêng: 5 bản đồ, 5 tướng (mỗi ván chọn 2), 4 loại tháp (mỗi loại 3 cấp + 2 nhánh cuối), 16 loại quái, trong đó 5 trùm.

## Chơi ngay
**[Tải game cho Windows (41 MB)](https://github.com/namho12345/game_Made_inVN/raw/main/tai-ve/ThanhLuyCuoiCung-windows.zip)**, giải nén rồi bấm đúp `ThanhLuyCuoiCung.exe`. Cần Windows 64-bit, không cần cài Godot.
Nếu Windows hiện cảnh báo SmartScreen (do file chưa có chữ ký số), bấm **More info** → **Run anyway**.

Muốn xem thử mọi bản đồ và tướng mà không phải mở khoá: chạy `ThanhLuyCuoiCung.exe -- --mo-het` (không ghi đè tiến trình).

Tiến trình lưu ở `%APPDATA%/Godot/app_userdata/Thành Lũy Cuối Cùng/save.cfg`.

| Thao tác | Tác dụng |
|---|---|
| Bấm bệ đá | Xây tháp; bấm tháp để nâng cấp, chọn nhánh, bán, dời lính |
| Bấm nút đầu lâu | Gọi đợt quái (rê chuột vào để xem trước); gọi sớm được thưởng vàng |
| Lăn chuột / kéo chuột | Phóng to / dời bản đồ |
| Phím 1, 2 · 3, 4 | Tướng thứ nhất và chiêu của tướng đó · tướng thứ hai và chiêu |
| Phím 5, 6 | Mưa thiên thạch, dân quân |
| Phím Q, W | Mở bảng nâng chiêu của tướng thứ nhất, thứ hai |
| Tướng hết máu | Ngất tại chỗ, 20 giây sau tỉnh lại; quái xúm vào vây được tối đa 3 con một lúc |
| F · Space · Esc · M | Tốc độ x2 · tạm dừng · huỷ chọn · tắt/bật nhạc |

## Tướng và chiêu
Mỗi ván mang **2 tướng**. Tướng lên cấp nhờ quái gục gần mình (tối đa cấp 7), mỗi cấp được **1 điểm kỹ năng** để nâng chiêu.
Mỗi tướng có 3 chiêu, mỗi chiêu 3 bậc; điểm không đủ nâng hết nên phải chọn. Cấp và điểm tính lại từ đầu ở mỗi ván.

| Tướng | Vai trò | Chiêu bấm nút | Hai chiêu tự có tác dụng | Mở khoá |
|---|---|---|---|---|
| Vân Phong | Đại đao | Xoay Đao | Đao Phong, Giáp Rồng | có sẵn |
| Thu Nguyệt | Nỏ thủ | Mưa Tên | Tên Phá Giáp, Mắt Ưng | có sẵn |
| Thạch Sơn | Hộ vệ | Nện Đất | Khiên Gai, Thành Đồng | 2 sao |
| Bạch Vân | Pháp sư | Băng Phong | Suối Lành, Tia Lan | 5 sao |
| Hắc Phong | Thích khách | Lướt Bóng | Thân Pháp, Tử Huyệt | 8 sao |

## Bản đồ có cơ chế riêng
- **Đầm Lầy U Minh**: một số đợt nước dâng ngập lối giữa, quái đổi sang ngả phía bắc; con nào còn lội dưới nước thì chậm một nửa, trừ Thuỷ Quỷ.
- **Hoả Diệm Sơn**: núi lửa định kỳ ném đá xuống đường, chỗ rơi hiện vòng đỏ báo trước; đá làm đau cả quái lẫn quân mình.

## Mở để sửa
Mở Godot 4.7, chọn **Import**, trỏ tới `project.godot`, bấm **F5** để chạy.

| File | Vai trò |
|---|---|
| `scripts/data.gd` | Con số cân bằng: tháp, nhánh nâng cấp, quái, kỹ năng, câu hô |
| `scripts/heroes.gd` | Năm tướng: chỉ số, chiêu, số sao để mở khoá, đường kinh nghiệm |
| `scripts/skill_icons.gd` | Biểu tượng của 15 chiêu |
| `scripts/waves.gd` | Đợt quái, vàng khởi đầu, độ trâu theo từng bản đồ |
| `scripts/levels.gd` | Năm bản đồ: đường đi, ô tháp, sông hồ, cổng, nước dâng, núi lửa |
| `scripts/game.gd` | Điều phối ván chơi: `step(dt)`, xử lý chuột, chuyển màn hình |
| `scripts/tower.gd`, `enemy.gd`, `unit.gd` | Luật của tháp / quái / lính và tướng (không vẽ gì) |
| `scripts/hud.gd`, `menus.gd` | Giao diện trong trận / các màn menu |
| `scripts/save.gd` | Lưu sao, tướng đã chọn và cài đặt |
| `scripts/view/view3d.gd` | Địa hình, cây cối, máy quay, đổi toạ độ |
| `scripts/view/stage.gd` | Bám theo ván chơi để dựng nhân vật, tháp, đạn, vòng tầm bắn |
| `scripts/view/actor.gd`, `beast.gd` | Chuyển động của người / sói, dơi và thuồng luồng |
| `scripts/view/towers3d.gd`, `props3d.gd` | Mô hình tháp / cây, nhà, cổng dựng bằng code |
| `scripts/view/cast.gd` | Trang phục, vũ khí, màu của từng nhân vật |
| `scripts/view/fx.gd` | Khói, lửa, sét, vệt chém |

Luật chơi chạy trên mặt phẳng 960×640, phần 3D chỉ đọc trạng thái. Vì vậy đổi hình không ảnh hưởng cân bằng.

**Đổi trang phục nhân vật:** sửa `scripts/view/cast.gd` rồi chạy
`godot --headless --path . --script res://tools/bake_cast.gd -- hero` (bỏ `-- hero` để đúc lại tất cả).

## Test tự động
```
godot --headless --path . --script res://tests/smoke.gd -- 0      (0 đến 4 = bản đồ)
godot --headless --path . --script res://tests/audio_check.gd
godot --path . --script res://tests/screenshot.gd -- anh.png
```

## Xuất lại file .exe
```
godot --headless --path . --export-release "Windows" build/ThanhLuyCuoiCung.exe
```

## Nguồn mô hình
Thân và động tác nhân vật: KayKit Adventurers và KayKit Skeletons của Kay Lousberg, giấy phép CC0 (dùng tự do, kể cả thương mại).
Giấy phép kèm trong `models/kaykit/`. Nón lá, giáp, vũ khí, tháp, địa hình, sói, dơi tạo bằng code trong dự án này. Nguồn âm thanh: xem `audio/NGUON.md`.
