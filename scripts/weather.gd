# Ported from: src/weather.rs
# Ghi chú khác biệt:
#   - Thời tiết là logic + tính màu trời. Vẽ trên CanvasItem (mưa, sương, mặt trời, thông báo).
#   - Màu trời: clear_background -> RenderingServer.set_default_clear_color.
#   - Mặt trời: unproject_position của Camera3D thay cho ma trận tự tính.
#   - Hằng số giữ nguyên. Thứ tự gọi rnd() giữ như bản Rust.
#   - Các cờ AtomicBool -> static var.
class_name Weather
extends RefCounted

## Một ngày đêm (giây thực)
const DAY_LEN: float = 240.0
## Mỗi kiểu thời tiết kéo dài (giây thực)
const WEATHER_LEN: float = 90.0
## Thời gian hiện thông báo thời tiết
const NOTICE_TIME: float = 4.0
const DROPS: int = 180

enum Kind { CLEAR, CLOUDY, RAIN, FOG }

## Cài đặt: có hiện thông báo thời tiết không
static var SHOW_NOTICE: bool = true
## Giông sét: giữ trời mưa, không đổi thời tiết
static var FORCE_RAIN: bool = false


static func show_notice() -> bool:
	return SHOW_NOTICE


static func set_show_notice(v: bool) -> void:
	SHOW_NOTICE = v


static func kind_name(k: Kind) -> String:
	match k:
		Kind.CLEAR:
			return "Trời quang"
		Kind.CLOUDY:
			return "Nhiều mây"
		Kind.RAIN:
			return "Mưa"
		Kind.FOG:
			return "Sương mù"
	return ""


## Mức xám hoá của bầu trời (0 = trong xanh)
static func grey(k: Kind) -> float:
	match k:
		Kind.CLEAR:
			return 0.0
		Kind.CLOUDY:
			return 0.35
		Kind.RAIN:
			return 0.55
		Kind.FOG:
			return 0.8
	return 0.0


## Thời điểm trong ngày, 0..DAY_LEN (0 = nửa đêm, DAY_LEN/2 = trưa)
var time: float = DAY_LEN * 0.35
var kind: Kind = Kind.CLEAR
var kind_t: float = 0.0
var notice_t: float = NOTICE_TIME
## Hạt mưa: Vector3(x, y, tốc độ), x và y theo tỉ lệ 0..1 của màn hình
var drops: Array = []


func _init() -> void:
	for i in range(DROPS):
		drops.append(Vector3(Config.rnd(0.0, 1.0), Config.rnd(0.0, 1.0), Config.rnd(1.2, 1.8)))


func pick_kind() -> Kind:
	var r := Config.rnd(0.0, 1.0)
	if r < 0.35:
		return Kind.CLEAR
	elif r < 0.6:
		return Kind.CLOUDY
	elif r < 0.85:
		return Kind.RAIN
	return Kind.FOG


## Bật/tắt trời mưa cố định (dùng cho giông sét)
func force_rain(on: bool) -> void:
	FORCE_RAIN = on
	if on:
		kind = Kind.RAIN


func update(dt: float) -> void:
	time = fposmod(time + dt, DAY_LEN)
	kind_t += dt
	if kind_t >= WEATHER_LEN and not FORCE_RAIN:
		kind_t = 0.0
		var next := pick_kind()
		if next != kind:
			kind = next
			notice_t = NOTICE_TIME
	notice_t = maxf(notice_t - dt, 0.0)
	for i in range(drops.size()):
		var d: Vector3 = drops[i]
		d.y += d.z * dt
		if d.y > 1.0:
			d.y -= 1.0
			d.x = Config.rnd(0.0, 1.0)
		drops[i] = d


## Độ cao mặt trời: -1 (nửa đêm) đến 1 (trưa)
func elevation() -> float:
	return -cos(TAU * time / DAY_LEN)


## Màu trời theo giờ và thời tiết. Đồng thời cập nhật độ đậm bóng đổ.
func sky_color() -> Color:
	var e := elevation()
	var d := clampf(e * 2.5 + 0.5, 0.0, 1.0)
	Shadow.set_shadow_strength(minf(d * 1.5, 1.0))

	var night := Vector3(0.04, 0.06, 0.14)
	var day := Vector3(0.55, 0.8, 1.0)
	var sky := night.lerp(day, d)
	var dusk := (1.0 - minf(absf(e) * 4.0, 1.0)) * 0.6
	sky = sky.lerp(Vector3(0.95, 0.55, 0.35), dusk)
	var grey_v := Vector3(0.62, 0.64, 0.68) * (0.4 + 0.6 * d)
	sky = sky.lerp(grey_v, grey(kind))
	return Color(sky.x, sky.y, sky.z, 1.0)


