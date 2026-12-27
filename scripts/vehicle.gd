# Ported from: src/vehicle.rs
# Ghi chú khác biệt:
#   - Kind (enum Rust) -> enum Kind trong GDScript, cùng thứ tự: CAR, BIKE, PLANE, TANK, HELI.
#     camera.gd đang tham chiếu Vehicle.Kind.PLANE / TANK / HELI nên tên phải giữ nguyên.
#   - Option<f32> từ City.roof_top() -> null. Dùng _unwrap_or() để giữ đúng unwrap_or(0.0).
#   - Vec3.xz() -> _xz(). normalize_or_zero -> kiểm tra độ dài thủ công.
#   - Hàm transform() trả về Transform3D thay cho Mat4. Thứ tự nhân T * Ry * Rx(-pitch) * Rz
#     được giữ bằng EULER_ORDER_YXZ.
#   - Vehicle là RefCounted (dữ liệu + logic). Phần hiển thị gắn ở scene, không nằm trong class này.
#   - Các cờ Controls (thr_up, arrow_up, ...) đọc từ input.gd.
#   - Đã bỏ "labeled break" 'search, thay bằng biến found.
class_name Vehicle
extends RefCounted

enum Kind { CAR, BIKE, PLANE, TANK, HELI }

## Đổi m/s sang km/h (chỉ dùng để đổi đơn vị, không làm tỉ lệ nào khác)
const KMH_PER_MPS: float = 1.5

## Hệ số gia tốc theo số: số thấp tăng tốc nhanh, số cao tăng tốc chậm
const GEAR_ACCEL: Array = [1.6, 1.1, 0.8, 0.6]


class Tuning:
	var max_rev: float = 0.0
	var accel: float = 0.0
	var brake: float = 0.0
	var drag: float = 0.0
	var turn: float = 0.0
	var radius: float = 0.0

	static func make(p_max_rev: float, p_accel: float, p_brake: float, p_drag: float, p_turn: float, p_radius: float) -> Tuning:
		var t := Tuning.new()
		t.max_rev = p_max_rev
		t.accel = p_accel
		t.brake = p_brake
		t.drag = p_drag
		t.turn = p_turn
		t.radius = p_radius
		return t


var kind: Kind = Kind.CAR
var name: String = ""
var pos: Vector3 = Vector3.ZERO
var heading: float = 0.0
## Tốc độ theo m/s (suy ra từ kmh cho xe mặt đất)
var speed: float = 0.0
## Tốc độ hiển thị trên UI (km/h). Đây là nguồn duy nhất của chuyển động xe mặt đất.
var kmh: float = 0.0
var pitch: float = 0.0
var roll: float = 0.0
var throttle: float = 0.0
var cool: float = 0.0
var broken: bool = false
## Số hiện tại: 0 đến 3 tương ứng số 1 đến số 4
var gear: int = 0
## Chế độ số tự động
var auto_gear: bool = true


func _init(p_kind: Kind = Kind.CAR, p_pos: Vector3 = Vector3.ZERO, p_heading: float = 0.0) -> void:
	kind = p_kind
	match kind:
		Kind.CAR:
			name = "Ô tô"
		Kind.BIKE:
			name = "Xe máy"
		Kind.PLANE:
			name = "Máy bay"
		Kind.TANK:
			name = "Xe tăng"
		Kind.HELI:
			name = "Trực thăng"
	pos = p_pos
	heading = p_heading


# ---------- Hàm tiện ích tĩnh (tương ứng các hàm tự do trong vehicle.rs) ----------

## Tốc độ tối đa của từng số (m/s)
static func gear_tops(p_kind: Kind) -> Array:
	match p_kind:
		Kind.CAR:
			return [26.6667, 53.3333, 85.3333, 120.0]
		Kind.BIKE:
			return [12.0, 24.0, 38.0, 55.0]
		Kind.TANK:
			return [6.0, 11.0, 17.0, 22.0]
		Kind.PLANE:
			return [120.0, 120.0, 120.0, 120.0]
		Kind.HELI:
			return [40.0, 40.0, 40.0, 40.0]
	return [0.0, 0.0, 0.0, 0.0]


static func tuning(p_kind: Kind) -> Tuning:
	match p_kind:
		Kind.CAR:
			return Tuning.make(12.0, 22.0, 35.0, 8.0, 1.9, 1.4)
		Kind.BIKE:
			return Tuning.make(8.0, 28.0, 30.0, 7.0, 2.6, 0.9)
		Kind.HELI, Kind.TANK:
			# Trực thăng bay bằng update_heli, chỉ dùng bán kính
			return Tuning.make(6.0, 12.0, 20.0, 5.0, 1.2, 2.0)
		Kind.PLANE:
			return Tuning.make(0.0, 0.0, 0.0, 0.0, 0.0, 2.0)
	return Tuning.make(0.0, 0.0, 0.0, 0.0, 0.0, 0.0)


static func sgn(x: float) -> float:
	return -1.0 if x < 0.0 else 1.0


static func b(x: bool) -> float:
	return 1.0 if x else 0.0


