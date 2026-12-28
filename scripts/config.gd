# Ported from: src/.config
# Ghi chú khác biệt:
#   - Rust dùng `pub const` và `pub fn` trong module. GDScript dùng `const`
#     và `static func` trong script có `class_name`. Truy cập: Config.TÊN
#   - usize / i32 -> int, f32 -> float. Giá trị giữ nguyên 100%.
class_name Config
extends RefCounted

## Kích thước một khối (khoảng cách giữa hai trục đường), đơn vị ~ mét
const BLOCK: float = 80.0
## Độ rộng đường hai làn (khoảng 8 m, gần đúng với đường thật so với xe 4,2 m)
const ROAD: float = 20.0
## Số đường mỗi phía tính từ tâm
const GRID_N: int = 6
## Biên thành phố
const EXT: float = 480.0
## Giới hạn bản đồ cho phương tiện
const WORLD_LIMIT: float = 1900.0
## Máu mỗi tòa nhà
const BUILDING_HP: float = 150.0
## Sát thương trực tiếp khi đạn trúng tòa nhà
const DIRECT_DAMAGE: float = 80.0
## Bán kính ảnh hưởng của vụ nổ
const BLAST_RADIUS: float = 6.0
## Số xe NPC tối đa
const TRAFFIC_COUNT: int = 16
## Khoảng cách vẽ tối đa
## Khoảng vẽ mặc định (mức Cao); mức thực tế lấy từ Quality.draw_dist()
const DRAW_DIST: float = 1500.0


## Số ngẫu nhiên trong [lo, hi). Godot dùng RNG toàn cục (đã randomize() ở scene chính),
## nên chuỗi số khác bản Rust. Đây là khác biệt không tránh được khi đổi engine.
static func rnd(lo: float, hi: float) -> float:
	return randf_range(lo, hi)

# === End of file ===
