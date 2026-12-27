# Ported from: struct Batch trong src/render.rs
# Khác biệt: std::mem::take -> gán MeshBuilder mới.
class_name Batch
extends RefCounted

var meshes: Array = []
var cur: MeshBuilder = MeshBuilder.new()


func push_box(c: Vector3, s: Vector3, rgb: Color) -> void:
	if cur.size() + 36 > Render.MAX_VERTS:
		flush()
	Render.push_box(cur, c, s, rgb)


func flush() -> void:
	if cur.size() > 0:
		meshes.append(Render.mesh_from(cur))
		cur = MeshBuilder.new()


func finish() -> Array:
	flush()
	return meshes

# === End of file ===
