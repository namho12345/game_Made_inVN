# Kế hoạch: chuyển động sinh động hơn

Trạng thái: **đã làm xong cả ba gói** trên nhánh `chuyen-dong-song-dong`. Viết ngày 24/12/2026, dựa trên `main` ở commit `2fcaef0`.

## Mục tiêu
Nhìn vào trận đánh phải thấy đòn có lực, nhân vật có hồn, cảnh vật không đứng im.

**Giữ nguyên:** sát thương, tốc độ, máu, độ khó của 32 màn. Kế hoạch này chỉ đụng phần hình và thời điểm phát tiếng.
**Làm thêm theo yêu cầu:** đổi nhân vật từ đầu to sang tỉ lệ người bình thường (mục 4). Không phải thay bộ mô hình: nắn lại lúc đúc.

## Hiện trạng
| Chỗ thấy giả | Nguyên nhân trong code |
|---|---|
| Trúng đòn mà người đứng trơ | `actor.gd` chỉ có `flash()`, không có động tác giật người |
| Chớp trắng, mất máu trước khi vũ khí chạm | `unit.gd` và `enemy.gd` trừ máu cùng lúc với tăng `atk_n`, tức là lúc mới bắt đầu vung |
| Cả đám đánh và chết y hệt nhau | bảng `MOVES` cho mỗi loại một kiểu đánh (vài tướng có hai) và một kiểu chết |
| Quái, lính phình ra từ một chấm | `tick()` phóng to từ 0.01 lên 1 khi mới xuất hiện |
| Trâu, nhà, trời đứng im | `props3d.gd` dựng lưới tĩnh; chỉ cây, cờ, nước có chuyển động |

Bộ KayKit còn hơn 40 động tác chưa dùng. `hit`, `cheer`, `land`, `rise` đã nạp sẵn trong `rig.scn` nhưng chưa chỗ nào gọi.

## Gói 1: Đánh nhau có lực
- [x] **1.1 Nạp thêm động tác.** Thêm vào `ANIMS` trong `cast.gd`: `Hit_B`, `Block_Hit`, `1H_Melee_Attack_Jump_Chop`, `2H_Melee_Attack_Stab`, `Dualwield_Melee_Attack_Chop`, `Dualwield_Melee_Attack_Stab`, `Unarmed_Melee_Attack_Kick`. Đúc lại riêng khung xương: `bake_cast.gd -- rig`.
- [x] **1.2 Nhiều kiểu đánh.** Trong `MOVES`, `swing` thành danh sách 2–3 kiểu, chọn ngẫu nhiên, không lặp lại kiểu vừa dùng.
- [x] **1.3 Khớp lúc chạm.** `stage.gd` hoãn chớp trắng, tia lửa, vệt chém tới lúc vũ khí chạm (bảng dưới). Tiếng chém và thanh máu hoãn cùng nhịp. Luật vẫn trừ máu như cũ.
- [x] **1.4 Giật người.** Trúng đòn thì diễn `hit`; lính và quái cầm khiên thì diễn `Block_Hit`. Không cắt ngang đòn đang vung. Mỗi con giật cách nhau ít nhất 0,5 giây, trùm chỉ giật khi trúng đòn nặng.
- [x] **1.5 Chết theo nguyên nhân.** `enemy.gd` ghi thêm loại đòn cuối và hướng đòn, chỉ để phần hình đọc. Trúng tên, bị chém: gục. Trúng đá, đạn pháo, thiên thạch: văng lên rồi rơi. Chết cháy: đen người, bốc khói. Bị đóng băng: vỡ vụn.
- [x] **1.6 Khựng hình.** Đòn nặng của trùm, Quỷ Núi và chiêu của tướng: hai bên khựng khoảng 0,06 giây. Chỉ dừng dáng nhân vật, không dừng ván chơi. Tắt theo nút tắt rung màn hình sẵn có.
- [x] **1.7 Sói, dơi, thuồng luồng.** Thêm giật người và kiểu chết văng trong `beast.gd`, vì chúng không dùng khung xương KayKit.

### Mốc vũ khí chạm (đo lại trên `rig.scn` từng 1/60 giây)
Mấy con số ước lượng ban đầu bị lệch, nhất là các đòn đâm. Bảng đang dùng là `CONTACT` trong `scripts/view/moves.gd`:

