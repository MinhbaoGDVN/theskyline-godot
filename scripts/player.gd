# Ported from: src/player.rs
# Ghi chú khác biệt:
#   - Vẽ vào MeshBuilder thay cho Vec<Vertex>. Game sẽ đẩy mesh này lên một MeshInstance3D mỗi frame.
#   - Mat4 -> Transform3D. Thứ tự nhân giữ nguyên như bản Rust.
#   - Khối cơ thể dùng parse_obj(CUBE) gốc, đổi màu qua part.color (tương đương newmtl c + Kd).
#   - Vị trí/hướng nội suy trả về Array [pos, heading] thay cho tuple.
#   - Thời gian: get_time() -> Time.get_ticks_msec() / 1000.0.
#   - Tham số `up/down/left/right/run` giữ nguyên; game sẽ đọc từ Controls.
class_name Player
extends RefCounted

const MAX_HP: float = 100.0
const MAX_STAMINA: float = 100.0
const WALK_SPEED: float = 9.5
const RUN_SPEED: float = 17.0
const TURN_SPEED: float = 4.0

const PISTOL_OBJ_PATH := "res://assets/data/pistol.objtxt"
const PISTOL_MTL_PATH := "res://assets/models/pistol.mtl"

## Khối lập phương đơn vị (cạnh 1, tâm tại gốc): dùng để vẽ mọi bộ phận cơ thể
const CUBE: String = """usemtl c
v -0.5 -0.5 -0.5
v 0.5 -0.5 -0.5
v 0.5 0.5 -0.5
v -0.5 0.5 -0.5
v -0.5 -0.5 0.5
v 0.5 -0.5 0.5
v 0.5 0.5 0.5
v -0.5 0.5 0.5
f 1 4 3 2
f 5 6 7 8
f 1 5 8 4
f 2 3 7 6
f 4 8 7 3
f 1 2 6 5
"""

static var _cube_cache: Array = []
static var _pistol_cache: Array = []

var pos: Vector3 = Vector3.ZERO
var heading: float = 0.0
var prev_pos: Vector3 = Vector3.ZERO
var prev_heading: float = 0.0
var hp: float = MAX_HP
var stamina: float = MAX_STAMINA
var money: int = 0
var hurt_cd: float = 0.0
var walk_t: float = 0.0
var step_dist: float = 0.0
var step_ready: bool = false
var moving: bool = false


func _init(p_pos: Vector3 = Vector3.ZERO) -> void:
	pos = p_pos
	prev_pos = p_pos


## Đi bộ: W/S tiến lùi, A/D quay (trái là quay trái), Ctrl để chạy (tốn thể lực)
func update(dt: float, up: bool, down: bool, left: bool, right: bool, run: bool, city: City) -> void:
	prev_pos = pos
	prev_heading = heading
	hurt_cd -= dt
	var turn: float = float(left) - float(right)
	heading += turn * TURN_SPEED * dt
	var dir: float = float(up) - float(down)
	moving = dir != 0.0
	var running: bool = run and moving and stamina > 0.0
	if moving:
		var speed: float = RUN_SPEED if running else WALK_SPEED
		var f := Vector3(sin(heading), 0.0, cos(heading))
		var nxt := pos + f * dir * speed * dt
		nxt = Vector3(clampf(nxt.x, -Config.WORLD_LIMIT, Config.WORLD_LIMIT), pos.y, clampf(nxt.z, -Config.WORLD_LIMIT, Config.WORLD_LIMIT))
		if not city.hit(Vector2(nxt.x, nxt.z), 0.6, pos.y + 1.0):
			pos = nxt
		walk_t += dt * speed * 1.6
		step_dist += speed * dt
		var stride: float = 2.6 if running else 2.0
		if step_dist >= stride:
			step_dist -= stride
			step_ready = true
	# Đứng trên nóc nếu đang ở trên đó; không thì rơi về mặt đất
	var top = city.roof_at(Vector2(pos.x, pos.z))
	if top != null and pos.y >= top - 0.5:
		pos.y = top
	else:
		pos.y = 0.0
	if running:
		stamina -= 25.0 * dt
	else:
		stamina += 15.0 * dt
	stamina = clampf(stamina, 0.0, MAX_STAMINA)


## Đặt vị trí ngay (dùng khi bị bắt hoặc được thả), không nội suy
func teleport(p: Vector3) -> void:
	pos = p
	prev_pos = p


## Trả về true đúng một lần mỗi khi nhân vật bước một bước
func take_step() -> bool:
	var r := step_ready
	step_ready = false
	return r


## Vị trí và hướng để vẽ, nội suy theo alpha (0..1) giữa bước logic trước và sau.
## Trả về [pos, heading].
func render_state(alpha: float) -> Array:
	var a := clampf(alpha, 0.0, 1.0)
	var p := prev_pos.lerp(pos, a)
	var d := heading - prev_heading
	d = fposmod(d + PI, TAU) - PI
	return [p, prev_heading + d * a]


