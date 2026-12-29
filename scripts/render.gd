# Ported from: src/render.rs
# Ghi chú khác biệt:
#   - Đổ bóng theo đỉnh (baked vertex color) được giữ nguyên bằng công thức gốc.
#     Vật liệu Godot là StandardMaterial3D UNSHADED + vertex_color_use_as_albedo,
#     tương đương material mặc định không chiếu sáng của macroquad.
#   - Mat4 -> Transform3D (đủ cho translation, scale, rotation trong dự án).
#   - Vertex không có chỉ số: Godot hỗ trợ mesh lớn, nhưng vẫn giữ MAX_VERTS để chia chunk như bản gốc.
class_name Render
extends RefCounted

## Số đỉnh tối đa cho một lần vẽ (chia hết cho 3, dưới giới hạn macroquad)
const MAX_VERTS: int = 4998

static var _vertex_mat: StandardMaterial3D = null


## Vật liệu dùng màu theo đỉnh, không chiếu sáng (màu đã được đổ bóng sẵn khi dựng mesh)
static func vertex_material() -> StandardMaterial3D:
	if _vertex_mat == null:
		_vertex_mat = StandardMaterial3D.new()
		_vertex_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_vertex_mat.vertex_color_use_as_albedo = true
		# Cull mặt sau được bật lại: thứ tự đỉnh đã được chuẩn hoá trong quad() và push_model()
	return _vertex_mat


## Hướng ánh sáng, chuẩn hoá một lần (trước đây chuẩn hoá mỗi lần gọi shade)
static var _light: Vector3 = Vector3(0.4, 0.8, 0.3).normalized()


static var _model_mat: StandardMaterial3D = null


## Vật liệu cho mô hình xe nhập từ OBJ sau khi gộp: màu theo đỉnh, không chiếu sáng, hai mặt.
static func model_material() -> StandardMaterial3D:
	if _model_mat == null:
		_model_mat = StandardMaterial3D.new()
		_model_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_model_mat.vertex_color_use_as_albedo = true
		_model_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _model_mat


## Gộp mọi surface của một mesh nhập từ OBJ thành MỘT surface, màu lấy từ albedo của vật liệu cũ.
## Lý do: mỗi surface là một draw call. Xe có khoảng 21 surface, nên gộp giảm số draw call đáng kể.
static func merge_model(src: Mesh) -> ArrayMesh:
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for si in range(src.get_surface_count()):
		var arrs: Array = src.surface_get_arrays(si)
		var v: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arrs[Mesh.ARRAY_NORMAL] if arrs[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var ind = arrs[Mesh.ARRAY_INDEX]
		var mat := src.surface_get_material(si) as StandardMaterial3D
		var col: Color = mat.albedo_color if mat != null else Color.WHITE
		var base := verts.size()
		verts.append_array(v)
		for i in range(v.size()):
			# Bake ánh sáng theo pháp tuyến để xe có khối và mặt sáng tối
			var c := shade(col, nrm[i].normalized() if i < nrm.size() else Vector3.UP)
			cols.append(c)
		if ind != null:
			for k in ind:
				idx.append(base + int(k))
		else:
			for k in range(v.size()):
				idx.append(base + k)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, model_material())
	return out


static var _building_mat: StandardMaterial3D = null


## Vật liệu cho nhà: vẽ hai mặt. Camera bám xe có thể đi vào trong chân đế tòa nhà (camera không va chạm),
## khi đó mặt tường quay về phía camera là mặt sau và sẽ biến mất, chỉ còn cửa sổ và bầu trời.
static func building_material() -> StandardMaterial3D:
	if _building_mat == null:
		_building_mat = vertex_material().duplicate()
		_building_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _building_mat


static func light_dir() -> Vector3:
	return _light


## Đổ bóng đơn giản theo hướng pháp tuyến
static func shade(rgb: Color, n: Vector3) -> Color:
	# Ánh sáng mặt trời (tương phản rõ) + ánh sáng bầu trời (mặt hướng lên sáng hơn, mặt hướng xuống tối hơn)
	var sun: float = maxf(n.dot(_light), 0.0)
	var sky: float = 0.5 + 0.5 * n.y
	var lit: float = 0.52 + 0.44 * sun + 0.16 * sky
	# Tăng độ bão hoà và độ sáng để màu tươi hơn (áp dụng cho mọi vật thể dựng bằng shade)
	var r := rgb.r * lit
	var g := rgb.g * lit
	var b := rgb.b * lit
	var lum := 0.3 * r + 0.59 * g + 0.11 * b
	const SAT := 1.9
	return Color(clampf(lum + (r - lum) * SAT, 0.0, 1.0), clampf(lum + (g - lum) * SAT, 0.0, 1.0), clampf(lum + (b - lum) * SAT, 0.0, 1.0), 1.0)


## Thêm một tứ giác (2 tam giác) với màu đã đổ bóng
static func quad(out: MeshBuilder, q: Array, n: Vector3, rgb: Color) -> void:
	var c := shade(rgb, n)
	# Godot coi mặt trước là thứ tự KIM ĐỒNG HỒ: tích chéo (b-a)x(c-a) phải ngược hướng pháp tuyến ngoài
	var geo: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
	var order := [0, 1, 2, 0, 2, 3] if geo.dot(n) <= 0.0 else [0, 2, 1, 0, 3, 2]
	for i in order:
		out.push(q[i], c)


