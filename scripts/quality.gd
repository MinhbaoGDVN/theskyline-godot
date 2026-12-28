# Thiết lập chất lượng đồ hoạ (mới ở 1.0.3).
# Ba mức: Thấp / Vừa / Cao. Ảnh hưởng tới khoảng vẽ, khoảng chuyển sang mesh cửa sổ xa,
# bóng đổ và số dân thường. Lưu vào user://settings.cfg.
class_name Quality
extends RefCounted

enum Level { LOW, MEDIUM, HIGH }

const SETTINGS_PATH := "user://settings.cfg"

static var level: int = Level.MEDIUM
## Đặt true khi mức đổi, Game đọc cờ này để áp dụng
static var dirty: bool = false


static func name_of(l: int) -> String:
	match l:
		Level.LOW:
			return "Thấp"
		Level.HIGH:
			return "Cao"
	return "Vừa"


static func draw_dist() -> float:
	match level:
		Level.LOW:
			return 650.0
		Level.HIGH:
			return 1500.0
	return 1000.0


## Dưới khoảng này nhà dùng mesh có cửa sổ; xa hơn chỉ dùng khối tường
static func lod_near() -> float:
	match level:
		Level.LOW:
			return 120.0
		Level.HIGH:
			return 300.0
	return 160.0


static func shadows_on() -> bool:
	return level != Level.LOW


static func civ_target() -> int:
	match level:
		Level.LOW:
			return 12
		Level.HIGH:
			return 30
	return 20


## Số xe NPC tối đa
static func traffic_count() -> int:
	match level:
		Level.LOW:
			return 8
		Level.HIGH:
			return Config.TRAFFIC_COUNT
	return 12


static func cycle() -> void:
	level = (level + 1) % 3
	dirty = true
	save()


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		level = clampi(int(cfg.get_value("graphics", "level", Level.MEDIUM)), 0, 2)
	dirty = true


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "level", level)
	cfg.save(SETTINGS_PATH)
