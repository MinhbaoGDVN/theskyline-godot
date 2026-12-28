# Ported from: src/menu.rs
# Ghi chú khác biệt:
#   - Âm lượng: AtomicU32 -> static var (float). Hàm master_volume(), set_master_volume(), ...
#   - Vẽ trực tiếp lên CanvasItem (draw_rect, draw_string, draw_colored_polygon).
#   - Phím: Keys.pressed (cạnh lên). Chuột: get_mouse_position của viewport.
#   - Tọa độ theo màn hình 720 px, nhân với s = chiều cao / 720 như bản Rust.
#   - Thứ tự xử lý trong frame giữ như bản Rust.
class_name Menu
extends RefCounted

## Màn hình đang hiển thị
enum Screen { MENU, SETTINGS, CREDITS, PLAYING }
## Kết quả một khung hình của menu
enum MenuResult { NONE, PLAY, QUIT }

static var MASTER_VOL: float = 0.7
static var MUSIC_VOL: float = 0.5
static var SFX_VOL: float = 0.8

const MAIN_ITEMS: Array = ["Chơi", "Cài đặt", "Credit", "Thoát"]
const BTN_W: float = 420.0
const BTN_H: float = 76.0
const BTN_GAP: float = 104.0
## Vị trí cụm nút, theo tỉ lệ màn hình
const COL_X: float = 0.07
const COL_Y: float = 0.42

const SET_ROWS: int = 8
const SET_W: float = 620.0
const SET_H: float = 40.0
## Vị trí y của từng hàng: 0-2 âm thanh, 3 điều khiển, 4 hiển thị, 5 quay lại (theo màn hình 720 px)
const ROW_Y: Array = [128.0, 176.0, 224.0, 304.0, 384.0, 432.0, 480.0, 556.0]
## Tiêu đề từng nhóm
const HEAD_Y: Array = [[110.0, "ÂM THANH"], [286.0, "ĐIỀU KHIỂN"], [366.0, "HIỂN THỊ"]]

var screen: Screen = Screen.MENU
var sel: int = 0
var bg: Texture2D = null


static func master_volume() -> float:
	return MASTER_VOL


static func music_volume() -> float:
	return MUSIC_VOL


static func sfx_volume() -> float:
	return SFX_VOL


static func set_master_volume(v: float) -> void:
	MASTER_VOL = clampf(v, 0.0, 1.0)


static func set_music_volume(v: float) -> void:
	MUSIC_VOL = clampf(v, 0.0, 1.0)


static func set_sfx_volume(v: float) -> void:
	SFX_VOL = clampf(v, 0.0, 1.0)


func _init() -> void:
	bg = load("res://assets/images/menu-bg.png")


static func _gold() -> Color:
	return Color(0.97, 0.72, 0.16, 1.0)


static func _pct(v: float) -> int:
	return roundi(v * 100.0)


static func _onoff(b: bool) -> String:
	return "BẬT" if b else "TẮT"


static func _inside(mx: float, my: float, x: float, y: float, w: float, h: float) -> bool:
	return mx >= x and mx <= x + w and my >= y and my <= y + h


static func _font(f: Font) -> Font:
	return f if f != null else ThemeDB.fallback_font


func _mouse(ci: CanvasItem) -> Vector2:
	return ci.get_viewport().get_mouse_position()


func frame(ci: CanvasItem, font: Font) -> int:
	var vp := ci.get_viewport_rect().size
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color.BLACK)
	ci.draw_texture_rect(bg, Rect2(Vector2.ZERO, vp), false)
	match screen:
		Screen.SETTINGS:
			return _settings_frame(ci, font)
		Screen.CREDITS:
			return _credits_frame(ci, font)
	return _main_frame(ci, font)


func _main_frame(ci: CanvasItem, font: Font) -> int:
	var vp := ci.get_viewport_rect().size
	var x := vp.x * COL_X
	var y0 := vp.y * COL_Y
	_draw_panel(ci, x - 28.0, y0 - 28.0, BTN_W + 56.0, BTN_GAP * (MAIN_ITEMS.size() - 1) + BTN_H + 56.0)

	var m := _mouse(ci)
	var result := MenuResult.NONE
	for i in range(MAIN_ITEMS.size()):
		var by := y0 + i * BTN_GAP
		var hover := _inside(m.x, m.y, x, by, BTN_W, BTN_H)
		if hover:
			sel = i
		var selected := i == sel
		var clicked := (hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT)) or (selected and Keys.pressed(KEY_ENTER))
		_draw_button(ci, font, MAIN_ITEMS[i], x, by, BTN_W, BTN_H, 30, selected)
		if clicked:
			match i:
				0:
					result = MenuResult.PLAY
				1:
					screen = Screen.SETTINGS
					sel = 0
				2:
					screen = Screen.CREDITS
					sel = 0
				_:
					result = MenuResult.QUIT
	if Keys.pressed(KEY_UP) or Keys.pressed(KEY_W):
		sel = (sel + MAIN_ITEMS.size() - 1) % MAIN_ITEMS.size()
	if Keys.pressed(KEY_DOWN) or Keys.pressed(KEY_S):
		sel = (sel + 1) % MAIN_ITEMS.size()
	return result


