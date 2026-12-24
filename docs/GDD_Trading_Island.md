# Tài liệu thiết kế game — Đảo Trung Chuyển (tên tạm)

## 1. Tổng quan
- Thể loại: mua bán/giao thương + xây dựng + khai phá, chơi đơn (single player), quản lý theo lượt.
- Nền tảng phát triển: Godot Engine (GDScript), code trong VSCode, xuất bản APK Android.
- Đồ họa: pixel art 2D / hình vẽ phẳng đơn giản.
- Âm thanh: nhạc nền cho đảo, hiệu ứng khi mở vùng đất mới, tiếng còi khi tàu neo, (tùy chọn) hiệu ứng thao tác.
- Lưu game: người chơi tự bấm nút Save (không auto-save), đơn giản hóa việc xử lý trạng thái giữa chừng.

## 2. Cốt truyện mở đầu
Nhân vật đi trên một tàu chở hàng hóa/nông sản. Bão ập đến giữa hành trình, tàu phải neo tạm vào một hòn đảo hoang để trú bão nhưng không có điểm neo chắc chắn nên bị đánh dạt và vỡ tan. Sau bão, nhân vật dùng bè nhỏ bơi vào bờ, vớt được vài món hàng hóa trôi dạt cùng một số tiền.

Nhân vật dò dẫm dọc bờ biển, thử tiến sâu vào đảo nhưng nhận ra đảo khá lớn và nguy hiểm — cần thời gian và tài nguyên mới khai phá được. Trong lúc quan sát, nhân vật nhận ra đảo nằm ngay trên tuyến đường của các tàu buôn (và cũng là nơi tàu hay tấp vào trú bão), từ đó nảy ra ý tưởng biến đảo thành một điểm giao dịch trung gian.

Ngày hôm sau, một tàu buôn thật sự ghé đảo. Chủ tàu ngỏ ý mua lại hàng hóa nhân vật vớt được; đồng thời nhân vật nhận thấy vài mặt hàng trên tàu đó đang rẻ, nảy sinh ý định mua vào để bán lại cho tàu khác với giá cao hơn sau này — đặt nền móng cho toàn bộ vòng lặp gameplay.

Bối cảnh: thời kỳ tư bản phương Tây phát triển mạnh, tàu buôn các nước đi khắp nơi.

## 3. Vòng lặp gameplay cốt lõi
1. Tàu buôn ghé bến → hiển thị vùng xuất xứ + bảng giá 8-12 mặt hàng.
2. Người chơi đọc thông tin dự báo kinh tế/mùa vụ của各 vùng, quyết định mua/bán trong thời gian tàu neo.
3. Tàu rời bến → reset ngữ cảnh kinh tế vùng đó → chờ tàu tiếp theo (thời gian chờ phụ thuộc điểm uy tín).
4. Dùng lợi nhuận để: nâng cấp bến tàu, nâng cấp kho chứa, mở vùng đất ẩn trên đảo, nâng cấp nhà.
5. Vùng đất ẩn mở ra dùng để trồng trọt/chế biến, tạo thêm nguồn hàng chủ động không cần mua từ tàu.
6. Mở xong 10 vùng đất ẩn → hoàn thành nội dung cơ bản.

## 4. Hệ thống vùng miền (6 vùng)
Trung Quốc, Ả Rập, Châu Phi, Châu Âu, Châu Mỹ, Ấn Độ.

- Mỗi vùng có tập mặt hàng đặc trưng (tự sản xuất) và tập mặt hàng phải nhập.
- Tàu của một vùng có thể mang theo hàng tồn/mua được từ vùng khác (đảo là điểm trung chuyển), ví dụ tàu Trung Quốc ghé sau khi đã qua Châu Âu sẽ có cả hàng tồn lẫn hàng mua rẻ từ Châu Âu.
- Ví dụ cơ chế dự báo: một vùng bội thu mặt hàng A nhưng mất mùa mặt hàng B → người chơi tranh thủ mua B từ vùng khác để bán lại giá cao khi tàu vùng đó ghé, đồng thời gom A giá thấp để bán cho vùng khác đang cần.
- Sau khi tàu của một vùng rời bến, bối cảnh kinh tế vùng đó reset lại. Tàu nô lệ là ngoại lệ: chỉ buôn nô lệ nên không làm đổi tin tức/bối cảnh Châu Phi.

## 5. Danh sách mặt hàng (21 loại) & thông số

