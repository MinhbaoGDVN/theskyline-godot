# Ported from: src/models.rs
# Ghi chú khác biệt:
#   - include_str! -> FileAccess đọc res://assets/models/*.obj lúc chạy.
#   - Trực thăng vẫn sinh bằng code (heli_obj), giống bản Rust.
#   - Model.bounds() trả về Array [mn, mx] thay cho tuple.
class_name Models
extends RefCounted

const MTL_PATH := "res://assets/models/palette.mtl"
const CAR_PATH := "res://assets/data/car.objtxt"
const BIKE_PATH := "res://assets/data/bike.objtxt"
const PLANE_PATH := "res://assets/data/plane.objtxt"
const TANK_PATH := "res://assets/data/tank.objtxt"

const HELI_MTL := "newmtl body\nKd 0.85 0.20 0.15\nnewmtl glass\nKd 0.25 0.45 0.60\nnewmtl dark\nKd 0.12 0.12 0.13\n"

var car: Model
var bike: Model
var plane: Model
var tank: Model
var heli: Model


## Một model OBJ kèm khung bao (dùng cho bóng đổ)
class Model:
	var parts: Array = []
	var mn: Vector3 = Vector3.ZERO
	var mx: Vector3 = Vector3.ZERO

	func _init(p_parts: Array = []) -> void:
		parts = p_parts
		mn = Vector3(3.4028235e38, 3.4028235e38, 3.4028235e38)
		mx = Vector3(-3.4028235e38, -3.4028235e38, -3.4028235e38)
		for p in parts:
			for v in p.pos:
				mn = Vector3(minf(mn.x, v.x), minf(mn.y, v.y), minf(mn.z, v.z))
				mx = Vector3(maxf(mx.x, v.x), maxf(mx.y, v.y), maxf(mx.z, v.z))

	func bounds() -> Array:
		return [mn, mx]


static func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path)


static func load_all() -> Models:
	var m := Models.new()
	var mtl := _read(MTL_PATH)
	m.car = Model.new(Obj.parse_obj(_read(CAR_PATH), mtl))
	m.bike = Model.new(Obj.parse_obj(_read(BIKE_PATH), mtl))
	m.plane = Model.new(Obj.parse_obj(_read(PLANE_PATH), mtl))
	m.tank = Model.new(Obj.parse_obj(_read(TANK_PATH), mtl))
	m.heli = Model.new(Obj.parse_obj(_read("res://assets/data/heli.objtxt"), _read("res://assets/models/heli.mtl")))
	return m


## Trả về model theo loại phương tiện (tương ứng Models::of)
func of(kind: Vehicle.Kind) -> Model:
	match kind:
		Vehicle.Kind.CAR:
			return car
		Vehicle.Kind.BIKE:
			return bike
		Vehicle.Kind.PLANE:
			return plane
		Vehicle.Kind.TANK:
			return tank
		Vehicle.Kind.HELI:
			return heli
	return car


## Xe NPC dùng chung model ô tô
func get_car() -> Model:
	return car


## Trực thăng ghép từ các khối hộp (cánh quạt vẽ riêng để quay được)
static func _heli_obj() -> String:
	# (tâm, kích thước, vật liệu)
	var boxes: Array = [
		[[0.0, 1.7, 0.2], [2.4, 1.9, 3.6], "body"],
		[[0.0, 1.9, 2.3], [2.0, 1.3, 0.8], "glass"],
		[[0.0, 2.0, -3.6], [0.5, 0.5, 4.4], "body"],
		[[0.0, 2.6, -5.6], [0.2, 1.6, 0.7], "body"],
		[[0.0, 2.9, 0.0], [0.3, 0.6, 0.3], "dark"],
		[[-1.2, 0.15, 0.3], [0.2, 0.2, 3.8], "dark"],
		[[1.2, 0.15, 0.3], [0.2, 0.2, 3.8], "dark"],
		[[0.0, 0.5, 0.3], [2.4, 0.15, 0.2], "dark"],
	]
	var faces: Array = [[1, 3, 4, 2], [5, 6, 8, 7], [1, 2, 6, 5], [3, 7, 8, 4], [1, 5, 7, 3], [2, 4, 8, 6]]
	var out := ""
	for i in range(boxes.size()):
		var c: Array = boxes[i][0]
		var s: Array = boxes[i][1]
		var mat: String = boxes[i][2]
		for k in range(8):
			var vals: Array = []
			for a in range(3):
				var half: float = s[a] * 0.5
				var off: float = half if ((k >> a) & 1) == 1 else -half
				vals.append(c[a] + off)
			out += "v %s %s %s\n" % [vals[0], vals[1], vals[2]]
		out += "usemtl %s\n" % mat
		for f in faces:
			out += "f %d %d %d %d\n" % [f[0] + i * 8, f[1] + i * 8, f[2] + i * 8, f[3] + i * 8]
	return out

# === End of file ===
