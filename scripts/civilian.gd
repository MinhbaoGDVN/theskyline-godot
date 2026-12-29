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


var _parts: Array = []
var _dead_parts_cache: Array = []


## Màu theo vai trò của từng người dân (áo, tóc, da... riêng)
func _roles() -> Dictionary:
	return {"shirt": shirt, "pants": pants, "skin": skin, "hair": hair,
		"shoe": Color(0.10, 0.08, 0.07), "belt": Color(0.14, 0.10, 0.08),
		"dark": Color(0.08, 0.08, 0.10), "mouth": Color(0.55, 0.25, 0.22)}


func draw(out: MeshBuilder) -> void:
	var xf := Transform3D(Basis(Vector3.UP, heading), pos)
	if dead:
		if _dead_parts_cache.is_empty():
			_dead_parts_cache = Props.recolored("civilian_dead", _roles())
		Render.push_model(out, _dead_parts_cache, xf)
		return
	if _parts.is_empty():
		_parts = Props.recolored("civilian", _roles())
	Render.push_model(out, _parts, xf)
	if help:
		# Dấu nhận biết người cần giúp: đồng xu nhỏ trên đầu
		Props.push_obj(out, "coin", Transform3D(Basis(), pos + Vector3(0.0, 2.7, 0.0)))


# === End of file ===