| Mặt hàng | Giá trần (cent) | Hạn sử dụng (lượt tàu) |
|---|---|---|
| Muối | 100 | 18 |
| Đường | 110 | 6 (ngắn nhất) |
| Lúa | 160 | 8 |
| Thuốc lá | 220 | 11 |
| Bông | 200 | 12 |
| Than | 250 | 17 |
| Gỗ | 280 | 16 |
| Cà phê | 320 | 9 |
| Trà | 450 | 10 |
| Đồ thủy tinh | 550 | 15 |
| Gia vị | 650 | 10 |
| Dược liệu | 700 | 9 |
| Thuốc súng | 800 | 12 |
| Rượu | 1000 | 11 |
| Lụa | 1100 | 12 |
| Đồng hồ cơ | 1350 | 13 |
| Bạc | 1500 | 13 |
| Vũ khí | 1750 | 14 |
| Trang sức | 2500 | 17 |
| Vàng | 3000 | 18 |
| Nô lệ | 10.000 | Không áp dụng — mặt hàng đặc biệt |

Quy tắc chung: mặt hàng giá ≥2000 cent có hạn sử dụng cao hơn nhóm còn lại; các mặt hàng khác được phân bổ ngẫu nhiên hợp lý trong khoảng 8-18 lượt.

### Cơ chế hạn sử dụng
- Hạn tính theo wave tàu ghé (không theo thời gian thực). Một wave có 1/2/3 tàu vẫn chỉ tính là 1 lượt; hạn bắt đầu từ wave mua đầu tiên của lô hàng đó.
- Giá vốn lưu theo giá trung bình đơn giản của tất cả các lần mua (không tính trọng số theo số lượng).
- Hết hạn mà chưa bán: toàn bộ số lượng biến mất, chỉ nhận được 1/3 giá trung bình mua vào.
- Bán tháo chủ động trước hạn cho tàu đang neo: 1/2 giá trung bình mua vào nếu tàu không thu mua mặt hàng đó; theo đúng giá tàu niêm yết nếu tàu có thu mua.

## 6. Cơ chế giá cả trên tàu
Giá một mặt hàng trên tàu được tính qua 3 lớp:

1. **Giá trần cố định** (bảng ở mục 5) — mốc tham chiếu.
2. **Dao động ngẫu nhiên nền theo vùng**: tăng tối đa 30% / giảm tối đa 20% giá trần. Với tàu Trung Quốc cụ thể: mặt hàng Trung Quốc tự sản xuất được ở thời điểm đó → chỉ giảm ngẫu nhiên (5/10/15/20%); mặt hàng phải nhập → chỉ tăng ngẫu nhiên (5/10/15/20/25/30%). (Áp dụng tương tự về nguyên lý cho 5 vùng còn lại, tùy đặc sản từng vùng.)
3. **Giá bất thường theo sự kiện mùa vụ**: khi có tin mất mùa/thiếu hàng ở một vùng, giá mua mặt hàng đó tại tàu vùng đó tăng thêm 100%-400% trên giá đã tính ở bước 2. Mỗi lượt tàu tối đa 4 mặt hàng bị ảnh hưởng kiểu này, số lượng ngẫu nhiên 0-4 (có thể không có mặt hàng nào).

Ghi chú khác:
- Giá mua và giá bán trên tàu là MỘT giá chung (không tách gian mua/gian bán).
- Mỗi tàu trưng bày ngẫu nhiên 8-12 mặt hàng trong 21 loại, với tỉ lệ 50% mặt hàng đặc trưng vùng đó + 50% mặt hàng từ vùng khác.

## 7. Bến tàu
- Level 1 (1 bến): mở mặc định, tàu neo 30 giây rồi rời.
- Level 2 (2 bến, tốn 50.000 cent): 2 tàu ghé cùng lúc, tất cả neo 55 giây rồi cùng rời.
- Level 3 (3 bến, tốn 150.000 cent): 3 tàu ghé cùng lúc, tất cả neo 70 giây rồi cùng rời.
- Nhấn vào tàu đang neo → mở giao diện gian hàng của tàu đó.
- Nếu tàu rời khi đang giao dịch:
  - Đang ở menu Bán → hoàn tiền 100%.
  - Đang ở menu Mua, đang kéo thanh số lượng → mất 20% số tiền tương ứng số lượng đang chọn, không nhận hàng.

## 8. Điểm uy tín (0-10)
Quyết định thời gian chờ tàu mới ghé sau khi tàu trước rời:

| Điểm | Thời gian chờ |
|---|---|
| 9-10 | 5 giây |
| 7-8 | 10 giây |
| ... | +5s mỗi bậc thấp hơn |
| 1 | 30 giây |
| 0 | 45 giây |

- Giảm 1 điểm: có tàu ghé nhưng không giao dịch gì trước khi tàu rời.
- Tăng 1 điểm: thực hiện giao dịch ở 2 lượt tàu ghé liên tiếp tiếp theo.
- Ở mức 0, có thể chi 20.000 cent để mua lại uy tín lên mức 1.