func _credits_frame(ci: CanvasItem, font: Font) -> int:
	var vp := ci.get_viewport_rect().size
	var w := vp.x
	var s := vp.y / 720.0
	var x0 := (w - SET_W) / 2.0
	_draw_panel(ci, x0 - 28.0, 90.0 * s, SET_W + 56.0, 520.0 * s)
	_centered(ci, font, "CREDIT", w / 2.0, 140.0 * s, 40, _gold())

	# (tên, vai trò, link YouTube hoặc chuỗi rỗng)
	var people := [
		["EzimerMC", "Music, Idea/Designer", "https://www.youtube.com/@EzimerMC"],
		["k9os", "Tester", "https://www.youtube.com/@k9os.2"],
		["MinhbaoGDVN", "Coder, Model", "https://www.youtube.com/@MinhbaoGDVN_real"],
		["Panda boy", "Model", ""],
	]
	for i in range(people.size()):
		var y := (190.0 + i * 80.0) * s
		var p: Array = people[i]
		_centered(ci, font, p[0], w / 2.0, y, 28, Color.WHITE)
		_centered(ci, font, p[1], w / 2.0, y + 26.0 * s, 20, Color(0.75, 0.8, 0.9, 1.0))
		if p[2] != "":
			_centered(ci, font, p[2], w / 2.0, y + 48.0 * s, 16, Color(0.45, 0.75, 1.0, 1.0))

	var bw := BTN_W
	var bh := SET_H * s
	var bx := (w - bw) / 2.0
	var by := 540.0 * s
	var m := _mouse(ci)
	var hover := _inside(m.x, m.y, bx, by, bw, bh)
	var clicked := (hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT)) or Keys.pressed(KEY_ENTER)
	_draw_button(ci, font, "Quay lại", bx, by, bw, bh, 26, true)
	if clicked or Keys.pressed(KEY_ESCAPE):
		screen = Screen.MENU
		sel = 2
	return MenuResult.NONE


