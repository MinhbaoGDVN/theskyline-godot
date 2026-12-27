# Ported from: src/minimap.rs
# Ghi chú khác biệt:
#   - Vẽ trực tiếp lên CanvasItem (Control). Kích thước màn hình lấy từ viewport.
#   - draw_rectangle -> draw_rect, draw_circle, draw_triangle -> draw_colored_polygon.
#   - Thứ tự vẽ giữ như bản Rust: nền, đường, nhà, xe NPC, xe khác, xe đang lái, viền.
class_name Minimap
extends RefCounted

## Kích thước minimap (px) và khoảng cách tới mép màn hình
const SIZE: float = 320.0
const MARGIN: float = 14.0
## Minimap phủ toàn bản đồ: từ -HALF đến +HALF (m)
const HALF: float = 1900.0


## Lớp nền (cỏ, đường, nhà) được vẽ một lần vào texture, chỉ dựng lại khi danh sách nhà thay đổi.
## Trước đây mỗi frame lặp hàng trăm lệnh vẽ hình chữ nhật, gây tốn CPU không cần thiết.
static var _base_tex: ImageTexture = null
static var _base_rev: int = -1


static func _px(v: float, s: float) -> float:
	return (clampf(v, -HALF, HALF) + HALF) * s


static func _bake(city: City) -> void:
	var px := int(SIZE)
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.42, 0.61, 0.29, 1.0))
	var s := SIZE / (2.0 * HALF)
	var road_w := maxf(Config.ROAD * s, 1.5)
	var road_c := Color(0.25, 0.25, 0.28, 1.0)
	for k in range(-Config.GRID_N, Config.GRID_N + 1):
		var p := k * Config.BLOCK
		var cx := _px(p, s)
		var y0 := _px(-Config.EXT, s)
		var y1 := _px(Config.EXT, s)
		img.fill_rect(Rect2i(int(cx - road_w * 0.5), int(y0), int(road_w), int(y1 - y0)), road_c)
		var cz := _px(p, s)
		var x0 := _px(-Config.EXT, s)
		var x1 := _px(Config.EXT, s)
		img.fill_rect(Rect2i(int(x0), int(cz - road_w * 0.5), int(x1 - x0), int(road_w)), road_c)
	for bld in city.buildings:
		var bx := _px(bld.min.x, s)
		var bz := _px(bld.min.y, s)
		var bw := maxf((bld.max.x - bld.min.x) * s, 1.0)
		var bh := maxf((bld.max.y - bld.min.y) * s, 1.0)
		var c: Color = bld.rgb
		img.fill_rect(Rect2i(int(bx), int(bz), int(bw), int(bh)), Color(c.r, c.g, c.b, 1.0))
	_base_tex = ImageTexture.create_from_image(img)
	_base_rev = city.revision


static func draw(ci: CanvasItem, city: City, vehicles: Array, active: int, traffic: Array) -> void:
	var vp := ci.get_viewport_rect().size
	var x0 := vp.x - SIZE - MARGIN
	var y0 := MARGIN
	var s := SIZE / (2.0 * HALF)

	ci.draw_rect(Rect2(x0 - 4.0, y0 - 4.0, SIZE + 8.0, SIZE + 8.0), Color(0.0, 0.0, 0.0, 0.55))
	if _base_tex == null or _base_rev != city.revision:
		_bake(city)
	ci.draw_texture(_base_tex, Vector2(x0, y0))

	for n in traffic:
		var p3: Vector3 = n.position()
		var q := Vector2(x0 + _px(p3.x, s), y0 + _px(p3.z, s))
		ci.draw_circle(q, 1.8, Color(0.85, 0.85, 0.85, 1.0))

	for i in range(vehicles.size()):
		if i == active:
			continue
		var v: Vehicle = vehicles[i]
		var qv := Vector2(x0 + _px(v.pos.x, s), y0 + _px(v.pos.z, s))
		ci.draw_circle(qv, 3.0, Color(1.0, 0.6, 0.1, 1.0))

	var av: Vehicle = vehicles[active]
	var p2 := Vector2(x0 + _px(av.pos.x, s), y0 + _px(av.pos.z, s))
	var f := Vector2(sin(av.heading), cos(av.heading))
	var side := Vector2(-f.y, f.x)
	ci.draw_colored_polygon(PackedVector2Array([p2 + f * 9.0, p2 - f * 5.0 + side * 5.0, p2 - f * 5.0 - side * 5.0]), Color.RED)

	ci.draw_rect(Rect2(x0, y0, SIZE, SIZE), Color.WHITE, false, 2.0)

# === End of file ===
