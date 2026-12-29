# Model ô tô dựng bằng code (mới ở 1.0.3): thân, cabin, kính, bánh, đèn.
# Hướng phía trước là +z (khớp với Vehicle.transform). Dài khoảng 4.2 m, rộng 1.9 m.
class_name CarModel
extends RefCounted

const BODY := Color(0.86, 0.16, 0.19)
const BODY_DARK := Color(0.62, 0.1, 0.13)
const GLASS := Color(0.14, 0.2, 0.28)
const TYRE := Color(0.09, 0.09, 0.1)
const RIM := Color(0.72, 0.74, 0.78)
const HEAD := Color(1.0, 0.95, 0.72)
const TAIL := Color(0.92, 0.12, 0.12)
const TRIM := Color(0.16, 0.16, 0.18)

static var _mesh: ArrayMesh = null


## Thêm xe vào out với ma trận xf: nạp từ player_car.obj
static func append(out: MeshBuilder, xf: Transform3D) -> void:
	Props.push_obj(out, "player_car", xf)


## Dựng hình học xe bằng code (nguồn để xuất player_car.obj khi chỉnh model)
static func build(out: MeshBuilder, xf: Transform3D) -> void:
	# Gầm và thân dưới
	Render.push_box_xf(out, xf, Vector3(0, 0.56, 0), Vector3(1.9, 0.62, 4.2), BODY)
	# Nắp capo và đuôi xe, vát nhẹ bằng hộp mỏng
	Render.push_box_xf(out, xf, Vector3(0, 0.9, 1.45), Vector3(1.8, 0.08, 1.3), BODY)
	Render.push_box_xf(out, xf, Vector3(0, 0.9, -1.55), Vector3(1.8, 0.08, 1.0), BODY)
	# Cabin
	Render.push_box_xf(out, xf, Vector3(0, 1.2, -0.25), Vector3(1.58, 0.6, 2.0), BODY_DARK)
	# Kính: hai bên và kính trước, sau
	Render.push_box_xf(out, xf, Vector3(0.805, 1.22, -0.25), Vector3(0.03, 0.42, 1.8), GLASS)
	Render.push_box_xf(out, xf, Vector3(-0.805, 1.22, -0.25), Vector3(0.03, 0.42, 1.8), GLASS)
	Render.push_box_xf(out, xf, Vector3(0, 1.24, 0.76), Vector3(1.5, 0.42, 0.03), GLASS)
	Render.push_box_xf(out, xf, Vector3(0, 1.24, -1.27), Vector3(1.5, 0.42, 0.03), GLASS)
	# Cản trước và sau
	Render.push_box_xf(out, xf, Vector3(0, 0.3, 2.14), Vector3(1.86, 0.22, 0.12), TRIM)
	Render.push_box_xf(out, xf, Vector3(0, 0.3, -2.14), Vector3(1.86, 0.22, 0.12), TRIM)
	# Lưới tản nhiệt phía trước và cánh lướt phía sau, gương chiếu hậu
	Render.push_box_xf(out, xf, Vector3(0, 0.62, 2.12), Vector3(1.2, 0.26, 0.05), TRIM)
	Render.push_box_xf(out, xf, Vector3(0, 1.52, -1.92), Vector3(1.5, 0.08, 0.3), BODY_DARK)
	Render.push_box_xf(out, xf, Vector3(0.6, 1.3, -1.92), Vector3(0.06, 0.22, 0.06), TRIM)
	Render.push_box_xf(out, xf, Vector3(-0.6, 1.3, -1.92), Vector3(0.06, 0.22, 0.06), TRIM)
	Render.push_box_xf(out, xf, Vector3(1.0, 1.02, 0.55), Vector3(0.2, 0.12, 0.14), TRIM)
	Render.push_box_xf(out, xf, Vector3(-1.0, 1.02, 0.55), Vector3(0.2, 0.12, 0.14), TRIM)
	# Đèn pha và đèn hậu
	Render.push_box_xf(out, xf, Vector3(0.62, 0.7, 2.11), Vector3(0.36, 0.16, 0.06), HEAD)
	Render.push_box_xf(out, xf, Vector3(-0.62, 0.7, 2.11), Vector3(0.36, 0.16, 0.06), HEAD)
	Render.push_box_xf(out, xf, Vector3(0.66, 0.72, -2.11), Vector3(0.34, 0.14, 0.06), TAIL)
	Render.push_box_xf(out, xf, Vector3(-0.66, 0.72, -2.11), Vector3(0.34, 0.14, 0.06), TAIL)
	# Bốn bánh: lốp và vành
	for sx in [-1.0, 1.0]:
		for z in [1.4, -1.4]:
			var c := Vector3(0.93 * sx, 0.36, z)
			Props.cylinder(out, xf, c, Vector3.RIGHT, 0.36, 0.28, 8, TYRE)
			Props.cylinder(out, xf, Vector3(0.95 * sx, 0.36, z), Vector3.RIGHT, 0.19, 0.3, 6, RIM)


## Mesh xe dùng chung (một surface, màu theo đỉnh)
static func mesh() -> ArrayMesh:
	if _mesh == null:
		var mb := MeshBuilder.new()
		append(mb, Transform3D.IDENTITY)
		_mesh = Render.mesh_from(mb)
	return _mesh
