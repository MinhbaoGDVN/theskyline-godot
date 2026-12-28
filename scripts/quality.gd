# Thiết lập chất lượng đồ hoạ.
# Các mức: Thấp / Vừa / Cao / Eco-Boost.
# Eco-Boost giữ chất lượng như mức Cao, nhưng tự giảm khoảng vẽ, số xe và độ phân giải 3D
# khi khung hình bị chậm, rồi tự tăng lại khi máy đã kịp. Mục tiêu: hình đẹp và FPS ổn định.
# Lưu vào user://settings.cfg.
class_name Quality
extends RefCounted

enum Level { LOW, MEDIUM, HIGH, ECO }

const SETTINGS_PATH := "user://settings.cfg"
## Ngưỡng thời gian khung hình (ms): trên SLOW_MS là chậm, dưới FAST_MS là dư sức
const SLOW_MS: float = 20.0
const FAST_MS: float = 14.0

static var level: int = Level.MEDIUM
## Đặt true khi cần áp dụng lại (đổi mức, hoặc Eco-Boost thay đổi)
static var dirty: bool = false
## Hệ số tự động của Eco-Boost: 1.0 là đầy đủ, thấp hơn là đang giảm tải
static var scale: float = 1.0
static var _slow_t: float = 0.0
static var _fast_t: float = 0.0


static func name_of(l: int) -> String:
	match l:
		Level.LOW:
			return "Thấp"
		Level.HIGH:
			return "Cao"
		Level.ECO:
			return "Eco-Boost"
	return "Vừa"


static func is_eco() -> bool:
	return level == Level.ECO


## Mức nền: Eco-Boost dùng nền của mức Cao
static func _base() -> int:
	return Level.HIGH if is_eco() else level


## Hệ số áp cho các thông số: Eco-Boost co giãn theo scale, mức khác luôn là 1
static func _k(lo: float) -> float:
	return lerpf(lo, 1.0, scale) if is_eco() else 1.0


static func draw_dist() -> float:
	var base := 1000.0
	match _base():
		Level.LOW:
			base = 650.0
		Level.HIGH:
			base = 1500.0
	return base * _k(0.55)


## Dưới khoảng này nhà dùng mesh có cửa sổ; xa hơn chỉ dùng khối tường
static func lod_near() -> float:
	var base := 160.0
	match _base():
		Level.LOW:
			base = 120.0
		Level.HIGH:
			base = 300.0
	return base * _k(0.6)


static func shadows_on() -> bool:
	return _base() != Level.LOW


static func civ_target() -> int:
	match _base():
		Level.LOW:
			return 12
		Level.HIGH:
			return 30
	return 20


## Số xe NPC tối đa
static func traffic_count() -> int:
	var base := 12
	match _base():
		Level.LOW:
			base = 8
		Level.HIGH:
			base = Config.TRAFFIC_COUNT
	return maxi(4, roundi(base * _k(0.5)))


## Độ phân giải 3D: Eco-Boost co xuống khi cần, các mức khác luôn đầy đủ
static func render_scale() -> float:
	return lerpf(0.7, 1.0, scale) if is_eco() else 1.0


## Gọi mỗi frame: Eco-Boost tự điều chỉnh theo thời gian khung hình
static func tick(frame_ms: float, dt: float) -> void:
	if not is_eco():
		return
	if frame_ms > SLOW_MS:
		_fast_t = 0.0
		_slow_t += dt
		if _slow_t > 1.5:
			_slow_t = 0.0
			scale = maxf(0.0, scale - 0.1)
			dirty = true
	elif frame_ms < FAST_MS:
		_slow_t = 0.0
		_fast_t += dt
		if _fast_t > 4.0 and scale < 1.0:
			_fast_t = 0.0
			scale = minf(1.0, scale + 0.05)
			dirty = true
	else:
		_slow_t = 0.0
		_fast_t = 0.0


static func cycle() -> void:
	level = (level + 1) % 4
	scale = 1.0
	dirty = true
	save()


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		level = clampi(int(cfg.get_value("graphics", "level", Level.MEDIUM)), 0, 3)
	scale = 1.0
	dirty = true


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "level", level)
	cfg.save(SETTINGS_PATH)