## Xoá nền bằng màu trời rồi vẽ mặt trời. ci: CanvasItem để vẽ, cam: ChaseCam.
func draw_sky(ci: CanvasItem, cam: Camera3D, look: Vector3) -> void:
	RenderingServer.set_default_clear_color(sky_color())
	var e := elevation()
	# Mặt trời đặt đối diện với hướng bóng đổ trên màn hình.
	if e > -0.05 and kind != Kind.FOG:
		var a := clampf(e * 6.0 + 0.3, 0.0, 1.0) * (1.0 - grey(kind))
		var vp := ci.get_viewport_rect().size
		var w := vp.x
		var h := vp.y
		var margin := 60.0

		# Đúng vị trí thật của mặt trời (nếu đang nằm trong màn hình)
		var far := cam.global_position + Render.light_dir() * 5000.0
		var p = _to_screen(cam, far)
		if p != null and p.x > margin and p.x < w - margin and p.y > margin and p.y < h - margin:
			_draw_sun(ci, p.x, p.y, 1.0, a)
			return

		# Ngoài màn hình: hướng bóng đổ trên mặt đất quanh điểm nhìn, rồi lấy ngược lại
		var ld := Render.light_dir()
		var lxz := Vector3(ld.x, 0.0, ld.z)
		lxz = lxz.normalized() if lxz.length_squared() > 0.0 else Vector3.ZERO
		var g := Vector3(look.x, 0.0, look.z)
		var p0 = _to_screen(cam, g)
		var p1 = _to_screen(cam, g - lxz * 50.0)
		if p0 != null and p1 != null:
			var sd: Vector2 = p1 - p0
			sd = sd.normalized() if sd.length_squared() > 0.0 else Vector2.ZERO
			var sun_dir := -sd
			if sun_dir.length_squared() > 0.0:
				var c := Vector2(w * 0.5, h * 0.5)
				var sx := minf((w * 0.5 - margin) / maxf(absf(sun_dir.x), 1e-4), (h * 0.5 - margin) / maxf(absf(sun_dir.y), 1e-4))
				var ps := c + sun_dir * sx
				_draw_sun(ci, ps.x, ps.y, 0.45, a * 0.9)


## Chiếu điểm 3D lên màn hình. Trả về Vector2 hoặc null nếu nằm sau camera.
static func _to_screen(cam: Camera3D, p: Vector3):
	if cam.is_position_behind(p):
		return null
	return cam.unproject_position(p)


## Lớp phủ thời tiết vẽ lên trên cảnh 3D (mưa, sương)
func draw_overlay(ci: CanvasItem) -> void:
	var vp := ci.get_viewport_rect().size
	var w := vp.x
	var h := vp.y
	match kind:
		Kind.CLEAR:
			pass
		Kind.CLOUDY:
			ci.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.5, 0.52, 0.56, 0.12))
		Kind.FOG:
			ci.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.8, 0.82, 0.85, 0.35))
		Kind.RAIN:
			ci.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.1, 0.14, 0.2, 0.12))
			for d in drops:
				var x: float = d.x * w
				var y: float = d.y * h
				ci.draw_line(Vector2(x, y), Vector2(x - 5.0, y + 16.0), Color(0.75, 0.85, 1.0, 0.5), 1.5)


## Thông báo thời tiết ở góc trái màn hình
func draw_notice(ci: CanvasItem, font: Font) -> void:
	if not show_notice():
		return
	var f := font if font != null else ThemeDB.fallback_font
	var text := "Thời tiết: %s" % kind_name(kind)
	var size := 22
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var x := 12.0
	var y := 185.0
	ci.draw_rect(Rect2(x, y, tw + 20.0, 34.0), Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_string(f, Vector2(x + 10.0, y + 24.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, 1))


## Vẽ mặt trời tại (x, y) với tỉ lệ kích thước scale
static func _draw_sun(ci: CanvasItem, x: float, y: float, scale: float, a: float) -> void:
	ci.draw_circle(Vector2(x, y), 70.0 * scale, Color(1.0, 0.95, 0.7, 0.15 * a))
	ci.draw_circle(Vector2(x, y), 42.0 * scale, Color(1.0, 0.97, 0.75, 0.35 * a))
	ci.draw_circle(Vector2(x, y), 30.0 * scale, Color(1.0, 0.98, 0.85, a))

# === End of file ===
