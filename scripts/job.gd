# Ported from: src/jobs.rs
# Ghi chú khác biệt:
#   - Option<u32> -> null hoặc int.
#   - rnd(-5,5).round() -> roundf(...).
#   - done.then(|| pay) -> trả về pay nếu done, ngược lại null.
class_name Job
extends RefCounted

enum Career { TAXI, SHIPPER, RESCUE }

var career: Career = Career.TAXI
var target: Vector3 = Vector3.ZERO
var carrying: bool = false


static func career_name(c: Career) -> String:
	match c:
		Career.TAXI:
			return "Tài xế taxi (ô tô)"
		Career.SHIPPER:
			return "Shipper (xe máy)"
		Career.RESCUE:
			return "Phi công cứu hộ (trực thăng)"
	return ""


static func career_vehicle(c: Career) -> Vehicle.Kind:
	match c:
		Career.TAXI:
			return Vehicle.Kind.CAR
		Career.SHIPPER:
			return Vehicle.Kind.BIKE
		Career.RESCUE:
			return Vehicle.Kind.HELI
	return Vehicle.Kind.CAR


static func _pay(c: Career) -> int:
	match c:
		Career.TAXI:
			return 30000
		Career.SHIPPER:
			return 20000
		Career.RESCUE:
			return 80000
	return 0


## Điểm ngẫu nhiên trên đường trong thành phố, không nằm trong nhà
static func _spot(city: City) -> Vector3:
	for _i in range(100):
		var x := roundf(Config.rnd(-5.0, 5.0)) * Config.BLOCK
		var z := Config.rnd(-440.0, 440.0)
		if not city.hit(Vector2(x, z), 4.0, 0.0):
			return Vector3(x, 0.0, z)
	return Vector3.ZERO


static func create(p_career: Career, city: City) -> Job:
	var j := Job.new()
	j.career = p_career
	j.target = _spot(city)
	j.carrying = false
	return j


func hint() -> String:
	var step := "trả ở cột xanh" if carrying else "đón ở cột xanh"
	return "%s: %s" % [career_name(career), step]


## Gọi khi người chơi đang lái. Trả về tiền công khi vừa xong một chuyến, ngược lại null.
func update(p_kind: Vehicle.Kind, pos: Vector3, speed: float, city: City):
	var near := Vector2(pos.x - target.x, pos.z - target.z).length() < 10.0
	if p_kind != career_vehicle(career) or not near or pos.y > 1.5 or absf(speed) > 2.0:
		return null
	var done := carrying
	carrying = not done
	target = _spot(city)
	if done:
		return _pay(career)
	return null

# === End of file ===
