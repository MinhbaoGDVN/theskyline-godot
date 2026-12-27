# Lớp vẽ 2D phủ toàn màn hình (thay cho các lệnh draw_* toàn cục của macroquad trong main.rs).
# Mọi thứ vẽ ở đây được gọi từ main.gd.draw_overlay().
class_name Overlay
extends Control

var main: Node = null


func _draw() -> void:
	if main != null:
		main.draw_overlay(self)
