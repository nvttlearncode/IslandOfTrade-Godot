# Đảo Trung Chuyển — Khung project Godot

## Cách mở project
1. Cài Godot 4.3+ (bản Standard, không cần .NET) từ https://godotengine.org/download
2. Mở Godot → Import → chọn file `project.godot` trong thư mục này.
3. Cài extension **godot-tools** trong VSCode để code GDScript có gợi ý/debug ngay trong VSCode, trong khi vẫn dùng Godot editor để dựng UI (scene, nút bấm, layout).

## Những gì đã có
- `scripts/data/ItemDatabase.gd` — 21 mặt hàng, giá trần, hạn sử dụng.
- `scripts/data/RegionDatabase.gd` — 6 vùng miền + mặt hàng đặc trưng (cần bạn tinh chỉnh thêm cho đúng ý).
- `scripts/data/ForecastDatabase.gd` — kho mẫu câu dự báo theo vùng (bổ sung thêm câu tùy ý).
- `scripts/core/InventoryLot.gd` — 1 lô hàng trong kho (giá vốn trung bình, hạn sử dụng theo lượt).
- `scripts/core/Warehouse.gd` — kho chứa, nâng cấp, xử lý hết hạn mỗi lượt.
- `scripts/core/Ship.gd` — sinh mặt hàng + giá 3 lớp cho một tàu buôn khi ghé bến.
- `scripts/core/DockManager.gd` — level bến, thời gian neo, roll tàu buôn nô lệ.
- `scripts/core/ReputationManager.gd` — điểm uy tín, thời gian chờ tàu.
- `scripts/core/HiddenLand.gd` — 10 vùng đất ẩn, mở khóa, trồng trọt/thu hoạch.
- `scripts/autoload/GameData.gd` — trạng thái toàn cục (autoload, truy cập từ mọi script).
- `scripts/autoload/SaveManager.gd` — lưu/tải bằng JSON, kích hoạt qua nút Save thủ công.
- `scripts/autoload/ForecastManager.gd` — quản lý dự báo hiện hành từng vùng, tự đổi câu khi tàu vùng đó rời bến.
- `scenes/Main.tscn` + `scripts/ui/Main.gd` — **màn bến tàu hoàn chỉnh**: dock slots động theo level, đếm giờ, mở gian hàng mua/bán, bảng tin tức 6 vùng (nút "📜 Tin tức các vùng"), xử lý phạt 20% khi hủy ngang giao dịch mua, tính điểm uy tín khi tàu rời.

## Việc cần làm tiếp
1. Màn đảo (10 ô đất): giao diện mở khóa, chọn mặt hàng trồng trọt, hiển thị nhân công (nô lệ) đã gán.
2. Màn kho + màn nâng cấp bến/kho/nhà.
3. Lời thoại thuyền trưởng khi tàu đã ghé bến (gợi ý thêm ngoài tin tức bảng dự báo).
4. Thông báo lỗi UI (không đủ tiền, kho đầy, hàng sắp hết hạn...).
5. **Âm thanh & pixel art**: thêm AudioStreamPlayer cho nhạc nền/hiệu ứng, import sprite pixel art vào `assets/` (hiện toàn bộ UI dùng Label/Button/Panel mặc định của Godot).
6. **Xuất APK**: Project → Export → thêm preset Android (cần cài Android SDK + export template, Godot có hướng dẫn riêng khi bạn bấm "Manage Export Templates").

File thiết kế đầy đủ nằm ở `GDD_Trading_Island.md` (được gửi kèm cùng project này) — dùng làm tài liệu tham chiếu khi code tiếp UI và các hệ thống còn thiếu.
