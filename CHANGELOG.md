# Changelog

## 1.0.1 (Alpha)

### Tối ưu
- Cửa sổ có LOD: nhà gần (trong 260 m) có đầy đủ cửa sổ, nhà xa chỉ có khối tường. Số tam giác trong tầm nhìn giảm gần một nửa.
- Xe của người chơi gộp thành một mesh (một draw call mỗi loại xe). Xe NPC dùng MultiMesh: cả đàn vẽ trong một draw call.
- Số draw call mỗi frame giảm từ khoảng 170 xuống khoảng 55.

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

### Sửa thêm
- Đường giao nhau, nhà và xe hiển thị đúng từ mọi góc: thứ tự đỉnh đã được đổi theo quy ước mặt trước của Godot (kim đồng hồ). Trước đó mặt ngoài bị cull.
- Nhà vẽ hai mặt, nên tường không biến mất khi camera ở gần hoặc đi vào trong chân đế.
- Nhà gom theo ô 3×3 khối: số node giảm từ khoảng 676 xuống khoảng 129.
- Minimap: lớp nền được cache thành texture, không vẽ lại mỗi frame.

### Tối ưu
- Vẽ 3D mỗi frame giảm từ khoảng 15 ms xuống khoảng 4.6 ms (đo trên phần mềm).

### Khác bản Rust
- Lưu game ở thư mục dữ liệu của Godot thay cho `%APPDATA%`.
- Discord Rich Presence chưa port.
