# Ported from: src/obj.rs
# Ghi chú khác biệt:
#   - Rust `text.lines()` + `split_whitespace()` -> String.split() sau khi thay tab bằng space.
#   - HashMap<String, [f32;3]> -> Dictionary: name -> Color.
#   - Hàm flush là static func, nhận Current để giữ đúng logic gốc.
#   - normalize_or_zero -> kiểm tra độ dài thủ công (Godot 4 không có hàm này).
class_name Obj
extends RefCounted


## Trạng thái đang gom của một nhóm mặt cùng màu (struct Current trong Rust)
class Current:
	var color: Color = Color(0.8, 0.8, 0.8, 1.0)
	var mat: String = ""
	var tris: Array = []


## Đọc model OBJ từ chuỗi; màu lấy từ bảng MTL (chuỗi)
static func parse_obj(text: String, mtl_text: String) -> Array:
	var mtl := load_mtl(mtl_text)
	var verts := PackedVector3Array()
	var parts: Array = []
	var cur := Current.new()

	for raw in text.split("\n"):
		var line := raw.strip_edges()
		var tok := line.replace("\t", " ").split(" ", false)
		if tok.is_empty():
			continue
		var head := tok[0]
		if head == "v":
			var p: Array = []
			for s in tok.slice(1):
				if s.is_valid_float():
					p.append(s.to_float())
			if p.size() >= 3:
				verts.append(Vector3(p[0], p[1], p[2]))
		elif head == "f":
			var n := verts.size()
			var idx: Array = []
			for s in tok.slice(1):
				var i_str := s.get_slice("/", 0)
				if not i_str.is_valid_int():
					continue
				var i := i_str.to_int()
				var k := (n + i) if i < 0 else (i - 1)
				if k >= 0 and k < n:
					idx.append(k)
			# Rust: for k in 1..idx.len().saturating_sub(1)
			for k in range(1, maxi(idx.size() - 1, 1)):
				cur.tris.append([verts[idx[0]], verts[idx[k]], verts[idx[k + 1]]])
		elif head == "o" or head == "g":
			flush(cur, parts)
		elif head == "usemtl":
			if tok.size() >= 2:
				# Kết thúc một mảng màu trước khi đổi màu, để các mặt không bị nhuộm sai màu
				flush(cur, parts)
				cur.color = mtl.get(tok[1], Color(0.8, 0.8, 0.8, 1.0))
				cur.mat = tok[1]

	flush(cur, parts)
	return parts


static func flush(cur: Current, parts: Array) -> void:
	if cur.tris.is_empty():
		return
	var sum := Vector3.ZERO
	for t in cur.tris:
		sum += t[0] + t[1] + t[2]
	var center: Vector3 = sum / float(cur.tris.size() * 3)

	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	for t in cur.tris:
		var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
		n = n.normalized() if n.length_squared() > 0.0 else Vector3.ZERO
		var tc: Vector3 = (t[0] + t[1] + t[2]) / 3.0
		if n.dot(tc - center) < 0.0:
			n = -n
		for p in t:
			pos.append(p)
			nor.append(n)

	var part := ObjPart.new()
	part.color = cur.color
	part.mat = cur.mat
	part.pos = pos
	part.nor = nor
	parts.append(part)
	cur.tris.clear()


## Đọc bảng màu MTL: chỉ lấy dòng Kd có đúng 3 số
static func load_mtl(text: String) -> Dictionary:
	var map: Dictionary = {}
	var current: String = ""
	var has_current := false
	for raw in text.split("\n"):
		var tok := raw.strip_edges().replace("\t", " ").split(" ", false)
		if tok.is_empty():
			continue
		if tok[0] == "newmtl":
			if tok.size() >= 2:
				current = tok[1]
				has_current = true
		elif tok[0] == "Kd":
			var c: Array = []
			for s in tok.slice(1):
				if s.is_valid_float():
					c.append(s.to_float())
			if has_current and c.size() == 3:
				map[current] = Color(c[0], c[1], c[2], 1.0)
	return map

# === End of file ===
