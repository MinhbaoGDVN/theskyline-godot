# Ported from: src/shadow.rs
# Ghi chú khác biệt:
#   - Rust dùng shader GLSL và material không ghi depth tự viết. Godot dùng
#     StandardMaterial3D: TRANSPARENCY_ALPHA, depth_draw_mode = DEPTH_DRAW_DISABLED, không chiếu sáng.
#   - AtomicU32 SHADOW_STRENGTH -> static var. Độ đậm được áp qua alpha của material
#     thay vì nhân lại từng đỉnh mỗi frame (kết quả hình ảnh tương đương).
#   - sort_by(partial_cmp) -> sort_custom cùng thứ tự x rồi y.
class_name Shadow
extends RefCounted

## Độ cao của mặt bóng, cao hơn vỉa hè và vạch kẻ đường
const SHADOW_Y: float = 0.3

static var SHADOW_STRENGTH: float = 1.0
static var _material: StandardMaterial3D = null


## 8 góc của hình hộp bao quanh
static func box_corners(mn: Vector3, mx: Vector3) -> Array:
	return [
		Vector3(mn.x, mn.y, mn.z),
		Vector3(mx.x, mn.y, mn.z),
		Vector3(mx.x, mn.y, mx.z),
		Vector3(mn.x, mn.y, mx.z),
		Vector3(mn.x, mx.y, mn.z),
		Vector3(mx.x, mx.y, mn.z),
		Vector3(mx.x, mx.y, mx.z),
		Vector3(mn.x, mx.y, mx.z),
	]


## Chiếu một điểm xuống mặt đất theo hướng ánh sáng
static func project(p: Vector3) -> Vector2:
	var l := Render.light_dir()
	var t := p.y / l.y
	var q := p - l * t
	return Vector2(q.x, q.z)


static func cross(o: Vector2, a: Vector2, b: Vector2) -> float:
	return (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x)


## Bao lồi (monotone chain)
static func hull(pts: Array) -> Array:
	pts.sort_custom(func(a, b): return a.x < b.x or (a.x == b.x and a.y < b.y))
	var uniq: Array = []
	for p in pts:
		if uniq.is_empty() or uniq[-1] != p:
			uniq.append(p)
	pts = uniq
	if pts.size() < 3:
		return pts

	var lower: Array = []
	for p in pts:
		while lower.size() >= 2 and cross(lower[-2], lower[-1], p) <= 0.0:
			lower.pop_back()
		lower.append(p)

	var upper: Array = []
	for idx in range(pts.size() - 1, -1, -1):
		var p = pts[idx]
		while upper.size() >= 2 and cross(upper[-2], upper[-1], p) <= 0.0:
			upper.pop_back()
		upper.append(p)

	lower.pop_back()
	upper.pop_back()
	lower.append_array(upper)
	return lower


## Thêm bóng đổ của một hộp (từ 8 góc) vào danh sách đỉnh, màu đen trong suốt
static func push_shadow(out: MeshBuilder, corners: Array) -> void:
	var pts: Array = []
	for c in corners:
		pts.append(project(c))
	var h := hull(pts)
	if h.size() < 3:
		return
	var col := Color(0.0, 0.0, 0.0, 0.3)
	for i in range(1, h.size() - 1):
		for p in [h[0], h[i], h[i + 1]]:
			out.push(Vector3(p.x, SHADOW_Y, p.y), col)


## Material cho bóng: không ghi depth nên các bóng chồng không bị z-fighting,
## alpha cộng dồn làm vùng chồng đậm hơn. Vẫn bị vật thể che đúng nhờ depth test.
static func get_material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var c := Color(1.0, 1.0, 1.0, SHADOW_STRENGTH)
		_material.albedo_color = c
	return _material


## Độ đậm của bóng (0 = không có bóng), do độ sáng ban ngày quyết định
static func set_shadow_strength(v: float) -> void:
	SHADOW_STRENGTH = clampf(v, 0.0, 1.0)
	if _material != null:
		var c := _material.albedo_color
		c.a = SHADOW_STRENGTH
		_material.albedo_color = c

# === End of file ===
