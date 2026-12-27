# Ported from: src/traffic.rs
# Ghi chú khác biệt:
#   - Mat4 -> Transform3D. from_translation * from_rotation_y -> Transform3D(Basis(UP, angle), pos).
#   - Thứ tự gọi rnd() trong random() giữ đúng như Rust: k, along_z, dir, t, speed.
#   - Phần vẽ xe NPC (scene car.tscn) gắn ở game, không nằm trong class này.
class_name NpcCar
extends RefCounted

## Khoảng cách từ tâm đường tới làn xe (làn phải, đường rộng 8 m)
const LANE: float = 5.0

var along_z: bool = true
var road: float = 0.0
var dir: float = 1.0
var t: float = 0.0
var speed: float = 0.0


## Xe NPC ngẫu nhiên (tương ứng NpcCar::random())
static func random() -> NpcCar:
	var k: float = floorf(Config.rnd(0.0, float(2 * Config.GRID_N + 1))) - float(Config.GRID_N)
	var n := NpcCar.new()
	n.along_z = Config.rnd(0.0, 1.0) < 0.5
	n.road = k * Config.BLOCK
	n.dir = 1.0 if Config.rnd(0.0, 1.0) < 0.5 else -1.0
	n.t = Config.rnd(-Config.EXT, Config.EXT)
	n.speed = Config.rnd(12.0, 22.0)
	return n


func update(dt: float) -> void:
	t += dir * speed * dt
	if t > Config.EXT:
		t -= 2.0 * Config.EXT
	if t < -Config.EXT:
		t += 2.0 * Config.EXT


func position() -> Vector3:
	if along_z:
		var side: float = -LANE if dir > 0.0 else LANE
		return Vector3(road + side, 0.0, t)
	else:
		var side2: float = LANE if dir > 0.0 else -LANE
		return Vector3(t, 0.0, road + side2)


func _angle() -> float:
	if along_z and dir > 0.0:
		return 0.0
	if along_z and dir <= 0.0:
		return PI
	if not along_z and dir > 0.0:
		return PI / 2.0
	return -PI / 2.0


func transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _angle()), position())

# === End of file ===
