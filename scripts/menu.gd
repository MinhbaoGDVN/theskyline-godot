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
## Tab đang mở trong Cài đặt: 0 Âm thanh, 1 Điều khiển, 2 Hiển thị
var tab: int = 0
var _tab_x: float = -1.0
var _enter_ms: int = 0
var _last_screen: int = -1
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
	return Ui.ACCENT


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
	var t := _since_enter()
	for i in range(MAIN_ITEMS.size()):
		var by := y0 + i * BTN_GAP
		var pt := _ease_out((t - 0.1 - 0.08 * i) / 0.4)
		var bx := x - (1.0 - pt) * 60.0
		var hover := _inside(m.x, m.y, bx, by, BTN_W, BTN_H)
		if hover:
			sel = i
		var selected := i == sel
		var clicked := (hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT)) or (selected and Keys.pressed(KEY_ENTER))
		_draw_button(ci, font, MAIN_ITEMS[i], bx, by, BTN_W, BTN_H, 30, selected)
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
	_centered(ci, font, "THE SKYLINE TEAM", w / 2.0, 140.0 * s, 40, _gold())

	# (tên, vai trò, link YouTube hoặc chuỗi rỗng)
	var people := [
		["EzimerMC", "Header Developer - Code/Model/Test"],
		["MinhbaoGDVN", "Owner - Code/Model/Test"],
	]
	for i in range(people.size()):
		var y := (200.0 + i * 96.0) * s
		var p: Array = people[i]
		_centered(ci, font, p[0], w / 2.0, y, 28, Color.WHITE)
		_centered(ci, font, p[1], w / 2.0, y + 30.0 * s, 18, Color(0.62, 0.68, 0.74, 1.0))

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


## Các hàng theo từng tab (chỉ số hàng: 0-2 âm thanh, 3 đảo máy bay, 4 chất lượng, 5 thời tiết, 6 hướng dẫn)
const TAB_ROWS: Array = [[0, 1, 2], [3], [4, 5, 6]]
const TAB_NAMES: Array = ["Âm thanh", "Điều khiển", "Hiển thị"]
const BACK_ROW: int = 7