| Động tác | Ước lượng đầu | Đo lại |
|---|---|---|
| `1H_Melee_Attack_Chop` | 0,60 | 0,60 |
| `1H_Melee_Attack_Slice_Diagonal` | 0,41 | 0,41 |
| `1H_Melee_Attack_Slice_Horizontal` | 0,26 | 0,27 |
| `1H_Melee_Attack_Stab` | 0,73 | 0,43 |
| `1H_Melee_Attack_Jump_Chop` | chưa đo | 0,75 |
| `2H_Melee_Attack_Chop` | 0,82 | 0,83 |
| `2H_Melee_Attack_Slice` | 0,40 | 0,41 |
| `2H_Melee_Attack_Stab` | 0,77 | 0,43 |
| `Dualwield_Melee_Attack_Chop` | 0,48 | 0,49 |
| `Dualwield_Melee_Attack_Slice` | 0,72 | 0,62 |
| `Dualwield_Melee_Attack_Stab` | 0,77 | 0,43 |
| `Unarmed_Melee_Attack_Kick` | 0,30 | 0,35 |

Thời gian hoãn = (mốc chạm − giây bắt đầu) ÷ tốc độ.

## Gói 2: Nhân vật có hồn
- [x] **2.1 Lúc rảnh.** Xen `Idle_B`, `Idle_Combat`, ngó quanh; mỗi con lệch nhịp nhau.
- [x] **2.2 Thắng, thua.** Thắng thì lính và tướng diễn `cheer`. Thua thì quái còn lại diễn `Taunt`.
- [x] **2.3 Xuất hiện.** Lính chạy từ cửa trại ra điểm tập kết thay vì phình to. Quái được gọi thêm thì trồi từ dưới đất (`rise`). Dân quân nhảy xuống (`land`).
- [x] **2.4 Dáng người.** Đầu quay theo mục tiêu, người chúi tới khi chạy, nghiêng khi rẽ.
- [x] **2.5 Bước chân.** Tung bụi đúng nhịp chân; trên tuyết và dưới nước thì đổi màu, đổi kiểu.
- [x] **2.6 Vải, tóc.** Tà áo, tua mũ, đuôi tóc đung đưa theo tốc độ chạy và hướng quay, tính trong shader. Phải đúc lại các nhân vật.

## Gói 3: Cảnh vật sống
- [x] **3.1 Trâu.** Gặm cỏ, vẫy đuôi, ve vẩy tai.
- [x] **3.2 Trời và gió.** Đàn chim bay ngang, bóng mây trôi trên đất, khói bếp từ nhà tranh, lá rụng; mỗi vùng một kiểu.
- [x] **3.3 Dấu vết trận đánh.** Tên trượt cắm lại trên đất vài giây rồi mờ đi.
- [x] **3.4 Tháp.** Rung nhẹ khi bắn, bụi gỗ đá khi nâng cấp.
- [x] **3.5 Cây.** Bị lắc khi có vụ nổ gần đó.

## Gói 4: Dáng người bình thường
- [x] **4.1 Tỉ lệ.** Đầu còn 56%, chân dài gấp 1,75, tay gấp 1,22, thân gấp 1,16, người thon lại 10%. Chiều cao tổng giữ nguyên. Chỉnh ở `HEAD`, `LEG`, `ARM`, `TRUNK`, `SLIM` trong `cast.gd` rồi đúc lại tất cả.
- [x] **4.2 Động tác theo dáng mới.** Lúc đúc, đặt lại độ cao hông từng khung để chân luôn chạm đất; lúc nằm thì gập tay chân cho xác sát đất.
- [x] **4.3 Sải bước.** Nhịp chân tính theo chân mới để không trượt.

