# Ported from: struct Cop trong src/police.rs
# Ghi chú khác biệt:
#   - enum Kind của police.rs nằm trong file này. Không trùng với Vehicle.Kind.
#   - Vẽ vào MeshBuilder; xe cảnh sát dùng model car.obj như bản Rust.
#   - Hàm rem_euclid -> fposmod, clamp -> clampf.
class_name Cop
extends RefCounted

enum Kind { FOOT, CAR }

var pos: Vector3 = Vector3.ZERO
var heading: float = 0.0
var kind: Kind = Kind.FOOT
## Xe đang chở người (true) hoặc không
var carrying: bool = false
var want: float = 0.0


## Sinh công an cách người chơi 70-110 m
static func spawn(center: Vector3, p_kind: Kind) -> Cop:
	var a := Config.rnd(0.0, TAU)
	var d := Config.rnd(70.0, 110.0)
	var x := clampf(center.x + cos(a) * d, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	var z := clampf(center.z + sin(a) * d, -Config.WORLD_LIMIT, Config.WORLD_LIMIT)
	var c := Cop.new()
	c.pos = Vector3(x, 0.0, z)
	c.heading = Config.rnd(0.0, TAU)
	c.kind = p_kind
	c.carrying = false
	c.want = 0.0
	return c


## Đuổi theo `target` với tốc độ `speed`; gặp nhà thì quay đầu né
func update(dt: float, target: Vector3, speed: float, city: City) -> void:
	var to := Vector2(target.x - pos.x, target.z - pos.z)
	if to.length() > 1.0:
		var want_a := atan2(to.x, to.y)
		var d := want_a - heading
		d = fposmod(d + PI, TAU) - PI
		heading += clampf(d, -2.5 * dt, 2.5 * dt)
	var f := Vector3(sin(heading), 0.0, cos(heading))
	var nxt := pos + f * speed * dt
	if city.hit(Vector2(nxt.x, nxt.z), 0.8, 1.0):
		heading += 1.2
	else:
		pos = Vector3(clampf(nxt.x, -Config.WORLD_LIMIT, Config.WORLD_LIMIT), 0.0, clampf(nxt.z, -Config.WORLD_LIMIT, Config.WORLD_LIMIT))


## Xe cảnh sát chạy theo làn đường lưới: quay mượt, chỉ rẽ ở giao lộ, không đâm qua nhà
func drive(dt: float, target: Vector3, speed: float, city: City) -> void:
	if kind != Kind.CAR:
		update(dt, target, speed, city)
		return
	var dist := Vector2(target.x - pos.x, target.z - pos.z).length()
	if dist < 4.0:
		return
	var k := Config.BLOCK
	var moving_z: bool = absf(cos(heading)) >= absf(sin(heading))
	# Kéo nhẹ về đúng vạch đường (không dịch đột ngột)
	var blend := minf(dt * 8.0, 1.0)
	if moving_z:
		var line := roundf(pos.x / k) * k
		pos.x += (line - pos.x) * blend
	else:
		var line2 := roundf(pos.z / k) * k
		pos.z += (line2 - pos.z) * blend
	# Tại giao lộ thì chọn hướng mới về phía mục tiêu
	var along := pos.z if moving_z else pos.x
	var at_intersection: bool = absf(roundf(along / k) * k - along) < 2.5
	if at_intersection:
		var dx := target.x - pos.x
		var dz := target.z - pos.z
		if moving_z and absf(dx) > 8.0 and absf(dx) > absf(dz):
			want = PI * 0.5 if dx > 0.0 else -PI * 0.5
		elif not moving_z and absf(dz) > 8.0 and absf(dz) > absf(dx):
			want = 0.0 if dz > 0.0 else PI
	# Quay từ từ về hướng mong muốn (tối đa 2.5 rad/giây)
	var d := want - heading
	d = fposmod(d + PI, TAU) - PI
	heading += clampf(d, -2.5 * dt, 2.5 * dt)
	# Chỉ chạy khi đã gần đúng hướng
	var aligned := 1.0 - minf(absf(d) / PI, 1.0)
	var f := Vector3(sin(heading), 0.0, cos(heading))
	var nxt := pos + f * speed * aligned * dt
	if city.hit(Vector2(nxt.x, nxt.z), 0.8, 1.0):
		# Gặp nhà: quay sang bên để tránh
		want = heading + PI * 0.5
	else:
		pos = Vector3(clampf(nxt.x, -Config.WORLD_LIMIT, Config.WORLD_LIMIT), 0.0, clampf(nxt.z, -Config.WORLD_LIMIT, Config.WORLD_LIMIT))


func draw(out: MeshBuilder, models: Models) -> void:
	match kind:
		Kind.CAR:
			var m := Transform3D(Basis(Vector3.UP, heading), pos)
			Render.push_model(out, models.get_car().parts, m)
			Render.push_box(out, pos + Vector3(0.0, 2.1, 0.0), Vector3(0.8, 0.25, 0.4), Color(0.9, 0.1, 0.1))
		Kind.FOOT:
			var p := pos
			Render.push_box(out, p + Vector3(-0.2, 0.42, 0.0), Vector3(0.24, 0.84, 0.26), Color(0.1, 0.1, 0.18))
			Render.push_box(out, p + Vector3(0.2, 0.42, 0.0), Vector3(0.24, 0.84, 0.26), Color(0.1, 0.1, 0.18))
			Render.push_box(out, p + Vector3(0.0, 1.19, 0.0), Vector3(0.56, 0.70, 0.32), Color(0.12, 0.25, 0.6))
			Render.push_box(out, p + Vector3(0.0, 1.76, 0.0), Vector3(0.40, 0.42, 0.40), Color(0.95, 0.8, 0.65))
			Render.push_box(out, p + Vector3(0.0, 1.98, 0.0), Vector3(0.44, 0.12, 0.44), Color(0.1, 0.1, 0.12))

# === End of file ===
