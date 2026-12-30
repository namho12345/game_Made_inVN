# Thành Lũy Cuối Cùng (Godot 4)

Game thủ thành 3D góc nhìn nghiêng: 50 màn chơi trên 6 vùng đất, 5 tướng (mỗi ván chọn 2), 10 loại nhà (mỗi loại 3 cấp, 2 nhánh cuối, 3 chiêu tự dùng), 5 chiêu của người chơi, 25 loại quái, trong đó 6 trùm.

## Chơi ngay
**[Tải game cho Windows](https://github.com/namho12345/game_Made_inVN/releases/latest/download/ThanhLuyCuoiCung-windows.zip)**, giải nén rồi bấm đúp `ThanhLuyCuoiCung.exe`. Cần Windows 64-bit, không cần cài Godot.
Nếu Windows hiện cảnh báo SmartScreen (do file chưa có chữ ký số), bấm **More info** → **Run anyway**.

**Điện thoại, tablet Android** (Android 7 trở lên, máy có Vulkan): chép `ThanhLuyCuoiCung.apk` vào máy rồi bấm để cài, cho phép cài ứng dụng không rõ nguồn khi được hỏi. Cách đóng gói ở mục Xuất bản Android. Trên điện thoại, game vẽ 30 hình/giây cho máy mát và đỡ tốn pin; muốn mượt hơn thì vào Cài đặt chọn **60** hoặc **120 hình/giây** (nút 120 chỉ hiện trên máy có màn quét nhanh; màn 90 Hz thì hiện 90). Máy nóng lên (Android 10 trở lên) thì game tự về 60 hình/giây, nóng quá mới vẽ nhẹ bớt và về 30, nguội hẳn thì trả lại như đã chọn. Điện thoại nhỏ thì nút, chữ và bảng trong trận tự to lên (tới 1,4 lần), tablet giữ cỡ thường.

**Ngôn ngữ:** tiếng Việt và tiếng Anh, cả chữ lẫn giọng hô. Mặc định theo ngôn ngữ của máy, đổi trong **Cài đặt**.

Muốn xem thử mọi màn và tướng mà không phải mở khoá: chạy `ThanhLuyCuoiCung.exe -- --mo-het` (không ghi đè tiến trình). Thêm `--nhieu-vang` để có sẵn 9999 vàng, `--man=10` để vào thẳng màn 10.

Tiến trình lưu ở `%APPDATA%/Godot/app_userdata/Thành Lũy Cuối Cùng/save.cfg`. Đang đánh dở mà thoát, tắt game hay chuyển app thì ván đó được giữ nguyên trong `save_van.dat`, trang chính có nút **Chơi tiếp**; mỗi lúc giữ một ván. Tệp tiến trình hỏng thì game tự lấy lại bản của lần mở trước (`save.cfg.truoc`).

| Thao tác | Tác dụng |
|---|---|
| Bấm bệ đá | Xây một trong các nhà mang theo; bấm vào nhà để nâng cấp, chọn nhánh, mua chiêu, bán, dời lính |
| Bấm nút đầu lâu | Gọi đợt quái (rê chuột vào để xem trước); gọi sớm được thưởng vàng (càng về cuối càng nhiều) và chiêu hồi luôn số giây vừa bỏ qua |
| Lăn chuột / kéo chuột | Phóng to / dời bản đồ |
| Phím 1, 2 | Chọn tướng thứ nhất, thứ hai (chiêu thì tướng tự ra) |
| Chọn tướng rồi bấm lên đường | Tướng tới đó. Tướng chỉ đứng và đi trên đường, bấm ra bãi cỏ thì tướng tới chỗ gần nhất trên đường |
| Chọn tướng rồi bấm vào quái | Tướng đuổi theo và đánh con đó trước, tới khi nó gục (có vòng đỏ dưới chân) |
| Phím 3, 4, 5 | Ba chiêu mang theo |
| Tướng hết máu | Ngất tại chỗ, 20 giây sau tỉnh lại; quái xúm vào vây được tối đa 3 con một lúc |
| F · Space · Esc · M | Tốc độ x2 · tạm dừng · huỷ chọn · tắt/bật âm thanh (cũng là nút loa góc phải trên) |
| F11 | Toàn màn hình (cũng có trong Cài đặt) |
| Nút tâm ngắm quanh tháp | Đổi con được ưu tiên bắn: quái gần thành, máu cao, máu thấp, quái bay |

Trên màn cảm ứng: chạm một lần vào nút trụ, nút nâng cấp hoặc đầu lâu để xem thông tin, chạm lần nữa để chọn. Chụm hai ngón để phóng to, kéo để dời bản đồ. Nút Back lùi một bước, trong trận thì tạm dừng.

Lần đầu vào màn 1 có hướng dẫn từng bước; muốn xem lại thì bật trong Cài đặt rồi chơi ván mới. Chuyển sang cửa sổ khác thì ván tự tạm dừng.

## Chọn tướng, nhà, chiêu trước trận
Bấm vào một màn thì hiện trang chuẩn bị: hàng trên là các loại quái của màn đó, số con và chỗ khó của từng loại (bay, giáp dày, kháng phép, chui đất...); bên dưới chọn **tối đa 5 nhà** và **3 chiêu** mang vào trận, hàng dưới cùng chọn **2 tướng**. Mỗi thẻ nhà có hình những con quái của màn mà nhà đó trị tốt. Nút **Lấy bộ gợi ý** chọn giùm; game nhớ bộ đã chọn của từng màn. Bấm **Chơi lại** khi thua, hoặc **Chơi lại từ đầu** ở bảng tạm dừng, cũng qua trang này để đổi; ván đang đánh vẫn được giữ cho tới khi bấm **Vào trận**.

| Chiêu | Mở từ | Tác dụng |
|---|---|---|
| Thiên Thạch | màn 1 | Trúng mọi quái trong vòng, cả quái bay và quái chui đất. Chỗ rơi thành hố cháy đen, cây gần đó cháy hoặc đổ, chừng 20 giây sau thì mọc lại (chỉ là hình, không đổi luật chơi) |
| Dân Quân | màn 1 | Gọi 2 dân quân trong 15 giây |
| Tù Và | màn 3 | Trụ, tướng và lính đánh nhanh thêm 40% trong 8 giây |
| Thuốc Nam | màn 5 | Tướng và lính trong vòng hồi 60% máu |
| Gió Bấc | màn 7 | Quái trong vòng chậm 55% trong 5 giây, cả quái bay |

**Nâng chiêu ở trang Chiêu ngoài menu:** mỗi chiêu có hai nhánh, chọn một rồi nâng tới 3 bậc, giữ mãi cho các ván sau. Trả bằng điểm nâng cấp, chung với tướng: lên bậc mấy tốn mấy điểm. Bấm Đặt lại thì hoàn đủ điểm để đổi nhánh. Trong trận không nâng được.

| Chiêu | Nhánh một | Nhánh hai |
|---|---|---|
| Thiên Thạch | **Mưa Sao Băng**: 4 / 5 / 6 tảng đá, vòng rộng thêm 10 / 20 / 30% | **Đất Cháy**: mặt đất cháy 4 / 5 / 6 giây |
| Dân Quân | **Đông Quân**: gọi 3 / 4 / 5 người | **Dày Dạn**: máu và sức đánh +60 / 110 / 170%, ở lại lâu hơn |
| Tù Và | **Thúc Dồn**: đánh nhanh thêm 50 / 60 / 70%, kéo dài hơn | **Khiếp Vía**: mọi quái trên sân chậm thêm 25 / 35 / 45% |
| Thuốc Nam | **Hoàn Hồn**: tướng và lính ngất trong vòng tỉnh lại với 40 / 60 / 80% máu | **Da Trâu**: bớt 30 / 45 / 60% sát thương trong 6 / 7 / 8 giây |
| Gió Bấc | **Đông Cứng**: đóng băng 1 / 1,4 / 1,8 giây | **Thổi Ngược**: thổi lùi quái, trừ trùm |

## Tướng và chiêu
Mỗi ván mang **2 tướng**. Mỗi tướng có 1 chiêu chủ động (tướng tự ra chiêu khi quái tụ đông, vòng quanh chân dung là thời gian hồi) và 2 chiêu bị động, mỗi chiêu 5 bậc.

- **Nâng chiêu sau khi thắng màn**: mỗi sao mới giành được là **1 điểm nâng cấp**; thắng mức Khó và vài thành tựu cũng cho điểm. Tiêu điểm ở trang **Tướng** hoặc trang **Chiêu**; nâng xong giữ mãi cho các ván sau.
- Lên bậc N tốn N điểm. Cả game có 214 điểm (150 từ sao, 50 từ mức Khó, 14 từ thành tựu), thêm 1 điểm mỗi ngày thắng thử thách, một tướng nâng hết cần 44 điểm, nên phải chọn. Bấm **Đặt lại** để lấy lại toàn bộ điểm, không mất gì.
- **Cấp tướng chỉ tăng ở ngoài trận**: nâng chiêu nào lên một bậc thì tướng cũng lên một cấp (từ 1 tới 15), thêm máu, giáp và sức đánh, giữ mãi. Trong trận tướng không lên cấp. Trang **Tướng** ghi chỉ số ở cấp đang có và cấp kế. Tới **cấp 5** và **cấp 10** tướng thay bộ giáp đẹp hơn (chỉ đổi hình).
- **Thắng màn xong** thì vào trang **Tướng**, nâng xong bấm **Đi tiếp** là sang màn kế.

| Tướng | Vai trò | Chiêu chủ động | Hai chiêu bị động | Mở khoá |
|---|---|---|---|---|
| Vân Phong | Đại đao | Xoay Đao | Đao Phong, Giáp Rồng | có sẵn |
| Thu Nguyệt | Nỏ thủ | Mưa Tên | Tên Phá Giáp, Mắt Ưng | có sẵn |
| Thạch Sơn | Hộ vệ | Nện Đất | Khiên Gai, Thành Đồng | 6 sao |
| Bạch Vân | Pháp sư | Băng Phong | Suối Lành, Tia Lan | 15 sao |
| Hắc Phong | Thích khách | Lướt Bóng | Thân Pháp, Tử Huyệt | 30 sao |

## Trụ
| Trụ | Mở từ | Vai trò | Hai nhánh cuối |
|---|---|---|---|
| Chòi Nỏ Tre | màn 1 | Bắn nhanh, sát thương vật lý | Nỏ Liên Châu, Nỏ Thần |
| Trại Lính | màn 1 | Chặn đường | Cấm Vệ Quân, Đội Cảm Tử |
| Tháp Pha Lê | màn 3 | Phép xuyên giáp | Tháp Băng, Tháp Sấm |
| Máy Bắn Đá | màn 5 | Đánh lan, không với tới quái bay | Hỏa Công, Thần Công |
| Trống Trận | vùng 2 (màn 11) | Trụ trong tầm bắn nhanh hơn 10-22%, nhiều trống chỉ lấy cái mạnh nhất | Trống Thúc Quân (trụ và quân đánh mạnh hơn), Trống Đồng (làm chậm, choáng) |
| Lò Thuốc Độc | vùng 3 (màn 21) | Độc bỏ qua giáp, kháng phép chỉ đỡ một nửa, quái trúng độc không hồi máu | Vạc Khói Độc (khói đọng trên đường), Cổ Độc (độc mạnh, chết thì lây 3 con gần) |
| Lò Chông Tre | vùng 2 (màn 11) | Rải chông xuống đường, đâm cả quái chui đất, không đụng quái bay | Hố Chông (rộng, làm chậm nhiều), Chông Tẩm Độc |
| Nhà Diều Sáo | vùng 3 (màn 21) | Tầm xa, đánh quái bay đau gấp hơn hai lần | Diều Cánh Cắt (chém lan), Diều Sáo Ba (làm chậm cả đám) |
| Cọn Nước | vùng 2 (màn 11) | Phun nước đẩy lùi quái, quái ướt chịu thêm sát thương, dội Quỷ Lửa và Ma Trơi đau gấp đôi | Cọn Lũ (con nước cuốn cả đoàn lùi lại), Cọn Sương (phun rộng, quái ướt chịu thêm 28%) |
| Gương Đồng | vùng 4 (màn 31) | Tia nắng bám một con, chiếu càng lâu càng đau, hợp để đánh trùm và quái trâu | Gương Mặt Trời (rất mạnh, làm quái bốc cháy), Gương Mặt Trăng (ba tia, làm chậm) |

**Chiêu của nhà:** chọn nhánh cuối xong thì mua thêm được ba chiêu, mỗi chiêu 3 bậc, trả bằng vàng trong trận. Mua rồi nhà tự dùng, không phải bấm.

| Nhà | Ba chiêu |
|---|---|
| Chòi Nỏ Tre | Mưa Tên, Xuyên Tâm, Tên Lửa |
| Trại Lính | Lá Thuốc, Quăng Lưới, Khiên Mây |
| Tháp Pha Lê | Tia Pha Lê, Gió Đẩy, Phá Giáp |
| Máy Bắn Đá | Đá Liên Hoàn, Hũ Dầu, Đá Tảng |
| Trống Trận | Trống Giục, Trống Dồn, Trống Cổ Vũ |
| Lò Thuốc Độc | Sương Độc, Ăn Mòn, Bung Độc |
| Lò Chông Tre | Bãi Chông, Chông Bật, Bẫy Thòng Lọng |
| Nhà Diều Sáo | Bổ Nhào, Cuốn Gió, Sáo Ru |
| Cọn Nước | Vòi Rồng, Mưa Rào, Rửa Phép |
| Gương Đồng | Chói Mắt, Xuyên Nắng, Dồn Nắng |

Màn nào cấm riêng trụ nào thì ghi "Khóa ..." ở luật màn.

**Ăn ý:** hai loại nhà cùng đánh một con quái thì có thêm tác dụng, không phải bấm hay mua gì. Lần đầu gặp thì game kể ngay trong trận; trang chuẩn bị ghi bộ đang chọn có những ăn ý nào, trang **Trụ** ghi nhà này ăn ý với nhà nào.

| Ăn ý | Cần có | Tác dụng |
|---|---|---|
| Giật Nước | Cọn Nước và Tháp Sấm | Quái đang ướt mà trúng sét thì đau thêm 35%, khựng 0,4 giây |
| Đóng Băng | Cọn Nước và Tháp Băng | Quái đang ướt mà trúng băng thì đông cứng 0,9 giây |
| Vỡ Băng | Tháp Băng và Máy Bắn Đá | Quái đang dính băng mà trúng đá thì đau thêm 45% |
| Nổ Độc | Lò Thuốc Độc (hoặc Chông Tẩm Độc) và Hỏa Công (hoặc Gương Mặt Trời) | Quái trúng độc mà bốc cháy thì nổ, lây sang 4 con đứng gần |

Chiêu cũng tính: Tên Lửa và Hũ Dầu làm quái cháy, Băng Phong và Gió Bấc làm quái dính băng, thiên thạch cũng là đá. Trùm chỉ khựng bằng một phần tư. Dính một lần rồi thì vài giây sau con đó mới dính lại được.

## Trang Trụ
Trang **Trụ** ghi giá và chỉ số từng cấp, hai nhánh cuối và ba chiêu của 10 loại nhà (hồi chiêu, giá từng bậc). Trang này chỉ để xem: nhà và chiêu của nhà đều nâng trong trận, bằng vàng.

## Bản đồ hành trình
Trang **Chọn màn** là bản đồ của từng vùng, mỗi nút tròn là một màn, nút có sừng là màn trùm. Trỏ vào nút thì bảng bên phải ghi số đợt, số đường, số ô xây, luật riêng, kỷ lục và các loại quái; bấm nút là sang trang chọn nhà. Lần đầu vào một vùng có vài câu mở đầu, chỉ hiện một lần.

## Thống kê sau trận
Bảng thắng và bảng thua ghi số quái đã giết, thời gian và năm nguồn gây sát thương nhiều nhất (trụ, tướng, phép). Trụ cùng tên gộp chung một dòng, lính tính cho trại lính, trụ đã bán vẫn được tính.

## Thành tựu
Trang **Thành tựu** có 26 mục kèm tiến độ. Mười ba mục khó cho điểm nâng cấp, tổng cộng 14 điểm. Mở tệp lưu cũ thì mục nào suy ra được từ sao, mức Khó và kỷ lục Vô tận sẽ được ghi nhận luôn.

## Mức Khó, Vô tận và sổ tay quái
Thắng một màn thì mở thêm hai cách chơi của màn đó, chọn ở cuối trang **Chọn màn**:
- **Khó**: quái trâu hơn khoảng 10%, vàng khởi đầu ít hơn 10%, trùm nổi giận từ lúc còn ba phần tư máu. Từ đợt hai có quái **tinh nhuệ** (to hơn, viên thoi vàng ở thanh máu, máu gấp 2,2 lần, riêng vùng Rừng Già chỉ 1,1 đến 2 lần, cho gấp ba vàng), nửa sau trận mỗi đợt có hai con; quái đi gần tinh nhuệ chạy nhanh hơn 20% cho tới khi nó gục. Thắng thì sao của màn đổi sang màu đỏ cam. Lần đầu thắng mức Khó ở mỗi màn được thêm 1 điểm nâng cấp.
- **Vô tận**: hết các đợt có sẵn thì quái vẫn ra tiếp, mỗi đợt một đông và trâu hơn, cứ 5 đợt có một trùm. Game nhớ đợt xa nhất của từng màn.
- **Hái lộc** (chỉ ở Vô tận): cứ giữ xong 5 đợt thì trận dừng lại, chọn một trong ba lộc có tác dụng tới hết ván: thêm vàng, thêm mạng, trụ bắn nhanh hơn, tầm xa hơn, tướng khỏe hơn, quái đi chậm lại... Trừ vàng và mạng, mỗi lộc hái được tối đa 3 lần. Lộc đang có hiện thành hàng đĩa nhỏ dưới bảng mạng, vàng.
- **Đánh lại từ giữa trận** (chỉ kiểu chơi thường): thua thì được quay về lúc sắp vào đợt gần nhất mà thành còn ít nhất nửa số mạng, từ đợt 3 trở đi, giữ nguyên trụ và vàng lúc đó. Thắng kiểu này được tối đa 2 sao và không tính các thành tựu như thắng không mất mạng.
- **Thua trận** thì bảng kết trận chỉ ra loại quái lọt vào nhiều nhất và những nhà khắc được nó. Bấm vào một trụ trong trận thì thấy trụ đó đã gây bao nhiêu sát thương.

## Thử thách mỗi ngày và Săn trùm
Hai kiểu chơi này nằm ở trang **Thử thách** ngoài trang chính, đánh dở cũng được giữ như ván thường.
- **Thử thách hôm nay** (mở khi thắng màn 5): mỗi ngày một màn trong các màn đã thắng, kèm một trong mười luật lạ: chỉ toàn dơi, chỉ ba loại nhà, quái chạy nhanh, quái đông, quái ít mà trâu, không chiêu, 5 mạng, đêm giông, nghỉ 5 giây, vàng nhiều quái trâu. Mười ngày liền không trùng luật. Thắng lần đầu trong ngày được 1 điểm nâng cấp, đánh lại bao nhiêu lần cũng được. Trang này có hàng bảy ngày gần nhất và số ngày thắng liền.
- **Săn trùm** (mở khi thắng màn 10): sáu trùm ra lần lượt trong một đêm giông, con sau trâu hơn con trước. Được dùng mọi loại nhà và chiêu đã mở. Game nhớ số trùm hạ được nhiều nhất và thời gian hạ đủ sáu con nhanh nhất.

Trang **Quái** ghi chỉ số và cách khắc chế của những loại quái đã gặp.

## Quái núi tuyết, rừng già và trùm
- **Tê Tê Tinh** (từ màn 16) chui xuống đất chạy qua hàng lính, lúc ở dưới thì không bắn, không chặn được.
- **Ma Tuyết** (từ màn 21) đóng băng một trụ 3,5 giây. Trụ vừa tan băng thì 7 giây sau mới đóng băng lại được; trại lính bị đóng băng thì lính đang có vẫn đánh, chỉ chưa có lính ra thay.
- **Quỷ Khiên Băng** (từ màn 23) đỡ đòn bắn cho quái đi sau tới khi vỡ khiên.
- **Quỷ Hai Đầu** (từ màn 25) chết thì tách thành hai Quỷ Một Đầu.
- **Quỷ Nhập Tràng** (từ màn 41) gục rồi bật dậy một lần với nửa máu. Đang cháy thì không dậy được, và cháy thì mất máu gấp rưỡi.
- **Ma Trơi** (từ màn 42) bị chặn hoặc bị đau là vụt lên một quãng. Không bắt lửa, sợ nước.
- **Trâu Điên** (từ màn 44) thấy quân chắn thì cào đất lấy đà rồi lao thẳng, húc văng ai đứng trên đường. Làm choáng lúc nó lấy đà thì đứt đà.
- **Mộc Tinh** (màn trùm 50) tự hồi máu, gọi Quỷ Nhập Tràng, còn nửa máu thì cho rễ trồi lên trói ba trụ gần nhất.
- Sáu trùm còn nửa máu thì đứng gầm rồi có thêm một kiểu đánh riêng. Chiêu nguy hiểm có vòng báo trước trên mặt đất.
- Trùm gục thì trận đấu chậm lại chừng hai giây, máy quay dí lại gần tới lúc nó đổ xuống. Tắt **Rung màn hình** trong Cài đặt thì máy quay đứng yên. Trên điện thoại có thêm mục **Rung máy**.

## Màn có cơ chế riêng
- **Màn đêm** (4, 6, 8, 12, 14, 16, 18, 20, 22, 24, 26, 29, 30, 32, 34, 37, 39, 42, 44, 45, 48, 50): dơi chỉ bay ra ban đêm, cứ vài đợt lại có một đàn. Ven đường có mồ hoang. Tới đợt có báo trước thì mồ mở, quái chui lên ngay giữa đường. Đạn đá bắn trúng làm mồ nứt dần, một lần Thiên Thạch là vỡ hẳn và được vàng. Bật Ánh sáng đẹp thì trụ, nhà, cổng thành, vụ nổ đều toả sáng xuống mặt đất.
- **Mưa giông** (8, 18, 34, 48): chừng mười giây một tia sét giáng xuống một con quái, trùm thì chỉ rát da. Chớp sáng dịu đi khi tắt **Rung màn hình**.
- **Đầm Lầy U Minh** (vài màn trong vùng và màn trùm 35): một số đợt nước dâng ngập mất một ngả, quái đổi sang ngả khác; con nào còn lội dưới nước thì chậm một nửa, trừ Thuỷ Quỷ.
- **Hoả Diệm Sơn** (vài màn trong vùng và màn trùm 40): núi lửa định kỳ ném đá xuống đường, chỗ rơi hiện vòng đỏ báo trước; đá làm đau cả quái lẫn quân mình.
- **Rừng Già** (màn 41 tới 50): một nửa số màn có **sương mù**, tầm của mọi trụ ngắn đi 12%.

## Mở để sửa
Mở Godot 4.7, chọn **Import**, trỏ tới `project.godot`, bấm **F5** để chạy.

| File | Vai trò |
|---|---|
| `scripts/data.gd` | Con số cân bằng: tháp, nhánh nâng cấp, quái, kỹ năng, câu hô |
| `scripts/heroes.gd` | Năm tướng: chỉ số, chiêu, số sao để mở khoá, cấp |
| `scripts/arts.gd` | Ba chiêu của từng loại nhà: giá, hồi chiêu, con số và luật từng chiêu |
| `scripts/spells.gd` | Hai nhánh nâng của từng chiêu người chơi: con số và số điểm phải trả |
| `scripts/view/emblems3d.gd`, `icons.gd` | Biểu tượng 3D của mọi chiêu và nút lệnh / chụp chúng thành ảnh lúc mở game |
| `data/levels.json` | 35 màn sinh sẵn: đường đi, ô tháp, đợt quái, luật riêng (không sửa tay, xem mục Thêm màn chơi) |
| `scripts/levels.gd` | Đọc danh sách màn; chứa sáu màn trùm vẽ tay (10, 20, 30, 35, 40, 50), nước dâng, núi lửa |
| `scripts/waves.gd` | Đợt quái, vàng khởi đầu, độ trâu của sáu màn vẽ tay, sói chậm lại ở mấy màn đầu (`CALM`) |
| `scripts/game.gd` | Điều phối ván chơi: `step(dt)`, xử lý chuột, chuyển màn hình |
| `scripts/road.gd` | Mạng đường cho tướng: chỗ đứng gần nhất, lối đi giữa các ngả |
| `scripts/tower.gd`, `enemy.gd`, `unit.gd` | Luật của tháp / quái / lính và tướng (không vẽ gì) |
| `scripts/rage.gd` | Giai đoạn hai của sáu trùm |
| `scripts/hud.gd`, `menus.gd` | Giao diện trong trận / các màn menu |
| `scripts/menu_art.gd`, `ink.gd` | Các mảnh trang trí ngoài trận (nền, logo, cột biển gỗ, sổ, tranh cuộn, triện) / nét mực dùng chung |
| `scripts/woodcut.gd` | Khung nút, bảng kiểu khắc gỗ in giấy dó: màu, chất liệu, độ run nét viền |
| `scripts/showcase.gd`, `shaders/print.gdshader` | Dựng mô hình 3D cho trang chính, tướng, quái / đổi hình 3D thành tranh in mộc bản |
| `ui/paper.png`, `ui/wood.png` | Giấy dó và vân gỗ, vẽ bằng `tools/make_ui.py` |
| `scripts/trail_map.gd` | Bản đồ hành trình của từng vùng: đường mòn, tranh nền, nút màn |
| `scripts/stats.gd` | Thống kê một ván: số quái, sát thương theo nguồn |
| `scripts/bond.gd` | Bốn kiểu ăn ý giữa các nhà: cặp nào, mạnh cỡ nào |
| `scripts/feats.gd`, `toast.gd` | Danh sách thành tựu, tiến độ, điểm thưởng / thông báo khi đạt |
| `scripts/lang.gd`, `lang/en.po` | Chọn ngôn ngữ / bản dịch tiếng Anh |
| `scripts/save.gd` | Lưu sao, kỷ lục, thành tựu, tướng đã chọn và cài đặt; tính điểm nâng cấp |
| `scripts/keep.gd` | Chụp và bày lại ván đang đánh dở. Biến mới của trụ, quái, quân được chép tự động; đổi luật tới mức ván cũ không chơi tiếp được thì tăng `VERSION` |
| `scripts/guide.gd` | Hướng dẫn từng bước ở màn 1 |
| `scripts/view/view3d.gd` | Địa hình, cây cối, máy quay, đổi toạ độ |
| `scripts/gfx.gd` | Các mức đồ hoạ và cách tự chọn mức hợp với máy |
| `scripts/view/still.gd`, `shaders/still.gdshader` | Nền vẽ sẵn cho máy yếu: chụp cảnh tĩnh kèm độ sâu, mỗi khung hình chỉ vẽ lại thứ cử động |
| `scripts/view/blobs.gd`, `shaders/blob.gdshader` | Bóng tròn mềm dưới chân quân, trụ, cây, nhà ở mức bóng Thấp |
| `scripts/view/scars.gd`, `shaders/crater.gdshader` | Dấu vết mưa thiên thạch: miệng hố, cỏ cháy, cây cháy đen hoặc đổ, rồi mọc lại. Đá núi lửa, Thần Công, Đá Tảng để lại hố nhỏ mau lành, không đụng tới cây |
| `scripts/view/stage.gd` | Bám theo ván chơi để dựng nhân vật, tháp, đạn, vòng tầm bắn |
| `scripts/view/actor.gd` | Chuyển động của người, và phần chung của mọi nhân vật |
| `scripts/view/beast.gd`, `hide.gd` | Bảng cỡ và màu của bầy thú / dựng da liền quanh xương |
| `scripts/view/wolf.gd` | Sói: bộ xương 27 khúc, da liền, chọn đi / kiệu / phi theo tốc độ, chọn kiểu ngã |
| `scripts/view/serpent.gd` | Thuồng luồng: 27 xương, trườn theo vệt đã đi, 9 kiểu gục tính thẳng lúc chơi |
| `scripts/view/bat.gd` | Dơi: bộ xương 29 khúc, màng cánh căng giữa các ngón, 20 kiểu rơi (đúc bằng `tools/bake_bat.gd`) |
| `scripts/view/wisp.gd` | Ma Trơi: ngọn lửa xanh có mặt, lơ lửng và uốn theo đường bay |
| `scripts/view/crew.gd` | Người trong tháp: lính nỏ, pháp sư niệm phép, thợ nạp đá, thợ kéo tời, pháo thủ, người đánh trống, thầy thuốc (chỉ là hình, không đổi sức mạnh tháp) |
| `scripts/view/towers3d.gd`, `aid_towers3d.gd`, `field_towers3d.gd`, `craft_towers3d.gd` | Mô hình tháp / trống và lò thuốc độc / lò chông và nhà diều / cọn nước và gương đồng |
| `scripts/view/plants3d.gd`, `houses3d.gd`, `props3d.gd` | Cây cỏ / nhà từng vùng, cổng thành, tháp Chăm / đá, cầu, ô xây |
| `shaders/leaf.gdshader`, `textures/leaves.png` | Tấm lá dùng chung cho cây cỏ, ảnh vẽ bằng `tools/make_leaves.py` |
| `scripts/view/cast.gd` | Trang phục, vũ khí, màu của từng nhân vật |
| `scripts/view/regalia.gd` | Giáp, mũ nón, vũ khí ba bậc của năm tướng |
| `scripts/view/dread.gd` | Hình dáng bốn trùm đứng hai chân; Sói Tinh ở `wolf.gd`, Thuồng Luồng ở `serpent.gd` |
| `shaders/sharpen.gdshader` | Lớp làm nét ảnh 3D, và chỉnh màu khi bật Ánh sáng đẹp |
| `shaders/*_body.gdshaderinc`, `*_rich.gdshader` | Thân chung của đất, nước, lá, đồ vật / bản đẹp cho máy bàn. Sửa hình thì sửa ở thân, cả hai bản cùng đổi |
| `shaders/crease.gdshader` | Bóng khe ở chân trụ, gốc cây, kẽ mái (chỉ máy bàn) |
| `scripts/view/moves.gd` | Bảng động tác của từng nhân vật: kiểu bước, kiểu đánh, lúc vũ khí chạm |
| `scripts/dare.gd` | Thử thách mỗi ngày và Săn trùm: mười luật, sáu đợt trùm, cách đổi luật của một màn |
| `scripts/luck.gd` | Hái lộc ở Vô tận: mười lộc, mức cộng của từng lộc, cách bày ba lộc |
| `scripts/view/ambience.gd`, `buffalo.gd` | Chim, khói bếp, lá rụng, bóng mây, mưa giông / con trâu |
| `scripts/view/fx.gd` | Khói, lửa, sét, vệt chém |

**Thêm trụ, chiêu hay phép mới:** chỗ nào gọi `enemy.hurt()` phải kèm khóa `by` trong tham số `how` (trụ, tướng, lính, hoặc tên phép) để bảng thống kê biết ai gây sát thương; đạn do `tower.update()` bắn ra thì đã tự ghi nguồn ở khóa `src`. Quên thì `smoke.gd` báo hỏng.

**Thêm hay sửa chữ:** viết thẳng câu tiếng Việt trong code, bọc `Lang.t("...")`, rồi thêm câu đó và bản dịch vào `lang/en.po` (giữ đúng số lượng và thứ tự `%d`, `%s`). Thiếu câu nào thì `lang_check.gd` báo.

**Câu hô:** sửa `VOICE_LINES_VI`, `VOICE_LINES_EN` trong `data.gd` rồi tạo lại giọng bằng `tools/make_voices.py`.

**Cỡ màn hình:** khung 960×640 luôn nằm giữa, màn dài hoặc cao hơn thì cảnh vẽ tràn ra. Nút trong trận bám theo mép `game.edge` (đã trừ tai thỏ), bảng và menu nằm trong khung.

**Thêm vùng:** thêm đường mòn vào `TRAILS`, màu vào `TINT` trong `trail_map.gd`, và lời mở đầu vào `STORY` trong `menus.gd`. Số nút tự lấy theo số màn của vùng.

Luật chơi chạy trên mặt phẳng 960×640, phần 3D chỉ đọc trạng thái. Vì vậy đổi hình không ảnh hưởng cân bằng.

**Đổi trang phục nhân vật:** sửa `scripts/view/cast.gd` rồi chạy
`godot --headless --path . --script res://tools/bake_cast.gd -- hero` (bỏ `-- hero` để đúc lại tất cả; `-- rig_them` chỉ thêm động tác mới vào bộ xương, giữ nguyên động tác cũ).

Đúc lại nhân vật xong thì làm luôn bản nhẹ cho điện thoại (ít đỉnh, nằm trong `models/cast/nhe/`): `godot --headless --path . --script res://tools/thin_cast.gd`.

**Nhạc:** mỗi vùng một bài, trùm vào sân thì đổi sang bài riêng. Giai điệu và cách phối ở `tools/make_music.py`.

**Đồ hoạ:** Cài đặt → *Đồ hoạ* có sẵn Tự động, Thấp, Vừa, Cao, Rất cao, hoặc chỉnh riêng từng mục: độ nét, khử răng cưa, bóng đổ, cây đung đưa, hào quang, làm nét, nhân vật chi tiết, và *Ánh sáng đẹp* (chỉ máy bàn). Mỗi mức gồm những gì thì ghi trong `scripts/gfx.gd`, bảng riêng cho điện thoại và máy bàn. Tự động đoán mức đầu theo tên chip, rồi vừa đánh vừa đo: giật thì hạ, dư sức lâu thì lên. Tắt *Cây đung đưa* thì đất, cây, nhà chỉ vẽ một lần làm nền (`view/still.gd`) nên nhẹ máy nhất, đổi lại màn hình không rung; lúc đang kéo hay phóng bản đồ thì vẫn phải vẽ lại hết. Độ gắt của lớp làm nét là `power` trong `sharpen.gdshader`. *Ánh sáng đẹp* gồm bóng khe (`crease.gdshader`), nước phản chiếu, vân đất nổi, nắng xuyên lá, ánh hắt, chỉnh màu, thêm cỏ sỏi ven đường; bật sẵn ở mức Cao và Rất cao. Phần này nằm trong các đoạn `#ifdef RICH`, điện thoại dùng bản không có nên không nặng thêm.
Xem cận cảnh nhân vật: `godot --path . --script res://tests/portrait.gd -- anh.png hero,hero_son,king`.

**Đổi tỉ lệ người** (đầu to nhỏ, chân tay dài ngắn): sửa `HEAD`, `LEG`, `TRUNK`, `ARM`, `SLIM` ở đầu `cast.gd` rồi đúc lại **tất cả**. Mô hình KayKit gốc không bị sửa. Muốn một nhân vật to con hơn (như Quỷ Núi) thì ghi `bulk` cho riêng nhân vật đó trong `CAST`, chỉ phải đúc lại nhân vật đó.

**Đổi kiểu ngã:** người và quái ở `tools/falls.gd` (đúc bằng `bake_cast.gd` như trên), sói ở `tools/bake_wolf.gd`, đúc bằng
`godot --headless --path . --script res://tools/bake_wolf.gd`, dơi thì `bake_bat.gd`. Tất cả mô phỏng cái xác rơi theo vật lý (`tools/ragdoll.gd`) lúc đúc rồi ghi thành động tác, nên lúc chơi không tốn máy.
Con nào dùng kiểu nào thì chọn theo đòn kết liễu, ở `_death` trong `actor.gd` và `die` trong `wolf.gd`, `bat.gd`. Riêng tướng và trùm có bảng `FAINTS`, `BIG_FALLS` ở đầu `actor.gd`.

## Thêm màn chơi
Danh sách màn nằm ở bảng `LEVELS` trong `tools/make_levels.py`: tên, kiểu đường, số đợt, luật riêng (đêm, mưa giông, ít mạng, ít vàng, quái dồn dập, cấm tháp, nước dâng, núi lửa).
```
python tools/make_levels.py --anh xem.png                                              (sinh màn, kèm ảnh xem nhanh; cần Pillow)
godot --headless --path . --script res://tools/tune_levels.gd -- 3 4 > log.txt         (bot chơi thử màn thứ 4, 5 để tìm độ khó)
godot --headless --path . --script res://tools/tune_levels.gd -- suc bo=archer,barracks,mage 24 > log.txt   (đo sức đội hình; "bo=archer,mage" ép bộ nhà, "n0" / "n1" ép nhánh, "khong_chieu" không mua chiêu nhà)
python tools/make_levels.py --hp log.txt                                               (ghi độ khó vào dữ liệu)
godot --headless --path . --script res://tests/levels_check.gd                         (soát lại mọi màn)
```

## Test tự động
Đẩy code lên GitHub thì `.github/workflows/kiem-tra.yml` tự chạy năm bài test không cần hình, đủ cả 50 màn. Bài nào gặp lỗi script cũng tính là hỏng.
Máy mới lấy code về thì phải nạp tài nguyên một lần trước khi chạy test: `godot --headless --path . --import`.
```
godot --headless --path . --script res://tests/smoke.gd -- 9      (số thứ tự màn, 0 đến 39)
godot --headless --path . --script res://tests/levels_check.gd
godot --headless --path . --script res://tests/audio_check.gd
godot --headless --path . --script res://tests/lang_check.gd       (bản dịch, đổi ngôn ngữ)
godot --headless --path . --script res://tests/touch_check.gd      (chạm tay, các cỡ màn hình điện thoại và tablet)
godot --headless --path . --script res://tests/save_check.gd       (lưu ván đang đánh, tệp hỏng)
godot --path . --fixed-fps 60 --script res://tests/view_check.gd -- 0      (phần hình, mở cửa sổ khoảng nửa phút)
godot --path . --script res://tests/screenshot.gd -- anh.png 9
godot --path . --resolution 2400x1080 --script res://tests/cost.gd -- 13      (cấu hình điện thoại: từng phần của khung hình tốn bao nhiêu GPU)
```

## Xuất lại file .exe
Code vào tới `main` và test đạt thì GitHub tự đóng gói rồi thay bản ở mục Releases, không cần chép file zip vào repo nữa. Muốn tự xuất trên máy:
```
godot --headless --path . --export-release "Windows" build/ThanhLuyCuoiCung.exe
```

## Xuất bản Android
Cần bộ xuất bản (export templates) đúng phiên bản Godot, JDK 17 và Android SDK, khai đường dẫn trong **Editor Settings → Export → Android**. Khóa ký đưa qua biến môi trường, không ghi vào repo:
```
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=... GODOT_ANDROID_KEYSTORE_RELEASE_USER=... GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=... \
godot --headless --path . --export-release "Android" build/ThanhLuyCuoiCung.apk
```
Bản mới phải ký cùng một khóa với bản cũ thì mới cài đè được, và mỗi lần phát hành nhớ tăng `version/code` trong `export_presets.cfg`. Bộ điều nhịp khung hình của Godot (Swappy) đang tắt vì bật lên thì máy ảo Android đen màn hình.

**Google Play** nhận tệp AAB chứ không nhận APK, đóng bằng preset `Google Play` (dùng Gradle, lần đầu phải tải thư viện nên lâu). Lần đầu thêm `--install-android-build-template` để Godot bày thư mục `android/` (không đưa vào repo). Bộ xuất bản phải có `android_source.zip`:
```
godot --headless --path . --install-android-build-template --export-release "Google Play" build/TheLastCitadel.aab
```
Khóa tải lên của Play khác khóa ký APK chép tay, nên máy đang có bản chép tay phải gỡ ra mới cài bản trên Play được, và tiến trình không theo sang.

Điện thoại nóng chủ yếu vì phần vẽ, nên bản Android dựng cây cối, trụ, mặt đất bằng mô hình bản nhẹ (`View3D.lite`, `mesh_kit.gd`), giới hạn số hình (`pace()` trong `game.gd`), còn lại theo mức đồ hoạ (`gfx.gd`). Mức có cây đung đưa thì nền (đất, cây, nhà) chỉ chụp lại 8 lần mỗi giây, ở giữa thì hoà dần ảnh cũ sang ảnh mới nên cây vẫn lay mượt (`still.gd`); rung màn hình thì chỉ xê cả khung hình vài điểm ảnh (`_slide()` trong `view3d.gd`) để khỏi phải vẽ lại nền; còn quân, trụ và hiệu ứng vẫn vẽ đủ số hình; mức bóng Thấp thì không cho mặt trời đổ bóng mà đặt đĩa tròn mềm dưới chân mọi thứ (`blobs.gd`); máy nào chụp như vậy mà tụt hình thì game tự về cách vẽ thẳng (`_watch_sway()` trong `game.gd`). Chip yếu như Adreno 610 bị hệ thống ngắt nếu một lượt vẽ quá vài giây, nên việc vẽ sẵn mặt đất và bảng biểu tượng phải chia thành dải, mỗi khung hình một dải. Thêm mô hình mới thì xem lại số tam giác bằng `tests/cost.gd`. Tiếng động là tệp ogg nhưng lúc mở game được bung sẵn ra bộ nhớ ở luồng nền (`_unpack()` trong `audio.gd`), vì mỗi lần phát thẳng tệp ogg mất gần nửa mili giây.

## Phông chữ
Tên và tiêu đề: Protest Riot. Chữ thường: Alegreya Sans Bold. Cả hai theo giấy phép SIL Open Font License 1.1, bản đầy đủ trong `fonts/`.

## Nguồn mô hình
Thân và động tác nhân vật: KayKit Adventurers và KayKit Skeletons của Kay Lousberg, giấy phép CC0 (dùng tự do, kể cả thương mại).
Giấy phép kèm trong `models/kaykit/`. Nón lá, giáp, vũ khí, tháp, địa hình, sói, dơi tạo bằng code trong dự án này. Nguồn âm thanh: xem `audio/NGUON.md`.