## Gói 5: Bộ xương thú và kiểu ngã
- [x] **5.1 Sói.** 27 xương, da liền co giãn theo khớp; đi, kiệu, phi theo tốc độ, bàn chân bám đất. 20 kiểu ngã.
- [x] **5.2 Dơi.** 29 xương, màng cánh gập khi đập lên và căng khi đập xuống. 20 kiểu rơi.
- [x] **5.3 Thuồng luồng.** 27 xương, trườn đúng theo vệt đã đi, đớp có lấy đà, quất đuôi cả thân. 9 kiểu gục tính thẳng lúc chơi.
- [x] **5.4 Trâu.** 36 xương, bước chân thật, dồn trọng lượng, co một chân nghỉ, con cò giữ thăng bằng.
- [x] **5.5 Người và quái.** 28 kiểu ngã tính theo vật lý (`tools/ragdoll.gd`, `tools/falls.gd`), chọn theo đòn kết liễu, hai con liền nhau không trùng kiểu. Quái xương có lúc rã từng khúc.
- [x] **5.6 Trùm và tướng.** Mỗi trùm một nhóm kiểu ngã riêng. Mỗi tướng ba kiểu ngất, tỉnh lại thì chống tay ngồi dậy.
- [x] **5.7 Khói bụi lúc gục.** Bỏ cục khói che mất cú ngã; chỉ còn bụi mỏng bốc đúng lúc thân chạm đất.

## Gói 6: Hình nét, nhân vật rõ
- [x] **6.1 Khung hình nét.** Vẽ 3D lớn gấp rưỡi rồi thu lại, khử răng cưa 4x, thêm lớp làm nét, bóng đổ gọn mép. Tắt được trong Cài đặt.
- [x] **6.2 Viền mực.** Người, quái, thú có viền tối theo màu từng mảng, sáng hơn cảnh vật một chút.
- [x] **6.3 Khe tối.** Lúc đúc, tính chỗ bị che rồi tô sẫm vào màu đỉnh; lúc chơi không tốn máy.
- [x] **6.4 Trang phục.** Giáp vai, bao tay, giáp váy, hộ tâm kính, vân kiên, ống tên cho năm tướng; sửa màu da, tóc bị nhuộm nhầm; quái xương mắt phát sáng.

## Gói 7: Hoàn thiện game
- [x] **7.1 Độ khó.** Chỉnh lại máu quái các màn 5–9 của vùng 2, 3 và năm màn trùm để không màn nào dễ hoặc khó đột ngột.
- [x] **7.2 Tiện lợi.** Hỏi lại trước khi bỏ ván, Esc lùi từng trang, tự dừng khi chuyển cửa sổ, toàn màn hình (F11).
- [x] **7.3 Chơi lâu hơn.** Mức Khó, chế độ Vô tận có kỷ lục, chọn mục tiêu cho tháp, hướng dẫn ở màn 1, sổ tay quái.
- [x] **7.4 Test.** Có lỗi script là báo hỏng; thiếu tài nguyên thì dừng sớm thay vì treo.
- [ ] **7.5 Tự phát hành.** GitHub chạy test mỗi lần đẩy code, vào `main` thì đóng gói bản Windows. Đóng gói đã thử trên máy; bản trên GitHub chờ lần gộp đầu tiên.

## Cách làm
1. Tạo nhánh mới từ `main`, làm lần lượt Gói 1 → 2 → 3.
2. Xong mỗi gói thì mở game lên xem, chỉnh rồi mới qua gói sau.
3. Commit và push khi được duyệt.

## Khi nào coi là xong một gói
- `smoke.gd` ở các màn 1, 10, 20, 30, 31, 32 và `levels_check.gd`, `audio_check.gd` đều không có lỗi.
- Kết quả đánh thử bằng `tune_levels.gd` không lệch so với trước khi làm.
- Đo khung hình trước và sau, trên cùng máy, cùng màn, lúc quái đông nhất. Chậm hơn quá 1 mili giây mỗi khung thì phải tối ưu.
- Xem ảnh chụp liên tiếp của từng loại nhân vật: không lún đất, không giật dáng, không trượt chân.

## Rủi ro
| Rủi ro | Cách xử lý |
|---|---|
| Quái đông thì giật khung hình | Trên 40 con đã có chế độ tính dáng cách khung (`thrift`); lúc đó tắt thêm giật người và bụi chân của lính, quái nhỏ |
| Giật người liên tục trông như bị rung | Giới hạn khoảng cách giữa hai lần giật (mục 1.4) |
| Con quái chết trước khi thấy lưỡi đao chạm | Phần hình giữ nó đứng thêm tới lúc chạm rồi mới diễn cảnh gục |
| Chơi tốc độ x2 thì lệch nhịp | Mọi thời gian hoãn tính theo giờ của ván chơi, không theo giờ thật |
