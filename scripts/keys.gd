# Ported from: is_key_pressed / is_mouse_button_pressed của macroquad (các hàm "vừa nhấn")
# Godot không có sẵn cạnh lên, nên tự theo dõi. Kết quả được cache theo frame:
# nhiều chỗ cùng đọc một phím trong một frame vẫn thấy cùng một giá trị, như Rust.
# main.gd gọi Keys.new_frame() đầu mỗi frame.
class_name Keys
extends RefCounted

static var _frame: int = 0
static var _state: Dictionary = {}


static func new_frame() -> void:
	_frame += 1


static func _sample(id: int, now: bool) -> Dictionary:
	var s: Dictionary = _state.get(id, {"frame": -1, "now": false, "edge": false})
	if s["frame"] != _frame:
		var prev: bool = s["now"]
		s["now"] = now
		s["edge"] = now and not prev
		s["frame"] = _frame
		_state[id] = s
	return s


## Phím vừa được nhấn trong frame này (cạnh lên)
static func pressed(key: int) -> bool:
	return _sample(key, Input.is_physical_key_pressed(key))["edge"]


## Nút chuột vừa được nhấn trong frame này (cạnh lên)
static func mouse_pressed(button: int) -> bool:
	return _sample(100000 + button, Input.is_mouse_button_pressed(button))["edge"]


## Phím đang được giữ (không phải cạnh)
static func held(key: int) -> bool:
	return Input.is_physical_key_pressed(key)

# === End of file ===
