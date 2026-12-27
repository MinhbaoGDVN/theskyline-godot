# Ported from: src/icon.rs
# Ghi chú khác biệt:
#   - Rust tạo Icon 16/32/64 px từ PNG rồi đưa cho cửa sổ.
#   - Godot: đặt icon cửa sổ bằng DisplayServer.set_icon(Image).
#   - Gọi apply() một lần khi khởi động (game.gd / main.gd sẽ gọi sau).
class_name WindowIcon
extends RefCounted

const ICON_PATH := "res://assets/icons/icon.png"


static func apply() -> void:
	var tex := load(ICON_PATH) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	if img == null:
		return
	img = img.duplicate()
	img.resize(64, 64, Image.INTERPOLATE_LANCZOS)
	DisplayServer.set_icon(img)

# === End of file ===
