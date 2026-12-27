# Ported from: src/input.rs
# Ghi chú khác biệt:
#   - Rust dùng is_key_down(KeyCode::...). Godot dùng InputMap: các action
#     "up", "down", "left", "right", "thr_up", "thr_dn", "arrow_up", "arrow_down",
#     "run", "brake", "fire" được khai báo trong project.godot.
#   - Struct Edges (phím bấm một lần) chưa port: thuộc đợt game.rs.
#   - Cờ INVERT_PLANE là static var, tương ứng AtomicBool toàn cục.
class_name Controls
extends RefCounted

var up: bool = false
var down: bool = false
var left: bool = false
var right: bool = false
var thr_up: bool = false
var thr_dn: bool = false
var arrow_up: bool = false
var arrow_down: bool = false
var run: bool = false
var brake: bool = false
var fire: bool = false
var gear_up: bool = false
var gear_down: bool = false
var auto_toggle: bool = false

## Cài đặt: đảo điều khiển lên/xuống của máy bay
static var INVERT_PLANE: bool = false


## Đọc phím giữ (tương ứng hàm read() của Rust)
static func read() -> Controls:
	var c := Controls.new()
	c.up = Input.is_action_pressed("up")
	c.down = Input.is_action_pressed("down")
	c.left = Input.is_action_pressed("left")
	c.right = Input.is_action_pressed("right")
	c.thr_up = Input.is_action_pressed("thr_up")
	c.thr_dn = Input.is_action_pressed("thr_dn")
	c.arrow_up = Input.is_action_pressed("arrow_up")
	c.arrow_down = Input.is_action_pressed("arrow_down")
	c.run = Input.is_action_pressed("run")
	c.brake = Input.is_action_pressed("brake")
	c.fire = Input.is_action_pressed("fire")
	return c


static func invert_plane() -> bool:
	return INVERT_PLANE


static func set_invert_plane(v: bool) -> void:
	INVERT_PLANE = v

# === End of file ===
