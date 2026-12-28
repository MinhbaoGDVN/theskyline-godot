# Ported from: src/camera.rs
# Ghi chú khác biệt:
#   1. ChaseCam kế thừa Camera3D. `camera()` trong Rust trả về struct; ở đây
#      apply_camera() gán vị trí và hướng nhìn trực tiếp lên node.
#   2. Tham số trùng tên thuộc tính (pos trong follow) đổi thành pos_in, và
#      mọi truy cập thuộc tính dùng self. để giữ logic gốc.
#   3. normalize_or_zero -> kiểm tra độ dài thủ công.
#   4. rem_euclid -> fposmod, 2.0 * PI -> TAU.
#   5. fovy (radian) -> fov (độ). Với keep_aspect mặc định (KEEP_HEIGHT), fov là góc đứng.
#   6. Phụ thuộc: vehicle.gd khai báo class_name Vehicle và enum Kind.
class_name ChaseCam
extends Camera3D

const HALF_CONE: float = 75.0 * PI / 180.0

## Hệ số phóng to theo chế độ nhìn: [thường, qua vai, xa]
const ZOOM: Array = [1.0, 0.65, 1.8]

## Bộ ba (khoảng cách, độ cao, độ lệch sang bên) cho camera đi bộ
const FOLLOW: Array = [
	[9.0, 4.0, 0.0],
	[4.5, 2.8, 1.3],
	[18.0, 9.0, 0.0],
]

var pos: Vector3 = Vector3.ZERO
var look: Vector3 = Vector3.ZERO
var started: bool = false
var fh: float = 0.0
## 0: thường, 1: qua vai, 2: xa
var view: int = 0


func _ready() -> void:
	fov = 60.0
	near = 2.0
	far = 2200.0


## Camera bám sau phương tiện, di chuyển mượt
func update(dt: float, v) -> void:
	# Khoảng cách (lùi lại phía sau, độ cao)
	var dist: float
	var height: float
	match v.kind:
		Vehicle.Kind.PLANE:
			dist = 22.0
			height = 6.0
		Vehicle.Kind.TANK:
			dist = 16.0
			height = 5.0
		Vehicle.Kind.HELI:
			dist = 18.0
			height = 6.0
		_:
			dist = 12.0
			height = 4.5

	var zoom: float = ZOOM[self.view % 3]
	dist = dist * zoom
	height = height * zoom

	var f := Vector3(sin(v.heading), 0.0, cos(v.heading))
	var desired: Vector3 = v.pos - f * dist
	desired.y = maxf(v.pos.y + height, 1.5)

	if not self.started:
		self.pos = desired
		self.started = true
	else:
		var k: float = 1.0 - exp(-6.0 * dt)
		self.pos = self.pos.lerp(desired, k)

	var look_point: Vector3 = v.pos + f * 6.0 + Vector3(0.0, 1.5, 0.0)
	if v.kind == Vehicle.Kind.PLANE:
		look_point.y += sin(v.pitch) * 8.0
	self.look = look_point


## Camera đi theo người khi đi bộ
func follow(dt: float, pos_in: Vector3, heading: float) -> void:
	if not self.started:
		self.fh = heading
	# Góc quay được làm mượt, không bám ngay theo nhân vật
	var d: float = heading - self.fh
	d = fposmod(d + PI, TAU) - PI
	self.fh += d * (1.0 - exp(-10.0 * dt))
	var f := Vector3(sin(self.fh), 0.0, cos(self.fh))
	var cfg: Array = FOLLOW[self.view % 3]
	var dist: float = cfg[0]
	var height: float = cfg[1]
	var side: float = cfg[2]
	# Vector sang bên phải nhân vật
	var shoulder := Vector3(-f.z, 0.0, f.x) * side
	var desired: Vector3 = pos_in - f * dist + shoulder
	desired.y = maxf(pos_in.y + height, 2.0)
	if not self.started:
		self.pos = desired
		self.started = true
	else:
		var k: float = 1.0 - exp(-12.0 * dt)
		self.pos = self.pos.lerp(desired, k)
	self.look = pos_in + f * 6.0 + shoulder + Vector3(0.0, 1.8, 0.0)


## Vật thể (tâm center, bán kính radius) có nằm trong tầm nhìn không
func visible(center: Vector3, radius: float) -> bool:
	var to: Vector3 = center - self.pos
	var d: float = to.length()
	if d <= radius:
		return true
	if d > Quality.draw_dist() + radius:
		return false
	var dir: Vector3 = self.look - self.pos
	var fwd := Vector3.ZERO
	if dir.length_squared() > 0.0:
		fwd = dir.normalized()
	var cos_ang: float = to.dot(fwd) / d
	var limit: float = HALF_CONE + asin(minf(radius / d, 1.0))
	return cos_ang >= cos(limit)


## Tương đương hàm camera() của Rust: đưa vị trí và hướng nhìn lên Node Camera3D
func apply_camera() -> void:
	global_position = self.pos
	look_at(self.look, Vector3.UP)

# === End of file ===
