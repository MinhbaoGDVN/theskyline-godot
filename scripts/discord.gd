# Ported from: src/discord.rs
# CẢNH BÁO: Godot không có sẵn Discord Rich Presence.
# Bản Rust dùng crate discord-rich-presence (IPC). Bản Godot hiện là hàm rỗng:
# giữ đúng API (start / tick) để game.gd gọi không đổi. Muốn bật thật cần GDExtension hoặc plugin IPC.
class_name Discord
extends RefCounted

## Discord Application ID. Để trống = tắt Rich Presence.
const CLIENT_ID: String = "1572574492604108932"

var start_unix: int = 0
var last_ms: int = -60000
var enabled: bool = false


static func start() -> Discord:
	var d := Discord.new()
	d.start_unix = int(Time.get_unix_time_from_system())
	# Chưa có IPC trong Godot: luôn tắt
	d.enabled = false
	return d


## Cập nhật trạng thái, tối đa 5 giây một lần. Hiện chỉ là no-op.
func tick(details: String, state: String) -> void:
	if not enabled:
		return
	var now := Time.get_ticks_msec()
	if now - last_ms < 5000:
		return
	last_ms = now
	# Chỗ gọi IPC thật sẽ đặt ở đây

# === End of file ===
