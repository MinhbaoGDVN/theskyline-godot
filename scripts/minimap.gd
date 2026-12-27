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


static func draw(ci: CanvasItem, city: City, vehicles: Array, active: int, traffic: Array) -> void:
	var vp := ci.get_viewport_rect().size
	var x0 := vp.x - SIZE - MARGIN
	var y0 := MARGIN
	var s := SIZE / (2.0 * HALF)

	var to_map := func(x: float, z: float) -> Vector2:
		return Vector2(x0 + (clampf(x, -HALF, HALF) + HALF) * s, y0 + (clampf(z, -HALF, HALF) + HALF) * s)

	ci.draw_rect(Rect2(x0 - 4.0, y0 - 4.0, SIZE + 8.0, SIZE + 8.0), Color(0.0, 0.0, 0.0, 0.55))
	ci.draw_rect(Rect2(x0, y0, SIZE, SIZE), Color(0.42, 0.61, 0.29, 1.0))

	var road_w := maxf(Config.ROAD * s, 1.5)
	var road_c := Color(0.25, 0.25, 0.28, 1.0)
	# Đường lưới chỉ vẽ trong phạm vi thành phố (±EXT)
	for k in range(-Config.GRID_N, Config.GRID_N + 1):
		var p := k * Config.BLOCK
		var a: Vector2 = to_map.call(p, 0.0)
		var top: float = to_map.call(p, -Config.EXT).y
		var bot: float = to_map.call(p, Config.EXT).y
		ci.draw_rect(Rect2(a.x - road_w * 0.5, top, road_w, bot - top), road_c)
		var b: Vector2 = to_map.call(0.0, p)
		var left: float = to_map.call(-Config.EXT, p).x
		var right: float = to_map.call(Config.EXT, p).x
		ci.draw_rect(Rect2(left, b.y - road_w * 0.5, right - left, road_w), road_c)

	for bld in city.buildings:
		var a2: Vector2 = to_map.call(bld.min.x, bld.min.y)
		var sz: Vector2 = (bld.max - bld.min) * s
		var c: Color = bld.rgb
		ci.draw_rect(Rect2(a2.x, a2.y, maxf(sz.x, 1.0), maxf(sz.y, 1.0)), Color(c.r, c.g, c.b, 1.0))

	for n in traffic:
		var p3: Vector3 = n.position()
		var q: Vector2 = to_map.call(p3.x, p3.z)
		ci.draw_circle(q, 1.8, Color(0.85, 0.85, 0.85, 1.0))

	for i in range(vehicles.size()):
		if i == active:
			continue
		var v: Vehicle = vehicles[i]
		var qv: Vector2 = to_map.call(v.pos.x, v.pos.z)
		ci.draw_circle(qv, 3.0, Color(1.0, 0.6, 0.1, 1.0))

	var av: Vehicle = vehicles[active]
	var p2: Vector2 = to_map.call(av.pos.x, av.pos.z)
	var f := Vector2(sin(av.heading), cos(av.heading))
	var side := Vector2(-f.y, f.x)
	ci.draw_colored_polygon(PackedVector2Array([p2 + f * 9.0, p2 - f * 5.0 + side * 5.0, p2 - f * 5.0 - side * 5.0]), Color.RED)

	ci.draw_rect(Rect2(x0, y0, SIZE, SIZE), Color.WHITE, false, 2.0)

# === End of file ===
