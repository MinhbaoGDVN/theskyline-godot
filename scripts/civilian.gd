# Ported from: src/civilians.rs
# Ghi chú khác biệt:
#   - Vẽ vào MeshBuilder. Mỗi khối được dựng rồi xoay theo hướng đi, như closure `part` của Rust.
#   - Màu [f32;3] -> Color. Hàm pick() và thứ tự gọi rnd() giữ nguyên.
#   - ray_hit trả về float hoặc null thay cho Option<f32>.
class_name Civilian
extends RefCounted

## Số dân thường tối đa trên đường
const CIV_TARGET: int = 30
const CIV_SPEED: float = 1.6
## Thời gian xác nằm lại trước khi biến mất (giây)
const CORPSE_TIME: float = 20.0

const SKINS: Array = [Color(0.96, 0.82, 0.69), Color(0.90, 0.72, 0.55), Color(0.76, 0.57, 0.40), Color(0.55, 0.38, 0.26)]
const HAIRS: Array = [Color(0.08, 0.06, 0.05), Color(0.30, 0.18, 0.09), Color(0.72, 0.55, 0.28), Color(0.55, 0.55, 0.57)]
const PANTS: Array = [Color(0.18, 0.18, 0.25), Color(0.20, 0.32, 0.55), Color(0.45, 0.38, 0.28), Color(0.12, 0.12, 0.12)]

var pos: Vector3 = Vector3.ZERO
var heading: float = 0.0
var dead: bool = false
var dead_t: float = 0.0
var help: bool = false
var turn_t: float = 0.0
var shirt: Color = Color.WHITE
var pants: Color = Color.BLACK
var skin: Color = Color.WHITE
var hair: Color = Color.BLACK
var long_hair: bool = false
## Pha bước chân (radian)
var walk: float = 0.0


static func _pick(colors: Array) -> Color:
	return colors[mini(int(Config.rnd(0.0, float(colors.size()))), colors.size() - 1)]


## Dân thường có các thuộc tính ngẫu nhiên, dùng chung cho cả hai cách sinh
static func _with_looks(pos_v: Vector3) -> Civilian:
	var c := Civilian.new()
	c.pos = pos_v
	c.heading = Config.rnd(0.0, TAU)
	c.dead = false
	c.dead_t = 0.0
	c.turn_t = Config.rnd(2.0, 6.0)
	c.help = Config.rnd(0.0, 1.0) < 0.25
	c.shirt = Color(Config.rnd(0.2, 0.9), Config.rnd(0.2, 0.9), Config.rnd(0.2, 0.9))
	c.pants = _pick(PANTS)
	c.skin = _pick(SKINS)
	c.hair = _pick(HAIRS)
	c.long_hair = Config.rnd(0.0, 1.0) < 0.4
	c.walk = Config.rnd(0.0, TAU)
	return c


## Một dân thường mới, đứng trên vỉa hè (lệch 7 m so với đường lưới)
static func random_spawn() -> Civilian:
	var k: float = (floorf(Config.rnd(0.0, float(2 * Config.GRID_N + 1))) - float(Config.GRID_N)) * Config.BLOCK
	var t: float = Config.rnd(-Config.EXT, Config.EXT)
	var off: float = 7.0 if Config.rnd(0.0, 1.0) < 0.5 else -7.0
	var p: Vector3
	if Config.rnd(0.0, 1.0) < 0.5:
		p = Vector3(k + off, 0.0, t)
	else:
		p = Vector3(t, 0.0, k + off)
	return _with_looks(p)


## Dân thường sinh trên vỉa hè gần một điểm (trong khoảng 150 m)
static func spawn_near(center: Vector3) -> Civilian:
	var off: float = 7.0 if Config.rnd(0.0, 1.0) < 0.5 else -7.0
	var along: float = Config.rnd(-150.0, 150.0)
	var p: Vector3
	if Config.rnd(0.0, 1.0) < 0.5:
		var k: float = roundf((center.x + along) / Config.BLOCK) * Config.BLOCK
		p = Vector3(k + off, 0.0, clampf(center.z + Config.rnd(-150.0, 150.0), -Config.EXT, Config.EXT))
	else:
		var k2: float = roundf((center.z + along) / Config.BLOCK) * Config.BLOCK
		p = Vector3(clampf(center.x + Config.rnd(-150.0, 150.0), -Config.EXT, Config.EXT), 0.0, k2 + off)
	return _with_looks(p)


