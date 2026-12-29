# Changelog

## 1.0.7 (Alpha)

### Đồ hoạ và model
- Màu rất tươi: xe, nhà, cây, đường, vỉa hè và công viên đều được tăng độ bão hoà và độ sáng.
- Model nhân vật, dân thường, công an, đồng xu, quầy hàng, bảng dịch vụ, thang máy và cờ đường phố đều có file `.obj`.
- Dân thường có màu áo, quần, tóc riêng cho từng người.
- Ô tô có thêm lưới tản nhiệt, cánh lướt đuôi và gương chiếu hậu.
- Đường phố có cờ và cây ở vỉa hè.

## 1.0.6 (Alpha)

### Giao diện
- Cài đặt chia thành ba tab rõ ràng: Âm thanh, Điều khiển, Hiển thị.
- Bảng màu xanh dương đồng bộ trên toàn bộ menu, bỏ màu vàng.
- Có animation: các nút trượt vào khi mở menu, các hàng trong Cài đặt hiện lần lượt, nút đang chọn có hiệu ứng sáng nhịp nhàng.

### Sửa
- Cửa sổ game không còn viền đen hai bên khi phóng to: giao diện lấp đầy cửa sổ.

## 1.0.5 (Alpha)

### Thêm
- Chế độ **Eco-Boost** trong Chất lượng đồ hoạ: hình đẹp như mức Cao, tự giảm tải khi máy chậm để FPS ổn định.
- Model xe, cột đèn, cây và trực thăng có file `.obj` riêng.

### Giao diện
- Làm đẹp màn hình chờ, Cài đặt và Credit: khung và nút bo góc, viền sáng.
- Credit ghi là **The Skyline Team**, gồm EzimerMC (Header Developer - Code/Model/Test) và MinhbaoGDVN (Owner - Code/Model/Test).

### Hiệu năng
- Model được nạp một lần rồi dùng lại, giảm việc dựng lại mỗi frame.

## 1.0.4 (Alpha)

### Giao diện
- Làm lại HUD: thẻ bo góc có viền, thanh máu và thể lực bo tròn, các trạng thái hiển thị dạng chip.
- Ít chữ hơn: tốc độ và số lớn ở góc trên, phím tắt gọn ở dưới, thông báo dạng viên thuốc.
- Minimap có khung bo góc.

### Đồ hoạ
- Làm lại model ô tô: thân, cabin, kính, bánh xe và đèn pha, đèn hậu.
- Trang trí đường phố: cột đèn ở vỉa hè, cây trong công viên.

### Hiệu năng
- Mức Thấp giảm số xe NPC xuống 8; mức Vừa còn 12.
- Khoảng cách chuyển sang mesh cửa sổ ở mức Vừa ngắn hơn, nên tải GPU thấp hơn 1.0.3.

## 1.0.3 (Alpha)

### Đồ hoạ
- Sương mù theo khoảng cách, màu nền và sương theo thời tiết và giờ trong ngày.
- Ánh sáng mặt trời và ánh sáng bầu trời rõ hơn: mặt hướng lên sáng hơn, các mặt tường có sáng tối khác nhau.
- Mỗi toà nhà có sắc độ hơi khác nhau, thành phố không còn lặp một màu.
- Xe có khối sáng tối (ánh sáng được tính sẵn theo pháp tuyến mô hình).

### Hiệu năng
- Thêm cài đặt **Chất lượng đồ hoạ** (Thấp / Vừa / Cao): điều chỉnh khoảng vẽ, khoảng chuyển sang mesh cửa sổ xa, bóng đổ và số dân thường.
- Mức Thấp giảm khoảng một nửa số tam giác trong tầm nhìn so với mức Vừa.
- Bóng đổ chia theo ô nhà và ẩn ở xa, không còn tô bóng cho toàn thành phố.

### Sửa
- Màn hình Cài đặt: các tiêu đề mục không còn bị nút đè.

## 1.0.2 (Alpha)

### Sửa
- Bản đóng gói (Windows và Linux) bị mất đường, thân nhà, xe cảnh sát và súng: chỉ còn cửa sổ lơ lửng. Nguyên nhân: file OBJ gốc không được đưa vào gói xuất, nên mã đọc ra chuỗi rỗng. Đã thêm bản sao văn bản `assets/data/*.objtxt` và cấu hình xuất đóng gói các file này cùng `*.mtl`.
- Bản chạy trong editor không bị ảnh hưởng.

## 1.0.1 (Alpha)

### Tối ưu
- Nhà được gom theo ô (mỗi khối một ô), mỗi ô là một mesh và được ẩn theo khung nhìn và khoảng vẽ.
- Khoảng vẽ mức Thấp và Vừa được rút ngắn để giảm tải.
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
