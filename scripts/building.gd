# Ported from: struct Building trong src/city.rs
# Ghi chú khác biệt:
#   - Bản Rust giữ một Mesh cho mỗi tòa. Ở Godot, City gom các tòa trong cùng một ô (3x3 khối)
#     vào một mesh duy nhất để giảm số draw call. Vì vậy Building chỉ giữ dữ liệu đỉnh (verts).
#   - cell: ô chứa tòa này, do City tính từ tâm.
class_name Building
extends RefCounted

var min: Vector2 = Vector2.ZERO
var max: Vector2 = Vector2.ZERO
var top: float = 0.0
var rgb: Color = Color.WHITE
var hp: float = 0.0
## Đỉnh của tòa (thân, cửa sổ, mái, chân đế)
var verts: MeshBuilder = MeshBuilder.new()
var win: MeshBuilder = MeshBuilder.new()
var shadow: MeshBuilder = MeshBuilder.new()
var center: Vector3 = Vector3.ZERO
var size: Vector3 = Vector3.ZERO
var cell: Vector2i = Vector2i.ZERO


## Dựng lại đỉnh theo máu còn lại (tòa bị hư hại tối đi). City sẽ dựng lại ô tương ứng.
func rebake() -> void:
	var dim: float = 0.45 + 0.55 * clampf(hp / Config.BUILDING_HP, 0.0, 1.0)
	var w := MeshBuilder.new()
	verts = City.building_verts(center, size, rgb, dim, w)
	win = w

# === End of file ===