func _settings_frame(ci: CanvasItem, font: Font) -> int:
	var vp := ci.get_viewport_rect().size
	var w := vp.x
	var s := vp.y / 720.0
	var t := _since_enter()
	var pw := SET_W + 48.0
	var x0 := (w - pw) / 2.0
	var inner := x0 + 24.0
	var bw := pw - 48.0
	var rise := (1.0 - _ease_out(t / 0.45)) * 24.0 * s
	var oy := rise

	# Khung chính và tiêu đề
	_draw_panel(ci, x0, 70.0 * s + oy, pw, 620.0 * s)
	_centered(ci, font, "CÀI ĐẶT", w / 2.0, 116.0 * s + oy, 28, Color.WHITE)

	# Thanh tab: ba nút bo góc, tab đang mở có nền xanh
	var tab_w := (bw - 12.0) / 3.0
	var tab_h := 36.0 * s
	var tab_y := 140.0 * s + oy
	var m := _mouse(ci)
	for i in range(TAB_NAMES.size()):
		var tx := inner + i * (tab_w + 6.0)
		var active := i == tab
		var hover := _inside(m.x, m.y, tx, tab_y, tab_w, tab_h)
		if hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT) and not active:
			tab = i
			sel = TAB_ROWS[tab][0]
		var fill := Color(0.01, 0.58, 0.99, 0.95) if active else Color(0.06, 0.09, 0.13, 0.9)
		var edge := Color(0.55, 0.85, 1.0, 0.9) if active else Ui.BORDER
		Ui.card(ci, Rect2(tx, tab_y, tab_w, tab_h), 12, fill, edge)
		_centered(ci, font, TAB_NAMES[i], tx + tab_w / 2.0, tab_y + tab_h * 0.5 + 6.0 * s, 16, Color.WHITE if active else Ui.MUTED)

	# Dữ liệu hiển thị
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
		"Đảo ngược máy bay: %s" % _onoff(invert),
		"Chất lượng: %s" % Quality.name_of(Quality.level),
		"Thông báo thời tiết: %s" % _onoff(notice),
		"Hướng dẫn phím: %s" % _onoff(help),
	]

	var toggle_invert := false
	var toggle_notice := false
	var toggle_help := false
	var toggle_quality := false
	var back := false
	var rows: Array = TAB_ROWS[tab]
	var left := Keys.pressed(KEY_LEFT) or Keys.pressed(KEY_A)
	var right := Keys.pressed(KEY_RIGHT) or Keys.pressed(KEY_D)
	if not (rows.has(sel) or sel == BACK_ROW):
		sel = rows[0]

	# Hàng của tab đang mở, xếp từ trên xuống, có hiệu ứng xuất hiện lần lượt
	var row_h := 46.0 * s
	for k in range(rows.size()):
		var i: int = rows[k]
		var delay := 0.06 * k
		var pt := _ease_out((t - 0.15 - delay) / 0.35)
		var ry := (206.0 + k * 56.0) * s + oy + (1.0 - pt) * 18.0 * s
		var hover := _inside(m.x, m.y, inner, ry, bw, row_h)
		if hover:
			sel = i
		var selected := i == sel
		var clicked := (hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT)) or (selected and Keys.pressed(KEY_ENTER))
		_draw_button(ci, font, labels[i], inner, ry, bw, row_h, 18, selected)

		if i < 3:
			var cur: float
			match i:
				0:
					cur = master
				1:
					cur = music
				_:
					cur = sfx
			var px := inner + 16.0
			var pw2 := bw - 32.0
			var py := ry + row_h - 9.0
			ci.draw_rect(Rect2(px, py, pw2, 4.0), Color(0.0, 0.0, 0.0, 0.5))
			ci.draw_rect(Rect2(px, py, pw2 * cur, 4.0), Ui.ACCENT)
			if hover and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_set_slider(i, (m.x - px) / pw2)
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

	# Nút Quay lại ở dưới cùng
	var bk_w := 240.0 * s
	var bk_x := (w - bk_w) / 2.0
	var bk_y := 620.0 * s + oy
	var bk_hover := _inside(m.x, m.y, bk_x, bk_y, bk_w, 40.0 * s)
	if bk_hover:
		sel = BACK_ROW
	var bk_clicked := (bk_hover and Keys.mouse_pressed(MOUSE_BUTTON_LEFT)) or (sel == BACK_ROW and Keys.pressed(KEY_ENTER))
	_draw_button(ci, font, "Quay lại", bk_x, bk_y, bk_w, 40.0 * s, 18, sel == BACK_ROW)
	if bk_clicked:
		back = true

	# Điều hướng: lên/xuống trong tab, phím 1-3 đổi tab
	var order: Array = rows.duplicate()
	order.append(BACK_ROW)
	var pos := order.find(sel)
	if Keys.pressed(KEY_UP) or Keys.pressed(KEY_W):
		pos = maxi(pos - 1, 0)
		sel = order[pos]
	if Keys.pressed(KEY_DOWN) or Keys.pressed(KEY_S):
		pos = mini(pos + 1, order.size() - 1)
		sel = order[pos]
	for k in range(TAB_NAMES.size()):
		if Keys.pressed(KEY_1 + k) and tab != k:
			tab = k
			sel = TAB_ROWS[tab][0]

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


## Thời gian (giây) kể từ khi mở màn hiện tại, dùng cho animation
func _since_enter() -> float:
	if int(screen) != _last_screen:
		_last_screen = int(screen)
		_enter_ms = Time.get_ticks_msec()
	return (Time.get_ticks_msec() - _enter_ms) / 1000.0


static func _ease_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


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
	Ui.card(ci, Rect2(x, y, w, h), 22, Color(0.03, 0.06, 0.09, 0.82), Ui.BORDER)


## Nút lớn: bóng đổ, nền gradient giả, viền vàng khi được chọn, mũi tên hai bên
static func _draw_button(ci: CanvasItem, font: Font, label: String, x: float, y: float, w: float, h: float, size: int, selected: bool) -> void:
	# Nút bo góc: đang chọn thì nền xanh sáng, còn lại nền tối có viền mỏng
	if selected:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 5.0)
		Ui.card(ci, Rect2(x, y, w, h), 14, Color(0.01, 0.58, 0.99, 0.92), Color(0.55, 0.85, 1.0, 0.45 + 0.5 * pulse))
		var cy := y + h / 2.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 22.0, cy - 8.0), Vector2(x + 22.0, cy + 8.0), Vector2(x + 32.0, cy)]), Color.WHITE)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x + w - 22.0, cy - 8.0), Vector2(x + w - 22.0, cy + 8.0), Vector2(x + w - 32.0, cy)]), Color.WHITE)
	else:
		Ui.card(ci, Rect2(x, y, w, h), 14, Color(0.06, 0.09, 0.13, 0.9), Ui.BORDER)
	var f := _font(font)
	var tw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var tx := x + (w - tw) / 2.0
	var ty := y + h / 2.0 + size * 0.35 - 4.0
	ci.draw_string(f, Vector2(tx + 2.0, ty + 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.0, 0.0, 0.0, 0.5))
	ci.draw_string(f, Vector2(tx, ty), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)

# === End of file ===
