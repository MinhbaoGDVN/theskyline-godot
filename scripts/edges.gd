# Ported from: src/input.rs (struct Edges và read_edges)
# Ghi chú khác biệt:
#   - is_key_pressed -> Keys.pressed (cạnh lên, tự theo dõi trạng thái).
#   - Các trường `switch`, `next`, `prev` được game.rs gán ở nơi khác (bản Rust cũng vậy).
#   - switch: Option<usize> -> int (-1 là None).
class_name Edges
extends RefCounted

var switch_idx: int = -1
var next: bool = false
var prev: bool = false
var reset: bool = false
var gear_up: bool = false
var gear_down: bool = false
var auto_toggle: bool = false
var dev_toggle: bool = false
var enter: bool = false
var inv: bool = false
var equip: bool = false
var fire: bool = false


func merge(o: Edges) -> void:
	if o.switch_idx != -1:
		switch_idx = o.switch_idx
	next = next or o.next
	prev = prev or o.prev
	reset = reset or o.reset
	gear_up = gear_up or o.gear_up
	gear_down = gear_down or o.gear_down
	auto_toggle = auto_toggle or o.auto_toggle
	dev_toggle = dev_toggle or o.dev_toggle
	enter = enter or o.enter
	inv = inv or o.inv
	equip = equip or o.equip
	fire = fire or o.fire


static func read_edges() -> Edges:
	var e := Edges.new()
	e.enter = Keys.pressed(KEY_E)
	e.inv = Keys.pressed(KEY_I)
	e.equip = Keys.pressed(KEY_1)
	e.fire = Keys.mouse_pressed(MOUSE_BUTTON_LEFT)
	e.reset = Keys.pressed(KEY_R)
	e.gear_up = Keys.pressed(KEY_X)
	e.gear_down = Keys.pressed(KEY_Z)
	e.auto_toggle = Keys.pressed(KEY_T)
	# Shift + D + F12: bật/tắt dev mode (short-circuit như bản Rust)
	var shift := Keys.held(KEY_SHIFT)
	e.dev_toggle = shift and Keys.held(KEY_D) and Keys.pressed(KEY_F12)
	return e

# === End of file ===
