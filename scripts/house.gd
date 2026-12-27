# Ported from: src/house.rs
# Ghi chú khác biệt:
#   - Thân nhà là một khối hộp duy nhất, mái bằng, tầng trên bằng tầng dưới.
#   - Phép nhân màu `v.color * rgb` của Rust có làm tròn về u8. Godot dùng float nên
#     khác biệt chỉ là sai số làm tròn ở mức 1/255.
#   - Parse OBJ được cache trong static var.
class_name House
extends RefCounted

const BOX_OBJ_PATH := "res://assets/models/house/house_box.obj"
const MTL_PATH := "res://assets/models/house/house.mtl"

static var _parts: Array = []


## Thân nhà (kể cả tòa cao) là một khối hộp duy nhất. Màu model được nhân với `rgb`,
## nên màu và độ tối khi bị phá vẫn giữ được.
static func body(out: MeshBuilder, c: Vector3, s: Vector3, rgb: Color) -> void:
	if _parts.is_empty():
		_parts = Obj.parse_obj(FileAccess.get_file_as_string(BOX_OBJ_PATH), FileAccess.get_file_as_string(MTL_PATH))
	var m := Transform3D(Basis.from_scale(s), Vector3(c.x, c.y - s.y * 0.5, c.z))
	var start := out.size()
	Render.push_model(out, _parts, m)
	for i in range(start, out.size()):
		var v := out.col[i]
		out.col[i] = Color(minf(v.r * rgb.r, 1.0), minf(v.g * rgb.g, 1.0), minf(v.b * rgb.b, 1.0), v.a)

# === End of file ===
