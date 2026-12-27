# Ported from: src/phone.rs
# Ghi chú khác biệt:
#   - is_key_pressed(P/M/O) -> Input.is_action_just_pressed("phone_toggle" / "phone_model" / "phone_fold").
#     Các action này đã khai báo trong project.godot.
#   - Phần vẽ (draw_rectangle, draw_text) chuyển thành layout() trả về dữ liệu.
#     HUD (đợt hud.rs) sẽ vẽ bằng Control/Label. Logic và bố cục giữ nguyên.
class_name Phone
extends RefCounted

var open: bool = false
var duo: bool = false
var unfolded: bool = false


## P: lấy/cất máy, M: đổi máy, O: gập/mở (iPhone Duo)
func keys() -> void:
	if Input.is_action_just_pressed("phone_toggle"):
		open = not open
	if open and Input.is_action_just_pressed("phone_model"):
		duo = not duo
	if open and duo and Input.is_action_just_pressed("phone_fold"):
		unfolded = not unfolded


## Bố cục điện thoại cho HUD. Trả về {} nếu đang cất máy.
## screen: kích thước màn hình (Vector2). Kết quả gồm: rect (Rect2), texts (Array các {text, pos, size}).
func layout(screen: Vector2, money: int, job: String) -> Dictionary:
	if not open:
		return {}
	var wide := duo and unfolded
	var w: float
	var h: float
	if not duo:
		w = 250.0
		h = 500.0
	elif not wide:
		w = 300.0
		h = 430.0
	else:
		w = 600.0
		h = 430.0
	var x := screen.x - w - 30.0
	var y := screen.y - h - 30.0
	var l := x + 22.0
	var texts: Array = []
	texts.append({"text": "iPhone Duo" if duo else "iPhone 18", "pos": Vector2(l, y + 62.0), "size": 24})
	texts.append({"text": "Ví: %d $" % money, "pos": Vector2(l, y + 96.0), "size": 18})
	# Màn hình mở rộng: việc làm nằm ở nửa bên phải
	var jx: float = x + w * 0.5 + 22.0 if wide else l
	var jy: float = y + 62.0 if wide else y + 140.0
	texts.append({"text": "Việc làm", "pos": Vector2(jx, jy), "size": 22})
	var menu := ["1. Taxi (ô tô)", "2. Shipper (xe máy)", "3. Cứu hộ (trực thăng)", "0. Nghỉ việc"]
	for i in range(menu.size()):
		texts.append({"text": menu[i], "pos": Vector2(jx, jy + 34.0 + i * 28.0), "size": 18})
	texts.append({"text": "Đang làm:", "pos": Vector2(jx, jy + 164.0), "size": 16})
	texts.append({"text": job.split(":")[0], "pos": Vector2(jx, jy + 186.0), "size": 15})
	texts.append({"text": "P: cất   M: đổi máy", "pos": Vector2(l, y + h - 46.0), "size": 15})
	if duo:
		texts.append({"text": "O: gập / mở", "pos": Vector2(l, y + h - 24.0), "size": 15})
	return {
		"rect": Rect2(x, y, w, h),
		"wide": wide,
		"texts": texts,
	}

# === End of file ===