## Thêm một hình hộp (36 đỉnh)
static func push_box(out: MeshBuilder, c: Vector3, s: Vector3, rgb: Color) -> void:
	var h := s * 0.5
	var x0 := c.x - h.x
	var x1 := c.x + h.x
	var y0 := c.y - h.y
	var y1 := c.y + h.y
	var z0 := c.z - h.z
	var z1 := c.z + h.z
	quad(out, [Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1)], Vector3(1, 0, 0), rgb)
	quad(out, [Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3(x0, y0, z0)], Vector3(-1, 0, 0), rgb)
	quad(out, [Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0)], Vector3(0, 1, 0), rgb)
	quad(out, [Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y0, z1), Vector3(x0, y0, z1)], Vector3(0, -1, 0), rgb)
	quad(out, [Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1)], Vector3(0, 0, 1), rgb)
	quad(out, [Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0)], Vector3(0, 0, -1), rgb)


## Đặt mọi surface của mesh nhập từ scene sang không chiếu sáng (giữ màu albedo) và không cull.
## Dùng cho xe và NPC: màu trước đây đổ bóng trên CPU, còn mesh nhập không có đèn nên sẽ đen.
static func unshade(node: Node) -> void:
	for ch in node.find_children("*", "MeshInstance3D", true, false):
		var mi := ch as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var src := mi.get_active_material(i) as StandardMaterial3D
			var mat: StandardMaterial3D = src.duplicate() if src != null else StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(i, mat)


## Thêm một hình hộp đã biến đổi bằng Transform3D (tương đương push_box rồi transform từng đỉnh).
## Chỉ biến đổi 8 góc và tính pháp tuyến theo basis, nhanh hơn nhiều so với biến đổi 36 đỉnh.
## Kết quả hình học giống hệt push_box + transform (kiểm tra trong tests/audit_rules.gd).
static func push_box_xf(out: MeshBuilder, xf: Transform3D, c: Vector3, s: Vector3, rgb: Color) -> void:
	var h := s * 0.5
	var x0 := c.x - h.x
	var x1 := c.x + h.x
	var y0 := c.y - h.y
	var y1 := c.y + h.y
	var z0 := c.z - h.z
	var z1 := c.z + h.z
	var b := xf.basis
	var p000 := xf * Vector3(x0, y0, z0)
	var p100 := xf * Vector3(x1, y0, z0)
	var p010 := xf * Vector3(x0, y1, z0)
	var p110 := xf * Vector3(x1, y1, z0)
	var p001 := xf * Vector3(x0, y0, z1)
	var p101 := xf * Vector3(x1, y0, z1)
	var p011 := xf * Vector3(x0, y1, z1)
	var p111 := xf * Vector3(x1, y1, z1)
	# Cùng thứ tự đỉnh và pháp tuyến như push_box. Ghi thẳng vào out, không tạo mảng trung gian.
	_face(out, p100, p110, p111, p101, b * Vector3(1, 0, 0), rgb)
	_face(out, p001, p011, p010, p000, b * Vector3(-1, 0, 0), rgb)
	_face(out, p010, p011, p111, p110, b * Vector3(0, 1, 0), rgb)
	_face(out, p000, p100, p101, p001, b * Vector3(0, -1, 0), rgb)
	_face(out, p001, p101, p111, p011, b * Vector3(0, 0, 1), rgb)
	_face(out, p100, p000, p010, p110, b * Vector3(0, 0, -1), rgb)


## Một mặt tứ giác (2 tam giác), pháp tuyến n đã biến đổi
static func _face(out: MeshBuilder, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, rgb: Color) -> void:
	var nn := n.normalized() if n.length_squared() > 0.0 else Vector3.ZERO
	var col := shade(rgb, nn)
	var geo: Vector3 = (b - a).cross(c - a)
	if geo.dot(nn) <= 0.0:
		out.push(a, col)
		out.push(b, col)
		out.push(c, col)
		out.push(a, col)
		out.push(c, col)
		out.push(d, col)
	else:
		out.push(a, col)
		out.push(c, col)
		out.push(b, col)
		out.push(a, col)
		out.push(d, col)
		out.push(c, col)


## Thêm một model OBJ đã xoay/tịnh tiến/co giãn
static func push_model(out: MeshBuilder, parts: Array, m: Transform3D) -> void:
	for part in parts:
		# Duyệt theo từng tam giác (3 đỉnh) để đổi thứ tự khi thứ tự OBJ ngược với pháp tuyến
		for t in range(0, part.pos.size() - 2, 3):
			var p0: Vector3 = m * part.pos[t]
			var p1: Vector3 = m * part.pos[t + 1]
			var p2: Vector3 = m * part.pos[t + 2]
			var wn: Vector3 = m.basis * part.nor[t]
			wn = wn.normalized() if wn.length_squared() > 0.0 else Vector3.ZERO
			var col := shade(part.color, wn)
			var geo: Vector3 = (p1 - p0).cross(p2 - p0)
			out.push(p0, col)
			if geo.dot(wn) <= 0.0:
				out.push(p1, col)
				out.push(p2, col)
			else:
				out.push(p2, col)
				out.push(p1, col)


## Tạo ArrayMesh từ một MeshBuilder (một surface, tam giác)
static func mesh_from(b: MeshBuilder) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.pos
	arrays[Mesh.ARRAY_COLOR] = b.col
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Chia danh sách đỉnh thành các mesh không vượt MAX_VERTS
static func chunk_meshes(b: MeshBuilder) -> Array:
	var out: Array = []
	var i := 0
	while i < b.size():
		var end := mini(i + MAX_VERTS, b.size())
		out.append(mesh_from(b.slice_builder(i, end)))
		i = end
	return out

# === End of file ===
