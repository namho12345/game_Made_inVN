# Thành Lũy Cuối Cùng (Godot 4)

Game thủ thành 3D góc nhìn nghiêng: 3 bản đồ, 4 loại tháp (mỗi loại 3 cấp + 2 nhánh cuối), 12 loại quái, 3 trùm.

## Chơi ngay
**[Tải game cho Windows (41 MB)](https://github.com/namho12345/game_Made_inVN/raw/main/tai-ve/ThanhLuyCuoiCung-windows.zip)**, giải nén rồi bấm đúp `ThanhLuyCuoiCung.exe`. Cần Windows 64-bit, không cần cài Godot.
Nếu Windows hiện cảnh báo SmartScreen (do file chưa có chữ ký số), bấm **More info** → **Run anyway**.

Tiến trình lưu ở `%APPDATA%/Godot/app_userdata/Thành Lũy Cuối Cùng/save.cfg`.

| Thao tác | Tác dụng |
|---|---|
| Bấm bệ đá | Xây tháp; bấm tháp để nâng cấp, chọn nhánh, bán, dời lính |
| Bấm nút đầu lâu | Gọi đợt quái (rê chuột vào để xem trước); gọi sớm được thưởng vàng |
| Lăn chuột / kéo chuột | Phóng to / dời bản đồ |
| Phím 1, 2, 3 | Tướng Vân Phong, mưa thiên thạch, dân quân |
| Tướng hết máu | Ngất tại chỗ, 20 giây sau tỉnh lại; quái xúm vào vây được tối đa 3 con một lúc |
| F · Space · Esc · M | Tốc độ x2 · tạm dừng · huỷ chọn · tắt/bật nhạc |

## Mở để sửa
Mở Godot 4.7, chọn **Import**, trỏ tới `project.godot`, bấm **F5** để chạy.

| File | Vai trò |
|---|---|
| `scripts/data.gd` | Con số cân bằng: tháp, nhánh nâng cấp, quái, kỹ năng, câu hô |
| `scripts/waves.gd` | Đợt quái, vàng khởi đầu, độ trâu theo từng bản đồ |
| `scripts/levels.gd` | Ba bản đồ: đường đi, ô tháp, sông hồ, cổng |
| `scripts/game.gd` | Điều phối ván chơi: `step(dt)`, xử lý chuột, chuyển màn hình |
| `scripts/tower.gd`, `enemy.gd`, `unit.gd` | Luật của tháp / quái / lính và tướng (không vẽ gì) |
| `scripts/hud.gd`, `menus.gd` | Giao diện trong trận / các màn menu |
| `scripts/save.gd` | Lưu sao và cài đặt |
| `scripts/view/view3d.gd` | Địa hình, cây cối, máy quay, đổi toạ độ |
| `scripts/view/stage.gd` | Bám theo ván chơi để dựng nhân vật, tháp, đạn, vòng tầm bắn |
| `scripts/view/actor.gd`, `beast.gd` | Chuyển động của người / sói và dơi |
| `scripts/view/towers3d.gd`, `props3d.gd` | Mô hình tháp / cây, nhà, cổng dựng bằng code |
| `scripts/view/cast.gd` | Trang phục, vũ khí, màu của từng nhân vật |
| `scripts/view/fx.gd` | Khói, lửa, sét, vệt chém |

Luật chơi chạy trên mặt phẳng 960×640, phần 3D chỉ đọc trạng thái. Vì vậy đổi hình không ảnh hưởng cân bằng.

**Đổi trang phục nhân vật:** sửa `scripts/view/cast.gd` rồi chạy
`godot --headless --path . --script res://tools/bake_cast.gd -- hero` (bỏ `-- hero` để đúc lại tất cả).

## Test tự động
```
godot --headless --path . --script res://tests/smoke.gd -- 0      (0, 1, 2 = bản đồ)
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
