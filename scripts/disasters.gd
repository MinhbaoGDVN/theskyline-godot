# Ported from: src/disasters.rs
# Ghi chú khác biệt:
#   - Option<Event> -> null khi không có thiên tai.
#   - Option<Kind> trả về từ roll() -> null khi không có thiên tai mới.
#   - bombs: Vec<(Vec3, f32)> -> Array các [Vector3, float].
class_name Disasters
extends RefCounted

## Cứ mỗi phút kiểm tra một lần
const CHECK_EVERY: float = 60.0
## Xác suất có thiên tai mới trong mỗi lần kiểm tra
const CHANCE: float = 0.01

enum Kind { FIRE, WAR, STORM }


static func label(k: Kind) -> String:
	match k:
		Kind.FIRE:
			return "Hoả hoạn"
		Kind.WAR:
			return "Chiến tranh"
		Kind.STORM:
			return "Giông sét"
	return ""


## Thời gian kéo dài (giây)
static func duration(k: Kind) -> float:
	match k:
		Kind.FIRE:
			return 240.0
		Kind.WAR:
			return 1200.0
		Kind.STORM:
			return 900.0
	return 0.0


## Một thiên tai đang diễn ra
class Event:
	var kind: Kind = Kind.FIRE
	var left: float = 0.0
	var spot: Vector3 = Vector3.ZERO
	var tick: float = 0.0
	var dmg_t: float = 0.0
	var flash: float = 0.0
	## Bom đang rơi: [vị trí, thời gian còn lại trước khi nổ]
	var bombs: Array = []


var event: Event = null
var check_t: float = CHECK_EVERY


## Mỗi phút có 1% cơ hội có một thiên tai mới (nếu chưa có cái nào).
## Trả về Kind hoặc null.
func roll(dt: float):
	if event != null:
		return null
	check_t -= dt
	if check_t > 0.0:
		return null
	check_t = CHECK_EVERY
	if Config.rnd(0.0, 1.0) < CHANCE:
		match int(floorf(Config.rnd(0.0, 3.0))):
			0:
				return Kind.FIRE
			1:
				return Kind.WAR
			_:
				return Kind.STORM
	return null


func start(k: Kind, spot: Vector3) -> void:
	var e := Event.new()
	e.kind = k
	e.left = duration(k)
	e.spot = spot
	e.tick = 0.0
	e.dmg_t = 0.0
	e.flash = 0.0
	e.bombs = []
	event = e

# === End of file ===
