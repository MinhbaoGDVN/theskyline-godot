# Ported from: src/road.rs
# Ghi chú khác biệt:
#   - include_str! -> FileAccess đọc res://assets/data/road.objtxt lúc chạy.
#   - Kết quả parse được cache trong static var (Rust parse mỗi lần gọi). Không đổi kết quả.
#   - along_z / along_x: Mat4 -> Transform3D, cùng thứ tự nhân T * R * S.
class_name Road
extends RefCounted

const ROAD_OBJ_PATH := "res://assets/data/road.objtxt"
const ROAD_MTL_PATH := "res://assets/models/road.mtl"

static var _parts: Array = []


## Vẽ các đường lưới bằng model road.obj. Mỗi giá trị trong `lines` là một đường:
## đường dọc theo z tại x = p, và đường ngang theo x tại z = p. Dài `len`, rộng `width`.
static func grid_roads(out: MeshBuilder, lines: Array, len: float, width: float) -> void:
	if _parts.is_empty():
		_parts = Obj.parse_obj(FileAccess.get_file_as_string(ROAD_OBJ_PATH), FileAccess.get_file_as_string(ROAD_MTL_PATH))
	for p in lines:
		var along_z := Transform3D(Basis.from_scale(Vector3(width, 1.0, len)), Vector3(p, 0.0, 0.0))
		Render.push_model(out, _parts, along_z)

		# Nâng 1.2 cm để chỗ giao nhau không z-fighting với đường theo z
		var along_x := Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(width, 1.0, len)), Vector3(0.0, 0.012, p))
		Render.push_model(out, _parts, along_x)

# === End of file ===