func _settings_frame(ci: CanvasItem, font: Font) -> int:
	var vp := ci.get_viewport_rect().size
	var w := vp.x
	var s := vp.y / 720.0
	var x0 := (w - SET_W) / 2.0
	_draw_panel(ci, x0 - 28.0, 90.0 * s, SET_W + 56.0, 530.0 * s)
	for h in HEAD_Y:
		_centered(ci, font, h[1], w / 2.0, h[0] * s, 22, _gold())

	var master := master_volume()
	var music := music_volume()
	var sfx := sfx_volume()
	var invert := Controls.invert_plane()
	var notice := Weather.show_notice()
	var help := Hud.show_help()
	var labels: Array = [
		"Âm lượng tổng: %d%%" % _pct(master),
		"Nhạc nền: %d%%" % _pct(music),
		"Hiệu ứng: %d%%" % _pct(sfx),
		"Đảo ngược điều khiển máy bay: %s" % _onoff(invert),
		"Chất lượng đồ hoạ: %s" % Quality.name_of(Quality.level),
		"Thông báo thời tiết: %s" % _onoff(notice),
		"Hướng dẫn điều khiển: %s" % _onoff(help),
		"Quay lại",
	]

	var m := _mouse(ci)
	var left := Keys.pressed(KEY_LEFT) or Keys.pressed(KEY_A)
	var right := Keys.pressed(KEY_RIGHT) or Keys.pressed(KEY_D)
	var toggle_invert := false
	var toggle_notice := false
	var toggle_quality := false
	var toggle_help := false
	var back := false
	for i in range(SET_ROWS):
		var bw := BTN_W if i == SET_ROWS - 1 else SET_W
		var bh := SET_H * s
		var bx := (w - bw) / 2.0
		var by: float = ROW_Y[i] * s
		var hover := _inside(m.x, m.y, bx, by, bw, bh)
		if hover:
			sel = i
		var selected := i == sel
		var clicked := (hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT)) or (selected and Keys.pressed(KEY_ENTER))
		_draw_button(ci, font, labels[i], bx, by, bw, bh, 26, selected)

		if i < 3:
			# Thanh trượt nằm ngay trong nút
			var cur: float
			match i:
				0:
					cur = master
				1:
					cur = music
				_:
					cur = sfx
			var px := bx + 16.0
			var pw := bw - 32.0
			var py := by + bh - 12.0
			ci.draw_rect(Rect2(px, py, pw, 6.0), Color(0.0, 0.0, 0.0, 0.55))
			ci.draw_rect(Rect2(px, py, pw * cur, 6.0), _gold())
			if hover and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_set_slider(i, (m.x - px) / pw)
			if selected:
				if left:
					_set_slider(i, cur - 0.05)
				if right:
					_set_slider(i, cur + 0.05)
		elif clicked:
			match i:
				3:
					toggle_invert = true
				4:
					toggle_quality = true
				5:
					toggle_notice = true
				6:
					toggle_help = true
				_:
					back = true

	if Keys.pressed(KEY_UP) or Keys.pressed(KEY_W):
		sel = (sel + SET_ROWS - 1) % SET_ROWS
	if Keys.pressed(KEY_DOWN) or Keys.pressed(KEY_S):
		sel = (sel + 1) % SET_ROWS
	if toggle_invert:
		Controls.set_invert_plane(not invert)
	if toggle_quality:
		Quality.cycle()
	if toggle_notice:
		Weather.set_show_notice(not notice)
	if toggle_help:
		Hud.set_show_help(not help)
	if back or Keys.pressed(KEY_ESCAPE):
		screen = Screen.MENU
		sel = 1
	return MenuResult.NONE


static func _set_slider(i: int, v: float) -> void:
	match i:
		0:
			set_master_volume(v)
		1:
			set_music_volume(v)
		_:
			set_sfx_volume(v)


static func _centered(ci: CanvasItem, font: Font, text: String, cx: float, cy: float, size: int, color: Color) -> void:
	var f := _font(font)
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(f, Vector2(cx - tw / 2.0, cy), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Khung nền mờ phía sau cụm nút, có vạch vàng ở trên
static func _draw_panel(ci: CanvasItem, x: float, y: float, w: float, h: float) -> void:
	ci.draw_rect(Rect2(x, y, w, h), Color(0.0, 0.0, 0.0, 0.40))
	ci.draw_rect(Rect2(x, y, w, 4.0), _gold())


## Nút lớn: bóng đổ, nền gradient giả, viền vàng khi được chọn, mũi tên hai bên
static func _draw_button(ci: CanvasItem, font: Font, label: String, x: float, y: float, w: float, h: float, size: int, selected: bool) -> void:
	ci.draw_rect(Rect2(x + 6.0, y + 8.0, w, h), Color(0.0, 0.0, 0.0, 0.45))
	var fill := Color(0.20, 0.45, 0.95, 1.0) if selected else Color(0.11, 0.14, 0.20, 0.94)
	ci.draw_rect(Rect2(x, y, w, h), fill)
	var shine := 0.16 if selected else 0.05
	ci.draw_rect(Rect2(x, y, w, h * 0.45), Color(1.0, 1.0, 1.0, shine))
	var edge := _gold() if selected else Color(0.50, 0.55, 0.65, 1.0)
	ci.draw_rect(Rect2(x, y, w, h), edge, false, 3.0)
	ci.draw_rect(Rect2(x + 6.0, y + 6.0, w - 12.0, h - 12.0), Color(1.0, 1.0, 1.0, 0.18), false, 1.0)
	if selected:
		var cy := y + h / 2.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 22.0, cy - 10.0), Vector2(x + 22.0, cy + 10.0), Vector2(x + 36.0, cy)]), _gold())
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w - 22.0, cy - 10.0), Vector2(x + w - 22.0, cy + 10.0), Vector2(x + w - 36.0, cy)]), _gold())
	var f := _font(font)
	var tw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var tx := x + (w - tw) / 2.0
	var ty := y + h / 2.0 + size * 0.35 - 4.0
	ci.draw_string(f, Vector2(tx + 2.0, ty + 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.0, 0.0, 0.0, 0.5))
	ci.draw_string(f, Vector2(tx, ty), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)

# === End of file ===
