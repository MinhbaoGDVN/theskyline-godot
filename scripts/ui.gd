# Lớp giao diện dùng chung (mới ở 1.0.3): thẻ bo góc có viền, thanh tiến trình, nhãn.
# Dùng StyleBoxFlat của Godot nên góc bo và viền sắc nét ở mọi độ phân giải.
class_name Ui
extends RefCounted

const BG := Color(0.03, 0.06, 0.09, 0.82)
const BORDER := Color(0.01, 0.58, 0.99, 0.55)
const TEXT := Color(0.91, 0.93, 0.94, 1.0)
const MUTED := Color(0.62, 0.68, 0.74, 1.0)
const ACCENT := Color(0.01, 0.58, 0.99, 1.0)
const GOOD := Color(0.24, 0.84, 0.44, 1.0)
const BAD := Color(0.95, 0.27, 0.32, 1.0)
const WARN := Color(0.98, 0.75, 0.14, 1.0)

static var _style_cache: Dictionary = {}


static func _style(fill: Color, radius: int, border: Color, border_w: int) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d" % [fill, radius, border, border_w]
	if not _style_cache.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(radius)
		sb.border_color = border
		sb.set_border_width_all(border_w)
		sb.anti_aliasing = true
		sb.shadow_color = Color(0, 0, 0, 0.35)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		_style_cache[key] = sb
	return _style_cache[key]


## Thẻ bo góc có viền mỏng
static func card(ci: CanvasItem, rect: Rect2, radius: int = 16, fill: Color = BG, border: Color = BORDER) -> void:
	_style(fill, radius, border, 1).draw(ci.get_canvas_item(), rect)


## Thanh tiến trình bo góc (frac 0..1)
static func bar(ci: CanvasItem, rect: Rect2, frac: float, color: Color) -> void:
	var r := int(rect.size.y * 0.5)
	ci.draw_style_box(_style(Color(0, 0, 0, 0.45), r, Color(0, 0, 0, 0), 0), rect)
	var f := clampf(frac, 0.0, 1.0)
	if f > 0.01:
		var fill := Rect2(rect.position, Vector2(maxf(rect.size.x * f, rect.size.y), rect.size.y))
		ci.draw_style_box(_style(color, r, Color(0, 0, 0, 0), 0), fill)


## Nhãn nhỏ dạng viên thuốc (chip)
static func chip(ci: CanvasItem, font: Font, pos: Vector2, text: String, size: int, color: Color = TEXT, fill: Color = BG) -> Vector2:
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var h := size * 1.9
	var rect := Rect2(pos, Vector2(tw + 22.0, h))
	card(ci, rect, int(h * 0.5), fill, Color(0, 0, 0, 0))
	ci.draw_string(font, pos + Vector2(11.0, h * 0.5 + size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return rect.size


static func text_w(font: Font, text: String, size: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
