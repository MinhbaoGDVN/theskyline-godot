# Ported from: src/fade.rs
# Ghi chú khác biệt:
#   - Option<f32> splash -> cặp biến (splashing, splash_t).
#   - Option<Screen> pending -> Menu.Screen và cờ has_pending.
#   - Vẽ lớp đen và logo trực tiếp lên CanvasItem.
class_name Fade
extends RefCounted

## Thời gian mờ vào / mờ ra (giây)
const FADE_TIME: float = 0.5
## Thời gian giữ logo khi mở game (giây)
const HOLD_TIME: float = 2.0
const CREDIT: String = "Made by The Skyline Team - Power by Rust"

var alpha: float = 0.0
var has_pending: bool = false
var pending: int = Menu.Screen.MENU
var splashing: bool = true
var splash_t: float = 0.0


## Yêu cầu chuyển sang màn hình khác
func request(s: int) -> void:
	if not has_pending:
		has_pending = true
		pending = s


func update(dt: float, menu: Menu) -> void:
	if splashing:
		var t := splash_t + dt
		var total := 2.0 * FADE_TIME + HOLD_TIME
		if t >= total:
			splashing = false
			splash_t = 0.0
			alpha = 0.0
		else:
			splash_t = t
			var a: float
			if t < FADE_TIME:
				a = t / FADE_TIME
			elif t < FADE_TIME + HOLD_TIME:
				a = 1.0
			else:
				a = 1.0 - (t - FADE_TIME - HOLD_TIME) / FADE_TIME
			alpha = clampf(a, 0.0, 1.0)
		return
	if has_pending:
		alpha = minf(alpha + dt / FADE_TIME, 1.0)
		if alpha >= 1.0:
			has_pending = false
			menu.screen = pending
	else:
		alpha = maxf(alpha - dt / FADE_TIME, 0.0)


## Vẽ lớp đen, logo đập nhẹ ở giữa, và dòng credit bên dưới
func draw(ci: CanvasItem, tex: Texture2D, font: Font) -> void:
	if alpha <= 0.0:
		return
	var vp := ci.get_viewport_rect().size
	var w := vp.x
	var h := vp.y
	ci.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.0, 0.0, 0.0, alpha))

	var pulse := 1.0 + 0.04 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	var dw := w * 0.18 * pulse
	var dh := dw * tex.get_height() / tex.get_width()
	var cy := h * 0.46
	ci.draw_texture_rect(tex, Rect2((w - dw) / 2.0, cy - dh / 2.0, dw, dh), false, Color(1, 1, 1, alpha))

	var f := font if font != null else ThemeDB.fallback_font
	var size := 22
	var tw := f.get_string_size(CREDIT, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(f, Vector2((w - tw) / 2.0, cy + dh / 2.0 + 44.0), CREDIT, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.85, 0.87, 0.9, alpha))

# === End of file ===