## 9. Kho chứa
- Giới hạn tổng số lượng (không phân biệt loại hàng), mặc định tối đa 100.
- Nâng cấp +25 slot/lần, giá lần đầu 40.000 cent, mỗi lần sau tăng 20% so với lần liền trước, dừng ở mức tối đa 2000.
- Mua vào không giới hạn số lượng mỗi loại, chỉ giới hạn bởi chỗ trống còn lại trong kho.

## 10. Hòn đảo & 10 vùng đất ẩn
Cấu trúc: bãi biển (bến tàu) → nhà (nâng cấp bằng cent) → 10 vùng đất ẩn.

- Giá mở vùng đất ẩn: vùng đầu 10.000 cent, mỗi vùng sau gấp đôi giá vùng trước (10.000 → 20.000 → 40.000 → ...).
- Điều kiện kèm theo: 1-2 nô lệ ngẫu nhiên (nô lệ chỉ mua được từ tàu buôn nô lệ, không bán lại được).
- Sau khi mở, người chơi chọn vùng đất trồng/chế biến mặt hàng gì (menu chọn), nô lệ dùng để mở khóa ở lại làm nhân công tại đó.
- Mở xong 10/10 vùng đất → hoàn thành nội dung cơ bản của game.

### Bảng sản lượng đề xuất (tính theo mặc định 1 bến; số bến tăng thì sản lượng tăng theo tỉ lệ tương ứng, xem ví dụ lúa). Sản phẩm tự động nhập vào kho nếu còn chỗ; nếu kho đầy thì phần vượt quá bị bỏ qua.

| Mặt hàng | Chu kỳ (lượt tàu) | Sản lượng/chu kỳ |
|---|---|---|
| Lúa / Bông / Thuốc lá | 3 | 2 |
| Cà phê | 4 | 2 |
| Đồ thủy tinh / Dược liệu | 4 | 1 |
| Rượu | 5 | 1 |
| Đồng hồ cơ / Trang sức | 6 | 1 |

Ví dụ tham chiếu: mặc định (1 bến) sau 3 lượt tàu thu 2 đơn vị lúa; khi có 3 bến thì sau 3 lượt tàu thu 3 đơn vị lúa.

## 11. Nô lệ — mặt hàng đặc biệt
- Chỉ đến từ tàu buôn Châu Phi.
- Chỉ xuất hiện sau khi đã mở bến số 2, và chỉ neo tại bến số 2 (không xuất hiện ở bến số 1).
- Tần suất thấp: ~10% số wave có bến số 2, đảm bảo tối thiểu 1 chuyến trong mỗi 15 wave.
- Không thể bán lại; công dụng duy nhất là làm điều kiện mở khóa vùng đất ẩn (kèm cent), sau đó ở lại làm nhân công.

## 12. Hệ thống dự báo mùa vụ (đã chốt)
- Có một bảng tin tức hiển thị bên ngoài đảo (không cần mở gian hàng tàu), liệt kê tin tức hiện hành của cả 6 vùng cùng lúc.
- Mỗi tin tức là một câu văn phong gợi ý chung chung (không nói thẳng mặt hàng/phần trăm), người chơi tự suy luận mặt hàng liên quan. Ví dụ: thiên tai/mất mùa → gợi ý giá nông sản vùng đó tăng; vua chuẩn bị chinh chiến → gợi ý giá vũ khí/thuốc súng tăng.
- Mỗi tin chỉ áp dụng cho 1 lượt tàu đến của đúng vùng đó; sau khi tàu vùng đó đến và rời đi, tin được đổi sang một câu khác (ngẫu nhiên từ kho mẫu).
- Khi tàu đã ghé bến, thuyền trưởng có thể có thêm lời thoại ngắn gợi ý thêm (ví dụ "chúng tôi đang cần lượng lớn nông sản", hoặc "vừa mua được trang sức từ Châu Âu, muốn đổi lấy nông sản") để người chơi đối chiếu với tin tức đã đọc trước đó.
- Khi có nhiều bến (level 2, 3), tàu của CÙNG một vùng vẫn có thể xuất hiện đồng thời ở các bến khác nhau (mặt hàng trên mỗi tàu vẫn có thể khác nhau).

## 13. Việc còn để ngỏ / cần quyết định thêm khi code
- Lời thoại cụ thể của thuyền trưyền khi tàu đã ghé bến (gợi ý thêm ngoài tin tức) — hiện mới có ví dụ minh hoạ, chưa có kho câu đầy đủ.
- Chi tiết đặc sản/nhu cầu cụ thể của 5 vùng còn lại (ngoài Trung Quốc) cho lớp giá nền — áp dụng nguyên lý tương tự mục 6.
- Thông báo lỗi UI khi không đủ tiền / kho đầy.
