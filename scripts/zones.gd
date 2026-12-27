# Ported from: src/zones.rs
# Ghi chú khác biệt: giống map.gd, dùng City.add_* và City.add_flat_meshes.
# Phép `(i + j) % 2` và `rem_euclid(5)` giữ đúng kết quả với số âm (posmod).
class_name Zones
extends RefCounted

## Máu rất lớn: các công trình khu này không bị phá hủy
const HP: float = 1.0e6
const ROAD_COLOR := Color(0.2, 0.2, 0.22)
const LINE_COLOR := Color(1.0, 0.82, 0.25)


## Đường nối: mặt đường rộng 8 và vạch kẻ giữa, cùng kiểu với đường trong thành phố
static func road(flat: Batch, center: Vector3, size: Vector3) -> void:
	flat.push_box(Vector3(center.x, 0.03, center.z), Vector3(size.x, 0.06, size.z), ROAD_COLOR)
	if size.x > size.z:
		flat.push_box(Vector3(center.x, 0.1, center.z), Vector3(size.x, 0.02, 0.6), LINE_COLOR)
	else:
		flat.push_box(Vector3(center.x, 0.1, center.z), Vector3(0.6, 0.02, size.z), LINE_COLOR)


static func add_zones(city: City) -> void:
	var flat := Batch.new()

	# ===== Sân bay phía tây (máy bay xuất phát trên đường băng) =====
	flat.push_box(Vector3(-700.0, 0.04, 0.0), Vector3(400.0, 0.08, 30.0), ROAD_COLOR)
	for i in range(10):
		var x := -890.0 + i * 40.0
		flat.push_box(Vector3(x, 0.09, 0.0), Vector3(18.0, 0.02, 1.0), Color(1, 1, 1))
	road(flat, Vector3(-545.0, 0.0, -70.0), Vector3(130.0, 0.0, 8.0))
	city.add_custom(Vector2(-640.0, -70.0), 30.0, 12.0, 14.0, Color(0.85, 0.85, 0.88), HP)  # nhà ga
	city.add_custom(Vector2(-740.0, 60.0), 20.0, 15.0, 14.0, Color(0.45, 0.5, 0.4), HP)  # nhà chứa máy bay
	Map.tower(city, Vector2(-600.0, -40.0))  # tháp kiểm soát không lưu

	# ===== Căn cứ quân sự phía đông (xe tăng xuất phát trong căn cứ) =====
	flat.push_box(Vector3(650.0, 0.04, 0.0), Vector3(200.0, 0.08, 200.0), Color(0.38, 0.42, 0.25))
	road(flat, Vector3(516.0, 0.0, 0.0), Vector3(72.0, 0.0, 8.0))
	var wall_c := Color(0.55, 0.53, 0.45)
	Map.wall(city, 550.0, 96.5, 750.0, 99.5, 6.0, wall_c)  # tường bắc
	Map.wall(city, 550.0, -99.5, 750.0, -96.5, 6.0, wall_c)  # tường nam
	Map.wall(city, 746.5, -100.0, 749.5, 100.0, 6.0, wall_c)  # tường đông
	Map.wall(city, 550.0, -100.0, 553.0, -12.0, 6.0, wall_c)  # tường tây phía nam
	Map.wall(city, 550.0, 12.0, 553.0, 100.0, 6.0, wall_c)  # tường tây phía bắc (cổng z -12..12)
	city.add_custom(Vector2(700.0, 50.0), 20.0, 15.0, 12.0, Color(0.4, 0.45, 0.35), HP)  # nhà kho
	city.add_custom(Vector2(580.0, 80.0), 4.0, 4.0, 14.0, Color(0.5, 0.48, 0.42), HP)  # tháp canh

	# ===== Trạm xe đạp công cộng phía nam (xe máy xuất phát giữa quảng trường) =====
	road(flat, Vector3(0.0, 0.0, -550.0), Vector3(8.0, 0.0, 140.0))
	flat.push_box(Vector3(0.0, 0.04, -650.0), Vector3(80.0, 0.08, 60.0), Color(0.55, 0.55, 0.57))
	flat.push_box(Vector3(0.0, 4.2, -650.0), Vector3(60.0, 0.4, 14.0), Color(0.35, 0.37, 0.4))
	for x in [-29.0, 29.0]:
		for z in [-657.0, -643.0]:
			flat.push_box(Vector3(x, 2.0, z), Vector3(0.5, 4.0, 0.5), Color(0.3, 0.32, 0.35))
	var rack := Color(0.25, 0.27, 0.3)
	for i in range(-7, 8):
		var x := i * 4.0
		for z in [-661.0, -639.0]:
			flat.push_box(Vector3(x, 0.5, z), Vector3(0.12, 1.0, 0.12), rack)
			flat.push_box(Vector3(x, 0.95, z), Vector3(0.12, 0.12, 2.0), rack)
	flat.push_box(Vector3(-38.0, 2.2, -650.0), Vector3(0.3, 4.4, 0.3), Color(0.3, 0.3, 0.32))
	flat.push_box(Vector3(-38.0, 4.2, -650.0), Vector3(3.0, 1.4, 0.2), Color(0.2, 0.42, 0.45))

	# ===== Bốn thị trấn ngoại ô ở bốn góc, nối bằng đại lộ =====
	for sx in [-1.0, 1.0]:
		flat.push_box(Vector3(sx * 1200.0, 0.05, 0.0), Vector3(12.0, 0.06, 2400.0), ROAD_COLOR)
		for sz in [-1.0, 1.0]:
			var center := Vector2(sx * 1200.0, sz * 1200.0)
			flat.push_box(Vector3(sx * 840.0, 0.06, sz * 480.0), Vector3(720.0, 0.06, 12.0), ROAD_COLOR)
			for i in range(-3, 4):
				for j in [-2, -1, 1, 2]:
					if i == 0:
						continue
					var c := center + Vector2(i * 60.0, j * 60.0)
					var h: float = 10.0 + float(posmod(i * 7 + j * 13, 5)) * 6.0
					var rgb := Color(0.86, 0.70, 0.52) if posmod(i + j, 2) == 0 else Color(0.62, 0.72, 0.80)
					city.add_custom(c, 12.0, 12.0, h, rgb, HP)
	city.add_flat_meshes(flat.finish())

# === End of file ===
