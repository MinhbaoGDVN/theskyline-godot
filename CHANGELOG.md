# Changelog

## 1.0.1 (Alpha) – tối ưu hiệu năng

### Sửa
- Đường giao nhau, nhà và xe hiển thị đúng từ mọi góc. Nguyên nhân: thứ tự đỉnh ngược với quy ước mặt trước của Godot (kim đồng hồ), nên mặt ngoài bị cull.
- Mọi tam giác đã được kiểm tra thứ tự đỉnh, và bật lại back-face culling để giảm tải GPU.

### Tối ưu
- Nhà được gom theo ô 3×3 khối: số node giảm từ khoảng 676 xuống khoảng 129, số draw call giảm.
- Minimap: lớp nền (đường, nhà) được vẽ một lần thành texture, chỉ dựng lại khi thành phố thay đổi.
- Mô hình xe và NPC dùng scene có sẵn; dân thường và hộp dựng bằng biến đổi 8 góc thay vì 36 đỉnh.
- Tổng thời gian vẽ 3D trên CPU giảm từ khoảng 15 ms xuống khoảng 8 ms (đo trên phần mềm).

## 1.0.0 (Alpha)

## 1.0.0 (Alpha)

Bản port đầu tiên sang Godot 4.8 từ bản Rust/Macroquad 0.3.0.

### Đã có
- Toàn bộ thành phố: đường lưới, nhà các loại, công trình đặc biệt, sân bay, căn cứ quân sự, bốn thị trấn ngoại ô.
- Lái ô tô, xe máy, máy bay, xe tăng, trực thăng. Hộp số, va chạm, phá nhà.
- Đi bộ, súng, truy nã, công an, nhà tù, nợ phạt.
- Nghề: taxi, shipper, cứu hộ qua điện thoại. Nhiệm vụ bay tới cột vàng.
- Cửa hàng, thang máy, dịch chuyển qua minimap, dân thường cần giúp.
- Thiên tai (hoả hoạn, chiến tranh, giông sét), thời tiết và ngày đêm.
- Lưu và nạp game, sao lưu tự động.
- Menu, cài đặt âm lượng, credit.

### Sửa trong bản Alpha
- Đường và nhà không hiện từ một số góc: tắt cull mặt sau cho mesh tự dựng và xe.
- Nhà trông trong suốt: cùng nguyên nhân trên.
- Z-fighting ở giao lộ đường, cửa nhà, thập đỏ trạm xá: lệch cao độ các mặt.
- Bóng nhà vẽ hai lần.
- Xe và NPC tối đen trong scene xem trước.

### Tối ưu
- Vẽ 3D mỗi frame giảm từ khoảng 15 ms xuống khoảng 4.6 ms (đo trên phần mềm).

### Khác bản Rust
- Lưu game ở thư mục dữ liệu của Godot thay cho `%APPDATA%`.
- Discord Rich Presence chưa port.
