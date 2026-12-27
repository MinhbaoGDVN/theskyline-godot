# Ported from: src/map.rs
# Ghi chú khác biệt:
#   - Các hàm nhận City (Node3D) và gọi add_band / add_verts / add_flat_meshes.
#   - f32::MAX -> INF (win_from không có cửa sổ).
#   - Mesh của tường: parse OBJ rồi gán màu, tương đương `usemtl wall` + Kd trong MTL gốc.
class_name Map
extends RefCounted

## Máu rất lớn: công trình đặc biệt không bị phá hủy
const HP: float = 1.0e6
const WHITE := Color(0.92, 0.92, 0.92)
const RED := Color(0.85, 0.12, 0.12)
const BLUE := Color(0.15, 0.3, 0.75)
const GREEN := Color(0.2, 0.6, 0.3)
const STONE := Color(0.82, 0.78, 0.65)
const DARK := Color(0.15, 0.15, 0.17)


## Tâm ô (i, j) trong lưới thành phố
static func block(i: int, j: int) -> Vector2:
	return Vector2((i + 0.5) * 80.0, (j + 0.5) * 80.0)


## Tháp kiểm soát không lưu: thân trơn, chỉ buồng lái phía trên có cửa sổ
static func tower(city: City, c: Vector2) -> void:
	city.add_band(c, 2.5, 2.5, 0.0, 30.0, WHITE, HP, INF)
	city.add_band(c, 4.5, 4.5, 30.0, 40.0, Color(0.7, 0.78, 0.85), HP, 30.0)


## Tường bao vẽ bằng OBJ: một hình hộp (x0,z0)-(x1,z1), cao `height`
static func wall(city: City, x0: float, z0: float, x1: float, z1: float, height: float, rgb: Color) -> void:
	var obj := box_obj(x0, 0.0, z0, x1, height, z1)
	var parts := Obj.parse_obj(obj, "newmtl wall\nKd 1 1 1\n")
	var verts := MeshBuilder.new()
	for p in parts:
		p.color = rgb
	Render.push_model(verts, parts, Transform3D.IDENTITY)
	city.add_verts(Vector2(x0, z0), Vector2(x1, z1), height, rgb, HP, verts)


## Chuỗi OBJ cho một hình hộp
static func box_obj(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float) -> String:
	var v := [
		[x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0],
		[x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1],
	]
	var s := "usemtl wall\n"
	for p in v:
		s += "v %s %s %s\n" % [p[0], p[1], p[2]]
	for f in ["1 4 3 2", "5 6 7 8", "1 2 6 5", "4 8 7 3", "1 5 8 4", "2 3 7 6"]:
		s += "f %s\n" % f
	return s


## Năm công trình đặc biệt, thay nhà thường trong các khối đã chọn
static func specials(city: City) -> void:
	var flat := Batch.new()

	# Trạm xá: thân trắng, dấu thập đỏ trên mái
	var c := block(-3, -2)
	city.clear_block(c, 40.0)
	city.add_custom(c, 14.0, 12.0, 16.0, WHITE, HP)
	flat.push_box(Vector3(c.x, 16.2, c.y), Vector3(6.0, 0.4, 1.8), RED)
	flat.push_box(Vector3(c.x, 16.212, c.y), Vector3(1.8, 0.4, 6.0), RED)

	# Đồn công an: thân xanh xám, biển xanh và cờ
	c = block(2, -3)
	city.clear_block(c, 40.0)
	city.add_custom(c, 16.0, 12.0, 18.0, Color(0.35, 0.4, 0.5), HP)
	flat.push_box(Vector3(c.x, 15.0, c.y + 12.2), Vector3(10.0, 1.2, 0.2), BLUE)
	flat.push_box(Vector3(c.x + 10.0, 21.0, c.y), Vector3(0.2, 6.0, 0.2), Color(0.7, 0.7, 0.72))
	flat.push_box(Vector3(c.x + 10.4, 23.5, c.y), Vector3(0.1, 1.6, 2.4), BLUE)

	# Ngân hàng: đá, có cột và mái bằng phẳng phía trước
	c = block(-1, 2)
	city.clear_block(c, 40.0)
	city.add_custom(c, 20.0, 14.0, 14.0, STONE, HP)
	for x in [-12.0, -4.0, 4.0, 12.0]:
		flat.push_box(Vector3(c.x + x, 7.0, c.y + 14.6), Vector3(1.2, 14.0, 1.2), WHITE)
	flat.push_box(Vector3(c.x, 14.6, c.y), Vector3(42.0, 1.0, 30.0), STONE)

	# Trạm cứu hỏa: thân đỏ, tháp luyện tập và cửa garage
	c = block(3, 1)
	city.clear_block(c, 40.0)
	city.add_custom(c, 20.0, 14.0, 12.0, Color(0.7, 0.15, 0.12), HP)
	city.add_custom(c + Vector2(-14.0, -9.0), 4.0, 4.0, 24.0, Color(0.65, 0.12, 0.1), HP)
	for x in [-12.0, 0.0, 12.0]:
		flat.push_box(Vector3(c.x + x, 4.0, c.y + 14.2), Vector3(6.0, 8.0, 0.3), DARK)

	# Tạp hóa: nhà nhỏ vàng, mái che xanh lá
	c = block(-4, 4)
	city.clear_block(c, 40.0)
	city.add_custom(c, 8.0, 6.0, 7.0, Color(0.95, 0.85, 0.35), HP)
	flat.push_box(Vector3(c.x, 6.4, c.y + 6.8), Vector3(14.0, 0.4, 2.0), GREEN)

	city.add_flat_meshes(flat.finish())

# === End of file ===
