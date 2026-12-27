# Ported from: src/hud.rs
# Ghi chú khác biệt:
#   - draw_* nhận CanvasItem (ci) để vẽ trực tiếp, thay cho các hàm vẽ toàn cục của macroquad.
#   - Font null -> dùng ThemeDB.fallback_font.
#   - Chuỗi HELP giữ nguyên như bản Rust.
class_name Hud
extends RefCounted

const HELP: String = "W/S: ga/phanh (may bay: ga) | A/D: lai | Up/Down: mui may bay | E: len/xuong xe | Ctrl: chay bo | Space: phanh tay | X/Z: so | T: so tu dong | F: ban | R: hoi phuc | H: bip bip"

## Cài đặt: có hiện hướng dẫn điều khiển ở dưới cùng không
static var SHOW_HELP: bool = true


static func show_help() -> bool:
	return SHOW_HELP


static func set_show_help(v: bool) -> void:
	SHOW_HELP = v


static func _f(font: Font) -> Font:
	return font if font != null else ThemeDB.fallback_font


## Bảng thông tin ở góc trên trái, mỗi dòng một đoạn
static func draw_panel(ci: CanvasItem, font: Font, x: float, y: float, lines: Array, size: int) -> void:
	var f := _f(font)
	var lh := size * 1.4
	var w := 0.0
	for l in lines:
		w = maxf(w, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	w += 20.0
	var h := lines.size() * lh + 12.0
	ci.draw_rect(Rect2(x, y, w, h), Color(0.0, 0.0, 0.0, 0.45))
	for i in range(lines.size()):
		ci.draw_string(f, Vector2(x + 10.0, y + 8.0 + (i + 1.0) * lh - 4.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)


static func draw_help(ci: CanvasItem, font: Font) -> void:
	if not show_help():
		return
	var vp := ci.get_viewport_rect().size
	var h := 26.0
	var y := vp.y - h
	ci.draw_rect(Rect2(0.0, y, vp.x, h), Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_string(_f(font), Vector2(10.0, y + 18.0), HELP, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


static func draw_notice(ci: CanvasItem, font: Font, text: String) -> void:
	var f := _f(font)
	var vp := ci.get_viewport_rect().size
	var size := 30
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(f, Vector2((vp.x - w) / 2.0, vp.y * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)

# === End of file ===