func update(dt: float, city: City) -> void:
	if dead:
		dead_t += dt
		return
	turn_t -= dt
	if turn_t <= 0.0:
		heading += Config.rnd(-1.5, 1.5)
		turn_t = Config.rnd(2.0, 6.0)
	var f := Vector3(sin(heading), 0.0, cos(heading))
	var nxt := pos + f * CIV_SPEED * dt
	var blocked: bool = city.hit(Vector2(nxt.x, nxt.z), 0.5, 1.0) or absf(nxt.x) > Config.WORLD_LIMIT or absf(nxt.z) > Config.WORLD_LIMIT
	if blocked:
		heading += PI * 0.5 + Config.rnd(-0.5, 0.5)
		turn_t = 3.0
	else:
		pos = nxt
		walk = fmod(walk + dt * 6.0, TAU)


## Tia bắn 3D (d chuẩn hoá) trúng dân thường: coi người là một hình cầu quanh ngực.
## Trả về khoảng cách t hoặc null.
func ray_hit(o: Vector3, d: Vector3, rng: float):
	if dead:
		return null
	var center := Vector3(pos.x, 0.95, pos.z)
	var to := center - o
	var t := to.dot(d)
	if t < 0.0 or t > rng:
		return null
	var perp := (to - d * t).length()
	if perp < 0.8:
		return t
	return null


func draw(out: MeshBuilder) -> void:
	# Xoay theo hướng đi: Basis(UP, heading) cho đúng công thức (x cos + z sin, y, z cos - x sin) của bản Rust
	var xf := Transform3D(Basis(Vector3.UP, heading), pos)
	if dead:
		# Nằm ngửa: chân, thân, đầu nối nhau trên mặt đất
		Render.push_box_xf(out, xf, Vector3(0.0, 0.14, -0.45), Vector3(0.50, 0.26, 0.84), pants)
		Render.push_box_xf(out, xf, Vector3(0.0, 0.18, 0.32), Vector3(0.56, 0.32, 0.70), shirt)
		Render.push_box_xf(out, xf, Vector3(0.0, 0.22, 0.89), Vector3(0.40, 0.40, 0.42), skin)
		Render.push_box_xf(out, xf, Vector3(0.0, 0.22, 1.14), Vector3(0.42, 0.42, 0.08), hair)
		return
	var swing := sin(walk) * 0.18
	for side: float in [-1.0, 1.0]:
		var z: float = swing * side
		# Chân và giày
		Render.push_box_xf(out, xf, Vector3(0.15 * side, 0.48, z), Vector3(0.24, 0.72, 0.26), pants)
		Render.push_box_xf(out, xf, Vector3(0.15 * side, 0.06, z + 0.05), Vector3(0.26, 0.12, 0.36), Color(0.10, 0.08, 0.07))
		# Tay áo và bàn tay, vung ngược với chân
		Render.push_box_xf(out, xf, Vector3(0.37 * side, 1.30, -z * 0.5), Vector3(0.17, 0.46, 0.20), shirt)
		Render.push_box_xf(out, xf, Vector3(0.37 * side, 0.91, -z * 0.8), Vector3(0.15, 0.32, 0.17), skin)
		# Mắt
		Render.push_box_xf(out, xf, Vector3(0.09 * side, 1.80, 0.205), Vector3(0.07, 0.07, 0.02), Color(0.08, 0.08, 0.10))
	Render.push_box_xf(out, xf, Vector3(0.0, 0.88, 0.0), Vector3(0.54, 0.10, 0.30), Color(0.14, 0.10, 0.08))  # thắt lưng
	Render.push_box_xf(out, xf, Vector3(0.0, 1.23, 0.0), Vector3(0.56, 0.62, 0.32), shirt)
	Render.push_box_xf(out, xf, Vector3(0.0, 1.76, 0.0), Vector3(0.40, 0.42, 0.40), skin)
	Render.push_box_xf(out, xf, Vector3(0.0, 1.66, 0.205), Vector3(0.14, 0.04, 0.02), Color(0.55, 0.25, 0.22))  # miệng
	# Tóc: đỉnh đầu và sau gáy
	Render.push_box_xf(out, xf, Vector3(0.0, 2.00, -0.01), Vector3(0.44, 0.10, 0.44), hair)
	var back: float = 0.56 if long_hair else 0.28
	Render.push_box_xf(out, xf, Vector3(0.0, 1.97 - back * 0.5, -0.22), Vector3(0.44, back, 0.08), hair)
	if help:
		Render.push_box_xf(out, xf, Vector3(0.0, 2.7, 0.0), Vector3(0.2, 0.6, 0.2), Color(1.0, 0.85, 0.1))

# === End of file ===