## Vẽ nhân vật. Hệ tọa độ cục bộ: z là phía trước, x là bên phải, y là lên.
func draw(out: MeshBuilder, alpha: float, armed: bool, pitch: float) -> void:
	var rs := render_state(alpha)
	var p: Vector3 = rs[0]
	var h: float = rs[1]
	var t := Time.get_ticks_msec() / 1000.0
	var swing: float = sin(walk_t) * 0.55 if moving else 0.0
	var bob: float = absf(sin(walk_t * 2.0)) * 0.05 if moving else sin(t * 2.0) * 0.01
	var base := _tr(p) * _ry(h) * _tr(Vector3(0.0, bob, 0.0))

	var shirt := Color(0.20, 0.45, 0.85)
	var pants := Color(0.18, 0.18, 0.25)
	var shoe := Color(0.10, 0.08, 0.08)
	var skin := Color(0.95, 0.80, 0.65)
	var hair := Color(0.15, 0.10, 0.07)
	var dark := Color(0.05, 0.05, 0.05)
	var belt := Color(0.10, 0.10, 0.10)

	# Hai chân: xoay quanh hông, bước đối nhau
	for sp in [[-1.0, 1.0], [1.0, -1.0]]:
		var side: float = sp[0]
		var phase: float = sp[1]
		var leg := base * _tr(Vector3(side * 0.17, 0.84, 0.0)) * _rx(swing * phase)
		_part(out, leg * _tr(Vector3(0.0, -0.42, 0.0)) * _sc(Vector3(0.24, 0.84, 0.26)), pants)
		_part(out, leg * _tr(Vector3(0.0, -0.84 + 0.07, 0.05)) * _sc(Vector3(0.26, 0.14, 0.36)), shoe)

	# Thân, thắt lưng, cổ
	_part(out, base * _tr(Vector3(0.0, 1.19, 0.0)) * _sc(Vector3(0.56, 0.70, 0.32)), shirt)
	_part(out, base * _tr(Vector3(0.0, 0.90, 0.0)) * _sc(Vector3(0.58, 0.14, 0.34)), belt)
	_part(out, base * _tr(Vector3(0.0, 1.55, 0.02)) * _sc(Vector3(0.2, 0.08, 0.2)), skin)

	# Hai tay: xoay quanh vai, đung đưa ngược chiều chân; tay phải giơ súng khi đã trang bị
	for sp in [[-1.0, -1.0], [1.0, 1.0]]:
		var side: float = sp[0]
		var phase: float = sp[1]
		var aiming: bool = armed and side > 0.0
		var angle: float = (-PI / 2.0 - pitch) if aiming else swing * phase * 0.8
		var arm := base * _tr(Vector3(side * 0.37, 1.46, 0.0)) * _rx(angle)
		_part(out, arm * _tr(Vector3(0.0, -0.31, 0.0)) * _sc(Vector3(0.18, 0.62, 0.2)), shirt)
		_part(out, arm * _tr(Vector3(0.0, -0.69, 0.0)) * _sc(Vector3(0.16, 0.14, 0.18)), skin)
		if aiming:
			var gun := arm * _tr(Vector3(0.0, -0.66, 0.05)) * _rx(PI / 2.0)
			Render.push_model(out, _pistol_parts(), gun)

	# Đầu, tóc, mắt
	_part(out, base * _tr(Vector3(0.0, 1.76, 0.0)) * _sc(Vector3(0.40, 0.42, 0.40)), skin)
	_part(out, base * _tr(Vector3(0.0, 1.95, -0.01)) * _sc(Vector3(0.42, 0.10, 0.42)), hair)
	_part(out, base * _tr(Vector3(-0.09, 1.78, 0.2)) * _sc(Vector3(0.07, 0.06, 0.02)), dark)
	_part(out, base * _tr(Vector3(0.09, 1.78, 0.2)) * _sc(Vector3(0.07, 0.06, 0.02)), dark)


static func _cube_parts() -> Array:
	if _cube_cache.is_empty():
		_cube_cache = Obj.parse_obj(CUBE, "newmtl c\nKd 1 1 1\n")
	return _cube_cache


static func _pistol_parts() -> Array:
	if _pistol_cache.is_empty():
		_pistol_cache = Obj.parse_obj(FileAccess.get_file_as_string(PISTOL_OBJ_PATH), FileAccess.get_file_as_string(PISTOL_MTL_PATH))
	return _pistol_cache


## Vẽ một khối có màu, theo ma trận biến đổi (xoay được). Khối đơn vị tâm 0, cạnh 1.
static func _part(out: MeshBuilder, m: Transform3D, rgb: Color) -> void:
	Render.push_box_xf(out, m, Vector3.ZERO, Vector3.ONE, rgb)


static func _tr(v: Vector3) -> Transform3D:
	return Transform3D(Basis(), v)


static func _sc(s: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(s), Vector3.ZERO)


static func _rx(a: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO)


static func _ry(a: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)

# === End of file ===
