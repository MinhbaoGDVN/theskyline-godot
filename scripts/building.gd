# Ported from: struct Building trong src/city.rs
# Ghi chú khác biệt:
#   - meshes: Vec<Mesh> -> Array[ArrayMesh], và được gắn vào Node3D `root` để hiển thị.
#   - Rust drop Mesh khi phá nhà; ở Godot free_nodes() giải phóng node tương ứng.
class_name Building
extends RefCounted

var min: Vector2 = Vector2.ZERO
var max: Vector2 = Vector2.ZERO
var top: float = 0.0
var rgb: Color = Color.WHITE
var hp: float = 0.0
var meshes: Array = []
var shadow: MeshBuilder = MeshBuilder.new()
var center: Vector3 = Vector3.ZERO
var size: Vector3 = Vector3.ZERO
## Node3D chứa các MeshInstance3D của tòa nhà (do City gán)
var root: Node3D = null


## Dựng lại mesh theo máu còn lại (tòa bị hư hại tối đi)
func rebake() -> void:
	var dim: float = 0.45 + 0.55 * clampf(hp / Config.BUILDING_HP, 0.0, 1.0)
	meshes = Render.chunk_meshes(City.building_verts(center, size, rgb, dim))
	refresh_nodes()


## Đưa mesh hiện tại lên các MeshInstance3D con của root
func refresh_nodes() -> void:
	if root == null:
		return
	for ch in root.get_children():
		ch.queue_free()
	for m in meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = Render.vertex_material()
		root.add_child(mi)


func free_nodes() -> void:
	if root != null:
		root.queue_free()
		root = null

# === End of file ===