static func _axis(a: bool, bb: bool) -> float:
	return float(int(a) - int(bb))


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _unwrap_or(v, default_value: float) -> float:
	return default_value if v == null else float(v)


static func random_unused() -> float:
	return Config.rnd(0.0, 1.0)


## Danh sách phương tiện khởi đầu (tương ứng default_fleet())
static func default_fleet() -> Array:
	return [
		# Ô tô: trung tâm thành phố
		Vehicle.new(Kind.CAR, Vector3(4.0, 0.0, 20.0), 0.0),
		# Xe máy: bãi xe phía nam
		Vehicle.new(Kind.BIKE, Vector3(0.0, 0.0, -650.0), 0.0),
		# Máy bay: sân bay phía tây, mũi hướng đông (vào thành phố)
		Vehicle.new(Kind.PLANE, Vector3(-700.0, 0.0, 0.0), PI / 2.0),
		# Trực thăng: đỗ cạnh đường băng
		Vehicle.new(Kind.HELI, Vector3(-545.0, 0.0, 45.0), PI / 2.0),
		# Xe tăng: bãi tăng phía đông, mũi hướng tây (vào thành phố)
		Vehicle.new(Kind.TANK, Vector3(650.0, 0.0, 0.0), -PI / 2.0),
	]


# ---------- Phương thức của xe ----------

## Hồi phục: đưa xe ra vị trí trống gần nhất và quay mũi ra xa công trình gần nhất
func reset(city: City) -> void:
	pitch = 0.0
	roll = 0.0
	speed = 0.0
	kmh = 0.0
	throttle = 0.0
	broken = false

	var r: float = 2.0 if (kind == Kind.PLANE or kind == Kind.HELI) else tuning(kind).radius
	var origin := pos
	var found := false
	for ring in range(60):
		var d: float = ring * 4.0
		var steps: int = maxi(8 * ring, 1)
		for s in range(steps):
			var a: float = s * TAU / steps
			var p := Vector2(origin.x + cos(a) * d, origin.z + sin(a) * d)
			if not city.hit(p, r, 0.0):
				pos.x = p.x
				pos.z = p.y
				found = true
				break
		if found:
			break

	# Quay mũi ra xa công trình gần nhất trong vòng 80 m
	var best_dist: float = INF
	var best_c = null
	for bld in city.buildings:
		var c: Vector2 = (bld.min + bld.max) * 0.5
		var dist := Vector2(pos.x - c.x, pos.z - c.y).length()
		if dist < 80.0 and dist < best_dist:
			best_dist = dist
			best_c = c
	if best_c != null:
		var away := Vector2(pos.x - best_c.x, pos.z - best_c.y)
		if away.length() > 1e-3:
			heading = atan2(away.x, away.y)

	# Máy bay giữ độ cao (không thấp hơn 5 m), xe mặt đất đặt trên mặt đất
	pos.y = maxf(origin.y, 5.0) if (kind == Kind.PLANE or kind == Kind.HELI) else 0.0


## Ma trận biến đổi của xe: T * Ry(heading) * Rx(-pitch) * Rz(roll)
func transform() -> Transform3D:
	var basis := Basis.from_euler(Vector3(-pitch, heading, roll), EULER_ORDER_YXZ)
	return Transform3D(basis, pos)


## Trả về true nếu máy bay vừa rơi
func update(dt: float, c: Controls, city: City) -> bool:
	if kind == Kind.PLANE:
		var crashed := update_plane(dt, c, city)
		kmh = speed * KMH_PER_MPS
		return crashed
	elif kind == Kind.HELI:
		var crashed_h := update_heli(dt, c, city)
		kmh = speed * KMH_PER_MPS
		return crashed_h
	else:
		update_ground(dt, c, city)
		return false


