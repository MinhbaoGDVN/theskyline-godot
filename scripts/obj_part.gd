# Ported from: src/obj.rs (struct ObjPart)
# Khác biệt: color [f32; 3] -> Color (alpha luôn 1.0)
class_name ObjPart
extends RefCounted

var color: Color = Color(0.8, 0.8, 0.8, 1.0)
var pos: PackedVector3Array = PackedVector3Array()
var nor: PackedVector3Array = PackedVector3Array()

# === End of file ===
