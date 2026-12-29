# The Skyline

**Phiên bản: Alpha 1.0.7**

Game lái xe thế giới mở. Lái ô tô, xe máy, máy bay, trực thăng và xe tăng quanh một thành phố 3D.

Bản gốc viết bằng Rust + Macroquad. Bản này được port sang **Godot 4.8** (GDScript).

![Ảnh chụp cảnh lái xe](docs/screenshot-drive.png)

![Giao lộ trong thành phố](docs/screenshot-intersection.png)

## Tải về

Bản Alpha 1.0.7 là bản chơi thử đầu tiên. Có thể còn lỗi và thiếu tính năng, xem mục *Đã biết* bên dưới.

Xem mục **Releases** trên GitHub để tải bản build cho Windows và Linux. Không cần cài đặt thêm.

## Chạy từ mã nguồn

Yêu cầu:
- [Godot 4.8](https://godotengine.org/download) (bản chuẩn, không cần bản .NET)
- GPU hỗ trợ OpenGL 3.3 trở lên (renderer GL Compatibility)

Các bước:
1. Clone repo, rồi mở thư mục bằng Godot 4.8 (chọn **Import** và trỏ tới `project.godot`).
2. Chờ Godot import xong tài nguyên (lần đầu sẽ mất một lúc).
3. Nhấn **F5**. Scene chính là `scenes/main.tscn`.

## Chất lượng đồ hoạ

Vào **Cài đặt** > **Chất lượng đồ hoạ** để chọn Thấp, Vừa, Cao hoặc **Eco-Boost**. Bật **Thấp** cho máy yếu. **Eco-Boost** giữ hình đẹp và tự điều chỉnh để FPS ổn định như Intel HD 4000. Lựa chọn được lưu trong `user://settings.cfg`.

## Điều khiển

| Phím | Tác dụng |
|---|---|
| W / S | Ga / phanh lùi (máy bay: ngóc / cúi đầu) |
| A / D | Lái trái / phải (máy bay: nghiêng cánh) |
| Up / Down | Mũi máy bay lên / xuống |
| Space | Phanh tay |
| Ctrl | Chạy bộ (tốn thể lực) |
| E | Lên / xuống xe, mua hàng, thang máy, giúp dân |
| X / Z | Lên số / xuống số |
| T | Bật/tắt số tự động (đi bộ: mở chat) |
| F | Bắn đạn xe tăng |
| R | Hồi phục phương tiện (đi bộ: nạp đạn) |
| 1 | Trang bị / cất súng (đi bộ) |
| Chuột trái | Bắn (đi bộ có súng), hoặc dịch chuyển khi nhấn vào minimap |
| V | Đổi góc nhìn |
| P / M / O | Lấy/cất điện thoại / đổi máy / gập máy |
| I | Kho đồ |
| H | Còi (xe mặt đất) |
| Shift + D + F12 | Bật/tắt dev mode |
| Esc | Lưu và về menu |

## Luật chơi

- **Ô tô, xe máy, xe tăng** có hộp số 4 cấp. Giữ W để tốc độ tăng dần, đạt giới hạn của số hiện tại thì phải lên số.
- **Máy bay và trực thăng** không có số, điều khiển bằng ga. Lao xuống quá mạnh hoặc đâm nhà sẽ rơi, bấm R để hồi phục.
- **Xe tăng** bắn phá nhà. Mỗi tòa có 150 máu, trúng trực tiếp 2 phát mới sập.
- **Va chạm NPC:** xe mặt đất đâm xe NPC sẽ bật lại, xe NPC bị hất văng.
- **Nghề:** dùng điện thoại (P) để nhận việc taxi, shipper hoặc cứu hộ.
- **Truy nã:** bắn dân thường sẽ bị truy nã. Công an sẽ đuổi và bắt bạn về đồn. Nợ phạt không trả thì bị giam.

## Cấu trúc thư mục

```
project.godot        # Cấu hình dự án, Input Map
export_presets.cfg   # Cấu hình xuất bản Windows và Linux
scenes/              # Scene: main (chạy game), model_viewer, city_preview, models/
scripts/             # Toàn bộ mã GDScript (xem bên dưới)
assets/              # Model OBJ, âm thanh, font, icon, ảnh
tests/               # Kiểm tra tự động (xem bên dưới)
```

Phần mã nằm trong `scripts/`:
- `main.gd`: vòng lặp chính, âm thanh, chuyển màn hình.
- `game.gd` và các file `game_*.gd`: trạng thái game, lái xe, công an, thế giới, cửa hàng, thiên tai, vẽ 3D và HUD.
- `vehicle.gd`, `city.gd`, `building.gd`, `player.gd`, `civilian.gd`, `cop.gd`, `traffic.gd`: các thực thể trong game.
- `render.gd`, `shadow.gd`, `mesh_builder.gd`, `obj.gd`: dựng hình và đổ bóng.
- `menu.gd`, `hud.gd`, `minimap.gd`, `fade.gd`: giao diện.

## Kiểm tra tự động

Chạy từ thư mục project:

```
godot --headless --path . --script res://tests/audit_rules.gd
godot --headless --path . --script res://tests/geometry_equivalence.gd
```

`audit_rules.gd` kiểm tra 48 quy tắc gameplay (hộp số, tiền phạt, nhà tù, cửa hàng, hồi sinh, nhiệm vụ, tỉ lệ thiên tai...). `geometry_equivalence.gd` kiểm tra hình học dựng hộp không đổi sau khi tối ưu.

## Xuất bản bản build

Trong Godot, mở **Project → Export**, chọn preset **Windows Desktop** hoặc **Linux**, rồi nhấn **Export Project**. Lần đầu cần cài export templates của Godot 4.8 (**Editor → Manage Export Templates**).

Bản macOS chưa có preset vì cần máy Mac để ký và notarize.

## Ghi chú port

Đây là bản port từ Rust/Macroquad. Các điểm khác biệt so với bản gốc:

- **Lưu game** nằm trong thư mục dữ liệu người dùng của Godot (`user://save.txt`), không phải `%APPDATA%\TheSkyline`.
- **Discord Rich Presence chưa được port.** Bản Rust có tính năng này, nhưng Godot không có sẵn và cần GDExtension. Hiện `discord.gd` chỉ giữ API.
- **Trực thăng** được sinh bằng code (không có file OBJ) và vẫn vẽ bằng CPU.
- **Kính** của hai model nhà `house_flat` và `house_wide` chưa được khôi phục.
- **Đổ bóng** dùng vật liệu không chiếu sáng với màu tính sẵn. Xe dùng vật liệu không chiếu sáng với màu từ file MTL, nên trông phẳng hơn bản Rust.
- **Ngẫu nhiên** khác bản Rust, nên thành phố và hành vi NPC không giống hệt bản gốc dù cùng hạt giống.

## Đã biết (Alpha 1.0.7)

- Discord Rich Presence chưa có.
- Trực thăng chưa có model riêng, vẫn vẽ bằng code.
- Kính của hai model nhà `house_flat` và `house_wide` chưa khôi phục.
- Xe không có ánh sáng đổ bóng theo mặt (màu phẳng).
- Bản macOS chưa có.

## Tài nguyên và giấy phép

- **Font:** [Be Vietnam Pro](https://github.com/bettergui/BeVietnamPro), giấy phép SIL Open Font License 1.1 (xem `assets/fonts/OFL.txt`).
- **Âm thanh và nhạc, model và ảnh:** xem `ASSETS.md`.
- **Mã nguồn:** chưa có giấy phép. Xem `LICENSE` khi được thêm vào.

## Ghi công

**The Skyline Team**

- EzimerMC: Header Developer - Code/Model/Test
- MinhbaoGDVN: Owner - Code/Model/Test