## W/S: tiến lùi, A/D: xoay, mũi tên lên/xuống: bay lên, hạ xuống
func update_heli(dt: float, c: Controls, city: City) -> bool:
	if broken:
		return false
	var ground: float = maxf(_unwrap_or(city.roof_top(_xz(pos), 2.0), 0.0), 0.0)
	var airborne: bool = pos.y > ground + 0.2
	var target: float = _axis(c.thr_up, c.thr_dn) * 40.0 if airborne else 0.0
	speed += (target - speed) * minf(dt * 1.2, 1.0)
	heading += _axis(c.left, c.right) * 1.4 * dt
	pitch = -speed * 0.004
	var next := pos + Vector3(sin(heading), 0.0, cos(heading)) * speed * dt
	next.y += _axis(c.arrow_up, c.arrow_down) * 14.0 * dt
	next.x = clampf(next.x, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	next.z = clampf(next.z, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	var roof: float = maxf(_unwrap_or(city.roof_top(_xz(next), 2.0), 0.0), 0.0)
	# Đâm ngang vào thân toà nhà
	if next.y < roof - 0.5 and pos.y < roof - 0.5:
		_crash()
		return true
	next.y = clampf(next.y, roof, 400.0)
	pos = next
	return false


func _crash() -> void:
	broken = true
	speed = 0.0
	kmh = 0.0
	throttle = 0.0


func _clamp_world() -> void:
	pos.x = clampf(pos.x, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	pos.z = clampf(pos.z, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)


## Xử lý chuyển số: thủ công bằng X/Z, tự động theo tốc độ
func _shift_gears(c: Controls) -> void:
	var tops := gear_tops(kind)
	if c.gear_up and gear < 3:
		gear += 1
		auto_gear = false
	if c.gear_down and gear > 0:
		gear -= 1
		auto_gear = false
	if c.auto_toggle:
		auto_gear = not auto_gear
	if auto_gear:
		if gear < 3 and speed > tops[gear] * 0.92:
			gear += 1
		elif gear > 0 and speed < tops[gear - 1] * 0.5:
			gear -= 1


func update_ground(dt: float, c: Controls, city: City) -> void:
	var t := tuning(kind)
	var tops := gear_tops(kind)
	var steer: float = b(c.left) - b(c.right)
	var k: float = KMH_PER_MPS

	_shift_gears(c)
	var cap: float = tops[gear] * k

	# Tốc độ được tính trên UI (km/h): giữ W thì tăng dần theo thời gian
	if c.up:
		kmh += t.accel * GEAR_ACCEL[gear] * k * dt
		if kmh > cap:
			kmh = cap
	elif c.down:
		if kmh > 1.8 * k:
			kmh -= t.brake * k * dt
		else:
			kmh = maxf(kmh - t.accel * 0.5 * k * dt, -t.max_rev * k)
	else:
		kmh -= sgn(kmh) * minf(t.drag * k * dt, absf(kmh))
	if c.brake:
		kmh -= sgn(kmh) * minf(t.brake * 1.5 * k * dt, absf(kmh))
	kmh = clampf(kmh, -t.max_rev * k, tops[3] * k)
	speed = kmh / k

	var rate: float = t.turn * minf(absf(speed) / 8.0, 1.0) * sgn(speed)
	heading += steer * rate * dt

	# Di chuyển theo đúng tốc độ trên UI
	var dir := Vector3(sin(heading), 0.0, cos(heading))
	var next := pos + dir * speed * dt
	if city.hit(_xz(next), t.radius, 0.0):
		kmh *= -0.25
		if absf(kmh) < k:
			kmh = 0.0
		speed = kmh / k
	else:
		pos = next
	_clamp_world()
	pos.y = 0.0
	roll = -steer * 0.2 * minf(absf(speed) / 20.0, 1.0) if kind == Kind.BIKE else 0.0


func update_plane(dt: float, c: Controls, city: City) -> bool:
	if broken:
		return false
	var support_now: float = maxf(_unwrap_or(city.roof_top(_xz(pos), 2.0), 0.0), 0.0)
	var on_ground: bool = pos.y <= support_now + 0.01

	if c.thr_up:
		throttle = minf(throttle + 0.5 * dt, 1.0)
	if c.thr_dn:
		throttle = maxf(throttle - 0.5 * dt, 0.0)
	speed = maxf(speed + (throttle * 110.0 - speed) * dt * 0.5, 0.0)

	var steer: float = b(c.left) - b(c.right)

	var inv := Controls.invert_plane()
	var pitch_up: bool = c.arrow_down if inv else c.arrow_up
	var pitch_down: bool = c.arrow_up if inv else c.arrow_down
	var pitch_t: float = 0.0
	if pitch_up:
		pitch_t = 0.4
	if pitch_down:
		pitch_t = -0.4
	if on_ground and speed < 30.0:
		pitch_t = 0.0
	pitch += (pitch_t - pitch) * dt * 1.5

	if on_ground:
		heading += steer * 0.9 * minf(speed / 10.0, 1.0) * dt
		roll += (0.0 - roll) * dt * 5.0
	else:
		var roll_t: float = -steer * 0.7
		roll += (roll_t - roll) * dt * 2.5
		heading += -roll * 0.8 * minf(speed / 40.0, 1.0) * dt

	var sp := sin(pitch)
	var cp := cos(pitch)
	var vy: float = sp * speed - 3.0 * (1.0 - minf(speed / 60.0, 1.0))
	var next := pos + Vector3(sin(heading) * cp, 0.0, cos(heading) * cp) * speed * dt
	next.y = pos.y + vy * dt

	# Đâm vào thân toà nhà: đang ở dưới nóc mà bay vào trong toà
	var roof_next: float = _unwrap_or(city.roof_top(_xz(next), 2.0), 0.0)
	if roof_next > 0.0 and next.y < roof_next - 0.5 and pos.y < roof_next - 0.5:
		_crash()
		return true
	# Mặt đỡ: mặt đất hoặc nóc toà nhà bên dưới
	var support_next: float = maxf(roof_next, 0.0)
	if next.y <= support_next:
		# Va chạm mạnh: rơi nhanh, hoặc chúc mũi xuống khi đang chạy nhanh
		if pos.y > support_now + 0.5 and (vy < -6.0 or (pitch < -0.15 and speed > 15.0)):
			_crash()
			return true
		next.y = support_next

	next.x = clampf(next.x, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	next.z = clampf(next.z, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	next.y = minf(next.y, 900.0)
	pos = next
	return false

# === End of file ===
