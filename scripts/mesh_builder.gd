# Ported from: Vec<Vertex> trong macroquad (render.rs)
# Khác biệt: Vertex của macroquad (vị trí + màu) -> hai mảng song song PackedVector3Array và PackedColorArray.
class_name MeshBuilder
extends RefCounted

var pos: PackedVector3Array = PackedVector3Array()
var col: PackedColorArray = PackedColorArray()


func push(p: Vector3, c: Color) -> void:
	pos.append(p)
	col.append(c)


func size() -> int:
	return pos.size()


## Lấy đoạn [from, to) thành một MeshBuilder mới (dùng cho chia chunk)
func slice_builder(from: int, to: int) -> MeshBuilder:
	var b := MeshBuilder.new()
	b.pos = pos.slice(from, to)
	b.col = col.slice(from, to)
	return b


func append_builder(o: MeshBuilder) -> void:
	pos.append_array(o.pos)
	col.append_array(o.col)

# === End of file ===
