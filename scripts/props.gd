# Hình học dựng sẵn cho trang trí và xe (mới ở 1.0.3).
# Mọi hàm nhận Transform3D để đặt vật thể trong thế giới. Thứ tự đỉnh được kiểm tra để khớp quy ước
# mặt trước của Godot (tam giác ngược với pháp tuyến ngoài), nên bật cull mặt sau vẫn đúng.
class_name Props
extends RefCounted

static var _cache: Dictionary = {}


## Nạp model .obj (qua bản .objtxt) một lần, trả về danh sách phần có màu
static func obj_parts(name: String) -> Array:
	if not _cache.has(name):
		var obj := FileAccess.get_file_as_string("res://assets/data/%s.objtxt" % name)
		var mtl := FileAccess.get_file_as_string("res://assets/models/%s.mtl" % name)
		_cache[name] = Obj.parse_obj(obj, mtl)
	return _cache[name]


## Bản sao model với màu đổi theo vai trò (mat): roles = {"shirt": Color, ...}. Vai trò không có thì giữ màu gốc.
static func recolored(name: String, roles: Dictionary) -> Array:
	var out: Array = []
	for pt in obj_parts(name):
		var c := ObjPart.new()
		c.color = roles.get(pt.mat, pt.color)
		c.pos = pt.pos
		c.nor = pt.nor
		c.mat = pt.mat
		out.append(c)
	return out


## Vẽ một model .obj đã nạp với ma trận xf
static func push_obj(out: MeshBuilder, name: String, xf: Transform3D) -> void:
	Render.push_model(out, obj_parts(name), xf)


## Thêm một tam giác với pháp tuyến nw (thế giới); tự đảo thứ tự nếu cần
static func _tri(out: MeshBuilder, a: Vector3, b: Vector3, c: Vector3, nw: Vector3, col: Color) -> void:
	var geo: Vector3 = (b - a).cross(c - a)
	if geo.dot(nw) > 0.0:
		var t := b
		b = c
		c = t
	out.push(a, col)
	out.push(b, col)
	out.push(c, col)


## Hình trụ quanh trục axis (cục bộ), bán kính R, dài length, số cạnh sides
static func cylinder(out: MeshBuilder, xf: Transform3D, center: Vector3, axis: Vector3, radius: float, length: float, sides: int, rgb: Color) -> void:
	var ax := axis.normalized()
	var u: Vector3 = ax.cross(Vector3.UP) if absf(ax.y) < 0.9 else ax.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := ax.cross(u).normalized()
	var h := length * 0.5
	var top := xf * (center + ax * h)
	var bot := xf * (center - ax * h)
	var nt := (xf.basis * ax).normalized()
	var nb := -nt
	for i in range(sides):
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var r0 := u * cos(a0) + v * sin(a0)
		var r1 := u * cos(a1) + v * sin(a1)
		var p0 := xf * (center - ax * h + r0 * radius)
		var p1 := xf * (center - ax * h + r1 * radius)
		var q0 := xf * (center + ax * h + r0 * radius)
		var q1 := xf * (center + ax * h + r1 * radius)
		var nm := (xf.basis * (r0 + r1).normalized()).normalized()
		var col := Render.shade(rgb, nm)
		_tri(out, p0, p1, q1, nm, col)
		_tri(out, p0, q1, q0, nm, col)
		_tri(out, top, q0, q1, nt, Render.shade(rgb, nt))
		_tri(out, bot, p1, p0, nb, Render.shade(rgb, nb))


## Hình nón (tán cây): đáy tròn tại center, đỉnh ở center + up * height
static func cone(out: MeshBuilder, xf: Transform3D, center: Vector3, radius: float, height: float, sides: int, rgb: Color) -> void:
	var apex := xf * (center + Vector3.UP * height)
	for i in range(sides):
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := xf * (center + Vector3(cos(a0) * radius, 0.0, sin(a0) * radius))
		var p1 := xf * (center + Vector3(cos(a1) * radius, 0.0, sin(a1) * radius))
		var mid := (center + Vector3((cos(a0) + cos(a1)) * 0.5 * radius, height * 0.4, (sin(a0) + sin(a1)) * 0.5 * radius))
		var nm := (xf.basis * (mid - center - Vector3.UP * height * 0.0).normalized()).normalized()
		_tri(out, apex, p0, p1, nm, Render.shade(rgb, nm))


## Cây đường phố (model street_tree.obj), đặt tại c
static func tree(out: MeshBuilder, xf: Transform3D, c: Vector3, crown: Color) -> void:
	push_obj(out, "street_tree", xf * Transform3D(Basis(), c))


## Cột đèn đường (model street_lamp.obj), đặt tại c
static func lamp(out: MeshBuilder, xf: Transform3D, c: Vector3) -> void:
	push_obj(out, "street_lamp", xf * Transform3D(Basis(), c))
